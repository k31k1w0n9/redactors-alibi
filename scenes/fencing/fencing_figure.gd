extends Node3D

## One fencer: a real body in a jacket, breeches, long socks, shoes, a glove and a mask. +x is the way to the other fencer, the sword is in the right hand (+z).
## The body only shows what fencing_bout.gd says: arm first, then the front foot = a real attack. Only the arm = a fake.
## The clothes are in fencer_clothes.gd. This file only moves the bones. The breath, the weight and what comes a little later are in fencer_motion.gd.

const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Shapes := preload("res://scenes/fencing/fencing_shapes.gd")
const Rest := preload("res://scenes/fencing/fencer_rest.gd")
const Clothes := preload("res://scenes/fencing/fencer_clothes.gd")
const Motion := preload("res://scenes/fencing/fencer_motion.gd")

const BLADE: float = 0.90
const SELF_LAYER_BIT: int = Clothes.SELF_LAYER_BIT

## Where the point can land: a bone and the place on the jacket, seen from its joint. Only for the picture. The places lie on the cloth, so a blade never goes into a body.
const TARGETS: Array[Array] = [[&"spine_03", Vector3(0.187, 0.188, -0.096)], [&"spine_03", Vector3(0.126, 0.053, -0.105)], [&"spine_03", Vector3(0.138, 0.254, -0.092)], [&"spine_01", Vector3(0.126, 0.100, -0.107)]]
## The fist holds the grip between the thumb and the first finger. PINCH = that place, seen from the wrist: [away from the thumb, along the hand, to the back of the hand]. It is always at _hand.
## The front half of the fist is inside the guard, and the thumb nearly touches it. TILT = how far the blade points up from the line of the hand.
const PINCH := Vector3(-0.030, 0.104, -0.027)
const TILT: float = 0.367
const ASIDE := Vector3(0.590, 0.700, -0.402) # where the blade goes when it can't score any more: up, and to the left of the person who holds it
const UPRIGHT := Vector3(0.170, 0.955, -0.243) # the same, when the two stand very close
## How far the hips and the three parts of the back bend to the front, in degrees, on top of the lean of the whole body.
const GUARD_BACK: Array[float] = [-7.0, -3.0, 6.0, 12.0]
const ATTACK_BACK: Array[float] = [9.0, 5.0, 0.0, -5.0]
const EASY_BACK: Array[float] = [4.0, -3.0, -4.0, 4.0]
const GUARD_AT: float = 0.002
const BLADE_AT: float = 0.027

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
var away: float = 0.0 # where the blade should be. 1 = up and beside the other person, so that a miss never looks like a hit. 2 = nearly upright, because the two stand very close
var mark: int = 0 # which place on the other body the point goes to: see TARGETS
var mark_from: float = -9.0 # the attack for which this place was chosen
var further: float = 0.0 # the body goes so many metres further than the numbers say, so that the point really lands on the body and not beside the guard
var blade_time: float = 0.0 # when the picture stands still for a moment after a hit, the blade of the person who was hit still goes aside: so much time for it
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
var _away: float = 0.0
var _press: float = 0.0 # 0..1: the point stands on the other body, and the blade bends
var _landed: int = -1 # which place of the other fencer the point stands on
var _motion := Motion.new()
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
	_motion.way = Motion.WAYS[wears]


func _long(from: StringName, to: StringName) -> float:
	return (_joint[to] as Vector3).distance_to(_joint[from])


## The place of the eyes, in the world.
func eyes() -> Vector3:
	return to_global(_bone[&"head"] * Vector3(0.0, 0.075, -0.10))


## Where the point of the other sword should go, in the world.
func target_place(which: int) -> Vector3:
	var place: Array = TARGETS[which % TARGETS.size()]
	return to_global(_bone[place[0]] * (place[1] as Vector3))


## Which place on this body should the other point go to? The wanted one, or the next one that the guard of this sword doesn't hide from the eye of the camera: everybody has to see that a hit is no touch on the guard.
func open_target(which: int, eye: Vector3) -> int:
	var guard: Vector3 = _parts[&"bell"].global_position - eye
	var best: int = which
	var widest: float = 0.0
	for i: int in TARGETS.size():
		var free: float = (target_place(which + i) - eye).angle_to(guard) * guard.length()
		if free > 0.16:
			return which + i
		if free > widest:
			widest = free
			best = which + i
	return best


## A place on top of the sword arm, in the world: a straight arm is what the point meets first. along = metres from the elbow.
func arm_place(along: float = 0.11) -> Vector3:
	return to_global(_bone[&"lowerarm_r"] * Vector3(0.0, along, 0.0) + Vector3(0.0, 0.046, 0.0))


func _lunge_to(f: Bout.Fencer) -> float:
	return clampf((f.disp + further) / Num.LUNGE_LENGTH, 0.0, 1.05)


## Can the point of this sword get there, with a straight arm? still = the body still comes so many metres nearer.
func can_touch(place: Vector3, still: float = 0.0) -> bool:
	return -still + (_bone[&"upperarm_r"].origin as Vector3).distance_to(to_local(place)) < _long(&"upperarm_r", &"lowerarm_r") + _long(&"lowerarm_r", &"hand_r") + 0.095 + BLADE_AT + BLADE - 0.012


## Where this sword lands on the other fencer: the body. If the wanted place is too far away, another place on the body, then the arm. It stays the same place until the touch is over.
func landing_place(foe: Node3D, which: int, f: Bout.Fencer, arm_is_long: bool) -> Vector3:
	var places: Array[Vector3] = []
	for i: int in TARGETS.size():
		places.append(foe.target_place(which + i))
	for along: float in [0.02, 0.11, 0.20, 0.29]:
		places.append(foe.arm_place(along))
	if _landed < 0:
		var still: float = maxf(0.0, _lunge_to(f) - _far) * Num.LUNGE_LENGTH
		_landed = 0
		while _landed < places.size() - 1 and not can_touch(places[_landed], still):
			_landed += 1
			if arm_is_long and _landed > 0 and _landed < TARGETS.size(): # a long arm is in front of the body
				_landed = TARGETS.size()
	return places[_landed]


## Where the cord comes out under the edge of the jacket, at the back, in the world.
func cord_place() -> Vector3:
	return to_global(_bone[&"pelvis"] * Vector3(-0.045, 0.030, 0.122))


func tip() -> Vector3:
	return to_global(_hand + _dir * (BLADE_AT + BLADE))


## Call it every picture. aim = where the point goes (in the world). touching = the point is on the other body now.
func show_fencer(f: Bout.Fencer, delta: float, fencing: bool, aim: Vector3, touching: bool) -> void:
	_time += delta
	_far = move_toward(_far, _lunge_to(f), delta * (8.0 if further > 0.0 else 5.5)) # two bodies that push each other away do it in one moment. Here it takes a little longer
	var p: float = _far
	var quick: float = 1.0 - exp(-delta * 34.0)
	flinch = move_toward(flinch, 0.0, delta * 2.2)
	if not touching:
		_landed = -1
	_move_feet(f, p, fencing, delta, quick)
	var is_quiet: bool = f.foot == Bout.Foot.STILL and f.arm == Bout.Arm.GUARD and _front.stands() and _rear.stands()
	_motion.move(delta, _time, clampf(p, 0.0, 1.0), maxf(f.ext, _block * 0.4) * (1.0 - stand), _front.t, _rear.t, is_quiet, maxf(rest, stand), f.foot == Bout.Foot.RECOVER or f.is_calm, flinch, _speed)
	_move_body(f, p)
	_move_sword_arm(f, delta, quick, aim, touching)
	_move_other_arm(p)
	_clothes.move(_bone, clampf(p, 0.0, 1.0), stand, clampf(maxf(f.ext, _block * 0.4), 0.0, 1.0))


## Where the two feet belong. The step, the attack and the way back move them there through the air.
func _move_feet(f: Bout.Fencer, p: float, fencing: bool, delta: float, quick: float) -> void:
	var front := Vector3(Bout.FRONT_FOOT, 0.0, 0.03).lerp(Vector3(0.16, 0.0, 0.05), rest).lerp(Vector3(0.10, 0.0, 0.10), stand)
	var rear := Vector3(Bout.REAR_FOOT - 0.04, 0.0, -0.06).lerp(Vector3(-0.13, 0.0, -0.09), rest).lerp(Vector3(-0.03, 0.0, -0.11), stand)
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
	var how: int = f.foot
	if f.is_calm and how in [Bout.Foot.LUNGE, Bout.Foot.RECOVER]: # after a touch the body comes up again, and the front foot goes back with it
		how = -1
		if _front.stands() and _front.at.x > f.own + front.x + 0.06:
			_front.go(body + front, maxf(0.20, 0.40 * p), 0.045)
		elif not _front.stands():
			_front.turn_to(body + front, delta)
	elif not fencing and how == Bout.Foot.RECOVER: # "Halte!" on the way back: the foot comes down under the knee and waits
		how = -1
		if not _front.stands() and _front.time > 0.13:
			_front.go(body + front + Vector3(0.86 * p, 0.0, 0.0), 0.13, 0.01)
	match how:
		-1:
			pass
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
					_front.go(land, f.lunge_time * 0.94, 0.095, true) # a real attack goes low over the floor, with the toes up
				if not _front.stands():
					toe = 0.66 * (1.0 - smoothstep(0.55, 0.95, _front.t)) * smoothstep(0.0, 0.10, _front.t)
			elif _front.kick and not _front.stands(): # blocked, or somebody hit: the foot comes down where it is
				_front.go(Vector3(maxf(_front.at.x, f.own + front.x + 0.86 * p), 0.0, front.z), 0.10, 0.0)
			elif _front.stands() and _front.at.x > f.own + front.x + 0.86 * p + 0.16: # two bodies came too close: the foot goes back under the knee, not further
				_front.go(body + front + Vector3(0.86 * p, 0.0, 0.0), 0.16, 0.03)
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


## The hips go first. The back, the chest and the head come after them, each one a little later. All numbers of _motion are small.
func _move_body(f: Bout.Fencer, p: float) -> void:
	var m := _motion
	var proud: float = deg_to_rad(m.way.proud)
	var up_again: float = pow(clampf(p, 0.0, 1.0), lerpf(1.30, 0.78, m.going_home)) # out: forward first, then down. Back: the front leg pushes while the body is still low, then it comes up
	var step: float = 0.012 * absf(sin(PI * _front.t) - sin(PI * _rear.t)) * rest # each step moves the hips a little
	var hips := Vector3(-0.01, 0.850 + m.spring, -0.02).lerp(Vector3(0.01, 0.958 + step, -0.02), rest)
	hips = Vector3(lerpf(hips.x, 0.60, p), lerpf(hips.y, 0.605, up_again), lerpf(hips.z, -0.03, p)).lerp(Vector3(0.02, 0.976, 0.0), stand)
	hips += m.drift * (1.0 - p) + Vector3(0.0, m.sink, 0.034 * m.weight * stand + 0.018 * m.weight * rest) # the body is over the foot that carries it
	var give: float = sin(PI * flinch)
	var hip_turn: float = deg_to_rad(lerpf(lerpf(lerpf(40.0, 28.0, rest), 52.0, p), 12.0, stand))
	var chest_turn: float = deg_to_rad(lerpf(lerpf(44.0, 27.0, rest) + 22.0 * clampf(0.40 * m.blade + 0.62 * m.chest, 0.0, 1.0), 14.0, stand)) # the arm alone turns the chest only a little
	var hip_lean: float = lerpf(0.02 + 0.16 * p, 0.0, stand)
	var lean: float = lerpf(0.05 * (1.0 - rest) + 0.17 * m.chest + 0.03 * m.blade - 0.17 * give, 0.0, stand) - m.sink * 1.6 - 0.013 * m.breath - 0.6 * proud
	# a back is never a straight bar. In the guard the hips are tucked in and the upper back is a little round. In the attack the chest comes out, and it is the other way round. Standing: soft, as an S
	var loose: float = maxf(rest, stand)
	var opens: float = clampf(m.chest, 0.0, 1.1)
	var sword_side: float = deg_to_rad(m.way.sword) * lerpf(lerpf(1.0, 1.25, opens), 0.45, stand) # the shoulder of the sword arm hangs lower
	var bow: Array[float] = []
	for i: int in 4:
		bow.append(deg_to_rad(lerpf(lerpf(GUARD_BACK[i] * m.way.round, ATTACK_BACK[i], opens), EASY_BACK[i], loose * (1.0 - opens))))
	_bone[&"pelvis"] = Transform3D(_upright(hip_lean, hip_turn, m.hip_tilt, bow[0]), hips)
	var last: StringName = &"pelvis"
	for i: int in 3: # the lower back bends, but it hardly turns. The upper back turns
		var id := StringName("spine_0%d" % (i + 1))
		var bends: float = [0.38, 0.72, 1.0][i]
		_bone[id] = Transform3D(_upright(lerpf(hip_lean, lean, bends), lerpf(hip_turn, chest_turn, [0.18, 0.45, 1.0][i]), lerpf(m.hip_tilt, m.chest_tilt - sword_side, bends), bow[i + 1]), _bone[last] * _step(last, id))
		last = id
	var head: Basis = _upright(0.02 + 0.10 * m.head + 0.09 * m.head_hit - m.sink * 1.1 - proud, lerpf(6.0 - 16.0 * m.head, 0.0, stand) * PI / 180.0, 0.25 * m.chest_tilt - 0.2 * sword_side)
	_bone[&"neck_01"] = Transform3D(Basis(_bone[last].basis.get_rotation_quaternion().slerp(head.get_rotation_quaternion(), 0.5)), _bone[last] * _step(last, &"neck_01"))
	_bone[&"head"] = Transform3D(head, _bone[&"neck_01"] * _step(&"neck_01", &"head"))
	_drag_rear_foot(f, p)
	var walks: float = maxf(rest, stand)
	_leg(&"_r", _front.at - Vector3(f.own + 0.05, 0.0, 0.0), Vector3(1.0, 0.25, 0.10), Vector3(1, 0, 0.16 * stand + 0.10 * rest).normalized(), _toe, _heel(_front) * walks, 0.0)
	_leg(&"_l", _rear.at - Vector3(f.own, 0.0, -0.05), Vector3(lerpf(0.45, 0.30, p), 0.2, -1.0).lerp(Vector3(0.9, 0.2, -0.75), rest * (1.0 - p)).lerp(Vector3(1.0, 0.2, -0.25), stand), Vector3(0.22, 0, -0.98).lerp(Vector3(0.62, 0, -0.78), rest * (1.0 - p)).lerp(Vector3(0.94, 0, -0.34), stand).normalized(), 0.0, _heel(_rear) * lerpf(0.55, 1.0, walks), 0.18 * smoothstep(0.35, 1.0, p))


## The back leg pushes until it is straight. Only then the body pulls the foot along the floor, just as far as it must.
func _drag_rear_foot(f: Bout.Fencer, p: float) -> void:
	if not _rear.stands() or p < 0.3 or _motion.going_home > 0.5:
		return
	var hip: Vector3 = _bone[&"pelvis"] * _step(&"pelvis", &"thigh_l")
	var ankle: Vector3 = _rear.at - Vector3(f.own, -_joint[&"foot_l"].y, -0.05)
	var long: float = (_long(&"thigh_l", &"calf_l") + _long(&"calf_l", &"foot_l")) * 0.9975
	var across: float = sqrt(maxf(0.0, long * long - (hip.y - ankle.y) * (hip.y - ankle.y) - (hip.z - ankle.z) * (hip.z - ankle.z)))
	_rear.at.x = maxf(_rear.at.x, minf(f.own + hip.x - across, _rear.at.x + 0.05))


## A foot that leaves the floor lifts the heel first and rolls over the toes.
func _heel(shoe: Shoe) -> float:
	return 0.0 if shoe.stands() or shoe.kick else 0.42 * sin(PI * clampf(shoe.t * 1.7, 0.0, 1.0))


const BALL: float = 0.115 # from the ankle to the place where the toes bend

## toe_up: the foot stands on the heel. heel_up: it stands on the toes, and the shoe bends there. roll: the leg pulls the foot over to its inner side.
func _leg(side: StringName, foot: Vector3, knee_to: Vector3, toes: Vector3, toe_up: float, heel_up: float, roll: float) -> void:
	var hip: Vector3 = _bone[&"pelvis"] * _step(&"pelvis", &"thigh" + side)
	var high: float = _joint[&"foot" + side].y
	var ankle: Vector3 = foot + Vector3(0.0, high + 0.02 * toe_up, 0.0)
	var up: Vector3 = Vector3.UP
	if heel_up > 0.0:
		ankle = foot + toes * (BALL - BALL * cos(heel_up) + high * sin(heel_up)) + up * (BALL * sin(heel_up) + high * cos(heel_up))
	var thigh: float = _long(&"thigh" + side, &"calf" + side)
	var shin: float = _long(&"calf" + side, &"foot" + side)
	var knee: Vector3 = Rest.bend(hip, ankle, thigh, shin, knee_to)
	var hinge: Vector3 = (ankle - hip).cross(knee_to) # a knee is a hinge: thigh and shin turn round the same line, so the shin never twists against the thigh
	_bone[&"thigh" + side] = Rest.frame(hip, knee, hinge.cross(knee - hip))
	_bone[&"calf" + side] = Rest.frame(knee, ankle, hinge.cross(ankle - knee))
	var way: Vector3 = (toes + up * tan(toe_up - heel_up)).normalized()
	up = way.cross(up.cross(way)).normalized()
	var stands := Basis(way, up, way.cross(up))
	if roll != 0.0:
		stands = stands.rotated(way, -roll)
		ankle += Vector3.UP * 0.034 * sin(absf(roll))
	_bone[&"foot" + side] = Transform3D(stands, ankle)
	_clothes.bend_shoe(side, heel_up)


func _move_sword_arm(f: Bout.Fencer, delta: float, quick: float, aim: Vector3, touching: bool) -> void:
	_block = lerpf(_block, 1.0 if f.arm == Bout.Arm.BLOCK and f.arm_t < Num.BLOCK_START + Num.BLOCK_WORKS + 0.06 else 0.0, 1.0 - exp(-delta * (42.0 if f.arm == Bout.Arm.BLOCK else 12.0)))
	_caught = lerpf(_caught, 1.0 if f.arm == Bout.Arm.CAUGHT else 0.0, 1.0 - exp(-delta * (40.0 if f.arm == Bout.Arm.CAUGHT else 9.0)))
	if blade_time > delta:
		delta = blade_time
		quick = 1.0 - exp(-delta * 34.0)
	_away = 0.0 if touching else lerpf(_away, away, 1.0 - exp(-delta * (30.0 if away > _away else 16.0)))
	var from: Vector3 = _shoulder(&"_r", Vector3(1.0, 0.25, 0.0), 0.44 * _motion.blade)
	var bent: Vector3 = from + (Vector3(0.33, -0.11, 0.07) if is_you else Vector3(0.30, -0.19, 0.04)) # a little higher, so that you see your own hand
	var hand: Vector3 = bent.lerp(from + Vector3(0.600, 0.015, 0.0), f.ext)
	hand = hand.lerp(from + Vector3(0.36, -0.18, 0.12), _block) # sixte: the hand goes a little out, and the elbow stays close to the body
	hand = hand.lerp(from + Vector3(0.35, 0.00, 0.03), _caught)
	hand = hand.lerp(from + Vector3(0.17, -0.46, 0.13), rest * (1.0 - f.ext))
	hand = hand.lerp(from + Vector3(0.12, -0.50, 0.11), stand)
	hand += Vector3(-0.6 * _motion.drift.x, -0.75 * _motion.spring - 0.5 * _motion.sink, 0.0) * (1.0 - f.ext) + _motion.point * (1.0 - _block) * (1.0 - f.ext) # the body moves under the hand, and the elbow takes it. So the point stays quiet
	hand = hand.lerp(from + Vector3(0.235, 0.0, -0.10) if stand > 0.5 else from + Vector3(0.20, 0.06, -0.06), salute)
	_hand = _hand.lerp(hand, quick if f.ext < 0.99 else 1.0 - exp(-delta * 60.0))
	var aim_local: Vector3 = to_local(aim)
	var dir: Vector3 = (aim_local - _hand).normalized()
	dir = dir.lerp(Vector3(0.74, 0.62, -0.20), _block * 0.9).normalized()
	dir = dir.slerp(ASIDE.normalized().slerp(UPRIGHT.normalized(), clampf(_away - 1.0, 0.0, 1.0)), maxf(minf(_away, 1.0) * (1.0 - _block), _caught)).normalized() # a block in sixte pushes the other blade up and to the left of the person who holds it. On the screen that is beside the body, for both of them
	dir = dir.lerp(Vector3(0.80, -0.58, 0.10), rest * (1.0 - f.ext) * (1.0 - salute)).normalized()
	dir = dir.lerp(Vector3(0.62, -0.78, 0.06), stand * (1.0 - salute)).normalized()
	dir = dir.lerp(Vector3(0.10, 1.0, 0.0), salute).normalized()
	_dir = _dir.lerp(dir, quick).normalized()
	_press = move_toward(_press, 1.0 if touching else 0.0, delta * (18.0 if touching else 7.0))
	var near: float = BLADE_AT + BLADE * 0.955
	if _press > 0.0 and _hand.distance_to(aim_local) < near: # the arm gives way, or the blade would break
		_hand = _hand.lerp(aim_local - (aim_local - _hand).normalized() * near, _press)
	# the thumb is on top, a little to the right, like a fencer holds it
	var up: Vector3 = (Vector3.UP - _dir * _dir.y).normalized() if absf(_dir.y) < 0.97 else Vector3(-1, 0, 0)
	var out: Vector3 = (_dir.cross(up) - up * 0.18).normalized() # where the back of the hand looks
	var along: Vector3 = _dir * cos(TILT) - out.cross(_dir) * sin(TILT)
	var fist := Basis(along.cross(out), along, out)
	_arm(&"_r", from, _hand - fist * PINCH, Vector3(-0.15, -1.0, 0.45).lerp(Vector3(-0.15, -1.0, -0.20), _block).lerp(Vector3(-1.0, -0.30, 0.42), rest * (1.0 - f.ext)).lerp(Vector3(-1.0, -0.05, 0.35), stand * (1.0 - salute))) # where the elbow points. The sleeve must not turn around itself
	var wrist: Vector3 = _bone[&"lowerarm_r"] * Vector3(0.0, _long(&"lowerarm_r", &"hand_r"), 0.0)
	_hand = wrist + fist * PINCH # a straight arm can be too short for the wanted place: the sword stays in the fist, it never flies ahead
	_bone[&"hand_r"] = Transform3D(fist, wrist)
	_bend_blade(_hand + _dir * BLADE_AT, aim_local)
	_parts[&"bell"].transform = _along(_hand + _dir * GUARD_AT, _dir)
	_parts[&"rim"].transform = _parts[&"bell"].transform
	_parts[&"pad"].transform = _parts[&"bell"].transform
	_parts[&"stem"].transform = _parts[&"bell"].transform
	_parts[&"bar"].transform = _bone[&"hand_r"] * Rest.frame(Vector3(-0.034, 0.100, -0.026), Vector3(0.058, 0.088, -0.024), Vector3(0.0, 1.0, 0.0))


## The back arm goes down when the back leg gets straight. It starts last, and it comes home last.
func _move_other_arm(_p: float) -> void:
	var out: float = _motion.free_arm
	var from: Vector3 = _shoulder(&"_l", Vector3(-1.0, 0.0, -0.3), 0.25 * clampf(out, 0.0, 1.0))
	var long: float = _long(&"upperarm_l", &"lowerarm_l") + _long(&"lowerarm_l", &"hand_l")
	var guard: Vector3 = Vector3(-0.488, -0.685, -0.156) * long # the elbow is soft: nobody holds this arm straight in the guard
	var hand: Vector3 = from + guard.lerp(Vector3(-0.891, -0.395, -0.147) * long, out).lerp(Vector3(-0.115, -0.955, -0.165) * long, rest * (1.0 - out)).lerp(Vector3(0.055, -0.36, -0.03), stand) # long in the lunge. Between two touches it just hangs. On the hip to wait
	hand += Vector3(_motion.drag, -1.2 * _motion.spring - 0.7 * _motion.sink + 0.020 * sin(PI * flinch), 0.0) * (1.0 - stand) # it hangs, so it comes a little after the body
	_arm(&"_l", from, hand, Vector3(-0.45, -0.40, 0.85).lerp(Vector3(-0.90, 0.0, -0.75), stand))
	var way: Vector3 = (_bone[&"lowerarm_l"].basis.y).normalized()
	var open: float = maxf(clampf(out, 0.0, 1.0), stand) # a quiet hand hangs, and its palm looks at the body. In the attack it is open and goes up a little
	_bone[&"hand_l"] = Rest.frame(_bone[&"lowerarm_l"] * Vector3(0.0, _long(&"lowerarm_l", &"hand_l"), 0.0), hand + way + Vector3(0.0, lerpf(-0.30, 0.22, open), 0.0), Vector3(-0.95, 0.25, 0.20).lerp(Vector3(0.0, 1.0, 0.0), open))


## The shoulder goes along when the arm reaches far.
func _shoulder(side: StringName, to: Vector3, much: float) -> Vector3:
	var chest: Transform3D = _bone[&"spine_03"]
	var from: Vector3 = chest * _step(&"spine_03", &"clavicle" + side)
	var shoulder: Vector3 = chest * _step(&"spine_03", &"upperarm" + side)
	var long: float = _long(&"clavicle" + side, &"upperarm" + side)
	var rise: float = 0.018 * _motion.breath + 0.10 * sin(PI * flinch) # a breath lifts the shoulders a little, a hit lifts them more
	shoulder = from + ((shoulder - from).normalized().lerp(to.normalized(), much).normalized() + chest.basis.y * rise).normalized() * long
	_bone[&"clavicle" + side] = Rest.frame(from, shoulder, chest.basis.y)
	return shoulder


func _arm(side: StringName, from: Vector3, hand: Vector3, elbow_to: Vector3) -> void:
	var upper: float = _long(&"upperarm" + side, &"lowerarm" + side)
	var fore: float = _long(&"lowerarm" + side, &"hand" + side)
	hand = from + (hand - from).limit_length(upper + fore - 0.003)
	var way: Vector3 = (hand - from).normalized()
	elbow_to = (elbow_to - way * elbow_to.dot(way)).normalized() # across the line from the shoulder to the hand. Else the sleeve turns around when the upper arm goes past this direction
	var elbow: Vector3 = Rest.bend(from, hand, upper, fore, elbow_to)
	_bone[&"upperarm" + side] = Rest.frame(from, elbow, elbow_to)
	_bone[&"lowerarm" + side] = Rest.frame(elbow, hand, elbow_to)


## How a body part stands that leans forward and turns its chest to the left. -z = where the chest looks. tilt: plus = its right side is higher. bow: plus = its top goes to where the chest looks.
static func _upright(lean: float, turn: float, tilt: float = 0.0, bow: float = 0.0) -> Basis:
	var up := Vector3(sin(lean), cos(lean), 0.0)
	var chest := Vector3(cos(turn), 0.0, -sin(turn))
	var right: Vector3 = chest.cross(up).normalized()
	return Basis(right, up, -up.cross(right).normalized()) * Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, -bow)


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
	var arrays: Array = Clothes.line(path, 0.0040, 0.0014)
	_blade_mesh.clear_surfaces()
	_blade_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_parts[&"button"].transform = Transform3D(Basis.IDENTITY, end)


# --- the clothes and the sword ---------------------------------------------------------------------------------

func _make_sword() -> void:
	_add(&"bell", Shapes.loft([[0.026, 0.0005, 0.0005, 0.0, 0.0], [0.0255, 0.016, 0.016, 0.0, 0.0], [0.0215, 0.034, 0.034, 0.0, 0.0], [0.0125, 0.0500, 0.0500, 0.0, 0.0], [0.0000, 0.0605, 0.0605, 0.0, 0.0], [-0.0140, 0.0660, 0.0660, 0.0, 0.0], [-0.0205, 0.0672, 0.0672, 0.0, 0.0], [-0.0222, 0.0666, 0.0666, 0.0, 0.0], [-0.0205, 0.0650, 0.0650, 0.0, 0.0]], 40), Clothes.on_person(Clothes.bowl()))
	_add(&"rim", Shapes.loft([[-0.0190, 0.0669, 0.0669, 0.0, 0.0], [-0.0186, 0.0684, 0.0684, 0.0, 0.0], [-0.0205, 0.0690, 0.0690, 0.0, 0.0], [-0.0224, 0.0684, 0.0684, 0.0, 0.0], [-0.0230, 0.0666, 0.0666, 0.0, 0.0], [-0.0222, 0.0648, 0.0648, 0.0, 0.0]], 40), Clothes.cloth(Color(0.060, 0.064, 0.075), 0.0, 0.0, 0.55, 0.25)) # its edge is a thin dark line
	_add(&"pad", Shapes.loft([[-0.0205, 0.0651, 0.0651, 0.0, 0.0], [-0.0130, 0.0635, 0.0635, 0.0, 0.0], [0.0000, 0.0580, 0.0580, 0.0, 0.0], [0.0110, 0.0470, 0.0470, 0.0, 0.0], [0.0165, 0.0300, 0.0300, 0.0, 0.0], [0.0180, 0.0005, 0.0005, 0.0, 0.0]], 40), Clothes.cloth(Color(0.050, 0.052, 0.060), 0.0, 0.0, 0.85, 0.10)) # the inside: dark metal in the shadow, with a thin dark pad
	var black: Material = Clothes.cloth(Color(0.045, 0.047, 0.052), 0.0, 0.0, 0.70, 0.14)
	_add(&"stem", Shapes.loft([[0.018, 0.0075, 0.0075, 0.0, 0.0], [-0.012, 0.0085, 0.0085, 0.0, 0.0], [-0.024, 0.0075, 0.0075, 0.0, 0.0], [-0.027, 0.0005, 0.0005, 0.0, 0.0]], 16), black)
	_add(&"bar", Shapes.loft([[-0.006, 0.0005, 0.0005, 0.0, 0.0], [-0.004, 0.007, 0.007, 0.0, 0.0], [0.002, 0.009, 0.009, 0.0, 0.0], [0.030, 0.0095, 0.0095, 0.0, 0.0], [0.056, 0.0085, 0.0085, 0.0, 0.0], [0.071, 0.0080, 0.0080, 0.0, 0.0], [0.079, 0.0058, 0.0058, 0.0, 0.0], [0.082, 0.0005, 0.0005, 0.0, 0.0]], 16), black) # the bar that the fingers close around. You only see its end
	_blade = MeshInstance3D.new()
	_blade.mesh = _blade_mesh
	_blade.material_override = Clothes.thin(Color(0.62, 0.66, 0.71), Color(0.085, 0.105, 0.135))
	_blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blade)
	var button := SphereMesh.new()
	button.radius = 0.0042
	button.height = 0.0084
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
