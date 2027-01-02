extends SceneTree
## Leah at the desk in the morning: calm, talk, smile, smile and talk, blink. args: out
func _initialize() -> void: _run.call_deferred()
func snap(to: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(to)
func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]; var w: Node3D = load("res://scenes/world/morning_desk_3d.gd").new(); root.add_child(w); await process_frame
	w.set_door(0.0); w.set_leah_here(true); w.camera.current = true; w.walk_leah_in(1.0); w.set_eye(&"leah"); w.set_focus(1.9); await create_timer(.6).timeout; w.set_process(false)
	for s: Array in [["calm", 0, 0, 0], ["worry", 0, 0, 0, 1], ["talk", 1, 0, 0], ["smile", 0, .45, 0], ["smile_full", 0, 1, 0], ["smile_talk", .8, .45, 0], ["blink", 0, 0, 1]]:
		w._shape("talk", s[1]); w._shape("smile", s[2]); w._shape("blink", s[3]); w._shape("worry", .85 if s[0] == "worry" else 0.0); await snap("%s/real_%s.png" % [out, s[0]])
	var cam := Camera3D.new(); w.add_child(cam); cam.fov = 8.4; cam.environment = w.camera.environment; var k: Skeleton3D = w._skeleton; var c: Vector3 = k.to_global(k.get_bone_global_pose(k.find_bone("head")).origin); cam.current = true; root.size = Vector2i(560, 640); DisplayServer.window_set_size(root.size); print("head ", c, " cam ", w.camera.global_position)
	c += Vector3(0, .06, 0); var f: Vector3 = (w.camera.global_position - c); f.y = 0; f = f.normalized()
	for s: Array in [["calm", 0, 0, 0], ["worry", 0, 0, 0, 1], ["talk", 1, 0, 0], ["smile", 0, .45, 0], ["smile_full", 0, 1, 0], ["smile_talk", .8, .45, 0], ["blink", 0, 0, 1]]:
		w._shape("talk", s[1]); w._shape("smile", s[2]); w._shape("blink", s[3]); w._shape("worry", .85 if s[0] == "worry" else 0.0); var q := 0
		for t: float in [0.0, 0.62]: cam.look_at_from_position(c + f.rotated(Vector3.UP, t) * 2.0, c); await snap("%s/%s_%d.png" % [out, s[0], q]); q += 1
	OS.kill(OS.get_process_id())
