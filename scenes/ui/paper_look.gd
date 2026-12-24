class_name PaperLook
extends RefCounted

## The shared look of the case book and the pin board: paper, pen, print, photos, tape and red string.
## All pictures in assets/ui are original: photos taken inside this game, and small models made for it.

const STAGE := Vector2(1920.0, 1080.0)
const INK := Color(0.060, 0.082, 0.112)
const FAINT := Color(0.31, 0.38, 0.46)
const PEN := Color(0.075, 0.205, 0.470)
const RED := Color(0.720, 0.035, 0.065)
const PAPER := Color(0.875, 0.900, 0.925)


static func photo(id: StringName) -> Texture2D:
	return _picture("res://assets/ui/photos/%s.png" % id)


static func surface(id: String) -> Texture2D:
	return _picture("res://assets/ui/%s.png" % id)


static func _picture(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Slanted letters: what the player writes.
static func pen_font() -> Font:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_transform = Transform2D(Vector2(1.0, 0.24), Vector2(0.0, 1.0), Vector2.ZERO)
	f.variation_embolden = 0.15
	return f


## Strong upright letters: what is printed, so it is certain.
static func print_font() -> Font:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = 0.75
	f.spacing_glyph = 1
	return f


static func label(text: String, font_size: int, color: Color = INK, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if font != null:
		l.add_theme_font_override("font", font)
	return l


## A photo with a white border, a soft shadow and a piece of tape.
static func taped_photo(texture: Texture2D, photo_size: Vector2, turn_degrees: float, border: float = 12.0) -> Control:
	var frame := Panel.new()
	frame.size = photo_size + Vector2(border, border) * 2.0
	frame.pivot_offset = frame.size * 0.5
	frame.rotation_degrees = turn_degrees
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", sheet_box(Color(0.93, 0.945, 0.96), 9))
	var pic := TextureRect.new()
	pic.texture = texture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.position = Vector2(border, border)
	pic.size = photo_size
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(pic)
	frame.add_child(soft_edge(Rect2(pic.position, pic.size), Color(0.93, 0.945, 0.96)))
	var tape := ColorRect.new()
	tape.color = Color(0.62, 0.70, 0.78, 0.55)
	tape.size = Vector2(minf(110.0, photo_size.x * 0.42), 30.0)
	tape.position = Vector2((frame.size.x - tape.size.x) * 0.5, -15.0)
	tape.pivot_offset = tape.size * 0.5
	tape.rotation_degrees = -turn_degrees - 2.0
	tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(tape)
	return frame


## Hides the steps on the edge of a turned photo under a thin smooth line.
static func soft_edge(around: Rect2, color: Color) -> Control:
	var line := Panel.new()
	line.position = around.position - Vector2(2.0, 2.0)
	line.size = around.size + Vector2(4.0, 4.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := sheet_box(Color.TRANSPARENT, 0, color, 4)
	sb.draw_center = false
	sb.set_corner_radius_all(1) # Godot only smooths the edge of a box with round corners
	line.add_theme_stylebox_override("panel", sb)
	return line


static func sheet_box(color: Color, shadow: int, border: Color = Color.TRANSPARENT, border_width: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(2)
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.shadow_color = Color(0.0, 0.01, 0.025, 0.5)
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(shadow * 0.45, shadow * 0.7)
	sb.anti_aliasing = true
	return sb


## Keeps a 1920 x 1080 stage in the middle of any window, as large as it fits.
static func fit_stage(stage: Control, window: Vector2) -> void:
	var s: float = minf(window.x / STAGE.x, window.y / STAGE.y)
	stage.size = STAGE
	stage.scale = Vector2(s, s)
	stage.position = (window - STAGE * s) * 0.5
