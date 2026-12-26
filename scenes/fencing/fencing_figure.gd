extends Node3D

## One fencer: a real body in a jacket, breeches, long socks, shoes, a glove and a mask. +x is the way to the other fencer, the sword is in the right hand (+z).
## The body only shows what fencing_bout.gd says: arm first, then the front foot = a real attack. Only the arm = a fake.
## The clothes are in fencer_clothes.gd. This file only moves the bones.

const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Shapes := preload("res://scenes/fencing/fencing_shapes.gd")
const Rest := preload("res://scenes/fencing/fencer_rest.gd")
const Clothes := preload("res://scenes/fencing/fencer_clothes.gd")

const BLADE: float = 0.90
const SELF_LAYER_BIT: int = Clothes.SELF_LAYER_BIT

## Where the point can land, from the floor under the other fencer: [forward, up, right]. Only for the picture.
const TARGETS: Array[Vector3] = [Vector3(0.10, 1.20, 0.08), Vector3(0.09, 1.06, 0.02), Vector3(0.09, 1.27, 0.04), Vector3(0.12, 0.97, 0.03)]

var is_you: bool = false # then your own head is hidden from your own eyes
var wears: StringName = &"member": # who it is: see fencer_clothes.gd
	set(who):
		if who != wears or _clothes == null:
			wears = who
			if _clothes != null:
				_clothes.dress(who)
var stand: float = 0.0 # 0..1: stands upright and waits, the sword points to the floor
var salute: float = 0.0 # 0..1: the sword goes up to the mask
var flinch: float = 0.0 # 1 = just hit: the body gives way a little

var _bone: Dictionary[StringName, Transform3D] = {} # where every bone is now
var _parts: Dictionary[StringName, MeshInstance3D] = {}
var _clothes: Clothes = null
var _blade: MeshInstance3D
var _blade_mesh := ArrayMesh.new()
var _front := Vector3(Bout.FRONT_FOOT, 0.0, 0.03)
var _rear := Vector3(Bout.REAR_FOOT, 0.0, -0.06)
var _toe: float = 0.0
var _block: float = 0.0
var _caught: float = 0.0
var _hand := Vector3(0.40, 1.08, 0.15)
var _dir := Vector3(1, 0, 0)
var _time: float = 0.0


func _ready() -> void:
	_time = randf() * 9.0
	for id: StringName in Rest.FRAME:
		_bone[id] = Rest.FRAME[id]
	_make_sword()
	_clothes = Clothes.new()
	_clothes.put_on(self, is_you)
	_clothes.dress(wears)


## The place of the eyes, in the world.
func eyes() -> Vector3:
	return to_global(_bone[&"head"] * Vector3(0.0, 0.075, -0.10))


## Where the point of the other sword should go, in the world.
func target_place(which: int, disp: float) -> Vector3:
	return to_global(TARGETS[which % TARGETS.size()] + Vector3(disp * 0.78, -0.22 * disp / Num.LUNGE_LENGTH, 0.0))


## A place on the sword arm, in the world: a straight arm is what the point meets first.
func arm_place() -> Vector3:
	return to_global(_bone[&"lowerarm_r"] * Vector3(0.0, 0.11, 0.0))


## Where the cord comes out under the jacket, at the back, in the world.
func cord_place() -> Vector3:
	return to_global(_bone[&"pelvis"] * Vector3(-0.045, 0.055, 0.150))


func tip() -> Vector3:
	return to_global(_hand + _dir * (BLADE + 0.05))


## Call it every picture. aim = where the point goes (in the world). touching = the point is on the other body now.
func show_fencer(f: Bout.Fencer, delta: float, fencing: bool, aim: Vector3, touching: bool) -> void:
	_time += delta
	var p: float = clampf(f.disp / Num.LUNGE_LENGTH, 0.0, 1.05)
	var quick: float = 1.0 - exp(-delta * 34.0)
	flinch = move_toward(flinch, 0.0, delta * 2.2)
	_move_feet(f, p, fencing, quick)
	_move_body(f, p)
	_move_sword_arm(f, delta, quick, aim, touching)
	_move_other_arm(p)
	_clothes.move(_bone, clampf(p, 0.0, 1.0), stand, clampf(maxf(f.ext, _block * 0.4), 0.0, 1.0))


func _move_feet(f: Bout.Fencer, p: float, fencing: bool, quick: float) -> void:
	var front := Vector3(Bout.FRONT_FOOT, 0.0, 0.03)
	var rear := Vector3(Bout.REAR_FOOT, 0.0, -0.06)
	var toe: float = 0.0
	var u: float = clampf(f.foot_t / Num.STEP_TIME, 0.0, 1.0)
	match f.foot:
		Bout.Foot.FORWARD:
			var gone: float = smoothstep(0.0, 1.0, u)
			front.x += Num.STEP_FORWARD * (smoothstep(0.0, 0.62, u) - gone)
			rear.x += Num.STEP_FORWARD * (smoothstep(0.38, 1.0, u) - gone)
			front.y = 0.045 * sin(PI * clampf(u / 0.62, 0.0, 1.0))
			rear.y = 0.03 * sin(PI * clampf((u - 0.38) / 0.62, 0.0, 1.0))
			toe = 0.22 * sin(PI * clampf(u / 0.62, 0.0, 1.0))
		Bout.Foot.BACK:
			var gone: float = smoothstep(0.0, 1.0, u)
			rear.x -= Num.STEP_BACK * (smoothstep(0.0, 0.62, u) - gone)
			front.x -= Num.STEP_BACK * (smoothstep(0.38, 1.0, u) - gone)
			rear.y = 0.035 * sin(PI * clampf(u / 0.62, 0.0, 1.0))
			front.y = 0.03 * sin(PI * clampf((u - 0.38) / 0.62, 0.0, 1.0))
		Bout.Foot.LUNGE:
			var l: float = clampf(f.foot_t / f.lunge_time, 0.0, 1.0)
			var flies: bool = fencing and f.arm != Bout.Arm.CAUGHT
			front.x += maxf(0.86 * smoothstep(-0.10, 0.92, l) - 0.03, 0.86 * p) if flies else 0.86 * p
			front.y = 0.15 * pow(sin(PI * clampf(l / 0.94, 0.0, 1.0)), 0.7) if flies else 0.0
			toe = 0.72 * (1.0 - smoothstep(0.55, 0.95, l)) * smoothstep(0.0, 0.10, l) if flies else 0.0
		Bout.Foot.RECOVER:
			front.x += 0.86 * p
			front.y = 0.03 * sin(PI * clampf(p, 0.0, 1.0))
	rear.x += 0.20 * smoothstep(0.4, 1.0, p) # the back foot slides along
	front = front.lerp(Vector3(0.10, 0.0, 0.10), stand)
	rear = rear.lerp(Vector3(-0.03, 0.0, -0.11), stand)
	_front = _front.lerp(front, quick)
	_rear = _rear.lerp(rear, quick)
	_toe = lerpf(_toe, toe, quick)


func _move_body(f: Bout.Fencer, p: float) -> void:
	var still: bool = f.foot == Bout.Foot.STILL and f.arm == Bout.Arm.GUARD
	var bounce: float = 0.010 * sin(_time * 7.0) * (1.0 - p) * (1.0 - stand) if still else 0.0
	var hips := Vector3(-0.01, 0.800 + bounce, -0.02).lerp(Vector3(0.60, 0.575, -0.03), p).lerp(Vector3(0.02, 0.893 + 0.003 * sin(_time * 1.7), 0.0), stand)
	var lean: float = lerpf(0.05 + 0.13 * p + 0.04 * f.ext - 0.17 * sin(PI * flinch), 0.0, stand)
	var forward: float = maxf(f.ext, p)
	var hip_turn: float = deg_to_rad(lerpf(lerpf(40.0, 52.0, p), 12.0, stand))
	var chest_turn: float = deg_to_rad(lerpf(lerpf(44.0, 66.0, forward), 14.0, stand))
	var low: Basis = _upright(lerpf(0.02 + 0.16 * p, 0.0, stand), hip_turn)
	var high: Basis = _upright(lean, chest_turn)
	_bone[&"pelvis"] = Transform3D(low, hips)
	var last: StringName = &"pelvis"
	for i: int in 3:
		var id := StringName("spine_0%d" % (i + 1))
		_bone[id] = Transform3D(Basis(low.get_rotation_quaternion().slerp(high.get_rotation_quaternion(), [0.35, 0.70, 1.0][i])), _bone[last] * _step(last, id))
		last = id
	var head: Basis = _upright(0.02 + 0.10 * p, lerpf(6.0, 0.0, stand) * PI / 180.0)
	_bone[&"neck_01"] = Transform3D(Basis(high.get_rotation_quaternion().slerp(head.get_rotation_quaternion(), 0.5)), _bone[last] * _step(last, &"neck_01"))
	_bone[&"head"] = Transform3D(head, _bone[&"neck_01"] * _step(&"neck_01", &"head"))
	_leg(&"_r", _front + Vector3(-0.05, 0.0, 0.0), Vector3(1.0, 0.25, 0.10), Vector3(1, 0, 0.16 * stand).normalized(), _toe)
	_leg(&"_l", _rear + Vector3(0.0, 0.0, 0.05), Vector3(lerpf(0.45, 0.30, p), 0.2, -1.0).lerp(Vector3(1.0, 0.2, -0.25), stand), Vector3(0.22, 0, -0.98).lerp(Vector3(0.94, 0, -0.34), stand).normalized(), 0.0)


func _leg(side: StringName, foot: Vector3, knee_to: Vector3, toes: Vector3, toe_up: float) -> void:
	var hip: Vector3 = _bone[&"pelvis"] * _step(&"pelvis", &"thigh" + side)
	var ankle: Vector3 = foot + Vector3(0.0, Rest.JOINT[&"foot" + side].y + 0.02 * toe_up, 0.0)
	var thigh: float = Rest.long(&"thigh" + side, &"calf" + side)
	var shin: float = Rest.long(&"calf" + side, &"foot" + side)
	var knee: Vector3 = Rest.bend(hip, ankle, thigh, shin, knee_to)
	_bone[&"thigh" + side] = Rest.frame(hip, knee, knee_to)
	_bone[&"calf" + side] = Rest.frame(knee, ankle, knee_to)
	var up: Vector3 = Vector3.UP
	var way: Vector3 = (toes + up * tan(toe_up)).normalized()
	up = way.cross(up.cross(way)).normalized()
	_bone[&"foot" + side] = Transform3D(Basis(way, up, way.cross(up)), ankle)


func _move_sword_arm(f: Bout.Fencer, delta: float, quick: float, aim: Vector3, touching: bool) -> void:
	_block = lerpf(_block, 1.0 if f.arm == Bout.Arm.BLOCK and f.arm_t < Num.BLOCK_START + Num.BLOCK_WORKS + 0.06 else 0.0, 1.0 - exp(-delta * (42.0 if f.arm == Bout.Arm.BLOCK else 12.0)))
	_caught = lerpf(_caught, 1.0 if f.arm == Bout.Arm.CAUGHT else 0.0, 1.0 - exp(-delta * (40.0 if f.arm == Bout.Arm.CAUGHT else 9.0)))
	var reach: float = maxf(f.ext, _block * 0.4) * (1.0 - stand)
	var from: Vector3 = _shoulder(&"_r", Vector3(1.0, 0.25, 0.0), 0.35 * reach)
	var bent: Vector3 = from + (Vector3(0.33, -0.11, 0.07) if is_you else Vector3(0.30, -0.19, 0.04)) # a little higher, so that you see your own hand
	var hand: Vector3 = bent.lerp(from + Vector3(0.578, 0.015, 0.0), f.ext)
	hand = hand.lerp(from + Vector3(0.36, -0.13, -0.06), _block)
	hand = hand.lerp(from + Vector3(0.37, 0.06, 0.13), _caught)
	hand = hand.lerp(from + Vector3(0.12, -0.46, 0.11), stand)
	hand = hand.lerp(from + Vector3(0.235, 0.0, -0.10) if stand > 0.5 else from + Vector3(0.20, 0.06, -0.06), salute)
	_hand = _hand.lerp(hand, quick if f.ext < 0.99 else 1.0 - exp(-delta * 60.0))
	var aim_local: Vector3 = to_local(aim)
	var dir: Vector3 = (aim_local - _hand).normalized()
	dir = dir.lerp(Vector3(0.74, 0.62, -0.16), _block * 0.9).normalized()
	dir = dir.lerp(Vector3(0.72, 0.30, 0.62), _caught).normalized()
	dir = dir.lerp(Vector3(0.62, -0.78, 0.06), stand * (1.0 - salute)).normalized()
	dir = dir.lerp(Vector3(0.10, 1.0, 0.0), salute).normalized()
	_dir = _dir.lerp(dir, quick).normalized()
	if touching and _hand.distance_to(aim_local) < 0.86: # the arm gives way, or the blade would break
		_hand = aim_local - (aim_local - _hand).normalized() * 0.86
	# the hand holds the grip: the thumb is on top, and the wrist is behind it, a little higher than the blade
	var up: Vector3 = (Vector3.UP - _dir * _dir.y).normalized() if absf(_dir.y) < 0.97 else Vector3(-1, 0, 0)
	var knuckles: Vector3 = (_dir - up * 0.38).normalized()
	var wrist: Vector3 = _hand - _dir * 0.030 - knuckles * 0.070
	_arm(&"_r", from, wrist, Vector3(-0.15, -1.0, 0.45).lerp(Vector3(-1.0, -0.05, 0.35), stand * (1.0 - salute))) # where the elbow points. The sleeve must not turn around itself
	_bone[&"hand_r"] = Rest.frame(_bone[&"lowerarm_r"] * Vector3(0.0, Rest.long(&"lowerarm_r", &"hand_r"), 0.0), _hand - _dir * 0.030, _dir.cross(up) + up * 0.25)
	_bend_blade(_hand + _dir * 0.055, aim_local, touching)
	_parts[&"bell"].transform = _along(_hand + _dir * 0.02, _dir)


func _move_other_arm(p: float) -> void:
	var from: Vector3 = _shoulder(&"_l", Vector3(-1.0, 0.0, -0.3), 0.25 * p)
	var guard := Vector3(-0.345, -0.265, -0.115)
	var hand: Vector3 = from + guard.lerp(Vector3(-0.44, -0.17, -0.10), smoothstep(0.1, 0.9, p)).lerp(Vector3(0.055, -0.36, -0.03), stand) # long in the lunge, on the hip to wait
	_arm(&"_l", from, hand, Vector3(-0.45, -0.40, 0.85).lerp(Vector3(-0.90, 0.0, -0.75), stand))
	var way: Vector3 = (_bone[&"lowerarm_l"].basis.y).normalized()
	_bone[&"hand_l"] = Rest.frame(_bone[&"lowerarm_l"] * Vector3(0.0, Rest.long(&"lowerarm_l", &"hand_l"), 0.0), hand + way + Vector3(0.0, 0.25, 0.0), Vector3(0.0, 1.0, 0.0))


## The shoulder goes along when the arm reaches far.
func _shoulder(side: StringName, to: Vector3, much: float) -> Vector3:
	var chest: Transform3D = _bone[&"spine_03"]
	var from: Vector3 = chest * _step(&"spine_03", &"clavicle" + side)
	var shoulder: Vector3 = chest * _step(&"spine_03", &"upperarm" + side)
	var long: float = Rest.long(&"clavicle" + side, &"upperarm" + side)
	shoulder = from + (shoulder - from).normalized().lerp(to.normalized(), much).normalized() * long
	_bone[&"clavicle" + side] = Rest.frame(from, shoulder, chest.basis.y)
	return shoulder


func _arm(side: StringName, from: Vector3, hand: Vector3, elbow_to: Vector3) -> void:
	var upper: float = Rest.long(&"upperarm" + side, &"lowerarm" + side)
	var fore: float = Rest.long(&"lowerarm" + side, &"hand" + side)
	hand = from + (hand - from).limit_length(upper + fore - 0.003)
	var elbow: Vector3 = Rest.bend(from, hand, upper, fore, elbow_to)
	_bone[&"upperarm" + side] = Rest.frame(from, elbow, elbow_to)
	_bone[&"lowerarm" + side] = Rest.frame(elbow, hand, elbow_to)


## How a body part stands that leans forward and turns its chest to the left. -z = where the chest looks.
static func _upright(lean: float, turn: float) -> Basis:
	var up := Vector3(sin(lean), cos(lean), 0.0)
	var chest := Vector3(cos(turn), 0.0, -sin(turn))
	var right: Vector3 = chest.cross(up).normalized()
	return Basis(right, up, -up.cross(right).normalized())


static func _step(from: StringName, to: StringName) -> Vector3:
	return Rest.JOINT[to] - Rest.JOINT[from]


static func _along(from: Vector3, way: Vector3) -> Transform3D:
	return Rest.frame(from, from + way, Vector3.UP if absf(way.y) < 0.97 else Vector3.LEFT)


# --- the blade ------------------------------------------------------------------------------------------------

## A thin blade. When the point stands on a body and the hand comes nearer, the blade bends up like a real one.
func _bend_blade(from: Vector3, aim: Vector3, touching: bool) -> void:
	var end: Vector3 = from + _dir * BLADE
	var bow: float = 0.0
	if touching:
		end = aim
		var d: float = from.distance_to(end)
		if d > BLADE:
			end = from + (end - from).normalized() * BLADE
		bow = sqrt(0.375 * BLADE * maxf(0.0, BLADE - d))
	var rings: int = 16
	var sides: int = 5
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	var way: Vector3 = (end - from).normalized()
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	var top: Vector3 = side.cross(way).normalized()
	for i: int in range(rings + 1):
		var u: float = float(i) / float(rings)
		var c: Vector3 = from.lerp(end, u) + top * (sin(PI * pow(u, 1.25)) * bow - 0.012 * sin(PI * u) * (1.0 if bow <= 0.0 else 0.0))
		var r: float = lerpf(0.0075, 0.0032, u)
		for s: int in range(sides):
			var a: float = TAU * float(s) / float(sides)
			var n: Vector3 = side * cos(a) + top * sin(a)
			verts.append(c + n * r)
			normals.append(n)
	for i: int in range(rings):
		for s: int in range(sides):
			var p: int = i * sides + s
			var q: int = i * sides + (s + 1) % sides
			index.append_array([p, q, p + sides, q, q + sides, p + sides])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	_blade_mesh.clear_surfaces()
	_blade_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_parts[&"button"].transform = Transform3D(Basis.IDENTITY, end)


# --- the clothes and the sword ---------------------------------------------------------------------------------

func _make_sword() -> void:
	_add(&"bell", Shapes.loft([[0.030, 0.0005, 0.0005, 0.0, 0.0], [0.029, 0.018, 0.018, 0.0, 0.0], [0.022, 0.038, 0.038, 0.0, 0.0], [0.010, 0.054, 0.054, 0.0, 0.0], [-0.008, 0.064, 0.064, 0.0, 0.0], [-0.026, 0.067, 0.067, 0.0, 0.0], [-0.026, 0.064, 0.064, 0.0, 0.0], [-0.006, 0.060, 0.060, 0.0, 0.0], [0.014, 0.040, 0.040, 0.0, 0.0], [0.022, 0.0005, 0.0005, 0.0, 0.0]], 28), _steel(Color(0.80, 0.82, 0.86), 0.30))
	_blade = MeshInstance3D.new()
	_blade.mesh = _blade_mesh
	_blade.material_override = _steel(Color(0.86, 0.88, 0.92), 0.34)
	add_child(_blade)
	var button := SphereMesh.new()
	button.radius = 0.0065
	button.height = 0.013
	_add(&"button", button, _steel(Color(0.25, 0.26, 0.28), 0.5))


func _add(id: StringName, mesh: Mesh, material: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	add_child(m)
	_parts[id] = m


func _steel(colour: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.metallic = 0.75
	m.metallic_specular = 0.6
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
