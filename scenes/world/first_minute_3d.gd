class_name FirstMinute3D
extends Node3D

## Room 303 at night, seen from the corridor: a locked door with light behind the glass, a page and a pen in your hand.
## Built when a new game starts and removed before Case 1 starts.
## The page itself is drawn flat by FirstMinutePage and shown on the paper through a SubViewport.

const DIR: String = "res://assets/environment/props/"
const DOOR_ANGLE: float = 97.0
const PAPER := Vector2(0.210, 0.254)        # metres, the same shape as FirstMinutePage.PAGE

## One table for the light. Change a number here, nothing else.
const LOOK: Dictionary = {
	"room_energy": 8.2, "room_color": Color(1.0, 0.800, 0.560), "room_fill": 2.7, "spill": 14.0, "desk_lamp": 0.9, "talk_energy": 10.0,
	"glass": 1.15, "glass_color": Color(1.0, 0.800, 0.560), "glass_light": 0.42,
	"corridor_energy": 1.9, "corridor_color": Color(0.60, 0.75, 0.88), "corridor_back": 0.55,
	"page_energy": 0.62, "page_color": Color(0.80, 0.89, 0.98),
	"red_energy": 0.26, "red_color": Color(0.95, 0.06, 0.08),
	"ambient": 0.13, "ambient_color": Color(0.40, 0.52, 0.64), "exposure": 1.0, "contrast": 1.12, "saturation": 0.95, "fog": 0.020,
}

## Room 303 from above: x and z in metres. It is the room of the head of the department, so it is bigger than Sterling's. Its rear wall stands in one line
## with the outer wall of Office 304. The left half, with the sofa, cannot be seen from the hall. It waits for Case 5.
const ROOM := Rect2(-6.22, -5.34, 8.60, 5.20)
const REAR: float = ROOM.position.y
const DESK := Vector3(0.46, 0.0, -3.28)                  # its old desk: 1.2 m free behind it, for the chair and the doors of the books
const TALK := Vector3(-4.50, 0.0, -2.75)                 # the low table. The sofa stands at the wall behind it, two soft chairs before it
const TALK_LAMP := Vector3(-4.50, 1.90, -2.75)
const HANGING_LAMP := Vector3(0.36, 1.90, -3.28)
const GREEN_LAMP := Vector3(0.70, 0.78, -3.18)
## What shines when the light is on, and how much
const SHINING: Dictionary = {"PendantBulb": 5.0, "WhiteEnamel": 0.9, "GreenGlassLit": 0.22, "LampTubeLit": 3.0}

## How the hand holds the page: position in front of the eye, then tilt (degrees).
const HAND: Dictionary = {
	&"away": [Vector3(-0.02, -0.42, -0.36), Vector3(-62.0, 0.0, 4.0)],
	&"line_1": [Vector3(-0.004, -0.166, -0.300), Vector3(-27.0, 0.0, 1.2)],
	&"low": [Vector3(-0.03, -0.318, -0.330), Vector3(-56.0, 0.0, 4.0)],
	&"line_2": [Vector3(-0.070, -0.094, -0.300), Vector3(-20.0, 7.0, 1.6)],
	&"date": [Vector3(-0.080, -0.100, -0.205), Vector3(-14.0, 6.0, 0.6)],
}
const EYE: Dictionary = {
	&"start": [Vector3(0.10, 1.56, 2.85), Vector3(-8.0, 1.5, 0.0)],
	&"line_1": [Vector3(0.06, 1.55, 2.42), Vector3(-8.0, 1.0, 0.0)],
	&"open": [Vector3(0.02, 1.52, 2.36), Vector3(-9.0, 0.0, 0.0)],
	&"line_2": [Vector3(-0.02, 1.54, 2.46), Vector3(-9.0, 9.5, 0.0)],
	&"date": [Vector3(-0.02, 1.54, 2.44), Vector3(-9.5, 8.0, 0.0)],
}

var camera: Camera3D
var page: FirstMinutePage

var _view: SubViewport
var _hand: Node3D
var _paper: MeshInstance3D
var _paper_mat: ShaderMaterial
var _pen: Node3D
var _leaf: Node3D
var _handle: Node3D
var _glass_mat: StandardMaterial3D
var _room_lights: Array[Light3D] = []
var _room_full: Array[float] = []
var _glass_light: OmniLight3D
var _bulb_mats: Array[StandardMaterial3D] = []
var _bulb_full: Array[float] = []
var _room_level: float = 1.0
var _open: float = 0.0
var _focus: float = 0.34
var _attributes: CameraAttributesPractical
var _hand_at := Transform3D()
var _eye_at := Transform3D()
var _time: float = 0.0


func _ready() -> void:
	_build_walls()
	_build_door()
	_build_room()
	_build_light()
	_build_eye()
	set_eye(&"start")
	set_hand(&"away")
	set_room_level(1.0)
	set_door(0.0)


func _process(delta: float) -> void:
	_time += delta
	# nobody holds a page perfectly still
	var sway := Vector3(sin(_time * 0.83) * 0.0016, sin(_time * 1.27) * 0.0012, 0.0)
	camera.transform = _eye_at * Transform3D(Basis.from_euler(Vector3(sin(_time * 0.61) * 0.0016, sin(_time * 0.47) * 0.0022, 0.0)), Vector3.ZERO)
	_hand.transform = _hand_at.translated(sway)


# --- what the scene can do ---------------------------------------------------------------------------------

func set_eye(id: StringName) -> void:
	_eye_at = _pose(EYE[id])


func set_hand(id: StringName) -> void:
	_hand_at = _pose(HAND[id])


func move_eye(t: Tween, id: StringName, seconds: float) -> MethodTweener:
	return t.tween_method(func(at: Transform3D) -> void: _eye_at = at, _eye_at, _pose(EYE[id]), seconds)


func move_hand(t: Tween, from: StringName, to: StringName, seconds: float) -> MethodTweener:
	return t.tween_method(func(k: float) -> void: _hand_at = _pose(HAND[from]).interpolate_with(_pose(HAND[to]), k), 0.0, 1.0, seconds)


static func _pose(p: Array) -> Transform3D:
	var turn: Vector3 = p[1]
	return Transform3D(Basis.from_euler(turn * (PI / 180.0)), p[0])


## 0 = shut, 1 = wide open. The door goes into the room.
func set_door(amount: float) -> void:
	_open = amount
	_leaf.rotation_degrees.y = DOOR_ANGLE * amount
	_glass_light.light_energy = float(LOOK["glass_light"]) * _room_level * (1.0 - clampf(amount * 1.6, 0.0, 1.0))


func door_open() -> float:
	return _open


## The knob: 0 = at rest, 1 = turned.
func set_handle(amount: float) -> void:
	_handle.rotation_degrees.z = 34.0 * amount


func get_handle() -> float:
	return _handle.rotation_degrees.z / 34.0


func set_room_level(level: float) -> void:
	_room_level = level
	for i: int in range(_room_lights.size()):
		_room_lights[i].light_energy = _room_full[i] * level
		_room_lights[i].visible = level > 0.001
	_glass_mat.emission_energy_multiplier = float(LOOK["glass"]) * level
	for i: int in range(_bulb_mats.size()):
		_bulb_mats[i].emission_energy_multiplier = _bulb_full[i] * level
	_glass_light.light_energy = float(LOOK["glass_light"]) * level * (1.0 - clampf(_open * 1.6, 0.0, 1.0))
	_glass_light.visible = level > 0.001
	if camera != null and camera.environment != null: # the haze must go dark at once, not slowly
		camera.environment.volumetric_fog_temporal_reprojection_enabled = level > 0.5


func is_room_lit() -> bool:
	return _room_level > 0.5


## How far away the eye looks: near = the page is sharp, far = the door is sharp.
func set_focus(metres: float) -> void:
	_focus = metres
	_attributes.dof_blur_far_distance = metres + 0.22
	_attributes.dof_blur_far_transition = maxf(1.2, metres * 1.5)
	_attributes.dof_blur_far_enabled = metres < 1.8
	_attributes.dof_blur_near_enabled = metres > 0.9
	_attributes.dof_blur_near_distance = 0.55
	_attributes.dof_blur_near_transition = 0.40


func get_focus() -> float:
	return _focus


## Puts the pen on the page. height: 0 = the tip touches the paper, 1 = a finger above it.
func set_pen(at: Vector2, height: float) -> void:
	var on_paper := Vector3((at.x / FirstMinutePage.PAGE.x - 0.5) * PAPER.x, (0.5 - at.y / FirstMinutePage.PAGE.y) * PAPER.y, 0.0003 + height * 0.011)
	_pen.position = on_paper
	_paper_mat.set_shader_parameter("pen_tip", at)
	_paper_mat.set_shader_parameter("pen_height", height)


## The place on the page under a point of the screen, in page pixels. It can lie outside the page.
func page_at(screen: Vector2) -> Vector2:
	var from: Vector3 = camera.project_ray_origin(screen)
	var way: Vector3 = camera.project_ray_normal(screen)
	var face: Transform3D = _paper.global_transform
	var hit: Variant = Plane(face.basis.z.normalized(), face.origin).intersects_ray(from, way)
	if hit == null:
		return Vector2(-1.0e4, -1.0e4)
	var local: Vector3 = face.affine_inverse() * (hit as Vector3)
	return Vector2(local.x / PAPER.x + 0.5, 0.5 - local.y / PAPER.y) * FirstMinutePage.PAGE


func screen_at(on_page: Vector2) -> Vector2:
	var uv: Vector2 = on_page / FirstMinutePage.PAGE
	return camera.unproject_position(_paper.global_transform * Vector3((uv.x - 0.5) * PAPER.x, (0.5 - uv.y) * PAPER.y, 0.0))


# --- building ----------------------------------------------------------------------------------------------

func _build_walls() -> void:
	var plaster: StandardMaterial3D = CityHallSet.wall()
	var floor_mat: StandardMaterial3D = Office304Builder.pbr_mat("terrazzo_tiles", Color(0.32, 0.44, 0.56), Vector3(0.75, 0.75, 0.75), 0.50, 0.05, 0.50)
	var room_floor: StandardMaterial3D = Office304Builder.pbr_mat("dirty_carpet", Color(0.46, 0.27, 0.15), Vector3(1.15, 1.15, 1.15), 1.0, 0.0)
	var trim: StandardMaterial3D = CityHallSet.skirting()
	var runner: StandardMaterial3D = Office304Builder.pbr_mat("dirty_carpet", Color(0.62, 0.05, 0.07), Vector3(1.15, 1.15, 1.15), 1.0, 0.0)
	# corridor. The walls go in behind the door frame, so no light comes through beside it
	_box("Floor", Vector3(0.0, -0.05, 1.5), Vector3(9.0, 0.10, 3.2), floor_mat)
	_box("Runner", Vector3(0.0, 0.006, 1.42), Vector3(9.0, 0.012, 1.10), runner)
	_box("Ceiling", Vector3(0.0, 2.90, 1.5), Vector3(9.0, 0.10, 3.2), plaster)
	_box("WallLeft", Vector3(-2.75, 1.43, -0.07), Vector3(4.50, 2.86, 0.14), plaster)
	_box("WallRight", Vector3(2.75, 1.43, -0.07), Vector3(4.50, 2.86, 0.14), plaster)
	_box("WallTop", Vector3(0.0, 2.50, -0.07), Vector3(1.00, 0.72, 0.14), plaster)
	_box("WallBehind", Vector3(0.0, 1.43, 3.1), Vector3(9.0, 2.86, 0.14), plaster)
	CityHallSet.dress_hall_wall(self, "Left", Vector3(-4.98, 0.0, 0.0), Vector3(-0.52, 0.0, 0.0), Vector3.BACK)
	CityHallSet.dress_hall_wall(self, "Right", Vector3(0.52, 0.0, 0.0), Vector3(4.98, 0.0, 0.0), Vector3.BACK)
	_model("prop_light_switch_v2.glb", Vector3(0.74, 1.20, ROOM.end.y - 0.02), Vector3(0.0, 180.0, 0.0), Vector3.ONE * CityHallSet.SWITCH_SIZE) # inside, beside the knob
	# the room
	var warm: StandardMaterial3D = Office304Builder.painted_mat("res://assets/environment/textures/plaster_office304/", Color(1.42, 1.06, 0.80), 0.52, 0.32)
	var mid: Vector2 = ROOM.get_center()
	var wide: float = ROOM.size.x + 0.28
	var deep: float = ROOM.size.y + 0.19
	_box("RoomFloor", Vector3(mid.x, -0.05, -0.09 - deep * 0.5), Vector3(wide, 0.10, deep), room_floor)
	_box("RoomCeiling", Vector3(mid.x, 2.70, -0.14 - deep * 0.5), Vector3(wide, 0.10, deep), warm)
	_box("RoomRear", Vector3(mid.x, 1.33, REAR - 0.07), Vector3(wide, 2.66, 0.14), warm)
	_box("RoomLeft", Vector3(ROOM.position.x - 0.07, 1.33, -0.15 - deep * 0.5), Vector3(0.14, 2.66, deep), warm)
	_box("RoomRight", Vector3(ROOM.end.x + 0.07, 1.33, -0.15 - deep * 0.5), Vector3(0.14, 2.66, deep), warm)
	_box("RoomFront", Vector3((ROOM.position.x - 0.62) * 0.5, 1.33, ROOM.end.y - 0.01), Vector3(-0.62 - ROOM.position.x, 2.66, 0.02), warm)
	_box("RoomFrontRight", Vector3((ROOM.end.x + 0.62) * 0.5, 1.33, ROOM.end.y - 0.01), Vector3(ROOM.end.x - 0.62, 2.66, 0.02), warm)
	_box("RoomFrontTop", Vector3(0.0, 2.42, ROOM.end.y - 0.01), Vector3(1.24, 0.48, 0.02), warm)
	_box("RoomSkirting", Vector3(mid.x, 0.056, REAR + 0.0085), Vector3(ROOM.size.x, 0.112, 0.017), trim)


func _build_door() -> void:
	var door: Node3D = _model("prop_door_303.glb", Vector3.ZERO)
	_leaf = door.find_child("DoorLeaf303", true, false) as Node3D
	_handle = door.find_child("DoorHandle303", true, false) as Node3D
	var glass := door.find_child("DoorGlass303", true, false) as MeshInstance3D
	_glass_mat = StandardMaterial3D.new()
	_glass_mat.albedo_color = Color(0.46, 0.54, 0.58)
	_glass_mat.roughness = 0.42
	_glass_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_glass_mat.emission_enabled = true
	_glass_mat.emission = LOOK["glass_color"]
	_glass_mat.emission_texture = CityHallSet.ribbed_glow()
	_glass_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_glass_mat.emission = LOOK["glass_color"]
	_glass_mat.uv1_triplanar = false
	glass.visible = false # its uv is not made for one big picture, so a flat pane stands in for it
	for side: float in [1.0, -1.0]:
		var pane := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.664, 0.944)
		pane.mesh = q
		pane.material_override = _glass_mat
		pane.position = Vector3(0.464, 1.460, 0.004 * side)
		pane.rotation_degrees.y = 0.0 if side > 0.0 else 180.0
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_leaf.add_child(pane)
	CityHallSet.room_sign(self, Vector3(0.74, 0.0, 0.0), 0.0, "303") # on the side of the knob


## Keiki's picture 5 of 26 December, at night and with nobody in it: books, old wood, leather, a green desk lamp, warm light.
## The bookcases, the chair and the hanging lamp are the ones of the other offices, so it is a room of the same building.
## Keiki saw where each piece stands on a drawing from above, and said: "Build both". The soft chair is for a visitor, it looks at the desk.
func _build_room() -> void:
	for x: float in [0.10, 1.10]:
		var books: Node3D = _model("prop_bookcase_glass_tall.glb", Vector3(x, 0.0, REAR + 0.01))
		(books.find_child("BookcaseGlass", true, false) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model("prop_curtain_shut.glb", Vector3(-1.13, 0.0, REAR + 0.01), Vector3.ZERO, Vector3(0.92, 1.02, 1.0))
	_model("prop_old_wood_desk.glb", DESK)
	_model("prop_old_desk_things.glb", DESK + Vector3(-0.14, 0.78, 0.0))
	# an old room, but people worked in it until this spring: a black phone and a small flat screen, off. Both look at the chair
	var phone: Node3D = _model("prop_office_phone_90s.glb", DESK + Vector3(0.66, 0.78, 0.17), Vector3(0.0, 204.0, 0.0))
	phone.name = "DeskPhone"
	CityHallSet.paint(phone, "PhoneWhite", Color(0.030, 0.028, 0.026))
	CityHallSet.paint(phone, "PhoneKey", Color(0.150, 0.145, 0.135))
	_model("prop_small_screen.glb", DESK + Vector3(0.61, 0.78, -0.22), Vector3(0.0, 226.0, 0.0)).name = "DeskScreen"
	_model("prop_arm_chair_leather.glb", DESK + Vector3(-0.16, 0.0, -0.64), Vector3(0.0, 10.0, 0.0), Vector3.ONE * 1.10)
	_model("prop_club_chair_tan.glb", Vector3(-0.57, 0.0, -1.84), Vector3(0.0, 106.0, 0.0))
	_build_talk_corner()
	var lamps: Array[Node3D] = [
		_model("prop_banker_lamp_green.glb", GREEN_LAMP, Vector3(0.0, -12.0, 0.0), Vector3.ONE * 1.08),
		_model("prop_pendant_cone_v2.glb", HANGING_LAMP - Vector3(0.0, 0.02, 0.0), Vector3.ZERO, Vector3.ONE * CityHallSet.LAMP_SIZE),
		_model("prop_pendant_cone_v2.glb", TALK_LAMP - Vector3(0.0, 0.02, 0.0), Vector3.ZERO, Vector3.ONE * CityHallSet.LAMP_SIZE),
	]
	for lamp: Node3D in lamps:
		for n: Node in lamp.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i: int in range(mi.mesh.get_surface_count()):
				var src := mi.get_active_material(i) as StandardMaterial3D
				if src == null or not SHINING.has(src.resource_name):
					continue
				var m := src.duplicate() as StandardMaterial3D
				m.emission_enabled = true
				if src.resource_name != "GreenGlassLit":
					m.emission = LOOK["room_color"]
				mi.set_surface_override_material(i, m)
				_bulb_mats.append(m)
				_bulb_full.append(float(SHINING[src.resource_name]))


## Where the head of the department sat with visitors: the sofa and the low table of Sterling's room, in the leather of this room, and two more soft chairs.
## The way to sit there is wide enough on every side (look/furniture-rules.md). Nobody sees it in Case 1.
func _build_talk_corner() -> void:
	var tan_: Node3D = _model("prop_club_chair_tan.glb", TALK + Vector3(1.17, 0.0, -0.67), Vector3(0.0, -90.0, 0.0))
	tan_.name = "TalkChair1"
	_model("prop_club_chair_tan.glb", TALK + Vector3(1.17, 0.0, 0.67), Vector3(0.0, -90.0, 0.0)).name = "TalkChair2"
	var leather: Dictionary = {}
	for n: Node in tan_.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			leather[mi.mesh.surface_get_material(i).resource_name.trim_prefix("Tan")] = mi.mesh.surface_get_material(i)
	var sofa: Node3D = _model("prop_club_sofa_red.glb", Vector3(ROOM.position.x + 0.52, 0.0, TALK.z), Vector3(0.0, 90.0, 0.0))
	sofa.name = "TalkSofa"
	var table: Node3D = _model("prop_tea_table.glb", TALK, Vector3(0.0, 90.0, 0.0))
	table.name = "TalkTable"
	var nothing := StandardMaterial3D.new() # no tea set: nobody was here for months
	nothing.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
	nothing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	for piece: Node3D in [sofa, table]:
		for n: Node in piece.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			for i: int in range(mi.mesh.get_surface_count()):
				var is_: String = mi.mesh.surface_get_material(i).resource_name
				if leather.has(is_.trim_prefix("Sofa")) and is_ != "SofaNail" and is_.begins_with("Sofa"):
					mi.set_surface_override_material(i, leather[is_.trim_prefix("Sofa")])
				elif is_ in ["China", "ChinaLine", "TeaInCup"]:
					mi.set_surface_override_material(i, nothing)
	_model("prop_curtain_shut.glb", Vector3(TALK.x, 0.0, REAR + 0.01), Vector3.ZERO, Vector3(1.18, 1.02, 1.0)).name = "SecondCurtain"


func _build_light() -> void:
	var lamp := _omni(HANGING_LAMP, LOOK["room_color"], LOOK["room_energy"], 7.5, 1.1)
	lamp.light_projector = Office304Look.shade_map()
	lamp.light_size = 0.05
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.03
	lamp.shadow_blur = 1.2
	lamp.light_volumetric_fog_energy = 0.6
	lamp.light_specular = 0.008 # or the floor shows one white spot
	var fill := _omni(Vector3(0.16, 1.75, -0.95), LOOK["room_color"], LOOK["room_fill"], 5.4, 0.9)
	fill.light_specular = 0.0
	fill.shadow_enabled = true
	var spill := SpotLight3D.new() # the light that falls out of the door, onto the floor and the frame
	spill.position = Vector3(0.24, 1.86, -2.60)
	spill.light_color = LOOK["room_color"]
	spill.light_energy = LOOK["spill"]
	spill.spot_range = 7.0
	spill.spot_angle = 27.0
	spill.spot_attenuation = 0.7
	spill.shadow_enabled = true
	spill.shadow_bias = 0.03
	spill.light_volumetric_fog_energy = 0.7
	spill.light_specular = 0.004
	add_child(spill)
	spill.basis = Basis.looking_at(Vector3(0.0, 0.62, 0.0) - spill.position)
	var desk := _omni(GREEN_LAMP + Vector3(0.0, 0.29, 0.04), LOOK["room_color"], LOOK["desk_lamp"], 1.5, 1.4) # the green lamp
	desk.light_specular = 0.05
	var talk := _omni(TALK_LAMP, LOOK["room_color"], LOOK["talk_energy"], 2.9, 1.1) # it ends before the part that you see from the hall
	talk.light_projector = Office304Look.shade_map()
	talk.shadow_enabled = true
	talk.light_specular = 0.008
	for l: Light3D in [lamp, fill, spill, desk, talk]:
		_room_lights.append(l)
		_room_full.append(l.light_energy)
	# what comes through the frosted glass while the door is shut
	_glass_light = _omni(Vector3(0.02, 1.45, 0.42), LOOK["glass_color"], LOOK["glass_light"], 2.6, 1.0)
	_glass_light.light_specular = 0.25

	var top := SpotLight3D.new()
	top.position = Vector3(-1.05, 2.82, 1.25)
	top.rotation_degrees = Vector3(-80.0, -14.0, 0.0)
	top.light_color = LOOK["corridor_color"]
	top.light_energy = LOOK["corridor_energy"]
	top.spot_range = 5.0
	top.spot_angle = 66.0
	top.spot_attenuation = 0.8
	top.shadow_enabled = true
	add_child(top)
	_omni(Vector3(1.9, 2.0, 1.6), LOOK["corridor_color"], LOOK["corridor_back"], 3.4, 1.2).light_specular = 0.0

	var red_mat := StandardMaterial3D.new()
	red_mat.albedo_color = Color(0.5, 0.02, 0.03)
	red_mat.emission_enabled = true
	red_mat.emission = LOOK["red_color"]
	red_mat.emission_energy_multiplier = 2.2
	red_mat.roughness = 0.3
	_box("RedLamp", Vector3(1.32, 2.32, 0.045), Vector3(0.10, 0.17, 0.09), red_mat)
	_box("RedLampBase", Vector3(1.32, 2.32, 0.010), Vector3(0.15, 0.23, 0.02), Office304Builder.matte_mat(Color(0.05, 0.07, 0.09), 0.4))
	_omni(Vector3(1.32, 2.28, 0.24), LOOK["red_color"], LOOK["red_energy"], 1.7, 1.3)


func _build_eye() -> void:
	camera = Camera3D.new()
	camera.name = "Eye"
	camera.fov = 48.0
	camera.near = 0.03
	_attributes = CameraAttributesPractical.new()
	_attributes.dof_blur_amount = 0.055
	camera.attributes = _attributes
	add_child(camera)
	_set_environment.call_deferred()

	_hand = Node3D.new()
	_hand.name = "Hand"
	camera.add_child(_hand)

	_view = SubViewport.new()
	_view.name = "PageView"
	_view.size = Vector2i(FirstMinutePage.PAGE)
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	page = FirstMinutePage.new()
	_view.add_child(page)

	_paper_mat = ShaderMaterial.new()
	_paper_mat.shader = load("res://fx/first_minute_page.gdshader") as Shader
	_paper_mat.set_shader_parameter("page", _view.get_texture())
	_paper_mat.set_shader_parameter("fibres", FirstMinutePage.fibres())
	_paper_mat.set_shader_parameter("page_size", FirstMinutePage.PAGE)
	_paper = MeshInstance3D.new()
	_paper.name = "Paper"
	var quad := QuadMesh.new()
	quad.size = PAPER
	_paper.mesh = quad
	_paper.material_override = _paper_mat
	_hand.add_child(_paper)
	var board := MeshInstance3D.new() # a stiff board under the page
	var bm := BoxMesh.new()
	bm.size = Vector3(PAPER.x + 0.012, PAPER.y + 0.014, 0.004)
	board.mesh = bm
	board.material_override = Office304Builder.matte_mat(Color(0.030, 0.040, 0.052), 0.55)
	board.position = Vector3(0.0, 0.0, -0.0026)
	_hand.add_child(board)

	_pen = Node3D.new()
	_pen.name = "Pen"
	_paper.add_child(_pen)
	var model := (load(DIR + "prop_black_pen.glb") as PackedScene).instantiate() as Node3D
	model.basis = Basis(Quaternion(Vector3.UP, Vector3(0.50, -0.36, 0.79).normalized())) # leans the way a right hand holds it
	_pen.add_child(model)

	var lamp := SpotLight3D.new() # over your shoulder, so the page can always be read
	lamp.position = Vector3(-0.28, 0.42, 0.30)
	lamp.light_color = LOOK["page_color"]
	lamp.light_energy = LOOK["page_energy"]
	lamp.spot_range = 1.5
	lamp.spot_angle = 26.0
	lamp.spot_angle_attenuation = 1.4
	lamp.light_volumetric_fog_energy = 0.0
	camera.add_child(lamp)
	lamp.basis = Basis.looking_at(Vector3(-0.02, -0.12, -0.30) - lamp.position)


func _set_environment() -> void:
	var world := get_viewport().find_world_3d() if is_inside_tree() else null
	if world == null or world.environment == null:
		return
	var env := world.environment.duplicate() as Environment
	env.ambient_light_color = LOOK["ambient_color"]
	env.ambient_light_energy = LOOK["ambient"]
	env.tonemap_exposure = LOOK["exposure"]
	env.adjustment_contrast = LOOK["contrast"]
	env.adjustment_saturation = LOOK["saturation"]
	env.volumetric_fog_density = LOOK["fog"]
	camera.environment = env


func _omni(at: Vector3, color: Color, energy: float, reach: float, attenuation: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = attenuation
	add_child(l)
	return l


func _box(id: String, at: Vector3, box_size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = id
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	add_child(mi)


func _model(file: String, at: Vector3, turn: Vector3 = Vector3.ZERO, grow: Vector3 = Vector3.ONE) -> Node3D:
	var n := (load(DIR + file) as PackedScene).instantiate() as Node3D
	n.position = at
	n.rotation_degrees = turn
	n.scale = grow
	add_child(n)
	return n
