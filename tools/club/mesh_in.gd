extends SceneTree

## Step 3 of 3 to make the fencer's body: turns the points from make_fencer.py into files that Godot loads fast.
## godot --headless --path . --script res://tools/club/mesh_in.gd -- <pose.json> <fencer.bin> <res://folder> [stand]
## With "stand" it only saves the second suit (stand_suit_seen, stand_suit_rest, stand_skin), made from the standing pose.

const BONES: Array[StringName] = [&"torso", &"arm_r", &"fore_r", &"hand_r", &"arm_l", &"fore_l", &"hand_l", &"thigh_r", &"shin_r", &"thigh_l", &"shin_l", &"neck"]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var pose: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var rest: Array[Transform3D] = []
	for b: StringName in BONES:
		if not pose.has(String(b)):
			rest.append(Transform3D.IDENTITY)
			continue
		var m: Array = pose[String(b)]
		rest.append(Transform3D(Vector3(m[0], m[1], m[2]), Vector3(m[3], m[4], m[5]), Vector3(m[6], m[7], m[8]), Vector3(m[9], m[10], m[11])))
	var skin := Skin.new()
	for i: int in range(BONES.size()):
		skin.add_bind(i, rest[i].affine_inverse())
	var first: String = "stand_" if args.size() > 3 and args[3] == "stand" else ""
	ResourceSaver.save(skin, args[2].path_join("fencer_%sskin.res" % first), ResourceSaver.FLAG_COMPRESS)
	var f := FileAccess.open(args[1], FileAccess.READ)
	while f.get_position() < f.get_length():
		var id: String = f.get_buffer(16).get_string_from_ascii()
		var n: int = f.get_32()
		var faces: int = f.get_32()
		var points: PackedVector3Array = _three(f.get_buffer(n * 12).to_float32_array())
		var normals: PackedVector3Array = _three(f.get_buffer(n * 12).to_float32_array())
		var c: PackedFloat32Array = f.get_buffer(n * 16).to_float32_array()
		var bones: PackedInt32Array = f.get_buffer(n * 16).to_int32_array()
		var weights: PackedFloat32Array = f.get_buffer(n * 16).to_float32_array()
		var index: PackedInt32Array = f.get_buffer(faces * 12).to_int32_array()
		var colours := PackedColorArray()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		for i: int in range(n): # the place in the quiet pose is kept, so that the cloth doesn't swim
			colours.append(Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3]))
			uv.append(Vector2(points[i].x, points[i].y))
			uv2.append(Vector2(points[i].z, 0.0))
		if first != "" and not id.begins_with("suit"):
			continue
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = points
		a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_COLOR] = colours
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = index
		if id.begins_with("suit"):
			a[Mesh.ARRAY_BONES] = bones
			a[Mesh.ARRAY_WEIGHTS] = weights
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		print(id, " ", n, " ", faces, " -> ", error_string(ResourceSaver.save(mesh, args[2].path_join("fencer_%s%s.res" % [first, id]), ResourceSaver.FLAG_COMPRESS)))
	quit()


func _three(a: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(a.size() / 3)
	for i: int in range(out.size()):
		out[i] = Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2])
	return out
