class_name StandingBody
extends LivingBody
## A person who walks in, stands in front of you and talks. Every foot stays where it comes down, and the body goes over it: the hips sink and rise, turn and tilt, and the chest turns the other way.
## Whoever stands has the weight on one leg, and changes the leg after a while. Eyes first, then the head, then the chest.

## step = the length of one step in metres. sway = how far the hips go over the foot that carries them, tilt = how much higher this hip is, turn = how far the hips turn with each step (degrees), wide = from the middle to one foot.
## holds = where each hand lies on the thing in the arms, moved from the model's own place, in the hand's own space (y = along the fingers, z = off the thing), wrist = how it is turned (degrees), and how its fingers bend: see soft_hand.gd.
## swing = the arms hang, and swing so far against the legs (degrees).
## In Leah's model the fingers bend backwards, away from the book, which no finger can do. So the middle joints get about 50 degrees more, and the fingertips go around the edge of the book.
const WAYS: Dictionary[StringName, Dictionary] = {
	&"leah": { # warm and quick: she leans her head, nods while she thinks, and holds the book like something that belongs to her
		"breath": 16.0, "nod": 1.0, "head": Vector3(1.2, 0.0, -3.0), "beat": 3.2, "step": 0.55, "sway": 0.026, "tilt": 4.4, "turn": 6.0, "wide": 0.062, "change": Vector2(6.0, 11.0), "hand": "_l",
		"holds": {"_l": Vector3(0.004, 0.036, -0.010), "_r": Vector3(0.0, 0.034, 0.012)}, "wrist": {"_l": -12.0, "_r": -13.0}, "close": 0.7, "upright": Vector2(3.0, 2.0), # her model stands a little bowed. So the hips tuck in, and the back comes up
		"bend": {"_l": [Vector3(0, 8, 10), Vector3(-3, 44, 46), Vector3(-3, 50, 60), Vector3(-3, 53, 54), Vector3(-2, 40, 22)], "_r": [Vector3(0, 8, 10), Vector3(-5, 46, 46), Vector3(-4, 52, 60), Vector3(-4, 54, 54), Vector3(-3, 40, 24)]},
	},
	&"visitor": { # somebody in the hall: you only see a dark shape behind the glass, so the arms hang and swing
		"breath": 13.2, "nod": 0.2, "head": Vector3(0.0, 0.0, 1.5), "beat": 0.0, "step": 0.60, "sway": 0.030, "tilt": 4.6, "turn": 6.0, "wide": 0.070, "change": Vector2(4.0, 7.0), "hand": "_l",
		"swing": 19.0, "close": 0.6, "bend": {"_l": [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO], "_r": [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]},
	},
}
const LEGS: Array[String] = ["_l", "_r"]
const LANDS: float = -0.55 # a real foot is on the floor for 60 of 100 parts of its way, and both feet together for about 20. It comes down half a step before the body is over it,
const LEAVES: float = 0.65 # and leaves more than half a step after that

var _path: Curve3D # the way over the floor
var _gone: float = 0.0
var _full: float = 0.0
var _place := Transform3D() # where the person is now, in the same space as the way
var _walks: float = 0.0 # 1 = walks, 0 = stands
var _side: float = 1.0 # which leg carries the body: 1 = the left one
var _change_in: float = 3.5
var _nod_in: float = 3.0
var _nod: float = 99.0
var _said: float = 0.0
var _beat_in: float = 0.0
var _beat: float = 0.0
var _beat_side: float = 0.0


## Works only for a model with joints in its arms, fingers and legs. Returns null for the others.
static func for_person(who: StringName, skeleton: Skeleton3D) -> StandingBody:
	if skeleton == null or not WAYS.has(who):
		return null
	var b := StandingBody.new()
	b.name = "StandingBody"
	b._way = WAYS[who]
	if not b._take(skeleton, ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]):
		b.free()
		return null
	for eye: StringName in [&"eye_l", &"eye_r"]:
		var i: int = skeleton.find_bone(eye)
		if i != -1:
			b._bone[eye] = i
			b._rest[eye] = skeleton.get_bone_global_rest(i)
	for hand: String in LEGS:
		b._hands[hand].close = b._way.close
	b._rng.seed = 11 + String(who).length()
	return b


## The way over the floor, how many metres of it are behind this person, and where the person is now. walks: 0 = stands, 1 = in the middle of the walk.
func walk(path: Curve3D, gone: float, full: float, place: Transform3D, walks: float) -> void:
	_path = path
	_gone = gone
	_full = full
	_place = place
	_walks = walks


## Says something that takes so long. 0 = listens.
func says(seconds: float) -> void:
	talks = seconds
	_said = 0.0
	_beat_in = 0.10
	_nod = 99.0


## Where a foot is on its way: x = metres along the way, y = over the floor, z = -1..1: before 0 the toes point up, after 0 the heel does.
func _foot_on_way(leg: int, steps: float, long: float) -> Vector3:
	var n: float = roundf((steps - leg) * 0.5) * 2.0 + leg # the nearest place where this foot stands
	var off: float = steps - n
	if off >= LANDS and off <= LEAVES:
		return Vector3(clampf(n * long, 0.0, _full), 0.0, smoothstep(0.16, LEAVES, off) * smoothstep(0.0, 0.5 * long, _full - n * long))
	var from: float = n if off > 0.0 else n - 2.0
	var u: float = (steps - from - LEAVES) / (2.0 - LEAVES + LANDS)
	var a: float = clampf(from * long, 0.0, _full)
	var b: float = clampf((from + 2.0) * long, 0.0, _full)
	var far: float = clampf((b - a) / long, 0.0, 1.0)
	return Vector3(lerpf(a, b, smoothstep(0.0, 1.0, u)), 0.052 * sin(PI * u) * far, lerpf(1.0, -0.55 * far, smoothstep(0.05, 0.85, u)) * (1.0 - smoothstep(0.93, 1.0, u)))


func _move(delta: float) -> void:
	_time += delta
	talks = maxf(0.0, talks - delta)
	_said += delta
	var stands: float = 1.0 - _walks
	_small_things(delta)
	var speaks: float = _follow(&"speaks", 1.0 if talks > 0.0 else 0.0, 5.0, delta)
	var breath: float = _follow(&"full", _breathe(delta, _way.breath * lerpf(1.0, 1.25, _walks)), 9.0, delta)

	# the feet
	var many: float = maxf(1.0, roundf(_full / _way.step))
	var long: float = _full / many
	var steps: float = _gone / long if long > 0.0 else 0.0 # so many steps, 0.5 = the body is in the middle between two feet
	steps += -(1.0 - LEAVES) * (1.0 - smoothstep(0.0, 1.0, steps)) + (1.0 + LANDS) * smoothstep(many - 1.0, many, steps) # the first step starts with both feet on the floor, and the last one brings them together again
	var weight: float = _follow(&"weight", _side, 2.6, delta) * stands # -1..1: the leg that carries a standing body
	var feet: Array[Transform3D] = []
	var heels: Array[float] = []
	for leg: int in 2:
		var side: float = 1.0 if leg == 0 else -1.0
		var foot := Transform3D(Basis.IDENTITY, Vector3(side * _way.wide, 0.0, 0.0))
		var rolls: float = 0.0
		if _path != null:
			var on: Vector3 = _foot_on_way(leg, steps, long)
			var at: Vector3 = _path.sample_baked(on.x, true)
			var way: Vector3 = _path.sample_baked(minf(on.x + 0.12, _full), true) - _path.sample_baked(maxf(on.x - 0.12, 0.0), true)
			var turned: float = lerp_angle(_place.basis.get_euler().y, atan2(way.x, way.z), smoothstep(0.0, 0.4, _full - on.x))
			foot = _place.affine_inverse() * Transform3D(Basis(Vector3.UP, turned), at + Basis(Vector3.UP, turned) * Vector3(side * _way.wide, on.y, 0.0))
			rolls = on.z
		var loose: float = stands * clampf(-weight * side, 0.0, 1.0) # the leg that carries nothing stands a little to the front, with a soft knee
		foot = foot * Transform3D(Basis(Vector3.UP, side * (0.10 + 0.13 * loose)), Vector3(0.012 * side * loose, 0.0, 0.030 * loose))
		feet.append(foot)
		heels.append(rolls)

	# the hips go over the foot that carries them. This hip is higher, and the other one hangs a little
	var over: float = cos(PI * steps) * _walks + weight
	var twist: float = deg_to_rad(_way.turn) * sin(PI * steps) * _walks
	var tilt: float = deg_to_rad(_way.tilt) * (0.75 * cos(PI * steps) * _walks + weight)
	var hips := Vector3(_way.sway * (0.8 * cos(PI * steps) * _walks + 1.25 * weight), 0.0, -0.004 * absf(weight))
	var pelvis_rest: Vector3 = _rest[&"pelvis"].origin
	var up: Vector2 = _way.get("upright", Vector2.ZERO)
	var turn_hips := Basis.from_euler(Vector3(deg_to_rad(1.5 * _walks - up.x), twist, tilt))
	var hip := Transform3D(turn_hips, pelvis_rest + hips - turn_hips * pelvis_rest)
	var drop: float = 0.004
	var ankles: Array[Vector3] = []
	for leg: int in 2:
		var name: String = LEGS[leg]
		var high: float = _rest[StringName("foot" + name)].origin.y
		var roll: float = heels[leg]
		var pitch: float = deg_to_rad(38.0 * maxf(roll, 0.0) + 16.0 * minf(roll, 0.0))
		var ball: Vector3 = _rest[StringName("ball" + name)].origin - _rest[StringName("foot" + name)].origin # the heel goes up round the place where the toes bend, and that place stays on the floor
		var ankle: Vector3 = feet[leg] * (Vector3(ball.x, high + ball.y, ball.z) - Basis(Vector3.RIGHT, pitch) * ball) if pitch > 0.0 else feet[leg] * (Basis(Vector3.RIGHT, pitch) * Vector3(0.0, high, 0.03) - Vector3(0.0, 0.0, 0.03))
		ankles.append(ankle)
		var joint: Vector3 = hip * _rest[StringName("thigh" + name)].origin
		var leg_long: float = _length("thigh", "calf", name) + _length("calf", "foot", name) - 0.0015
		var flat: float = Vector2(ankle.x - joint.x, ankle.z - joint.z).length()
		drop = maxf(drop, joint.y - ankle.y - sqrt(maxf(0.0, leg_long * leg_long - flat * flat)))
	drop = _follow(&"drop", drop, 32.0, delta)
	hip.origin.y -= drop
	_put(&"pelvis", hip * _rest[&"pelvis"])
	for leg: int in 2:
		_leg(LEGS[leg], hip, ankles[leg], feet[leg].basis, heels[leg])

	# the back takes the tilt of the hips away again, and the chest turns against them
	var bounce: float = _follow(&"bounce", -drop, 13.0, delta, 0.5) + drop # the chest and the book come a little after the hips
	var lean: float = deg_to_rad(2.2 * _walks + _follow(&"lean", 2.4 * speaks, 4.5, delta) - 1.1 * breath - up.y)
	var chest: Transform3D = hip
	for i: int in 3:
		var id: StringName = SPINE[i]
		var bend := Basis.from_euler(Vector3(lean * [0.4, 0.3, 0.3][i], -twist * [0.45, 0.55, 0.75][i], -tilt * [0.75, 0.65, 0.15][i]))
		var joint: Vector3 = _rest[id].origin
		chest = chest * Transform3D(bend, joint - bend * joint)
		if i == 2:
			chest.origin.y += 0.35 * bounce + 0.0022 * breath
		_put(id, chest * _rest[id])

	# the arms hold something in front of the chest, or they hang and swing against the legs
	for hand: String in LEGS:
		var here: Transform3D = _shoulder(hand, chest, deg_to_rad(2.0 * breath + 1.2 * speaks), 0.0)
		if _way.has("swing"):
			_hang(hand, here, _follow(StringName("swing" + hand), sin(PI * steps) * _walks * (1.0 if hand == "_l" else -1.0), 9.0, delta))
			continue
		var pats: float = _follow(&"pats", maxf(0.0, _beat) / 3.2, 10.0, delta) if hand == _way.hand else 0.0 # a heavy word: the upper hand opens a little on the book
		var rest: Transform3D = _rest[StringName("hand" + hand)]
		var place: Transform3D = chest * rest * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(_way.wrist[hand] + 5.0 * pats)), _way.holds[hand] + Vector3(0.0, 0.0, 0.004 * pats))
		_arm(hand, here, place)
		var sleeve := StringName("lowerarm" + hand) # a sleeve slides a little over the wrist
		var fore: Transform3D = _skel.get_bone_global_pose(_bone[sleeve])
		_put(sleeve, Transform3D(fore.basis, fore.origin + (place.origin - fore.origin).normalized() * 0.010))
		_put(StringName("hand" + hand), place)
		var h: SoftHand = _hands[hand]
		for f: int in 5:
			h.bend[f] = _way.bend[hand][f] + Vector3(0.0, 1.2 * sin(_time * (0.41 + 0.06 * f) + f * 1.9), 0.0)
			h.lift[f] = 9.0 * pats * (1.0 - 0.18 * absf(f - 2.0)) if f > 0 else 0.0
		h.pose(place, delta)

	# the head
	var listen: Vector3 = _way.head * (1.0 - 0.6 * speaks) * stands
	var nod: float = 3.4 * sin(TAU * _nod / 0.85) * (1.0 - smoothstep(0.8, 1.7, _nod)) if _nod < 1.7 else 0.0
	var beat: float = _follow(&"beat", _beat, 11.0, delta, 0.8)
	var aside: float = _follow(&"beat_side", _beat_side, 6.0, delta)
	var drift := Vector3(0.8 * sin(_time * 0.53) + 0.3 * sin(_time * 1.27), 1.5 * sin(_time * 0.41 + 1.0), 0.8 * sin(_time * 0.33 + 2.0))
	var want: Vector3 = _look + Vector3(deg_to_rad(1.0 + listen.x + beat + nod + drift.x), deg_to_rad(aside + drift.y), deg_to_rad(listen.z + drift.z))
	var turns: Vector3 = chest.basis.get_euler()
	_head_and_eyes(chest, want, Vector3(-0.85 * turns.x, -0.9 * turns.y, -0.8 * turns.z), 8.0, delta, 0.0, deg_to_rad(drift.y + aside))


## An arm that hangs. swing: 1 = all the way to the front. Then the elbow bends more than behind the body.
func _hang(hand: String, shoulder: Transform3D, swing: float) -> void:
	var from: Vector3 = shoulder * _rest[StringName("upperarm" + hand)].origin
	var long: float = _length("upperarm", "lowerarm", hand) + _length("lowerarm", "hand", hand)
	var down := Vector3(0.10 * (1.0 if hand == "_l" else -1.0), -1.0, 0.0).normalized() * long * (0.985 - 0.035 * maxf(swing, 0.0))
	_arm(hand, shoulder, Transform3D(_rest[StringName("hand" + hand)].basis, from + Basis(Vector3.RIGHT, deg_to_rad(-_way.swing * swing - 4.0)) * down))
	var fore := StringName("lowerarm" + hand)
	_put(StringName("hand" + hand), _skel.get_bone_global_pose(_bone[fore]) * _rest[fore].affine_inverse() * _rest[StringName("hand" + hand)])


func _length(from: String, to: String, side: String) -> float:
	return _rest[StringName(from + side)].origin.distance_to(_rest[StringName(to + side)].origin)


func _leg(side: String, hip: Transform3D, ankle: Vector3, foot: Basis, rolls: float) -> void:
	var t := StringName("thigh" + side)
	var c := StringName("calf" + side)
	var a: Vector3 = _rest[t].origin
	var b: Vector3 = _rest[c].origin
	var e: Vector3 = _rest[StringName("foot" + side)].origin
	var from: Vector3 = hip * a
	var upper: float = a.distance_to(b)
	var lower: float = b.distance_to(e)
	var way: Vector3 = ankle - from
	var d: float = clampf(way.length(), 0.1, upper + lower - 0.0005)
	way = way.normalized()
	var ahead: Vector3 = (foot * Vector3(0.0, 0.0, 1.0)).lerp(hip.basis.z, 0.5)
	ahead = (ahead - way * ahead.dot(way)).normalized()
	var along: float = (upper * upper - lower * lower + d * d) / (2.0 * d)
	var knee: Vector3 = from + way * along + ahead * sqrt(maxf(0.0, upper * upper - along * along))
	_put(t, Transform3D(_turned(a, b, Vector3.BACK, from, knee, ahead) * _rest[t].basis, from))
	_put(c, Transform3D(_turned(b, e, Vector3.BACK, knee, from + way * d, ahead) * _rest[c].basis, knee))
	var pitch: float = deg_to_rad(38.0 * maxf(rolls, 0.0) + 16.0 * minf(rolls, 0.0))
	var f := StringName("foot" + side)
	var place := Transform3D(foot * Basis(Vector3.RIGHT, pitch) * _rest[f].basis, from + way * d)
	_put(f, place)
	var toes := StringName("ball" + side)
	_put(toes, Transform3D(foot * Basis(Vector3.RIGHT, pitch * 0.15) * _rest[toes].basis, place * (_rest[f].affine_inverse() * _rest[toes].origin)))


## Now and then: the other leg, a small nod while listening, a word that gets some weight.
func _small_things(delta: float) -> void:
	if delta <= 0.0:
		return
	if _walks <= 0.0:
		_change_in -= delta
	if _change_in <= 0.0:
		_change_in = _rng.randf_range(_way.change.x, _way.change.y)
		_side = -signf(_side) * _rng.randf_range(0.75, 1.0)
	_nod += delta
	if talks <= 0.0 and _walks <= 0.0:
		_nod_in -= delta * float(_way.nod)
		if _nod_in <= 0.0:
			_nod_in = _rng.randf_range(4.0, 8.0)
			_nod = 0.0
	if talks > 0.0:
		_beat_in -= delta
		if _beat_in <= 0.0: # never in a fixed rhythm
			var is_down: bool = _beat <= 0.1
			_beat_in = _rng.randf_range(0.16, 0.26) if is_down else _rng.randf_range(0.28, 0.80)
			_beat = float(_way.beat) * _rng.randf_range(0.6, 1.25) if is_down else -0.25 * float(_way.beat)
			if is_down:
				_beat_side = _rng.randf_range(-2.2, 2.2)
	else:
		_beat = 0.0
		_beat_side = 0.0
