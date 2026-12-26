class_name ClubReferee
extends Node3D

## Mr. Varga, the fencing teacher. He sits on his bench with folded hands, or he stands and gives the calls. He shows each call with his arms,
## like a real referee (rule t.63), so that players who don't know fencing understand the French words. He looks to -z, at the strip.
## His body is made by tools/club/teacher/make.py. He takes small steps when his place changes, so he can walk along with the bout.
##
## Who he is, only in things you can see: an old vest somebody knitted for him, a careful old hand in his book, and one glove too many.
## He can not remember the person who wore it, and he does not know why. No line may explain it.

const Shapes := preload("res://scenes/fencing/fencing_shapes.gd")
const MODELS: String = "res://scenes/club/models/varga_%s.res"
const PICTURES: String = "res://scenes/club/models/varga_%s.png"
const LOOK: String = "res://scenes/club/club_teacher.gdshader"

const UPPER_ARM: float = 0.29
const FOREARM: float = 0.27
const SHOULDER := Vector3(0.184, 1.372, 0.004)
const HIP := Vector3(0.090, 0.905, 0.006)
const KNEE := Vector3(0.105, 0.500, -0.012)
const ANKLE_R := Vector3(0.118, 0.095, 0.012)
const ANKLE_L := Vector3(-0.112, 0.095, 0.012)
const NECK := Vector3(0.0, 1.450, -0.012)
const NECK_SITS := Vector3(0.0, 1.043, -0.165)
const STEP_AFTER: float = 0.11 # metres: a foot moves when it is so far from where it should be
const STEP_TIME: float = 0.30
const TURN_MOST := Vector2(0.95, 0.42) # how far he turns his head: to the side, up and down

## Where his right hand is in each sign, from the floor between his feet: [to his side, up, in front], and where the back of the hand looks.
## The left hand does the same on the other side.
const SIGNS: Dictionary[StringName, Array] = {
	&"rest": [Vector3(0.262, 0.845, 0.050), Vector3(1.0, 0.0, 0.35)],
	&"en_garde": [Vector3(0.735, 1.215, 0.150), Vector3(0.0, 1.0, 0.25)], # both arms out, palms down
	&"prets": [Vector3(0.640, 1.110, 0.300), Vector3(0.1, -1.0, 0.30)], # both arms out, palms up
	&"allez": [Vector3(0.050, 1.140, 0.440), Vector3(1.0, 0.25, 0.10)], # both hands come together
	&"halte": [Vector3(0.265, 1.835, 0.210), Vector3(0.1, 0.1, -1.0)], # one hand up
	&"award": [Vector3(0.430, 1.670, 0.080), Vector3(0.3, 0.2, -1.0)], # one arm up, on the side of the person who hit
}

var _sign: StringName = &"rest"
var _side: int = 1 # for the signs with one arm: 1 = his right, -1 = his left
var _sits: bool = false
var _hands: Dictionary[int, Vector3] = {}
var _backs: Dictionary[int, Vector3] = {}
var _place: Vector3 = Vector3.INF # what he looks at, in the world
var _book: bool = false
var _gaze := Vector2.ZERO
var _time: float = 0.0
var _speaks: float = 0.0
var _drop: float = 0.0

var _sitting: Node3D
var _standing: Node3D
var _upper: Node3D # everything over the hips
var _head: Node3D
var _legs: Skeleton3D
var _arms: Dictionary[int, Skeleton3D] = {}
var _hand_parts: Dictionary[int, MeshInstance3D] = {}
var _shoes: Dictionary[int, MeshInstance3D] = {}
var _feet: Dictionary[int, Vector3] = {} # where each foot stands, in the measure of the club
var _from: Dictionary[int, Vector3] = {}
var _step: Dictionary[int, float] = {1: -1.0, -1: -1.0}


func _ready() -> void:
	var cloth: ShaderMaterial = _look(0)
	var knit: ShaderMaterial = _look(1)
	var leather: ShaderMaterial = _look(4)
	var skin: ShaderMaterial = _look(5)
	_sitting = _part(self, "Sitting")
	for id: String in ["shirt", "collar", "trousers"]:
		_thing(_sitting, "sit_" + id, cloth)
	_thing(_sitting, "sit_vest", knit)
	_thing(_sitting, "sit_shoes", leather)
	_thing(_sitting, "sit_hand_r", skin)
	_thing(_sitting, "sit_hand_l", skin)
	_standing = _part(self, "Standing")
	_upper = _part(_standing, "Upper")
	_thing(_upper, "stand_shirt", cloth)
	_thing(_upper, "stand_collar", cloth)
	_thing(_upper, "stand_vest", knit)
	_legs = Skeleton3D.new()
	_standing.add_child(_legs)
	var rest: Array[Transform3D] = [Transform3D.IDENTITY, _bone(HIP, KNEE), _bone(_left(HIP), _left(KNEE)), _bone(KNEE, ANKLE_R), _bone(_left(KNEE), ANKLE_L)]
	_dress(_legs, "stand_trousers", cloth, rest, AABB(Vector3(-0.7, -0.1, -0.7), Vector3(1.4, 1.3, 1.4)))
	for side: int in [1, -1]:
		var id: String = "r" if side == 1 else "l"
		var arm := Skeleton3D.new()
		_upper.add_child(arm)
		_arms[side] = arm
		_dress(arm, "arm_" + id, cloth, [Transform3D.IDENTITY, Transform3D(Basis.IDENTITY, Vector3(0, UPPER_ARM, 0))], AABB(Vector3(-1.0, 0.4, -1.0), Vector3(2.0, 1.7, 2.0)))
		_hand_parts[side] = _thing(_upper, "hand_" + id, skin)
		_shoes[side] = _thing(_standing, "shoe_" + id, leather)
		_hands[side] = _place_of(&"rest", side)
		_backs[side] = _back_of(&"rest", side)
	_head = _part(self, "Head")
	_thing(_head, "head", _look(2, "face"))
	_thing(_head, "hair", _look(3, "hair"))
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.022, 0.024, 0.028)
	frame.roughness = 0.32
	_thing(_head, "glasses", frame)
	var eye: ShaderMaterial = _look(6, "eye")
	_thing(_head, "eye_r", eye).position = Vector3(0.0288, 0.1340, -0.1049)
	_thing(_head, "eye_l", eye).position = Vector3(-0.0288, 0.1340, -0.1049)
	sit(_sits)


func _part(parent: Node3D, id: String) -> Node3D:
	var n := Node3D.new()
	n.name = id
	parent.add_child(n)
	return n


func _thing(parent: Node3D, id: String, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = id.to_pascal_case()
	m.mesh = load(MODELS % id) as Mesh
	m.material_override = material
	parent.add_child(m)
	return m


func _look(kind: int, picture: String = "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(LOOK) as Shader
	m.set_shader_parameter("kind", kind)
	if picture != "":
		m.set_shader_parameter("picture", load(PICTURES % picture) as Texture2D)
	return m


## Cloth that bends with its bones. rest = where the bones were when it was made.
func _dress(bones: Skeleton3D, id: String, material: Material, rest: Array[Transform3D], reach: AABB) -> void:
	var skin := Skin.new()
	for i: int in range(rest.size()):
		bones.add_bone("b%d" % i)
		skin.add_bind(i, rest[i].affine_inverse())
	var m: MeshInstance3D = _thing(bones, id, material)
	m.skin = skin
	m.skeleton = NodePath("..")
	m.custom_aabb = reach


static func _left(at: Vector3) -> Vector3:
	return Vector3(-at.x, at.y, at.z)


static func _bone(from: Vector3, to: Vector3) -> Transform3D:
	return Shapes.between(from, to, Vector3.FORWARD)


# --- what the club asks for -----------------------------------------------------------------------------------

## sign_name is one of SIGNS. side is only for halte and award: 1 = his right, -1 = his left.
func show_sign(sign_name: StringName, side: int = 1) -> void:
	_sign = sign_name
	_side = side


func get_sign() -> StringName:
	return _sign


## The side of the referee on which this place of the world is.
func side_of(world_place: Vector3) -> int:
	return 1 if to_local(world_place).x >= 0.0 else -1


## The middle of his face, in the world.
func head_place() -> Vector3:
	return to_global((NECK_SITS if _sits else NECK) + Vector3(0.0, 0.115, -0.09))


func sit(is_sitting: bool) -> void:
	_sits = is_sitting
	_sign = &"rest"
	_feet.clear()
	_drop = 0.0
	if _sitting != null:
		_sitting.visible = _sits
		_standing.visible = not _sits
		_show()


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
	var speed: float = 16.0 if _sign == &"allez" or _sign == &"halte" else 9.0
	for side: int in [1, -1]:
		var one_arm: bool = _sign == &"halte" or _sign == &"award"
		var now: StringName = _sign if not one_arm or side == _side else &"rest"
		_hands[side] = _hands[side].lerp(_place_of(now, side), 1.0 - exp(-delta * speed))
		_backs[side] = _backs[side].lerp(_back_of(now, side), 1.0 - exp(-delta * speed * 0.9))
	if _head != null:
		_turn_head(delta)
		if not _sits:
			_walk(delta)
		_show()


func _place_of(sign_name: StringName, side: int) -> Vector3:
	var p: Vector3 = SIGNS[sign_name][0]
	return Vector3(p.x * float(side), p.y, -p.z)


func _back_of(sign_name: StringName, side: int) -> Vector3:
	var p: Vector3 = SIGNS[sign_name][1]
	return Vector3(p.x * float(side), p.y, -p.z)


func _turn_head(delta: float) -> void:
	var to := Vector2.ZERO
	if _place != Vector3.INF:
		var way: Vector3 = to_local(_place) - ((NECK_SITS if _sits else NECK) + Vector3(0, 0.13, -0.05))
		to = Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	to = Vector2(clampf(to.x, -TURN_MOST.x, TURN_MOST.x), clampf(to.y, -TURN_MOST.y * (1.5 if _book else 1.0), TURN_MOST.y))
	_gaze = _gaze.lerp(to, 1.0 - exp(-delta * 5.0))


## Small steps: a foot stays where it stands until the body is too far away. Then it follows, one foot after the other.
func _walk(delta: float) -> void:
	for side: int in [1, -1]:
		var home: Vector3 = transform * (ANKLE_R if side == 1 else ANKLE_L)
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


func _show() -> void:
	if _head == null:
		return
	var breath: float = sin(_time * 1.6)
	var nod: float = 0.035 * sin(_time * 7.3) * sin(_time * 3.1) * minf(_speaks * 3.0, 1.0)
	_head.position = (NECK_SITS if _sits else NECK + Vector3(0, -_drop, 0)) + Vector3(0, 0.0012 * breath, 0)
	_head.basis = Basis.from_euler(Vector3(_gaze.y + nod - 0.05 + 0.006 * breath, _gaze.x, _gaze.x * -0.08))
	if _sits:
		return
	_show_legs()
	_upper.position.y = -_drop
	for side: int in [1, -1]:
		var shoulder := Vector3(SHOULDER.x * float(side), SHOULDER.y, SHOULDER.z)
		var hand: Vector3 = _hands[side]
		var elbow: Vector3 = Shapes.bend(shoulder, hand, UPPER_ARM, FOREARM, Vector3(0.35 * float(side), -1.0, 0.35))
		_arms[side].set_bone_pose(0, _arm_bone(shoulder, elbow))
		_arms[side].set_bone_pose(1, _arm_bone(elbow, elbow + (hand - elbow).normalized() * FOREARM))
		var way: Vector3 = (hand - elbow).normalized()
		var back: Vector3 = _backs[side]
		back = (back - way * back.dot(way)).normalized()
		_hand_parts[side].transform = Transform3D(Basis(way.cross(back), way, back), elbow + way * (FOREARM + 0.004))


static func _arm_bone(from: Vector3, to: Vector3) -> Transform3D:
	return Shapes.between(from, to, Vector3.BACK)


func _show_legs() -> void:
	var thigh: float = HIP.distance_to(KNEE)
	var shin: float = KNEE.distance_to(ANKLE_R)
	var ankles: Dictionary[int, Vector3] = {}
	var need: float = 0.0
	for side: int in [1, -1]:
		var home: Vector3 = ANKLE_R if side == 1 else ANKLE_L
		ankles[side] = transform.affine_inverse() * _feet[side] if _feet.has(side) else home
		var flat := Vector2(ankles[side].x - HIP.x * float(side), ankles[side].z - HIP.z).length()
		need = maxf(need, HIP.y - ankles[side].y - sqrt(maxf(0.0, pow(thigh + shin - 0.004, 2.0) - flat * flat)))
	_drop = lerpf(_drop, maxf(need, 0.0), 0.5) if need < _drop else need
	_legs.set_bone_pose(0, Transform3D(Basis.IDENTITY, Vector3(0, -_drop, 0)))
	for side: int in [1, -1]:
		var hip := Vector3(HIP.x * float(side), HIP.y - _drop, HIP.z)
		var knee: Vector3 = Shapes.bend(hip, ankles[side], thigh, shin, Vector3(0.10 * float(side), 0.0, -1.0))
		_legs.set_bone_pose(1 if side == 1 else 2, _bone(hip, knee))
		_legs.set_bone_pose(3 if side == 1 else 4, _bone(knee, ankles[side]))
		_shoes[side].position = ankles[side] - (ANKLE_R if side == 1 else ANKLE_L)
