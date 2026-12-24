extends SceneTree

## The notes [Tab] are a case book: people with faces, one question per spread, sentences with blanks.
## The board [B] is a pin board: one photo per clue, red strings from pin to pin, the clue names always readable.
## Plays the real main scene with real mouse moves and key presses.

const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1440, 1080)]

var _errors: Array[String] = []
var _main: Node
var _cs: Node
var _ss: Node
var _finished: bool = false # a script error stops a check early, that must count as a failure


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	_cs = root.get_node("CaseState")
	_ss = root.get_node("ScreenStack")
	_cs.set("progress_path", "user://test_book_progress.cfg")
	for check: String in [
		"_check_every_clue_has_a_photo", "_check_no_photo_is_too_dark", "_check_people_have_faces", "_check_one_question_per_spread",
		"_check_answers_make_sentences", "_check_a_guess_stays_when_pages_turn", "_check_a_new_guess_clears_the_old_result", "_check_right_answers_turn_into_print",
		"_check_old_saves_open_in_the_book", "_check_cards_do_not_overlap", "_check_strings_never_cover_a_name",
		"_check_drag_makes_a_string", "_check_click_twice_makes_a_string", "_check_a_string_can_be_cut", "_check_cut_buttons_are_small_and_apart", "_check_unknown_clues_stay_hidden",
		"_check_every_matching_pair_has_a_hint", "_check_hints_only_ask", "_check_a_right_string_gives_a_hint", "_check_a_wrong_string_gives_nothing",
		"_check_two_pairs_can_give_one_hint", "_check_a_right_string_looks_different", "_check_a_hint_stays", "_check_hints_are_saved",
		"_check_only_five_loose_strings", "_check_case2_hints", "_check_hints_fit_on_the_page", "_check_hint_and_clue_fit_on_the_paper",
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
		_finished = false
		await call(check)
		_assert(_finished, "%s stopped early" % check)
		print("  %s: %s" % ["OK" if _errors.size() == before else "FAILED", check.trim_prefix("_check_").replace("_", " ")])
		_ss.call("clear_all")
		_main.queue_free()
		await _frames(3)
	for e: String in _errors:
		printerr("FAIL: %s" % e)
	print("test_case_book_and_board: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
	quit(0 if _errors.is_empty() else 1)


# --- helpers -----------------------------------------------------------------------------------------------

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _book() -> Control:
	return _main.get_node("HUDLayer/PrivateLedgerModal") as Control


func _board() -> Control:
	return _main.get_node("HUDLayer/DeductionBoardModal") as Control


func _open(screen: Control) -> void:
	_ss.call("clear_all")
	_ss.call("push_screen", screen)
	await _frames(4)


func _find_all_clues() -> void:
	for c: ClueResource in Case1Database.build_clues():
		_cs.call("discover_clue", c.clue_id)
	await _frames(2)


func _mouse(at: Vector2, down: Variant = null) -> void:
	var ev: InputEvent
	if down == null:
		var mm := InputEventMouseMotion.new()
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0
		ev = mm
	else:
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		ev = mb
	ev.set("position", at)
	ev.set("global_position", at)
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(2)


func _drag(from: Vector2, to: Vector2) -> void:
	await _mouse(from)
	await _mouse(from, true)
	for i: int in range(1, 6):
		await _mouse(from.lerp(to, i / 5.0))
	await _mouse(to, false)


func _click(at: Vector2) -> void:
	await _mouse(at)
	await _mouse(at, true)
	await _mouse(at, false)


func _card_center(id: StringName) -> Vector2:
	var card: Control = (_board().get("_card_buttons") as Dictionary)[id]
	return card.get_global_transform() * (card.size * 0.5)


func _visible_slots() -> Array[OptionButton]:
	var out: Array[OptionButton] = []
	for n: Node in _book().find_children("*", "OptionButton", true, false):
		if (n as Control).is_visible_in_tree():
			out.append(n as OptionButton)
	return out


func _links() -> int:
	return (_cs.get("board_links") as Array).size()


## The four corners of a control on the screen, also when it is turned a little.
func _corners(c: Control) -> PackedVector2Array:
	var t: Transform2D = c.get_global_transform()
	return PackedVector2Array([t * Vector2.ZERO, t * Vector2(c.size.x, 0), t * c.size, t * Vector2(0, c.size.y)])


# --- the case book -----------------------------------------------------------------------------------------

func _check_every_clue_has_a_photo() -> void:
	for c: ClueResource in Case1Database.build_clues() + Case2Database.build_clues():
		_assert(PaperLook.photo(c.clue_id) != null, "No photo for clue %s" % c.clue_id)
	_finished = true


## More than half of a photo in near black: nobody can see what it shows.
func _check_no_photo_is_too_dark() -> void:
	var folder: String = "res://assets/ui/photos/"
	var seen: int = 0
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".png"):
			continue
		var image: Image = (load(folder + file) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image.resize(64, 48, Image.INTERPOLATE_LANCZOS)
		var black: int = 0
		for y: int in range(48):
			for x: int in range(64):
				black += 1 if image.get_pixel(x, y).get_luminance() < 0.1 else 0
		seen += 1
		_assert(black < 64 * 48 * 0.55, "%s is too dark: %d%% of it is almost black" % [file, black * 100 / (64 * 48)])
	_assert(seen >= 30, "Only %d photos were looked at" % seen)
	_finished = true


func _check_people_have_faces() -> void:
	await _open(_book())
	var words: String = " ".join(_texts(_book()))
	for who: String in ["Victor", "Novak", "Reyes", "Marsh"]:
		_assert(words.contains(who), "The first spread should show %s" % who)
	var faces: int = 0
	for n: Node in _book().find_children("*", "TextureRect", true, false):
		if (n as Control).is_visible_in_tree() and (n as TextureRect).texture != null:
			faces += 1
	_assert(faces >= 4, "The first spread should show 4 faces, it shows %d" % faces)
	_assert(_visible_slots().is_empty(), "No questions on the people spread")
	_finished = true


func _check_one_question_per_spread() -> void:
	await _open(_book())
	for page: int in [1, 2, 3]:
		_book().call("show_page", page)
		await _frames(30)
		_assert(_visible_slots().size() == 3, "Spread %d should have 3 blanks, it has %d" % [page, _visible_slots().size()])
	_cs.call("start_case2")
	await _frames(3)
	_assert(int(_book().call("page_count")) == 3, "Case 2 has the people and 2 questions")
	_finished = true


func _check_answers_make_sentences() -> void:
	var expect: Dictionary = {
		"BATCH_1": ["Victor died from a hit on the steel cabinet.", "It happened at 20:56, during the call.", "The pills were put in the mug later."],
		"BATCH_2": ["The door was locked from outside with key MK-3.", "Novak was in the basement.", "Reyes came back to copy papers."],
		"BATCH_3": ["The killer is Corinne Marsh.", "The killer came in through the alley and back door.", "The killer had a plan: the work order."],
		"C2_BATCH_1": ["Voucher 409 is in locker B-14.", "Key K-14 was copied for Marsh.", "Your trap is hidden powder on the lock."],
		"C2_BATCH_2": ["Marsh reads your report by 23:15, the same night.", "She can open B-14 at 23:30, when the guards change.", "To make her go there, say you missed the locker."],
	}
	for b: LedgerBatchResource in Case1Database.build_ledger_batches() + Case2Database.build_ledger_batches():
		for i: int in range(3):
			var said: String = "%s %s." % [tr(b.clause_keys[i]), tr(String(b.expected_option_ids[i]))]
			_assert(said == expect[String(b.batch_id)][i], "%s line %d reads: %s" % [b.batch_id, i + 1, said])
	_finished = true


func _check_a_guess_stays_when_pages_turn() -> void:
	await _open(_book())
	_book().call("show_page", 1)
	await _frames(30)
	_visible_slots()[0].select(1)
	_book().call("show_page", 2)
	await _frames(30)
	_ss.call("clear_all")
	await _open(_book())
	_assert(_visible_slots().size() == 3, "The book should open where it was closed")
	_book().call("show_page", 1)
	await _frames(30)
	_assert(_visible_slots()[0].selected == 1, "A guess should still be there after turning pages")
	_finished = true


func _check_a_new_guess_clears_the_old_result() -> void:
	await _open(_book())
	_book().call("show_page", 1)
	await _frames(30)
	var status: Label = (_book().get("_status_labels") as Dictionary)[&"BATCH_1"]
	((_book().get("_verify_buttons") as Dictionary)[&"BATCH_1"] as Button).pressed.emit()
	await _frames(2)
	_assert(status.text != "", "The Check button should answer something")
	_visible_slots()[0].get_popup().index_pressed.emit(1)
	await _frames(2)
	_assert(status.text == "", "The old result should go away after a new choice, it says '%s'" % status.text)
	_finished = true


func _check_right_answers_turn_into_print() -> void:
	await _open(_book())
	_book().call("show_page", 1)
	await _frames(30)
	var slot: OptionButton = _visible_slots()[0]
	var hand: Font = slot.get_theme_font("font")
	_cs.call("lock_batch", &"BATCH_1")
	await _frames(40)
	_assert(slot.disabled and slot.get_theme_font("font") != hand, "Right answers should change from handwriting to print")
	_assert(" ".join(_texts(_book())).contains(tr("UI_BATCH_VERIFIED")), "The page should say that the answers are right")
	_book().call("show_page", 0)
	await _frames(30)
	_assert(" ".join(_texts(_book())).contains("20:56"), "The people spread should tell what is known about Victor now")
	_finished = true


func _check_old_saves_open_in_the_book() -> void:
	_cs.call("lock_batch", &"BATCH_2")
	var path: String = "user://test_book_save.json"
	_assert(bool(_cs.call("save_to_disk", path)), "Saving should work")
	_cs.call("reset_case")
	_assert(bool(_cs.call("load_from_disk", path)), "Loading should work")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await _open(_book())
	_book().call("show_page", 2)
	await _frames(30)
	for s: OptionButton in _visible_slots():
		_assert(s.disabled and s.selected >= 0, "A solved page from a saved game should show its answers")
	_finished = true


# --- the board ---------------------------------------------------------------------------------------------

func _check_cards_do_not_overlap() -> void:
	await _find_all_clues()
	for case_num: int in [1, 2]:
		if case_num == 2:
			_cs.call("start_case2")
		for sz: Vector2i in SIZES:
			root.size = sz
			await _open(_board())
			var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
			var cards: Array = (_board().get("_card_buttons") as Dictionary).values()
			_assert(cards.size() == (15 if case_num == 1 else 8), "Case %d shows %d cards" % [case_num, cards.size()])
			for i: int in range(cards.size()):
				var a: PackedVector2Array = _corners(cards[i])
				for p: Vector2 in a:
					_assert(screen.has_point(p), "Case %d, %s: a card leaves the screen" % [case_num, sz])
				for j: int in range(i):
					_assert(Geometry2D.intersect_polygons(a, _corners(cards[j])).is_empty(), "Case %d, %s: cards %d and %d overlap" % [case_num, sz, i, j])
	root.size = Vector2i(1920, 1080)
	_finished = true


func _check_strings_never_cover_a_name() -> void:
	await _find_all_clues()
	await _open(_board())
	var ids: Array = (_board().get("_card_buttons") as Dictionary).keys()
	for i: int in range(ids.size()):
		for j: int in range(i):
			_cs.call("toggle_board_link", ids[i], ids[j])
	await _frames(4)
	var strings: Control = _board().get("_string_layer")
	var names: Dictionary = _board().get("_name_labels")
	_assert(names.size() == 15, "Every found clue needs its name on the board")
	for id: StringName in names:
		var label: Label = names[id]
		_assert(label.is_greater_than(strings), "The name of %s is under the strings" % id)
		_assert(label.get_line_count() == 1 and label.get_minimum_size().x <= label.size.x + 0.5, "The name of %s doesn't fit" % id)
		for knot: Control in _board().call("get_cut_buttons"):
			var hit: bool = not Geometry2D.intersect_polygons(_corners(label), _corners(knot)).is_empty()
			_assert(not hit, "A cut button covers the name of %s" % id)
	_finished = true


func _check_drag_makes_a_string() -> void:
	await _find_all_clues()
	await _open(_board())
	await _drag(_card_center(&"P-01"), _card_center(&"D-01"))
	_assert(_links() == 1, "Dragging from one photo to another should join them, links: %d" % _links())
	await _drag(_card_center(&"P-02"), Vector2(12, 1070))
	_assert(_links() == 1, "Letting go next to the board should do nothing")
	_assert(str(_cs.call("get_breach_board_link_text")) == "D-01 <-> P-01", "The string should join the two photos that were used")
	_finished = true


func _check_click_twice_makes_a_string() -> void:
	await _find_all_clues()
	await _open(_board())
	await _click(_card_center(&"P-04"))
	await _click(_card_center(&"D-06"))
	_assert(_links() == 1, "Clicking two photos should join them too")
	_finished = true


func _check_a_string_can_be_cut() -> void:
	await _find_all_clues()
	await _open(_board())
	_cs.call("toggle_board_link", &"P-01", &"D-05")
	await _frames(4)
	var knots: Array = _board().call("get_cut_buttons")
	_assert(knots.size() == 1, "Every string needs one cut button")
	if knots.size() == 1:
		var k: Control = knots[0]
		await _click(k.get_global_transform() * (k.size * 0.5))
		_assert(_links() == 0, "One click should cut the string")
	_cs.call("undo_board_link")
	await _frames(3)
	_assert(_links() == 1 and (_board().call("get_cut_buttons") as Array).size() == 1, "Undo should bring the string back")
	_finished = true


func _check_cut_buttons_are_small_and_apart() -> void:
	await _find_all_clues()
	await _open(_board())
	for pair: Array in [["P-01", "D-01"], ["P-06", "P-07"], ["P-05", "P-08"], ["D-02", "D-04"], ["D-05", "P-07"], ["D-06", "P-05"], ["T-01", "P-08"], ["P-02", "D-02"], ["P-03", "D-03"]]:
		_cs.call("toggle_board_link", StringName(pair[0]), StringName(pair[1]))
	await _frames(4)
	var knots: Array = _board().call("get_cut_buttons")
	_assert(knots.size() == 9, "9 strings need 9 cut buttons, there are %d" % knots.size())
	for i: int in range(knots.size()):
		var a: Rect2 = (knots[i] as Control).get_rect()
		_assert(a.size.x <= 32.0 and a.size.y <= 32.0, "The cut button is too big: %s" % a.size)
		for j: int in range(i):
			_assert(not a.intersects((knots[j] as Control).get_rect()), "Two cut buttons lie on each other at %s" % a.position)
	_finished = true


func _check_unknown_clues_stay_hidden() -> void:
	await _open(_board())
	var words: String = " ".join(_texts(_board()))
	_assert(not words.contains(tr("CLUE_P07_TITLE")), "A clue that isn't found yet must not show its name")
	_assert(words.contains(tr("CLUE_D01_TITLE")), "The clues from the files are there from the start")
	_finished = true


# --- hints from right strings ------------------------------------------------------------------------------

func _pair(a: Variant, b: Variant) -> String:
	return "%s+%s" % ([a, b] if str(a) < str(b) else [b, a])


## Every pair the rest of the game treats as belonging together: "Compare with" on a clue, and what breaks a lie.
func _pairs_of_the_game(case_number: int) -> Dictionary:
	var out: Dictionary = {}
	for c: ClueResource in (Case2Database.build_clues() if case_number == 2 else Case1Database.build_clues()):
		for other: StringName in c.linked_ids:
			out[_pair(c.clue_id, other)] = true
	if case_number == 1:
		for graph: Dictionary in [Case1Database.build_reyes_graph(), Case1Database.build_marsh_graph()]:
			for beat: Variant in graph.values():
				for pair: Array in (beat as Dictionary).get("valid_pairs", []):
					out[_pair(pair[0], pair[1])] = true
	return out


func _found() -> Array:
	return _cs.get("found_hints")


func _text_of(hint_id: StringName) -> String:
	return tr(String(BoardHints.get_hint(hint_id)["text_key"]))


func _check_every_matching_pair_has_a_hint() -> void:
	for case_number: int in [1, 2]:
		var expected: Dictionary = _pairs_of_the_game(case_number)
		var batches: Array = (Case2Database.build_ledger_batches() if case_number == 2 else Case1Database.build_ledger_batches()).map(func(b: LedgerBatchResource) -> StringName: return b.batch_id)
		var seen: Dictionary = {}
		var asked: Dictionary = {}
		for hint: Dictionary in BoardHints.for_case(case_number):
			_assert(batches.has(hint["batch"]), "%s belongs to no question in the book" % hint["id"])
			asked[hint["batch"]] = true
			for pair: Array in hint["pairs"]:
				var key: String = _pair(pair[0], pair[1])
				_assert(not seen.has(key), "%s has two hints" % key)
				_assert(expected.has(key), "%s gives a hint, but nothing else in the game joins these two" % key)
				_assert(BoardHints.of_pair(pair[1], pair[0]) == hint["id"], "%s should work in both directions" % key)
				seen[key] = true
		for key: String in expected:
			_assert(seen.has(key), "The game joins %s, but the board gives no hint" % key)
		_assert(asked.size() == batches.size(), "Case %d: every question in the book should have a hint" % case_number)
	_finished = true


## A hint is a short question. It never says the answer, and Case 1 never names the killer.
func _check_hints_only_ask() -> void:
	var texts: Dictionary = {}
	for case_number: int in [1, 2]:
		var answers: PackedStringArray = []
		for b: LedgerBatchResource in (Case2Database.build_ledger_batches() if case_number == 2 else Case1Database.build_ledger_batches()):
			for id: StringName in b.expected_option_ids:
				answers.append(tr(String(id)).to_lower())
		for hint: Dictionary in BoardHints.for_case(case_number):
			var text: String = _text_of(hint["id"])
			_assert(text != String(hint["text_key"]), "%s has no text" % hint["id"])
			_assert(text.ends_with("?"), "A hint should ask, not tell: %s" % text)
			_assert(text.split(" ", false).size() <= 10, "This hint is too long: %s" % text)
			_assert(not texts.has(text), "Two hints say the same: %s" % text)
			texts[text] = true
			_assert(case_number == 2 or not text.contains("Marsh"), "A Case 1 hint must not name the killer: %s" % text)
			for answer: String in answers:
				_assert(not text.to_lower().contains(answer), "This hint gives the answer '%s': %s" % [answer, text])
	_finished = true


func _check_a_right_string_gives_a_hint() -> void:
	await _find_all_clues()
	await _open(_board())
	await _drag(_card_center(&"P-01"), _card_center(&"D-01"))
	_assert(_found().size() == 1, "A right string should give one hint, there are %d" % _found().size())
	if _found().size() == 1:
		var text: String = _text_of(_found()[0])
		var on_board: String = " ".join(_texts(_board()))
		_assert(on_board.contains(text), "The board should show the new hint")
		_assert(on_board.contains("page 1"), "The board should say on which page of the book the hint is")
		await _open(_book())
		_book().call("show_page", 1)
		await _frames(30)
		_assert(" ".join(_texts(_book())).contains(text), "The hint should be in the book on page 1")
		_book().call("show_page", 2)
		await _frames(30)
		_assert(not " ".join(_texts(_book())).contains(text), "The hint should only be on the page of its question")
	_finished = true


func _check_a_wrong_string_gives_nothing() -> void:
	await _find_all_clues()
	await _open(_board())
	var mistakes: int = _cs.get("integrity")
	await _drag(_card_center(&"P-04"), _card_center(&"D-06"))
	_assert(_links() == 1 and _found().is_empty(), "A wrong string should hang there and give no hint")
	_assert(int(_cs.get("integrity")) == mistakes, "A wrong string should cost nothing")
	_finished = true


func _check_two_pairs_can_give_one_hint() -> void:
	await _find_all_clues()
	await _open(_board())
	await _drag(_card_center(&"D-06"), _card_center(&"P-05"))
	await _drag(_card_center(&"D-06"), _card_center(&"P-08"))
	_assert(_links() == 2 and _found().size() == 1, "Both strings are right and lead to the same hint, there are %d" % _found().size())
	_finished = true


func _check_a_right_string_looks_different() -> void:
	await _find_all_clues()
	await _open(_board())
	_cs.call("toggle_board_link", &"P-04", &"D-06")
	_cs.call("toggle_board_link", &"P-06", &"P-07")
	await _frames(4)
	var marks: Array = (_board().call("get_cut_buttons") as Array).map(func(b: Button) -> String: return b.text)
	_assert(marks == ["✕", "✓"], "The right string should carry a ✓, the other one an ✕, they carry %s" % str(marks))
	var right: Array = (_board().get("_string_layer") as Control).get("is_right")
	_assert(right == [false, true], "Only the right string should be bright: %s" % str(right))
	var k: Control = (_board().call("get_cut_buttons") as Array)[1]
	await _click(k.get_global_transform() * (k.size * 0.5))
	_assert(_links() == 1, "One click should cut a right string too")
	_finished = true


func _check_a_hint_stays() -> void:
	await _find_all_clues()
	_cs.call("toggle_board_link", &"P-06", &"P-07")
	_assert(_found().size() == 1, "A right string should give a hint")
	_cs.call("undo_board_link")
	_assert(_links() == 0 and _found().size() == 1, "Undo takes the string away, the hint stays in the book")
	_cs.call("redo_board_link")
	_cs.call("toggle_board_link", &"P-06", &"P-07")
	_assert(_links() == 0 and _found().size() == 1, "The hint stays after a cut, and it is there only once")
	_cs.call("reset_case")
	_assert(_found().is_empty(), "A new game starts without hints")
	_finished = true


func _check_hints_are_saved() -> void:
	var path: String = "user://test_hint_save.json"
	await _find_all_clues()
	_cs.call("toggle_board_link", &"P-06", &"P-07")
	_cs.call("toggle_board_link", &"P-06", &"P-07") # cut again, only the hint is left
	_cs.call("toggle_board_link", &"D-02", &"D-04")
	var before: Array = _found().duplicate()
	_cs.call("save_to_disk", path)
	_cs.call("reset_case")
	_cs.call("load_from_disk", path)
	_assert(before.size() == 2 and _found() == before, "Both hints should come back, there are %s" % str(_found()))
	# a game saved before there were hints: its strings count
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data.erase("found_hints")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	_cs.call("reset_case")
	_assert(bool(_cs.call("load_from_disk", path)), "An older saved game should open")
	_assert(_found() == [BoardHints.of_pair(&"D-02", &"D-04")], "An older saved game should get the hints of its right strings, it has %s" % str(_found()))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_finished = true


## Nobody can join everything with everything: only 5 strings without a hint fit on the board.
func _check_only_five_loose_strings() -> void:
	await _find_all_clues()
	await _open(_board())
	for pair: Array in [["P-01", "P-03"], ["P-01", "P-05"], ["P-02", "P-08"], ["P-03", "P-04"], ["D-01", "D-06"]]:
		await _drag(_card_center(StringName(pair[0])), _card_center(StringName(pair[1])))
	_assert(_links() == 5, "5 loose strings should fit, there are %d" % _links())
	await _drag(_card_center(&"P-04"), _card_center(&"D-06"))
	_assert(_links() == 5, "A 6th loose string should not stay, there are %d" % _links())
	_assert(" ".join(_texts(_board())).contains("Cut one"), "The board should say what to do")
	await _drag(_card_center(&"P-06"), _card_center(&"P-07"))
	_assert(_links() == 6 and _found().size() == 1, "A right string always fits")
	await _drag(_card_center(&"P-01"), _card_center(&"P-03"))
	_assert(_links() == 5, "Joining the same two again should still cut")
	await _drag(_card_center(&"P-04"), _card_center(&"D-06"))
	_assert(_links() == 6, "After a cut there is room again")
	_finished = true


func _check_case2_hints() -> void:
	_cs.call("start_case2")
	await _frames(4)
	await _open(_board())
	await _drag(_card_center(&"C2-06"), _card_center(&"C2-08"))
	_assert(_found().size() == 1, "A right string in Case 2 should give a hint")
	if _found().size() == 1:
		await _open(_book())
		_book().call("show_page", 1)
		await _frames(30)
		_assert(" ".join(_texts(_book())).contains(_text_of(_found()[0])), "The Case 2 hint should be in the book")
	_cs.call("toggle_board_link", &"C2-06", &"C2-08")
	_cs.call("start_case2")
	_assert(_found().is_empty(), "Case 2 from the start has no Case 2 hints, there are %s" % str(_found()))
	_finished = true


func _check_hints_fit_on_the_page() -> void:
	for case_number: int in [1, 2]:
		_cs.call("reset_case")
		if case_number == 2:
			_cs.call("start_case2")
		else:
			await _find_all_clues()
		for hint: Dictionary in BoardHints.for_case(case_number):
			_cs.call("toggle_board_link", hint["pairs"][0][0], hint["pairs"][0][1])
		await _frames(4)
		_assert(_found().size() == BoardHints.for_case(case_number).size(), "All hints of case %d should be found" % case_number)
		await _open(_book())
		for page: int in range(1, int(_book().call("page_count"))):
			_book().call("show_page", page)
			await _frames(30)
			var paper: Rect2 = Rect2(154.0, 116.0, 802.0, 806.0).grow(-20.0)
			var others: Array[Rect2] = []
			for n: Node in _book().find_children("*", "Control", true, false):
				var c := n as Control
				if c.is_visible_in_tree() and (c is TextureRect and c.size.x < 640.0 and c.size.x > 100.0):
					others.append(c.get_global_rect())
			var count: int = 0
			for l: Label in _book().get("_hint_labels"):
				if not l.is_visible_in_tree():
					continue
				count += 1
				var r: Rect2 = l.get_global_rect()
				_assert(paper.encloses(r), "Case %d page %d: the hint '%s' leaves the page: %s" % [case_number, page, l.text, r])
				for o: Rect2 in others:
					_assert(not o.intersects(r), "Case %d page %d: the hint '%s' lies on the photo" % [case_number, page, l.text])
				others.append(r)
			_assert(count >= 1, "Case %d page %d should show its hints" % [case_number, page])
	_finished = true


func _check_hint_and_clue_fit_on_the_paper() -> void:
	for case_number: int in [1, 2]:
		_cs.call("reset_case")
		if case_number == 2:
			_cs.call("start_case2")
		else:
			await _find_all_clues()
		await _open(_board())
		var body: Label = _board().get("_detail_body")
		var hint_box: Control = _board().get("_hint_box")
		var paper: Control = hint_box.get_parent()
		for hint: Dictionary in BoardHints.for_case(case_number):
			_board().call("_show_hint", hint["id"])
			await _frames(3)
			_assert(hint_box.position.y + hint_box.size.y <= paper.size.y - 8.0, "The hint '%s' leaves the paper" % _text_of(hint["id"]))
		for c: ClueResource in (Case2Database.build_clues() if case_number == 2 else Case1Database.build_clues()):
			_board().call("_show_detail", c.clue_id)
			await _frames(3)
			var end: float = (body.get_parent() as Control).position.y + body.position.y + body.size.y
			_assert(end <= hint_box.position.y - 4.0, "The text of %s runs into the hint: %d > %d" % [c.clue_id, end, hint_box.position.y])
	_finished = true


func _texts(from: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in from.find_children("*", "Control", true, false):
		if (n as Control).is_visible_in_tree() and (n is Label or n is BaseButton) and str(n.get("text")) != "":
			out.append(str(n.get("text")))
	return out
