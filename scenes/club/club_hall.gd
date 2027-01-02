class_name ClubHall
extends Node3D

## The fencing hall of the Civic Club, with real sizes: 17.4 x 5.8 m, 4.6 m high. The plan with every place is look/club-plan.md.
## x goes along the strip and 0 is its centre line. -z is the wall with the windows, +z is the wall with the bench.
## The look is Keiki's picture 01: blue plaster, dark wood below, tall windows at night, one metal strip. Nearly empty, on purpose.

const HALF_LONG: float = 8.7
const WINDOW_WALL: float = -2.45
const BENCH_WALL: float = 3.35
const HIGH: float = 4.6
const WALL_THICK: float = 0.30
const FLOOR: float = -0.03 # the strip lies on the floor, and its top is 0
const WOOD_TOP: float = 1.3
const DOOR: Vector2 = Vector2(3.5, 4.5) # the door to the lockers, in the bench wall
const DOOR_HIGH: float = 2.25
const STRIP_WIDE: float = 1.5 # the rules allow 1.5 to 2 metres

const WINDOWS: Array[float] = [-7.25, -4.35, -1.45, 1.45, 4.35, 7.25]
const WINDOW_WIDE: float = 1.25
const WINDOW_FROM: float = 1.15
const ARCH_FROM: float = 3.0

const BENCH := Rect2(-1.32, 2.54, 1.72, 0.46) # x, z, long, deep. It stands a little away from the wall, as in picture 01
const BENCH_HIGH: float = 0.499
const TABLE := Rect2(0.26, 2.00, 0.58, 0.44) # with the light box (club_box.gd)
const REFEREE_PLACE := Vector3(-0.30, FLOOR, 2.36)
const COME_IN := Vector3(4.0, FLOOR, 2.75) # just inside the door

const OPEN := Vector3(0.30, 0.23, 0.052) # a window: how deep the hole is, where the frame stands, how wide its wood is
const PIER := Vector2(0.76, 0.09) # the flat pillars between the windows: how wide, how far they stand out
const SILL_WOOD: float = 0.045
const FLOOR_LAYER: int = 64 # the floor and the strip
const WALL_LAYER: int = 32 # the walls and their wood: one weak light shines only on them, and the light of the windows is drawn on them softly (club_wall_light.gdshader)
const BEAM_LAYER: int = 128 # the light in the air: the mirror of the room must not see it
const WAY := Vector3(1.0, -0.82, 1.0) # where the light of the moon goes. The same numbers are in club_patch.gdshaderinc, and everything takes them from there

## All light of this room in one table.
const LOOK: Dictionary = {
	"outside": Color(0.80, 0.89, 1.0), "outside_energy": 3.4,
	"top": Color(0.92, 0.95, 1.0), "top_energy": 1.40,
	"air": Color(0.65, 0.82, 0.95), "air_energy": 0.52,
	"back": Color(1.0, 0.90, 0.80), "back_energy": 0.62,
	"beam": 0.54, "patch": 1.9, "strip_patch": 1.6, "back_light": 1.5,
}

var own_world: bool = true # false: the game's own camera takes "air", because the game has its own world light
var air: Environment
var machine: ClubBox

var _shade := ClubShade.new()
var _wood_up: StandardMaterial3D
var _wood_flat: StandardMaterial3D
var _plaster: StandardMaterial3D
var _white: StandardMaterial3D


func _ready() -> void:
	_plaster = ClubParts.plaster()
	_white = ClubParts.pale_plaster()
	_wood_up = ClubParts.wood(true)
	_wood_flat = ClubParts.wood(false)
	for paint: Array in [[&"_plaster", 2.1, 0.0, 0.60], [&"_wood_up", 3.0, 1.0, 1.10], [&"_wood_flat", 3.0, 1.0, 1.10]]: # the light of the windows on the walls: see club_wall_light.gdshader
		var own: StandardMaterial3D = (get(paint[0]) as StandardMaterial3D).duplicate()
		var glow := ShaderMaterial.new()
		glow.shader = load("res://scenes/club/club_wall_light.gdshader")
		glow.set_shader_parameter("patch_strong", paint[1])
		glow.set_shader_parameter("carved", paint[2])
		glow.set_shader_parameter("window_wall", paint[3]) # the wall with the windows is the darkest one, so the beams stand out in front of it
		glow.set_shader_parameter("back_light", LOOK.back_light)
		glow.render_priority = -20 # under everything that you can see through
		own.next_pass = glow
		set(paint[0], own)
	(load("res://scenes/fencing/fencer_clothes.gd") as GDScript).call(&"stand_in", global_position)
	_shade.name = "Shade"
	_build_walls()
	_build_wood()
	_build_windows()
	_build_door()
	_build_floor()
	_build_things()
	_build_light()
	add_child(_shade)


# --- walls ----------------------------------------------------------------------------------------------------

func _build_walls() -> void:
	var walls := ClubShapes.new()
	var outer := ClubShapes.new() # the outside of this wall, so that light only comes in through the windows
	var l: float = HALF_LONG
	var up := Vector3.UP
	# the wall with the windows: one piece for each window, with a hole
	var r: float = WINDOW_WIDE * 0.5
	var holes := ClubShapes.new()
	for i: int in range(WINDOWS.size()):
		var x: float = WINDOWS[i]
		var from: float = -l if i == 0 else (WINDOWS[i - 1] + x) * 0.5
		var to: float = l if i == WINDOWS.size() - 1 else (WINDOWS[i + 1] + x) * 0.5
		var at := func(px: float, py: float, deep: float = 0.0) -> Vector3: return Vector3(px, py, WINDOW_WALL - deep)
		for sheet: Array in [[walls, 0.0, Vector3.BACK], [outer, OPEN.x, Vector3.FORWARD]]:
			var d: float = sheet[1]
			sheet[0].quad(at.call(from, FLOOR, d), at.call(x - r, FLOOR, d), at.call(x - r, HIGH, d), at.call(from, HIGH, d), sheet[2])
			sheet[0].quad(at.call(x + r, FLOOR, d), at.call(to, FLOOR, d), at.call(to, HIGH, d), at.call(x + r, HIGH, d), sheet[2])
			sheet[0].quad(at.call(x - r, FLOOR, d), at.call(x + r, FLOOR, d), at.call(x + r, WINDOW_FROM, d), at.call(x - r, WINDOW_FROM, d), sheet[2])
		var edge: PackedVector2Array = ClubShapes.arch_edge(WINDOW_WIDE, WINDOW_FROM, ARCH_FROM)
		for k: int in range(edge.size() - 1):
			var a: Vector2 = edge[k]
			var b: Vector2 = edge[k + 1]
			if a.y >= ARCH_FROM and b.y >= ARCH_FROM:
				walls.quad(at.call(x + a.x, a.y), at.call(x + b.x, b.y), at.call(x + b.x, HIGH), at.call(x + a.x, HIGH), Vector3.BACK)
				outer.quad(at.call(x + a.x, a.y, OPEN.x), at.call(x + b.x, b.y, OPEN.x), at.call(x + b.x, HIGH, OPEN.x), at.call(x + a.x, HIGH, OPEN.x), Vector3.FORWARD)
			var na := Vector3(-a.x, ARCH_FROM - maxf(a.y, ARCH_FROM), 0.0)
			var nb := Vector3(-b.x, ARCH_FROM - maxf(b.y, ARCH_FROM), 0.0)
			holes.round_quad(at.call(x + a.x, a.y), at.call(x + b.x, b.y), at.call(x + b.x, b.y, OPEN.x), at.call(x + a.x, a.y, OPEN.x), na.normalized(), nb.normalized())
	holes.add_to(self, "WindowHoles", _white)
	outer.add_to(self, "OuterWall", _plaster)
	for side: float in [-1.0, 1.0]:
		var more: float = 0.05 # the walls go a little past each other, so that no light comes through a corner
		walls.quad(Vector3(side * l, FLOOR - more, WINDOW_WALL - more), Vector3(side * l, FLOOR - more, BENCH_WALL + more), Vector3(side * l, HIGH + more, BENCH_WALL + more), Vector3(side * l, HIGH + more, WINDOW_WALL - more), Vector3(-side, 0, 0))
	var z: float = BENCH_WALL
	walls.quad(Vector3(-l - 0.05, FLOOR - 0.05, z), Vector3(DOOR.x, FLOOR - 0.05, z), Vector3(DOOR.x, HIGH + 0.05, z), Vector3(-l - 0.05, HIGH + 0.05, z), Vector3.FORWARD)
	walls.quad(Vector3(DOOR.y, FLOOR - 0.05, z), Vector3(l + 0.05, FLOOR - 0.05, z), Vector3(l + 0.05, HIGH + 0.05, z), Vector3(DOOR.y, HIGH + 0.05, z), Vector3.FORWARD)
	walls.quad(Vector3(DOOR.x, FLOOR + DOOR_HIGH, z), Vector3(DOOR.y, FLOOR + DOOR_HIGH, z), Vector3(DOOR.y, HIGH, z), Vector3(DOOR.x, HIGH, z), Vector3.FORWARD)
	# flat pillars, only above the wood. Below, the wood goes around them
	for path: PackedVector2Array in _pier_paths():
		walls.moulding(path, [Vector2(0.0, WOOD_TOP), Vector2(0.0, HIGH)])
	walls.quad(Vector3(-l, HIGH, WINDOW_WALL), Vector3(l, HIGH, WINDOW_WALL), Vector3(l, HIGH, BENCH_WALL), Vector3(-l, HIGH, BENCH_WALL), -up)
	walls.add_to(self, "Walls", _plaster).layers = WALL_LAYER
	# under the ceiling
	var top := ClubShapes.new()
	top.moulding(_around(), [Vector2(0.0, HIGH - 0.46), Vector2(0.018, HIGH - 0.46), Vector2(0.022, HIGH - 0.43), Vector2(0.022, HIGH - 0.30), Vector2(0.05, HIGH - 0.275), Vector2(0.06, HIGH - 0.24), Vector2(0.10, HIGH - 0.21), Vector2(0.155, HIGH - 0.13), Vector2(0.19, HIGH - 0.105), Vector2(0.19, HIGH - 0.06), Vector2(0.225, HIGH - 0.045), Vector2(0.225, HIGH + 0.02)], true)
	top.add_to(self, "Cornice", _white).layers = FLOOR_LAYER # the light of the windows never gets up here
	_block(Vector3(l * 2.0 + 1.0, 0.3, BENCH_WALL - WINDOW_WALL + 1.0), Vector3(0, HIGH + 0.095, (BENCH_WALL + WINDOW_WALL) * 0.5))
	for side: float in [-1.0, 1.0]: # thick ends, or the light from outside comes through the corners
		_block(Vector3(0.4, HIGH + 0.6, 7.0), Vector3(side * (l + 0.21), HIGH * 0.5, 0.45))
	for wall: Array in [[Vector3(l * 2.0, HIGH, 0.3), Vector3(0, HIGH * 0.5, WINDOW_WALL - 0.15 + 0.03)], [Vector3(0.3, HIGH, 5.8), Vector3(-l - 0.12, HIGH * 0.5, 0.45)], [Vector3(0.3, HIGH, 5.8), Vector3(l + 0.12, HIGH * 0.5, 0.45)], [Vector3(l + DOOR.x, HIGH, 0.3), Vector3((DOOR.x - l) * 0.5, HIGH * 0.5, BENCH_WALL + 0.12)], [Vector3(l - DOOR.y, HIGH, 0.3), Vector3((DOOR.y + l) * 0.5, HIGH * 0.5, BENCH_WALL + 0.12)]]:
		ClubParts.stop(self, wall[0], wall[1])


## The way around the room with the flat pillars at the windows. The room is on the side (-dz, dx).
func _around() -> PackedVector2Array:
	var p: PackedVector2Array = [Vector2(-HALF_LONG, WINDOW_WALL)]
	for i: int in range(WINDOWS.size() - 1):
		p.append_array(_pier(i))
	p.append_array([Vector2(HALF_LONG, WINDOW_WALL), Vector2(HALF_LONG, BENCH_WALL), Vector2(-HALF_LONG, BENCH_WALL)])
	return p


func _pier(i: int) -> PackedVector2Array:
	var x: float = (WINDOWS[i] + WINDOWS[i + 1]) * 0.5
	var h: float = PIER.x * 0.5
	return [Vector2(x - h, WINDOW_WALL), Vector2(x - h, WINDOW_WALL + PIER.y), Vector2(x + h, WINDOW_WALL + PIER.y), Vector2(x + h, WINDOW_WALL)]


func _pier_paths() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for i: int in range(WINDOWS.size() - 1):
		out.append(_pier(i))
	return out


# --- the dark wood --------------------------------------------------------------------------------------------

func _build_wood() -> void:
	var flat := ClubShapes.new()
	var up := ClubShapes.new()
	var low: float = FLOOR + 0.17
	var high: float = WOOD_TOP - 0.035
	var r: float = WINDOW_WIDE * 0.5
	var foot: PackedVector2Array = [Vector2(0.0, FLOOR), Vector2(0.058, FLOOR), Vector2(0.058, FLOOR + 0.125), Vector2(0.050, FLOOR + 0.140), Vector2(0.044, FLOOR + 0.165), Vector2(0.034, FLOOR + 0.172), Vector2(0.0, FLOOR + 0.172)]
	var cap: PackedVector2Array = [Vector2(0.0, high - 0.010), Vector2(0.036, high - 0.010), Vector2(0.046, high + 0.004), Vector2(0.050, high + 0.012), Vector2(0.066, high + 0.016), Vector2(0.066, high + 0.030), Vector2(0.060, high + 0.035), Vector2(0.0, high + 0.035)]
	# all the way around, from one side of the door to the other
	var ring: PackedVector2Array = _around()
	var path: PackedVector2Array = [Vector2(DOOR.x - ClubParts.CASING, BENCH_WALL), ring[-1]]
	path.append_array(ring.slice(0, ring.size() - 1))
	path.append(Vector2(DOOR.y + ClubParts.CASING, BENCH_WALL))
	flat.moulding(path, foot)
	# the wall beside the windows, and the pillars
	var starts: Array[float] = [-HALF_LONG]
	for x: float in WINDOWS:
		starts.append_array([x - r, x + r])
	starts.append(HALF_LONG)
	for i: int in range(0, starts.size(), 2):
		var piece: PackedVector2Array = [Vector2(starts[i], WINDOW_WALL)]
		if i > 0 and i < starts.size() - 2:
			piece.append_array(_pier(i / 2 - 1))
		piece.append(Vector2(starts[i + 1], WINDOW_WALL))
		if i == 0:
			piece = PackedVector2Array([Vector2(DOOR.x - ClubParts.CASING, BENCH_WALL), Vector2(-HALF_LONG, BENCH_WALL), Vector2(-HALF_LONG, WINDOW_WALL), Vector2(starts[1], WINDOW_WALL)])
		elif i == starts.size() - 2:
			piece = PackedVector2Array([Vector2(starts[i], WINDOW_WALL), Vector2(HALF_LONG, WINDOW_WALL), Vector2(HALF_LONG, BENCH_WALL), Vector2(DOOR.y + ClubParts.CASING, BENCH_WALL)])
		flat.moulding(piece, cap)
		for k: int in range(piece.size() - 1):
			var long: float = piece[k].distance_to(piece[k + 1])
			if long < 0.12: # the small sides of a pillar
				var on: Vector2 = (piece[k + 1] - piece[k]).normalized() * 0.034 # up to the front of the pillar's wood
				var to_room: bool = piece[k + 1].y > piece[k].y
				flat.moulding([piece[k] - (Vector2.ZERO if to_room else on), piece[k + 1] + (on if to_room else Vector2.ZERO)], [Vector2(0.0, low), Vector2(0.034, low), Vector2(0.034, high), Vector2(0.0, high)])
				continue
			var a: Vector2 = piece[k]
			var b: Vector2 = piece[k + 1]
			var more := Vector2(ClubShapes.corner(piece[k - 1], a, b) if k > 0 else 0.0, ClubShapes.corner(a, b, piece[k + 2]) if k < piece.size() - 2 else 0.0) * 0.034
			flat.panels(up, a, b, low, high, maxi(1, roundi(long / 0.98)), 0.034, more)
	# under the windows, and the wide sill of pale stone
	var sills := ClubShapes.new()
	for x: float in WINDOWS:
		var under: float = WINDOW_FROM - SILL_WOOD
		flat.panels(up, Vector2(x - r, WINDOW_WALL), Vector2(x + r, WINDOW_WALL), low, under, 1)
		sills.box(Vector3(x, WINDOW_FROM - SILL_WOOD * 0.5, WINDOW_WALL + 0.085 - OPEN.y * 0.5), Vector3(WINDOW_WIDE + 0.10, SILL_WOOD, 0.17 + OPEN.y))
	flat.add_to(self, "WoodFlat", _wood_flat).layers = WALL_LAYER
	sills.add_to(self, "Sills", ClubParts.paint(Color(0.30, 0.37, 0.43), 0.55))
	up.add_to(self, "WoodUp", _wood_up).layers = WALL_LAYER


func _build_windows() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.25, 0.33, 0.41)
	paint.roughness = 0.48
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.10, 0.17, 0.26, 0.24)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.06
	glass.metallic_specular = 0.7
	var frame := ClubShapes.new()
	var panes := ClubShapes.new()
	var z: float = WINDOW_WALL - OPEN.y
	var thick: float = 0.055
	var outer: PackedVector2Array = ClubShapes.arch_edge(WINDOW_WIDE, WINDOW_FROM, ARCH_FROM)
	var inner: PackedVector2Array = ClubShapes.arch_edge(WINDOW_WIDE, WINDOW_FROM, ARCH_FROM, OPEN.z)
	var n: int = outer.size()
	for x: float in WINDOWS:
		for k: int in range(n):
			var m: int = (k + 1) % n
			var p := func(v: Vector2, deep: float) -> Vector3: return Vector3(x + v.x, v.y, z - deep)
			frame.quad(p.call(outer[k], 0.0), p.call(outer[m], 0.0), p.call(inner[m], 0.0), p.call(inner[k], 0.0), Vector3.BACK)
			var middle: Vector2 = Vector2(0, 2.3) - (inner[k] + inner[m]) * 0.5
			frame.quad(p.call(inner[k], 0.0), p.call(inner[m], 0.0), p.call(inner[m], thick), p.call(inner[k], thick), Vector3(middle.x, middle.y, 0))
			panes.tri(p.call(Vector2(0, 2.3), 0.03), p.call(inner[k], 0.03), p.call(inner[m], 0.03), Vector3.BACK)
		var wide: float = WINDOW_WIDE - OPEN.z * 2.0
		var top: float = ARCH_FROM + WINDOW_WIDE * 0.5 - OPEN.z
		frame.box(Vector3(x, (WINDOW_FROM + top) * 0.5, z - 0.024), Vector3(0.052, top - WINDOW_FROM, 0.060)) # the upright bar
		frame.box(Vector3(x, ARCH_FROM - 0.02, z - 0.022), Vector3(wide, 0.070, 0.064))
		for k: int in [1, 2]: # two thin bars in each half
			frame.box(Vector3(x, lerpf(WINDOW_FROM, ARCH_FROM, float(k) / 3.0), z - 0.030), Vector3(wide, 0.026, 0.034))
	frame.add_to(self, "WindowFrames", paint).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # the thin bars throw no lines on the floor: the patches of light stay soft
	panes.add_to(self, "WindowGlass", glass, false)
	_build_outside()
	_build_beams()


## The street at night behind the windows: a soft sky and dark houses. Cold, no warm lamp. The picture is made here, there is no file.
func _build_outside() -> void:
	var size := Vector2i(1024, 384)
	var img: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	var clouds := FastNoiseLite.new()
	clouds.seed = 5
	clouds.frequency = 0.006
	clouds.fractal_octaves = 4
	var random := RandomNumberGenerator.new()
	random.seed = 12
	for y: int in range(size.y):
		var h: float = 1.0 - float(y) / size.y # 0 = street, 1 = high in the sky
		for x: int in range(size.x):
			var c: Color = Color(0.38, 0.54, 0.70).lerp(Color(0.16, 0.27, 0.41), smoothstep(0.25, 1.0, h))
			c = c.lerp(Color(0.44, 0.58, 0.74), 0.45 * smoothstep(0.0, 0.55, clouds.get_noise_2d(x * 0.7, y * 1.9)))
			img.set_pixel(x, y, c)
	var x0: int = 0
	while x0 < size.x:
		var wide: int = random.randi_range(70, 130)
		var tall: int = random.randi_range(120, 215)
		var wall: Color = Color(0.15, 0.225, 0.32).lerp(Color(0.20, 0.285, 0.385), random.randf())
		img.fill_rect(Rect2i(x0, size.y - tall, wide, tall), wall)
		img.fill_rect(Rect2i(x0 - 2, size.y - tall, wide + 4, 4), wall.lightened(0.10))
		for wy: int in range(size.y - tall + 16, size.y - 8, 30):
			for wx: int in range(x0 + 9, x0 + wide - 12, 19):
				var lit: float = random.randf()
				var w: Color = wall.darkened(0.22) if lit < 0.86 else Color(0.30, 0.42, 0.53)
				img.fill_rect(Rect2i(wx, wy, 8, 15), w)
				img.fill_rect(Rect2i(wx - 1, wy + 15, 10, 2), wall.lightened(0.08))
		x0 += wide + (random.randi_range(6, 26) if random.randf() < 0.4 else 0)
	img.resize(size.x / 5, size.y / 5, Image.INTERPOLATE_LANCZOS) # far away and a little out of focus: the room comes first
	img.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = ImageTexture.create_from_image(img)
	var m := MeshInstance3D.new()
	m.name = "Outside"
	var quad := QuadMesh.new()
	quad.size = Vector2(44.0, 16.5)
	m.mesh = quad
	m.material_override = mat
	m.position = Vector3(0, 5.2, WINDOW_WALL - 11.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## The light in the air behind every window: see club_beam.gdshader. It is one flat square in front of the eye.
func _build_beams() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scenes/club/club_beam.gdshader")
	mat.set_shader_parameter("strong", LOOK.beam)
	mat.render_priority = 100 # it lies over the glass and the wires too
	var m := MeshInstance3D.new()
	m.name = "Beams"
	var square := QuadMesh.new()
	square.custom_aabb = AABB(Vector3(-HALF_LONG, FLOOR, WINDOW_WALL), Vector3(HALF_LONG * 2.0, HIGH, BENCH_WALL - WINDOW_WALL))
	m.mesh = square
	m.material_override = mat
	m.layers = BEAM_LAYER
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_shade.beam = mat


## The way to the lockers: only a frame. The door itself stands open on the other side.
func _build_door() -> void:
	ClubParts.door_frame(self, Vector2(DOOR.y, BENCH_WALL), Vector2(DOOR.x, BENCH_WALL), FLOOR, DOOR_HIGH, 0.06)
	(get_node(^"DoorFrameUp") as MeshInstance3D).material_override = _wood_up
	(get_node(^"DoorFrameTop") as MeshInstance3D).material_override = _wood_flat
	var hole := ClubShapes.new() # the thick wall in the hole
	var top: float = FLOOR + DOOR_HIGH
	for x: float in [DOOR.x, DOOR.y]:
		hole.quad(Vector3(x, FLOOR, BENCH_WALL), Vector3(x, FLOOR, BENCH_WALL + WALL_THICK), Vector3(x, top, BENCH_WALL + WALL_THICK), Vector3(x, top, BENCH_WALL), Vector3(signf((DOOR.x + DOOR.y) * 0.5 - x), 0, 0))
	hole.quad(Vector3(DOOR.x, top, BENCH_WALL), Vector3(DOOR.y, top, BENCH_WALL), Vector3(DOOR.y, top, BENCH_WALL + WALL_THICK), Vector3(DOOR.x, top, BENCH_WALL + WALL_THICK), Vector3.DOWN)
	hole.add_to(self, "DoorHole", _wood_up)


# --- floor and strip ------------------------------------------------------------------------------------------

func _build_floor() -> void:
	var size := Vector3(HALF_LONG * 2.0, 0.2, BENCH_WALL - WINDOW_WALL)
	var at := Vector3(0, FLOOR - 0.1, (BENCH_WALL + WINDOW_WALL) * 0.5)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "Floor"
	var b := BoxMesh.new()
	b.size = size
	floor_mesh.mesh = b
	var boards: ShaderMaterial = ClubParts.boards().duplicate()
	boards.set_shader_parameter("patch_from", at)
	boards.set_shader_parameter("patch_strong", LOOK.patch)
	boards.set_shader_parameter("patch_soft", 1.7) # on old wood the ends of the light are softer than on steel
	_lay_things(boards)
	floor_mesh.material_override = boards
	floor_mesh.layers = FLOOR_LAYER
	floor_mesh.position = at
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mesh)
	ClubParts.stop(self, size, at)
	var strip := MeshInstance3D.new()
	strip.name = "Strip"
	var s := BoxMesh.new()
	s.size = Vector3(17.0, 0.03, STRIP_WIDE)
	strip.mesh = s
	var steel := ShaderMaterial.new()
	steel.shader = load("res://scenes/club/club_strip.gdshader")
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.fractal_octaves = 5
	var dirt := NoiseTexture2D.new()
	dirt.width = 512
	dirt.height = 512
	dirt.seamless = true
	dirt.generate_mipmaps = true
	dirt.noise = noise
	steel.set_shader_parameter("dirt", dirt)
	steel.set_shader_parameter("patch_strong", LOOK.strip_patch)
	_lay_things(steel)
	strip.material_override = steel
	strip.layers = FLOOR_LAYER
	strip.position.y = -0.015
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)


## The table and the bench throw their soft shadow on this floor too.
func _lay_things(on: ShaderMaterial) -> void:
	var flat := PackedVector4Array()
	for r: Rect2 in [TABLE, Rect2(TABLE.get_center() - Vector2(0.17, 0.17), Vector2(0.34, 0.34)), BENCH]:
		flat.append(Vector4(r.get_center().x, r.get_center().y, r.size.x * 0.5, r.size.y * 0.5))
	on.set_shader_parameter("plate", flat)
	on.set_shader_parameter("plate_high", Vector3(FLOOR + 0.735, FLOOR + 0.86, FLOOR + BENCH_HIGH))
	_shade.floors.append(on)


# --- the few things in the room -------------------------------------------------------------------------------

func _build_things() -> void:
	_build_bench()
	machine = ClubBox.new()
	machine.name = "Machine"
	add_child(machine)


## A plain wooden bench: three boards on two legs. The book lies on it (the glove comes with the lockers).
func _build_bench() -> void:
	var w := ClubShapes.new()
	var c: Vector2 = BENCH.get_center()
	var deep: float = (BENCH.size.y - 0.032) / 3.0
	for i: int in 3: # thick boards with a dark gap between them. Every board has its own tone
		var own: float = [0.94, 1.0, 0.88][i]
		w.plank(Vector3(c.x + [0.006, -0.004, 0.003][i], FLOOR + BENCH_HIGH - 0.028, BENCH.position.y + deep * (float(i) + 0.5) + 0.016 * float(i)), Vector3(BENCH.size.x, 0.056, deep), 0.005, PackedFloat32Array([0.62 * own, 0.92 * own, 0.42 * own, 0.20]))
	w.plank(Vector3(c.x, FLOOR + BENCH_HIGH - 0.112, c.y), Vector3(BENCH.size.x - 0.30, 0.085, BENCH.size.y - 0.13), 0.002, PackedFloat32Array([0.04, 0.04, 0.20, 0.10])) # what holds the boards: it keeps the gaps dark
	var legs := ClubShapes.new()
	for side: float in [-1.0, 1.0]:
		var x: float = c.x + side * (BENCH.size.x * 0.5 - 0.17)
		legs.plank(Vector3(x, FLOOR + BENCH_HIGH - 0.090, c.y), Vector3(0.070, 0.070, BENCH.size.y - 0.05), 0.003, PackedFloat32Array([0.04, 0.10, 0.18, 0.12]))
		for z: float in [-1.0, 1.0]:
			legs.plank(Vector3(x, FLOOR + (BENCH_HIGH - 0.082) * 0.5, c.y + z * (BENCH.size.y * 0.5 - 0.065)), Vector3(0.070, BENCH_HIGH - 0.082, 0.070), 0.003, PackedFloat32Array([0.10, 0.10, 0.20, 0.30])) # dark under the boards, a little lighter further down
			TouchShadow.under(self, Vector3(x, FLOOR, c.y + z * (BENCH.size.y * 0.5 - 0.065)), Vector2(0.070, 0.070), 0.0, 0.085, Vector3(0.95, 0.85, 0.03))
		legs.plank(Vector3(x, FLOOR + 0.12, c.y), Vector3(0.035, 0.045, BENCH.size.y - 0.12), 0.003, PackedFloat32Array([0.30, 0.36, 0.24, 0.12]))
	TouchShadow.under(self, Vector3(c.x, FLOOR, c.y), Vector2(BENCH.size.x - 0.10, BENCH.size.y - 0.06), 0.0, 0.16, Vector3(0.0, 0.60, 0.06), 0.08) # it is darker under the bench
	var bench: StandardMaterial3D = ClubParts.wood(false, Color(0.98, 1.02, 0.95)).duplicate()
	bench.albedo_color = Color(1.24, 1.29, 1.20) # the shading that is painted into the boards makes it darker again
	bench.vertex_color_use_as_albedo = true
	w.add_to(self, "Bench", bench)
	legs.add_to(self, "BenchLegs", bench)
	ClubParts.stop(self, Vector3(BENCH.size.x, BENCH_HIGH, BENCH.size.y), Vector3(c.x, FLOOR + BENCH_HIGH * 0.5, c.y))
	_build_book(Vector3(-0.60, FLOOR + BENCH_HIGH + 0.002, c.y - 0.03), deg_to_rad(-80.0))


func _build_book(at: Vector3, turn: float) -> void:
	var book := Node3D.new()
	book.name = "Book"
	book.position = at
	book.rotation.y = turn
	add_child(book)
	var cover := ClubShapes.new()
	cover.box(Vector3(0, 0.004, 0), Vector3(0.366, 0.007, 0.256))
	cover.add_to(book, "Cover", ClubParts.paint(Color(0.10, 0.13, 0.17), 0.6))
	var pages := ClubShapes.new()
	var steps: int = 12
	for side: float in [-1.0, 1.0]: # two halves that bend up to the middle
		for i: int in range(steps):
			var u0: float = float(i) / steps
			var u1: float = float(i + 1) / steps
			var h := func(u: float) -> float: return 0.009 + 0.020 * sqrt(sin(PI * clampf(u * 0.92 + 0.02, 0.0, 1.0))) * (1.0 - 0.35 * u)
			var a := Vector3(side * u0 * 0.174, h.call(u0), 0.118)
			var b := Vector3(side * u1 * 0.174, h.call(u1), 0.118)
			var back := Vector3(0, 0, -0.236)
			pages.quad(a, b, b + back, a + back, Vector3.UP)
			for z: float in [0.118, -0.118]:
				pages.quad(Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(b.x, 0.007, z), Vector3(a.x, 0.007, z), Vector3(0, 0, z))
		var end: float = side * 0.174
		pages.quad(Vector3(end, 0.007, 0.118), Vector3(end, 0.007, -0.118), Vector3(end, 0.0165, -0.118), Vector3(end, 0.0165, 0.118), Vector3(side, 0, 0))
	pages.add_to(book, "Pages", ClubParts.paint(Color(0.76, 0.67, 0.56), 0.9))
	_write_book(book)
	TouchShadow.under(book, Vector3(0, -0.0015, 0), Vector2(0.366, 0.256), 0.0, 0.030, Vector3(0.90, 0.85, 0.014))


## On every page a day, a score grid with black boxes from corner to corner, and a few notes under it. From here you can't read them: the page to read is in club_book.gd.
func _write_book(book: Node3D) -> void:
	var pen := Color(0.07, 0.08, 0.13, 1.0)
	var img: Image = Image.create(512, 320, false, Image.FORMAT_RGBA8)
	img.fill(Color(pen, 0.0))
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var words := func(x: int, end: int, y: int, high: float) -> void:
		while x < end: # one word
			var word: int = random.randi_range(10, 34)
			for i: int in range(mini(word, end - x)):
				var h: int = 2 + int(absf(sin(float(x + i) * 0.9)) * high) + (4 if random.randf() < 0.10 else 0)
				img.fill_rect(Rect2i(x + i, y - h, 1, 4), pen)
			x += word + 7
	for page: int in 2:
		var x0: int = 20 + page * 256
		words.call(x0, x0 + 150, 40, 8.0) # the day
		var who: int = [5, 4][page]
		var at: int = x0 + 62
		for row: int in range(who + 2):
			img.fill_rect(Rect2i(x0, 50 + row * 20, 212, 2), pen)
		for column: int in range(who + 6):
			img.fill_rect(Rect2i(at + column * ((212 - 62) / (who + 5)), 50, 2, 20 * (who + 1)), pen)
		img.fill_rect(Rect2i(x0, 50, 2, 20 * (who + 1)), pen)
		for row: int in range(who):
			var y: int = 50 + (row + 1) * 20
			var box: int = (212 - 62) / (who + 5)
			words.call(x0 + 6, x0 + random.randi_range(36, 56), y + 15, 4.0)
			img.fill_rect(Rect2i(at + row * box + 2, y + 2, box - 2, 18), pen)
			for column: int in range(who + 5):
				if column != row:
					words.call(at + column * box + 5, at + column * box + box - 4, y + 15, 7.0)
		for row: int in range(4): # his notes
			words.call(x0, x0 + random.randi_range(90, 170), 50 + 20 * (who + 1) + 32 + row * 24, 6.0)
	img.generate_mipmaps()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 12
	for side: int in [-1, 1]:
		for i: int in range(steps + 1):
			var u: float = float(i) / steps
			var y: float = 0.0098 + 0.020 * sqrt(sin(PI * clampf(u * 0.92 + 0.02, 0.0, 1.0))) * (1.0 - 0.35 * u)
			for z: float in [-1.0, 1.0]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5 + 0.5 * u * side, 0.5 + 0.5 * z))
				st.add_vertex(Vector3(side * u * 0.174, y, z * 0.118))
	for half: int in 2:
		for i: int in range(steps):
			var a: int = half * (steps + 1) * 2 + i * 2
			for k: int in [0, 1, 2, 1, 3, 2]:
				st.add_index(a + k)
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = ImageTexture.create_from_image(img)
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.roughness = 0.9
	var m := MeshInstance3D.new()
	m.name = "Writing"
	m.mesh = st.commit()
	m.material_override = ink
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	book.add_child(m)


# --- light ----------------------------------------------------------------------------------------------------

func _build_light() -> void:
	var outside := DirectionalLight3D.new() # the light of the street and the night sky
	outside.name = "OutsideLight"
	outside.basis = Basis.looking_at(WAY.normalized())
	outside.light_color = LOOK.outside
	outside.light_energy = LOOK.outside_energy
	outside.light_angular_distance = 0.0 # a wide sun makes grain in every soft shadow
	outside.light_specular = 0.25
	outside.shadow_enabled = true
	outside.shadow_bias = 0.06
	outside.shadow_normal_bias = 2.0
	outside.shadow_blur = 3.0
	outside.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	outside.directional_shadow_max_distance = 22.0
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
	outside.light_cull_mask = 0xFFFFF & ~(8 | 2 | FLOOR_LAYER | WALL_LAYER) # not the people: see on_person() in fencer_clothes.gd. And not the floor and the walls: club_patch.gdshaderinc makes the light of the windows there
	outside.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(outside)
	for x: float in [-6.2, -2.1, 2.1, 6.2]: # soft light from above, so that you can read arms and feet
		var light := SpotLight3D.new()
		light.position = Vector3(x, HIGH - 0.12, 0.5)
		light.rotation_degrees = Vector3(-90, 0, 0)
		light.spot_angle = 62.0
		light.spot_angle_attenuation = 1.4
		light.spot_attenuation = 0.7
		light.spot_range = 8.0
		light.light_energy = LOOK.top_energy
		light.light_size = 0.0 # a wide lamp makes dots in the soft shadows. The blur does the same work
		light.light_specular = 0.25
		light.light_color = LOOK.top
		light.shadow_enabled = true
		light.shadow_blur = 2.0
		light.shadow_bias = 0.03
		add_child(light)
	var back := SpotLight3D.new() # the pale wall with the bench gives a little warm light back to the window wall. It has no shadow, so it costs very little
	back.name = "WallLight"
	back.position = Vector3(-1.0, 1.3, BENCH_WALL - 0.2)
	back.spot_angle = 82.0
	back.spot_angle_attenuation = 0.6
	back.spot_attenuation = 0.35
	back.spot_range = 9.0
	back.light_color = LOOK.back
	back.light_energy = LOOK.back_energy
	back.light_specular = 0.0
	back.light_cull_mask = WALL_LAYER
	back.shadow_enabled = false
	add_child(back)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.08, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = LOOK.air
	env.ambient_light_energy = LOOK.air_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 2.0
	air = env
	if own_world:
		var world := WorldEnvironment.new()
		world.environment = env
		add_child(world)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(HALF_LONG * 2.0, HIGH, BENCH_WALL - WINDOW_WALL)
	probe.position = Vector3(0, HIGH * 0.5, (BENCH_WALL + WINDOW_WALL) * 0.5)
	probe.origin_offset = Vector3(0, -0.9, 0)
	probe.box_projection = true
	probe.interior = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.cull_mask = 0xFFFFF & ~BEAM_LAYER
	add_child(probe)


# --- small helpers --------------------------------------------------------------------------------------------

## Something that only throws a shadow (you see it from below as the ceiling's back).
func _block(size: Vector3, at: Vector3) -> void:
	var s := ClubShapes.new()
	s.box(at, size)
	var both := StandardMaterial3D.new()
	both.cull_mode = BaseMaterial3D.CULL_DISABLED # both sides stop the light, so nothing shines in at the edge
	s.add_to(self, "Roof", both).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
