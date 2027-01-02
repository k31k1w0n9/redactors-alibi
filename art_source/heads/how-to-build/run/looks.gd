extends SceneTree
## the looks of a person in the talk scene: the real view for every state (big), and close views in the same light. args: out who [real|close|both]
const ST: Array[StringName] = [&"COMPOSED", &"EVASIVE", &"DECEPTION", &"TRAP_SPRUNG"]
func _initialize() -> void: _run.call_deferred()
func snap(to: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(to)
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[0]; var who := a[1]; var what := a[2] if a.size() > 2 else "both"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	for i in 2: await process_frame
	var bay: Node3D = main.get_node("World3D/InterrogationBay3D"); root.get_node("CaseState").meet(StringName(who)); main._enter_interrogation(StringName(who)); await create_timer(.5).timeout
	main.get_node("HUDLayer").visible = false; var face: Node = bay._active_rig.get_node_or_null("TalkingFace")
	if face: face.is_still = true
	if what != "close":
		for s in ST: bay.set_glass_state(s, true); await snap("%s/real_%s.png" % [out, s])
		if face: face.says(200); face.set_process(false); face._put(&"talk", 1.0); bay.set_glass_state(&"COMPOSED", true); face._put(&"talk", 1.0); await snap("%s/real_TALK.png" % out); face._put(&"talk", 0.0); face._put(&"blink", 1.0); await snap("%s/real_BLINK.png" % out); face._put(&"blink", 0.0); face.says(0); face.set_process(true)
	if what == "real": OS.kill(OS.get_process_id())
	var skel: Skeleton3D = bay._active_skel; var cam := Camera3D.new(); bay.add_child(cam); cam.near = 0.05; cam.fov = 8.4; cam.environment = bay.bay_camera.environment; cam.current = true
	root.size = Vector2i(560, 640); DisplayServer.window_set_size(root.size)
	if bay._bay_glass_pane: bay._bay_glass_pane.layers = 0; for n: Node in bay._bay_glass_pane.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).layers = 0
	for s in ST:
		bay.set_glass_state(s, true)
		for i in 2: await process_frame
		var l: Vector3 = skel.to_global(skel.get_bone_global_pose(skel.find_bone("eye_l")).origin); var r: Vector3 = skel.to_global(skel.get_bone_global_pose(skel.find_bone("eye_r")).origin); var c := (l + r) * 0.5; var side := (l - r).normalized(); var f := side.cross(Vector3.UP).normalized(); c += Vector3(0, -0.022, 0) - f * 0.07; var q := 0
		for t: float in [0.0, 0.62, -0.62]: cam.look_at_from_position(c + f.rotated(Vector3.UP, -t) * 2.0, c); await snap("%s/%s_%d.png" % [out, s, q]); q += 1
	OS.kill(OS.get_process_id())
