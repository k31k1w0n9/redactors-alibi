extends RefCounted

## The rules of one epee bout, without pictures, keys or sound. The scene, the two people and the tests all use this same file.
## The strip is one line. Every fencer has "own": 0 is the centre line, minus is the own side.
## Rules checked in the USA Fencing Rules (October 2026): the whole body counts, two hits inside 1/25 s both count,
## at 4:4 a double hit doesn't count and both stay where they are (t.38), behind the last line with both feet = a touch (t.34).
## The referee's calls are events too: en_garde, ready ("Prêts?"), fence ("Allez!"), halt ("Halte!"), award (one arm up). Sources: look/fencing-rules.md in Keiki's files.

const Num := preload("res://scenes/fencing/fencing_numbers.gd")

enum Phase { READY, FENCE, HALT, WALK, OVER }
enum Foot { STILL, FORWARD, BACK, LUNGE, RECOVER }
enum Arm { GUARD, OUT, STRAIGHT, HOME, BLOCK, CAUGHT }

const TICK: float = 0.005
const LAST_LINE: float = 7.0 # half of the 14 m strip
const FRONT_FOOT: float = 0.32 # the front foot stands this far in front of the middle of the body
const REAR_FOOT: float = -0.30
const CLOSEST: float = 1.34 # two bodies never come closer
const CLOSEST_STEP: float = 1.72 # nobody steps closer than this


class Fencer extends RefCounted:
	var own: float = 0.0
	var foot: Foot = Foot.STILL
	var foot_t: float = 0.0
	var disp: float = 0.0 # how far the body is forward in the lunge
	var disp_from: float = 0.0
	var is_calm: bool = false # after a touch: the body comes up again. Only for the picture
	var lunge_time: float = 0.42
	var arm: Arm = Arm.GUARD
	var arm_t: float = 0.0
	var ext: float = 0.0 # 0 = arm bent, 1 = arm straight
	var ext_from: float = 0.0
	var arm_time: float = 0.16
	var is_fake: bool = false
	var fake_hold: float = 0.2
	var want: int = 0 # 1 forward, -1 back
	var attack_asked: float = -9.0
	var block_asked: float = -9.0
	var now_blocking: float = 0.0 # when the last block began
	var wasted: int = 0 # blocks that met nothing and attacks that were too short, one after the other
	var wasted_at: float = -9.0
	var fast_until: float = -9.0
	var arm_out_at: float = -9.0
	var walk_from: float = 0.0
	var hit_at: float = -9.0 # when this fencer hit the other one in this exchange
	var target: int = 0 # where the point goes, only for the picture


var a := Fencer.new() # the player
var b := Fencer.new() # the other person
var phase: Phase = Phase.WALK # both stand at their lines, then the first call comes
var phase_t: float = 0.0
var now: float = 0.0
var clock: float = 180.0
var extra: bool = false # the extra minute
var favoured: int = -1 # who wins when nobody hits in the extra minute
var score: Array[int] = [0, 0]
var winner: int = -1
var last_hit: Array[bool] = [false, false] # who hit in the last exchange
var last_counted: bool = true
var hits_taken: int = 0 # how often the player was hit
var touches_said: int = 0
var can_say: bool = false
var events: Array[Dictionary] = [] # everything that happened: {t, who, what}
var rng := RandomNumberGenerator.new()

var walk_time: float = 1.1 # how long both walk back to their lines now
var _stay: bool = false # after a double hit at 4:4 both stay where they are
var _walk_to: Array[float] = [0.0, 0.0]


func _init(random_seed: int = 0) -> void:
	if random_seed == 0:
		rng.randomize()
	else:
		rng.seed = random_seed
	clock = Num.BOUT_TIME
	walk_time = Num.WALK_BACK_TIME
	a.lunge_time = Num.YOUR_LUNGE_TIME
	b.lunge_time = Num.YOUR_LUNGE_TIME
	for f: Fencer in [a, b]:
		f.own = -Num.START_GAP * 0.5
		f.walk_from = f.own
	_walk_to = [a.own, b.own]


func fencer(who: int) -> Fencer:
	return a if who == 0 else b


## Body to body, with the lunges.
func gap() -> float:
	return -(a.own + a.disp + b.own + b.disp)


func reach(f: Fencer) -> float:
	return lerpf(Num.REACH_GUARD, Num.REACH_STRAIGHT, f.ext)


## How much is missing until the point of this fencer touches the other one. 0 or less = it touches.
func missing(who: int) -> float:
	var other: Fencer = fencer(1 - who)
	var late: float = Num.LATE_ARM_OPEN * clampf(1.0 - (now - other.arm_out_at) / Num.LATE_ARM_TIME, 0.0, 1.0)
	return gap() - reach(fencer(who)) - Num.BODY - (Num.STRAIGHT_ARM_OPEN + late) * other.ext


func is_free(f: Fencer) -> bool:
	return f.arm == Arm.GUARD and f.foot != Foot.LUNGE and f.foot != Foot.RECOVER


## The point can hit now: the arm is nearly straight, and nobody pushed it away.
func is_live(f: Fencer) -> bool:
	return (f.arm == Arm.OUT and f.ext > 0.93) or f.arm == Arm.STRAIGHT


# --- what a fencer can do -------------------------------------------------------------------------------------

func walk(who: int, dir: int) -> void:
	var f: Fencer = fencer(who)
	if dir < 0 and f.want >= 0 and f.arm == Arm.OUT and not f.is_fake and f.foot != Foot.LUNGE:
		_make_fake(f, Num.FAKE_HOLD) # attack, then back at once: only the arm went
	f.want = dir


func attack(who: int) -> void:
	fencer(who).attack_asked = now


func fake(who: int, hold: float) -> void:
	var f: Fencer = fencer(who)
	if phase == Phase.FENCE and is_free(f):
		_arm_out(who)
		_make_fake(f, hold)


func block(who: int) -> void:
	fencer(who).block_asked = now


## The player says "Touché". Once for every hit, until the referee puts one arm up.
func say_touche() -> bool:
	if not can_say:
		return false
	can_say = false
	touches_said += 1
	_note(0, &"touche")
	return true


# --- time -----------------------------------------------------------------------------------------------------

func tick() -> void:
	now += TICK
	phase_t += TICK
	match phase:
		Phase.READY:
			_calm(a)
			_calm(b)
			if phase_t >= Num.READY_TIME:
				_go(Phase.FENCE)
				_note(-1, &"fence")
		Phase.FENCE:
			_fence()
		Phase.HALT:
			_halt()
		Phase.WALK:
			_walk()


func _fence() -> void:
	clock -= TICK
	_move(0)
	_move(1)
	_hold_apart()
	_check_blocks()
	_check_hits()
	if phase == Phase.FENCE:
		_check_last_line()
	if phase == Phase.FENCE and clock <= 0.0 and a.hit_at < 0.0 and b.hit_at < 0.0:
		_time_is_up()


func _move(who: int) -> void:
	var f: Fencer = fencer(who)
	_ask_keys(who)
	f.foot_t += TICK
	match f.foot:
		Foot.STILL:
			if f.want != 0 and (f.arm != Arm.OUT or f.is_fake) and f.arm != Arm.CAUGHT:
				if f.want < 0 or gap() > CLOSEST_STEP + 0.05:
					_foot(f, Foot.FORWARD if f.want > 0 else Foot.BACK)
					_note(who, &"step_forward" if f.want > 0 else &"step_back")
		Foot.FORWARD, Foot.BACK:
			var length: float = Num.STEP_FORWARD if f.foot == Foot.FORWARD else -Num.STEP_BACK
			var add: float = length * (_ease(f.foot_t / Num.STEP_TIME) - _ease((f.foot_t - TICK) / Num.STEP_TIME))
			if add > 0.0 and gap() - add < CLOSEST_STEP:
				add = 0.0
			f.own += add
			if f.foot_t >= Num.STEP_TIME:
				_foot(f, Foot.STILL)
		Foot.LUNGE:
			f.disp = maxf(f.disp, Num.LUNGE_LENGTH * lunge_curve(f.foot_t / f.lunge_time)) if f.arm != Arm.CAUGHT else f.disp
			if f.arm != Arm.CAUGHT and f.foot_t >= f.lunge_time + Num.LUNGE_HOLD:
				_wasted(f)
				_note(who, &"short")
				_start_recover(f)
		Foot.RECOVER:
			f.disp = f.disp_from * (1.0 - _ease(f.foot_t / _recover_time(f)))
			if f.foot_t >= _recover_time(f):
				f.disp = 0.0
				_foot(f, Foot.STILL)
	_move_arm(who, f)


func _move_arm(who: int, f: Fencer) -> void:
	f.arm_t += TICK
	match f.arm:
		Arm.GUARD:
			f.ext = move_toward(f.ext, 0.0, TICK / Num.ARM_HOME_TIME)
		Arm.OUT:
			f.ext = lerpf(f.ext_from, 1.0, _ease(f.arm_t / f.arm_time))
			if f.arm_t >= f.arm_time:
				_arm(f, Arm.STRAIGHT)
				if not f.is_fake:
					_start_lunge(who, f)
		Arm.STRAIGHT:
			f.ext = 1.0
			if f.is_fake and f.arm_t >= f.fake_hold:
				_arm(f, Arm.HOME)
				_note(who, &"arm_home")
		Arm.HOME:
			f.ext = lerpf(f.ext_from, 0.0, _ease(f.arm_t / Num.ARM_HOME_TIME))
			if f.arm_t >= Num.ARM_HOME_TIME:
				_arm(f, Arm.GUARD)
		Arm.BLOCK:
			f.ext = move_toward(f.ext, 0.0, TICK / 0.10)
			var over: float = Num.BLOCK_START + Num.BLOCK_WORKS
			if f.arm_t >= over and f.arm_t - TICK < over:
				_wasted(f)
				_note(who, &"block_air")
			if f.arm_t >= over + Num.BLOCK_AFTER + _tired(f):
				_arm(f, Arm.GUARD)
		Arm.CAUGHT:
			f.ext = move_toward(f.ext, 0.55, TICK / 0.12)
			if f.arm_t >= Num.CAUGHT_TIME:
				_arm(f, Arm.HOME)
				if f.foot == Foot.LUNGE:
					_start_recover(f)


func _ask_keys(who: int) -> void:
	var f: Fencer = fencer(who)
	if f.arm == Arm.BLOCK and f.arm_t <= Num.BLOCK_START + Num.BLOCK_WORKS and f.attack_asked > f.now_blocking:
		f.attack_asked = now # "block, then attack" in one go: the attack waits until the block met the sword
	if now - f.block_asked <= Num.KEY_MEMORY and _can_block(f):
		f.block_asked = -9.0
		_arm(f, Arm.BLOCK)
		f.now_blocking = now
		_note(who, &"block")
	elif now - f.attack_asked <= Num.KEY_MEMORY:
		var step_done: bool = f.foot == Foot.STILL or ((f.foot == Foot.FORWARD or f.foot == Foot.BACK) and f.foot_t >= Num.STEP_TIME * 0.6)
		if f.arm == Arm.GUARD and step_done:
			f.attack_asked = -9.0
			_foot(f, Foot.STILL)
			_arm_out(who)
		elif f.is_fake and (f.arm == Arm.OUT or f.arm == Arm.STRAIGHT or (f.arm == Arm.HOME and f.ext > 0.5)) and step_done:
			f.attack_asked = -9.0 # the arm is out already, so now the foot goes at once
			f.is_fake = false
			_foot(f, Foot.STILL)
			if f.arm == Arm.STRAIGHT:
				_start_lunge(who, f)
			else:
				f.arm_time = maxf(0.02, Num.ARM_TIME * (1.0 - f.ext))
				_arm(f, Arm.OUT)


func _can_block(f: Fencer) -> bool:
	if f.foot == Foot.LUNGE:
		return false
	if f.foot == Foot.RECOVER and f.foot_t < Num.RECOVER_NO_BLOCK and f.arm != Arm.HOME:
		return false
	if f.foot == Foot.RECOVER and f.foot_t < Num.RECOVER_NO_BLOCK * 0.5:
		return false
	return f.arm == Arm.GUARD or f.arm == Arm.HOME or f.arm == Arm.OUT or (f.arm == Arm.STRAIGHT and f.is_fake)


func _arm_out(who: int) -> void:
	var f: Fencer = fencer(who)
	f.is_fake = false
	f.arm_time = Num.HIT_BACK_ARM_TIME if now <= f.fast_until else Num.ARM_TIME
	f.fast_until = -9.0
	f.arm_out_at = now
	f.target = rng.randi_range(0, 3)
	_arm(f, Arm.OUT)
	_note(who, &"arm_out")


func _make_fake(f: Fencer, hold: float) -> void:
	f.is_fake = true
	f.fake_hold = hold


func _start_lunge(who: int, f: Fencer) -> void:
	_foot(f, Foot.LUNGE)
	_note(who, &"foot_goes")


func _start_recover(f: Fencer) -> void:
	f.disp_from = f.disp
	_foot(f, Foot.RECOVER)
	if f.arm == Arm.STRAIGHT or f.arm == Arm.OUT:
		_arm(f, Arm.HOME)


## A short lunge needs less time to come back.
func _recover_time(f: Fencer) -> float:
	return Num.RECOVER_TIME * clampf(f.disp_from / Num.LUNGE_LENGTH, 0.35, 1.0) + _tired(f)


## Attack, block, attack, block, and never a look at the other person: every move that meets nothing makes the next one slower.
func _wasted(f: Fencer) -> void:
	f.wasted = f.wasted + 1 if now - f.wasted_at < Num.TIRED_FOR else 1
	f.wasted_at = now


func _tired(f: Fencer) -> float:
	return Num.TIRED * clampf(f.wasted - 1, 0.0, 2.0) if now - f.wasted_at < Num.TIRED_FOR else 0.0


func _hold_apart() -> void:
	var too_much: float = CLOSEST - gap()
	if too_much <= 0.0:
		return
	var sum: float = a.disp + b.disp
	if sum > 0.001:
		var cut: float = minf(too_much, sum)
		var part: float = a.disp / sum
		a.disp -= cut * part
		b.disp -= cut * (1.0 - part)


# --- who hits, who blocks -------------------------------------------------------------------------------------

func _check_blocks() -> void:
	for who: int in [0, 1]:
		var f: Fencer = fencer(who)
		var other: Fencer = fencer(1 - who)
		if f.arm != Arm.BLOCK or f.arm_t < Num.BLOCK_START or f.arm_t > Num.BLOCK_START + Num.BLOCK_WORKS:
			continue
		if not is_live(other) or other.hit_at > 0.0:
			continue
		# a fake goes around the block, so the block meets nothing. Only a point that nearly touches is pushed away
		if missing(1 - who) <= (0.10 if other.is_fake else Num.BLOCK_ZONE - Num.BODY):
			_arm(other, Arm.CAUGHT)
			f.wasted = 0
			_arm(f, Arm.GUARD)
			f.fast_until = now + Num.HIT_BACK_TIME
			_note(who, &"blocked")


func _check_hits() -> void:
	for who: int in [0, 1]:
		var f: Fencer = fencer(who)
		if f.hit_at < 0.0 and is_live(f) and missing(who) <= 0.0:
			f.hit_at = now
			_note(who, &"hit")
	var first: float = _first_hit()
	if first > 0.0 and now - first >= Num.DOUBLE_TIME:
		_count_touch(a.hit_at > 0.0, b.hit_at > 0.0)


func _first_hit() -> float:
	if a.hit_at > 0.0 and b.hit_at > 0.0:
		return minf(a.hit_at, b.hit_at)
	return maxf(a.hit_at, b.hit_at)


func _count_touch(by_a: bool, by_b: bool) -> void:
	last_hit = [by_a, by_b]
	last_counted = true
	_stay = false
	if by_b:
		hits_taken += 1
		can_say = true
	var last: int = int(Num.TOUCHES_TO_WIN) - 1
	if by_a and by_b and ((score[0] == last and score[1] == last) or extra):
		last_counted = false # a double hit at 4:4 doesn't count, and both stay where they are
		_stay = true
	else:
		score[0] += int(by_a)
		score[1] += int(by_b)
	_note(-1, &"halt")
	_look_for_winner()
	_go(Phase.HALT)


func _check_last_line() -> void:
	for who: int in [0, 1]:
		var f: Fencer = fencer(who)
		if f.own + FRONT_FOOT < -LAST_LINE:
			last_hit = [who == 1, who == 0]
			last_counted = true
			_stay = false
			score[1 - who] += 1
			_note(who, &"off_strip")
			_note(-1, &"halt")
			_look_for_winner()
			_go(Phase.HALT)
			return


func _look_for_winner() -> void:
	for who: int in [0, 1]:
		if score[who] >= int(Num.TOUCHES_TO_WIN) or (extra and score[who] > score[1 - who]):
			winner = who
			return


func _time_is_up() -> void:
	last_hit = [false, false]
	last_counted = true
	_stay = false
	if score[0] != score[1]:
		winner = 0 if score[0] > score[1] else 1
	elif extra:
		winner = favoured
	else:
		extra = true
		clock = Num.EXTRA_TIME
		favoured = rng.randi_range(0, 1)
	_note(-1, &"time")
	_go(Phase.HALT)


# --- after a touch --------------------------------------------------------------------------------------------

func _halt() -> void:
	for f: Fencer in [a, b]:
		if phase_t < 0.10 and f.foot == Foot.LUNGE and f.hit_at > 0.0:
			f.disp = minf(f.disp + TICK * 0.9 * (1.0 - phase_t / 0.10), Num.LUNGE_LENGTH) # the blade bends
		elif phase_t > 0.55:
			_calm(f)
	_hold_apart()
	if phase_t < Num.HALT_TIME:
		return
	can_say = false # the referee decides now, so it is too late for "Touché"
	_note(-1, &"award")
	if winner >= 0:
		_go(Phase.OVER)
		_note(-1, &"over")
		return
	var half: float = Num.START_GAP * 0.5
	if _stay:
		var middle: float = (a.own + a.disp - b.own - b.disp) * 0.5
		middle = clampf(middle, -LAST_LINE + half + 0.1, LAST_LINE - half - 0.1)
		_walk_to = [middle - half, -middle - half]
	else:
		_walk_to = [-half, -half]
	a.walk_from = a.own
	b.walk_from = b.own
	walk_time = clampf(maxf(absf(a.own - _walk_to[0]), absf(b.own - _walk_to[1])) * Num.WALK_BACK_PER_METRE, Num.WALK_BACK_TIME, Num.WALK_BACK_MAX)
	_go(Phase.WALK)


func _walk() -> void:
	var call_at: float = walk_time - Num.EN_GARDE_EARLY
	if phase_t >= call_at and phase_t - TICK < call_at:
		_note(-1, &"en_garde")
	var u: float = _ease(phase_t / walk_time)
	a.own = lerpf(a.walk_from, _walk_to[0], u)
	b.own = lerpf(b.walk_from, _walk_to[1], u)
	_calm(a)
	_calm(b)
	if phase_t >= walk_time:
		for f: Fencer in [a, b]:
			f.foot = Foot.STILL
			f.arm = Arm.GUARD
			f.disp = 0.0
			f.ext = 0.0
			f.hit_at = -9.0
			f.fast_until = -9.0
		_go(Phase.READY)
		_note(-1, &"ready")


func _calm(f: Fencer) -> void:
	f.disp = move_toward(f.disp, 0.0, TICK * 1.8)
	f.is_calm = true
	f.ext = move_toward(f.ext, 0.0, TICK * 3.0)
	f.attack_asked = -9.0
	f.block_asked = -9.0
	f.is_fake = false
	if f.arm != Arm.GUARD and phase_t > 0.6:
		_arm(f, Arm.GUARD)
	if f.disp <= 0.0 and f.foot != Foot.STILL:
		_foot(f, Foot.STILL)


# --- small helpers --------------------------------------------------------------------------------------------

func _go(next: Phase) -> void:
	phase = next
	phase_t = 0.0


func _foot(f: Fencer, next: Foot) -> void:
	f.foot = next
	f.foot_t = 0.0
	f.is_calm = false


func _arm(f: Fencer, next: Arm) -> void:
	f.arm = next
	f.arm_t = 0.0
	f.ext_from = f.ext


func _note(who: int, what: StringName) -> void:
	events.append({"t": now, "who": who, "what": what})


static func _ease(u: float) -> float:
	return smoothstep(0.0, 1.0, u)


## The body starts slowly, flies, and lands.
static func lunge_curve(u: float) -> float:
	return pow(sin(clampf(u, 0.0, 1.0) * PI * 0.5), 1.4)
