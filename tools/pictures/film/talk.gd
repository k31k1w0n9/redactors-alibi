extends SceneTree
# Reyes at the desk: listens, answers, lies, is caught. env OUT, PIC=game|side|front|none, HUD=1, ONLY="1.0,2.0", T0 T1. Run with --fixed-fps 30
var bones: Array = []
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var out: String = OS.get_environment("OUT"); var pic: String = OS.get_environment("PIC"); seed(3)
	var cs: Node = root.get_node("CaseState"); cs.progress_path = "user://pics.cfg"; cs.save_path = "user://pics.json"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); root.disable_3d = true
	for i in 3: await process_frame
	var bay: Node3D = main.get_node("World3D/InterrogationBay3D"); var who := StringName(OS.get_environment("WHO") if OS.has_environment("WHO") else "reyes"); cs.meet(who); main._enter_interrogation(who); await create_timer(1.0).timeout
	var hud: CanvasItem = main.get_node("HUDLayer/InterrogationHUD"); var layer: CanvasLayer = main.get_node("HUDLayer")
	if not OS.has_environment("HUD"): layer.visible = false
	bay.set_glass_state(&"COMPOSED", true); if bay.has_method("person_says"): bay.person_says(0)
	var skel: Skeleton3D = bay._active_skel; var cam: Camera3D = bay.bay_camera
	if pic == "side" or pic == "front":
		cam = Camera3D.new(); bay.add_child(cam); cam.near = 0.05; cam.fov = 26.0; cam.environment = bay.bay_camera.environment
		var c: Vector3 = skel.to_global(Vector3(0.0, 1.27, 0.12)); cam.look_at_from_position(c + (Vector3(2.4, 0.15, 0.5) if pic == "side" else Vector3(-0.9, 0.12, 2.2)), c); cam.make_current(); bay._bay_glass_pane.visible = false
	if pic == "zoom": # the game's own camera, only closer
		cam.fov = 17.6; cam.basis = cam.basis * Basis(Vector3.UP, atan(0.146)) * Basis(Vector3.RIGHT, -atan(0.060)); bay.set_process(false)
	if pic != "none": root.disable_3d = false
	var fps: float = float(OS.get_environment("FPS")) if OS.has_environment("FPS") else 30.0
	var plan := [[3.6, &"COMPOSED", 60], [7.6, &"DECEPTION", 52], [11.0, &"TRAP_SPRUNG", 0]]
	var t0: float = float(OS.get_environment("T0")) if OS.has_environment("T0") else 0.0; var t1: float = float(OS.get_environment("T1")) if OS.has_environment("T1") else 17.0
	var only: Array = Array(OS.get_environment("ONLY").split(",", false)).map(func(x: String) -> int: return int(round(float(x) * fps)))
	var start: int = Time.get_ticks_msec(); var k: int = 0; root.disable_3d = pic == "none" or t0 > 0.0 or not only.is_empty()
	for i in int(14.6 * fps):
		var t: float = i / fps
		while not plan.is_empty() and t >= plan[0][0] - 0.001:
			var q: Array = plan.pop_front(); bay.set_glass_state(q[1]); if bay.has_method("person_says"): bay.person_says(q[2])
		var wants: bool = pic != "none" and ((only.is_empty() and t >= t0 - 0.001 and t < t1 - 0.001) or i in only)
		if pic != "none": root.disable_3d = not wants
		await process_frame
		if wants:
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/f%04d.png" % [out, i]); k += 1
			if k < 4 or k % 20 == 0: printerr("pic ", k, " at ", Time.get_ticks_msec() - start)
		if pic != "none" and only.is_empty() and t > t1: break
		var one := {}
		for b in skel.get_bone_count():
			var x: Transform3D = bay.global_transform.affine_inverse() * skel.global_transform * skel.get_bone_global_pose(b); one[skel.get_bone_name(b)] = [x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z, x.origin.x, x.origin.y, x.origin.z]
		bones.append(one)
	print("pictures ", k, " ms ", Time.get_ticks_msec() - start)
	var fl := FileAccess.open(out + "/bones.json", FileAccess.WRITE); fl.store_string(JSON.stringify(bones)); fl.close(); OS.kill(OS.get_process_id())
