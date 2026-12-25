class_name HandLine
extends Control

## One thought of Hale in handwriting on the dark, that writes itself: one row, or two under each other. This is what Hale thinks, not what stands on a paper.
## Typed lines come from somebody else. Do not mix the two.

const SCALE: float = 0.098                  # px per letter unit
const THICK: float = 5.2
const LIFT: float = 26.0
const ROW: float = 88.0                     # px from one row to the next
const PALE := Color(0.800, 0.880, 0.930)
const SPEED: float = 1500.0                 # px of ink per second
const SPEED_TWO_ROWS: float = 2100.0        # nobody wants to wait for a long thought

var text: String = ""
var written: float = 0.0                    # 0..1
var shade: float = 0.0                      # how dark it gets behind the words. Pale words over white papers cannot be read

var _ink: HandInk
var _dark: GradientTexture2D                # kept, or it is gone before it is drawn


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_place)


## Writes one line, then waits. The pen can be heard.
func write_on(t: Tween, line: String) -> void:
	t.tween_callback(_begin.bind(line))
	t.tween_method(_write, 0.0, 1.0, seconds_for(line)).set_trans(Tween.TRANS_LINEAR)
	t.tween_callback(func() -> void: AudioManager.set_loop(&"pen", 0.0))


func clear() -> void:
	text = ""
	written = 0.0
	_ink = null
	AudioManager.set_loop(&"pen", 0.0)
	queue_redraw()


static func rows_of(line: String) -> PackedStringArray:
	return line.replace("\\n", "\n").split("\n")


static func seconds_for(line: String) -> float:
	var long: float = 0.0
	for row: String in rows_of(line):
		long += StrokeLetters.length(StrokeLetters.write(row, Vector2.ZERO, SCALE, true), LIFT)
	return long / (SPEED if rows_of(line).size() == 1 else SPEED_TWO_ROWS)


## All strokes of a thought, in the middle of this control. The last row always stands at the same height.
func strokes_of(line: String) -> Array:
	var out: Array = []
	var rows: PackedStringArray = rows_of(line)
	for i: int in range(rows.size()):
		var at := Vector2((size.x - StrokeLetters.width(rows[i], SCALE, true)) * 0.5, size.y * 0.5 + 24.0 - ROW * (rows.size() - 1 - i))
		out.append_array(StrokeLetters.write(rows[i], at, SCALE, true))
	return out


## How dark it is behind the words now.
func darkness() -> float:
	return shade * minf(written * 5.0, 1.0) * modulate.a if text != "" else 0.0


func _begin(line: String) -> void:
	text = "\n".join(rows_of(line))
	written = 0.0
	modulate.a = 1.0
	_place()


func _write(k: float) -> void:
	written = k
	AudioManager.set_loop(&"pen", 0.35 if k < 1.0 else 0.0, 1.5)
	queue_redraw()


func _place() -> void:
	_ink = HandInk.of(strokes_of(text), THICK, LIFT)
	queue_redraw()


func _draw() -> void:
	if shade > 0.0 and text != "":
		if _dark == null:
			var g := Gradient.new()
			g.set_color(0, Color(0.0, 0.01, 0.02, 0.0))
			g.set_color(1, Color(0.0, 0.01, 0.02, 1.0))
			g.add_point(0.42, Color(0.0, 0.01, 0.02, 0.86))
			_dark = GradientTexture2D.new()
			_dark.gradient = g
			_dark.fill_from = Vector2(0.0, 0.0)
			_dark.fill_to = Vector2(0.0, 1.0)
		var rows: int = rows_of(text).size()
		var top: float = size.y * 0.5 - 100.0 - ROW * (rows - 1)
		draw_texture_rect(_dark, Rect2(0.0, top, size.x, size.y + 170.0 - top), false, Color(1.0, 1.0, 1.0, shade * minf(written * 5.0, 1.0)))
	if _ink != null:
		_ink.draw(self, written, PALE)
