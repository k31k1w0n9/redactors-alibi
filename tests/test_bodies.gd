extends SceneTree

## Checks how bodies move (look/body-movement.md in Keiki's files): the back leg of an attack gets straight, the free arm comes last, the guard lives but never shakes,
## the hands of a person at a desk stay on the desk, somebody who lies gets still, and a shock goes from the head down.
## godot --headless --path . --script res://tests/test_bodies.gd

const CHECKS: Array[StringName] = [&"_check_the_attack", &"_check_the_guard", &"_check_the_shoes", &"_check_the_hands", &"_check_lying", &"_check_the_shock"]
const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Figure := preload("res://scenes/fencing/fencing_figure.gd")
const REYES: String = "res://assets/characters/char_reyes_1968_v3.glb"
const DT: float = 1.0 / 60.0

var _bad: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for c: StringName in CHECKS:
		if only.is_empty() or String(c) in only:
			var before: int = _bad
			await call(c)
			print("%s %s" % ["ok  " if _bad == before else "BAD ", c])
	print("test_bodies: ALL CHECKS PASSED" if _bad == 0 else "test_bodies: %d FAILED" % _bad)
	quit(0 if _bad == 0 else 1)


func _want(ok: bool, text: String) -> void:
	if not ok:
		_bad += 1
		print("FAIL: ", text)


func _fencer(who: StringName) -> Node3D:
	var f: Node3D = Figure.new()
	f.wears = who
	root.add_child(f)
	return f


func _step(f: Node3D, b: Bout, rest: Array[float]) -> void:
	rest[0] += DT
	while rest[0] >= Bout.TICK:
		rest[0] -= Bout.TICK
		b.tick()
	f.position.x = b.a.own
	f.show_fencer(b.a, DT, true, Vector3(1.2, 1.15, 0.05), false)


## How far a joint is bent, in degrees. 0 = straight.
static func _bend(f: Node3D, first: StringName, middle: StringName, last: StringName) -> float:
	var m: Vector3 = f._bone[middle].origin
	return 180.0 - rad_to_deg((f._bone[first].origin as Vector3 - m).angle_to(f._bone[last].origin as Vector3 - m))


func _check_the_attack() -> void:
	for who: StringName in [&"hale", &"sterling"]:
		var f: Node3D = _fencer(who)
		var b := Bout.new(1)
		b.phase = Bout.Phase.FENCE
		b.b.own = -4.5 # too far away for a hit
		var rest: Array[float] = [0.0]
		for i: int in 60:
			_step(f, b, rest)
		var guard: float = _bend(f, &"thigh_l", &"calf_l", &"foot_l")
		_want(guard > 35.0, "%s: the back knee must be soft in the guard, it is bent %.0f" % [who, guard])
		_want(_bend(f, &"upperarm_l", &"lowerarm_l", &"hand_l") > 35.0, "%s: nobody holds the free arm straight in the guard" % who)
		b.attack(0)
		var straight: float = 99.0
		var arm_at_half: float = -1.0
		var body_at_arm: float = -1.0
		for i: int in 75:
			_step(f, b, rest)
			if b.a.foot == Bout.Foot.LUNGE:
				if body_at_arm < 0.0:
					body_at_arm = b.a.ext
				straight = minf(straight, _bend(f, &"thigh_l", &"calf_l", &"foot_l"))
				if arm_at_half < 0.0 and b.a.disp > 0.5 * Num.LUNGE_LENGTH:
					arm_at_half = f._motion.free_arm
		_want(body_at_arm > 0.99, "%s: the sword arm must be straight before the foot goes, it is %.2f" % [who, body_at_arm])
		_want(straight < 12.0, "%s: the back leg must get straight in the attack, it stays bent %.0f" % [who, straight])
		_want(arm_at_half >= 0.0 and arm_at_half < 0.45, "%s: the free arm must come after the body, it is at %.2f when the body is half way" % [who, arm_at_half])
		for i: int in 90:
			_step(f, b, rest)
		_want(absf(_bend(f, &"thigh_l", &"calf_l", &"foot_l") - guard) < 9.0, "%s must stand in the guard again after the attack" % who)
		f.queue_free()
	await process_frame


func _check_the_guard() -> void:
	var f: Node3D = _fencer(&"hale")
	var b := Bout.new(1)
	b.phase = Bout.Phase.FENCE
	b.b.own = -4.5
	var rest: Array[float] = [0.0]
	var low := Vector3.INF
	var high := -Vector3.INF
	var was := Vector3.INF
	var quickest: float = 0.0
	for i: int in 60 * 20:
		_step(f, b, rest)
		if i < 60:
			continue
		var at: Vector3 = f._bone[&"pelvis"].origin
		low = low.min(at)
		high = high.max(at)
		if was != Vector3.INF:
			quickest = maxf(quickest, at.distance_to(was) / DT)
		was = at
	var room: Vector3 = high - low
	_want(room.length() > 0.015, "a fencer who waits must live a little, but the hips move only %.3f m" % room.length())
	_want(room.length() < 0.080 and quickest < 0.12, "a fencer who waits must not shake: %.3f m, %.2f m/s" % [room.length(), quickest])
	f.queue_free()
	await process_frame


## A shoe that stands is the same shoe as in its file. Only its other shape is bent at the toes.
func _check_the_shoes() -> void:
	var f: Node3D = _fencer(&"hale")
	await process_frame
	for piece: StringName in [&"shoe_r", &"sole_l"]:
		var now: ArrayMesh = f._clothes.parts[piece].mesh
		var file: ArrayMesh = load("res://scenes/club/people/hale/%s.res" % piece)
		var from: PackedVector3Array = file.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var flat: PackedVector3Array = now.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var bent: PackedVector3Array = now.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]
		var off: float = 0.0
		var up: float = 0.0
		for i: int in from.size():
			off = maxf(off, from[i].distance_to(flat[i]))
			up = maxf(up, bent[i].y - from[i].y)
		_want(off < 0.0005, "%s must be flat when it stands, but it is bent by %.3f m" % [piece, off])
		_want(up > 0.02 and up < 0.06, "%s must bend at the toes, they go up %.3f m" % [piece, up])
	f.queue_free()
	await process_frame


func _reyes() -> SeatedBody:
	var model: Node3D = (load(REYES) as PackedScene).instantiate()
	root.add_child(model)
	var body: SeatedBody = SeatedBody.for_person(&"reyes", model.find_children("*", "Skeleton3D", true, false)[0])
	_want(body != null, "Reyes must have arm joints")
	model.add_child(body)
	body.set_process(false)
	return body


static func _at(body: SeatedBody, bone: StringName) -> Transform3D:
	return body._skel.get_bone_global_pose(body._bone[bone])


func _check_the_hands() -> void:
	var body: SeatedBody = _reyes()
	for state: StringName in SeatedBody.STATES:
		body.go_to(state, true)
		for i: int in 60 * 8:
			body._move(DT)
			for hand: StringName in [&"hand_l", &"hand_r"]:
				var off: float = _at(body, hand).origin.distance_to(body._rest[hand].origin)
				if off > 0.001:
					_want(false, "%s: %s left the desk by %.3f m, and he says nothing" % [state, hand, off])
					return
	body.go_to(&"COMPOSED", true)
	body.says(60)
	var most: float = 0.0
	for i: int in 60 * 3:
		body._move(DT)
		most = maxf(most, _at(body, &"hand_l").origin.y - body._rest[&"hand_l"].origin.y)
	_want(most > 0.010 and most < 0.040, "one hand must open a little while he speaks, it goes up %.3f m" % most)
	body.get_parent().queue_free()
	await process_frame


## The way that the head goes in some seconds, after the first moment.
func _way_of_head(body: SeatedBody, state: StringName) -> float:
	body.go_to(state, true)
	for i: int in 120:
		body._move(DT)
	var way: float = 0.0
	var was: Transform3D = _at(body, &"head")
	for i: int in 60 * 10:
		body._move(DT)
		var now: Transform3D = _at(body, &"head")
		way += now.basis.get_rotation_quaternion().angle_to(was.basis.get_rotation_quaternion())
		was = now
	return way


func _check_lying() -> void:
	var body: SeatedBody = _reyes()
	var calm: float = _way_of_head(body, &"COMPOSED")
	var lies: float = _way_of_head(body, &"DECEPTION")
	_want(lies < 0.35 * calm, "somebody who lies must get still: the head goes %.2f, and %.2f when he is calm" % [lies, calm])
	body.get_parent().queue_free()
	await process_frame


func _check_the_shock() -> void:
	var body: SeatedBody = _reyes()
	for i: int in 60:
		body._move(DT)
	var from: Dictionary[StringName, Transform3D] = {}
	for bone: StringName in [&"head", &"spine_03", &"hand_l"]:
		from[bone] = _at(body, bone)
	body.go_to(&"TRAP_SPRUNG", false)
	var first: Dictionary[StringName, int] = {}
	for i: int in 60:
		body._move(DT)
		var chest: Transform3D = _at(body, &"spine_03")
		var turned: float = (chest.basis.inverse() * _at(body, &"head").basis).get_rotation_quaternion().angle_to((from[&"spine_03"].basis.inverse() * from[&"head"].basis).get_rotation_quaternion())
		if not first.has(&"head") and turned > deg_to_rad(1.0):
			first[&"head"] = i
		if not first.has(&"chest") and chest.origin.distance_to(from[&"spine_03"].origin) > 0.0 and chest.basis.get_rotation_quaternion().angle_to(from[&"spine_03"].basis.get_rotation_quaternion()) > deg_to_rad(2.0):
			first[&"chest"] = i
		if not first.has(&"hand") and _at(body, &"hand_l").origin.distance_to(from[&"hand_l"].origin) > 0.004:
			first[&"hand"] = i
	_want(first.has(&"head") and first.has(&"chest") and first.has(&"hand"), "a shock must reach the head, the body and the hands: %s" % first)
	if first.size() == 3:
		_want(first[&"head"] < first[&"chest"] and first[&"chest"] < first[&"hand"], "a shock must go from the head down to the hands: %s" % first)
	body.get_parent().queue_free()
	await process_frame
