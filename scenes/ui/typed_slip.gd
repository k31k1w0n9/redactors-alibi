class_name TypedSlip
extends Control

## A small paper slip with typed letters. A word in [ ] is drawn as a key of a typewriter.
## Every line that teaches a key looks like this, and so do Leah's notes. Do not use it for anything that nobody typed.

const CAP: float = 23.0                     # height of a capital letter in px
const SCALE: float = CAP / 560.0
const SPACING: float = 0.93
const THICK: float = 2.7
const PAD := Vector2(26.0, 17.0)
const PAPER := Color(0.885, 0.900, 0.905)
const ROW: float = 42.0                     # px from one row to the next

var text: String = "":
	set(value):
		value = value.replace("\\n", "\n")
		if value != text:
			text = value
			_measure()

var _parts: Array[Dictionary] = []          # {"text", "is_key", "x", "y", "width"}, y = the middle of its row


## Puts the middle of the slip at a place on the screen.
func put_at(middle: Vector2) -> void:
	position = (middle - size * 0.5).round()


## The words without the key brackets.
static func plain(line: String) -> String:
	return line.replace("[", " ").replace("]", " ").strip_edges()


func _measure() -> void:
	_parts.clear()
	var rows: PackedStringArray = text.split("\n")
	var widest: float = 0.0
	for i: int in range(rows.size()):
		widest = maxf(widest, _measure_row(rows[i], (CAP + PAD.y * 2.0 + 8.0) * 0.5 + ROW * i))
	custom_minimum_size = Vector2(widest + PAD.x, CAP + PAD.y * 2.0 + 8.0 + ROW * (rows.size() - 1)) # first this one, or the slip cannot get smaller
	size = custom_minimum_size
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


## Returns where the row ends.
func _measure_row(rest: String, y: float) -> float:
	var x: float = PAD.x
	while rest != "":
		var is_key: bool = rest.begins_with("[") and rest.contains("]")
		var end: int = rest.find("]") if is_key else rest.find("[")
		var part: String = rest.substr(1, end - 1) if is_key else (rest if end < 0 else rest.left(end))
		rest = rest.substr(end + 1) if is_key else rest.substr(part.length())
		var w: float = _width(part)
		if is_key:
			w = maxf(w + 24.0, CAP + 24.0)
		_parts.append({"text": part, "is_key": is_key, "x": x, "y": y, "width": w})
		x += w + (8.0 if is_key and rest.begins_with("[") else (2.0 if is_key else 0.0))
	return x


static func _width(part: String) -> float:
	if StrokeLetters.missing(part, false):
		return ThemeDB.fallback_font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	return StrokeLetters.width(part, SCALE, false, SPACING)


func _draw() -> void:
	if text == "":
		return
	draw_style_box(PaperLook.sheet_box(PAPER, 10), Rect2(Vector2.ZERO, size))
	for p: Dictionary in _parts:
		var line_y: float = p["y"] + CAP * 0.5
		var x: float = p["x"]
		if p["is_key"]:
			var key := Rect2(x, p["y"] - (CAP + 22.0) * 0.5, p["width"], CAP + 22.0)
			var cap := PaperLook.sheet_box(Color(0.105, 0.150, 0.195), 3, Color(0.52, 0.58, 0.62), 3)
			cap.set_corner_radius_all(int(key.size.y * 0.5))
			draw_style_box(cap, key)
			_type(p["text"], Vector2(x + (key.size.x - _width(p["text"])) * 0.5, line_y), Color(0.93, 0.95, 0.96))
		else:
			_type(p["text"], Vector2(x, line_y), PaperLook.INK)


func _type(part: String, at: Vector2, color: Color) -> void:
	if StrokeLetters.missing(part, false):
		draw_string(ThemeDB.fallback_font, at, part, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, color)
	else:
		StrokeLetters.type_line(self, part, at, SCALE, THICK, color, SPACING)
