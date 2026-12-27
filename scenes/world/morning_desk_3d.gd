class_name MorningDesk3D
extends Node3D

## Your own desk on Wednesday morning, seen from your chair: your badge and the black pen, a police report, the stamp,
## phone, clock and lamp, and Leah on the other side.
## Built after the first minute and removed before Office 304 starts.
## Hale has the same rank as Victor, so this is Office 304 once more: Hale sits where Victor sat (like_victors), with the same door beside the same window
## and the same light. Only the things are Hale's: everything lies straight, a photo that no visitor can see, scissors right beside the pen, and a pale place
## on the wall where Victor has his certificate. Nobody speaks about them.

const PROPS: String = "res://assets/environment/props/"
const TOP: float = 0.7465                   # the top of the desk
const LEAH_AT := Vector3(-0.01, 0.0, -1.02)
const LETTER: float = 0.216                  # 8 1/2 inches: every report is on American letter paper
const FIRST_AT := Vector3(-0.055, TOP + 0.0012, 0.052)
const PRINT_AT := FIRST_AT + Vector3(-0.006, 0.0010, 0.066)
const PHOTO_AT := Vector3(0.182, 0.0020, 0.012)
const CASE_AT := Vector3(-0.055, TOP + 0.0016, 0.060)
const INK_PAD_AT := Vector3(0.70, TOP, 0.150)
const INK_PAD_TURN: float = 0.0
const PHOTO_OF_SIX := Vector3(-0.405, TOP, -0.265)
const PHOTO_TURN: float = 24.0              # it looks at Hale's chair
const SCISSORS_AT := Vector3(0.408, TOP, 0.195) # right beside the pen
const PALE: Color = Color(1.22, 1.18, 1.13) # something hung here for years, and the paint behind it stayed pale
const NOTE_AT := Vector3(0.105, TOP + 0.0060, 0.118)

## One table for the light. Change a number here, nothing else.
const LOOK: Dictionary = {
	"window_energy": 1.5, "window_color": Color(0.78, 0.87, 0.93), "pane": 0.55,
	"face_energy": 0.95, "face_color": Color(0.96, 0.95, 0.92), "desk_energy": 0.16, "desk_color": Color(0.86, 0.92, 0.97),
	"back_energy": 0.28, "back_color": Color(0.80, 0.87, 0.92), "rim_energy": 1.5, "hanging_lamp": 1.0, "door_glass": 0.42,
	"lamp_energy": 1.1, "lamp_color": Color(0.93, 0.96, 1.0), "lamp_glow": 3.0, "digits": 1.4, "digits_light": 0.05,
	"ambient": 0.24, "ambient_color": Color(0.50, 0.55, 0.59), "exposure": 0.95, "contrast": 1.06, "saturation": 0.86,
}

## Where you look: eye, then tilt (degrees).
const EYE: Dictionary = {
	&"door": [Vector3(1.00, 1.60, -2.80), Vector3(-20.7, 165.5, 0.0)],      # you come to work and stand in your open door
	&"door_in": [Vector3(0.93, 1.585, -2.38), Vector3(-22.0, 164.0, 0.0)],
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

const ROOM := Rect2(-2.38, -2.80, 4.78, 5.20) # from above: x and z in metres, the same size as Office 304
const WINDOW := Rect2(-1.28, 0.98, 0.80, 1.36) # beside the door, like Victor's. It looks into the hall, and its blinds are shut: left, sill, width, height
const DOOR_X: float = 0.95                  # the middle of the door, in the wall behind Leah
const FOV: float = 44.0
const FOV_AT_DOOR: float = 64.0             # as wide as the first look into Office 304
## Leah's way from the hall to your desk, on the floor: through the door, then past the visitor's chair
const LEAHS_WAY: Array[Vector2] = [Vector2(0.95, -3.42), Vector2(0.95, -2.95), Vector2(0.90, -2.42), Vector2(0.38, -1.92), Vector2(0.04, -1.50), Vector2(-0.01, -1.02)]
const STEP: float = 0.52                    # one step of Leah, in metres
const LEG_SWING: float = 0.26

var look: Dictionary = LOOK                 # TitleDesk3D brings its own light
var camera: Camera3D

var _eye_at := Transform3D()
var _time: float = 0.0
var _handset: Node3D
var _phone: Node3D
var _handset_home := Vector3.ZERO
var _handset_turn := Basis()
var _lamp: Node3D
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
var _clock: LedClock3D
var _wall_clock: Node3D
var _shown_minutes: int = 4
var _desk_light: SpotLight3D
var door_open: float = 0.0                  # 0 = shut, 1 = open
var _leaf: Node3D
var _door_glass: StandardMaterial3D
var _hall: Node3D                           # what you see of the hall through the open door
var _spill: SpotLight3D
var _way := Curve3D.new()
var _legs: Array[Node3D] = []


func _ready() -> void:
	_build_room()
	_build_desk()
	_build_things()
	_build_leah()
	_build_light()
	camera = Camera3D.new()
	camera.name = "Eye"
	camera.fov = FOV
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


## You come to work. 0 = in your open door, 1 = one step inside
func come_in(k: float) -> void:
	_eye_at = FirstMinute3D._pose(EYE[&"door"]).interpolate_with(FirstMinute3D._pose(EYE[&"door_in"]), k)
	_eye_at.origin.y += sin(k * TAU) * 0.008 # one step
	camera.fov = FOV_AT_DOOR
	(camera.attributes as CameraAttributesPractical).dof_blur_far_enabled = false


## You sit at your desk, and your door is shut
func sit_down() -> void:
	set_door(0.0)
	camera.fov = FOV
	(camera.attributes as CameraAttributesPractical).dof_blur_far_enabled = true
	_first_look()


## 0 = shut, 1 = open. Behind the open door there is a piece of the hall, and its light falls in
func set_door(amount: float) -> void:
	door_open = clampf(amount, 0.0, 1.0)
	_leaf.rotation_degrees.y = Office304Builder.DOOR_ANGLE * smoothstep(0.0, 1.0, door_open)
	_hall.visible = door_open > 0.0
	_door_glass.emission_energy_multiplier = float(look["door_glass"]) * lerpf(1.0, 0.30, door_open)
	CityHallSet.shine_through_door(_spill, door_open)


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
	_handset.basis = Basis(Vector3.BACK, deg_to_rad(62.0) * k) * _handset_turn
	_handset.visible = k < 0.97


func clock_text() -> String:
	return "%s:%s" % [_clock.hours, _clock.minutes]


func shown_minutes() -> int:
	return _shown_minutes


## The clock runs on. Half way the next minute shows.
func set_minutes(value: float) -> void:
	var whole: int = floori(value)
	_shown_minutes = whole
	var now: int = whole if value - whole < 0.5 else whole + 1
	_clock.minutes = "%02d" % now
	_turn_the_hands(now)


## The clock on the wall shows the same time as the red digits. It is seven o'clock and some minutes the whole morning.
func _turn_the_hands(minutes: int) -> void:
	if _wall_clock == null: # the room of the title page has none
		return
	(_wall_clock.find_child("HourHand", true, false) as Node3D).rotation.z = -TAU * (7.0 + minutes / 60.0) / 12.0
	(_wall_clock.find_child("MinuteHand", true, false) as Node3D).rotation.z = -TAU * minutes / 60.0


## The stamp leaves its ink pad, hits the paper and goes back: 0 = on the pad, 1 = on the paper.
func set_stamp(k: float) -> void:
	var away := INK_PAD_AT + Vector3(0.0, 0.0195, 0.0)
	var on := _print.position + Vector3(0.0, 0.004, 0.0)
	var over := on + Vector3(0.02, 0.10, 0.02)
	var way: float = clampf(k / 0.75, 0.0, 1.0)
	_stamp.position = away.lerp(over, way) + Vector3(0.0, 0.10 * sin(PI * way), 0.0) if k < 0.75 else over.lerp(on, (k - 0.75) / 0.25)
	_stamp.rotation_degrees = Vector3(0.0, lerpf(INK_PAD_TURN, 9.0, way), -16.0 * sin(PI * way))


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


## 0 = in the hall, behind your door. 1 = in front of your desk
func walk_leah_in(k: float) -> void:
	var full: float = _way.get_baked_length()
	var gone: float = clampf(k, 0.0, 1.0) * full
	var at: Vector3 = _way.sample_baked(gone, true)
	var way: Vector3 = _way.sample_baked(minf(gone + 0.22, full), true) - _way.sample_baked(maxf(gone - 0.22, 0.0), true)
	var steps: float = gone / STEP
	var walks: float = smoothstep(0.0, 0.25, gone) * smoothstep(0.0, 0.45, full - gone) # she starts and stops softly
	_leah.position = at + Vector3(0.0, absf(sin(steps * PI)) * 0.012 * walks, 0.0)
	_leah.rotation.y = atan2(way.x, way.z) * 0.75 * smoothstep(0.0, 0.70, full - gone) # she looks where she goes, and then at you
	for i: int in range(_legs.size()):
		_legs[i].rotation.x = sin(steps * PI) * LEG_SWING * walks * (1.0 if i == 0 else -1.0)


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

## The place in this room of a thing that stands at `at` among Victor's furniture
static func like_victors(at: Vector3) -> Vector3:
	return Vector3(-at.x, at.y, -at.z)


## The place in this room of a thing at the wall to the hall, which Office 304 places in the house and not among the furniture
static func like_in_the_house(at: Vector3) -> Vector3:
	return like_victors(Office304Builder.FURNITURE.affine_inverse() * at)


## The same piece as in Office 304, in the same place
func _same(path: String, id: String, at: Vector3, turn: float = 0.0, size: float = 1.0) -> Node3D:
	var n: Node3D = _model(path.get_file(), like_victors(at), Vector3(0.0, turn + 180.0, 0.0), Vector3.ONE * size)
	n.name = id
	return n


## Hale's office is a room of City Hall, like Victor's and Sterling's
func _build_room() -> void:
	var paint: StandardMaterial3D = CityHallSet.wall()
	var top: float = CityHallSet.CEILING
	var mid: Vector2 = ROOM.get_center()
	var wide: float = ROOM.size.x + 0.28
	_box("Floor", Vector3(mid.x, -0.05, mid.y), Vector3(wide, 0.10, ROOM.size.y + 0.28), CityHallSet.floor_tiles())
	_box("Ceiling", Vector3(mid.x, top + 0.05, mid.y), Vector3(wide, 0.10, ROOM.size.y + 0.28), paint)
	_box("WallLeft", Vector3(ROOM.position.x - 0.07, top * 0.5, mid.y), Vector3(0.14, top, ROOM.size.y + 0.28), paint)
	_box("WallRight", Vector3(ROOM.end.x + 0.07, top * 0.5, mid.y), Vector3(0.14, top, ROOM.size.y + 0.28), paint)
	_box("WallBehindYou", Vector3(mid.x, top * 0.5, ROOM.end.y + 0.07), Vector3(ROOM.size.x, top, 0.14), paint)
	# the wall to the hall, behind Leah, goes round the window and the door
	var w: Rect2 = WINDOW
	var face: float = ROOM.position.y
	_box("RearLeft", Vector3((ROOM.position.x + w.position.x) * 0.5, top * 0.5, face - 0.07), Vector3(w.position.x - ROOM.position.x, top, 0.14), paint)
	var gap := Vector2(DOOR_X - Office304Builder.DOOR_WIDTH * 0.5, DOOR_X + Office304Builder.DOOR_WIDTH * 0.5)
	_box("RearMiddle", Vector3((w.end.x + gap.x) * 0.5, top * 0.5, face - 0.07), Vector3(gap.x - w.end.x, top, 0.14), paint)
	_box("RearRight", Vector3((gap.y + ROOM.end.x) * 0.5, top * 0.5, face - 0.07), Vector3(ROOM.end.x - gap.y, top, 0.14), paint)
	_box("RearHead", Vector3(DOOR_X, (Office304Builder.DOOR_TOP + top) * 0.5, face - 0.07), Vector3(gap.y - gap.x, top - Office304Builder.DOOR_TOP, 0.14), paint)
	_box("RearBelow", Vector3(w.get_center().x, w.position.y * 0.5, face - 0.07), Vector3(w.size.x, w.position.y, 0.14), paint)
	_box("RearAbove", Vector3(w.get_center().x, (w.end.y + top) * 0.5, face - 0.07), Vector3(w.size.x, top - w.end.y, 0.14), paint)
	var skirting: StandardMaterial3D = CityHallSet.skirting()
	var low: Vector2 = CityHallSet.SKIRTING
	_box("Skirting", Vector3((ROOM.position.x + gap.x) * 0.5, low.x * 0.5, face + low.y * 0.5), Vector3(gap.x - ROOM.position.x, low.x, low.y), skirting)
	_box("SkirtingAtDoor", Vector3((gap.y + ROOM.end.x) * 0.5, low.x * 0.5, face + low.y * 0.5), Vector3(ROOM.end.x - gap.y, low.x, low.y), skirting)
	_box("SkirtingBehindYou", Vector3(mid.x, low.x * 0.5, ROOM.end.y - low.y * 0.5), Vector3(ROOM.size.x, low.x, low.y), skirting)
	_box("SkirtingLeft", Vector3(ROOM.position.x + low.y * 0.5, low.x * 0.5, mid.y), Vector3(low.y, low.x, ROOM.size.y), skirting)
	_box("SkirtingRight", Vector3(ROOM.end.x - low.y * 0.5, low.x * 0.5, mid.y), Vector3(low.y, low.x, ROOM.size.y), skirting)
	var window: Node3D = _model("prop_%s.glb" % CityHallSet.WINDOW, Vector3(w.get_center().x, w.position.y, face), Vector3.ZERO, Vector3(w.size.x / 1.06, 1.0, 1.0))
	window.name = "OfficeWindow"
	var behind := StandardMaterial3D.new() # the light of the hall between the slats
	behind.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	behind.albedo_color = Color(0.70, 0.83, 0.92) * float(look["pane"])
	(window.find_child("WindowOutside", true, false) as MeshInstance3D).material_override = behind
	var door: Node3D = CityHallSet.shut_door(self, Vector3(DOOR_X, 0.0, face), 0.0, look["door_glass"], Color(0.725, 0.816, 0.871))
	_leaf = door.find_child("DoorLeaf304", true, false) as Node3D
	_door_glass = (door.find_child("RibbedPane", true, false) as MeshInstance3D).material_override as StandardMaterial3D
	_build_hall()
	if float(look["hanging_lamp"]) > 0.0: # not at night on the title page, where you see only the desk
		_build_furniture()
		_build_own_things()
		CityHallSet.hang_lamp(self, like_victors(Office304Builder.LAMP_AT), look["hanging_lamp"], Vector3.BACK)


## A piece of the hall outside, for the moments when your door is open: two tones of blue, a dark rail and a flat light, like the hall at Office 304
func _build_hall() -> void:
	_hall = Node3D.new()
	_hall.name = "HallBehindDoor"
	add_child(_hall)
	var near: float = ROOM.position.y - 0.14
	var far: float = near - 2.46
	var paint: StandardMaterial3D = CityHallSet.wall()
	var high: float = Office304Builder.HALL_CEILING
	for part: Array in [
		["HallFloor", Vector3(1.6, -0.05, (near + far) * 0.5), Vector3(4.6, 0.10, near - far), Office304Builder.hall_floor()],
		["HallCeiling", Vector3(1.6, high + 0.02, (near + far) * 0.5), Vector3(4.6, 0.04, near - far), Office304Builder.matte_mat(Color(0.60, 0.63, 0.64), 0.95)],
		["HallWall", Vector3(1.6, high * 0.5, far - 0.05), Vector3(4.6, high, 0.10), paint],
		["HallEnd", Vector3(3.95, high * 0.5, (near + far) * 0.5), Vector3(0.10, high, near - far), paint],
	]:
		_box(part[0], part[1], part[2], part[3]).reparent(_hall, false)
	CityHallSet.dress_hall_wall(_hall, "Hall", Vector3(-0.7, 0.0, far), Vector3(3.9, 0.0, far), Vector3.BACK)
	CityHallSet.flat_light(_hall, Vector3(1.05, high, (near + far) * 0.5))
	var light := OmniLight3D.new()
	light.position = Vector3(1.05, high - 0.35, (near + far) * 0.5)
	light.light_color = Office304Look.LOOK["hall_color"]
	light.light_energy = 1.3
	light.omni_range = 4.6
	light.light_specular = 0.1
	light.shadow_enabled = true
	_hall.add_child(light)
	_spill = CityHallSet.door_light(self, like_in_the_house(Vector3(-2.72, 2.04, -0.92)), like_in_the_house(Vector3(-1.30, 0.30, -0.80)))
	_hall.visible = false


## The standard pieces of a City Hall office. Keiki saw them on drawings from above, and said: "Build both", and "Build all".
func _build_furniture() -> void:
	var pc: Vector2 = Office304Builder.COMPUTER
	_same(Office304Builder.GLB_COMPUTER, "HalesComputer", Office304Builder.DESK_AT + Vector3(pc.x, 0.0, pc.y), Office304Builder.COMPUTER_TURN, 0.94)
	_same("prop_arm_chair_leather.glb", "HalesChair", Office304Builder.CHAIR_AT + Vector3(-0.10, 0.0, 0.0), 0.0, 1.10)
	_same(Office304Builder.GLB_BOOKCASE, "prop_bookcase_glass", Office304Builder.BOOKCASE_AT)
	_same(Office304Builder.GLB_P04, "prop_steel_credenza_p04_v2", Office304Builder.CABINETS_AT)
	_same("prop_coat_stand_bag.glb", "prop_coat_stand", Office304Builder.COAT_STAND_AT, 20.0) # the hat and the umbrella are Victor's. Here only a plain bag hangs
	_same(Office304Builder.GLB_BIN, "prop_wire_bin", Office304Builder.BIN_AT)
	_same(Office304Builder.GLB_FAX, "prop_fax_machine", Office304Builder.FAX_AT, 6.0) # it only stands there. The fax that starts by itself is Victor's
	_same("prop_paper_stack_v2.glb", "prop_paper_stack_v2", Office304Builder.PAPERS_AT, 9.0)
	_same(Office304Builder.GLB_SWITCH, "prop_light_switch_v2", Office304Builder.FURNITURE.affine_inverse() * Office304Builder.SWITCH_AT, 180.0, CityHallSet.SWITCH_SIZE)
	for plate: Array in Office304Builder.WALL_PLATES:
		CityHallSet.wall_plate(self, like_victors(plate[0]), float(plate[1]) + 180.0, plate[2])
	_same(Office304Builder.GLB_BOARD, "prop_notice_board", Office304Builder.NOTICE_BOARD_AT, 90.0)
	_same(Office304Builder.GLB_TRAY, "LetterTray", Office304Builder.TRAY_AT)
	_wall_clock = _same(Office304Builder.GLB_CLOCK, "prop_office_clock", Office304Builder.WALL_CLOCK_AT, 0.0, 1.15)
	_turn_the_hands(_shown_minutes)
	var chair: Node3D = _same(Office304Builder.GLB_P05, "VisitorsChair", Office304Builder.VISITOR_AT, 180.0)
	for print_: String in ["HeelPrintA", "HeelPrintB"]: # nobody with stone dust on the shoes was here
		(chair.find_child(print_, true, false) as Node3D).visible = false
	var carpet: Vector3 = like_victors(Vector3(Office304Builder.RUNNER.get_center().x, 0.006, Office304Builder.RUNNER.get_center().y))
	_box("RedCarpet", carpet, Vector3(Office304Builder.RUNNER.size.x, 0.012, Office304Builder.RUNNER.size.y), Office304Builder.red_carpet())


## Three things that Victor does not have
func _build_own_things() -> void:
	var frame: Node3D = _model("prop_photo_frame.glb", PHOTO_OF_SIX, Vector3(0.0, PHOTO_TURN, 0.0))
	frame.name = "PhotoOfSix"
	var print_ := StandardMaterial3D.new()
	print_.albedo_texture = load("res://assets/ui/photos/photo_of_six.png") as Texture2D
	print_.roughness = 0.35
	(frame.find_child("PhotoPlace", true, false) as MeshInstance3D).set_surface_override_material(0, print_)
	_dark_foot(frame, Vector2(0.20, 0.05), 0.022)
	_model("prop_scissors.glb", SCISSORS_AT).name = "Scissors" # its two halves turn round the pin: a later case opens it
	var pale: StandardMaterial3D = CityHallSet.wall()
	pale.albedo_color = PALE
	var at: Vector3 = like_victors(Office304Builder.CERTIFICATE_AT) + Vector3(0.0, 0.0, -0.0005)
	_box("PalePlace", at, Vector3(Office304Builder.CERTIFICATE_SIZE.x, Office304Builder.CERTIFICATE_SIZE.y, 0.003), pale)
	_box("PaleNail", at + Vector3(0.0, 0.105, -0.010), Vector3(0.007, 0.007, 0.022), Office304Builder.matte_mat(Color(0.05, 0.05, 0.055), 0.4, 0.6)).rotation_degrees.x = 18.0


## The things of a desk in the late 1990s (Keiki's picture 4 of 26 December)
func _build_desk() -> void:
	var desk: Vector3 = Office304Builder.DESK_AT
	_same(Office304Builder.GLB_DESK, "HalesDesk", Vector3(desk.x, 0.0, desk.z)) # the same desk as Victor's
	_lamp = _model("prop_arm_lamp_black.glb", Vector3(-0.60, TOP, -0.19), Vector3(0.0, -24.0, 0.0), Vector3.ONE * 1.06)
	_glow(_lamp, "ArmLampInside", float(look["lamp_glow"]) * 0.30, look["lamp_color"])
	_glow(_lamp, "ArmLampBulb", look["lamp_glow"], look["lamp_color"])
	_dark_foot(_lamp, Vector2(0.10, 0.10), 0.060)
	_phone = _model("prop_office_phone_90s.glb", Vector3(0.56, TOP, -0.100), Vector3.ZERO, Vector3.ONE * 1.06)
	_phone.name = "HalesPhone"
	_handset = _phone.find_child("PhoneHandset", true, false) as Node3D
	_dark_foot(_phone, Vector2(0.205, 0.220), 0.030)
	_model("prop_phone_line.glb", _phone.position).name = "PhoneLine" # over the edge of the desk and under the red carpet
	_handset.reparent(self)
	_handset_home = _handset.position
	_handset_turn = _handset.basis
	_clock = LedClock3D.new(look["digits"])
	_clock.position = Vector3(-0.235, TOP, -0.17)
	add_child(_clock)
	_dark_foot(_clock, Vector2(0.185, 0.070), 0.022)
	_model("prop_ink_pad.glb", INK_PAD_AT, Vector3(0.0, INK_PAD_TURN, 0.0)).name = "InkPad"


## What lies on the desk this morning.
func _build_things() -> void:
	_pen = _model("prop_black_pen.glb", Vector3(0.324, TOP + 0.0075, 0.205)) # you know this pen
	_pen.name = "BlackPen"
	_pen.rotation_degrees = Vector3(-90.0, 0.0, 0.0)

	_first = _paper("FirstReport", &"report_1", LETTER, FIRST_AT, 1.5)
	_photo_on(_first, "ReportPhoto", &"photo_1", 0.170, PHOTO_AT, -5.0)
	_case = _paper("CaseReport", &"report_2", LETTER, CASE_AT, -1.5)
	_photo_on(_case, "PillPhoto", &"photo_2", 0.158, Vector3(0.176, 0.0020, -0.030), 4.0)
	_case.visible = false
	_note = _paper("VictorsNote", &"victors_note", 0.225, NOTE_AT, 4.0)
	_note.visible = false
	_print = DeskPaper3D.make(&"stamp", 0.124, 1.0)
	_print.name = "StampPrint"
	_print.position = PRINT_AT
	_print.rotation_degrees.y = 9.0
	_print.visible = false
	add_child(_print)
	_build_stamp()

	# your badge: a leather case with a brass shield, and your card in it
	_badge = Node3D.new()
	_badge.name = "Badge"
	add_child(_badge)
	_badge.add_child((load(PROPS + "prop_badge_case.glb") as PackedScene).instantiate())
	var card: DeskPaper3D = DeskPaper3D.make(&"badge", 0.104, 0.30)
	card.position.y = 0.0046
	_badge.add_child(card)
	_badge_home = Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(-6.0), 0.0)), Vector3(0.214, TOP + 0.0006, 0.240))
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
	_blue_copy(_book)


## Leah keeps a copy of everything: a thin blue sheet looks out at the top of her case book, one finger wide. Nobody speaks about it.
func _blue_copy(book: Node3D, turned := Transform3D.IDENTITY) -> void:
	var sheet: Node3D = (load(PROPS + "prop_copy_sheet.glb") as PackedScene).instantiate() as Node3D
	book.add_child(sheet)
	sheet.transform = turned * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.010, 0.0195, 0.0))
	var paper := sheet.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	paper.name = "BlueCopy"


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


## A wooden stamp with a turned grip.
func _build_stamp() -> void:
	_stamp = _model("prop_wood_stamp.glb", Vector3.ZERO)
	_stamp.name = "Stamp"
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
	var legs: Node3D = (load(PROPS + "prop_leah_legs.glb") as PackedScene).instantiate() as Node3D
	_leah.add_child(legs)
	_legs.assign([legs.find_child("LegLeft", true, false), legs.find_child("LegRight", true, false)])
	_blue_copy(_leah.find_child("LeahBook", true, false) as Node3D, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-8.0)), Vector3(0.0, 1.115, 0.165))) # as the book lies in her arms
	for i: int in range(LEAHS_WAY.size()): # a smooth way through the points
		var here: Vector2 = LEAHS_WAY[i]
		var bend: Vector2 = (LEAHS_WAY[mini(i + 1, LEAHS_WAY.size() - 1)] - LEAHS_WAY[maxi(i - 1, 0)]) / 6.0
		_way.add_point(Vector3(here.x, 0.0, here.y), Vector3(-bend.x, 0.0, -bend.y), Vector3(bend.x, 0.0, bend.y))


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
	var window := _spot(Vector3(-1.75, 2.35, -2.55), Vector3(0.35, 0.75, -0.2), look["window_color"], look["window_energy"], 7.0, 40.0)
	window.light_specular = 0.35
	var rim := _spot(Vector3(-1.25, 1.95, -2.55), LEAH_AT + Vector3(0.0, 1.45, 0.0), look["window_color"], look["rim_energy"], 4.0, 24.0)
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
	# the desk lamp: a round pool of light on the papers
	var head: Vector3 = _lamp.transform * Vector3(0.088, 0.372, 0.0)
	var lamp := _spot(head, Vector3(-0.10, TOP, 0.06), look["lamp_color"], look["lamp_energy"], 1.7, 58.0)
	lamp.name = "DeskLampLight"
	lamp.spot_attenuation = 1.1
	lamp.spot_angle_attenuation = 1.3
	lamp.light_size = 0.02
	lamp.light_specular = 0.2
	lamp.light_cull_mask = 0xFFFFF
	var digits := OmniLight3D.new()
	digits.position = _clock.transform * Vector3(0.0, 0.030, 0.075)
	digits.light_color = LedClock3D.ON
	digits.light_energy = look["digits_light"]
	digits.omni_range = 0.32
	digits.light_specular = 0.6
	add_child(digits)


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
