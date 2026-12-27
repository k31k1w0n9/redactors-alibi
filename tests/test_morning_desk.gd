extends SceneTree

## The scene between the pen and Case 1: your badge and the pen, a small report that you check, the phone, and Leah with Victor's report.
## It must tell three things: what your job is, why you start with Victor, and what the pen has to do with him.
## Then the key lines in Office 304: each key is shown once, right when it is needed.
## Also: Victor's list, the skip, the menu, saved games and "Restart Case 1".

const Plan := preload("res://tests/plan_view.gd")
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
		"_check_the_whole_morning", "_check_the_morning_starts_at_your_door", "_check_the_mouse_can_do_it_too", "_check_your_first_report", "_check_seven_months_later",
		"_check_the_morning_tells_the_facts", "_check_the_pills_do_not_come_from_nowhere", "_check_no_word_leaves_its_paper", "_check_papers_can_be_read",
		"_check_words_are_short", "_check_words_can_be_read_over_leah", "_check_nothing_pops_into_view", "_check_first_time_has_no_skip", "_check_seen_before_can_skip", "_check_menu_stops_the_scene",
		"_check_restart_goes_to_your_desk", "_check_a_save_can_be_loaded_at_the_desk", "_check_leah_can_blink", "_check_the_desk_is_from_the_late_1990s", "_check_hales_room_is_like_victors", "_check_leah_has_room", "_check_leah_comes_through_the_door", "_check_only_hale_has_these_things", "_check_hales_desk_is_straight", "_check_a_blue_sheet_looks_out_of_the_book", "_check_both_clocks_show_the_same", "_check_the_phone_line_leaves_the_desk", "_check_leahs_hands_do_not_touch", "_check_the_red_digits_show_the_time",
		"_check_typed_letters_are_all_there", "_check_handwriting_is_one_shape", "_check_each_key_is_shown_once", "_check_only_one_line_asks_for_a_key", "_check_a_key_you_know_is_not_shown",
		"_check_key_lines_stay_out_of_case_2", "_check_key_lines_do_not_repeat_the_goal", "_check_victors_list_is_only_a_thing", "_check_the_red_lamp_is_only_a_thing",
		"_check_long_thoughts_have_two_rows", "_check_a_slip_can_have_two_rows", "_check_hale_thinks_at_victors_desk", "_check_the_thought_at_the_desk_waits_for_its_turn",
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
	await _frames(2)
	_main.call("start_new_game") # test_title_page.gd plays the title page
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


## Somebody new is on the board with people, and the desk waits. test_people_board.gd looks at that.
func _is_board_open() -> bool:
	return _ss.call("top_screen") == _main.get("_people")


func _meet_yourself() -> void:
	await _until(_is_board_open, "After the badge the board does not show who you are")
	while _is_board_open():
		await _key(KEY_E)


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
func _play_morning(press: Callable, press_board: Callable = _key.bind(KEY_E)) -> Array[StringName]:
	var steps: Array[StringName] = []
	var end: int = Time.get_ticks_msec() + 60000
	Engine.time_scale = 6.0
	while _desk() != null and Time.get_ticks_msec() < end:
		if steps.is_empty() or steps[-1] != _desk().step:
			steps.append(_desk().step)
		if _is_board_open():
			await press_board.call()
		elif _desk().is_waiting():
			if _desk().step == &"REPORT":
				await _key(KEY_2)
			else:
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
				for i: int in range(8): # inside the desk or a chair he is pushed away, so wait and look again
					await physics_frame
				if p.get("_last_clue_id") == id:
					await _frames(3)
					return
	_assert(false, "No free place to look at %s" % id)


func _known_clues() -> Array:
	return _cs.get("discovered_clues")


# --- the phone, the desk, the badge, Leah ------------------------------------------------------------------

func _check_the_whole_morning() -> void:
	await _go_to_desk()
	var world: Variant = _desk().world
	_assert(root.get_camera_3d() == world.camera, "The picture is not taken at the desk")
	_assert(not (_main.get_node("HUDLayer/HUDController") as Control).visible, "The top bar of the office is on the screen at the desk")
	_assert(world.clock_text() == "7:04", "The clock shows %s, not 7:04" % world.clock_text())
	_assert(not world.is_leah_here(), "Leah is there before the phone rings")
	var seen: Dictionary = {}
	var press := func() -> void:
		seen[_desk().step] = {"clock": world.clock_text(), "leah": world.is_leah_here(), "mug": world.is_mug_here(), "line": _desk().line_text()}
		await _key(KEY_E)
	var steps: Array[StringName] = await _play_morning(press)
	_assert(" ".join(steps) == "DOOR BADGE REPORT RING CALL LEAH CASE NOTE DOUBT BOOK GO", "The steps are %s" % [steps])
	_assert(seen[&"RING"]["clock"] == "7:12", "The phone rings at %s, not at 7:12" % seen[&"RING"]["clock"])
	_assert(seen[&"LEAH"]["clock"] == "7:35", "After the call the clock shows %s. A lot of time went by" % seen[&"LEAH"]["clock"])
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


## You come to work: three seconds in your own open door, one slow step into the room. Then you sit at your desk. Nothing has to be pressed.
func _check_the_morning_starts_at_your_door() -> void:
	await _go_to_desk()
	var world: Variant = _desk().world
	var cam: Camera3D = world.camera
	_assert(_desk().step == &"DOOR" and not _desk().is_waiting(), "The morning starts with %s" % _desk().step)
	var black: ColorRect = _desk().get("_black")
	await _until(func() -> bool: return black.color.a < 0.05, "It stays dark", 12.0, 2.0)
	_assert(_desk().step == &"DOOR", "It is still dark when you stand in your door")
	var door: Node3D = world.find_child("OfficeDoor", true, false)
	var from: Vector3 = world.to_local(cam.global_position)
	var middle: float = world.to_local(door.global_position).x
	_assert(absf(from.x - middle) < 0.30 and absf(from.z + 2.80) < 0.25 and from.y > 1.5, "You do not stand in your door, but at %s" % from)
	_assert(world.door_open >= 1.0, "Your door is shut")
	# Keiki, 27 December: "open door should first see visitors chair in sight than first see working desk"
	var chair: Rect2 = _seen(cam, world.find_child("VisitorsChair", true, false))
	var desk: Rect2 = _seen(cam, world.find_child("HalesDesk", true, false))
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	_assert(chair.get_center().x > screen.size.x * 0.25 and chair.get_center().x < screen.size.x * 0.75 and chair.intersection(screen).get_area() > 0.03 * screen.get_area(), "The visitor's chair is not in the middle of the first picture: %s" % chair)
	_assert(chair.get_center().y > desk.get_center().y, "The desk stands before the visitor's chair")
	_assert(not world.is_leah_here() and not world.is_mug_here(), "Leah is there before the phone rings")
	var first: Vector3 = from
	var seconds: float = 0.0
	while _desk() != null and _desk().step == &"DOOR" and seconds < 9.0:
		await process_frame
		seconds += root.get_process_delta_time()
		if black.color.a < 0.5 and _desk().step == &"DOOR":
			from = world.to_local(cam.global_position)
	_assert(seconds > 2.4 and seconds < 4.6, "You stand in your door for %.1f seconds" % seconds)
	_assert(from.z - first.z > 0.10 and from.z - first.z < 0.80, "You go %.2f m into the room" % (from.z - first.z))
	_assert(_desk().step == &"BADGE" and world.door_open <= 0.0, "At your desk the door is still open")
	_assert(world.clock_text() == "7:04", "The clock shows %s" % world.clock_text())
	_finished = true


## The part of the screen that a thing covers
func _seen(camera: Camera3D, thing: Node3D) -> Rect2:
	var out := Rect2()
	var first: bool = true
	for n: Node in thing.find_children("*", "MeshInstance3D", true, false):
		var box: Rect2 = _on_screen(camera, n as MeshInstance3D)
		out = box if first else out.merge(box)
		first = false
	return out


func _check_the_mouse_can_do_it_too() -> void:
	await _go_to_desk()
	await _click(Vector2(960.0, 540.0)) # in the door a click does nothing
	_assert(_desk().step == &"DOOR", "A click in the door jumps to the desk")
	await _until(func() -> bool: return _desk().is_waiting(), "The desk never waits")
	await _click(Vector2(960.0, 540.0))
	await _meet_yourself()
	await _until(func() -> bool: return _desk().step == &"REPORT" and _desk().is_waiting(), "The first report never came")
	await _click(Vector2(960.0, 300.0))
	_assert(_desk().step == &"REPORT" and _desk().is_waiting(), "A click beside the two answers counts as an answer")
	await _click(_desk().answer_rect(false).get_center())
	await _until(func() -> bool: return _desk().step == &"RING", "A click on 'False' does nothing")
	await _play_morning(func() -> void: await _click(Vector2(960.0, 540.0)), func() -> void: await _click(Vector2(960.0, 540.0)))
	_finished = true


## The job in one small example: read the report, look at the photo, say if it is true.
func _check_your_first_report() -> void:
	await _go_to_desk()
	await _until(func() -> bool: return _desk().is_waiting(), "The desk never waits")
	await _key(KEY_E)
	await _meet_yourself()
	await _until(func() -> bool: return _desk().step == &"REPORT" and _desk().is_waiting(), "The first report never came")
	var world: Variant = _desk().world
	for thing: String in ["FirstReport", "ReportPhoto"]:
		_assert(_is_in_view(world.camera, world.find_child(thing, true, false)), "%s cannot be seen" % thing)
	_assert(_desk().slip_text().contains("Is this report true?"), "Nothing says what to do with the report: %s" % _desk().slip_text())
	await _key(KEY_E)
	_assert(_desk().is_waiting() and world.stamp_text() == "", "[E] answers the report")
	await _key(KEY_1)
	await _frames(3)
	_assert(_desk().step == &"REPORT" and world.stamp_text() == "", "A wrong answer is stamped on the report")
	_assert(_desk().slip_text().contains("photo"), "After a wrong answer nothing helps: %s" % _desk().slip_text())
	await _until(func() -> bool: return _desk().is_waiting(), "After a wrong answer you cannot try again")
	await _key(KEY_2)
	await _until(func() -> bool: return world.stamp_text() == "FALSE", "The report gets no stamp")
	await _until(func() -> bool: return _desk().slip_text().contains("open the case again"), "Nothing says what your stamp does", 20.0, 2.0)
	await _until(func() -> bool: return _desk().step == &"RING", "After the stamp the phone never rings")
	_finished = true


## Coming from the pen, the game says how long ago that was. After "Restart Case 1" it does not.
func _check_seven_months_later() -> void:
	await _go_to_desk()
	_assert(_desk().slip_text() == "Seven months later", "After the pen the slip says '%s'" % _desk().slip_text())
	_desk().skip()
	await _until(func() -> bool: return _desk() == null and not _ss.call("is_modal_open"), "The office never came")
	_menu().emit_signal("case1_restart_requested")
	await _until(func() -> bool: return _desk() != null, "Restart Case 1 does not go to your desk")
	_assert(not _desk().slip_text().contains("later"), "After a restart the slip says '%s'" % _desk().slip_text())
	_finished = true


func _all_words() -> PackedStringArray:
	return (load("res://scenes/ui/morning_desk.gd") as Script).call("all_words")


## What the board tells about the people you meet at your desk.
func _people_words() -> PackedStringArray:
	var people: Script = load("res://data/people.gd") as Script
	var out := PackedStringArray()
	for id: StringName in people.get_script_constant_map()["AT_YOUR_DESK"]:
		for part: String in ["name", "job", "text"]:
			out.append(people.call("words", id, part))
	return out


func _check_the_morning_tells_the_facts() -> void:
	var words: String = " ".join(_all_words() + _people_words()).replace("\n", " ")
	var facts: Dictionary = {
		"what your job is": ["INVESTIGATOR", "Department of Investigation", "City Hall", "You check police cases and city money", "You may enter every city office", "City workers must answer you", "Review Board, not the police", "The police must open the case again", "M. Hale", "2217"],
		"why a bakery": ["The baker asks for your help", "Is this report true?"],
		"why you start with Victor": ["Victor Lindholm is dead", "Office 304", "The police stayed 23 minutes", "No doctor came", "They took Victor, nothing else", "Blood test", "Please check it", "Deputy Director Sterling", "I will call you tonight", "8:56", "Nobody picked up", "Is the report true?"],
		"what the pen has to do with it": ["Seven months later", "Part of my job: I black out names in reports.", "But this pen has been empty since that night.", "Something is missing from my papers", "My pen makes things go missing."],
		"what to do next": ["Wednesday", "I typed your notes", "Write down the truth"],
	}
	for what: String in facts:
		for fact: String in facts[what]:
			_assert(words.contains(fact), "The morning does not tell %s: '%s'" % [what, fact])
	for banned: String in ["303", "3/03", "march", "2211", "dream", "lesson", "hours", "audit", "find out about my pen"]:
		_assert(not words.to_lower().contains(banned), "The morning says '%s'" % banned)
	for line: String in (load("res://scenes/ui/morning_desk.gd") as Script).call("spoken_words"):
		_assert(not line.contains("Hale"), "Somebody says the name: %s" % line)
		for word: String in line.to_lower().replace(",", " ").replace(".", " ").split(" ", false):
			_assert(not word in ["he", "she", "him", "his", "her"] or line.contains("Victor") or line.contains("Sterling") or line.contains("desk") or line.contains("his call"), "'%s' in: %s" % [word, line])
	_finished = true


func _check_words_are_short() -> void:
	var sum: int = 0
	for line: String in _all_words():
		var n: int = line.split(" ", false).size()
		sum += n
		_assert(n <= 13, "%d words in one line: %s" % [n, line])
	_assert(sum <= 206, "%d words in the whole morning" % sum)
	var on_board: int = " ".join(_people_words()).split(" ", false).size()
	_assert(on_board <= 94, "%d words about people" % on_board)
	_finished = true


## Nobody may talk about pills before you see the bottle: its photo lies on Victor's report. Right after that there is a reason to doubt it.
func _check_the_pills_do_not_come_from_nowhere() -> void:
	var words: PackedStringArray = _all_words()
	var bottle: int = words.find((load("res://scenes/ui/desk_paper.gd") as Script).call("words", &"report_2")[1]) # the report with the photo
	var pills: int = -1
	var doubt: int = -1
	for i: int in range(words.size()):
		if words[i].contains("sleeping pills"):
			if pills < 0:
				pills = i
			elif words[i].contains("?"):
				doubt = i
	_assert(bottle >= 0 and pills >= bottle, "'Sleeping pills' (line %d) must come with the pill bottle (line %d)" % [pills, bottle])
	_assert(doubt > pills, "Nobody asks why Victor would take sleeping pills")
	for spoken: String in (load("res://scenes/ui/morning_desk.gd") as Script).call("spoken_words"):
		_assert(not RegEx.create_from_string("\\d+ (sleeping )?pills").search(spoken), "The intro counts pills: %s" % spoken)
	await _go_to_desk()
	await _go_on_to(&"CASE")
	var world: Variant = _desk().world
	for thing: String in ["CaseReport", "PillPhoto"]:
		_assert(_is_in_view(world.camera, world.find_child(thing, true, false)), "%s cannot be seen when Leah talks about Victor" % thing)
	_finished = true


func _go_on_to(wanted: StringName) -> void:
	var end: int = Time.get_ticks_msec() + 40000
	Engine.time_scale = 6.0
	while _desk() != null and not (_desk().step == wanted and _desk().is_waiting() and not _is_board_open()) and Time.get_ticks_msec() < end:
		if _is_board_open():
			await _key(KEY_E)
		elif _desk().is_waiting():
			await _key(KEY_2 if _desk().step == &"REPORT" else KEY_E)
		await process_frame
	Engine.time_scale = 1.0
	_assert(_desk() != null and _desk().step == wanted, "The scene never came to %s" % wanted)


## Every paper that matters lies inside the picture and is large enough to read, in every shape of window.
func _check_papers_can_be_read() -> void:
	await _go_to_desk()
	for at: Array in [[&"BADGE", "Badge"], [&"REPORT", "FirstReport"], [&"CASE", "CaseReport"], [&"NOTE", "VictorsNote"], [&"BOOK", "TypedNotes"]]:
		await _go_on_to(at[0])
		for window: Vector2i in [Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(1600, 1200), Vector2i(2560, 1080)]:
			root.size = window
			await _frames(3)
			var paper: MeshInstance3D = _desk().world.find_child(at[1], true, false) as MeshInstance3D
			if paper == null:
				paper = (_desk().world.find_child(at[1], true, false) as Node3D).find_children("*", "MeshInstance3D", true, false)[0]
			var on_screen: Rect2 = _on_screen(_desk().world.camera, paper)
			var screen: Rect2 = Rect2(Vector2.ZERO, root.get_visible_rect().size)
			_assert(screen.encloses(on_screen), "%s is cut off at %s: %s" % [at[1], window, on_screen])
			_assert(on_screen.size.x > screen.size.y * 0.27, "%s is too small to read at %s: %s" % [at[1], window, on_screen])
	root.size = Vector2i(1920, 1080)
	_finished = true


func _check_no_word_leaves_its_paper() -> void:
	for kind: StringName in [&"badge", &"notes", &"report_1", &"report_2", &"list", &"calendar"]:
		var paper: Variant = (load("res://scenes/ui/desk_paper.gd") as Script).new(kind)
		root.add_child(paper)
		await _frames(3)
		var sheet := Rect2(Vector2.ZERO, paper.size).grow(-12.0)
		_assert(paper.typed.size() >= 1, "Nothing is typed on %s" % kind)
		for line: String in paper.typed:
			_assert(sheet.encloses(paper.typed[line]), "'%s' leaves the paper %s: %s" % [line, kind, paper.typed[line]])
			_assert(kind != &"badge" or not (paper.typed[line] as Rect2).grow(10.0).intersects(Rect2(840.0, 46.0, 104.0, 34.0)), "'%s' runs into the hole of the badge: %s" % [line, paper.typed[line]])
			for other: String in paper.typed:
				_assert(other == line or not (paper.typed[line] as Rect2).grow(9.0 if kind == &"calendar" else 0.0).intersects(paper.typed[other]), "'%s' and '%s' stand on each other" % [line, other])
		paper.queue_free()
	_finished = true


func _on_screen(camera: Camera3D, mesh: MeshInstance3D) -> Rect2:
	var out := Rect2()
	for i: int in range(8):
		var at: Vector2 = camera.unproject_position(mesh.global_transform * mesh.get_aabb().get_endpoint(i))
		out = Rect2(at, Vector2.ZERO) if i == 0 else out.expand(at)
	return out


## The note, the badge, the mug and Leah are put into the room while you look somewhere else.
## Her hands and her jacket are bright, and the words stand in front of them.
func _check_words_can_be_read_over_leah() -> void:
	await _go_to_desk()
	for label: Label in [_desk().get("_text"), _desk().get("_name")]:
		_assert(label.get_theme_constant("outline_size") >= 8, "The words have no dark edge")
		_assert(label.get_theme_color("font_outline_color").a >= 0.7, "The dark edge of the words is too thin")
	var shade: TextureRect = _desk().get("_shade")
	var height: float = ((_desk().get("_text") as Label).get_rect().get_center().y - shade.get_rect().position.y) / shade.get_rect().size.y
	var dark: float = (shade.texture as GradientTexture2D).gradient.sample(height).a
	_assert(dark >= 0.72, "Behind the words it is only %.2f dark" % dark)
	_finished = true


func _check_nothing_pops_into_view() -> void:
	await _go_to_desk()
	var world: Variant = _desk().world
	var hidden: Array[Node3D] = []
	for name: String in ["TeaMug", "Leah", "DeskBook", "CaseReport", "PillPhoto", "VictorsNote", "StampPrint"]:
		hidden.append(world.find_child(name, true, false) as Node3D)
	var in_arms: Node3D = world.find_child("LeahBook", true, false) as Node3D
	var was_in_arms: bool = true
	var end: int = Time.get_ticks_msec() + 60000
	Engine.time_scale = 3.0
	while _desk() != null and not hidden.is_empty() and Time.get_ticks_msec() < end:
		for thing: Node3D in hidden.duplicate():
			if thing.is_visible_in_tree():
				hidden.erase(thing)
				if thing.name == "Leah": # she stands in the hall, behind your shut door
					var behind: float = world.to_local(thing.global_position).z
					_assert(world.door_open < 0.15 and behind < -3.15, "Leah pops up in front of you, at %.2f" % behind)
					continue
				_assert(thing.name == "StampPrint" or not _is_in_view(world.camera, thing), "%s pops up in front of you (%s)" % [thing.name, _desk().step])
		if was_in_arms and not in_arms.visible:
			was_in_arms = false
			_assert(not _is_in_view(world.camera, in_arms), "The book in Leah's arms is gone while you look at it")
		if _is_board_open():
			await _key(KEY_E)
		elif _desk().is_waiting():
			await _key(KEY_2 if _desk().step == &"REPORT" else KEY_E)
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
	await _go_on_to(&"RING")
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


## Keiki's picture 4 of 26 December: a white phone, a black lamp with an arm, a wooden stamp, a badge case. And the room is a room of City Hall.
## The photo with people and the city map stay out: they belong to later cases.
func _check_the_desk_is_from_the_late_1990s() -> void:
	await _go_to_desk()
	var world: Node3D = _desk().world
	var things: PackedStringArray = []
	for n: Node in world.find_children("*", "", true, false):
		if n.scene_file_path != "":
			things.append(n.scene_file_path.get_file().get_basename().trim_prefix("prop_"))
	for thing: String in ["office_phone_90s", "arm_lamp_black", "led_clock", "wood_stamp", "ink_pad", "badge_case", "letter_tray", "door_hall", "window_grey_blinds", "pendant_cone_v2"]:
		_assert(thing in things, "Hale's desk has no %s" % thing)
	for old: String in ["desk_phone", "banker_lamp_red_v2", "glass_cupboard_v2", "bay_door_v2"]:
		_assert(not old in things, "%s is not from the late 1990s, or it is Victor's" % old)
	var wall := (world.find_child("RearLeft", true, false) as MeshInstance3D).material_override as StandardMaterial3D
	var paint := (load("res://scenes/world/city_hall_set.gd") as Script).call("wall") as StandardMaterial3D # no class name: it would load before the autoloads
	_assert(wall.albedo_color.is_equal_approx(paint.albedo_color) and wall.albedo_texture == paint.albedo_texture, "Hale's walls should have the paint of City Hall")
	_finished = true


## The clock on the wall runs with the red digits on the desk, or one of them is wrong.
func _check_both_clocks_show_the_same() -> void:
	await _go_to_desk()
	var world: Node3D = _desk().world
	var clock := world.find_child("prop_office_clock", true, false) as Node3D
	for minutes: float in [4.0, 12.0, 35.0, 49.0]:
		world.call("set_minutes", minutes)
		await process_frame
		var hour: float = fposmod(-(clock.find_child("HourHand", true, false) as Node3D).rotation.z, TAU) / TAU * 12.0
		var minute: float = fposmod(-(clock.find_child("MinuteHand", true, false) as Node3D).rotation.z, TAU) / TAU * 60.0
		_assert("%d:%02d" % [floori(hour), roundi(minute)] == world.clock_text(), "On the wall it is %.2f h and %.1f min, on the desk %s" % [hour, minute, world.clock_text()])
		_assert(absf(hour - 7.0 - minutes / 60.0) < 0.02, "At %s the short hand stands at %.2f" % [world.clock_text(), hour])
	_finished = true


## Its black line runs from the back of the phone over the edge of the desk and under the red carpet. It must not end on the desk.
func _check_the_phone_line_leaves_the_desk() -> void:
	await _go_to_desk()
	var world: Node3D = _desk().world
	var line := world.find_child("PhoneLine", true, false) as Node3D
	_assert(line != null, "Hale's phone has no line")
	if line != null:
		var it: AABB = _box_in(world, line)
		var phone: AABB = _box_in(world, world.find_child("HalesPhone", true, false) as Node3D)
		var desk: AABB = _box_in(world, world.find_child("HalesDesk", true, false) as Node3D)
		var carpet: AABB = _box_in(world, world.find_child("RedCarpet", true, false) as Node3D)
		_assert(phone.position.z > desk.position.z + 0.20, "The line is still a part of the phone and ends on the desk: %s" % phone)
		_assert(it.end.z > phone.position.z and it.position.x > phone.position.x and it.end.x < phone.end.x, "The line does not come out of the phone")
		_assert(it.position.y < 0.012 and it.end.y > desk.end.y, "The line ends %.2f m over the floor" % it.position.y)
		_assert(Rect2(carpet.position.x, carpet.position.z, carpet.size.x, carpet.size.z).has_point(Vector2(it.get_center().x, it.position.z)), "The line does not go under the carpet: %s" % it)
		_assert(it.position.y < carpet.end.y, "The line lies on the carpet")
	_finished = true


## Leah's thumb came out through the other sleeve. Her two hands stay apart now, one above the other.
func _check_leahs_hands_do_not_touch() -> void:
	await _go_to_desk()
	var hands := _desk().world.find_child("LeahHands", true, false) as MeshInstance3D
	var points: PackedVector3Array = hands.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = hands.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var place: Dictionary = {} # the same point can stand in the list more than once
	var parent := PackedInt32Array()
	for i: int in range(points.size()):
		parent.append(place.get_or_add(points[i].snapped(Vector3.ONE * 0.00001), i))
	var top_of: Callable = func(i: int) -> int:
		while parent[i] != i:
			parent[i] = parent[parent[i]]
			i = parent[i]
		return i
	for i: int in range(0, index.size(), 3):
		parent[top_of.call(index[i])] = top_of.call(index[i + 1])
		parent[top_of.call(index[i + 1])] = top_of.call(index[i + 2])
	var boxes: Dictionary = {}
	for i: int in range(points.size()):
		var hand: int = top_of.call(i)
		boxes[hand] = (boxes[hand] as AABB).expand(points[i]) if boxes.has(hand) else AABB(points[i], Vector3.ZERO)
	var both: Array = boxes.values().filter(func(b: AABB) -> bool: return b.size.length() > 0.10)
	_assert(both.size() == 2, "Leah has %d hands" % both.size())
	if both.size() == 2:
		both.sort_custom(func(a: AABB, b: AABB) -> bool: return a.position.y < b.position.y)
		_assert(both[1].position.y - both[0].end.y > 0.012, "Leah's hands are %.3f m apart" % (both[1].position.y - both[0].end.y))
	_finished = true


## Read the time from the bars that shine, not from the text that the clock was given.
## Keiki, 26 December: "If they are the same rank they should hv similar layout rooms right?" and "Fax and notice board should be consistent too right?"
## Hale's room is Office 304: Hale sits where Victor sat. The same model stands in the same place, and the room has the same size. In both rooms the door
## is beside the window, and a visitor sees the visitor's chair first (Keiki, 27 December).
const LIKE_VICTORS: Dictionary = { # the piece in Office 304: the piece in Hale's room
	"VictorsDesk": "HalesDesk", "OldComputer": "HalesComputer", "Bookcase": "prop_bookcase_glass", "Model_P04": "prop_steel_credenza_p04_v2", "CoatStand": "prop_coat_stand",
	"WasteBin": "prop_wire_bin", "FaxMachine": "prop_fax_machine", "NoticeBoard": "prop_notice_board", "OfficeClock": "prop_office_clock", "WallSwitch": "prop_light_switch_v2",
	"PendantFixture1968": "HangingLamp", "Door304": "OfficeDoor", "VictorsChair": "HalesChair", "Model_P05": "VisitorsChair", "HallWindow": "OfficeWindow", "LetterTray": "LetterTray",
}


func _check_hales_room_is_like_victors() -> void:
	await _go_to_desk()
	var hale: Node3D = _desk().world
	var victor: Node3D = _main.get("_office").find_child("Furniture304", true, false) # his furniture stands turned in the house
	_finished = true
	for piece: String in LIKE_VICTORS:
		var his := _main.get("_office").find_child(piece, true, false) as Node3D
		var hers := hale.find_child(LIKE_VICTORS[piece], true, false) as Node3D
		_assert(his != null and hers != null, "%s is not in both rooms" % piece)
		if his == null or hers == null:
			continue
		var at: Vector3 = victor.to_local(his.global_position)
		var off: Vector3 = hale.to_local(hers.global_position) - Vector3(-at.x, at.y, -at.z)
		if piece == "Model_P05": # Victor's stands on another part of its model
			off.y = 0.0
		_assert(off.length() < (0.14 if piece in ["Door304", "VictorsChair"] else 0.02), "%s stands in another place than Victor's: %s" % [piece, off])
		var turned: float = (victor.global_basis.inverse() * his.global_basis.orthonormalized().z).angle_to(Basis(Vector3.UP, PI) * (hale.global_basis.inverse() * hers.global_basis.orthonormalized().z))
		_assert(turned < 0.10 or piece in ["VictorsChair", "PendantFixture1968"], "%s is turned %.0f degrees away from Victor's" % [piece, rad_to_deg(turned)])
		var own: bool = piece == "VictorsChair" or (piece == "Door304" and hers.scene_file_path.ends_with("prop_door_hall.glb")) or (piece == "CoatStand" and hers.scene_file_path.ends_with("prop_coat_stand_bag.glb")) # Victor is old and keeps his hat, Hale has a bag. His jacket hangs over his chair, and only his door has the fresh scratch and the oil
		_assert(his.scene_file_path == hers.scene_file_path or own, "%s is another model: %s" % [piece, hers.scene_file_path.get_file()])
	# the same size: from wall to wall
	var walls: Dictionary = {}
	for wall: String in ["WallLeft", "WallRight", "RearLeft", "WallBehindYou"]:
		walls[wall] = Plan.covers(hale.find_child(wall, true, false) as Node3D)
	_assert(absf(walls["WallRight"].position.x - walls["WallLeft"].end.x - 4.78) < 0.02, "Hale's room is %.2f m wide" % (walls["WallRight"].position.x - walls["WallLeft"].end.x))
	_assert(absf(walls["WallBehindYou"].position.y - walls["RearLeft"].end.y - 5.2) < 0.02, "Hale's room is %.2f m deep" % (walls["WallBehindYou"].position.y - walls["RearLeft"].end.y))
	# the same light: one hanging lamp that is stronger towards the owner of the room, and a morning as grey as Victor's
	var lamps: Array[Light3D] = [_main.get("_office").find_child("PendantSpot304", true, false) as Light3D, hale.find_child("HangingLampLight", true, false) as Light3D]
	_assert(lamps[0] != null and lamps[1] != null and absf(lamps[1].light_energy - lamps[0].light_energy) < 0.15 * lamps[0].light_energy, "Hale's lamp is not as strong as Victor's")
	_assert(lamps[0] == null or lamps[1] == null or lamps[0].light_color.is_equal_approx(lamps[1].light_color), "Hale's lamp has another colour than Victor's")
	# the same chair for a visitor, on the same piece of carpet
	var chair := hale.find_child("modern_arm_chair_01", true, false) as Node3D
	_assert(chair != null and hale.find_child("prop_round_back_chair", true, false) == null, "The visitor's chair is another one than Victor's")
	for print_: Node in hale.find_children("HeelPrint*", "", true, false):
		_assert(not (print_ as Node3D).visible, "There are shoe marks in Hale's room")


func _check_leah_has_room() -> void:
	await _go_to_desk()
	var hale: Node3D = _desk().world
	hale.call("set_leah_here", true)
	hale.call("walk_leah_in", 1.0)
	await process_frame
	var at: Dictionary = {}
	for piece: String in ["HalesDesk", "HalesChair", "prop_bookcase_glass", "modern_arm_chair_01", "prop_coat_stand", "prop_wire_bin", "prop_steel_credenza_p04_v2", "OfficeDoor", "Leah"]:
		at[piece] = Plan.covers(hale.find_child(piece, true, false) as Node3D)
	var zero := Vector2(hale.global_position.x, hale.global_position.z)
	_assert(Plan.between(at["modern_arm_chair_01"], at["Leah"]) > 0.10, "The visitor's chair stands in Leah")
	_assert(Plan.between(at["modern_arm_chair_01"], at["HalesDesk"]) > 0.20, "The visitor has no room for the knees")
	# from the door, past the visitor's chair, to her place: nothing in the way. A step is 0.44 m wide, and she never turns sideways
	for i: int in range(21):
		hale.call("walk_leah_in", i / 20.0)
		var here: Vector3 = hale.to_local((hale.find_child("Leah", true, false) as Node3D).global_position)
		var steps := Rect2(zero + Vector2(here.x - 0.22, here.z - 0.16), Vector2(0.44, 0.32))
		for piece: String in ["HalesDesk", "HalesChair", "modern_arm_chair_01", "prop_coat_stand", "prop_wire_bin"]:
			_assert(not steps.intersects(at[piece]), "%s stands in Leah's way at %s" % [piece, here])
		if here.z < -2.70 and here.z > -3.05:
			_assert(absf(here.x - (at["OfficeDoor"].get_center().x - zero.x)) < 0.20, "Leah walks through the wall beside the door: %s" % here)
	hale.call("walk_leah_in", 1.0)
	# you see her before the quiet wall between the window and the door: nothing begins or ends behind her head
	var head: Vector3 = hale.global_position + Vector3(-0.01, 1.56, -1.02)
	for eye: StringName in [&"leah", &"leah_near"]:
		hale.call("set_eye", eye)
		await _frames(2)
		var cam: Camera3D = hale.camera
		var face := Rect2(cam.unproject_position(head) - Vector2.ONE, Vector2.ONE * 2.0).grow((cam.unproject_position(head) - cam.unproject_position(head + Vector3(0.14, 0.0, 0.0))).length())
		for piece: String in ["prop_notice_board", "OfficeWindow", "OfficeDoor"]:
			for mi: MeshInstance3D in hale.find_child(piece, true, false).find_children("*", "MeshInstance3D", true, false):
				var box: AABB = mi.global_transform * mi.get_aabb()
				var seen := Rect2(cam.unproject_position(box.position), Vector2.ZERO).expand(cam.unproject_position(box.end))
				_assert(not face.intersects(seen), "%s: %s is right behind Leah's head" % [eye, piece])
	_finished = true


## She has feet now: before, you only saw her behind the desk. And behind the open door there is a hall, not the empty dark.
func _check_leah_comes_through_the_door() -> void:
	await _go_to_desk()
	var world: Variant = _desk().world
	var leah: Node3D = world.find_child("Leah", true, false)
	world.set_door(0.0)
	world.set_leah_here(true)
	world.walk_leah_in(1.0)
	await process_frame
	var legs: Array[Node3D] = [leah.find_child("LegLeft", true, false) as Node3D, leah.find_child("LegRight", true, false) as Node3D]
	_finished = true
	_assert(legs[0] != null and legs[1] != null, "Leah has no legs")
	if legs[0] == null or legs[1] == null:
		return
	var lowest := func() -> float:
		var y: float = 9.0
		for leg: Node3D in legs:
			for n: Node in leg.find_children("*", "MeshInstance3D", true, false) + ([leg] if leg is MeshInstance3D else []):
				y = minf(y, ((n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()).position.y)
		return y - world.global_position.y
	_assert(absf(lowest.call()) < 0.012, "Her shoes are %.3f m over the floor" % lowest.call())
	_assert(absf(legs[0].rotation.x) < 0.01 and absf(legs[1].rotation.x) < 0.01, "She stands with one leg in the air")
	var swing: float = 0.0
	for i: int in range(1, 20):
		world.walk_leah_in(i / 20.0)
		swing = maxf(swing, absf(legs[0].rotation.x - legs[1].rotation.x))
		_assert(lowest.call() > -0.03 and lowest.call() < 0.05, "On her way in she is %.3f m over the floor" % lowest.call())
	_assert(swing > 0.35 and swing < 1.1, "Her legs swing %.2f" % swing)
	# the hall: a floor, a wall and a ceiling behind the open door, and nothing of it while the door is shut
	var hall: Node3D = world.find_child("HallBehindDoor", true, false)
	_assert(hall != null and not hall.is_visible_in_tree(), "The hall is drawn behind a shut door")
	world.set_door(1.0)
	_assert(hall != null and hall.is_visible_in_tree(), "Behind the open door there is no hall")
	if hall == null:
		return
	var boxes: Array[AABB] = []
	for n: Node in hall.find_children("*", "MeshInstance3D", true, false):
		boxes.append((world as Node3D).global_transform.affine_inverse() * ((n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()))
	world.set_eye(&"leah")
	await _frames(2)
	for eye: Vector3 in [world.to_local(world.camera.global_position), Vector3(-0.185, 0.885, 0.215)]:
		for x: float in [0.52, 0.95, 1.38]:
			for y: float in [0.04, 0.60, 1.40, 2.05]:
				var to: Vector3 = eye + (Vector3(x, y, -2.87) - eye) * 6.0
				_assert(boxes.any(func(box: AABB) -> bool: return box.intersects_segment(eye, to) != null), "Through the open door you look into nothing at %s" % Vector2(x, y))
	# in the game: you hear her, the door opens, she comes in, and it falls shut behind her
	await _reboot()
	await _go_to_desk()
	await _go_on_to(&"CALL")
	world = _desk().world
	var end: int = Time.get_ticks_msec() + 30000
	while not world.is_leah_here() and Time.get_ticks_msec() < end:
		if _is_board_open() or _desk().is_waiting():
			await _key(KEY_E)
		await process_frame
	var most: Array[float] = [0.0]
	await _until(func() -> bool:
		most[0] = maxf(most[0], world.door_open)
		return _desk().step == &"LEAH", "Leah never comes in", 25.0, 2.0)
	_assert(most[0] >= 1.0, "The door opens only %.2f when Leah comes in" % most[0])
	_assert(world.door_open <= 0.0, "When Leah talks the door is still open")


## Keiki, 27 December: "each room should hv their own characteristics derived from their personality", and "Build all".
## Hale: a photo that only Hale can see, scissors right beside the pen, and a pale place on the wall where Victor has his certificate. Nobody speaks about them.
func _check_only_hale_has_these_things() -> void:
	await _go_to_desk()
	var hale: Node3D = _desk().world
	var victor: Node3D = _main.get("_office")
	_finished = true
	var frame := hale.find_child("PhotoOfSix", true, false) as Node3D
	var scissors := hale.find_child("Scissors", true, false) as Node3D
	var pale := hale.find_child("PalePlace", true, false) as MeshInstance3D
	_assert(frame != null and scissors != null and pale != null, "Hale has no photo, no scissors or no pale place")
	if frame == null or scissors == null or pale == null:
		return
	# the photo: a real picture in the frame, and only the owner of the desk sees it
	var place := frame.find_child("PhotoPlace", true, false) as MeshInstance3D
	var picture := place.get_active_material(0) as StandardMaterial3D
	_assert(picture != null and picture.albedo_texture != null and picture.albedo_texture.resource_path.ends_with("photo_of_six.png"), "There is no photo in the frame")
	var looks: Vector3 = hale.global_basis.inverse() * place.global_basis.z.normalized()
	var at: Vector3 = hale.to_local(place.global_position)
	_assert(looks.dot((Vector3(0.0, 1.2, 0.8) - at).normalized()) > 0.80, "The photo does not look at Hale")
	_assert(looks.dot((Vector3(0.9, 1.6, -2.8) - at).normalized()) < -0.3, "A visitor can see the photo")
	var foot: AABB = _box_in(hale, frame)
	_assert(absf(foot.position.y - 0.7465) < 0.006, "The photo stands %.3f m over the desk" % (foot.position.y - 0.7465))
	# the scissors: a thing of its own, right beside the pen. A later case opens them
	_assert(scissors.scene_file_path.ends_with("prop_scissors.glb") and scissors.find_child("ScissorsA", true, false) != null and scissors.find_child("ScissorsB", true, false) != null, "The scissors are not a model of their own with two halves")
	var pen: AABB = _box_in(hale, hale.find_child("BlackPen", true, false) as Node3D)
	var steel: AABB = _box_in(hale, scissors)
	_assert(not pen.intersects(steel) and steel.position.x - pen.end.x > 0.005 and steel.position.x - pen.end.x < 0.10, "The scissors do not lie right beside the pen: %.3f m" % (steel.position.x - pen.end.x))
	_assert(absf(steel.position.y - 0.7465) < 0.004, "The scissors fly over the desk")
	for other: String in ["Badge", "FirstReport", "InkPad", "Stamp"]:
		var thing := hale.find_child(other, true, false) as Node3D
		_assert(thing != null and not _box_in(hale, thing).grow(-0.002).intersects(steel), "%s lies on the scissors" % other)
	# the pale place: as large as Victor's certificate, on the same spot of the wall. Hale's own certificate is gone
	var paper := victor.find_child("Certificate", true, false) as Node3D
	var his: AABB = _box_in(victor.find_child("Furniture304", true, false) as Node3D, paper)
	var mark: AABB = _box_in(hale, pale)
	_assert((mark.get_center() - Vector3(-his.get_center().x, his.get_center().y, -his.get_center().z)).length() < 0.03, "The pale place is not where Victor has his certificate")
	_assert(absf(mark.size.x - his.size.x) < 0.02 and absf(mark.size.y - his.size.y) < 0.02, "The pale place is %s, the certificate %s" % [mark.size, his.size])
	var paint := pale.material_override as StandardMaterial3D
	var wall := (hale.find_child("WallBehindYou", true, false) as MeshInstance3D).material_override as StandardMaterial3D
	_assert(paint.albedo_texture == wall.albedo_texture and paint.albedo_color.get_luminance() > wall.albedo_color.get_luminance() * 1.08 and paint.albedo_color.get_luminance() < wall.albedo_color.get_luminance() * 1.6, "The pale place is not a little paler than the wall")
	_assert(hale.find_child("PaleNail", true, false) != null, "The nail is gone")
	for nowhere: String in ["PhotoOfSix", "Scissors", "PalePlace"]:
		_assert(victor.find_child(nowhere, true, false) == null, "%s is in Victor's room too" % nowhere)
	_assert(hale.find_child("Certificate", true, false) == null, "Hale has a certificate")


func _box_in(space: Node3D, thing: Node3D) -> AABB:
	var out := AABB()
	var first: bool = true
	for n: Node in thing.find_children("*", "MeshInstance3D", true, false) + ([thing] if thing is MeshInstance3D else []):
		var mi := n as MeshInstance3D
		if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or mi.name == "DarkFoot":
			continue
		var box: AABB = space.global_transform.affine_inverse() * (mi.global_transform * mi.get_aabb())
		out = box if first else out.merge(box)
		first = false
	return out


## Hale leaves nothing by chance: every own thing on the desk stands straight. Only the photo is turned, towards the chair.
func _check_hales_desk_is_straight() -> void:
	await _go_to_desk()
	var hale: Node3D = _desk().world
	for thing: String in ["HalesPhone", "LedClock", "InkPad", "BlackPen", "Scissors", "LetterTray"]:
		var n := hale.find_child(thing, true, false) as Node3D
		_assert(n != null, "%s is not there" % thing)
		if n == null:
			continue
		var flat: Vector3 = hale.global_basis.inverse() * n.global_basis.x.normalized()
		var off: float = absf(fposmod(rad_to_deg(atan2(flat.z, flat.x)) + 45.0, 90.0) - 45.0)
		_assert(off < 0.5, "%s is turned by %.1f degrees" % [thing, off])
	_finished = true


## Leah makes a copy of everything: a thin blue sheet looks out of her case book, in her arms and on your desk. Nobody speaks about it.
func _check_a_blue_sheet_looks_out_of_the_book() -> void:
	await _go_to_desk()
	var world: Variant = _desk().world
	world.set_leah_here(true)
	world.walk_leah_in(1.0)
	await process_frame
	for id: String in ["LeahBook", "DeskBook"]:
		var book := world.find_child(id, true, false) as Node3D
		var sheet := book.find_child("BlueCopy", true, false) as MeshInstance3D
		_assert(sheet != null, "No blue sheet looks out of %s" % id)
		if sheet == null:
			continue
		var covers := AABB()
		var first: bool = true
		for n: Node in book.find_children("*", "MeshInstance3D", true, false) + ([book] if book is MeshInstance3D else []):
			if n == sheet or n.name == "TypedNotes" or sheet.is_ancestor_of(n) or n.is_ancestor_of(sheet) and n != book:
				continue
			var box: AABB = book.global_transform.affine_inverse() * ((n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb())
			covers = box if first else covers.merge(box)
			first = false
		var blue: AABB = book.global_transform.affine_inverse() * (sheet.global_transform * sheet.get_aabb())
		var out: float = 0.0
		for axis: int in range(3):
			out = maxf(out, maxf(blue.end[axis] - covers.end[axis], covers.position[axis] - blue.position[axis]))
		_assert(out > 0.006 and out < 0.022, "The blue sheet looks out of %s by %.0f mm" % [id, out * 1000.0])
		_assert(sheet.get_aabb().size[sheet.get_aabb().get_shortest_axis_index()] < 0.012, "The blue sheet is too thick")
	_finished = true


func _check_the_red_digits_show_the_time() -> void:
	await _go_to_desk()
	var clock := _desk().world.find_child("LedClock", true, false) as Node3D
	for time: String in ["7:04 AM", "11:41 PM", "12:58 PM", "6:39 AM"]:
		clock.set("hours", time.get_slice(":", 0))
		clock.set("minutes", time.get_slice(":", 1).left(2))
		clock.set("evening", time.ends_with("PM"))
		var read: String = ""
		for digit: Array in clock.get("_bars") as Array:
			var pattern: String = ""
			for bar: MeshInstance3D in digit:
				pattern += "1" if (bar.material_override as StandardMaterial3D).albedo_color.r > 0.5 else "0"
			read += str((clock.get("BARS") as Dictionary).find_key(pattern))
		_assert(read == time.get_slice(":", 0).lpad(2, " ") + time.get_slice(":", 1).left(2), "The clock shows '%s', not %s" % [read, time])
		var halves: Array = clock.get("_halves")
		var lit: Array = halves.map(func(m: MeshInstance3D) -> bool: return (m.material_override as StandardMaterial3D).albedo_color.r > 0.5)
		_assert(lit == [time.ends_with("AM"), time.ends_with("PM")], "At %s the lights AM and PM are %s" % [time, lit])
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
	var by_hand: PackedStringArray = PackedStringArray(["All dead?"])
	by_hand.append_array((load("res://scenes/ui/morning_desk.gd") as Script).call("written_words"))
	by_hand.append_array((load("res://scenes/ui/first_minute.gd") as Script).call("written_words"))
	for text: String in by_hand:
		_assert(not letters.call("missing", text, true), "The hand letters are not all there for '%s'" % text)
	_finished = true


## Every little piece of a letter was drawn on its own: 6000 pieces for one line, more than the whole office.
func _check_handwriting_is_one_shape() -> void:
	var letters: Script = load("res://scenes/ui/stroke_letters.gd") as Script
	var strokes: Array = letters.call("write", "My pen has been empty since that night.", Vector2(100.0, 200.0), 0.098, true)
	var ink: Variant = (load("res://scenes/ui/hand_ink.gd") as Script).call("of", strokes, 5.2, 26.0)
	_assert(ink.shape(0.0).is_empty(), "Before the pen starts there is ink")
	var half: int = ink.shape(0.5).size()
	var full: int = ink.shape(1.0).size()
	_assert(half > 0 and half < full and full % 3 == 0, "Half a line has %d corners, a full line %d" % [half, full])
	_assert(full < 90000, "One line has %d corners" % full)
	var box := Rect2(strokes[0]["points"][0], Vector2.ZERO)
	for s: Dictionary in strokes:
		for at: Vector2 in s["points"]:
			box = box.expand(at)
	for at: Vector2 in ink.points:
		if not box.grow(6.0).has_point(at):
			_assert(false, "Ink far away from the letters: %s" % at)
			break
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
	book.call("show_page", 2)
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
	await _until(func() -> bool: return prompt.is_visible_in_tree(), "The normal [E] line is gone after the first clue") # the eye needs a moment to find the clue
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

## You can look at the list. Hale does not want to. It is no clue, and the case book never speaks about it.
func _check_victors_list_is_only_a_thing() -> void:
	await _go_to_office()
	var list: Node3D = _main.find_child("VictorsList", true, false) as Node3D
	_assert(list != null, "There is no list on Victor's desk")
	if list != null:
		var folder: Node3D = _main.find_child("ManilaFolder", true, false) as Node3D
		_assert(list.global_position.distance_to(folder.global_position) < 0.2, "The list is not at the folder")
		_assert(list.get("lines") == PackedStringArray(["M. Hale, 2211", "All dead?"]), "The list says %s" % [list.get("lines")])
	await _look_at_clue(&"LIST")
	var hud: Control = _main.get_node("HUDLayer/HUDController")
	var prompt: Label = hud.get("_prompt_label")
	_assert(prompt.is_visible_in_tree() and prompt.text == "[E] A list", "At the list stands '%s'" % prompt.text)
	_assert(_tip() != &"pick", "The key line says that this is a clue")
	var clues: int = _known_clues().size()
	await _key(KEY_E)
	var thought: Variant = _main.get("_thought")
	_assert(thought != null and thought.text == "Not now.", "Hale does not think 'Not now.'")
	await _until(func() -> bool: return thought.written >= 1.0, "The thought is never written")
	_assert(not _ss.call("is_modal_open") and _known_clues().size() == clues and not bool(_cs.call("knows_key", &"pick")), "The list counts as a clue")
	await _until(func() -> bool: return thought.text == "", "The thought stays on the screen", 10.0, 3.0)
	await _look_at_clue(&"LIST")
	await _key(KEY_E)
	_assert(thought.text == "Not now.", "The second time nothing happens")
	await _key(KEY_B)
	_assert(thought.text == "", "The thought lies over the board")
	var letters: Script = load("res://scenes/ui/stroke_letters.gd") as Script
	_assert(not letters.call("missing", "Not now.", true), "The handwriting misses a letter")
	for path: String in ["res://data/board_hints.gd", "res://data/case1_database.gd", "res://data/story_beats.gd", "res://data/locale/case1_en.csv", "res://data/locale/case2_en.csv"]:
		var text: String = FileAccess.get_file_as_string(path)
		_assert(not text.contains("2211") and not text.contains("All dead"), "%s speaks about the list" % path)
	_finished = true


## Keiki, 27 December: "the red lamp is a very strong visual impression spot if that's a clue it will be best". You look at it and think. It is no clue card.
func _check_the_red_lamp_is_only_a_thing() -> void:
	await _go_to_office()
	await _look_at_clue(&"LAMP")
	var prompt: Label = _main.get_node("HUDLayer/HUDController").get("_prompt_label")
	_assert(prompt.is_visible_in_tree() and prompt.text == "[E] The red lamp", "At the lamp stands '%s'" % prompt.text)
	_assert(_tip() != &"pick", "The key line says that this is a clue")
	var clues: int = _known_clues().size()
	for time: String in ["The first time", "The second time"]:
		await _key(KEY_E)
		var thought: Variant = _main.get("_thought")
		_assert(thought != null and thought.text == "The police say he fell on this.\nIt is clean.", "%s Hale thinks '%s'" % [time, thought.text if thought != null else ""])
		await _until(func() -> bool: return thought.written >= 1.0, "The thought is never written")
		_assert(not _ss.call("is_modal_open") and _known_clues().size() == clues and not bool(_cs.call("knows_key", &"pick")), "The red lamp counts as a clue")
		await _until(func() -> bool: return thought.text == "", "The thought stays on the screen", 12.0, 3.0)
	_finished = true


# --- what Hale thinks ----------------------------------------------------------------------------------------

const AT_THE_DESK: Array[String] = ["My pen can open a door.", "It can't bring back the dead."]


## Two short sentences stand under each other. Both fit on the screen, and no row touches the other.
func _check_long_thoughts_have_two_rows() -> void:
	var script: Script = load("res://scenes/ui/hand_line.gd") as Script
	var line: Variant = script.new()
	root.add_child(line)
	line.size = Vector2(1920.0, 120.0)
	for key: String in ["MORNING_THOUGHT_PEN", "DESK_THOUGHT"]:
		var rows: PackedStringArray = script.call("rows_of", String(TranslationServer.translate(key)))
		_assert(rows.size() == 2, "%s has %d rows: %s" % [key, rows.size(), rows])
		var strokes: Array = line.strokes_of(String(TranslationServer.translate(key)))
		var box := Rect2(strokes[0]["points"][0], Vector2.ZERO)
		for s: Dictionary in strokes:
			for at: Vector2 in s["points"]:
				box = box.expand(at)
		_assert(box.position.x > 60.0 and box.end.x < 1860.0, "%s is too wide: %s" % [key, box])
		_assert(box.size.y > 120.0 and box.size.y < 200.0, "The two rows of %s are %.0f px high" % [key, box.size.y])
		_assert(box.end.y < 130.0, "%s hangs down to %.0f px, over the line that asks for a key" % [key, box.end.y])
		_assert(script.call("seconds_for", String(TranslationServer.translate(key))) < 6.0, "%s takes %.1f seconds" % [key, script.call("seconds_for", String(TranslationServer.translate(key)))])
	line.queue_free()
	_finished = true


func _check_a_slip_can_have_two_rows() -> void:
	var slip: Variant = (load("res://scenes/ui/typed_slip.gd") as Script).new()
	root.add_child(slip)
	slip.text = "[1] True"
	var low: float = slip.size.y
	slip.text = "The baker asks for your help.\nIs this report true? Look at the photo."
	_assert(slip.size.y > low + 25.0, "Two rows are as high as one: %.0f and %.0f px" % [slip.size.y, low])
	_assert(slip.size.x < 1300.0, "The slip is %.0f px wide" % slip.size.x)
	slip.queue_free()
	await _go_to_desk()
	await _go_on_to(&"REPORT")
	await _until(func() -> bool: return _desk().slip_text() != "", "Nobody says what to do with the report")
	_assert(_desk().slip_text().replace("\n", " ") == "The baker asks for your help. Is this report true? Look at the photo.", "The slip says '%s'" % _desk().slip_text())
	_finished = true


func _stand_at_the_desk() -> void:
	var p: Node3D = _player()
	p.global_position = Vector3(-0.85, 0.05, -0.12) # between the visitor's chair and the wall with the window
	p.rotation.y = -PI * 0.5
	await physics_frame
	await _frames(3)


func _walk_away_from_the_desk() -> void:
	_player().global_position = Vector3(-1.90, 0.05, 0.55)
	await physics_frame
	await _frames(3)


## The most important rule of the pen, said once: when you stand at Victor's desk for the first time.
func _check_hale_thinks_at_victors_desk() -> void:
	await _go_to_office()
	var thought: Variant = _main.get("_thought")
	await _frames(20)
	_assert(thought.text == "", "Hale thinks '%s' before you are at the desk" % thought.text)
	var clues: int = _known_clues().size()
	await _stand_at_the_desk()
	_assert(thought.text == "\n".join(AT_THE_DESK), "At the desk Hale thinks '%s'" % thought.text)
	await _until(func() -> bool: return thought.written >= 1.0, "The thought is never written")
	_assert(thought.darkness() >= 0.6, "Pale words over white papers: behind them it is only %.2f dark" % thought.darkness())
	_assert(not _ss.call("is_modal_open") and bool(_player().get("is_active")) and _known_clues().size() == clues, "The thought stops the game")
	await _until(func() -> bool: return thought.text == "", "The thought stays on the screen", 12.0, 3.0)
	await _walk_away_from_the_desk()
	await _stand_at_the_desk()
	await _frames(20)
	_assert(thought.text == "", "Hale thinks it a second time")
	# a saved game remembers it
	_assert(bool(_cs.call("save_to_disk", TEST_SAVE)), "The game cannot be saved")
	_cs.call("reset_case")
	_assert(bool(_cs.call("load_from_disk", TEST_SAVE)), "The game cannot be loaded")
	await _walk_away_from_the_desk()
	await _stand_at_the_desk()
	await _frames(20)
	_assert(thought.text == "", "After loading Hale thinks it again")
	# a new game starts from the beginning
	_cs.call("reset_case")
	await _stand_at_the_desk()
	_assert(thought.text != "", "In a new game Hale does not think it")
	_ss.call("clear_all")
	_cs.call("start_case2")
	_main.get("_thinking").kill()
	thought.clear()
	await _stand_at_the_desk()
	await _frames(20)
	_assert(thought.text == "", "Hale thinks it in Case 2")
	_finished = true


## It never lies over a book or a clue, and what you just did is more important.
func _check_the_thought_at_the_desk_waits_for_its_turn() -> void:
	await _go_to_office()
	var thought: Variant = _main.get("_thought")
	await _key(KEY_B)
	_assert(bool(_ss.call("is_modal_open")), "The board does not open")
	await _stand_at_the_desk()
	await _frames(20)
	_assert(thought.text == "", "The thought lies over the board")
	await _key(KEY_B)
	await _frames(6)
	_assert(thought.text == "\n".join(AT_THE_DESK), "After the board Hale thinks '%s'" % thought.text)
	await _look_at_clue(&"LIST")
	await _key(KEY_E)
	_assert(thought.text == "Not now.", "At the list Hale still thinks '%s'" % thought.text)
	await _until(func() -> bool: return thought.text == "\n".join(AT_THE_DESK), "The thought was cut off, and it never comes again", 12.0, 3.0)
	_finished = true
