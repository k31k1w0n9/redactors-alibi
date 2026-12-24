extends SceneTree

## The scene between the pen and Case 1: the phone rings in the dark, your own desk, the badge, Leah with tea and the case book.
## Then the key lines in Office 304: each key is shown once, right when it is needed.
## Also: Victor's list, the skip, the menu, saved games and "Restart Case 1".

const TEST_PROGRESS: String = "user://test_morning_desk.cfg"
const TEST_SAVE: String = "user://test_morning_desk_save.json"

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
	for check: String in [
		"_check_phone_rings_in_the_dark", "_check_the_whole_morning", "_check_the_mouse_can_do_it_too", "_check_the_morning_tells_the_facts",
		"_check_words_are_short", "_check_nothing_pops_into_view", "_check_first_time_has_no_skip", "_check_seen_before_can_skip", "_check_menu_stops_the_scene",
		"_check_restart_goes_to_your_desk", "_check_a_save_can_be_loaded_at_the_desk", "_check_leah_can_blink",
		"_check_typed_letters_are_all_there", "_check_each_key_is_shown_once", "_check_only_one_line_asks_for_a_key", "_check_a_key_you_know_is_not_shown",
		"_check_key_lines_stay_out_of_case_2", "_check_key_lines_do_not_repeat_the_goal", "_check_victors_list_is_only_a_thing",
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
	print("test_morning_desk: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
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
	await _boot()


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _alive(property: String) -> Variant: # no type: naming a class here would load it before the autoloads are ready
	var m: Variant = _main.get(property)
	return m if is_instance_valid(m) else null


func _desk() -> Variant:
	return _alive("_morning")


func _tips() -> Variant:
	return _main.get_node_or_null("HUDLayer/KeyTips")


func _tip() -> StringName:
	return _tips().shown_tip() if _tips() != null else &"?"


func _menu() -> Control:
	return _main.get_node("HUDLayer/PauseMenuModal") as Control


func _player() -> Node3D:
	return _main.get_node("World3D/PlayerController") as Node3D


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
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		root.push_input(ev, true)
		await _frames(2)


func _until(what: Callable, message: String, seconds: float = 20.0, speed: float = 6.0) -> bool:
	Engine.time_scale = speed
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not what.call() and Time.get_ticks_msec() < end:
		await process_frame
	Engine.time_scale = 1.0
	_assert(what.call(), message)
	return what.call()


## Skips the first minute. It must have been seen, or it cannot be skipped.
func _go_to_desk() -> void:
	_alive("_first_minute").skip()
	await _until(func() -> bool: return _desk() != null, "The desk never came")
	await _frames(2)


func _go_to_office() -> void:
	await _go_to_desk()
	_desk().skip()
	await _until(func() -> bool: return _desk() == null and not _ss.call("is_modal_open"), "The office never came")
	await _frames(3)


## Presses the key as soon as the scene waits for it, until the scene is over. Returns every step in order.
func _play_morning(press: Callable) -> Array[StringName]:
	var steps: Array[StringName] = []
	var end: int = Time.get_ticks_msec() + 60000
	Engine.time_scale = 6.0
	while _desk() != null and Time.get_ticks_msec() < end:
		if steps.is_empty() or steps[-1] != _desk().step:
			steps.append(_desk().step)
		if _desk().is_waiting():
			await press.call()
		await process_frame
	Engine.time_scale = 1.0
	_assert(_desk() == null, "The morning never ended, last step %s" % [steps])
	return steps


func _walk(seconds: float) -> void:
	Input.action_press("move_left")
	await _wait(seconds)
	Input.action_release("move_left")
	await _frames(2)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## Puts the player at a free place where the middle of the screen is on the clue.
func _look_at_clue(id: StringName) -> void:
	var p: Node3D = _player()
	var box: Node3D = _main.find_child("Clue_%s" % id, true, false) as Node3D
	var at: Vector3 = (box.find_children("*", "CollisionShape3D", true, false)[0] as Node3D).global_position
	for away: float in [1.0, 1.3, 1.6, 0.8]:
		for a: int in range(16):
			p.global_position = Vector3(at.x + cos(a * TAU / 16.0) * away, 0.05, at.z + sin(a * TAU / 16.0) * away)
			var way: Vector3 = at - (p.global_position + Vector3(0.0, 1.58, 0.0))
			p.rotation.y = atan2(-way.x, -way.z)
			(p.get("camera") as Camera3D).rotation.x = atan2(way.y, Vector2(way.x, way.z).length())
			await physics_frame
			await physics_frame
			if p.get("_last_clue_id") == id:
				await _frames(3)
				return
	_assert(false, "No free place to look at %s" % id)


func _known_clues() -> Array:
	return _cs.get("discovered_clues")


# --- the phone, the desk, the badge, Leah ------------------------------------------------------------------

func _check_phone_rings_in_the_dark() -> void:
	var minute: Variant = _alive("_first_minute")
	minute.page.ink_to(minute.page.line_start(0), true)
	minute._on_line_blackened(1)
	await _until(func() -> bool: return minute.step == &"DATE", "The pen never went to the date")
	await _until(func() -> bool: return minute.phone_rings >= 1, "The phone does not ring while the pen moves in the dark")
	_assert(minute.step == &"DATE", "The phone rings too late: %s" % minute.step)
	await _until(func() -> bool: return _desk() != null, "After the first minute the desk never came")
	_assert(_desk() != null and _desk().step == &"RING", "The desk does not start with the ringing phone")
	_finished = true


func _check_the_whole_morning() -> void:
	await _go_to_desk()
	var world: Variant = _desk().world
	_assert(root.get_camera_3d() == world.camera, "The picture is not taken at the desk")
	_assert(not (_main.get_node("HUDLayer/HUDController") as Control).visible, "The top bar of the office is on the screen at the desk")
	_assert(world.clock_text() == "07:12", "The clock shows %s, not 07:12" % world.clock_text())
	_assert(not world.is_leah_here(), "Leah is there before the phone rings")
	var seen: Dictionary = {}
	var press := func() -> void:
		seen[_desk().step] = {"clock": world.clock_text(), "leah": world.is_leah_here(), "mug": world.is_mug_here(), "line": _desk().line_text()}
		await _key(KEY_E)
	var steps: Array[StringName] = await _play_morning(press)
	_assert(" ".join(steps) == "RING CALL BADGE LEAH BOOK GO", "The steps are %s" % [steps])
	_assert(seen[&"BADGE"]["clock"] == "07:35", "After the call the clock shows %s. The police needed 23 minutes" % seen[&"BADGE"]["clock"])
	_assert(not seen[&"RING"]["mug"] and seen[&"LEAH"]["mug"], "The tea does not come with Leah")
	_assert(seen[&"LEAH"]["leah"], "Leah is not there when she talks")
	_assert(not _ss.call("is_modal_open") and _player().get("is_active"), "After the morning the player cannot walk in Office 304")
	_assert(root.get_camera_3d() == _player().get("camera"), "After the morning the picture is not from the office")
	_assert((_main.get_node("HUDLayer/HUDController") as Control).visible, "The top bar is missing in the office")
	var cfg := ConfigFile.new()
	cfg.load(TEST_PROGRESS)
	for key: String in cfg.get_section_keys("progress"):
		_assert(key in ["first_minute_seen", "first_line_at", "morning_seen", "known_keys"], "The game stores '%s' too" % key)
	_assert(_cs.get("active_case") == 1 and not _known_clues().has(&"P-01") and not _known_clues().has(&"P-03"), "The morning changed the case")
	_finished = true


func _check_the_mouse_can_do_it_too() -> void:
	await _go_to_desk()
	await _play_morning(func() -> void: await _click(Vector2(960.0, 540.0)))
	_finished = true


func _all_words() -> PackedStringArray:
	return (load("res://scenes/ui/morning_desk.gd") as Script).call("all_words")


func _check_the_morning_tells_the_facts() -> void:
	var words: String = " ".join(_all_words())
	for fact: String in ["Victor Lindholm is dead", "Office 304", "sleeping pills", "Deputy Director Marsh", "23 minutes", "20:56", "last call", "Nobody picked up", "Write down the truth", "I typed your notes for today", "new badge", "2217", "M. Hale", "Auditor", "Wednesday"]:
		_assert(words.contains(fact), "The morning does not say '%s'" % fact)
	for banned: String in ["303", "3/03", "2211", "last night", "yesterday", "dream", "lesson", "hours"]:
		_assert(not words.to_lower().contains(banned), "The morning says '%s'" % banned)
	for line: String in (load("res://scenes/ui/morning_desk.gd") as Script).call("spoken_words"):
		_assert(not line.contains("Hale"), "Somebody says the name: %s" % line)
		for word: String in line.to_lower().replace(",", " ").replace(".", " ").split(" ", false):
			_assert(not word in ["he", "she", "him", "his", "her"] or line.contains("Victor") or line.contains("Marsh") or line.contains("desk"), "'%s' in: %s" % [word, line])
	_finished = true


func _check_words_are_short() -> void:
	var sum: int = 0
	for line: String in _all_words():
		var n: int = line.split(" ", false).size()
		sum += n
		_assert(n <= 13, "%d words in one line: %s" % [n, line])
	_assert(sum <= 100, "%d words in the whole morning" % sum)
	_finished = true


## The note, the badge, the mug and Leah are put into the room while you look somewhere else.
func _check_nothing_pops_into_view() -> void:
	await _go_to_desk()
	var world: Variant = _desk().world
	var hidden: Array[Node3D] = []
	for name: String in ["BadgeSlip", "Badge", "TeaMug", "Leah", "DeskBook"]:
		hidden.append(world.find_child(name, true, false) as Node3D)
	var in_arms: Node3D = world.find_child("LeahBook", true, false) as Node3D
	var was_in_arms: bool = true
	var end: int = Time.get_ticks_msec() + 60000
	Engine.time_scale = 3.0
	while _desk() != null and not hidden.is_empty() and Time.get_ticks_msec() < end:
		for thing: Node3D in hidden.duplicate():
			if thing.visible:
				hidden.erase(thing)
				_assert(not _is_in_view(world.camera, thing), "%s pops up in front of you (%s)" % [thing.name, _desk().step])
		if was_in_arms and not in_arms.visible:
			was_in_arms = false
			_assert(not _is_in_view(world.camera, in_arms), "The book in Leah's arms is gone while you look at it")
		if _desk().is_waiting():
			await _key(KEY_E)
		await process_frame
	Engine.time_scale = 1.0
	_assert(hidden.is_empty(), "Never came: %s" % [hidden])
	_finished = true


func _is_in_view(camera: Camera3D, thing: Node3D) -> bool:
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for n: Node in thing.find_children("*", "MeshInstance3D", true, false) + ([thing] if thing is MeshInstance3D else []):
		var mesh := n as MeshInstance3D
		if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or mesh.name == "Steam":
			continue
		var box: AABB = mesh.get_aabb()
		for i: int in range(8):
			var at: Vector3 = mesh.global_transform * box.get_endpoint(i)
			if not camera.is_position_behind(at) and screen.has_point(camera.unproject_position(at)):
				return true
	return false


func _check_first_time_has_no_skip() -> void:
	await _go_to_desk()
	_assert(not _desk().can_skip, "The very first morning can be skipped")
	await _key(KEY_ESCAPE)
	_assert(_ss.call("top_screen") == _menu(), "[Esc] does not open the menu at the desk")
	await _key(KEY_ESCAPE)
	_assert(_desk() != null and _ss.call("top_screen") == _desk(), "The morning is gone after the menu")
	_finished = true


func _check_seen_before_can_skip() -> void:
	await _go_to_desk()
	await _play_morning(func() -> void: await _key(KEY_E))
	await _reboot()
	await _go_to_desk()
	_assert(_desk().can_skip, "A player who has seen the morning cannot skip it")
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return _desk() == null, "[Esc] does not skip the morning")
	_assert(not _ss.call("is_modal_open") and _player().get("is_active"), "After the skip the player cannot walk")
	_finished = true


func _check_menu_stops_the_scene() -> void:
	await _go_to_desk()
	await _until(func() -> bool: return _desk().is_waiting(), "The phone never waits for you")
	await _key(KEY_E)
	_ss.call("push_screen", _menu())
	await _frames(2)
	var step: StringName = _desk().step
	var line: String = _desk().line_text()
	await _key(KEY_E)
	await _click(Vector2(60.0, 540.0))
	Engine.time_scale = 6.0
	await _wait(6.0)
	Engine.time_scale = 1.0
	_assert(_desk().step == step and _desk().line_text() == line, "The scene goes on under the menu: %s -> %s" % [step, _desk().step])
	_finished = true


func _check_restart_goes_to_your_desk() -> void:
	await _go_to_office()
	_menu().emit_signal("case1_restart_requested")
	await _until(func() -> bool: return _desk() != null, "Restart Case 1 does not go to your desk")
	_assert(_ss.call("top_screen") == _desk(), "The desk is not the open screen")
	_desk().skip()
	await _until(func() -> bool: return _desk() == null and not _ss.call("is_modal_open"), "After a restart the office never came")
	# and from the interview room too
	_main.call("_enter_default_interrogation")
	await _frames(3)
	_menu().emit_signal("case1_restart_requested")
	await _until(func() -> bool: return _desk() != null, "Restart from the interview does not go to your desk")
	_desk().skip()
	await _until(func() -> bool: return _desk() == null, "The desk stays")
	await _frames(2)
	_assert(_player().get("is_active") and root.get_camera_3d() == _player().get("camera"), "After a restart from the interview the player is not in the office")
	_finished = true


func _check_a_save_can_be_loaded_at_the_desk() -> void:
	await _go_to_office()
	_cs.call("discover_clue", &"P-07")
	_cs.call("save_to_disk", TEST_SAVE)
	await _reboot()
	await _go_to_desk()
	_cs.call("load_from_disk", TEST_SAVE)
	_menu().emit_signal("state_loaded")
	await _frames(4)
	_assert(_desk() == null and not _ss.call("is_modal_open"), "The desk stays after a saved game is loaded")
	_assert(_player().get("is_active") and root.get_camera_3d() == _player().get("camera"), "The loaded game does not start in the office")
	_assert(_known_clues().has(&"P-07"), "The saved clue is gone")
	_finished = true


func _check_leah_can_blink() -> void:
	await _go_to_desk()
	var world: Variant = _desk().world
	var faces: Array[Node] = world.find_children("LeahFace", "MeshInstance3D", true, false)
	_assert(faces.size() == 1, "Leah has %d faces" % faces.size())
	if faces.size() == 1:
		var face := faces[0] as MeshInstance3D
		_assert(face.find_blend_shape_by_name("blink") >= 0, "Leah cannot blink")
		world.set_leah_here(true)
		var most: Array[float] = [0.0]
		await _until(func() -> bool:
			most[0] = maxf(most[0], face.get_blend_shape_value(face.find_blend_shape_by_name("blink")))
			return most[0] > 0.6, "Leah never blinks", 12.0)
	_finished = true


# --- the key lines -----------------------------------------------------------------------------------------

func _check_typed_letters_are_all_there() -> void:
	var letters: Script = load("res://scenes/ui/stroke_letters.gd")
	var typed: PackedStringArray = (load("res://scenes/ui/key_tips.gd") as Script).call("all_words")
	_assert(typed.size() >= 6, "Only %d key lines" % typed.size())
	typed.append_array((load("res://scenes/ui/morning_desk.gd") as Script).call("typed_words"))
	typed.append_array(["ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", "0123456789", ".,:'?!-/", "M. Hale", "2217", "2211"])
	for text: String in typed:
		_assert(not letters.call("missing", text, false), "The typed letters are not all there for '%s'" % text)
	_assert(not letters.call("missing", "All dead?", true), "The hand letters are not all there for 'All dead?'")
	_finished = true


func _check_each_key_is_shown_once() -> void:
	await _go_to_office()
	await _until(func() -> bool: return _tip() == &"walk", "The office does not show how to walk")
	await _walk(0.8)
	_assert(_tip() != &"walk", "The line about walking stays after you walked")
	await _look_at_clue(&"P-03")
	await _until(func() -> bool: return _tip() == &"pick", "At the first clue nothing shows [E]")
	await _key(KEY_E)
	_assert(_known_clues().has(&"P-03"), "[E] did not pick up the clue")
	_assert(_tip() == &"", "A key line lies over the clue: %s" % _tip())
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return _tip() == &"book", "After the first clue nothing shows [Tab]")
	await _key(KEY_TAB)
	var book: Control = _main.get_node("HUDLayer/PrivateLedgerModal")
	_assert(_ss.call("top_screen") == book, "[Tab] does not open the case book")
	book.call("show_page", 1)
	await _until(func() -> bool: return _tip() == &"blank", "In the case book nothing says how to fill a blank")
	var slot := _first_blank(book)
	slot.show_popup()
	await _frames(3)
	slot.get_popup().hide()
	await _frames(3)
	_assert(_tip() != &"blank", "The line about blanks stays after you opened one")
	await _key(KEY_ESCAPE)
	_assert(_tip() != &"board", "The board is shown with one clue. You need two for a string")
	await _look_at_clue(&"P-01")
	_assert(_tip() != &"pick", "[E] is shown twice")
	await _key(KEY_E)
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return _tip() == &"board", "With two clues nothing shows [B]")
	await _key(KEY_B)
	await _until(func() -> bool: return _tip() == &"string", "On the board nothing says how to tie a string")
	_cs.call("toggle_board_link", &"P-03", &"P-01")
	await _frames(3)
	_assert(_tip() == &"", "The line about strings stays after the first string: %s" % _tip())
	await _key(KEY_ESCAPE)
	await _wait(1.0)
	_assert(_tip() == &"", "After all six lines there is still '%s'" % _tip())
	# a new game on the same computer
	await _reboot()
	_cs.call("reset_case")
	await _go_to_office()
	await _wait(2.0)
	_assert(_tip() == &"", "A player who knows all keys sees '%s' again" % _tip())
	await _look_at_clue(&"P-03")
	_assert(_tip() == &"", "A player who knows [E] sees it again")
	_finished = true


func _first_blank(book: Control) -> OptionButton:
	for n: Node in book.find_children("*", "OptionButton", true, false):
		if (n as OptionButton).is_visible_in_tree():
			return n as OptionButton
	return null


## At the first clue there is one line with [E] on the screen, not two.
func _check_only_one_line_asks_for_a_key() -> void:
	await _go_to_office()
	_cs.call("learn_key", &"walk")
	var prompt: Control = (_main.get_node("HUDLayer/HUDController") as Control).get("_prompt_panel")
	await _look_at_clue(&"P-03")
	await _until(func() -> bool: return _tip() == &"pick", "No key line at the first clue")
	_assert(not prompt.is_visible_in_tree(), "Two lines ask for [E]")
	await _key(KEY_E)
	await _key(KEY_ESCAPE)
	await _look_at_clue(&"P-01")
	_assert(prompt.is_visible_in_tree(), "The normal [E] line is gone after the first clue")
	# in the board and the book too
	await _key(KEY_B)
	await _until(func() -> bool: return _tip() == &"string" or _tip() == &"", "?")
	_cs.call("discover_clue", &"P-01")
	await _until(func() -> bool: return _tip() == &"string", "No key line on the board")
	var hint: Label = (_main.get_node("HUDLayer/DeductionBoardModal") as Control).get("_status_label")
	_assert(not hint.text.contains("Drag"), "The board says twice how to tie a string: %s" % hint.text)
	_finished = true


func _check_a_key_you_know_is_not_shown() -> void:
	await _go_to_office()
	await _key(KEY_TAB)
	await _key(KEY_ESCAPE)
	await _key(KEY_B)
	await _key(KEY_ESCAPE)
	await _walk(0.8)
	await _look_at_clue(&"P-03")
	await _key(KEY_E)
	await _key(KEY_ESCAPE)
	await _wait(1.2)
	_assert(_tip() != &"book" and _tip() != &"board", "You opened it before, but '%s' is shown" % _tip())
	_finished = true


func _check_key_lines_stay_out_of_case_2() -> void:
	await _go_to_office()
	_main.call("_enter_default_interrogation")
	await _wait(1.2)
	_assert(_tip() == &"", "A key line is shown in the interview: %s" % _tip())
	_main.call("_exit_interrogation")
	_main.call("_start_case2_flow")
	_ss.call("clear_all")
	await _wait(1.2)
	_assert(_tip() == &"", "A key line is shown in Case 2: %s" % _tip())
	_finished = true


func _check_key_lines_do_not_repeat_the_goal() -> void:
	var goal: PackedStringArray = _plain(str(_cs.call("get_phase_objective")))
	for line: String in (load("res://scenes/ui/key_tips.gd") as Script).call("all_words"):
		var same: int = 0
		for word: String in _plain(line):
			if word.length() > 3 and goal.has(word):
				same += 1
		_assert(same < 2, "The key line '%s' says the same as the goal" % line)
	_finished = true


func _plain(text: String) -> PackedStringArray:
	return text.to_lower().replace(".", "").replace(",", "").replace(":", "").split(" ", false)


# --- Victor's list -----------------------------------------------------------------------------------------

func _check_victors_list_is_only_a_thing() -> void:
	await _go_to_office()
	var list: Node3D = _main.find_child("VictorsList", true, false) as Node3D
	_assert(list != null, "There is no list on Victor's desk")
	if list != null:
		var folder: Node3D = _main.find_child("ManilaFolder", true, false) as Node3D
		_assert(list.global_position.distance_to(folder.global_position) < 0.2, "The list is not at the folder")
		for body: Node in list.find_children("*", "CollisionObject3D", true, false):
			_assert(false, "The list can be touched: %s" % body.name)
		_assert(list.get("lines") == PackedStringArray(["M. Hale, 2211", "All dead?"]), "The list says %s" % [list.get("lines")])
	for path: String in ["res://data/board_hints.gd", "res://data/case1_database.gd", "res://data/story_beats.gd", "res://data/locale/case1_en.csv", "res://data/locale/case2_en.csv"]:
		var text: String = FileAccess.get_file_as_string(path)
		_assert(not text.contains("2211") and not text.contains("All dead"), "%s speaks about the list" % path)
	_finished = true
