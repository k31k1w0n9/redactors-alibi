extends SceneTree
## the talk scene with Reyes or Sterling: the real view, and close views of the head in the same light. args: out who
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[0]; var who := a[1]
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	for i in 2: await process_frame
	var bay: Node3D = main.get_node("World3D/InterrogationBay3D"); root.get_node("CaseState").meet(StringName(who)); main._enter_interrogation(StringName(who)); await create_timer(.6).timeout
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_bay.png" % [out, who])
	var ih: Variant = main.get_node("HUDLayer/InterrogationHUD")
	for st in 1:
		ih._runner.advance(); await create_timer(.8).timeout
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_bay%d.png" % [out, who, st + 1])
	if a.size() > 2 and a[2] == "one": OS.kill(OS.get_process_id())
	main.get_node("HUDLayer").visible = false; bay.set_glass_state(&"COMPOSED", true)
	var skel: Skeleton3D = bay._active_skel; var cam := Camera3D.new(); bay.add_child(cam); cam.near = 0.05; cam.fov = 9.0; cam.environment = bay.bay_camera.environment; cam.current = true
	if a.size() > 2: root.size = Vector2i(440, 520); DisplayServer.window_set_size(root.size)
	for n: Node in bay.find_children("*", "MeshInstance3D", true, false):
		if not bay._active_rig.is_ancestor_of(n) and (n as MeshInstance3D).get_aabb().size.length() < 3.0: (n as MeshInstance3D).layers = 0
	await process_frame
	var c: Vector3 = skel.global_transform * (skel.get_bone_global_pose(skel.find_bone("eye_l")).origin + skel.get_bone_global_pose(skel.find_bone("eye_r")).origin) * 0.5 if false else (skel.to_global(skel.get_bone_global_pose(skel.find_bone("eye_l")).origin) + skel.to_global(skel.get_bone_global_pose(skel.find_bone("eye_r")).origin)) * 0.5
	var side: Vector3 = skel.to_global(skel.get_bone_global_pose(skel.find_bone("eye_l")).origin) - skel.to_global(skel.get_bone_global_pose(skel.find_bone("eye_r")).origin); side.y = 0.0; side = side.normalized(); var face := side.cross(Vector3.UP).normalized() * 1.0
	c += Vector3(0, -0.018, 0) - face * 0.07; var q := 0
	for t: float in [0.0, 0.75, -0.75, 1.5]:
		var dir := face.rotated(Vector3.UP, -t); cam.look_at_from_position(c + dir * 2.0, c); for i in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, who, q]); q += 1
	OS.kill(OS.get_process_id())
