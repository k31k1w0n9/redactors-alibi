class_name Office304Builder
extends Node3D

## Builds one floor of City Hall in 1968:
## Office 304, East Corridor + Utility Closet 302, and Office 305 alcove.
## Instantiates all 13 Blender 4.2 .glb props (CC0 Poly Haven + bespoke) + MPFB2 rigged corridor silhouette.

const LIST: StringName = &"LIST"           # Victor's list. Not a clue: nothing in the case book, the board or the hints speaks about it
const FLUTED_3D_SHADER_PATH: String = "res://fx/fluted_glass_3d.gdshader"

const DESK := Rect2(-1.275, -0.25, 2.08, 0.96) # Victor's desk from above: x and z in metres
const GLB_DESK: String = "res://assets/environment/props/prop_desk_slate_v2.glb"
const GLB_BANKER_LAMP: String = "res://assets/environment/props/prop_banker_lamp_red_v2.glb"
const GLB_PENDANT: String = "res://assets/environment/props/prop_pendant_cone_v2.glb"
const GLB_BRASS_LAMP: String = "res://assets/environment/props/prop_brass_lamp_spotless.glb"
const GLB_P01: String = "res://assets/environment/props/prop_vesperin_bottle_p01.glb"
## Phone, mug and blotter drawn like target picture 1. Set to false to get the first black dial phone and tea cup back.
## Both versions show the same clue facts and use the same clue boxes.
const CLUE_PROPS_LIKE_PICTURE: bool = true
const GLB_P02: String = "res://assets/environment/props/prop_blotter_tea_mug_p02_v2.glb"
const GLB_P03: String = "res://assets/environment/props/prop_bakelite_phone_p03_v2.glb"
const GLB_P02_FIRST: String = "res://assets/environment/props/prop_blotter_tea_mug_p02.glb"
const GLB_P03_FIRST: String = "res://assets/environment/props/prop_bakelite_phone_p03.glb"
const GLB_P04: String = "res://assets/environment/props/prop_steel_credenza_p04_v2.glb"
const GLB_P05: String = "res://assets/environment/props/prop_visitor_chair_runner_p05.glb"
const GLB_P06: String = "res://assets/environment/props/prop_series68_door_p06.glb"
const GLB_P07: String = "res://assets/environment/props/prop_closet302_bench_p07.glb"
const GLB_P08: String = "res://assets/environment/props/prop_grounds_plan_p08.glb"
const GLB_DRESSING: String = "res://assets/environment/props/prop_office304_dressing.glb"
const GLB_CHAIR: String = "res://assets/environment/props/prop_chair_slatted_v2.glb"
const GLB_CABINET: String = "res://assets/environment/props/prop_filing_cabinet_v2.glb"
const GLB_CUPBOARD: String = "res://assets/environment/props/prop_glass_cupboard_v2.glb"
const GLB_SWITCH: String = "res://assets/environment/props/prop_light_switch_v2.glb"
const GLB_PARTITION: String = "res://assets/environment/props/prop_partition_v2.glb"
const GLB_PAPERS: String = "res://assets/environment/props/prop_paper_stack_v2.glb"
const GLB_HAT: String = "res://assets/environment/props/prop_fedora_v2.glb"
const GLB_RECORDER: String = "res://assets/environment/props/prop_cassette_recorder_v2.glb"
const GLB_NOTEBOOK: String = "res://assets/environment/props/prop_notebook_pen_v2.glb"
const GLB_FOLDER: String = "res://assets/environment/props/prop_manila_folder_v2.glb"
const GLB_ASHTRAY: String = "res://assets/environment/props/prop_ashtray_v2.glb"
const GLB_MARSH_SIL: String = "res://assets/characters/char_marsh_1968.glb"

## Camera of target picture 1 (vertical FOV 45.4). Used only to take matching screenshots.
const TARGET1_CAM: Vector3 = Vector3(0.345, 1.213, 1.824)
const ROOM_SCALE: float = 1.064           # room is this much larger than the one measured in the picture
const OFFICE_CEILING_Y: float = 2.655
const LAYER_PENDANT: int = 2              # the pendant shade is not lit by its own bulb
const LAYER_RED_LAMP: int = 4             # the red lamp body is not lit by its own down light

const WALKER_STOP_Z: float = -1.17

const COL_VOID: Color = Color(0.0392, 0.0588, 0.0784)         # #0A0F14
const COL_NAVY: Color = Color(0.0588, 0.1059, 0.1608)         # #0F1B29
const COL_NAVY_DEEP: Color = Color(0.0902, 0.1529, 0.2196)    # #172738
const COL_SLATE_WALL: Color = Color(0.1647, 0.2549, 0.3412)   # #2A4157
const COL_SLATE_MID: Color = Color(0.2196, 0.3333, 0.4392)    # #385570
const COL_ICY_SLATE: Color = Color(0.3882, 0.5333, 0.6392)    # #6388A3
const COL_CRIMSON: Color = Color(0.7686, 0.0471, 0.0784)      # #C40C14

var _glass_materials: Array[ShaderMaterial] = []
var _corridor_walker: Node3D = null
var _walker_time: float = 0.0
var _mat_wall: StandardMaterial3D
var _mat_wall_alt: StandardMaterial3D
var _mat_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_mullion: StandardMaterial3D
var _mat_void: StandardMaterial3D
var _mat_plaster: StandardMaterial3D
var _mat_trim: StandardMaterial3D


func _ready() -> void:
	_init_materials()
	_build_architecture()
	_build_office_304_props()
	_build_corridor_and_closet_302()
	_build_office_305_alcove()
	_build_lighting()
	_build_corridor_walker()
	_bake_global_light()


func _process(delta: float) -> void:
	if _corridor_walker != null:
		# walks the corridor, stands a while behind the glass of 304, walks on
		_walker_time = fmod(_walker_time + delta, 26.0)
		var go: float = smoothstep(9.0, 16.0, _walker_time) - smoothstep(18.0, 26.0, _walker_time)
		_corridor_walker.position.z = lerpf(WALKER_STOP_Z, 4.2, go)


func set_optical_clarity(clarity: float) -> void:
	var c: float = clampf(clarity, 0.0, 1.0)
	for mat: ShaderMaterial in _glass_materials:
		mat.set_shader_parameter("optical_clarity", c)


func _init_materials() -> void:
	_mat_wall = pbr_mat("plaster_grey_04", Color(0.26, 0.40, 0.54), Vector3(0.45, 0.45, 0.45), 0.92, 0.0, 0.42)
	_mat_wall_alt = pbr_mat("plaster_grey_04", Color(0.22, 0.35, 0.48), Vector3(0.45, 0.45, 0.45), 0.92, 0.0, 0.42)
	_mat_floor = pbr_mat("large_floor_tiles_02", Color(0.20, 0.30, 0.40), Vector3(0.50, 0.50, 0.50), 0.56, 0.05, 0.50)
	_mat_ceiling = pbr_mat("brushed_concrete_04", Color(0.24, 0.34, 0.44), Vector3(0.45, 0.45, 0.45), 0.95, 0.0, 0.45)
	_mat_mullion = pbr_mat("blue_metal_plate", Color(0.18, 0.28, 0.38), Vector3(0.75, 0.75, 0.75), 0.58, 0.35, 0.50)
	_mat_void = matte_mat(COL_VOID, 0.98)
	_mat_plaster = painted_mat("res://assets/environment/textures/plaster_office304/", Color(1.0, 0.957, 0.925), 0.52, 0.32)
	_mat_trim = matte_mat(Color(0.165, 0.227, 0.286), 0.5)


static func pbr_mat(tex_id: String, tint: Color, uv_scale: Vector3, rough_val: float = 1.0, metal_val: float = 1.0, normal_str: float = 0.65) -> StandardMaterial3D:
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


static func painted_mat(dir: String, tint: Color, uv_scale: float, normal_str: float) -> StandardMaterial3D:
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


static func matte_mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _build_architecture() -> void:
	var mat_terrazzo: StandardMaterial3D = pbr_mat("terrazzo_tiles", Color(0.32, 0.44, 0.56), Vector3(0.75, 0.75, 0.75), 0.62, 0.05, 0.50)
	var mat_runner: StandardMaterial3D = pbr_mat("dirty_carpet", Color(0.76, 0.07, 0.09), Vector3(1.15, 1.15, 1.15), 1.0, 0.0)

	_add_solid_box(self, "MainFloor", Vector3(-0.05, -0.1, 1.4), Vector3(5.3, 0.2, 7.6), _mat_floor)
	_add_solid_box(self, "CorridorFloor", Vector3(-3.95, -0.1, 1.4), Vector3(2.7, 0.2, 7.6), mat_terrazzo)
	_add_visual_box(self, "OfficeCrimsonRunner", Vector3(-1.55, 0.006, 0.35), Vector3(0.96, 0.012, 3.8), mat_runner)
	_add_solid_box(self, "MainCeiling", Vector3(-1.3, 3.3, 1.4), Vector3(7.8, 0.2, 7.6), _mat_ceiling)

	_add_solid_box(self, "NorthWall", Vector3(-1.3, 1.6, -2.5), Vector3(7.8, 3.2, 0.2), _mat_plaster)
	_add_solid_box(self, "EastWall", Vector3(2.7, 1.6, 1.4), Vector3(0.2, 3.2, 7.6), _mat_plaster)
	_add_solid_box(self, "SouthWall", Vector3(-1.3, 1.6, 5.3), Vector3(7.8, 3.2, 0.2), _mat_plaster)
	_add_solid_box(self, "WestCorridorWall", Vector3(-5.3, 1.6, 1.4), Vector3(0.2, 3.2, 7.6), _mat_plaster)

	# Plain painted walls with a low skirting board, and a lower plaster ceiling inside Office 304
	_add_visual_box(self, "BaseboardNorth", Vector3(-1.3, 0.056, -2.392), Vector3(7.8, 0.112, 0.017), _mat_trim)
	_add_visual_box(self, "BaseboardEast", Vector3(2.592, 0.056, 1.4), Vector3(0.017, 0.112, 7.6), _mat_trim)
	_add_visual_box(self, "BaseboardSouth", Vector3(-1.3, 0.056, 5.192), Vector3(7.8, 0.112, 0.017), _mat_trim)
	_add_visual_box(self, "CeilingBeamC", Vector3(-1.3, 3.09, 3.6), Vector3(7.8, 0.22, 0.20), _mat_mullion)
	_add_visual_box(self, "Office304Ceiling", Vector3(-0.05, OFFICE_CEILING_Y + 0.05, -0.03), Vector3(5.3, 0.10, 4.74), _mat_plaster)

	# West wall of Office 304: plaster with a black steel frame and three fluted panes (open doorway z=0.6..1.9).
	# The collider stays the old low box, so walking and aiming work as before.
	_add_collider_box(self, "PartitionBase304", Vector3(-2.6, 0.52, -0.9), Vector3(0.12, 1.04, 3.0))
	var pane_z0: float = -1.588
	var pane_z1: float = -0.308
	var wall_z0: float = -1.528 # the rear wall meets the frame here, with no gap to look through
	var head_y: float = 2.012 # a little inside the frame, so the two do not flicker
	_add_visual_box(self, "WestWallRear", Vector3(-2.67, 1.6, (-2.4 + wall_z0) * 0.5), Vector3(0.14, 3.2, wall_z0 + 2.4), _mat_plaster)
	_add_visual_box(self, "WestWallFront", Vector3(-2.67, 1.6, (pane_z1 + 0.6) * 0.5), Vector3(0.14, 3.2, 0.6 - pane_z1), _mat_plaster)
	_add_visual_box(self, "WestWallHead", Vector3(-2.67, (head_y + 3.2) * 0.5, (wall_z0 + pane_z1) * 0.5), Vector3(0.14, 3.2 - head_y, pane_z1 - wall_z0), _mat_plaster)
	_add_visual_box(self, "DoorHeader304", Vector3(-2.67, 2.68, 1.25), Vector3(0.14, 1.04, 1.32), _mat_plaster)
	_add_visual_box(self, "BaseboardWestRear", Vector3(-2.592, 0.056, (-2.4 + wall_z0) * 0.5), Vector3(0.017, 0.112, wall_z0 + 2.4), _mat_trim)
	_add_visual_box(self, "BaseboardWestFront", Vector3(-2.592, 0.056, (pane_z1 + 0.6) * 0.5), Vector3(0.017, 0.112, 0.6 - pane_z1), _mat_trim)
	_add_visual_box(self, "FrameSideTrim304", Vector3(-2.616, 1.006, wall_z0 + 0.003), Vector3(0.036, 2.012, 0.010), _mat_mullion)
	_build_partition_304(Vector3(-2.664, 0.0, (pane_z0 + pane_z1) * 0.5))

	# Divider between Office 304 and Office 305 (z=2.4) with live fluted upper pane
	_add_solid_box(self, "Divider304_305_Base", Vector3(0.0, 0.52, 2.4), Vector3(5.2, 1.04, 0.12), _mat_plaster)
	_add_fluted_glass_pane("FlutedPane305", Vector3(0.0, 2.02, 2.4), Vector3(0.0, 0.0, 0.0), Vector2(5.0, 1.92), 96.0)
	_add_visual_box(self, "Divider305_Top", Vector3(0.0, 3.04, 2.4), Vector3(5.2, 0.16, 0.14), _mat_mullion)
	_add_solid_box(self, "DoorPier305", Vector3(-2.6, 1.6, 2.15), Vector3(0.14, 3.2, 0.5), _mat_plaster)


func _build_partition_304(pos: Vector3) -> void:
	var part: Node3D = _spawn_glb(self, GLB_PARTITION, "Partition304", pos, Vector3(0.0, 90.0, 0.0), Vector3(ROOM_SCALE, 1.025, ROOM_SCALE))
	if part == null:
		return
	for pane: Node in part.find_children("FlutedPane*", "MeshInstance3D", true, false):
		var mi := pane as MeshInstance3D
		var mat: ShaderMaterial = _make_fluted_material(maxf(8.0, roundf(mi.get_aabb().size.x / 0.0175)))
		mat.set_shader_parameter("rib_dark", 0.34)
		mat.set_shader_parameter("rib_light", 0.20)
		mat.set_shader_parameter("rib_edge", 0.40)
		mat.set_shader_parameter("rib_uneven", 0.16)
		mat.set_shader_parameter("seen_tint", Vector3(1.08, 1.0, 0.90))
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# frosted glass scatters light: an unseen sheet stops hard corridor shadows from landing on the office walls
	var sheet := MeshInstance3D.new()
	sheet.name = "GlassShadowSheet"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.004, 2.3, 1.40)
	sheet.mesh = bm
	sheet.position = pos + Vector3(0.014, 1.15, 0.0)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(sheet)


func _build_office_304_props() -> void:
	# Smooth slate desk + invisible collision volume. Everything on it keeps its own clue box.
	var dc := Vector3(-0.235, 0.0, 0.23)
	var top: float = 0.745
	_spawn_glb(self, GLB_DESK, "ExecutiveDesk1968", dc)
	_add_collider_box(self, "DeskCollider", dc + Vector3(0.0, 0.37, 0.0), Vector3(2.08, 0.75, 0.96))

	# Old set dressing: the desk items now lie on the credenza, the clock hangs on the east wall
	var dressing: Node3D = _spawn_glb(self, GLB_DRESSING, "Office304Dressing", Vector3.ZERO)
	_move_old_dressing(dressing)

	# Desk dressing from the target picture. Not clues, they cannot be inspected.
	var s := Vector3.ONE * ROOM_SCALE
	_spawn_glb(self, GLB_PAPERS, "PaperStack", Vector3(-0.990, top, 0.404), Vector3(0.0, 7.0, 0.0), s)
	_spawn_glb(self, GLB_HAT, "Fedora", Vector3(-0.998, top + 0.0622, 0.393), Vector3(0.0, 58.0, 0.0), s)
	_spawn_glb(self, GLB_RECORDER, "CassetteRecorder", Vector3(-0.363, top, 0.449), Vector3(0.0, 14.0, 0.0), s)
	_spawn_glb(self, GLB_NOTEBOOK, "NotebookPen", Vector3(0.063, top, 0.524), Vector3(0.0, 15.0, 0.0), s)
	_spawn_glb(self, GLB_FOLDER, "ManilaFolder", Vector3(0.239, top, 0.228), Vector3(0.0, -25.5, 0.0), s)
	# a page that Victor printed looks out of his folder. You can look at it, but it is no clue, has no string and no hint
	var list: DeskPaper3D = DeskPaper3D.make(&"list", 0.135)
	list.name = "VictorsList"
	list.transform = Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(-25.5), 0.0)), Vector3(0.239, top + 0.0030, 0.228)) * Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(2.5), 0.0)), Vector3(0.006, 0.0, 0.085))
	add_child(list)
	_add_clue_box(LIST, &"LIST_ASK", list.position + Vector3(0.0, 0.004, 0.0), Vector3(0.20, 0.03, 0.18)).rotation = list.rotation
	_spawn_glb(self, GLB_ASHTRAY, "Ashtray", Vector3(0.390, top, 0.441), Vector3.ZERO, s)
	_spawn_glb(self, GLB_CHAIR, "SlattedDeskChair", Vector3(-0.363, 0.0, -0.272), Vector3.ZERO, Vector3(1.077, 1.0, 1.077))
	_spawn_glb(self, GLB_CABINET, "FilingCabinetTall", Vector3(-2.012, 0.0, -2.049), Vector3.ZERO, Vector3(ROOM_SCALE, 1.0185, ROOM_SCALE))
	_spawn_glb(self, GLB_SWITCH, "WallSwitch", Vector3(-0.298, 1.220, -2.400), Vector3.ZERO, s * 1.45)
	# a cupboard, not a door: Office 304 has one door only, and the case depends on that
	_spawn_glb(self, GLB_CUPBOARD, "GlassCupboard", Vector3(0.592, 0.995, -2.400))
	_add_collider_box(self, "TallCabinetCollider", Vector3(-2.012, 0.74, -2.10), Vector3(0.66, 1.48, 0.64))

	# Red banker's lamp and the wide black pendant
	var lamp: Node3D = _spawn_glb(self, GLB_BANKER_LAMP, "CrimsonBankerLamp", Vector3(0.279, top, -0.040), Vector3(0.0, -16.0, 0.0), s)
	_set_layers(lamp, LAYER_RED_LAMP)
	_set_glow(lamp, "RedShadeGlass", float(Office304Look.LOOK["shade_glow"]))
	_set_surface(lamp, "RedShadeGlass", Color(0.60, 0.30, 0.30), 0.12, 0.45)
	_set_glow(lamp, "RedShadeInside", float(Office304Look.LOOK["shade_inside_glow"]))
	_set_glow(lamp, "LampBulb", float(Office304Look.LOOK["lamp_bulb_glow"]))
	var pendant: Node3D = _spawn_glb(self, GLB_PENDANT, "PendantFixture1968", Vector3(-0.038, 1.697, -0.091), Vector3.ZERO, s)
	_set_layers(pendant, LAYER_PENDANT, true)
	_set_glow(pendant, "PendantBulb", float(Office304Look.LOOK["pendant_bulb_glow"]))
	_set_glow(pendant, "WhiteEnamel", float(Office304Look.LOOK["pendant_inside_glow"]), Office304Look.LOOK["pendant_inside_color"] as Color)

	# Spotless brass lamp on east shelf (contrasts with credenza corner P-04)
	_add_solid_box(self, "EastShelf", Vector3(2.38, 0.95, -0.80), Vector3(0.38, 0.06, 1.20), _mat_mullion)
	_spawn_glb(self, GLB_BRASS_LAMP, "SpotlessBrassLamp", Vector3(2.35, 0.98, -0.80))

	# P-01: Vesperin 25mg bottle, oil-smeared cap & 4 remaining tablets
	var p01 := _add_clue_box(&"P-01", &"PROMPT_INSPECT_P01", Vector3(-0.755, 0.835, -0.045), Vector3(0.15, 0.18, 0.14))
	_spawn_glb(p01, GLB_P01, "Model_P01", Vector3(-0.01, -0.09, 0.0), Vector3(0.0, -24.0, 0.0), Vector3.ONE * 0.72)
	var count := Label3D.new() # the number on the label of the bottle
	count.name = "PillCount"
	count.text = "30"
	count.font_size = 64
	count.pixel_size = 0.00024
	count.outline_size = 0
	count.modulate = Color(0.055, 0.075, 0.100)
	count.shaded = true
	count.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(50.0)), Vector3(0.0078, -0.0600, 0.0188))
	p01.add_child(count)

	# P-02: steel blotter with a lifted corner over the clear amber tea spill + chalky mug
	var p02 := _add_clue_box(&"P-02", &"PROMPT_INSPECT_P02", Vector3(-0.344, 0.795, 0.088), Vector3(0.74, 0.12, 0.48))
	if CLUE_PROPS_LIKE_PICTURE:
		_spawn_glb(p02, GLB_P02, "Model_P02", Vector3(0.0, -0.05, 0.0), Vector3.ZERO, s)
	else:
		_spawn_glb(p02, GLB_P02_FIRST, "Model_P02", Vector3(0.0, -0.05, 0.0))
	_add_clue_shape(p02, Vector3(-0.497, -0.005, -0.025), Vector3(0.11, 0.09, 0.11))

	# P-03: Bakelite PBX phone, cord twisted towards the visitor side, chip on the left cradle prong
	var p03 := _add_clue_box(&"P-03", &"PROMPT_INSPECT_P03", Vector3(0.580, 0.825, 0.050), Vector3(0.36, 0.18, 0.34))
	if CLUE_PROPS_LIKE_PICTURE:
		_spawn_glb(p03, GLB_P03, "Model_P03", Vector3(0.026, -0.08, -0.024), Vector3(0.0, -36.0, 0.0), Vector3.ONE * 0.936)
	else:
		_spawn_glb(p03, GLB_P03_FIRST, "Model_P03", Vector3(0.026, -0.08, -0.024), Vector3(0.0, -36.0, 0.0))

	# P-04: Rear 4-bay Steel Filing Credenza (exact 98 cm height), traced corner next to the desk chair
	var p04 := _add_clue_box(&"P-04", &"PROMPT_INSPECT_P04", Vector3(1.31, 0.49, -1.96), Vector3(2.22, 0.99, 0.65))
	_spawn_glb(p04, GLB_P04, "Model_P04", Vector3(0.0, -0.49, 0.0))
	_add_collider_box(self, "CredenzaCollider", Vector3(1.31, 0.49, -1.96), Vector3(2.06, 0.984, 0.62))

	# P-05: Mid-century tubular visitor chair + floor runner with pale limestone heel marks
	var p05 := _add_clue_box(&"P-05", &"PROMPT_INSPECT_P05", Vector3(0.25, 0.43, 1.05), Vector3(1.22, 0.86, 0.98))
	_spawn_glb(p05, GLB_P05, "Model_P05", Vector3(0.0, -0.43, 0.0), Vector3(0.0, 180.0, 0.0))
	_add_collider_box(self, "VisitorChairCollider", Vector3(0.25, 0.42, 1.25), Vector3(0.56, 0.84, 0.56))


func _move_old_dressing(dressing: Node3D) -> void:
	if dressing == null:
		return
	var pens: int = 0
	_set_surface(dressing, "wall_clock_glass", Color.WHITE, 0.10, 0.65)
	for n: Node in dressing.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var id: String = String(mi.name)
		if id.begins_with("wall_clock"):
			# model hangs on the rear wall at (-1.15, 2.09, -2.38); turn it onto the east wall
			var turn := Basis(Vector3.UP, -PI / 2.0)
			mi.transform = Transform3D(turn, Vector3(2.598, 2.05, 0.35) - turn * Vector3(-1.15, 2.09, -2.385))
		elif id.begins_with("binder"):
			mi.position += Vector3(2.60, 0.231, -1.78)
		elif id.begins_with("clipboard"):
			mi.position += Vector3(1.05, 0.231, -1.42)
		elif id.begins_with("office_notepads"):
			mi.position += Vector3(0.70, 0.231, -1.70)
		elif id.contains("pencilcup"):
			mi.position += Vector3(1.10, 0.231, -1.86)
		elif id.begins_with("stationery"):
			# pens and pencils lie flat next to the cup (they used to float above each other)
			mi.position += Vector3(1.02, 0.980 - mi.get_aabb().position.y, -1.72 + 0.022 * float(pens))
			pens += 1
		elif id.begins_with("vintage_stapler"):
			mi.position += Vector3(1.62, 0.231, -1.70)


func _set_layers(node: Node, layer: int, no_shadow: bool = false) -> void:
	if node == null:
		return
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = layer
		if no_shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _set_surface(node: Node, mat_name: String, tint: Color, specular: float, roughness: float) -> void:
	if node == null:
		return
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null or src.resource_name != mat_name:
				continue
			var m := src.duplicate() as StandardMaterial3D
			m.resource_name = mat_name
			m.albedo_color *= tint
			m.metallic_specular = specular
			m.roughness = roughness
			mi.set_surface_override_material(i, m)


## The map says which house this is, so it can be read in the dark: a little of its own light, like a lit sign.
func _light_up_map(map: Node3D) -> void:
	for n: Node in map.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src != null and src.resource_name == "mat_p08_blueprint":
				var m := src.duplicate() as StandardMaterial3D
				m.emission_enabled = true
				m.emission_texture = m.albedo_texture
				m.emission_energy_multiplier = 0.42
				mi.set_surface_override_material(i, m)


func _set_glow(node: Node, mat_name: String, energy: float, color: Color = Color(0, 0, 0, 0)) -> void:
	if node == null:
		return
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null or src.resource_name != mat_name:
				continue
			var m := src.duplicate() as StandardMaterial3D
			m.resource_name = mat_name
			m.emission_enabled = true
			m.emission_energy_multiplier = energy
			if color.a > 0.0:
				m.emission = color
			mi.set_surface_override_material(i, m)


func _build_corridor_and_closet_302() -> void:
	# P-06: Series-68 door & brass mortise lockset, hung on the south side of the doorway and standing open, so the walkway and the glass wall stay clear
	var p06 := _add_clue_box(&"P-06", &"PROMPT_INSPECT_P06", Vector3(-2.090, 1.06, 1.985), Vector3(0.90, 2.12, 0.16))
	p06.rotation_degrees.y = 3.0
	var door: Node3D = _spawn_glb(p06, GLB_P06, "Model_P06", Vector3(0.0, -1.06, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, -1.0)) # mirrored: the outer lock plate faces the room
	if door != null:
		for part: String in ["JambL", "JambR", "Header"]:
			var n: Node3D = door.find_child(part, true, false) as Node3D
			if n != null:
				n.visible = false # the frame stays in the wall now, see DoorTrim below
	_add_visual_box(self, "DoorTrimA", Vector3(-2.60, 1.08, 0.575), Vector3(0.18, 2.16, 0.05), _mat_trim)
	_add_visual_box(self, "DoorTrimB", Vector3(-2.60, 1.08, 1.915), Vector3(0.18, 2.16, 0.05), _mat_trim)
	_add_visual_box(self, "DoorTrimTop", Vector3(-2.60, 2.185, 1.245), Vector3(0.18, 0.05, 1.39), _mat_trim)

	# P-07: Utility Closet 302 workbench with ruptured ballast #3E-4, Breaker 3E & MK-3 key
	var p07 := _add_clue_box(&"P-07", &"PROMPT_INSPECT_P07", Vector3(-4.55, 0.78, 3.85), Vector3(0.84, 1.58, 1.44))
	_spawn_glb(p07, GLB_P07, "Model_P07", Vector3(0.0, -0.78, 0.0))
	_add_collider_box(self, "Bench302Collider", Vector3(-4.55, 0.44, 3.85), Vector3(0.76, 0.88, 1.40))


func _build_office_305_alcove() -> void:
	# P-08: Mounted relief Corridor Grounds Plan highlighting the 45m East Service Alley
	var p08 := _add_clue_box(&"P-08", &"PROMPT_INSPECT_P08", Vector3(-1.35, 1.56, 2.48), Vector3(1.16, 0.88, 0.14))
	_light_up_map(_spawn_glb(p08, GLB_P08, "Model_P08", Vector3.ZERO))


func _build_lighting() -> void:
	var look: Dictionary = Office304Look.LOOK
	# Pendant: one round light with a soft map of its shade, so it is right from every side of the room
	var pendant: OmniLight3D = _omni("PendantSpot304", Vector3(-0.038, 1.709, -0.091), look["pendant_color"], look["pendant_energy"], look["pendant_range"], look["pendant_attenuation"])
	pendant.light_size = look["pendant_size"]
	pendant.shadow_enabled = true
	pendant.shadow_bias = 0.03
	pendant.shadow_blur = 1.2
	pendant.light_specular = 0.10
	pendant.light_cull_mask = 0xFFFFF & ~LAYER_PENDANT
	pendant.light_projector = Office304Look.shade_map()
	# Light that comes back up from the desk and the papers
	_omni("DeskBounce", Vector3(-0.19, 0.98, 0.12), look["bounce_color"], look["bounce_energy"], 4.8, 0.8).light_specular = 0.0

	var lamp_pos := Vector3(0.279, 0.963, -0.040)
	var red: OmniLight3D = _omni("CrimsonLampOmni", lamp_pos, look["lamp_color"], look["lamp_energy"], 2.5, 1.3)
	red.light_volumetric_fog_energy = 0.3
	red.light_cull_mask = 0xFFFFF & ~LAYER_PENDANT
	red.shadow_enabled = true # the desk stops the red light, the red glass does not
	red.shadow_caster_mask = 0xFFFFFFFF & ~LAYER_RED_LAMP
	var red_down := SpotLight3D.new()
	red_down.name = "CrimsonLampDown"
	red_down.position = lamp_pos
	red_down.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	red_down.light_color = look["lamp_down_color"]
	red_down.light_energy = look["lamp_down_energy"]
	red_down.spot_range = 1.25
	red_down.spot_angle = 68.0
	red_down.spot_angle_attenuation = 0.8
	red_down.light_volumetric_fog_energy = 0.3
	red_down.light_cull_mask = 0xFFFFF & ~LAYER_RED_LAMP
	red_down.shadow_enabled = true
	red_down.shadow_caster_mask = 0xFFFFFFFF & ~LAYER_RED_LAMP
	add_child(red_down)

	# Cool light behind the fluted glass
	var back: OmniLight3D = _omni("CorridorGlassLight", Vector3(-3.77, 2.33, 0.39), look["corridor_color"], look["corridor_energy"], 5.3, 1.0)
	back.shadow_enabled = true
	back.light_specular = 0.0
	var top: OmniLight3D = _omni("CorridorGlassTop", Vector3(-2.98, 2.07, -0.40), look["corridor_color"], look["corridor_top_energy"] * 2.0, 1.15, 1.3)
	top.light_specular = 0.0
	top.shadow_enabled = true # or it leaks through the wall onto the office ceiling

	var spot_corridor := SpotLight3D.new()
	spot_corridor.name = "CorridorSpot"
	spot_corridor.position = Vector3(-3.85, 2.95, 0.1)
	spot_corridor.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	spot_corridor.light_color = Color(0.45, 0.68, 0.88)
	spot_corridor.light_energy = 3.0
	spot_corridor.spot_range = 8.4
	spot_corridor.spot_angle = 72.0
	spot_corridor.shadow_enabled = true
	add_child(spot_corridor)

	var spot_corridor_s := SpotLight3D.new()
	spot_corridor_s.name = "CorridorSpotSouth"
	spot_corridor_s.position = Vector3(-3.85, 2.95, 3.2)
	spot_corridor_s.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	spot_corridor_s.light_color = Color(0.38, 0.60, 0.80)
	spot_corridor_s.light_energy = 2.4
	spot_corridor_s.spot_range = 7.5
	spot_corridor_s.spot_angle = 68.0
	spot_corridor_s.shadow_enabled = true
	add_child(spot_corridor_s)

	var sconce_mat := StandardMaterial3D.new()
	sconce_mat.albedo_color = Color(0.77, 0.05, 0.08)
	sconce_mat.emission_enabled = true
	sconce_mat.emission = Color(0.92, 0.06, 0.09)
	sconce_mat.emission_energy_multiplier = 2.6
	sconce_mat.roughness = 0.25
	_add_visual_box(self, "CorridorCrimsonSconceBox", Vector3(-5.15, 2.25, 4.60), Vector3(0.08, 0.28, 0.12), sconce_mat)

	var corridor_crimson := SpotLight3D.new()
	corridor_crimson.name = "CorridorCrimsonRim"
	var sc_pos := Vector3(-4.85, 2.25, 4.60)
	var sc_tgt := Vector3(-4.40, 0.80, 4.55)
	corridor_crimson.transform = Transform3D(Basis.looking_at((sc_tgt - sc_pos).normalized(), Vector3.UP), sc_pos)
	corridor_crimson.light_color = Color(0.92, 0.06, 0.09)
	corridor_crimson.light_energy = 3.2
	corridor_crimson.spot_range = 3.2
	corridor_crimson.spot_angle = 32.0
	corridor_crimson.spot_attenuation = 1.6
	add_child(corridor_crimson)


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


## Soft light bouncing between walls. Baked once when the room is built (needs a real renderer, so tests skip it).
func _bake_global_light() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var gi := VoxelGI.new()
	gi.name = "OfficeWingGI"
	gi.position = Vector3(-1.35, 1.6, 1.4)
	gi.size = Vector3(8.6, 3.7, 8.4)
	gi.subdiv = VoxelGI.SUBDIV_128
	add_child(gi)
	gi.bake(self)
	if gi.data != null:
		gi.data.energy = float(Office304Look.LOOK["gi_energy"])
		gi.data.use_two_bounces = true
		gi.data.propagation = 0.75


func _build_corridor_walker() -> void:
	var walker: Node3D = _spawn_glb(self, GLB_MARSH_SIL, "CorridorSilhouette", Vector3(-3.10, 0.0, WALKER_STOP_Z), Vector3(0.0, 90.0, 0.0))
	if walker != null:
		_apply_material_recursive(walker, _mat_void)
		for n: Node in walker.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_corridor_walker = walker


func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for child: Node in node.get_children():
		_apply_material_recursive(child, mat)


func _spawn_glb(
	parent: Node,
	path: String,
	node_name: String,
	pos: Vector3,
	rot_deg: Vector3 = Vector3.ZERO,
	scale_vec: Vector3 = Vector3.ONE
) -> Node3D:
	var scene := load(path) as PackedScene
	if scene == null:
		push_error("Office304Builder: failed to load GLB '%s'" % path)
		return null
	var inst := scene.instantiate() as Node3D
	if inst == null:
		push_error("Office304Builder: root is not Node3D for '%s'" % path)
		return null
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = scale_vec
	parent.add_child(inst)
	return inst


func _add_fluted_glass_pane(node_name: String, pos: Vector3, rot_deg: Vector3, pane_size: Vector2, ribs: float) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	var quad := QuadMesh.new()
	quad.size = pane_size
	mesh_inst.mesh = quad
	mesh_inst.position = pos
	mesh_inst.rotation_degrees = rot_deg
	mesh_inst.material_override = _make_fluted_material(ribs)
	mesh_inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mesh_inst)


func _make_fluted_material(ribs: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(FLUTED_3D_SHADER_PATH) as Shader
	mat.set_shader_parameter("rib_count", ribs)
	mat.set_shader_parameter("distortion", 0.012)
	mat.set_shader_parameter("optical_clarity", CaseState.optical_clarity)
	_glass_materials.append(mat)
	return mat


func _add_clue_box(clue_id: StringName, prompt_key: StringName, pos: Vector3, box_size: Vector3) -> ClueInteractable3D:
	var body := ClueInteractable3D.new()
	body.name = "Clue_%s" % String(clue_id)
	body.clue_id = clue_id
	body.prompt_key = prompt_key
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body


func _add_clue_shape(body: ClueInteractable3D, pos: Vector3, box_size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	col.position = pos
	body.add_child(col)


func _add_collider_box(parent: Node, node_name: String, pos: Vector3, box_size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


func _add_solid_box(parent: Node, node_name: String, pos: Vector3, box_size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = box_size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	parent.add_child(body)


func _add_visual_box(parent: Node, node_name: String, pos: Vector3, box_size: Vector3, mat: Material) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	mesh_inst.position = pos
	var box := BoxMesh.new()
	box.size = box_size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	parent.add_child(mesh_inst)
