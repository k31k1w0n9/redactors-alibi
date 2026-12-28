extends SceneTree
# one fencer (WHO 0 = Hale near the camera, 1 = Sterling): guard, two steps, an attack that falls short, back to guard. Real game code, real hall.
# env: OUT folder, PIC=game|side|none, T0..T1 = which part in seconds, HIT=1 = the attack hits, CROP
var DT := 1.0 / float(OS.get_environment("HZ") if OS.has_environment("HZ") else "60")
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var out: String = OS.get_environment("OUT"); var pic: String = OS.get_environment("PIC"); var hit: bool = OS.get_environment("HIT") == "1"
	var cs: Node = root.get_node("CaseState"); var ss: Node = root.get_node("ScreenStack"); cs.progress_path = "user://pics.cfg"; cs.save_path = "user://pics.json"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.disable_3d = true
	await process_frame; ss.clear_all(); cs.meet_everybody_from_the_desk(); cs.meet(&"reyes"); cs.meet(&"varga"); cs.discover_clue(&"T-01"); cs.discover_clue(&"P-08"); Engine.time_scale = 5.0
	for i in 4: await physics_frame
	main._go_to_club(); await process_frame; await process_frame
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.physical_keycode = KEY_ESCAPE; e.pressed = d; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
	while not (main._club.is_inside() and main._club.talk.darkness() <= 0.0): await process_frame
	Engine.time_scale = 1.0; var c: Variant = main._club; c._open_screen(); c.step = &"BOUT"; c.talk.quiet(); c.has_mask = true; c.knows_varga = true; c.goal_changed.emit()
	var b: Variant = c.bout; var N := load("res://scenes/fencing/fencing_numbers.gd"); var B := load("res://scenes/fencing/fencing_bout.gd"); b.somebody_gone = false; b.only_marsh = false; b.member_here = false
	b.start(&"A", 3); b.set_process(false); c.referee.set_process(false); b.person = null; b.bout.score = [2, 1] as Array[int]; b.bout.phase = B.Phase.FENCE; b.bout.phase_t = 3.0; b.bout.now = 3.0
	var who: int = int(OS.get_environment("WHO")) if OS.has_environment("WHO") else 0
	var gap: float = 2.92 if hit else 3.50; b.bout.fencer(who).own = -2.45; b.bout.fencer(1 - who).own = -gap + 2.45; b._you._time = 0.0; b._other._time = 1.3; seed(5)
	b.bout.b.lunge_time = N.A_LUNGE_TIME
	var me: Variant = b._you if who == 0 else b._other; var sx: float = 1.0 if who == 0 else -1.0
	for i in 60: b._process(0.0); b._draw_fencers(DT); b._move_camera(DT); b._move_referee(DT); c.referee._process(DT)
	b._screen.visible = false
	var plan := [[1.50, "walk", 1], [1.72, "walk", 0], [2.25, "walk", 1], [2.47, "walk", 0], [3.10, "attack", 0]]
	if hit: plan = [[0.8, "walk", 1], [1.02, "walk", 0], [1.5, "attack", 0]]
	var t0: float = float(OS.get_environment("T0")) if OS.has_environment("T0") else 0.0; var t1: float = float(OS.get_environment("T1")) if OS.has_environment("T1") else 5.6
	var bones: Array = []; var facts: Array = []; var n: int = int(round((float(OS.get_environment("LEN")) if OS.has_environment("LEN") else (5.6 if not hit else 4.0)) / DT)); var cam: Camera3D = b.camera(); var side := Camera3D.new(); b.add_child(side); side.near = 0.05
	side.fov = 20.0; side.position = Vector3(-1.9 * sx, 0.98, 3.35); side.fov = 36.0; side.look_at(b.to_global(Vector3(-1.9 * sx, 0.86, 0.0)))
	if pic == "varga":
		side.global_transform = cam.global_transform; side.environment = cam.environment; side.fov = 16.5; side.look_at(c.referee.to_global(Vector3(0.0, 1.00, -0.25))) # the game's own place, only closer
	if pic != "none":
		root.disable_3d = false
		if pic in ["side", "varga"]: side.make_current(); side.cull_mask = 0xFFFFF
		if OS.has_environment("SCALE"): root.scaling_3d_scale = float(OS.get_environment("SCALE"))
		if OS.has_environment("LOW"):
			root.msaa_3d = Viewport.MSAA_DISABLED; root.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			for l: Node in main.find_children("*", "Light3D", true, false): if (l as Light3D).is_visible_in_tree(): printerr(l.name, " ", l.get_class(), " shadow ", l.shadow_enabled)
	var only: Array = Array(OS.get_environment("ONLY").split(",", false)).map(func(x: String) -> int: return int(round(float(x) / DT)))
	var k: int = 0; var start: int = Time.get_ticks_msec()
	for i in n:
		var t: float = i * DT
		while not plan.is_empty() and t >= plan[0][0]:
			var q: Array = plan.pop_front()
			if q[1] == "walk": b.bout.walk(who, q[2])
			else: b.bout.attack(who)
		b._process(DT); c.referee._process(DT)
		if pic in ["side", "varga"]: side.make_current()
		var row: Array = []
		for w: Variant in [me, b._other if who == 0 else b._you]:
			var one: Dictionary = {}
			for id: StringName in w._bone: var x: Transform3D = b.global_transform.affine_inverse() * w.global_transform * w._bone[id]; one[id] = [x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z, x.origin.x, x.origin.y, x.origin.z]
			var tp: Vector3 = b.to_local(w.tip()); one["tip"] = [tp.x, tp.y, tp.z]; row.append(one); if w == me: one["land"] = [w._landed, w.mark, w._press]; one["places"] = range(8).map(func(q: int) -> Array: var pp: Vector3 = b.to_local(b._other.target_place(q)) if q < 4 else b.to_local(b._other.arm_place([0.02, 0.11, 0.20, 0.29][q - 4])); return [pp.x, pp.y, pp.z])
			if "toe_bend" in w._clothes: one["extra"] = {"toe_r": w._clothes.toe_bend.get(&"_r", 0.0), "toe_l": w._clothes.toe_bend.get(&"_l", 0.0), "ball": [0.115, -0.062, 0.0]}
		bones.append(row); var f: Variant = b.bout.fencer(who); facts.append([t, f.own, f.disp, f.ext, f.foot, f.arm, b.bout.gap(), b.bout.phase, f.hit_at])
		if pic != "none" and ((only.is_empty() and i % 2 == 0 and t >= t0 - 0.001 and t < t1 - 0.001) or i in only):
			await process_frame; await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/f%04d.png" % [out, i / 2 if only.is_empty() else i]); k += 1; if k < 6 or k % 20 == 0: printerr("pic ", k, " at ", Time.get_ticks_msec() - start)
	print("pictures ", k, " ms ", Time.get_ticks_msec() - start)
	var fl := FileAccess.open(out + "/bones.json", FileAccess.WRITE); fl.store_string(JSON.stringify({"bones": bones, "facts": facts})); fl.close()
	OS.kill(OS.get_process_id())
