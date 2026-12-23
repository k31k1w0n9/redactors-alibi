class_name SlantCard
extends MarginContainer

## Flat card with one slanted side and a hard drop shadow, drawn like the talk cards in target picture 3.

var fill: Color = Color(0.863, 0.890, 0.918)
var line: Color = Color(0.043, 0.067, 0.094)
var line_width: float = 4.0
var shadow: Color = Color(0.031, 0.051, 0.075, 0.96)
var shadow_offset: Vector2 = Vector2(11.0, 11.0)
var slant_left: float = 0.0
var slant_right: float = 26.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func shape() -> PackedVector2Array:
	return PackedVector2Array([Vector2(slant_left, 0.0), Vector2(size.x, 0.0), Vector2(size.x - slant_right, size.y), Vector2(0.0, size.y)])


func _draw() -> void:
	var p: PackedVector2Array = shape()
	if shadow.a > 0.0:
		var s := PackedVector2Array()
		for v: Vector2 in p:
			s.append(v + shadow_offset)
		draw_colored_polygon(s, shadow)
	draw_colored_polygon(p, fill)
	if line_width > 0.0:
		var closed: PackedVector2Array = p.duplicate()
		closed.append(p[0])
		closed.append(p[1])
		draw_polyline(closed, line, line_width, true)
