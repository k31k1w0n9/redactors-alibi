class_name FirstMinute
extends Control

## The first minute of a new game: a page, a pen and a locked door.
## The player holds the mouse button and draws over a line. Then that line never happened.
##
## This screen moves the pen, waits for the player's hand, and tells FirstMinute3D when to open, darken and turn.
## There is no help text on purpose: the pen rests where the next line starts, and shows the way after a while.
## At the end, in the dark, Hale's handwriting says what the pen does. What this page was, nobody says before Case 5.

signal finished()

const REST_BEFORE_NUDGE: float = 4.0
const HOVER: float = 0.5
const WORLD_AT := Vector3(120.0, 0.0, 0.0)

var world: FirstMinute3D
var page: FirstMinutePage
var step: StringName = &"ARRIVE"            # ARRIVE, LINE_1, OPENING, WRITING, LINE_2, DARK, DATE, CUT, THOUGHT
var can_skip: bool = false
var thought: HandLine                       # what Hale thinks, in the dark at the end

var _story: Tween                           # everything that happens without the player
var _black: ColorRect
var _skip_label: Label
var _pen: Vector2 = Vector2.ZERO            # where the tip is, in page pixels
var _pen_height: float = 1.0
var _aim: Vector2 = Vector2.ZERO            # where the mouse wants it
var _mouse: Vector2 = Vector2.ZERO
var _mouse_start: Vector2 = Vector2.ZERO
var _has_moved: bool = false                # did the player take the pen for this line?
var _is_pressed: bool = false
var _is_drawing: bool = false
var _idle: float = 0.0
var _ticks: int = 0
var _pen_speed: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_black = ColorRect.new()
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.color = Color(0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	thought = HandLine.new()
	thought.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(thought)
	_skip_label = PaperLook.label(tr("OPENING_SKIP"), 18, Color(0.62, 0.72, 0.80, 0.75))
	_skip_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_label.offset_left = -190.0
	_skip_label.offset_right = -32.0
	_skip_label.offset_top = -54.0
	_skip_label.offset_bottom = -24.0
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_label.visible = false
	add_child(_skip_label)


## Everything that appears by hand in the dark.
static func written_words() -> PackedStringArray:
	return PackedStringArray([TranslationServer.translate("OPENING_THOUGHT_1"), TranslationServer.translate("OPENING_THOUGHT_2")])


## Builds the corridor under "parent" and starts.
func begin(parent: Node3D, may_skip: bool) -> void:
	can_skip = may_skip
	_skip_label.visible = can_skip
	world = FirstMinute3D.new()
	world.position = WORLD_AT
	parent.add_child(world)
	page = world.page
	page.line_blackened.connect(_on_line_blackened)
	world.camera.current = true
	world.set_focus(2.4)
	_sound("prepare_opening")
	_pen = page.line_start(0) + Vector2(360.0, 420.0)
	world.set_pen(_pen, 1.0)
	_arrive()


## Leaves the scene at once.
func skip() -> void:
	_cut()
	thought.clear()
	finished.emit()


## The two ends of the line that is next, on the screen.
func line_on_screen() -> PackedVector2Array:
	return PackedVector2Array([world.screen_at(page.line_start(page.next_line)), world.screen_at(page.line_end(page.next_line))])


# --- what happens without the player -----------------------------------------------------------------------

func _new_story() -> Tween:
	if _story != null and _story.is_valid():
		_story.kill()
	_story = create_tween()
	return _story


func _arrive() -> void:
	var t: Tween = _new_story()
	t.tween_interval(0.5)
	t.tween_callback(_loop.bind(&"room_hum", 1.0))
	t.tween_property(_black, "color:a", 0.0, 1.3)
	t.parallel().tween_method(world.set_focus, 2.4, 0.34, 1.0).set_delay(1.0)
	world.move_eye(t.parallel(), &"line_1", 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	world.move_hand(t.parallel(), &"away", &"line_1", 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.9)
	t.parallel().tween_callback(_sound.bind("play_paper_rustle")).set_delay(0.95)
	_pen_to(t, page.line_start(0), 0.7)
	t.tween_callback(_wait_for_hand.bind(&"LINE_1"))


## The pen flies to a place on the page and comes down there.
func _pen_to(t: Tween, to: Vector2, seconds: float) -> void:
	t.tween_method(_fly.bind([Vector2.INF], to), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _fly(k: float, from: Array, to: Vector2) -> void:
	if from[0] == Vector2.INF:
		from[0] = _pen
		from.append(_pen_height)
	_pen = (from[0] as Vector2).lerp(to, k)
	_pen_height = lerpf(float(from[1]), 0.0, k) + 0.7 * sin(PI * k)


## The pen rests at the start of the line and leaves a small drop of ink. From here it is the player's.
func _wait_for_hand(next_step: StringName) -> void:
	step = next_step
	_has_moved = false
	_is_drawing = false
	_idle = 0.0
	_ticks = 0
	page.rest_pen(page.next_line)
	_sound("play_pen_tap")
	_mouse_start = world.screen_at(page.line_start(page.next_line))
	_mouse = _mouse_start
	_aim = page.line_start(page.next_line)
	if DisplayServer.get_name() != "headless" and get_window().has_focus():
		get_viewport().warp_mouse(_mouse_start) # the pen lies under your hand


func _on_line_blackened(index: int) -> void:
	_is_drawing = false
	_loop(&"pen", 0.0)
	if index == 0:
		_open_the_door()
	else:
		_turn_off_the_light()


func _open_the_door() -> void:
	step = &"OPENING"
	world.set_handle(0.0)
	var t: Tween = _new_story()
	t.tween_property(self, "_pen_height", 1.0, 0.45)
	world.move_hand(t, &"line_1", &"low", 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	world.move_eye(t.parallel(), &"open", 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_method(world.set_focus, 0.34, 2.9, 0.8)
	t.parallel().tween_callback(_sound.bind("play_door_unlock")).set_delay(0.95)
	t.parallel().tween_method(world.set_handle, 0.0, 1.0, 0.20).set_delay(1.18)
	t.tween_callback(_sound.bind("play_door_creak"))
	t.tween_method(world.set_door, 0.0, 1.0, 2.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_method(world.set_handle, 1.0, 0.0, 0.35).set_delay(0.35)
	t.parallel().tween_callback(_loop.bind(&"room_hum", 1.9)).set_delay(0.7)
	t.tween_callback(func() -> void: page.show_line_2(1.0))
	t.tween_interval(0.75)
	# back to the page: the hand writes a note
	world.move_hand(t, &"low", &"line_2", 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	world.move_eye(t.parallel(), &"line_2", 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_method(world.set_focus, 2.9, 0.34, 0.8).set_delay(0.3)
	t.tween_callback(func() -> void: step = &"WRITING")
	_pen_to(t, page.write_note(0.0)["at"], 0.55)
	t.tween_method(_write, 0.0, 1.0, 2.5)
	t.tween_callback(_loop.bind(&"pen", 0.0))
	t.tween_interval(0.25)
	_pen_to(t, page.line_start(1), 0.65)
	t.tween_callback(_wait_for_hand.bind(&"LINE_2"))


func _write(k: float) -> void:
	var pen: Dictionary = page.write_note(k)
	_pen = pen["at"]
	_pen_height = pen["height"]
	_loop(&"pen", 0.5 if _pen_height < 0.05 else 0.0, 1.55)


func _turn_off_the_light() -> void:
	step = &"DARK"
	var t: Tween = _new_story()
	t.tween_property(self, "_pen_height", 0.6, 0.30)
	t.tween_callback(func() -> void:
		world.set_room_level(0.0)
		_loop(&"room_hum", 0.0)
		_sound("play_light_off")
	)
	t.tween_interval(1.7)
	# now the pen goes on alone
	t.tween_callback(func() -> void: step = &"DATE")
	_pen_to(t, page.date_start(), 1.9)
	world.move_hand(t.parallel(), &"line_2", &"date", 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	world.move_eye(t.parallel(), &"date", 1.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_sound.bind("play_pen_tap"))
	t.tween_interval(0.42)
	t.tween_callback(_loop.bind(&"pen", 1.0))
	t.tween_method(func(k: float) -> void: _pen = page.ink_date(k), 0.0, 0.62, 0.20)
	t.tween_callback(_cut)
	t.tween_interval(0.7)
	t.tween_callback(func() -> void: step = &"THOUGHT")
	for line: String in FirstMinute.written_words():
		thought.write_on(t, line)
		t.tween_interval(1.5)
		t.tween_property(thought, "modulate:a", 0.0, 0.35)
	t.tween_callback(func() -> void: finished.emit())


func _cut() -> void:
	step = &"CUT"
	_black.color.a = 1.0
	_skip_label.visible = false
	_loop(&"pen", 0.0)
	_loop(&"room_hum", 0.0)


# --- the player's hand -------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	_mouse = (event as InputEventMouse).position
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_is_pressed = event.is_pressed()
		_has_moved = _has_moved or _is_pressed
	elif _mouse.distance_to(_mouse_start) > 6.0:
		_has_moved = true
	_idle = 0.0
	accept_event()


func _process(delta: float) -> void:
	if world == null:
		return
	var is_open: bool = ScreenStack.top_screen() == self
	_stop_or_go(is_open)
	if not is_open:
		return
	_time += delta
	if step == &"LINE_1" or step == &"LINE_2":
		_follow_hand(delta)
		_answer_ink(delta)
	world.set_pen(_pen, _pen_height)


## While the menu lies over the scene, everything waits.
func _stop_or_go(is_open: bool) -> void:
	if DisplayServer.get_name() != "headless":
		var wanted: Input.MouseMode = Input.MOUSE_MODE_HIDDEN if is_open else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != wanted:
			Input.mouse_mode = wanted
	if (world.process_mode == Node.PROCESS_MODE_DISABLED) == not is_open:
		return
	world.process_mode = Node.PROCESS_MODE_INHERIT if is_open else Node.PROCESS_MODE_DISABLED
	_is_pressed = false
	if _story != null and _story.is_valid():
		if is_open:
			_story.play()
		else:
			_story.pause()
	if not is_open:
		_loop(&"pen", 0.0)


func _follow_hand(delta: float) -> void:
	_idle += delta
	if not _has_moved:
		if _idle > REST_BEFORE_NUDGE:
			_show_the_way()
		return
	_aim = world.page_at(_mouse).clamp(Vector2(-60.0, -40.0), FirstMinutePage.PAGE + Vector2(60.0, 40.0))
	var before: Vector2 = _pen
	var pull: float = 1.0 - exp(-delta * (15.0 if _is_pressed else 26.0))
	var way: Vector2 = (_aim - _pen) * pull
	_pen += way.limit_length(2400.0 * delta) if _is_pressed else way # a pressed pen is heavy
	_pen_height = move_toward(_pen_height, 0.0 if _is_pressed else HOVER, delta * 9.0)
	_pen_speed = lerpf(_pen_speed, before.distance_to(_pen) / maxf(delta, 0.001), 0.35)
	if _is_pressed and _pen_height < 0.12:
		_pen = page.ink_to(_pen, not _is_drawing)
		_is_drawing = step == &"LINE_1" or step == &"LINE_2" # the last bit of ink may have finished the line
		if page.covered(0) > 0.0:
			CaseState.remember_first_line()
		if _is_drawing:
			_loop(&"pen", clampf(_pen_speed / 900.0, 0.0, 1.0))
	elif _is_drawing:
		_is_drawing = false
		page.lift_pen()
		_loop(&"pen", 0.0)


## Nobody moved for a while: the pen shows in the air what it wants, then rests again.
func _show_the_way() -> void:
	var k: float = fmod(_idle - REST_BEFORE_NUDGE, 5.0) / 2.2
	var there: float = smoothstep(0.0, 0.62, k) - smoothstep(0.68, 1.0, k)
	_pen = page.line_start(page.next_line).lerp(page.line_end(page.next_line), there)
	_pen_height = 0.26 * smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.92, 1.0, k))


## The door and the lamp feel the ink before the line is full.
func _answer_ink(delta: float) -> void:
	var black: float = page.covered()
	if step == &"LINE_1":
		var tick: int = int(black * 4.0)
		if tick > _ticks:
			_ticks = tick
			_sound("play_lock_tick")
			world.set_handle(0.10)
		else:
			world.set_handle(maxf(0.0, world.get_handle() - delta * 0.7))
	elif black > 0.02:
		var shake: float = 0.5 + 0.5 * sin(_time * 47.0) * sin(_time * 13.7)
		world.set_room_level(1.0 - black * (0.16 + 0.30 * shake))


# --- sound -------------------------------------------------------------------------------------------------

func _sound(method: String) -> void:
	AudioManager.call(method)


func _loop(id: StringName, level: float, pitch: float = 1.0) -> void:
	AudioManager.set_loop(id, level, pitch)


func _exit_tree() -> void:
	_loop(&"pen", 0.0)
	_loop(&"room_hum", 0.0)
