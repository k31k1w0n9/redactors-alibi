class_name InterrogationBay3D
extends Node3D

## Two rooms for the interviews, at the same place, only one is shown. Reyes sits in the plain grey room of target picture 3: long
## slate desk, one cone lamp, fluted pane in a steel frame on the left that slides along the desk with his state. Sterling sits in her own
## rich office (marsh_office_3d.gd), there the glass of a framed honour breaks.

const FLUTED_3D_SHADER_PATH: String = "res://fx/fluted_glass_3d.gdshader"
# the same models as char_marsh_office and char_reyes_1968_v2, but with real joints in the arms, the hands and every finger: tools/blender/bodies/give_joints.py
const GLB_MARSH: String = "res://assets/characters/char_marsh_office_v2.glb"
const GLB_REYES: String = "res://assets/characters/char_reyes_1968_v3.glb"
const GLB_BAY_DESK: String = "res://assets/environment/props/prop_interview_desk_v2.glb"
const GLB_BAY_DOOR: String = "res://assets/environment/props/prop_bay_door_v2.glb"
const GLB_BAY_FRAME: String = "res://assets/environment/props/prop_bay_glass_v2.glb"
const GLB_CABINET: String = "res://assets/environment/props/prop_filing_cabinet_closed_v2.glb"
const GLB_CHAIR: String = "res://assets/environment/props/prop_chair_slatted_v2.glb"
const GLB_PENDANT: String = "res://assets/environment/props/prop_pendant_cone_v2.glb"
const GLB_CASE_FOLDER: String = "res://assets/environment/props/prop_case_folder_v2.glb"

const LAMP_POS: Vector3 = Vector3(0.54, 1.775, 0.08)
const LAYER_PENDANT: int = 2
const LAYER_PEOPLE: int = 8               # suspect, folder and glass frame also get the face light
const LAYER_POWDER: int = 16              # her left sleeve and hand, the only things the glowing powder can stick to
const DESK_TOP: float = 0.86
const CAMERA_AT := Vector3(-1.09, 1.32, 2.07)
const CAMERA_TURN := Vector3(-2.156, -36.87, 0.0)
const CAMERA_FOV: float = 36.617
const PANE_WIDTH: float = 1.02
const RIG_HOME_Z_MARSH: float = -0.04
const CUFF_POWDER_AT := Vector3(0.150, 1.086, 0.286)   # the cuff of her left sleeve, seen from her own rig
const RIG_HOME_Z_REYES: float = -0.10

var bay_camera: Camera3D
var _plain_room: Node3D
var _marsh_office: MarshOffice3D
var _bay_glass_pane: MeshInstance3D
var _glass_mat: ShaderMaterial
var _marsh_rig: Node3D
var _reyes_rig: Node3D
var _active_rig: Node3D
var _active_skel: Skeleton3D
var _head_idx: int = -1
var _neck_idx: int = -1
var _eye_idx: PackedInt32Array = PackedInt32Array()
var _current_head_rot: Vector3 = Vector3.ZERO
var _marsh_skel: Skeleton3D
var _reyes_skel: Skeleton3D
var _reyes_body: SeatedBody
var _marsh_body: SeatedBody
var _body: SeatedBody # moves the person who sits here now. null = this model has no arm joints, so only the head moves
var _tween: Tween
var _rig_home_z: float = RIG_HOME_Z_MARSH
var _face_light: OmniLight3D
var _powder: Decal
var _powder_light: OmniLight3D
var _powder_shown: float = 0.0
var _powder_home := Transform3D()
var _powder_light_home := Vector3.ZERO
var _state_crack: float = 0.0
var _warrant_crack: float = 0.0
var _shown_crack: float = 0.0


func _ready() -> void:
	_plain_room = Node3D.new()
	_plain_room.name = "PlainRoom"
	add_child(_plain_room)
	_marsh_office = MarshOffice3D.new()
	_marsh_office.name = "MarshOffice"
	add_child(_marsh_office)
	_marsh_office.build()
	_build_booth()
	_build_suspect_rigs()
	_build_sliding_glass()
	_build_camera_and_lights()
	set_suspect(&"marsh")
	set_glass_state(&"COMPOSED", true)
	CaseState.integrity_changed.connect(_on_integrity_changed)
	_bake_bay_light()


func set_suspect(suspect_id: StringName) -> void:
	var is_reyes: bool = suspect_id == &"reyes"
	_show_room(is_reyes)
	if _reyes_rig != null:
		_reyes_rig.visible = is_reyes
	if _marsh_rig != null:
		_marsh_rig.visible = not is_reyes
	_active_rig = _reyes_rig if is_reyes else _marsh_rig
	_rig_home_z = RIG_HOME_Z_REYES if is_reyes else RIG_HOME_Z_MARSH
	_active_skel = _reyes_skel if is_reyes else _marsh_skel
	_body = _reyes_body if is_reyes else _marsh_body
	if _active_skel != null:
		_head_idx = _find_bone_any(_active_skel, PackedStringArray(["head", "Head", "head_01"]))
		_neck_idx = _find_bone_any(_active_skel, PackedStringArray(["neck_01", "neck", "Neck"]))
		_eye_idx = PackedInt32Array([_active_skel.find_bone("eye_r"), _active_skel.find_bone("eye_l")])
	else:
		_head_idx = -1
		_neck_idx = -1
		_eye_idx = PackedInt32Array()


## Every room has its own place for the visitor's eyes and its own weak light from all sides.
func _show_room(plain: bool) -> void:
	_plain_room.visible = plain
	_marsh_office.visible = not plain
	_marsh_office.set_evening(CaseState.is_evening())
	if bay_camera != null:
		bay_camera.position = CAMERA_AT if plain else MarshOffice3D.CAMERA_AT
		bay_camera.rotation_degrees = CAMERA_TURN if plain else MarshOffice3D.CAMERA_TURN
		bay_camera.fov = CAMERA_FOV if plain else MarshOffice3D.CAMERA_FOV
		if bay_camera.environment != null:
			bay_camera.environment.ambient_light_energy = float(InterrogationBayLook.LOOK["ambient"] if plain else MarshOffice3D.LOOK["ambient"])


## Sterling's safe is shut on Wednesday. On the days after your report it is open and empty
func open_marshs_safe(is_open: bool) -> void:
	_marsh_office.open_safe(is_open)


func _find_bone_any(skel: Skeleton3D, candidates: PackedStringArray) -> int:
	for candidate: String in candidates:
		var idx: int = skel.find_bone(candidate)
		if idx != -1:
			return idx
	return -1


func set_optical_clarity(clarity: float) -> void:
	if _glass_mat != null:
		_glass_mat.set_shader_parameter("optical_clarity", clampf(clarity, 0.0, 1.0))


## A lost warrant leaves a crack in the pane, like the cracked part of the warrant bar in the picture.
func _on_integrity_changed(current: int, max_value: int) -> void:
	var lost: int = maxi(0, max_value - current)
	_warrant_crack = 0.0 if lost == 0 else clampf(0.74 + 0.08 * float(lost), 0.0, 1.0)
	var target: float = maxf(_state_crack, _warrant_crack)
	if not is_inside_tree():
		_set_crack(target)
		return
	create_tween().tween_method(_set_crack, _shown_crack, target, 0.28)


func set_glass_state(state: StringName, instant: bool = false) -> void:
	# right end of the pane, seen from the detective's chair
	var target_x: float = -0.66
	var target_dist: float = 0.006
	var target_blur: float = 0.35
	var target_crack: float = 0.0
	var target_lean: float = 0.0
	var target_rig_yaw: float = 0.0
	var target_head_rot: Vector3 = Vector3.ZERO
	var target_face: float = 1.0 # Sterling has no pane to hide behind. When she lies, she leans back and the light leaves her face

	match state:
		&"COMPOSED":
			target_head_rot = Vector3(0.0, deg_to_rad(-8.0), 0.0) # looks at the detective
		&"EVASIVE":
			target_x = -0.39 # the pane reaches her shoulder and she looks past you (target picture 3)
			target_dist = 0.007
			target_blur = 0.35
			target_lean = 0.0
			target_face = 0.86
		&"DECEPTION":
			target_x = -0.145 # her face is behind the glass now, the folder just stays free
			target_dist = 0.014
			target_blur = 0.9
			target_crack = 0.18
			target_face = 0.58
			target_lean = -0.03
			target_rig_yaw = 4.0
			target_head_rot = Vector3(deg_to_rad(5.0), deg_to_rad(12.0), 0.0)
		&"TRAP_SPRUNG":
			target_x = -0.39 # slams back with the full crimson crack
			target_dist = 0.007
			target_blur = 0.35
			target_crack = 1.0
			target_face = 1.12
			target_lean = -0.07
			target_rig_yaw = -2.0
			target_head_rot = Vector3(deg_to_rad(3.0), deg_to_rad(-8.0), deg_to_rad(2.0))

	target_x -= PANE_WIDTH * 0.5
	target_face = float(InterrogationBayLook.LOOK["face_energy"]) * (target_face if _marsh_office.visible else 1.0)
	_state_crack = target_crack
	target_crack = maxf(_state_crack, _warrant_crack)
	if _body != null: # this person has a back and arms: the body leans by itself, and the hands stay on the table
		target_lean = 0.0
		target_rig_yaw = 0.0
		_body.go_to(state, instant or not is_inside_tree())
	var target_rig_z: float = _rig_home_z + target_lean

	if _tween != null and _tween.is_valid():
		_tween.kill()
	if instant or not is_inside_tree():
		_bay_glass_pane.position.x = target_x
		_glass_mat.set_shader_parameter("distortion", target_dist)
		_glass_mat.set_shader_parameter("blur_px", target_blur)
		_set_crack(target_crack)
		_face_light.light_energy = target_face
		_set_powder(1.0 if state == &"TRAP_SPRUNG" else 0.0)
		if _active_rig != null:
			_active_rig.position.z = target_rig_z
			_active_rig.rotation_degrees.y = target_rig_yaw
		_apply_head_pose(target_head_rot)
		return

	_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_property(_bay_glass_pane, "position:x", target_x, 0.36)
	var cur_dist: float = float(_glass_mat.get_shader_parameter("distortion")) if _glass_mat.get_shader_parameter("distortion") != null else 0.004
	var cur_blur: float = float(_glass_mat.get_shader_parameter("blur_px")) if _glass_mat.get_shader_parameter("blur_px") != null else 0.6
	_tween.tween_method(_set_distortion, cur_dist, target_dist, 0.32)
	_tween.tween_method(_set_blur, cur_blur, target_blur, 0.32)
	_tween.tween_method(_set_crack, _shown_crack, target_crack, 0.28)
	_tween.tween_property(_face_light, "light_energy", target_face, 0.45)
	_tween.tween_method(_set_powder, _powder_shown, 1.0 if state == &"TRAP_SPRUNG" else 0.0, 0.9)
	if _active_rig != null:
		_tween.tween_property(_active_rig, "position:z", target_rig_z, 0.34)
		_tween.tween_property(_active_rig, "rotation_degrees:y", target_rig_yaw, 0.34)
	_tween.tween_method(_apply_head_pose, _current_head_rot, target_head_rot, 0.30)


func _apply_head_pose(euler_rad: Vector3) -> void:
	_current_head_rot = euler_rad
	if _body != null:
		_body.look(euler_rad)
		return
	if _active_skel == null:
		return
	if _neck_idx != -1:
		var rest_neck: Quaternion = _active_skel.get_bone_rest(_neck_idx).basis.get_rotation_quaternion()
		_active_skel.set_bone_pose_rotation(_neck_idx, rest_neck * Quaternion.from_euler(euler_rad * 0.4))
	if _head_idx != -1:
		var rest_head: Quaternion = _active_skel.get_bone_rest(_head_idx).basis.get_rotation_quaternion()
		_active_skel.set_bone_pose_rotation(_head_idx, rest_head * Quaternion.from_euler(euler_rad * 0.6))
	# the eyes lead the turn, so a small head move is enough to look at someone
	for idx: int in _eye_idx:
		if idx != -1:
			var rest_eye: Quaternion = _active_skel.get_bone_rest(idx).basis.get_rotation_quaternion()
			_active_skel.set_bone_pose_rotation(idx, rest_eye * Quaternion.from_euler(Vector3(0.0, euler_rad.y * 1.6, 0.0)))


## A new line of the talk: the head and a hand go along with the words. 0 letters = it is your turn, and the person listens.
func person_says(letters: int) -> void:
	if _body != null:
		_body.says(letters)


func _set_distortion(v: float) -> void:
	_glass_mat.set_shader_parameter("distortion", v)


func _set_blur(v: float) -> void:
	_glass_mat.set_shader_parameter("blur_px", v)


func _set_crack(v: float) -> void:
	_shown_crack = v
	_glass_mat.set_shader_parameter("crack_amount", v)
	_marsh_office.set_crack(v)


func _build_booth() -> void:
	var plaster: StandardMaterial3D = _painted_mat("res://assets/environment/textures/plaster_office304/", Color(1.0, 0.957, 0.925), 0.52, 0.14)
	var floor_mat: StandardMaterial3D = _painted_mat("res://assets/environment/textures/plaster_office304/", Color(1.02, 1.12, 1.14), 0.90, 0.10)
	var trim_mat: StandardMaterial3D = _mat(Color(0.165, 0.227, 0.286), 0.5)

	# Room measured from target picture 3: detective's side is +z, Sterling sits behind the long desk
	_add_box(_plain_room, "BayFloor", Vector3(0.2, -0.05, 0.2), Vector3(5.4, 0.1, 6.4), floor_mat)
	_add_box(_plain_room, "BayCeiling", Vector3(0.2, 2.60, 0.2), Vector3(5.4, 0.12, 6.4), plaster)
	_add_box(_plain_room, "BayBackWall", Vector3(0.2, 1.3, -2.85), Vector3(5.4, 2.7, 0.18), plaster)
	_add_box(_plain_room, "BayFrontWall", Vector3(0.2, 1.3, 3.25), Vector3(5.4, 2.7, 0.18), plaster)
	_add_box(_plain_room, "BayLeftWall", Vector3(-2.34, 1.3, 0.2), Vector3(0.18, 2.7, 6.4), plaster)
	_add_box(_plain_room, "BayRightWall", Vector3(2.764, 1.3, 0.2), Vector3(0.18, 2.7, 6.4), plaster)
	_add_box(_plain_room, "BayPillar", Vector3(2.45, 1.3, -0.567), Vector3(0.472, 2.7, 0.499), plaster)
	_add_box(_plain_room, "SkirtBack", Vector3(0.2, 0.065, -2.75), Vector3(5.0, 0.13, 0.024), trim_mat)
	_add_box(_plain_room, "SkirtRight", Vector3(2.664, 0.065, 0.2), Vector3(0.024, 0.13, 6.0), trim_mat)
	_add_box(_plain_room, "SkirtLeft", Vector3(-2.24, 0.065, 0.2), Vector3(0.024, 0.13, 6.0), trim_mat)
	_add_box(_plain_room, "SkirtPillar", Vector3(2.44, 0.065, -0.567), Vector3(0.476, 0.13, 0.523), trim_mat)

	_tint(_spawn(GLB_BAY_DESK, "InterviewDesk", Vector3.ZERO), "DeskSlatePaint", Color(1.22, 1.15, 1.06))
	_tint(_spawn(GLB_BAY_DOOR, "BayDoor", Vector3(1.43, 0.0, -2.76)), "", Color(1.45, 1.5, 1.5))
	_tint(_spawn(GLB_CABINET, "BayCabinet", Vector3(-0.47, 0.0, -2.47)), "CabinetSteelPaint", Color(0.78, 0.79, 0.82))
	_spawn(GLB_CHAIR, "SuspectChair", Vector3(-0.03, 0.0, -0.32), 0.0, Vector3(1.0, 1.04, 1.0))

	# Same wide cone lamp as in Office 304
	var pendant: Node3D = _spawn(GLB_PENDANT, "BayPendant", LAMP_POS)
	_dress_pendant(pendant)


func _spawn(path: String, node_name: String, pos: Vector3, yaw_deg: float = 0.0, scl: Vector3 = Vector3.ONE) -> Node3D:
	var scene := load(path) as PackedScene
	if scene == null:
		push_error("InterrogationBay3D: failed to load '%s'" % path)
		return null
	var n := scene.instantiate() as Node3D
	n.name = node_name
	n.position = pos
	n.rotation_degrees.y = yaw_deg
	n.scale = scl
	_plain_room.add_child(n)
	return n


func _tint(node: Node, mat_name: String, tint: Color) -> void:
	if node == null:
		return
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src != null and (mat_name == "" or src.resource_name == mat_name):
				var m := src.duplicate() as StandardMaterial3D
				m.albedo_color *= tint
				mi.set_surface_override_material(i, m)


func _dress_pendant(pendant: Node3D) -> void:
	if pendant == null:
		return
	var look: Dictionary = InterrogationBayLook.LOOK
	for n: Node in pendant.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = LAYER_PENDANT # not lit by its own bulb
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null or src.resource_name == "BlackEnamel":
				continue
			var m := src.duplicate() as StandardMaterial3D
			m.emission_enabled = true
			if src.resource_name == "WhiteEnamel":
				m.emission = look["pendant_inside_color"]
				m.emission_energy_multiplier = look["pendant_inside_glow"]
			else:
				m.emission_energy_multiplier = look["pendant_bulb_glow"]
			mi.set_surface_override_material(i, m)


func _painted_mat(dir: String, tint: Color, uv_scale: float, normal_str: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(dir + "albedo.png") as Texture2D
	m.roughness_texture = load(dir + "orm.png") as Texture2D
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.normal_enabled = true
	m.normal_texture = load(dir + "normal.png") as Texture2D
	m.normal_scale = normal_str
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv_scale
	return m


func _build_suspect_rigs() -> void:
	var marsh_scene := load(GLB_MARSH) as PackedScene
	if marsh_scene != null:
		_marsh_rig = marsh_scene.instantiate() as Node3D
		_marsh_rig.name = "MarshRig"
		_marsh_rig.position = Vector3(-0.05, -0.148, RIG_HOME_Z_MARSH) # the new model already sits with both hands on the folder
		add_child(_marsh_rig)
		_marsh_skel = _find_skeleton(_marsh_rig)
		_soften_painted(_marsh_rig)
		var folder_scene := load(GLB_CASE_FOLDER) as PackedScene
		if folder_scene != null:
			var folder := folder_scene.instantiate() as Node3D
			folder.name = "CaseFolder"
			_marsh_rig.add_child(folder)
		_build_powder()
		_add_layer(_marsh_rig, LAYER_PEOPLE)
		_marsh_body = SeatedBody.for_person(&"marsh", _marsh_skel)
		if _marsh_body != null:
			_marsh_rig.add_child(_marsh_body)
	else:
		push_error("InterrogationBay3D: failed to load '%s'" % GLB_MARSH)

	var reyes_scene := load(GLB_REYES) as PackedScene
	if reyes_scene != null:
		_reyes_rig = reyes_scene.instantiate() as Node3D
		_reyes_rig.name = "ReyesRig"
		_reyes_rig.position = Vector3(0.0, -0.24, -0.04)
		add_child(_reyes_rig)
		_reyes_skel = _find_skeleton(_reyes_rig)
		_soften_painted(_reyes_rig) # the new model already sits with both hands on the desk
		_add_layer(_reyes_rig, LAYER_PEOPLE)
		_reyes_body = SeatedBody.for_person(&"reyes", _reyes_skel)
		if _reyes_body != null:
			_reyes_rig.add_child(_reyes_body)
	else:
		push_error("InterrogationBay3D: failed to load '%s'" % GLB_REYES)


## The powder from locker B-14 on her sleeve. It glows from the moment she is caught ("Why is my sleeve glowing?").
func _build_powder() -> void:
	_powder = Decal.new()
	_powder.name = "SleevePowder"
	_powder.texture_emission = load("res://assets/environment/textures/marsh_powder/powder.png") as Texture2D
	_powder.size = Vector3(0.135, 0.16, 0.115)
	for part: String in ["MarshCuffBand_l", "MarshShirtCuff_l", "MarshHand_l", "MarshCoat"]: # not on the folder
		var cloth := _marsh_rig.find_child(part, true, false) as MeshInstance3D
		if cloth != null:
			cloth.layers |= LAYER_POWDER
	_powder.cull_mask = LAYER_POWDER
	_powder.upper_fade = 0.2
	_powder.lower_fade = 0.2
	_powder.position = CUFF_POWDER_AT
	# a decal shines along its own -y, here from the visitor's eyes onto the cuff
	var to_eyes: Vector3 = (MarshOffice3D.CAMERA_AT - _marsh_rig.position - CUFF_POWDER_AT).normalized()
	var side: Vector3 = to_eyes.cross(Vector3.UP).normalized()
	_powder.basis = Basis(side, to_eyes, side.cross(to_eyes))
	_marsh_rig.add_child(_powder)
	_powder_light = OmniLight3D.new()
	_powder_light.name = "SleevePowderLight"
	_powder_light.position = CUFF_POWDER_AT + to_eyes * 0.05 + Vector3(0.0, 0.03, 0.0)
	_powder_light.light_color = Color(0.25, 1.0, 0.72)
	_powder_light.omni_range = 0.30
	_powder_light.light_specular = 0.0
	_powder_light.light_volumetric_fog_energy = 0.0
	_marsh_rig.add_child(_powder_light)
	_powder_home = _powder.transform
	_powder_light_home = _powder_light.position
	_set_powder(0.0)


## The powder stays on the cuff when her arm moves.
func _process(_delta: float) -> void:
	if _powder != null and _powder.visible and _marsh_body != null:
		var moved: Transform3D = _marsh_body.carried(&"lowerarm_l")
		_powder.transform = moved * _powder_home
		_powder_light.position = moved * _powder_light_home


func _set_powder(amount: float) -> void:
	_powder_shown = amount
	if _powder == null:
		return
	_powder.visible = amount > 0.001
	_powder_light.visible = _powder.visible
	_powder.emission_energy = 2.2 * amount
	_powder_light.light_energy = 0.022 * amount


## Painted look: hardly any shine on skin and cloth, a little on the eyes.
func _soften_painted(rig: Node3D) -> void:
	for n: Node in rig.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null:
				continue
			var m := src.duplicate() as StandardMaterial3D
			m.metallic_specular = 0.5 if src.resource_name.contains("Eye") else (0.25 if src.resource_name.contains("Hair") else 0.18)
			mi.set_surface_override_material(i, m)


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


func _add_layer(node: Node, layer: int) -> void:
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).layers |= layer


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
	quad.size = Vector2(PANE_WIDTH - 0.03, 0.772)
	_bay_glass_pane.mesh = quad
	_bay_glass_pane.position = Vector3(-0.39 - PANE_WIDTH * 0.5, DESK_TOP + 0.404, 0.446)
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = load(FLUTED_3D_SHADER_PATH) as Shader
	_glass_mat.set_shader_parameter("rib_count", 47.0)
	_glass_mat.set_shader_parameter("tint_strength", 0.20)
	_glass_mat.set_shader_parameter("rib_dark", InterrogationBayLook.LOOK["rib_dark"])
	_glass_mat.set_shader_parameter("rib_light", InterrogationBayLook.LOOK["rib_light"])
	_glass_mat.set_shader_parameter("rib_edge", InterrogationBayLook.LOOK["rib_edge"])
	_glass_mat.set_shader_parameter("smear", 0.0015)
	_glass_mat.set_shader_parameter("crack_glow", InterrogationBayLook.LOOK["crack_glow"])
	_glass_mat.set_shader_parameter("crack_map", load("res://assets/environment/textures/bay_glass/crack_map.png") as Texture2D)
	_glass_mat.set_shader_parameter("optical_clarity", CaseState.optical_clarity)
	_bay_glass_pane.material_override = _glass_mat
	_bay_glass_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_plain_room.add_child(_bay_glass_pane)

	# Steel frame, moves with the pane (its origin is the right end at desk height)
	var frame_scene := load(GLB_BAY_FRAME) as PackedScene
	if frame_scene != null:
		var frame := frame_scene.instantiate() as Node3D
		frame.name = "SlidingFrame"
		frame.position = Vector3(PANE_WIDTH * 0.5, -0.404, 0.0)
		_tint(frame, "BayFrameSteel", Color(0.72, 0.72, 0.72))
		_bay_glass_pane.add_child(frame)
		_add_layer(frame, LAYER_PEOPLE)


func _build_camera_and_lights() -> void:
	var look: Dictionary = InterrogationBayLook.LOOK
	bay_camera = Camera3D.new()
	bay_camera.name = "BayCamera"
	bay_camera.position = CAMERA_AT
	bay_camera.fov = CAMERA_FOV
	bay_camera.rotation_degrees = CAMERA_TURN
	add_child(bay_camera)
	_set_bay_environment.call_deferred()

	# One lamp lights the whole room, with a soft map of its shade
	var lamp: OmniLight3D = _omni("BayPendantLight", LAMP_POS + Vector3(0.0, 0.012, 0.0), look["pendant_color"], look["pendant_energy"], look["pendant_range"], look["pendant_attenuation"])
	lamp.light_size = look["pendant_size"]
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.03
	lamp.shadow_blur = 1.2
	lamp.light_specular = 0.25
	lamp.light_cull_mask = 0xFFFFF & ~LAYER_PENDANT
	lamp.light_projector = Office304Look.shade_map(look)
	# Light that comes back from the desk, the folder and the detective's side
	var bounce: OmniLight3D = _omni("BayDeskBounce", look["bounce_pos"], look["bounce_color"], look["bounce_energy"], 4.0, 0.9)
	bounce.light_specular = 0.0
	for of_the_room: OmniLight3D in [lamp, bounce] as Array[OmniLight3D]:
		of_the_room.reparent(_plain_room)
	# Lamp light that reaches the suspect's face from the detective's side (suspect, folder and glass frame only)
	var face: OmniLight3D = _omni("BayFaceLight", look["face_pos"], look["face_color"], look["face_energy"], 3.2, 1.0)
	_face_light = face
	face.light_specular = 0.2
	face.light_size = 0.06
	face.light_cull_mask = LAYER_PEOPLE
	face.shadow_enabled = true
	face.light_volumetric_fog_energy = 0.0
	# Weak light that comes back from the detective's side of the room, so the painted shadow side keeps its colour
	var fill: OmniLight3D = _omni("BayFaceFill", look["fill_pos"], look["fill_color"], look["fill_energy"], 4.0, 1.0)
	fill.light_specular = 0.0
	fill.light_cull_mask = LAYER_PEOPLE
	fill.light_volumetric_fog_energy = 0.0


## Same picture settings as the office, only the shadows are a little lighter in here.
func _set_bay_environment() -> void:
	var world: World3D = get_world_3d()
	if world == null or world.environment == null:
		return
	bay_camera.environment = world.environment.duplicate() as Environment
	_show_room(_plain_room.visible)


func _omni(node_name: String, pos: Vector3, color: Color, energy: float, reach: float, attenuation: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = node_name
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = attenuation
	add_child(l)
	return l


## Soft light bouncing between the walls, baked once when the rooms are built (tests have no renderer and skip it).
func _bake_bay_light() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_show_room(true)
	_bake_room(_plain_room, Vector3(0.21, 1.28, 0.2), Vector3(5.6, 2.9, 6.5), float(InterrogationBayLook.LOOK["gi_energy"]))
	_show_room(false)
	_bake_room(_marsh_office, Vector3(0.70, 1.52, -0.20), Vector3(7.0, 3.3, 6.8), float(MarshOffice3D.LOOK["gi_energy"]))


func _bake_room(room: Node3D, middle: Vector3, size: Vector3, energy: float) -> void:
	var gi := VoxelGI.new()
	gi.name = "BayGI"
	gi.position = middle
	gi.size = size
	gi.subdiv = VoxelGI.SUBDIV_128
	room.add_child(gi)
	gi.bake(room)
	if gi.data != null:
		gi.data.energy = energy
		gi.data.use_two_bounces = true
		gi.data.propagation = 0.75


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
