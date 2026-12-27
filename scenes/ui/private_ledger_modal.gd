class_name PrivateLedgerModal
extends Control

## The player's case book [Tab]. Everything that you know is in here, behind tabs:
## - Clues [T]: every clue as a photo, the chosen one large with its text. Case 2 also says what is public
## - People [P]: everybody you have met, red strings between them, and one line of what you know
## - 1, 2, 3: one question per spread, a picture on the left, and on the right three sentences with a blank in each.
## A right click on a photo shows it from close up.
## In the sentences, the player's guesses are handwritten. Three right answers turn into print. The book says how many of the three are wrong, never which one.
## Hints from right strings on the board stand under the picture of the question they help with.
## - Case 1: 3 questions, then the report can be sent (after Sterling was questioned)
## - Case 2: 2 questions, then the redaction desk opens

signal report_filed()
signal blank_opened()
signal open_redaction_requested()
signal zoom_wanted(clue_id: StringName)
signal person_zoom_wanted(id: StringName)

const BOOK := Rect2(130.0, 96.0, 1660.0, 850.0)
const PAGE_LEFT := Rect2(154.0, 116.0, 802.0, 806.0)
const PAGE_RIGHT := Rect2(964.0, 116.0, 802.0, 806.0)
const TEXT_WIDTH: float = 660.0
const CLUES: int = 0                        # the first two tabs. After them come the questions
const PEOPLE: int = 1
const CARD := Vector2(166.0, 180.0)
const CARD_STEP := Vector2(182.0, 191.0)
## Where the photos of people lie on the two pages: one person can be missing without leaving a gap in the text.
const PEOPLE_AT: Dictionary = {
	&"novak": Vector2(286.0, 292.0), &"victor": Vector2(650.0, 286.0), &"marsh": Vector2(1100.0, 292.0),
	&"leah": Vector2(286.0, 748.0), &"hale": Vector2(650.0, 754.0), &"reyes": Vector2(1100.0, 748.0), &"varga": Vector2(862.0, 762.0),
}
const SCENE_PICTURES: Dictionary[StringName, StringName] = {
	&"BATCH_1": &"scene_desk", &"BATCH_2": &"scene_door", &"BATCH_3": &"scene_glass",
	&"C2_BATCH_1": &"scene_locker", &"C2_BATCH_2": &"scene_glass",
}

var _stage: Control
var _tabs: HBoxContainer
var _tab_buttons: Array[Button] = []
var _pages: Array[Dictionary] = [] # {"left": Control, "right": Control} for each spread
var _page: int = 0
var _leaf: TextureRect
var _leaf_tween: Tween
var _back_btn: Button
var _next_btn: Button
var _clue_cards: Dictionary[StringName, ClueCard] = {}
var _clue_holder: Control
var _clue_photo: Control
var _clue_words: Array[Label] = []          # title, place, text
var _clue_shown: StringName = &""
var _web: PeopleWeb
var _person_words: Array[Label] = []        # name, job, text
var _person_photo: TextureRect
var _person_shown: StringName = &""
var _batches: Array[LedgerBatchResource] = []
var _option_buttons: Dictionary[StringName, Array] = {}
var _status_labels: Dictionary[StringName, Label] = {}
var _stamps: Dictionary[StringName, Panel] = {}
var _verify_buttons: Dictionary[StringName, Button] = {}
var _hint_boxes: Dictionary[StringName, VBoxContainer] = {}
var _hint_labels: Array[Label] = []
var _action_btn: Button
var _filing_status_label: Label
var _close_btn: Button
var _pen: Font = PaperLook.pen_font()
var _print: Font = PaperLook.print_font()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	CaseState.batch_locked.connect(_on_batch_locked)
	CaseState.case_changed.connect(func(_num: int) -> void: _rebuild_for_active_case())
	CaseState.board_links_changed.connect(_refresh_hints)
	CaseState.clue_discovered.connect(func(_id: StringName) -> void: _refresh_clues())
	visibility_changed.connect(_refresh_all)
	resized.connect(func() -> void: PaperLook.fit_stage(_stage, size))
	PaperLook.fit_stage(_stage, size)
	_rebuild_for_active_case()


func focus_primary() -> void:
	if _next_btn != null and not _next_btn.disabled:
		_next_btn.grab_focus()
	elif _close_btn != null:
		_close_btn.grab_focus()


## Is there a blank on the open page that still can be filled?
func has_open_blank() -> bool:
	for side: String in ["left", "right"]:
		for slot: Node in (_pages[_page][side] as Control).find_children("*", "OptionButton", true, false):
			if not (slot as OptionButton).disabled:
				return true
	return false


func page_count() -> int:
	return _pages.size()


func open_page() -> int:
	return _page


## The spread with question 1, 2 or 3.
static func question_page(number: int) -> int:
	return PEOPLE + number


## The first question without all three right answers. With none left, the last one.
func first_open_question() -> int:
	for i: int in range(_batches.size()):
		if not CaseState.is_batch_locked(_batches[i].batch_id):
			return question_page(i + 1)
	return question_page(_batches.size())


func show_page(page: int, turn_the_leaf: bool = false) -> void:
	page = clampi(page, 0, _pages.size() - 1)
	var forward: bool = page > _page
	var turns: bool = turn_the_leaf and page != _page and is_visible_in_tree()
	_page = page
	for i: int in range(_pages.size()):
		for side: String in ["left", "right"]:
			(_pages[i][side] as Control).visible = i == page
			(_pages[i][side] as Control).modulate.a = 1.0
	for i: int in range(_tab_buttons.size()):
		_style_tab(_tab_buttons[i], i == page)
	_back_btn.disabled = page == 0
	_next_btn.disabled = page == _pages.size() - 1
	if _leaf_tween != null and _leaf_tween.is_valid():
		_leaf_tween.kill()
	_leaf.visible = false
	if turns:
		_play_sfx(&"play_paper_rustle")
		_turn_leaf(forward)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	if event.is_action("ui_page_down") or event.is_action("ui_page_up"):
		show_page(_page + (1 if event.is_action("ui_page_down") else -1), true)
		get_viewport().set_input_as_handled()


# --- building ----------------------------------------------------------------------------------------------

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0157, 0.0275, 0.0431)
	add_child(dim)

	_stage = Control.new()
	add_child(_stage)

	_tabs = HBoxContainer.new()
	_tabs.position = Vector2(PAGE_LEFT.position.x + 24.0, 44.0)
	_tabs.add_theme_constant_override("separation", 8)
	_stage.add_child(_tabs)

	var book := _BookArt.new()
	book.size = PaperLook.STAGE
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(book)

	_leaf = TextureRect.new()
	_leaf.texture = PaperLook.surface("paper")
	_leaf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leaf.visible = false
	_leaf.modulate = Color(0.90, 0.92, 0.95)
	_stage.add_child(_leaf)

	_back_btn = _arrow_button("◀", BOOK.position.x - 82.0, func() -> void: show_page(_page - 1, true))
	_next_btn = _arrow_button("▶", BOOK.end.x + 18.0, func() -> void: show_page(_page + 1, true))

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.position = Vector2(BOOK.end.x - 136.0, 34.0)
	_close_btn.pressed.connect(func() -> void:
		_play_sfx(&"play_ui_click")
		ScreenStack.pop_screen()
	)
	_stage.add_child(_close_btn)

	var footer := HBoxContainer.new()
	footer.position = Vector2(BOOK.position.x + 24.0, 968.0)
	footer.size = Vector2(BOOK.size.x - 48.0, 60.0)
	footer.add_theme_constant_override("separation", 18)
	_stage.add_child(footer)

	_filing_status_label = Label.new()
	_filing_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filing_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_filing_status_label.add_theme_font_size_override("font_size", 24)
	footer.add_child(_filing_status_label)

	_action_btn = Button.new()
	_action_btn.add_theme_font_size_override("font_size", 24)
	_action_btn.disabled = true
	_action_btn.pressed.connect(_on_primary_action_pressed)
	footer.add_child(_action_btn)


func _arrow_button(text: String, x: float, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = Vector2(x, 470.0)
	b.size = Vector2(64.0, 110.0)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(action)
	_stage.add_child(b)
	return b


func _rebuild_for_active_case() -> void:
	for spread: Dictionary in _pages:
		(spread["left"] as Control).queue_free()
		(spread["right"] as Control).queue_free()
	for tab: Button in _tab_buttons:
		tab.queue_free()
	_pages.clear()
	_tab_buttons.clear()
	_clue_cards.clear()
	_clue_words.clear()
	_person_words.clear()
	_option_buttons.clear()
	_status_labels.clear()
	_stamps.clear()
	_verify_buttons.clear()
	_hint_boxes.clear()
	_hint_labels.clear()

	var is_case2: bool = CaseState.active_case == 2
	_batches = Case2Database.build_ledger_batches() if is_case2 else Case1Database.build_ledger_batches()
	_build_clues(_new_spread("Clues [T]"))
	_build_people(_new_spread("People [P]"))
	for i: int in range(_batches.size()):
		_build_question(_new_spread(str(i + 1)), _batches[i])
	_stage.move_child(_leaf, -1)
	show_page(PEOPLE)
	_refresh_all()


func _new_spread(tab_text: String) -> Dictionary:
	var spread: Dictionary = {}
	for side: String in ["left", "right"]:
		var page := Control.new()
		var rect: Rect2 = PAGE_LEFT if side == "left" else PAGE_RIGHT
		page.position = rect.position
		page.size = rect.size
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(page)
		spread[side] = page
	_pages.append(spread)

	var index: int = _pages.size() - 1
	var tab := Button.new()
	tab.text = tab_text
	tab.custom_minimum_size = Vector2(74.0, 62.0)
	tab.add_theme_font_size_override("font_size", 24)
	tab.pressed.connect(func() -> void: show_page(index, true))
	_tabs.add_child(tab)
	_tab_buttons.append(tab)
	return spread


func _style_tab(tab: Button, is_open: bool) -> void:
	var sb := PaperLook.sheet_box(PaperLook.PAPER if is_open else Color(0.47, 0.56, 0.65), 0)
	sb.set_content_margin_all(12.0)
	sb.content_margin_bottom = 22.0
	for state: String in ["normal", "hover", "pressed"]:
		tab.add_theme_stylebox_override(state, sb)
	var focus := PaperLook.sheet_box(Color.TRANSPARENT, 0, PaperLook.RED, 2)
	tab.add_theme_stylebox_override("focus", focus)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		tab.add_theme_color_override(state, PaperLook.INK)


## All photos on the left page, the chosen one large on the right page.
func _build_clues(spread: Dictionary) -> void:
	_clue_holder = Control.new()
	_clue_holder.size = PAGE_LEFT.size
	_clue_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(spread["left"] as Control).add_child(_clue_holder)
	var right: Control = spread["right"]
	_clue_photo = Control.new()
	_clue_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_clue_photo)
	_clue_words = _words_on(right, Vector2(86.0, 448.0), 650.0, [38, 22, 28])


## Name, a small grey line and the text, under each other.
func _words_on(page: Control, at: Vector2, width: float, sizes: Array) -> Array[Label]:
	var box := VBoxContainer.new()
	box.position = at
	box.custom_minimum_size.x = width
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	page.add_child(box)
	var out: Array[Label] = [PaperLook.label("", sizes[0], PaperLook.INK, _print), PaperLook.label("", sizes[1], PaperLook.FAINT), PaperLook.label("", sizes[2], PaperLook.INK)]
	for l: Label in out:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
	return out


func _refresh_clues() -> void:
	if _clue_holder == null or not is_instance_valid(_clue_holder):
		return
	for old: Node in _clue_holder.get_children():
		_clue_holder.remove_child(old)
		old.queue_free()
	_clue_cards.clear()
	var is_case2: bool = CaseState.active_case == 2
	var known: Array[ClueResource] = []
	for clue: ClueResource in (Case2Database.build_clues() if is_case2 else Case1Database.build_clues()):
		if CaseState.has_clue(clue.clue_id):
			known.append(clue)
	if is_case2: # a lie must not break what everybody knows
		var y: float = _lay_out(known.filter(func(c: ClueResource) -> bool: return c.is_public_known), "Everybody knows this", 26.0)
		_lay_out(known.filter(func(c: ClueResource) -> bool: return not c.is_public_known), "Only you know this", y + 14.0)
	else:
		_lay_out(known, "", 24.0)
	if not _clue_cards.has(_clue_shown):
		_clue_shown = known[0].clue_id if not known.is_empty() else &""
	show_clue(_clue_shown)


func _lay_out(clues: Array, heading: String, y: float) -> float:
	if heading != "" and not clues.is_empty():
		var l := PaperLook.label(heading, 26, PaperLook.INK, _print)
		l.position = Vector2(40.0, y)
		_clue_holder.add_child(l)
		y += 46.0
	for i: int in range(clues.size()):
		var card := ClueCard.make(clues[i], CARD)
		card.position = Vector2(38.0, y) + CARD_STEP * Vector2(i % 4, i / 4)
		card.rotation_degrees = [-0.8, 0.6, -0.4, 0.9, -0.7][(i * 3) % 5]
		card.pressed.connect(func() -> void:
			_play_sfx(&"play_ui_click")
			show_clue(card.clue_id)
		)
		card.pointed.connect(show_clue)
		card.zoom_wanted.connect(zoom_wanted.emit)
		_clue_holder.add_child(card)
		_clue_cards[card.clue_id] = card
	return y + ceili(clues.size() / 4.0) * CARD_STEP.y


## Lays a clue on the right page.
func show_clue(id: StringName) -> void:
	var clue: ClueResource = Case2Database.get_clue_by_id(id) if CaseState.active_case == 2 else Case1Database.get_clue_by_id(id)
	var was: StringName = _clue_shown
	_clue_shown = id
	for other: StringName in _clue_cards:
		_clue_cards[other].is_picked = other == id
	for l: Label in _clue_words:
		l.text = ""
	if clue == null or was != id or _clue_photo.get_child_count() == 0:
		for old: Node in _clue_photo.get_children():
			_clue_photo.remove_child(old)
			old.queue_free()
	if clue == null:
		_clue_words[0].text = "No clues yet"
		return
	if _clue_photo.get_child_count() == 0:
		var pic: Control = PaperLook.taped_photo(PaperLook.photo(id), Vector2(490.0, 367.5), 1.1, 14.0)
		pic.position = Vector2(138.0, 34.0)
		_clue_photo.add_child(pic)
	_clue_words[0].text = tr(String(clue.title_key))
	_clue_words[1].text = clue.get_place_text() if CaseState.active_case == 1 else ("Public: everybody knows this" if clue.is_public_known else "Secret: only you know this")
	_clue_words[2].text = CaseState.get_clue_text(clue)
	_clue_words[2].add_theme_font_size_override("font_size", [28, 28, 28, 28, 28, 26, 23][mini(_clue_words[2].text.count("\n"), 6)]) # the door log is a long list of times


## Everybody you have met, across both pages. The paper at the right edge tells about the photo under the mouse.
func _build_people(spread: Dictionary) -> void:
	var left: Control = spread["left"]
	var right: Control = spread["right"]
	_web = PeopleWeb.new()
	_web.position = -PAGE_LEFT.position # it uses the places of the whole stage
	_web.places = PEOPLE_AT
	_web.card_size = Vector2(196.0, 290.0)
	_web.fact_height = 56.0
	_web.name_size = 22
	_web.tag_size = 21
	_web.pointed.connect(show_person)
	_web.zoom_wanted.connect(person_zoom_wanted.emit)
	left.add_child(_web)
	_person_photo = TextureRect.new()
	_person_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_person_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_person_photo.position = Vector2(300.0, 40.0)
	_person_photo.size = Vector2(196.0, 250.0)
	_person_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(_person_photo)
	_person_words = _words_on(right, Vector2(300.0, 302.0), 470.0, [32, 22, 26])
	if CaseState.active_case == 2: # somebody without a face and without a string
		for person: Dictionary in StoryBeats.people(2):
			if not People.has(person["id"]):
				var face: Control = PaperLook.taped_photo(PaperLook.photo(person["face"]), Vector2(104.0, 132.0), -1.2, 8.0)
				face.position = Vector2(300.0, 620.0)
				right.add_child(face)
				var words: Array[Label] = _words_on(right, Vector2(438.0, 616.0), 336.0, [26, 21, 23])
				words[0].text = person["name"]
				words[1].text = person["job"]
				words[2].text = person["known"]
				words[2].add_theme_font_override("font", _pen)
				words[2].add_theme_color_override("font_color", PaperLook.PEN)


func clue_fits() -> bool:
	return _words_end(_clue_words) <= PAGE_RIGHT.size.y - 24.0


func person_fits() -> bool:
	return _words_end(_person_words) <= (596.0 if CaseState.active_case == 2 else PAGE_RIGHT.size.y - 24.0)


func _words_end(words: Array[Label]) -> float:
	var box: Control = words[0].get_parent()
	return box.position.y + box.get_combined_minimum_size().y


func _refresh_people() -> void:
	if _web == null or not is_instance_valid(_web):
		return
	_web.facts = {}
	for person: Dictionary in StoryBeats.people(CaseState.active_case):
		var is_sure: bool = person["batch"] == &"" or CaseState.is_batch_locked(person["batch"])
		_web.facts[person["id"]] = {"text": person["known"] if is_sure else person["unknown"], "is_sure": is_sure}
	_web.show_people(CaseState.people_met)
	if not _web.people().has(_person_shown):
		_person_shown = _web.people()[0] if not _web.people().is_empty() else &""
	show_person(_person_shown)


func show_person(id: StringName) -> void:
	_person_shown = id
	_person_photo.texture = PaperLook.photo(People.ALL[id]["photo"]) if id != &"" else null
	var parts: Array[String] = ["name", "job", "text"]
	for i: int in range(3):
		_person_words[i].text = People.words(id, parts[i]) if id != &"" else ""


# --- for the checks ----------------------------------------------------------------------------------------

func clue_cards() -> Dictionary[StringName, ClueCard]:
	return _clue_cards


func web() -> PeopleWeb:
	return _web


func clue_note() -> PackedStringArray:
	return PackedStringArray(_clue_words.map(func(l: Label) -> String: return l.text))


func person_note() -> PackedStringArray:
	return PackedStringArray(_person_words.map(func(l: Label) -> String: return l.text))


func _build_question(spread: Dictionary, batch: LedgerBatchResource) -> void:
	var left: Control = spread["left"]
	var right: Control = spread["right"]

	var title := PaperLook.label(tr(String(batch.title_key)), 40, PaperLook.INK, _print)
	title.position = Vector2(70.0, 60.0)
	left.add_child(title)
	var picture: Control = PaperLook.taped_photo(PaperLook.photo(SCENE_PICTURES[batch.batch_id]), Vector2(520.0, 366.0), -1.4, 16.0)
	picture.position = Vector2(122.0, 150.0)
	left.add_child(picture)
	var hints := VBoxContainer.new()
	hints.position = Vector2(74.0, 592.0)
	hints.custom_minimum_size.x = TEXT_WIDTH
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hints.add_theme_constant_override("separation", 5)
	left.add_child(hints)
	_hint_boxes[batch.batch_id] = hints

	var lines := VBoxContainer.new()
	lines.position = Vector2(76.0, 84.0)
	lines.custom_minimum_size.x = TEXT_WIDTH
	lines.add_theme_constant_override("separation", 46)
	right.add_child(lines)

	var slots: Array = []
	for i: int in range(batch.clause_keys.size()):
		var sentence := HFlowContainer.new()
		sentence.custom_minimum_size.x = TEXT_WIDTH
		sentence.add_theme_constant_override("h_separation", 14)
		sentence.add_theme_constant_override("v_separation", 10)
		lines.add_child(sentence)
		sentence.add_child(PaperLook.label(tr(batch.clause_keys[i]), 32))
		var slot := _new_slot(batch.option_sets[i])
		sentence.add_child(slot)
		slots.append(slot)
	_option_buttons[batch.batch_id] = slots

	var check := Button.new()
	check.text = "Check"
	check.add_theme_font_size_override("font_size", 26)
	check.position = Vector2(76.0, 690.0)
	check.size = Vector2(150.0, 60.0)
	check.pressed.connect(func() -> void: _on_verify_batch(batch))
	right.add_child(check)
	_verify_buttons[batch.batch_id] = check

	var stamp := Panel.new()
	stamp.position = Vector2(480.0, 660.0)
	stamp.size = Vector2(230.0, 92.0)
	stamp.pivot_offset = stamp.size * 0.5
	stamp.rotation_degrees = -7.0
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.add_theme_stylebox_override("panel", PaperLook.sheet_box(Color.TRANSPARENT, 0, PaperLook.RED, 5))
	right.add_child(stamp)
	_stamps[batch.batch_id] = stamp

	var status := PaperLook.label("", 28, PaperLook.RED, _pen)
	status.position = Vector2(250.0, 690.0)
	status.size = Vector2(480.0, 60.0)
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	right.add_child(status)
	_status_labels[batch.batch_id] = status
	for slot: OptionButton in _option_buttons[batch.batch_id]: # a new choice: the old result is no longer true
		slot.item_selected.connect(func(_index: int) -> void: status.text = "")


## A blank in a sentence: a line to write on. A click shows the possible answers.
func _new_slot(answers: PackedStringArray) -> OptionButton:
	var slot := OptionButton.new()
	for j: int in range(answers.size()):
		slot.add_item(tr(answers[j]), j)
		slot.set_item_metadata(j, StringName(answers[j]))
	slot.select(-1)
	slot.text = "Choose"
	slot.add_theme_font_size_override("font_size", 32)
	slot.add_theme_constant_override("h_separation", 14)
	slot.add_theme_constant_override("arrow_margin", 4)
	slot.add_theme_constant_override("modulate_arrow", 1)
	var popup: PopupMenu = slot.get_popup()
	popup.about_to_popup.connect(func() -> void: blank_opened.emit())
	var panel := PaperLook.sheet_box(Color(0.95, 0.962, 0.975), 12, PaperLook.FAINT, 1)
	panel.set_content_margin_all(10.0)
	popup.add_theme_stylebox_override("panel", panel)
	popup.add_theme_stylebox_override("hover", PaperLook.sheet_box(Color(0.76, 0.83, 0.90), 0))
	popup.add_theme_font_override("font", _pen)
	popup.add_theme_font_size_override("font_size", 30)
	popup.add_theme_constant_override("v_separation", 14)
	popup.add_theme_color_override("font_color", PaperLook.PEN)
	popup.add_theme_color_override("font_hover_color", PaperLook.INK)
	_style_slot(slot, false)
	return slot


## Handwriting on a line while it is a guess, print without a line when it is certain.
func _style_slot(slot: OptionButton, is_certain: bool) -> void:
	var ink: Color = PaperLook.INK if is_certain else PaperLook.PEN
	slot.add_theme_font_override("font", _print if is_certain else _pen)
	if is_certain: # printed now: nothing more to choose, so no arrow
		slot.add_theme_icon_override("arrow", ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)))
	else:
		slot.remove_theme_icon_override("arrow")
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		slot.add_theme_color_override(state, ink)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var fill := Color(0.70, 0.79, 0.88, 0.55) if state in ["hover", "pressed"] else Color.TRANSPARENT
		var sb := PaperLook.sheet_box(fill, 0, PaperLook.RED if state == "focus" else ink)
		sb.border_width_bottom = 0 if is_certain else 3
		sb.set_content_margin_all(4.0)
		sb.content_margin_left = 6.0
		slot.add_theme_stylebox_override(state, sb)


# --- answers -----------------------------------------------------------------------------------------------

func _on_verify_batch(batch: LedgerBatchResource) -> void:
	if CaseState.is_batch_locked(batch.batch_id):
		return
	var status := _status_labels[batch.batch_id] as Label
	var selected: Array[StringName] = []
	for item: Variant in _option_buttons[batch.batch_id]:
		var slot := item as OptionButton
		if slot.selected < 0:
			status.text = "Fill in all 3 blanks first."
			return
		selected.append(StringName(str(slot.get_item_metadata(slot.selected))))

	var mismatches: int = batch.evaluate_batch(selected)
	if mismatches == 0:
		_play_sfx(&"play_batch_lock")
		CaseState.lock_batch(batch.batch_id)
		_press_stamp(_stamps[batch.batch_id])
	else:
		_play_sfx(&"play_batch_reject")
		status.text = CaseState.say_wrong(mismatches, selected.size())


func _on_batch_locked(_batch_id: StringName) -> void:
	_refresh_all()


func _refresh_all() -> void:
	for i: int in range(_batches.size()):
		var id: StringName = _batches[i].batch_id
		var locked: bool = CaseState.is_batch_locked(id)
		var slots: Array = _option_buttons[id]
		for k: int in range(slots.size()):
			var slot := slots[k] as OptionButton
			if slot.disabled != locked:
				_style_slot(slot, locked)
			slot.disabled = locked
			slot.add_theme_constant_override("modulate_arrow", 1)
			if locked: # also after loading a saved game
				_select_answer(slot, _batches[i].expected_option_ids[k])
		(_verify_buttons[id] as Button).visible = not locked
		(_stamps[id] as Panel).visible = locked
		_tab_buttons[question_page(i + 1)].text = "%d ✓" % (i + 1) if locked else str(i + 1)
		var status := _status_labels[id] as Label
		if locked:
			_put_text_in_stamp(status, _stamps[id])
	_refresh_clues()
	_refresh_people()
	_refresh_hints()
	_refresh_footer()


func _refresh_hints() -> void:
	_hint_labels.clear()
	for batch: StringName in _hint_boxes:
		var box: VBoxContainer = _hint_boxes[batch]
		for old: Node in box.get_children():
			box.remove_child(old)
			old.queue_free()
		for hint: StringName in CaseState.found_hints:
			if BoardHints.get_hint(hint)["batch"] == batch:
				var l := PaperLook.label(tr(String(BoardHints.get_hint(hint)["text_key"])), 28, PaperLook.PEN, _pen)
				box.add_child(l)
				_hint_labels.append(l)
		if box.get_child_count() == 0 and not CaseState.is_batch_locked(batch):
			box.add_child(PaperLook.label("Join 3 right pairs on your board [B] to get hints.", 24, PaperLook.FAINT))


func _refresh_footer() -> void:
	if CaseState.active_case == 2:
		var c2_ready: bool = CaseState.are_case2_batches_locked()
		_action_btn.text = "Go to the desk [R] ▶"
		_action_btn.disabled = not c2_ready
		_filing_status_label.text = "Your plan is ready." if c2_ready else "Answer both questions. Then you can change your report."
		return
	var all_right: bool = CaseState.are_all_batches_locked()
	var asked_marsh: bool = CaseState.get_flag_bool(&"case1_marsh_cornered")
	var already_sent: bool = CaseState.get_flag_bool(&"case1_report_filed")
	_action_btn.text = "Send your report ▶"
	_action_btn.disabled = already_sent or not (all_right and asked_marsh)
	if already_sent:
		_filing_status_label.text = "Your report is sent."
	elif not all_right:
		_filing_status_label.text = "Answer all 3 questions. Then you can send your report."
	elif not asked_marsh:
		_filing_status_label.text = "All right. But question Sterling before you send it [I]."
	else:
		_filing_status_label.text = "All right. Send your report."


func _select_answer(slot: OptionButton, answer: StringName) -> void:
	for i: int in range(slot.item_count):
		if StringName(str(slot.get_item_metadata(i))) == answer:
			slot.select(i)
			return


func _on_primary_action_pressed() -> void:
	_play_sfx(&"play_batch_lock")
	if CaseState.active_case == 2:
		open_redaction_requested.emit()
		return
	CaseState.complete_case1_honest_filing()
	_action_btn.disabled = true
	report_filed.emit()


# --- small movements ---------------------------------------------------------------------------------------

## A blank leaf goes from one side of the book to the other.
func _turn_leaf(forward: bool) -> void:
	var from: Rect2 = PAGE_RIGHT if forward else PAGE_LEFT
	var to: Rect2 = PAGE_LEFT if forward else PAGE_RIGHT
	var covered: Control = _pages[_page]["left" if forward else "right"]
	covered.modulate.a = 0.0
	_put_leaf(from, forward, 1.0)
	_leaf.visible = true
	_leaf_tween = create_tween()
	_leaf_tween.tween_property(_leaf, "scale:x", 0.0, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	_leaf_tween.tween_callback(func() -> void: _put_leaf(to, not forward, 0.0))
	_leaf_tween.tween_property(_leaf, "scale:x", 1.0, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_leaf_tween.tween_callback(func() -> void:
		_leaf.visible = false
		covered.modulate.a = 1.0
	)


func _put_leaf(rect: Rect2, is_right_page: bool, width: float) -> void:
	_leaf.position = rect.position
	_leaf.size = rect.size
	_leaf.pivot_offset = Vector2(0.0 if is_right_page else rect.size.x, 0.0)
	_leaf.scale = Vector2(width, 1.0)


func _put_text_in_stamp(status: Label, stamp: Panel) -> void:
	status.text = tr("UI_BATCH_VERIFIED")
	if status.get_parent() == stamp:
		return
	status.reparent(stamp, false)
	status.position = Vector2.ZERO
	status.size = stamp.size
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_override("font", _print)
	status.add_theme_font_size_override("font_size", 42)


func _press_stamp(stamp: Panel) -> void:
	stamp.scale = Vector2(1.7, 1.7)
	stamp.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(stamp, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(stamp, "modulate:a", 1.0, 0.10)


func _play_sfx(method_name: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method(String(method_name)):
		am.call(String(method_name))


## The open book: dark cover, a stack of page edges, two sheets, the fold and a red ribbon.
class _BookArt extends Control:
	func _draw() -> void:
		var cover := PaperLook.sheet_box(Color(0.040, 0.066, 0.098), 26, Color(0.105, 0.160, 0.220), 3)
		cover.set_corner_radius_all(14)
		draw_style_box(cover, BOOK)
		draw_rect(BOOK.grow(-9.0), Color(0.16, 0.225, 0.295, 0.5), false, 1.5)
		var paper: Texture2D = PaperLook.surface("paper")
		for side: int in [0, 1]:
			var page: Rect2 = PAGE_LEFT if side == 0 else PAGE_RIGHT
			var out: float = -1.0 if side == 0 else 1.0
			for i: int in range(5, 0, -1): # the edges of the pages underneath
				var under := Rect2(page.position + Vector2(out * i * 2.6, i * 1.5), page.size)
				draw_rect(under, Color(0.60, 0.67, 0.74) if i % 2 == 0 else Color(0.76, 0.81, 0.86))
			if paper != null:
				draw_texture_rect(paper, page, false)
			else:
				draw_rect(page, PaperLook.PAPER)
			var fold_x: float = page.end.x if side == 0 else page.position.x
			_shade(Rect2(fold_x - (120.0 if side == 0 else 0.0), page.position.y, 120.0, page.size.y), side == 0)
		draw_rect(Rect2(PAGE_LEFT.end.x, PAGE_LEFT.position.y, PAGE_RIGHT.position.x - PAGE_LEFT.end.x, PAGE_LEFT.size.y), Color(0.20, 0.25, 0.31))
		var x: float = PAGE_LEFT.end.x - 30.0
		var y: float = BOOK.end.y
		draw_colored_polygon(PackedVector2Array([Vector2(x, y - 26.0), Vector2(x + 30.0, y - 26.0), Vector2(x + 34.0, y + 40.0), Vector2(x + 18.0, y + 24.0), Vector2(x + 3.0, y + 42.0)]), PaperLook.RED)

	## The page gets darker toward the fold.
	func _shade(r: Rect2, dark_right: bool) -> void:
		var dark := Color(0.05, 0.08, 0.13, 0.42)
		var none := Color(0.05, 0.08, 0.13, 0.0)
		var l: Color = none if dark_right else dark
		var rr: Color = dark if dark_right else none
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([l, rr, rr, l]))
