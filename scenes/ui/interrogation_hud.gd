class_name InterrogationHUD
extends Control

## Interview screen: the talk cards on the right (target picture 3).
## - Case 1: all your clues lie on the table as photos. You pick the 2 that show a lie, or ask for one more line.
##   The photo under the mouse is read on the papers above the table. A right click shows it from close up.
## - Case 2: three rows of papers: what Sterling said, what the report said, and what is true. You pick one from each.

signal exit_requested()
signal line_spoken(letters: int) # the other person says something. 0 = it is your turn now
signal encounter_requested(encounter_id: StringName)
signal ledger_requested()
signal case2_requested()
signal ending_requested()
signal case3_breach_requested()
signal zoom_wanted(clue_id: StringName)

const BADGE_MAX_WIDTH: float = 184.0
const CARD := Vector2(117.0, 146.0)         # a photo on the table. 15 of them fit in one row
const CARD_GAP: float = 7.0
const TABLE_BOTTOM: float = 66.0            # the shortcuts stand under the photos
const SLOT := Vector2(354.0, 252.0)

var _speaker_label: Label
var _state_badge: Label
var _line_label: Label
var _choices_box: VBoxContainer
var _full_name_label: Label
var _prompt_strip: SlantCard
var _prompt_label: Label
var _name_tag: SlantCard
var _narrow_font: FontVariation
var _small_font: FontVariation
var _next_btn: Button
var _runner: DialogueRunner
var _current_suspect: StringName = &"marsh"
var _current_encounter: StringName = &"marsh"
var _bay_switch_row: HBoxContainer
var _reyes_switch_btn: Button
var _marsh_switch_btn: Button
var _ambush_switch_btn: Button
var _table: Control                         # the photos lie here
var _cards: Dictionary[StringName, ClueCard] = {}
var _picked: Array[StringName] = []
var _pointed: StringName = &""              # the photo under the mouse
var _asked_at: StringName = &""             # the question that the picked photos belong to
var _slots: Array[_Slot] = []
var _present_btn: Button
var _papers: Array[Dictionary] = []         # Case 2: three rows of id -> button
var _paper_picked: Array[StringName] = [&"", &"", &""]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_runner = DialogueRunner.new()
	_runner.line_shown.connect(_on_line_shown)
	_runner.press_shown.connect(_on_press_shown)
	_runner.evidence_prompt_shown.connect(_on_evidence_prompt)
	_runner.trap_prompt_shown.connect(_on_trap_prompt)
	_runner.command_dispatched.connect(_on_command_dispatched)
	_runner.dialogue_ended.connect(_on_dialogue_ended)
	CaseState.glass_state_changed.connect(_on_glass_state_changed)
	CaseState.case_changed.connect(func(_n: int) -> void: _refresh_switch_buttons())
	CaseState.clue_discovered.connect(func(_id: StringName) -> void: _refresh_switch_buttons())
	CaseState.bait_tags_updated.connect(_refresh_switch_buttons)
	_build_ui()
	_refresh_switch_buttons()


func start_encounter(encounter_id: StringName) -> void:
	visible = true
	_current_encounter = encounter_id
	if encounter_id == &"reyes":
		_current_suspect = &"reyes"
		_runner.start(Case1Database.build_reyes_graph(), &"start")
	elif encounter_id == &"ambush":
		_current_suspect = &"marsh"
		_runner.start(Case1Database.build_ambush_graph(), &"start")
	elif encounter_id == &"case2_trap":
		_current_suspect = &"marsh"
		var primary: StringName = CaseState.get_flag_name(&"case2_primary_bait", &"bait_key")
		_runner.start(Case2Database.build_case2_trap_graph(primary, CaseState.redaction_draft), &"start")
	else:
		_current_suspect = &"marsh"
		_runner.start(Case1Database.build_marsh_graph(), &"start")
	_refresh_switch_buttons()
	focus_primary()


func focus_primary() -> void:
	if _next_btn != null and _next_btn.visible:
		_next_btn.grab_focus()
		return
	var focusable: Control = _find_first_focusable(_choices_box)
	if focusable != null:
		focusable.grab_focus()


func _find_first_focusable(node: Node) -> Control:
	if node is Control:
		var c := node as Control
		if c.visible and c.focus_mode == Control.FOCUS_ALL and not (c is BaseButton and (c as BaseButton).disabled):
			return c
	for child: Node in node.get_children():
		var found: Control = _find_first_focusable(child)
		if found != null:
			return found
	return null


func _build_ui() -> void:
	_narrow_font = FontVariation.new()
	_narrow_font.base_font = ThemeDB.fallback_font
	_narrow_font.variation_transform = Transform2D(Vector2(0.88, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
	_narrow_font.spacing_glyph = -2

	_small_font = FontVariation.new()
	_small_font.base_font = ThemeDB.fallback_font
	_small_font.variation_transform = _narrow_font.variation_transform
	_small_font.spacing_glyph = -1

	# State pill in the top bar
	_state_badge = Label.new()
	_state_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_state_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_state_badge.offset_left = -190.0
	_state_badge.offset_right = -28.0
	_state_badge.offset_top = 11.0
	_state_badge.offset_bottom = 53.0
	_state_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_state_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_state_badge.add_theme_font_override("font", _narrow_font)
	_state_badge.add_theme_font_size_override("font_size", 25)
	_state_badge.add_theme_stylebox_override("normal", _box(Color(0.063, 0.106, 0.153, 0.95), Color(0.290, 0.412, 0.510), 2, 6, 14.0, 4.0))
	add_child(_state_badge)

	# Talk cards on the right, so Sterling, her hands and the glass stay free
	var stack := VBoxContainer.new()
	stack.anchor_left = 0.575
	stack.anchor_right = 0.952
	stack.anchor_top = 0.0
	stack.anchor_bottom = 0.0
	stack.offset_top = 258.0
	stack.offset_bottom = 258.0
	stack.grow_vertical = Control.GROW_DIRECTION_END
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 0)
	add_child(stack)

	var tag_row := HBoxContainer.new()
	tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(tag_row)
	_name_tag = SlantCard.new()
	_name_tag.fill = Color(0.769, 0.047, 0.078)
	_name_tag.slant_right = 15.0
	_name_tag.shadow = Color(0, 0, 0, 0)
	_margins(_name_tag, 24, 8, 34, 9)
	tag_row.add_child(_name_tag)
	_speaker_label = Label.new()
	_speaker_label.text = "STERLING:"
	_speaker_label.add_theme_font_override("font", _bold(0.75))
	_speaker_label.add_theme_font_size_override("font_size", 31)
	_speaker_label.add_theme_color_override("font_color", Color(0.965, 0.973, 0.980))
	_name_tag.add_child(_speaker_label)

	var lift := MarginContainer.new()
	lift.add_theme_constant_override("margin_top", -30)
	lift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lift.show_behind_parent = true # drawn first, so the red name tag stays in front of the card
	stack.add_child(lift)
	var card := SlantCard.new()
	_margins(card, 36, 14, 50, 24)
	card.custom_minimum_size = Vector2(0.0, 152.0)
	lift.add_child(card)
	var card_box := VBoxContainer.new()
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.add_theme_constant_override("separation", 6)
	card.add_child(card_box)
	_full_name_label = Label.new()
	_full_name_label.text = "Deputy Director of the police"
	_full_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_full_name_label.add_theme_font_size_override("font_size", 18)
	_full_name_label.add_theme_color_override("font_color", Color(0.298, 0.373, 0.435))
	card_box.add_child(_full_name_label)
	_line_label = Label.new()
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_label.custom_minimum_size = Vector2(0.0, 78.0)
	_line_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line_label.add_theme_font_override("font", _narrow_font)
	_line_label.add_theme_font_size_override("font_size", 28)
	_line_label.add_theme_color_override("font_color", Color(0.055, 0.086, 0.118))
	_line_label.add_theme_constant_override("line_spacing", 1)
	card_box.add_child(_line_label)

	_gap(stack, 16.0)
	_prompt_strip = SlantCard.new()
	_prompt_strip.fill = Color(0.047, 0.078, 0.110, 0.90)
	_prompt_strip.line_width = 0.0
	_prompt_strip.shadow = Color(0, 0, 0, 0)
	_prompt_strip.slant_left = 8.0
	_prompt_strip.slant_right = 8.0
	_prompt_strip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_margins(_prompt_strip, 20, 4, 22, 5)
	_prompt_strip.visible = false
	stack.add_child(_prompt_strip)
	_prompt_label = Label.new()
	_prompt_label.add_theme_font_override("font", _small_font)
	_prompt_label.add_theme_font_size_override("font_size", 22)
	_prompt_label.add_theme_color_override("font_color", Color(0.722, 0.792, 0.847))
	_prompt_strip.add_child(_prompt_label)
	_gap(stack, 8.0)

	_choices_box = VBoxContainer.new()
	_choices_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices_box.add_theme_constant_override("separation", 10)
	stack.add_child(_choices_box)

	_next_btn = _slant_button("Continue ▶", 58.0)
	_next_btn.autowrap_mode = TextServer.AUTOWRAP_OFF # a wrapped button with no fixed width shrinks to one letter
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next_btn.pressed.connect(func() -> void:
		_play_sfx(&"play_ui_click")
		_runner.advance()
	)
	stack.add_child(_next_btn)

	_table = Control.new()
	_table.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_table.offset_top = -TABLE_BOTTOM - CARD.y - 26.0
	_table.offset_bottom = -TABLE_BOTTOM
	_table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_table.visible = false
	_table.draw.connect(func() -> void: _table.draw_rect(Rect2(Vector2.ZERO, _table.size), Color(0.030, 0.052, 0.078, 0.86)))
	_table.resized.connect(_lay_out_photos)
	add_child(_table)

	# Bay switcher, small and out of the way
	_bay_switch_row = HBoxContainer.new()
	_bay_switch_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_bay_switch_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bay_switch_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bay_switch_row.offset_right = -28.0
	_bay_switch_row.offset_bottom = -18.0
	_bay_switch_row.add_theme_constant_override("separation", 8)
	_bay_switch_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bay_switch_row)
	_reyes_switch_btn = _add_switch(_bay_switch_row, "Question Reyes", func() -> void: encounter_requested.emit(&"reyes"))
	_marsh_switch_btn = _add_switch(_bay_switch_row, "Question Sterling", func() -> void: encounter_requested.emit(&"marsh"))
	_ambush_switch_btn = _add_switch(_bay_switch_row, "Thursday 08:05", func() -> void: encounter_requested.emit(&"ambush"))
	_add_switch(_bay_switch_row, "Leave [Esc]", func() -> void: exit_requested.emit())


## Only offer people and scenes the story has reached. Case 2 has one talk, so there is nothing to switch.
func _refresh_switch_buttons() -> void:
	if _reyes_switch_btn == null:
		return
	var is_case1: bool = CaseState.active_case == 1
	var report_sent: bool = CaseState.get_flag_bool(&"case1_report_filed")
	_reyes_switch_btn.visible = is_case1 and not report_sent and _current_suspect != &"reyes"
	_marsh_switch_btn.visible = is_case1 and not report_sent and _current_suspect != &"marsh" and CaseState.has_clue(&"T-01") and not CaseState.needs_club()
	_ambush_switch_btn.visible = is_case1 and CaseState.get_flag_bool(&"case1_leak_exposed")


func _add_switch(row: HBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(0.690, 0.773, 0.831))
	b.add_theme_stylebox_override("normal", _box(Color(0.047, 0.078, 0.110, 0.72), Color(0.290, 0.412, 0.510, 0.7), 1, 3, 14.0, 6.0))
	b.pressed.connect(func() -> void:
		_play_sfx(&"play_ui_click")
		action.call()
	)
	row.add_child(b)
	return b


## Slanted answer button: slate when resting, near-black with a crimson edge when chosen.
func _slant_button(text: String, min_h: float = 54.0, font_sz: int = 21) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0.0, min_h)
	b.add_theme_font_override("font", _small_font)
	b.add_theme_font_size_override("font_size", font_sz)
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color(0.914, 0.937, 0.957))
	b.add_theme_stylebox_override("normal", _slant_box(Color(0.149, 0.235, 0.325, 0.97), Color(0.333, 0.471, 0.588)))
	b.add_theme_stylebox_override("hover", _slant_box(Color(0.180, 0.275, 0.373, 0.98), Color(0.769, 0.047, 0.078)))
	b.add_theme_stylebox_override("pressed", _slant_box(Color(0.420, 0.039, 0.063, 0.98), Color(0.863, 0.890, 0.918)))
	var chosen: StyleBoxFlat = _slant_box(Color(0.043, 0.067, 0.094, 0.98), Color(0.769, 0.047, 0.078))
	b.add_theme_stylebox_override("focus", chosen)
	b.focus_entered.connect(func() -> void: b.add_theme_stylebox_override("normal", chosen))
	b.focus_exited.connect(func() -> void: b.add_theme_stylebox_override("normal", _slant_box(Color(0.149, 0.235, 0.325, 0.97), Color(0.333, 0.471, 0.588))))
	return b


func _slant_box(bg: Color, edge: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = _box(bg, edge, 3, 0, 28.0, 10.0)
	sb.skew = Vector2(0.18, 0.0)
	sb.shadow_color = Color(0.031, 0.051, 0.075, 0.94)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(7.0, 8.0)
	return sb


func _box(bg: Color, edge: Color, width: int, radius: int, pad_x: float, pad_y: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _bold(amount: float) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_embolden = amount
	f.variation_transform = _narrow_font.variation_transform
	f.spacing_glyph = -2
	return f


func _margins(box: MarginContainer, left: int, top: int, right: int, bottom: int) -> void:
	box.add_theme_constant_override("margin_left", left)
	box.add_theme_constant_override("margin_top", top)
	box.add_theme_constant_override("margin_right", right)
	box.add_theme_constant_override("margin_bottom", bottom)


func _gap(parent: Control, height: float) -> void:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0.0, height)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(g)


## full_name is "NAME (Role)": the red tag shows the last name, the card shows the role.
func _set_speaker(full_name: String) -> void:
	_full_name_label.text = full_name.get_slice("(", 1).trim_suffix(")") if full_name.contains("(") else ""
	var plain: String = full_name.get_slice(" (", 0).strip_edges()
	_speaker_label.text = "%s:" % plain.get_slice(" ", plain.get_slice_count(" ") - 1)


func _on_line_shown(speaker: StringName, line_key: StringName, state_tag: StringName) -> void:
	_set_speaker(String(speaker))
	var node: Dictionary = _runner.get_current_node_dict()
	var text: String = tr(String(line_key))
	if bool(node.get("format_board_link", false)):
		var link: String = CaseState.get_breach_board_link_words()
		text = tr(String(node["line_key_no_link"])) if link == "" else text % link
	_line_label.text = text
	line_spoken.emit(text.length())
	_prompt_strip.visible = false
	_apply_state_badge(state_tag)
	_clear_choices()
	_next_btn.visible = true
	_next_btn.text = "Continue ▶"
	_next_btn.grab_focus()


func _on_press_shown(speaker: StringName, line_key: StringName) -> void:
	_play_sfx(&"play_ui_click")
	_set_speaker(String(speaker))
	_line_label.text = tr(String(line_key))
	line_spoken.emit(_line_label.text.length())


func _on_command_dispatched(cmd: StringName, args: Array) -> void:
	if cmd == &"glass_state" and args.size() >= 2:
		var st: StringName = StringName(str(args[1]).to_upper())
		if st == &"TRAP_SPRUNG":
			_play_sfx(&"play_glass_crack")
		elif st == &"EVASIVE" or st == &"DECEPTION":
			_play_sfx(&"play_glass_slide")
	elif cmd == &"trigger_case3_breach":
		_play_sfx(&"play_glass_crack")
		case3_breach_requested.emit()


## All your clues lie on the table. You pick two photos, there is no list of answers.
## After a wrong pair the same question comes back with both photos still picked. A new question starts empty.
func _on_evidence_prompt(prompt_key: StringName, _choices: Array[Dictionary]) -> void:
	_prompt_label.text = tr(String(prompt_key))
	_prompt_strip.visible = true
	line_spoken.emit(0)
	_next_btn.visible = false
	_clear_choices()
	var question := StringName("%s/%s" % [_current_encounter, _runner.get_current_node()])
	if _asked_at != question:
		_asked_at = question
		_picked.clear()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_choices_box.add_child(row)
	for i: int in range(2):
		var slot := _Slot.new()
		slot.setup("Clue %d" % (i + 1))
		slot.pressed.connect(func() -> void:
			if i < _picked.size():
				_toggle_photo(_picked[i])
		)
		row.add_child(slot)
		_slots.append(slot)

	for c: ClueResource in Case1Database.build_clues():
		if not CaseState.has_clue(c.clue_id):
			continue
		var card := ClueCard.make(c, CARD)
		card.pressed.connect(func() -> void: _toggle_photo(card.clue_id))
		card.zoom_wanted.connect(zoom_wanted.emit)
		card.pointed.connect(_point_at)
		card.left.connect(func(id: StringName) -> void:
			if _pointed == id:
				_point_at(&"")
		)
		_table.add_child(card)
		_cards[c.clue_id] = card
	_table.visible = true
	_lay_out_photos()

	var press_btn: Button = _add_actions("Show these clues", _show_the_pair)
	_refresh_photos()
	if press_btn != null:
		press_btn.grab_focus()
	elif not _cards.is_empty():
		(_cards.values()[0] as ClueCard).grab_focus()


## "Ask more" and the button that shows what you picked. Gives back "Ask more", if there is more to ask.
func _add_actions(text: String, action: Callable) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_choices_box.add_child(row)
	var press_btn: Button = null
	if _runner.has_press_statement():
		press_btn = _slant_button("Ask more", 50.0, 22)
		press_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		press_btn.pressed.connect(func() -> void: _runner.press_statement())
		row.add_child(press_btn)
	_present_btn = _slant_button(text, 50.0, 22)
	_present_btn.add_theme_stylebox_override("disabled", _slant_box(Color(0.063, 0.098, 0.137, 0.90), Color(0.200, 0.290, 0.370)))
	_present_btn.add_theme_color_override("font_disabled_color", Color(0.480, 0.565, 0.640))
	_present_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_present_btn.pressed.connect(action)
	row.add_child(_present_btn)
	return press_btn


## In one row, in the middle of the table. A picked photo lies a little higher.
func _lay_out_photos() -> void:
	var x: float = (_table.size.x - _cards.size() * CARD.x - maxf(_cards.size() - 1, 0.0) * CARD_GAP) * 0.5
	for id: StringName in _cards:
		_cards[id].position = Vector2(x, 6.0 if _picked.has(id) else 16.0)
		x += CARD.x + CARD_GAP


func _toggle_photo(id: StringName) -> void:
	_play_sfx(&"play_paper_rustle")
	if _picked.has(id):
		_picked.erase(id)
	else:
		if _picked.size() == 2: # the oldest one goes back
			_picked.pop_front()
		_picked.append(id)
	_pointed = &""
	_refresh_photos()


func _point_at(id: StringName) -> void:
	_pointed = id
	_refresh_photos()


func _refresh_photos() -> void:
	if _slots.is_empty():
		return
	for id: StringName in _cards:
		_cards[id].is_picked = _picked.has(id)
	_lay_out_photos()
	for i: int in range(2):
		if i < _picked.size():
			_slots[i].show_clue(Case1Database.get_clue_by_id(_picked[i]), true)
		elif i == _picked.size() and _pointed != &"":
			_slots[i].show_clue(Case1Database.get_clue_by_id(_pointed), false)
		else:
			_slots[i].show_clue(null, false)
	_present_btn.disabled = _picked.size() < 2
	_present_btn.focus_mode = Control.FOCUS_NONE if _present_btn.disabled else Control.FOCUS_ALL


func _show_the_pair() -> void:
	if _picked.size() == 2 and not _runner.submit_clue_pair(_picked[0], _picked[1]):
		_play_sfx(&"play_glass_crack")


# --- what is on the table (for the checks) -----------------------------------------------------------------

func tray_cards() -> Dictionary[StringName, ClueCard]:
	return _cards


func picked() -> Array[StringName]:
	return _picked


func slot_text(index: int) -> String:
	return _slots[index].words()


func slot_fits(index: int) -> bool:
	return _slots[index].fits()


func slot_rect(index: int) -> Rect2:
	return _slots[index].get_global_rect()


func trap_papers() -> Array[Dictionary]:
	return _papers


func trap_picked() -> Array[StringName]:
	return _paper_picked


# --- Case 2 ------------------------------------------------------------------------------------------------

## Three rows of papers. One paper from each row, and the three must tell the same story.
func _on_trap_prompt(
	prompt_key: StringName,
	slips: Array[Dictionary],
	baits: Array[Dictionary],
	truths: Array[Dictionary]
) -> void:
	_prompt_label.text = tr(String(prompt_key))
	_prompt_strip.visible = true
	line_spoken.emit(0)
	_next_btn.visible = false
	_clear_choices()
	var question := StringName("%s/%s" % [_current_encounter, _runner.get_current_node()])
	if _asked_at != question:
		_asked_at = question
		_paper_picked = [&"", &"", &""]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_choices_box.add_child(row)
	var captions: Array[String] = ["She said", "Your report", "The truth"]
	for i: int in range(3):
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 10)
		row.add_child(column)
		var caption := PaperLook.label(captions[i], 22, Color(0.914, 0.937, 0.957))
		caption.add_theme_color_override("font_shadow_color", Color(0.024, 0.040, 0.058, 0.9))
		column.add_child(caption)
		var papers: Dictionary = {}
		for item: Dictionary in ([slips, baits, truths] as Array)[i]:
			var paper := Button.new()
			paper.text = str(item.get("label", ""))
			paper.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			paper.alignment = HORIZONTAL_ALIGNMENT_LEFT
			paper.custom_minimum_size = Vector2(0.0, 110.0)
			paper.add_theme_font_size_override("font_size", 21)
			for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
				paper.add_theme_color_override(state, PaperLook.INK)
			var id: StringName = item.get("id", &"")
			paper.pressed.connect(func() -> void:
				_play_sfx(&"play_paper_rustle")
				_paper_picked[i] = &"" if _paper_picked[i] == id else id
				_refresh_papers()
			)
			column.add_child(paper)
			papers[id] = paper
		if not papers.has(_paper_picked[i]):
			_paper_picked[i] = &""
		_papers.append(papers)
	_gap(_choices_box, 4.0)
	var press_btn: Button = _add_actions("Catch her", _spring_the_trap)
	_refresh_papers()
	if press_btn != null:
		press_btn.grab_focus()


func _refresh_papers() -> void:
	for i: int in range(_papers.size()):
		for id: StringName in _papers[i]:
			var paper: Button = _papers[i][id]
			for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
				var edge: Color = PaperLook.RED if _paper_picked[i] == id else ClueCard.WHITE if state == "normal" else ClueCard.POINTED
				var box := PaperLook.sheet_box(Color.TRANSPARENT if state == "focus" else ClueCard.WHITE, 0 if state == "focus" else 8, edge, 4)
				box.content_margin_left = 16.0
				box.content_margin_right = 12.0
				paper.add_theme_stylebox_override(state, box)
	_present_btn.disabled = _paper_picked.has(&"")
	_present_btn.focus_mode = Control.FOCUS_NONE if _present_btn.disabled else Control.FOCUS_ALL


func _spring_the_trap() -> void:
	var res: Dictionary = _runner.submit_three_way_trap(_paper_picked[0], _paper_picked[1], _paper_picked[2])
	if not bool(res.get("matched", false)):
		_play_sfx(&"play_glass_crack")
		CaseState.post_toast(CaseState.say_wrong(int(res.get("wrong_count", 1)), 3), true)


## Your own thought after a talk, and the button to what comes next.
func _show_own_thought(text: String, button_text: String, action: Callable) -> void:
	_speaker_label.text = "YOU:"
	_full_name_label.text = ""
	_line_label.text = text
	var btn := _slant_button(button_text, 54.0, 21)
	btn.pressed.connect(action)
	_choices_box.add_child(btn)
	btn.grab_focus()
	for switch_btn: Button in [_reyes_switch_btn, _marsh_switch_btn, _ambush_switch_btn]:
		switch_btn.visible = false # one clear next step, not two buttons to the same place


func _on_dialogue_ended(end_tag: StringName) -> void:
	_clear_choices()
	_prompt_strip.visible = false
	_next_btn.visible = false
	match end_tag:
		&"REYES_CLEARED":
			if CaseState.needs_club(): # first you must find her
				_show_own_thought("Someone else was here. Why did Sterling close this so fast?", tr("CLUB_NOT_HERE").trim_suffix(".") + " ▶", func() -> void: exit_requested.emit())
			else:
				_show_own_thought("Someone else was here. Why did Sterling close this so fast?", "Question Sterling ▶", func() -> void: encounter_requested.emit(&"marsh"))
		&"MARSH_CORNERED":
			_show_own_thought("All lies. Now I write down what really happened.", "Open your case book [Tab] ▶", func() -> void: ledger_requested.emit())
		&"CASE1_LEAK_EXPOSED":
			_show_own_thought("That was only in my secret report. Someone gave it to her.", "Go on to Case 2 ▶", func() -> void: case2_requested.emit())
		&"CASE2_TRAP_SPRUNG":
			_show_own_thought("Sterling is caught. But who was that?", "Continue ▶", func() -> void: ending_requested.emit())
		_:
			exit_requested.emit()


func _on_glass_state_changed(suspect_id: StringName, state: StringName) -> void:
	if suspect_id == _current_suspect:
		_apply_state_badge(state)


func _apply_state_badge(state_tag: StringName) -> void:
	match state_tag:
		&"EVASIVE":
			_state_badge.text = tr("UI_STATE_EVASIVE")
			_state_badge.add_theme_color_override("font_color", Color(0.8627, 0.8902, 0.9176))
		&"DECEPTION":
			_state_badge.text = tr("UI_STATE_DECEPTION")
			_state_badge.add_theme_color_override("font_color", Color(0.851, 0.0784, 0.1098))
		&"TRAP_SPRUNG":
			_state_badge.text = tr("UI_STATE_TRAP_SPRUNG")
			_state_badge.add_theme_color_override("font_color", Color(0.95, 0.22, 0.22))
		_:
			_state_badge.text = tr("UI_STATE_COMPOSED")
			_state_badge.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	_fit_badge()


func _fit_badge() -> void:
	var font_size: int = 25
	_state_badge.add_theme_font_size_override("font_size", font_size)
	while font_size > 18 and _state_badge.get_minimum_size().x > BADGE_MAX_WIDTH:
		font_size -= 1
		_state_badge.add_theme_font_size_override("font_size", font_size)


func _clear_choices() -> void:
	for child: Node in _choices_box.get_children():
		child.queue_free()
	for card: ClueCard in _cards.values():
		card.queue_free()
	_cards.clear()
	_slots.clear()
	_papers.clear()
	_pointed = &""
	_present_btn = null
	_table.visible = false


func _play_sfx(method_name: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method(String(method_name)):
		am.call(String(method_name))


## A sheet of paper above the table: one clue with its photo and its words. A click takes the clue back.
class _Slot extends Button:
	var _pic: TextureRect
	var _title: Label
	var _text: Label
	var _empty: Label

	func setup(empty_text: String) -> void:
		custom_minimum_size = SLOT
		focus_mode = Control.FOCUS_NONE
		_pic = TextureRect.new()
		_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_pic.position = Vector2(12.0, 12.0)
		_pic.size = Vector2(108.0, 81.0)
		_pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_pic)
		_title = PaperLook.label("", 24, PaperLook.INK, PaperLook.print_font())
		_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_put(_title, Rect2(132.0, 12.0, SLOT.x - 142.0, 81.0))
		_text = PaperLook.label("", 20, PaperLook.INK, ClueCard.narrow_font())
		_text.add_theme_constant_override("line_spacing", -2)
		_put(_text, Rect2(14.0, 98.0, SLOT.x - 26.0, SLOT.y - 104.0))
		_empty = PaperLook.label(empty_text, 24, Color(0.560, 0.650, 0.730))
		_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_put(_empty, Rect2(Vector2.ZERO, SLOT))

	func _put(l: Label, at: Rect2) -> void:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = at.position
		l.custom_minimum_size = at.size
		l.size = at.size
		add_child(l)

	## Picked clues lie on white paper. The one you only look at is a little grey.
	func show_clue(clue: ClueResource, is_picked: bool) -> void:
		_empty.visible = clue == null
		for c: CanvasItem in [_pic, _title, _text]:
			c.visible = clue != null
			c.modulate.a = 1.0 if is_picked else 0.86
		if clue != null:
			_pic.texture = PaperLook.photo(clue.clue_id)
			_title.text = tr(String(clue.title_key))
			_text.text = CaseState.get_clue_text(clue)
			_text.add_theme_font_size_override("font_size", 20)
			_text.add_theme_constant_override("line_spacing", -2)
			if not _is_inside(_text): # a list of times
				_text.add_theme_font_size_override("font_size", 18)
			if not _is_inside(_text): # the door log is the longest one
				_text.add_theme_constant_override("line_spacing", -5)
		var box: StyleBoxFlat = PaperLook.sheet_box(ClueCard.WHITE, 8, PaperLook.RED, 4)
		if clue == null:
			box = PaperLook.sheet_box(Color(0.047, 0.078, 0.110, 0.80), 0, Color(0.290, 0.412, 0.510), 2)
		elif not is_picked:
			box = PaperLook.sheet_box(Color(0.70, 0.76, 0.82), 0, ClueCard.POINTED, 4)
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(state, box)

	func words() -> String:
		return "" if _empty.visible else "%s: %s" % [_title.text, _text.text]

	func fits() -> bool:
		return _empty.visible or (_is_inside(_text) and _is_inside(_title))

	func _is_inside(l: Label) -> bool:
		return l.size.x <= SLOT.x and l.get_line_count() * (l.get_line_height() + l.get_theme_constant("line_spacing")) <= l.custom_minimum_size.y + 2.0
