class_name ClubBook
extends Control

## Mr. Varga's book, open on your screen. Left: Tuesday, 9:00 PM. Right: tonight, with your real numbers.
## Nobody explains it: on Tuesday "Sterling" never attacked, and she said Touché every time without a word. With you it is the other way round.

const PAPER := Color(0.845, 0.850, 0.825)
const LINE_BLUE := Color(0.42, 0.52, 0.60, 0.38)
const EDGE := Color(0.10, 0.13, 0.17)
const INK := Color(0.10, 0.14, 0.24)
const SCALE: float = 0.104
const SLANT: float = 0.10 # an old, careful hand, almost upright
const THICK: float = 6.0
const SHEET := Vector2(1500.0, 860.0)
const ROW: float = 96.0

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
	var x: float = 0.0
	for page: Array in [left_page(), right_page()]:
		for i: int in range(page.size()):
			var at := Vector2(x, 0.0) + _line_at(i)
			_written.append(HandInk.of(StrokeLetters.write(page[i], at, SCALE, true, 1.0, SLANT), THICK, 26.0))
		x += SHEET.x * 0.5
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


func left_page() -> PackedStringArray:
	return PackedStringArray([_t("CLUB_BOOK_TUESDAY"), "%s 5 : 0 %s" % [_t("CLUB_BOOK_VARGA"), _t("CLUB_BOOK_MARSH")], _t("CLUB_BOOK_ATTACKS") % 0, _t("CLUB_BOOK_TOUCHE") % [5, 5], _t("CLUB_BOOK_NO_WORD"), _t("CLUB_BOOK_ILL")])


## The winner stands first, like on the left.
func right_page() -> PackedStringArray:
	var score: Array = [_t("CLUB_BOOK_HALE"), numbers.you, numbers.other, _t("CLUB_BOOK_MARSH")] if numbers.won else [_t("CLUB_BOOK_MARSH"), numbers.other, numbers.you, _t("CLUB_BOOK_HALE")]
	return PackedStringArray([_t("CLUB_BOOK_TONIGHT"), "%s %d : %d %s" % score, _t("CLUB_BOOK_ATTACKS") % numbers.other_attacks, _t("CLUB_BOOK_TOUCHE") % [0, numbers.other_hits_taken]])


func _line_at(i: int) -> Vector2:
	return Vector2(84.0, 172.0 + ROW * i + (26.0 if i > 0 else 0.0) + (34.0 if i > 4 else 0.0))


func _draw_book() -> void:
	var c: Control = _stage
	c.draw_rect(Rect2(-2000.0, -2000.0, 6000.0, 6000.0), Color(0.0157, 0.0275, 0.0431, 0.80 * _come))
	var at := (PaperLook.STAGE - SHEET) * 0.5 + Vector2(0.0, -36.0 + (1.0 - _come) * 700.0)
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
		for i: int in range(8):
			var y: float = _line_at(0).y + 20.0 + ROW * i + (26.0 if i > 0 else 0.0)
			if y < SHEET.y - 30.0:
				c.draw_line(Vector2(x + 34.0, y), Vector2(x + SHEET.x * 0.5 - 34.0, y), LINE_BLUE, 2.0)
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
