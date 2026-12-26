class_name HUDController
extends Control

signal action_requested(action_name: StringName)

var _room_label: Label
var _badge_label: Label
var _clue_count_label: Label
var _goal_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0
var _reticle: ColorRect
var _hint_bar: HBoxContainer
var _redaction_btn: Button
var _bar: Panel
var _top_row: HBoxContainer
var _facts_row: HBoxContainer
var _room_tag: Panel
var _bay_title: Label
var _bay_meter: WarrantMeter
var _bay_meter_label: Label
var _bay_row: HBoxContainer
var _bay_strip: PanelContainer
var _is_prompt_covered: bool = false
var _prompt_clue: StringName = &""
var _own_goal: String = ""                  # a goal for a place of its own, like the fencing club

const BAR_HEIGHT: float = 42.0
const BAY_BAR_HEIGHT: float = 66.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	_connect_signals()
	_refresh_integrity(CaseState.integrity, CaseState.MAX_INTEGRITY)
	_refresh_clue_count()
	_refresh_case_buttons()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func _connect_signals() -> void:
	CaseState.integrity_changed.connect(_refresh_integrity)
	CaseState.clue_discovered.connect(_on_clue_discovered)
	CaseState.case_changed.connect(func(_n: int) -> void:
		_refresh_clue_count()
		_refresh_case_buttons()
	)
	CaseState.bait_tags_updated.connect(_refresh_case_buttons)
	CaseState.phase_changed.connect(func(_p: StringName) -> void: _refresh_case_buttons())
	CaseState.batch_locked.connect(func(_id: StringName) -> void: _refresh_goal())
	CaseState.toast_posted.connect(show_toast)


func show_toast(message: String, is_alert: bool = false) -> void:
	if _toast_panel == null or _toast_label == null:
		return
	_toast_label.text = message
	_toast_label.add_theme_color_override("font_color", Color(0.96, 0.28, 0.30) if is_alert else Color(0.863, 0.890, 0.918))
	_toast_panel.visible = true
	_toast_timer = 3.4


func set_mode(in_interrogation: bool, title_text: String, in_redaction: bool = false) -> void:
	if _room_label != null:
		_room_label.text = title_text
	if _badge_label != null:
		_badge_label.text = "304"
	if _reticle != null:
		_reticle.visible = (not in_interrogation) and (not in_redaction)
	_set_bay_layout(in_interrogation, title_text)
	if (in_interrogation or in_redaction) and _prompt_panel != null:
		_prompt_panel.visible = false
	_goal_label.visible = not in_interrogation
	_refresh_goal()


## Another place has its own goal, and it is not Office 304. "" = the normal goal and the room tag are back.
func set_own_goal(goal: String) -> void:
	_own_goal = goal
	_room_tag.visible = goal == "" and _top_row.visible
	_refresh_goal()


## The player walks into another room.
func show_place(place: String) -> void:
	if _room_label != null and _room_label.text != place:
		_room_label.text = place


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
	_bay_meter_label.visible = in_bay
	_bay_title.text = title_text
	var home: HBoxContainer = _bay_row if in_bay else _top_row
	if _hint_bar.get_parent() != home:
		_hint_bar.reparent(home, false)
		home.move_child(_hint_bar, 0)
		_facts_row.reparent(home, false)
		home.move_child(_facts_row, 1 if in_bay else 2)
	_bay_strip.visible = in_bay


func set_inspect_prompt(clue_id: StringName, prompt_key: StringName) -> void:
	if _prompt_panel == null or _prompt_label == null:
		return
	_prompt_clue = clue_id
	if clue_id == &"":
		_prompt_panel.visible = false
		return
	_prompt_panel.visible = not _is_prompt_covered
	var done_tag: String = " ✓" if CaseState.has_clue(clue_id) else ""
	_prompt_label.text = "[E] %s%s" % [tr(String(prompt_key)), done_tag]


## While a typed key line says the same thing, the normal line waits.
func cover_prompt(is_covered: bool) -> void:
	if is_covered == _is_prompt_covered:
		return
	_is_prompt_covered = is_covered
	_prompt_panel.visible = not is_covered and _prompt_clue != &"" and _reticle.visible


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
	_add_bar_btn(_hint_bar, "[Tab] Case book", &"ledger")
	_add_bar_btn(_hint_bar, "[I] Interview", &"interrogation")
	_redaction_btn = _add_bar_btn(_hint_bar, "[R] Desk", &"redaction")
	_redaction_btn.visible = false

	_room_label = _bar_label("CITY HALL, OFFICE 304")
	_room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_label.clip_text = true
	top_row.add_child(_room_label)

	_clue_count_label = _bar_label("Clues 6/15")
	_facts_row = HBoxContainer.new()
	_facts_row.add_theme_constant_override("separation", 16)
	_facts_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(_facts_row)
	_facts_row.add_child(_clue_count_label)
	# What to do next, one short line under the bar
	_goal_label = Label.new()
	_goal_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_goal_label.offset_left = 22.0
	_goal_label.offset_top = 56.0
	_goal_label.add_theme_font_size_override("font_size", 24)
	_goal_label.add_theme_color_override("font_color", Color(0.863, 0.890, 0.918))
	_goal_label.add_theme_color_override("font_shadow_color", Color(0.024, 0.040, 0.058, 0.9))
	_goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_goal_label)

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
	_badge_label = Label.new()
	_badge_label.text = "304"
	_badge_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_badge_label.offset_bottom = -12.0
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge_label.add_theme_color_override("font_color", Color(0.906, 0.933, 0.953))
	_badge_label.add_theme_font_size_override("font_size", 40)
	tag.add_child(_badge_label)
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
	_bay_meter_label = _bar_label("Mistakes left")
	_bay_meter_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_bay_meter_label.offset_left = -700.0
	_bay_meter_label.offset_right = -536.0
	_bay_meter_label.offset_bottom = BAY_BAR_HEIGHT - 2.0
	_bay_meter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bay_meter_label.add_theme_font_size_override("font_size", 19)
	_bay_meter_label.visible = false
	add_child(_bay_meter_label)
	# The keys at the bottom lie on a dark strip, so you can read them when white paper lies behind them
	_bay_strip = PanelContainer.new()
	_bay_strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bay_strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bay_strip.offset_left = 20.0
	_bay_strip.offset_bottom = -18.0
	_bay_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip_box := _flat_box(Color(0.047, 0.082, 0.122, 0.86), Color(0.247, 0.361, 0.455), 1, 1, 1, 1, 3)
	strip_box.content_margin_left = 4.0
	strip_box.content_margin_right = 14.0
	_bay_strip.add_theme_stylebox_override("panel", strip_box)
	_bay_strip.visible = false
	add_child(_bay_strip)
	_bay_row = HBoxContainer.new()
	_bay_row.add_theme_constant_override("separation", 20)
	_bay_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bay_strip.add_child(_bay_row)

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
	_prompt_panel.offset_left = -280.0
	_prompt_panel.offset_top = -96.0
	_prompt_panel.offset_right = 280.0
	_prompt_panel.offset_bottom = -40.0
	_prompt_panel.visible = false
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt_label)

	# Transient notification toast (hidden at startup so Target 1 frame stays untouched)
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast_panel.offset_top = 76.0
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var toast_box := _flat_box(Color(0.043, 0.075, 0.114, 0.94), Color(0.769, 0.047, 0.078), 1, 1, 1, 2, 4)
	toast_box.set_content_margin_all(8.0)
	toast_box.content_margin_left = 18.0
	toast_box.content_margin_right = 18.0
	_toast_panel.add_theme_stylebox_override("panel", toast_box)
	add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.add_theme_font_size_override("font_size", 20)
	_toast_panel.add_child(_toast_label)


func _bar_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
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


func _add_bar_btn(parent: HBoxContainer, label_text: String, action_name: StringName) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color(0.690, 0.773, 0.831))
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var on: bool = state != "normal"
		var sb: StyleBoxFlat = _flat_box(Color(0.165, 0.255, 0.341, 0.55 if on else 0.0), Color(0.769, 0.047, 0.078, 1.0 if on else 0.0), 0, 0, 0, 2)
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		btn.add_theme_stylebox_override(state, sb)
	btn.pressed.connect(func() -> void: action_requested.emit(action_name))
	parent.add_child(btn)
	return btn


func _refresh_case_buttons() -> void:
	if _redaction_btn != null:
		_redaction_btn.visible = CaseState.active_case == 2 or CaseState.get_flag_bool(&"case1_leak_exposed")
	_refresh_goal()


func _refresh_goal() -> void:
	if _goal_label != null:
		_goal_label.text = CaseState.get_phase_objective() if _own_goal == "" else _own_goal


func _on_clue_discovered(clue_id: StringName) -> void:
	_refresh_clue_count()
	_refresh_goal()
	if CaseState.active_case == 1 and not String(clue_id).begins_with("C2-"):
		show_toast("New clue: %s" % CaseState.get_clue_title(clue_id))


func _refresh_clue_count() -> void:
	if _clue_count_label == null:
		return
	if CaseState.active_case == 2:
		_clue_count_label.text = "Clues %d/8" % CaseState.get_discovered_clues_for_case(2).size()
	else:
		_clue_count_label.text = "Clues %d/15" % CaseState.count_case1_discovered()


func _refresh_integrity(current: int, max_value: int) -> void:
	if _bay_meter != null:
		_bay_meter.set_value(current, max_value)
