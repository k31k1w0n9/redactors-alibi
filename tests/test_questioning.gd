extends SceneTree

## The questioning [I]: you show two photos of clues that break a lie. In Case 2 you pick one paper from each of three rows.
## Plays the real main scene with real mouse moves, clicks and key presses.

const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1440, 1080), Vector2i(1280, 720)]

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
	_cs.set("progress_path", "user://test_questioning.cfg")
	for check: String in [
		"_check_marsh_says_why_she_answers", "_check_you_pick_photos_not_names", "_check_two_photos_break_a_lie", "_check_a_photo_can_be_taken_back", "_check_a_third_photo_takes_the_place_of_the_first",
		"_check_the_mouse_shows_what_a_photo_says", "_check_a_wrong_pair_stays_on_the_table", "_check_a_right_click_shows_it_large", "_check_the_keyboard_can_do_it_too",
		"_check_only_your_clues_are_there", "_check_the_trap_is_made_of_papers", "_check_no_words_touch_the_edge_of_a_trap_paper", "_check_everything_fits_in_every_window",
	]:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(check):
			continue
		var before: int = _errors.size()
		_ss.call("clear_all")
		_cs.call("reset_case")
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		await _frames(4)
		_ss.call("clear_all")
		_cs.call("meet", &"reyes")
		_finished = false
		await call(check)
		_assert(_finished, "%s stopped early" % check)
		print("  %s: %s" % ["OK" if _errors.size() == before else "FAILED", check.trim_prefix("_check_").replace("_", " ")])
		_ss.call("clear_all")
		_main.queue_free()
		await _frames(3)
	for e: String in _errors:
		printerr("FAIL: %s" % e)
	print("test_questioning: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
	quit(0 if _errors.is_empty() else 1)


# --- helpers -----------------------------------------------------------------------------------------------

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _talk() -> Variant:
	return _main.get_node("HUDLayer/InterrogationHUD")


func _runner() -> DialogueRunner:
	return _talk().get("_runner")


func _find_all_clues() -> void:
	for c: ClueResource in Case1Database.build_clues():
		_cs.call("discover_clue", c.clue_id)
	await _frames(2)


## Goes on until you have to show something.
func _go_to_question(who: StringName) -> void:
	_main.call("_enter_interrogation", who)
	await _frames(3)
	await _go_on()


func _go_on() -> void:
	for i: int in range(12):
		if String(_runner().get_current_node_dict().get("type", "")) != "line":
			break
		_runner().advance()
		await _frames(2)
	await _frames(20)


func _move(at: Vector2) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = at
	mm.global_position = at
	Input.parse_input_event(mm)
	Input.flush_buffered_events()
	await _frames(2)


func _click(at: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await _move(at)
	for down: bool in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.button_index = button
		mb.pressed = down
		mb.position = at
		mb.global_position = at
		Input.parse_input_event(mb)
		Input.flush_buffered_events()
		await _frames(2)


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _frames(2)


func _middle(c: Control) -> Vector2:
	return c.get_global_transform() * (c.size * 0.5)


func _click_card(id: String) -> void:
	await _click(_middle(_talk().tray_cards()[StringName(id)]))


func _button(text: String) -> Button:
	for n: Node in _talk().find_children("*", "Button", true, false):
		if (n as Button).is_visible_in_tree() and (n as Button).text.contains(text) and not n.is_queued_for_deletion():
			return n as Button
	return null


func _node() -> Dictionary:
	return _runner().get_current_node_dict()


# --- the photos --------------------------------------------------------------------------------------------

func _check_you_pick_photos_not_names() -> void:
	await _find_all_clues()
	for who: StringName in [&"reyes", &"marsh"]:
		await _go_to_question(who)
		_assert(_talk().find_children("*", "OptionButton", true, false).is_empty(), "%s: there is still a list with names" % who)
		var cards: Dictionary = _talk().tray_cards()
		_assert(cards.size() == 15, "%s: %d photos on the table, you have 15 clues" % [who, cards.size()])
		for id: StringName in cards:
			var card: ClueCard = cards[id]
			_assert(card.shown_name() == _cs.call("get_clue_title", id) and card.name_fits(), "The name of %s does not fit" % id)
			_assert(card.is_visible_in_tree(), "%s cannot be seen" % id)
	_main.call("_exit_interrogation")
	_finished = true


## Why does a police boss sit there at all? She says it first.
func _check_marsh_says_why_she_answers() -> void:
	var graph: Dictionary = Case1Database.build_marsh_graph()
	var first: Dictionary = graph[graph[&"start"]["next"]]
	_assert(first["type"] == "line" and tr(String(first["line_key"])) == "I must answer you. So ask.", "Sterling's first words are '%s'" % tr(String(first.get("line_key", ""))))
	_assert(tr(String(graph[first["next"]]["line_key"])).contains("Locked from the inside"), "Her statement does not come right after that")
	_assert(Case1Database.get_all_dialogue_line_keys().has(String(first["line_key"])), "The line is not in the list of all lines")
	_finished = true


func _check_two_photos_break_a_lie() -> void:
	await _find_all_clues()
	await _go_to_question(&"reyes")
	var question: StringName = _runner().get_current_node()
	var pair: Array = (_node()["valid_pairs"] as Array)[0]
	_assert(_button("Show these clues").disabled, "You can show clues before you picked any")
	await _click_card(String(pair[0]))
	_assert(_talk().picked() == Array([pair[0]], TYPE_STRING_NAME, &"", null), "After one click you picked %s" % [_talk().picked()])
	_assert(_button("Show these clues").disabled, "One photo is enough to show")
	await _click_card(String(pair[1]))
	_assert(_talk().picked().size() == 2 and not _button("Show these clues").disabled, "Two photos cannot be shown")
	await _click(_middle(_button("Show these clues")))
	await _frames(3)
	_assert(_runner().get_current_node() != question and int(_cs.get("integrity")) == 4, "The right pair does not work: %s, %s mistakes left" % [_runner().get_current_node(), _cs.get("integrity")])
	_assert(_talk().tray_cards().is_empty(), "The photos stay on the table after the answer")
	_finished = true


func _check_a_photo_can_be_taken_back() -> void:
	await _find_all_clues()
	await _go_to_question(&"reyes")
	await _click_card("P-01")
	await _click_card("P-02")
	await _click_card("P-01")
	_assert(_talk().picked() == Array([&"P-02"], TYPE_STRING_NAME, &"", null), "A second click does not take the photo back: %s" % [_talk().picked()])
	await _click((_talk().slot_rect(0) as Rect2).get_center())
	_assert(_talk().picked().is_empty(), "A click on the clue at the top does not take it back: %s" % [_talk().picked()])
	_finished = true


func _check_a_third_photo_takes_the_place_of_the_first() -> void:
	await _find_all_clues()
	await _go_to_question(&"reyes")
	for id: String in ["P-01", "P-02", "P-03"]:
		await _click_card(id)
	_assert(_talk().picked() == Array([&"P-02", &"P-03"], TYPE_STRING_NAME, &"", null), "After three clicks you picked %s" % [_talk().picked()])
	for id: StringName in _talk().tray_cards():
		_assert((_talk().tray_cards()[id] as ClueCard).is_picked == _talk().picked().has(id), "%s is not marked right" % id)
	_finished = true


func _check_the_mouse_shows_what_a_photo_says() -> void:
	await _find_all_clues()
	await _go_to_question(&"reyes")
	for c: ClueResource in Case1Database.build_clues():
		await _move(_middle(_talk().tray_cards()[c.clue_id]))
		_assert(_talk().slot_text(0).contains(tr(String(c.summary_key))) and _talk().slot_text(0).contains(tr(String(c.title_key))), "The mouse is on %s, the paper says: %s" % [c.clue_id, _talk().slot_text(0)])
		_assert(_talk().slot_fits(0), "The text of %s is longer than its paper" % c.clue_id)
	_assert(_talk().picked().is_empty(), "Only looking picks a clue")
	await _click_card("P-01")
	await _move(_middle(_talk().tray_cards()[&"D-02"]))
	_assert(_talk().slot_text(0).contains(tr("CLUE_P01_TITLE")) and _talk().slot_text(1).contains(tr("CLUE_D02_TITLE")), "With one photo picked, the papers say: %s | %s" % [_talk().slot_text(0), _talk().slot_text(1)])
	await _move(Vector2(300.0, 400.0))
	_assert(not _talk().slot_text(1).contains(tr("CLUE_D02_TITLE")), "The photo stays after the mouse is gone")
	_finished = true


## After a wrong pair the same question comes back, and you change one photo. A new question starts empty.
func _check_a_wrong_pair_stays_on_the_table() -> void:
	await _find_all_clues()
	await _go_to_question(&"reyes")
	var question: StringName = _runner().get_current_node()
	var pair: Array = (_node()["valid_pairs"] as Array)[0]
	await _click_card(String(pair[0]))
	var wrong: String = "P-01" if String(pair[1]) != "P-01" and String(pair[0]) != "P-01" else "P-07"
	await _click_card(wrong)
	await _click(_middle(_button("Show these clues")))
	await _go_on()
	_assert(int(_cs.get("integrity")) == 3, "A wrong pair costs %d" % (4 - int(_cs.get("integrity"))))
	_assert(_runner().get_current_node() == question and _talk().picked().size() == 2, "After a wrong pair the photos are gone: %s" % [_talk().picked()])
	await _click_card(wrong)
	await _click_card(String(pair[1]))
	await _click(_middle(_button("Show these clues")))
	await _go_on()
	_main.call("_exit_interrogation")
	await _go_to_question(&"marsh")
	_assert(String(_node().get("type", "")) == "present_evidence" and _talk().picked().is_empty(), "A new question starts with %s" % [_talk().picked()])
	_finished = true


func _check_a_right_click_shows_it_large() -> void:
	await _find_all_clues()
	await _go_to_question(&"reyes")
	await _click(_middle(_talk().tray_cards()[&"D-04"]), MOUSE_BUTTON_RIGHT)
	_assert(_ss.call("top_screen") == _main.get_node("HUDLayer/ClueInspectModal"), "A right click does not show the photo large")
	_assert(_talk().picked().is_empty(), "A right click picks the photo")
	await _key(KEY_ESCAPE)
	_assert(_ss.call("top_screen") == null and _talk().visible and _talk().tray_cards().size() == 15, "After [Esc] you are not back in the talk")
	_finished = true


func _check_the_keyboard_can_do_it_too() -> void:
	await _find_all_clues()
	await _go_to_question(&"reyes")
	var first: ClueCard = _talk().tray_cards()[&"P-01"]
	first.grab_focus()
	await _key(KEY_ENTER)
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	_assert(_talk().picked() == Array([&"P-01", &"P-02"], TYPE_STRING_NAME, &"", null), "With the keyboard you picked %s" % [_talk().picked()])
	_finished = true


func _check_only_your_clues_are_there() -> void:
	_cs.call("discover_clue", &"P-02")
	await _go_to_question(&"reyes")
	for id: StringName in _talk().tray_cards():
		_assert(bool(_cs.call("has_clue", id)), "%s is on the table, but you did not find it" % id)
	_assert(_talk().tray_cards().has(&"P-02") and not _talk().tray_cards().has(&"P-01"), "The table does not show what you found")
	_finished = true


# --- Case 2 ------------------------------------------------------------------------------------------------

func _start_trap() -> void:
	_cs.call("start_case2")
	await _frames(3)
	_ss.call("clear_all")
	for b: StringName in [&"C2_BATCH_1", &"C2_BATCH_2"]:
		_cs.call("lock_batch", b)
	_cs.call("set_redaction_field", &"bait_key", &"REFRACTED_PLAUSIBLE")
	_cs.call("set_redaction_field", &"bait_time_window", &"REDACTED")
	_assert(bool(_cs.call("seal_case2_forged_report")), "The report cannot be sent")
	await _go_to_question(&"case2_trap")


## Three rows of papers: what she said, your report, the truth. One from each.
func _check_the_trap_is_made_of_papers() -> void:
	await _start_trap()
	_assert(_talk().find_children("*", "OptionButton", true, false).is_empty(), "There is still a list")
	var rows: Array = _talk().trap_papers()
	_assert(rows.size() == 3 and rows.all(func(r: Dictionary) -> bool: return r.size() == 3), "The papers are %s" % [rows])
	_assert(_button("Catch her").disabled, "You can catch her before you picked anything")
	var right: Array = [_node()["expected_slip"], _node()["expected_bait"], _node()["expected_truth"]]
	# first with one wrong paper
	for i: int in range(3):
		for id: StringName in rows[i]:
			if (id == right[i]) == (i != 0):
				await _click(_middle(rows[i][id]))
				break
	_assert(not _button("Catch her").disabled, "Three papers are not enough")
	await _click(_middle(_button("Catch her")))
	await _go_on()
	_assert(int(_cs.get("integrity")) == 3, "One wrong paper costs %d" % (4 - int(_cs.get("integrity"))))
	rows = _talk().trap_papers()
	_assert(_talk().trap_picked().slice(1) == right.slice(1), "After a mistake your papers are gone: %s" % [_talk().trap_picked()])
	await _click(_middle(rows[0][right[0]]))
	await _click(_middle(_button("Catch her")))
	await _frames(3)
	_assert(bool(_cs.call("get_flag_bool", &"case2_trap_sprung")), "The right papers do not catch her")
	_finished = true


# --- how it looks ------------------------------------------------------------------------------------------

## Words need some white paper above and below them, for every line that your report can have.
func _check_no_words_touch_the_edge_of_a_trap_paper() -> void:
	await _start_trap()
	var rows: Array = _talk().trap_papers()
	var words: Array[String] = []
	for row: Dictionary in rows:
		for id: StringName in row:
			words.append(str(row[id].text))
	for field: StringName in [&"bait_key", &"bait_time_window", &"bait_witness_lead"]:
		for state: StringName in [&"HONEST", &"REDACTED", &"REFRACTED_PLAUSIBLE", &"REFRACTED_ABSURD"]:
			words.append(Case2Database._report_line({field: state}, field))
	var paper: Button = rows[1][&"BAIT_KEY"]
	var box: StyleBox = paper.get_theme_stylebox("normal")
	var wide: float = paper.size.x - box.content_margin_left - box.content_margin_right
	for text: String in words:
		_assert(text.ends_with("."), "\"%s\" has no full stop" % text)
		var tall: float = paper.get_theme_font("font").get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, paper.get_theme_font_size("font_size")).y
		_assert(paper.size.y - tall >= 16.0, "\"%s\" is %d px high on a paper of %d" % [text, tall, paper.size.y])
	_finished = true


func _check_everything_fits_in_every_window() -> void:
	for is_trap: bool in [false, true]:
		if is_trap:
			await _start_trap()
		else:
			await _find_all_clues()
			await _go_to_question(&"reyes")
		for window: Vector2i in SIZES:
			root.size = window
			await _frames(4)
			var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
			var rects: Dictionary = {}
			for n: Node in _talk().find_children("*", "BaseButton", true, false):
				if (n as Control).is_visible_in_tree() and not n.is_queued_for_deletion():
					rects[n] = (n as Control).get_global_rect()
			for n: Node in _main.get_node("HUDLayer/HUDController").find_children("*", "Button", true, false):
				if (n as Control).is_visible_in_tree():
					rects[n] = (n as Control).get_global_rect()
			for a: Variant in rects:
				var name: String = str(a.get("text")) if a is Button and str(a.get("text")) != "" else str(a.get("clue_id")) if a is ClueCard else str(a)
				_assert(screen.encloses(rects[a]), "%s leaves the window at %s: %s" % [name, window, rects[a]])
				for b: Variant in rects:
					if not is_same(a, b):
						_assert(not (rects[a] as Rect2).grow(-3.0).intersects(rects[b]), "%s lies on %s at %s" % [name, b, window])
			var said: Rect2 = (_talk().get("_line_label") as Control).get_global_rect()
			for a: Variant in rects:
				_assert(not said.intersects(rects[a]), "Something covers what is said at %s" % window)
		root.size = Vector2i(1920, 1080)
		await _frames(3)
		_main.call("_exit_interrogation")
	_finished = true
