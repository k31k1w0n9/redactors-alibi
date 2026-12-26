extends RefCounted

## How the two people think. Person A always attacks first. Person B only waits for your mistake.
## They see everything a little late, like a real person (A_SEES, B_SEES). Their numbers are in fencing_numbers.gd.

const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Bout := preload("res://scenes/fencing/fencing_bout.gd")

var who: int = 1 # which side of the bout this person fences on
var style: StringName = &"A"

var _bout: Bout
var _me: Bout.Fencer
var _foe: Bout.Fencer
var _read: int = 0 # how many events this person has read
var _todo: Array[Dictionary] = [] # what this person will do soon: {at, act}
var _next_try: float = 0.0
var _like: float = 2.5 # the distance that this person wants now
var _was_ready: bool = false
var _doubles: int = 0 # how many times in a row both were hit
var _was_fake: bool = false # the last attack began with a fake
var _rush: bool = false # A runs in and attacks at once
var _gaps: PackedFloat32Array = [] # the last distances: this person feels the distance a little late too
var _times_blocked: int = 0 # how many attacks of this person were blocked, fakes that worked count back
var _short_attacks: int = 0 # how often the other one attacked from too far
var _empty_blocks: PackedFloat32Array = [] # when the other one blocked and nothing came
var _waits_for_block: bool = false # the arm is out, and the foot goes right after the next empty block


func _init(bout: Bout, side: int, new_style: StringName) -> void:
	_bout = bout
	who = side
	style = new_style
	_me = bout.fencer(side)
	_foe = bout.fencer(1 - side)
	_me.lunge_time = Num.A_LUNGE_TIME if style == &"A" else Num.B_LUNGE_TIME
	_think_of_next()


## Call this once for every tick of the bout.
func think() -> void:
	if _bout.phase != Bout.Phase.FENCE:
		_todo.clear()
		_read = _bout.events.size()
		_was_ready = false
		_gaps.clear()
		_bout.walk(who, 0)
		return
	_gaps.append(_bout.gap())
	if _gaps.size() > int(Num.FEEL_DISTANCE / Bout.TICK) + 1:
		_gaps.remove_at(0)
	if not _was_ready:
		_was_ready = true
		_think_of_next()
		_doubles = _doubles + 1 if _bout.last_hit[0] and _bout.last_hit[1] else 0
		_waits_for_block = false
		_rush = style == &"A" and _chance(Num.A_RUNS_IN * _calmer())
	while _read < _bout.events.size():
		var e: Dictionary = _bout.events[_read]
		_read += 1
		if e.who == who:
			_felt(e.what)
		elif e.who == 1 - who:
			_saw(e.what)
	for i: int in range(_todo.size() - 1, -1, -1):
		if _bout.now >= float(_todo[i].at):
			var act: StringName = _todo[i].act
			_todo.remove_at(i)
			_do(act)
	if style == &"A":
		_move_a()
	else:
		_move_b()


# --- person A: always attacks first ---------------------------------------------------------------------------

func _move_a() -> void:
	if not _bout.is_free(_me):
		return
	var closing: float = (_gaps[0] - _gaps[-1]) / Num.FEEL_DISTANCE # how fast the distance gets smaller
	if _rush:
		if _todo.is_empty() and _gaps[-1] - closing * 0.22 < _like - 0.13:
			_start_attack() # the attack starts while both still come nearer
		else:
			_bout.walk(who, 0 if _foe.foot == Bout.Foot.LUNGE else 1)
		return
	if _todo.is_empty() and _foe.foot == Bout.Foot.FORWARD and closing > 0.4 and _gaps[-1] - closing * 0.20 < _like - 0.05:
		if _chance(Num.A_STOPS_YOU * _calmer()):
			_start_attack()
		else:
			_bout.walk(who, -1)
			_next_try = _bout.now + 0.2
		return
	if _gaps[0] > _like + 0.07:
		_bout.walk(who, 0 if _foe.foot == Bout.Foot.LUNGE else 1) # nobody walks into an attack
		return
	_bout.walk(who, -1 if _gaps[0] < _like - 0.25 and _foe.want > 0 else 0)
	if _bout.now >= _next_try and _todo.is_empty():
		if _bout.rng.randf() < Num.A_ONLY_FAKE:
			_bout.fake(who, _between(0.12, 0.24)) # only a fake, from just too far
			_next_try = _bout.now + _between(0.4, 0.8)
		else:
			_rush = true # now A goes in


func _start_attack() -> void:
	_rush = false
	_was_fake = false
	_bout.walk(who, 0)
	if _blocks_without_looking():
		_was_fake = true
		_waits_for_block = true
		_bout.fake(who, Num.WAIT_FOR_BLOCK + 0.2)
		_soon(Num.ARM_TIME + Num.WAIT_FOR_BLOCK, &"attack")
		_think_of_next()
		return
	if _chance(minf(0.75, Num.A_FAKE_THEN_ATTACK + Num.A_LEARNS * _times_blocked)):
		var hold: float = _between(Num.A_FAKE_HOLD_MIN, Num.A_FAKE_HOLD_MAX)
		_was_fake = true
		_bout.fake(who, hold + 0.1)
		_soon(Num.ARM_TIME + hold, &"attack")
		_think_of_next()
	else:
		_bout.attack(who)
		_think_of_next()


# --- person B: only waits -------------------------------------------------------------------------------------

func _move_b() -> void:
	if not _todo.is_empty() and _todo[0].act == &"attack":
		_bout.walk(who, 0)
		return
	var gap: float = _gaps[0]
	var room: float = Bout.LAST_LINE + _me.own - 0.5 # how much strip is left behind B
	if _me.arm == Bout.Arm.STRAIGHT or _me.arm == Bout.Arm.OUT:
		return
	if gap < _like - 0.12 and room > 0.5:
		_bout.walk(who, -1)
	elif gap > _like + 0.30 and _foe.foot != Bout.Foot.LUNGE:
		_bout.walk(who, 1)
	else:
		_bout.walk(who, 0)


# --- what this person sees and feels --------------------------------------------------------------------------

## Something that the other fencer did.
func _saw(what: StringName) -> void:
	var see: float = Num.A_SEES if style == &"A" else Num.B_SEES
	see *= _between(0.86, 1.18)
	if what == &"block_air":
		_empty_blocks.append(_bout.now)
	if what == &"block" and _waits_for_block and _me.is_fake and (_me.arm == Bout.Arm.OUT or _me.arm == Bout.Arm.STRAIGHT):
		_waits_for_block = false
		_todo.clear()
		_soon(maxf(maxf(see, Num.BLOCK_START + Num.BLOCK_WORKS - 0.02), Num.ARM_TIME - _me.arm_t), &"attack") # right after this block, before the next one can work
		return
	if what == &"short" and _bout.gap() > 2.0:
		_short_attacks += 1 # attacks from too far, again and again: B comes nearer and blocks the next one
		_like = minf(_like, Num.LUNGE_LENGTH + Num.REACH_STRAIGHT + Num.BODY + (-0.06 if style == &"B" and _short_attacks > 2 else 0.3))
	if style == &"A":
		match what:
			&"foot_goes":
				if _bout.is_free(_me):
					_todo.clear()
					_soon(see, &"block" if _chance(1.0 - (1.0 - Num.A_BLOCKS) * _calmer()) else (&"back" if _chance(0.6) else &"attack"))
			&"short", &"block_air", &"arm_home":
				_soon(see, &"attack_if_near")
			&"blocked":
				_times_blocked += 1 if not _was_fake else -1
				if _chance(0.35):
					_soon(Num.CAUGHT_TIME + 0.02, &"block") # A's attack was blocked, now A tries to save it
	else:
		match what:
			&"arm_out":
				if _chance(Num.B_FALLS_FOR_ARM):
					_soon(see, &"block")
			&"foot_goes":
				if _chance(Num.B_SLEEPS):
					return
				if _chance(Num.B_BLOCKS):
					_soon(see, &"block")
				else:
					_soon(see, &"back")
			&"short", &"block_air":
				if _short_attacks < 3 and _chance(Num.B_HITS_MISTAKE):
					_soon(see, &"attack_if_near")
			&"step_forward":
				if _bout.gap() < Num.B_TOO_CLOSE + Num.STEP_FORWARD and _chance(Num.B_HITS_MISTAKE * 0.6):
					_soon(see, &"attack_if_near")
			&"blocked":
				if _chance(0.45):
					_soon(Num.CAUGHT_TIME + 0.02, &"block")


## Something that happened to this person.
func _felt(what: StringName) -> void:
	match what:
		&"blocked": # this person blocked the attack: hit back
			_todo.clear()
			_soon(_between(0.10, 0.24), &"attack")
		&"short":
			_think_of_next()
			if _chance(0.6):
				_soon(0.12, &"back")
		&"block_air":
			_think_of_next()


func _do(act: StringName) -> void:
	match act:
		&"attack":
			_bout.attack(who)
		&"attack_if_near":
			if _bout.gap() < Num.LUNGE_LENGTH + Num.REACH_STRAIGHT + Num.BODY and _bout.is_free(_me):
				_bout.attack(who)
				_think_of_next()
		&"block":
			_bout.block(who)
		&"back":
			_bout.walk(who, -1)


func _think_of_next() -> void:
	if style == &"A":
		_next_try = _bout.now + _between(Num.A_WAIT_MIN, Num.A_WAIT_MAX)
		_like = Num.LUNGE_LENGTH + Num.REACH_STRAIGHT + Num.BODY + 0.10 + _between(-Num.A_ERROR, Num.A_ERROR) - (Num.WAIT_NEARER if _blocks_without_looking() else 0.0)
	else:
		_like = Num.B_LIKES_GAP + _between(-0.10, 0.10)


## Someone who presses block again and again and never looks at the foot. Both people see that quickly and use it.
func _blocks_without_looking() -> bool:
	var many: int = 0
	for at: float in _empty_blocks:
		many += int(at > _bout.now - Num.EMPTY_BLOCKS_IN)
	return many >= int(Num.EMPTY_BLOCKS)


## After two double hits in a row A runs in less and blocks more. If not, both could hit each other for ever at 4:4.
func _calmer() -> float:
	return 1.0 if _doubles < 2 else pow(0.5, float(_doubles - 1))


func _soon(after: float, act: StringName) -> void:
	_todo.append({"at": _bout.now + after, "act": act})


func _chance(part: float) -> bool:
	return _bout.rng.randf() < part


func _between(low: float, high: float) -> float:
	return _bout.rng.randf_range(low, high)
