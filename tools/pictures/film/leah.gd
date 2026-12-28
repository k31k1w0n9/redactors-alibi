extends SceneTree
# Leah: comes through the door (2.95 s), says two lines, listens. env OUT, PIC=game|side|near|none, T0 T1, ONLY, FPS. Run with --fixed-fps 30
var bones: Array = []
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var out: String = OS.get_environment("OUT"); var pic: String = OS.get_environment("PIC"); seed(3)
	var cs: Node = root.get_node("CaseState"); cs.progress_path = "user://pics.cfg"; cs.save_path = "user://pics.json"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); root.disable_3d = true
	for i in 3: await process_frame
	main.get_node("HUDLayer").visible = false
	var W: GDScript = load("res://scenes/world/morning_desk_3d.gd"); var w: Node3D = W.new(); w.position = load("res://scenes/ui/morning_desk.gd").WORLD_AT; main.get_node("World3D").add_child(w)
	for i in 3: await process_frame
	for other: Node in main.get_node("World3D").get_children(): if other != w and other is Node3D and (other as Node3D).position == w.position: (other as Node3D).visible = false # the room of the title page stands in the same place. With both, a second door shows behind the open one
	w.set_door(0.0); w.set_eye(&"leah"); w.set_leah_here(true); w.set_focus(3.6); w.camera.current = true
	for c in root.get_children(): if c is CanvasLayer: c.visible = false
	for c in main.find_children("*", "CanvasLayer", true, false): c.visible = false
	var cam: Camera3D = w.camera; var fps: float = float(OS.get_environment("FPS")) if OS.has_environment("FPS") else 30.0
	if pic == "side":
		cam = Camera3D.new(); w.add_child(cam); cam.fov = 40.0; cam.environment = w.camera.environment; var c := Vector3(0.4, 0.95, -1.7); cam.position = Vector3(-2.2, 1.2, -1.2); cam.basis = Basis.looking_at(c - cam.position)
	if pic == "near":
		cam = Camera3D.new(); w.add_child(cam); cam.fov = 26.0; cam.environment = w.camera.environment; var c := Vector3(0.0, 1.20, -1.02); cam.position = Vector3(0.45, 1.30, 0.75); cam.basis = Basis.looking_at(c - cam.position)
	cam.make_current()
	if pic != "none": root.disable_3d = false
	var t0: float = float(OS.get_environment("T0")) if OS.has_environment("T0") else 0.0; var t1: float = float(OS.get_environment("T1")) if OS.has_environment("T1") else 9.0
	var only: Array = Array(OS.get_environment("ONLY").split(",", false)).map(func(x: String) -> int: return int(round(float(x) * fps)))
	var k: int = 0; var start: int = Time.get_ticks_msec(); var said: int = 0; var sk: Skeleton3D = w._skeleton
	for i in int(minf(t1, 16.0) * fps) + 1:
		var t: float = i / fps
		w.set_door(smoothstep(0.0, 0.75, t) - smoothstep(2.05, 2.85, t))
		if t < 3.2: w.walk_leah_in(0.5 - 0.5 * cos(PI * clampf((t - 0.45) / 2.5, 0.0, 1.0)))
		if t >= 3.4 and said == 0: said = 1; w.say(1.7, 0.45)
		if t >= 6.4 and said == 1: said = 2; w.say(1.9, 0.0)
		if t < 1.75: w.set_focus(lerpf(0.95, 3.6, clampf((t - 0.25) / 0.7, 0.0, 1.0)))
		else: w.set_focus(lerpf(3.6, 1.9, clampf((t - 1.75) / 0.9, 0.0, 1.0)))
		var wants: bool = pic != "none" and ((only.is_empty() and t >= t0 - 0.001 and t < t1 - 0.001) or i in only)
		if pic != "none": root.disable_3d = not wants
		await process_frame
		if pic == "side" or pic == "near": cam.make_current()
		if wants:
			await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/f%04d.png" % [out, i]); k += 1
			if k < 4 or k % 20 == 0: printerr("pic ", k, " at ", Time.get_ticks_msec() - start)
		var one := {}
		for b in sk.get_bone_count():
			var x: Transform3D = w.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(b); one[sk.get_bone_name(b)] = [x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z, x.origin.x, x.origin.y, x.origin.z]
		bones.append(one)
	print("pictures ", k, " ms ", Time.get_ticks_msec() - start)
	var fl := FileAccess.open(out + "/bones.json", FileAccess.WRITE); fl.store_string(JSON.stringify(bones)); fl.close(); OS.kill(OS.get_process_id())
