extends SceneTree
# evidence photos taken inside the real game, with a small flash light at the camera
var m; var cam := Camera3D.new(); var fl := OmniLight3D.new()
func at(n: String) -> Vector3:
	for x in m._office.find_children(n, "Node3D", true, false): return x.global_position
	return Vector3.ZERO
func shot(n: String, p: Vector3, t: Vector3, fov: float, e := .35) -> void:
	cam.global_position = p; cam.look_at(t); cam.fov = fov; cam.current = true; fl.light_energy = e; fl.omni_range = 5.0
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("/tmp/shots/ph_%s.png" % n); print("shot ", n)
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	for i in 6: await process_frame
	root.get_node("ScreenStack").clear_all(); m.get_node("HUDLayer").visible = false; m._player.is_active = false
	root.add_child(cam); cam.add_child(fl); fl.position = Vector3(.12, .15, 0); fl.light_color = Color(.86, .93, 1)
	var hp := at("HeelPrintA"); var hb := at("HeelPrintB"); print("heel ", hp, hb); for n in m._office.find_child("Clue_P-06", true, false).find_children("*", "MeshInstance3D", true, false): print("door ", n.name, " ", n.global_position)
	for n in m._office.find_child("Clue_P-02", true, false).find_children("*", "MeshInstance3D", true, false): print("mug ", n.name, " ", n.global_transform * n.get_aabb())
	var W: String = OS.get_environment("ONLY")
	# The door of 304 stays shut and nobody walks in the hall, only on "S-glass" somebody stands behind the glass
	m._office.set_process(false); m._office._set_door(0.0); var walker: Node3D = m._office.find_child("CorridorSilhouette", true, false)
	# name: camera, what it looks at, lens, small lamp at the camera
	var L := {
		"P-01": [Vector3(-.35, 1.0, .3), Vector3(-.745, .8, -.045), 24.0, .35],
		"P-02": [Vector3(-.72, 1.2, .42), Vector3(-.9, .78, 0), 28.0, .35],
		"P-03": [Vector3(.2, 1.25, .75), Vector3(.58, .79, .05), 32.0, .35],
		"P-04": [Vector3(-.12, 1.28, -1.02), Vector3(.24, .93, -1.66), 30.0, .35], # the corner itself, from close up
		"P-05": [Vector3(1.05, .62, .66), Vector3(.45, .0, .73), 34.0, 1.1],
		"P-06": [Vector3(-3.16, 1.24, -.30), Vector3(-2.74, 1.02, -.60), 34.0, .5],  # the side of the lock that the hall sees
		"P-07": [Vector3(-3.86, 1.50, 6.80), Vector3(-3.80, .80, 7.38), 40.0, .35],
		"P-08": [Vector3(-4.62, 1.55, 2.86), Vector3(-2.76, 1.46, 2.86), 52.0, .35],  # the glass of 305 and the map beside it
		"S-glass": [Vector3(-.75, 1.52, -.85), Vector3(-2.70, 1.38, -.95), 34.0, .0],
		"S-desk": [Vector3(.3, 1.7, 1.75), Vector3(-.1, .85, -.3), 48.0, .0],
		"S-door": [Vector3(-4.45, 1.50, .35), Vector3(-2.75, 1.22, -.90), 50.0, .0],
	}
	for k in L:
		if W != "" and not W.split(",").has(k): continue
		walker.visible = k == "S-glass"; walker.position.z = -1.0
		await shot(k, L[k][0], L[k][1], L[k][2], L[k][3])
	for who in {"reyes": Vector3(-.167, .034, -1), "marsh": Vector3(-.176, .080, -1)}:
		if W != "" and not W.split(",").has(who): continue
		m._enter_interrogation(StringName(who)); await create_timer(.5).timeout
		var b: Transform3D = m._bay.bay_camera.global_transform; var d: Vector3 = b.basis * ({"reyes": Vector3(-.167, .034, -1), "marsh": Vector3(-.176, .080, -1)}[who] as Vector3)
		await shot(who, b.origin, b.origin + d, 14.8 if who == "marsh" else 12.5, .12)
	quit()
