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
const TARGETS: Array[Vector3] = [Vector3(0.10, 1.25, 0.08), Vector3(0.09, 1.11, 0.02), Vector3(0.09, 1.32, 0.04), Vector3(0.12, 1.02, 0.03)]

## A shoe that stands on the floor stays there. It only moves through the air, to its next place. All places are on the strip, so a body that moves never pulls a shoe along.
class Shoe extends RefCounted:
	var at := Vector3.ZERO
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var t: float = 1.0 # 0..1 = on its way, 1 = it stands
	var time: float = 0.2
	var lift: float = 0.03
	var kick: bool = false # the front foot of an attack: it goes at once and stays high
	var walks: bool = false # a free step on the way back

	func go(where: Vector3, how_long: float, how_high: float, is_kick: bool = false) -> void:
		from = at
		to = where
		t = 0.0
		time = maxf(how_long, 0.02)
		lift = how_high
		kick = is_kick
		walks = false

	func put(where: Vector3) -> void:
		at = where
		to = where
		t = 1.0

	## The place where it comes down can change a little while it is in the air.
	func turn_to(where: Vector3, delta: float) -> void:
		to = to.move_toward(where, delta * 4.0 * (1.0 - t))

	func stands() -> bool:
		return t >= 1.0

	func move(delta: float) -> void:
		if t >= 1.0:
			return
		t = minf(1.0, t + delta / time)
		var k: float = (smoothstep(-0.10, 0.98, t) - 0.024) / 0.976 if kick else smoothstep(0.0, 1.0, t)
		at = from.lerp(to, clampf(k, 0.0, 1.0))
		at.y = from.y * (1.0 - t) + lift * pow(sin(PI * t), 0.7 if kick else 1.0)


var is_you: bool = false # then your own head is hidden from your own eyes
var wears: StringName = &"member": # who it is: see fencer_clothes.gd
	set(who):
		if who != wears or _clothes == null:
			wears = who
			if _clothes != null:
				_put_on()
var stand: float = 0.0 # 0..1: stands upright and waits, the sword points to the floor
var salute: float = 0.0 # 0..1: the sword goes up to the mask
var flinch: float = 0.0 # 1 = just hit: the body gives way a little
var rest: float = 0.0 # 0..1: between two touches the legs are nearly straight, and the sword hangs a little

var _joint: Dictionary = {} # the joints of this body in the quiet pose
var _bone: Dictionary[StringName, Transform3D] = {} # where every bone is now
var _parts: Dictionary[StringName, MeshInstance3D] = {}
var _clothes: Clothes = null
var _blade: MeshInstance3D
var _blade_mesh := ArrayMesh.new()
var _front := Shoe.new()
var _rear := Shoe.new()
var _own: float = INF # where the body was in the last picture
var _speed: float = 0.0
var _far: float = 0.0 # how far the body is in the lunge, without jumps
var _foot_was: int = -1
var _foot_t_was: float = 0.0
var _second: bool = false # the second foot of this step went
var _toe: float = 0.0
var _block: float = 0.0
var _caught: float = 0.0
var _press: float = 0.0 # 0..1: the point stands on the other body, and the blade bends
var _hand := Vector3(0.40, 1.08, 0.15)
var _dir := Vector3(1, 0, 0)
var _time: float = 0.0


func _ready() -> void:
	_time = randf() * 9.0
	_make_sword()
	_put_on()


## The body and the clothes of this person. Hale and Sterling don't have the same body.
func _put_on() -> void:
	var body: StringName = Clothes.WEARS[wears].body
	if _clothes == null or _clothes.body != body:
		if _clothes != null:
			_clothes.take_off()
		_joint = Clothes.BODIES[body].rest.JOINT
		_bone = Clothes.BODIES[body].rest.FRAME.duplicate()
		_clothes = Clothes.new()
		_clothes.put_on(self, is_you, body)
	_clothes.dress(wears)


func _long(from: StringName, to: StringName) -> float:
	return (_joint[to] as Vector3).distance_to(_joint[from])


## The place of the eyes, in the world.
func eyes() -> Vector3:
	return to_global(_bone[&"head"] * Vector3(0.0, 0.075, -0.10))


## Where the point of the other sword should go, in the world.
func target_place(which: int, disp: float) -> Vector3:
	return to_global(TARGETS[which % TARGETS.size()] + Vector3(disp * 0.78, -0.22 * disp / Num.LUNGE_LENGTH, 0.0))


## A place on the sword arm, in the world: a straight arm is what the point meets first.
func arm_place() -> Vector3:
	return to_global(_bone[&"lowerarm_r"] * Vector3(0.0, 0.11, 0.0))


## Where the cord comes out under the edge of the jacket, at the back, in the world.
func cord_place() -> Vector3:
	return to_global(_bone[&"pelvis"] * Vector3(-0.070, 0.108, 0.114))


func tip() -> Vector3:
	return to_global(_hand + _dir * (BLADE + 0.05))


## Call it every picture. aim = where the point goes (in the world). touching = the point is on the other body now.
func show_fencer(f: Bout.Fencer, delta: float, fencing: bool, aim: Vector3, touching: bool) -> void:
	_time += delta
	_far = move_toward(_far, clampf(f.disp / Num.LUNGE_LENGTH, 0.0, 1.05), delta * 5.5) # two bodies that push each other away do it in one moment. Here it takes a little longer
	var p: float = _far
	var quick: float = 1.0 - exp(-delta * 34.0)
	flinch = move_toward(flinch, 0.0, delta * 2.2)
	_move_feet(f, p, fencing, delta, quick)
	_move_body(f, p)
	_move_sword_arm(f, delta, quick, aim, touching)
	_move_other_arm(p)
	_clothes.move(_bone, clampf(p, 0.0, 1.0), stand, clampf(maxf(f.ext, _block * 0.4), 0.0, 1.0))


## Where the two feet belong. The step, the attack and the way back move them there through the air.
func _move_feet(f: Bout.Fencer, p: float, fencing: bool, delta: float, quick: float) -> void:
	var front := Vector3(Bout.FRONT_FOOT, 0.0, 0.03).lerp(Vector3(0.20, 0.0, 0.04), rest).lerp(Vector3(0.10, 0.0, 0.10), stand)
	var rear := Vector3(Bout.REAR_FOOT - 0.04, 0.0, -0.06).lerp(Vector3(-0.17, 0.0, -0.08), rest).lerp(Vector3(-0.03, 0.0, -0.11), stand)
	var body := Vector3(f.own, 0.0, 0.0)
	if absf(f.own - _own) > 0.45: # somebody was put to another place
		_front.put(body + front)
		_rear.put(body + rear)
		_speed = 0.0
	elif delta > 0.001:
		_speed = lerpf(_speed, (f.own - _own) / delta, 1.0 - exp(-delta * 18.0)) if absf(f.own - _own) > 0.00001 else 0.0
	_own = f.own
	var is_new: bool = f.foot != _foot_was or f.foot_t < _foot_t_was
	_foot_was = f.foot
	_foot_t_was = f.foot_t
	var toe: float = 0.0
	var u: float = clampf(f.foot_t / Num.STEP_TIME, 0.0, 1.0)
	var part: float = 0.62 * Num.STEP_TIME # so long one foot is in the air. The two overlap a little
	match f.foot:
		Bout.Foot.FORWARD, Bout.Foot.BACK:
			var is_back: bool = f.foot == Bout.Foot.BACK
			var end: Vector3 = body + Vector3((-Num.STEP_BACK if is_back else Num.STEP_FORWARD) * (1.0 - smoothstep(0.0, 1.0, u)), 0.0, 0.0)
			var first: Shoe = _rear if is_back else _front
			var last: Shoe = _front if is_back else _rear
			if is_new:
				_second = false
				first.go(end + (rear if is_back else front), part, 0.035 if is_back else 0.045)
			if not _second and u >= 0.38:
				_second = true
				last.go(end + (front if is_back else rear), part, 0.03)
			first.turn_to(end + (rear if is_back else front), delta)
			if _second:
				last.turn_to(end + (front if is_back else rear), delta)
			if not is_back and not _front.stands():
				toe = 0.22 * sin(PI * _front.t)
		Bout.Foot.LUNGE:
			var land: Vector3 = body + front + Vector3(0.86, 0.0, 0.0)
			if fencing and f.arm != Bout.Arm.CAUGHT:
				if is_new:
					_front.go(land, f.lunge_time * 0.94, 0.15, true)
				if not _front.stands():
					toe = 0.72 * (1.0 - smoothstep(0.55, 0.95, _front.t)) * smoothstep(0.0, 0.10, _front.t)
			elif _front.kick and not _front.stands(): # blocked, or somebody hit: the foot comes down where it is
				_front.go(Vector3(maxf(_front.at.x, f.own + front.x + 0.86 * p), 0.0, front.z), 0.10, 0.0)
			elif _front.stands() and p < 0.97 and _front.at.x > f.own + front.x + 0.86 * p + 0.06: # after a hit the body comes up again
				_front.go(body + front, maxf(0.20, 0.44 * p), 0.045)
			elif not _front.stands():
				_front.turn_to(body + front, delta)
			if _rear.stands() and _front.kick: # the back foot rolls along at the end of a long attack
				_rear.at.x = maxf(_rear.at.x, move_toward(_rear.at.x, f.own + rear.x + 0.16 * smoothstep(0.4, 1.0, p), delta * 1.2))
		Bout.Foot.RECOVER:
			var all: float = Num.RECOVER_TIME * clampf(f.disp_from / Num.LUNGE_LENGTH, 0.35, 1.0)
			if is_new:
				_front.go(body + front, 0.84 * all, 0.045)
				_second = false
			elif not _second and f.foot_t > 0.58 * all:
				_second = true
				if absf(_rear.at.x - f.own - rear.x) > 0.03:
					_rear.go(body + rear, 0.42 * all, 0.025)
		_:
			var time: float = lerpf(0.20, 0.15, clampf(absf(_speed) / 3.0, 0.0, 1.0))
			for shoe: Shoe in [_front, _rear]:
				if not shoe.stands(): # a free step comes down where the body will be then
					var ahead: float = _speed * ((1.0 - shoe.t) * shoe.time + time * 0.45) if shoe.walks else 0.0
					shoe.turn_to(body + (front if shoe == _front else rear) + Vector3(ahead, 0.0, 0.0), delta)
			if _front.stands() and _rear.stands():
				var a: float = (body + front).distance_to(_front.at)
				var b: float = (body + rear).distance_to(_rear.at)
				if maxf(a, b) > 0.03 + 0.4 * absf(_speed) * time:
					var next: Shoe = _front if a > b else _rear
					next.go(body + (front if a > b else rear) + Vector3(_speed * time * 1.45, 0.0, 0.0), time, 0.03 + 0.012 * absf(_speed))
					next.walks = true
	_front.move(delta)
	_rear.move(delta)
	_toe = lerpf(_toe, toe, quick)


func _move_body(f: Bout.Fencer, p: float) -> void:
	var still: bool = f.foot == Bout.Foot.STILL and f.arm == Bout.Arm.GUARD
	var bounce: float = 0.010 * sin(_time * 7.0) * (1.0 - p) * (1.0 - stand) if still else 0.0
	var step: float = 0.012 * absf(sin(PI * _front.t) - sin(PI * _rear.t)) * rest # each step moves the hips a little
	var hips := Vector3(-0.01, 0.850 + bounce, -0.02).lerp(Vector3(0.0, 0.925 + step, -0.02), rest).lerp(Vector3(0.60, 0.605, -0.03), p).lerp(Vector3(0.02, 0.976 + 0.003 * sin(_time * 1.7), 0.0), stand)
	var lean: float = lerpf(0.05 * (1.0 - rest) + 0.17 * p + 0.04 * f.ext - 0.17 * sin(PI * flinch), 0.0, stand)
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
	var head: Basis = _upright(0.02 + 0.10 * p, lerpf(6.0 - 16.0 * p, 0.0, stand) * PI / 180.0)
	_bone[&"neck_01"] = Transform3D(Basis(high.get_rotation_quaternion().slerp(head.get_rotation_quaternion(), 0.5)), _bone[last] * _step(last, &"neck_01"))
	_bone[&"head"] = Transform3D(head, _bone[&"neck_01"] * _step(&"neck_01", &"head"))
	_leg(&"_r", _front.at - Vector3(f.own + 0.05, 0.0, 0.0), Vector3(1.0, 0.25, 0.10), Vector3(1, 0, 0.16 * stand).normalized(), _toe)
	_leg(&"_l", _rear.at - Vector3(f.own, 0.0, -0.05), Vector3(lerpf(0.45, 0.30, p), 0.2, -1.0).lerp(Vector3(1.0, 0.2, -0.25), stand), Vector3(0.22, 0, -0.98).lerp(Vector3(0.94, 0, -0.34), stand).normalized(), 0.0)


func _leg(side: StringName, foot: Vector3, knee_to: Vector3, toes: Vector3, toe_up: float) -> void:
	var hip: Vector3 = _bone[&"pelvis"] * _step(&"pelvis", &"thigh" + side)
	var ankle: Vector3 = foot + Vector3(0.0, _joint[&"foot" + side].y + 0.02 * toe_up, 0.0)
	var thigh: float = _long(&"thigh" + side, &"calf" + side)
	var shin: float = _long(&"calf" + side, &"foot" + side)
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
	var hand: Vector3 = bent.lerp(from + Vector3(0.640, 0.015, 0.0), f.ext)
	hand = hand.lerp(from + Vector3(0.36, -0.13, -0.06), _block)
	hand = hand.lerp(from + Vector3(0.37, 0.06, 0.13), _caught)
	hand = hand.lerp(from + Vector3(0.24, -0.36, 0.09), rest * (1.0 - f.ext))
	hand = hand.lerp(from + Vector3(0.12, -0.50, 0.11), stand)
	hand = hand.lerp(from + Vector3(0.235, 0.0, -0.10) if stand > 0.5 else from + Vector3(0.20, 0.06, -0.06), salute)
	_hand = _hand.lerp(hand, quick if f.ext < 0.99 else 1.0 - exp(-delta * 60.0))
	var aim_local: Vector3 = to_local(aim)
	var dir: Vector3 = (aim_local - _hand).normalized()
	dir = dir.lerp(Vector3(0.74, 0.62, -0.16), _block * 0.9).normalized()
	dir = dir.lerp(Vector3(0.72, 0.30, 0.62), _caught).normalized()
	dir = dir.lerp(Vector3(0.84, -0.52, 0.10), rest * (1.0 - f.ext) * (1.0 - salute)).normalized()
	dir = dir.lerp(Vector3(0.62, -0.78, 0.06), stand * (1.0 - salute)).normalized()
	dir = dir.lerp(Vector3(0.10, 1.0, 0.0), salute).normalized()
	_dir = _dir.lerp(dir, quick).normalized()
	_press = move_toward(_press, 1.0 if touching else 0.0, delta * (18.0 if touching else 7.0))
	if _press > 0.0 and _hand.distance_to(aim_local) < 0.90: # the arm gives way, or the blade would break
		_hand = _hand.lerp(aim_local - (aim_local - _hand).normalized() * 0.90, _press)
	# the hand holds the grip: the thumb is on top, and the wrist is behind it, a little higher than the blade
	var up: Vector3 = (Vector3.UP - _dir * _dir.y).normalized() if absf(_dir.y) < 0.97 else Vector3(-1, 0, 0)
	var knuckles: Vector3 = (_dir - up * 0.38).normalized()
	var wrist: Vector3 = _hand - _dir * 0.030 - knuckles * 0.070
	_arm(&"_r", from, wrist, Vector3(-0.15, -1.0, 0.45).lerp(Vector3(-1.0, -0.30, 0.42), rest * (1.0 - f.ext)).lerp(Vector3(-1.0, -0.05, 0.35), stand * (1.0 - salute))) # where the elbow points. The sleeve must not turn around itself
	_bone[&"hand_r"] = Rest.frame(_bone[&"lowerarm_r"] * Vector3(0.0, _long(&"lowerarm_r", &"hand_r"), 0.0), _hand - _dir * 0.030, _dir.cross(up) + up * 0.25)
	_bend_blade(_hand + _dir * 0.055, aim_local)
	_parts[&"bell"].transform = _along(_hand + _dir * 0.02, _dir)


func _move_other_arm(p: float) -> void:
	var from: Vector3 = _shoulder(&"_l", Vector3(-1.0, 0.0, -0.3), 0.25 * p)
	var guard := Vector3(-0.31, -0.375, -0.10)
	var hand: Vector3 = from + guard.lerp(Vector3(-0.485, -0.215, -0.08), smoothstep(0.1, 0.9, p)).lerp(Vector3(0.055, -0.36, -0.03), stand) # long in the lunge, on the hip to wait
	_arm(&"_l", from, hand, Vector3(-0.45, -0.40, 0.85).lerp(Vector3(-0.90, 0.0, -0.75), stand))
	var way: Vector3 = (_bone[&"lowerarm_l"].basis.y).normalized()
	_bone[&"hand_l"] = Rest.frame(_bone[&"lowerarm_l"] * Vector3(0.0, _long(&"lowerarm_l", &"hand_l"), 0.0), hand + way + Vector3(0.0, 0.25, 0.0), Vector3(0.0, 1.0, 0.0))


## The shoulder goes along when the arm reaches far.
func _shoulder(side: StringName, to: Vector3, much: float) -> Vector3:
	var chest: Transform3D = _bone[&"spine_03"]
	var from: Vector3 = chest * _step(&"spine_03", &"clavicle" + side)
	var shoulder: Vector3 = chest * _step(&"spine_03", &"upperarm" + side)
	var long: float = _long(&"clavicle" + side, &"upperarm" + side)
	shoulder = from + (shoulder - from).normalized().lerp(to.normalized(), much).normalized() * long
	_bone[&"clavicle" + side] = Rest.frame(from, shoulder, chest.basis.y)
	return shoulder


func _arm(side: StringName, from: Vector3, hand: Vector3, elbow_to: Vector3) -> void:
	var upper: float = _long(&"upperarm" + side, &"lowerarm" + side)
	var fore: float = _long(&"lowerarm" + side, &"hand" + side)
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


func _step(from: StringName, to: StringName) -> Vector3:
	return _joint[to] - _joint[from]


static func _along(from: Vector3, way: Vector3) -> Transform3D:
	return Rest.frame(from, from + way, Vector3.UP if absf(way.y) < 0.97 else Vector3.LEFT)


# --- the blade ------------------------------------------------------------------------------------------------

## A thin blade. When the point stands on a body and the hand comes nearer, the blade bends up like a real one.
func _bend_blade(from: Vector3, aim: Vector3) -> void:
	var end: Vector3 = from + _dir * BLADE
	var bow: float = 0.0
	if _press > 0.0:
		end = end.lerp(aim, _press)
		var d: float = from.distance_to(end)
		if d > BLADE:
			end = from + (end - from).normalized() * BLADE
		bow = sqrt(0.375 * BLADE * maxf(0.0, BLADE - d))
	var rings: int = 16
	var way: Vector3 = (end - from).normalized()
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	var top: Vector3 = side.cross(way).normalized()
	var path := PackedVector3Array()
	for i: int in range(rings + 1):
		var u: float = float(i) / float(rings)
		path.append(from.lerp(end, u) + top * (sin(PI * pow(u, 1.25)) * bow - 0.012 * sin(PI * u) * (1.0 if bow <= 0.0 else 0.0)))
	var arrays: Array = Clothes.line(path, 0.0056, 0.0026)
	_blade_mesh.clear_surfaces()
	_blade_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_parts[&"button"].transform = Transform3D(Basis.IDENTITY, end)


# --- the clothes and the sword ---------------------------------------------------------------------------------

func _make_sword() -> void:
	_add(&"bell", Shapes.loft([[0.030, 0.0005, 0.0005, 0.0, 0.0], [0.029, 0.018, 0.018, 0.0, 0.0], [0.022, 0.038, 0.038, 0.0, 0.0], [0.010, 0.054, 0.054, 0.0, 0.0], [-0.008, 0.064, 0.064, 0.0, 0.0], [-0.026, 0.067, 0.067, 0.0, 0.0], [-0.026, 0.064, 0.064, 0.0, 0.0], [-0.006, 0.060, 0.060, 0.0, 0.0], [0.014, 0.040, 0.040, 0.0, 0.0], [0.022, 0.0005, 0.0005, 0.0, 0.0]], 28), _steel(Color(0.80, 0.81, 0.83), 0.40))
	_blade = MeshInstance3D.new()
	_blade.mesh = _blade_mesh
	_blade.material_override = Clothes.thin(Color(0.60, 0.64, 0.70), Color(0.13, 0.16, 0.20))
	_blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


func _steel(colour: Color, rough: float) -> Material:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.metallic = 0.75
	m.metallic_specular = 0.5
	m.roughness = rough
	return Clothes.on_person(m)
