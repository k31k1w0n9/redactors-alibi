class_name ClubBook
extends Control

## Mr. Varga's book, open on your screen. Left: Tuesday. Right: Wednesday, with your real numbers.
## He writes every evening like the score sheet of a fencing round: everybody has a row, and a column with the same number.
## In the box stands V if this fencer won, or only the touches if they lost. The own box is black, a fight that nobody fenced stays empty.
## At the end of the row: V = fights won, TS = touches scored (the row), TR = touches received (the column), Ind = TS minus TR, Pl = the place.
## Sources: look/score-sheet-research.md. The numbers of Tuesday: story/tuesday-score-sheet.md.
## Nobody explains it: on Tuesday "Sterling" never attacked, and she said Touché every time without a word. With you it is the other way round.

const PAPER := Color(0.845, 0.850, 0.825)
const LINE_BLUE := Color(0.42, 0.52, 0.60, 0.38)
const EDGE := Color(0.10, 0.13, 0.17)
const INK := Color(0.10, 0.14, 0.24)
const SLANT: float = 0.10 # an old, careful hand, almost upright
const SHEET := Vector2(1640.0, 926.0)
const ROW: float = 70.0
const TOP: float = 104.0 # the first line of writing
const UNDER: float = 19.0 # from the letters down to the blue line
const LEFT: float = 32.0
const COLUMNS: Dictionary[StringName, float] = {&"number": 36.0, &"name": 168.0, &"box": 62.0, &"V": 46.0, &"TS": 56.0, &"TR": 56.0, &"Ind": 68.0, &"Pl": 46.0}
const TO: int = 5 # touches to win

const OWN := Vector2i(-1, -1) # the black box: nobody fences against themselves
const NOT_FENCED := Vector2i(-2, -2)
## Tuesday. Every row is one fencer: won or not, and the touches. Two fights were not fenced, because the evening ended early.
const TUESDAY: Array = [
	["CLUB_BOOK_ROWE", [OWN, NOT_FENCED, Vector2i(1, 5), Vector2i(0, 2)]],
	["CLUB_BOOK_MARSH", [NOT_FENCED, OWN, Vector2i(1, 5), Vector2i(0, 0)]],
	["CLUB_BOOK_RENN", [Vector2i(0, 4), Vector2i(0, 3), OWN, NOT_FENCED]],
	["CLUB_BOOK_VARGA", [Vector2i(1, 5), Vector2i(1, 5), NOT_FENCED, OWN]],
]

var numbers: Dictionary = {}

var _stage: Control
var _come: float = 0.0
var _written: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_stage.draw.connect(_draw_book)
	resized.connect(func() -> void: PaperLook.fit_stage(_stage, size))
	PaperLook.fit_stage(_stage, size)


## r = what ClubBout.result() says.
func open(r: Dictionary) -> void:
	numbers = r
	visible = true
	_written.clear()
	_write_page(0.0, "CLUB_BOOK_TUESDAY", TUESDAY, left_notes(), true)
	_write_page(SHEET.x * 0.5, "CLUB_BOOK_WEDNESDAY", wednesday(), right_notes(), false)
	_come = 0.0
	var t: Tween = create_tween()
	t.tween_method(func(k: float) -> void:
		_come = k
		_stage.queue_redraw()
	, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	visible = false


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))


## Your bout with Sterling, as a round of two.
func wednesday() -> Array:
	var you := Vector2i(1 if numbers.won else 0, numbers.you)
	var she := Vector2i(0 if numbers.won else 1, numbers.other)
	return [["CLUB_BOOK_MARSH", [OWN, she]], ["CLUB_BOOK_HALE", [you, OWN]]]


## The numbers at the end of every row: V, TS, TR, Ind, Pl. First the fights won, then the difference, then the touches scored.
static func totals(rows: Array) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	for i: int in range(rows.size()):
		var won: int = 0
		var scored: int = 0
		var received: int = 0
		for k: int in range(rows.size()):
			var mine: Vector2i = rows[i][1][k]
			if mine.x >= 0:
				won += mine.x
				scored += mine.y
				received += (rows[k][1][i] as Vector2i).y
		out.append(PackedInt32Array([won, scored, received, scored - received, 1]))
	for a: PackedInt32Array in out:
		for b: PackedInt32Array in out:
			if [b[0], b[3], b[1]] > [a[0], a[3], a[1]]:
				a[4] += 1
	return out


## What stands in the box. A win with 5 touches is only V. If the time was over first, the touches stand beside it, like V3.
static func mark(box: Vector2i) -> String:
	if box.x == 1:
		return "V" if box.y == TO else "V%d" % box.y
	return str(box.y) if box.x == 0 else ""


func left_notes() -> PackedStringArray:
	return PackedStringArray([_t("CLUB_BOOK_BOUT_TUESDAY"), _t("CLUB_BOOK_ATTACKS") % 0, _t("CLUB_BOOK_TOUCHE") % [5, 5], _t("CLUB_BOOK_NO_WORD")])


func right_notes() -> PackedStringArray:
	return PackedStringArray([_t("CLUB_BOOK_BOUT_WEDNESDAY"), _t("CLUB_BOOK_ATTACKS") % numbers.other_attacks, _t("CLUB_BOOK_TOUCHE") % [0, numbers.other_hits_taken]])


# --- the pen --------------------------------------------------------------------------------------------------

static func _line_y(i: int) -> float:
	return TOP + ROW * i


func _put(text: String, at: Vector2, scale_: float, thick: float) -> void:
	_written.append(HandInk.of(StrokeLetters.write(text, at, scale_, true, 1.0, SLANT), thick, 26.0))


## In the middle of a box.
func _put_in(text: String, from: float, wide: float, y: float, scale_: float, thick: float) -> void:
	_put(text, Vector2(from + (wide - StrokeLetters.width(text, scale_, true)) * 0.5 - 2.0, y), scale_, thick)


## One line with a ruler. A hand never stops exactly at the corner.
func _ruled(a: Vector2, b: Vector2, thick: float, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var way: Vector2 = (b - a).normalized()
	var side: Vector2 = way.orthogonal()
	var line := PackedVector2Array([a - way * r.randf_range(0.0, 5.0) + side * r.randf_range(-0.8, 0.8), a.lerp(b, 0.5) + side * r.randf_range(-0.6, 0.6), b + way * r.randf_range(0.0, 7.0) + side * r.randf_range(-0.8, 0.8)])
	_written.append(HandInk.of([{"points": line, "dot": false}], thick, 26.0))


## The own box: filled with the pen, from side to side.
func _blacken(box: Rect2, seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var line := PackedVector2Array()
	var y: float = box.position.y + 7.0
	var right: bool = false
	while y < box.end.y - 5.0:
		line.append(Vector2(box.position.x + 5.5 + r.randf_range(0.0, 2.0) if not right else box.end.x - 5.5 - r.randf_range(0.0, 2.0), y + r.randf_range(-0.8, 0.8)))
		right = not right
		y += 3.4
	_written.append(HandInk.of([{"points": line, "dot": false}], 8.5, 26.0))


func _write_page(x: float, day: String, rows: Array, notes: PackedStringArray, he_wonders: bool) -> void:
	_put(_t(day), Vector2(x + LEFT + 4.0, _line_y(0) - 4.0), 0.096, 6.0)
	var n: int = rows.size()
	var at: float = x + LEFT
	var columns: Array = [["", COLUMNS[&"number"]], ["", COLUMNS[&"name"]]]
	for i: int in range(n):
		columns.append([str(i + 1), COLUMNS[&"box"]])
	for id: StringName in [&"V", &"TS", &"TR", &"Ind", &"Pl"]:
		columns.append([String(id), COLUMNS[id]])
	var edges: PackedFloat32Array = [at]
	for c: Array in columns:
		if c[0] != "":
			_put_in(c[0], edges[-1], c[1], _line_y(1) + 3.0, 0.052, 3.6)
		edges.append(edges[-1] + c[1])
	var sums: Array[PackedInt32Array] = totals(rows)
	for i: int in range(n):
		var y: float = _line_y(2 + i)
		_put_in(str(i + 1), edges[0], columns[0][1], y + 2.0, 0.052, 3.6)
		_put(_t(rows[i][0]), Vector2(edges[1] + 8.0, y + 1.0), 0.064, 4.4)
		for k: int in range(n):
			var box: Vector2i = rows[i][1][k]
			if box == OWN:
				_blacken(Rect2(edges[2 + k], y + UNDER - ROW, COLUMNS[&"box"], ROW), i + 5)
			elif box != NOT_FENCED:
				_put_in(mark(box), edges[2 + k], COLUMNS[&"box"], y + 4.0, 0.064 if box.x == 0 or box.y == TO else 0.050, 4.8)
		for k: int in range(5):
			_put_in(("+%d" if k == 3 and sums[i][k] > 0 else "%d") % sums[i][k], edges[2 + n + k], columns[2 + n + k][1], y + 3.0, 0.058, 4.1)
	for i: int in range(n + 2): # the lines of the grid lie on the blue lines of the paper
		_ruled(Vector2(edges[0], _line_y(i) + UNDER), Vector2(edges[-1], _line_y(i) + UNDER), 2.6, i + int(x))
	for i: int in range(edges.size()):
		_ruled(Vector2(edges[i], _line_y(0) + UNDER), Vector2(edges[i], _line_y(n + 1) + UNDER), 3.6 if i == 2 + n else 2.4, 40 + i + int(x))
	if he_wonders:
		_put(_t("CLUB_BOOK_KEY"), Vector2(edges[2] + 4.0, _line_y(n + 2)), 0.056, 3.8)
	# what he wrote about this one fight
	var in_from: float = x + LEFT + 8.0
	_put(notes[0], Vector2(in_from, _line_y(7)), 0.072, 4.6)
	var big: float = _line_y(9) - 8.0 # a free line above it: your eye goes here first
	_put(notes[1], Vector2(in_from, big), 0.108, 6.8)
	if he_wonders: # two fast lines under it
		var wide: float = StrokeLetters.width(notes[1], 0.108, true)
		_ruled(Vector2(in_from + 4.0, big + 17.0), Vector2(in_from + wide, big + 13.0), 4.2, 71)
		_ruled(Vector2(in_from + 36.0, big + 26.0), Vector2(in_from - 12.0 + wide, big + 23.0), 3.4, 72)
	for i: int in range(2, notes.size()):
		_put(notes[i], Vector2(in_from, _line_y(8 + i) + 4.0), 0.078, 5.0)


func _draw_book() -> void:
	var c: Control = _stage
	c.draw_rect(Rect2(-2000.0, -2000.0, 6000.0, 6000.0), Color(0.0157, 0.0275, 0.0431, 0.80 * _come))
	var at := (PaperLook.STAGE - SHEET) * 0.5 + Vector2(0.0, -30.0 + (1.0 - _come) * 700.0)
	c.draw_set_transform(at, deg_to_rad(-0.8), Vector2.ONE)
	c.draw_rect(Rect2(Vector2(-18.0, -14.0) + Vector2(10.0, 22.0), SHEET + Vector2(36.0, 30.0)), Color(0.0, 0.0, 0.0, 0.35))
	c.draw_rect(Rect2(Vector2(-18.0, -14.0), SHEET + Vector2(36.0, 30.0)), EDGE)
	for i: int in range(3): # more pages below
		c.draw_rect(Rect2(Vector2(-9.0 + i * 3.0, 0.0), SHEET + Vector2(18.0 - i * 6.0, 9.0 - i * 3.0)), PAPER.darkened(0.30 - 0.08 * i))
	c.draw_rect(Rect2(Vector2.ZERO, SHEET), PAPER)
	var paper: Texture2D = PaperLook.surface("paper")
	if paper != null:
		for side: int in 2:
			c.draw_texture_rect(paper, Rect2(Vector2(SHEET.x * 0.5 * side, 0.0), Vector2(SHEET.x * 0.5, SHEET.y)), false, Color(0.90, 0.92, 0.92, 0.75))
	for side: int in 2:
		var x: float = SHEET.x * 0.5 * side
		for i: int in range(12):
			var y: float = _line_y(i) + UNDER
			if y < SHEET.y - 20.0:
				c.draw_line(Vector2(x + 30.0, y), Vector2(x + SHEET.x * 0.5 - 24.0, y), LINE_BLUE, 2.0)
	var middle: float = SHEET.x * 0.5
	for i: int in range(30): # the pages bend into the middle
		var k: float = 1.0 - i / 30.0
		var shade := Color(0.05, 0.07, 0.10, 0.030 * k)
		var wide: float = 4.0 + i * 5.0
		c.draw_rect(Rect2(middle - wide, 0.0, wide * 2.0, SHEET.y), shade)
	c.draw_line(Vector2(middle, 0.0), Vector2(middle, SHEET.y), Color(0.05, 0.07, 0.10, 0.55), 2.5)
	for ink: HandInk in _written:
		ink.draw(c, 1.0, INK)
	c.draw_set_transform(Vector2.ZERO)
