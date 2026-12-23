class_name InterrogationHUD
extends Control

signal exit_requested()
signal encounter_requested(encounter_id: StringName)

var _speaker_label: Label
var _state_badge: Label
const BADGE_MAX_WIDTH: float = 184.0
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


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_runner = DialogueRunner.new()
	_runner.line_shown.connect(_on_line_shown)
	_runner.evidence_prompt_shown.connect(_on_evidence_prompt)
	_runner.dialogue_ended.connect(_on_dialogue_ended)
	CaseState.glass_state_changed.connect(_on_glass_state_changed)
	_build_ui()


func start_encounter(encounter_id: StringName) -> void:
	visible = true
	if encounter_id == &"reyes":
		_current_suspect = &"reyes"
		_runner.start(Case1Database.build_reyes_graph(), &"start")
	elif encounter_id == &"ambush":
		_current_suspect = &"marsh"
		_runner.start(Case1Database.build_ambush_graph(), &"start")
	else:
		_current_suspect = &"marsh"
		_runner.start(Case1Database.build_marsh_graph(), &"start")
	focus_primary()


func focus_primary() -> void:
	if _next_btn != null and _next_btn.visible:
		_next_btn.grab_focus()
		return
	for child: Node in _choices_box.get_children():
		if child is Button and not (child as Button).disabled:
			(child as Button).grab_focus()
			return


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
	stack.anchor_left = 0.585
	stack.anchor_right = 0.948
	stack.anchor_top = 0.337
	stack.anchor_bottom = 0.337
	stack.grow_vertical = Control.GROW_DIRECTION_END
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 0)
	add_child(stack)

	var tag_row := HBoxContainer.new()
	tag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_row.z_index = 1 # the red name tag lies on top of the card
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

	var lift := MarginContainer.new() # pulls the card up under the name tag
	lift.add_theme_constant_override("margin_top", -30)
	lift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(lift)
	var card := SlantCard.new()
	_margins(card, 38, 14, 56, 30)
	card.custom_minimum_size = Vector2(0.0, 164.0)
	lift.add_child(card)
	var card_box := VBoxContainer.new()
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.add_theme_constant_override("separation", 6)
	card.add_child(card_box)
	_full_name_label = Label.new()
	_full_name_label.text = "CORINNE MARSH (#ADM-04)"
	_full_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_full_name_label.add_theme_font_size_override("font_size", 14)
	_full_name_label.add_theme_color_override("font_color", Color(0.298, 0.373, 0.435))
	card_box.add_child(_full_name_label)
	_line_label = Label.new()
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_label.custom_minimum_size = Vector2(0.0, 84.0)
	_line_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line_label.add_theme_font_override("font", _narrow_font)
	_line_label.add_theme_font_size_override("font_size", 31)
	_line_label.add_theme_color_override("font_color", Color(0.055, 0.086, 0.118))
	_line_label.add_theme_constant_override("line_spacing", 1)
	card_box.add_child(_line_label)

	_gap(stack, 22.0)
	_prompt_strip = SlantCard.new()
	_prompt_strip.fill = Color(0.047, 0.078, 0.110, 0.88)
	_prompt_strip.line_width = 0.0
	_prompt_strip.shadow = Color(0, 0, 0, 0)
	_prompt_strip.slant_left = 8.0
	_prompt_strip.slant_right = 8.0
	_prompt_strip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_margins(_prompt_strip, 24, 4, 26, 5)
	_prompt_strip.visible = false
	stack.add_child(_prompt_strip)
	_prompt_label = Label.new()
	_prompt_label.add_theme_font_override("font", _small_font)
	_prompt_label.add_theme_font_size_override("font_size", 20)
	_prompt_label.add_theme_color_override("font_color", Color(0.722, 0.792, 0.847))
	_prompt_strip.add_child(_prompt_label)
	_gap(stack, 10.0)

	_choices_box = VBoxContainer.new()
	_choices_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choices_box.add_theme_constant_override("separation", 24)
	stack.add_child(_choices_box)

	_next_btn = _slant_button("Continue ▶")
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next_btn.pressed.connect(func() -> void: _runner.advance())
	stack.add_child(_next_btn)

	# Bay switcher, small and out of the way
	var sw_row := HBoxContainer.new()
	sw_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	sw_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	sw_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sw_row.offset_right = -28.0
	sw_row.offset_bottom = -18.0
	sw_row.add_theme_constant_override("separation", 8)
	sw_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sw_row)
	_add_switch(sw_row, "Reyes Bay", func() -> void: encounter_requested.emit(&"reyes"))
	_add_switch(sw_row, "Marsh Bay", func() -> void: encounter_requested.emit(&"marsh"))
	_add_switch(sw_row, "Thu 08:05", func() -> void: encounter_requested.emit(&"ambush"))
	_add_switch(sw_row, "Return to 304", func() -> void: exit_requested.emit())


func _add_switch(row: HBoxContainer, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color(0.690, 0.773, 0.831))
	b.add_theme_stylebox_override("normal", _box(Color(0.047, 0.078, 0.110, 0.72), Color(0.290, 0.412, 0.510, 0.7), 1, 3, 14.0, 6.0))
	b.pressed.connect(action)
	row.add_child(b)


## Slanted answer button: slate when resting, near-black with a crimson edge when chosen.
func _slant_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.custom_minimum_size = Vector2(0.0, 72.0)
	b.add_theme_font_override("font", _small_font)
	b.add_theme_font_size_override("font_size", 25)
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
	var sb: StyleBoxFlat = _box(bg, edge, 4, 0, 40.0, 14.0)
	sb.skew = Vector2(0.22, 0.0)
	sb.shadow_color = Color(0.031, 0.051, 0.075, 0.96)
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(9.0, 10.0)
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


## "CORINNE MARSH (#ADM-04)" becomes "MARSH:" on the tag, the full name stays in small print on the card.
func _set_speaker(full_name: String) -> void:
	_full_name_label.text = full_name
	var plain: String = full_name.get_slice(" (", 0).strip_edges()
	_speaker_label.text = "%s:" % plain.get_slice(" ", plain.get_slice_count(" ") - 1)


func _on_line_shown(speaker: StringName, line_key: StringName, state_tag: StringName) -> void:
	_set_speaker(String(speaker))
	_line_label.text = tr(String(line_key))
	_prompt_strip.visible = false
	_apply_state_badge(state_tag)
	_clear_choices()
	_next_btn.visible = true
	_next_btn.text = "Continue ▶"
	_next_btn.grab_focus()


func _on_evidence_prompt(prompt_key: StringName, choices: Array[Dictionary]) -> void:
	_prompt_label.text = tr(String(prompt_key)) # the last testimony stays on the card
	_prompt_strip.visible = true
	_next_btn.visible = false
	_clear_choices()
	for i: int in range(choices.size()):
		var ch: Dictionary = choices[i]
		var plain: String = str(ch.get("label", "Present"))
		var btn: Button = _slant_button("▶ " + plain)
		btn.focus_entered.connect(func() -> void: btn.text = "▶ " + plain)
		btn.focus_exited.connect(func() -> void: btn.text = plain)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var idx: int = i
		btn.pressed.connect(func() -> void: _runner.select_choice(idx))
		_choices_box.add_child(btn)
		if i == 0:
			btn.grab_focus()
		else:
			btn.text = plain


func _on_dialogue_ended(end_tag: StringName) -> void:
	_clear_choices()
	_prompt_strip.visible = false
	_next_btn.visible = false
	match end_tag:
		&"REYES_CLEARED":
			_line_label.text = "✓ Testimony T-01 recorded. Switch to Marsh Bay or return to Office 304."
		&"MARSH_CORNERED":
			_line_label.text = "✕ Pane cracked. Complete all 3×3 Private Ledger batches to file your Honest Report."
		&"CASE1_LEAK_EXPOSED":
			_line_label.text = "✕ OVERNIGHT LEAK EXPOSED — Case 2 Fluted Louvers & Vivid Crimson Lens unlocked."
		_:
			_line_label.text = "Session concluded (%s)." % String(end_tag)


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
	# the longest word must stay clear of the warrant bar (bar ends 222 px from the right edge)
	var font_size: int = 25
	_state_badge.add_theme_font_size_override("font_size", font_size)
	while font_size > 15 and _state_badge.get_minimum_size().x > BADGE_MAX_WIDTH:
		font_size -= 1
		_state_badge.add_theme_font_size_override("font_size", font_size)


func _clear_choices() -> void:
	for child: Node in _choices_box.get_children():
		child.queue_free()
