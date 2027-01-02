extends SceneTree
# evidence photos taken inside the real game, with a small flash light at the camera
var m; var cam := Camera3D.new(); var fl := OmniLight3D.new()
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
	var W: String = OS.get_environment("ONLY")
	# The door of 304 stays shut and nobody walks in the hall, only on "S-glass" somebody stands behind the glass
	m._office.set_process(false); m._office._set_door(0.0); var walker: Node3D = m._office.find_child("CorridorSilhouette", true, false)
	# name: camera, what it looks at, lens, small lamp at the camera
	var L := {
		"P-01": [Vector3(-.30, 1.02, .34), Vector3(-.735, .80, -.06), 26.0, .35],
		"P-02": [Vector3(-.40, 1.22, .55), Vector3(-.77, .78, .02), 26.0, .35],
		"P-03": [Vector3(-.52, 1.28, .92), Vector3(-1.06, .80, .20), 32.0, .35],
		"P-04": [Vector3(.02, 1.16, -1.32), Vector3(.235, .972, -1.645), 25.0, .22], # the corner itself, from close up
		"P-05": [Vector3(-.18, .74, 1.27), Vector3(-.41, 0, .955), 34.0, 1.6],
		"P-06": [Vector3(-3.05, 1.20, -.40), Vector3(-2.74, 1.080, -.553), 26.0, .5],  # the side of the lock that the hall sees
		"P-07": [Vector3(-3.84, 1.46, 6.86), Vector3(-3.80, .81, 7.375), 34.0, .35],
		"P-08": [Vector3(-2.90, 1.50, 2.78), Vector3(-5.18, 1.46, 2.78), 52.0, .35],  # the glass of 305 and the map beside it
		"S-glass": [Vector3(-1.32, 1.52, -.93), Vector3(-2.70, 1.44, -.97), 40.0, .0],
		"S-desk": [Vector3(.1, 1.72, 1.95), Vector3(-.12, .84, -.2), 50.0, .0],
		"S-door": [Vector3(-4.45, 1.50, .35), Vector3(-2.75, 1.22, -.90), 50.0, .0],
	}
	# the places of the things on and around the desk are written as you see them from the door, like in Office304Builder
	var desk: Transform3D = (m._office.find_child("Furniture304", true, false) as Node3D).global_transform
	for k in ["P-01", "P-02", "P-03", "P-04", "P-05", "S-desk"]:
		L[k][0] = desk * (L[k][0] as Vector3); L[k][1] = desk * (L[k][1] as Vector3)
	for k in L:
		if W != "" and not W.split(",").has(k): continue
		walker.visible = k == "S-glass"; walker.position.z = -1.0
		m._office.light_the_glass(0.0 if (L[k][0] as Vector3).x < -2.7 else 1.0) # in the hall all light comes from its lamps
		await shot(k, L[k][0], L[k][1], L[k][2], L[k][3])
	for who in {"reyes": Vector3(-.167, .034, -1), "marsh": Vector3(-.176, .080, -1)}:
		if W != "" and not W.split(",").has(who): continue
		m._enter_interrogation(StringName(who)); await create_timer(.5).timeout
		var b: Transform3D = m._bay.bay_camera.global_transform; var d: Vector3 = b.basis * ({"reyes": Vector3(-.167, .034, -1), "marsh": Vector3(-.176, .080, -1)}[who] as Vector3)
		await shot(who, b.origin, b.origin + d, 14.8 if who == "marsh" else 12.5, .12)
	quit()
