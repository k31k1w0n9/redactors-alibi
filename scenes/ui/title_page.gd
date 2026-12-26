class_name TitlePage
extends Control

## The typed page of the title, drawn as a flat picture. TitleDesk3D shows it on the paper on your desk.
## Every line is true: "Nobody started the game." The pen blacks it out from end to end, and then somebody did.
## That is the rule of the whole game: what is black never was. In the texts, the part for the pen stands in [ ]. Settings has none.
## All sizes are in page pixels (1240 wide), like FirstMinutePage.

signal changed()

const LEFT: float = 132.0
const TITLE_Y: float = 345.0
const TITLE_STEP: float = 168.0             # the title stands on two lines
const FIRST_LINE_Y: float = 838.0
const LINE_STEP: float = 160.0
const LINE_SCALE: float = 0.079             # px per letter unit, when the longest line fits on the paper
const RIGHT: float = 76.0                   # free paper behind the longest line
const SMALL_SCALE: float = 0.046
const SPACING: float = 0.93
const BAR: float = 78.0

var lines: Array[StringName] = []           # what you can choose, from top to bottom
var chosen: StringName = &""

var _black: Dictionary = {}                 # line -> 0..1
var _type_layer: Control
var _bar_layer: Control


func _init() -> void:
	size = FirstMinutePage.PAGE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var paper := TextureRect.new()
	paper.texture = PaperLook.surface("paper")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	paper.size = size
	add_child(paper)
	_type_layer = _layer(self, _draw_type)
	var ink := CanvasGroup.new()
	ink.fit_margin = 24.0
	ink.material = FirstMinutePage.ink(1.0)
	add_child(ink)
	_bar_layer = _layer(ink, _draw_bars)


## The words of a line, as they are typed.
func text_of(line: StringName) -> String:
	return _marked(line).replace("[", "").replace("]", "")


## What can still be read of a line. Black words are not there any more.
func read_now(line: StringName) -> String:
	var all: String = _marked(line)
	if covered(line) < 0.99 or not all.contains("["):
		return text_of(line)
	return (all.get_slice("[", 0).strip_edges() + " " + all.get_slice("]", 1).strip_edges()).strip_edges()


## With a saved game, the line speaks of a new game.
func _marked(line: StringName) -> String:
	match line:
		&"start":
			return tr("TITLE_NEW") if lines.has(&"continue") else tr("TITLE_START")
		&"continue":
			return tr("TITLE_CONTINUE")
		&"settings":
			return tr("TITLE_SETTINGS")
	return tr("TITLE_QUIT")


func set_lines(new_lines: Array[StringName]) -> void:
	lines = new_lines
	_black.clear()
	redraw()


func choose(line: StringName) -> void:
	chosen = line
	redraw()


## 0 = you can read it, 1 = black from end to end.
func covered(line: StringName) -> float:
	return float(_black.get(line, 0.0))


func cover(line: StringName, amount: float) -> void:
	_black[line] = amount
	redraw()


## All lines have one size. "Nobody started a new game." is long, so with a saved game they get a little smaller.
func line_scale() -> float:
	var out: float = LINE_SCALE
	for line: StringName in lines:
		out = minf(out, (size.x - LEFT - RIGHT) / StrokeLetters.width(text_of(line), 1.0, false, SPACING))
	return out


## The place of a line on the page.
func rect_of(line: StringName) -> Rect2:
	var y: float = FIRST_LINE_Y + lines.find(line) * LINE_STEP
	return Rect2(LEFT - 14.0, y - 84.0, StrokeLetters.width(text_of(line), line_scale(), false, SPACING) + 28.0, 116.0)


## The part for the pen. Empty when a line has none.
func word_rect(line: StringName) -> Rect2:
	var all: String = _marked(line)
	if not all.contains("["):
		return Rect2()
	var before: float = StrokeLetters.width(all.get_slice("[", 0), line_scale(), false, SPACING)
	var word: float = StrokeLetters.width(all.get_slice("[", 1).get_slice("]", 0), line_scale(), false, SPACING)
	var r: Rect2 = rect_of(line)
	return Rect2(LEFT + before - 6.0, r.position.y + 6.0, word + 12.0, r.size.y - 12.0)


## Where the pen is when it has drawn this much of its part. 0 = in front of it.
func pen_place(line: StringName, amount: float) -> Vector2:
	var r: Rect2 = word_rect(line)
	return Vector2(lerpf(r.position.x, r.end.x, amount), rect_of(line).position.y + 60.0)


## Where the pen waits: behind the last letter, so it never lies over a word.
func pen_rest(line: StringName) -> Vector2:
	return Vector2(rect_of(line).end.x + 40.0, rect_of(line).position.y + 49.0)


func redraw() -> void:
	for layer: Control in [_type_layer, _bar_layer]:
		if layer != null:
			layer.queue_redraw()
	changed.emit()


func _layer(parent: Node, painter: Callable) -> Control:
	var c := Control.new()
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(painter)
	parent.add_child(c)
	return c


func _draw_type() -> void:
	_type(tr("TITLE_BY"), Vector2(LEFT, 166.0), SMALL_SCALE, 4.4)
	var title: String = tr("TITLE_NAME")
	var cut: int = title.rfind(" ") + 1
	var big: float = (size.x - LEFT * 2.0) / StrokeLetters.width(title.left(cut).strip_edges(), 1.0, false, SPACING)
	_type(title.left(cut).strip_edges(), Vector2(LEFT, TITLE_Y), big, 13.5)
	_type(title.substr(cut), Vector2(LEFT, TITLE_Y + TITLE_STEP), big, 13.5)
	_type_layer.draw_rect(Rect2(LEFT, TITLE_Y + TITLE_STEP + 64.0, size.x - LEFT * 2.0, 5.0), FirstMinutePage.INK)
	for line: StringName in lines:
		var r: Rect2 = rect_of(line)
		_type(text_of(line), Vector2(LEFT, r.position.y + 84.0), line_scale(), 9.0)
		if line == chosen: # a red pencil line under your choice
			var y: float = r.end.y + 2.0
			var under := PackedVector2Array([Vector2(r.position.x + 6.0, y + 3.0), Vector2(lerpf(r.position.x, r.end.x, 0.4), y - 2.0), Vector2(r.end.x + 4.0, y + 1.0)])
			_type_layer.draw_polyline(under, Color(PaperLook.RED, 0.92), 8.0, true)


func _type(text: String, at: Vector2, scale_of_line: float, thick: float) -> void:
	if StrokeLetters.missing(text, false):
		_type_layer.draw_string(PaperLook.print_font(), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(800.0 * scale_of_line), FirstMinutePage.INK)
	else:
		StrokeLetters.type_line(_type_layer, text, at, scale_of_line, thick, Color(FirstMinutePage.INK, 0.93), SPACING)


func _draw_bars() -> void:
	var x: float = LEFT + StrokeLetters.width(tr("TITLE_BY"), SMALL_SCALE, false, SPACING) + 26.0
	FirstMinutePage.marker(_bar_layer, PackedVector2Array([Vector2(x, 153.0), Vector2(x + 300.0, 151.0)]), 44.0, FirstMinutePage.INK)
	for line: StringName in _black:
		if covered(line) > 0.0:
			FirstMinutePage.marker(_bar_layer, PackedVector2Array([pen_place(line, 0.0), pen_place(line, covered(line))]), BAR, FirstMinutePage.INK)
