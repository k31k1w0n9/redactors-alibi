extends SceneTree
## Real game pictures. Loads the real main scene, adds a camera, saves PNGs. Changes nothing in the project.
var A := {"cams": "t1", "frames": "4", "out": "/tmp/shots", "tag": "game", "hud": "1", "walker": ""}
const CAM := {
	"old1": [Vector3(.62, 1.36, 1.56), Vector3(-.30, 1.24, -1.10), 58.0], "old3": [], "spawn": [Vector3(.25, 1.63, 1.85), Vector3(.25, 1.50, -1.5), 68.0],
	"door": [Vector3(-2.2, 1.6, 1.4), Vector3(.3, .9, -1.6), 62.0], "east": [Vector3(2.1, 1.55, 1.9), Vector3(-1.2, 1.0, -1.4), 62.0], "north": [Vector3(-1.9, 1.6, -1.9), Vector3(.5, .9, 1.4), 62.0], "corr": [Vector3(-3.9, 1.6, 3.4), Vector3(-3.6, 1.3, -2.0), 62.0], "desk": [Vector3(.10, 1.45, .80), Vector3(.05, .78, -.35), 50.0], "cred": [Vector3(.9, 1.45, -.75), Vector3(1.05, .95, -1.9), 45.0]}
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	for s in OS.get_cmdline_user_args(): var p := s.split("=", true, 1); if p.size() == 2: A[p[0]] = p[1]
	if A.has("size"): var z = A.size.split("x"); root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED if A.get("native","0") == "1" else root.content_scale_mode; root.size = Vector2i(int(z[0]), int(z[1])); DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	for i in 2: await process_frame
	var w: Node3D = main.get_node("World3D"); var cam := Camera3D.new(); w.add_child(cam); cam.current = true
	if A.hud == "0": main.get_node("HUDLayer").visible = false
	var off := w.get_node("Office304Builder")
	for c in A.cams.split(","):
		var t0 := Time.get_ticks_msec()
		if c == "t1":
			var o: Vector3 = off.get("TARGET1_CAM") if off.get("TARGET1_CAM") != null else Vector3(.745, 1.2, 1.175)
			cam.fov = 45.4176; cam.transform = Transform3D(Basis(Vector3(.92622412, -.00964785, -.37684984), Vector3(-.00959602, .9987451, -.04915433).normalized(), Vector3(.37685117, .04914418, .92496921)).orthonormalized(), o)
		else: cam.fov = CAM[c][2]; cam.look_at_from_position(CAM[c][0], CAM[c][1])
		if A.walker != "" and off.get("_corridor_walker"): off.set_process(false); off.get("_corridor_walker").position.z = float(A.walker)
		for i in int(A.frames): await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [A.out, A.tag, c]); print("shot ", c, " ", root.get_texture().get_size(), " ", Time.get_ticks_msec() - t0, "ms")
	quit()
