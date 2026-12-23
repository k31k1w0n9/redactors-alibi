class_name DeductionBoardModal
extends Control

var _clue_grid: GridContainer
var _links_label: Label
var _status_label: Label
var _clarity_slider: HSlider
var _close_btn: Button
var _selected_clue: StringName = &""
var _clues: Array[ClueResource] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_clues = Case1Database.build_clues()
	_build_ui()
	CaseState.clue_discovered.connect(func(_id: StringName) -> void: _rebuild_cards())
	CaseState.board_links_changed.connect(_refresh_links)
	CaseState.batch_locked.connect(func(_id: StringName) -> void: _refresh_links())
	_rebuild_cards()
	_refresh_links()


func focus_primary() -> void:
	if _close_btn != null:
		_close_btn.grab_focus()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0392, 0.0588, 0.0784, 0.80)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 48.0
	margin.offset_top = 48.0
	margin.offset_right = -48.0
	margin.offset_bottom = -48.0
	add_child(margin)

	var panel := PanelContainer.new()
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "GLASS PARTITION DEDUCTION BOARD"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.pressed.connect(func() -> void: ScreenStack.pop_screen())
	header.add_child(_close_btn)

	_status_label = Label.new()
	_status_label.text = "Select two clues to toggle a link on the glass wall."
	_status_label.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	vbox.add_child(_status_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_clue_grid = GridContainer.new()
	_clue_grid.columns = 3
	_clue_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clue_grid.add_theme_constant_override("h_separation", 12)
	_clue_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_clue_grid)

	_links_label = Label.new()
	_links_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_links_label)

	# Accessibility Optical Clarity slider
	var access_row := HBoxContainer.new()
	access_row.add_theme_constant_override("separation", 16)
	vbox.add_child(access_row)

	var access_lbl := Label.new()
	access_lbl.text = "Optical Clarity (Reduces Fluted Rib Distortion):"
	access_row.add_child(access_lbl)

	_clarity_slider = HSlider.new()
	_clarity_slider.min_value = 0.0
	_clarity_slider.max_value = 1.0
	_clarity_slider.step = 0.05
	_clarity_slider.value = CaseState.optical_clarity
	_clarity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clarity_slider.value_changed.connect(func(v: float) -> void: CaseState.set_optical_clarity(v))
	access_row.add_child(_clarity_slider)


func _rebuild_cards() -> void:
	for child: Node in _clue_grid.get_children():
		child.queue_free()
	for clue: ClueResource in _clues:
		var discovered: bool = CaseState.has_clue(clue.clue_id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(260.0, 74.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.disabled = not discovered
		if discovered:
			btn.text = tr(String(clue.title_key))
			var cid: StringName = clue.clue_id
			btn.pressed.connect(func() -> void: _on_card_pressed(cid))
		else:
			btn.text = "%s — [UNINSPECTED]" % String(clue.clue_id)
		_clue_grid.add_child(btn)


func _on_card_pressed(clue_id: StringName) -> void:
	if _selected_clue == &"":
		_selected_clue = clue_id
		_status_label.text = "Selected %s — pick a second clue to wire/remove a glass link." % String(clue_id)
	elif _selected_clue == clue_id:
		_selected_clue = &""
		_status_label.text = "Selection cleared."
	else:
		var added: bool = CaseState.toggle_board_link(_selected_clue, clue_id)
		_status_label.text = "%s link: %s ↔ %s" % [("Wired" if added else "Removed"), String(_selected_clue), String(clue_id)]
		_selected_clue = &""


func _refresh_links() -> void:
	var parts: PackedStringArray = PackedStringArray()
	for link: Dictionary in CaseState.board_links:
		parts.append("%s ↔ %s" % [String(link.get("from", &"")), String(link.get("to", &""))])
	var link_text: String = "Active Glass Links: %s" % (", ".join(parts) if not parts.is_empty() else "None yet")
	var lock_text: String = "   |   Steel Desk Slot Locks: %d / 3" % CaseState.locked_batches.size()
	_links_label.text = link_text + lock_text
