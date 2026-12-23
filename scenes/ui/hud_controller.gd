class_name HUDController
extends Control

signal action_requested(action_name: StringName)

var _room_label: Label
var _integrity_label: Label
var _integrity_segments: Array[ColorRect] = []
var _clarity_label: Label
var _clue_count_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _reticle: ColorRect
var _hint_bar: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_connect_signals()
	_refresh_integrity(CaseState.integrity, CaseState.MAX_INTEGRITY)
	_refresh_clue_count()
	_refresh_clarity(CaseState.optical_clarity)


func _connect_signals() -> void:
	CaseState.integrity_changed.connect(_refresh_integrity)
	CaseState.clue_discovered.connect(_on_clue_discovered)
	CaseState.optical_clarity_changed.connect(_refresh_clarity)


func set_mode(in_interrogation: bool, title_text: String) -> void:
	if _room_label != null:
		_room_label.text = title_text
	if _reticle != null:
		_reticle.visible = not in_interrogation
	if in_interrogation and _prompt_panel != null:
		_prompt_panel.visible = false


func set_inspect_prompt(clue_id: StringName, prompt_key: StringName) -> void:
	if _prompt_panel == null or _prompt_label == null:
		return
	if clue_id == &"":
		_prompt_panel.visible = false
		return
	_prompt_panel.visible = true
	_prompt_label.text = "[E] %s (%s)" % [tr(String(prompt_key)), String(clue_id)]


func _build_ui() -> void:
	# Top margin bar
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_margin.offset_left = 24.0
	top_margin.offset_top = 18.0
	top_margin.offset_right = -24.0
	top_margin.offset_bottom = 86.0
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_margin)

	var top_panel := PanelContainer.new()
	top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_panel)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 24)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_panel.add_child(top_row)

	var badge := Label.new()
	badge.text = "304"
	badge.add_theme_color_override("font_color", Color(0.86, 0.08, 0.11))
	badge.add_theme_font_size_override("font_size", 24)
	top_row.add_child(badge)

	_room_label = Label.new()
	_room_label.text = "OFFICE 304 — DISTRICT 4 ANNEX"
	_room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_room_label)

	_clue_count_label = Label.new()
	_clue_count_label.text = "CLUES: 6 / 15"
	top_row.add_child(_clue_count_label)

	_clarity_label = Label.new()
	_clarity_label.text = "OPTICAL CLARITY: 0%"
	top_row.add_child(_clarity_label)

	_integrity_label = Label.new()
	_integrity_label.text = "WARRANT 4/4"
	top_row.add_child(_integrity_label)

	var seg_row := HBoxContainer.new()
	seg_row.add_theme_constant_override("separation", 6)
	seg_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(seg_row)
	for i: int in range(CaseState.MAX_INTEGRITY):
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(26.0, 14.0)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seg.color = Color(0.3882, 0.5333, 0.6392)
		seg_row.add_child(seg)
		_integrity_segments.append(seg)

	# Minimal center reticle
	_reticle = ColorRect.new()
	_reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_reticle.offset_left = -3.0
	_reticle.offset_top = -3.0
	_reticle.offset_right = 3.0
	_reticle.offset_bottom = 3.0
	_reticle.color = Color(0.8627, 0.8902, 0.9176, 0.85)
	_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_reticle)

	# Contextual prop inspect prompt
	_prompt_panel = PanelContainer.new()
	_prompt_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_panel.offset_left = -260.0
	_prompt_panel.offset_top = -148.0
	_prompt_panel.offset_right = 260.0
	_prompt_panel.offset_bottom = -92.0
	_prompt_panel.visible = false
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt_label)

	# Bottom shortcut bar
	var bot_margin := MarginContainer.new()
	bot_margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_margin.offset_left = 24.0
	bot_margin.offset_top = -78.0
	bot_margin.offset_right = -24.0
	bot_margin.offset_bottom = -16.0
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bot_margin)

	_hint_bar = PanelContainer.new()
	bot_margin.add_child(_hint_bar)

	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 12)
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_hint_bar.add_child(bot_row)

	_add_bar_btn(bot_row, "[B] Deduction Board", &"board")
	_add_bar_btn(bot_row, "[Tab] Private Ledger", &"ledger")
	_add_bar_btn(bot_row, "[T] Audit Terminal", &"terminal")
	_add_bar_btn(bot_row, "[I] Glass Bay", &"interrogation")
	_add_bar_btn(bot_row, "[F8] Breach FX", &"breach")


func _add_bar_btn(parent: HBoxContainer, label_text: String, action_name: StringName) -> void:
	var btn := Button.new()
	btn.text = label_text
	btn.focus_mode = Control.FOCUS_ALL
	btn.pressed.connect(func() -> void: action_requested.emit(action_name))
	parent.add_child(btn)


func _on_clue_discovered(_clue_id: StringName) -> void:
	_refresh_clue_count()


func _refresh_clue_count() -> void:
	if _clue_count_label != null:
		_clue_count_label.text = "CLUES: %d / 15" % CaseState.discovered_clues.size()


func _refresh_clarity(clarity: float) -> void:
	if _clarity_label != null:
		_clarity_label.text = "OPTICAL CLARITY: %d%%" % int(round(clarity * 100.0))


func _refresh_integrity(current: int, max_value: int) -> void:
	if _integrity_label != null:
		_integrity_label.text = "WARRANT %d/%d" % [current, max_value]
	for i: int in range(_integrity_segments.size()):
		if i < current:
			_integrity_segments[i].color = Color(0.3882, 0.5333, 0.6392) # Icy-slate intact
		else:
			_integrity_segments[i].color = Color(0.7686, 0.0471, 0.0784) # Vivid crimson fractured
