class_name HandInk
extends RefCounted

## Handwriting as one shape, so a whole line costs the graphics card one step and not thousands.
## Built once. While the pen writes, only the first part of the shape is drawn.

const SOFT: float = 1.1                     # px: the edge fades out over this width
const SMALLEST: float = 2.6                 # px: shorter pieces are joined
const SIDES: int = 8
const BEND: float = 0.10                    # rad: only a real bend needs a round corner

var points := PackedVector2Array()

var _alpha := PackedFloat32Array()
var _indices := PackedInt32Array()
var _colors := PackedColorArray()
var _color := Color(0.0, 0.0, 0.0, 0.0)
var _way := PackedFloat32Array()            # how far the pen has come at the end of each piece
var _count := PackedInt32Array()            # how many indices are there up to then
var _long: float = 0.0


## "lift" px between two strokes: the pen needs a moment in the air.
static func of(strokes: Array, thick: float, lift: float) -> HandInk:
	var ink := HandInk.new()
	for s: Dictionary in strokes:
		ink._add(s, thick)
		ink._long += lift
	return ink


## The triangles that are there when the pen has come so far, 0..1.
func shape(amount: float) -> PackedInt32Array:
	var piece: int = _way.bsearch(_long * amount, false) - 1
	return _indices.slice(0, _count[piece]) if piece >= 0 and amount > 0.0 else PackedInt32Array()


func draw(on: CanvasItem, amount: float, color: Color) -> void:
	var triangles: PackedInt32Array = shape(amount)
	if triangles.is_empty():
		return
	if color != _color:
		_color = color
		_colors.resize(points.size())
		for i: int in range(points.size()):
			_colors[i] = Color(color, color.a * _alpha[i])
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), triangles, points, _colors)


func _add(s: Dictionary, thick: float) -> void:
	var line: PackedVector2Array = s["points"]
	if line.is_empty():
		return
	if s["dot"] or line.size() == 1:
		_round(line[0], thick * 0.62)
		_step(12.0)
		return
	_round(line[0], thick * 0.5)
	_step(0.0)
	var from: Vector2 = line[0]
	var before := Vector2.ZERO
	for i: int in range(1, line.size()):
		var is_last: bool = i == line.size() - 1
		if from.distance_to(line[i]) < SMALLEST and not is_last:
			continue
		var way: Vector2 = line[i] - from
		var wide: float = thick * lerpf(0.62, 1.08, absf(way.normalized().dot(Vector2(0.35, 0.94)))) # wider where the pen is pressed down
		if before != Vector2.ZERO and absf(before.angle_to(way)) > BEND:
			_round(from, wide * 0.5)
		_piece(from, line[i], wide * 0.5)
		if is_last:
			_round(line[i], thick * 0.5)
		_step(way.length())
		from = line[i]
		before = way


func _step(px: float) -> void:
	_long += px
	_way.append(_long)
	_count.append(_indices.size())


## A straight piece: full ink in the middle, two soft edges.
func _piece(a: Vector2, b: Vector2, half: float) -> void:
	var way: Vector2 = (b - a).normalized()
	var side: Vector2 = way.orthogonal()
	var n: int = points.size()
	for end: Vector2 in [a - way * 0.5, b + way * 0.5]: # a little too long, or thin gaps show between two pieces
		for across: float in [-half - SOFT * 0.5, -half + SOFT * 0.5, half - SOFT * 0.5, half + SOFT * 0.5]:
			points.append(end + side * across)
			_alpha.append(1.0 if absf(across) < half else 0.0)
	for k: int in range(3):
		_indices.append_array(PackedInt32Array([n + k, n + k + 1, n + k + 5, n + k, n + k + 5, n + k + 4]))


func _round(at: Vector2, radius: float) -> void:
	var n: int = points.size()
	points.append(at)
	_alpha.append(1.0)
	for i: int in range(SIDES):
		var way := Vector2.from_angle(TAU * i / SIDES)
		points.append(at + way * (radius - SOFT * 0.5))
		points.append(at + way * (radius + SOFT * 0.5))
		_alpha.append(1.0)
		_alpha.append(0.0)
	for i: int in range(SIDES):
		var j: int = (i + 1) % SIDES
		var a: int = n + 1 + i * 2
		var b: int = n + 1 + j * 2
		_indices.append_array(PackedInt32Array([n, a, b, a, a + 1, b + 1, a, b + 1, b]))
