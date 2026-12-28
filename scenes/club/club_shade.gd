class_name ClubShade
extends Node
## Tells the floor and the strip where the bodies are, so that they can draw the long soft shadows (club_shade.gdshaderinc).
## A person belongs to the group PEOPLE and has bones() -> Dictionary[StringName, Transform3D], in their own place.
## It also gives Low its cheap version: beams without soft edges, and shadows of only the two people on the strip.

const PEOPLE: StringName = &"club_people"
const PIECES: int = 15 # the same number as in club_shade.gdshaderinc
const MOST: int = 4
## Every piece: from a bone and a place on it, to a bone and a place on it, and how thick it is.
const BODY: Array[Array] = [
	[&"head", Vector3(0, 0.02, -0.02), &"head", Vector3(0, 0.13, -0.02), 0.110],
	[&"upperarm_l", Vector3.ZERO, &"upperarm_r", Vector3.ZERO, 0.085],
	[&"spine_02", Vector3.ZERO, &"neck_01", Vector3.ZERO, 0.125],
	[&"pelvis", Vector3.ZERO, &"spine_02", Vector3.ZERO, 0.130],
	[&"thigh_l", Vector3.ZERO, &"thigh_r", Vector3.ZERO, 0.105],
	[&"upperarm_r", Vector3.ZERO, &"lowerarm_r", Vector3.ZERO, 0.055],
	[&"upperarm_l", Vector3.ZERO, &"lowerarm_l", Vector3.ZERO, 0.055],
	[&"lowerarm_r", Vector3.ZERO, &"hand_r", Vector3(0, 0.09, 0), 0.042],
	[&"lowerarm_l", Vector3.ZERO, &"hand_l", Vector3(0, 0.12, 0), 0.040],
	[&"thigh_r", Vector3.ZERO, &"calf_r", Vector3.ZERO, 0.078],
	[&"thigh_l", Vector3.ZERO, &"calf_l", Vector3.ZERO, 0.078],
	[&"calf_r", Vector3.ZERO, &"foot_r", Vector3.ZERO, 0.052],
	[&"calf_l", Vector3.ZERO, &"foot_l", Vector3.ZERO, 0.052],
	[&"foot_r", Vector3(-0.04, -0.045, 0), &"foot_r", Vector3(0.14, -0.055, 0), 0.036],
	[&"foot_l", Vector3(-0.04, -0.045, 0), &"foot_l", Vector3(0.14, -0.055, 0), 0.036],
]

var floors: Array[ShaderMaterial] = []
var beam: ShaderMaterial

var _low: int = -1


func _ready() -> void:
	process_priority = 90 # after everybody has moved


func _process(_delta: float) -> void:
	var hall: Node3D = get_parent()
	if not hall.is_visible_in_tree():
		return
	var panel: Node = get_node_or_null(^"/root/SpeedPanel") # some checks run without it
	var low: int = int(panel != null and bool(panel.get(&"low_quality")))
	if low != _low:
		_low = low
		beam.set_shader_parameter("fine", 1 if low else 3)
	var to_hall: Transform3D = hall.global_transform.affine_inverse()
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	a.resize(MOST * PIECES)
	b.resize(MOST * PIECES)
	var balls := PackedVector4Array()
	balls.resize(MOST)
	var n: int = 0
	var here: Array = get_tree().get_nodes_in_group(PEOPLE).filter(func(who: Node3D) -> bool: return who.is_visible_in_tree())
	here.sort_custom(func(p: Node3D, q: Node3D) -> bool: return absf((to_hall * p.global_position).z) < absf((to_hall * q.global_position).z)) # the two on the strip come first
	for who: Node3D in here.slice(0, 2 if low else MOST):
		var at: Transform3D = to_hall * who.global_transform
		var bones: Dictionary = who.call(&"bones")
		var middle: Vector3 = at * (bones[&"pelvis"] as Transform3D).origin
		var far: float = 0.0
		for i: int in PIECES:
			var piece: Array = BODY[i]
			var p: Vector3 = at * ((bones[piece[0]] as Transform3D) * (piece[1] as Vector3))
			var q: Vector3 = at * ((bones[piece[2]] as Transform3D) * (piece[3] as Vector3))
			var r: float = piece[4]
			a[n * PIECES + i] = Vector4(p.x, p.y, p.z, r)
			b[n * PIECES + i] = Vector4(q.x, q.y, q.z, r)
			far = maxf(far, maxf(p.distance_to(middle), q.distance_to(middle)) + r)
		balls[n] = Vector4(middle.x, middle.y, middle.z, far)
		n += 1
	for m: ShaderMaterial in floors:
		m.set_shader_parameter("piece_a", a)
		m.set_shader_parameter("piece_b", b)
		m.set_shader_parameter("person", balls)
