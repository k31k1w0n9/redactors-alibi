extends SceneTree

## Checks how bodies move (look/body-movement.md in Keiki's files): the back leg of an attack gets straight, the free arm comes last, the guard lives but never shakes,
## the hands of a person at a desk stay on the desk, somebody who lies gets still, and a shock goes from the head down.
## godot --headless --path . --script res://tests/test_bodies.gd

const CHECKS: Array[StringName] = [&"_check_the_attack", &"_check_the_knees", &"_check_the_guard", &"_check_the_shoes", &"_check_the_hands", &"_check_the_fingers", &"_check_lying", &"_check_the_clothes", &"_check_the_shock", &"_check_the_walk", &"_check_mr_varga", &"_check_nobody_is_the_same"]
const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Figure := preload("res://scenes/fencing/fencing_figure.gd")
const Referee := preload("res://scenes/club/club_referee.gd")
const Motion := preload("res://scenes/fencing/fencer_motion.gd")
const SITS: Dictionary[StringName, String] = {&"reyes": "res://assets/characters/char_reyes_1968_v4.glb", &"marsh": "res://assets/characters/char_marsh_office_v3.glb"}
const LEAH: String = "res://assets/characters/char_leah_1968_v3.glb"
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


## A knee is a hinge. A shin that twists against its thigh tears the trousers.
func _check_the_knees() -> void:
	for who: StringName in [&"hale", &"sterling"]:
		var f: Node3D = _fencer(who)
		var b := Bout.new(1)
		b.phase = Bout.Phase.FENCE
		b.b.own = -4.5
		var rest: Array[float] = [0.0]
		for i: int in 30:
			_step(f, b, rest)
		b.attack(0)
		var least: float = 1.0
		for i: int in 120:
			_step(f, b, rest)
			for leg: String in ["_r", "_l"]:
				least = minf(least, (f._bone[StringName("thigh" + leg)].basis.x as Vector3).dot(f._bone[StringName("calf" + leg)].basis.x))
		_want(least > 0.99, "%s: a shin twists against its thigh: %.2f" % [who, least])
		f.queue_free()
	await process_frame


## The back of a fencer in the guard is no straight bar, and the shoulder of the sword arm is the lower one.
func _check_the_guard() -> void:
	await _check_the_back()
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


func _check_the_back() -> void:
	var f: Node3D = _fencer(&"hale")
	var b := Bout.new(1)
	b.phase = Bout.Phase.FENCE
	b.b.own = -4.5
	var rest: Array[float] = [0.0]
	for i: int in 90:
		_step(f, b, rest)
	var low: Vector3 = f._bone[&"spine_01"].basis.y
	var high: Vector3 = f._bone[&"spine_03"].basis.y
	_want(rad_to_deg(low.angle_to(high)) > 6.0, "the back of the guard is a straight bar: %.1f degrees" % rad_to_deg(low.angle_to(high)))
	var down: float = f._bone[&"upperarm_l"].origin.y - f._bone[&"upperarm_r"].origin.y
	_want(down > 0.006 and down < 0.08, "the shoulder of the sword arm must be a little lower, it is %.3f m" % down)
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


func _seated(who: StringName) -> SeatedBody:
	var model: Node3D = (load(SITS[who]) as PackedScene).instantiate()
	root.add_child(model)
	var body: SeatedBody = SeatedBody.for_person(who, model.find_children("*", "Skeleton3D", true, false)[0])
	_want(body != null, "%s must have arm joints" % who)
	model.add_child(body)
	body.set_process(false)
	return body


static func _at(body: LivingBody, bone: StringName) -> Transform3D:
	return body._skel.get_bone_global_pose(body._bone[bone])


func _check_the_hands() -> void:
	for who: StringName in SITS:
		var body: SeatedBody = _seated(who)
		for state: StringName in SeatedBody.STATES:
			body.go_to(state, true)
			for i: int in 60 * 6:
				body._move(DT)
				for hand: StringName in [&"hand_l", &"hand_r"]:
					var off: float = _at(body, hand).origin.distance_to(body._rest[hand].origin)
					if off > 0.001:
						_want(false, "%s, %s: %s left the desk by %.3f m, and nobody speaks" % [who, state, hand, off])
						return
		body.go_to(&"COMPOSED", true)
		body.says(60)
		var talker := StringName("hand" + String(SeatedBody.WAYS[who].hand))
		var most: float = 0.0
		for i: int in 60 * 3:
			body._move(DT)
			most = maxf(most, _at(body, talker).origin.y - body._rest[talker].origin.y)
		_want(most > 0.010 and most < 0.050, "%s: one hand must open a little while this person speaks, it goes up %.3f m" % [who, most])
		body.get_parent().queue_free()
	await process_frame


## Soft fingers: each one bends in its own way, and no fingertip goes through the desk.
func _check_the_fingers() -> void:
	for who: StringName in SITS:
		var body: SeatedBody = _seated(who)
		var deepest: float = 0.0
		for state: StringName in SeatedBody.STATES:
			body.go_to(state, state != &"TRAP_SPRUNG")
			body.says(40 if state == &"COMPOSED" else 0)
			for i: int in 60 * 5:
				body._move(DT)
				for hand: String in ["_l", "_r"]:
					var h: SoftHand = body._hands[hand]
					for f: int in range(1, 5):
						var tip: Vector3 = body._skel.get_bone_global_pose(h._joint[f][2]) * Vector3(0.0, h._tip[f], 0.0)
						deepest = minf(deepest, h.lies_on[f].distance_to(tip))
		_want(deepest > -0.003, "%s: a fingertip is %.1f mm in the desk" % [who, -deepest * 1000.0])
		if who == &"reyes": # he had flat hands, like boards
			var bent: Array[float] = []
			for f: int in range(1, 5):
				bent.append((body._hands["_r"] as SoftHand)._soft[f].y)
			_want(bent.min() > 10.0 and bent[3] - bent[0] > 8.0, "Reyes: the fingers must be soft, and each one different: %s" % [bent])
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
	for who: StringName in SITS:
		var body: SeatedBody = _seated(who)
		var calm: float = _way_of_head(body, &"COMPOSED")
		var lies: float = _way_of_head(body, &"DECEPTION")
		_want(lies < 0.35 * calm, "%s: somebody who lies must get still: the head goes %.2f, and %.2f without a lie" % [who, lies, calm])
		body.get_parent().queue_free()
	await process_frame


func _check_the_shock() -> void:
	var body: SeatedBody = _seated(&"reyes")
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
	for i: int in 60 * 6:
		body._move(DT)
	_want(_at(body, &"hand_l").origin.distance_to(from[&"hand_l"].origin) < 0.002, "some seconds after the shock the hands lie on the desk again")
	body.get_parent().queue_free()
	await process_frame


## Leah walks: a foot that carries her does not slide, her legs are never too short, and she ends where the scene wants her.
func _check_the_walk() -> void:
	var model: Node3D = (load(LEAH) as PackedScene).instantiate()
	root.add_child(model)
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var body: StandingBody = StandingBody.for_person(&"leah", skeleton)
	_want(body != null, "Leah must have joints")
	model.add_child(body)
	body.set_process(false)
	var way := Curve3D.new()
	way.add_point(Vector3.ZERO)
	way.add_point(Vector3(0.0, 0.0, 3.0))
	var was: Array[Vector3] = [Vector3.INF, Vector3.INF]
	var stood: Array[float] = [0.0, 0.0]
	var slides: float = 0.0
	for i: int in 60 * 6:
		var gone: float = clampf((i * DT - 0.5) * 0.8, 0.0, 3.0)
		model.position = Vector3(0.0, 0.0, gone)
		body.walk(way, gone, 3.0, model.transform, smoothstep(0.0, 0.25, gone) * smoothstep(0.0, 0.45, 3.0 - gone))
		body._move(DT)
		for leg: int in 2:
			var ball: Vector3 = model.transform * skeleton.transform * _at(body, [&"ball_l", &"ball_r"][leg]).origin
			var flat: float = body._rest[&"ball_l"].origin.y + 0.001
			if ball.y < flat and was[leg].y < flat and gone > 0.1 and gone < 2.9:
				stood[leg] += DT
				slides = maxf(slides, Vector2(ball.x - was[leg].x, ball.z - was[leg].z).length() / DT)
			was[leg] = ball
	_want(stood[0] > 0.8 and stood[1] > 0.8, "both feet must stand on the floor on the way: %s" % [stood])
	_want(slides < 0.20, "a foot that stands slides with %.2f m/s" % slides)
	model.queue_free()
	await process_frame


## Mr. Varga breathes and puts his weight on another side, slowly. The hands of his signs stay where the rules want them.
func _check_mr_varga() -> void:
	var r: Node3D = Referee.new()
	root.add_child(r)
	r.set_process(false)
	for i: int in 120:
		r._show(DT)
	var low := Vector3.INF
	var high := -Vector3.INF
	var was := Vector3.INF
	var quickest: float = 0.0
	for i: int in 60 * 30:
		r._show(DT)
		var at: Vector3 = r._bone[&"spine_03"] * Vector3(0.0, 0.2, 0.0)
		low = low.min(at)
		high = high.max(at)
		if was != Vector3.INF:
			quickest = maxf(quickest, at.distance_to(was) / DT)
		was = at
	var room: float = (high - low).length()
	_want(room > 0.008 and room < 0.09, "Mr. Varga must live a little: his chest goes %.3f m" % room)
	_want(quickest < 0.12, "Mr. Varga must not shake: %.2f m/s" % quickest)
	r.queue_free()
	await process_frame


## Everybody has an own way to breathe. Two people who move the same look like one machine.
func _check_nobody_is_the_same() -> void:
	var breaths: Dictionary[String, float] = {"varga": Referee.BREATH}
	for ways: Dictionary in [SeatedBody.WAYS, StandingBody.WAYS, Motion.WAYS]:
		for who: StringName in ways:
			breaths["%s %d" % [who, breaths.size()]] = ways[who].breath
	var all: Array = breaths.values()
	all.sort()
	for i: int in range(1, all.size()):
		_want(all[i] - all[i - 1] > 0.2, "two people breathe the same: %s" % breaths)


## The clothes are pieces of their own over the body: each one has cloth, and follows the joints.
func _check_the_clothes() -> void:
	var wears := {LEAH: ["LeahBlouse", "LeahCardigan", "LeahRibs", "LeahSkirt"], SITS[&"reyes"]: ["ReyesShirt", "ReyesTie", "ReyesJacket"], SITS[&"marsh"]: ["MarshShirt", "MarshCoat", "MarshTrim"]}
	for model: String in wears:
		var who: Node = (load(model) as PackedScene).instantiate()
		for piece: String in wears[model]:
			var cloth := who.find_child(piece, true, false) as MeshInstance3D
			_want(cloth != null, "%s: %s is missing" % [model.get_file(), piece])
			if cloth != null:
				var shape: Array = cloth.mesh.surface_get_arrays(0)
				_want(cloth.skin != null and shape[Mesh.ARRAY_BONES] != null, "%s: %s does not follow the joints" % [model.get_file(), piece])
				_want(shape[Mesh.ARRAY_COLOR] != null, "%s: %s has lost its light and dark" % [model.get_file(), piece])
		who.free()
