class_name OvernightSequenceModal
extends Control

## Story cards between the playable parts (texts: data/story_beats.gd).
## [Esc] or "Skip" goes straight to what comes after the story.

signal sequence_finished(target_encounter: StringName)

var _beats: Array[Dictionary] = []
var _index: int = 0
var _target_encounter: StringName = &"ambush"
var _stamp_label: Label
var _headline_label: Label
var _body_label: Label
var _progress_label: Label
var _next_btn: Button
var _skip_btn: Button
var _last_button: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func focus_primary() -> void:
	if _next_btn != null:
		_next_btn.grab_focus()


func play_case1_opening() -> void:
	play(StoryBeats.case1_opening(), &"office", "Look around")


func play_case1_overnight_leak() -> void:
	play(StoryBeats.case1_night(), &"ambush", "Go in")


func play_case2_opening() -> void:
	play(StoryBeats.case2_opening(), &"case2_desk", "Go to your desk")


func play_case2_overnight_bait(changed_lines: PackedStringArray) -> void:
	play(StoryBeats.case2_night(changed_lines), &"case2_trap", "Question Marsh")


func play_case2_ending() -> void:
	play(StoryBeats.case2_ending(), &"case2_end", "The end")


func play(beats: Array[Dictionary], target: StringName, last_button: String) -> void:
	_beats = beats
	_target_encounter = target
	_last_button = last_button
	_index = 0
	_show_current_beat()


func skip() -> void:
	_finish()


func _finish() -> void:
	ScreenStack.pop_screen()
	sequence_finished.emit(_target_encounter)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.024, 0.040, 0.058, 0.80)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(900.0, 340.0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	_stamp_label = Label.new()
	_stamp_label.add_theme_font_size_override("font_size", 20)
	_stamp_label.add_theme_color_override("font_color", Color(0.851, 0.078, 0.110))
	vbox.add_child(_stamp_label)

	_headline_label = Label.new()
	_headline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_headline_label.add_theme_font_size_override("font_size", 38)
	_headline_label.add_theme_color_override("font_color", Color(0.906, 0.933, 0.953))
	vbox.add_child(_headline_label)

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.add_theme_font_size_override("font_size", 26)
	_body_label.add_theme_color_override("font_color", Color(0.76, 0.83, 0.88))
	vbox.add_child(_body_label)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	vbox.add_child(footer)

	_progress_label = Label.new()
	_progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_label.add_theme_color_override("font_color", Color(0.47, 0.62, 0.72))
	footer.add_child(_progress_label)

	_skip_btn = Button.new()
	_skip_btn.text = "Skip [Esc]"
	_skip_btn.pressed.connect(skip)
	footer.add_child(_skip_btn)

	_next_btn = Button.new()
	_next_btn.text = "Continue ▶"
	_next_btn.pressed.connect(_on_next_pressed)
	footer.add_child(_next_btn)


func _show_current_beat() -> void:
	if _index < 0 or _index >= _beats.size():
		return
	var b: Dictionary = _beats[_index]
	_stamp_label.text = str(b.get("stamp", ""))
	_headline_label.text = str(b.get("headline", ""))
	_body_label.text = str(b.get("body", ""))
	_progress_label.text = "%d / %d" % [_index + 1, _beats.size()]
	var is_last: bool = _index == _beats.size() - 1
	_next_btn.text = (_last_button if is_last else "Continue") + " ▶"
	_skip_btn.visible = not is_last
	var sfx: StringName = b.get("sfx", &"")
	if sfx != &"":
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method(String(sfx)):
			am.call(String(sfx))
	focus_primary()


func _on_next_pressed() -> void:
	_index += 1
	if _index >= _beats.size():
		_finish()
	else:
		_show_current_beat()
