class_name TalkingFace
extends Node
## The face of a person in the talk scenes: calm, looking away, lying, caught. It also blinks, and the mouth moves while the person speaks.
## The looks are shapes inside the head (made by tools/blender/v3_faces/expr.py): "lying_eyes" holds the brows and the lids, "lying_mouth" the mouth.
## Eyes and brows go first and the mouth follows, like real faces do. The looks are a sign for the player, as in old detective films.
## Real research finds no sure sign of a lie in a face, so no text in the game may say that there is one.

const LOOKS: Dictionary[StringName, StringName] = {&"COMPOSED": &"", &"EVASIVE": &"evasive", &"DECEPTION": &"lying", &"TRAP_SPRUNG": &"caught"}
## How much more or less a lid has to move until the eye is shut in this look: half closed eyes need less, wide open ones more.
const TO_SHUT: Dictionary[StringName, float] = {&"evasive": -0.26, &"lying": -0.30, &"caught": 0.60}
## Seconds between two blinks. Somebody who lies blinks less, and more right after it (Leal and Vrij 2008). About 17 a minute is normal (Bentivoglio 1997).
const BLINKS: Dictionary[StringName, Vector2] = {&"": Vector2(2.4, 5.0), &"evasive": Vector2(2.0, 4.2), &"lying": Vector2(6.0, 10.0), &"caught": Vector2(1.6, 3.2)}
const SHUTS: float = 0.07                   # a lid falls fast, stays shut for a moment and goes up slowly
const STAYS_SHUT: float = 0.04
const OPENS: float = 0.16
const MOUTH_LATE: float = 0.10              # the mouth follows the eyes
const LETTERS_A_SECOND: float = 17.0
const PULLED_TOGETHER: float = 0.55         # so much of the shock stays in the face after a while

var state: StringName = &"COMPOSED"
var shock_lasts: float = 3.2                # then the person pulls the face together again
var is_still: bool = false                  # for pictures and checks: no blinks

var _heads: Array[MeshInstance3D] = []
var _index: Dictionary[StringName, int] = {}
var _shown: Dictionary[StringName, float] = {}
var _since: float = 99.0                    # seconds in this look
var _talks_for: float = 0.0
var _mouth: float = 0.0
var _syllable_in: float = 0.0
var _mouth_to: float = 0.0
var _blink_in: float = 2.0
var _blink: float = 99.0
var _again: int = 0                         # blinks that follow right after this one
var _rng := RandomNumberGenerator.new()


## Returns null for a head without these shapes: then the face just stays as it is.
static func for_person(rig: Node3D) -> TalkingFace:
	if rig == null:
		return null
	for n: Node in rig.find_children("*", "MeshInstance3D", true, false):
		var head := n as MeshInstance3D
		if head.find_blend_shape_by_name(&"caught_eyes") == -1:
			continue
		var f := TalkingFace.new()
		f.name = "TalkingFace"
		f._heads = [head]
		head.lod_bias = 16.0 # the lips lie on each other: a simpler mesh from far away would sew them together
		for i: int in head.get_blend_shape_count():
			f._index[head.mesh.get_blend_shape_name(i)] = i
		f._rng.seed = 11 + String(head.name).length()
		rig.add_child(f)
		return f
	return null


func go_to(next: StringName, instant: bool) -> void:
	var was: StringName = look()
	state = next if LOOKS.has(next) else &"COMPOSED"
	if look() != was:
		_since = 0.0
		if was == &"lying":
			_again = 1 # the blinks that were held back
			_blink_in = 0.25
		elif look() != &"caught":
			_blink_in = 0.0 # a new look often starts with a blink
		else:
			_blink_in = 1.1
			_blink = 99.0
	if instant:
		_since = 1.0
		_blink = 99.0
		_talks_for = 0.0
		_mouth = 0.0
		_again = 0
		_blink_in = _next_blink()
		_move(0.0, true)


## A new line of the talk. 0 letters = it is your turn, and the mouth is shut.
func says(letters: int) -> void:
	_talks_for = clampf(letters / LETTERS_A_SECOND, 0.8, 7.0) if letters > 0 else 0.0
	_syllable_in = 0.0


func look() -> StringName:
	return LOOKS[state]


## How much of a shape is seen now, 0..1.
func shown(shape: StringName) -> float:
	return _shown.get(shape, 0.0)


func _process(delta: float) -> void:
	_move(minf(delta, 0.1), false)


func _move(delta: float, instant: bool) -> void:
	_since += delta
	var strong: float = 1.0
	if look() == &"caught":
		strong = lerpf(1.0, PULLED_TOGETHER, smoothstep(shock_lasts, shock_lasts + 1.4, _since))
	var fast: float = 26.0 if look() == &"caught" else 13.0
	for id: StringName in [&"evasive", &"lying", &"caught"]:
		var want: float = strong if id == look() else 0.0
		_go(StringName(id + "_eyes"), want, fast, delta, instant)
		if instant or _since > MOUTH_LATE:
			_go(StringName(id + "_mouth"), want, fast * 0.85, delta, instant)
	_speak(delta)
	_blinks(delta)


func _go(shape: StringName, want: float, fast: float, delta: float, instant: bool) -> void:
	var now: float = want if instant else lerpf(shown(shape), want, 1.0 - exp(-fast * delta))
	_put(shape, want if absf(now - want) < 0.002 else now)


## Open and shut in an uneven rhythm, about four times a second, with small breaks. Not letter by letter: nobody has a voice in this game.
func _speak(delta: float) -> void:
	_talks_for = maxf(0.0, _talks_for - delta)
	_syllable_in -= delta
	if _talks_for <= 0.12:
		_mouth_to = 0.0
	elif _syllable_in <= 0.0:
		var is_open: bool = _mouth_to < 0.2
		_mouth_to = _rng.randf_range(0.45, 1.0) if is_open else _rng.randf_range(0.0, 0.18)
		_syllable_in = _rng.randf_range(0.09, 0.15) if is_open else (_rng.randf_range(0.07, 0.13) if _rng.randf() > 0.16 else _rng.randf_range(0.25, 0.42))
	_mouth = lerpf(_mouth, _mouth_to, 1.0 - exp(-24.0 * delta))
	_put(&"talk", _mouth if _mouth > 0.004 else 0.0)


func _blinks(delta: float) -> void:
	if is_still:
		_put(&"blink", 0.0)
		return
	_blink += delta
	_blink_in -= delta
	if _blink_in <= 0.0 and _blink > SHUTS + STAYS_SHUT + OPENS:
		_blink = 0.0
		_blink_in = 0.34 if _again > 0 else _next_blink()
		_again = maxi(0, _again - 1)
	var shut: float = 0.0
	if _blink < SHUTS:
		shut = smoothstep(0.0, SHUTS, _blink)
	elif _blink < SHUTS + STAYS_SHUT:
		shut = 1.0
	else:
		shut = 1.0 - smoothstep(SHUTS + STAYS_SHUT, SHUTS + STAYS_SHUT + OPENS, _blink)
	var all_the_way: float = 1.0
	for id: StringName in TO_SHUT:
		all_the_way += TO_SHUT[id] * shown(StringName(id + "_eyes"))
	_put(&"blink", shut * all_the_way)


func _next_blink() -> float:
	var between: Vector2 = BLINKS[look()]
	return _rng.randf_range(between.x, between.y)


func _put(shape: StringName, amount: float) -> void:
	if not _index.has(shape) or is_equal_approx(shown(shape), amount):
		return
	_shown[shape] = amount
	for head: MeshInstance3D in _heads:
		head.set_blend_shape_value(_index[shape], amount)
