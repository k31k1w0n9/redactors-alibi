class_name MorningDesk
extends Control

## Between the first minute and Case 1: a phone rings in the dark, and you sit at your own desk.
## You pick up, take your new badge, and Leah brings tea and your case book. [E] or a click does everything.
##
## Nobody says how much time went by, or if the room with the pen was real. Keep it that way.
## People say "Auditor" or "you", never "he" or "she".

signal finished()

const WORLD_AT := Vector3(120.0, 0.0, 0.0)
const RING_EVERY: float = 2.7
const LEAH_LINES: PackedStringArray = ["MORNING_LEAH_1", "MORNING_LEAH_2", "MORNING_LEAH_3", "MORNING_LEAH_4", "MORNING_LEAH_5"]
const NEAR_AT: int = 3
const CALL_LINES: PackedStringArray = ["MORNING_CALL_1", "MORNING_CALL_2"]

var world: MorningDesk3D
var step: StringName = &"RING"              # RING, CALL, BADGE, LEAH, BOOK, GO
var can_skip: bool = false

var _story: Tween                           # everything that happens without the player
var _on_press: Callable = Callable()        # what [E] does now. Empty: the scene is busy
var _line: int = 0
var _ring_in: float = 0.35
var _black: ColorRect
var _shade: TextureRect
var _name: Label
var _text: Label
var _when: TypedSlip
var _ask: TypedSlip
var _skip_label: Label


## Everything that is said aloud.
static func spoken_words() -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in CALL_LINES + LEAH_LINES:
		out.append(TranslationServer.translate(key))
	return out


## Everything that is typed on a slip, a note or the badge.
static func typed_words() -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in ["MORNING_ANSWER", "MORNING_TAKE_BADGE", "MORNING_TAKE_BOOK", "MORNING_LEAVE"]:
		out.append(TypedSlip.plain(TranslationServer.translate(key)))
	out.append(String(TranslationServer.translate("MORNING_WHEN")).replace("{time}", "07:12"))
	out.append(" ".join(DeskPaper.words(&"badge_slip")))
	out.append_array(DeskPaper.words(&"notes"))
	out.append_array(DeskPaper.words(&"badge"))
	return out


static func all_words() -> PackedStringArray:
	return spoken_words() + typed_words()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shade = TextureRect.new() # a soft dark edge behind the words
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.01, 0.02, 0.0))
	g.set_color(1, Color(0.0, 0.01, 0.02, 0.86))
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
	_ask = TypedSlip.new()
	add_child(_ask)
	_when = TypedSlip.new()
	add_child(_when)
	_black = ColorRect.new()
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.color = Color(0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_skip_label = PaperLook.label(tr("OPENING_SKIP"), 18, Color(0.62, 0.72, 0.80, 0.75))
	_skip_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_label.offset_left = -190.0
	_skip_label.offset_right = -32.0
	_skip_label.offset_top = -54.0
	_skip_label.offset_bottom = -24.0
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_label.visible = false
	add_child(_skip_label)
	resized.connect(_place_slips)
	_say("", "")
	_ask_for("")
	_when.modulate.a = 0.0


func _words(font_size: int, color: Color, top: float, bottom: float) -> Label:
	var l: Label = PaperLook.label("", font_size, color)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = top
	l.offset_bottom = bottom
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.01, 0.02, 0.9))
	add_child(l)
	return l


## Builds the desk under "parent" and starts in the dark.
func begin(parent: Node3D, may_skip: bool) -> void:
	can_skip = may_skip
	_skip_label.visible = can_skip
	world = MorningDesk3D.new()
	world.position = WORLD_AT
	parent.add_child(world)
	world.camera.current = true
	AudioManager.prepare_opening()
	world.set_ringing(true)
	var t: Tween = _new_story()
	t.tween_interval(1.5)
	t.tween_property(_black, "color:a", 0.0, 0.9)
	t.parallel().tween_property(_when, "modulate:a", 1.0, 0.5).set_delay(0.8)
	_show_time("07:12")
	t.tween_interval(0.5)
	t.tween_callback(_wait_for_press.bind("MORNING_ANSWER", _pick_up))


## Leaves the scene at once.
func skip() -> void:
	step = &"GO"
	_on_press = Callable()
	_black.color.a = 1.0
	finished.emit()


## Does the scene wait for [E] or a click?
func is_waiting() -> bool:
	return _on_press.is_valid()


## What is being said now.
func line_text() -> String:
	return _text.text


# --- the story ---------------------------------------------------------------------------------------------

func _new_story() -> Tween:
	if _story != null and _story.is_valid():
		_story.kill()
	_story = create_tween()
	return _story


func _wait_for_press(ask: String, then: Callable) -> void:
	_ask_for(ask)
	_on_press = then


func _press() -> void:
	if not _on_press.is_valid():
		return
	var then: Callable = _on_press
	_on_press = Callable()
	_ask_for("")
	then.call()


func _pick_up() -> void:
	step = &"CALL"
	world.set_ringing(false)
	AudioManager.play_receiver(false)
	var t: Tween = _new_story()
	t.tween_property(_when, "modulate:a", 0.0, 0.4)
	t.parallel().tween_method(world.set_receiver, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	world.move_eye(t.parallel(), &"call", 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_next_line.bind(0))


func _next_line(index: int) -> void:
	_line = index
	var lines: PackedStringArray = CALL_LINES if step == &"CALL" else LEAH_LINES
	_say(tr("MORNING_CARETAKER" if step == &"CALL" else "MORNING_LEAH"), tr(lines[index]))
	var seconds: float = 0.35 + _text.text.length() * 0.028
	if step == &"LEAH":
		world.say(seconds, 1.0 if index == 0 or index == lines.size() - 1 else 0.0)
	var t: Tween = _new_story()
	t.tween_property(_text, "visible_ratio", 1.0, seconds).from(0.0)
	if step == &"LEAH" and index >= NEAR_AT: # closer for the call that nobody answered, then back for the book
		world.move_eye(t.parallel(), &"leah_near" if index == NEAR_AT else &"leah", 1.5 if index == NEAR_AT else 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var is_last: bool = index == lines.size() - 1
	var then: Callable = _next_line.bind(index + 1)
	if is_last:
		then = _hang_up if step == &"CALL" else _take_book
	t.tween_callback(_wait_for_press.bind("MORNING_TAKE_BOOK" if is_last and step == &"LEAH" else "MORNING_NEXT", then))


## 23 minutes go by on the clock. That is all the time the police need.
func _hang_up() -> void:
	_say("", "")
	var t: Tween = _new_story()
	t.tween_method(world.set_receiver, 1.0, 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	world.move_eye(t.parallel(), &"clock", 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_callback(AudioManager.play_receiver.bind(true)).set_delay(0.55)
	t.tween_interval(0.35)
	t.tween_method(_turn_clock, 12.0, 35.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(world.put_badge.bind(true))
	t.tween_interval(0.6)
	world.move_eye(t, &"badge", 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void: step = &"BADGE")
	t.tween_interval(0.4)
	t.tween_callback(_wait_for_press.bind("MORNING_TAKE_BADGE", _take_badge))


func _turn_clock(value: float) -> void:
	if floori(value) != world.shown_minutes():
		AudioManager.play_clock_flap()
	world.set_minutes(value)


## While you look at the badge, somebody comes in.
func _take_badge() -> void:
	AudioManager.play_paper_rustle()
	var t: Tween = _new_story()
	t.tween_method(world.set_badge, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.5)
	for i: int in range(4):
		t.tween_callback(AudioManager.play_footstep.bind(false))
		t.tween_interval(0.36)
	t.tween_callback(AudioManager.play_mug)
	t.tween_callback(world.set_leah_here.bind(true))
	t.tween_interval(0.35)
	t.tween_method(world.set_badge, 1.0, 2.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	world.move_eye(t.parallel(), &"leah", 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.15)
	t.parallel().tween_method(world.set_focus, 0.95, 1.9, 1.0).set_delay(0.2)
	t.tween_callback(func() -> void: step = &"LEAH")
	t.tween_callback(_next_line.bind(0))


func _take_book() -> void:
	step = &"BOOK"
	_say("", "")
	var t: Tween = _new_story()
	world.move_eye(t, &"book", 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_method(world.set_focus, 1.9, 0.95, 0.7)
	t.parallel().tween_method(world.set_book, 0.01, 1.0, 0.55).set_delay(0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_callback(AudioManager.play_paper_rustle).set_delay(0.45)
	t.tween_interval(0.7)
	t.tween_callback(_wait_for_press.bind("MORNING_LEAVE", _leave))


func _leave() -> void:
	step = &"GO"
	var t: Tween = _new_story()
	t.tween_property(_black, "color:a", 1.0, 0.55)
	t.parallel().tween_callback(AudioManager.play_door_unlock).set_delay(0.35)
	t.tween_interval(0.55)
	t.tween_callback(func() -> void: finished.emit())


# --- words on the screen -----------------------------------------------------------------------------------

func _say(who: String, what: String) -> void:
	_name.text = who
	_text.text = what
	_shade.visible = what != ""


func _show_time(time: String) -> void:
	_when.text = tr("MORNING_WHEN").replace("{time}", time)
	_place_slips()


func _ask_for(key: String) -> void:
	_ask.visible = key != ""
	if key != "":
		_ask.text = tr(key)
		_place_slips()


func _place_slips() -> void:
	_ask.put_at(Vector2(size.x * 0.5, size.y - 78.0))
	_when.position = Vector2(48.0, 48.0)


# --- the player's hand -------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_press()


func _unhandled_input(event: InputEvent) -> void:
	if ScreenStack.top_screen() == self and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_press()


func _process(delta: float) -> void:
	if world == null:
		return
	var is_open: bool = ScreenStack.top_screen() == self
	_stop_or_go(is_open)
	if is_open and step == &"RING":
		_ring_in -= delta
		if _ring_in <= 0.0:
			_ring_in = RING_EVERY
			AudioManager.play_phone_ring()


## While the menu lies over the scene, everything waits.
func _stop_or_go(is_open: bool) -> void:
	if (world.process_mode == Node.PROCESS_MODE_DISABLED) == not is_open:
		return
	world.process_mode = Node.PROCESS_MODE_INHERIT if is_open else Node.PROCESS_MODE_DISABLED
	if _story != null and _story.is_valid():
		if is_open:
			_story.play()
		else:
			_story.pause()
