class_name PauseMenuModal
extends Control

## Bureau Audit Control Menu (Pause / Save / Load / Case Select / Accessibility / Audio).

signal case1_restart_requested()
signal case2_start_requested()
signal state_loaded()

var _objective_label: Label
var _status_label: Label
var _load_btn: Button
var _resume_btn: Button
var _clarity_slider: HSlider
var _vol_slider: HSlider
var _mute_btn: CheckButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	visibility_changed.connect(_on_visibility_changed)


func focus_primary() -> void:
	if _resume_btn != null:
		_resume_btn.grab_focus()


func _on_visibility_changed() -> void:
	if visible:
		refresh_status()


func refresh_status() -> void:
	if _objective_label != null:
		_objective_label.text = "CURRENT ASSIGNMENT: %s" % CaseState.get_phase_objective()
	if _load_btn != null:
		_load_btn.disabled = not CaseState.has_save()
	if _clarity_slider != null:
		_clarity_slider.value = CaseState.optical_clarity
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		if _vol_slider != null:
			_vol_slider.value = float(am.get("master_volume"))
		if _mute_btn != null:
			_mute_btn.button_pressed = bool(am.get("muted"))


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.024, 0.040, 0.058, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760.0, 520.0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "THE REDACTOR'S ALIBI — AUDITOR CASE CONTROL (#IA-09)"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.906, 0.933, 0.953))
	vbox.add_child(title)

	_objective_label = Label.new()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_color_override("font_color", Color(0.47, 0.68, 0.80))
	vbox.add_child(_objective_label)

	# Primary actions
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 12)
	vbox.add_child(row1)

	_resume_btn = Button.new()
	_resume_btn.text = "Resume [Esc]"
	_resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resume_btn.pressed.connect(func() -> void:
		_play_click()
		ScreenStack.pop_screen()
	)
	row1.add_child(_resume_btn)

	var save_btn := Button.new()
	save_btn.text = "Save Investigation"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.pressed.connect(_on_save_pressed)
	row1.add_child(save_btn)

	_load_btn = Button.new()
	_load_btn.text = "Load Saved Case"
	_load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_load_btn.pressed.connect(_on_load_pressed)
	row1.add_child(_load_btn)

	# Case Select / Restart
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	vbox.add_child(row2)

	var c1_btn := Button.new()
	c1_btn.text = "Restart Case 1: Office 304"
	c1_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c1_btn.pressed.connect(func() -> void:
		_play_click()
		ScreenStack.pop_screen()
		case1_restart_requested.emit()
	)
	row2.add_child(c1_btn)

	var c2_btn := Button.new()
	c2_btn.text = "Play Case 2: The Voucher Vault (Redaction Desk)"
	c2_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2_btn.pressed.connect(func() -> void:
		_play_click()
		ScreenStack.pop_screen()
		case2_start_requested.emit()
	)
	row2.add_child(c2_btn)

	# Accessibility & Audio Settings
	var clarity_row := HBoxContainer.new()
	clarity_row.add_theme_constant_override("separation", 12)
	vbox.add_child(clarity_row)
	var clarity_lbl := Label.new()
	clarity_lbl.text = "Optical Clarity (Glass Rib Softening):"
	clarity_lbl.custom_minimum_size = Vector2(310.0, 0.0)
	clarity_row.add_child(clarity_lbl)
	_clarity_slider = HSlider.new()
	_clarity_slider.min_value = 0.0
	_clarity_slider.max_value = 1.0
	_clarity_slider.step = 0.05
	_clarity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clarity_slider.value_changed.connect(func(v: float) -> void: CaseState.set_optical_clarity(v))
	clarity_row.add_child(_clarity_slider)

	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 12)
	vbox.add_child(vol_row)
	var vol_lbl := Label.new()
	vol_lbl.text = "Foley Audio Volume:"
	vol_lbl.custom_minimum_size = Vector2(310.0, 0.0)
	vol_row.add_child(vol_lbl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(func(v: float) -> void:
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			am.call("set_master_volume", v)
	)
	vol_row.add_child(_vol_slider)

	_mute_btn = CheckButton.new()
	_mute_btn.text = "Mute"
	_mute_btn.toggled.connect(func(on: bool) -> void:
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			am.call("set_muted", on)
	)
	vol_row.add_child(_mute_btn)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.add_theme_color_override("font_color", Color(0.55, 0.80, 0.88))
	vbox.add_child(_status_label)

	var controls := Label.new()
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_theme_font_size_override("font_size", 15)
	controls.add_theme_color_override("font_color", Color(0.62, 0.72, 0.80))
	controls.text = "CONTROLS:  WASD Walk · Mouse Look · E / LMB Inspect Clue · B Deduction Board · Tab Private Ledger · T Audit Terminal · I Glass Bay · R Case 2 Redaction Desk · F3 FPS · F5 High/Low Quality · F8 Breach Preview · F11 Fullscreen"
	vbox.add_child(controls)


func _on_save_pressed() -> void:
	var ok: bool = CaseState.save_to_disk()
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_batch_lock" if ok else "play_batch_reject")
	_status_label.text = "✓ Investigation saved cleanly." if ok else "⊘ Failed to write save file."
	refresh_status()


func _on_load_pressed() -> void:
	var ok: bool = CaseState.load_from_disk()
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_batch_lock" if ok else "play_batch_reject")
	if ok:
		_status_label.text = "✓ Saved investigation restored."
		ScreenStack.pop_screen()
		state_loaded.emit()
	else:
		_status_label.text = "⊘ No valid save file found."


func _play_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_ui_click")
