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
		"_check_the_whole_morning", "_check_the_mouse_can_do_it_too", "_check_your_first_report", "_check_seven_months_later",
		"_check_the_morning_tells_the_facts", "_check_the_pills_do_not_come_from_nowhere", "_check_no_word_leaves_its_paper", "_check_papers_can_be_read",
		"_check_words_are_short", "_check_words_can_be_read_over_leah", "_check_nothing_pops_into_view", "_check_first_time_has_no_skip", "_check_seen_before_can_skip", "_check_menu_stops_the_scene",
		"_check_restart_goes_to_your_desk", "_check_a_save_can_be_loaded_at_the_desk", "_check_leah_can_blink", "_check_the_desk_is_from_the_late_1990s", "_check_hales_room_is_like_victors", "_check_leah_has_room", "_check_the_red_digits_show_the_time",
		"_check_typed_letters_are_all_there", "_check_handwriting_is_one_shape", "_check_each_key_is_shown_once", "_check_only_one_line_asks_for_a_key", "_check_a_key_you_know_is_not_shown",
		"_check_key_lines_stay_out_of_case_2", "_check_key_lines_do_not_repeat_the_goal", "_check_victors_list_is_only_a_thing",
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
	_assert(world.clock_text() == "07:04", "The clock shows %s, not 07:04" % world.clock_text())
	_assert(not world.is_leah_here(), "Leah is there before the phone rings")
	var seen: Dictionary = {}
	var press := func() -> void:
		seen[_desk().step] = {"clock": world.clock_text(), "leah": world.is_leah_here(), "mug": world.is_mug_here(), "line": _desk().line_text()}
		await _key(KEY_E)
	var steps: Array[StringName] = await _play_morning(press)
	_assert(" ".join(steps) == "BADGE REPORT RING CALL LEAH CASE NOTE DOUBT BOOK GO", "The steps are %s" % [steps])
	_assert(seen[&"RING"]["clock"] == "07:12", "The phone rings at %s, not at 07:12" % seen[&"RING"]["clock"])
	_assert(seen[&"LEAH"]["clock"] == "07:35", "After the call the clock shows %s. A lot of time went by" % seen[&"LEAH"]["clock"])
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
		"what your job is": ["INVESTIGATOR", "Department of Investigation", "City Hall", "You check police cases and city money", "You may enter every city office", "City workers must answer you", "Review Board, not the police", "the police must open the case again", "M. Hale", "2217"],
		"why a bakery": ["The baker asks for your help", "Is this report true?"],
		"why you start with Victor": ["Victor Lindholm is dead", "Office 304", "The police stayed 23 minutes", "Please check it", "Deputy Director Marsh", "I will call you tonight", "20:56", "Nobody picked up", "Is the report true?"],
		"what the pen has to do with it": ["Seven months later", "Part of my job: I black out names in reports.", "But this pen has been empty since that night.", "Something is missing from my papers", "My pen makes things go missing."],
		"what to do next": ["Wednesday", "I typed your notes for today", "Write down the truth"],
	}
	for what: String in facts:
		for fact: String in facts[what]:
			_assert(words.contains(fact), "The morning does not tell %s: '%s'" % [what, fact])
	for banned: String in ["303", "3/03", "march", "2211", "dream", "lesson", "hours", "audit", "find out about my pen"]:
		_assert(not words.to_lower().contains(banned), "The morning says '%s'" % banned)
	for line: String in (load("res://scenes/ui/morning_desk.gd") as Script).call("spoken_words"):
		_assert(not line.contains("Hale"), "Somebody says the name: %s" % line)
		for word: String in line.to_lower().replace(",", " ").replace(".", " ").split(" ", false):
			_assert(not word in ["he", "she", "him", "his", "her"] or line.contains("Victor") or line.contains("Marsh") or line.contains("desk") or line.contains("his call"), "'%s' in: %s" % [word, line])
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
	for kind: StringName in [&"badge", &"notes", &"report_1", &"report_2", &"list"]:
		var paper: Variant = (load("res://scenes/ui/desk_paper.gd") as Script).new(kind)
		root.add_child(paper)
		await _frames(3)
		var sheet := Rect2(Vector2.ZERO, paper.size).grow(-12.0)
		_assert(paper.typed.size() >= 1, "Nothing is typed on %s" % kind)
		for line: String in paper.typed:
			_assert(sheet.encloses(paper.typed[line]), "'%s' leaves the paper %s: %s" % [line, kind, paper.typed[line]])
			_assert(kind != &"badge" or not (paper.typed[line] as Rect2).grow(10.0).intersects(Rect2(840.0, 46.0, 104.0, 34.0)), "'%s' runs into the hole of the badge: %s" % [line, paper.typed[line]])
			for other: String in paper.typed:
				_assert(other == line or not (paper.typed[line] as Rect2).intersects(paper.typed[other]), "'%s' and '%s' stand on each other" % [line, other])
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
	for thing: String in ["office_phone_90s", "arm_lamp_black", "led_clock", "wood_stamp", "ink_pad", "badge_case", "letter_tray", "door_304", "window_grey_blinds", "pendant_cone_v2"]:
		_assert(thing in things, "Hale's desk has no %s" % thing)
	for old: String in ["desk_phone", "banker_lamp_red_v2", "glass_cupboard_v2", "bay_door_v2"]:
		_assert(not old in things, "%s is not from the late 1990s, or it is Victor's" % old)
	var wall := (world.find_child("RearLeft", true, false) as MeshInstance3D).material_override as StandardMaterial3D
	var paint := (load("res://scenes/world/city_hall_set.gd") as Script).call("wall") as StandardMaterial3D # no class name: it would load before the autoloads
	_assert(wall.albedo_color.is_equal_approx(paint.albedo_color) and wall.albedo_texture == paint.albedo_texture, "Hale's walls should have the paint of City Hall")
	_finished = true


## Read the time from the bars that shine, not from the text that the clock was given.
## Keiki, 26 December: "If they are the same rank they should hv similar layout rooms right?" and "Fax and notice board should be consistent too right?"
## Hale's room is Office 304, turned round: Hale sits where Victor sat. The same model stands in the same place, and the room has the same size.
const LIKE_VICTORS: Dictionary = { # the piece in Office 304: the piece in Hale's room
	"VictorsDesk": "HalesDesk", "OldComputer": "HalesComputer", "Bookcase": "prop_bookcase_glass", "Model_P04": "prop_steel_credenza_p04_v2", "CoatStand": "prop_coat_stand",
	"WasteBin": "prop_wire_bin", "FaxMachine": "prop_fax_machine", "NoticeBoard": "prop_notice_board", "OfficeClock": "prop_office_clock", "WallSwitch": "prop_light_switch_v2",
	"PendantFixture1968": "HangingLamp", "Door304": "OfficeDoor", "VictorsChair": "HalesChair",
}


func _check_hales_room_is_like_victors() -> void:
	await _go_to_desk()
	var hale: Node3D = _desk().world
	var victor: Node3D = _main.get("_office")
	_finished = true
	for piece: String in LIKE_VICTORS:
		var his := victor.find_child(piece, true, false) as Node3D
		var hers := hale.find_child(LIKE_VICTORS[piece], true, false) as Node3D
		_assert(his != null and hers != null, "%s is not in both rooms" % piece)
		if his == null or hers == null:
			continue
		var at: Vector3 = victor.to_local(his.global_position)
		var off: Vector3 = hale.to_local(hers.global_position) - Vector3(-at.x, at.y, -at.z)
		_assert(off.length() < (0.14 if piece in ["Door304", "VictorsChair"] else 0.02), "%s stands in another place than Victor's: %s" % [piece, off])
		_assert(his.scene_file_path == hers.scene_file_path or piece == "VictorsChair", "%s is another model: %s" % [piece, hers.scene_file_path.get_file()]) # his jacket hangs over his chair
	# the same size: from wall to wall
	var walls: Dictionary = {}
	for wall: String in ["WallLeft", "WallRight", "RearLeft", "WallBehindYou"]:
		walls[wall] = Plan.covers(hale.find_child(wall, true, false) as Node3D)
	_assert(absf(walls["WallRight"].position.x - walls["WallLeft"].end.x - 5.2) < 0.02, "Hale's room is %.2f m wide" % (walls["WallRight"].position.x - walls["WallLeft"].end.x))
	_assert(absf(walls["WallBehindYou"].position.y - walls["RearLeft"].end.y - 4.78) < 0.02, "Hale's room is %.2f m deep" % (walls["WallBehindYou"].position.y - walls["RearLeft"].end.y))
	# the same chair for a visitor, on the same piece of carpet. It stands more to the side, because Leah stands before the desk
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
	# from the door, round the desk, to her place: nothing in the way
	for way: Rect2 in [Rect2(zero + Vector2(1.45, -1.35), Vector2(Plan.WALK, 1.85)), Rect2(zero + Vector2(0.36, -1.35), Vector2(1.80, Plan.WALK))]:
		for piece: String in ["HalesDesk", "HalesChair", "modern_arm_chair_01", "prop_coat_stand", "prop_wire_bin"]:
			_assert(not way.intersects(at[piece]), "%s stands in Leah's way from the door" % piece)
	_assert(at["OfficeDoor"].get_center().x - zero.x > 2.4, "The door is not on the side from which Leah comes in")
	# you see her before a quiet wall: nothing begins or ends behind her head
	var head: Vector3 = hale.global_position + Vector3(0.02, 1.56, -1.02)
	for eye: StringName in [&"leah", &"leah_near"]:
		hale.call("set_eye", eye)
		await _frames(2)
		var cam: Camera3D = hale.camera
		var face := Rect2(cam.unproject_position(head) - Vector2.ONE, Vector2.ONE * 2.0).grow((cam.unproject_position(head) - cam.unproject_position(head + Vector3(0.24, 0.0, 0.0))).length())
		for piece: String in ["prop_notice_board", "prop_window_grey_blinds"]:
			for mi: MeshInstance3D in hale.find_child(piece, true, false).find_children("*", "MeshInstance3D", true, false):
				var box: AABB = mi.global_transform * mi.get_aabb()
				var seen := Rect2(cam.unproject_position(box.position), Vector2.ZERO).expand(cam.unproject_position(box.end))
				_assert(not face.intersects(seen), "%s: %s is right behind Leah's head" % [eye, piece])
	_finished = true


func _check_the_red_digits_show_the_time() -> void:
	await _go_to_desk()
	var clock := _desk().world.find_child("LedClock", true, false) as Node3D
	for time: String in ["07:04", "23:41", "12:58", "06:39"]:
		clock.set("hours", time.left(2))
		clock.set("minutes", time.right(2))
		var read: String = ""
		for digit: Array in clock.get("_bars") as Array:
			var pattern: String = ""
			for bar: MeshInstance3D in digit:
				pattern += "1" if (bar.material_override as StandardMaterial3D).albedo_color.r > 0.5 else "0"
			read += str((clock.get("BARS") as Dictionary).find_key(pattern))
		_assert(read == time.replace(":", ""), "The clock shows %s, not %s" % [read, time])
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
	p.global_position = Vector3(-0.75, 0.05, 1.12)
	p.rotation.y = 0.0
	await physics_frame
	await _frames(3)


func _walk_away_from_the_desk() -> void:
	_player().global_position = Vector3(0.345, 0.05, 1.9)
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
