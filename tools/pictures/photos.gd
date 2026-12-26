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
	var L := {"P-01": [Vector3(-.35, 1.0, .3), Vector3(-.745, .8, -.045), 24.0], "P-02": [Vector3(-.72, 1.2, .42), Vector3(-.9, .78, 0), 28.0], "P-03": [Vector3(.2, 1.25, .75), Vector3(.58, .79, .05), 32.0],
		"P-04": [Vector3(-.3, 1.35, -.85), Vector3(.28, .88, -1.66), 36.0], "P-05": [Vector3(1.05, .62, .66), Vector3(.45, .0, .73), 34.0], "P-06": [Vector3(-1.5, 1.32, 1.35), Vector3(-1.86, 1.06, 1.97), 38.0],
		"P-07": [Vector3(-3.55, 1.55, 3.3), Vector3(-4.55, .95, 3.85), 46.0], "P-08": [Vector3(-1.25, 1.6, 3.75), Vector3(-1.35, 1.56, 2.48), 44.0], "S-glass": [Vector3(-.5, 1.55, -.75), Vector3(-2.66, 1.35, -.98), 42.0], "S-desk": [Vector3(.3, 1.7, 1.75), Vector3(-.1, .85, -.3), 48.0], "S-door": [Vector3(-1.2, 1.5, -.3), Vector3(-2.2, 1.1, 1.9), 52.0]}
	for k in L:
		if W != "" and not W.split(",").has(k): continue
		await shot(k, L[k][0], L[k][1], L[k][2], 0.0 if k.begins_with("S-") else (1.1 if k in ["P-05", "P-06"] else .35))
	for who in {"reyes": Vector3(-.167, .034, -1), "marsh": Vector3(-.176, .080, -1)}:
		if W != "" and not W.split(",").has(who): continue
		m._enter_interrogation(StringName(who)); await create_timer(.5).timeout
		var b: Transform3D = m._bay.bay_camera.global_transform; var d: Vector3 = b.basis * ({"reyes": Vector3(-.167, .034, -1), "marsh": Vector3(-.176, .080, -1)}[who] as Vector3)
		await shot(who, b.origin, b.origin + d, 14.8 if who == "marsh" else 12.5, .12)
	quit()
