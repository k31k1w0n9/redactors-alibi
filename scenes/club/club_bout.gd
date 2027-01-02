class_name ClubBout
extends Node3D

## One bout in the club: the fencers, the view, the referee's calls and the few words on the screen.
## Put it in the middle of the strip (the top of the strip is y = 0). The rules are in scenes/fencing/fencing_bout.gd,
## all numbers are in scenes/fencing/fencing_numbers.gd. The hit machine (club_box.gd) shows who hit: the lamp goes on with a sound at the moment
## of the hit, both lamps go on for a double hit, and they stay on until the next "En garde!". The white lamps are for foil, so here they stay dark.

signal finished(result: Dictionary) ## see result()

const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Person := preload("res://scenes/fencing/fencing_person.gd")
const Figure := preload("res://scenes/fencing/fencing_figure.gd")
const Sounds := preload("res://scenes/fencing/fencing_sounds.gd")

const FAR_AWAY: float = 7.0 # metres: this far away you hear the two people only a little
const END_WAIT: float = 1.6 # both stand still after the last hit, before the result
const WALK_HOME: float = 1.6 # then they walk back to their lines

## The view of Keiki's picture 01, measured in the picture: how far behind you, how high, how far beside the strip, and how it looks.
const VIEW_AT := Vector3(-2.25, 1.25, 2.62)
const VIEW_TURN: float = 28.0 # degrees to the wall with the windows
const VIEW_TO_LAMP: float = 8.0 # after a hit it turns a little to the light box, so that you see which lamp is on
const VIEW_DOWN: float = 2.0
const VIEW_WIDE: float = 44.3
const VIEW_CLOSE: float = 1.62 # beside the strip: here it goes past the table and the bench

const DARK := Color(0.055, 0.075, 0.10, 0.92)
const PAPER := Color(0.93, 0.95, 0.97)
const RED := Color(0.78, 0.16, 0.20)

var bout: Bout
var person: Person
var helper: RefCounted = null # only for tests and films: somebody who plays for you
var referee: ClubReferee = null
var machine: ClubBox = null
var running: bool = false
var own_eyes: bool = false # V changes it. false = the view of Keiki's picture 01
var other_attacks: int = 0
var other_hits_taken: int = 0
var somebody_gone: bool = false # nobody is on the strip any more
var practice: bool = false # two members fence for themselves, and you only look
var is_waiting: bool = false # both stand upright: for the salute and for the result
var only_marsh: bool = false # she waits on the strip for you
var member_at: Transform3D = Transform3D.IDENTITY # where the other member stands while Sterling fences with you
var member_here: bool = false

var _second: Person = null # who fences in your place while you only look
var _ears: Node3D = null # where you stand then
var _you: Figure
var _other: Figure
var _member: Figure
var _standing := Bout.new(1) # somebody who does nothing
var _camera: Camera3D
var _sounds: Sounds
var _screen: CanvasLayer
var _score: Label
var _clock: Label
var _call: Label
var _small: Label
var _said: Label
var _keys: HBoxContainer
var _rest: float = 0.0
var _read: int = 0
var _freeze: float = 0.0
var _call_left: float = 0.0
var _said_left: float = 0.0
var _end_left: float = -1.0
var _lands: Array[Dictionary] = []
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _was_own: bool = false
var _seen_calls: Dictionary[StringName, bool] = {} # the small English word comes only the first time
var _home: float = 1.0 # 0..1: the way back to the lines after the last touch
var _home_from: Array[float] = [0.0, 0.0]
var _forward: bool = false
var _back: bool = false
var _back_key_3: bool = false


func _ready() -> void:
	_you = Figure.new()
	_you.is_you = true
	_you.wears = &"hale"
	add_child(_you)
	_other = Figure.new()
	_other.wears = &"sterling"
	_other.rotation.y = PI
	add_child(_other)
	_member = Figure.new()
	_member.stand = 1.0
	_member.visible = false
	add_child(_member)
	_camera = Camera3D.new()
	_camera.near = 0.03
	add_child(_camera)
	_sounds = Sounds.new()
	add_child(_sounds)
	_build_screen()
	bout = Bout.new(1)
	_you.position.x = bout.a.own
	_other.position.x = -bout.b.own
	_screen.visible = false


## style: &"A" always attacks first (Sterling), &"B" only waits.
func start(style: StringName, random_seed: int = 0) -> void:
	bout = Bout.new(random_seed)
	person = Person.new(bout, 1, style)
	helper = null
	_second = null
	practice = false
	is_waiting = false
	_read = 0
	_rest = 0.0
	_freeze = 0.0
	_call_left = 0.0
	_said_left = 0.0
	_end_left = -1.0
	_lands.clear()
	_eye = Vector3.ZERO
	_forward = false
	_back = false
	_back_key_3 = false
	other_attacks = 0
	other_hits_taken = 0
	running = true
	_you.wears = &"hale"
	_you.visible = true
	_screen.visible = true
	_camera.make_current()


## Two members fence for themselves: Sterling (always attacks) and somebody who only waits. No words, no score. ears = who listens.
func start_practice(ears: Node3D, random_seed: int = 0) -> void:
	start(&"A", random_seed)
	practice = true
	_you.wears = &"member" # somebody else fences in your place
	_ears = ears
	_second = Person.new(bout, 0, &"B")
	_screen.visible = false
	_camera.current = false


## Both stand upright at their start lines and look at each other. The lamp of the last hit stays on.
## walk = you see how they go back to their lines.
func stand_still(walk: bool = false) -> void:
	stop()
	is_waiting = true
	var from: Array[float] = [bout.a.own, bout.b.own]
	bout = Bout.new(1)
	_home = 1.0
	if walk:
		_home = 0.0
		_home_from = from
		bout.a.own = from[0]
		bout.b.own = from[1]
	person = null
	_you.wears = &"hale"
	_you.visible = true


## 0..1: how high somebody holds the sword for the salute. who: 0 = you, 1 = Sterling
func salute(who: int, amount: float) -> void:
	(_you if who == 0 else _other).salute = amount


func figure(who: int) -> Node3D:
	return _you if who == 0 else _other


func play_sound(id: StringName) -> void:
	_sounds.play(id, -6.0)


func camera() -> Camera3D:
	return _camera


func stop() -> void:
	practice = false
	is_waiting = false
	running = false
	_you.visible = false
	_screen.visible = false
	if referee != null:
		referee.show_sign(&"rest")


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_you.visible = (running or is_waiting) and not only_marsh # while you walk around, you are not on the strip
	_other.visible = running or is_waiting or not somebody_gone
	_member.visible = member_here
	if member_here:
		_member.transform = member_at
		_member.show_fencer(_standing.a, delta, false, _member.to_global(Vector3(2.0, 1.1, 0.0)), false)
	if running:
		_run(delta)
	elif is_waiting and _home < 1.0:
		_home = minf(1.0, _home + delta / WALK_HOME)
		bout.a.own = lerpf(_home_from[0], -Num.START_GAP * 0.5, smoothstep(0.0, 1.0, _home))
		bout.b.own = lerpf(_home_from[1], -Num.START_GAP * 0.5, smoothstep(0.0, 1.0, _home))
	_draw_fencers(delta)
	_hold_cords()
	if running and not practice:
		_move_camera(delta)
		_move_referee(delta)
		_draw_words(delta)


func _run(delta: float) -> void:
	if _end_left >= 0.0:
		_end_left -= delta
		bout.phase_t += delta
		if _end_left < 0.0 and practice:
			start_practice(_ears, randi())
		elif _end_left < 0.0:
			running = false
			finished.emit(result())
		return
	if _freeze > 0.0:
		_freeze -= delta
		return
	_rest += delta
	while _rest >= Bout.TICK and _end_left < 0.0:
		_rest -= Bout.TICK
		bout.tick()
		if person != null:
			person.think()
		if _second != null:
			_second.think()
		if helper != null:
			helper.think()
		_read_events()
	for i: int in range(_lands.size() - 1, -1, -1):
		if bout.now >= float(_lands[i].at):
			if bout.fencer(_lands[i].who).foot == Bout.Foot.LUNGE:
				_sounds.play(&"land", -5.0 - _quiet())
			_lands.remove_at(i)


func result() -> Dictionary:
	return {
		"won": bout.winner == 0,
		"you": bout.score[0],
		"other": bout.score[1],
		"hits_taken": bout.hits_taken,
		"touches_said": bout.touches_said,
		"other_attacks": other_attacks,
		"other_hits_taken": other_hits_taken,
	}


## The other two are quieter when you are far away.
func _quiet() -> float:
	if not practice or _ears == null:
		return 0.0
	return 8.0 + 14.0 * clampf(_ears.global_position.distance_to(global_position) / FAR_AWAY, 0.0, 1.6)


func _read_events() -> void:
	if practice:
		_hear_practice()
		return
	while _read < bout.events.size():
		var e: Dictionary = bout.events[_read]
		_read += 1
		var loud: float = 0.0 if e.who == 0 else 1.0
		match e.what:
			&"step_forward", &"step_back":
				_sounds.play(&"step", -13.0 + loud, 1.0 if e.who == 0 else 0.88)
			&"arm_out":
				_sounds.play(&"arm", -14.0 + loud)
			&"foot_goes":
				if e.who == 1:
					other_attacks += 1
				_sounds.play(&"push", -5.0 + loud, 1.0 if e.who == 0 else 0.92)
				_lands.append({"at": bout.now + bout.fencer(e.who).lunge_time * 0.92, "who": e.who})
			&"blocked":
				_sounds.play(&"clash", -3.0)
				_freeze = 0.045
			&"hit":
				_sounds.play(&"cloth", -4.0)
				_lamp_on(e.who)
			&"touche":
				_said.text = "“%s.”" % tr("CLUB_TOUCHE")
				_said_left = 1.3
			&"en_garde":
				_lamps_out()
				_sign(&"en_garde")
				_say_call(&"CLUB_EN_GARDE", Num.EN_GARDE_EARLY + 0.35)
			&"ready":
				_sign(&"prets")
				_say_call(&"CLUB_PRETS", Num.READY_TIME, &"CLUB_PRETS_SMALL")
			&"fence":
				_sign(&"allez")
				_sounds.play(&"clap", -7.0)
				_say_call(&"CLUB_ALLEZ", 0.7, &"CLUB_ALLEZ_SMALL")
			&"halt":
				_freeze = 0.07
				_you.flinch = 1.0 if bout.last_hit[1] else 0.0
				_other.flinch = 1.0 if bout.last_hit[0] else 0.0
				other_hits_taken += int(bout.last_hit[0] and not _was_off_strip())
				_sign(&"halte", _you if bout.last_hit[0] and not bout.last_hit[1] else _other) # the hand goes up on the side of the person who hit, and stays there
				_sounds.play(&"clap", -9.0, 0.8)
				_say_call(&"CLUB_HALTE", 1.0, &"CLUB_HALTE_SMALL")
			&"time":
				_sign(&"halte")
				_sounds.play(&"clap", -9.0, 0.8)
				_say_call(&"CLUB_HALTE", 1.6, &"CLUB_TIME" if bout.winner >= 0 else &"CLUB_ONE_MINUTE", true)
			&"award":
				_award()
			&"over":
				_end_left = END_WAIT


func _hear_practice() -> void:
	while _read < bout.events.size():
		var e: Dictionary = bout.events[_read]
		_read += 1
		match e.what:
			&"en_garde":
				_lamps_out()
			&"step_forward", &"step_back":
				_sounds.play(&"step", -13.0 - _quiet(), 1.0 if e.who == 0 else 0.88)
			&"foot_goes":
				_sounds.play(&"push", -5.0 - _quiet(), 0.92)
				_lands.append({"at": bout.now + bout.fencer(e.who).lunge_time * 0.92, "who": e.who})
			&"blocked":
				_sounds.play(&"clash", -1.0 - _quiet())
			&"hit":
				_sounds.play(&"cloth", -4.0 - _quiet())
				_lamp_on(e.who)
			&"over":
				_end_left = END_WAIT


## The referee puts one arm up, on the side of the person who hit.
func _award() -> void:
	var off: bool = _was_off_strip()
	if off:
		_say_call(&"CLUB_OFF_STRIP", 1.2)
	elif not bout.last_counted:
		_say_call(&"CLUB_DOUBLE", 1.4, &"CLUB_NOT_COUNTED", true)
	elif bout.last_hit[0] and bout.last_hit[1]:
		_say_call(&"CLUB_DOUBLE", 1.2)
	if referee == null:
		return
	if bout.last_hit[0] and bout.last_hit[1]:
		referee.show_sign(&"award" if bout.last_counted else &"double", 0)
	elif not bout.last_hit[0] and not bout.last_hit[1]:
		referee.show_sign(&"rest")
	else:
		referee.show_sign(&"award", referee.side_of((_you if bout.last_hit[0] else _other).global_position))


func _was_off_strip() -> bool:
	for i: int in range(bout.events.size() - 1, maxi(-1, bout.events.size() - 6), -1):
		if bout.events[i].what == &"off_strip":
			return true
		if bout.events[i].what == &"fence":
			break
	return false


func _sign(sign_name: StringName, whose_side: Node3D = _other) -> void:
	if referee != null:
		referee.show_sign(sign_name, referee.side_of(whose_side.global_position))


## A call in big letters. small = one easy word under it, only the first time (or always).
func _say_call(key: StringName, time: float, small: StringName = &"", always: bool = false) -> void:
	_call.text = tr(key)
	_small.text = tr(small) if small != &"" and (always or not _seen_calls.has(key)) else ""
	if small != &"":
		_seen_calls[key] = true
	_call_left = time


# --- keys -----------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not running or practice or _end_left >= 0.0:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			bout.attack(0)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			bout.block(0)
		else:
			return
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	match code:
		KEY_W, KEY_UP:
			_forward = key.pressed
		KEY_S, KEY_DOWN:
			_back = key.pressed
		KEY_3, KEY_KP_3:
			_back_key_3 = key.pressed
		KEY_1, KEY_KP_1:
			if key.pressed:
				bout.attack(0)
		KEY_2, KEY_KP_2:
			if key.pressed:
				bout.block(0)
		KEY_4, KEY_KP_4, KEY_T:
			if key.pressed:
				bout.say_touche()
		KEY_V:
			if key.pressed:
				own_eyes = not own_eyes
		_:
			return
	bout.walk(0, -1 if _back or _back_key_3 else (1 if _forward else 0))
	get_viewport().set_input_as_handled()


# --- pictures -------------------------------------------------------------------------------------------------

func _draw_fencers(delta: float) -> void:
	_you.position.x = bout.a.own
	_other.position.x = -bout.b.own
	var fencing: bool = bout.phase == Bout.Phase.FENCE
	_you.blade_time = delta if _freeze > 0.0 and bout.phase == Bout.Phase.HALT else 0.0
	_other.blade_time = _you.blade_time
	if _freeze > 0.0:
		delta = 0.0001
	_draw_one(0, _you, _other, delta, fencing)
	_draw_one(1, _other, _you, delta, fencing)


func _draw_one(who: int, me: Figure, foe: Figure, delta: float, fencing: bool) -> void:
	var f: Bout.Fencer = bout.fencer(who)
	var g: Bout.Fencer = bout.fencer(1 - who)
	var aim: Vector3 = foe.to_global(Vector3(0.20 + g.disp * 0.8, 1.16 - 0.2 * g.disp, 0.03))
	var touching: bool = f.hit_at > 0.0 and bout.phase == Bout.Phase.HALT and bout.phase_t < 0.56 or (f.hit_at > 0.0 and fencing)
	me.further = _go_further(who, f, g, touching)
	if me.mark_from != f.arm_out_at:
		me.mark_from = f.arm_out_at
		me.mark = foe.open_target(f.target, _camera.global_position) if who == 0 else f.target # you see her from the front, and Hale from behind
	if f.ext > 0.3:
		var place: Vector3 = me.landing_place(foe, me.mark, f, g.ext > 0.6) if touching else foe.target_place(me.mark)
		if g.ext > 0.5 and g.arm != Bout.Arm.CAUGHT and not touching:
			place = foe.arm_place()
		aim = aim.lerp(place, smoothstep(0.3, 0.9, f.ext))
	me.away = _blade_away(who, f, touching)
	me.stand = move_toward(me.stand, 1.0 if is_waiting else 0.0, delta * 2.4)
	me.rest = move_toward(me.rest, 1.0 if _is_between_touches() else 0.0, delta * 3.4)
	if is_waiting:
		me.show_fencer(f, delta, false, aim, false)
		return
	me.salute = move_toward(me.salute, 1.0 if who == 1 and _said_left > 0.35 and bout.phase_t > 0.62 else 0.0, delta * 4.0)
	me.show_fencer(f, delta, fencing, aim, touching)


## An arm that is not quite back counts as easier to hit (see fencing_numbers.gd), so a hit can come a little before the point is there. Then the body goes further into the lunge, and the point lands on the body. On the guard it would be no hit.
func _go_further(who: int, f: Bout.Fencer, g: Bout.Fencer, touching: bool) -> float:
	if not touching and (bout.phase != Bout.Phase.FENCE or not bout.is_live(f) or f.is_fake):
		return 0.0
	var is_long: bool = g.arm == Bout.Arm.OUT or g.arm == Bout.Arm.STRAIGHT # a long arm is in front of the body: the point lands there
	return clampf(bout.gap() - Num.REACH_STRAIGHT - Num.BODY + (0.08 if is_long else 0.24), 0.0, 0.15 if is_long else 0.58) * (1.0 if touching else (1.0 - smoothstep(0.02, 0.20, bout.missing(who))) * (1.0 - smoothstep(-0.05, 0.0, _short_by(who))))


## How near does this attack come, when the other one goes on like now? So much is missing at the best moment. 0 or less = it will hit.
func _short_by(who: int) -> float:
	var f: Bout.Fencer = bout.fencer(who)
	var g: Bout.Fencer = bout.fencer(1 - who)
	var best: float = bout.missing(who)
	for i: int in range(1, 13):
		var later: float = i * (f.lunge_time + Num.LUNGE_HOLD - f.foot_t) / 12.0
		var comes: float = maxf(f.disp, Num.LUNGE_LENGTH * Bout.lunge_curve((f.foot_t + later) / f.lunge_time)) - f.disp
		var goes: float = 0.0
		if g.foot == Bout.Foot.RECOVER:
			goes = g.disp - minf(g.disp, g.disp_from * (1.0 - smoothstep(0.0, 1.0, (g.foot_t + later) / bout._recover_time(g))))
		elif g.foot == Bout.Foot.BACK:
			goes = Num.STEP_BACK * clampf(minf(later, Num.STEP_TIME - g.foot_t) / Num.STEP_TIME, 0.0, 1.0)
		if g.arm == Bout.Arm.HOME or g.arm == Bout.Arm.GUARD: # the arm that is easy to hit goes home too
			goes += Num.STRAIGHT_ARM_OPEN * (g.ext - minf(g.ext, g.ext_from * (1.0 - smoothstep(0.0, 1.0, (g.arm_t + later) / Num.ARM_HOME_TIME))))
		best = minf(best, bout.missing(who) - comes + goes)
	return best


## The mask and the whole body count in epee. So a blade that can't score any more must not lie over the other person on the screen: it goes up and to the side.
func _blade_away(who: int, f: Bout.Fencer, touching: bool) -> float:
	if touching:
		return 0.0
	if bout.phase == Bout.Phase.FENCE and (f.arm == Bout.Arm.OUT or f.arm == Bout.Arm.STRAIGHT):
		var short: float = _short_by(who)
		return smoothstep(0.0, 0.04, short) * smoothstep(0.50, 0.70, f.foot_t / f.lunge_time) * (1.0 - smoothstep(0.75, 0.95, short)) if f.foot == Bout.Foot.LUNGE else 0.0
	var free: float = bout.gap() - bout.reach(f) - Num.BODY # from the point to the other body
	return 2.0 - smoothstep(0.25, 0.60, free) - smoothstep(-0.10, 0.25, free)


## After "Halte!" both stand up and walk back to their lines. At "En garde!" they are ready again.
func _is_between_touches() -> bool:
	match bout.phase:
		Bout.Phase.HALT:
			return bout.phase_t > 0.85
		Bout.Phase.WALK:
			return bout.phase_t < bout.walk_time - Num.EN_GARDE_EARLY
	return bout.phase == Bout.Phase.OVER


func _move_camera(delta: float) -> void:
	var eye: Vector3
	var look: Vector3
	var fov: float
	if own_eyes:
		eye = to_local(_you.eyes())
		look = Vector3(_other.position.x - bout.b.disp * 0.7, 0.86, 0.0)
		fov = 52.0
	else: # behind you and beside the strip, like picture 01
		eye = Vector3(maxf(_you.position.x + VIEW_AT.x, -ClubHall.HALF_LONG + 0.25), VIEW_AT.y, VIEW_AT.z)
		eye.z = lerpf(eye.z, VIEW_CLOSE, smoothstep(ClubHall.BENCH.position.x - 1.7, ClubHall.BENCH.position.x - 0.5, eye.x) * (1.0 - smoothstep(ClubHall.TABLE.end.x + 0.3, ClubHall.TABLE.end.x + 1.3, eye.x)))
		var turn: float = deg_to_rad(VIEW_TURN - (VIEW_TO_LAMP if bout.phase == Bout.Phase.HALT else 0.0))
		look = eye + Vector3(cos(turn), -tan(deg_to_rad(VIEW_DOWN)), -sin(turn)) * 4.0
		fov = VIEW_WIDE
	if _eye == Vector3.ZERO or own_eyes != _was_own: # a new view comes at once
		_was_own = own_eyes
		_eye = eye
		_look = look
	_eye = _eye.lerp(eye, 1.0 - exp(-delta * (26.0 if own_eyes else 5.0)))
	_look = _look.lerp(look, 1.0 - exp(-delta * (14.0 if own_eyes else 5.0)))
	_camera.fov = fov
	_camera.cull_mask = (0xFFFFF & ~Figure.SELF_LAYER_BIT) if own_eyes else 0xFFFFF
	_camera.position = _eye
	_camera.look_at(to_global(_look))


## The referee sits beside the machine, watches both, and shows the calls with his arms.
func _move_referee(_delta: float) -> void:
	if referee == null:
		return
	referee.look_at_place(to_global(Vector3(lerpf(_you.position.x, _other.position.x, 0.28), 1.15, 0.0))) # he sees both, but he watches the guest a little more
	if bout.phase == Bout.Phase.FENCE and bout.phase_t > 0.9 and referee.get_sign() == &"allez":
		referee.show_sign(&"rest") # after "Allez!" he puts his arms down and watches


## The point is on the other one's suit: the lamp of the person who hit goes on at once, with one tone. Who hits a moment later gets a lamp too, but no new tone.
func _lamp_on(who: int) -> void:
	if machine == null:
		return
	if not machine.is_lit(0) and not machine.is_lit(1):
		_sounds.play(&"touch", -11.0 - _quiet())
	machine.light(who)


## The referee presses the button on the box.
func _lamps_out() -> void:
	if machine != null:
		machine.clear()


## The cord goes from the reel at the end of the strip to each fencer's back.
func _hold_cords() -> void:
	if machine != null:
		machine.hold(0, _you.cord_place(), _you.cord_out(), _you.visible)
		machine.hold(1, _other.cord_place(), _other.cord_out(), _other.visible)


# --- the few words on the screen ------------------------------------------------------------------------------

func _draw_words(delta: float) -> void:
	_call_left -= delta
	_said_left -= delta
	_call.get_parent().visible = _call_left > 0.0
	_small.visible = _small.text != ""
	_said.visible = _said_left > 0.0
	_score.text = "%d : %d" % [bout.score[0], bout.score[1]]
	var s: int = maxi(0, ceili(bout.clock))
	_clock.visible = bout.extra or s <= 30
	_clock.text = "%d:%02d" % [s / 60, s % 60]


func _build_screen() -> void:
	_screen = CanvasLayer.new()
	add_child(_screen)
	# the score in the corner, like in picture 01
	var corner := PanelContainer.new()
	corner.add_theme_stylebox_override("panel", _flat(DARK, 24.0, 8.0))
	corner.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -36.0
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(corner)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	corner.add_child(rows)
	_score = _label("0 : 0", 42)
	rows.add_child(_score)
	var line := ColorRect.new()
	line.color = RED
	line.custom_minimum_size = Vector2(76, 4)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(line)
	_clock = _label("", 22, 0.75)
	rows.add_child(_clock)
	# the calls
	var calls := VBoxContainer.new()
	calls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	calls.grow_horizontal = Control.GROW_DIRECTION_BOTH
	calls.offset_top = 150.0
	calls.add_theme_constant_override("separation", -6)
	calls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(calls)
	_call = _label("", 76)
	_small = _label("", 32, 0.9)
	for l: Label in [_call, _small]:
		l.add_theme_constant_override("outline_size", 14)
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.07, 0.75))
		calls.add_child(l)
	# what you say
	_said = _label("", 42)
	_said.add_theme_stylebox_override("normal", _flat(DARK, 26.0, 8.0))
	_said.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_said.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_said.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_said.offset_bottom = -150.0
	_said.visible = false
	_screen.add_child(_said)
	# the keys, like in picture 01
	_keys = HBoxContainer.new()
	_keys.add_theme_constant_override("separation", 14)
	_keys.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_keys.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.offset_bottom = -44.0
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_keys)
	for row: Array in [["1", "CLUB_KEY_ATTACK"], ["2", "CLUB_KEY_BLOCK"], ["3", "CLUB_KEY_BACK"], ["4", "CLUB_TOUCHE"], ["W", "CLUB_KEY_FORWARD"]]:
		_keys.add_child(_key(row[0], tr(row[1])))


func _key(cap: String, text: String) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _flat(DARK, 14.0, 8.0, 8))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	box.add_child(line)
	var c := _label(cap, 22)
	c.add_theme_stylebox_override("normal", _flat(PAPER, 10.0, 1.0, 5))
	c.add_theme_color_override("font_color", Color(0.08, 0.11, 0.15))
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(c)
	line.add_child(_label(text, 24))
	return box


func _label(text: String, points: int, strength: float = 1.0) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", Color(PAPER, strength))
	return l


func _flat(colour: Color, side: float, top: float, round_by: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.content_margin_left = side
	s.content_margin_right = side
	s.content_margin_top = top
	s.content_margin_bottom = top
	s.set_corner_radius_all(round_by)
	return s
