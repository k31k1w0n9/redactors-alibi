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
		"_check_tabs_open_with_their_keys", "_check_every_clue_lies_in_the_book", "_check_case_2_says_what_is_public", "_check_right_click_shows_it_large", "_check_nothing_says_compare_with", "_check_every_clue_has_a_photo", "_check_no_photo_is_too_dark", "_check_people_have_faces", "_check_one_question_per_spread",
		"_check_answers_make_sentences", "_check_a_guess_stays_when_pages_turn", "_check_a_new_guess_clears_the_old_result", "_check_right_answers_turn_into_print",
		"_check_old_saves_open_in_the_book", "_check_cards_do_not_overlap", "_check_strings_never_cover_a_name",
		"_check_drag_makes_a_string", "_check_click_twice_makes_a_string", "_check_a_string_can_be_cut", "_check_a_drag_can_start_on_a_string", "_check_unknown_clues_stay_hidden",
		"_check_every_matching_pair_has_a_hint", "_check_hints_only_ask", "_check_three_right_strings_give_their_hints", "_check_the_board_counts_wrong_strings",
		"_check_no_marks_on_strings", "_check_book_and_board_count_alike", "_check_three_pairs_can_give_one_hint", "_check_tied_strings_stay", "_check_strings_are_saved", "_check_older_saves_keep_their_strings",
		"_check_only_three_loose_strings", "_check_case2_strings", "_check_hints_fit_on_the_page", "_check_paper_and_slip_fit", "_check_strings_go_around_other_pins",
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


## The spread with question 1, 2 or 3. Clues and people come first.
func _question(number: int) -> int:
	return number + 1


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _frames(2)


func _right_click(at: Vector2) -> void:
	await _mouse(at)
	for down: bool in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_RIGHT
		ev.position = at
		ev.global_position = at
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _frames(2)


func _middle(c: Control) -> Vector2:
	return c.get_global_transform() * (c.size * 0.5)


func _links() -> int:
	return (_cs.get("board_links") as Array).size()


## The four corners of a control on the screen, also when it is turned a little.
func _corners(c: Control) -> PackedVector2Array:
	var t: Transform2D = c.get_global_transform()
	return PackedVector2Array([t * Vector2.ZERO, t * Vector2(c.size.x, 0), t * c.size, t * Vector2(0, c.size.y)])


# --- the case book -----------------------------------------------------------------------------------------

## [T] and [P] are tabs in the book: they open it, change the tab, and close it again. [Tab] opens it where you left it.
func _check_tabs_open_with_their_keys() -> void:
	_cs.call("meet_everybody_from_the_desk")
	for step: Array in [[KEY_T, 0], [KEY_P, 1], [KEY_T, 0], [KEY_T, -1], [KEY_P, 1], [KEY_P, -1], [KEY_TAB, 1], [KEY_TAB, -1], [KEY_T, 0], [KEY_ESCAPE, -1], [KEY_B, -2], [KEY_P, 1]]:
		await _key(step[0])
		await _frames(30)
		var top: Variant = _ss.call("top_screen")
		var name: String = OS.get_keycode_string(step[0])
		if step[1] == -1:
			_assert(top == null, "[%s] does not close the book" % name)
		elif step[1] == -2:
			_assert(top == _board(), "[%s] does not open the board" % name)
		else:
			_assert(top == _book() and int(_book().call("open_page")) == step[1], "[%s] does not open tab %d" % [name, step[1]])
	var tabs: Array = (_book().get("_tab_buttons") as Array).map(func(b: Button) -> String: return b.text)
	_assert(tabs == ["Clues [T]", "People [P]", "1", "2", "3"], "The tabs are %s" % [tabs])
	await _click(_middle((_book().get("_tab_buttons") as Array)[0]))
	await _frames(30)
	_assert(int(_book().call("open_page")) == 0, "A click on the tab does not open the clues")
	for n: Node in _main.get_node("HUDLayer/HUDController").find_children("*", "Button", true, false):
		_assert(not (n as Button).text.contains("[T]") and not (n as Button).text.contains("[P]"), "The top bar still has '%s'" % (n as Button).text)
	_finished = true


## Every clue that you have is a photo with its name. The one under the mouse lies large on the right page, with all its words.
func _check_every_clue_lies_in_the_book() -> void:
	await _find_all_clues()
	await _key(KEY_T)
	await _frames(30)
	var cards: Dictionary = _book().call("clue_cards")
	_assert(cards.size() == Case1Database.build_clues().size(), "%d clues lie in the book" % cards.size())
	var page := Rect2(154.0, 116.0, 802.0, 806.0)
	var rects: Array[Rect2] = []
	for id: StringName in cards:
		var card: Control = cards[id]
		var r := Rect2(card.global_position, card.size)
		_assert(page.grow(-8.0).encloses(r), "%s leaves the page: %s" % [id, r])
		for other: Rect2 in rects:
			_assert(not other.grow(-2.0).intersects(r), "%s lies on another photo" % id)
		rects.append(r)
		_assert(card.call("shown_name") == _cs.call("get_clue_title", id) and card.call("name_fits"), "The name of %s is '%s', or it is too long" % [id, card.call("shown_name")])
		await _mouse(_middle(card))
		var clue: ClueResource = Case1Database.get_clue_by_id(id)
		var note: PackedStringArray = _book().call("clue_note")
		_assert(note[0] == tr(String(clue.title_key)) and note[2] == tr(String(clue.summary_key)), "The mouse is on %s, the page says %s" % [id, note])
		_assert(_book().call("clue_fits"), "The text of %s is longer than the page" % id)
	_finished = true


func _check_case_2_says_what_is_public() -> void:
	_cs.call("start_case2")
	await _frames(3)
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_ss.call("clear_all")
	await _key(KEY_T)
	await _frames(30)
	var words: PackedStringArray = _texts(_book())
	_assert(words.has("Everybody knows this") and words.has("Only you know this"), "The page does not sort the clues: %s" % [words])
	var cards: Dictionary = _book().call("clue_cards")
	for c: ClueResource in Case2Database.build_clues():
		_assert(cards.has(c.clue_id), "%s is missing" % c.clue_id)
		if cards.has(c.clue_id):
			for other: ClueResource in Case2Database.build_clues():
				if c.is_public_known and not other.is_public_known and cards.has(other.clue_id):
					_assert((cards[c.clue_id] as Control).position.y < (cards[other.clue_id] as Control).position.y, "%s is public, but it lies under %s" % [c.clue_id, other.clue_id])
			_book().call("show_clue", c.clue_id)
			await _frames(2)
			_assert(_book().call("clue_fits"), "The text of %s is longer than the page" % c.clue_id)
	_finished = true


## On the board and in the book, for clues and for people. [Esc] or another right click goes back to where you were.
func _check_right_click_shows_it_large() -> void:
	_cs.call("meet_everybody_from_the_desk")
	await _find_all_clues()
	var large: Variant = _main.get_node("HUDLayer/ClueInspectModal")
	var last: String = tr("CLUE_P01_TITLE")
	for step: Array in [[KEY_B, func() -> Vector2: return _card_center(&"P-01"), last, _board()], [KEY_T, func() -> Vector2: return _middle(_book().call("clue_cards")[&"P-01"]), last, _book()], [KEY_P, func() -> Vector2: return (_book().call("web").photo_rect(&"leah") as Rect2).get_center(), "Leah Moss", _book()]]:
		_ss.call("clear_all")
		await _key(step[0])
		await _frames(30)
		for closes: String in ["Esc", "right click"]:
			await _right_click((step[1] as Callable).call())
			_assert(_ss.call("top_screen") == large, "A right click on '%s' does nothing" % step[2])
			if _ss.call("top_screen") != large:
				break
			_assert(_texts(large).has(step[2]), "The close-up shows %s, not %s" % [_texts(large), step[2]])
			_assert(large.get_index() > (step[3] as Node).get_index(), "The close-up lies under the page")
			if closes == "Esc":
				await _key(KEY_ESCAPE)
			else:
				await _right_click(Vector2(960.0, 60.0))
			_assert(_ss.call("top_screen") == step[3], "%s does not go back to the page" % closes)
	for id: String in ["P-01", "D-01", "D-03", "T-01"]:
		large.call("show_clue", Case1Database.get_clue_by_id(StringName(id)))
		await _frames(2)
		_assert(large.call("text_fits"), "The text of %s is longer than the sheet" % id)
	_assert(_links() == 0, "A right click ties a string")
	_finished = true


## It gave away which clues belong together.
func _check_nothing_says_compare_with() -> void:
	await _find_all_clues()
	for c: ClueResource in Case1Database.build_clues():
		_main.get_node("HUDLayer/ClueInspectModal").call("show_clue", c)
		await _frames(1)
		for text: String in _texts(_main.get_node("HUDLayer/ClueInspectModal")):
			_assert(not text.contains("Compare"), "%s says '%s'" % [c.clue_id, text])
	_finished = true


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
	for id: StringName in [&"hale", &"novak", &"victor", &"leah", &"marsh", &"reyes"]:
		_cs.call("meet", id)
	await _open(_book())
	_assert(int(_book().call("open_page")) == 1, "The first time, the book opens at the people")
	var words: String = " ".join(_texts(_book()))
	for who: String in ["Victor", "Novak", "Reyes", "Sterling"]:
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
		_book().call("show_page", _question(page))
		await _frames(30)
		_assert(_visible_slots().size() == 3, "Spread %d should have 3 blanks, it has %d" % [page, _visible_slots().size()])
	_cs.call("start_case2")
	await _frames(3)
	_assert(int(_book().call("page_count")) == 4, "Case 2 has clues, people and 2 questions")
	_finished = true


func _check_answers_make_sentences() -> void:
	var expect: Dictionary = {
		"BATCH_1": ["Victor died from a hit on the steel cabinet.", "It happened at 20:56, during the call.", "The pills were put in the mug later."],
		"BATCH_2": ["The door was locked from outside with key MK-3.", "Novak was in the basement.", "Reyes came back to copy papers."],
		"BATCH_3": ["The killer is Corinne Sterling.", "The killer came in through the alley and back door.", "The killer had a plan: the work order."],
		"C2_BATCH_1": ["Voucher 409 is in locker B-14.", "Key K-14 was copied for Sterling.", "Your trap is hidden powder on the lock."],
		"C2_BATCH_2": ["Sterling reads your report by 23:15, the same night.", "She can open B-14 at 23:30, when the guards change.", "To make her go there, say you missed the locker."],
	}
	for b: LedgerBatchResource in Case1Database.build_ledger_batches() + Case2Database.build_ledger_batches():
		for i: int in range(3):
			var said: String = "%s %s." % [tr(b.clause_keys[i]), tr(String(b.expected_option_ids[i]))]
			_assert(said == expect[String(b.batch_id)][i], "%s line %d reads: %s" % [b.batch_id, i + 1, said])
	_finished = true


func _check_a_guess_stays_when_pages_turn() -> void:
	await _open(_book())
	_book().call("show_page", _question(1))
	await _frames(30)
	_visible_slots()[0].select(1)
	_book().call("show_page", _question(2))
	await _frames(30)
	_ss.call("clear_all")
	await _open(_book())
	_assert(_visible_slots().size() == 3, "The book should open where it was closed")
	_book().call("show_page", _question(1))
	await _frames(30)
	_assert(_visible_slots()[0].selected == 1, "A guess should still be there after turning pages")
	_finished = true


func _check_a_new_guess_clears_the_old_result() -> void:
	await _open(_book())
	_book().call("show_page", _question(1))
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
	_cs.call("meet", &"victor")
	await _open(_book())
	_book().call("show_page", _question(1))
	await _frames(30)
	var slot: OptionButton = _visible_slots()[0]
	var hand: Font = slot.get_theme_font("font")
	_cs.call("lock_batch", &"BATCH_1")
	await _frames(40)
	_assert(slot.disabled and slot.get_theme_font("font") != hand, "Right answers should change from handwriting to print")
	_assert(" ".join(_texts(_book())).contains(tr("UI_BATCH_VERIFIED")), "The page should say that the answers are right")
	_book().call("show_page", 1)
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
	_book().call("show_page", _question(2))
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


func _string_point(a: StringName, b: StringName) -> Vector2:
	return _board().call("get_string_point", a, b)


func _check_a_string_can_be_cut() -> void:
	await _find_all_clues()
	await _open(_board())
	_cs.call("toggle_board_link", &"P-01", &"D-05")
	await _frames(4)
	await _click(_string_point(&"P-01", &"D-05"))
	_assert(_links() == 0, "One click on a string should cut it")
	_cs.call("undo_board_link")
	await _frames(3)
	_assert(_links() == 1, "Undo should bring the string back")
	await _drag(_card_center(&"P-01"), _card_center(&"D-05"))
	_assert(_links() == 0, "Joining the same two again should cut it too")
	_finished = true


## The string between the cabinet and the club bill hangs in front of the police report.
func _check_a_drag_can_start_on_a_string() -> void:
	await _find_all_clues()
	await _open(_board())
	_cs.call("toggle_board_link", &"P-04", &"D-06")
	await _frames(4)
	var card: Control = (_board().get("_card_buttons") as Dictionary)[&"D-01"]
	var on_both: Vector2 = Vector2.ZERO
	for p: Vector2 in (_board().get("_string_layer") as Control).get("curves")[0]:
		var at: Vector2 = (_board().get("_string_layer") as Control).get_global_transform() * p
		if card.get_global_rect().grow(-60.0).has_point(at):
			on_both = at
	_assert(on_both != Vector2.ZERO, "The test needs a string in front of a photo")
	await _drag(on_both, _card_center(&"P-05"))
	_assert(_links() == 2, "A drag that starts on a string should pull a new string from the photo under it, links: %d" % _links())
	_finished = true


func _check_unknown_clues_stay_hidden() -> void:
	await _open(_board())
	var words: String = " ".join(_texts(_board()))
	_assert(not words.contains(tr("CLUE_P07_TITLE")), "A clue that isn't found yet must not show its name")
	_assert(words.contains(tr("CLUE_D01_TITLE")), "The clues from the files are there from the start")
	_finished = true


# --- three strings are checked at a time, and their hints ---------------------------------------------------

func _pair(a: Variant, b: Variant) -> String:
	return "%s+%s" % ([a, b] if str(a) < str(b) else [b, a])


## Every pair the rest of the game treats as belonging together: what the clue lists as its partners, and what breaks a lie.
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
			_assert(case_number == 2 or not text.contains("Sterling"), "A Case 1 hint must not name the killer: %s" % text)
			for answer: String in answers:
				_assert(not text.to_lower().contains(answer), "This hint gives the answer '%s': %s" % [answer, text])
	_finished = true


func _join(pairs: Array) -> void:
	for pair: Array in pairs:
		await _drag(_card_center(StringName(pair[0])), _card_center(StringName(pair[1])))


func _join_all_right_pairs(case_number: int) -> void:
	for hint: Dictionary in BoardHints.for_case(case_number):
		for pair: Array in hint["pairs"]:
			_cs.call("toggle_board_link", pair[0], pair[1])


func _slip() -> String:
	return " ".join(_texts(_board().get("_slip")))


func _tied() -> Array:
	return (_cs.get("board_links") as Array).map(func(l: Dictionary) -> bool: return l["tied"])


func _check_three_right_strings_give_their_hints() -> void:
	await _find_all_clues()
	await _open(_board())
	await _join([["P-01", "D-01"], ["P-06", "P-07"]])
	_assert(_found().is_empty(), "Two strings should say nothing yet")
	_assert(_slip().contains("1 more"), "The slip should ask for one more string, it says: %s" % _slip())
	await _join([["P-05", "P-08"]])
	_assert(_found().size() == 3 and _tied() == [true, true, true], "3 right strings should be tied and give their 3 hints, hints: %s" % str(_found()))
	_assert(_slip().contains("All 3 are right") and _slip().contains("pages 1, 2 and 3"), "The slip should say so and name the pages, it says: %s" % _slip())
	await _open(_book())
	for page: int in [1, 2, 3]:
		_book().call("show_page", _question(page))
		await _frames(30)
		_assert(" ".join(_texts(_book())).contains(_text_of(_found()[page - 1])), "Page %d should show its hint" % page)
	_finished = true


## Like the book: how many are wrong, never which one.
func _check_the_board_counts_wrong_strings() -> void:
	await _find_all_clues()
	await _open(_board())
	var mistakes: int = _cs.get("integrity")
	await _join([["P-01", "D-01"], ["P-06", "P-07"], ["P-04", "D-06"]])
	_assert(_slip().contains("1 of 3 is wrong"), "The slip should count the wrong strings, it says: %s" % _slip())
	_assert(_found().is_empty() and _tied() == [false, false, false], "While one is wrong, nothing may show which ones are right")
	_assert((_board().get("_string_layer") as Control).get("is_tied") == [false, false, false], "All 3 strings should look the same")
	_assert(not " ".join(_texts(_board())).contains(_text_of(&"C1_PILLS")), "No hint may appear yet")
	_assert(int(_cs.get("integrity")) == mistakes, "A wrong string should cost nothing")
	await _click(_string_point(&"P-04", &"D-06"))
	_assert(_slip().contains("1 more"), "After a cut the slip should wait for a new string, it says: %s" % _slip())
	await _join([["D-02", "D-04"]])
	_assert(_found().size() == 3, "With 3 right strings the hints should come, there are %d" % _found().size())
	_finished = true


func _check_no_marks_on_strings() -> void:
	await _find_all_clues()
	await _open(_board())
	await _join([["P-01", "D-01"], ["P-06", "P-07"], ["P-05", "P-08"], ["P-04", "D-06"]])
	var words: String = " ".join(_texts(_board()))
	for mark: String in ["✓", "✕", "✗", "✔"]:
		_assert(not words.contains(mark), "There should be no %s on the board" % mark)
	_finished = true


func _check_book_and_board_count_alike() -> void:
	await _find_all_clues()
	await _open(_book())
	_book().call("show_page", _question(1))
	await _frames(30)
	var status: Label = (_book().get("_status_labels") as Dictionary)[&"BATCH_1"]
	for try: Array in [[[2, 0, 0], "1 of 3 is wrong."], [[0, 1, 0], "3 of 3 are wrong."]]:
		for i: int in range(3):
			_visible_slots()[i].select(try[0][i])
		((_book().get("_verify_buttons") as Dictionary)[&"BATCH_1"] as Button).pressed.emit()
		_assert(status.text == try[1], "The book should say '%s', it says '%s'" % [try[1], status.text])
	await _open(_board())
	await _join([["P-01", "P-03"], ["P-04", "D-06"], ["P-02", "P-08"]])
	_assert(_slip().contains("3 of 3 are wrong."), "The board should use the same words, it says: %s" % _slip())
	_finished = true


func _check_three_pairs_can_give_one_hint() -> void:
	await _find_all_clues()
	await _open(_board())
	await _join([["D-06", "P-05"], ["D-06", "P-08"], ["D-06", "D-02"]])
	_assert(_tied() == [true, true, true] and _found().size() == 1, "All 3 are right and lead to one hint, there are %d" % _found().size())
	_assert(_slip().contains("page 3"), "The slip should name the page, it says: %s" % _slip())
	_finished = true


func _check_tied_strings_stay() -> void:
	await _find_all_clues()
	await _open(_board())
	await _join([["P-01", "D-01"], ["P-06", "P-07"], ["P-05", "P-08"]])
	_assert(not bool(_cs.call("can_undo_board")), "Undo should not untie checked strings")
	await _drag(_card_center(&"P-01"), _card_center(&"D-01"))
	_assert(_links() == 3 and _tied() == [true, true, true], "A tied string should stay when its photos are joined again")
	var at: Vector2 = (_board().get("_string_layer") as Control).get_global_transform() * ((_board().get("_string_layer") as Control).get("curves")[0] as PackedVector2Array)[16]
	await _click(at)
	_assert(_links() == 3, "A click should not cut a tied string")
	_cs.call("reset_case")
	_assert(_found().is_empty() and _links() == 0, "A new game starts with an empty board")
	_finished = true


func _check_strings_are_saved() -> void:
	var path: String = "user://test_hint_save.json"
	await _find_all_clues()
	for pair: Array in [["P-01", "D-01"], ["P-06", "P-07"], ["P-05", "P-08"], ["D-02", "D-04"], ["P-04", "D-06"]]:
		_cs.call("toggle_board_link", StringName(pair[0]), StringName(pair[1]))
	var before: Array = _found().duplicate()
	_cs.call("save_to_disk", path)
	_cs.call("reset_case")
	_assert(bool(_cs.call("load_from_disk", path)), "Loading should work")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_assert(before.size() == 3 and _found() == before, "The hints should come back, there are %s" % str(_found()))
	_assert(_tied() == [true, true, true, false, false], "Tied strings stay tied, loose ones stay loose: %s" % str(_tied()))
	_finished = true


## Games saved before the board counted in threes: right strings are tied, all others still hang.
func _check_older_saves_keep_their_strings() -> void:
	var path: String = "user://test_old_save.json"
	await _find_all_clues()
	for pair: Array in [["D-02", "D-04"], ["P-01", "P-03"], ["P-01", "P-05"], ["P-02", "P-08"], ["P-03", "P-04"], ["D-01", "D-06"]]:
		_cs.call("toggle_board_link", StringName(pair[0]), StringName(pair[1]))
	_cs.call("save_to_disk", path)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data.erase("found_hints")
	for link: Dictionary in data["board_links"]:
		link.erase("tied")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	_cs.call("reset_case")
	_assert(bool(_cs.call("load_from_disk", path)), "An older saved game should open")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_assert(_links() == 6 and _tied().count(true) == 1, "All 6 strings should still be there, the right one tied: %s" % str(_tied()))
	_assert(_found() == [BoardHints.of_pair(&"D-02", &"D-04")], "The right string should bring its hint, there are %s" % str(_found()))
	await _open(_board())
	_assert(_slip().contains("5 of 5 are wrong"), "The slip should count them all, it says: %s" % _slip())
	_finished = true


func _check_only_three_loose_strings() -> void:
	await _find_all_clues()
	await _open(_board())
	await _join([["P-01", "P-03"], ["P-06", "P-07"], ["P-02", "P-08"], ["D-02", "D-04"]])
	_assert(_links() == 3, "A 4th loose string should not stay, there are %d" % _links())
	_assert(" ".join(_texts(_board())).contains("Cut one"), "The board should say what to do")
	await _click(_string_point(&"P-01", &"P-03"))
	await _join([["D-02", "D-04"]])
	_assert(_links() == 3 and _slip().contains("1 of 3 is wrong"), "After a cut there is room again, the slip says: %s" % _slip())
	_finished = true


## Case 2 has 8 right pairs: 3, 3 and then only 2 are left. All hints must be possible to find.
func _check_case2_strings() -> void:
	_cs.call("start_case2")
	await _frames(4)
	await _open(_board())
	var pairs: Array = []
	for hint: Dictionary in BoardHints.for_case(2):
		pairs.append_array(hint["pairs"])
	await _join(pairs.slice(0, 6))
	_assert(_tied().count(true) == 6, "6 right strings should be tied, there are %d" % _tied().count(true))
	_assert(_slip().contains("All 3 are right"), "The slip should say so: %s" % _slip())
	await _join([["C2-01", "C2-03"], pairs[6]])
	_assert(_slip().contains("1 of 2 is wrong"), "With 2 pairs left the board should check 2 strings, it says: %s" % _slip())
	await _click(_string_point(&"C2-01", &"C2-03"))
	await _join([pairs[7]])
	_assert(_tied().count(true) == 8 and _found().size() == BoardHints.for_case(2).size(), "All Case 2 hints should be found, there are %d" % _found().size())
	_assert(_slip().contains("Every link is found"), "The slip should say that nothing is left: %s" % _slip())
	_cs.call("start_case2")
	_assert(_found().is_empty() and _links() == 0, "Case 2 from the start has an empty Case 2 board")
	_finished = true


func _check_paper_and_slip_fit() -> void:
	for case_number: int in [1, 2]:
		_cs.call("reset_case")
		if case_number == 2:
			_cs.call("start_case2")
		else:
			await _find_all_clues()
		await _open(_board())
		var body: Label = _board().get("_detail_body")
		var paper: Control = body.get_parent().get_parent()
		for c: ClueResource in (Case2Database.build_clues() if case_number == 2 else Case1Database.build_clues()):
			_board().call("_show_detail", c.clue_id)
			await _frames(3)
			var end: float = (body.get_parent() as Control).position.y + body.position.y + body.size.y
			_assert(end <= paper.size.y - 8.0, "The text of %s leaves the paper: %d > %d" % [c.clue_id, end, paper.size.y - 8.0])
	var slip: Control = _board().get("_slip")
	for text: Array in [["Join 3 pairs that fit.", "Strings are checked in threes."], ["3 of 3 are wrong.", "Cut one and try again."], ["All 3 are right.", "New hints in your case book [Tab], pages 1, 2 and 3."], ["All 3 are right.", "No new hint this time."], ["Every link is found.", "New hints in your case book [Tab], pages 1 and 2."]]:
		slip.call("write", text[0], text[1], true, 3)
		await _frames(3)
		for l: Label in slip.find_children("*", "Label", true, false):
			var end: float = l.position.y + (l.get_parent() as Control).position.y * (0.0 if l.get_parent() == slip else 1.0) + l.size.y
			_assert(end <= slip.size.y - 8.0, "'%s' leaves the slip: %d > %d" % [l.text, end, slip.size.y - 8.0])
	_finished = true


## A string over the pin of a third photo would look joined to it.
func _check_strings_go_around_other_pins() -> void:
	_cs.call("reset_case")
	await _find_all_clues()
	await _open(_board())
	var layer: Control = _board().get("_string_layer")
	var pins: Dictionary = _board().get("_pins")
	for tied: bool in [false, true]:
		for a: StringName in pins:
			for b: StringName in pins:
				if String(a) >= String(b):
					continue
				layer.call("show_links", [{"from": a, "to": b, "tied": tied}] as Array[Dictionary], pins)
				var curve: PackedVector2Array = (layer.get("curves") as Array)[0]
				for other: StringName in pins:
					if other == a or other == b:
						continue
					var near: float = INF
					for i: int in range(1, curve.size()):
						near = minf(near, (pins[other] as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(pins[other], curve[i - 1], curve[i])))
					_assert(near > 30.0, "%s to %s (tied: %s) runs over the pin of %s: %d px" % [a, b, tied, other, near])
	_finished = true


func _check_hints_fit_on_the_page() -> void:
	for case_number: int in [1, 2]:
		_cs.call("reset_case")
		if case_number == 2:
			_cs.call("start_case2")
		else:
			await _find_all_clues()
		_join_all_right_pairs(case_number)
		await _frames(4)
		_assert(_found().size() == BoardHints.for_case(case_number).size(), "All hints of case %d should be found" % case_number)
		await _open(_book())
		for page: int in range(_question(1), int(_book().call("page_count"))):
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


func _texts(from: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in from.find_children("*", "Control", true, false):
		if (n as Control).is_visible_in_tree() and (n is Label or n is BaseButton) and str(n.get("text")) != "":
			out.append(str(n.get("text")))
	return out
