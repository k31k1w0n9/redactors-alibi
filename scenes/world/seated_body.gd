class_name SeatedBody
extends Node
## A person who sits at a table and talks. The hands lie on the table, and the body moves over them: it breathes, leans, nods and gets a shock.
## Eyes go first, then the head, then the body. Real numbers and where they come from: look/body-movement.md in Keiki's files.
## Somebody who lies gets very still and hardly breathes. Research says so: liars don't fidget more.

## Every person has an own way. breath = breaths in a minute, nod = how often this person nods while listening, head = a small lean of the head to the side while listening (degrees), hand = which hand talks, beat = how much the head goes along with the words (degrees)
const WAYS: Dictionary[StringName, Dictionary] = {
	&"reyes": {"breath": 14.0, "nod": 0.8, "head": Vector3(1.6, 0.0, 3.0), "hand": "_l", "beat": 2.6}, # smart and a little sly: he looks up at you from a lowered head
}
## lean = from the hips, plus is towards you. turn = the body, shoulders = how much they are pulled up (all in degrees). breath and quiet: 1 = like always
const STATES: Dictionary[StringName, Dictionary] = {
	&"COMPOSED": {"lean": 0.0, "turn": 0.0, "shoulders": 0.0, "breath": 1.0, "quiet": 0.0},
	&"EVASIVE": {"lean": -1.2, "turn": 2.0, "shoulders": 0.6, "breath": 0.8, "quiet": 0.45},
	&"DECEPTION": {"lean": -3.0, "turn": 4.0, "shoulders": 1.4, "breath": 0.30, "quiet": 0.92},
	&"TRAP_SPRUNG": {"lean": -6.5, "turn": -2.0, "shoulders": 1.8, "breath": 1.5, "quiet": 0.6},
}
const SPINE: Array[StringName] = [&"spine_01", &"spine_02", &"spine_03"]
const LETTERS_A_SECOND: float = 17.0
const SHOCK_HOLDS: float = 1.3 # so long nobody breathes after a shock

var state: StringName = &"COMPOSED"
var talks: float = 0.0 # seconds that are left of this answer

var _skel: Skeleton3D
var _way: Dictionary
var _bone: Dictionary[StringName, int] = {}
var _rest: Dictionary[StringName, Transform3D] = {} # where every joint is in the quiet pose, in the skeleton's own space
var _look := Vector3.ZERO # where the head should look: the talk scene decides that
var _soft: Dictionary[StringName, SoftFollow] = {}
var _time: float = 0.0
var _air: float = 0.0
var _shock: float = 99.0 # seconds since the shock
var _said: float = 0.0 # seconds since the first word
var _nod_in: float = 2.2
var _nod: float = 99.0
var _shift_in: float = 9.0
var _shift := Vector3.ZERO # lean, tilt, side
var _beat_in: float = 0.0
var _beat: float = 0.0
var _beat_side: float = 0.0
var _hand_up: float = 0.0
var _rng := RandomNumberGenerator.new()


## Works only for a model whose jacket hangs on the arm joints. Returns null for the others.
static func for_person(who: StringName, skeleton: Skeleton3D) -> SeatedBody:
	if skeleton == null or not WAYS.has(who):
		return null
	var b := SeatedBody.new()
	b.name = "SeatedBody"
	b._skel = skeleton
	b._way = WAYS[who]
	for id: String in ["spine_01", "spine_02", "spine_03", "neck_01", "head", "eye_l", "eye_r", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"]:
		var i: int = skeleton.find_bone(id)
		if i == -1:
			b.free()
			return null
		b._bone[StringName(id)] = i
		b._rest[StringName(id)] = skeleton.get_bone_global_rest(i)
	b._rng.seed = 7
	return b


## Where the head looks, in radians. It gets there by itself, eyes first.
func look(euler: Vector3) -> void:
	_look = euler


func go_to(next: StringName, instant: bool) -> void:
	if next == &"TRAP_SPRUNG" and state != next and not instant:
		_shock = 0.0
	state = next if STATES.has(next) else &"COMPOSED"
	if instant:
		_soft.clear()
		_shock = 99.0
		_shift = Vector3.ZERO
		_nod = 99.0
		talks = 0.0
		_beat = 0.0
		_beat_side = 0.0
		_move(0.0)


## This person speaks, and the head and one hand go along with the words. 0 letters = this person listens.
func says(letters: int) -> void:
	talks = clampf(letters / LETTERS_A_SECOND, 0.8, 7.0) if letters > 0 else 0.0
	_said = 0.0
	_beat_in = 0.10
	_nod = 99.0


func _process(delta: float) -> void:
	if _skel.is_visible_in_tree():
		_move(minf(delta, 0.05))


func _follow(id: StringName, goal: float, quick: float, delta: float, round_out: float = 1.0) -> float:
	if not _soft.has(id):
		_soft[id] = SoftFollow.new()
	return _soft[id].follow(goal, quick, delta, round_out)


func _move(delta: float) -> void:
	var s: Dictionary = STATES[state]
	_time += delta
	_shock += delta
	talks = maxf(0.0, talks - delta)
	_said += delta
	var free: float = 1.0 - _follow(&"quiet", s.quiet, 5.0, delta) # how freely this person moves now
	var speaks: float = _follow(&"speaks", 1.0 if talks > 0.0 and _shock > 0.9 else 0.0, 5.0, delta)
	_small_things(delta, free)

	# the breath. In 0.4, out 0.6 of the time. After a shock it stops, and then comes one long breath out
	var hold: float = 1.0 if _shock < SHOCK_HOLDS else 0.0
	if hold == 0.0:
		_air = fposmod(_air + delta * float(_way.breath) / 60.0 * (1.5 if state == &"TRAP_SPRUNG" else 1.0), 1.0)
	elif _shock < 0.02:
		_air = 0.42 # a quick breath in
	var full: float = _follow(&"full", smoothstep(0.0, 0.40, _air) - smoothstep(0.46, 0.98, _air), 14.0 if _shock < 0.4 else 9.0, delta)
	var breath: float = full * _follow(&"breath", s.breath, 4.0, delta)

	# a shock goes from the eyes down: head, neck, shoulders, body, hands
	var jolt: float = _jolt(0.03, 0.10, 0.85)
	var up: float = _jolt(0.09, 0.13, 1.20)
	var back: float = _jolt(0.14, 0.20, 1.30)
	var pull: float = _jolt(0.20, 0.24, 1.60)

	var lean: float = deg_to_rad(_follow(&"lean", s.lean + 3.2 * speaks * (1.0 if state != &"DECEPTION" else 0.25) + _shift.x * free, 5.5 if _shock > 0.6 else 13.0, delta, 0.9) - 2.4 * back - 0.80 * breath)
	var tilt: float = deg_to_rad(_follow(&"tilt", _shift.y * free, 3.2, delta))
	var turn: float = deg_to_rad(_follow(&"turn", s.turn + 0.8 * rad_to_deg(_look.y) * 0.18, 5.0, delta))
	var side: float = _follow(&"side", _shift.z * free, 3.0, delta)

	# hips and back: the lower back bends, the chest turns
	var last := Transform3D(Basis.IDENTITY, Vector3(side, 0.0, 0.0))
	var moved: Dictionary[StringName, Transform3D] = {}
	for i: int in 3:
		var id: StringName = SPINE[i]
		var bend := Basis.from_euler(Vector3(lean * [0.55, 0.25, 0.20][i], turn * [0.20, 0.25, 0.55][i], tilt * [1.0, -0.8, -0.9][i]))
		var joint: Vector3 = _rest[id].origin
		last = last * Transform3D(bend, joint - bend * joint)
		moved[id] = last
		_put(id, last * _rest[id])

	# the shoulders go up with a breath, with a shock, and stay a little high when somebody is tense
	var tense: float = _follow(&"shoulders", s.shoulders, 6.0, delta)
	for hand: String in ["_l", "_r"]:
		var sign: float = 1.0 if hand == "_l" else -1.0
		var clavicle := StringName("clavicle" + hand)
		var lift: float = deg_to_rad(tense + 1.9 * breath + 7.0 * up + 0.5 * sign * rad_to_deg(tilt))
		var joint: Vector3 = _rest[clavicle].origin
		var raise := Basis(Vector3.BACK, sign * lift)
		var here: Transform3D = last * Transform3D(raise, joint - raise * joint)
		_put(clavicle, here * _rest[clavicle])
		_arm(hand, here, pull, delta)

	# the head: eyes first, then the head, the neck, and the body last
	var listen: Vector3 = _way.head * (1.0 - speaks) * free * (0.0 if state == &"TRAP_SPRUNG" else 1.0)
	var beat: float = _follow(&"beat", _beat, 11.0, delta, 0.8)
	var aside: float = _follow(&"beat_side", _beat_side, 6.0, delta)
	var nod: float = 2.6 * sin(TAU * _nod / 0.95) * (1.0 - smoothstep(0.9, 1.9, _nod)) if _nod < 1.9 else 0.0
	var drift := Vector3(0.7 * sin(_time * 0.53) + 0.3 * sin(_time * 1.27), 0.9 * sin(_time * 0.41 + 1.0), 0.5 * sin(_time * 0.33 + 2.0)) * free
	var want: Vector3 = _look + Vector3(deg_to_rad(listen.x + beat + nod + drift.x), deg_to_rad(aside + drift.y), deg_to_rad(listen.z + drift.z))
	var quick: float = 9.0 if _shock > 0.6 else 24.0
	var at := Vector3(_follow(&"head_x", want.x, quick * 1.2, delta, 0.85), _follow(&"head_y", want.y, quick, delta), _follow(&"head_z", want.z, quick * 0.55, delta))
	at.x -= deg_to_rad(5.0 * jolt)
	# the body leans and turns, but the eyes stay on you: the head takes most of it back
	var level := Vector3(-0.75 * lean, -0.55 * turn, 0.55 * tilt)
	var neck_turn := Basis.from_euler(at * 0.4 + level * 0.5)
	var joint_n: Vector3 = _rest[&"neck_01"].origin
	var neck: Transform3D = last * Transform3D(neck_turn, joint_n - neck_turn * joint_n)
	_put(&"neck_01", neck * _rest[&"neck_01"])
	var head_turn := Basis.from_euler(at * 0.6 + level * 0.5)
	var joint_h: Vector3 = _rest[&"head"].origin
	var head: Transform3D = neck * Transform3D(head_turn, joint_h - head_turn * joint_h)
	_put(&"head", head * _rest[&"head"])
	var eyes: float = _follow(&"eyes", _look.y, 38.0, delta) # they are there before the head, and go back a little when it comes
	for eye: StringName in [&"eye_l", &"eye_r"]:
		var place: Transform3D = head * _rest[eye]
		_put(eye, Transform3D(place.basis * Basis(Vector3.UP, _look.y * 1.6 + clampf(eyes - at.y, -0.12, 0.12) + clampf(-deg_to_rad(drift.y + aside), -0.05, 0.05)), place.origin))


## 0..1..0: starts late, is quick, and goes away slowly.
func _jolt(late: float, quick: float, slow: float) -> float:
	var t: float = _shock - late
	if t <= 0.0 or t > quick + slow * 2.5:
		return 0.0
	return smoothstep(0.0, quick, t) * (1.0 - smoothstep(quick + slow * 0.6, quick + slow * 2.5, t))


## Now and then: another way to sit, a small nod while listening, a word that gets some weight.
func _small_things(delta: float, free: float) -> void:
	if delta <= 0.0:
		return
	_shift_in -= delta * free
	if _shift_in <= 0.0:
		_shift_in = _rng.randf_range(12.0, 21.0)
		_shift = Vector3(_rng.randf_range(-1.6, 1.0), _rng.randf_range(1.0, 2.2) * (-1.0 if _shift.y > 0.0 else 1.0), 0.0)
		_shift.z = 0.006 * _shift.y
	_nod += delta
	if talks <= 0.0 and free > 0.7:
		_nod_in -= delta * float(_way.nod)
		if _nod_in <= 0.0:
			_nod_in = _rng.randf_range(6.0, 11.0)
			_nod = 0.0
	if talks > 0.0 and _shock > 1.0:
		_beat_in -= delta
		if _beat_in <= 0.0: # a word with weight: the head goes down with it and up again, never in a fixed rhythm
			var is_down: bool = _beat <= 0.1
			_beat_in = _rng.randf_range(0.16, 0.26) if is_down else _rng.randf_range(0.30, 0.85)
			_beat = float(_way.beat) * _rng.randf_range(0.6, 1.25) * maxf(free, 0.18) if is_down else -0.25 * float(_way.beat) * free
			if is_down:
				_beat_side = _rng.randf_range(-1.8, 1.8) * free
	else:
		_beat = 0.0
		_beat_side = 0.0


## The hand stays on the table. The elbow finds its place between it and the shoulder.
func _arm(hand: String, shoulder_moves: Transform3D, pull: float, delta: float) -> void:
	var u := StringName("upperarm" + hand)
	var l := StringName("lowerarm" + hand)
	var h := StringName("hand" + hand)
	var a: Vector3 = _rest[u].origin
	var b: Vector3 = _rest[l].origin
	var c: Vector3 = _rest[h].origin
	var from: Vector3 = shoulder_moves * a
	var to: Vector3 = c + Vector3(0.0, 0.0, -0.030 * pull) # a shock pulls the hands back over the table
	var wrist := Basis.IDENTITY
	if hand == _way.hand:
		var is_open: bool = talks > 0.7 and _said > 0.2 and state != &"DECEPTION" and _shock > 1.5
		var on: float = 1.0 if is_open else 0.0
		var lift: float = _follow(&"hand_up", on * (0.75 + 0.25 * sin(_said * 2.3)), 7.0, delta, 0.8)
		to += Vector3(0.012 * signf(c.x), 0.024, -0.010) * lift
		wrist = Basis.from_euler(Vector3(deg_to_rad(-7.0 * lift), 0.0, deg_to_rad(-16.0 * signf(c.x) * lift)))
	var upper: float = a.distance_to(b)
	var fore: float = b.distance_to(c)
	var way: Vector3 = to - from
	var d: float = clampf(way.length(), 0.05, upper + fore - 0.002)
	way = way.normalized()
	var along: float = (upper * upper - fore * fore + d * d) / (2.0 * d)
	var out: Vector3 = b - a - (c - a) * ((b - a).dot(c - a) / (c - a).length_squared()) # where the elbow points in the quiet pose
	var pole: Vector3 = (out - way * out.dot(way)).normalized()
	var elbow: Vector3 = from + way * along + pole * sqrt(maxf(0.0, upper * upper - along * along))
	_put(u, Transform3D(_turned(a, b, out, from, elbow, pole) * _rest[u].basis, from))
	_put(l, Transform3D(_turned(b, c, out, elbow, to, pole) * _rest[l].basis, elbow))
	_put(h, Transform3D(wrist * _rest[h].basis, to))


## The turn that brings a limb from its quiet place (a to b) to its new place.
static func _turned(a: Vector3, b: Vector3, out: Vector3, new_a: Vector3, new_b: Vector3, new_out: Vector3) -> Basis:
	return Basis.looking_at(new_b - new_a, new_out) * Basis.looking_at(b - a, out).transposed()


func _put(id: StringName, place: Transform3D) -> void:
	_skel.set_bone_global_pose(_bone[id], place)
