extends Node3D

## One fencer in white with a mask. Everything is made in code. +x is the way to the other fencer, the sword is in the right hand (+z).
## The body only shows what fencing_bout.gd says: arm first, then the front foot = a real attack. Only the arm = a fake.

const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Shapes := preload("res://scenes/fencing/fencing_shapes.gd")

## The white suit with folds, made by tools/club/make_fencer.py. Without these files you see the first, simple figure.
const MODELS: String = "res://scenes/club/models/fencer_%s.res"
const BONES: Array[StringName] = [&"torso", &"arm_r", &"fore_r", &"hand_r", &"arm_l", &"fore_l", &"hand_l", &"thigh_r", &"shin_r", &"thigh_l", &"shin_l", &"neck"]

const THIGH: float = 0.45
const SHIN: float = 0.45
const UPPER_ARM: float = 0.30
const FOREARM: float = 0.27
const BLADE: float = 0.90
const SELF_LAYER_BIT: int = 2 # what your own eyes don't see: your head and your chest
const WHITE := Color(0.90, 0.90, 0.88)
const SHADE := Color(0.72, 0.73, 0.75)

## Where the point can land, from the floor under the other fencer: [forward, up, right]. Only for the picture.
const TARGETS: Array[Vector3] = [Vector3(0.16, 1.22, 0.10), Vector3(0.13, 1.08, 0.02), Vector3(0.14, 1.30, 0.04), Vector3(0.20, 0.98, 0.04)]

var rest_only: bool = false # only for tools/club/pose_out.gd: the simple parts, without the suit
var is_you: bool = false # then your own head and chest are hidden from your own eyes
var stocking := Color(0.20, 0.27, 0.42)
var _suits: Array[MeshInstance3D] = [] # to fence: 0 and 1, to stand: 2 and 3
var stand: float = 0.0 # 0..1: stands upright and waits, the sword points to the floor
var salute: float = 0.0 # 0..1: the sword goes up to the mask
var flinch: float = 0.0 # 1 = just hit: the body gives way a little

var _parts: Dictionary[StringName, MeshInstance3D] = {}
var _bones: Skeleton3D = null
var _cloth: StandardMaterial3D
var _blade: MeshInstance3D
var _blade_mesh := ArrayMesh.new()
var _front := Vector3(Bout.FRONT_FOOT, 0.0, 0.03)
var _rear := Vector3(Bout.REAR_FOOT, 0.0, -0.06)
var _toe: float = 0.0
var _block: float = 0.0
var _caught: float = 0.0
var _hand := Vector3(0.43, 1.08, 0.15)
var _dir := Vector3(1, 0, 0)
var _time: float = 0.0
var _head := Vector3(0.05, 1.5, 0.0)


func _ready() -> void:
	_time = randf() * 9.0
	_make_materials()
	_make_body()
	if not rest_only and ResourceLoader.exists(MODELS % "suit_seen"):
		_put_on_suit()


## The place of the eyes, in the world.
func eyes() -> Vector3:
	return to_global(_head + Vector3(0.10, 0.03, 0.0))


## Where the point of the other sword should go, in the world.
func target_place(which: int, disp: float) -> Vector3:
	return to_global(TARGETS[which % TARGETS.size()] + Vector3(disp * 0.78, -0.22 * disp / Num.LUNGE_LENGTH, 0.0))


## A place on the sword arm, in the world: a straight arm is what the point meets first.
func arm_place() -> Vector3:
	return _parts[&"fore_r"].to_global(Vector3(0.0, FOREARM * 0.45, 0.0))


func tip() -> Vector3:
	return to_global(_hand + _dir * (BLADE + 0.05))


## Call it every picture. aim = where the point goes (in the world). touching = the point is on the other body now.
func show_fencer(f: Bout.Fencer, delta: float, fencing: bool, aim: Vector3, touching: bool) -> void:
	_time += delta
	var p: float = clampf(f.disp / Num.LUNGE_LENGTH, 0.0, 1.05)
	var quick: float = 1.0 - exp(-delta * 34.0)

	# --- feet ---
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
			front.x += maxf(0.86 * smoothstep(-0.10, 0.92, l) - 0.03, 0.86 * p) if flies else 0.86 * p + 0.05
			front.y = 0.15 * pow(sin(PI * clampf(l / 0.94, 0.0, 1.0)), 0.7) if flies else 0.0
			toe = 0.72 * (1.0 - smoothstep(0.55, 0.95, l)) * smoothstep(0.0, 0.10, l) if flies else 0.0
		Bout.Foot.RECOVER:
			front.x += 0.86 * p
			front.y = 0.03 * sin(PI * clampf(p, 0.0, 1.0))
	rear.x += 0.15 * smoothstep(0.4, 1.0, p)
	front = front.lerp(Vector3(0.10, 0.0, 0.10), stand)
	rear = rear.lerp(Vector3(-0.03, 0.0, -0.11), stand)
	_front = _front.lerp(front, quick)
	_rear = _rear.lerp(rear, quick)
	_toe = lerpf(_toe, toe, quick)

	# --- body ---
	var bounce: float = 0.012 * sin(_time * 7.0) * (1.0 - p) * (1.0 - stand) if f.foot == Bout.Foot.STILL and f.arm == Bout.Arm.GUARD else 0.0
	var hips := Vector3(p * 0.60, 0.80 - 0.25 * p + bounce, -0.03).lerp(Vector3(0.02, 0.945 + 0.003 * sin(_time * 1.7), 0.0), stand)
	flinch = move_toward(flinch, 0.0, delta * 2.2)
	var lean: float = 0.05 + 0.30 * p + 0.05 * f.ext - 0.17 * sin(PI * flinch)
	lean = lerpf(lean, 0.0, stand)
	var spine := Vector3(sin(lean), cos(lean), 0.0)
	var turn: float = deg_to_rad(lerpf(lerpf(48.0, 64.0, maxf(f.ext, p)), 14.0, stand))
	var chest := Vector3(cos(turn), 0.0, -sin(turn))
	var right: Vector3 = chest.cross(spine).normalized()
	chest = spine.cross(right).normalized()
	var body_basis := Basis(right, spine, -chest) # x = right side, y = up, -z = chest
	_place(&"torso", Transform3D(body_basis, hips))
	var shoulder_r: Vector3 = hips + spine * 0.455 + right * 0.165
	var shoulder_l: Vector3 = hips + spine * 0.455 - right * 0.165
	var neck: Vector3 = hips + spine * 0.52
	_head = neck + Vector3(0.045 + 0.02 * p, 0.135, 0.0)
	_place(&"mask", Transform3D(Basis(Vector3.BACK, -0.10 * p), _head))
	_place(&"bib", Transform3D(Basis(Vector3.BACK, -0.10 * p - 0.10), _head))

	# --- legs ---
	var hip_r: Vector3 = hips + right * 0.085
	var hip_l: Vector3 = hips - right * 0.085
	var ankle_r: Vector3 = _front + Vector3(-0.07, 0.085 + 0.02 * _toe, 0.0)
	var ankle_l: Vector3 = _rear + Vector3(0.0, 0.085, 0.06)
	_leg(&"r", hip_r, ankle_r, Vector3(1.0, 0.25, 0.10), Vector3(1, 0, 0.16 * stand).normalized(), _toe)
	_leg(&"l", hip_l, ankle_l, Vector3(lerpf(0.35, 0.15, p), 0.2, -1.0).lerp(Vector3(1.0, 0.2, -0.25), stand), Vector3(0.18, 0, -0.98).lerp(Vector3(0.94, 0, -0.34), stand).normalized(), 0.0)

	# --- sword arm ---
	_block = lerpf(_block, 1.0 if f.arm == Bout.Arm.BLOCK and f.arm_t < Num.BLOCK_START + Num.BLOCK_WORKS + 0.06 else 0.0, 1.0 - exp(-delta * (42.0 if f.arm == Bout.Arm.BLOCK else 12.0)))
	_caught = lerpf(_caught, 1.0 if f.arm == Bout.Arm.CAUGHT else 0.0, 1.0 - exp(-delta * (40.0 if f.arm == Bout.Arm.CAUGHT else 9.0)))
	var bent: Vector3 = shoulder_r + (Vector3(0.33, -0.11, 0.07) if is_you else Vector3(0.29, -0.17, 0.05)) # a little higher, so that you see your own hand
	var straight: Vector3 = shoulder_r + Vector3(0.605, 0.0, -0.02)
	var hand: Vector3 = bent.lerp(straight, f.ext)
	hand = hand.lerp(shoulder_r + Vector3(0.36, -0.04, -0.13), _block)
	hand = hand.lerp(shoulder_r + Vector3(0.40, 0.06, 0.13), _caught)
	hand = hand.lerp(shoulder_r + Vector3(0.13, -0.49, 0.10), stand)
	hand = hand.lerp(shoulder_r + Vector3(0.235, 0.0, -0.10) if stand > 0.5 else shoulder_r + Vector3(0.20, 0.06, -0.06), salute)
	_hand = _hand.lerp(hand, quick if f.ext < 0.99 else 1.0 - exp(-delta * 60.0))
	var aim_local: Vector3 = to_local(aim)
	var dir: Vector3 = (aim_local - _hand).normalized()
	dir = dir.lerp(Vector3(0.90, 0.36, -0.42), _block * 0.85).normalized()
	dir = dir.lerp(Vector3(0.72, 0.30, 0.62), _caught).normalized()
	dir = dir.lerp(Vector3(0.62, -0.78, 0.06), stand * (1.0 - salute)).normalized()
	dir = dir.lerp(Vector3(0.10, 1.0, 0.0), salute).normalized()
	_dir = _dir.lerp(dir, quick).normalized()
	if touching and _hand.distance_to(aim_local) < 0.86: # the arm gives way, or the blade would break
		_hand = aim_local - (aim_local - _hand).normalized() * 0.86
	var elbow: Vector3 = Shapes.bend(shoulder_r, _hand - _dir * 0.05, UPPER_ARM, FOREARM, Vector3(-0.15, -1.0, 0.45))
	_place(&"arm_r", Shapes.between(shoulder_r, elbow, Vector3.BACK))
	_place(&"fore_r", Shapes.between(elbow, _hand - _dir * 0.05, Vector3.BACK))
	_place(&"hand_r", Shapes.between(_hand - _dir * 0.05, _hand + _dir * 0.02, Vector3.UP))
	_place(&"bell", Shapes.between(_hand + _dir * 0.02, _hand + _dir * 0.10, Vector3.UP))
	_bend_blade(_hand + _dir * 0.055, aim_local, touching)

	for i: int in _suits.size():
		_suits[i].visible = (i >= 2) == (stand > 0.5)

	# --- the other arm: bent behind, long in the lunge ---
	var back_hand: Vector3 = shoulder_l + Vector3(-0.27, -0.16, -0.10).lerp(Vector3(-0.47, -0.16, -0.10), smoothstep(0.1, 0.9, p))
	back_hand = back_hand.lerp(shoulder_l + Vector3(0.055, -0.385, -0.012), stand) # on the hip
	var back_elbow: Vector3 = Shapes.bend(shoulder_l, back_hand, UPPER_ARM, FOREARM, Vector3(-0.2, -1.0, -0.5).lerp(Vector3(-0.55, -0.1, -1.0), stand))
	_place(&"arm_l", Shapes.between(shoulder_l, back_elbow, Vector3.BACK))
	_place(&"fore_l", Shapes.between(back_elbow, back_hand, Vector3.BACK))
	_place(&"hand_l", Shapes.between(back_hand, back_hand + (back_hand - back_elbow).normalized() * 0.07, Vector3.UP))


func _leg(side: StringName, hip: Vector3, ankle: Vector3, knee_to: Vector3, toes: Vector3, toe_up: float) -> void:
	var knee: Vector3 = Shapes.bend(hip, ankle, THIGH, SHIN, knee_to)
	_place(StringName("thigh_" + side), Shapes.between(hip, knee, knee_to))
	_place(StringName("shin_" + side), Shapes.between(knee, ankle, knee_to))
	var up: Vector3 = Vector3.UP
	var way: Vector3 = (toes + up * tan(toe_up)).normalized()
	up = way.cross(up.cross(way)).normalized()
	_place(StringName("shoe_" + side), Transform3D(Basis(way, up, way.cross(up)), ankle))


func _place(id: StringName, t: Transform3D) -> void:
	_parts[id].transform = t
	if _bones != null and id in BONES:
		_bones.set_bone_pose(BONES.find(id), t.orthonormalized())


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


# --- making the body ------------------------------------------------------------------------------------------

func _make_materials() -> void:
	_cloth = StandardMaterial3D.new()
	_cloth.vertex_color_use_as_albedo = true
	_cloth.vertex_color_is_srgb = true
	_cloth.roughness = 0.88
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	var folds := NoiseTexture2D.new()
	folds.width = 256
	folds.height = 256
	folds.seamless = true
	folds.as_normal_map = true
	folds.bump_strength = 5.0
	folds.noise = noise
	_cloth.normal_enabled = true
	_cloth.normal_texture = folds
	_cloth.normal_scale = 0.55
	_cloth.uv1_triplanar = true
	_cloth.uv1_scale = Vector3(1.7, 0.9, 1.7)


func _make_body() -> void:
	var w: Color = WHITE
	var g: Color = SHADE
	_add(&"torso", Shapes.loft(Shapes.smooth([
		[-0.135, 0.030, 0.045, 0.0, 0.0, w], [-0.10, 0.105, 0.095, 0.0, 0.0, w], [-0.02, 0.158, 0.118, 0.0, 0.0, w], [0.07, 0.150, 0.110, 0.0, 0.0, w],
		[0.085, 0.153, 0.113, 0.0, 0.0, g], [0.10, 0.148, 0.108, 0.0, 0.0, w], [0.20, 0.142, 0.103, 0.0, -0.004, w], [0.33, 0.163, 0.116, 0.0, -0.010, w],
		[0.41, 0.166, 0.106, 0.0, -0.004, w], [0.465, 0.135, 0.082, 0.0, 0.0, w], [0.505, 0.075, 0.066, 0.0, 0.0, w], [0.55, 0.062, 0.062, 0.0, 0.0, g], [0.565, 0.02, 0.02, 0.0, 0.0, g]]), 28), _cloth, true)
	_add(&"arm_r", Shapes.limb(UPPER_ARM, [[0.0, 0.066, 0.066, 0.0, w], [0.35, 0.061, 0.061, 0.0, w], [1.0, 0.049, 0.049, 0.0, w]]), _cloth, false)
	_add(&"arm_l", Shapes.limb(UPPER_ARM, [[0.0, 0.066, 0.066, 0.0, w], [0.35, 0.061, 0.061, 0.0, w], [1.0, 0.049, 0.049, 0.0, w]]), _cloth, true)
	var glove := Color(0.80, 0.79, 0.76)
	_add(&"fore_r", Shapes.limb(FOREARM, [[0.0, 0.050, 0.050, 0.0, w], [0.30, 0.050, 0.050, 0.0, w], [0.40, 0.046, 0.046, 0.0, w], [0.41, 0.056, 0.056, 0.0, g], [0.45, 0.056, 0.056, 0.0, glove], [1.0, 0.036, 0.036, 0.0, glove]]), _cloth, false)
	_add(&"fore_l", Shapes.limb(FOREARM, [[0.0, 0.050, 0.050, 0.0, w], [0.35, 0.047, 0.047, 0.0, w], [0.93, 0.034, 0.034, 0.0, w], [1.0, 0.034, 0.034, 0.0, g]]), _cloth, true)
	_add(&"hand_r", Shapes.limb(0.07, [[0.0, 0.040, 0.032, 0.0, glove], [1.0, 0.040, 0.034, 0.0, glove]]), _cloth, false)
	_add(&"hand_l", Shapes.limb(0.07, [[0.0, 0.034, 0.024, 0.0, SHADE], [1.0, 0.030, 0.022, 0.0, SHADE]]), _cloth, true)
	for side: String in ["r", "l"]:
		_add(StringName("thigh_" + side), Shapes.limb(THIGH, [[0.0, 0.094, 0.090, 0.0, w], [0.30, 0.088, 0.084, 0.008, w], [0.75, 0.069, 0.067, 0.004, w], [1.0, 0.060, 0.058, 0.0, w]]), _cloth, side == "l")
		_add(StringName("shin_" + side), Shapes.limb(SHIN, [[0.0, 0.060, 0.058, 0.0, w], [0.10, 0.060, 0.058, 0.0, g], [0.12, 0.055, 0.053, 0.0, stocking], [0.28, 0.057, 0.054, -0.012, stocking], [0.31, 0.057, 0.054, -0.012, w], [0.55, 0.050, 0.047, -0.008, w], [0.85, 0.037, 0.036, 0.0, w], [1.0, 0.037, 0.036, 0.0, w]]), _cloth, false)
		_add(StringName("shoe_" + side), _shoe(), _cloth, false)
	_add(&"bib", Shapes.loft(Shapes.smooth([[-0.185, 0.040, 0.040, 0.0, 0.0, w], [-0.175, 0.105, 0.100, 0.0, 0.0, w], [-0.12, 0.098, 0.095, 0.0, 0.0, w], [-0.06, 0.100, 0.098, 0.0, 0.0, w], [-0.03, 0.06, 0.06, 0.0, 0.0, w]])), _cloth, true)
	var mask := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 40
	ball.rings = 24
	var skin := ShaderMaterial.new()
	skin.shader = load("res://scenes/fencing/fencing_mask.gdshader")
	ball.material = skin
	_keep(&"mask", mask, true)
	var ball_in := MeshInstance3D.new()
	ball_in.mesh = ball
	ball_in.transform = Transform3D(Basis.from_scale(Vector3(0.128, 0.162, 0.108)), Vector3.ZERO)
	ball_in.layers = SELF_LAYER_BIT if is_you else 1
	mask.add_child(ball_in)
	_add(&"bell", Shapes.loft([[0.030, 0.0005, 0.0005, 0.0, 0.0], [0.029, 0.018, 0.018, 0.0, 0.0], [0.022, 0.038, 0.038, 0.0, 0.0], [0.010, 0.054, 0.054, 0.0, 0.0], [-0.008, 0.064, 0.064, 0.0, 0.0], [-0.026, 0.067, 0.067, 0.0, 0.0], [-0.026, 0.064, 0.064, 0.0, 0.0], [-0.006, 0.060, 0.060, 0.0, 0.0], [0.014, 0.040, 0.040, 0.0, 0.0], [0.022, 0.0005, 0.0005, 0.0, 0.0]], 28), _steel(Color(0.80, 0.82, 0.86), 0.30), false)
	_blade = MeshInstance3D.new()
	_blade.mesh = _blade_mesh
	_blade.material_override = _steel(Color(0.86, 0.88, 0.92), 0.34)
	add_child(_blade)
	var button := SphereMesh.new()
	button.radius = 0.0065
	button.height = 0.013
	_add(&"button", button, _steel(Color(0.25, 0.26, 0.28), 0.5), false)


## The simple parts stay as places to hang things on, but you only see the suit, the glove, the shoes and the mask.
func _put_on_suit() -> void:
	var cloth: ShaderMaterial = ClubParts.cotton()
	_bones = Skeleton3D.new()
	add_child(_bones)
	for b: StringName in BONES:
		_bones.add_bone(b)
	for half: String in ["suit_seen", "suit_rest", "stand_suit_seen", "stand_suit_rest"]: # one suit to fence in, one to stand in: cloth can't bend so far without ugly folds
		var m := MeshInstance3D.new()
		m.mesh = load(MODELS % half)
		m.skin = load(MODELS % ("stand_skin" if half.begins_with("stand") else "skin"))
		m.material_override = cloth
		m.custom_aabb = AABB(Vector3(-1.2, -0.1, -0.9), Vector3(3.2, 2.1, 1.8))
		if is_you and half.ends_with("suit_rest"):
			m.layers = SELF_LAYER_BIT
		_bones.add_child(m)
		m.skeleton = NodePath("..")
		_suits.append(m)
	for id: StringName in [&"torso", &"arm_r", &"fore_r", &"hand_r", &"arm_l", &"fore_l", &"thigh_r", &"shin_r", &"thigh_l", &"shin_l"]:
		_parts[id].visible = false
	_dress(&"hand_l", "hand_l", cloth)
	_dress(&"shoe_r", "shoe", cloth)
	_dress(&"shoe_l", "shoe", cloth)
	_parts[&"bib"].visible = false
	for c: Node in _parts[&"mask"].get_children():
		(c as MeshInstance3D).visible = false
	var wire: ShaderMaterial = ClubParts.wire()
	for part: Array in [["hood", cloth], ["wire", wire], ["trim", cloth]]:
		var m := MeshInstance3D.new()
		m.mesh = load(MODELS % part[0])
		m.material_override = part[1]
		m.layers = SELF_LAYER_BIT if is_you else 1
		_parts[&"mask"].add_child(m)


func _dress(id: StringName, model: String, material: Material) -> void:
	_parts[id].mesh = load(MODELS % model)
	_parts[id].material_override = material


func _add(id: StringName, mesh: Mesh, material: Material, hide_from_self: bool) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	_keep(id, m, hide_from_self)


func _keep(id: StringName, m: MeshInstance3D, hide_from_self: bool) -> void:
	if is_you and hide_from_self:
		m.layers = SELF_LAYER_BIT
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


## A flat fencing shoe with a dark sole. The dark sole shows when the front foot goes up.
func _shoe() -> ArrayMesh:
	var st := SurfaceTool.new()
	var sole := Color(0.10, 0.11, 0.13)
	var upper := Color(0.86, 0.86, 0.85)
	var rows: Array = [[-0.090, 0.001, 0.012], [-0.087, 0.022, 0.050], [-0.075, 0.034, 0.075], [-0.03, 0.040, 0.085], [0.03, 0.039, 0.070], [0.09, 0.046, 0.045], [0.14, 0.046, 0.032], [0.18, 0.036, 0.024], [0.20, 0.018, 0.014], [0.207, 0.001, 0.004]] # x, half width, height above the sole
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var shape: Array[Vector2] = [Vector2(-1, 0), Vector2(-1.04, 0.35), Vector2(-0.86, 0.75), Vector2(-0.45, 1.0), Vector2(0.0, 1.06), Vector2(0.45, 1.0), Vector2(0.86, 0.75), Vector2(1.04, 0.35), Vector2(1, 0)]
	var n: int = shape.size()
	for r: Array in rows:
		for q: Vector2 in shape:
			st.set_color(upper)
			st.add_vertex(Vector3(r[0], -0.068 + q.y * float(r[2]), q.x * float(r[1])))
	for i: int in range(rows.size() - 1):
		for s: int in range(n - 1):
			var p: int = i * n + s
			for k: int in [p, p + n, p + 1, p + 1, p + n, p + n + 1]:
				st.add_index(k)
	var base: int = rows.size() * n
	st.set_smooth_group(1)
	for r: Array in rows: # the sole: two edges and the flat under side
		for q: Vector2 in [Vector2(-1.03, 0.0), Vector2(-1.0, -0.017), Vector2(1.0, -0.017), Vector2(1.03, 0.0)]:
			st.set_color(sole)
			st.add_vertex(Vector3(float(r[0]) * 1.02, -0.068 + q.y, q.x * float(r[1]) * 1.03))
	for i: int in range(rows.size() - 1):
		for s: int in range(3):
			var p: int = base + i * 4 + s
			for k: int in [p, p + 1, p + 4, p + 1, p + 5, p + 4]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()
