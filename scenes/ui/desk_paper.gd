class_name DeskPaper
extends Control

## Small things with letters on them: the badge, police reports and their photos, notes, and Victor's list.
## DeskPaper3D takes a picture of one and puts it into the room.

## The two reports have the shape of American letter paper, 8 1/2 x 11 inches. Everything else is a card, a photo or a small pad.
const SIZES: Dictionary = {
	&"badge": Vector2(1000, 640), &"notes": Vector2(1080, 600), &"list": Vector2(760, 980),
	&"report_1": Vector2(980, 1268), &"report_2": Vector2(980, 1268), &"photo_1": Vector2(744, 600), &"photo_2": Vector2(744, 600),
	&"victors_note": Vector2(1080, 600), &"stamp": Vector2(700, 300), &"box_note": Vector2(800, 620), &"calendar": Vector2(760, 960),
}
const CALENDAR_DAY: float = 48.0            # how high the numbers of the calendar are. You read them from the other side of the desk
const PHOTOS: Dictionary = {&"photo_1": &"report_window", &"photo_2": &"P-01"}

var _picture: Texture2D                     # held here, or it is gone before the paper is drawn
const PENCIL := Color(0.215, 0.230, 0.250, 0.86)

var kind: StringName = &"badge"
var typed: Dictionary = {}                  # every typed line -> where it stands, for the checks


static func words(of_kind: StringName) -> PackedStringArray:
	var keys: Array = {
		&"badge": ["BADGE_JOB", "BADGE_NAME", "BADGE_NUMBER", "BADGE_OFFICE"], &"notes": ["NOTES_TODAY"], &"list": ["LIST_LINE", "LIST_PENCIL"],
		&"report_1": ["REPORT_HEAD", "REPORT_1"], &"report_2": ["REPORT_HEAD", "REPORT_2", "REPORT_CLOSED"],
		&"victors_note": ["VICTORS_NOTE"], &"stamp": ["STAMP_FALSE"], &"box_note": ["POST_BOX_NOTE"], &"calendar": ["CALENDAR"],
	}.get(of_kind, [])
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
		&"notes":
			_draw_note()
		&"report_1", &"report_2":
			_draw_report()
		&"photo_1", &"photo_2":
			_draw_photo()
		&"victors_note":
			_draw_victors_note()
		&"stamp":
			_draw_stamp(words(kind)[0], Rect2(Vector2(20, 20), size - Vector2(40, 40)), 168)
		&"list":
			_draw_list()
		&"box_note":
			_draw_box_note()
		&"calendar":
			_draw_calendar()


func _type(text: String, at: Vector2, cap: float, color: Color, spacing: float = 0.95) -> void:
	StrokeLetters.type_line(self, text, at, cap / 560.0, cap * 0.115, color, spacing)
	typed[text] = Rect2(at - Vector2(0.0, cap), Vector2(StrokeLetters.width(text, cap / 560.0, false, spacing), cap))


func _draw_badge() -> void:
	var w: PackedStringArray = words(&"badge")
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.800, 0.850, 0.885))
	draw_rect(Rect2(0, 0, size.x, 132), Color(0.070, 0.118, 0.168))
	draw_rect(Rect2(0, 132, size.x, 16), Color(0.690, 0.040, 0.066))
	_type(w[0], Vector2(56, 88), 50, Color(0.900, 0.930, 0.950), 1.08)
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
	var y: float = 210.0 # the department, and under it the house
	for line: String in w.slice(3):
		_type(line, Vector2(404, y), 31, Color(0.12, 0.18, 0.25), 0.93)
		y += 47.0
	_type(w[1], Vector2(404, 424), 62, PaperLook.INK, 0.90)
	draw_line(Vector2(404, 454), Vector2(944, 454), Color(0.36, 0.44, 0.52), 4.0)
	_type(w[2], Vector2(404, 566), 82, Color(0.660, 0.040, 0.066), 1.0)


func _draw_note() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.880, 0.895, 0.900))
	var y: float = 132.0
	for line: String in words(kind):
		_type(line, Vector2(70, y), 46.0, PaperLook.INK, 0.92)
		y += 146.0


## A police report: a printed head, then what the police typed.
func _draw_report() -> void:
	var w: PackedStringArray = words(kind)
	var closed: String = w[-1] if kind == &"report_2" else ""
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.760, 0.782, 0.800))
	draw_string(PaperLook.print_font(), Vector2(70, 128), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 62, PaperLook.INK)
	draw_rect(Rect2(70, 158, size.x - 140, 7), PaperLook.INK)
	var y: float = 290.0
	for i: int in range(1, w.size() - (1 if closed != "" else 0)):
		_type(w[i], Vector2(70, y), 34.0, Color(0.012, 0.022, 0.050), 0.93)
		_type(w[i], Vector2(71.2, y), 34.0, Color(0.012, 0.022, 0.050), 0.93) # a fresh ribbon
		draw_line(Vector2(70, y + 30), Vector2(size.x - 70, y + 30), Color(0.42, 0.50, 0.58, 0.55), 2.5)
		y += 104.0
	if closed != "":
		draw_set_transform(Vector2(330, 1148), deg_to_rad(-6.0))
		_draw_stamp(closed, Rect2(-250, -72, 500, 138), 92)
		draw_set_transform(Vector2.ZERO)
		for s: Dictionary in StrokeLetters.write(String(TranslationServer.translate("REPORT_SIGNED")), Vector2(612, 1168), 0.085, true, 1.0, 0.30):
			StrokeLetters.draw_stroke(self, s, 5.5, Color(0.10, 0.14, 0.30), true)


## Red rubber letters in a frame. The ink is not even.
func _draw_stamp(text: String, frame: Rect2, font_size: int) -> void:
	var red := Color(0.62, 0.020, 0.045)
	draw_rect(frame, red, false, font_size * 0.085)
	var font: Font = PaperLook.print_font()
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(frame.get_center().x - wide * 0.5, frame.get_center().y + font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, red)


func _draw_photo() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.780, 0.795, 0.810))
	_picture = PaperLook.photo(PHOTOS[kind])
	if _picture != null:
		draw_texture_rect(_picture, Rect2(Vector2(36, 36), Vector2(672, 504)), false)


## In pencil. Victor's letters stand almost straight, Hale's lean.
func _draw_victors_note() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.862, 0.880, 0.872))
	for i: int in range(6):
		draw_line(Vector2(0, 118 + i * 92), Vector2(size.x, 118 + i * 92), Color(0.45, 0.58, 0.68, 0.40), 2.5)
	var y: float = 118.0
	for line: String in words(kind):
		for s: Dictionary in StrokeLetters.write(line, Vector2(64, y), 0.128, true, 1.0, StrokeLetters.VICTOR):
			StrokeLetters.draw_stroke(self, s, 7.4, PENCIL, true)
		y += 138.0


## Only the lower part looks out of the folder.
func _draw_list() -> void:
	var w: PackedStringArray = words(&"list")
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.850, 0.870, 0.885))
	for i: int in range(7): # the lines above are inside the folder
		draw_line(Vector2(70, 96 + i * 92), Vector2(70 + 400 + (i * 137) % 180, 96 + i * 92), Color(0.40, 0.46, 0.53), 6.0)
	_type(w[0], Vector2(70, 806), 54, PaperLook.INK, 0.90)
	for s: Dictionary in StrokeLetters.write(w[1], Vector2(330, 912), 0.105, true, 1.0, StrokeLetters.VICTOR):
		StrokeLetters.draw_stroke(self, s, 7.5, PENCIL, true)


## Novak's note at the post box without a name: a blue pen on a page of a small pad, with a piece of tape.
func _draw_box_note() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.800, 0.795, 0.690))
	var y: float = 196.0
	for line: String in words(kind):
		for s: Dictionary in StrokeLetters.write(line, Vector2(66, y), 0.176, true, 1.0, 0.06):
			StrokeLetters.draw_stroke(self, s, 11.5, WrittenCards.PEN_INK, true)
		y += 172.0
	draw_rect(Rect2(290, 0, 220, 52), Color(0.86, 0.85, 0.76, 0.85))


## A page of a wall calendar: 1, 2, 4, 5. Every day stands under its weekday, so the place of the third day is free. No year, and nobody speaks about it.
func _draw_calendar() -> void:
	var rows: PackedStringArray = words(kind)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.815, 0.840, 0.850))
	draw_rect(Rect2(0, 0, size.x, 236), Color(0.085, 0.140, 0.195))
	draw_rect(Rect2(0, 0, size.x, 26), Color(0.42, 0.47, 0.51)) # the metal strip that holds the pages
	draw_circle(Vector2(size.x * 0.5, 13), 8.0, Color(0.03, 0.04, 0.05), true, -1.0, true) # the nail
	var ink := Color(0.090, 0.115, 0.150)
	var red := Color(0.640, 0.075, 0.090)
	var cap: float = 92.0
	_type(rows[0], Vector2((size.x - StrokeLetters.width(rows[0], cap / 560.0, false, 1.05)) * 0.5, 176), cap, Color(0.880, 0.905, 0.920), 1.05)
	var step := Vector2((size.x - 56.0) / 7.0, 104.0)
	var column: Callable = func(text: String, day: int, y: float, high: float, color: Color) -> void:
		var wide: float = StrokeLetters.width(text, high / 560.0, false, 0.80)
		_type(text, Vector2(28.0 + step.x * (day + 0.5) - wide * 0.5, y), high, color, 0.80) # close together, or 10 and 11 touch
	var week: PackedStringArray = rows[1].split(" ")
	for i: int in range(7):
		column.call(week[i], i, 306.0, 30.0, red if i == 0 else ink.lerp(Color(0.8, 0.8, 0.8), 0.25))
	draw_rect(Rect2(40, 326, size.x - 80, 3), Color(0.45, 0.50, 0.54))
	for r: int in range(2, rows.size()):
		for word: String in rows[r].split(" "):
			var day: int = (int(word) + 1) % 7 # the first day of this month is a Tuesday
			column.call(word, day, 402.0 + step.y * (r - 2), CALENDAR_DAY, red if day == 0 else ink)
