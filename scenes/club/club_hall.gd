class_name ClubHall
extends Node3D

## The fencing hall of the Civic Club, with real sizes: 17.4 x 5.8 m, 4.6 m high. The plan with every place is look/club-plan.md.
## x goes along the strip and 0 is its centre line. -z is the wall with the windows, +z is the wall with the bench.
## Now it is PLAIN: grey walls and boxes, only to try the bout in the right place. The look comes later, the sizes stay.

const HALF_LONG: float = 8.7
const WINDOW_WALL: float = -2.45
const BENCH_WALL: float = 3.35
const HIGH: float = 4.6
const FLOOR: float = -0.03 # the strip lies on the floor, and its top is 0
const WOOD_TOP: float = 1.3
const DOOR: Vector2 = Vector2(3.5, 4.5) # the door to the lockers, in the bench wall
const DOOR_HIGH: float = 2.25
const STRIP_WIDE: float = 1.5

const WINDOWS: Array[float] = [-7.25, -4.35, -1.45, 1.45, 4.35, 7.25]
const WINDOW_WIDE: float = 1.25
const WINDOW_FROM: float = 1.15
const ARCH_FROM: float = 3.0

const BENCH := Rect2(-1.10, 2.85, 2.15, 0.40) # x, z, long, deep
const TABLE := Rect2(1.30, 2.00, 0.70, 0.50)
const REFEREE_PLACE := Vector3(-0.15, FLOOR, 2.27)
const COME_IN := Vector3(4.0, FLOOR, 2.75) # just inside the door

const WALL := Color(0.43, 0.45, 0.48)
const WOOD := Color(0.25, 0.26, 0.28)


func _ready() -> void:
	_build_walls()
	_build_windows()
	_build_strip()
	_build_things()
	_build_light()


func _build_walls() -> void:
	var long: float = HALF_LONG * 2.0
	var deep: float = BENCH_WALL - WINDOW_WALL
	var mid_z: float = (BENCH_WALL + WINDOW_WALL) * 0.5
	_solid(Vector3(long, 0.2, deep), Vector3(0, FLOOR - 0.1, mid_z), Color(0.235, 0.245, 0.26), 0.62)
	_box(Vector3(long, 0.2, deep), Vector3(0, HIGH + 0.1, mid_z), Color(0.27, 0.28, 0.295), 0.95)
	_wall(Vector3(long, HIGH, 0.2), Vector3(0, HIGH * 0.5, WINDOW_WALL - 0.1), Vector3(0, 0, 1))
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(0.2, HIGH, deep), Vector3(side * (HALF_LONG + 0.1), HIGH * 0.5, mid_z), Vector3(-side, 0, 0))
	# the bench wall has a door
	var left: float = DOOR.x + HALF_LONG
	var right: float = HALF_LONG - DOOR.y
	_wall(Vector3(left, HIGH, 0.2), Vector3(-HALF_LONG + left * 0.5, HIGH * 0.5, BENCH_WALL + 0.1), Vector3(0, 0, -1))
	_wall(Vector3(right, HIGH, 0.2), Vector3(HALF_LONG - right * 0.5, HIGH * 0.5, BENCH_WALL + 0.1), Vector3(0, 0, -1))
	_box(Vector3(DOOR.y - DOOR.x, HIGH - DOOR_HIGH, 0.2), Vector3((DOOR.x + DOOR.y) * 0.5, (HIGH + DOOR_HIGH) * 0.5, BENCH_WALL + 0.1), WALL, 0.95)
	_solid(Vector3(DOOR.y - DOOR.x, DOOR_HIGH, 0.06), Vector3((DOOR.x + DOOR.y) * 0.5, DOOR_HIGH * 0.5, BENCH_WALL + 0.06), Color(0.16, 0.17, 0.19), 0.7)


## A wall with the darker lower part. out = the way into the room.
func _wall(size: Vector3, at: Vector3, out: Vector3) -> void:
	_solid(size, at, WALL, 0.95)
	var low := Vector3(size.x, WOOD_TOP - FLOOR, size.z)
	_box(low, Vector3(at.x, (WOOD_TOP + FLOOR) * 0.5, at.z) + out * 0.02, WOOD, 0.8)


func _build_windows() -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.36, 0.47, 0.60)
	for x: float in WINDOWS:
		var m := MeshInstance3D.new()
		m.mesh = arch(WINDOW_WIDE, WINDOW_FROM, ARCH_FROM)
		m.material_override = glow
		m.position = Vector3(x, 0.0, WINDOW_WALL + 0.012)
		add_child(m)


## The shape of one window: a rectangle with a half circle on top. It looks to +z.
static func arch(wide: float, from: float, arch_from: float, steps: int = 24) -> ArrayMesh:
	var r: float = wide * 0.5
	var edge: PackedVector3Array = [Vector3(-r, from, 0), Vector3(r, from, 0)]
	for i: int in range(steps + 1):
		var a: float = PI * float(i) / float(steps)
		edge.append(Vector3(cos(a) * r, arch_from + sin(a) * r, 0))
	var middle := Vector3(0, (from + arch_from) * 0.5, 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for i: int in range(edge.size()):
		for p: Vector3 in [middle, edge[(i + 1) % edge.size()], edge[i]]: # clockwise = the front side
			st.add_vertex(p)
	return st.commit()


func _build_strip() -> void:
	_box(Vector3(17.0, 0.03, STRIP_WIDE), Vector3(0, -0.015, 0), Color(0.40, 0.415, 0.435), 0.42)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(2.0, 0.031, STRIP_WIDE), Vector3(side * 6.0, -0.015, 0), Color(0.47, 0.485, 0.505), 0.5) # the last 2 metres
		_line(side * 7.0, 0.05)
		_line(side * 2.0, 0.04)
		_box(Vector3(17.0, 0.033, 0.025), Vector3(0, -0.0145, side * (STRIP_WIDE * 0.5 - 0.012)), Color(0.78, 0.79, 0.80), 0.6)
	for i: int in range(5): # the centre line is broken
		_box(Vector3(0.04, 0.033, 0.17), Vector3(0, -0.0145, -0.60 + 0.30 * float(i)), Color(0.88, 0.88, 0.88), 0.6)


func _line(x: float, wide: float) -> void:
	_box(Vector3(wide, 0.033, STRIP_WIDE), Vector3(x, -0.0145, 0), Color(0.88, 0.88, 0.88), 0.6)


## The bench with the book, and the table with the club's old computer: only boxes now.
func _build_things() -> void:
	var b: Vector2 = BENCH.get_center()
	_solid(Vector3(BENCH.size.x, 0.05, BENCH.size.y), Vector3(b.x, FLOOR + 0.445, b.y), Color(0.42, 0.36, 0.31), 0.7)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.09, 0.42, BENCH.size.y * 0.8), Vector3(b.x + side * (BENCH.size.x * 0.5 - 0.15), FLOOR + 0.21, b.y), Color(0.42, 0.36, 0.31), 0.7)
	_box(Vector3(0.34, 0.03, 0.26), Vector3(-0.11, FLOOR + 0.485, b.y), Color(0.85, 0.85, 0.80), 0.9)
	var t: Vector2 = TABLE.get_center()
	_solid(Vector3(TABLE.size.x, 0.04, TABLE.size.y), Vector3(t.x, FLOOR + 0.72, t.y), Color(0.45, 0.48, 0.51), 0.5)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(Vector3(0.04, 0.70, 0.04), Vector3(t.x + x * (TABLE.size.x * 0.5 - 0.03), FLOOR + 0.35, t.y + z * (TABLE.size.y * 0.5 - 0.03)), Color(0.33, 0.36, 0.39), 0.5)
	_box(Vector3(0.36, 0.34, 0.30), Vector3(t.x, FLOOR + 0.92, t.y), Color(0.24, 0.25, 0.27), 0.6)


func _build_light() -> void:
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		var light := SpotLight3D.new()
		light.position = Vector3(x, HIGH - 0.15, 0.6)
		light.rotation_degrees = Vector3(-90, 0, 0)
		light.spot_angle = 66.0
		light.spot_attenuation = 0.7
		light.spot_range = 9.0
		light.light_energy = 2.6
		light.light_size = 0.35
		light.light_color = Color(0.90, 0.95, 1.0)
		light.shadow_enabled = true
		light.shadow_blur = 1.6
		light.shadow_bias = 0.03
		add_child(light)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.14, 0.17)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.82, 0.90)
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 1.8
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


# --- small helpers --------------------------------------------------------------------------------------------

func _box(size: Vector3, at: Vector3, colour: Color, rough: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	var skin := StandardMaterial3D.new()
	skin.albedo_color = colour
	skin.roughness = rough
	b.material = skin
	m.mesh = b
	m.position = at
	add_child(m)
	return m


## A box that nobody can walk through.
func _solid(size: Vector3, at: Vector3, colour: Color, rough: float) -> void:
	_box(size, at, colour, rough)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(size.x, maxf(size.y, 0.0), size.z)
	shape.shape = b
	body.add_child(shape)
	body.position = at
	add_child(body)
