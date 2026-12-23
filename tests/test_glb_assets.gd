extends SceneTree

const PROP_PATHS: PackedStringArray = [
	"res://assets/environment/props/prop_executive_desk_1968.glb",
	"res://assets/environment/props/prop_banker_lamp_crimson.glb",
	"res://assets/environment/props/prop_pendant_fixture_1968.glb",
	"res://assets/environment/props/prop_brass_lamp_spotless.glb",
	"res://assets/environment/props/prop_vesperin_bottle_p01.glb",
	"res://assets/environment/props/prop_blotter_tea_mug_p02.glb",
	"res://assets/environment/props/prop_bakelite_phone_p03.glb",
	"res://assets/environment/props/prop_steel_credenza_p04.glb",
	"res://assets/environment/props/prop_visitor_chair_runner_p05.glb",
	"res://assets/environment/props/prop_series68_door_p06.glb",
	"res://assets/environment/props/prop_closet302_bench_p07.glb",
	"res://assets/environment/props/prop_grounds_plan_p08.glb",
	"res://assets/environment/props/prop_office304_dressing.glb",
]

const CHAR_PATHS: PackedStringArray = [
	"res://assets/characters/char_marsh_1968.glb",
	"res://assets/characters/char_reyes_1968.glb",
]

var _errors: Array[String] = []


func _initialize() -> void:
	await process_frame
	for path: String in PROP_PATHS:
		_verify_glb(path, false)
	for path: String in CHAR_PATHS:
		_verify_glb(path, true)

	if _errors.is_empty():
		print("test_glb_assets: ALL CHECKS PASSED (%d props + %d rigged characters)" % [PROP_PATHS.size(), CHAR_PATHS.size()])
		quit(0)
	else:
		for e: String in _errors:
			printerr("FAIL: %s" % e)
		print("test_glb_assets: %d FAILURE(S)" % _errors.size())
		quit(1)


func _verify_glb(path: String, expect_skeleton: bool) -> void:
	if not ResourceLoader.exists(path):
		_errors.append("Missing GLB resource: %s" % path)
		return
	var packed := load(path) as PackedScene
	if packed == null:
		_errors.append("Failed to load GLB as PackedScene: %s" % path)
		return
	var inst: Node = packed.instantiate()
	if inst == null:
		_errors.append("Failed to instantiate GLB: %s" % path)
		return

	var mesh_count: int = _count_valid_meshes(inst)
	if mesh_count < 1:
		_errors.append("GLB has zero valid MeshInstance3D surfaces: %s" % path)

	var skel_ok: bool = true
	if expect_skeleton:
		var skel: Skeleton3D = _find_skeleton(inst)
		if skel == null:
			_errors.append("Rigged character missing Skeleton3D: %s" % path)
			skel_ok = false
		else:
			var bone_count: int = skel.get_bone_count()
			var head_idx: int = _find_bone_any(skel, PackedStringArray(["head", "Head", "head_01"]))
			var neck_idx: int = _find_bone_any(skel, PackedStringArray(["neck_01", "neck", "Neck"]))
			if bone_count < 10:
				_errors.append("Skeleton3D has too few bones (%d < 10) in %s" % [bone_count, path])
				skel_ok = false
			if head_idx == -1 or neck_idx == -1:
				_errors.append("Skeleton3D missing head(%d)/neck_01(%d) in %s" % [head_idx, neck_idx, path])
				skel_ok = false
			if skel_ok:
				print("  OK: %s (meshes=%d, bones=%d, head=%d, neck=%d)" % [path, mesh_count, bone_count, head_idx, neck_idx])
	else:
		print("  OK: %s (meshes=%d)" % [path, mesh_count])

	inst.free()


func _find_bone_any(skel: Skeleton3D, candidates: PackedStringArray) -> int:
	for candidate: String in candidates:
		var idx: int = skel.find_bone(candidate)
		if idx != -1:
			return idx
	return -1


func _count_valid_meshes(node: Node) -> int:
	var count: int = 0
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			count += 1
	for child: Node in node.get_children():
		count += _count_valid_meshes(child)
	return count


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child: Node in node.get_children():
		var found: Skeleton3D = _find_skeleton(child)
		if found != null:
			return found
	return null
