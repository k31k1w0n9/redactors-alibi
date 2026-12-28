extends SceneTree
const Clothes := preload("res://scenes/fencing/fencer_clothes.gd")
# the three drawn heads beside Victor, Reyes and Sterling, in the light of the hall. args: outdir names
func _initialize() -> void: _run.call_deferred()
func glb(path: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(path, s); return d.generate_scene(s) as Node3D
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[0]; var w := Node3D.new(); root.add_child(w); var hall: Variant = ClubHall.new(); w.add_child(hall); await process_frame; root.scaling_3d_scale = 1.5
	var cam := Camera3D.new(); w.add_child(cam); cam.near = 0.05
	var r: Variant = ClubReferee.new(); w.add_child(r); r.position = ClubHall.REFEREE_PLACE + Vector3(0, 0, -1.1); r.sit(false); r.look_at_place(r.global_position + Vector3(0, 1.62, -40)); for i in 200: r._process(1.0 / 60.0)
	var at0: Vector3 = r.head_place(); var old: Array = r._head.get_children(); var art := "/mnt/project-files/redactors-alibi/art-source/"
	var paths := {"victor": art + "char_victor_photo.glb", "reyes": ProjectSettings.globalize_path("res://assets/characters/char_reyes_1968_v2.glb"), "reyes_old": "/root/work/faces/orig/char_reyes_1968_v2.glb", "sterling": ProjectSettings.globalize_path("res://assets/characters/char_marsh_office.glb")}
	for name: String in a[1].split("+"):
		var n: Node3D; var mine := name in ["long", "round", "square", "varga"]; r.visible = mine
		if mine:
			n = glb("/root/work/mh/dh/%s.glb" % name); w.add_child(n); r.visible = false; n.position = at0; n.rotation.y = PI
			for o: Node3D in r.find_children("*", "MeshInstance3D", true, false): o.visible = n.is_ancestor_of(o)
		else:
			n = glb(paths[name]); w.add_child(n); await process_frame
			var e := Vector3.ZERO; var k := 0
			for m: MeshInstance3D in n.find_children("*Eye*", "MeshInstance3D", true, false): e += (m.global_transform * m.get_aabb()).get_center(); k += 1
			e /= maxf(k, 1); var eye: Vector3 = at0 + Vector3(0, 0.038, 0); n.position = Vector3(at0.x - e.x, eye.y - e.y, at0.z + 0.075 - e.z)
		await process_frame
		var e2 := Vector3.ZERO; var k2 := 0
		for m: MeshInstance3D in n.find_children("*Eye*", "MeshInstance3D", true, false): e2 += m.global_transform * m.get_aabb().get_center(); k2 += 1
		var c := Vector3(at0.x, e2.y / k2 - 0.022, at0.z); var face := Vector3(0, 0, 1)
		face.y = 0.0; face = face.normalized(); var q := 0
		for t: float in [0.0, 0.75, -0.75, 1.5]:
			cam.fov = 9.0; var dir := face.rotated(Vector3.UP, -t); cam.look_at_from_position(c + dir * 2.2, c); cam.make_current(); await process_frame; await process_frame; root.get_texture().get_image().save_png("%s/%s_%d.png" % [out, name, q]); q += 1
		# the same as a black shape
		var white := StandardMaterial3D.new(); white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; white.albedo_color = Color.WHITE; hall.visible = false
		var all: Array = n.find_children("*", "MeshInstance3D", true, false); var was := {}
		for m: MeshInstance3D in all: was[m] = m.material_override; m.material_override = white
		q = 0
		for t: float in [0.0, 0.75]:
			var dir := face.rotated(Vector3.UP, -t); cam.look_at_from_position(c + dir * 2.2, c); await process_frame; await process_frame; root.get_texture().get_image().save_png("%s/%s_s%d.png" % [out, name, q]); q += 1
		for m: MeshInstance3D in all: m.material_override = was[m]
		hall.visible = true
		n.queue_free(); await process_frame
	OS.kill(OS.get_process_id())
