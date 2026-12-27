extends SceneTree

## Turns the points from build.py into files that Godot loads fast.
## godot --headless --path . --script res://tools/club/people/people_in.gd -- <people.bin> <res://folder> [first part of every name]

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var f := FileAccess.open(args[0], FileAccess.READ)
	while f.get_position() < f.get_length():
		var id: String = (args[2] if args.size() > 2 else "") + f.get_buffer(24).get_string_from_ascii()
		var n: int = f.get_32()
		var faces: int = f.get_32()
		var bones: int = f.get_32()
		var shapes: int = f.get_32()
		var seams: int = f.get_32()
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
		var c: PackedFloat32Array = f.get_buffer(n * 16).to_float32_array()
		var colours := PackedColorArray()
		for i: int in range(n):
			colours.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]))
		a[Mesh.ARRAY_COLOR] = colours
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
		var flags: int = 0
		if seams > 0: # how far it is to each of eight seams
			var s: PackedFloat32Array = f.get_buffer(n * 32).to_float32_array()
			var one := PackedFloat32Array()
			var two := PackedFloat32Array()
			for i: int in range(n):
				one.append_array(s.slice(i * 8, i * 8 + 4))
				two.append_array(s.slice(i * 8 + 4, i * 8 + 8))
			a[Mesh.ARRAY_CUSTOM0] = one
			a[Mesh.ARRAY_CUSTOM1] = two
			flags = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		if seams > 1: # how the light reaches this point in three poses, see light.py
			var s: PackedFloat32Array = f.get_buffer(n * 32).to_float32_array()
			var one := PackedFloat32Array()
			var two := PackedFloat32Array()
			for i: int in range(n):
				one.append_array(s.slice(i * 8, i * 8 + 4))
				two.append_array(s.slice(i * 8 + 4, i * 8 + 8))
			a[Mesh.ARRAY_CUSTOM2] = one
			a[Mesh.ARRAY_CUSTOM3] = two
			flags |= (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)
		if bones > 0:
			a[Mesh.ARRAY_BONES] = f.get_buffer(n * 16).to_int32_array()
			a[Mesh.ARRAY_WEIGHTS] = f.get_buffer(n * 16).to_float32_array()
		var index: PackedInt32Array = f.get_buffer(faces * 12).to_int32_array()
		for i: int in range(0, index.size(), 3): # Godot's front side is the other way round
			var k: int = index[i + 1]
			index[i + 1] = index[i + 2]
			index[i + 2] = k
		a[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED # Godot keeps only the direction of a normal, so a small difference would get lost and make spots
		var forms: Array[Array] = []
		for i: int in range(shapes):
			mesh.add_blend_shape(f.get_buffer(16).get_string_from_ascii())
			var b: Array = []
			b.resize(Mesh.ARRAY_MAX)
			var at: PackedVector3Array = f.get_buffer(n * 12).to_vector3_array()
			var way: PackedVector3Array = f.get_buffer(n * 12).to_vector3_array()
			for k: int in range(n): # the file has differences, the mesh gets whole places
				at[k] += a[Mesh.ARRAY_VERTEX][k]
				way[k] = (way[k] + a[Mesh.ARRAY_NORMAL][k]).normalized()
			b[Mesh.ARRAY_VERTEX] = at
			b[Mesh.ARRAY_NORMAL] = way
			forms.append(b)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, forms, {}, flags)
		if shapes > 0:
			mesh.custom_aabb = AABB(Vector3(-1.2, -0.1, -1.2), Vector3(2.4, 2.1, 2.4))
		print(id, " ", n, " ", faces, " ", shapes, " -> ", error_string(ResourceSaver.save(mesh, args[1].path_join(id + ".res"), ResourceSaver.FLAG_COMPRESS)))
	quit()
