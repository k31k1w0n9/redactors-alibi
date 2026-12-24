class_name DeductionBoardModal
extends Control

## The board [B]: every clue is a card, the player links cards with strings.
## Links can be undone and redone (CaseState), the text of a card shows on the right.

var _clue_grid: GridContainer
var _board_layer: Control
var _link_overlay: _GlassLinkOverlay
var _links_label: Label
var _status_label: Label
var _zone_label: Label
var _detail_title: Label
var _detail_meta: Label
var _detail_body: Label
var _undo_btn: Button
var _redo_btn: Button
var _close_btn: Button
var _selected_clue: StringName = &""
var _clues: Array[ClueResource] = []
var _card_buttons: Dictionary[StringName, Button] = {}
var _clue_lookup: Dictionary[StringName, ClueResource] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	CaseState.clue_discovered.connect(func(_id: StringName) -> void: _refresh_case_clues())
	CaseState.board_links_changed.connect(_refresh_links)
	CaseState.batch_locked.connect(func(_id: StringName) -> void: _refresh_links())
	CaseState.case_changed.connect(func(_num: int) -> void: _refresh_case_clues())
	_refresh_case_clues()


func focus_primary() -> void:
	if _close_btn != null:
		_close_btn.grab_focus()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0392, 0.0588, 0.0784, 0.82)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 40.0
	margin.offset_top = 40.0
	margin.offset_right = -40.0
	margin.offset_bottom = -40.0
	add_child(margin)

	var panel := PanelContainer.new()
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "Your board"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_undo_btn = Button.new()
	_undo_btn.text = "↶ Undo"
	_undo_btn.pressed.connect(_on_undo_pressed)
	header.add_child(_undo_btn)

	_redo_btn = Button.new()
	_redo_btn.text = "↷ Redo"
	_redo_btn.pressed.connect(_on_redo_pressed)
	header.add_child(_redo_btn)

	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.pressed.connect(func() -> void:
		_play_click()
		ScreenStack.pop_screen()
	)
	header.add_child(_close_btn)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 16)
	vbox.add_child(sub_row)

	_status_label = Label.new()
	_status_label.text = "Click two clues to link them."
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	sub_row.add_child(_status_label)

	_zone_label = Label.new()
	_zone_label.add_theme_color_override("font_color", Color(0.690, 0.773, 0.831))
	sub_row.add_child(_zone_label)

	# Split body: left glass wall + drawn link strings, right forensic dossier inspector
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 16)
	vbox.add_child(split)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 2.15
	scroll.get_v_scroll_bar().value_changed.connect(func(_v: float) -> void: _redraw_overlay())
	split.add_child(scroll)

	_board_layer = Control.new()
	_board_layer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_layer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board_layer.custom_minimum_size = Vector2(560.0, 420.0)
	scroll.add_child(_board_layer)

	_clue_grid = GridContainer.new()
	_clue_grid.columns = 3
	_clue_grid.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_clue_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clue_grid.add_theme_constant_override("h_separation", 18)
	_clue_grid.add_theme_constant_override("v_separation", 18)
	_clue_grid.resized.connect(_sync_board_height)
	_board_layer.add_child(_clue_grid)

	_link_overlay = _GlassLinkOverlay.new()
	_link_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_link_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_link_overlay.z_index = 2
	_board_layer.add_child(_link_overlay)

	# Right-hand inline forensic detail panel
	var detail_panel := PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(360.0, 0.0)
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_stretch_ratio = 1.0
	split.add_child(detail_panel)

	var detail_vbox := VBoxContainer.new()
	detail_vbox.add_theme_constant_override("separation", 10)
	detail_panel.add_child(detail_vbox)

	_detail_title = Label.new()
	_detail_title.text = "Click a clue"
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_title.add_theme_font_size_override("font_size", 28)
	_detail_title.add_theme_color_override("font_color", Color(0.8627, 0.8902, 0.9176))
	detail_vbox.add_child(_detail_title)

	_detail_meta = Label.new()
	_detail_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_meta.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	detail_vbox.add_child(_detail_meta)

	_detail_body = Label.new()
	_detail_body.add_theme_font_size_override("font_size", 22)
	_detail_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_vbox.add_child(_detail_body)

	_links_label = Label.new()
	_links_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_links_label)


func _refresh_case_clues() -> void:
	_selected_clue = &""
	if CaseState.active_case == 2:
		_clues = Case2Database.build_clues()
	else:
		_clues = Case1Database.build_clues()
	_clue_lookup.clear()
	for clue: ClueResource in _clues:
		_clue_lookup[clue.clue_id] = clue
	_rebuild_cards()
	_refresh_zone_counts()
	_refresh_links()


func _rebuild_cards() -> void:
	_card_buttons.clear()
	for child: Node in _clue_grid.get_children():
		child.queue_free()
	for clue: ClueResource in _clues:
		var discovered: bool = CaseState.has_clue(clue.clue_id)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(210.0, 78.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.disabled = not discovered
		if discovered:
			btn.text = tr(String(clue.title_key))
			var cid: StringName = clue.clue_id
			btn.pressed.connect(func() -> void: _on_card_pressed(cid))
			btn.mouse_entered.connect(func() -> void: _show_detail(cid))
		else:
			btn.text = "?"
		_clue_grid.add_child(btn)
		_card_buttons[clue.clue_id] = btn
	_sync_board_height.call_deferred()


func _sync_board_height() -> void:
	if _board_layer == null or _clue_grid == null:
		return
	var h: float = maxf(420.0, _clue_grid.get_combined_minimum_size().y + 24.0)
	_board_layer.custom_minimum_size.y = h
	_redraw_overlay()


func _on_card_pressed(clue_id: StringName) -> void:
	_show_detail(clue_id)
	_play_click()
	if _selected_clue == &"":
		_selected_clue = clue_id
		_status_label.text = "%s + ... Now click a second clue." % CaseState.get_clue_title(clue_id)
	elif _selected_clue == clue_id:
		_selected_clue = &""
		_status_label.text = "Click two clues to link them."
	else:
		var added: bool = CaseState.toggle_board_link(_selected_clue, clue_id)
		_status_label.text = "%s: %s + %s" % [("Linked" if added else "Link removed"), CaseState.get_clue_title(_selected_clue), CaseState.get_clue_title(clue_id)]
		_selected_clue = &""
	_redraw_overlay()


func _show_detail(clue_id: StringName) -> void:
	var clue: ClueResource = _clue_lookup.get(clue_id, null)
	if clue == null or not CaseState.has_clue(clue_id):
		return
	_detail_title.text = tr(String(clue.title_key))
	_detail_meta.text = clue.get_place_text() if CaseState.active_case == 1 else ""
	_detail_body.text = tr(String(clue.summary_key))


func _on_undo_pressed() -> void:
	if CaseState.undo_board_link():
		_play_click()
		_status_label.text = "Last link undone."


func _on_redo_pressed() -> void:
	if CaseState.redo_board_link():
		_play_click()
		_status_label.text = "Link is back."


func _refresh_zone_counts() -> void:
	if _zone_label == null:
		return
	var found: int = 0
	for c: ClueResource in _clues:
		if CaseState.has_clue(c.clue_id):
			found += 1
	_zone_label.text = "%d of %d clues found" % [found, _clues.size()]


func _refresh_links() -> void:
	if _undo_btn != null:
		_undo_btn.disabled = not CaseState.can_undo_board()
	if _redo_btn != null:
		_redo_btn.disabled = not CaseState.can_redo_board()
	_links_label.text = "Links: %d" % CaseState.board_links.size()
	_redraw_overlay()


func _redraw_overlay() -> void:
	if _link_overlay == null:
		return
	var segs: Array[Dictionary] = []
	var origin: Vector2 = _link_overlay.global_position
	for link: Dictionary in CaseState.board_links:
		var a_id: StringName = link.get("from", &"")
		var b_id: StringName = link.get("to", &"")
		var btn_a: Button = _card_buttons.get(a_id, null)
		var btn_b: Button = _card_buttons.get(b_id, null)
		if btn_a == null or btn_b == null or not is_instance_valid(btn_a) or not is_instance_valid(btn_b):
			continue
		var ca: Vector2 = btn_a.global_position - origin + btn_a.size * 0.5
		var cb: Vector2 = btn_b.global_position - origin + btn_b.size * 0.5
		var ra: ClueResource = _clue_lookup.get(a_id, null)
		var rb: ClueResource = _clue_lookup.get(b_id, null)
		var is_cross: bool = (ra != null and rb != null and ra.kind != rb.kind)
		segs.append({"a": ca, "b": cb, "cross": is_cross})
	var sel_pos: Vector2 = Vector2(-999.0, -999.0)
	if _selected_clue != &"" and _card_buttons.has(_selected_clue):
		var sb: Button = _card_buttons[_selected_clue]
		if is_instance_valid(sb):
			sel_pos = sb.global_position - origin + sb.size * 0.5
	_link_overlay.set_segments(segs, sel_pos)


func _play_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_ui_click")


class _GlassLinkOverlay extends Control:
	var _segments: Array[Dictionary] = []
	var _selected_center: Vector2 = Vector2(-999.0, -999.0)

	func set_segments(segs: Array[Dictionary], sel_center: Vector2) -> void:
		_segments = segs
		_selected_center = sel_center
		queue_redraw()

	func _draw() -> void:
		# Subtle vertical fluted-glass partition sheen lines
		var rib_step: float = 36.0
		var x: float = rib_step
		while x < size.x:
			draw_line(Vector2(x, 0.0), Vector2(x, size.y), Color(0.47, 0.62, 0.72, 0.06), 1.0)
			x += rib_step
		# Drawn hypothesis strings between linked clue cards
		for seg: Dictionary in _segments:
			var a: Vector2 = seg["a"]
			var b: Vector2 = seg["b"]
			var cross: bool = bool(seg["cross"])
			var col: Color = Color(0.851, 0.078, 0.110, 0.88) if cross else Color(0.471, 0.659, 0.769, 0.82)
			draw_line(a, b, Color(0.03, 0.05, 0.08, 0.65), 5.5, true)
			draw_line(a, b, col, 2.8, true)
			draw_circle(a, 5.0, col)
			draw_circle(b, 5.0, col)
		if _selected_center.x > -100.0:
			draw_arc(_selected_center, 11.0, 0.0, TAU, 24, Color(0.95, 0.14, 0.18, 0.95), 2.5, true)
