extends SceneTree

## Last step to make Mr. Varga: turns the points from teacher/make.py into files that Godot loads fast.
## godot --headless --path . --script res://tools/club/teacher_in.gd -- <teacher.bin> <res://folder>



func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var f := FileAccess.open(args[0], FileAccess.READ)
	while f.get_position() < f.get_length():
		var id: String = f.get_buffer(16).get_string_from_ascii()
		var n: int = f.get_32()
		var faces: int = f.get_32()
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _three(f.get_buffer(n * 12).to_float32_array())
		a[Mesh.ARRAY_NORMAL] = _three(f.get_buffer(n * 12).to_float32_array())
		var c: PackedFloat32Array = f.get_buffer(n * 16).to_float32_array()
		var colours := PackedColorArray()
		for i: int in range(n):
			colours.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]))
		a[Mesh.ARRAY_COLOR] = colours
		a[Mesh.ARRAY_TEX_UV] = _two(f.get_buffer(n * 8).to_float32_array())
		a[Mesh.ARRAY_TEX_UV2] = _two(f.get_buffer(n * 8).to_float32_array())
		var bones: PackedInt32Array = f.get_buffer(n * 16).to_int32_array()
		var weights: PackedFloat32Array = f.get_buffer(n * 16).to_float32_array()
		a[Mesh.ARRAY_INDEX] = f.get_buffer(faces * 12).to_int32_array()
		if id == "stand_trousers" or id.begins_with("arm_"):
			a[Mesh.ARRAY_BONES] = bones
			a[Mesh.ARRAY_WEIGHTS] = weights
		var from := ImporterMesh.new()
		from.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		from.generate_lods(25.0, 60.0, [])
		var mesh: ArrayMesh = from.get_mesh()
		print(id, " ", n, " ", faces, " -> ", error_string(ResourceSaver.save(mesh, args[1].path_join("varga_%s.res" % id), ResourceSaver.FLAG_COMPRESS)))
	quit()


func _three(a: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(a.size() / 3)
	for i: int in range(out.size()):
		out[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return out


func _two(a: PackedFloat32Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(a.size() / 2)
	for i: int in range(out.size()):
		out[i] = Vector2(a[i * 2], a[i * 2 + 1])
	return out
