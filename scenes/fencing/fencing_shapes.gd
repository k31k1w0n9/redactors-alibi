extends RefCounted

## Makes the simple bodies: a row of soft rings with a skin around them. No model files.

const SIDES: int = 20


## rings: [height, half width x, half width z, move x, move z, colour]. The ends are closed.
static func loft(rings: Array, sides: int = SIDES) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var v: float = 0.0
	for i: int in range(rings.size()):
		var r: Array = rings[i]
		if i > 0:
			v += absf(float(r[0]) - float(rings[i - 1][0])) + absf(float(r[1]) - float(rings[i - 1][1])) * 0.5
		for s: int in range(sides + 1):
			var a: float = TAU * float(s) / float(sides)
			st.set_color(r[5] if r.size() > 5 else Color.WHITE)
			st.set_uv(Vector2(float(s) / float(sides), v))
			st.add_vertex(Vector3(cos(a) * float(r[1]) + float(r[3]), float(r[0]), sin(a) * float(r[2]) + float(r[4])))
	var row: int = sides + 1
	for i: int in range(rings.size() - 1):
		for s: int in range(sides):
			var p: int = i * row + s
			for k: int in [p, p + 1, p + row, p + 1, p + row + 1, p + row]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


## A limb with round ends: from 0 to length along y. parts: [place 0..1, half width x, half width z, move x, colour]
static func limb(length: float, parts: Array) -> ArrayMesh:
	var rings: Array = []
	var first: Array = parts[0]
	var last: Array = parts[-1]
	for k: int in range(5):
		var a: float = PI * 0.5 * float(k) / 5.0
		rings.append([-cos(a) * float(first[1]) * 0.9, sin(a) * float(first[1]) + 0.0005, sin(a) * float(first[2]) + 0.0005, first[3], 0.0, first[4]])
	for p: Array in parts:
		rings.append([float(p[0]) * length, p[1], p[2], p[3], 0.0, p[4]])
	for k: int in range(1, 6):
		var a: float = PI * 0.5 * float(k) / 5.0
		rings.append([length + sin(a) * float(last[1]) * 0.9, cos(a) * float(last[1]) + 0.0005, cos(a) * float(last[2]) + 0.0005, last[3], 0.0, last[4]])
	return loft(rings)


## Smooth rings between a few given ones, so that a body has no edges.
static func smooth(rings: Array, steps: int = 5) -> Array:
	var out: Array = []
	for i: int in range(rings.size() - 1):
		var p0: Array = rings[maxi(i - 1, 0)]
		var p1: Array = rings[i]
		var p2: Array = rings[i + 1]
		var p3: Array = rings[mini(i + 2, rings.size() - 1)]
		for k: int in range(steps):
			var u: float = float(k) / float(steps)
			var ring: Array = []
			for c: int in range(5):
				ring.append(cubic_interpolate(float(p1[c]), float(p2[c]), float(p0[c]), float(p3[c]), u) if c > 0 else lerpf(float(p1[c]), float(p2[c]), u))
			ring.append((p1[5] as Color).lerp(p2[5], u))
			out.append(ring)
	out.append(rings[-1])
	return out


## Where the knee or the elbow is, when both ends are known.
static func bend(from: Vector3, to: Vector3, first: float, second: float, side: Vector3) -> Vector3:
	var way: Vector3 = to - from
	var d: float = clampf(way.length(), 0.05, first + second - 0.002)
	var dir: Vector3 = way.normalized()
	var along: float = (first * first - second * second + d * d) / (2.0 * d)
	var up: float = sqrt(maxf(0.0, first * first - along * along))
	var out: Vector3 = (side - dir * side.dot(dir)).normalized()
	return from + dir * along + out * up


## Turns a limb so that it goes from one joint to the next.
static func between(from: Vector3, to: Vector3, front: Vector3) -> Transform3D:
	var y: Vector3 = (to - from).normalized()
	var x: Vector3 = (front - y * front.dot(y)).normalized()
	if x.length_squared() < 0.5:
		x = y.cross(Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), from)
