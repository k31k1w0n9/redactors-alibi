class_name MarshOffice3D
extends Node3D

## The office of Corinne Sterling. Keiki, 26 December 2026, about the first version with dark wooden walls: "aren't her room looks quite
## different from victor and hales room won't that be odd?" So it is a room of City Hall now (CityHallSet): the walls, floor, skirting,
## window, hanging lamp and light of Victor's office. Only a few pieces say that she is better paid: the wide wooden desk, the red sofa,
## a taller bookcase of Victor's kind, the tea set, and her framed honour.
## She sits where Reyes sits in the plain grey room, in the same face light, in front of the same camera.
## Her small safe stands under the frame, where you see it past her: shut on Wednesday, open and empty after your report. Nobody speaks about it.
## When she makes a mistake or you do, the glass of her framed honour on the wall breaks. That is this room's crack.

const PROPS: String = "res://assets/environment/props/prop_%s.glb"
const CRACK_SHADER: String = "res://fx/cracked_glass_3d.gdshader"

# The inside of the walls. Sterling looks towards +z, the visitor's side
const BACK: float = -3.40
const FRONT: float = 3.00
const LEFT: float = -2.60
const RIGHT: float = 4.00
const TOP: float = CityHallSet.CEILING
const SILL: float = 0.98
const WINDOW := Vector2(1.06, 1.36)
const WINDOW_X: float = 1.32                         # the only window, in the wall behind her
const DOOR_X: float = 2.90                           # behind the visitor, on the side of the sofa

## Where the pieces stand. Keiki, 26 December 2026: "The sofa shouldnt be sticking close to the book shelves seems odd, and the coffee
## table should be in front of sofa not next to". So each piece belongs to one job, like in real offices (look/furniture-placing.md of
## the project files): the books stand behind her chair, the sofa has the right wall for itself with the low table in front of it, and
## there is free floor between them and around the desk. tests/plan_view.gd has the sizes.
const DESK_AT := Vector3(-0.25, 0.0, 0.598)
const CHAIR_AT := Vector3(-0.01, 0.0, 0.0)
const VISITOR_AT := Vector3(-0.93, 0.0, 1.98)
const BOOKS_AT := Vector3(0.05, 0.0, BACK + 0.01)
const SOFA_AT := Vector3(RIGHT - 0.50, 0.0, -1.39)
const TABLE_AT := Vector3(SOFA_AT.x - 0.435 - 0.40 - 0.27, 0.0, SOFA_AT.z)
const HONOUR_AT := Vector3(2.60, 1.70, BACK)
const SAFE_AT := Vector3(HONOUR_AT.x, 0.0, BACK + 0.25)     # under the frame. Beside the books Sterling's own shoulder hides it
const SAFE_OPEN: float = 104.0                       # degrees, its hinge is on the right
const LAMP_AT := Vector3(1.36, 1.90, -1.15)          # the bulb, over the middle of the room

## Where the visitor's eyes are. The same line to her face as in the plain room, a little closer to her
const CAMERA_AT := Vector3(-0.93, 1.40, 1.75)
const CAMERA_TURN := Vector3(-4.0, -36.45, 0.0)
const CAMERA_FOV: float = 33.8

## Every light of this room in one table. The lamp is the one of Office 304
const LOOK: Dictionary = {
	"lamp": 0.74,
	"outside": 0.32, "window_color": Color(0.725, 0.816, 0.871), "window_energy": 0.22,
	"room_color": Color(0.725, 0.812, 0.871), "room_energy": 0.22, "room_range": 6.0,
	"gi_energy": 0.22, "ambient": 0.8,
	"outside_evening": 0.03, "window_evening": 0.05,  # Wednesday evening after the club: it is dark behind the blinds
}

var _honour_glass: ShaderMaterial
var _outside: Array[StandardMaterial3D] = []
var _window_light: OmniLight3D
var _is_evening: bool = false
var _safe_door: Node3D


func build() -> void:
	_build_walls()
	_build_furniture()
	_build_lights()


## 0 = whole glass, 1 = broken all the way to the frame
func set_crack(amount: float) -> void:
	if _honour_glass != null:
		_honour_glass.set_shader_parameter("crack_amount", clampf(amount, 0.0, 1.0))


## You question her on Wednesday evening, and she calls you on Thursday morning.
func set_evening(evening: bool) -> void:
	_is_evening = evening
	for m: StandardMaterial3D in _outside:
		m.emission_energy_multiplier = LOOK["outside_evening" if evening else "outside"]
	_window_light.light_energy = LOOK["window_evening" if evening else "window_energy"]


func is_evening() -> bool:
	return _is_evening


## Wednesday: shut. After your report: open, and nothing is in it
func open_safe(is_open: bool) -> void:
	_safe_door.rotation_degrees.y = SAFE_OPEN if is_open else 0.0


func _build_walls() -> void:
	var paint: StandardMaterial3D = CityHallSet.wall()
	var trim: StandardMaterial3D = CityHallSet.skirting()
	var wide: float = RIGHT - LEFT
	var deep: float = FRONT - BACK
	var middle := Vector3((LEFT + RIGHT) * 0.5, TOP * 0.5, (FRONT + BACK) * 0.5)
	_box("Floor", Vector3(middle.x, -0.05, middle.z), Vector3(wide + 0.4, 0.10, deep + 0.4), CityHallSet.floor_tiles())
	_box("Ceiling", Vector3(middle.x, TOP + 0.05, middle.z), Vector3(wide + 0.4, 0.10, deep + 0.4), paint)
	_box("FrontWall", Vector3(middle.x, middle.y, FRONT + 0.10), Vector3(wide + 0.4, TOP, 0.20), paint)
	_box("LeftWall", Vector3(LEFT - 0.10, middle.y, middle.z), Vector3(0.20, TOP, deep), paint)
	_box("RightWall", Vector3(RIGHT + 0.10, middle.y, middle.z), Vector3(0.20, TOP, deep), paint)
	# the wall behind her, around the window
	var from: float = LEFT - 0.2
	var to: float = RIGHT + 0.2
	var a: float = WINDOW_X - WINDOW.x * 0.5
	var b: float = WINDOW_X + WINDOW.x * 0.5
	var over: float = SILL + WINDOW.y
	for part: Rect2 in [Rect2(from, 0.0, a - from, TOP), Rect2(b, 0.0, to - b, TOP), Rect2(a, 0.0, WINDOW.x, SILL), Rect2(a, over, WINDOW.x, TOP - over)]:
		_box("BackWall", Vector3(part.get_center().x, part.get_center().y, BACK - 0.10), Vector3(part.size.x, part.size.y, 0.20), paint)
	var s: Vector2 = CityHallSet.SKIRTING
	_box("SkirtingBack", Vector3(middle.x, s.x * 0.5, BACK + s.y * 0.5), Vector3(wide, s.x, s.y), trim)
	_box("SkirtingRight", Vector3(RIGHT - s.y * 0.5, s.x * 0.5, middle.z), Vector3(s.y, s.x, deep), trim)
	_window(Vector3(WINDOW_X, SILL, BACK), 0.0)


func _window(at: Vector3, yaw: float) -> void:
	var w: Node3D = _put(CityHallSet.WINDOW, at, yaw)
	for n: Node in w.find_children("WindowOutside*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var m := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.emission_energy_multiplier = LOOK["outside"]
		_outside.append(m)
		mi.set_surface_override_material(0, m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_furniture() -> void:
	_put("boss_desk", DESK_AT)
	_put("arm_chair_leather", CHAIR_AT, -18.0).scale = Vector3(1.10, 1.10, 1.10)
	_put("round_back_chair", VISITOR_AT, 180.0)          # the visitor's chair of Victor's room. You sit on it, so you never see it
	var books: Node3D = _put("bookcase_glass_tall", BOOKS_AT)
	(books.find_child("BookcaseGlass", true, false) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_put("club_sofa_red", SOFA_AT, -90.0)
	_put("tea_table", TABLE_AT, -90.0)
	_safe_door = _put("small_safe", SAFE_AT).find_child("SafeDoor", true, false) as Node3D
	CityHallSet.shut_door(self, Vector3(DOOR_X, 0.0, FRONT), 180.0, 0.0, Color.BLACK)
	CityHallSet.wall_plate(self, Vector3(1.98, 0.0, BACK), 0.0)
	CityHallSet.wall_plate(self, Vector3(LEFT, 0.0, -1.20), 90.0)
	CityHallSet.wall_plate(self, Vector3(LEFT, 0.0, -1.42), 90.0, true)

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
	CityHallSet.hang_lamp(self, LAMP_AT, float(LOOK["lamp"]))
	# A little cold morning through the blinds
	var morning := OmniLight3D.new()
	morning.name = "WindowLight"
	morning.position = Vector3(WINDOW_X, SILL + 0.70, BACK + 0.45)
	morning.light_color = LOOK["window_color"]
	morning.light_energy = LOOK["window_energy"]
	morning.omni_range = 2.6
	morning.light_specular = 0.0
	add_child(morning)
	_window_light = morning
	# What comes back from the desk and from the walls behind the visitor
	var room := OmniLight3D.new()
	room.name = "RoomLight"
	room.position = Vector3(0.3, 1.45, 1.2)
	room.light_color = LOOK["room_color"]
	room.light_energy = LOOK["room_energy"]
	room.omni_range = LOOK["room_range"]
	room.omni_attenuation = 0.8
	room.light_specular = 0.0
	add_child(room)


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


func _box(part_name: String, at: Vector3, size: Vector3, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.position = at
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	add_child(mi)
