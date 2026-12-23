class_name PrivateLedgerModal
extends Control

signal report_filed()

var _batches: Array[LedgerBatchResource] = []
var _option_buttons: Dictionary[StringName, Array] = {}
var _status_labels: Dictionary[StringName, Label] = {}
var _verify_buttons: Dictionary[StringName, Button] = {}
var _file_report_btn: Button
var _filing_status_label: Label
var _first_focus_ctrl: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_batches = Case1Database.build_ledger_batches()
	_build_ui()
	CaseState.batch_locked.connect(_on_batch_locked)
	_refresh_all()


func focus_primary() -> void:
	if _first_focus_ctrl != null and is_instance_valid(_first_focus_ctrl):
		_first_focus_ctrl.grab_focus()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0392, 0.0588, 0.0784, 0.78)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 48.0
	margin.offset_top = 48.0
	margin.offset_right = -48.0
	margin.offset_bottom = -48.0
	add_child(margin)

	var root_panel := PanelContainer.new()
	margin.add_child(root_panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 16)
	root_panel.add_child(root_vbox)

	var header := HBoxContainer.new()
	root_vbox.add_child(header)

	var title := Label.new()
	title.text = "PRIVATE LEDGER — 3×3 BATCH EVIDENCE LOCK (STEEL DESK SLOT)"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.pressed.connect(func() -> void: ScreenStack.pop_screen())
	header.add_child(close_btn)
	_first_focus_ctrl = close_btn

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(scroll)

	var batches_row := VBoxContainer.new()
	batches_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	batches_row.add_theme_constant_override("separation", 14)
	scroll.add_child(batches_row)

	for batch: LedgerBatchResource in _batches:
		_build_batch_card(batches_row, batch)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 18)
	root_vbox.add_child(footer)

	_filing_status_label = Label.new()
	_filing_status_label.text = "Lock all 3 batches to unlock Honest Official Audit Report filing."
	_filing_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_filing_status_label)

	_file_report_btn = Button.new()
	_file_report_btn.text = "File Honest Audit Report (Thu 08:05)"
	_file_report_btn.disabled = true
	_file_report_btn.pressed.connect(_on_file_report_pressed)
	footer.add_child(_file_report_btn)


func _build_batch_card(parent: VBoxContainer, batch: LedgerBatchResource) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	var title_row := HBoxContainer.new()
	vbox.add_child(title_row)

	var btitle := Label.new()
	btitle.text = tr(String(batch.title_key))
	btitle.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	btitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(btitle)

	var verify_btn := Button.new()
	verify_btn.text = "Verify Batch"
	verify_btn.pressed.connect(func() -> void: _on_verify_batch(batch))
	title_row.add_child(verify_btn)
	_verify_buttons[batch.batch_id] = verify_btn

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(grid)

	var btns: Array = []
	for i: int in range(batch.clause_keys.size()):
		var lbl := Label.new()
		lbl.text = tr(batch.clause_keys[i])
		lbl.custom_minimum_size = Vector2(220.0, 0.0)
		grid.add_child(lbl)

		var opt := OptionButton.new()
		opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var opt_ids: PackedStringArray = batch.option_sets[i]
		for j: int in range(opt_ids.size()):
			var key: String = opt_ids[j]
			opt.add_item(tr(key), j)
			opt.set_item_metadata(j, StringName(key))
		grid.add_child(opt)
		btns.append(opt)
	_option_buttons[batch.batch_id] = btns

	var status := Label.new()
	status.text = "Status: Unverified — all 3 clauses checked simultaneously."
	vbox.add_child(status)
	_status_labels[batch.batch_id] = status


func _on_verify_batch(batch: LedgerBatchResource) -> void:
	if CaseState.is_batch_locked(batch.batch_id):
		return
	var selected: Array[StringName] = []
	var btns: Array = _option_buttons[batch.batch_id]
	for item: Variant in btns:
		var opt := item as OptionButton
		var meta: Variant = opt.get_item_metadata(opt.selected)
		selected.append(StringName(str(meta)))

	var mismatches: int = batch.evaluate_batch(selected)
	var status_lbl := _status_labels[batch.batch_id] as Label
	if mismatches == 0:
		CaseState.lock_batch(batch.batch_id)
		status_lbl.text = tr("UI_BATCH_VERIFIED")
		status_lbl.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	else:
		status_lbl.text = tr("UI_BATCH_REJECTED") % mismatches
		status_lbl.add_theme_color_override("font_color", Color(0.851, 0.0784, 0.1098))


func _on_batch_locked(_batch_id: StringName) -> void:
	_refresh_all()


func _refresh_all() -> void:
	for batch: LedgerBatchResource in _batches:
		var locked: bool = CaseState.is_batch_locked(batch.batch_id)
		if _verify_buttons.has(batch.batch_id):
			(_verify_buttons[batch.batch_id] as Button).disabled = locked
		if _option_buttons.has(batch.batch_id):
			for item: Variant in _option_buttons[batch.batch_id]:
				(item as OptionButton).disabled = locked
		if locked and _status_labels.has(batch.batch_id):
			var st := _status_labels[batch.batch_id] as Label
			st.text = tr("UI_BATCH_VERIFIED")
			st.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	var ready_to_file: bool = CaseState.are_all_batches_locked()
	if _file_report_btn != null:
		_file_report_btn.disabled = not ready_to_file
	if _filing_status_label != null and ready_to_file:
		_filing_status_label.text = "✓ All 3 Private Truth batches locked. Ready to submit official report."


func _on_file_report_pressed() -> void:
	CaseState.complete_case1_honest_filing()
	_filing_status_label.text = "Report sealed & submitted. Review Board outbox scanner blinked twice overnight..."
	_file_report_btn.disabled = true
	report_filed.emit()
