class_name InterrogationBay3D
extends Node3D

## Isolated 3D Glass Interrogation Bay using Blender 4.2.23 LTS + MPFB2 CC0 rigged
## Marsh & Reyes .glb characters (Skeleton3D head/neck_01 pose control) behind a
## Tween-animated sliding live fluted_glass_3d.gdshader pane.

const FLUTED_3D_SHADER_PATH: String = "res://fx/fluted_glass_3d.gdshader"
const GLB_MARSH: String = "res://assets/characters/char_marsh_1968.glb"
const GLB_REYES: String = "res://assets/characters/char_reyes_1968.glb"

const COL_VOID: Color = Color(0.0392, 0.0588, 0.0784)
const COL_NAVY: Color = Color(0.0588, 0.1059, 0.1608)
const COL_SLATE_WALL: Color = Color(0.1647, 0.2549, 0.3412)
const COL_SLATE_LIGHT: Color = Color(0.2941, 0.4392, 0.5490)
const COL_CRIMSON: Color = Color(0.7686, 0.0471, 0.0784)

var bay_camera: Camera3D
var _bay_glass_pane: MeshInstance3D
var _glass_mat: ShaderMaterial
var _marsh_rig: Node3D
var _reyes_rig: Node3D
var _active_rig: Node3D
var _active_skel: Skeleton3D
var _head_idx: int = -1
var _neck_idx: int = -1
var _current_head_rot: Vector3 = Vector3.ZERO
var _marsh_skel: Skeleton3D
var _reyes_skel: Skeleton3D
var _tween: Tween


func _ready() -> void:
	_build_booth()
	_build_suspect_rigs()
	_build_sliding_glass()
	_build_camera_and_lights()
	set_suspect(&"marsh")
	set_glass_state(&"COMPOSED", true)


func set_suspect(suspect_id: StringName) -> void:
	var is_reyes: bool = suspect_id == &"reyes"
	if _reyes_rig != null:
		_reyes_rig.visible = is_reyes
	if _marsh_rig != null:
		_marsh_rig.visible = not is_reyes
	_active_rig = _reyes_rig if is_reyes else _marsh_rig
	_active_skel = _reyes_skel if is_reyes else _marsh_skel
	if _active_skel != null:
		_head_idx = _find_bone_any(_active_skel, PackedStringArray(["head", "Head", "head_01"]))
		_neck_idx = _find_bone_any(_active_skel, PackedStringArray(["neck_01", "neck", "Neck"]))
	else:
		_head_idx = -1
		_neck_idx = -1


func _find_bone_any(skel: Skeleton3D, candidates: PackedStringArray) -> int:
	for candidate: String in candidates:
		var idx: int = skel.find_bone(candidate)
		if idx != -1:
			return idx
	return -1


func set_optical_clarity(clarity: float) -> void:
	if _glass_mat != null:
		_glass_mat.set_shader_parameter("optical_clarity", clampf(clarity, 0.0, 1.0))


func set_glass_state(state: StringName, instant: bool = false) -> void:
	var target_x: float = 1.68
	var target_dist: float = 0.004
	var target_blur: float = 0.6
	var target_crack: float = 0.0
	var target_rig_z: float = 0.0
	var target_rig_yaw: float = 0.0
	var target_head_rot: Vector3 = Vector3.ZERO

	match state:
		&"COMPOSED":
			target_x = 1.12
			target_dist = 0.004
			target_blur = 0.6
			target_crack = 0.0
			target_rig_z = -0.04
			target_rig_yaw = 0.0
			target_head_rot = Vector3.ZERO
		&"EVASIVE":
			target_x = 0.44 # Bisects suspect face dynamically
			target_dist = 0.022
			target_blur = 2.0
			target_crack = 0.0
			target_rig_z = -0.09
			target_rig_yaw = -12.0
			target_head_rot = Vector3(deg_to_rad(-4.0), deg_to_rad(-16.0), 0.0)
		&"DECEPTION":
			target_x = 0.0
			target_dist = 0.036
			target_blur = 3.5
			target_crack = 0.18
			target_rig_z = -0.12
			target_rig_yaw = 8.0
			target_head_rot = Vector3(deg_to_rad(-8.0), deg_to_rad(12.0), 0.0)
		&"TRAP_SPRUNG":
			target_x = 1.12 # Slams back with crimson top-right corner crack
			target_dist = 0.015
			target_blur = 1.6
			target_crack = 0.92
			target_rig_z = -0.26
			target_rig_yaw = -18.0
			target_head_rot = Vector3(deg_to_rad(-14.0), deg_to_rad(-10.0), deg_to_rad(6.0))

	if instant or not is_inside_tree():
		_bay_glass_pane.position.x = target_x
		_glass_mat.set_shader_parameter("distortion", target_dist)
		_glass_mat.set_shader_parameter("blur_px", target_blur)
		_glass_mat.set_shader_parameter("crack_amount", target_crack)
		if _active_rig != null:
			_active_rig.position.z = target_rig_z
			_active_rig.rotation_degrees.y = target_rig_yaw
		_apply_head_pose(target_head_rot)
		return

	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_bay_glass_pane, "position:x", target_x, 0.36)
	var cur_dist: float = float(_glass_mat.get_shader_parameter("distortion")) if _glass_mat.get_shader_parameter("distortion") != null else 0.004
	var cur_blur: float = float(_glass_mat.get_shader_parameter("blur_px")) if _glass_mat.get_shader_parameter("blur_px") != null else 0.6
	var cur_crack: float = float(_glass_mat.get_shader_parameter("crack_amount")) if _glass_mat.get_shader_parameter("crack_amount") != null else 0.0
	_tween.tween_method(_set_distortion, cur_dist, target_dist, 0.32)
	_tween.tween_method(_set_blur, cur_blur, target_blur, 0.32)
	_tween.tween_method(_set_crack, cur_crack, target_crack, 0.28)
	if _active_rig != null:
		_tween.tween_property(_active_rig, "position:z", target_rig_z, 0.34)
		_tween.tween_property(_active_rig, "rotation_degrees:y", target_rig_yaw, 0.34)
	_tween.tween_method(_apply_head_pose, _current_head_rot, target_head_rot, 0.30)


func _apply_head_pose(euler_rad: Vector3) -> void:
	_current_head_rot = euler_rad
	if _active_skel == null:
		return
	if _neck_idx != -1:
		var rest_neck: Quaternion = _active_skel.get_bone_rest(_neck_idx).basis.get_rotation_quaternion()
		_active_skel.set_bone_pose_rotation(_neck_idx, rest_neck * Quaternion.from_euler(euler_rad * 0.4))
	if _head_idx != -1:
		var rest_head: Quaternion = _active_skel.get_bone_rest(_head_idx).basis.get_rotation_quaternion()
		_active_skel.set_bone_pose_rotation(_head_idx, rest_head * Quaternion.from_euler(euler_rad * 0.6))


func _set_distortion(v: float) -> void:
	_glass_mat.set_shader_parameter("distortion", v)


func _set_blur(v: float) -> void:
	_glass_mat.set_shader_parameter("blur_px", v)


func _set_crack(v: float) -> void:
	_glass_mat.set_shader_parameter("crack_amount", v)


func _build_booth() -> void:
	var wall_mat: StandardMaterial3D = _pbr_mat("plaster_grey_04", Color(0.24, 0.37, 0.50), Vector3(0.45, 0.45, 0.45), 0.92, 0.0, 0.40)
	var floor_mat: StandardMaterial3D = _pbr_mat("large_floor_tiles_02", Color(0.18, 0.27, 0.36), Vector3(0.50, 0.50, 0.50), 0.56, 0.05, 0.50)
	var trim_mat: StandardMaterial3D = _pbr_mat("blue_metal_plate", Color(0.16, 0.25, 0.35), Vector3(0.75, 0.75, 0.75), 0.55, 0.35, 0.45)
	var ceil_mat: StandardMaterial3D = _pbr_mat("brushed_concrete_04", Color(0.24, 0.34, 0.44), Vector3(0.45, 0.45, 0.45), 0.95, 0.0, 0.45)

	_add_box(self, "BayFloor", Vector3(0.0, -0.05, 0.0), Vector3(5.0, 0.1, 4.4), floor_mat)
	_add_box(self, "BayBackWall", Vector3(0.0, 1.6, -1.65), Vector3(5.0, 3.2, 0.18), wall_mat)
	_add_box(self, "BayBackWainscot", Vector3(0.0, 0.48, -1.54), Vector3(5.0, 0.96, 0.04), trim_mat)
	_add_box(self, "BayLeftWall", Vector3(-2.4, 1.6, 0.2), Vector3(0.18, 3.2, 4.4), wall_mat)
	_add_box(self, "BayRightWall", Vector3(2.4, 1.6, 0.2), Vector3(0.18, 3.2, 4.4), wall_mat)
	_add_box(self, "BayCeiling", Vector3(0.0, 3.15, 0.2), Vector3(5.0, 0.12, 4.4), ceil_mat)
	_add_box(self, "Counter", Vector3(0.0, 0.43, 0.46), Vector3(4.6, 0.86, 0.56), trim_mat)
	_add_box(self, "GlassTrackBottom", Vector3(0.0, 0.89, 0.62), Vector3(4.6, 0.05, 0.07), trim_mat)
	_add_box(self, "GlassTrackTop", Vector3(0.0, 2.74, 0.62), Vector3(4.6, 0.07, 0.09), trim_mat)

	# Mid-century chair backrest behind suspect so suspect reads naturally seated
	var chair_mat: StandardMaterial3D = _mat(Color(0.09, 0.13, 0.18), 0.72, 0.25)
	_add_box(self, "SuspectChairBack", Vector3(0.0, 0.94, -0.26), Vector3(0.48, 0.52, 0.06), chair_mat)

	# Audit Dossier folder resting on counter in front of suspect
	var folder_mat: StandardMaterial3D = _mat(Color(0.784, 0.820, 0.855), 0.90, 0.0) # #C8D1DA
	var paper_mat: StandardMaterial3D = _mat(Color(0.722, 0.765, 0.808), 0.94, 0.0)  # #B8C3CE
	var tab_mat: StandardMaterial3D = _mat(COL_CRIMSON, 0.55, 0.05)
	_add_box(self, "CounterFolderBase", Vector3(0.08, 0.868, 0.36), Vector3(0.36, 0.012, 0.26), folder_mat)
	_add_box(self, "CounterPaperStack", Vector3(0.08, 0.878, 0.36), Vector3(0.31, 0.010, 0.22), paper_mat)
	_add_box(self, "CounterFolderTab", Vector3(-0.04, 0.874, 0.23), Vector3(0.11, 0.012, 0.03), tab_mat)

	# Overhead pendant mounted flush to ceiling (visible subtle fixture edge)
	var pendant_scene := load("res://assets/environment/props/prop_pendant_fixture_1968.glb") as PackedScene
	if pendant_scene != null:
		var pend := pendant_scene.instantiate() as Node3D
		pend.name = "BayPendantFixture"
		pend.position = Vector3(0.0, 3.12, 0.36)
		add_child(pend)


func _pbr_mat(tex_id: String, tint: Color, uv_scale: Vector3, rough_val: float = 1.0, metal_val: float = 1.0, normal_str: float = 0.55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var base_path: String = "res://assets/environment/textures/%s/" % tex_id
	var diff := load(base_path + "diff_1k.jpg") as Texture2D
	var nor := load(base_path + "nor_gl_1k.jpg") as Texture2D
	var arm := load(base_path + "arm_1k.jpg") as Texture2D
	m.albedo_color = tint
	if diff != null:
		m.albedo_texture = diff
	if nor != null:
		m.normal_enabled = true
		m.normal_texture = nor
		m.normal_scale = normal_str
	if arm != null:
		m.ao_enabled = true
		m.ao_texture = arm
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness_texture = arm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture = arm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.roughness = rough_val
	m.metallic = metal_val
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = uv_scale
	return m


func _build_suspect_rigs() -> void:
	var marsh_scene := load(GLB_MARSH) as PackedScene
	if marsh_scene != null:
		_marsh_rig = marsh_scene.instantiate() as Node3D
		_marsh_rig.name = "MarshRig"
		_marsh_rig.position = Vector3(0.0, -0.26, -0.04)
		add_child(_marsh_rig)
		_marsh_skel = _find_skeleton(_marsh_rig)
		_enable_skin_sss(_marsh_rig)
		_apply_seated_arm_pose(_marsh_skel)
	else:
		push_error("InterrogationBay3D: failed to load '%s'" % GLB_MARSH)

	var reyes_scene := load(GLB_REYES) as PackedScene
	if reyes_scene != null:
		_reyes_rig = reyes_scene.instantiate() as Node3D
		_reyes_rig.name = "ReyesRig"
		_reyes_rig.position = Vector3(0.0, -0.24, -0.04)
		add_child(_reyes_rig)
		_reyes_skel = _find_skeleton(_reyes_rig)
		_enable_skin_sss(_reyes_rig)
		_apply_seated_arm_pose(_reyes_skel)
	else:
		push_error("InterrogationBay3D: failed to load '%s'" % GLB_REYES)


func _apply_seated_arm_pose(skel: Skeleton3D) -> void:
	if skel == null:
		return
	for side: String in ["l", "r"]:
		var u_idx: int = _find_bone_any(skel, PackedStringArray(["upperarm_" + side]))
		if u_idx != -1:
			var rest_u: Quaternion = skel.get_bone_rest(u_idx).basis.get_rotation_quaternion()
			skel.set_bone_pose_rotation(u_idx, rest_u * Quaternion.from_euler(Vector3(deg_to_rad(16.0), 0.0, 0.0)))
		var l_idx: int = _find_bone_any(skel, PackedStringArray(["lowerarm_" + side]))
		if l_idx != -1:
			var rest_l: Quaternion = skel.get_bone_rest(l_idx).basis.get_rotation_quaternion()
			skel.set_bone_pose_rotation(l_idx, rest_l * Quaternion.from_euler(Vector3(deg_to_rad(22.0), 0.0, 0.0)))


func _enable_skin_sss(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var lname: String = mi.name.to_lower()
		var is_body: bool = ("marsh_body" in lname or "reyes_body" in lname or lname == "base")
		var is_eye: bool = ("low-poly" in lname or "eye" in lname) and not ("eyebrow" in lname or "eyelash" in lname)
		if (is_body or is_eye) and mi.mesh != null:
			for s_idx: int in range(mi.mesh.get_surface_count()):
				var base_mat: Material = mi.get_active_material(s_idx)
				if base_mat is StandardMaterial3D:
					var dup := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					if is_body:
						dup.subsurf_scatter_enabled = true
						dup.subsurf_scatter_skin_mode = true
						dup.subsurf_scatter_strength = 0.25
					elif is_eye:
						dup.clearcoat_enabled = true
						dup.clearcoat = 1.0
						dup.clearcoat_roughness = 0.02
						dup.roughness = 0.05
					mi.set_surface_override_material(s_idx, dup)
	for child: Node in node.get_children():
		_enable_skin_sss(child)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child: Node in node.get_children():
		var found: Skeleton3D = _find_skeleton(child)
		if found != null:
			return found
	return null


func _build_sliding_glass() -> void:
	_bay_glass_pane = MeshInstance3D.new()
	_bay_glass_pane.name = "BayGlassPane"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.48, 1.80)
	_bay_glass_pane.mesh = quad
	_bay_glass_pane.position = Vector3(1.12, 1.82, 0.62)
	var shader := load(FLUTED_3D_SHADER_PATH) as Shader
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = shader
	_glass_mat.set_shader_parameter("rib_count", 64.0)
	_glass_mat.set_shader_parameter("optical_clarity", CaseState.optical_clarity)
	_bay_glass_pane.material_override = _glass_mat
	add_child(_bay_glass_pane)

	# Architectural steel border frame attached directly to the sliding glass pane
	var frame_mat: StandardMaterial3D = _pbr_mat("blue_metal_plate", Color(0.14, 0.21, 0.29), Vector3(0.9, 0.9, 0.9), 0.45, 0.55, 0.40)
	var half_w: float = quad.size.x * 0.5
	var half_h: float = quad.size.y * 0.5
	var bar_w: float = 0.032
	var bar_d: float = 0.044
	_add_box(_bay_glass_pane, "FrameLeft", Vector3(-half_w, 0.0, 0.0), Vector3(bar_w, quad.size.y + bar_w, bar_d), frame_mat)
	_add_box(_bay_glass_pane, "FrameRight", Vector3(half_w, 0.0, 0.0), Vector3(bar_w, quad.size.y + bar_w, bar_d), frame_mat)
	_add_box(_bay_glass_pane, "FrameTop", Vector3(0.0, half_h, 0.0), Vector3(quad.size.x + bar_w, bar_w, bar_d), frame_mat)
	_add_box(_bay_glass_pane, "FrameBottom", Vector3(0.0, -half_h, 0.0), Vector3(quad.size.x + bar_w, bar_w, bar_d), frame_mat)


func _build_camera_and_lights() -> void:
	bay_camera = Camera3D.new()
	bay_camera.name = "BayCamera"
	bay_camera.position = Vector3(0.06, 1.32, 2.08)
	bay_camera.fov = 38.0
	bay_camera.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
	add_child(bay_camera)

	var probe := ReflectionProbe.new()
	probe.name = "BayReflectionProbe"
	probe.position = Vector3(0.0, 1.6, 0.1)
	probe.size = Vector3(5.6, 3.6, 5.0)
	probe.box_projection = true
	add_child(probe)

	var key_spot := SpotLight3D.new()
	key_spot.name = "BayOverheadSpot"
	key_spot.position = Vector3(0.0, 2.38, 0.36)
	key_spot.rotation_degrees = Vector3(-84.0, 0.0, 0.0)
	key_spot.light_color = Color(0.86, 0.92, 0.98)
	key_spot.light_energy = 4.2
	key_spot.spot_range = 6.2
	key_spot.spot_angle = 58.0
	key_spot.spot_attenuation = 1.6
	key_spot.shadow_enabled = true
	add_child(key_spot)

	var face_key := SpotLight3D.new()
	face_key.name = "BayFaceKey"
	var fk_pos := Vector3(1.15, 1.82, 1.35)
	var fk_tgt := Vector3(0.0, 1.24, 0.0)
	face_key.transform = Transform3D(Basis.looking_at((fk_tgt - fk_pos).normalized(), Vector3.UP), fk_pos)
	face_key.light_color = Color(0.88, 0.93, 0.98)
	face_key.light_energy = 2.8
	face_key.spot_range = 4.5
	face_key.spot_angle = 44.0
	face_key.spot_attenuation = 1.5
	add_child(face_key)

	var blue_fill := OmniLight3D.new()
	blue_fill.name = "BayBlueWallFill"
	blue_fill.position = Vector3(1.80, 1.75, -0.75)
	blue_fill.light_color = Color(0.22, 0.40, 0.60)
	blue_fill.light_energy = 1.6
	blue_fill.omni_range = 5.4
	add_child(blue_fill)

	var rim := SpotLight3D.new()
	rim.name = "BayCrimsonRim"
	var rim_pos := Vector3(-1.45, 1.75, -0.50)
	var rim_target := Vector3(0.05, 1.18, 0.15)
	rim.transform = Transform3D(Basis.looking_at((rim_target - rim_pos).normalized(), Vector3.UP), rim_pos)
	rim.light_color = Color(0.92, 0.06, 0.09)
	rim.light_energy = 3.4
	rim.spot_range = 3.4
	rim.spot_angle = 22.0
	rim.spot_attenuation = 1.7
	rim.shadow_enabled = true
	add_child(rim)


func _mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _add_box(parent: Node, n: String, p: Vector3, s: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.position = p
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = m
	parent.add_child(mi)
