class_name DeductionBoardModal
extends Control

## The board [B]: every clue is a photo pinned to a dark board, and the player joins photos with red strings.
## Drag from one photo to another, or click one and then the other. The small ✕ on a string cuts it.
## The strings hang in front of the photos but behind the name strips, so every name stays readable.
## Links live in CaseState (undo, redo, saved games).
## A right string turns bright, carries a ✓ and gives one short hint for the case book (see BoardHints).
## A wrong string costs nothing and stays dull. Only a few of them fit, so nobody joins everything with everything.

const HINT: String = "Drag from photo to photo. A right pair gives a hint."
const BOARD := Rect2(40.0, 84.0, 1840.0, 956.0)
const NOTE := Rect2(1452.0, 132.0, 390.0, 860.0)
const DRAG_START: float = 10.0
const MAX_LOOSE_STRINGS: int = 5
const WHITE := Color(0.93, 0.945, 0.96)

var _stage: Control
var _card_layer: Control
var _string_layer: _Strings
var _name_layer: Control
var _pin_layer: Control
var _cut_layer: Control
var _status_label: Label
var _zone_label: Label
var _detail_photo: TextureRect
var _detail_title: Label
var _detail_meta: Label
var _detail_body: Label
var _hint_box: VBoxContainer # the hint of the newest right string, low on the paper
var _hint_caption: Label
var _hint_label: Label
var _undo_btn: Button
var _redo_btn: Button
var _close_btn: Button
var _clues: Array[ClueResource] = []
var _clue_lookup: Dictionary[StringName, ClueResource] = {}
var _card_buttons: Dictionary[StringName, Button] = {}
var _name_labels: Dictionary[StringName, Label] = {}
var _pins: Dictionary[StringName, Vector2] = {}
var _selected_clue: StringName = &""
var _held_clue: StringName = &"" # the mouse went down on this photo
var _press_point: Vector2 = Vector2.ZERO
var _is_dragging: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	CaseState.clue_discovered.connect(func(_id: StringName) -> void: _refresh_case_clues())
	CaseState.board_links_changed.connect(_refresh_links)
	CaseState.case_changed.connect(func(_num: int) -> void: _refresh_case_clues())
	visibility_changed.connect(_let_go)
	resized.connect(func() -> void: PaperLook.fit_stage(_stage, size))
	PaperLook.fit_stage(_stage, size)
	_refresh_case_clues()


func focus_primary() -> void:
	if _close_btn != null:
		_close_btn.grab_focus()


## The small ✕ buttons, one for each string.
func get_cut_buttons() -> Array[Control]:
	var out: Array[Control] = []
	for n: Node in _cut_layer.get_children():
		if not n.is_queued_for_deletion():
			out.append(n as Control)
	return out


# --- building ----------------------------------------------------------------------------------------------

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0157, 0.0275, 0.0431, 0.97)
	add_child(dim)

	_stage = Control.new()
	add_child(_stage)

	var header := HBoxContainer.new()
	header.position = Vector2(BOARD.position.x + 8.0, 22.0)
	header.size = Vector2(BOARD.size.x - 16.0, 48.0)
	header.add_theme_constant_override("separation", 14)
	_stage.add_child(header)
	var title := PaperLook.label("Your board", 30, Color(0.90, 0.925, 0.95))
	header.add_child(title)
	_status_label = PaperLook.label(HINT, 22, Color(0.56, 0.69, 0.79))
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_status_label)
	_zone_label = PaperLook.label("", 22, Color(0.690, 0.773, 0.831))
	header.add_child(_zone_label)
	_undo_btn = _header_button(header, "↶ Undo", _on_undo_pressed)
	_redo_btn = _header_button(header, "↷ Redo", _on_redo_pressed)
	_close_btn = _header_button(header, "Close [Esc]", func() -> void:
		_play_click()
		ScreenStack.pop_screen()
	)

	var board := _BoardArt.new()
	board.size = PaperLook.STAGE
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(board)

	_card_layer = _new_layer(Control.new())
	_string_layer = _new_layer(_Strings.new()) as _Strings
	_name_layer = _new_layer(Control.new())
	_pin_layer = _new_layer(Control.new())
	_cut_layer = _new_layer(Control.new())
	_build_note()


func _header_button(header: HBoxContainer, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	header.add_child(b)
	return b


func _new_layer(layer: Control) -> Control:
	layer.size = PaperLook.STAGE
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(layer)
	return layer


## The paper on the right: the photo under the mouse, larger, with its text.
func _build_note() -> void:
	var note := Panel.new()
	note.position = NOTE.position
	note.size = NOTE.size
	note.pivot_offset = NOTE.size * 0.5
	note.rotation_degrees = 0.8
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_theme_stylebox_override("panel", PaperLook.sheet_box(PaperLook.PAPER, 16))
	_stage.add_child(note)
	var paper := TextureRect.new()
	paper.texture = PaperLook.surface("paper")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = NOTE.size
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(paper)

	_detail_photo = TextureRect.new()
	_detail_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_detail_photo.position = Vector2(26.0, 40.0)
	_detail_photo.size = Vector2(338.0, 226.0)
	_detail_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(_detail_photo)

	var text := VBoxContainer.new()
	text.position = Vector2(28.0, 284.0)
	text.custom_minimum_size.x = 334.0
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 8)
	note.add_child(text)
	_detail_title = PaperLook.label("", 30, PaperLook.INK, PaperLook.print_font())
	_detail_meta = PaperLook.label("", 20, PaperLook.FAINT)
	_detail_body = PaperLook.label("", 26, PaperLook.INK)
	for l: Label in [_detail_title, _detail_meta, _detail_body]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(l)

	_hint_box = VBoxContainer.new()
	_hint_box.position = Vector2(28.0, 664.0)
	_hint_box.custom_minimum_size.x = 334.0
	_hint_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_box.visible = false
	note.add_child(_hint_box)
	var line := ColorRect.new()
	line.color = PaperLook.RED
	line.custom_minimum_size.y = 3.0
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_box.add_child(line)
	_hint_caption = PaperLook.label("", 20, PaperLook.FAINT)
	_hint_label = PaperLook.label("", 30, PaperLook.PEN, PaperLook.pen_font())
	for l: Label in [_hint_caption, _hint_label]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hint_box.add_child(l)

	var tack := _Pin.new()
	tack.position = NOTE.position + Vector2(NOTE.size.x * 0.5, 16.0)
	tack.color = Color(0.36, 0.52, 0.66)
	_stage.add_child(tack)


func _refresh_case_clues() -> void:
	_let_go()
	_hint_box.visible = false
	_clues = Case2Database.build_clues() if CaseState.active_case == 2 else Case1Database.build_clues()
	_clue_lookup.clear()
	for clue: ClueResource in _clues:
		_clue_lookup[clue.clue_id] = clue
	_rebuild_cards()
	_refresh_links()


func _rebuild_cards() -> void:
	_card_buttons.clear()
	_name_labels.clear()
	_pins.clear()
	for layer: Control in [_card_layer, _name_layer, _pin_layer]:
		for child: Node in layer.get_children():
			layer.remove_child(child)
			child.queue_free()

	var columns: int = 5 if _clues.size() > 8 else 4
	var rows: int = ceili(_clues.size() / float(columns))
	var area := Rect2(BOARD.position + Vector2(22.0, 26.0), Vector2(NOTE.position.x - BOARD.position.x - 42.0, BOARD.size.y - 44.0))
	var cell := Vector2(area.size.x / columns, area.size.y / rows)
	var card_size: Vector2 = Vector2(236.0, 240.0) if columns == 5 else Vector2(296.0, 290.0)
	var found: int = 0
	for i: int in range(_clues.size()):
		var clue: ClueResource = _clues[i]
		var known: bool = CaseState.has_clue(clue.clue_id)
		var roll := RandomNumberGenerator.new() # the same small mess every time
		roll.seed = hash(String(clue.clue_id))
		var middle: Vector2 = area.position + cell * (Vector2(i % columns, i / columns) + Vector2(0.5, 0.5))
		middle += Vector2(roll.randf_range(-7.0, 7.0), roll.randf_range(-12.0, 12.0))
		var at := Transform2D(deg_to_rad(roll.randf_range(-2.4, 2.4)), middle)
		_add_card(clue, known, at, card_size)
		found += 1 if known else 0
	_zone_label.text = "%d of %d clues" % [found, _clues.size()]
	_show_detail(_clues[0].clue_id if CaseState.has_clue(_clues[0].clue_id) else _first_known_clue())


func _first_known_clue() -> StringName:
	for clue: ClueResource in _clues:
		if CaseState.has_clue(clue.clue_id):
			return clue.clue_id
	return &""


func _add_card(clue: ClueResource, known: bool, at: Transform2D, card_size: Vector2) -> void:
	var id: StringName = clue.clue_id
	var card := Button.new()
	_place(card, at, card_size)
	card.disabled = not known
	_card_layer.add_child(card)
	_card_buttons[id] = card
	if not known:
		card.text = "?"
		card.add_theme_font_size_override("font_size", 44)
		card.add_theme_color_override("font_disabled_color", Color(0.34, 0.47, 0.59, 0.75))
		card.add_theme_stylebox_override("disabled", PaperLook.sheet_box(Color(0.03, 0.05, 0.08, 0.45), 0, Color(0.27, 0.39, 0.50, 0.55), 2))
		return

	card.tooltip_text = ""
	card.set_meta(&"clue_name", tr(String(clue.title_key)))
	_style_card(card, false)
	card.gui_input.connect(_on_card_input.bind(id))
	card.pressed.connect(_on_card_pressed.bind(id))
	card.mouse_entered.connect(_show_detail.bind(id))
	card.focus_entered.connect(_show_detail.bind(id))

	var strip: float = 44.0
	var pic := TextureRect.new()
	pic.texture = PaperLook.photo(id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.position = Vector2(10.0, 10.0)
	pic.size = card_size - Vector2(20.0, strip + 14.0)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pic)
	card.add_child(PaperLook.soft_edge(Rect2(pic.position, pic.size), Color(0.93, 0.945, 0.96)))

	# the name strip lies in its own layer, in front of the strings
	var ghost := Control.new()
	_place(ghost, at, card_size)
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_layer.add_child(ghost)
	var strip_paper := ColorRect.new()
	strip_paper.color = Color(0.93, 0.945, 0.96)
	strip_paper.position = Vector2(5.0, card_size.y - strip - 4.0)
	strip_paper.size = Vector2(card_size.x - 10.0, strip)
	strip_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.add_child(strip_paper)
	var name_label := PaperLook.label(tr(String(clue.title_key)), 21 if card_size.x < 250.0 else 25, PaperLook.INK)
	name_label.position = strip_paper.position
	name_label.size = strip_paper.size
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ghost.add_child(name_label)
	_name_labels[id] = name_label

	_pins[id] = at * Vector2(0.0, -card_size.y * 0.5 + 14.0)
	var pin := _Pin.new()
	pin.position = _pins[id]
	pin.color = Color(0.80, 0.05, 0.08) if clue.kind == ClueResource.Kind.TESTIMONY else (Color(0.36, 0.52, 0.66) if clue.kind == ClueResource.Kind.PHYSICAL else Color(0.70, 0.75, 0.80))
	_pin_layer.add_child(pin)


func _place(c: Control, at: Transform2D, card_size: Vector2) -> void:
	c.size = card_size
	c.pivot_offset = card_size * 0.5
	c.position = at.origin - card_size * 0.5
	c.rotation = at.get_rotation()


func _style_card(card: Button, is_picked: bool) -> void:
	var paper := Color(0.93, 0.945, 0.96)
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var lit: bool = is_picked or state != "normal"
		card.add_theme_stylebox_override(state, PaperLook.sheet_box(Color.TRANSPARENT if state == "focus" else paper, 0 if state == "focus" else 11, PaperLook.RED if lit else paper, 4))


# --- joining photos ----------------------------------------------------------------------------------------

func _on_card_input(event: InputEvent, id: StringName) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			_held_clue = id
			_press_point = _to_stage(id, event)
			_is_dragging = false
		elif _is_dragging:
			var target: StringName = _clue_at(_to_stage(id, event))
			var from: StringName = _held_clue
			_let_go(false)
			set_deferred("_is_dragging", false) # after Godot has sent the click of this same release
			if target != &"" and target != from:
				_join(from, target)
	elif event is InputEventMouseMotion and _held_clue == id:
		var point: Vector2 = _to_stage(id, event)
		if not _is_dragging and point.distance_to(_press_point) > DRAG_START:
			_pick(&"")
			_is_dragging = true
		if _is_dragging:
			var over: StringName = _clue_at(point)
			for other: StringName in _name_labels:
				_style_card(_card_buttons[other], other == id or other == over)
			if over != &"" and over != id:
				_show_detail(over)
			_string_layer.loose_end = _pins[over] if over != &"" and over != id else point
			_string_layer.loose_from = _pins[id]
			_string_layer.is_loose = true
			_string_layer.queue_redraw()


func _on_card_pressed(id: StringName) -> void:
	if _is_dragging: # the mouse came back to the photo it started on
		return
	_show_detail(id)
	_play_click()
	if _selected_clue == &"" or _selected_clue == id:
		_pick(&"" if _selected_clue == id else id)
	else:
		var from: StringName = _selected_clue
		_pick(&"")
		_join(from, id)


func _join(a: StringName, b: StringName) -> void:
	var hint: StringName = BoardHints.of_pair(a, b)
	if hint == &"" and not _is_joined(a, b) and _count_loose_strings() >= MAX_LOOSE_STRINGS:
		_play_sound(&"play_batch_reject")
		_status_label.text = "%d loose strings are enough. Cut one first [✕]." % MAX_LOOSE_STRINGS
		return
	var is_new: bool = hint != &"" and not CaseState.found_hints.has(hint)
	var added: bool = CaseState.toggle_board_link(a, b)
	_play_sound(&"play_batch_lock" if added and hint != &"" else &"play_ui_click")
	if not added:
		_status_label.text = "Cut: %s + %s" % [CaseState.get_clue_title(a), CaseState.get_clue_title(b)]
	elif hint == &"":
		_status_label.text = "Joined, no hint: %s + %s" % [CaseState.get_clue_title(a), CaseState.get_clue_title(b)]
	else:
		_status_label.text = "Right! New hint in your case book [Tab]." if is_new else "Right. You have this hint already."
		_show_hint(hint)


func _is_joined(a: StringName, b: StringName) -> bool:
	return CaseState.board_links.any(func(link: Dictionary) -> bool: return (link.get("from") == a and link.get("to") == b) or (link.get("from") == b and link.get("to") == a))


func _count_loose_strings() -> int:
	return _string_layer.is_right.count(false)


func _show_hint(hint: StringName) -> void:
	_hint_caption.text = "Hint, page %d of your case book" % BoardHints.page_of(hint)
	_hint_label.text = tr(String(BoardHints.get_hint(hint)["text_key"]))
	_hint_box.visible = true


## Marks one photo as the start of a string. An empty name takes the mark away.
func _pick(id: StringName) -> void:
	_selected_clue = id
	for other: StringName in _name_labels:
		_style_card(_card_buttons[other], other == id)
	_status_label.text = HINT if id == &"" else "%s + ... Now click a second photo." % CaseState.get_clue_title(id)


## Drops everything the mouse was doing.
func _let_go(also_hint: bool = true) -> void:
	_held_clue = &""
	_selected_clue = &""
	if _string_layer != null:
		_string_layer.is_loose = false
		_string_layer.queue_redraw()
	for other: StringName in _name_labels:
		_style_card(_card_buttons[other], false)
	if also_hint and _status_label != null:
		_status_label.text = HINT


func _to_stage(id: StringName, event: InputEvent) -> Vector2:
	var card: Button = _card_buttons[id]
	return card.get_transform() * (event as InputEventMouse).position


func _clue_at(point: Vector2) -> StringName:
	for id: StringName in _name_labels:
		var card: Button = _card_buttons[id]
		if Rect2(Vector2.ZERO, card.size).has_point(card.get_transform().affine_inverse() * point):
			return id
	return &""


func _show_detail(id: StringName) -> void:
	var clue: ClueResource = _clue_lookup.get(id, null)
	if clue == null or not CaseState.has_clue(id):
		return
	_detail_photo.texture = PaperLook.photo(id)
	_detail_title.text = tr(String(clue.title_key))
	_detail_meta.text = clue.get_place_text() if CaseState.active_case == 1 else ""
	_detail_meta.visible = _detail_meta.text != ""
	_detail_body.text = tr(String(clue.summary_key))


func _on_undo_pressed() -> void:
	if CaseState.undo_board_link():
		_play_click()


func _on_redo_pressed() -> void:
	if CaseState.redo_board_link():
		_play_click()


func _refresh_links() -> void:
	_undo_btn.disabled = not CaseState.can_undo_board()
	_redo_btn.disabled = not CaseState.can_redo_board()
	for child: Node in _cut_layer.get_children():
		_cut_layer.remove_child(child)
		child.queue_free()
	var strings: Array[PackedVector2Array] = []
	var is_right: Array[bool] = []
	for link: Dictionary in CaseState.board_links:
		var a: StringName = link.get("from", &"")
		var b: StringName = link.get("to", &"")
		if _pins.has(a) and _pins.has(b):
			var curve: PackedVector2Array = _Strings.hang(_pins[a], _pins[b])
			strings.append(curve)
			is_right.append(BoardHints.of_pair(a, b) != &"")
			_add_cut_button(curve, a, b)
	_string_layer.strings = strings
	_string_layer.is_right = is_right
	_string_layer.queue_redraw()


func _add_cut_button(curve: PackedVector2Array, a: StringName, b: StringName) -> void:
	var cut := Button.new()
	var hint: StringName = BoardHints.of_pair(a, b)
	cut.text = "✕" if hint == &"" else "✓"
	cut.custom_minimum_size = Vector2(30.0, 30.0)
	cut.focus_mode = Control.FOCUS_NONE
	cut.add_theme_font_size_override("font_size", 15)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var sb := PaperLook.sheet_box(PaperLook.RED if state == "normal" and hint == &"" else WHITE, 4, Color(0.36, 0.01, 0.03) if hint == &"" else PaperLook.RED, 2)
		sb.set_corner_radius_all(15)
		sb.set_content_margin_all(0.0)
		cut.add_theme_stylebox_override(state, sb)
	cut.add_theme_color_override("font_color", Color(1.0, 0.93, 0.93) if hint == &"" else PaperLook.RED)
	if hint != &"": # shows its hint again, and that a click cuts it
		cut.mouse_entered.connect(func() -> void:
			cut.text = "✕"
			_show_hint(hint)
		)
		cut.mouse_exited.connect(func() -> void: cut.text = "✓")
	cut.add_theme_color_override("font_hover_color", PaperLook.RED)
	cut.pressed.connect(func() -> void: _join(a, b))
	_cut_layer.add_child(cut)
	cut.size = cut.custom_minimum_size # last: a button never gets smaller by itself
	# as close to the middle as possible, but never on a name or on another ✕
	for step: int in [0, -1, 1, -2, 2, -3, 3, -4, 4, -5, 5, -6, 6, -7, 7]:
		cut.position = curve[curve.size() / 2 + step] - cut.size * 0.5
		if not _covers_a_name(cut) and not _covers_a_cut_button(cut):
			break


func _covers_a_cut_button(cut: Control) -> bool:
	for other: Control in get_cut_buttons():
		if other != cut and other.get_rect().grow(6.0).intersects(cut.get_rect()):
			return true
	return false


func _covers_a_name(cut: Control) -> bool:
	var spot := Rect2(cut.position, cut.size).grow(3.0)
	var box := PackedVector2Array([spot.position, Vector2(spot.end.x, spot.position.y), spot.end, Vector2(spot.position.x, spot.end.y)])
	for id: StringName in _name_labels:
		var l: Label = _name_labels[id]
		var t: Transform2D = (l.get_parent() as Control).get_transform() * l.get_transform()
		var strip := PackedVector2Array([t * Vector2.ZERO, t * Vector2(l.size.x, 0.0), t * l.size, t * Vector2(0.0, l.size.y)])
		if not Geometry2D.intersect_polygons(box, strip).is_empty():
			return true
	return false


func _play_click() -> void:
	_play_sound(&"play_ui_click")


func _play_sound(method: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call(method)


## The board itself: dark cork in a steel frame.
class _BoardArt extends Control:
	var _cork: Texture2D = PaperLook.surface("board") # kept here, a picture nobody holds is thrown away and drawn white

	func _draw() -> void:
		var frame := PaperLook.sheet_box(Color(0.115, 0.165, 0.215), 24, Color(0.225, 0.305, 0.380), 2)
		draw_style_box(frame, BOARD)
		var inside: Rect2 = BOARD.grow(-14.0)
		if _cork != null:
			draw_texture_rect(_cork, inside, false)
		else:
			draw_rect(inside, Color(0.075, 0.115, 0.165))
		for i: int in range(6): # the frame throws a soft shadow on the cork
			draw_rect(inside.grow(-1.5 - i * 3.0), Color(0.0, 0.01, 0.02, 0.26 - i * 0.04), false, 3.0)


## A round pin with a small light spot.
class _Pin extends Control:
	var color: Color = PaperLook.RED

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(Vector2(3.0, 6.0), 9.5, Color(0.0, 0.01, 0.02, 0.45), true, -1.0, true)
		draw_circle(Vector2.ZERO, 9.5, color.darkened(0.35), true, -1.0, true)
		draw_circle(Vector2(-0.8, -1.2), 7.4, color, true, -1.0, true)
		draw_circle(Vector2(-3.0, -3.6), 2.3, Color(1.0, 1.0, 1.0, 0.65), true, -1.0, true)


## Red strings that hang a little, with a shadow and a twist like real thread.
class _Strings extends Control:
	var strings: Array[PackedVector2Array] = []
	var is_right: Array[bool] = [] # the bright ones
	var is_loose: bool = false # one end is still at the mouse
	var loose_from: Vector2 = Vector2.ZERO
	var loose_end: Vector2 = Vector2.ZERO

	static func hang(a: Vector2, b: Vector2) -> PackedVector2Array:
		var sag: float = 8.0 + absf(b.x - a.x) * 0.035
		var out := PackedVector2Array()
		for i: int in range(33):
			var t: float = i / 32.0
			out.append(a.lerp(b, t) + Vector2(0.0, 4.0 * t * (1.0 - t) * sag))
		return out

	func _draw() -> void:
		for bright: bool in [false, true]: # the bright ones hang in front
			for i: int in range(strings.size()):
				if is_right[i] == bright:
					_thread(strings[i], bright)
		if is_loose:
			_thread(hang(loose_from, loose_end), true)

	func _thread(points: PackedVector2Array, is_bright: bool) -> void:
		var shade := PackedVector2Array()
		for p: Vector2 in points:
			shade.append(p + Vector2(4.0, 8.0))
		draw_polyline(shade, Color(0.0, 0.01, 0.02, 0.38), 6.0 if is_bright else 4.0, true)
		if not is_bright: # nothing found yet: a thin, dull string
			draw_polyline(points, Color(0.24, 0.030, 0.045), 4.4, true)
			draw_polyline(points, Color(0.47, 0.085, 0.105), 2.2, true)
			return
		draw_polyline(points, Color(0.95, 0.07, 0.10, 0.20), 15.0, true)
		draw_polyline(points, Color(0.42, 0.012, 0.030), 7.0, true)
		draw_polyline(points, Color(0.88, 0.050, 0.080), 4.6, true)
		var walked: float = 0.0
		for i: int in range(1, points.size()):
			var along: Vector2 = points[i] - points[i - 1]
			var side: Vector2 = along.normalized()
			while walked < along.length():
				var at: Vector2 = points[i - 1] + side * walked
				draw_line(at + side.orthogonal() * 1.8 - side * 1.6, at - side.orthogonal() * 1.8 + side * 1.6, Color(1.0, 0.45, 0.45, 0.55), 1.1, true)
				walked += 7.0
			walked -= along.length()
