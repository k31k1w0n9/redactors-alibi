class_name AuditTerminalModal
extends Control

## IA Audit Terminal:
## Displays discovered digital, paper, physical, and testimony records with [PUB]/[PRV] badges,
## filter tabs, and Case 1 carryover modular bait tags during Case 2.

var _heading_label: Label
var _list_box: VBoxContainer
var _title_label: Label
var _meta_label: Label
var _body_label: Label
var _carryover_label: Label
var _close_btn: Button
var _filter_mode: StringName = &"ALL"
var _clues: Array[ClueResource] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	CaseState.clue_discovered.connect(func(_id: StringName) -> void: _refresh_case_records())
	CaseState.case_changed.connect(func(_num: int) -> void: _refresh_case_records())
	CaseState.bait_tags_updated.connect(_refresh_carryover)
	_refresh_case_records()


func focus_primary() -> void:
	if _close_btn != null:
		_close_btn.grab_focus()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0392, 0.0588, 0.0784, 0.78)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 56.0
	margin.offset_top = 56.0
	margin.offset_right = -56.0
	margin.offset_bottom = -56.0
	add_child(margin)

	var panel := PanelContainer.new()
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	_heading_label = Label.new()
	_heading_label.text = "IA AUDIT TERMINAL — DIGITAL & PAPER RECORDS"
	_heading_label.add_theme_font_size_override("font_size", 24)
	_heading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_heading_label)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.pressed.connect(func() -> void:
		_play_click()
		ScreenStack.pop_screen()
	)
	header.add_child(_close_btn)

	# Filter tabs
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	vbox.add_child(filter_row)
	_add_filter_btn(filter_row, "All Records", &"ALL")
	_add_filter_btn(filter_row, "Public Only [PUB]", &"PUBLIC")
	_add_filter_btn(filter_row, "Private Only [PRV]", &"PRIVATE")
	_add_filter_btn(filter_row, "Physical / Testimony", &"FIELD")

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	vbox.add_child(split)

	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(390.0, 0.0)
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(left_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	left_scroll.add_child(_list_box)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 12)
	right_panel.add_child(right_vbox)

	_title_label = Label.new()
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	right_vbox.add_child(_title_label)

	_meta_label = Label.new()
	_meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_meta_label.add_theme_color_override("font_color", Color(0.7686, 0.0471, 0.0784))
	right_vbox.add_child(_meta_label)

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(_body_label)

	_carryover_label = Label.new()
	_carryover_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_carryover_label.add_theme_color_override("font_color", Color(0.60, 0.72, 0.80))
	vbox.add_child(_carryover_label)


func _add_filter_btn(row: HBoxContainer, label_txt: String, mode: StringName) -> void:
	var b := Button.new()
	b.text = label_txt
	b.pressed.connect(func() -> void:
		_filter_mode = mode
		_play_click()
		_rebuild_list()
	)
	row.add_child(b)


func _refresh_case_records() -> void:
	if CaseState.active_case == 2:
		_heading_label.text = "IA AUDIT TERMINAL — CASE 2: VAULT B-14 DOSSIER (C2-01..C2-08)"
		_clues = Case2Database.build_clues()
	else:
		_heading_label.text = "IA AUDIT TERMINAL — CASE 1: OFFICE 304 RECORDS (D-01..D-06 / P-01..P-08 / T-01)"
		_clues = Case1Database.build_clues()
	_rebuild_list()
	_refresh_carryover()


func _refresh_carryover() -> void:
	if _carryover_label == null:
		return
	if CaseState.active_case == 2:
		var r_st: String = String(CaseState.get_flag_name(&"reyes_status", &"RECANTED_BY_LEAK"))
		var m_st: String = String(CaseState.get_flag_name(&"marsh_status", &"IMMUNITY_ACTIVE"))
		var v_st: String = String(CaseState.get_flag_name(&"b14_voucher_state", &"MISSING_IN_TRANSIT"))
		var ch_st: String = String(CaseState.get_flag_name(&"mole_channel_exposed", &"REVIEW_BOARD_OUTBOX"))
		_carryover_label.text = "CASE 1 CARRYOVER TAGS — Reyes: %s | Marsh: %s | Voucher B-14: %s | Mole Channel: %s" % [r_st, m_st, v_st, ch_st]
	else:
		_carryover_label.text = "OBJECTIVE: %s" % CaseState.get_phase_objective()


func _rebuild_list() -> void:
	for child: Node in _list_box.get_children():
		child.queue_free()
	var first_shown: ClueResource = null
	for clue: ClueResource in _clues:
		if not CaseState.has_clue(clue.clue_id):
			continue
		if not _passes_filter(clue):
			continue
		if first_shown == null:
			first_shown = clue
		var btn := Button.new()
		var tag: String = "[PUB] " if clue.is_public_known else "[PRV] "
		btn.text = tag + tr(String(clue.title_key))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.pressed.connect(func() -> void:
			_play_paper()
			_show_record(clue)
		)
		_list_box.add_child(btn)
	if first_shown != null:
		_show_record(first_shown)
	else:
		_title_label.text = "No records match this filter."
		_meta_label.text = ""
		_body_label.text = "Inspect physical clues in the annex or switch filter tabs."


func _passes_filter(clue: ClueResource) -> bool:
	match _filter_mode:
		&"PUBLIC":
			return clue.is_public_known
		&"PRIVATE":
			return not clue.is_public_known
		&"FIELD":
			return clue.kind == ClueResource.Kind.PHYSICAL or clue.kind == ClueResource.Kind.TESTIMONY
		_:
			return true


func _show_record(clue: ClueResource) -> void:
	_title_label.text = tr(String(clue.title_key))
	var access: String = "PUBLIC RECORD — Checked by Case 2 Plausibility Valve" if clue.is_public_known else "PRIVATE IA FINDING — Unknown to Public Docket"
	_meta_label.text = "ID: %s   |   ZONE: %s   |   %s" % [String(clue.clue_id), String(clue.zone_id), access]
	_body_label.text = tr(String(clue.summary_key))


func _play_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_ui_click")


func _play_paper() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_paper_rustle")
