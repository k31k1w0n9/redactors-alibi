class_name MarshOffice3D
extends Node3D

## The rich office of Corinne Marsh, after Keiki's pictures 9 and 10 of 26 December 2026: dark shelves, wooden blinds, a deep red sofa,
## a tea set, a leather chair, a wide wooden desk. The middle of the desk stands where the grey desk of the other questioning room stands,
## so she sits in the same place, in the same face light, in front of the same camera.
## When she makes a mistake or you do, the glass of her framed honour on the wall breaks. That is this room's crack.

const PROPS: String = "res://assets/environment/props/prop_%s.glb"
const CRACK_SHADER: String = "res://fx/cracked_glass_3d.gdshader"

# The inside of the walls. Marsh looks towards +z, the visitor's side
const BACK: float = -3.40
const FRONT: float = 3.00
const LEFT: float = -2.60
const RIGHT: float = 4.00
const TOP: float = 3.05
const SILL: float = 1.00
const WINDOW := Vector2(1.06, 1.72)
const BACK_WINDOWS: Array[float] = [1.00]            # x of the middle
const RIGHT_WINDOWS: Array[float] = [-2.35, -0.35]   # z of the middle

const DESK_AT := Vector3(-0.70, 0.0, 0.773)
const HONOUR_AT := Vector3(2.29, 1.74, BACK)

## Where the visitor's eyes are. The same line to her face as in the plain room, a little closer to her
const CAMERA_AT := Vector3(-0.93, 1.40, 1.75)
const CAMERA_TURN := Vector3(-4.0, -36.45, 0.0)
const CAMERA_FOV: float = 33.8

## Every light of this room in one table
const LOOK: Dictionary = {
	"wall": Color(0.90, 0.80, 0.74), "ceiling": Color(0.66, 0.62, 0.60), "floor": Color(1.0, 1.0, 1.0),
	"outside": 1.15,
	"window_color": Color(0.72, 0.83, 0.94), "window_energy": 2.3, "window_shine": 0.055, "sofa_window_energy": 2.8, "sofa_window_shine": 0.22, "window_range": 7.5, "window_angle": 58.0, "window_size": 0.25,
	"back_window_energy": 1.0, "haze": 0.15,
	"room_color": Color(0.66, 0.77, 0.88), "room_energy": 2.3, "room_range": 7.0,
	"gi_energy": 0.45, "ambient": 2.1,
}

var _honour_glass: ShaderMaterial


func build() -> void:
	_build_walls()
	_build_furniture()
	_build_lights()


## 0 = whole glass, 1 = broken all the way to the frame
func set_crack(amount: float) -> void:
	if _honour_glass != null:
		_honour_glass.set_shader_parameter("crack_amount", clampf(amount, 0.0, 1.0))


func _build_walls() -> void:
	var paint: StandardMaterial3D = _painted("res://assets/environment/textures/plaster_office304/", LOOK["wall"], 0.52, 0.14)
	var ceiling: StandardMaterial3D = _painted("res://assets/environment/textures/plaster_office304/", LOOK["ceiling"], 0.52, 0.10)
	var wood: StandardMaterial3D = _painted("res://assets/environment/textures/marsh_parquet/", LOOK["floor"], 0.70, 0.5)
	var wide: float = RIGHT - LEFT
	var deep: float = FRONT - BACK
	var middle := Vector3((LEFT + RIGHT) * 0.5, TOP * 0.5, (FRONT + BACK) * 0.5)
	_box("Floor", Vector3(middle.x, -0.05, middle.z), Vector3(wide + 0.4, 0.10, deep + 0.4), wood)
	_box("Ceiling", Vector3(middle.x, TOP + 0.05, middle.z), Vector3(wide + 0.4, 0.10, deep + 0.4), ceiling)
	_box("FrontWall", Vector3(middle.x, middle.y, FRONT + 0.10), Vector3(wide + 0.4, TOP, 0.20), paint)
	_box("LeftWall", Vector3(LEFT - 0.10, middle.y, middle.z), Vector3(0.20, TOP, deep), paint)
	for part: Array in _around_windows(LEFT - 0.2, RIGHT + 0.2, BACK_WINDOWS):
		_box("BackWall", Vector3(part[0], part[1], BACK - 0.10), Vector3(part[2], part[3], 0.20), paint)
	for part: Array in _around_windows(BACK, FRONT, RIGHT_WINDOWS):
		_box("RightWall", Vector3(RIGHT + 0.10, part[1], part[0]), Vector3(0.20, part[3], part[2]), paint)

	# Wooden panels all along the two walls you see, and the moulding under the ceiling
	var count: int = 8
	for k: int in range(count):
		var back: Node3D = _put("wall_panel", Vector3(LEFT + wide / count * k, 0.0, BACK))
		back.scale.x = wide / count / 0.80
		var right: Node3D = _put("wall_panel", Vector3(RIGHT, 0.0, BACK + deep / count * k), -90.0)
		right.scale.x = deep / count / 0.80
	_put("ceiling_moulding", Vector3(LEFT, TOP, BACK)).scale.x = wide
	_put("ceiling_moulding", Vector3(RIGHT, TOP, BACK), -90.0).scale.x = deep
	for x: float in BACK_WINDOWS:
		_window(Vector3(x, SILL, BACK), 0.0)
	for z: float in RIGHT_WINDOWS:
		_window(Vector3(RIGHT, SILL, z), -90.0)


## The pieces of a wall with holes for the windows: middle along the wall, middle height, length, height
func _around_windows(from: float, to: float, windows: Array[float]) -> Array[Array]:
	var parts: Array[Array] = []
	var at: float = from
	for w: float in windows:
		var edge: float = w - WINDOW.x * 0.5
		parts.append([(at + edge) * 0.5, TOP * 0.5, edge - at, TOP])
		parts.append([w, SILL * 0.5, WINDOW.x, SILL])
		var over: float = TOP - SILL - WINDOW.y
		parts.append([w, TOP - over * 0.5, WINDOW.x, over])
		at = w + WINDOW.x * 0.5
	parts.append([(at + to) * 0.5, TOP * 0.5, to - at, TOP])
	return parts


func _window(at: Vector3, yaw: float) -> void:
	var w: Node3D = _put("window_blinds", at, yaw)
	for n: Node in w.find_children("WindowOutside*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.emission_energy_multiplier = LOOK["outside"]
		mi.set_surface_override_material(0, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_furniture() -> void:
	_put("woven_rug", Vector3(1.05, 0.0, -1.35))
	_put("boss_desk", DESK_AT)
	_put("boss_desk_set", Vector3(0.15, 0.86, 0.85))
	_put("boss_chair", Vector3(-0.01, 0.0, 0.0), -18.0).scale = Vector3(1.10, 1.06, 1.0)
	_put("tall_bookcase", Vector3(-0.60, 0.0, BACK + 0.01))
	_put("tall_bookcase_b", Vector3(3.28, 0.0, BACK + 0.01))
	_put("table_lamp_off", Vector3(0.27, 0.0, BACK + 0.42))
	_put("club_sofa_red", Vector3(RIGHT - 0.50, 0.0, -1.84), -90.0)
	_put("tea_table", Vector3(2.75, 0.0, -0.42))
	_put("certificate", Vector3(RIGHT, 1.62, -1.35), -90.0)

	# Her framed honour. The glass is a part of its own, because it can break
	var honour: Node3D = _put("framed_honour", HONOUR_AT)
	honour.scale = Vector3(1.18, 1.18, 1.0)
	var glass := MeshInstance3D.new()
	glass.name = "HonourGlass"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.485, 0.565)
	glass.mesh = quad
	glass.position = Vector3(0.0, 0.0, 0.026)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_honour_glass = ShaderMaterial.new()
	_honour_glass.shader = load(CRACK_SHADER) as Shader
	_honour_glass.set_shader_parameter("crack_map", load("res://assets/environment/textures/marsh_frame/crack_map.png") as Texture2D)
	glass.material_override = _honour_glass
	honour.add_child(glass)


func _build_lights() -> void:
	# Cold morning light through the two windows on the right, and a little through the one behind her
	_window_light("SofaWindow", Vector3(RIGHT - 0.12, SILL + 1.05, RIGHT_WINDOWS[0]), Vector3(0.6, 0.55, -1.2), LOOK["sofa_window_energy"], LOOK["sofa_window_shine"], false)
	_window_light("DeskWindow", Vector3(RIGHT - 0.12, SILL + 1.15, RIGHT_WINDOWS[1]), Vector3(-0.1, 0.75, -0.14), LOOK["window_energy"], LOOK["window_shine"], true)
	_window_light("BackWindow", Vector3(BACK_WINDOWS[0], SILL + 1.15, BACK + 0.12), Vector3(0.6, 0.6, 0.0), LOOK["back_window_energy"], 0.05, true)
	# What comes back from the walls behind the visitor
	var room := OmniLight3D.new()
	room.name = "RoomLight"
	room.position = Vector3(0.9, 2.35, 0.9)
	room.light_color = LOOK["room_color"]
	room.light_energy = LOOK["room_energy"]
	room.omni_range = LOOK["room_range"]
	room.omni_attenuation = 0.8
	room.light_specular = 0.0
	add_child(room)


func _window_light(light_name: String, from: Vector3, to: Vector3, energy: float, shine: float, shadows: bool) -> void:
	var l := SpotLight3D.new()
	l.name = light_name
	l.light_color = LOOK["window_color"]
	l.light_energy = energy
	l.spot_range = LOOK["window_range"]
	l.spot_angle = LOOK["window_angle"]
	l.spot_attenuation = 0.9
	l.spot_angle_attenuation = 0.8
	l.light_size = LOOK["window_size"]
	l.light_specular = shine
	l.light_volumetric_fog_energy = LOOK["haze"]
	l.shadow_enabled = shadows
	l.shadow_blur = 1.6
	l.shadow_bias = 0.04
	add_child(l)
	l.transform = Transform3D(Basis.looking_at(to - from), from) # look_at would use the place in the whole world


func _put(prop: String, at: Vector3, yaw: float = 0.0) -> Node3D:
	var scene := load(PROPS % prop) as PackedScene
	if scene == null:
		push_error("MarshOffice3D: failed to load '%s'" % (PROPS % prop))
		return Node3D.new()
	var n := scene.instantiate() as Node3D
	n.position = at
	n.rotation_degrees.y = yaw
	add_child(n)
	return n


func _painted(dir: String, tint: Color, uv_scale: float, normal_strength: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(dir + "albedo.png") as Texture2D
	m.roughness_texture = load(dir + "orm.png") as Texture2D
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.normal_enabled = true
	m.normal_texture = load(dir + "normal.png") as Texture2D
	m.normal_scale = normal_strength
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv_scale
	return m


func _box(part_name: String, at: Vector3, size: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.position = at
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	add_child(mi)
