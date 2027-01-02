extends SceneTree
## one person goes through the talk: calm and talking, looks away, lies, is caught, calm again. Every frame is saved. args: out who real|close. Run with --fixed-fps 20
const PLAN: Array = [[0.0, &"COMPOSED", 46], [3.2, &"EVASIVE", 40], [6.2, &"DECEPTION", 52], [9.8, &"TRAP_SPRUNG", 30], [13.6, &"COMPOSED", 0]]
const LENGTH: float = 15.0
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[0]; var who := a[1]; var is_close: bool = a[2] == "close"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	for i in 2: await process_frame
	var bay: Node3D = main.get_node("World3D/InterrogationBay3D"); root.get_node("CaseState").meet(StringName(who)); main._enter_interrogation(StringName(who))
	for i in 12: await process_frame
	main.get_node("HUDLayer").visible = false; var face: Node = bay._active_rig.get_node("TalkingFace"); bay.set_glass_state(&"COMPOSED", true)
	for i in 4: await process_frame
	if is_close:
		var skel: Skeleton3D = bay._active_skel; var cam := Camera3D.new(); bay.add_child(cam); cam.near = 0.05; cam.fov = 10.5; cam.environment = bay.bay_camera.environment; var at: Vector3 = bay.bay_camera.global_position; var l: Vector3 = skel.to_global(skel.get_bone_global_pose(skel.find_bone("eye_l")).origin); var r: Vector3 = skel.to_global(skel.get_bone_global_pose(skel.find_bone("eye_r")).origin); var c := (l + r) * 0.5 + Vector3(0, -0.03, 0); cam.look_at_from_position(c + (at - c).normalized() * 1.9, c); cam.current = true
		if bay._bay_glass_pane:
			bay._bay_glass_pane.layers = 0
			for n: Node in bay._bay_glass_pane.find_children("*", "MeshInstance3D", true, false): (n as MeshInstance3D).layers = 0
	var next := 0; var t := 0.0; var n := 0
	while t < LENGTH:
		if next < PLAN.size() and t >= PLAN[next][0]: bay.set_glass_state(PLAN[next][1], false); face.says(PLAN[next][2]); next += 1
		await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [out, n], 0.94); n += 1; t += 0.05
	print("frames ", n); OS.kill(OS.get_process_id())
