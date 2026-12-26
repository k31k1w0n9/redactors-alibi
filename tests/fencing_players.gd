extends RefCounted

## Test players for the fencing bout. They press the same three keys as a person, and they see everything late.
## Good and slow know what to do, random presses anything, and the others only know one trick.

const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Bout := preload("res://scenes/fencing/fencing_bout.gd")

const TRICKS: Array[StringName] = [&"only_attack", &"walk_and_attack", &"only_block", &"block_the_arm", &"attack_the_arm", &"attack_the_foot", &"only_back", &"fake_and_attack", &"wait_and_attack", &"nothing"]

var kind: StringName = &"good"
var sees: float = 0.33 # a person needs about this long to see something and press a key
var spread: float = 0.04
var mistakes: float = 0.05

var _bout: Bout
var _me: Bout.Fencer
var _foe: Bout.Fencer
var _read: int = 0
var _todo: Array[Dictionary] = []
var _next: float = 0.0
var _press: float = 0.0
var _faked: float = -9.0
var _foe_waits: float = 0.0 # how long the other person has not attacked


func _init(bout: Bout, new_kind: StringName) -> void:
	_bout = bout
	kind = new_kind
	_me = bout.a
	_foe = bout.b
	if kind == &"slow":
		sees = 0.46
		spread = 0.07
		mistakes = 0.12
	elif kind == &"middle":
		sees = 0.39
		spread = 0.06
		mistakes = 0.10


func think() -> void:
	if _bout.phase != Bout.Phase.FENCE:
		_todo.clear()
		_read = _bout.events.size()
		_foe_waits = 0.0
		_next = _bout.now + _between(0.3, 0.9)
		_bout.walk(0, 0)
		return
	_foe_waits += Bout.TICK
	while _read < _bout.events.size():
		var e: Dictionary = _bout.events[_read]
		_read += 1
		if e.who == 1:
			_saw(e.what)
		elif e.who == 0:
			_felt(e.what)
	for i: int in range(_todo.size() - 1, -1, -1):
		if _bout.now >= float(_todo[i].at):
			var act: StringName = _todo[i].act
			_todo.remove_at(i)
			_do(act)
	call(&"_play_" + (&"smart" if kind in [&"good", &"middle", &"slow"] else kind))


func _late() -> float:
	return maxf(0.18, _bout.rng.randfn(sees, spread))


func _saw(what: StringName) -> void:
	match kind:
		&"good", &"middle", &"slow":
			if what == &"foot_goes":
				_foe_waits = 0.0
				if not _chance(mistakes):
					_soon(_late(), &"block")
					if _chance(0.5):
						_soon(_late(), &"back")
			elif what == &"block" and _faked > _bout.now - 0.45:
				_soon(maxf(0.18, _late() - 0.05), &"attack") # the fake worked: B blocks the air
			elif what == &"short" or what == &"block_air":
				_soon(_late(), &"attack_if_near")
			elif what == &"arm_out" and _chance(mistakes):
				_soon(_late(), &"block")
		&"block_the_arm":
			if what == &"arm_out":
				_soon(_late(), &"block")
		&"attack_the_arm":
			if what == &"arm_out":
				_soon(_late(), &"attack")
		&"attack_the_foot":
			if what == &"foot_goes":
				_soon(_late(), &"attack")


func _felt(what: StringName) -> void:
	if what == &"blocked" and kind in [&"good", &"middle", &"slow", &"block_the_arm", &"only_block"]:
		_todo.clear()
		_soon(maxf(0.12, _late() - 0.08), &"attack") # the sound of the blades helps


func _play_smart() -> void:
	var gap: float = _bout.gap()
	var strike: float = Num.LUNGE_LENGTH + Num.REACH_STRAIGHT + Num.BODY
	if not _bout.is_free(_me) or not _todo.is_empty():
		return
	if _foe_waits < 2.2: # it may be somebody who attacks: keep the distance where a block still has time
		var room: float = Bout.LAST_LINE + _me.own
		_bout.walk(0, 1 if gap > strike + 0.16 else (-1 if gap < strike - 0.06 and room > 1.2 and kind != &"slow" else 0))
		if room < 2.0 and _foe.foot == Bout.Foot.STILL and _bout.is_free(_foe) and gap < strike - 0.05 and _bout.now >= _next:
			_next = _bout.now + _between(0.8, 1.6)
			_bout.attack(0) # no more room behind: attack
		return
	# this one waits, so go and get them: come near, fake, and hit when they block the air
	if gap > strike - 0.10:
		_bout.walk(0, 1)
	else:
		_bout.walk(0, 0)
		if _bout.now >= _next:
			_next = _bout.now + _between(0.9, 1.7)
			if _chance(0.75):
				_bout.attack(0)
				_soon(0.09, &"cancel")
				_faked = _bout.now
			else:
				_bout.attack(0)


func _do(act: StringName) -> void:
	match act:
		&"attack":
			_bout.attack(0)
		&"attack_if_near":
			if _bout.gap() < Num.LUNGE_LENGTH + Num.REACH_STRAIGHT + Num.BODY + 0.1:
				_bout.attack(0)
		&"cancel":
			_bout.walk(0, -1)
			_bout.walk(0, 0)
		&"block":
			_bout.block(0)
		&"back":
			_bout.walk(0, -1)
			_soon(0.08, &"stand")
		&"stand":
			_bout.walk(0, 0)


func _play_random() -> void:
	if _bout.now < _next:
		return
	_next = _bout.now + _between(0.12, 0.55)
	match _bout.rng.randi_range(0, 5):
		0, 1:
			_bout.attack(0)
		2:
			_bout.block(0)
		3:
			_bout.walk(0, 1)
		4:
			_bout.walk(0, -1)
		5:
			_bout.walk(0, 0)


func _play_only_attack() -> void:
	_bout.attack(0)


func _play_walk_and_attack() -> void:
	_bout.walk(0, 1)
	if _bout.gap() < 2.6:
		_bout.attack(0)


func _play_only_block() -> void:
	_bout.block(0)


func _play_block_the_arm() -> void:
	_bout.walk(0, 1 if _bout.gap() > 2.7 else 0)


func _play_attack_the_arm() -> void:
	_bout.walk(0, 1 if _bout.gap() > 2.7 else 0)


func _play_attack_the_foot() -> void:
	_bout.walk(0, 1 if _bout.gap() > 2.7 else 0)


func _play_only_back() -> void:
	_bout.walk(0, -1)


## Always the same: walk near, fake, attack 0.4 seconds later.
func _play_fake_and_attack() -> void:
	_bout.walk(0, 1 if _bout.gap() > 2.5 else 0)
	if _bout.gap() <= 2.55 and _bout.now >= _next and _bout.is_free(_me):
		_next = _bout.now + 1.4
		_bout.attack(0)
		_soon(0.09, &"cancel")
		_soon(0.40, &"attack")


## Always the same: stand just out of reach, attack every second.
func _play_wait_and_attack() -> void:
	_bout.walk(0, 1 if _bout.gap() > 2.5 else 0)
	if _bout.now >= _next and _bout.gap() < 2.6:
		_next = _bout.now + 1.0
		_bout.attack(0)


func _play_nothing() -> void:
	pass


func _soon(after: float, act: StringName) -> void:
	_todo.append({"at": _bout.now + after, "act": act})


func _chance(part: float) -> bool:
	return _bout.rng.randf() < part


func _between(low: float, high: float) -> float:
	return _bout.rng.randf_range(low, high)


## Someone who hits the block key and the attack key one after the other, as fast as "sees" says, and never looks.
func _play_mash() -> void:
	if _bout.now < _next:
		return
	_next = _bout.now + sees
	_press += 1.0
	if fmod(_press, 2.0) < 1.0:
		_bout.block(0)
	else:
		_bout.attack(0)


## The same with a step forward all the time.
func _play_mash_and_walk() -> void:
	_bout.walk(0, 1)
	_play_mash()
