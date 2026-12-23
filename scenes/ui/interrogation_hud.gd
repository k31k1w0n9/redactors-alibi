class_name InterrogationHUD
extends Control

signal exit_requested()
signal encounter_requested(encounter_id: StringName)

var _speaker_label: Label
var _state_badge: Label
var _line_label: Label
var _choices_box: VBoxContainer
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
	# Top-right suspect bay switcher
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_bar.offset_left = -560.0
	top_bar.offset_top = 100.0
	top_bar.offset_right = -24.0
	top_bar.offset_bottom = 160.0
	add_child(top_bar)

	var sw_row := HBoxContainer.new()
	sw_row.add_theme_constant_override("separation", 10)
	top_bar.add_child(sw_row)

	var btn_r := Button.new()
	btn_r.text = "Reyes Bay"
	btn_r.pressed.connect(func() -> void: encounter_requested.emit(&"reyes"))
	sw_row.add_child(btn_r)

	var btn_m := Button.new()
	btn_m.text = "Marsh Bay"
	btn_m.pressed.connect(func() -> void: encounter_requested.emit(&"marsh"))
	sw_row.add_child(btn_m)

	var btn_a := Button.new()
	btn_a.text = "Thu 08:05"
	btn_a.pressed.connect(func() -> void: encounter_requested.emit(&"ambush"))
	sw_row.add_child(btn_a)

	var btn_exit := Button.new()
	btn_exit.text = "Return to 304"
	btn_exit.pressed.connect(func() -> void: exit_requested.emit())
	sw_row.add_child(btn_exit)

	# Bottom testimony & 2-way evidence counter panel
	var bot_margin := MarginContainer.new()
	bot_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_margin.offset_left = 48.0
	bot_margin.offset_top = -310.0
	bot_margin.offset_right = -48.0
	bot_margin.offset_bottom = -96.0
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bot_margin)

	var panel := PanelContainer.new()
	bot_margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	_speaker_label = Label.new()
	_speaker_label.text = "CORINNE MARSH (#ADM-04)"
	_speaker_label.add_theme_font_size_override("font_size", 22)
	_speaker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_speaker_label)

	_state_badge = Label.new()
	_state_badge.text = tr("UI_STATE_COMPOSED")
	_state_badge.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	header.add_child(_state_badge)

	_line_label = Label.new()
	_line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line_label.custom_minimum_size = Vector2(0.0, 56.0)
	vbox.add_child(_line_label)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 8)
	vbox.add_child(_choices_box)

	_next_btn = Button.new()
	_next_btn.text = "Continue ▶"
	_next_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_next_btn.pressed.connect(func() -> void: _runner.advance())
	vbox.add_child(_next_btn)


func _on_line_shown(speaker: StringName, line_key: StringName, state_tag: StringName) -> void:
	_speaker_label.text = String(speaker)
	_line_label.text = "\"%s\"" % tr(String(line_key))
	_apply_state_badge(state_tag)
	_clear_choices()
	_next_btn.visible = true
	_next_btn.text = "Continue ▶"
	_next_btn.grab_focus()


func _on_evidence_prompt(prompt_key: StringName, choices: Array[Dictionary]) -> void:
	_line_label.text = tr(String(prompt_key))
	_next_btn.visible = false
	_clear_choices()
	for i: int in range(choices.size()):
		var ch: Dictionary = choices[i]
		var btn := Button.new()
		btn.text = "▶ %s" % str(ch.get("label", "Present"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx: int = i
		btn.pressed.connect(func() -> void: _runner.select_choice(idx))
		_choices_box.add_child(btn)
		if i == 0:
			btn.grab_focus()


func _on_dialogue_ended(end_tag: StringName) -> void:
	_clear_choices()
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


func _clear_choices() -> void:
	for child: Node in _choices_box.get_children():
		child.queue_free()
