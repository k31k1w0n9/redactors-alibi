extends SceneTree
## The whole game, walked to the bout and stopped in the moment of picture 13: Hale attacks, Sterling starts a block, 3 : 3.
## It stays open and waits for orders, so a change of light or colour is seen in 2 or 3 seconds. one_moment.sh starts it, order.sh gives orders. See README.md here.
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var out := OS.get_cmdline_user_args()[0]; var cs: Node = root.get_node("CaseState"); var ss: Node = root.get_node("ScreenStack"); cs.progress_path = "user://pics.cfg"; cs.save_path = "user://pics.json"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.disable_3d = true
	await process_frame; ss.clear_all(); cs.meet_everybody_from_the_desk(); cs.meet(&"reyes"); cs.meet(&"varga"); cs.discover_clue(&"T-01"); cs.discover_clue(&"P-08"); Engine.time_scale = 5.0
	for i in 4: await physics_frame
	main._go_to_club(); await process_frame; await process_frame
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.physical_keycode = KEY_ESCAPE; e.pressed = d; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
	while not (main._club.is_inside() and main._club.talk.darkness() <= 0.0): await process_frame
	Engine.time_scale = 1.0; var c: Variant = main._club; c._open_screen(); c.step = &"BOUT"; c.talk.quiet(); c.has_mask = true; c.knows_varga = true; c.goal_changed.emit()
	var b: Variant = c.bout; var N := load("res://scenes/fencing/fencing_numbers.gd"); var B := load("res://scenes/fencing/fencing_bout.gd"); b.somebody_gone = false; b.only_marsh = false; b.member_here = false
	c.referee.look_at_place(c.world.to_global(Vector3(-1.75, 1.15, 0.0)))
	b.start(&"A", 3); b.set_process(false); b.person = null; b.bout.score = [3, 3] as Array[int]; b.bout.phase = B.Phase.FENCE; b.bout.phase_t = 3.0; b.bout.a.own = -1.95; b.bout.b.own = -1.04; b.bout.a.disp = N.LUNGE_LENGTH; b.bout.a.ext = 1.0; b.bout.a.foot = B.Foot.LUNGE; b.bout.a.lunge_time = 0.3; b.bout.a.foot_t = 0.1; b.bout.a.arm = B.Arm.OUT; b.bout.a.arm_t = 0.2; b.bout.a.foot_t = 0.62 * 0.3; b.bout.a.disp = N.LUNGE_LENGTH * B.lunge_curve(0.62); b.bout.a.target = 2; b.bout.b.own = -0.71
	b.bout.b.arm = B.Arm.BLOCK; b.bout.b.arm_t = N.BLOCK_START + 0.02; b._you.visible = true; b._other.visible = true; b._member.visible = false
	b._you.mark = 2
	b._you.mark_from = b.bout.a.arm_out_at
	for i in 200: b._draw_fencers(1.0 / 60.0); b._move_camera(1.0 / 60.0); b._move_referee(1.0 / 60.0); c.referee._process(1.0 / 60.0)
	if OS.has_environment("SCALE"): root.scaling_3d_scale = float(OS.get_environment("SCALE"))
	b._call_left = -1.0; b._said_left = -1.0; b._hold_cords(); b._draw_words(0.0); root.disable_3d = false
	if OS.has_environment("LOW"):
		var sp: Node = root.get_node("SpeedPanel"); sp.call("set_low_quality", true)
	for i in 4: await process_frame
	var cam: Camera3D = b.camera(); var base: Transform3D = cam.transform; var fov: float = cam.fov
	var Cl: Variant = load("res://scenes/fencing/fencer_clothes.gd"); var Pa: Variant = load("res://scenes/club/club_parts.gd")
	print("LIVE ready"); DirAccess.make_dir_recursive_absolute(out)
	while true:
		while not FileAccess.file_exists(out + "/go"): OS.delay_msec(100); await process_frame
		OS.delay_msec(50); var txt := FileAccess.get_file_as_string(out + "/go"); DirAccess.remove_absolute(out + "/go")
		for l in txt.split("\n"):
			var w := l.strip_edges().split(" ", false)
			if w.is_empty(): continue
			match w[0]:
				"shader": # path. includes are put in by hand, because the engine keeps the old ones
					var code := flat("res://" + w[1]); var sh: Shader = load("res://" + w[1]); 
					for key: String in Cl._shaders:
						if key.begins_with("res://" + w[1]):
							var one := code
							for word: String in key.substr(("res://" + w[1]).length()).split(" "): one = one.replace("shader_type spatial;", "shader_type spatial;\n#define %s" % word)
							Cl._shaders[key].code = one
					sh.code = code
				"floor": for m in c.hall._shade.floors: m.set_shader_parameter(w[1], val(w[2]))
				"boards": c.hall._shade.floors[0].set_shader_parameter(w[1], val(w[2]))
				"strip": c.hall._shade.floors[1].set_shader_parameter(w[1], val(w[2]))
				"beam": c.hall._shade.beam.set_shader_parameter(w[1], val(w[2]))
				"wall": c.hall._plaster.next_pass.set_shader_parameter(w[1], val(w[2]))
				"wood": 
					for m in [c.hall._wood_up, c.hall._wood_flat]: m.next_pass.set_shader_parameter(w[1], val(w[2]))
				"woodc":
					for m in [c.hall._wood_up, c.hall._wood_flat]: m.albedo_color = val(w[1])
				"people":
					for m in Cl._kept.values():
						if m is ShaderMaterial: m.set_shader_parameter(w[1], val(w[2]))
				"lamp":
					for n in c.hall.get_children():
						if n is SpotLight3D and n.name != "WallLight": n.set(w[1], val(w[2]))
				"back": c.hall.get_node("WallLight").set(w[1], val(w[2]))
				"out": c.hall.get_node("OutsideLight").set(w[1], val(w[2]))
				"air": c.hall.air.set(w[1], val(w[2]))
				"low": root.get_node("SpeedPanel").call("set_low_quality", w[1] == "1")
				"look": cam.transform = base * Transform3D(Basis(Vector3.UP, -atan(float(w[1]))) * Basis(Vector3.RIGHT, -atan(float(w[2]))), Vector3.ZERO); cam.fov = float(w[3]); b._screen.visible = false
				"home": cam.transform = base; cam.fov = fov; b._screen.visible = true
				"eval":
					var e := Expression.new(); if e.parse(l.strip_edges().substr(5), ["c", "b", "root", "cam", "files"]) == OK: print(e.execute([c, b, root, cam, ResourceLoader])) # files.load("...") gets a model or a picture
				"shot":
					for i in 3: await process_frame
					await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, w[1]])
				"time":
					for i in 3: await process_frame
					var t0 := Time.get_ticks_usec()
					for i in int(w[1]): await process_frame
					print("TIME %s %.0f ms a picture" % [l.strip_edges().substr(5), (Time.get_ticks_usec() - t0) / 1000.0 / int(w[1])])
				"show": c.hall.get_node(w[1]).visible = w[2] == "1"
				"quit": print("BYE"); OS.kill(OS.get_process_id())
		var f := FileAccess.open(out + "/done", FileAccess.WRITE); f.store_string("ok"); f.close()
func val(s: String) -> Variant: return str_to_var(s)
func flat(p: String) -> String:
	var s := FileAccess.get_file_as_string(p); var out := ""
	for l in s.split("\n"):
		if l.begins_with("#include"): out += flat(l.split("\"")[1]) + "\n"
		else: out += l + "\n"
	return out
