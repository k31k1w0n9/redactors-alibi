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
var _hint_bar: HBoxContainer
var _bar: Panel
var _top_row: HBoxContainer
var _facts_row: HBoxContainer
var _room_tag: Panel
var _bay_title: Label
var _bay_meter: WarrantMeter
var _bay_row: HBoxContainer

const BAR_HEIGHT: float = 36.0
const BAY_BAR_HEIGHT: float = 66.0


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
	_set_bay_layout(in_interrogation, title_text)
	if in_interrogation and _prompt_panel != null:
		_prompt_panel.visible = false


## Interview: taller bar with the title on the left and the cracked warrant bar on the right (target picture 3).
## The shortcut buttons and the two counters move to the bottom left corner, they keep working.
func _set_bay_layout(in_bay: bool, title_text: String) -> void:
	if _bar == null:
		return
	_bar.offset_bottom = BAY_BAR_HEIGHT if in_bay else BAR_HEIGHT
	_top_row.visible = not in_bay
	_room_tag.visible = not in_bay
	_bay_title.visible = in_bay
	_bay_meter.visible = in_bay
	_bay_title.text = title_text.replace("GLASS BAY", "INTERROGATION")
	var home: HBoxContainer = _bay_row if in_bay else _top_row
	if _hint_bar.get_parent() != home:
		_hint_bar.reparent(home, false)
		home.move_child(_hint_bar, 0)
		_facts_row.reparent(home, false)
		home.move_child(_facts_row, 1 if in_bay else 2)
	_bay_row.visible = in_bay


func set_inspect_prompt(clue_id: StringName, prompt_key: StringName) -> void:
	if _prompt_panel == null or _prompt_label == null:
		return
	if clue_id == &"":
		_prompt_panel.visible = false
		return
	_prompt_panel.visible = true
	_prompt_label.text = "[E] %s (%s)" % [tr(String(prompt_key)), String(clue_id)]


func _build_ui() -> void:
	# Slim top bar with a hairline under it: shortcuts left, case facts right, room tag hanging at the far right
	_bar = Panel.new()
	var bar: Panel = _bar
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = BAR_HEIGHT
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", _flat_box(Color(0.047, 0.082, 0.122, 0.92), Color(0.247, 0.361, 0.455), 0, 0, 0, 2))
	add_child(bar)

	_top_row = HBoxContainer.new()
	var top_row: HBoxContainer = _top_row
	top_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_row.offset_left = 14.0
	top_row.offset_right = -156.0
	top_row.offset_bottom = BAR_HEIGHT - 2.0
	top_row.add_theme_constant_override("separation", 16)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_row)

	_hint_bar = HBoxContainer.new()
	_hint_bar.add_theme_constant_override("separation", 4)
	_hint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(_hint_bar)
	_add_bar_btn(_hint_bar, "[B] Board", &"board")
	_add_bar_btn(_hint_bar, "[Tab] Ledger", &"ledger")
	_add_bar_btn(_hint_bar, "[T] Terminal", &"terminal")
	_add_bar_btn(_hint_bar, "[I] Glass Bay", &"interrogation")
	_add_bar_btn(_hint_bar, "[F8] Breach", &"breach")

	_room_label = _bar_label("OFFICE 304 — DISTRICT 4 ANNEX")
	_room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_label.clip_text = true
	top_row.add_child(_room_label)

	_clue_count_label = _bar_label("CLUES: 6 / 15")
	_facts_row = HBoxContainer.new()
	_facts_row.add_theme_constant_override("separation", 16)
	_facts_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(_facts_row)
	_facts_row.add_child(_clue_count_label)
	_clarity_label = _bar_label("OPTICAL CLARITY: 0%")
	_facts_row.add_child(_clarity_label)
	_integrity_label = _bar_label("WARRANT 4/4")
	top_row.add_child(_integrity_label)

	var seg_row := HBoxContainer.new()
	seg_row.add_theme_constant_override("separation", 3)
	seg_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seg_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(seg_row)
	for i: int in range(CaseState.MAX_INTEGRITY):
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(18.0, 10.0)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seg.color = Color(0.3882, 0.5333, 0.6392)
		seg_row.add_child(seg)
		_integrity_segments.append(seg)

	# Room tag: 304 over a crimson line
	_room_tag = Panel.new()
	var tag: Panel = _room_tag
	tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tag.offset_left = -140.0
	tag.offset_right = -28.0
	tag.offset_bottom = 78.0
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel", _flat_box(Color(0.063, 0.106, 0.153, 0.96), Color(0.290, 0.412, 0.510), 2, 2, 0, 2, 5))
	add_child(tag)
	var badge := Label.new()
	badge.text = "304"
	badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge.offset_bottom = -12.0
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_color_override("font_color", Color(0.906, 0.933, 0.953))
	badge.add_theme_font_size_override("font_size", 40)
	tag.add_child(badge)
	var line := ColorRect.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_left = 18.0
	line.offset_right = -18.0
	line.offset_top = -17.0
	line.offset_bottom = -14.0
	line.color = Color(0.769, 0.047, 0.078)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(line)

	# Interview layout, hidden in the office
	var narrow := FontVariation.new()
	narrow.base_font = ThemeDB.fallback_font
	narrow.variation_transform = Transform2D(Vector2(0.88, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
	narrow.spacing_glyph = -2
	_bay_title = Label.new()
	_bay_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_bay_title.offset_left = 28.0
	_bay_title.offset_right = 1000.0
	_bay_title.offset_bottom = BAY_BAR_HEIGHT - 2.0
	_bay_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bay_title.add_theme_font_override("font", narrow)
	_bay_title.add_theme_font_size_override("font_size", 29)
	_bay_title.add_theme_color_override("font_color", Color(0.863, 0.890, 0.918))
	_bay_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bay_title.visible = false
	add_child(_bay_title)
	_bay_meter = WarrantMeter.new()
	_bay_meter.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_bay_meter.offset_left = -522.0
	_bay_meter.offset_right = -222.0
	_bay_meter.offset_top = 15.0
	_bay_meter.offset_bottom = 49.0
	_bay_meter.visible = false
	add_child(_bay_meter)
	_bay_row = HBoxContainer.new()
	_bay_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bay_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bay_row.offset_left = 20.0
	_bay_row.offset_bottom = -18.0
	_bay_row.add_theme_constant_override("separation", 20)
	_bay_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bay_row.modulate = Color(1, 1, 1, 0.75)
	_bay_row.visible = false
	add_child(_bay_row)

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
	_prompt_panel.offset_top = -96.0
	_prompt_panel.offset_right = 260.0
	_prompt_panel.offset_bottom = -40.0
	_prompt_panel.visible = false
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt_label)


func _bar_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.690, 0.773, 0.831))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _flat_box(bg: Color, border: Color, left: int, right: int, top: int, bottom: int, radius: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = left
	sb.border_width_right = right
	sb.border_width_top = top
	sb.border_width_bottom = bottom
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	return sb


func _add_bar_btn(parent: HBoxContainer, label_text: String, action_name: StringName) -> void:
	var btn := Button.new()
	btn.text = label_text
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color(0.690, 0.773, 0.831))
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var on: bool = state != "normal"
		var sb: StyleBoxFlat = _flat_box(Color(0.165, 0.255, 0.341, 0.55 if on else 0.0), Color(0.769, 0.047, 0.078, 1.0 if on else 0.0), 0, 0, 0, 2)
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		btn.add_theme_stylebox_override(state, sb)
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
	if _bay_meter != null:
		_bay_meter.set_value(current, max_value)
	if _integrity_label != null:
		_integrity_label.text = "WARRANT %d/%d" % [current, max_value]
	for i: int in range(_integrity_segments.size()):
		if i < current:
			_integrity_segments[i].color = Color(0.3882, 0.5333, 0.6392) # Icy-slate intact
		else:
			_integrity_segments[i].color = Color(0.7686, 0.0471, 0.0784) # Vivid crimson fractured
