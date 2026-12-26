class_name ClubReferee
extends Node3D

## The man who gives the calls. He shows each one with his arms, like a real referee (rule t.63), so that players who don't know
## fencing understand the French words. He looks to -z, at the strip. Now he is only a plain body. Mr. Varga's face comes later.

const Shapes := preload("res://scenes/fencing/fencing_shapes.gd")

const UPPER_ARM: float = 0.29
const FOREARM: float = 0.27

## Where his right hand is in each sign, from the floor between his feet: [to his side, up, in front]. The left hand does the same on the other side.
const SIGNS: Dictionary[StringName, Vector3] = {
	&"rest": Vector3(0.27, 0.86, 0.06),
	&"en_garde": Vector3(0.74, 1.20, 0.16), # both arms out, palms down
	&"prets": Vector3(0.66, 1.12, 0.30), # both arms out, palms up
	&"allez": Vector3(0.09, 1.14, 0.44), # both hands come together
	&"halte": Vector3(0.24, 1.76, 0.24), # one hand up
	&"award": Vector3(0.40, 1.68, 0.06), # one arm up, on the side of the person who hit
}

var _sign: StringName = &"rest"
var _side: int = 1 # for the signs with one arm: 1 = his right, -1 = his left
var _parts: Dictionary[StringName, MeshInstance3D] = {}
var _hands: Dictionary[int, Vector3] = {}
var _palm: float = 0.0 # 0 = palms down, 1 = palms up
var _cloth: StandardMaterial3D
var _sits: bool = false


func _ready() -> void:
	_cloth = StandardMaterial3D.new()
	_cloth.vertex_color_use_as_albedo = true
	_cloth.vertex_color_is_srgb = true
	_cloth.roughness = 0.9
	_make_body()
	for side: int in [1, -1]:
		_hands[side] = _place_of(&"rest", side)
	_show_arms()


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
	return to_global(Vector3(0.0, 1.62 - (0.42 if _sits else 0.0), -0.05))


func sit(is_sitting: bool) -> void:
	_sits = is_sitting


func look_at_place(_place: Vector3) -> void:
	pass


func hold_book(_is_open: bool) -> void:
	pass


func _process(delta: float) -> void:
	var speed: float = 16.0 if _sign == &"allez" or _sign == &"halte" else 9.0
	for side: int in [1, -1]:
		var one_arm: bool = _sign == &"halte" or _sign == &"award"
		var to: Vector3 = _place_of(_sign if not one_arm or side == _side else &"rest", side)
		_hands[side] = _hands[side].lerp(to, 1.0 - exp(-delta * speed))
	_palm = lerpf(_palm, 1.0 if _sign == &"prets" else 0.0, 1.0 - exp(-delta * 14.0))
	_show_arms()


func _place_of(sign_name: StringName, side: int) -> Vector3:
	var p: Vector3 = SIGNS[sign_name]
	return Vector3(p.x * float(side), p.y, -p.z)


func _show_arms() -> void:
	for side: int in [1, -1]:
		var id: String = "r" if side == 1 else "l"
		var shoulder := Vector3(0.185 * float(side), 1.385, 0.0)
		var hand: Vector3 = _hands[side]
		var elbow: Vector3 = Shapes.bend(shoulder, hand, UPPER_ARM, FOREARM, Vector3(0.35 * float(side), -1.0, 0.35))
		_parts[StringName("arm_" + id)].transform = Shapes.between(shoulder, elbow, Vector3.BACK)
		_parts[StringName("fore_" + id)].transform = Shapes.between(elbow, hand, Vector3.BACK)
		var way: Vector3 = (hand - elbow).normalized()
		var flat: Vector3 = Vector3.UP.rotated(way, PI * _palm) if absf(way.y) < 0.8 else Vector3.BACK
		_parts[StringName("hand_" + id)].transform = Shapes.between(hand, hand + way * 0.1, flat)


func _make_body() -> void:
	var vest := Color(0.22, 0.24, 0.27)
	var shirt := Color(0.68, 0.72, 0.76)
	var trousers := Color(0.23, 0.23, 0.24)
	var skin := Color(0.74, 0.63, 0.56)
	var hair := Color(0.80, 0.82, 0.84)
	_add(&"torso", Shapes.loft(Shapes.smooth([
		[0.80, 0.03, 0.03, 0.0, 0.0, trousers], [0.82, 0.13, 0.10, 0.0, 0.0, trousers], [0.92, 0.165, 0.125, 0.0, 0.0, trousers], [0.96, 0.168, 0.130, 0.0, 0.0, vest],
		[1.10, 0.170, 0.135, 0.0, -0.01, vest], [1.28, 0.185, 0.125, 0.0, 0.0, vest], [1.40, 0.165, 0.10, 0.0, 0.0, vest], [1.45, 0.09, 0.075, 0.0, 0.0, shirt],
		[1.49, 0.058, 0.058, 0.0, 0.0, shirt], [1.51, 0.05, 0.05, 0.0, -0.005, skin], [1.56, 0.05, 0.05, 0.0, -0.01, skin]]), 28))
	_add(&"head", Shapes.loft(Shapes.smooth([
		[1.52, 0.02, 0.03, 0.0, -0.03, skin], [1.54, 0.052, 0.068, 0.0, -0.025, skin], [1.60, 0.070, 0.088, 0.0, -0.015, skin], [1.67, 0.076, 0.094, 0.0, -0.008, skin],
		[1.695, 0.078, 0.096, 0.0, -0.002, hair], [1.74, 0.070, 0.086, 0.0, 0.004, hair], [1.775, 0.04, 0.05, 0.0, 0.004, hair], [1.785, 0.004, 0.005, 0.0, 0.004, hair]]), 24))
	for side: String in ["r", "l"]:
		var s: float = 1.0 if side == "r" else -1.0
		var leg: MeshInstance3D = _add(StringName("leg_" + side), Shapes.limb(0.78, [[0.0, 0.088, 0.088, 0.0, trousers], [0.45, 0.070, 0.070, 0.0, trousers], [1.0, 0.055, 0.058, 0.0, trousers]]))
		leg.transform = Shapes.between(Vector3(s * 0.085, 0.86, 0.0), Vector3(s * 0.115, 0.08, 0.02), Vector3.BACK)
		var shoe: MeshInstance3D = _add(StringName("shoe_" + side), Shapes.limb(0.20, [[0.0, 0.042, 0.050, 0.0, Color(0.10, 0.10, 0.11)], [1.0, 0.034, 0.045, 0.0, Color(0.10, 0.10, 0.11)]]))
		shoe.transform = Shapes.between(Vector3(s * 0.115, 0.045, 0.05), Vector3(s * 0.145, 0.040, -0.14), Vector3.UP)
		_add(StringName("arm_" + side), Shapes.limb(UPPER_ARM, [[0.0, 0.062, 0.062, 0.0, shirt], [1.0, 0.048, 0.048, 0.0, shirt]]))
		_add(StringName("fore_" + side), Shapes.limb(FOREARM, [[0.0, 0.048, 0.048, 0.0, shirt], [0.92, 0.036, 0.036, 0.0, shirt], [1.0, 0.030, 0.030, 0.0, skin]]))
		_add(StringName("hand_" + side), Shapes.limb(0.13, [[0.0, 0.016, 0.034, 0.0, skin], [0.4, 0.016, 0.044, 0.0, skin], [1.0, 0.010, 0.032, 0.0, skin]])) # flat, so that you see where the palm looks


func _add(id: StringName, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _cloth
	add_child(m)
	_parts[id] = m
	return m
