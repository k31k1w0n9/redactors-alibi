class_name ClubReferee
extends Node3D

## Mr. Varga, the fencing teacher. He sits on his bench, leans forward and watches, as in Keiki's picture 01. For each call he sits up and
## shows it with his arms, like a real referee (rule t.63), so that players who don't know fencing understand the French words.
## He looks to -z, at the strip. His body and his clothes are made by tools/club/people/ (make_people.sh).
##
## Who he is, only in things you can see: an old vest somebody knitted for him, a careful old hand in his book, and one glove too many.
## He can not remember the person who wore it, and he does not know why. No line may explain it.

const Rest := preload("res://scenes/club/teacher_rest.gd")
const Tools := preload("res://scenes/fencing/fencer_rest.gd") # long(), frame() and bend() work for every body
const Clothes := preload("res://scenes/fencing/fencer_clothes.gd")
const AT: String = "res://scenes/club/people/varga_"

const SEAT_HIGH: float = 0.499 # the top of the bench, from the floor
const HIPS_SIT := Vector3(0.0, SEAT_HIGH + 0.100, 0.03)
const STEP_AFTER: float = 0.11 # metres: a foot moves when it is so far from where it should be
const STEP_TIME: float = 0.30
const TURN_MOST := Vector2(0.95, 0.42) # how far he turns his head: to the side, up and down
## How far each part leans forward: the hips, three parts of the back, the neck. WATCHES is measured in Keiki's picture 01: a round back and a neck
## that goes far to the front.
const WATCHES: Array[float] = [-0.067, 0.127, 0.439, 0.538, 0.679]
const SITS_UP: Array[float] = [0.02, 0.06, 0.12, 0.18, 0.42]
const STANDS: Array[float] = [0.0, 0.02, 0.08, 0.18, 0.42]
const LOOKS_DOWN := Vector2(0.04, 0.154) # his head: when he sits up, and when he watches

## Where his right hand is in each sign, from the middle between his shoulders: [to his side, up, in front], and where the back of the hand looks.
## The left hand does the same on the other side.
# As in the pictures of the FIE rule book (technical rules, the page with the referee's hand signs): the hands are always flat and open, with the fingers together.
const SIGNS: Dictionary[StringName, Array] = {
	&"rest": [Vector3(0.262, -0.525, 0.050), Vector3(1.0, 0.0, 0.35)],
	&"en_garde": [Vector3(0.515, -0.170, 0.170), Vector3(0.0, 1.0, 0.0)], # both lower arms out to the sides, palms down
	&"prets": [Vector3(0.515, -0.170, 0.170), Vector3(0.0, -1.0, 0.0)], # the same, and the palms turn up
	&"allez": [Vector3(0.075, -0.225, 0.390), Vector3(1.0, 0.15, 0.0)], # both hands come together
	&"halte": [Vector3(0.310, 0.300, 0.050), Vector3(0.0, 0.0, -1.0)], # one hand up beside the head, the palm to the fencers
	&"award": [Vector3(0.415, 0.330, 0.000), Vector3(0.0, 0.0, -1.0)], # the upper arm out, the lower arm straight up, on the side of the person who hit. Both arms, when each one gets a point
	&"double": [Vector3(0.620, 0.000, 0.060), Vector3(0.0, -1.0, 0.0)], # both arms straight out: both were hit
}
const SIGN_SIZE: float = 1.15 # his arms are long
const ELBOW := Vector3(0.35, -1.0, 0.35) # where the elbow points: down
const ELBOW_UP := Vector3(1.0, -0.30, 0.10) # when the arm goes up: to the side, so that the arm doesn't cover his face
## When a hand turns over, the whole lower arm turns with it, as in a real arm: so much at the elbow, so much in the middle, the rest at the wrist.
const TWIST_ELBOW: float = 0.15
const TWIST_MIDDLE: float = 0.58
const TWIST_SLEEVE: float = 0.50 # and so much of the turn of the upper arm at the shoulder
## He watches: both arms lie on his legs, and the hands hang folded between the knees. For each side, from the floor: the hand, where the elbow points.
const FOLDED: Dictionary[int, Array] = {1: [Vector3(0.036, 0.650, -0.392), Vector3(1.0, -0.50, -0.10)], -1: [Vector3(-0.050, 0.634, -0.360), Vector3(-0.55, -1.0, 0.45)]}

## How he lives while he sits and stands: an old man, slow and warm. breath = breaths in a minute, change = seconds until he puts his weight somewhere else.
const BREATH: float = 12.5
const CHANGE := Vector2(7.0, 13.0)
## His body follows from the hips up: how quickly the hips, three parts of the back and the neck come along
const COMES: Array[float] = [8.5, 7.6, 6.8, 6.1, 5.2]

var life: float = 1.0 # 0 = no breath and no weight, to measure a pose
var _sign: StringName = &"rest"
var _side: int = 1 # for the signs with one arm: 1 = his right, -1 = his left, 0 = both arms
var _since: float = 0.0 # seconds since this sign began: an arm starts slowly
var _sits: bool = false
var _down: float = 0.0 # 1 = sits
var _lean: float = 0.0 # 1 = he leans forward and watches
var _free: float = 0.0 # 1 = he gives a sign: his arms are away from the body
var _open: Dictionary[int, float] = {1: 0.0, -1: 0.0} # for each hand: 0 = folded, 1 = flat and open, because it gives a sign
var _hands: Dictionary[int, Vector3] = {}
var _backs: Dictionary[int, Vector3] = {}
var _elbows: Dictionary[int, Vector3] = {}
var _place: Vector3 = Vector3.INF # what he looks at, in the world
var _book: bool = false
var _gaze := Vector2.ZERO
var _time: float = 0.0
var _speaks: float = 0.0
var _drop: float = 0.0
var _breath: float = 0.0
var _air: float = 0.3 # where this breath is, 0..1
var _weight_to: float = 0.6 # which side carries him: 1 = his right
var _change_in: float = 4.0
var _word_in: float = 0.0
var _word: float = 0.0 # a word with weight: his head goes down with it
var _soft: Dictionary[StringName, SoftFollow] = {}

var _bone: Dictionary[StringName, Transform3D] = {}
var _index: Dictionary[StringName, int] = {}
var _bones: Skeleton3D
var _head: Node3D
var _parts: Dictionary[StringName, MeshInstance3D] = {}
var _feet: Dictionary[int, Vector3] = {} # where each foot stands, in the measure of the club
var _from: Dictionary[int, Vector3] = {}
var _step: Dictionary[int, float] = {1: -1.0, -1: -1.0}


func _ready() -> void:
	_bones = Skeleton3D.new()
	add_child(_bones)
	var skin := Skin.new()
	for id: StringName in Rest.FRAME:
		_bone[id] = Rest.FRAME[id]
		_index[id] = _bones.add_bone(id)
		_bones.set_bone_rest(_index[id], Rest.FRAME[id])
		skin.add_bind(_index[id], Rest.FRAME[id].affine_inverse())
	for more: String in ["twist_r", "twist_l", "sleeve_r", "sleeve_l"]: # the middle of the lower arm, and the upper arm near the shoulder: they only turn. After all other bones, because the clothes count them
		var id := StringName(more)
		_bone[id] = Rest.FRAME[StringName(more.replace("twist", "lowerarm").replace("sleeve", "upperarm"))]
		_index[id] = _bones.add_bone(id)
		_bones.set_bone_rest(_index[id], _bone[id])
		skin.add_bind(_index[id], _bone[id].affine_inverse())
	var shirt: ShaderMaterial = Clothes.cloth(Color(0.71, 0.675, 0.622), 1.0)
	var vest: ShaderMaterial = Clothes.knit(Color(0.135, 0.132, 0.142))
	var trousers: ShaderMaterial = Clothes.cloth(Color(0.215, 0.205, 0.200), 1.0, 0.0, 0.98, 0.0)
	var skin_look: ShaderMaterial = Clothes.face()
	for row: Array in [["shirt", shirt], ["collar", shirt], ["vest", vest], ["trousers", trousers], ["hand_r", skin_look], ["hand_l", skin_look], ["shadow", shirt]]:
		var m: MeshInstance3D = _thing(_bones, row[0], row[1])
		m.skin = skin
		m.skeleton = NodePath("..")
		if row[0] == "shadow":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		elif not (row[0] as String).begins_with("hand"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head = Node3D.new()
	_head.name = "Head"
	add_child(_head)
	# the head: files made by tools/club/people/py/new_head.py. "new_face" goes down to his chest and bends with his neck.
	for id: String in ["new_face", "new_chest"]:
		var m: MeshInstance3D = _drawn(_bones, id, "new_skin" if id == "new_face" else "", 0.7, 0.4)
		(m.material_override as StandardMaterial3D).albedo_color = Color(0.845, 0.790, 0.775) # under the lamps of the hall his skin is a little darker and warmer, like his hands
		m.skin = skin
		m.skeleton = NodePath("..")
	var hair: MeshInstance3D = _drawn(_head, "new_hair", "new_hair", 0.6, 0.4)
	(hair.material_override as StandardMaterial3D).albedo_color = Color(0.84, 0.83, 0.815) # the hall is blue, his hair is grey
	hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # the shadow of the head is enough
	for id: String in ["new_eye_r", "new_eye_l"]:
		_drawn(_head, id, "new_eye", 0.12, 0.5)
	var leather: ShaderMaterial = Clothes.cloth(Color(0.125, 0.088, 0.066), 0.0, 0.0, 0.72, 0.10)
	var sole: ShaderMaterial = Clothes.cloth(Color(0.045, 0.035, 0.030), 0.0, 0.0, 0.7, 0.3)
	for side: String in ["_r", "_l"]:
		_thing(self, "shoe" + side, leather)
		TouchShadow.below(self, _thing(self, "sole" + side, sole), 0.0, 0.085, Vector3(0.95, 0.86, 0.045))
	for side: int in [1, -1]:
		_hands[side] = Vector3.INF
		_backs[side] = Vector3.UP
		_elbows[side] = Vector3(ELBOW.x * side, ELBOW.y, ELBOW.z)
	sit(_sits)


## A piece whose light and shadow are painted on, like the heads of all the other people.
func _drawn(parent: Node3D, id: String, picture: String, rough: float, gloss: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = id.to_pascal_case()
	m.mesh = load(AT + id + ".res") as Mesh
	var look := StandardMaterial3D.new()
	look.roughness = rough
	look.metallic_specular = gloss
	if picture != "":
		look.albedo_texture = load(AT + picture + ".png")
	else:
		look.vertex_color_use_as_albedo = true
		look.vertex_color_is_srgb = true
	m.material_override = look
	parent.add_child(m)
	_parts[StringName(id)] = m
	return m


func _thing(parent: Node3D, id: String, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = id.to_pascal_case()
	m.mesh = load(AT + id + ".res") as Mesh
	m.material_override = Clothes.on_person(material)
	m.layers = 1 if id == "shadow" else Clothes.PEOPLE_LAYER
	parent.add_child(m)
	_parts[StringName(id)] = m
	return m


# --- what the club asks for -----------------------------------------------------------------------------------

## sign_name is one of SIGNS. side is only for halte and award: 1 = his right, -1 = his left, 0 = both.
func show_sign(sign_name: StringName, side: int = 1) -> void:
	if _sign != sign_name or _side != side:
		_since = 0.0
	_sign = sign_name
	_side = side


func get_sign() -> StringName:
	return _sign


## The side of the referee on which this place of the world is.
func side_of(world_place: Vector3) -> int:
	return 1 if to_local(world_place).x >= 0.0 else -1


func is_sitting() -> bool:
	return _sits


## The middle of his face, in the world.
func head_place() -> Vector3:
	return to_global(_bone[&"head"] * Vector3(0.0, 0.045, -0.09))


func sit(is_down: bool) -> void:
	_sits = is_down
	_sign = &"rest"
	_feet.clear()
	_drop = 0.0
	_down = 1.0 if _sits else 0.0
	_lean = 1.0 if _sits else 0.0
	_soft.clear()
	if _bones != null:
		for side: int in [1, -1]:
			_hands[side] = Vector3.INF
		_show(0.0)


## He looks at this place until he gets another one. Vector3.INF = straight ahead.
func look_at_place(place: Vector3) -> void:
	_place = place
	_book = false


## He looks down at his book beside him.
func look_at_book(place: Vector3) -> void:
	_place = place
	_book = true


## His head moves a little while he speaks.
func speak(seconds: float) -> void:
	_speaks = seconds


# --- every picture --------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	_speaks = maxf(0.0, _speaks - delta)
	if _bones == null:
		return
	_turn_head(delta)
	if not _sits:
		_walk(delta)
	_show(delta)


func _turn_head(delta: float) -> void:
	var to := Vector2.ZERO
	if _place != Vector3.INF:
		var way: Vector3 = to_local(_place) - _bone[&"head"] * Vector3(0, 0.045, -0.02)
		to = Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	to = Vector2(clampf(to.x, -TURN_MOST.x, TURN_MOST.x), clampf(to.y, -TURN_MOST.y * (1.5 if _book else 1.0), TURN_MOST.y))
	_gaze = _gaze.lerp(to, 1.0 - exp(-delta * 5.0))


## Small steps: a foot stays where it stands until the body is too far away. Then it follows, one foot after the other.
func _walk(delta: float) -> void:
	for side: int in [1, -1]:
		var home: Vector3 = transform * _foot_home(side)
		if not _feet.has(side) or _feet[side].distance_to(home) > 0.6:
			_feet[side] = home
			_step[side] = -1.0
		if _step[side] >= 0.0:
			_step[side] += delta / STEP_TIME
			var k: float = clampf(_step[side], 0.0, 1.0)
			_feet[side] = _from[side].lerp(home, smoothstep(0.0, 1.0, k))
			_feet[side].y = home.y + 0.035 * sin(PI * k)
			if k >= 1.0:
				_step[side] = -1.0
		elif _step[-side] < 0.0 and _feet[side].distance_to(home) > STEP_AFTER:
			_from[side] = _feet[side]
			_step[side] = 0.0


func _foot_home(side: int) -> Vector3:
	var high: float = Rest.JOINT[&"foot_r"].y
	if _sits:
		return Vector3(0.100, high, -0.355) if side == 1 else Vector3(-0.130, high, -0.285)
	return Vector3(0.115 * side, high, 0.0)


func _follow(id: StringName, goal: float, quick: float, delta: float, round_out: float = 1.0) -> float:
	if not _soft.has(id):
		_soft[id] = SoftFollow.new()
	return _soft[id].follow(goal, quick, delta, round_out)


## Now and then he puts his weight on the other side. While he speaks, some words get a small nod, never in a fixed rhythm.
func _small_things(delta: float) -> void:
	_change_in -= delta
	if _change_in <= 0.0:
		_change_in = randf_range(CHANGE.x, CHANGE.y)
		_weight_to = -signf(_weight_to) * randf_range(0.7, 1.0)
	_word_in -= delta
	if _speaks <= 0.0:
		_word = 0.0
	elif _word_in <= 0.0:
		var is_down: bool = _word <= 0.0
		_word_in = randf_range(0.18, 0.30) if is_down else randf_range(0.35, 1.0)
		_word = randf_range(0.6, 1.2) if is_down else -0.2


func _show(delta: float) -> void:
	if delta > 0.0:
		_small_things(delta)
	_air = fposmod(_air + delta * BREATH / 60.0, 1.0)
	var breath: float = (smoothstep(0.0, 0.42, _air) - smoothstep(0.48, 0.98, _air)) * life # in 0.4 of the time, out 0.6
	var nod: float = 0.050 * _follow(&"word", _word, 10.0, delta, 0.8)
	var watches: bool = _sits and _sign == &"rest"
	var fast: float = 1.0 if delta <= 0.0 else 1.0 - exp(-delta * 7.0)
	_lean = lerpf(_lean, 1.0 if watches else 0.0, fast)
	_free = lerpf(_free, 0.0 if _sign == &"rest" else 1.0, fast)
	var weight: float = _follow(&"weight", _weight_to, 1.9, delta) * life
	var hips: Vector3 = HIPS_SIT if _sits else Vector3(0.0, Rest.JOINT[&"pelvis"].y - _drop, 0.0)
	hips += Vector3((0.011 if _sits else 0.026) * weight, -0.003 * absf(weight), 0.0)
	var tilt: float = (0.022 if _sits else 0.052) * weight # the hip that carries him is higher, and the shoulders go against it
	var leans: Array[float] = SITS_UP if _sits else STANDS
	var up: Array[float] = [] # the hips start, then the back, then the neck: nobody gets up like a board
	for i: int in 5:
		up.append(_follow(StringName("up%d" % i), 1.0 if watches else 0.0, COMES[i], delta, 0.85))
	var turns: float = _follow(&"turns", _gaze.x, 3.4, delta) # his chest goes a little to where he looks, but later than his head
	var last: StringName = &"pelvis"
	_bone[last] = Transform3D(Basis.from_euler(Vector3(-lerpf(leans[0], WATCHES[0], up[0]), 0.03 * turns, tilt)), hips)
	for i: int in 3:
		var id := StringName("spine_0%d" % (i + 1))
		_bone[id] = Transform3D(Basis.from_euler(Vector3(-lerpf(leans[i + 1], WATCHES[i + 1], up[i + 1]) + [0.003, 0.010, 0.020][i] * breath, [0.06, 0.11, 0.17][i] * turns, tilt * [0.35, -0.25, -0.70][i])), _bone[last] * _way(last, id))
		last = id
	var neck_leans: float = lerpf(leans[4], WATCHES[4], up[4])
	_bone[&"neck_01"] = Transform3D(Basis.from_euler(Vector3(-neck_leans + _gaze.y * 0.3, _gaze.x * 0.4, -0.25 * tilt)), _bone[last] * _way(last, &"neck_01"))
	_bone[&"head"] = Transform3D(Basis.from_euler(Vector3(_gaze.y - nod - lerpf(LOOKS_DOWN.x, LOOKS_DOWN.y, _follow(&"looks", 1.0 if watches else 0.0, 5.8, delta, 0.85)) + (0.007 * breath + 0.010 * sin(_time * 0.47)) * life, _gaze.x + 0.018 * sin(_time * 0.31 + 1.0) * life, (0.022 * sin(_time * 0.23) - 0.6 * tilt) * life)), _bone[&"neck_01"] * _way(&"neck_01", &"head"))
	_breath = breath
	_show_legs()
	_since += delta
	for side: int in [1, -1]:
		_show_arm(side, delta, watches)
	for id: StringName in _bone:
		_bones.set_bone_pose(_index[id], _bone[id])
	_head.transform = _bone[&"head"]
	for side: String in ["_r", "_l"]:
		_parts[StringName("shoe" + side)].transform = _bone[StringName("foot" + side)]
		_parts[StringName("sole" + side)].transform = _bone[StringName("foot" + side)]
	for id: StringName in _parts:
		_parts[id].set_instance_shader_parameter(&"pose", Vector3(_down, 1.0 - _down, 0.0))
		_parts[id].set_instance_shader_parameter(&"pose_arm", Vector3(_down, 1.0 - _down, 0.0) * (1.0 - _free) + Vector3(0.0, 0.0, _free))
	for id: StringName in [&"shirt", &"collar", &"vest", &"trousers"]:
		var free: float = _free if _parts[id].get_blend_shape_count() > 2 else 0.0
		for i: int in _parts[id].get_blend_shape_count(): # sit, stand, sit with the arms free
			_parts[id].set_blend_shape_value(i, [_down * (1.0 - free), 1.0 - _down, _down * free][i])


func _show_legs() -> void:
	var need: float = 0.0
	var long: float = _long(&"thigh_r", &"calf_r") + _long(&"calf_r", &"foot_r")
	for side: int in [1, -1]:
		var s: StringName = &"_r" if side == 1 else &"_l"
		var hip: Vector3 = _bone[&"pelvis"] * _way(&"pelvis", &"thigh" + s)
		var ankle: Vector3 = _foot_home(side)
		if not _sits and _feet.has(side):
			ankle = transform.affine_inverse() * _feet[side]
			var flat := Vector2(ankle.x - hip.x, ankle.z - hip.z).length()
			need = maxf(need, hip.y + _drop - ankle.y - sqrt(maxf(0.0, pow(long - 0.004, 2.0) - flat * flat)))
		var knee_to := Vector3(0.16 * side, 0.55, -1.0) if _sits else Vector3(0.10 * side, 0.0, -1.0)
		var knee: Vector3 = Tools.bend(hip, ankle, _long(&"thigh_r", &"calf_r"), _long(&"calf_r", &"foot_r"), knee_to)
		_bone[&"thigh" + s] = Tools.frame(hip, knee, knee_to)
		_bone[&"calf" + s] = Tools.frame(knee, ankle, knee_to)
		var toes: Vector3 = Vector3(0.22 * side, 0.0, -1.0).normalized()
		_bone[&"foot" + s] = Transform3D(Basis(toes, Vector3.UP, toes.cross(Vector3.UP)), ankle)
	_drop = lerpf(_drop, maxf(need, 0.0), 0.5) if need < _drop else need


func _show_arm(side: int, delta: float, watches: bool) -> void:
	var s: StringName = &"_r" if side == 1 else &"_l"
	var chest: Transform3D = _bone[&"spine_03"]
	var clavicle: Vector3 = chest * _way(&"spine_03", &"clavicle" + s)
	var shoulder: Vector3 = chest * _way(&"spine_03", &"upperarm" + s) + Vector3(0.0, -0.010, 0.020) * _lean
	shoulder.y += 0.005 * _breath + 0.022 * _follow(StringName("lifts%d" % side), smoothstep(-0.15, 0.30, _hands[side].y - shoulder.y) if _hands[side] != Vector3.INF else 0.0, 9.0, delta) # a breath lifts the shoulders a little, an arm that goes up lifts its own
	var middle: Vector3 = chest * ((_way(&"spine_03", &"upperarm_r") + _way(&"spine_03", &"upperarm_l")) * 0.5)
	var one_arm: bool = _sign == &"halte" or _sign == &"award"
	var now: StringName = _sign if not one_arm or side == _side or _side == 0 else &"rest"
	var to: Vector3
	var back: Vector3
	if watches:
		to = FOLDED[side][0]
		back = Vector3(0.70 * side, 0.45, -0.55)
	elif _sits and now == &"rest": # the hands lie on the knees
		to = Vector3(0.15 * side, 0.625, -0.36)
		back = Vector3(0.25 * side, 1.0, 0.10)
	else:
		var p: Vector3 = SIGNS[now][0] * SIGN_SIZE
		to = middle + Vector3(p.x * side, p.y, -p.z)
		back = Vector3(SIGNS[now][1].x * side, SIGNS[now][1].y, -SIGNS[now][1].z)
	_open[side] = lerpf(_open[side], 0.0 if now == &"rest" else 1.0, 1.0 if delta <= 0.0 else 1.0 - exp(-delta * 14.0))
	_parts[&"hand" + s].set_blend_shape_value(0, _open[side])
	var elbow_to: Vector3 = ELBOW_UP if now == &"halte" or now == &"award" else ELBOW
	elbow_to = FOLDED[side][1] if watches else Vector3(elbow_to.x * side, elbow_to.y, elbow_to.z)
	var speed: float = (18.0 if _sign == &"allez" or _sign == &"halte" else 10.0) * smoothstep(0.0, 0.14, _since)
	if _hands[side] == Vector3.INF or delta <= 0.0:
		_hands[side] = to
		_backs[side] = back
		_elbows[side] = elbow_to
	_elbows[side] = _elbows[side].lerp(elbow_to, 1.0 - exp(-delta * speed))
	_hands[side] = _hands[side].lerp(to, 1.0 - exp(-delta * speed))
	if _backs[side].normalized().dot(back.normalized()) < -0.4: # the hand turns over with the thumb up, like a real one
		back = Vector3(side, 0.0, 0.2)
	_backs[side] = _backs[side].normalized().lerp(back.normalized(), 1.0 - exp(-delta * speed * 0.9))
	var upper: float = _long(&"upperarm_r", &"lowerarm_r")
	var fore: float = _long(&"lowerarm_r", &"hand_r")
	var hand: Vector3 = shoulder + (_hands[side] - shoulder).limit_length(upper + fore - 0.004)
	var reach: Vector3 = (hand - shoulder).normalized()
	elbow_to = (_elbows[side] - reach * _elbows[side].dot(reach)).normalized() # across the line from the shoulder to the hand. Else the sleeve turns around when the arm goes past this direction
	var elbow: Vector3 = Tools.bend(shoulder, hand, upper, fore, elbow_to)
	_bone[&"clavicle" + s] = Tools.frame(clavicle, shoulder, chest.basis.y)
	_bone[&"upperarm" + s] = Tools.frame(shoulder, elbow, elbow_to)
	_bone[&"lowerarm" + s] = Tools.frame(elbow, hand, elbow_to)
	var way: Vector3 = (hand - elbow).normalized()
	way = way.lerp((way * 0.30 + Vector3(-0.55 * side, -0.75, -0.25)).normalized(), 1.0 - _free).normalized() if _sits else way
	_bone[&"hand" + s] = Tools.frame(hand, hand + way, _backs[side])
	_turn_along(s)


## No part of an arm turns alone: the upper arm turns along its length, and the lower arm turns with the hand. Else a wrist or a shoulder gets thin like a wrapped candy.
func _turn_along(s: StringName) -> void:
	var low: Transform3D = _bone[&"lowerarm" + s]
	var angle: float = _turned(&"lowerarm" + s, &"hand" + s) * _free # he sits still: his sleeves are made for this pose
	_bone[&"twist" + s] = Transform3D(low.basis * Basis(Vector3.UP, angle * TWIST_MIDDLE), low.origin)
	_bone[&"lowerarm" + s] = Transform3D(low.basis * Basis(Vector3.UP, angle * TWIST_ELBOW), low.origin)
	var up: Transform3D = _bone[&"upperarm" + s]
	_bone[&"sleeve" + s] = Transform3D(up.basis * Basis(Vector3.UP, -_turned(&"spine_03", &"upperarm" + s) * _free * TWIST_SLEEVE), up.origin)


## How far a bone is turned around its own length, against the quiet pose.
func _turned(from: StringName, id: StringName) -> float:
	var quiet: Basis = Rest.FRAME[from].basis.inverse() * Rest.FRAME[id].basis
	var q := Quaternion((quiet.inverse() * (_bone[from].basis.inverse() * _bone[id].basis)).orthonormalized())
	return wrapf(2.0 * atan2(q.y, q.w), -PI, PI)


static func _way(from: StringName, to: StringName) -> Vector3:
	return Rest.JOINT[to] - Rest.JOINT[from]


static func _long(from: StringName, to: StringName) -> float:
	return _way(from, to).length()
