class_name DeskPaper
extends Control

## Small things with letters on them: the badge, two notes that Leah typed, and Victor's list.
## DeskPaper3D takes a picture of one and puts it into the room.

const SIZES: Dictionary = {
	&"badge": Vector2(1000, 640), &"badge_slip": Vector2(900, 470), &"notes": Vector2(1080, 600), &"list": Vector2(760, 980),
}
const PENCIL := Color(0.215, 0.230, 0.250, 0.86)

var kind: StringName = &"badge"


static func words(of_kind: StringName) -> PackedStringArray:
	var keys: Array = {
		&"badge": ["BADGE_JOB", "BADGE_NAME", "BADGE_NUMBER", "BADGE_ROOM"], &"badge_slip": ["BADGE_SLIP"],
		&"notes": ["NOTES_TODAY"], &"list": ["LIST_LINE", "LIST_PENCIL"],
	}[of_kind]
	var out := PackedStringArray()
	for key: String in keys:
		out.append_array(String(TranslationServer.translate(key)).replace("\\n", "\n").split("\n"))
	return out


func _init(of_kind: StringName = &"badge") -> void:
	kind = of_kind
	size = SIZES[kind]


func _draw() -> void:
	match kind:
		&"badge":
			_draw_badge()
		&"badge_slip", &"notes":
			_draw_note()
		&"list":
			_draw_list()


func _type(text: String, at: Vector2, cap: float, color: Color, spacing: float = 0.95) -> void:
	StrokeLetters.type_line(self, text, at, cap / 560.0, cap * 0.115, color, spacing)


func _draw_badge() -> void:
	var w: PackedStringArray = words(&"badge")
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.800, 0.850, 0.885))
	draw_rect(Rect2(0, 0, size.x, 132), Color(0.070, 0.118, 0.168))
	draw_rect(Rect2(0, 132, size.x, 16), Color(0.690, 0.040, 0.066))
	_type(w[0], Vector2(56, 92), 58, Color(0.900, 0.930, 0.950), 1.12)
	draw_rect(Rect2(840, 46, 104, 34), Color(0.02, 0.03, 0.045)) # the hole for the clip
	# the photo: a head and shoulders against the light. Nobody has seen this face yet
	var photo := Rect2(56, 196, 292, 372)
	draw_rect(photo.grow(8.0), Color(0.930, 0.945, 0.955))
	draw_rect(photo, Color(0.560, 0.660, 0.730))
	var dark := Color(0.105, 0.150, 0.200)
	draw_circle(photo.position + Vector2(146, 146), 74.0, dark, true, -1.0, true)
	draw_rect(Rect2(photo.position + Vector2(112, 190), Vector2(68, 60)), dark)
	var body := PackedVector2Array([Vector2(30, 372), Vector2(38, 318), Vector2(66, 280), Vector2(114, 256), Vector2(178, 256), Vector2(226, 280), Vector2(254, 318), Vector2(262, 372)])
	for i: int in range(body.size()):
		body[i] += photo.position
	draw_colored_polygon(body, dark)
	draw_polyline(body, dark, 3.0, true)
	_type(w[1], Vector2(404, 300), 76, PaperLook.INK, 0.90)
	draw_line(Vector2(404, 340), Vector2(944, 340), Color(0.36, 0.44, 0.52), 4.0)
	_type(w[2], Vector2(404, 468), 92, Color(0.660, 0.040, 0.066), 1.0)
	_type(w[3], Vector2(404, 566), 48, PaperLook.INK, 0.95)


func _draw_note() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.880, 0.895, 0.900))
	var cap: float = 46.0 if kind == &"notes" else 50.0
	var y: float = 132.0
	for line: String in words(kind):
		_type(line, Vector2(70, y), cap, PaperLook.INK, 0.92)
		y += 118.0 if kind == &"badge_slip" else 146.0


## Only the lower part looks out of the folder.
func _draw_list() -> void:
	var w: PackedStringArray = words(&"list")
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.850, 0.870, 0.885))
	for i: int in range(7): # the lines above are inside the folder
		draw_line(Vector2(70, 96 + i * 92), Vector2(70 + 400 + (i * 137) % 180, 96 + i * 92), Color(0.40, 0.46, 0.53), 6.0)
	_type(w[0], Vector2(70, 806), 54, PaperLook.INK, 0.90)
	for s: Dictionary in StrokeLetters.write(w[1], Vector2(330, 912), 0.105, true):
		StrokeLetters.draw_stroke(self, s, 7.5, PENCIL, true)
