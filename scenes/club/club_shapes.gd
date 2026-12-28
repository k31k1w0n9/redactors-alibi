class_name ClubShapes
extends RefCounted

## Makes the walls, the wood and the windows of the club in code. No model files.
## All surfaces get their picture from the place in the world (triplanar), so nothing here needs picture coordinates.

var _st := SurfaceTool.new()


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_color(Color.WHITE)


## A flat face with 4 corners, in order around the edge. out = the side that you see.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	tri(a, b, c, out)
	tri(a, c, d, out)


func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	var turn: bool = n.dot(out) < 0.0
	_st.set_normal(-n if turn else n)
	for p: Vector3 in ([a, c, b] if turn else [a, b, c]):
		_st.add_vertex(p)


## A piece of a round face: the first and last corner look along na, the two in the middle along nb. So the light goes over it without steps.
func round_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3) -> void:
	var turn: bool = (c - a).cross(b - a).dot(na + nb) < 0.0
	var at: Array[Vector3] = [a, b, c, d]
	var looks: Array[Vector3] = [na, nb, nb, na]
	for i: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
		_st.set_normal(looks[i])
		_st.add_vertex(at[i])


func box(at: Vector3, size: Vector3) -> void:
	var h: Vector3 = size * 0.5
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var m: Vector3 = at + n * h[axis]
			quad(m - u - v, m + u - v, m + u + v, m - u + v, n)


## A wooden board with broken edges. The light edge on top, the darker sides and the dark underside are painted into it: shade = [top, edge, sides, underside].
func plank(at: Vector3, size: Vector3, edge: float, shade: PackedFloat32Array) -> void:
	var h: Vector3 = size * 0.5
	var ring := func(y: float, less: float) -> Array[Vector3]: return [at + Vector3(-h.x + less, y, -h.z + less), at + Vector3(h.x - less, y, -h.z + less), at + Vector3(h.x - less, y, h.z - less), at + Vector3(-h.x + less, y, h.z - less)]
	var top: Array[Vector3] = ring.call(h.y, edge)
	var high: Array[Vector3] = ring.call(h.y - edge, 0.0)
	var low: Array[Vector3] = ring.call(-h.y, 0.0)
	_st.set_color(Color(shade[0], shade[0], shade[0]))
	quad(top[0], top[1], top[2], top[3], Vector3.UP)
	for i: int in 4:
		var j: int = (i + 1) % 4
		var out: Vector3 = (high[i] + high[j]) * 0.5 - at
		out.y = 0.0
		_st.set_color(Color(shade[1], shade[1], shade[1]))
		quad(top[i], top[j], high[j], high[i], out.normalized() + Vector3.UP)
		var side := Color(shade[2], shade[2], shade[2])
		var under := Color(shade[3], shade[3], shade[3])
		_fade(high[i], high[j], low[j], low[i], out, side, under)
	_st.set_color(Color(shade[3], shade[3], shade[3]))
	quad(low[0], low[1], low[2], low[3], Vector3.DOWN)
	_st.set_color(Color.WHITE)


## A flat face that gets darker from the edge a-b to the edge d-c.
func _fade(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, from: Color, to: Color) -> void:
	var n: Vector3 = (c - a).cross(b - a).normalized()
	var turn: bool = n.dot(out) < 0.0
	var at: Array[Vector3] = [a, b, c, d]
	var paint: Array[Color] = [from, from, to, to]
	for i: int in ([0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]):
		_st.set_normal(-n if turn else n)
		_st.set_color(paint[i])
		_st.add_vertex(at[i])


## A long moulding along a path on the floor plan. path: x and z, the room is on the side (-dz, dx).
## shape: [how far into the room, height], from the bottom to the top.
func moulding(path: PackedVector2Array, shape: PackedVector2Array, closed: bool = false) -> void:
	var n: int = path.size()
	var rows: Array[PackedVector3Array] = []
	for i: int in range(n):
		var before: Vector2 = path[(i - 1 + n) % n] if closed or i > 0 else path[i]
		var after: Vector2 = path[(i + 1) % n] if closed or i < n - 1 else path[i]
		var in1: Vector2 = _inside(before, path[i]) if before != path[i] else _inside(path[i], after)
		var in2: Vector2 = _inside(path[i], after) if after != path[i] else in1
		var miter: Vector2 = (in1 + in2) / (1.0 + in1.dot(in2))
		var row := PackedVector3Array()
		for s: Vector2 in shape:
			var p: Vector2 = path[i] + miter * s.x
			row.append(Vector3(p.x, s.y, p.y))
		rows.append(row)
	for i: int in range(n if closed else n - 1):
		var k: int = (i + 1) % n
		var inside: Vector2 = _inside(path[i], path[k])
		for s: int in range(shape.size() - 1):
			var step: Vector2 = shape[s + 1] - shape[s]
			var out: Vector3 = Vector3(inside.x, 0, inside.y) * step.y + Vector3(0, -step.x, 0)
			quad(rows[i][s], rows[k][s], rows[k][s + 1], rows[i][s + 1], out)
	if not closed:
		for i: int in [0, n - 1]:
			var along: Vector2 = (path[1] - path[0]).normalized() * -1.0 if i == 0 else (path[n - 1] - path[n - 2]).normalized()
			for s: int in range(1, shape.size() - 1):
				tri(rows[i][0], rows[i][s], rows[i][s + 1], Vector3(along.x, 0, along.y))


static func _inside(a: Vector2, b: Vector2) -> Vector2:
	var d: Vector2 = (b - a).normalized()
	return Vector2(-d.y, d.x)


## Wood with raised fields, as in old clubs. a, b = the two ends on the floor plan, y from low to high, count = how many fields.
## The frame goes into this shape, the fields go into another one, because their wood grows upwards.
## more = how much longer it is at its two ends, so that two pieces meet at a corner.
func panels(fields: ClubShapes, a: Vector2, b: Vector2, low: float, high: float, count: int, thick: float = 0.034, more: Vector2 = Vector2.ZERO) -> void:
	var along: Vector2 = (b - a).normalized()
	var inside: Vector2 = _inside(a, b)
	a -= along * more.x
	b += along * more.y
	var wide: float = a.distance_to(b)
	var out := Vector3(inside.x, 0, inside.y)
	var at := func(u: float, y: float, deep: float) -> Vector3:
		var p: Vector2 = a + along * u + inside * deep
		return Vector3(p.x, y, p.y)
	var edge: float = minf(0.085, wide * 0.16)
	var each: float = (wide - edge) / float(count)
	quad(at.call(0.0, low, thick), at.call(wide, low, thick), at.call(wide, low + edge, thick), at.call(0.0, low + edge, thick), out)
	quad(at.call(0.0, high - edge, thick), at.call(wide, high - edge, thick), at.call(wide, high, thick), at.call(0.0, high, thick), out)
	for i: int in range(count + 1): # the upright parts
		var u: float = each * float(i)
		fields.quad(at.call(u, low + edge, thick), at.call(u + edge, low + edge, thick), at.call(u + edge, high - edge, thick), at.call(u, high - edge, thick), out)
	for i: int in range(count):
		var u0: float = each * float(i) + edge
		var u1: float = each * float(i + 1)
		var y0: float = low + edge
		var y1: float = high - edge
		# in: [how far from the edge, how far from the wall]
		var rings: Array[Vector2] = [Vector2(0.0, thick), Vector2(0.010, thick - 0.004), Vector2(0.018, thick - 0.018), Vector2(0.034, thick - 0.020), Vector2(0.078, thick - 0.004), Vector2(0.082, thick - 0.002)]
		if u1 - u0 < 0.26:
			rings = [Vector2(0.0, thick), Vector2(0.008, thick - 0.004), Vector2(0.014, thick - 0.016), Vector2(0.024, thick - 0.018), Vector2(0.048, thick - 0.004)]
		for r: int in range(rings.size() - 1):
			var p: Vector2 = rings[r]
			var q: Vector2 = rings[r + 1]
			var o: Array = [at.call(u0 + p.x, y0 + p.x, p.y), at.call(u1 - p.x, y0 + p.x, p.y), at.call(u1 - p.x, y1 - p.x, p.y), at.call(u0 + p.x, y1 - p.x, p.y)]
			var w: Array = [at.call(u0 + q.x, y0 + q.x, q.y), at.call(u1 - q.x, y0 + q.x, q.y), at.call(u1 - q.x, y1 - q.x, q.y), at.call(u0 + q.x, y1 - q.x, q.y)]
			fields._st.set_color(Color(0.42, 0.42, 0.42) if r == 1 or r == 2 else Color.WHITE) # the groove around a field is dark: see club_wall_light.gdshader
			for k: int in 4:
				fields.quad(o[k], o[(k + 1) % 4], w[(k + 1) % 4], w[k], out)
		fields._st.set_color(Color.WHITE)
		var l: Vector2 = rings[-1]
		fields.quad(at.call(u0 + l.x, y0 + l.x, l.y), at.call(u1 - l.x, y0 + l.x, l.y), at.call(u1 - l.x, y1 - l.x, l.y), at.call(u0 + l.x, y1 - l.x, l.y), out)


## The edge of an arched window: up the right side, over the arch, down the left side. less = how much smaller all around.
static func arch_edge(wide: float, from: float, arch_from: float, less: float = 0.0, steps: int = 28) -> PackedVector2Array:
	var r: float = wide * 0.5 - less
	var out: PackedVector2Array = [Vector2(r, from + less)]
	for i: int in range(steps + 1):
		var a: float = PI * float(i) / float(steps)
		out.append(Vector2(cos(a) * r, arch_from + sin(a) * r))
	out.append(Vector2(-r, from + less))
	return out


## +1 = the corner stands out into the room, -1 = it is a corner of the room.
static func corner(before: Vector2, at: Vector2, after: Vector2) -> float:
	return -signf(_inside(before, at).dot((after - at).normalized()))


func add_to(parent: Node3D, part_name: String, material: Material, shadow: bool = true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = part_name
	m.mesh = _st.commit()
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m
