class_name RedactionDeskHUD
extends Control

## Case 2 Redaction Desk Overlay HUD:
## Docks cleanly along the bottom edge so the 3D Official Bureau Audit Report, sliding fluted & crimson
## lenses, Steel Desk Slot Truth Slip, and Plausibility Valve needle remain unobstructed in the upper 70%.

signal exit_requested()
signal open_ledger_requested()
signal open_terminal_requested()
signal report_forged(bait_tags: Dictionary)
signal desk_visual_changed(clear_row: int, red_row: int, risk: float, truth_locked: bool)

var _slot_chip: Label
var _valve_label: Label
var _warning_label: Label
var _bait_tags_label: Label
var _seal_btn: Button
var _lock_banner: PanelContainer
var _fields_row: HBoxContainer
var _field_previews: Dictionary[StringName, Label] = {}
var _field_buttons: Dictionary[StringName, Dictionary] = {}
var _first_focus_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()
	CaseState.batch_locked.connect(func(_id: StringName) -> void: refresh_state())
	CaseState.redaction_draft_changed.connect(func(_r: float, _p: bool, _c: int) -> void: refresh_state())
	CaseState.case_changed.connect(func(_n: int) -> void: refresh_state())


func open_desk() -> void:
	visible = true
	refresh_state()
	focus_primary()


func focus_primary() -> void:
	if _first_focus_btn != null and is_instance_valid(_first_focus_btn):
		_first_focus_btn.grab_focus()


func refresh_state() -> void:
	var locked: bool = CaseState.are_case2_batches_locked()
	var eval: Dictionary = Case2Database.evaluate_redaction_draft(CaseState.redaction_draft)
	var risk: float = float(eval.get("risk", 0.0))
	var plausible: bool = bool(eval.get("plausible", true))
	var warns: PackedStringArray = eval.get("warnings", PackedStringArray()) as PackedStringArray
	var bait_tags: Dictionary = eval.get("bait_tags", {}) as Dictionary
	var clear_row: int = int(eval.get("clear_row", -1))
	var red_row: int = int(eval.get("red_row", -1))

	if _slot_chip != null:
		if locked:
			_slot_chip.text = "✓ STEEL DESK SLOT: PRIVATE TRUTH SLIP LOCKED (2/2)"
			_slot_chip.add_theme_color_override("font_color", Color(0.55, 0.80, 0.88))
		else:
			_slot_chip.text = "⊘ STEEL DESK SLOT UNLOCKED — Lock Case 2 Private Ledger [Tab] first"
			_slot_chip.add_theme_color_override("font_color", Color(0.92, 0.25, 0.28))

	if _lock_banner != null:
		_lock_banner.visible = not locked
	if _fields_row != null:
		_fields_row.visible = locked

	var risk_pct: int = int(roundf(risk * 100.0))
	if _valve_label != null:
		if not plausible:
			_valve_label.text = "✕ PLAUSIBILITY VALVE: %d%% — IMPLAUSIBLE (BLOCKED)" % risk_pct
			_valve_label.add_theme_color_override("font_color", Color(0.95, 0.20, 0.22))
		elif risk >= 0.45:
			_valve_label.text = "◐ PLAUSIBILITY VALVE: %d%% — TENSION (PLAUSIBLE)" % risk_pct
			_valve_label.add_theme_color_override("font_color", Color(0.92, 0.72, 0.36))
		else:
			_valve_label.text = "○ PLAUSIBILITY VALVE: %d%% — SAFE" % risk_pct
			_valve_label.add_theme_color_override("font_color", Color(0.55, 0.80, 0.88))

	if _warning_label != null:
		if not warns.is_empty():
			_warning_label.text = "⚠ " + "  |  ".join(warns)
			_warning_label.add_theme_color_override("font_color", Color(0.95, 0.24, 0.26))
		elif bait_tags.is_empty():
			_warning_label.text = "Slide the Fluted Redaction Louver or Crimson Refraction Lens onto at least 1 report line to plant overnight bait."
			_warning_label.add_theme_color_override("font_color", Color(0.69, 0.78, 0.85))
		else:
			_warning_label.text = "✓ Draft passes all public docket checks (C2-01, C2-02, C2-03). Ready to leak overnight."
			_warning_label.add_theme_color_override("font_color", Color(0.55, 0.82, 0.88))

	if _bait_tags_label != null:
		var parts: PackedStringArray = PackedStringArray()
		for k: Variant in bait_tags.keys():
			parts.append("%s=%s" % [String(k), String(bait_tags[k])])
		_bait_tags_label.text = "ACTIVE BAIT TAGS: %s" % (", ".join(parts) if not parts.is_empty() else "NONE")

	for field: Dictionary in Case2Database.get_redaction_fields():
		var fid: StringName = field["field_id"]
		var cur_mode: StringName = CaseState.get_redaction_mode(fid)
		var opts: Array = field["options"] as Array
		for opt_v: Variant in opts:
			var opt := opt_v as Dictionary
			var omode: StringName = opt["mode"]
			if omode == cur_mode and _field_previews.has(fid):
				(_field_previews[fid] as Label).text = tr(String(opt["text_key"]))
			if _field_buttons.has(fid) and (_field_buttons[fid] as Dictionary).has(omode):
				var b: Button = (_field_buttons[fid] as Dictionary)[omode] as Button
				var selected: bool = omode == cur_mode
				b.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0) if selected else Color(0.72, 0.80, 0.86))
				var edge: Color = Color(0.851, 0.078, 0.110) if selected else Color(0.290, 0.412, 0.510)
				var bg: Color = Color(0.42, 0.05, 0.08, 0.96) if (selected and opt["lens"] == &"RED") else (Color(0.20, 0.34, 0.44, 0.96) if selected else Color(0.08, 0.14, 0.20, 0.94))
				b.add_theme_stylebox_override("normal", _flat_box(bg, edge, 2 if selected else 1))

	if _seal_btn != null:
		var already: bool = CaseState.get_flag_bool(&"case2_report_forged")
		_seal_btn.text = "Re-Leak Forged Report & Enter Bay ▶" if already else "Seal & Leak Forged Report ▶"
		_seal_btn.disabled = not (locked and plausible and not bait_tags.is_empty())

	desk_visual_changed.emit(clear_row, red_row, risk, locked)


func _build_ui() -> void:
	# Top-left status chip tucked under the 36px main HUD bar
	var chip_panel := PanelContainer.new()
	chip_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	chip_panel.offset_left = 18.0
	chip_panel.offset_top = 46.0
	chip_panel.offset_right = 680.0
	chip_panel.offset_bottom = 86.0
	chip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_panel.add_theme_stylebox_override("panel", _flat_box(Color(0.047, 0.082, 0.122, 0.92), Color(0.290, 0.412, 0.510), 1))
	add_child(chip_panel)

	_slot_chip = Label.new()
	_slot_chip.add_theme_font_size_override("font_size", 16)
	chip_panel.add_child(_slot_chip)

	# Bottom dock preserving the full 3D desk, rails, lenses, slot, and gauge in the top 68%
	var dock := PanelContainer.new()
	dock.anchor_left = 0.02
	dock.anchor_right = 0.98
	dock.anchor_top = 0.675
	dock.anchor_bottom = 0.985
	dock.add_theme_stylebox_override("panel", _flat_box(Color(0.043, 0.075, 0.114, 0.94), Color(0.290, 0.412, 0.510), 2))
	add_child(dock)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	dock.add_child(vbox)

	# Valve & navigation header
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 12)
	vbox.add_child(top_bar)

	_valve_label = Label.new()
	_valve_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_valve_label.add_theme_font_size_override("font_size", 19)
	top_bar.add_child(_valve_label)

	_bait_tags_label = Label.new()
	_bait_tags_label.add_theme_font_size_override("font_size", 15)
	_bait_tags_label.add_theme_color_override("font_color", Color(0.76, 0.84, 0.90))
	top_bar.add_child(_bait_tags_label)

	var term_btn := Button.new()
	term_btn.text = "Check Public Records [T]"
	term_btn.add_theme_font_size_override("font_size", 15)
	term_btn.pressed.connect(func() -> void:
		_play_sfx(&"play_ui_click")
		open_terminal_requested.emit()
	)
	top_bar.add_child(term_btn)

	var exit_btn := Button.new()
	exit_btn.text = "Leave Desk [Esc]"
	exit_btn.add_theme_font_size_override("font_size", 15)
	exit_btn.pressed.connect(func() -> void:
		_play_sfx(&"play_ui_click")
		exit_requested.emit()
	)
	top_bar.add_child(exit_btn)
	_first_focus_btn = exit_btn

	# Gate banner when Case 2 Private Ledger isn't locked yet
	_lock_banner = PanelContainer.new()
	_lock_banner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lock_banner.add_theme_stylebox_override("panel", _flat_box(Color(0.11, 0.05, 0.07, 0.95), Color(0.769, 0.047, 0.078), 2))
	vbox.add_child(_lock_banner)

	var lock_hbox := HBoxContainer.new()
	lock_hbox.add_theme_constant_override("separation", 16)
	_lock_banner.add_child(lock_hbox)

	var lock_lbl := Label.new()
	lock_lbl.text = "PRIVATE EVIDENCE LOCK REQUIRED: Review Case 2 Vault B-14 records [T] and verify both Private Truth batches in the Steel Desk Slot [Tab] before sliding redaction lenses."
	lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lock_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lock_hbox.add_child(lock_lbl)

	var open_led_btn := Button.new()
	open_led_btn.text = "Open Private Ledger [Tab] ▶"
	open_led_btn.pressed.connect(func() -> void:
		_play_sfx(&"play_ui_click")
		open_ledger_requested.emit()
	)
	lock_hbox.add_child(open_led_btn)

	# 3 manipulable Official Bureau Audit Report rows
	_fields_row = HBoxContainer.new()
	_fields_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fields_row.add_theme_constant_override("separation", 10)
	vbox.add_child(_fields_row)

	for field: Dictionary in Case2Database.get_redaction_fields():
		var fid: StringName = field["field_id"]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _flat_box(Color(0.065, 0.110, 0.160, 0.94), Color(0.24, 0.36, 0.46), 1))
		_fields_row.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var flbl := Label.new()
		flbl.text = tr(String(field["label_key"]))
		flbl.add_theme_font_size_override("font_size", 15)
		flbl.add_theme_color_override("font_color", Color(0.55, 0.72, 0.84))
		cv.add_child(flbl)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 4)
		cv.add_child(btn_row)

		var mode_map: Dictionary = {}
		for opt_v: Variant in (field["options"] as Array):
			var opt := opt_v as Dictionary
			var mode_id: StringName = opt["mode"]
			var btn := Button.new()
			btn.text = str(opt["short"])
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.add_theme_font_size_override("font_size", 14)
			var captured_fid: StringName = fid
			var captured_mode: StringName = mode_id
			var captured_lens: StringName = opt["lens"]
			btn.pressed.connect(func() -> void: _on_mode_selected(captured_fid, captured_mode, captured_lens))
			btn_row.add_child(btn)
			mode_map[mode_id] = btn
		_field_buttons[fid] = mode_map

		var prev := Label.new()
		prev.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prev.size_flags_vertical = Control.SIZE_EXPAND_FILL
		prev.add_theme_font_size_override("font_size", 15)
		prev.add_theme_color_override("font_color", Color(0.863, 0.890, 0.918))
		cv.add_child(prev)
		_field_previews[fid] = prev

	# Footer warning + Seal & Leak CTA
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	vbox.add_child(footer)

	_warning_label = Label.new()
	_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_warning_label.add_theme_font_size_override("font_size", 15)
	footer.add_child(_warning_label)

	_seal_btn = Button.new()
	_seal_btn.text = "Seal & Leak Forged Report ▶"
	_seal_btn.disabled = true
	_seal_btn.pressed.connect(_on_seal_pressed)
	footer.add_child(_seal_btn)


func _on_mode_selected(field_id: StringName, mode_id: StringName, lens_kind: StringName) -> void:
	CaseState.set_redaction_field(field_id, mode_id)
	if lens_kind != &"NONE":
		_play_sfx(&"play_glass_slide")
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_valve_tick", CaseState.plausibility_risk)
		if not CaseState.plausibility_ok:
			am.call("play_batch_reject")


func _on_seal_pressed() -> void:
	if CaseState.seal_case2_forged_report():
		_play_sfx(&"play_batch_lock")
		report_forged.emit(CaseState.active_bait_tags.duplicate())
	else:
		_play_sfx(&"play_batch_reject")


func _flat_box(bg: Color, edge: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	return sb


func _play_sfx(method_name: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method(String(method_name)):
		am.call(String(method_name))
