extends SceneTree
## The photo of six on Hale's desk: a summer party, a long table, and an empty chair in the middle. Made with the real people of the game, in the game engine.
## HEADS = the folder with the two heads that tools/blender/v2/victor_novak/export4.py builds. Then photo_of_six.py makes a colour print of it.
func glb(p: String) -> Node3D:
	if p.begins_with("res://"): return load(p).instantiate()
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(p, s); return d.generate_scene(s)
func m(c: Color, r := .8, e := 0.0) -> StandardMaterial3D:
	var x := StandardMaterial3D.new(); x.albedo_color = c; x.roughness = r
	if e > 0.0: x.emission_enabled = true; x.emission = c; x.emission_energy_multiplier = e
	return x
func put(mesh: Mesh, at: Vector3, mat: Material, turn := Vector3.ZERO, on: Node = null) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.position = at; n.rotation_degrees = turn; n.material_override = mat; (root if on == null else on).add_child(n); return n
func box(s: Vector3) -> BoxMesh: var b := BoxMesh.new(); b.size = s; return b
func cyl(a: float, b: float, h: float) -> CylinderMesh: var c := CylinderMesh.new(); c.top_radius = a; c.bottom_radius = b; c.height = h; return c
func ball(r: float) -> SphereMesh: var c := SphereMesh.new(); c.radius = r; c.height = r * 2; return c
func turn_head(n: Node3D, yaw: float, pitch := 0.0) -> void:
	for s: Skeleton3D in n.find_children("*", "Skeleton3D", true, false):
		var i := s.find_bone("head")
		if i >= 0: s.set_bone_pose_rotation(i, s.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.UP, deg_to_rad(yaw)) * Quaternion(Vector3.RIGHT, deg_to_rad(pitch)))
func _initialize() -> void: call_deferred("_go")
func _go() -> void:
	seed(5)
	var env := Environment.new(); env.background_mode = 1; env.background_color = Color(.66,.80,.90); env.ambient_light_source = 2; env.ambient_light_color = Color(.80,.88,1); env.ambient_light_energy = .75; env.tonemap_mode = 4; env.ssao_enabled = true
	var we := WorldEnvironment.new(); we.environment = env; root.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-52, -38, 0); sun.shadow_enabled = true; sun.light_energy = 1.7; sun.light_color = Color(1, .93, .80); root.add_child(sun)
	var cam := Camera3D.new(); root.add_child(cam); cam.current = true; cam.fov = 22.6; cam.position = Vector3(-.02, 1.72, 5.0); cam.look_at(Vector3(-.02, 1.58, 0))
	var a := CameraAttributesPractical.new(); a.dof_blur_far_enabled = true; a.dof_blur_far_distance = 5.5; a.dof_blur_far_transition = 1.6; a.dof_blur_amount = .20; cam.attributes = a
	var who := [["res://assets/characters/char_marsh_office.glb", -1.24, .02, 14.0, 6.0], ["res://assets/characters/char_reyes_1968_v2.glb", -.86, .04, 6.0, 4.0], ["res://assets/characters/char_leah_1968.glb", -.43, -.03, 4.0, 3.0], [OS.get_environment("HEADS") + "/char_victor_photo.glb", .45, .05, -5.0, -8.0], [OS.get_environment("HEADS") + "/char_novak_photo.glb", .90, .0, -10.0, -4.0]]
	for w in who:
		var n := glb(w[0]); root.add_child(n); n.position = Vector3(w[1], w[2], -.05 - .12 * float(absf(w[1]) > .8 and absf(w[1]) < 1.0)); n.rotation_degrees.y = w[3]; turn_head(n, w[4])
		var b := n.find_child("LeahBook", true, false); if b != null: b.visible = false
		for f in n.find_children("*Face", "MeshInstance3D", true, false):
			var i: int = f.find_blend_shape_by_name("smile"); if i >= 0: f.set_blend_shape_value(i, 1.0)
	# Hale, at the edge, in the shade of the tree: you see somebody, never who
	var dark := m(Color(.035,.040,.042), .95); var h := Node3D.new(); root.add_child(h); h.position = Vector3(1.29, .03, -.02); h.rotation_degrees.y = -12
	var head := put(ball(.092), Vector3(0, 1.545, .02), dark, Vector3.ZERO, h); head.scale = Vector3(.92, 1.28, 1.05); put(cyl(.050, .058, .12), Vector3(0, 1.41, 0), dark, Vector3.ZERO, h)
	var chest := put(cyl(.17, .185, .48), Vector3(0, 1.13, 0), dark, Vector3.ZERO, h); chest.scale.z = .62; var cap := CapsuleMesh.new(); cap.radius = .075; cap.height = .50; put(cap, Vector3(0, 1.315, 0), dark, Vector3(0, 0, 90), h)
	var straw := m(Color(.30,.26,.17), .95); put(cyl(.175, .185, .010), Vector3(0, 1.615, .03), straw, Vector3(14, 0, 0), h); put(cyl(.088, .098, .085), Vector3(0, 1.655, .02), straw, Vector3(14, 0, 0), h); put(cyl(.0995, .0995, .022), Vector3(0, 1.63, .025), dark, Vector3(14, 0, 0), h)
	# the empty chair, and a glass that nobody took
	var white := m(Color(.86,.86,.82), .6)
	for x in [-.17, .17]: put(box(Vector3(.034, .62, .030)), Vector3(x, 1.24, -.12), white, Vector3(-5, 0, 0))
	for y in [1.22, 1.33, 1.44, 1.535]: put(box(Vector3(.335, .050 if y < 1.5 else .062, .018)), Vector3(0, y, -.12 - (y - 1.24) * .087), white, Vector3(-5, 0, 0))
	var cloth := m(Color(.93,.92,.88), .9); put(box(Vector3(5, .02, .80)), Vector3(0, 1.150, .50), cloth); put(box(Vector3(5, 1.1, .012)), Vector3(0, .60, .905), cloth)
	var glass := m(Color(.95,.80,.35), .15); for x in [-1.12, -.70, -.26, .03, .33, .74, 1.12]: put(cyl(.030, .026, .115), Vector3(x + randf_range(-.03,.03), 1.217, .34 + randf_range(-.05,.1)), glass)
	put(cyl(.13, .09, .05), Vector3(.56, 1.186, .55), m(Color(.75,.80,.84), .3)); for i in 14: put(ball(.027), Vector3(.56 + randf_range(-.08,.08), 1.222 + randf_range(0,.02), .55 + randf_range(-.08,.08)), m(Color(.72,.12,.10), .4))
	put(cyl(.055, .065, .16), Vector3(-.98, 1.24, .66), m(Color(.90,.80,.50), .2))
	# a garden behind them: a hedge, a tree, paper lamps on a string
	for i in 1300:
		var g := randf_range(.55, 1.15); put(ball(randf_range(.05, .15)), Vector3(randf_range(-3.4, 3.4), randf_range(.9, 1.0) + pow(randf(), .8) * (1.15 + .10 * sin(i)), randf_range(-3.6, -3.1)), m(Color(.17*g, .33*g, .12*g), .95))
	put(cyl(.16, .22, 3.2), Vector3(2.25, 1.5, -1.5), m(Color(.20,.15,.11), .95))
	for i in 420: var g := randf_range(.6, 1.1); put(ball(randf_range(.04, .12)), Vector3(randf_range(.95, 2.4), randf_range(2.02, 2.7), randf_range(-1.6, .35)), m(Color(.10*g, .22*g, .08*g), .95))
	var cols := [Color(.86,.32,.26), Color(.93,.80,.42), Color(.93,.92,.86), Color(.42,.62,.74)]
	for i in 11: var x := -2.2 + i * .42; put(ball(.062), Vector3(x, 2.14 - .10 * sin(PI * fposmod(i * .42, 2.1) / 2.1), -1.7), m(cols[i % 4], .8, .25))
	for i in 8: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/tmp/six_raw.png"); quit()
