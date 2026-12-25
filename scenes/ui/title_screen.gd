class_name TitleScreen
extends Control

## The title: your desk at night, and a typed page with the menu. "Nobody started the game.": the pen blacks out the line, so it is not true any more.
## Mouse, or the arrow keys and [Enter]. Built by main.gd when the game opens, gone when a game starts.

signal start_requested()
signal continue_requested()
signal quit_requested()

const WORLD_AT := Vector3(120.0, 0.0, 0.0)
const PEN_WAITS: float = 0.75               # how high the pen waits over the paper

var world: TitleDesk3D
var settings: SettingsRows

var _is_busy: bool = true                   # the pen is moving, or a game is starting
var _story: Tween
var _pen_move: Tween
var _pen_at := Vector2.ZERO
var _black: ColorRect
var _panel: PanelContainer
var _back_btn: Button
var _note: TypedSlip


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_note = TypedSlip.new()
	_note.visible = false
	add_child(_note)
	_build_settings()
	_black = ColorRect.new()
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.color = Color(0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	resized.connect(_place_note)


## Builds the desk under "parent" and comes out of the dark.
func begin(parent: Node3D) -> void:
	world = TitleDesk3D.new()
	world.position = WORLD_AT
	parent.add_child(world)
	world.camera.current = true
	var on_page: Array[StringName] = [&"start", &"settings", &"quit"]
	if CaseState.has_save():
		on_page.push_front(&"continue")
	world.page.set_lines(on_page)
	world.page.choose(on_page[0])
	_hold_pen(world.page.pen_rest(on_page[0]), PEN_WAITS)
	AudioManager.prepare_opening()
	AudioManager.set_loop(&"room_hum", 0.8)
	_story = create_tween()
	_story.tween_property(_black, "color:a", 0.0, 1.1)
	_story.parallel().tween_method(world.lean_in, 0.0, 1.0, 2.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_story.parallel().tween_callback(func() -> void: _is_busy = false).set_delay(1.5)


# --- what is on it -----------------------------------------------------------------------------------------

func lines() -> Array[StringName]:
	return world.page.lines


func line_text(line: StringName) -> String:
	return world.page.text_of(line)


func title_text() -> String:
	return tr("TITLE_NAME")


func chosen_line() -> StringName:
	return world.page.chosen


func covered(line: StringName) -> float:
	return world.page.covered(line)


## What a line says after the pen.
func read_now(line: StringName) -> String:
	return world.page.read_now(line)


func note_text() -> String:
	return _note.text if _note.visible else ""


func words() -> PackedStringArray:
	var out := PackedStringArray([tr("TITLE_BY"), title_text()])
	for line: StringName in lines():
		out.append(line_text(line))
	return out


## Where a line is on the screen.
func line_rect(line: StringName) -> Rect2:
	var on_page: Rect2 = world.page.rect_of(line)
	var r := Rect2(world.screen_at(on_page.position), Vector2.ZERO)
	for corner: Vector2 in [Vector2(on_page.end.x, on_page.position.y), on_page.end, Vector2(on_page.position.x, on_page.end.y)]:
		r = r.expand(world.screen_at(corner))
	return r


func is_waiting() -> bool:
	return not _is_busy and not is_settings_open()


func is_settings_open() -> bool:
	return _panel.visible


# --- what you can do ---------------------------------------------------------------------------------------

## Moves to a line, without starting it.
func select(line: StringName) -> void:
	if not is_waiting() or line == chosen_line():
		return
	world.page.choose(line)
	AudioManager.play_pen_tap()
	_move_pen(world.page.pen_rest(line))


func choose(line: StringName) -> void:
	if not is_waiting() or not lines().has(line):
		return
	select(line)
	_note.visible = false
	if line == &"settings":
		AudioManager.play_paper_rustle()
		settings.refresh()
		_panel.visible = true
		_back_btn.grab_focus()
		return
	_is_busy = true
	_stop_moves()
	var from: Vector2 = _pen_at
	var start: Vector2 = world.page.pen_place(line, 0.0)
	_story = create_tween()
	var rest: Vector2 = world.page.pen_rest(line)
	_story.tween_method(func(k: float) -> void: _hold_pen(from.lerp(start, k), PEN_WAITS * (1.0 - k)), 0.0, 1.0, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_story.tween_callback(AudioManager.set_loop.bind(&"pen", 1.0))
	_story.tween_method(_black_out.bind(line), 0.0, 1.0, 0.18 + start.distance_to(world.page.pen_place(line, 1.0)) / 1900.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_story.tween_callback(AudioManager.set_loop.bind(&"pen", 0.0))
	_story.tween_interval(0.08) # the pen goes away, so you can see the black line
	_story.tween_method(func(k: float) -> void: _hold_pen(world.page.pen_place(line, 1.0).lerp(rest, k), PEN_WAITS * k), 0.0, 1.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_story.tween_interval(0.55)
	_story.tween_property(_black, "color:a", 1.0, 0.55)
	_story.parallel().tween_callback(AudioManager.set_loop.bind(&"room_hum", 0.0)).set_delay(0.2)
	_story.tween_interval(0.12)
	_story.tween_callback(_go.bind(line))


## The saved game does not open: the line can be read again, and a slip says why.
func say_broken() -> void:
	_is_busy = false
	world.page.cover(&"continue", 0.0)
	_note.text = tr("TITLE_BROKEN")
	_note.visible = true
	_place_note()
	AudioManager.set_loop(&"room_hum", 0.8)
	_black.color.a = 0.0
	select(&"start")


func close_settings() -> void:
	_panel.visible = false
	AudioManager.play_ui_click()


## Before it goes away.
func be_quiet() -> void:
	AudioManager.set_loop(&"room_hum", 0.0)
	AudioManager.set_loop(&"pen", 0.0)


func _go(line: StringName) -> void:
	match line:
		&"start":
			start_requested.emit()
		&"continue":
			continue_requested.emit()
		&"quit":
			quit_requested.emit()


func _black_out(amount: float, line: StringName) -> void:
	world.page.cover(line, amount)
	_hold_pen(world.page.pen_place(line, amount), 0.0)


func _hold_pen(at: Vector2, height: float) -> void:
	_pen_at = at
	world.set_pen(at, height)


func _move_pen(to: Vector2) -> void:
	if _pen_move != null and _pen_move.is_valid():
		_pen_move.kill()
	var from: Vector2 = _pen_at
	_pen_move = create_tween()
	_pen_move.tween_method(func(k: float) -> void: _hold_pen(from.lerp(to, k), PEN_WAITS), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _stop_moves() -> void:
	for t: Tween in [_story, _pen_move]:
		if t != null and t.is_valid():
			t.kill()
	world.lean_in(1.0)
	_black.color.a = 0.0


# --- the player's hand -------------------------------------------------------------------------------------

func _line_under(at: Vector2) -> StringName:
	for line: StringName in lines():
		if line_rect(line).grow_individual(14.0, 6.0, 60.0, 6.0).has_point(at):
			return line
	return &""


func _gui_input(event: InputEvent) -> void:
	if not is_waiting():
		return
	if event is InputEventMouseMotion:
		var under: StringName = _line_under((event as InputEventMouseMotion).global_position)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if under != &"" else Control.CURSOR_ARROW
		if under != &"":
			select(under)
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var line: StringName = _line_under((event as InputEventMouseButton).global_position)
		if line != &"":
			choose(line)


func _unhandled_input(event: InputEvent) -> void:
	if ScreenStack.top_screen() != self:
		return
	if is_settings_open():
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			close_settings()
		return
	if not is_waiting():
		return
	var all: Array[StringName] = lines()
	var step: int = (1 if event.is_action_pressed("ui_down") else 0) - (1 if event.is_action_pressed("ui_up") else 0)
	if step != 0:
		get_viewport().set_input_as_handled()
		select(all[posmod(all.find(chosen_line()) + step, all.size())])
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		choose(chosen_line())


# --- settings and the slip ---------------------------------------------------------------------------------

func _place_note() -> void:
	_note.put_at(Vector2(size.x * 0.5, size.y - 64.0))


func _build_settings() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(800.0, 0.0)
	_panel.visible = false
	center.add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_panel.add_child(box)
	var head := Label.new()
	head.text = tr("TITLE_SETTINGS")
	head.add_theme_font_size_override("font_size", 30)
	head.add_theme_color_override("font_color", Color(0.906, 0.933, 0.953))
	box.add_child(head)
	settings = SettingsRows.new()
	box.add_child(settings)
	_back_btn = Button.new()
	_back_btn.text = tr("SETTINGS_BACK")
	_back_btn.pressed.connect(close_settings)
	box.add_child(_back_btn)
