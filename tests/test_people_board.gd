extends SceneTree

## The board with people: everybody new stops the game for a moment, gets a photo on the board and strings to the people they know.
## It also has to say who Hale works for. Later, people will disappear from this board, so nobody may leave a hole.

const TEST_PROGRESS: String = "user://test_people_board.cfg"
const TEST_SAVE: String = "user://test_people_board_save.json"
const AT_DESK: Array = [&"hale", &"novak", &"victor", &"leah", &"marsh"]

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
		"_check_everybody_new_is_introduced_once", "_check_the_game_waits_during_an_introduction", "_check_it_says_who_you_work_for",
		"_check_strings_join_the_right_people", "_check_a_new_photo_is_alone_first", "_check_one_press_is_enough_for_a_fast_player", "_check_two_people_share_the_paper", "_check_mouse_and_escape_go_on_too", "_check_other_keys_wait",
		"_check_reyes_is_introduced_before_he_talks", "_check_people_opens_with_p", "_check_the_photo_under_the_mouse_tells_who_it_is",
		"_check_people_are_saved", "_check_an_old_saved_game_knows_people", "_check_skipping_your_desk_keeps_the_people", "_check_a_restart_starts_the_board_again", "_check_case_2_knows_everybody",
		"_check_anybody_can_be_missing", "_check_nobody_points_up_from_marsh", "_check_it_can_be_read_in_every_window",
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
	print("test_people_board: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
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
	await _frames(3)


func _shut_down() -> void:
	Engine.time_scale = 1.0
	_ss.call("clear_all")
	_main.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _desk() -> Variant: # no types: naming a class here would load it before the autoloads are ready
	var m: Variant = _main.get("_morning")
	return m if is_instance_valid(m) else null


func _board() -> Variant:
	return _main.get("_people")


func _is_open() -> bool:
	return _ss.call("top_screen") == _board()


func _script() -> Script:
	return load("res://data/people.gd") as Script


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


func _point(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await _frames(3)


func _until(what: Callable, message: String, seconds: float = 25.0, speed: float = 8.0) -> bool:
	Engine.time_scale = speed
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not what.call() and Time.get_ticks_msec() < end:
		await process_frame
	Engine.time_scale = 1.0
	_assert(what.call(), message)
	return what.call()


func _go_to_desk() -> void:
	_main.call("start_new_game")
	await _frames(3)
	(_main.get("_first_minute") as Object).call("skip")
	await _until(func() -> bool: return _desk() != null, "The desk never came")


## Presses on at the desk until the board opens (or the desk is over). Two people at once: "novak+victor".
func _go_to_next_person() -> StringName:
	Engine.time_scale = 8.0
	var end: int = Time.get_ticks_msec() + 40000
	while _desk() != null and not _is_open() and Time.get_ticks_msec() < end:
		if _desk().is_waiting():
			await _key(KEY_2 if _desk().step == &"REPORT" else KEY_E)
		await process_frame
	Engine.time_scale = 1.0
	return _new_ones() if _is_open() else &""


func _new_ones() -> StringName:
	return StringName("+".join(_board().newcomers()))


func _close_board() -> void:
	await _until(func() -> bool: return _board().is_waiting(), "The board never waits for you")
	await _key(KEY_E)
	await _until(func() -> bool: return not _is_open(), "[E] does not go on")


func _go_to_office() -> void:
	await _go_to_desk()
	_desk().skip()
	await _until(func() -> bool: return _desk() == null and not _ss.call("is_modal_open"), "The office never came")
	await _frames(3)


# --- the introductions -------------------------------------------------------------------------------------

func _check_everybody_new_is_introduced_once() -> void:
	await _go_to_desk()
	var came: Array[StringName] = []
	var stops: Array[StringName] = []
	var steps: Array[StringName] = []
	var lines: Array[String] = []
	while came.size() < 12:
		var who: StringName = await _go_to_next_person()
		if who == &"":
			break
		for id: String in String(who).split("+"):
			came.append(StringName(id))
		stops.append(who)
		steps.append(_desk().step)
		lines.append(_desk().last_line())
		_assert(_board().web().people() == came, "With %s the board shows %s, you met %s" % [who, _board().web().people(), came])
		await _close_board()
	_assert(came == Array(AT_DESK, TYPE_STRING_NAME, &"", null), "At your desk you meet %s" % [came])
	_assert(stops == Array([&"hale", &"novak+victor", &"leah", &"marsh"], TYPE_STRING_NAME, &"", null), "The game stops for %s" % [stops])
	if stops.size() == 4:
		_assert(steps[0] == &"BADGE" and steps[1] == &"CALL" and steps[2] == &"LEAH" and steps[3] == &"CASE", "They come at %s" % [steps])
		_assert(lines[1] == tr("MORNING_CALL_4") and lines[3].contains("Sterling"), "Novak and Victor come after '%s', Sterling after '%s'" % [lines[1], lines[3]])
	_assert(_desk() == null, "The morning did not end")
	_finished = true


func _check_the_game_waits_during_an_introduction() -> void:
	await _go_to_desk()
	await _go_to_next_person()
	await _close_board()
	_assert(await _go_to_next_person() == &"novak+victor", "Novak and Victor are not the next ones")
	var step: StringName = _desk().step
	var world: Node = _desk().world
	await _frames(3)
	_assert(world.process_mode == Node.PROCESS_MODE_DISABLED, "The room goes on behind the board")
	Engine.time_scale = 8.0
	await create_timer(8.0).timeout
	Engine.time_scale = 1.0
	_assert(_is_open() and _desk().step == step, "The board closes alone")
	await _close_board()
	await _frames(3)
	_assert(world.process_mode != Node.PROCESS_MODE_DISABLED, "After the board the room stands still")
	await _until(func() -> bool: return _desk().is_waiting() and _desk().step == &"LEAH", "After the two photos the story does not go on: %s" % _desk().step)
	_finished = true


## What for, which office, and for whom: all three on your own card, right after the badge.
func _check_it_says_who_you_work_for() -> void:
	await _go_to_desk()
	_assert(await _go_to_next_person() == &"hale", "The first photo is not you")
	var text: String = " ".join(_board().note_words())
	for fact: String in ["M. Hale", "Investigator", "Department of Investigation", "You check police cases and city money", "You may enter every city office", "City workers must answer you", "Review Board", "not the police"]:
		_assert(text.contains(fact), "Your card does not say '%s': %s" % [fact, text])
	_assert(_board().web().name_under(&"hale") == "You", "Under your own photo stands '%s'" % _board().web().name_under(&"hale"))
	for word: String in (" " + text.to_lower().replace(".", " ").replace(",", " ") + " ").split(" ", false):
		_assert(not word in ["he", "she", "him", "his", "her"], "Your card says '%s'" % word)
	_finished = true


func _check_strings_join_the_right_people() -> void:
	await _go_to_desk()
	var want: Dictionary = {
		&"hale": [], &"novak+victor": ["novak-victor found him", "victor-hale worked with you"],
		&"leah": ["leah-hale works for you"], &"marsh": ["marsh-victor closed his case"],
	}
	var all: Array[String] = []
	for id: StringName in want:
		_assert(await _go_to_next_person() == id, "%s did not come" % id)
		await _until(func() -> bool: return _board().is_waiting(), "The board never waits")
		for tie: String in want[id]:
			all.append(tie)
		var there: Array[String] = []
		for tie: Array in _board().web().ties():
			there.append("%s-%s %s" % [tie[0], tie[1], (_script().call("tie_words", tie) as String).replace("\n", " ")])
		there.sort()
		all.sort()
		_assert(there == all, "With %s the strings are %s, not %s" % [id, there, all])
		await _close_board()
	_finished = true


## While the new photo is large, no other photo looks out from behind it.
func _check_a_new_photo_is_alone_first() -> void:
	await _go_to_desk()
	await _go_to_next_person()
	await _close_board()
	_assert(await _go_to_next_person() == &"novak+victor", "Novak and Victor do not come")
	_assert(_board().seen(&"hale") < 0.05, "Your own photo looks out from behind the new ones")
	for id: StringName in [&"novak", &"victor"]:
		_assert(_board().photo_size(id) > 1.8, "The photo of %s is not large: %.2f" % [id, _board().photo_size(id)])
		_assert(_board().seen(id) > 0.95, "%s cannot be seen" % id)
	await _until(func() -> bool: return _board().is_waiting(), "The board never waits")
	for id: StringName in [&"novak", &"victor"]:
		_assert(is_equal_approx(_board().photo_size(id), 1.0), "%s does not go to its place" % id)
	_assert(_board().seen(&"hale") > 0.95, "After that the board is not complete")
	_finished = true


## Two people share one stop: both names, both jobs and both lines stand on the paper.
func _check_two_people_share_the_paper() -> void:
	await _go_to_desk()
	await _go_to_next_person()
	await _close_board()
	await _go_to_next_person()
	var words: PackedStringArray = _board().note_words()
	for id: StringName in [&"novak", &"victor"]:
		for part: String in ["name", "job", "text"]:
			_assert(words.has(_script().call("words", id, part)), "The paper does not say %s of %s: %s" % [part, id, words])
	_assert(_board().note_fits(), "Two people are too long for the paper")
	_finished = true


func _check_one_press_is_enough_for_a_fast_player() -> void:
	await _go_to_desk()
	await _go_to_next_person()
	_assert(not _board().is_waiting(), "The photo does not move")
	await _key(KEY_E)
	_assert(_is_open(), "The first press closes the board before the text can be read")
	_assert(_board().is_waiting(), "A press does not finish the moving photo")
	await _key(KEY_E)
	await _until(func() -> bool: return not _is_open(), "The second press does not go on")
	_finished = true


func _check_mouse_and_escape_go_on_too() -> void:
	await _go_to_desk()
	await _go_to_next_person()
	await _until(func() -> bool: return _board().is_waiting(), "The board never waits")
	await _click(Vector2(960.0, 1000.0))
	await _until(func() -> bool: return not _is_open(), "A click does not go on")
	_assert(await _go_to_next_person() == &"novak+victor", "After a click the story does not go on")
	await _key(KEY_ESCAPE)
	await _until(func() -> bool: return not _is_open(), "[Esc] does not close the photo")
	_assert(_desk() != null and _ss.call("top_screen") == _desk(), "[Esc] on the board leaves the desk")
	_assert(await _go_to_next_person() == &"leah", "After [Esc] the story does not go on")
	_finished = true


func _check_other_keys_wait() -> void:
	await _go_to_desk()
	await _go_to_next_person()
	await _until(func() -> bool: return _board().is_waiting(), "The board never waits")
	for code: Key in [KEY_TAB, KEY_B, KEY_T, KEY_I, KEY_R, KEY_P, KEY_1, KEY_2]:
		await _key(code)
		_assert(_is_open() and _new_ones() == &"hale", "[%s] works during an introduction" % OS.get_keycode_string(code))
	await _close_board()
	for code: Key in [KEY_TAB, KEY_B, KEY_T, KEY_I, KEY_R, KEY_P]:
		await _key(code)
		_assert(_ss.call("top_screen") == _desk(), "[%s] works at your desk" % OS.get_keycode_string(code))
	_finished = true


func _check_reyes_is_introduced_before_he_talks() -> void:
	await _go_to_office()
	var talk: Control = _main.get_node("HUDLayer/InterrogationHUD") as Control
	await _key(KEY_I)
	await _frames(3)
	_assert(_is_open() and _new_ones() == &"reyes", "Reyes is not introduced")
	_assert(not talk.visible, "Reyes talks behind the board")
	_assert(_board().web().ties().any(func(t: Array) -> bool: return t[0] == &"reyes"), "Reyes has no string")
	await _close_board()
	await _frames(3)
	_assert(talk.visible and bool(_main.get("_in_interrogation")) and not _ss.call("is_modal_open"), "After his photo Reyes does not talk")
	await _key(KEY_I)
	await _key(KEY_I)
	await _frames(3)
	_assert(not _is_open() and talk.visible, "Reyes is introduced twice")
	# Sterling is on the board since the morning
	_cs.call("discover_clue", &"T-01")
	_cs.call("set_flag", &"club_visited", true) # before that Sterling is at the Civic Club (test_club_visit)
	await _key(KEY_I)
	await _key(KEY_I)
	_assert(not _is_open() and talk.visible, "Sterling is introduced again")
	_finished = true


# --- [P] ---------------------------------------------------------------------------------------------------

func _book() -> Variant:
	return _main.get_node("HUDLayer/PrivateLedgerModal")


## [P] is a page in the case book.
func _check_people_opens_with_p() -> void:
	await _go_to_office()
	await _key(KEY_P)
	_assert(_ss.call("top_screen") == _book() and _book().open_page() == 1, "[P] does not open the people in the case book")
	var web: Variant = _book().web()
	_assert(web.people() == Array(AT_DESK, TYPE_STRING_NAME, &"", null), "After the desk the book shows %s" % [web.people()])
	_assert(web.ties().size() == 4, "%d strings" % web.ties().size())
	_assert(not (_main.get_node("World3D/PlayerController") as Node).get("is_active"), "You walk behind the book")
	await _key(KEY_P)
	_assert(not _ss.call("is_modal_open"), "[P] does not close it")
	await _key(KEY_P)
	await _key(KEY_ESCAPE)
	_assert(not _ss.call("is_modal_open"), "[Esc] does not close it")
	_finished = true


func _check_the_photo_under_the_mouse_tells_who_it_is() -> void:
	await _go_to_office()
	await _key(KEY_P)
	await _frames(3)
	for id: StringName in AT_DESK:
		await _point(_book().web().photo_rect(id).get_center())
		_assert(_book().person_note()[0] == _script().call("words", id, "name"), "The mouse is on %s, the page says %s" % [id, _book().person_note()[0]])
	_finished = true


# --- saved games -------------------------------------------------------------------------------------------

func _check_people_are_saved() -> void:
	await _go_to_office()
	await _key(KEY_I)
	await _close_board()
	_cs.call("save_to_disk")
	_cs.call("reset_case")
	_assert((_cs.get("people_met") as Array).is_empty(), "A new game knows people")
	_cs.call("load_from_disk")
	_assert((_cs.get("people_met") as Array).size() == 6, "The saved game knows %s" % [_cs.get("people_met")])
	_finished = true


## Games saved before there was a board: everybody from the desk is known, and Reyes if you already talked to him.
func _check_an_old_saved_game_knows_people() -> void:
	for has_talked: bool in [false, true]:
		_cs.call("reset_case")
		if has_talked:
			_cs.call("discover_clue", &"T-01")
		_cs.call("save_to_disk")
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE))
		data.erase("people_met")
		var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
		f.store_string(JSON.stringify(data))
		f.close()
		_cs.call("reset_case")
		_cs.call("load_from_disk")
		_assert((_cs.get("people_met") as Array).size() == (6 if has_talked else 5), "An old saved game knows %s" % [_cs.get("people_met")])
	_finished = true


func _check_skipping_your_desk_keeps_the_people() -> void:
	await _go_to_desk()
	_desk().skip()
	await _until(func() -> bool: return _desk() == null, "The desk stays")
	_assert(not _ss.call("is_modal_open"), "After the skip the board opens")
	_assert((_cs.get("people_met") as Array).size() == 5, "After the skip you know %s" % [_cs.get("people_met")])
	_finished = true


func _check_a_restart_starts_the_board_again() -> void:
	await _go_to_office()
	(_main.get_node("HUDLayer/PauseMenuModal") as Control).emit_signal("case1_restart_requested")
	await _until(func() -> bool: return _desk() != null, "Restart does not go to your desk")
	_assert(await _go_to_next_person() == &"hale", "After a restart nobody is introduced")
	# the menu can go away from here too
	_main.call("show_title")
	await _frames(4)
	_assert(_desk() == null and not _is_open(), "The board stays over the title page")
	_finished = true


## The menu can start Case 2 at once. By then you know everybody from Case 1.
func _check_case_2_knows_everybody() -> void:
	await _frames(2)
	_main.call("_start_case2_flow")
	await _frames(3)
	_assert((_cs.get("people_met") as Array).size() == 7, "In Case 2 you know %s" % [_cs.get("people_met")])
	_finished = true


# --- the rules of the story --------------------------------------------------------------------------------

## People will disappear later. Without them there is no frame, no string and no "?" left.
func _check_anybody_can_be_missing() -> void:
	await _go_to_office()
	for gone: StringName in _script().get_script_constant_map()["ALL"]:
		var left: Array[StringName] = []
		for id: StringName in _script().get_script_constant_map()["ALL"]:
			if id != gone:
				left.append(id)
		_board().show_people(left)
		_cs.set("people_met", left)
		_book().call("_refresh_all")
		await _frames(2)
		for web: Variant in [_board().web(), _book().web()]:
			_assert(web.people() == left, "Without %s the board shows %s" % [gone, web.people()])
			_assert(web.photo_count() == left.size(), "Without %s there are %d photos" % [gone, web.photo_count()])
			for tie: Array in web.ties():
				_assert(tie[0] != gone and tie[1] != gone, "A string goes to %s, who is gone" % gone)
			_assert(web.tag_count() == web.ties().size(), "Without %s a paper hangs on no string" % gone)
		_assert(not (_script().call("words", gone, "name") as String) in _board().note_words() + _book().person_note(), "The paper still tells about %s" % gone)
	_finished = true


func _check_nobody_points_up_from_marsh() -> void:
	for text: String in _script().call("all_words"):
		_assert(not text.replace("Deputy Director", "").contains("Director"), "The board talks about a Director: %s" % text)
		for banned: String in ["303", "2211", "March", "glass", "?"]:
			_assert(not text.contains(banned), "The board says '%s': %s" % [banned, text])
		_assert(text.split(" ", false).size() <= (27 if text.begins_with("You check") else 22), "%d words: %s" % [text.split(" ", false).size(), text]) # what you may do needs a few more words
	for tie: Array in _script().get_script_constant_map()["TIES"]:
		_assert(not &"marsh" in tie or &"victor" in tie or &"varga" in tie, "Sterling has a string to %s" % [tie])
		_assert(not &"leah" in tie or &"hale" in tie, "Leah has a string to %s" % [tie])
	_finished = true


# --- how it looks ------------------------------------------------------------------------------------------

func _check_it_can_be_read_in_every_window() -> void:
	await _go_to_office()
	for part: int in 3:
		var in_book: bool = part > 0
		if part == 2: # after the club, with everybody
			_cs.set("people_met", Array(_script().get_script_constant_map()["ALL"].keys(), TYPE_STRING_NAME, &"", null))
			_book().call("_refresh_all")
			await _frames(2)
		elif in_book:
			await _close_board()
			await _key(KEY_ESCAPE)
			await _key(KEY_P)
		else:
			await _key(KEY_I)
			await _until(func() -> bool: return _board().is_waiting(), "The board never waits")
		var web: Variant = _book().web() if in_book else _board().web()
		var where: String = "in the book" if in_book else "on the board"
		_assert(web.people().size() == (7 if part == 2 else 6), "%d people %s" % [web.people().size(), where])
		for window: Vector2i in [Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(1280, 720), Vector2i(1600, 1200), Vector2i(2560, 1080)]:
			root.size = window
			await _frames(3)
			var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
			var rects: Array[Rect2] = []
			for id: StringName in web.people():
				var r: Rect2 = web.photo_rect(id)
				_assert(screen.encloses(r), "%s is cut off %s at %s: %s" % [id, where, window, r])
				for other: Rect2 in rects:
					_assert(not r.intersects(other), "%s lies on another photo %s at %s" % [id, where, window])
				rects.append(r)
			var tags: Array = web.tag_rects()
			for i: int in tags.size():
				for k: int in i:
					_assert(not (tags[i] as Rect2).grow(-3.0).intersects((tags[k] as Rect2).grow(-3.0)), "Two papers lie on each other %s at %s" % [where, window])
			for tag: Rect2 in tags:
				for r: Rect2 in rects:
					_assert(not r.grow(-4.0).intersects(tag), "A paper on a string covers a photo %s at %s: %s %s" % [where, window, tag, r])
		root.size = Vector2i(1920, 1080)
		await _frames(3)
		for pin: Vector2 in web.pin_places():
			for id: StringName in web.people():
				_assert(not (web.name_rect(id) as Rect2).grow(9.0).has_point(pin), "A pin lies on the name of %s %s" % [id, where])
		for id: StringName in web.people():
			_assert(web.fact_fits(id), "The line under %s is too long: %s" % [id, web.fact_under(id)])
			if in_book:
				_book().show_person(id)
				await _frames(2)
				_assert(_book().person_fits(), "The text about %s is longer than the page" % id)
			else:
				_board().show_note([id])
				await _frames(2)
				_assert(_board().note_fits(), "The text about %s is longer than the paper" % id)
	_finished = true
