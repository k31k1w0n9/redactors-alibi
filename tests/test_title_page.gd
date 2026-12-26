extends SceneTree

## The title page: a typed page on your desk at night. Every line is true: "Nobody started the game." You choose a line, the pen
## blacks it out from end to end, and then it is not true any more. It is the rule of the whole game: black means it never was.
## Also: Continue, the settings, and the way back from the game to the title page.

const TEST_PROGRESS: String = "user://test_title_page.cfg"
const TEST_SAVE: String = "user://test_title_page_save.json"

var _errors: Array[String] = []
var _finished: bool = false
var _main: Node
var _cs: Node
var _ss: Node


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	_cs = root.get_node("CaseState")
	_ss = root.get_node("ScreenStack")
	_cs.set("progress_path", TEST_PROGRESS)
	_cs.set("save_path", TEST_SAVE)
	for check: String in [
		"_check_the_game_opens_with_the_title", "_check_start_begins_with_the_pen", "_check_the_pen_blacks_out_the_whole_line", "_check_every_line_is_true_until_it_is_black",
		"_check_continue_only_with_a_saved_game", "_check_continue_opens_the_saved_game", "_check_a_broken_save_does_not_stop_you", "_check_the_keyboard_can_do_it", "_check_the_mouse_can_do_it",
		"_check_settings_work", "_check_escape_is_safe", "_check_quit_asks_the_game_to_close", "_check_other_keys_do_nothing",
		"_check_back_to_the_title_keeps_your_game", "_check_leaving_the_intro_saves_nothing", "_check_a_new_game_after_an_old_one_is_empty",
		"_check_lines_fit_in_every_window", "_check_the_title_is_gone_in_the_game",
	]:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(check):
			continue
		var before: int = _errors.size()
		for path: String in [TEST_PROGRESS, TEST_SAVE]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await _boot()
		_finished = false
		await call(check)
		_assert(_finished, "%s stopped early" % check)
		print("  %s: %s" % ["OK" if _errors.size() == before else "FAILED", check.trim_prefix("_check_").replace("_", " ")])
		await _shut_down()
	for e: String in _errors:
		printerr("FAIL: %s" % e)
	print("test_title_page: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
	quit(0 if _errors.is_empty() else 1)


# --- helpers -----------------------------------------------------------------------------------------------

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


func _boot() -> void:
	_ss.call("clear_all")
	_cs.call("reset_case")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _frames(4)


func _shut_down() -> void:
	Engine.time_scale = 1.0
	_ss.call("clear_all")
	_main.queue_free()
	await _frames(3)


func _reboot() -> void:
	await _shut_down()
	_cs.call("reset_case")
	await _boot()


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _alive(property: String) -> Variant: # no type: naming a class here would load it before the autoloads are ready
	var m: Variant = _main.get(property)
	return m if is_instance_valid(m) else null


func _title() -> Variant:
	return _alive("_title")


func _menu() -> Control:
	return _main.get_node("HUDLayer/PauseMenuModal") as Control


func _player() -> Node3D:
	return _main.get_node("World3D/PlayerController") as Node3D


func _until(what: Callable, message: String, seconds: float = 20.0, speed: float = 6.0) -> bool:
	Engine.time_scale = speed
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not what.call() and Time.get_ticks_msec() < end:
		await process_frame
	Engine.time_scale = 1.0
	_assert(what.call(), message)
	return what.call()


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _frames(2)


func _click(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await _frames(2)
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		root.push_input(ev, true)
		await _frames(2)


func _ready_to_choose() -> void:
	await _until(func() -> bool: return _title() != null and _title().is_waiting(), "The title page never waits for you")


func _choose(line: StringName) -> void:
	await _ready_to_choose()
	_title().choose(line)


func _save_with(clue: StringName) -> void:
	_cs.call("reset_case")
	_cs.call("discover_clue", clue)
	_cs.call("save_to_disk")
	_cs.call("reset_case")


func _in_office() -> bool:
	return not bool(_ss.call("is_modal_open")) and bool(_player().get("is_active")) and root.get_camera_3d() == _player().get("camera")


# --- the page ----------------------------------------------------------------------------------------------

func _check_the_game_opens_with_the_title() -> void:
	_assert(_title() != null and _ss.call("top_screen") == _title(), "The game does not open with the title page")
	_assert(_alive("_first_minute") == null and _alive("_morning") == null, "The intro starts before you choose anything")
	_assert(not (_main.get_node("HUDLayer/HUDController") as Control).visible, "The top bar of the office is on the title page")
	_assert(not bool(_player().get("is_active")), "The player walks in the office behind the title page")
	if _title() != null:
		_assert(_title().title_text() == "The Redactor's Alibi", "The title is '%s'" % _title().title_text())
		_assert(root.get_camera_3d() == _title().world.camera, "The picture is not the desk at night")
		_assert(_title().lines() == [&"start", &"settings", &"quit"], "Without a saved game the lines are %s" % [_title().lines()])
		_assert(_title().line_text(&"start") == "Nobody started the game.", "The first line says '%s'" % _title().line_text(&"start"))
		for text: String in _title().words():
			for banned: String in ["303", "3/03", "2211", "Hale"]:
				_assert(not text.contains(banned), "The title page says '%s'" % text)
	_finished = true


func _check_start_begins_with_the_pen() -> void:
	await _choose(&"start")
	await _until(func() -> bool: return _alive("_first_minute") != null, "Start game does not start the game")
	_assert(_ss.call("top_screen") == _alive("_first_minute") and _title() == null, "The title page is still there")
	_finished = true


func _check_the_pen_blacks_out_the_whole_line() -> void:
	await _ready_to_choose()
	_assert(_title().covered(&"start") == 0.0 and _title().read_now(&"start") == "Nobody started the game.", "A word is black before you choose")
	_title().choose(&"start")
	_assert(not _title().is_waiting(), "You can choose two lines at once")
	_title().choose(&"quit")
	var most: Array[float] = [0.0]
	var last: Array[String] = [""]
	await _until(func() -> bool:
		if _title() != null:
			most[0] = maxf(most[0], _title().covered(&"start"))
			last[0] = _title().read_now(&"start")
		return _title() == null, "The game never starts")
	_assert(most[0] >= 0.99, "The pen blacks out only %.2f of the line" % most[0])
	_assert(last[0] == "", "After the pen something of the line is left: '%s'" % last[0])
	_finished = true


## The rule of the whole game: a line is true, the pen blacks it out from end to end, and then it never was. Settings is only a tool, no pen.
func _check_every_line_is_true_until_it_is_black() -> void:
	_save_with(&"P-01")
	await _reboot()
	await _ready_to_choose()
	var page: Variant = _title().world.page
	var want: Dictionary = {
		&"continue": ["Nobody continued.", ""], &"start": ["Nobody started a new game.", ""],
		&"settings": ["Settings", "Settings"], &"quit": ["Nobody quit.", ""],
	}
	for line: StringName in _title().lines():
		_assert(page.text_of(line) == want[line][0], "%s says '%s'" % [line, page.text_of(line)])
		_assert(page.rect_of(line).end.x < page.size.x - 60.0, "The line %s runs over the edge of the paper: %.0f of %.0f" % [line, page.rect_of(line).end.x, page.size.x])
		var word: Rect2 = page.word_rect(line)
		_assert(word.has_area() == (line != &"settings"), "The pen has the wrong work on %s: %s" % [line, word])
		if word.has_area():
			_assert(page.rect_of(line).encloses(word) and word.size.x > page.rect_of(line).size.x * 0.90, "The pen does not black out the whole line of %s" % line)
		page.cover(line, 1.0)
		_assert(_title().read_now(line) == want[line][1], "Black, %s reads '%s'" % [line, _title().read_now(line)])
	# and when you come back to the title page, nothing is black
	_main.call("show_title")
	await _ready_to_choose()
	for line: StringName in _title().lines():
		_assert(_title().covered(line) == 0.0, "Back on the title page, %s is still black" % line)
	_finished = true


func _check_continue_only_with_a_saved_game() -> void:
	_save_with(&"P-01")
	await _reboot()
	await _ready_to_choose()
	_assert(_title().lines() == [&"continue", &"start", &"settings", &"quit"], "With a saved game the lines are %s" % [_title().lines()])
	_assert(_title().line_text(&"continue") == "Nobody continued." and _title().line_text(&"start") == "Nobody started a new game.", "The lines say %s" % [_title().words()])
	_assert(_title().chosen_line() == &"continue", "With a saved game, Continue should be the first choice, it is %s" % _title().chosen_line())
	_finished = true


func _check_continue_opens_the_saved_game() -> void:
	_save_with(&"P-07")
	await _reboot()
	await _choose(&"continue")
	await _until(_in_office, "Continue does not open the office")
	_assert(bool(_cs.call("has_clue", &"P-07")), "The clue of the saved game is gone")
	_assert(_title() == null and _alive("_first_minute") == null, "Something of the start is still there")
	_assert((_main.get_node("HUDLayer/HUDController") as Control).visible, "The top bar is missing after Continue")
	# a game in Case 2
	_cs.call("start_case2")
	_cs.call("save_to_disk")
	_cs.call("reset_case")
	await _reboot()
	await _choose(&"continue")
	await _until(func() -> bool: return _title() == null, "Continue never ends")
	await _frames(3)
	_assert(_cs.get("active_case") == 2 and bool(_main.get("_in_redaction")), "Continue does not go back to the desk of Case 2")
	_finished = true


func _check_a_broken_save_does_not_stop_you() -> void:
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string("not a saved game")
	f.close()
	await _reboot()
	await _choose(&"continue")
	await _until(func() -> bool: return _title() != null and _title().is_waiting(), "After a broken save you cannot choose again")
	_assert(_title().note_text() != "", "Nothing says that the saved game is broken")
	await _choose(&"start")
	await _until(func() -> bool: return _alive("_first_minute") != null, "After a broken save no new game can start")
	_finished = true


func _check_the_keyboard_can_do_it() -> void:
	await _ready_to_choose()
	_assert(_title().chosen_line() == &"start", "The keyboard starts at %s" % _title().chosen_line())
	await _key(KEY_DOWN)
	_assert(_title().chosen_line() == &"settings", "[Down] goes to %s" % _title().chosen_line())
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	_assert(_title().chosen_line() == &"start", "[Down] on the last line should go to the first, it goes to %s" % _title().chosen_line())
	await _key(KEY_UP)
	_assert(_title().chosen_line() == &"quit", "[Up] on the first line should go to the last, it goes to %s" % _title().chosen_line())
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _until(func() -> bool: return _alive("_first_minute") != null, "[Enter] does not start the game")
	_finished = true


func _check_the_mouse_can_do_it() -> void:
	await _ready_to_choose()
	await _click(Vector2(30.0, 30.0))
	_assert(_title().is_waiting(), "A click beside the page chooses something")
	var move := InputEventMouseMotion.new()
	move.position = _title().line_rect(&"settings").get_center()
	move.global_position = move.position
	root.push_input(move, true)
	await _frames(3)
	_assert(_title().chosen_line() == &"settings", "The mouse is on Settings, but the choice is %s" % _title().chosen_line())
	await _click(_title().line_rect(&"start").get_center())
	await _until(func() -> bool: return _alive("_first_minute") != null, "A click on Start game does not start the game")
	_finished = true


# --- settings, [Esc], quit ---------------------------------------------------------------------------------

func _check_settings_work() -> void:
	var sound: Node = root.get_node("AudioManager")
	var speed: Node = root.get_node("SpeedPanel")
	var volume: float = sound.get("master_volume")
	var was_low: bool = speed.get("low_quality")
	await _choose(&"settings")
	await _until(func() -> bool: return _title().is_settings_open(), "Settings does not open")
	_assert(_title().covered(&"settings") == 0.0, "The pen blacks out Settings, but you come back to it")
	var panel: Variant = _title().settings
	for row: String in ["volume", "mute", "quality", "full_screen", "clear_glass"]:
		var c: Control = panel.control(StringName(row)) as Control
		_assert(c != null and c.is_visible_in_tree(), "There is no setting for %s" % row)
	(panel.control(&"volume") as HSlider).value = 0.35
	_assert(is_equal_approx(float(sound.get("master_volume")), 0.35), "The sound setting does nothing")
	(panel.control(&"quality") as BaseButton).pressed.emit()
	_assert(bool(speed.get("low_quality")) != was_low, "The picture quality does nothing")
	(panel.control(&"clear_glass") as HSlider).value = 0.5
	_assert(is_equal_approx(float(_cs.get("optical_clarity")), 0.5), "The glass setting does nothing")
	await _key(KEY_ESCAPE)
	_assert(not _title().is_settings_open() and _title().is_waiting() and _title().chosen_line() == &"settings", "[Esc] does not close the settings")
	sound.call("set_master_volume", volume)
	speed.call("set_low_quality", was_low)
	_cs.call("set_optical_clarity", 0.0)
	# the menu in the game has the same settings
	_ss.call("clear_all")
	_ss.call("push_screen", _menu())
	await _frames(2)
	for row: String in ["volume", "mute", "quality", "full_screen", "clear_glass"]:
		_assert((_menu().get("settings").control(StringName(row)) as Control).is_visible_in_tree(), "The menu in the game has no setting for %s" % row)
	_finished = true


func _check_escape_is_safe() -> void:
	await _ready_to_choose()
	await _key(KEY_ESCAPE)
	_assert(_title() != null and _ss.call("top_screen") == _title() and _title().is_waiting(), "[Esc] on the title page changes something")
	_finished = true


func _check_quit_asks_the_game_to_close() -> void:
	await _ready_to_choose()
	var asked: Signal = _title().quit_requested
	_assert(asked.get_connections().size() == 1, "Nobody listens to Quit")
	asked.disconnect(asked.get_connections()[0]["callable"])
	var got: Array[bool] = [false]
	asked.connect(func() -> void: got[0] = true)
	_title().choose(&"quit")
	await _until(func() -> bool: return got[0], "Quit does nothing")
	_finished = true


func _check_other_keys_do_nothing() -> void:
	await _ready_to_choose()
	for code: Key in [KEY_TAB, KEY_B, KEY_T, KEY_I, KEY_R, KEY_E, KEY_G]:
		await _key(code)
		_assert(_title() != null and _ss.call("top_screen") == _title(), "[%s] works on the title page" % OS.get_keycode_string(code))
	_finished = true


# --- from the game back to the title page ------------------------------------------------------------------

func _check_back_to_the_title_keeps_your_game() -> void:
	_main.call("start_new_game")
	await _frames(3)
	_alive("_first_minute").skip()
	await _frames(3)
	_alive("_morning").skip()
	await _until(_in_office, "The office never came")
	_cs.call("discover_clue", &"P-05")
	await _key(KEY_ESCAPE)
	_assert(_ss.call("top_screen") == _menu(), "[Esc] does not open the menu")
	(_menu().get("_title_btn") as Button).pressed.emit()
	await _frames(4)
	_assert(_title() != null and _ss.call("top_screen") == _title(), "The menu does not go to the title page")
	_assert(root.get_camera_3d() == _title().world.camera, "The title page is not in the picture")
	_assert(bool(_cs.call("has_save")), "Going to the title page does not save the game")
	await _choose(&"continue")
	await _until(_in_office, "Continue does not go back")
	_assert(bool(_cs.call("has_clue", &"P-05")), "What you did since the last save is lost")
	_finished = true


func _check_leaving_the_intro_saves_nothing() -> void:
	_main.call("start_new_game")
	await _frames(3)
	for place: String in ["_first_minute", "_morning"]:
		if place == "_morning":
			_main.call("start_new_game")
			await _frames(3)
			_alive("_first_minute").skip()
			await _frames(4)
		_assert(_alive(place) != null, "%s is not open" % place)
		_ss.call("push_screen", _menu())
		await _frames(2)
		(_menu().get("_title_btn") as Button).pressed.emit()
		await _frames(4)
		_assert(_title() != null and _alive(place) == null, "From %s the menu does not go to the title page" % place)
		_assert(not bool(_cs.call("has_save")), "The intro is saved as a game")
	_finished = true


func _check_a_new_game_after_an_old_one_is_empty() -> void:
	_save_with(&"P-07")
	await _reboot()
	await _choose(&"continue")
	await _until(_in_office, "Continue does not work")
	_main.call("show_title")
	await _choose(&"start")
	await _until(func() -> bool: return _alive("_first_minute") != null, "No new game")
	_assert(not bool(_cs.call("has_clue", &"P-07")), "The new game still has a clue of the old one")
	_finished = true


# --- how it looks ------------------------------------------------------------------------------------------

func _check_lines_fit_in_every_window() -> void:
	_save_with(&"P-01")
	await _reboot()
	await _ready_to_choose()
	for window: Vector2i in [Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(1280, 720), Vector2i(1600, 1200), Vector2i(2560, 1080)]:
		root.size = window
		await _frames(4)
		var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
		var last := Rect2()
		for line: StringName in _title().lines():
			var r: Rect2 = _title().line_rect(line)
			_assert(screen.encloses(r), "%s is cut off at %s: %s" % [line, window, r])
			_assert(r.size.y >= 34.0, "%s is too small to hit at %s: %s" % [line, window, r])
			_assert(not r.intersects(last), "%s lies on the line above it at %s" % [line, window])
			last = r
	root.size = Vector2i(1920, 1080)
	_finished = true


func _check_the_title_is_gone_in_the_game() -> void:
	var world: Node3D = _title().world
	await _choose(&"start")
	await _until(func() -> bool: return _alive("_first_minute") != null, "The game never starts")
	await _frames(3)
	_assert(not is_instance_valid(world), "The desk at night stays in memory")
	_finished = true
