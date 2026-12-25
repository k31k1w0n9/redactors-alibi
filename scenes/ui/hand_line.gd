class_name HandLine
extends Control

## One line of Hale's handwriting on the dark, that writes itself. This is what Hale thinks, not what stands on a paper.
## Typed lines come from somebody else. Do not mix the two.

const SCALE: float = 0.098                  # px per letter unit
const THICK: float = 5.2
const LIFT: float = 26.0
const PALE := Color(0.800, 0.880, 0.930)
const SPEED: float = 1500.0                 # px of ink per second

var text: String = ""
var written: float = 0.0                    # 0..1

var _ink: HandInk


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


static func seconds_for(line: String) -> float:
	return StrokeLetters.length(StrokeLetters.write(line, Vector2.ZERO, SCALE, true), LIFT) / SPEED


func _begin(line: String) -> void:
	text = line
	written = 0.0
	modulate.a = 1.0
	_place()


func _write(k: float) -> void:
	written = k
	AudioManager.set_loop(&"pen", 0.35 if k < 1.0 else 0.0, 1.5)
	queue_redraw()


## In the middle of this control.
func _place() -> void:
	_ink = HandInk.of(StrokeLetters.write(text, Vector2((size.x - StrokeLetters.width(text, SCALE, true)) * 0.5, size.y * 0.5 + 24.0), SCALE, true), THICK, LIFT)
	queue_redraw()


func _draw() -> void:
	if _ink != null:
		_ink.draw(self, written, PALE)
