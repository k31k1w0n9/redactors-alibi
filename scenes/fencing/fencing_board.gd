extends Control

## The score at the top: a lamp, the touches and the clock. Red is you, green is the other person, as on a real box.

const RED := Color(0.93, 0.16, 0.14)
const GREEN := Color(0.15, 0.85, 0.35)
const PAPER := Color(0.93, 0.94, 0.95)
const DARK := Color(0.055, 0.065, 0.08, 0.90)

var left: int = 0
var right: int = 0
var seconds: float = 180.0
var left_lamp: float = 0.0
var right_lamp: float = 0.0
var other_name: String = "Person A"
var note: String = "" # one short line under the board


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var middle: float = size.x * 0.5
	var box := Rect2(middle - 250.0, 22.0, 500.0, 92.0)
	draw_rect(box, DARK)
	_lamp(Rect2(box.position.x, box.position.y, 104.0, box.size.y), RED, left_lamp)
	_lamp(Rect2(box.end.x - 104.0, box.position.y, 104.0, box.size.y), GREEN, right_lamp)
	_middle_text(font, str(left), Vector2(middle - 100.0, 88.0), 58, PAPER)
	_middle_text(font, str(right), Vector2(middle + 100.0, 88.0), 58, PAPER)
	var s: int = maxi(0, ceili(seconds))
	_middle_text(font, "%d:%02d" % [s / 60, s % 60], Vector2(middle, 80.0), 30, Color(PAPER, 0.72))
	_middle_text(font, "You", Vector2(middle - 198.0, 142.0), 22, PAPER)
	_middle_text(font, other_name, Vector2(middle + 198.0, 142.0), 22, PAPER)
	if note != "":
		_middle_text(font, note, Vector2(middle, 146.0), 24, PAPER)


func _lamp(rect: Rect2, colour: Color, on: float) -> void:
	draw_rect(rect, colour.darkened(0.80).lerp(colour, on))
	if on > 0.01:
		for i: int in range(6):
			draw_rect(rect.grow(5.0 * float(i + 1)), Color(colour, 0.10 * on), false, 5.0)


func _middle_text(font: Font, text: String, at: Vector2, points: int, colour: Color) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	draw_string_outline(font, at - Vector2(w * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, 6, Color(0, 0, 0, 0.55))
	draw_string(font, at - Vector2(w * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, colour)
