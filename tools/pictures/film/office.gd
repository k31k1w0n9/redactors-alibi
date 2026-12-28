extends SceneTree
# the person behind the glass of Office 304. env OUT PIC ONLY T1 VIEW=hall|desk
var bones: Array = []
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var out: String = OS.get_environment("OUT"); var pic: String = OS.get_environment("PIC"); seed(3)
	var cs: Node = root.get_node("CaseState"); cs.progress_path = "user://pics.cfg"; cs.save_path = "user://pics.json"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); root.disable_3d = true
	for i in 3: await process_frame
	main.get_node("HUDLayer").visible = false; var o: Node3D = main.get("_office"); var w: Node3D = o._corridor_walker; var sk: Skeleton3D = w.find_children("*", "Skeleton3D", true, false)[0]
	for c in main.find_children("*", "CanvasLayer", true, false): c.visible = false
	var cam := Camera3D.new(); o.add_child(cam); cam.fov = 38.0; cam.position = Vector3(0.6, 1.5, -0.9); cam.look_at(o.to_global(Vector3(-2.6, 1.35, -0.8))); cam.make_current()
	var fps := float(OS.get_environment("FPS") if OS.has_environment("FPS") else "30"); var only: Array = Array(OS.get_environment("ONLY").split(",", false)).map(func(x: String) -> int: return int(round(float(x) * fps))); var k := 0; var start := Time.get_ticks_msec()
	o._walker_time = 0.0; seed(3)
	for i in int(float(OS.get_environment("T1")) * fps):
		var wants: bool = pic != "none" and i in only; root.disable_3d = not wants; await process_frame; cam.make_current(); w.visible = true
		if wants: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/f%04d.png" % [out, i]); k += 1
		var one := {}
		for b in sk.get_bone_count():
			var x: Transform3D = o.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(b); one[sk.get_bone_name(b)] = [x.basis.x.x, x.basis.x.y, x.basis.x.z, x.basis.y.x, x.basis.y.y, x.basis.y.z, x.basis.z.x, x.basis.z.y, x.basis.z.z, x.origin.x, x.origin.y, x.origin.z]
		bones.append(one)
	print("pictures ", k, " ms ", Time.get_ticks_msec() - start)
	var fl := FileAccess.open(out + "/bones.json", FileAccess.WRITE); fl.store_string(JSON.stringify(bones)); fl.close(); OS.kill(OS.get_process_id())
