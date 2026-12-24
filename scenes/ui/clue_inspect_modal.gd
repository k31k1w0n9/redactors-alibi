class_name ClueInspectModal
extends Control

var _title_label: Label
var _meta_label: Label
var _summary_label: Label
var _links_label: Label
var _close_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func show_clue(clue: ClueResource) -> void:
	if clue == null:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_paper_rustle")
	_title_label.text = tr(String(clue.title_key))
	var kind_str: String = "PHYSICAL"
	match clue.kind:
		ClueResource.Kind.DIGITAL:
			kind_str = "DIGITAL"
		ClueResource.Kind.PAPER:
			kind_str = "PAPER"
		ClueResource.Kind.TESTIMONY:
			kind_str = "TESTIMONY"
	var scope_str: String = "PUBLIC RECORD [PUB]" if clue.is_public_known else "PRIVATE FINDING [PRV]"
	_meta_label.text = "ID: %s   |   TYPE: %s   |   ZONE: %s   |   %s" % [String(clue.clue_id), kind_str, String(clue.zone_id), scope_str]
	_summary_label.text = tr(String(clue.summary_key))
	var link_strs: PackedStringArray = PackedStringArray()
	for lid: StringName in clue.linked_ids:
		link_strs.append(String(lid))
	_links_label.text = "Cross-referenced records: %s" % (", ".join(link_strs) if not link_strs.is_empty() else "None")


func focus_primary() -> void:
	if _close_btn != null:
		_close_btn.grab_focus()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0392, 0.0588, 0.0784, 0.68)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760.0, 320.0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 24)
	_title_label.add_theme_color_override("font_color", Color(0.8627, 0.8902, 0.9176))
	vbox.add_child(_title_label)

	_meta_label = Label.new()
	_meta_label.add_theme_color_override("font_color", Color(0.3882, 0.5333, 0.6392))
	vbox.add_child(_meta_label)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_summary_label)

	_links_label = Label.new()
	_links_label.add_theme_color_override("font_color", Color(0.7686, 0.0471, 0.0784))
	vbox.add_child(_links_label)

	_close_btn = Button.new()
	_close_btn.text = "Close & Record Clue"
	_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close_btn.pressed.connect(func() -> void: ScreenStack.pop_screen())
	vbox.add_child(_close_btn)
