class_name MorningDesk3D
extends Node3D

## Your own desk on Wednesday morning, seen from your chair: your badge and the black pen, a police report, the stamp,
## phone, clock and lamp, and Leah on the other side.
## Built after the first minute and removed before Office 304 starts.

const PROPS: String = "res://assets/environment/props/"
const TOP: float = 0.7465                   # the top of the desk
const LEAH_AT := Vector3(0.02, 0.0, -1.02)
const FIRST_AT := Vector3(-0.055, TOP + 0.0012, 0.045)
const PRINT_AT := FIRST_AT + Vector3(-0.006, 0.0010, 0.066)
const PHOTO_AT := Vector3(0.182, 0.0020, 0.012)
const CASE_AT := Vector3(-0.055, TOP + 0.0016, 0.060)
const NOTE_AT := Vector3(0.105, TOP + 0.0060, 0.118)

## One table for the light. Change a number here, nothing else.
const LOOK: Dictionary = {
	"window_energy": 7.5, "window_color": Color(0.66, 0.82, 0.96), "pane": 1.9, "pane_color": Color(0.60, 0.76, 0.90),
	"face_energy": 3.3, "face_color": Color(0.96, 0.95, 0.92), "desk_energy": 1.5, "desk_color": Color(0.80, 0.89, 0.98),
	"back_energy": 1.9, "back_color": Color(0.74, 0.84, 0.92), "rim_energy": 2.4,
	"lamp_energy": 0.55, "lamp_color": Color(1.0, 0.16, 0.09), "shade_glow": 0.75,
	"ambient": 0.55, "ambient_color": Color(0.56, 0.66, 0.75), "exposure": 1.0, "contrast": 1.10, "saturation": 0.97,
}

## Where you look: eye, then tilt (degrees).
const EYE: Dictionary = {
	&"phone": [Vector3(0.12, 1.13, 0.80), Vector3(-25.0, -11.0, 0.0)],
	&"call": [Vector3(0.06, 1.17, 0.80), Vector3(-15.0, -2.0, 0.0)],
	&"clock": [Vector3(-0.185, 0.885, 0.215), Vector3(-11.5, 7.0, 0.0)],
	&"badge": [Vector3(0.235, 1.035, 0.395), Vector3(-55.0, 0.0, 0.0)],
	&"report": [Vector3(0.030, 1.172, 0.262), Vector3(-66.0, 0.0, 0.0)],
	&"case": [Vector3(0.022, 1.222, 0.322), Vector3(-66.0, 0.0, 0.0)],
	&"note": [Vector3(0.185, 1.110, 0.360), Vector3(-60.0, 0.0, 0.0)],
	&"leah": [Vector3(0.00, 1.24, 0.80), Vector3(3.2, 0.0, 0.0)],
	&"leah_near": [Vector3(0.00, 1.355, 0.22), Vector3(1.0, 0.0, 0.0)],
	&"book": [Vector3(0.00, 1.20, 0.455), Vector3(-55.0, 0.0, 0.0)],
}

var look: Dictionary = LOOK                 # TitleDesk3D brings its own light
var camera: Camera3D

var _eye_at := Transform3D()
var _time: float = 0.0
var _handset: Node3D
var _phone: Node3D
var _handset_home := Vector3.ZERO
var _is_ringing: bool = false
var _leah: Node3D
var _face: MeshInstance3D
var _skeleton: Skeleton3D
var _next_blink: float = 1.6
var _blink: float = -1.0
var _talk: float = 0.0
var _talk_for: float = 0.0
var _smile: float = 0.0
var _smile_to: float = 0.0
var _mug: Node3D
var _steam: MeshInstance3D
var _badge: Node3D
var _badge_home := Transform3D()
var _pen: Node3D
var _first: Node3D                          # the small report, with its photo
var _case: Node3D                           # the report about Victor, with its photo
var _note: Node3D
var _stamp: Node3D
var _print: DeskPaper3D
var _book: Node3D
var _hours: Label3D
var _minutes: Label3D
var _shown_minutes: int = 4
var _desk_light: SpotLight3D


func _ready() -> void:
	_build_room()
	_build_desk()
	_build_things()
	_build_leah()
	_build_light()
	camera = Camera3D.new()
	camera.name = "Eye"
	camera.fov = 44.0
	camera.near = 0.03
	var attributes := CameraAttributesPractical.new()
	attributes.dof_blur_far_enabled = true
	attributes.dof_blur_amount = 0.045
	camera.attributes = attributes
	add_child(camera)
	_first_look()
	_set_environment.call_deferred()


func _first_look() -> void:
	set_eye(&"badge")
	set_focus(0.95)
	set_leah_here(false)
	set_mug_here(false)


func _process(delta: float) -> void:
	_time += delta
	camera.transform = _eye_at * Transform3D(Basis.from_euler(Vector3(sin(_time * 0.61) * 0.0016, sin(_time * 0.47) * 0.0022, 0.0)), Vector3.ZERO)
	if _is_ringing:
		_handset.position = _handset_home + Vector3(sin(_time * 71.0) * 0.0007, absf(sin(_time * 70.0)) * 0.0012, 0.0)
	if _leah != null and _leah.visible:
		_live(delta)


# --- what the scene can do ---------------------------------------------------------------------------------

func set_eye(id: StringName) -> void:
	_eye_at = FirstMinute3D._pose(EYE[id])


func move_eye(t: Tween, id: StringName, seconds: float) -> MethodTweener:
	var from: Array = [null]
	return t.tween_method(func(k: float) -> void:
		if from[0] == null:
			from[0] = _eye_at
		_eye_at = (from[0] as Transform3D).interpolate_with(FirstMinute3D._pose(EYE[id]), k), 0.0, 1.0, seconds)


## Everything farther away than this gets soft.
func set_focus(metres: float) -> void:
	var a := camera.attributes as CameraAttributesPractical
	a.dof_blur_far_distance = metres + 0.35
	a.dof_blur_far_transition = maxf(0.9, metres * 1.3)


func set_ringing(is_ringing: bool) -> void:
	_is_ringing = is_ringing
	if not is_ringing:
		_handset.position = _handset_home


## 0 = the receiver lies on the phone, 1 = it is at your ear.
func set_receiver(k: float) -> void:
	var ear := Vector3(0.36, 1.21, 0.86)
	_handset.position = _handset_home.lerp(ear, k) + Vector3(0.0, sin(PI * k) * 0.10, 0.0)
	_handset.rotation_degrees = Vector3(0.0, 0.0, 62.0) * k
	_handset.visible = k < 0.97


func clock_text() -> String:
	return "%s:%s" % [_hours.text, _minutes.text]


func shown_minutes() -> int:
	return _shown_minutes


## Turns the little flaps of the clock. A flap falls: half way the next number is on it.
func set_minutes(value: float) -> void:
	var whole: int = floori(value)
	var part: float = value - whole
	_shown_minutes = whole
	_minutes.text = "%02d" % (whole if part < 0.5 else whole + 1)
	_minutes.scale.y = maxf(0.04, absf(cos(PI * part)))


## The stamp comes in from the right, hits the paper and goes away again: 0 = away, 1 = on the paper.
func set_stamp(k: float) -> void:
	var away := Vector3(0.44, TOP + 0.24, 0.34)
	var on := _print.position + Vector3(0.0, 0.004, 0.0)
	var over := on + Vector3(0.02, 0.10, 0.02)
	_stamp.position = away.lerp(over, clampf(k / 0.75, 0.0, 1.0)) if k < 0.75 else over.lerp(on, (k - 0.75) / 0.25)
	_stamp.rotation_degrees = Vector3(0.0, 9.0, lerpf(-24.0, 0.0, clampf(k / 0.75, 0.0, 1.0)))
	_stamp.visible = k > 0.01


func leave_print() -> void:
	_print.visible = true


## What is stamped on the first report.
func stamp_text() -> String:
	return _print.lines[0] if _print.visible else ""


## You look closer at the photo: 0 = it lies there, 1 = lifted.
func lift_photo(k: float) -> void:
	(_first.get_node("ReportPhoto") as Node3D).position = PHOTO_AT + Vector3(-0.012, 0.050, 0.030) * k


## You push the report to the left, away from the middle of the desk: 0 = in front of you, 1 = done.
func push_first_report(k: float) -> void:
	var by := Vector3(-0.62, 0.0, -0.02) * k
	_first.position = FIRST_AT + by
	_print.position = PRINT_AT + by


## Only while you do not look at the desk.
func put_first_report_away() -> void:
	_first.visible = false
	_print.visible = false


## Leah pushes a paper over the desk. 0 = on her side, above the picture, 1 = in front of you.
func set_case(k: float) -> void:
	_case.visible = true
	_case.position = Vector3(CASE_AT.x, CASE_AT.y, lerpf(-0.62, CASE_AT.z, k))


func set_note(k: float) -> void:
	_note.visible = true
	_note.position = Vector3(NOTE_AT.x, NOTE_AT.y, lerpf(-0.42, NOTE_AT.z, k))


## 0 = on the desk, 1 = in your hand, 2 = gone to your jacket.
func set_badge(k: float) -> void:
	var hand := camera.transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(90.0 - 4.0), 0.0, deg_to_rad(-2.0))), Vector3(0.0, -0.004, -0.205))
	var away := camera.transform * Transform3D(Basis.from_euler(Vector3(deg_to_rad(70.0), 0.0, deg_to_rad(-14.0))), Vector3(-0.05, -0.24, -0.15))
	_badge.transform = _badge_home.interpolate_with(hand, clampf(k, 0.0, 1.0)).interpolate_with(away, clampf(k - 1.0, 0.0, 1.0))
	_badge.visible = k < 1.98


## She comes in with the case book.
func set_leah_here(is_here: bool) -> void:
	_leah.visible = is_here
	if is_here:
		put_first_report_away()
		walk_leah_in(0.0)


## 0 = just inside the door, on your right. 1 = in front of your desk.
func walk_leah_in(k: float) -> void:
	_leah.position = LEAH_AT + Vector3(0.95, 0.0, 0.10) * (1.0 - k) + Vector3(0.0, absf(sin(k * PI * 2.0)) * 0.012, 0.0)


## The tea. Only while you do not look at the desk.
func set_mug_here(is_here: bool) -> void:
	_mug.visible = is_here


func is_leah_here() -> bool:
	return _leah.visible


func is_mug_here() -> bool:
	return _mug.visible


func say(seconds: float, smile: float) -> void:
	_talk_for = seconds
	_smile_to = smile


## Leah pushes the book over the desk. 0 = still on her side, above the picture, 1 = in front of you.
## Call it only when you look down, or the book jumps out of her arms.
func set_book(k: float) -> void:
	_book.visible = true
	(_leah.find_child("LeahBook", true, false) as Node3D).visible = false
	_book.position = Vector3(0.02, TOP + 0.011, lerpf(-0.62, 0.115, k))


## Small signs of life: she breathes, blinks, moves her head a little and her mouth when she talks.
func _live(delta: float) -> void:
	_next_blink -= delta
	if _next_blink <= 0.0:
		_next_blink = randf_range(2.2, 4.6)
		_blink = 0.0
	if _blink >= 0.0:
		_blink += delta / 0.17
		_shape("blink", sin(PI * minf(_blink, 1.0)))
		if _blink >= 1.0:
			_blink = -1.0
	_talk_for = maxf(0.0, _talk_for - delta)
	var mouth: float = absf(sin(_time * 11.0) * sin(_time * 4.3 + 0.8)) if _talk_for > 0.0 else 0.0
	_talk = lerpf(_talk, mouth, 1.0 - exp(-delta * 18.0))
	_shape("talk", _talk)
	_smile = move_toward(_smile, _smile_to, delta * 1.6)
	_shape("smile", _smile)
	if _skeleton != null:
		var busy: float = 1.0 if _talk_for > 0.0 else 0.35
		var head: int = _skeleton.find_bone("head")
		var chest: int = _skeleton.find_bone("chest")
		var nod := Basis.from_euler(Vector3(0.030 + sin(_time * 1.9) * 0.014 * busy, sin(_time * 0.8) * 0.035, sin(_time * 1.1) * 0.012 * busy))
		_skeleton.set_bone_pose_rotation(head, _skeleton.get_bone_rest(head).basis.get_rotation_quaternion() * nod.get_rotation_quaternion())
		_skeleton.set_bone_pose_position(chest, _skeleton.get_bone_rest(chest).origin + Vector3(0.0, sin(_time * 1.6) * 0.0014, 0.0))


func _shape(shape: String, value: float) -> void:
	if _face != null:
		var i: int = _face.find_blend_shape_by_name(shape)
		if i >= 0:
			_face.set_blend_shape_value(i, clampf(value, 0.0, 1.0))


# --- building ----------------------------------------------------------------------------------------------

func _build_room() -> void:
	var plaster: StandardMaterial3D = Office304Builder.painted_mat("res://assets/environment/textures/plaster_office304/", Color(0.92, 0.95, 0.98), 0.52, 0.32)
	var floor_mat: StandardMaterial3D = Office304Builder.pbr_mat("large_floor_tiles_02", Color(0.34, 0.40, 0.44), Vector3(0.50, 0.50, 0.50), 0.56, 0.05, 0.50)
	var trim: StandardMaterial3D = Office304Builder.matte_mat(Color(0.165, 0.227, 0.286), 0.5)
	_box("Floor", Vector3(0.0, -0.05, -0.8), Vector3(6.4, 0.10, 5.4), floor_mat)
	_box("Ceiling", Vector3(0.0, 2.75, -0.8), Vector3(6.4, 0.10, 5.4), plaster)
	_box("WallLeft", Vector3(-3.07, 1.35, -0.8), Vector3(0.14, 2.7, 5.4), plaster)
	_box("WallRight", Vector3(3.07, 1.35, -0.8), Vector3(0.14, 2.7, 5.4), plaster)
	_box("WallBehindYou", Vector3(0.0, 1.35, 1.87), Vector3(6.4, 2.7, 0.14), plaster)
	# the rear wall goes round the window
	var w := Rect2(0.62, 0.98, 1.30, 1.18) # left, sill, width, height
	_box("RearLeft", Vector3((-3.1 + w.position.x) * 0.5, 1.35, -2.87), Vector3(w.position.x + 3.1, 2.7, 0.14), plaster)
	_box("RearRight", Vector3((w.end.x + 3.1) * 0.5, 1.35, -2.87), Vector3(3.1 - w.end.x, 2.7, 0.14), plaster)
	_box("RearBelow", Vector3(w.get_center().x, w.position.y * 0.5, -2.87), Vector3(w.size.x, w.position.y, 0.14), plaster)
	_box("RearAbove", Vector3(w.get_center().x, (w.end.y + 2.7) * 0.5, -2.87), Vector3(w.size.x, 2.7 - w.end.y, 0.14), plaster)
	_box("Skirting", Vector3(0.0, 0.056, -2.792), Vector3(6.2, 0.112, 0.017), trim)
	var frame: StandardMaterial3D = Office304Builder.matte_mat(Color(0.075, 0.105, 0.135), 0.45, 0.2)
	for x: float in [w.position.x - 0.02, w.get_center().x, w.end.x + 0.02]:
		_box("WindowPost", Vector3(x, w.get_center().y, -2.83), Vector3(0.045, w.size.y + 0.08, 0.10), frame)
	for y: float in [w.position.y - 0.02, w.end.y + 0.02]:
		_box("WindowRail", Vector3(w.get_center().x, y, -2.83), Vector3(w.size.x + 0.08, 0.045, 0.10), frame)
	_box("WindowSill", Vector3(w.get_center().x, w.position.y - 0.045, -2.76), Vector3(w.size.x + 0.16, 0.03, 0.16), trim)
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = w.size
	pane.mesh = quad
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_texture = _sky()
	sky.albedo_color = Color(look["pane"], look["pane"], look["pane"])
	pane.material_override = sky
	pane.position = Vector3(w.get_center().x, w.get_center().y, -2.90)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	var slat: StandardMaterial3D = Office304Builder.matte_mat(Color(0.30, 0.38, 0.45), 0.6)
	for i: int in range(17):
		var s: MeshInstance3D = _box("Blind", Vector3(w.get_center().x, w.end.y - 0.035 - i * 0.066, -2.80), Vector3(w.size.x - 0.03, 0.004, 0.050), slat)
		s.rotation_degrees.x = 34.0

	_model("prop_bay_door_v2.glb", Vector3(-1.28, 0.0, -2.80))
	_model("prop_filing_cabinet_closed_v2.glb", Vector3(2.45, 0.0, -2.45), Vector3.ZERO, Vector3(1.06, 1.02, 1.06))
	_model("prop_light_switch_v2.glb", Vector3(-0.60, 1.22, -2.80), Vector3.ZERO, Vector3.ONE * 1.4)
	_model("prop_glass_cupboard_v2.glb", Vector3(-0.02, 1.02, -2.80), Vector3.ZERO, Vector3(0.80, 0.92, 1.0))


## Early light behind the houses.
func _sky() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.42, 0.60, 0.78))
	g.set_color(1, Color(0.10, 0.17, 0.25))
	g.add_point(0.55, Color(0.70, 0.83, 0.92))
	g.add_point(0.74, Color(0.80, 0.83, 0.82))
	g.add_point(0.77, Color(0.16, 0.25, 0.34))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 16
	t.height = 256
	t.fill_from = Vector2(0.0, 0.0)
	t.fill_to = Vector2(0.0, 1.0)
	return t


func _build_desk() -> void:
	_model("prop_desk_slate_v2.glb", Vector3.ZERO)
	var lamp: Node3D = _model("prop_banker_lamp_red_v2.glb", Vector3(-0.60, TOP, -0.20), Vector3(0.0, 24.0, 0.0), Vector3.ONE * 1.06)
	_glow(lamp, "RedShadeGlass", look["shade_glow"], look["lamp_color"])
	_glow(lamp, "LampBulb", 1.6, Color(1.0, 0.72, 0.52))
	_model("prop_paper_stack_v2.glb", Vector3(-0.72, TOP, 0.22), Vector3(0.0, 9.0, 0.0))
	_model("prop_paper_stack_v2.glb", Vector3(0.80, TOP, -0.22), Vector3(0.0, -14.0, 0.0), Vector3(1.0, 1.7, 1.0))
	_phone = _model("prop_desk_phone.glb", Vector3(0.43, TOP, -0.02), Vector3(0.0, -15.0, 0.0), Vector3.ONE * 0.98)
	_handset = _phone.find_child("PhoneHandset", true, false) as Node3D
	_dark_foot(_phone, Vector2(0.205, 0.230), 0.030)
	_shadow_box(_handset, Vector3(0.0, -0.045, 0.0), Vector3(0.200, 0.075, 0.030)) # light between receiver and phone falls in front of it, and the phone seems to float
	_handset.reparent(self)
	_handset_home = _handset.position
	_build_clock(Vector3(-0.235, TOP, -0.17), 10.0)


## What lies on the desk this morning.
func _build_things() -> void:
	_pen = _model("prop_black_pen.glb", Vector3(0.302, TOP + 0.0075, 0.205)) # you know this pen
	_pen.name = "BlackPen"
	_pen.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_pen.rotate_y(deg_to_rad(9.0))

	_first = _paper("FirstReport", &"report_1", 0.222, FIRST_AT, 1.5)
	_photo_on(_first, "ReportPhoto", &"photo_1", 0.170, PHOTO_AT, -5.0)
	_case = _paper("CaseReport", &"report_2", 0.222, CASE_AT, -1.5)
	_photo_on(_case, "PillPhoto", &"photo_2", 0.158, Vector3(0.176, 0.0020, -0.030), 4.0)
	_case.visible = false
	_note = _paper("VictorsNote", &"victors_note", 0.225, NOTE_AT, 4.0)
	_note.visible = false
	_print = DeskPaper3D.make(&"not_true", 0.150, 1.0)
	_print.name = "StampPrint"
	_print.position = PRINT_AT
	_print.rotation_degrees.y = 9.0
	_print.visible = false
	add_child(_print)
	_build_stamp()

	_badge = Node3D.new()
	_badge.name = "Badge"
	add_child(_badge)
	var card: DeskPaper3D = DeskPaper3D.make(&"badge", 0.104, 0.30)
	card.position.y = 0.0016
	_badge.add_child(card)
	var back := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.106, 0.0028, 0.0685)
	back.mesh = bm
	back.material_override = Office304Builder.matte_mat(Color(0.70, 0.76, 0.80), 0.3)
	_badge.add_child(back)
	var clip: MeshInstance3D = _box("Clip", Vector3(0.0412, 0.003, -0.036), Vector3(0.010, 0.004, 0.022), Office304Builder.matte_mat(Color(0.55, 0.60, 0.65), 0.25, 0.9))
	clip.reparent(_badge)
	clip.position = Vector3(0.0412, 0.003, -0.036)
	_badge_home = Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(-5.0), 0.0)), Vector3(0.212, TOP + 0.0032, 0.205))
	_badge.transform = _badge_home

	_mug = Node3D.new()
	_mug.name = "TeaMug"
	_mug.position = Vector3(-0.245, TOP, 0.135)
	add_child(_mug)
	_build_mug()
	_book = _model("prop_case_book.glb", Vector3(0.02, TOP + 0.011, 0.115), Vector3(-90.0, 0.0, 0.0))
	_book.rotate_y(deg_to_rad(-2.0))
	_book.name = "DeskBook"
	_book.visible = false
	var notes: DeskPaper3D = DeskPaper3D.make(&"notes", 0.150)
	notes.name = "TypedNotes"
	_book.add_child(notes)
	notes.position = Vector3(0.012, -0.048, 0.0126)
	notes.rotation_degrees = Vector3(90.0, 0.0, 0.0)


## Two cards that fall over: hours and minutes.
func _build_clock(at: Vector3, turn: float) -> void:
	var clock := Node3D.new()
	clock.name = "FlapClock"
	clock.position = at
	clock.rotation_degrees.y = turn
	add_child(clock)
	var body: StandardMaterial3D = Office304Builder.matte_mat(Color(0.50, 0.045, 0.055), 0.32)
	var dark: StandardMaterial3D = Office304Builder.matte_mat(Color(0.018, 0.022, 0.028), 0.55)
	for part: Array in [["Case", Vector3(0.0, 0.052, -0.012), Vector3(0.190, 0.096, 0.080), body], ["Front", Vector3(0.0, 0.052, 0.0285), Vector3(0.172, 0.078, 0.003), dark], ["Foot", Vector3(0.0, 0.002, -0.012), Vector3(0.160, 0.004, 0.070), dark]]:
		var b: MeshInstance3D = _box(part[0], part[1], part[2], part[3])
		b.reparent(clock, false)
		b.position = part[1]
	for side: int in range(2):
		var card: MeshInstance3D = _box("Card", Vector3.ZERO, Vector3(0.076, 0.064, 0.002), Office304Builder.matte_mat(Color(0.055, 0.066, 0.080), 0.7))
		card.reparent(clock, false)
		card.position = Vector3(-0.041 + side * 0.082, 0.052, 0.0305)
		var number := Label3D.new()
		number.font = PaperLook.print_font()
		number.font_size = 160
		number.pixel_size = 0.00036
		number.outline_size = 0
		number.modulate = Color(0.90, 0.93, 0.95)
		number.shaded = false
		number.double_sided = false
		number.position = card.position + Vector3(0.0, 0.0, 0.0014)
		clock.add_child(number)
		if side == 0:
			_hours = number
			number.text = "07"
		else:
			_minutes = number
	var gap: MeshInstance3D = _box("Gap", Vector3.ZERO, Vector3(0.160, 0.0011, 0.0012), dark)
	gap.reparent(clock, false)
	gap.position = Vector3(0.0, 0.052, 0.0326)
	for y: float in [0.040, 0.064]:
		var dot: MeshInstance3D = _box("Dot", Vector3.ZERO, Vector3(0.0036, 0.0036, 0.001), Office304Builder.matte_mat(Color(0.75, 0.78, 0.80), 0.6))
		dot.reparent(clock, false)
		dot.position = Vector3(0.0, y, 0.0312)
	set_minutes(4.0)


## A paper that lies on the desk.
func _paper(id: String, kind: StringName, width: float, at: Vector3, turn: float) -> DeskPaper3D:
	var p: DeskPaper3D = DeskPaper3D.make(kind, width)
	p.name = id
	p.position = at
	p.rotation_degrees.y = turn
	add_child(p)
	return p


func _photo_on(paper: Node3D, id: String, kind: StringName, width: float, at: Vector3, turn: float) -> void:
	var p: DeskPaper3D = DeskPaper3D.make(kind, width) # straight into its place: a paper that moves to a new parent loses its picture
	p.name = id
	p.position = at
	p.rotation_degrees.y = turn
	paper.add_child(p)
	var clip: MeshInstance3D = _box("PaperClip", Vector3.ZERO, Vector3(0.0065, 0.0022, 0.026), Office304Builder.matte_mat(Color(0.62, 0.67, 0.72), 0.25, 0.9))
	clip.reparent(p, false)
	clip.position = Vector3(-width * 0.34, 0.0015, -width * 0.40)


## A wooden stamp with a round handle.
func _build_stamp() -> void:
	_stamp = Node3D.new()
	_stamp.name = "Stamp"
	add_child(_stamp)
	var wood: StandardMaterial3D = Office304Builder.matte_mat(Color(0.30, 0.135, 0.060), 0.38)
	var rubber: MeshInstance3D = _box("Rubber", Vector3.ZERO, Vector3(0.150, 0.006, 0.050), Office304Builder.matte_mat(Color(0.24, 0.012, 0.022), 0.7))
	var block: MeshInstance3D = _box("Block", Vector3.ZERO, Vector3(0.156, 0.020, 0.056), wood)
	for part: Array in [[rubber, 0.003], [block, 0.016]]:
		(part[0] as Node3D).reparent(_stamp, false)
		(part[0] as Node3D).position = Vector3(0.0, part[1], 0.0)
	for part: Array in [[0.0105, 0.0125, 0.040, 0.046], [0.0165, 0.0165, 0.018, 0.072]]: # neck and grip
		var turned := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[1]
		c.height = part[2]
		turned.mesh = c
		turned.material_override = wood
		turned.position.y = part[3]
		_stamp.add_child(turned)
	var knob := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.0180
	ball.height = 0.030
	knob.mesh = ball
	knob.material_override = wood
	knob.position.y = 0.084
	_stamp.add_child(knob)
	set_stamp(0.0)


func _build_mug() -> void:
	# the same white mug as in Office 304, without the blotter and the dust
	var white: StandardMaterial3D = Office304Builder.matte_mat(Color(0.80, 0.80, 0.77), 0.30)
	var wall := MeshInstance3D.new()
	var out := CylinderMesh.new()
	out.top_radius = 0.041
	out.bottom_radius = 0.038
	out.height = 0.090
	out.cap_top = false
	out.radial_segments = 40
	wall.mesh = out
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.material_override = white
	wall.position.y = 0.045
	_mug.add_child(wall)
	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.0385
	ring.outer_radius = 0.0425
	rim.mesh = ring
	rim.material_override = white
	rim.position.y = 0.090
	_mug.add_child(rim)
	var shadow := MeshInstance3D.new() # the open mug alone throws no shadow of its body
	var solid := CylinderMesh.new()
	solid.top_radius = 0.0405
	solid.bottom_radius = 0.0375
	solid.height = 0.088
	shadow.mesh = solid
	shadow.position.y = 0.044
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_mug.add_child(shadow)
	var handle := MeshInstance3D.new()
	var loop := TorusMesh.new()
	loop.inner_radius = 0.019
	loop.outer_radius = 0.028
	handle.mesh = loop
	handle.material_override = white
	handle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	handle.position = Vector3(-0.052, 0.047, 0.0)
	_mug.add_child(handle)
	var tea := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.0385
	disc.bottom_radius = 0.0385
	disc.height = 0.002
	tea.mesh = disc
	tea.material_override = Office304Builder.matte_mat(Color(0.24, 0.085, 0.022), 0.08)
	tea.position.y = 0.078
	_mug.add_child(tea)
	_steam = MeshInstance3D.new()
	_steam.name = "Steam"
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.10, 0.19)
	_steam.mesh = sheet
	var mat := ShaderMaterial.new()
	mat.shader = load("res://fx/tea_steam.gdshader") as Shader
	_steam.material_override = mat
	_steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_steam.position = Vector3(0.0, 0.173, 0.0)
	_mug.add_child(_steam)


func _build_leah() -> void:
	_leah = (load("res://assets/characters/char_leah_1968.glb") as PackedScene).instantiate() as Node3D
	_leah.name = "Leah"
	_leah.position = LEAH_AT
	add_child(_leah)
	_face = _leah.find_child("LeahFace", true, false) as MeshInstance3D
	var skeletons: Array[Node] = _leah.find_children("*", "Skeleton3D", true, false)
	_skeleton = skeletons[0] as Skeleton3D if not skeletons.is_empty() else null


## A box that you never see, but it throws a shadow.
func _shadow_box(on: Node3D, at: Vector3, size: Vector3) -> void:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	box.position = at
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	on.add_child(box)


## The soft dark edge where a heavy thing stands on the desk.
func _dark_foot(under: Node3D, size: Vector2, soft: float) -> void:
	var n: int = 64
	var full: Vector2 = size + Vector2.ONE * soft * 2.0
	var img: Image = Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y: int in range(n):
		for x: int in range(n):
			var at: Vector2 = (Vector2(x + 0.5, y + 0.5) / n - Vector2(0.5, 0.5)) * full
			var out: float = (at.abs() - size * 0.5).max(Vector2.ZERO).length()
			img.set_pixel(x, y, Color(0.0, 0.01, 0.03, 0.72 * pow(clampf(1.0 - out / soft, 0.0, 1.0), 2.0)))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = ImageTexture.create_from_image(img)
	var sheet := PlaneMesh.new()
	sheet.size = full
	var foot := MeshInstance3D.new()
	foot.name = "DarkFoot"
	foot.mesh = sheet
	foot.material_override = mat
	foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foot.position.y = 0.0008
	under.add_child(foot)


func _build_light() -> void:
	var window := _spot(Vector3(1.9, 2.35, -2.55), Vector3(-0.35, 0.75, -0.2), look["window_color"], look["window_energy"], 7.0, 40.0)
	window.light_specular = 0.35
	var rim := _spot(Vector3(1.25, 1.95, -2.55), LEAH_AT + Vector3(0.0, 1.45, 0.0), look["window_color"], look["rim_energy"], 4.0, 24.0)
	rim.shadow_enabled = false
	var face := _spot(Vector3(-1.05, 2.15, 0.95), LEAH_AT + Vector3(0.0, 1.35, 0.0), look["face_color"], look["face_energy"], 4.4, 23.0)
	face.light_size = 0.12
	_desk_light = _spot(Vector3(-0.75, 2.45, 0.95), Vector3(0.05, TOP, 0.05), look["desk_color"], look["desk_energy"], 4.0, 34.0)
	_desk_light.light_specular = 0.25
	var back := OmniLight3D.new()
	back.position = Vector3(-0.6, 1.9, -1.9)
	back.light_color = look["back_color"]
	back.light_energy = look["back_energy"]
	back.omni_range = 4.5
	back.light_specular = 0.0
	back.shadow_enabled = true
	add_child(back)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-0.55, TOP + 0.20, -0.10)
	lamp.light_color = look["lamp_color"]
	lamp.light_energy = look["lamp_energy"]
	lamp.omni_range = 1.1
	lamp.omni_attenuation = 1.4
	add_child(lamp)


func _spot(from: Vector3, to: Vector3, color: Color, energy: float, reach: float, angle: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = from
	l.light_color = color
	l.light_energy = energy
	l.spot_range = reach
	l.spot_angle = angle
	l.spot_attenuation = 0.8
	l.spot_angle_attenuation = 0.8
	l.shadow_enabled = true
	l.shadow_bias = 0.03
	l.shadow_blur = 1.4
	l.light_volumetric_fog_energy = 0.15
	add_child(l)
	l.basis = Basis.looking_at(to - from) # never look_at_from_position: this room stands far from the middle of the world
	return l


func _set_environment() -> void:
	var world := get_viewport().find_world_3d() if is_inside_tree() else null
	if world == null or world.environment == null:
		return
	var env := world.environment.duplicate() as Environment
	env.ambient_light_color = look["ambient_color"]
	env.ambient_light_energy = look["ambient"]
	env.tonemap_exposure = look["exposure"]
	env.adjustment_contrast = look["contrast"]
	env.adjustment_saturation = look["saturation"]
	camera.environment = env


func _glow(node: Node, mat_name: String, energy: float, color: Color) -> void:
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src != null and src.resource_name == mat_name:
				var m := src.duplicate() as StandardMaterial3D
				m.emission_enabled = true
				m.emission = color
				m.emission_energy_multiplier = energy
				mi.set_surface_override_material(i, m)


func _model(file: String, at: Vector3, turn: Vector3 = Vector3.ZERO, grow: Vector3 = Vector3.ONE) -> Node3D:
	var n := (load(PROPS + file) as PackedScene).instantiate() as Node3D
	n.position = at
	n.rotation_degrees = turn
	n.scale = grow
	add_child(n)
	return n


func _box(node_name: String, at: Vector3, box_size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.material_override = mat
	mi.name = node_name
	mi.position = at
	add_child(mi)
	return mi
