class_name ClubGear
extends RefCounted

## What fencers keep: swords, bags, spare things. All of it is made here in code, and nothing has the name of a real maker on it.
## Who has what, and why: look/club-gear-plan.md.

const AT: String = "res://scenes/club/people/"
const MASK_LEANS: float = 11.0 # degrees: how far a mask on a shelf leans back. The same number as in tools/club/people/py/empty_mask.py
const MASK_STANDS: float = 0.1317 # and how high its zero point is above the shelf
const OLD_WIRE := Color(0.390, 0.368, 0.335) # wire that lost its shine
const OLD_BAND := Color(0.318, 0.302, 0.282)


## An épée. The middle of the guard is the zero point, the blade goes to +y.
static func sword(parent: Node3D, at: Transform3D, guard: Color = Color(0.80, 0.82, 0.86), rough: float = 0.30, tape: Color = Color(0.10, 0.10, 0.11)) -> Node3D:
	var s := Node3D.new()
	s.name = "Sword"
	s.transform = at
	parent.add_child(s)
	var steel: StandardMaterial3D = ClubParts.paint(guard, rough, 0.75)
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(s, _turned([[0.030, 0.0005], [0.029, 0.018], [0.022, 0.038], [0.010, 0.054], [-0.008, 0.064], [-0.026, 0.067], [-0.026, 0.064], [-0.006, 0.060], [0.014, 0.040], [0.022, 0.0005]]), steel)
	_rod(s, Vector3(0, 0.02, 0), Vector3(0, 0.93, 0), 0.0062, 0.0030, ClubParts.paint(Color(0.80, 0.82, 0.86), 0.34, 0.75))
	_rod(s, Vector3(0, 0.925, 0), Vector3(0, 0.945, 0), 0.0045, 0.0045, ClubParts.paint(Color(0.25, 0.26, 0.28), 0.5, 0.5))
	_rod(s, Vector3(0, 0.015, 0), Vector3(0, -0.145, 0), 0.0135, 0.0110, ClubParts.paint(tape, 0.75))
	_rod(s, Vector3(0, -0.145, 0), Vector3(0, -0.185, 0), 0.0135, 0.0165, ClubParts.paint(Color(0.55, 0.57, 0.60), 0.35, 0.75))
	return s


## A tall bag on two wheels, new and dark blue. It stands upright, its front looks to +z. at = the middle of its floor.
static func wheel_bag(parent: Node3D, at: Transform3D, open: float = 0.0) -> Node3D:
	var b := Node3D.new()
	b.name = "WheelBag"
	b.transform = at
	parent.add_child(b)
	var blue: ShaderMaterial = _cloth(Color(0.050, 0.075, 0.165), 0.8)
	var dark: StandardMaterial3D = ClubParts.paint(Color(0.035, 0.040, 0.055), 0.6)
	_mesh(b, _pillow(Vector3(0.345, 1.08, 0.235), 0.045), blue).position = Vector3(0, 0.60, 0)
	_mesh(b, _pillow(Vector3(0.275, 0.44, 0.050), 0.022), blue).position = Vector3(0, 0.40, 0.128) # the pocket
	for y: float in [0.62]:
		_line(b, [Vector3(-0.128, y - 0.43, 0.156), Vector3(-0.128, y - 0.02, 0.156), Vector3(0.0, y - 0.012, 0.157), Vector3(0.128, y - 0.02, 0.156), Vector3(0.128, y - 0.43, 0.156)], 0.0030, dark)
	_line(b, [Vector3(-0.145, 0.10, 0.1185), Vector3(-0.145, 1.08, 0.1185), Vector3(-0.10, 1.115, 0.1185), Vector3(0.10, 1.115, 0.1185), Vector3(0.145, 1.08, 0.1185), Vector3(0.145, 0.10, 0.1185)], 0.0040, dark)
	for x: float in [-0.135, 0.135]:
		var w: MeshInstance3D = _mesh(b, _turned([[-0.016, 0.0], [-0.016, 0.043], [-0.010, 0.049], [0.010, 0.049], [0.016, 0.043], [0.016, 0.0]]), dark)
		w.rotation.z = PI * 0.5
		w.position = Vector3(x, 0.049, -0.095)
		_rod(b, Vector3(x * 0.72, 1.12, -0.10), Vector3(x * 0.72, 1.30, -0.10), 0.0060, 0.0060, ClubParts.paint(Color(0.60, 0.62, 0.66), 0.35, 0.8))
	_line(b, [Vector3(-0.098, 1.30, -0.10), Vector3(-0.085, 1.318, -0.10), Vector3(0.085, 1.318, -0.10), Vector3(0.098, 1.30, -0.10)], 0.0105, dark)
	_line(b, [Vector3(-0.07, 1.137, 0.02), Vector3(-0.05, 1.170, 0.02), Vector3(0.05, 1.170, 0.02), Vector3(0.07, 1.137, 0.02)], 0.0085, dark)
	_line(b, [Vector3(-0.10, 0.03, 0.09), Vector3(0.10, 0.03, 0.09)], 0.022, dark)
	return b


## A flat old canvas bag for swords, with two leather straps and no wheels. It lies along x, its top looks up.
static func canvas_bag(parent: Node3D, at: Transform3D, label: bool = false) -> Node3D:
	var b := Node3D.new()
	b.name = "CanvasBag"
	b.transform = at
	parent.add_child(b)
	_mesh(b, _pillow(Vector3(1.14, 0.105, 0.245), 0.040), _cloth(Color(0.42, 0.40, 0.32), 1.0)).position = Vector3(0, 0.054, 0)
	var leather: ShaderMaterial = _cloth(Color(0.20, 0.115, 0.065), 0.0, 0.5)
	for x: float in [-0.31, 0.31]:
		var ring := PackedVector3Array()
		for i: int in range(33):
			var a: float = TAU * float(i) / 32.0
			ring.append(Vector3(x, 0.054 + signf(sin(a)) * pow(absf(sin(a)), 0.45) * 0.0555, signf(cos(a)) * pow(absf(cos(a)), 0.45) * 0.1255))
		_band(b, ring, 0.030, leather)
		var frame := ClubShapes.new()
		for row: Array in [[Vector3(x, 0.112, 0.055), Vector3(0.042, 0.005, 0.005)], [Vector3(x, 0.112, 0.022), Vector3(0.042, 0.005, 0.005)], [Vector3(x - 0.019, 0.112, 0.038), Vector3(0.005, 0.005, 0.036)], [Vector3(x + 0.019, 0.112, 0.038), Vector3(0.005, 0.005, 0.036)]]:
			frame.box(row[0], row[1])
		frame.add_to(b, "Buckle", ClubParts.brass())
	_line(b, [Vector3(-0.10, 0.075, 0.122), Vector3(-0.085, 0.085, 0.150), Vector3(0.0, 0.088, 0.162), Vector3(0.085, 0.085, 0.150), Vector3(0.10, 0.075, 0.122)], 0.0085, leather)
	if label: # only an idea for Keiki: a label for a train, with nothing written on it
		var paper := ClubShapes.new()
		paper.box(Vector3(0.49, 0.110, 0.05), Vector3(0.085, 0.002, 0.048))
		paper.add_to(b, "Label", ClubParts.paint(Color(0.72, 0.64, 0.46), 0.9))
	return b


## A short rail on the wall with the club's swords, points down. It runs along x, the room is on the side of +z.
static func sword_rail(parent: Node3D, at: Transform3D, count: int = 6) -> Node3D:
	var r := Node3D.new()
	r.name = "SwordRail"
	r.transform = at
	parent.add_child(r)
	var wide: float = 0.145 * float(count) + 0.04
	var wood := ClubShapes.new()
	wood.box(Vector3(0, 0, 0.012), Vector3(wide, 0.085, 0.024))
	wood.box(Vector3(0, 0.0, 0.085), Vector3(wide, 0.022, 0.028))
	for x: float in [-0.5, 0.5]:
		wood.box(Vector3(x * (wide - 0.03), 0, 0.052), Vector3(0.024, 0.040, 0.066))
	wood.add_to(r, "Rail", ClubParts.wood(false, Color(1.05, 1.12, 1.12)))
	for i: int in range(count): # the guard lies on the rail, and two guards are all black
		var x: float = 0.145 * (float(i) - float(count - 1) * 0.5)
		var old: bool = i == 1 or i == 4
		sword(r, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x, 0.040, 0.085)), Color(0.10, 0.10, 0.11) if old else Color(0.52, 0.54, 0.57), 0.6 if old else 0.48)
	return r


## A club mask with nobody in it. Its front looks to +z. lies = it leans back on a shelf and the bib bends under it. If not, it hangs on a hook and the bib falls down.
static func mask(parent: Node3D, at: Transform3D, lies: bool = false) -> Node3D:
	var m := Node3D.new()
	m.name = "EmptyMask"
	m.transform = at
	parent.add_child(m)
	var turn := Node3D.new()
	turn.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, deg_to_rad(MASK_LEANS if lies else -8.0))
	m.add_child(turn)
	var clothes: GDScript = load("res://scenes/fencing/fencer_clothes.gd")
	var old_cloth: ShaderMaterial = ClubParts.cloth_in_a_locker(Color(0.87, 0.82, 0.735)) if lies else ClubParts.still_cloth(Color(0.83, 0.82, 0.785))
	var parts: Dictionary[String, Material] = {
		"club_wire": clothes.wire(OLD_WIRE), "club_band": clothes.wire(OLD_BAND, true), "club_trim": clothes.material_of(&"club_trim"), "club_lining": clothes.material_of(&"club_lining"),
		"club_rivets": ClubParts.paint(Color(0.30, 0.30, 0.31), 0.55, 0.7), "empty_bib_shelf" if lies else "empty_bib_hook": old_cloth, "empty_strap": ClubParts.still_cloth(Color(0.22, 0.215, 0.20), 0.3), "empty_tongue": ClubParts.still_cloth(Color(0.07, 0.07, 0.075), 0.3), # old rubber and a black pad: nothing light behind the wire
	}
	for id: String in parts:
		var p := MeshInstance3D.new()
		p.name = id.to_pascal_case()
		p.mesh = load(AT + "hale/" + id + ".res")
		p.material_override = parts[id]
		turn.add_child(p)
	if lies:
		TouchShadow.under(m, Vector3(0.0, 0.0008 - MASK_STANDS, 0.100), Vector2(0.20, 0.12), 0.0, 0.035, Vector3(0.80, 0.55, 0.02), 0.07)
	return m


## A cord for the hit machine, rolled up on a hook.
static func cord(parent: Node3D, at: Transform3D) -> void:
	var c := Node3D.new()
	c.name = "SpareCord"
	c.transform = at
	parent.add_child(c)
	var path := PackedVector3Array()
	for i: int in range(121):
		var a: float = TAU * float(i) / 24.0
		path.append(Vector3(sin(a) * (0.060 + 0.006 * sin(a * 0.31)), -0.115 - cos(a) * (0.112 + 0.008 * cos(a * 0.23)), 0.012 + 0.004 * sin(a * 0.2 + 1.0)))
	_tube(c, path, 0.0030, ClubParts.paint(Color(0.035, 0.040, 0.050), 0.6))
	_rod(c, Vector3(0, 0, -0.01), Vector3(0, 0.008, 0.045), 0.0045, 0.0045, ClubParts.brass())


## The small box with a lamp that tests a sword.
static func test_box(parent: Node3D, at: Transform3D) -> void:
	var b := Node3D.new()
	b.name = "TestBox"
	b.transform = at
	parent.add_child(b)
	var s := ClubShapes.new()
	s.box(Vector3.ZERO, Vector3(0.085, 0.130, 0.034))
	s.add_to(b, "Case", ClubParts.paint(Color(0.30, 0.32, 0.34), 0.5))
	var ball := SphereMesh.new()
	ball.radius = 0.013
	ball.height = 0.026
	var lamp: MeshInstance3D = _mesh(b, ball, ClubParts.paint(Color(0.85, 0.62, 0.12), 0.25))
	lamp.position = Vector3(0, 0.030, 0.019)
	for x: float in [-0.022, 0.0, 0.022]:
		_rod(b, Vector3(x, -0.035, 0.015), Vector3(x, -0.035, 0.024), 0.0055, 0.0055, ClubParts.brass())


## A sword without a point in a small vice, with tape and two screwdrivers. The shelf runs along x.
static func work_shelf(parent: Node3D, at: Transform3D) -> void:
	var w := Node3D.new()
	w.name = "WorkShelf"
	w.transform = at
	parent.add_child(w)
	var wood := ClubShapes.new()
	wood.box(Vector3(0, -0.015, 0.13), Vector3(0.72, 0.030, 0.26))
	for x: float in [-0.28, 0.28]:
		wood.box(Vector3(x, -0.10, 0.09), Vector3(0.028, 0.14, 0.16))
	wood.add_to(w, "Shelf", ClubParts.wood(false, Color(1.05, 1.12, 1.12)))
	var iron := ClubShapes.new()
	iron.box(Vector3(0.05, 0.018, 0.15), Vector3(0.095, 0.036, 0.075))
	iron.box(Vector3(0.032, 0.058, 0.15), Vector3(0.026, 0.050, 0.070))
	iron.box(Vector3(0.074, 0.058, 0.15), Vector3(0.026, 0.050, 0.070))
	iron.add_to(w, "Vice", ClubParts.paint(Color(0.16, 0.22, 0.28), 0.5, 0.4))
	_rod(w, Vector3(0.08, 0.030, 0.15), Vector3(0.155, 0.030, 0.15), 0.008, 0.008, ClubParts.brass())
	sword(w, Transform3D(Basis(Vector3.FORWARD, deg_to_rad(-6.0)) * Basis(Vector3.RIGHT, deg_to_rad(4.0)), Vector3(0.053, 0.21, 0.15)), Color(0.55, 0.57, 0.60), 0.45)
	var tape: MeshInstance3D = _mesh(w, _turned([[0.0, 0.020], [0.0, 0.033], [0.018, 0.033], [0.018, 0.020], [0.0, 0.020]]), ClubParts.paint(Color(0.13, 0.13, 0.14), 0.7))
	tape.position = Vector3(-0.12, 0.0, 0.17)
	for i: int in 2:
		var z: float = 0.10 + 0.05 * i
		_rod(w, Vector3(-0.30, 0.012, z), Vector3(-0.225, 0.012, z + 0.01), 0.0115, 0.0100, ClubParts.paint([Color(0.42, 0.12, 0.08), Color(0.16, 0.16, 0.17)][i], 0.5))
		_rod(w, Vector3(-0.225, 0.012, z + 0.01), Vector3(-0.150, 0.007, z + 0.02), 0.0030, 0.0030, ClubParts.brass())


## The teacher's leather jacket on ONE hook: black, and worn grey where a thousand hits landed. Its back is at the wall (-z).
static func teacher_jacket(parent: Node3D, at: Transform3D) -> void:
	var j := Node3D.new()
	j.name = "TeacherJacket"
	j.transform = at
	parent.add_child(j)
	ClubParts.hung_jacket(j, ClubParts.still_cloth(Color(0.105, 0.095, 0.090), 0.0, 0.42, 0.4), Transform3D.IDENTITY)


# --- small helpers --------------------------------------------------------------------------------------------

static func _cloth(colour: Color, threads: float, rough: float = 0.9) -> ShaderMaterial:
	return (load("res://scenes/fencing/fencer_clothes.gd") as GDScript).cloth(colour, threads, 0.0, rough, 0.18 if rough > 0.6 else 0.4)


static func _mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	parent.add_child(m)
	return m


static func _rod(parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, material: Material) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = a.distance_to(b)
	c.radial_segments = 14
	c.rings = 1
	var m: MeshInstance3D = _mesh(parent, c, material)
	m.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())) if absf((b - a).normalized().y + 1.0) > 0.001 else Basis(Vector3.RIGHT, PI), (a + b) * 0.5)


static func _line(parent: Node3D, points: Array, thick: float, material: Material) -> void:
	_tube(parent, ClubBox._round(PackedVector3Array(points), 3), thick, material)


static func _tube(parent: Node3D, path: PackedVector3Array, thick: float, material: Material) -> void:
	var mesh := ArrayMesh.new()
	ClubBox.tube(mesh, path, thick, 8)
	_mesh(parent, mesh, material)


## Something round. shape: [height, how wide] from one end to the other.
static func _turned(shape: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 32
	for i: int in range(shape.size() - 1):
		for k: int in range(n):
			var p := func(row: int, s: int) -> Vector3: return Vector3(cos(TAU * s / n) * shape[row][1], shape[row][0], sin(TAU * s / n) * shape[row][1])
			for v: Vector3 in [p.call(i, k), p.call(i + 1, k), p.call(i, k + 1), p.call(i, k + 1), p.call(i + 1, k), p.call(i + 1, k + 1)]:
				st.set_smooth_group(0)
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	return st.commit()


## A soft box: a filled bag. round_by = how round its edges are.
static func _pillow(size: Vector3, round_by: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var half: Vector3 = size * 0.5
	var n: int = 14
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var a: int = (axis + 1) % 3
			var b: int = (axis + 2) % 3
			for i: int in range(n):
				for k: int in range(n):
					var c := func(u: int, v: int) -> Vector3:
						var q := Vector3.ZERO
						q[axis] = side
						q[a] = sin((float(u) / n - 0.5) * PI)
						q[b] = sin((float(v) / n - 0.5) * PI)
						var at: Vector3 = q * half
						var inner := Vector3(clampf(at.x, -half.x + round_by, half.x - round_by), clampf(at.y, -half.y + round_by, half.y - round_by), clampf(at.z, -half.z + round_by, half.z - round_by))
						var full: float = 0.012 * cos(q[a] * PI * 0.5) * cos(q[b] * PI * 0.5)
						return inner + (at - inner).normalized() * round_by + (Vector3.RIGHT if axis == 0 else (Vector3.UP if axis == 1 else Vector3.BACK)) * side * full
					var p: Array = [c.call(i, k), c.call(i + 1, k), c.call(i + 1, k + 1), c.call(i, k + 1)]
					var order: Array = [0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]
					for o: int in order:
						st.set_uv(Vector2(p[o].x + p[o].z, p[o].y))
						st.set_color(Color.WHITE)
						st.add_vertex(p[o])
	st.index()
	st.generate_normals()
	return st.commit()


## A flat strap that follows a ring around x.
static func _band(parent: Node3D, ring: PackedVector3Array, wide: float, material: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i: int in range(ring.size() - 1):
		var w := Vector3(wide * 0.5, 0, 0)
		for v: Vector3 in [ring[i] - w, ring[i + 1] - w, ring[i] + w, ring[i] + w, ring[i + 1] - w, ring[i + 1] + w]:
			st.set_uv(Vector2(v.x, v.y + v.z))
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	st.index()
	st.generate_normals()
	_mesh(parent, st.commit(), material)
