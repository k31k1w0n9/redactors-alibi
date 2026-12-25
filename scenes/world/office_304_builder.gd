class_name Office304Builder
extends Node3D

## Builds one floor of City Hall in 1968:
## Office 304, East Corridor + Utility Closet 302, and Office 305 alcove.
## The look of Office 304: one lamp with a deep shade puts a cone of light on the desk, the walls stay dark, and Victor's own things say
## that a man was here a minute ago. The names on the glass are read from behind, and one line is blacked out. Nobody in the game talks
## about that line. tests/test_office_look.gd keeps these rules.
## Instantiates all 13 Blender 4.2 .glb props (CC0 Poly Haven + bespoke) + MPFB2 rigged corridor silhouette.

const LIST: StringName = &"LIST"           # Victor's list. Not a clue: nothing in the case book, the board or the hints speaks about it
const FLUTED_3D_SHADER_PATH: String = "res://fx/fluted_glass_3d.gdshader"

const DESK_AT := Vector3(-0.03, 0.745, 0.035)    # the middle of Victor's desk top. A visitor stands on the west side of it, close to the door
const DESK_TURN: float = -90.0                     # the desk and all things on it turn together. At 0 a visitor looks north
const DESK := Rect2(-0.51, -1.005, 0.96, 2.08)    # Victor's desk from above: x and z in metres
const GLB_P01: String = "res://assets/environment/props/prop_vesperin_bottle_p01.glb"
## Phone, mug and blotter drawn like target picture 1. Set to false to get the first black dial phone and tea cup back.
## Both versions show the same clue facts and use the same clue boxes.
const CLUE_PROPS_LIKE_PICTURE: bool = true
const GLB_P02: String = "res://assets/environment/props/prop_blotter_tea_mug_p02_v2.glb"
const GLB_P03: String = "res://assets/environment/props/prop_bakelite_phone_p03_v2.glb"
const GLB_P02_FIRST: String = "res://assets/environment/props/prop_blotter_tea_mug_p02.glb"
const GLB_P03_FIRST: String = "res://assets/environment/props/prop_bakelite_phone_p03.glb"
const GLB_P05: String = "res://assets/environment/props/prop_visitor_chair_runner_p05.glb"
const GLB_P06: String = "res://assets/environment/props/prop_series68_door_p06.glb"
const GLB_P07: String = "res://assets/environment/props/prop_closet302_bench_p07.glb"
const GLB_P08: String = "res://assets/environment/props/prop_grounds_plan_p08.glb"
const GLB_DRESSING: String = "res://assets/environment/props/prop_office304_dressing.glb"
const GLB_FOLDER: String = "res://assets/environment/props/prop_manila_folder_v2.glb"
# the quiet room (tools/blender/v2/quiet304)
const GLB_DESK: String = "res://assets/environment/props/prop_desk_round_corners.glb"
const GLB_RED_LAMP: String = "res://assets/environment/props/prop_dome_lamp_red.glb"
const GLB_LOW_CABINET: String = "res://assets/environment/props/prop_low_cabinet_p04.glb"
const GLB_RECORDER: String = "res://assets/environment/props/prop_flat_recorder.glb"
const GLB_BUNDLE: String = "res://assets/environment/props/prop_paper_bundle.glb"
# what Victor left here (tools/blender/v2/lived304)
const GLB_DEEP_LAMP: String = "res://assets/environment/props/prop_deep_shade_lamp.glb"
const GLB_CHAIR: String = "res://assets/environment/props/prop_arm_chair_jacket.glb"
const GLB_COAT_STAND: String = "res://assets/environment/props/prop_coat_stand.glb"
const GLB_GLASSES: String = "res://assets/environment/props/prop_round_glasses.glb"
const GLB_PENCIL: String = "res://assets/environment/props/prop_pencil_red.glb"
const GLASS_LETTERS: String = "res://assets/environment/textures/glass_letters/glass_letters_304.png"
const GLB_MARSH_SIL: String = "res://assets/characters/char_marsh_1968.glb"

const ROOM_SCALE: float = 1.064           # room is this much larger than the one measured in the picture
const OFFICE_CEILING_Y: float = 2.655
const LAYER_PENDANT: int = 2              # the pendant shade is not lit by its own bulb
const LAYER_RED_LAMP: int = 4             # the red lamp body is not lit by its own down light

const LAMP_AT := Vector3(0.10, 1.90, 0.04)        # the bulb of the one lamp over the desk
const RED_LAMP := Vector2(-0.56, -0.26)           # the small red lamp on the desk: right, near
const GLASS_X := Vector2(0.20, 2.12)              # the glass wall is in the south wall
const GLASS_TOP: float = 2.04
const GLASS_BAR_Y: float = 0.82                   # a thin bar between the low and the high panes
const GLASS_POST: float = 0.36                    # a thin post: a narrow pane, then a wide one with the names on it (0 to 1)
const WALKER_AT := Vector3(1.02, 0.0, 2.98)       # somebody stands behind the glass, in Office 305
const GLASS_GLOW_FROM := Vector3(0.90, 1.75, 2.36)  # light that comes through the glass into the room
const GLASS_GLOW_TO := Vector3(2.55, 1.05, 1.00)
const WALKER_GONE: float = -4.6                   # and walks off that far to the west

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
		# walks through Office 305, stands a while behind the glass of 304, walks on
		_walker_time = fmod(_walker_time + delta, 26.0)
		var go: float = smoothstep(9.0, 16.0, _walker_time) - smoothstep(18.0, 26.0, _walker_time)
		_corridor_walker.position.x = lerpf(WALKER_AT.x, WALKER_GONE, go)
		var eye: Camera3D = get_viewport().get_camera_3d()
		if eye != null: # you only ever see a shadow: when you go and look, nobody is there
			var from: Vector3 = to_local(eye.global_position)
			_corridor_walker.visible = from.x > -2.6 and from.z < 2.4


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

	# West wall of Office 304: plaster, with the only door (z=0.6..1.9)
	_add_solid_box(self, "WestWall", Vector3(-2.67, 1.6, -0.90), Vector3(0.14, 3.2, 3.0), _mat_plaster)
	_add_visual_box(self, "BaseboardWest", Vector3(-2.592, 0.056, -0.90), Vector3(0.017, 0.112, 3.0), _mat_trim)
	_add_visual_box(self, "DoorHeader304", Vector3(-2.67, 2.68, 1.25), Vector3(0.14, 1.04, 1.32), _mat_plaster)
	_add_solid_box(self, "DoorPier305", Vector3(-2.67, 1.6, 2.15), Vector3(0.14, 3.2, 0.5), _mat_plaster)

	# South wall, between Office 304 and Office 305: plaster with a glass wall in its east half
	_add_solid_box(self, "SouthWall304Left", Vector3((-2.6 + GLASS_X.x) * 0.5, 1.6, 2.44), Vector3(GLASS_X.x + 2.6, 3.2, 0.12), _mat_plaster)
	_add_solid_box(self, "SouthWall304Right", Vector3((GLASS_X.y + 2.6) * 0.5, 1.6, 2.44), Vector3(2.6 - GLASS_X.y, 3.2, 0.12), _mat_plaster)
	_add_visual_box(self, "SouthWall304Head", Vector3((GLASS_X.x + GLASS_X.y) * 0.5, (GLASS_TOP + 3.2) * 0.5, 2.44), Vector3(GLASS_X.y - GLASS_X.x, 3.2 - GLASS_TOP, 0.12), _mat_plaster)
	_add_collider_box(self, "GlassWallCollider", Vector3((GLASS_X.x + GLASS_X.y) * 0.5, 1.1, 2.44), Vector3(GLASS_X.y - GLASS_X.x + 0.3, 2.2, 0.12)) # laps over the walls: at a seam you could slip through
	_add_visual_box(self, "BaseboardSouth304", Vector3((-2.6 + GLASS_X.x) * 0.5, 0.056, 2.372), Vector3(GLASS_X.x + 2.6, 0.112, 0.017), _mat_trim)
	_build_glass_wall(Transform3D(Basis.IDENTITY, Vector3((GLASS_X.x + GLASS_X.y) * 0.5, 0.0, 2.44)), GLASS_X.y - GLASS_X.x)


## Ribbed glass in a thin black frame, with the names of the room on it. Somebody stands behind it.
## It is built along its own x axis. Its -z side faces Office 304, its +z side faces the people who come and read it.
func _build_glass_wall(at: Transform3D, width: float) -> void:
	var part := Node3D.new()
	part.name = "Partition304"
	part.transform = at
	add_child(part)
	var frame: StandardMaterial3D = matte_mat(Color(0.030, 0.042, 0.055), 0.42, 0.3)
	_add_visual_box(part, "GlassSill", Vector3(0.0, 0.05, 0.0), Vector3(width, 0.10, 0.15), frame)
	_add_visual_box(part, "GlassHead", Vector3(0.0, GLASS_TOP - 0.015, 0.0), Vector3(width, 0.05, 0.15), frame)
	_add_visual_box(part, "GlassBarAcross", Vector3(0.0, GLASS_BAR_Y, 0.0), Vector3(width, 0.040, 0.05), frame)
	var posts: Array[float] = [-width * 0.5, width * (GLASS_POST - 0.5), width * 0.5]
	for i: int in range(3):
		_add_visual_box(part, "GlassPost%d" % i, Vector3(posts[i], GLASS_TOP * 0.5, 0.0), Vector3(0.034, GLASS_TOP, 0.05 if i == 1 else 0.14), frame)
	for i: int in range(2):
		for high: bool in [false, true]:
			var low_y: float = GLASS_BAR_Y + 0.016 if high else 0.09
			var top_y: float = GLASS_TOP - 0.03 if high else GLASS_BAR_Y - 0.016
			var face := QuadMesh.new()
			face.size = Vector2(posts[i + 1] - posts[i] - 0.028, top_y - low_y)
			var pane := MeshInstance3D.new()
			pane.name = "FlutedPane%d%s" % [i + 1, "High" if high else "Low"]
			pane.mesh = face
			pane.position = Vector3((posts[i] + posts[i + 1]) * 0.5, (low_y + top_y) * 0.5, 0.0)
			pane.rotation_degrees.y = 180.0
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pane.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			var mat: ShaderMaterial = _make_fluted_material(roundf(face.size.x / 0.0175))
			mat.set_shader_parameter("rib_dark", 0.24)
			mat.set_shader_parameter("rib_light", 0.12)
			mat.set_shader_parameter("rib_edge", 0.32)
			mat.set_shader_parameter("rib_uneven", 0.12)
			mat.set_shader_parameter("smear", 0.003)
			mat.set_shader_parameter("seen_tint", Vector3(1.08, 1.0, 0.90))
			pane.material_override = mat
			part.add_child(pane)
			var other := pane.duplicate() as MeshInstance3D # the same pane, seen from the other side
			other.name = "OtherSide%d%s" % [i + 1, "High" if high else "Low"]
			other.position.z = 0.010
			other.rotation_degrees.y = 0.0
			part.add_child(other)
	# gold letters: 304, CITY PAPERS, V. LINDHOLM, and one line that is blacked out. In the office you see them from behind, the wrong way round
	var gold := StandardMaterial3D.new()
	gold.resource_name = "GoldLetters"
	gold.albedo_texture = load(GLASS_LETTERS) as Texture2D
	gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gold.roughness = 0.55
	gold.metallic_specular = 0.2
	gold.emission_enabled = true
	gold.emission_texture = gold.albedo_texture
	gold.emission_energy_multiplier = float(Office304Look.LOOK["letters_glow"])
	gold.render_priority = 1
	var behind := gold.duplicate() as StandardMaterial3D # the same leaf from the back
	behind.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	behind.uv1_offset = Vector3(1.0, 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		var letters := MeshInstance3D.new()
		letters.name = "GlassLetters" if side < 0.0 else "GlassLettersOutside"
		var sheet_of_gold := QuadMesh.new()
		sheet_of_gold.size = Vector2(1.0, 900.0 / 1024.0) * (posts[2] - posts[1]) * 0.86
		letters.mesh = sheet_of_gold
		letters.material_override = gold if side > 0.0 else behind
		if side < 0.0:
			letters.rotation_degrees.y = 180.0
		letters.position = Vector3((posts[1] + posts[2]) * 0.5, GLASS_BAR_Y + (GLASS_TOP - GLASS_BAR_Y) * 0.52, 0.012 * side + 0.005)
		letters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		letters.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		part.add_child(letters)
	# frosted glass scatters light: an unseen sheet stops hard shadows from the other side from landing on the office walls
	var sheet := MeshInstance3D.new()
	sheet.name = "GlassShadowSheet"
	var bm := BoxMesh.new()
	bm.size = Vector3(width + 0.1, GLASS_TOP + 0.1, 0.004)
	sheet.mesh = bm
	sheet.position = Vector3(0.0, GLASS_TOP * 0.5, -0.020)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	part.add_child(sheet)


## A place on Victor's desk, as a visitor sees it: right runs from the left end (-1.04) to the right end (1.04), near from Victor's side (-0.48) to yours (0.48).
static func on_desk(right: float, near: float, up: float = 0.0) -> Vector3:
	return DESK_AT + Vector3(right, up, near).rotated(Vector3.UP, deg_to_rad(DESK_TURN))


func _build_office_304_props() -> void:
	# The desk + invisible collision volume. Everything on it keeps its own clue box.
	var dc := Vector3(DESK_AT.x, 0.0, DESK_AT.z)
	_spawn_glb(self, GLB_DESK, "VictorsDesk", dc, Vector3(0.0, DESK_TURN, 0.0))
	_add_collider_box(self, "DeskCollider", dc + Vector3(0.0, 0.37, 0.0), Vector3(DESK.size.x, 0.75, DESK.size.y))
	_move_old_dressing(_spawn_glb(self, GLB_DRESSING, "Office304Dressing", Vector3.ZERO))

	# What Victor left here. Not clues, they cannot be inspected
	_spawn_glb(self, GLB_CHAIR, "VictorsChair", Vector3(1.00, 0.0, 0.62), Vector3(0.0, -52.0, 0.0))
	_add_collider_box(self, "ChairCollider", Vector3(1.00, 0.42, 0.62), Vector3(0.50, 0.84, 0.50))
	_spawn_glb(self, GLB_COAT_STAND, "CoatStand", Vector3(2.02, 0.0, 1.50), Vector3(0.0, -80.0, 0.0))
	_add_collider_box(self, "CoatStandCollider", Vector3(2.02, 0.90, 1.50), Vector3(0.40, 1.80, 0.40))
	_spawn_glb(self, GLB_GLASSES, "RoundGlasses", on_desk(0.02, -0.02, 0.0085), Vector3(0.0, DESK_TURN + 18.0, 0.0), Vector3.ONE * 1.08)
	_spawn_glb(self, GLB_BUNDLE, "PaperBundle", on_desk(0.76, -0.24), Vector3(0.0, DESK_TURN + 14.0, 0.0))
	_spawn_glb(self, GLB_RECORDER, "TapeRecorder", on_desk(0.83, 0.24), Vector3(0.0, DESK_TURN - 14.0, 0.0))
	_spawn_glb(self, GLB_FOLDER, "ManilaFolder", on_desk(0.48, 0.13), Vector3(0.0, DESK_TURN - 22.0, 0.0), Vector3.ONE * ROOM_SCALE)
	# a page that Victor printed looks out of his folder. You can look at it, but it is no clue, has no string and no hint
	var list: DeskPaper3D = DeskPaper3D.make(&"list", 0.135)
	list.name = "VictorsList"
	list.transform = Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(DESK_TURN - 22.0), 0.0)), on_desk(0.48, 0.13, 0.0030)) * Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(2.5), 0.0)), Vector3(0.006, 0.0, 0.085))
	add_child(list)
	_add_clue_box(LIST, &"LIST_ASK", list.position + Vector3(0.0, 0.004, 0.0), Vector3(0.20, 0.03, 0.18)).rotation = list.rotation
	_spawn_glb(self, GLB_PENCIL, "RedPencil", on_desk(0.545, 0.33, 0.001), Vector3(0.0, DESK_TURN - 38.0, 0.0))

	# One lamp with a narrow, deep shade over the desk, and Victor's small red lamp
	var over: Node3D = _spawn_glb(self, GLB_DEEP_LAMP, "DeepShadeLamp", LAMP_AT, Vector3.ZERO)
	_set_layers(over, LAYER_PENDANT, true)
	_set_glow(over, "PendantBulb", float(Office304Look.LOOK["pendant_bulb_glow"]))
	_set_glow(over, "ShadeInside", float(Office304Look.LOOK["pendant_inside_glow"]), Office304Look.LOOK["pendant_inside_color"] as Color)
	var lamp: Node3D = _spawn_glb(self, GLB_RED_LAMP, "RedDomeLamp", on_desk(RED_LAMP.x, RED_LAMP.y))
	_set_layers(lamp, LAYER_RED_LAMP)
	_set_glow(lamp, "RedShadeGlass", float(Office304Look.LOOK["shade_glow"]))
	_set_glow(lamp, "RedShadeInside", float(Office304Look.LOOK["shade_inside_glow"]))
	_set_glow(lamp, "LampBulb", float(Office304Look.LOOK["lamp_bulb_glow"]))

	# P-01: Vesperin 25mg bottle, oil-smeared cap & 4 remaining tablets
	var p01 := _add_clue_box(&"P-01", &"PROMPT_INSPECT_P01", on_desk(-0.27, -0.31, 0.090), Vector3(0.15, 0.18, 0.14))
	p01.rotation_degrees.y = DESK_TURN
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
	var p02 := _add_clue_box(&"P-02", &"PROMPT_INSPECT_P02", on_desk(0.05, 0.02, 0.050), Vector3(0.74, 0.12, 0.48))
	p02.rotation_degrees.y = DESK_TURN
	_spawn_glb(p02, GLB_P02 if CLUE_PROPS_LIKE_PICTURE else GLB_P02_FIRST, "Model_P02", Vector3(0.0, -0.05, 0.0), Vector3.ZERO, Vector3.ONE * (ROOM_SCALE if CLUE_PROPS_LIKE_PICTURE else 1.0))
	_add_clue_shape(p02, Vector3(-0.497, -0.005, -0.025), Vector3(0.11, 0.09, 0.11))

	# P-03: the grey phone, cord twisted towards the visitor side, chip on the left cradle prong
	var p03 := _add_clue_box(&"P-03", &"PROMPT_INSPECT_P03", on_desk(-0.76, 0.10, 0.080), Vector3(0.36, 0.18, 0.34))
	p03.rotation_degrees.y = DESK_TURN
	_spawn_glb(p03, GLB_P03 if CLUE_PROPS_LIKE_PICTURE else GLB_P03_FIRST, "Model_P03", Vector3(0.026, -0.08, -0.024), Vector3(0.0, 24.0, 0.0), Vector3.ONE * (0.936 if CLUE_PROPS_LIKE_PICTURE else 1.0))

	# P-04: a low steel cabinet, closed. The corner next to Victor's chair has the trace
	var p04 := _add_clue_box(&"P-04", &"PROMPT_INSPECT_P04", Vector3(2.33, 0.49, -1.42), Vector3(1.64, 0.99, 0.54))
	p04.rotation_degrees.y = -90.0
	_spawn_glb(p04, GLB_LOW_CABINET, "Model_P04", Vector3(0.0, -0.49, 0.0))
	_add_collider_box(self, "CabinetCollider", Vector3(2.33, 0.49, -1.42), Vector3(0.50, 0.984, 1.56))

	# P-05: Mid-century tubular visitor chair + floor runner with pale limestone heel marks
	var p05 := _add_clue_box(&"P-05", &"PROMPT_INSPECT_P05", Vector3(-0.85, 0.43, -0.45), Vector3(1.22, 0.86, 0.98))
	p05.rotation_degrees.y = -90.0
	_spawn_glb(p05, GLB_P05, "Model_P05", Vector3(0.0, -0.43, 0.0), Vector3(0.0, 180.0, 0.0))
	_add_collider_box(self, "VisitorChairCollider", Vector3(-1.05, 0.42, -0.45), Vector3(0.56, 0.84, 0.56))


## Of the first set only two things stay: the clock, over the door, and the waste paper bin.
func _move_old_dressing(dressing: Node3D) -> void:
	if dressing == null:
		return
	_set_surface(dressing, "wall_clock_glass", Color(1.0, 1.0, 1.0, 0.0), 0.0, 1.0)
	for n: Node in dressing.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var id: String = String(mi.name)
		if id.begins_with("wall_clock"):
			# model hangs on the rear wall at (-1.15, 2.09, -2.38); turn it onto the west wall
			var turn := Basis(Vector3.UP, PI / 2.0)
			mi.transform = Transform3D(turn, Vector3(-2.598, 2.38, 1.25) - turn * Vector3(-1.15, 2.09, -2.385))
		elif id.contains("trash"):
			mi.position = Vector3(0.80, 0.0, 1.35) - Vector3(mi.get_aabb().get_center().x, mi.get_aabb().position.y, mi.get_aabb().get_center().z)
		else:
			mi.visible = false


func _set_layers(node: Node, layer: int, no_shadow: bool = false) -> void:
	if node == null:
		return
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = layer
		if no_shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _set_material(node: Node, mat_name: String, mat: Material) -> void:
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src: Material = mi.get_active_material(i)
			if src != null and src.resource_name == mat_name:
				mi.set_surface_override_material(i, mat)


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
	# The lamp: one round light with a map of its deep shade. It makes a cone with an edge: the desk is bright, the walls stay dark
	var over: OmniLight3D = _omni("DeskLight304", LAMP_AT, look["pendant_color"], look["pendant_energy"], look["pendant_range"], look["pendant_attenuation"])
	over.light_size = look["pendant_size"]
	over.shadow_enabled = true
	over.shadow_bias = 0.03
	over.shadow_blur = 1.2
	over.light_specular = 0.10
	over.light_cull_mask = 0xFFFFF & ~LAYER_PENDANT
	over.light_projector = Office304Look.shade_map()
	over.light_volumetric_fog_energy = 0.25 # fog knows nothing about the shade, so the cone in the air is a shape of its own
	var air := MeshInstance3D.new()
	air.name = "LampAir304"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.130
	cone.bottom_radius = 0.130 + look["air_height"] * tan(deg_to_rad(look["air_angle"]))
	cone.height = look["air_height"]
	cone.radial_segments = 64
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	air.mesh = cone
	air.position = LAMP_AT + Vector3(0.0, -0.148 - look["air_height"] * 0.5, 0.0)
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var dust := ShaderMaterial.new()
	dust.shader = load("res://fx/light_cone.gdshader") as Shader
	dust.set_shader_parameter("strength", look["air_strength"])
	air.material_override = dust
	add_child(air)
	# Light that comes back up from the desk and the papers
	_omni("DeskBounce", on_desk(0.0, 0.08, 0.235), look["bounce_color"], look["bounce_energy"], 4.8, 0.8).light_specular = 0.0

	var lamp_pos: Vector3 = on_desk(RED_LAMP.x, RED_LAMP.y, 0.255)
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
	red_down.spot_angle = 66.0
	red_down.spot_angle_attenuation = 0.8
	red_down.light_volumetric_fog_energy = 0.3
	red_down.light_cull_mask = 0xFFFFF & ~LAYER_RED_LAMP
	red_down.shadow_enabled = true
	red_down.shadow_caster_mask = 0xFFFFFFFF & ~LAYER_RED_LAMP
	add_child(red_down)

	# Cool light behind the ribbed glass, in Office 305
	var back: OmniLight3D = _omni("GlassLight305", Vector3(-0.19, 2.33, 3.57), look["corridor_color"], look["corridor_energy"], 5.3, 1.0)
	back.shadow_enabled = true
	back.light_specular = 0.0
	# a pale wall behind whoever stands there
	var pale: OmniLight3D = _omni("PaleWall305", Vector3(1.75, 1.45, 3.75), look["corridor_color"], look["pale_wall_energy"], 2.2, 0.9)
	pale.light_specular = 0.0
	pale.light_volumetric_fog_energy = 0.0
	pale.shadow_enabled = true # or it leaks through the wall into Office 304
	# a little of that light comes through the glass and lands on the coat stand and the wall
	var through := SpotLight3D.new()
	through.name = "ThroughTheGlass"
	through.position = GLASS_GLOW_FROM
	through.look_at_from_position(GLASS_GLOW_FROM, GLASS_GLOW_TO, Vector3.UP)
	through.light_color = look["corridor_color"]
	through.light_energy = look["through_energy"]
	through.spot_range = 3.2
	through.spot_angle = 42.0
	through.spot_angle_attenuation = 0.6
	through.light_specular = 0.0
	through.light_volumetric_fog_energy = 0.0
	through.shadow_enabled = true
	add_child(through)
	var spot_305 := SpotLight3D.new()
	spot_305.name = "Spot305"
	spot_305.position = Vector3(0.10, 2.95, 3.65)
	spot_305.rotation_degrees = Vector3(-86.0, 90.0, 0.0)
	spot_305.light_color = Color(0.45, 0.68, 0.88)
	spot_305.light_energy = 3.0
	spot_305.spot_range = 8.4
	spot_305.spot_angle = 72.0
	spot_305.shadow_enabled = true
	add_child(spot_305)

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
	var walker: Node3D = _spawn_glb(self, GLB_MARSH_SIL, "CorridorSilhouette", WALKER_AT, Vector3(0.0, 222.0, 0.0))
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
