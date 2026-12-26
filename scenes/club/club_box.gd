class_name ClubBox
extends Node3D

## The hit machine: two dark boxes with lamps on a small school table, two reels at the ends of the strip, and the cords that go to the fencers' backs.
## A lamp goes on for the person who hit, and it stays on until the next "En garde!". One side is red, the other side is green.
## Before 1987 every club had such boxes with real lamps. Ours has no name on it.

const RED := Color(1.0, 0.16, 0.12)
const GREEN := Color(0.20, 0.95, 0.42)
const REEL_X: float = 8.05
const CORD: float = 0.0036

var _lamps: Array[StandardMaterial3D] = []
var _glow: Array[OmniLight3D] = []
var _cords: Array[MeshInstance3D] = []
var _plugs: Array[MeshInstance3D] = []


func _ready() -> void:
	var c: Vector2 = ClubHall.TABLE.get_center()
	var top: float = _build_table(c)
	var dark: StandardMaterial3D = ClubParts.paint(Color(0.055, 0.062, 0.075), 0.55)
	for i: int in 2: # 0 = you (red), 1 = the other one (green)
		var box := Node3D.new()
		box.name = "Box%d" % i
		box.position = Vector3(c.x - 0.15 + 0.19 * float(i), top, c.y - 0.115 + 0.10 * float(i))
		box.rotation.y = deg_to_rad([-104.0, -76.0][i]) # the lamps look at the camera and at Mr. Varga
		add_child(box)
		_build_box(box, dark, [RED, GREEN][i])
	for side: int in 2:
		_build_reel(Vector3([-REEL_X, REEL_X][side], ClubHall.FLOOR, 0.0))
		var m := MeshInstance3D.new()
		m.name = "Cord%d" % side
		m.mesh = ArrayMesh.new()
		m.material_override = _rubber()
		add_child(m)
		_cords.append(m)
		var plug := MeshInstance3D.new()
		var p := CylinderMesh.new()
		p.top_radius = 0.0065
		p.bottom_radius = 0.0095
		p.height = 0.055
		p.radial_segments = 12
		plug.mesh = p
		plug.material_override = ClubParts.paint(Color(0.16, 0.17, 0.19), 0.45)
		add_child(plug)
		_plugs.append(plug)
	_build_cables(c, top)
	clear()


## who: 0 = you, 1 = the other one
func light(who: int) -> void:
	_show(who, true)


func clear() -> void:
	_show(0, false)
	_show(1, false)


func is_lit(who: int) -> bool:
	return _glow[who].visible


## from = where the cord leaves the jacket, in the world. Call it every picture.
func hold(who: int, from: Vector3, seen: bool) -> void:
	_cords[who].visible = seen
	_plugs[who].visible = seen
	if not seen:
		return
	var a: Vector3 = to_local(from)
	var b := Vector3([-REEL_X, REEL_X][who], ClubHall.FLOOR + 0.15, 0.0)
	var way: Vector3 = b - a
	var path := PackedVector3Array()
	var n: int = 22
	for i: int in range(n + 1): # the spring in the reel pulls, so it hangs only a little
		var u: float = float(i) / float(n)
		path.append(a + way * u - Vector3(0.0, 0.020 * way.length() * u * (1.0 - u), 0.0))
	ClubBox.tube(_cords[who].mesh as ArrayMesh, path, CORD, 6)
	var d: Vector3 = (path[1] - path[0]).normalized()
	_plugs[who].transform = Transform3D(Basis(Quaternion(Vector3.UP, -d)), a + d * 0.012)


func _show(who: int, on: bool) -> void:
	var colour: Color = [RED, GREEN][who]
	var m: StandardMaterial3D = _lamps[who]
	m.albedo_color = colour if on else colour.darkened(0.72).lerp(Color(0.12, 0.12, 0.13), 0.25)
	m.emission_enabled = on
	m.emission = colour
	m.emission_energy_multiplier = 2.6
	_glow[who].visible = on


# --- the things -----------------------------------------------------------------------------------------------

## A small school table: a pale top on four steel legs. Gives the height of its top.
func _build_table(c: Vector2) -> float:
	var f: float = ClubHall.FLOOR
	var size := Vector2(ClubHall.TABLE.size.x, ClubHall.TABLE.size.y)
	var top := ClubShapes.new()
	top.box(Vector3(c.x, f + 0.735, c.y), Vector3(size.x, 0.022, size.y))
	top.add_to(self, "TableTop", ClubParts.paint(Color(0.50, 0.49, 0.45), 0.5))
	var steel := ClubShapes.new()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			steel.box(Vector3(c.x + x * (size.x * 0.5 - 0.03), f + 0.362, c.y + z * (size.y * 0.5 - 0.03)), Vector3(0.026, 0.724, 0.026))
		steel.box(Vector3(c.x + x * (size.x * 0.5 - 0.03), f + 0.17, c.y), Vector3(0.020, 0.020, size.y - 0.06))
	for z: float in [-1.0, 1.0]:
		steel.box(Vector3(c.x, f + 0.70, c.y + z * (size.y * 0.5 - 0.03)), Vector3(size.x - 0.06, 0.045, 0.018))
	steel.box(Vector3(c.x, f + 0.17, c.y), Vector3(size.x - 0.06, 0.020, 0.020))
	steel.add_to(self, "TableLegs", ClubParts.paint(Color(0.30, 0.315, 0.33), 0.5, 0.2))
	ClubParts.stop(self, Vector3(size.x, 1.08, size.y), Vector3(c.x, f + 0.54, c.y))
	return f + 0.746


## z = the front with the lamps.
func _build_box(box: Node3D, dark: StandardMaterial3D, colour: Color) -> void:
	var lean := Node3D.new()
	lean.rotation.x = -0.10
	box.add_child(lean)
	var body := ClubShapes.new()
	body.box(Vector3(0, 0.125, 0), Vector3(0.205, 0.245, 0.052))
	body.box(Vector3(0, 0.125, -0.034), Vector3(0.165, 0.195, 0.022))
	body.add_to(lean, "Case", dark)
	var plate := ClubShapes.new()
	plate.box(Vector3(0, 0.125, 0.027), Vector3(0.185, 0.225, 0.003))
	plate.add_to(lean, "Plate", ClubParts.paint(Color(0.085, 0.095, 0.11), 0.4))
	var foot := ClubShapes.new()
	foot.box(Vector3(0, 0.006, -0.012), Vector3(0.12, 0.012, 0.115))
	foot.add_to(box, "Foot", dark)
	var lamp: StandardMaterial3D = ClubParts.paint(colour, 0.25)
	_lamps.append(lamp)
	_lens(lean, Vector3(0.0, 0.168, 0.029), 0.036, lamp)
	var white: StandardMaterial3D = ClubParts.paint(Color(0.62, 0.64, 0.66), 0.35)
	for x: float in [-0.052, 0.0, 0.052]:
		_lens(lean, Vector3(x, 0.092, 0.029), 0.0125, white if x != 0.0 else ClubParts.paint([RED, GREEN][1 if colour == RED else 0].darkened(0.70), 0.3))
	for x: float in [-0.058, -0.020, 0.020, 0.058]:
		_lens(lean, Vector3(x, 0.045, 0.029), 0.0065, white)
	var glow := OmniLight3D.new()
	glow.light_color = colour
	glow.light_energy = 0.55
	glow.omni_range = 1.1
	glow.position = Vector3(0, 0.17, 0.12)
	lean.add_child(glow)
	_glow.append(glow)


func _lens(parent: Node3D, at: Vector3, size: float, material: Material) -> void:
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 24
	ball.rings = 12
	var m := MeshInstance3D.new()
	m.mesh = ball
	m.scale = Vector3(1.0, 1.0, 0.42)
	m.material_override = material
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)


## A spool between two round plates on a small foot.
func _build_reel(at: Vector3) -> void:
	var dark: StandardMaterial3D = ClubParts.paint(Color(0.13, 0.16, 0.20), 0.45, 0.2)
	for part: Array in [[0.115, 0.012, -0.055, dark], [0.115, 0.012, 0.055, dark], [0.078, 0.10, 0.0, _rubber()]]:
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[0]
		c.height = part[1]
		c.radial_segments = 36
		var m := MeshInstance3D.new()
		m.mesh = c
		m.material_override = part[3]
		m.rotation.x = PI * 0.5
		m.position = at + Vector3(0.0, 0.135, part[2])
		add_child(m)
	var foot := ClubShapes.new()
	foot.box(at + Vector3(0, 0.009, 0), Vector3(0.24, 0.018, 0.17))
	for z: float in [-0.072, 0.072]:
		foot.box(at + Vector3(0, 0.075, z), Vector3(0.035, 0.14, 0.012))
	foot.add_to(self, "ReelFoot", dark)


## From the boxes over the edge of the table to the floor, and along the strip to both reels.
func _build_cables(c: Vector2, top: float) -> void:
	var f: float = ClubHall.FLOOR + 0.006
	var out: float = ClubHall.TABLE.end.y
	var edge: float = ClubHall.STRIP_WIDE * 0.5 + 0.045
	for i: int in 2:
		var s: float = [-1.0, 1.0][i]
		var x: float = c.x - 0.02 + 0.15 * float(i)
		var points: PackedVector3Array = [Vector3(x, top + 0.06, c.y + 0.02), Vector3(x + 0.05, top + 0.055, out - 0.03), Vector3(x + 0.05, top - 0.10, out + 0.045), Vector3(x + 0.03 * s, 0.30, out + 0.055 + 0.03 * i), Vector3(x + 0.10 * s, f + 0.03, out + 0.02), Vector3(x + 0.26 * s, f, out - 0.16), Vector3(x + 0.55 * s, f, lerpf(out, edge, 0.55)), Vector3(x + 1.2 * s, f, edge + 0.05), Vector3(x + 2.4 * s, f, edge), Vector3(s * 5.5, f, edge + 0.01), Vector3(s * 7.4, f, edge), Vector3(s * 8.55, f, edge - 0.2), Vector3(s * 8.4, f, 0.35), Vector3(s * (REEL_X + 0.05), f + 0.03, 0.08)]
		var mesh := ArrayMesh.new()
		ClubBox.tube(mesh, _round(points, 8), 0.0042, 6)
		var m := MeshInstance3D.new()
		m.name = "Cable%d" % i
		m.mesh = mesh
		m.material_override = _rubber()
		add_child(m)


static func _round(p: PackedVector3Array, steps: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i: int in range(p.size() - 1):
		var a: Vector3 = p[maxi(i - 1, 0)]
		var d: Vector3 = p[mini(i + 2, p.size() - 1)]
		for k: int in range(steps):
			out.append(p[i].cubic_interpolate(p[i + 1], a, d, float(k) / float(steps)))
	out.append(p[-1])
	return out


static func _rubber() -> StandardMaterial3D:
	return ClubParts.paint(Color(0.030, 0.034, 0.042), 0.6)


## A round tube along a path. The mesh gets new points.
static func tube(mesh: ArrayMesh, path: PackedVector3Array, thick: float, sides: int) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	var side := Vector3.ZERO
	for i: int in range(path.size()):
		var way: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT)
		side = (side - way * side.dot(way)).normalized()
		var up: Vector3 = side.cross(way)
		for s: int in range(sides):
			var n: Vector3 = side * cos(TAU * s / sides) + up * sin(TAU * s / sides)
			points.append(path[i] + n * thick)
			normals.append(n)
			if i > 0:
				var p: int = (i - 1) * sides + s
				var q: int = (i - 1) * sides + (s + 1) % sides
				index.append_array([p, q, p + sides, q, q + sides, p + sides])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_INDEX] = index
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
