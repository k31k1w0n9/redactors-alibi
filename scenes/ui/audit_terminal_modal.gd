class_name AuditTerminalModal
extends Control

var _list_box: VBoxContainer
var _title_label: Label
var _body_label: Label
var _close_btn: Button
var _clues: Array[ClueResource] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_clues = Case1Database.build_clues()
	_build_ui()
	CaseState.clue_discovered.connect(func(_id: StringName) -> void: _rebuild_list())
	_rebuild_list()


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
	margin.offset_left = 64.0
	margin.offset_top = 64.0
	margin.offset_right = -64.0
	margin.offset_bottom = -64.0
	add_child(margin)

	var panel := PanelContainer.new()
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var heading := Label.new()
	heading.text = "IA AUDIT TERMINAL — DIGITAL & PAPER RECORDS (D-01..D-06 / T-01)"
	heading.add_theme_font_size_override("font_size", 24)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.pressed.connect(func() -> void: ScreenStack.pop_screen())
	header.add_child(_close_btn)

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 20)
	vbox.add_child(split)

	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(360.0, 0.0)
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
	right_vbox.add_theme_constant_override("separation", 14)
	right_panel.add_child(right_vbox)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	right_vbox.add_child(_title_label)

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_child(_body_label)


func _rebuild_list() -> void:
	for child: Node in _list_box.get_children():
		child.queue_free()
	var first_shown: ClueResource = null
	for clue: ClueResource in _clues:
		if not CaseState.has_clue(clue.clue_id):
			continue
		if first_shown == null:
			first_shown = clue
		var btn := Button.new()
		btn.text = tr(String(clue.title_key))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(func() -> void: _show_record(clue))
		_list_box.add_child(btn)
	if first_shown != null:
		_show_record(first_shown)


func _show_record(clue: ClueResource) -> void:
	_title_label.text = tr(String(clue.title_key))
	_body_label.text = tr(String(clue.summary_key))
