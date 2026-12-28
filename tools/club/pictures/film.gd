extends SceneTree
var b: Variant; var cam: Camera3D; var c: Variant
## A real bout in the club of the whole game, saved as pictures. film.sh starts it, README.md here says what the numbers mean.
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
	Engine.time_scale = 1.0; c = main._club; c._open_screen(); c.step = &"BOUT"; c.talk.quiet(); c.has_mask = true; c.knows_varga = true; c.goal_changed.emit()
	b = c.bout; var N := load("res://scenes/fencing/fencing_numbers.gd"); var B := load("res://scenes/fencing/fencing_bout.gd"); b.somebody_gone = false; b.only_marsh = false; b.member_here = false
	var a := OS.get_cmdline_user_args(); var from := float(a[3]); var to := float(a[4]); var every := int(a[5]); var views := a[6].split(","); var sd := int(a[1])
	cam = Camera3D.new(); b.add_child(cam); cam.near = 0.05; cam.environment = c.hall.air
	seed(sd); b.start(&"A", sd); b.helper = load("res://tests/fencing_players.gd").new(b.bout, StringName(a[2])); b.helper.set("sees", float(a[7]) if a.size() > 7 else 0.39)
	b.set_process(false); c.set_process(false); c.referee.set_process(false); c.hall.set_process(false); b._you.visible = true; b._other.visible = true; b._member.visible = false
	if OS.has_environment("SCALE"): root.scaling_3d_scale = float(OS.get_environment("SCALE"))
	var segs: Array = []; if OS.has_environment("SEG"): for q in OS.get_environment("SEG").split(","): segs.append(q.split("-"))
	var n := 0; var log := FileAccess.open(out + "/what.txt", FileAccess.WRITE); var read := 0; var frame := 0; var after := 0.0; var t := 0.0
	while t < to and after < 4.5:
		b._process(1.0 / 60.0); c.referee._process(1.0 / 60.0); frame += 1; t += 1.0 / 60.0; var said := ""
		if not b.running: after += 1.0 / 60.0
		while read < b._read:
			var e: Dictionary = b.bout.events[read]; read += 1; said += " %s%s" % [{-1: "", 0: "H.", 1: "S."}[e.who], e.what]
		if said != "" or (t >= from and frame % every == 0): log.store_line("%.2f f%04d %s" % [t, n, said])
		if t < from or frame % every != 0: continue
		if OS.has_environment("SIGNS"): log.store_line("Z %04d %.3f %s %.4f" % [n, t, c.referee._sign, c.referee._free])
		if segs.size() > 0 and not segs.any(func(g): return t >= float(g[0]) and t <= float(g[1])): n += 1; continue
		root.disable_3d = false
		for v in views:
			if v == "game": b.camera().make_current(); b._screen.visible = true
			else: b._screen.visible = false; c.referee.visible = false; c.hall.machine.visible = false; place(v)
			await process_frame; await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [out, v, n], 0.93)
		n += 1; root.disable_3d = true
	log.store_line("%.2f end score %s running %s phase %s" % [t, b.bout.score, b.running, b.bout.phase]); log.close(); OS.kill(OS.get_process_id())
func place(v: String) -> void:
	var y: Vector3 = b._you.position; var o: Vector3 = b._other.position; var dy: float = b.bout.a.disp; var do_: float = b.bout.b.disp
	var mid := Vector3((y.x + dy * 0.7 + o.x - do_ * 0.7) * 0.5, 0.85, 0.0); var at := Vector3.ZERO; var to := mid; var fov := 30.0
	match v:
		"side": var g: float = absf(o.x - y.x) + 2.0; at = mid + Vector3(0, 0.25, 6.2); to = mid + Vector3(0, -0.02, 0); fov = clampf(rad_to_deg(2.0 * atan(g * 0.5 / 6.2 / root.get_visible_rect().size.aspect())), 12.0, 50.0); at.z = 3.4; fov = clampf(rad_to_deg(2.0 * atan(g * 0.5 / 3.4 / root.get_visible_rect().size.aspect())), 28.0, 60.0)
		"far": var g: float = absf(o.x - y.x) + 2.0; at = mid + Vector3(0, 0.25, -2.3); to = mid + Vector3(0, -0.02, 0); fov = clampf(rad_to_deg(2.0 * atan(g * 0.5 / 2.3 / root.get_visible_rect().size.aspect())), 40.0, 75.0)
		"hale": to = Vector3(y.x + dy * 0.7, 0.95, 0.0); at = to + Vector3(1.0, 0.35, 2.6); fov = 40.0
		"haleb": to = Vector3(y.x + dy * 0.7, 0.95, 0.0); at = to + Vector3(-1.6, 0.45, 2.2); fov = 40.0
		"ster": to = Vector3(o.x - do_ * 0.7, 0.95, 0.0); at = to + Vector3(-1.9, 0.30, 1.9); fov = 40.0
		"sterb": to = Vector3(o.x - do_ * 0.7, 0.95, 0.0); at = to + Vector3(1.8, 0.40, 2.0); fov = 40.0
		"head": to = b._you.to_global(b._you._bone[&"head"].origin) + Vector3(0, 0.05, 0); at = to + Vector3(-0.75, 0.18, 0.95); fov = 28.0
		"feet": to = Vector3(mid.x, 0.18, 0.0); at = to + Vector3(0, 0.45, 2.9); var g: float = absf(o.x - y.x) + 1.7; fov = clampf(rad_to_deg(2.0 * atan(g * 0.5 / 2.9 / root.get_visible_rect().size.aspect())), 12.0, 60.0)
	cam.fov = fov; cam.look_at_from_position(b.to_global(at), b.to_global(to)); cam.make_current()
