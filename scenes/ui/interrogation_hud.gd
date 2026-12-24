class_name InterrogationHUD
extends Control

## Interview screen: the talk cards on the right (target picture 3).
## - Case 1: the player picks 2 clues that show a lie, or asks for one more line
## - Case 2: the player links what Marsh said, what the report said, and what is true

signal exit_requested()
signal encounter_requested(encounter_id: StringName)
signal ledger_requested()
signal case2_requested()
signal ending_requested()
signal case3_breach_requested()

const BADGE_MAX_WIDTH: float = 184.0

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

	# Talk cards on the right, so Marsh, her hands and the glass stay free
	var stack := VBoxContainer.new()
	stack.anchor_left = 0.575
	stack.anchor_right = 0.952
	stack.anchor_top = 0.285
	stack.anchor_bottom = 0.285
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
	_speaker_label.text = "MARSH:"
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
	_full_name_label.text = "Deputy Director"
	_full_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_full_name_label.add_theme_font_size_override("font_size", 14)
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
	_prompt_label.add_theme_font_size_override("font_size", 19)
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
	_marsh_switch_btn = _add_switch(_bay_switch_row, "Question Marsh", func() -> void: encounter_requested.emit(&"marsh"))
	_ambush_switch_btn = _add_switch(_bay_switch_row, "Thursday 08:05", func() -> void: encounter_requested.emit(&"ambush"))
	_add_switch(_bay_switch_row, "Leave [Esc]", func() -> void: exit_requested.emit())


## Only offer people and scenes the story has reached. Case 2 has one talk, so there is nothing to switch.
func _refresh_switch_buttons() -> void:
	if _reyes_switch_btn == null:
		return
	var is_case1: bool = CaseState.active_case == 1
	var report_sent: bool = CaseState.get_flag_bool(&"case1_report_filed")
	_reyes_switch_btn.visible = is_case1 and not report_sent and _current_suspect != &"reyes"
	_marsh_switch_btn.visible = is_case1 and not report_sent and _current_suspect != &"marsh" and CaseState.has_clue(&"T-01")
	_ambush_switch_btn.visible = is_case1 and CaseState.get_flag_bool(&"case1_leak_exposed")


func _add_switch(row: HBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 15)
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


## Unguided 2-Way Evidence Combiner (Case 1):
## Player selects two actual discovered clues instead of clicking a giveaway multiple-choice button.
func _on_evidence_prompt(prompt_key: StringName, _choices: Array[Dictionary]) -> void:
	_prompt_label.text = tr(String(prompt_key))
	_prompt_strip.visible = true
	_next_btn.visible = false
	_clear_choices()

	var clues: Array[ClueResource] = []
	for c: ClueResource in Case1Database.build_clues():
		if CaseState.has_clue(c.clue_id):
			clues.append(c)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.055, 0.094, 0.137, 0.94), Color(0.290, 0.412, 0.510), 2, 4, 16.0, 12.0))
	_choices_box.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var slot_a := _build_clue_picker(clues, "Clue 1:")
	var slot_b := _build_clue_picker(clues, "Clue 2:")
	if clues.size() > 1:
		(slot_b["opt"] as OptionButton).selected = 1
	vbox.add_child(slot_a["row"] as HBoxContainer)
	vbox.add_child(slot_b["row"] as HBoxContainer)

	var preview := Label.new()
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview.custom_minimum_size = Vector2(0.0, 44.0)
	preview.add_theme_font_size_override("font_size", 19)
	preview.add_theme_color_override("font_color", Color(0.690, 0.773, 0.831))
	vbox.add_child(preview)

	var opt_a := slot_a["opt"] as OptionButton
	var opt_b := slot_b["opt"] as OptionButton
	var update_preview := func() -> void:
		var cid_a: StringName = StringName(str(opt_a.get_item_metadata(opt_a.selected)))
		var cid_b: StringName = StringName(str(opt_b.get_item_metadata(opt_b.selected)))
		var ca: ClueResource = Case1Database.get_clue_by_id(cid_a)
		var cb: ClueResource = Case1Database.get_clue_by_id(cid_b)
		var sa: String = _one_line(ca)
		var sb: String = _one_line(cb)
		if cid_a == cid_b:
			preview.text = "Pick two different clues.\n" + sa
		else:
			preview.text = sa + "\n" + sb
	opt_a.item_selected.connect(func(_i: int) -> void:
		_play_sfx(&"play_paper_rustle")
		update_preview.call()
	)
	opt_b.item_selected.connect(func(_i: int) -> void:
		_play_sfx(&"play_paper_rustle")
		update_preview.call()
	)
	update_preview.call()

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	_choices_box.add_child(action_row)

	if _runner.has_press_statement():
		var press_btn := _slant_button("Ask more", 48.0, 20)
		press_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		press_btn.pressed.connect(func() -> void: _runner.press_statement())
		action_row.add_child(press_btn)

	var present_btn := _slant_button("Show these clues", 48.0, 20)
	present_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	present_btn.pressed.connect(func() -> void:
		var ca_id: StringName = StringName(str(opt_a.get_item_metadata(opt_a.selected)))
		var cb_id: StringName = StringName(str(opt_b.get_item_metadata(opt_b.selected)))
		if ca_id == cb_id:
			_play_sfx(&"play_batch_reject")
			preview.text = "Pick two different clues."
			return
		var hit: bool = _runner.submit_clue_pair(ca_id, cb_id)
		if not hit:
			_play_sfx(&"play_glass_crack")
	)
	action_row.add_child(present_btn)
	present_btn.grab_focus()


## Case 2 Signature 3-Way Trap Linker:
## Player must link Marsh's Live Slip-Up + their Public Bait + their Locked Private Truth simultaneously.
func _on_trap_prompt(
	prompt_key: StringName,
	slips: Array[Dictionary],
	baits: Array[Dictionary],
	truths: Array[Dictionary]
) -> void:
	_prompt_label.text = tr(String(prompt_key))
	_prompt_strip.visible = true
	_next_btn.visible = false
	_clear_choices()

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.055, 0.094, 0.137, 0.95), Color(0.769, 0.047, 0.078), 2, 4, 16.0, 12.0))
	_choices_box.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var opt_slip: OptionButton = _add_trap_row(vbox, "She said", slips)
	var opt_bait: OptionButton = _add_trap_row(vbox, "Your report", baits)
	var opt_truth: OptionButton = _add_trap_row(vbox, "The truth", truths)

	var feedback := Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.add_theme_font_size_override("font_size", 18)
	feedback.add_theme_color_override("font_color", Color(0.690, 0.773, 0.831))
	feedback.text = "She used something she read in your secret report. Which line?"
	vbox.add_child(feedback)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	_choices_box.add_child(action_row)

	if _runner.has_press_statement():
		var press_btn := _slant_button("Ask more", 48.0, 20)
		press_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		press_btn.pressed.connect(func() -> void: _runner.press_statement())
		action_row.add_child(press_btn)

	var spring_btn := _slant_button("Catch her", 48.0, 20)
	spring_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spring_btn.pressed.connect(func() -> void:
		var s_id: StringName = StringName(str(opt_slip.get_item_metadata(opt_slip.selected)))
		var b_id: StringName = StringName(str(opt_bait.get_item_metadata(opt_bait.selected)))
		var t_id: StringName = StringName(str(opt_truth.get_item_metadata(opt_truth.selected)))
		var res: Dictionary = _runner.submit_three_way_trap(s_id, b_id, t_id)
		if not bool(res.get("matched", false)):
			_play_sfx(&"play_glass_crack")
			var wrong_n: int = int(res.get("wrong_count", 1))
			CaseState.post_toast("%d of 3 are wrong." % wrong_n, true)
	)
	action_row.add_child(spring_btn)
	spring_btn.grab_focus()


func _add_trap_row(parent: VBoxContainer, label_txt: String, items: Array[Dictionary]) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(142.0, 0.0)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(0.863, 0.890, 0.918))
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.clip_text = true
	opt.add_theme_font_size_override("font_size", 18)
	for i: int in range(items.size()):
		opt.add_item(str(items[i].get("label", "")), i)
		opt.set_item_metadata(i, items[i].get("id", &""))
	row.add_child(opt)
	return opt


func _build_clue_picker(clues: Array[ClueResource], caption: String) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = caption
	lbl.custom_minimum_size = Vector2(76.0, 0.0)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(0.863, 0.890, 0.918))
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.clip_text = true
	opt.add_theme_font_size_override("font_size", 18)
	for i: int in range(clues.size()):
		var c: ClueResource = clues[i]
		opt.add_item(tr(String(c.title_key)), i)
		opt.set_item_metadata(i, c.clue_id)
	row.add_child(opt)
	return {"row": row, "opt": opt}


func _one_line(clue: ClueResource) -> String:
	return "%s: %s" % [tr(String(clue.title_key)), tr(String(clue.summary_key)).replace(".\n", ". ").replace("\n", ", ")] if clue != null else ""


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
			_show_own_thought("Someone else was here. Why did Marsh close this so fast?", "Question Marsh ▶", func() -> void: encounter_requested.emit(&"marsh"))
		&"MARSH_CORNERED":
			_show_own_thought("All lies. Now I write down what really happened.", "Open your case book [Tab] ▶", func() -> void: ledger_requested.emit())
		&"CASE1_LEAK_EXPOSED":
			_show_own_thought("That was only in my secret report. Someone gave it to her.", "Go on to Case 2 ▶", func() -> void: case2_requested.emit())
		&"CASE2_TRAP_SPRUNG":
			_show_own_thought("Marsh is caught. But who was that?", "Continue ▶", func() -> void: ending_requested.emit())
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
	while font_size > 15 and _state_badge.get_minimum_size().x > BADGE_MAX_WIDTH:
		font_size -= 1
		_state_badge.add_theme_font_size_override("font_size", font_size)


func _clear_choices() -> void:
	for child: Node in _choices_box.get_children():
		child.queue_free()


func _play_sfx(method_name: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method(String(method_name)):
		am.call(String(method_name))
