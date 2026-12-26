class_name ClubTalk
extends Control

## The words in the club: who speaks and what, Hale's own handwriting, the small [E], and the dark between two places.
## It looks like the talk at your own desk (scenes/ui/morning_desk.gd). It only shows things. ClubVisit says what comes when.

const DARK := Color(0.0, 0.01, 0.02)

var thought: HandLine # what Hale thinks

var _shade: TextureRect
var _name: Label
var _text: Label
var _ask: TypedSlip
var _black: ColorRect
var _mask: ColorRect # the wire of your own mask, when it comes down in front of your eyes
var _writing: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mask = ColorRect.new()
	_mask.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wire := ShaderMaterial.new()
	wire.shader = load("res://scenes/club/club_mask_view.gdshader") as Shader
	_mask.material = wire
	_mask.visible = false
	add_child(_mask)
	_shade = TextureRect.new() # a soft dark edge behind the words
	var g := Gradient.new()
	g.set_color(0, Color(DARK, 0.0))
	g.set_color(1, Color(DARK, 0.90))
	g.add_point(0.40, Color(DARK, 0.74))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.0, 0.0)
	t.fill_to = Vector2(0.0, 1.0)
	_shade.texture = t
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_shade.offset_top = -300.0
	add_child(_shade)
	_name = _words(24, Color(1.0, 0.56, 0.52), -222.0, -184.0)
	_text = _words(36, Color(0.945, 0.960, 0.975), -178.0, -122.0)
	thought = HandLine.new()
	thought.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	thought.offset_top = -246.0
	thought.offset_bottom = -126.0
	add_child(thought)
	_ask = TypedSlip.new()
	add_child(_ask)
	_black = ColorRect.new()
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.color = Color(0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	resized.connect(_place)
	quiet()


func _words(font_size: int, color: Color, top: float, bottom: float) -> Label:
	var l: Label = PaperLook.label("", font_size, color)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = top
	l.offset_bottom = bottom
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(DARK, 0.85))
	l.add_theme_constant_override("outline_size", 10)
	add_child(l)
	return l


## Nobody speaks and nobody thinks.
func quiet() -> void:
	if _writing != null and _writing.is_valid():
		_writing.kill()
	_name.text = ""
	_text.text = ""
	thought.clear()
	ask("")
	_place()


## Somebody speaks. "then" comes when the whole line stands there.
func say(who: String, what: String, then: Callable) -> void:
	quiet()
	_name.text = who
	_text.text = what
	_place()
	_writing = create_tween()
	_writing.tween_property(_text, "visible_ratio", 1.0, 0.35 + what.length() * 0.028).from(0.0)
	_writing.tween_callback(then)


## Hale's own words, by hand.
func think(what: String, then: Callable) -> void:
	quiet()
	_writing = create_tween()
	thought.write_on(_writing, what)
	_writing.tween_interval(0.2)
	_writing.tween_callback(then)
	_shade.visible = true


## Is a line still being written? Then hurry_up() shows all of it.
func is_writing() -> bool:
	return _writing != null and _writing.is_running()


func hurry_up() -> void:
	if is_writing():
		_writing.custom_step(30.0)


func ask(line: String) -> void:
	_ask.visible = line != ""
	if line != "":
		_ask.text = line
	_place()


## 0 = you see the room, 1 = black.
func set_dark(amount: float) -> void:
	_black.color.a = amount
	_black.visible = amount > 0.0


func darkness() -> float:
	return _black.color.a


## 0 = the mask is off, 1 = it is in front of your whole view.
func set_mask(amount: float) -> void:
	_mask.visible = amount > 0.0
	(_mask.material as ShaderMaterial).set_shader_parameter("down", amount)


func set_waiting(is_paused: bool) -> void:
	if _writing != null and _writing.is_valid():
		if is_paused:
			_writing.pause()
			AudioManager.set_loop(&"pen", 0.0)
		else:
			_writing.play()


func speaker() -> String:
	return _name.text


func line_text() -> String:
	return _text.text if _text.text != "" else thought.text


func _place() -> void:
	_shade.visible = _text.text != "" or thought.text != ""
	_ask.put_at(Vector2(size.x * 0.5, size.y - 78.0))
