class_name OvernightSequenceModal
extends Control

## Atmospheric narrative interstitial for overnight Review Board outbox leaks:
## - Case 1: Wed 22:14 Honest Report sealed -> Thu 02:41 scanner blinks twice -> Thu 08:05 Ambush
## - Case 2: Thu 22:00 Forged Report sealed -> Thu 22:30 mole copies bait -> Thu 23:36 B-14 latch click -> Fri 08:10 Trap Bay

signal sequence_finished(target_encounter: StringName)

var _beats: Array[Dictionary] = []
var _index: int = 0
var _target_encounter: StringName = &"ambush"
var _stamp_label: Label
var _headline_label: Label
var _body_label: Label
var _progress_label: Label
var _next_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func focus_primary() -> void:
	if _next_btn != null:
		_next_btn.grab_focus()


func play_case1_overnight_leak() -> void:
	_target_encounter = &"ambush"
	_beats = [
		{
			"stamp": "WED 22:14 — INTERNAL AFFAIRS OUTBOX (FLOOR 2)",
			"headline": "OFFICIAL AUDIT REPORT #IA-09-304 SEALED",
			"body": "You seal your unredacted findings into the Review Board pneumatic outbox:\ncrushed-limestone grit under the visitor's chair, the 98 cm credenza trace,\nReyes's forty-two photocopied union pages, and Work Order #304-L.",
			"sfx": &"play_batch_lock",
		},
		{
			"stamp": "THU 02:41 — EAST CORRIDOR FLUTED GLASS PARTITION",
			"headline": "OUTBOX SCANNER BLINKS TWICE...",
			"body": "The Annex is officially empty. Behind the ribbed privacy glass of the Review Board\noutbox room, a tall silhouette pauses beside the tray. Two muted relay chimes.\nThen footsteps fading toward the stairwell.",
			"sfx": &"play_scanner_blink",
		},
		{
			"stamp": "THU 08:05 — EMERGENCY GLASS BAY SUMMONS",
			"headline": "DEPUTY DIRECTOR MARSH DEMANDS IMMEDIATE HEARING",
			"body": "Before the arrest warrant can clear Intake, Corinne Marsh enters Glass Bay 1\nwith an Administrative Dismissal Notice already countersigned.",
			"sfx": &"play_glass_slide",
		},
	]
	_index = 0
	_show_current_beat()


func play_case2_overnight_bait(bait_tags: Dictionary) -> void:
	_target_encounter = &"case2_trap"
	var planted_lines: PackedStringArray = PackedStringArray()
	if bait_tags.has(&"bait_key"):
		planted_lines.append("• Key Status: %s" % String(bait_tags[&"bait_key"]))
	if bait_tags.has(&"bait_time_window"):
		planted_lines.append("• Surveillance Window: %s" % String(bait_tags[&"bait_time_window"]))
	if bait_tags.has(&"bait_witness_lead"):
		planted_lines.append("• Witness Lead: %s" % String(bait_tags[&"bait_witness_lead"]))
	var summary_txt: String = "\n".join(planted_lines)
	_beats = [
		{
			"stamp": "THU 22:00 — REVIEW BOARD OUTBOX (CONTROLLED LEAK)",
			"headline": "FORGED PUBLIC REPORT TRANSMITTED — TRUTH SLIP LOCKED",
			"body": "Your Private Truth stays locked inside the steel desk slot.\nActive bait tags fed into the compromised outbox:\n" + summary_txt,
			"sfx": &"play_batch_lock",
		},
		{
			"stamp": "THU 22:30 — OUTBOX PHOTOCOPY LOG",
			"headline": "THE MOLE TAKES THE BAIT",
			"body": "Right on schedule, the outbox scanner blinks twice at 22:30.\nPlausibility Valve held clean — the Review Board mole forwards your forged\nreport straight to Corinne Marsh before 23:15.",
			"sfx": &"play_scanner_blink",
		},
		{
			"stamp": "THU 23:36 — SUB-BASEMENT VAULT ANNEX (GUARD HANDOVER)",
			"headline": "LOCKER B-14 INNER LATCH ENGAGED",
			"body": "Six minutes into the 23:30 Night Watch rotation, Locker B-14's weight shelf drops\nby 142 grams. The invisible UV audit powder brushed onto the inner latch at 18:10\nis disturbed. Now spring the 3-way trap in the Glass Bay.",
			"sfx": &"play_glass_slide",
		},
	]
	_index = 0
	_show_current_beat()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.024, 0.040, 0.058, 0.94)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(860.0, 390.0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	_stamp_label = Label.new()
	_stamp_label.add_theme_font_size_override("font_size", 18)
	_stamp_label.add_theme_color_override("font_color", Color(0.851, 0.078, 0.110))
	vbox.add_child(_stamp_label)

	_headline_label = Label.new()
	_headline_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_headline_label.add_theme_font_size_override("font_size", 28)
	_headline_label.add_theme_color_override("font_color", Color(0.906, 0.933, 0.953))
	vbox.add_child(_headline_label)

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.add_theme_font_size_override("font_size", 20)
	_body_label.add_theme_color_override("font_color", Color(0.76, 0.83, 0.88))
	vbox.add_child(_body_label)

	var footer := HBoxContainer.new()
	vbox.add_child(footer)

	_progress_label = Label.new()
	_progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_label.add_theme_color_override("font_color", Color(0.47, 0.62, 0.72))
	footer.add_child(_progress_label)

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
	_progress_label.text = "OVERNIGHT LOG  %d / %d" % [_index + 1, _beats.size()]
	_next_btn.text = "Enter Glass Bay ▶" if _index == _beats.size() - 1 else "Continue ▶"
	var sfx: StringName = b.get("sfx", &"")
	if sfx != &"":
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method(String(sfx)):
			am.call(String(sfx))
	focus_primary()


func _on_next_pressed() -> void:
	_index += 1
	if _index >= _beats.size():
		ScreenStack.pop_screen()
		sequence_finished.emit(_target_encounter)
	else:
		_show_current_beat()
