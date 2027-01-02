class_name ClubBox
extends Node3D

## The hit machine: one dark metal box on a small school table, two reels at the ends of the strip, and the cords that go to the fencers' backs.
## Real boxes of the 1960s to the 1980s look like this (look/club-light-box.md): the front is a slope with a few switches, and the lamps stand on top,
## so that the referee and both fencers can see them. Red is one fencer, green is the other one. The white lamp beside each colour is only for foil.
## A lamp goes on for the person who hit, with a sound, and it stays on until the next "En garde!". Ours has no name on it.

const RED := Color(1.0, 0.10, 0.07)
const GREEN := Color(0.06, 0.80, 0.30)
const WHITE := Color(0.86, 0.87, 0.84)
const BOX := Vector3(0.345, 0.150, 0.250) # wide, high at the back, deep
const BOX_FRONT: float = 0.062 # how high it is in front
const BOX_SHELF: float = 0.108 # how deep the flat part is, where the lamps stand
const BOX_TURN: float = -53.0 # the front looks at Mr. Varga's bench, and both fencers see the lamps
const REEL_X: float = 8.05
const CORD: float = 0.0036
const Clothes := preload("res://scenes/fencing/fencer_clothes.gd") # it makes lines that stay clean from far away

var _lamps: Array[ShaderMaterial] = []
var _glow: Array[OmniLight3D] = []
var _cords: Array[MeshInstance3D] = []
var _plugs: Array[MeshInstance3D] = []


func _ready() -> void:
	var c: Vector2 = ClubHall.TABLE.get_center()
	var top: float = _build_table(c)
	var box := Node3D.new()
	box.name = "Box"
	box.position = Vector3(c.x + 0.01, top, c.y)
	box.rotation.y = deg_to_rad(BOX_TURN)
	add_child(box)
	_build_box(box)
	TouchShadow.under(box, Vector3.ZERO, Vector2(BOX.x, BOX.z), 0.0, 0.045, Vector3(0.90, 0.75, 0.018))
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
		plug.visible = false # nobody wears it yet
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


## from = where the cord leaves the jacket, out = the way out of the body there, both in the world. Call it every picture.
func hold(who: int, from: Vector3, out: Vector3, seen: bool) -> void:
	_cords[who].visible = seen
	_plugs[who].visible = seen
	if not seen:
		return
	var a: Vector3 = to_local(from)
	var b := Vector3([-REEL_X, REEL_X][who], ClubHall.FLOOR + 0.15, 0.0)
	var way: Vector3 = b - a
	var back: Vector3 = Vector3(way.x, 0.0, way.z).normalized()
	var side: Vector3 = back.cross(Vector3.UP)
	var clip: Vector3 = a + back * 0.016 - Vector3(0.0, 0.012, 0.0) # the plug hangs in a clip at the edge of the jacket, so the pull of the reel never reaches the sword
	var loop: PackedVector3Array = [a + side * 0.050 - back * 0.015 + Vector3(0.0, 0.030, 0.0), a + side * 0.050 + back * 0.030 - Vector3(0.0, 0.006, 0.0), a + side * 0.044 + back * 0.078 - Vector3(0.0, 0.050, 0.0), a + side * 0.016 + back * 0.098 - Vector3(0.0, 0.076, 0.0), a - side * 0.002 + back * 0.076 - Vector3(0.0, 0.046, 0.0), clip] as PackedVector3Array # the fencer's own cord comes out from under the jacket and hangs in a loop
	loop.insert(0, loop[0] + Vector3(0.0, 0.030, 0.0) - global_basis.inverse() * out * 0.008) # starts under the jacket
	var path: PackedVector3Array = _round(loop, 3)
	way = b - clip
	var first: int = path.size() - 1
	var n: int = 22
	for i: int in range(1, n + 1): # the spring in the reel pulls, so it hangs only a little
		var u: float = float(i) / float(n)
		path.append(clip + way * u - Vector3(0.0, 0.020 * way.length() * u * (1.0 - u), 0.0))
	var line: ArrayMesh = _cords[who].mesh
	line.clear_surfaces()
	line.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Clothes.line(path, CORD, CORD))
	var d: Vector3 = (path[first + 1] - path[first]).normalized()
	_plugs[who].transform = Transform3D(Basis(Quaternion(Vector3.UP, -d)), clip + d * 0.012)


func _show(who: int, on: bool) -> void:
	_lamps[who].set_shader_parameter("lit", 1.0 if on else 0.0)
	_glow[who].visible = on


# --- the things -----------------------------------------------------------------------------------------------

## A small school table: a pale top on four steel legs. Gives the height of its top.
func _build_table(c: Vector2) -> float:
	var f: float = ClubHall.FLOOR
	var size := Vector2(ClubHall.TABLE.size.x, ClubHall.TABLE.size.y)
	var top := ClubShapes.new()
	top.box(Vector3(c.x, f + 0.735, c.y), Vector3(size.x, 0.022, size.y))
	top.add_to(self, "TableTop", ClubParts.paint(Color(0.50, 0.49, 0.45), 0.5))
	var steel: StandardMaterial3D = ClubParts.paint(Color(0.30, 0.315, 0.33), 0.5, 0.2)
	var far := Vector2(size.x * 0.5 - 0.035, size.y * 0.5 - 0.035)
	var bars: Array = [] # from, to, how thick
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			bars.append([Vector3(x * (far.x + 0.012), 0.0, z * (far.y + 0.012)), Vector3(x * far.x, 0.724, z * far.y), 0.0105])
			TouchShadow.under(self, Vector3(c.x + x * (far.x + 0.012), f, c.y + z * (far.y + 0.012)), Vector2(0.030, 0.030), 0.0, 0.060, Vector3(0.95, 0.88, 0.022), 0.015)
		bars.append([Vector3(x * (far.x + 0.009), 0.17, -far.y), Vector3(x * (far.x + 0.009), 0.17, far.y), 0.0080])
	for z: float in [-1.0, 1.0]:
		bars.append([Vector3(-far.x, 0.17, z * (far.y + 0.009)), Vector3(far.x, 0.17, z * (far.y + 0.009)), 0.0080])
	for i: int in bars.size():
		var m := MeshInstance3D.new()
		m.name = "TableLeg%d" % i
		m.mesh = ArrayMesh.new()
		ClubBox.tube(m.mesh as ArrayMesh, PackedVector3Array([bars[i][0], bars[i][1]]), bars[i][2], 12)
		m.material_override = steel
		m.position = Vector3(c.x, f, c.y)
		add_child(m)
	TouchShadow.under(self, Vector3(c.x, f, c.y), Vector2(size.x - 0.06, size.y - 0.06), 0.0, 0.20, Vector3(0.0, 0.55, 0.12), 0.10) # the table takes light away from the floor under it
	var tray := ClubShapes.new() # the shelf for school books under the top
	tray.box(Vector3(c.x, f + 0.685, c.y), Vector3(size.x - 0.075, 0.078, size.y - 0.075))
	tray.add_to(self, "TableTray", steel)
	ClubParts.stop(self, Vector3(size.x, 1.08, size.y), Vector3(c.x, f + 0.54, c.y))
	return f + 0.746


## One box for both fencers. z = the front with the switches, the lamps stand in a row at the back: white, red, green, white.
func _build_box(box: Node3D) -> void:
	var paint: StandardMaterial3D = ClubParts.paint(Color(0.060, 0.066, 0.078), 0.62)
	paint.vertex_color_use_as_albedo = true
	var steel: StandardMaterial3D = ClubParts.paint(Color(0.46, 0.48, 0.50), 0.38, 0.55)
	var black: StandardMaterial3D = ClubParts.paint(Color(0.018, 0.019, 0.022), 0.5)
	var m := MeshInstance3D.new()
	m.name = "Case"
	m.mesh = _case_shape()
	m.material_override = paint
	box.add_child(m)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_round_part(box, "Foot", Vector3(x * (BOX.x * 0.5 - 0.035), 0.006, z * (BOX.z * 0.5 - 0.035)), Vector3.UP, 0.013, 0.011, 0.012, black)
	# the lamps
	var back: float = -BOX.z * 0.5 + BOX_SHELF * 0.5 + 0.004
	for i: int in 4:
		var big: bool = i == 1 or i == 2
		var size: float = 0.047 if big else 0.024
		var at := Vector3([-0.136, -0.055, 0.055, 0.136][i], BOX.y, back)
		_round_part(box, "Ring%d" % i, at + Vector3(0, 0.0055, 0), Vector3.UP, size + 0.0045, size + 0.0020, 0.014, steel)
		var cap: ShaderMaterial = _cap([WHITE, RED, GREEN, WHITE][i])
		_dome(box, "Lamp%d" % i, at + Vector3(0, 0.012, 0), size, 0.60 if big else 0.75, cap)
		if big:
			_round_part(box, "Screw%d" % i, at + Vector3(0, 0.012 + size * 0.60, 0), Vector3.UP, 0.0042, 0.0030, 0.003, steel)
			_lamps.append(cap)
			var glow := OmniLight3D.new() # a soft light on the table and the wall
			glow.light_color = [RED, GREEN][i - 1]
			glow.light_energy = 0.20
			glow.omni_range = 1.5
			glow.omni_attenuation = 1.4
			glow.light_specular = 0.2
			glow.position = at + Vector3(0.0, 0.115, 0.03)
			box.add_child(glow)
			_glow.append(glow)
	# the slope: a button to put the lamps out, one knob, two switches, a small lamp that says "on", and the holes of the buzzer
	var low := Vector3(0, BOX_FRONT, BOX.z * 0.5)
	var high := Vector3(0, BOX.y, -BOX.z * 0.5 + BOX_SHELF)
	var up: Vector3 = (low - high).cross(Vector3.RIGHT).normalized()
	var on_slope := func(x: float, u: float) -> Vector3: return high.lerp(low, u) + Vector3(x, 0, 0)
	_round_part(box, "ResetRing", on_slope.call(0.0, 0.36), up, 0.0135, 0.0115, 0.010, steel)
	_round_part(box, "Reset", on_slope.call(0.0, 0.36) + up * 0.006, up, 0.0085, 0.0075, 0.012, ClubParts.paint(Color(0.46, 0.035, 0.030), 0.35))
	_round_part(box, "Knob", on_slope.call(0.0, 0.76) + up * 0.007, up, 0.0150, 0.0120, 0.016, black)
	var mark := ClubShapes.new()
	mark.box(Vector3.ZERO, Vector3(0.0022, 0.0010, 0.012))
	_on_slope(mark.add_to(box, "KnobMark", ClubParts.paint(Color(0.70, 0.71, 0.70), 0.5)), on_slope.call(0.0, 0.76) + up * 0.0155, up, 0.5)
	for x: float in [-0.050, 0.050]:
		_round_part(box, "SwitchRing", on_slope.call(x, 0.74), up, 0.0070, 0.0060, 0.006, steel)
		_round_part(box, "Switch", on_slope.call(x, 0.74) + up * 0.008 + Vector3(0, 0, 0.003), (up + Vector3(0, 0, 0.35)).normalized(), 0.0022, 0.0034, 0.016, steel)
	_dome(box, "Power", on_slope.call(-0.100, 0.74), 0.0052, 1.0, ClubParts.paint(Color(0.62, 0.30, 0.06), 0.3))
	for i: int in 19: # the buzzer
		var r: float = 0.0 if i == 0 else (0.0085 if i < 7 else 0.0170)
		var a: float = TAU * float(i) / (6.0 if i < 7 else 12.0)
		var side: Vector3 = Vector3.RIGHT * cos(a) * r + up.cross(Vector3.RIGHT) * sin(a) * r
		_round_part(box, "Hole", on_slope.call(0.112, 0.56) + side, up, 0.0026, 0.0026, 0.0012, black)
	var plates := ClubShapes.new() # small worn plates under the switches, nobody can read them any more
	for row: Array in [[-0.050, 0.95, 0.030], [0.050, 0.95, 0.030], [0.0, 0.57, 0.034]]:
		var p := ClubShapes.new()
		p.box(Vector3.ZERO, Vector3(row[2], 0.0012, 0.0080))
		_on_slope(p.add_to(box, "Plate", ClubParts.paint(Color(0.34, 0.35, 0.36), 0.55)), on_slope.call(row[0], row[1]) + up * 0.0008, up, 0.0)
	# a handle in front, and a round socket on each side for the cable of a reel
	var bar := MeshInstance3D.new()
	bar.name = "Handle"
	bar.mesh = ArrayMesh.new()
	var y: float = BOX_FRONT * 0.52
	var z: float = BOX.z * 0.5
	tube(bar.mesh, _round([Vector3(-0.070, y, z - 0.004), Vector3(-0.070, y, z + 0.018), Vector3(-0.056, y, z + 0.030), Vector3(0.0, y, z + 0.031), Vector3(0.056, y, z + 0.030), Vector3(0.070, y, z + 0.018), Vector3(0.070, y, z - 0.004)], 3), 0.0048, 10)
	bar.material_override = steel
	box.add_child(bar)
	for x: float in [-1.0, 1.0]:
		var at := Vector3(x * BOX.x * 0.5, 0.060, -0.055)
		_round_part(box, "Socket", at, Vector3(x, 0, 0), 0.0190, 0.0175, 0.008, black)
		_round_part(box, "Plug", at + Vector3(x * 0.018, 0, 0), Vector3(x, 0, 0), 0.0135, 0.0095, 0.034, black)


## The metal case: a slope in front and a flat shelf behind it, with soft edges. The paint is a little worn on the edges.
static func _case_shape() -> ArrayMesh:
	var soft: float = 0.010
	var corners: PackedVector2Array = [Vector2(-BOX.z * 0.5, 0.010), Vector2(-BOX.z * 0.5, BOX.y), Vector2(-BOX.z * 0.5 + BOX_SHELF, BOX.y), Vector2(BOX.z * 0.5, BOX_FRONT), Vector2(BOX.z * 0.5, 0.010)] # z, y
	var shape: Array[Vector2] = [] # the outline, and the way out at every point
	var out: Array[Vector2] = []
	for i: int in corners.size():
		var p: Vector2 = corners[i]
		var a: Vector2 = (corners[(i + corners.size() - 1) % corners.size()] - p).normalized()
		var b: Vector2 = (corners[(i + 1) % corners.size()] - p).normalized()
		var na := Vector2(a.y, -a.x) # the outline goes round with the outside on its left
		var nb := Vector2(-b.y, b.x)
		var middle: Vector2 = p + (a + b).normalized() * soft / sin(a.angle_to(b) * 0.5 if a.angle_to(b) > 0.0 else -a.angle_to(b) * 0.5)
		for k: int in 6:
			var n: Vector2 = na.slerp(nb, float(k) / 5.0)
			shape.append(middle + n * soft)
			out.append(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = shape.size()
	var rings: Array = [] # x, how far in, how much the way out turns to the side
	for k: int in 6:
		var t: float = PI * 0.5 * (1.0 - float(k) / 5.0)
		rings.append([-BOX.x * 0.5 + soft * (1.0 - sin(t)), soft * (1.0 - cos(t)), -sin(t)])
	for k: int in 6:
		rings.append([-rings[5 - k][0], rings[5 - k][1], -rings[5 - k][2]])
	for r: Array in rings:
		for i: int in count:
			var p: Vector2 = shape[i] - out[i] * r[1]
			var n := Vector3(r[2], out[i].y * sqrt(1.0 - r[2] * r[2]), out[i].x * sqrt(1.0 - r[2] * r[2]))
			var edge: float = (1.0 if i % 6 in [2, 3] else 0.0) + (0.8 if absf(r[2]) > 0.4 and absf(r[2]) < 0.9 else 0.0)
			var worn: float = 1.0 + 1.3 * edge * (0.35 + 0.65 * absf(sin(float(i) * 2.3 + r[0] * 41.0)))
			st.set_color(Color(worn, worn, worn))
			st.set_normal(n)
			st.add_vertex(Vector3(r[0], p.y, p.x))
	for k: int in rings.size() - 1:
		for i: int in count:
			var a: int = k * count + i
			var b: int = k * count + (i + 1) % count
			for id: int in [a, a + count, b, b, a + count, b + count]:
				st.add_index(id)
	for side: int in 2: # the flat ends
		var first: int = side * (rings.size() - 1) * count
		for i: int in range(1, count - 1):
			for id: int in ([first, first + i, first + i + 1] if side == 0 else [first, first + i + 1, first + i]):
				st.add_index(id)
	return st.commit()


static func _cap(colour: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scenes/club/lamp_cap.gdshader")
	mat.set_shader_parameter("plastic", colour)
	return mat


## Half a ball, flat = how high it is for its size.
static func _dome(parent: Node3D, part: String, at: Vector3, size: float, flat: float, material: Material) -> void:
	var ball := SphereMesh.new()
	ball.is_hemisphere = true
	ball.radius = size
	ball.height = size * flat
	ball.radial_segments = 40
	ball.rings = 14
	var m := MeshInstance3D.new()
	m.name = part
	m.mesh = ball
	m.material_override = material
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)


## A round part that stands on the box: way = where its top looks.
static func _round_part(parent: Node3D, part: String, at: Vector3, way: Vector3, low: float, high: float, tall: float, material: Material) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = low
	c.top_radius = high
	c.height = tall
	c.radial_segments = 28
	c.rings = 1
	var m := MeshInstance3D.new()
	m.name = part
	m.mesh = c
	m.material_override = material
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, way)), at)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)


static func _on_slope(m: MeshInstance3D, at: Vector3, up: Vector3, turn: float) -> void:
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, turn), at)


## A spool between two round plates on a small foot.
func _build_reel(at: Vector3) -> void:
	var dark: StandardMaterial3D = ClubParts.paint(Color(0.13, 0.16, 0.20), 0.45, 0.2)
	for part: Array in [[0.115, 0.012, -0.055, dark], [0.115, 0.012, 0.055, dark], [0.078, 0.10, 0.0, ClubParts.paint(Color(0.055, 0.060, 0.070), 0.75)]]:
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
	TouchShadow.under(self, at, Vector2(0.24, 0.17), 0.0, 0.07, Vector3(0.95, 0.80, 0.03))


## From the two sockets over the edge of the table to the floor, and along the strip to both reels.
func _build_cables(c: Vector2, top: float) -> void:
	var f: float = ClubHall.FLOOR + 0.006
	var edge: float = ClubHall.STRIP_WIDE * 0.5 + 0.045
	for i: int in 2:
		var s: float = [-1.0, 1.0][i]
		var points: PackedVector3Array = [
			[Vector3(c.x - 0.066, top + 0.060, c.y - 0.192), Vector3(c.x - 0.092, top + 0.056, c.y - 0.227), Vector3(c.x - 0.114, top - 0.10, c.y - 0.258), Vector3(c.x - 0.13, 0.30, c.y - 0.262), Vector3(c.x - 0.16, f + 0.03, c.y - 0.30), Vector3(c.x - 0.32, f, c.y - 0.44)] as PackedVector3Array,
			[Vector3(c.x + 0.174, top + 0.060, c.y + 0.127), Vector3(c.x + 0.220, top + 0.056, c.y + 0.172), Vector3(c.x + 0.312, top - 0.07, c.y + 0.185), Vector3(c.x + 0.32, 0.30, c.y + 0.17), Vector3(c.x + 0.345, f + 0.03, c.y + 0.12), Vector3(c.x + 0.48, f, c.y - 0.16)] as PackedVector3Array,
		][i]
		points.append_array([Vector3(c.x + (1.1 if i == 0 else 1.2) * s, f, edge + 0.05), Vector3(c.x + 2.4 * s, f, edge), Vector3(s * 5.5, f, edge + 0.01), Vector3(s * 7.4, f, edge), Vector3(s * 8.55, f, edge - 0.2), Vector3(s * 8.4, f, 0.35), Vector3(s * (REEL_X + 0.05), f + 0.03, 0.08)])
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Clothes.line(_round(points, 4), 0.0042, 0.0042))
		var m := MeshInstance3D.new()
		m.name = "Cable%d" % i
		m.mesh = mesh
		m.material_override = _rubber()
		add_child(m)


## A cable has no corners: every corner is cut off again and again. Two points in the same place hold it there.
static func _round(p: PackedVector3Array, rounds: int) -> PackedVector3Array:
	var out: PackedVector3Array = p
	for k: int in range(rounds):
		var next: PackedVector3Array = [out[0]] as PackedVector3Array
		for i: int in range(out.size() - 1):
			if out[i].distance_to(out[i + 1]) < 0.004:
				continue
			next.append(out[i].lerp(out[i + 1], 0.25))
			next.append(out[i].lerp(out[i + 1], 0.75))
		next.append(out[-1])
		out = next
	return out


static func _rubber() -> Material:
	return Clothes.thin(Color(0.045, 0.050, 0.060), Color(0.008, 0.009, 0.012))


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
