class_name WarrantMeter
extends Control

## Four-part warrant bar for the interview. Lost parts are crimson with a crack, like target picture 3.

var current: int = 4
var maximum: int = 4


func _init() -> void:
	custom_minimum_size = Vector2(300.0, 34.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_value(now: int, top: int) -> void:
	current = now
	maximum = maxi(1, top)
	queue_redraw()


func _draw() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.039, 0.063, 0.090)
	frame.border_color = Color(0.478, 0.627, 0.722)
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(5)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	var gap: float = 3.0
	var w: float = (size.x - 10.0 - gap * float(maximum - 1)) / float(maximum)
	for i: int in range(maximum):
		var r := Rect2(5.0 + float(i) * (w + gap), 5.0, w, size.y - 10.0)
		if i < current:
			draw_rect(r, Color(0.439, 0.584, 0.678))
			continue
		draw_rect(r, Color(0.780, 0.063, 0.094))
		var dark := Color(0.12, 0.02, 0.03)
		var c: Vector2 = r.position + r.size * Vector2(0.52, 0.45)
		for arm: PackedVector2Array in [
			PackedVector2Array([Vector2(-0.52, -0.05), Vector2(-0.28, 0.12), Vector2(-0.12, -0.10), Vector2.ZERO]),
			PackedVector2Array([Vector2.ZERO, Vector2(0.14, 0.14), Vector2(0.30, -0.08), Vector2(0.48, 0.06)]),
			PackedVector2Array([Vector2.ZERO, Vector2(0.05, -0.30), Vector2(0.16, -0.45)]),
			PackedVector2Array([Vector2(-0.12, -0.10), Vector2(-0.16, 0.35), Vector2(-0.10, 0.55)]),
			PackedVector2Array([Vector2(0.14, 0.14), Vector2(0.12, 0.55)]),
		]:
			var pts := PackedVector2Array()
			for v: Vector2 in arm:
				pts.append(c + v * r.size)
			draw_polyline(pts, dark, 2.0, true)
