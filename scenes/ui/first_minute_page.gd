class_name FirstMinutePage
extends Control

## The page of the first minute, drawn as a flat picture. FirstMinute3D shows it on the paper in Hale's hand.
## All sizes are in page pixels (1240 wide).
##
## Ink over the line that is next stays. Ink anywhere else is drunk by the paper after a moment:
## the pen only works on a line of the report, and nobody has to explain that.

signal line_blackened(index: int)

const PAGE := Vector2(1240.0, 1500.0)
const LEFT: float = 148.0
const TYPE_SCALE: float = 0.0745            # px per letter unit
const DATE_SCALE: float = 0.034
const TYPE_SPACING: float = 0.93
const HAND_SCALE: float = 0.150
const PRESS: float = 6.4                    # how thick a typed stroke is
const LINE_Y: Dictionary = {&"date": 112.0, &"room": 292.0, &"line_1": 412.0, &"hand": 600.0, &"line_2": 748.0}
const BAR: float = 62.0                     # how high the pen's stroke is
const REACH: float = 46.0                   # so far above or below, the pen still hits the line
const BIN: float = 8.0
const INK := Color(0.020, 0.022, 0.028)

var next_line: int = 0                      # 0 and 1 are the two lines, 2 = none left
var hand_written: float = 0.0               # 0..1, how much of the handwriting is there
var line_2_seen: float = 0.0                # 0..1

var _texts: Dictionary = {}
var _strokes: Dictionary = {}
var _bins: Array[PackedByteArray] = [PackedByteArray(), PackedByteArray()]
var _bars: Array[Array] = [[], []]          # strokes of the pen on each line: PackedVector2Array
var _stray: Array[Dictionary] = []          # {"points", "age"}
var _date_bar := PackedVector2Array()
var _drops := PackedVector2Array()
var _stroke_on: StringName = &""            # what the pen is drawing on right now: &"line", &"stray" or &""
var _type_layer: Control
var _hand_layer: Control
var _ink: CanvasGroup
var _bar_layer: Control
var _stray_group: CanvasGroup
var _stray_layer: Control


func _init() -> void:
	size = PAGE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	for id: StringName in [&"date", &"room", &"line_1", &"hand", &"line_2"]:
		_texts[id] = tr({&"date": "OPENING_DATE", &"room": "OPENING_ROOM", &"line_1": "OPENING_LINE_1", &"hand": "OPENING_HAND", &"line_2": "OPENING_LINE_2"}[id])
		_strokes[id] = StrokeLetters.write(_texts[id], Vector2(_left(id), LINE_Y[id]), _scale_of(id), id == &"hand", _spacing(id))
	for i: int in range(2):
		_bins[i].resize(ceili((line_end(i).x - line_start(i).x) / BIN))
	_build()


# --- what is on the page -----------------------------------------------------------------------------------

## The words a player can read now, from top to bottom.
func words() -> PackedStringArray:
	return PackedStringArray([_texts[&"date"], _texts[&"room"], _texts[&"line_1"], _texts[&"hand"] if hand_written >= 1.0 else "", _texts[&"line_2"] if line_2_seen >= 1.0 else ""])


func line_start(index: int) -> Vector2:
	var id: StringName = [&"line_1", &"line_2"][mini(index, 1)]
	return Vector2(_left(id) - 10.0, LINE_Y[id] - 20.0)


func line_end(index: int) -> Vector2:
	var id: StringName = [&"line_1", &"line_2"][mini(index, 1)]
	return line_start(index) + Vector2(StrokeLetters.width(_texts[id], TYPE_SCALE, false, TYPE_SPACING) + 6.0, 0.0)


func date_start() -> Vector2:
	return Vector2(_left(&"date") - 14.0, LINE_Y[&"date"] - 9.0)


## How much of the line that is next (or was last) is black, 0..1.
func covered(index: int = next_line) -> float:
	var bins: PackedByteArray = _bins[clampi(index, 0, 1)]
	return float(bins.count(1)) / float(maxi(bins.size(), 1))


func has_stray_ink() -> bool:
	return not _stray.is_empty()


func _left(id: StringName) -> float:
	return PAGE.x - LEFT - StrokeLetters.width(_texts[&"date"], DATE_SCALE, false, TYPE_SPACING) if id == &"date" else (LEFT + 26.0 if id == &"hand" else LEFT)


func _scale_of(id: StringName) -> float:
	return DATE_SCALE if id == &"date" else (HAND_SCALE if id == &"hand" else TYPE_SCALE)


func _spacing(id: StringName) -> float:
	return 1.0 if id == &"hand" else TYPE_SPACING


# --- the pen -----------------------------------------------------------------------------------------------

## The pen touches the paper and moves. Gives back where the ink really goes: near a line it is pulled onto it.
func ink_to(point: Vector2, is_new_stroke: bool) -> Vector2:
	var on_line: bool = next_line < 2 and absf(point.y - line_start(next_line).y) < REACH \
		and point.x > line_start(next_line).x - 40.0 and point.x < line_end(next_line).x + 40.0
	var kind: StringName = &"line" if on_line else &"stray"
	var at: Vector2 = point
	if on_line:
		at.y = lerpf(point.y, line_start(next_line).y, 0.82)
	if is_new_stroke or kind != _stroke_on:
		_stroke_on = kind
		if on_line:
			_bars[next_line].append(PackedVector2Array([at]))
		else:
			_stray.append({"points": PackedVector2Array([at]), "age": 0.0})
	else:
		if on_line:
			var bar: PackedVector2Array = _bars[next_line][-1]
			_cover(next_line, bar[-1].x, at.x)
			if bar[-1].distance_to(at) > 2.0:
				bar.append(at)
				_bars[next_line][-1] = bar
		else:
			var points: PackedVector2Array = _stray[-1]["points"]
			if points[-1].distance_to(at) > 3.0:
				points.append(at)
				_stray[-1]["points"] = points
				_stray[-1]["age"] = 0.0
	(_bar_layer if on_line else _stray_layer).queue_redraw()
	if on_line and covered(next_line) >= 0.94:
		_finish_line(next_line)
	return at


## A felt pen that rests on paper leaves a drop of ink. It shows where the line starts.
func rest_pen(index: int) -> void:
	_drops.append(line_start(index))
	_bar_layer.queue_redraw()


func lift_pen() -> void:
	_stroke_on = &""


func _cover(index: int, from: float, to: float) -> void:
	var x0: float = line_start(index).x
	for i: int in range(maxi(0, floori((minf(from, to) - 6.0 - x0) / BIN)), mini(_bins[index].size(), ceili((maxf(from, to) + 6.0 - x0) / BIN))):
		_bins[index][i] = 1


## The last gaps close by themselves, so nobody has to hunt for one letter.
func _finish_line(index: int) -> void:
	_bins[index].fill(1)
	_bars[index].append(PackedVector2Array([line_start(index) + Vector2(2.0, 1.0), line_end(index) + Vector2(4.0, -1.0)]))
	_stroke_on = &""
	next_line = index + 1
	_bar_layer.queue_redraw()
	line_blackened.emit(index)


## The hand writes its note. Gives back where the pen is at this moment.
func write_note(amount: float) -> Dictionary:
	hand_written = clampf(amount, 0.0, 1.0)
	_hand_layer.queue_redraw()
	return _pen_on(_strokes[&"hand"], hand_written)


func show_line_2(amount: float) -> void:
	line_2_seen = clampf(amount, 0.0, 1.0)
	_type_layer.queue_redraw()


## The pen starts on the date. The cut comes before it is black.
func ink_date(amount: float) -> Vector2:
	var end: Vector2 = date_start() + Vector2(StrokeLetters.width(_texts[&"date"], DATE_SCALE, false, TYPE_SPACING) + 24.0, 0.0)
	var at: Vector2 = date_start().lerp(end, clampf(amount, 0.0, 1.0))
	_date_bar = PackedVector2Array([date_start(), at])
	_bar_layer.queue_redraw()
	return at


func _process(delta: float) -> void:
	if _stray.is_empty():
		return
	for i: int in range(_stray.size() - 1, -1, -1):
		if _stroke_on != &"stray" or i < _stray.size() - 1:
			_stray[i]["age"] = float(_stray[i]["age"]) + delta
			if float(_stray[i]["age"]) > 1.5:
				_stray.remove_at(i)
	_stray_layer.queue_redraw()


# --- drawing -----------------------------------------------------------------------------------------------

func _build() -> void:
	var paper := TextureRect.new()
	paper.texture = PaperLook.surface("paper")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	paper.size = PAGE
	add_child(paper)
	_type_layer = _layer(self, _draw_type)
	_hand_layer = _layer(self, _draw_hand)
	_stray_group = _ink_group(0.92)
	_stray_layer = _layer(_stray_group, _draw_stray)
	_ink = _ink_group(1.0)
	_bar_layer = _layer(_ink, _draw_bars)


func _layer(parent: Node, painter: Callable) -> Control:
	var c := Control.new()
	c.size = PAGE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(painter)
	parent.add_child(c)
	return c


func _ink_group(strength: float) -> CanvasGroup:
	var g := CanvasGroup.new()
	g.fit_margin = 24.0
	var mat := ShaderMaterial.new()
	mat.shader = load("res://fx/first_minute_ink.gdshader") as Shader
	mat.set_shader_parameter("fibres", FirstMinutePage.fibres())
	mat.set_shader_parameter("strength", strength)
	g.material = mat
	add_child(g)
	return g


static func fibres() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = noise
	return t


func _draw_type() -> void:
	for id: StringName in [&"date", &"room", &"line_1", &"line_2"]:
		var alpha: float = line_2_seen if id == &"line_2" else 1.0
		if alpha <= 0.0:
			continue
		if StrokeLetters.missing(_texts[id], false):
			_type_layer.draw_string(PaperLook.print_font(), Vector2(_left(id), LINE_Y[id]), _texts[id], HORIZONTAL_ALIGNMENT_LEFT, -1, int(800.0 * _scale_of(id)), Color(INK, alpha))
			continue
		var thick: float = PRESS * (0.62 if id == &"date" else 1.0)
		var n: int = 0
		for s: Dictionary in _strokes[id]:
			n += 1
			var ink := Color(INK, alpha * (0.93 if n % 5 != 0 else 0.80)) # the ribbon is not new
			_stroke(_type_layer, s, thick, ink)


func _draw_hand() -> void:
	if hand_written <= 0.0:
		return
	if StrokeLetters.missing(_texts[&"hand"], true):
		var shown: String = (_texts[&"hand"] as String).left(ceili((_texts[&"hand"] as String).length() * hand_written))
		_hand_layer.draw_string(PaperLook.pen_font(), Vector2(_left(&"hand"), LINE_Y[&"hand"]), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 84, INK)
		return
	var left: float = _length(_strokes[&"hand"]) * hand_written
	for s: Dictionary in _strokes[&"hand"]:
		if left <= 0.0:
			return
		var part: Dictionary = _part(s, left)
		_stroke(_hand_layer, part, 8.2, INK, true)
		left -= _stroke_length(s) + 40.0


func _draw_bars() -> void:
	for bars: Array in _bars:
		for bar: PackedVector2Array in bars:
			_marker(_bar_layer, bar, BAR, INK)
	for drop: Vector2 in _drops:
		_bar_layer.draw_circle(drop, 11.0, INK, true, -1.0, true)
	if _date_bar.size() == 2:
		_marker(_bar_layer, _date_bar, 34.0, INK)


func _draw_stray() -> void:
	for s: Dictionary in _stray:
		var gone: float = clampf((float(s["age"]) - 0.35) / 1.15, 0.0, 1.0)
		_marker(_stray_layer, s["points"], 34.0 * (1.0 - gone * 0.85), Color(INK, 1.0 - gone))


## A flat pen tip: straight ends, and corners that fill themselves.
func _marker(on: Control, points: PackedVector2Array, height: float, color: Color) -> void:
	if points.is_empty():
		return
	var half := Vector2(5.0, height * 0.5)
	for i: int in range(points.size()):
		if i == 0 or i == points.size() - 1:
			on.draw_rect(Rect2(points[i] - half, half * 2.0), color)
		if i > 0:
			var a: Vector2 = points[i - 1]
			var b: Vector2 = points[i]
			on.draw_colored_polygon(_hull(a, b, half), color)


func _hull(a: Vector2, b: Vector2, half: Vector2) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for p: Vector2 in [a, b]:
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(p + half * c)
	return Geometry2D.convex_hull(corners).slice(1)


func _stroke(on: Control, s: Dictionary, thick: float, color: Color, by_hand: bool = false) -> void:
	var points: PackedVector2Array = s["points"]
	if points.is_empty():
		return
	if s["dot"] or points.size() == 1:
		on.draw_circle(points[0], thick * (0.62 if by_hand else 0.72), color, true, -1.0, true)
		return
	if not by_hand:
		on.draw_polyline(points, color, thick, true)
	else: # a pen that is pressed down gets wider, and thin where it is fast
		for i: int in range(1, points.size()):
			var d: Vector2 = points[i] - points[i - 1]
			var w: float = thick * lerpf(0.62, 1.08, absf(d.normalized().dot(Vector2(0.35, 0.94))))
			on.draw_line(points[i - 1], points[i], color, w, true)
			on.draw_circle(points[i], w * 0.5, color, true, -1.0, true)
	for p: Vector2 in [points[0], points[-1]]:
		on.draw_circle(p, thick * 0.5, color, true, -1.0, true)


func _stroke_length(s: Dictionary) -> float:
	var points: PackedVector2Array = s["points"]
	var sum: float = 12.0 if s["dot"] else 0.0
	for i: int in range(1, points.size()):
		sum += points[i].distance_to(points[i - 1])
	return sum


## 40 px between two strokes: the pen needs a moment in the air.
func _length(strokes: Array) -> float:
	var sum: float = 0.0
	for s: Dictionary in strokes:
		sum += _stroke_length(s) + 40.0
	return sum


func _part(s: Dictionary, length: float) -> Dictionary:
	var points: PackedVector2Array = s["points"]
	var out := PackedVector2Array([points[0]])
	var left: float = length
	for i: int in range(1, points.size()):
		var step: float = points[i].distance_to(points[i - 1])
		if step >= left:
			out.append(points[i - 1].lerp(points[i], left / maxf(step, 0.001)))
			break
		out.append(points[i])
		left -= step
	return {"points": out, "dot": s["dot"]}


## Where the pen is after a part of all strokes: {"at": Vector2, "height": 0 on paper .. 1 in the air}
func _pen_on(strokes: Array, amount: float) -> Dictionary:
	var left: float = _length(strokes) * amount
	for i: int in range(strokes.size()):
		var long: float = _stroke_length(strokes[i])
		if left <= long:
			return {"at": (_part(strokes[i], left)["points"] as PackedVector2Array)[-1], "height": 0.0}
		left -= long
		if left <= 40.0 and i + 1 < strokes.size():
			var from: Vector2 = (strokes[i]["points"] as PackedVector2Array)[-1]
			var to: Vector2 = (strokes[i + 1]["points"] as PackedVector2Array)[0]
			return {"at": from.lerp(to, left / 40.0), "height": 0.35 * sin(PI * left / 40.0)}
		left -= 40.0
	return {"at": (strokes[-1]["points"] as PackedVector2Array)[-1], "height": 0.0} if not strokes.is_empty() else {"at": Vector2(LEFT, LINE_Y[&"hand"]), "height": 0.0}
