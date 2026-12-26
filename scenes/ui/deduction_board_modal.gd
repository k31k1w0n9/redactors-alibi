class_name DeductionBoardModal
extends Control

## The board [B]: every clue is a photo pinned to a dark board, and the player joins photos with red strings.
## Drag from one photo to another, or click one and then the other. A click on a loose string cuts it.
## The strings hang in front of the photos but behind the name strips, so every name stays readable.
##
## Strings are checked three at a time, like the three blanks on a page of the case book (rules in CaseState):
## - 1 or 2 loose strings: the paper slip on the board only asks for more
## - 3 loose strings: the slip says how many are wrong, never which ones
## - all right: the strings are pulled tight and tied for good, and their hints go to the case book
## There are no marks on the strings: loose ones sag and have a free end, tied ones are straight and knotted.

signal zoom_wanted(clue_id: StringName)     # right click on a photo

const HINT: String = "Drag from photo to photo. Click a string to cut it."
const BOARD := Rect2(40.0, 84.0, 1840.0, 956.0)
const NOTE := Rect2(1452.0, 112.0, 390.0, 664.0)
const SLIP := Rect2(1440.0, 806.0, 408.0, 204.0)
const DRAG_START: float = 10.0
const WHITE := Color(0.93, 0.945, 0.96)

var _stage: Control
var _card_layer: Control
var _string_layer: _Strings
var _name_layer: Control
var _pin_layer: Control
var _string_touch: _StringTouch
var _slip: _Slip
var _status_label: Label
var _zone_label: Label
var _detail_photo: TextureRect
var _detail_title: Label
var _detail_meta: Label
var _detail_body: Label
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
	CaseState.strings_tied.connect(_on_strings_tied)
	CaseState.case_changed.connect(func(_num: int) -> void: _refresh_case_clues())
	visibility_changed.connect(_let_go)
	resized.connect(func() -> void: PaperLook.fit_stage(_stage, size))
	PaperLook.fit_stage(_stage, size)
	_refresh_case_clues()


func focus_primary() -> void:
	if _close_btn != null:
		_close_btn.grab_focus()


## A place on the string between two photos where a click reaches it.
func get_string_point(a: StringName, b: StringName) -> Vector2:
	for i: int in range(_string_layer.links.size()):
		var link: Dictionary = _string_layer.links[i]
		if (link["from"] == a and link["to"] == b) or (link["from"] == b and link["to"] == a):
			var curve: PackedVector2Array = _string_layer.curves[i]
			for step: int in range(curve.size() / 2):
				for k: int in [curve.size() / 2 + step, curve.size() / 2 - step]:
					if _can_cut_at(curve[k]) and _string_layer.find(curve[k]) == i:
						return _stage.get_global_transform() * curve[k]
	return Vector2.ZERO


# --- building ----------------------------------------------------------------------------------------------

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0157, 0.0275, 0.0431)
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
	_status_label = PaperLook.label("", 22, Color(0.56, 0.69, 0.79))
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
	_string_touch = _new_layer(_StringTouch.new()) as _StringTouch
	_string_touch.setup(self)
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

	var tack := _Pin.new()
	tack.position = NOTE.position + Vector2(NOTE.size.x * 0.5, 16.0)
	tack.color = Color(0.36, 0.52, 0.66)
	_stage.add_child(tack)

	_slip = _Slip.new()
	_slip.position = SLIP.position
	_slip.size = SLIP.size
	_slip.pivot_offset = SLIP.size * 0.5
	_slip.rotation_degrees = -1.6
	_stage.add_child(_slip)
	var red_tack := _Pin.new()
	red_tack.position = SLIP.position + Vector2(SLIP.size.x * 0.5, 12.0)
	_stage.add_child(red_tack)


func _refresh_case_clues() -> void:
	_let_go()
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
	var strip_paper := Panel.new()
	strip_paper.position = Vector2(0.0, card_size.y - strip - 4.0)
	strip_paper.size = Vector2(card_size.x, strip + 4.0)
	strip_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.add_child(strip_paper)
	var name_label := PaperLook.label(tr(String(clue.title_key)), 21 if card_size.x < 250.0 else 25, PaperLook.INK)
	name_label.position = strip_paper.position
	name_label.size = Vector2(card_size.x, strip)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ghost.add_child(name_label)
	_name_labels[id] = name_label
	card.draw.connect(_frame_strip.bind(card, strip_paper))
	_style_card(card, false)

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


## The name strip covers the lower edge of the card, so it continues the frame of the card.
func _frame_strip(card: Button, strip: Panel) -> void:
	var frame: StyleBoxFlat = card.get_theme_stylebox("normal" if card.get_draw_mode() == BaseButton.DRAW_NORMAL and not card.has_focus(true) else "hover")
	var box := PaperLook.sheet_box(frame.bg_color, 3, frame.border_color, 4)
	box.border_width_top = 0
	box.shadow_offset = Vector2(0.0, -1.0)
	strip.add_theme_stylebox_override("panel", box)


# --- joining photos ----------------------------------------------------------------------------------------

func _on_card_input(event: InputEvent, id: StringName) -> void:
	if event is InputEventMouse:
		_on_mouse(event, id, _to_stage(id, event))


## The mouse on a photo, or on a string that hangs in front of it. The point is on the stage.
func _on_mouse(event: InputEvent, id: StringName, point: Vector2) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		if event.is_pressed() and id != &"" and _held_clue == &"":
			zoom_wanted.emit(id)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			_held_clue = id
			_press_point = point
			_is_dragging = false
		elif _is_dragging:
			var target: StringName = _clue_at(point)
			var from: StringName = _held_clue
			_let_go(false)
			set_deferred("_is_dragging", false) # after Godot has sent the click of this same release
			if target != &"" and target != from:
				_join(from, target)
	elif event is InputEventMouseMotion and id != &"" and _held_clue == id:
		if not _is_dragging and point.distance_to(_press_point) > DRAG_START:
			_pick(&"")
			_is_dragging = true
		if _is_dragging:
			var over: StringName = _clue_at(point)
			for other: StringName in _name_labels:
				_style_card(_card_buttons[other], other == id or other == over)
			if over != &"" and over != id:
				_show_detail(over)
			_string_layer.free_end = _pins[over] if over != &"" and over != id else point
			_string_layer.free_from = _pins[id]
			_string_layer.has_free_end = true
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
	var is_cut: bool = _find_link(a, b) != {}
	if is_cut and _find_link(a, b)["tied"]:
		_status_label.text = "This string is right. It stays."
		return
	var places: int = CaseState.count_strings_to_check()
	if places == 0:
		places = CaseState.STRINGS_PER_CHECK
	if not is_cut and CaseState.get_loose_links().size() >= places:
		_play_sound(&"play_batch_reject")
		_status_label.text = "%d loose strings are enough. Cut one first." % CaseState.get_loose_links().size()
		return
	_play_click()
	CaseState.toggle_board_link(a, b)
	_status_label.text = "%s: %s + %s" % ["Cut" if is_cut else "Joined", CaseState.get_clue_title(a), CaseState.get_clue_title(b)]


func _find_link(a: StringName, b: StringName) -> Dictionary:
	for link: Dictionary in CaseState.board_links:
		if (link["from"] == a and link["to"] == b) or (link["from"] == b and link["to"] == a):
			return link
	return {}


## The three strings were right.
func _on_strings_tied(links: Array[Dictionary], new_hints: Array[StringName]) -> void:
	_play_sound(&"play_batch_lock")
	_string_layer.pull_tight(links)
	var pages: Array[int] = []
	for hint: StringName in new_hints:
		if not pages.has(BoardHints.page_of(hint)):
			pages.append(BoardHints.page_of(hint))
	pages.sort()
	var where: String = "page %d" % pages[0] if pages.size() == 1 else ""
	if pages.size() > 1:
		where = "pages %s and %d" % [", ".join(pages.slice(0, -1).map(func(p: int) -> String: return str(p))), pages[-1]]
	var title: String = "All %d are right." % links.size() if links.size() > 1 else "That is right."
	var text: String = "No new hint this time."
	if not new_hints.is_empty():
		text = "New %s in your case book [Tab], %s." % ["hint" if new_hints.size() == 1 else "hints", where]
	if CaseState.count_strings_to_check() == 0:
		title = "Every link is found."
		text = "" if new_hints.is_empty() else text
	_slip.write(title, text, false, links.size(), links.size())
	_slip.is_result = true


func _refresh_slip() -> void:
	var loose: int = CaseState.get_loose_links().size()
	var places: int = CaseState.count_strings_to_check()
	var wrong: int = CaseState.count_wrong_strings()
	if wrong > 0:
		_slip.write(CaseState.say_wrong(wrong, loose), "Cut one and try again.", true, loose, loose)
	elif _slip.is_result and loose == 0:
		pass # the good news stays until the next string
	elif places == 0:
		_slip.write("Every link is found.", "", false, 0, 0)
	elif loose == 0:
		_slip.write("Join %d pairs that fit." % places if places > 1 else "Join 1 more pair that fits.", "Strings are checked in threes." if places == CaseState.STRINGS_PER_CHECK else "", false, 0, places)
	else:
		_slip.write("Join %d more." % (places - loose), "", false, loose, places)
	_slip.is_result = _slip.is_result and loose == 0


## Marks one photo as the start of a string. An empty name takes the mark away.
## The first time, a typed key line shows how to tie a string. After that this line helps.
func _hint() -> String:
	return HINT if CaseState.knows_key(&"string") else ""


func _pick(id: StringName) -> void:
	_selected_clue = id
	for other: StringName in _name_labels:
		_style_card(_card_buttons[other], other == id)
	_status_label.text = _hint() if id == &"" else "%s + ... Now click a second photo." % CaseState.get_clue_title(id)


## Drops everything the mouse was doing.
func _let_go(also_hint: bool = true) -> void:
	_held_clue = &""
	_selected_clue = &""
	if _string_layer != null:
		_string_layer.has_free_end = false
		_string_layer.queue_redraw()
	for other: StringName in _name_labels:
		_style_card(_card_buttons[other], false)
	if also_hint and _status_label != null:
		_status_label.text = _hint()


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
	_detail_body.text = CaseState.get_clue_text(clue)
	var long: bool = _detail_body.text.count("\n") > 5 # the door log is a long list of times
	_detail_body.add_theme_font_size_override("font_size", 22 if long else 26)
	_detail_body.add_theme_constant_override("line_spacing", 0 if long else 3)


func _on_undo_pressed() -> void:
	if CaseState.undo_board_link():
		_play_click()


func _on_redo_pressed() -> void:
	if CaseState.redo_board_link():
		_play_click()


func _refresh_links() -> void:
	_undo_btn.disabled = not CaseState.can_undo_board()
	_redo_btn.disabled = not CaseState.can_redo_board()
	var links: Array[Dictionary] = []
	for link: Dictionary in CaseState.board_links:
		if _pins.has(link["from"]) and _pins.has(link["to"]):
			links.append(link)
	_string_layer.show_links(links, _pins)
	_string_touch.point_at(Vector2.INF)
	_refresh_slip()


## A string can be cut where it is seen: not under a name, and not right at a pin.
func _can_cut_at(point: Vector2) -> bool:
	for id: StringName in _pins:
		if point.distance_to(_pins[id]) < 26.0:
			return false
	for id: StringName in _name_labels:
		var l: Label = _name_labels[id]
		var t: Transform2D = (l.get_parent() as Control).get_transform() * l.get_transform()
		if Rect2(Vector2.ZERO, l.size).grow(4.0).has_point(t.affine_inverse() * point):
			return false
	return true


func _cut_string(index: int) -> void:
	_string_layer.drop(index, _string_touch.cut_at)
	_join(_string_layer.links[index]["from"], _string_layer.links[index]["to"])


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


## The strings. Loose ones sag and end in a short frayed tail. Tied ones are straight and wound around the pins twice.
class _Strings extends Control:
	const DARK := Color(0.30, 0.008, 0.022)
	const RED := Color(0.74, 0.040, 0.066)
	const LIGHT := Color(1.0, 0.46, 0.44)

	var links: Array[Dictionary] = []
	var curves: Array[PackedVector2Array] = []
	var is_tied: Array[bool] = []
	var hovered: int = -1
	var has_free_end: bool = false # one end is still at the mouse
	var free_from: Vector2 = Vector2.ZERO
	var free_end: Vector2 = Vector2.ZERO
	var _pins: Dictionary = {}
	var _pulling: Array[Dictionary] = [] # links that were just tied
	var _pulled: float = 1.0
	var _falling: Array[PackedVector2Array] = [] # the two ends of a string that was cut
	var _fallen: float = 1.0

	func show_links(new_links: Array[Dictionary], pins: Dictionary) -> void:
		links = new_links
		_pins = pins
		hovered = -1
		_hang_all()

	func _hang_all() -> void:
		curves.clear()
		is_tied.clear()
		for link: Dictionary in links:
			var tight: float = 0.0
			if link["tied"]:
				tight = _pulled if _pulling.has(link) else 1.0
			curves.append(_around_pins(link["from"], link["to"], tight))
			is_tied.append(link["tied"])
		queue_redraw()

	func pull_tight(new_links: Array[Dictionary]) -> void:
		_pulling = new_links.duplicate()
		var t := create_tween()
		t.tween_method(func(v: float) -> void:
			_pulled = v
			_hang_all()
		, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	## The string falls in two pieces.
	func drop(index: int, at: Vector2) -> void:
		var near: int = 0
		for i: int in range(curves[index].size()):
			if curves[index][i].distance_to(at) < curves[index][near].distance_to(at):
				near = i
		_falling = [curves[index].slice(0, near + 1), curves[index].slice(near)]
		var t := create_tween()
		t.tween_method(func(v: float) -> void:
			_fallen = v
			queue_redraw()
		, 0.0, 1.0, 0.40)

	## The loose string at a point, or -1.
	func find(point: Vector2) -> int:
		var best: int = -1
		var best_distance: float = 10.0
		for i: int in range(curves.size()):
			if is_tied[i]:
				continue
			for k: int in range(1, curves[i].size()):
				var d: float = point.distance_to(Geometry2D.get_closest_point_to_segment(point, curves[i][k - 1], curves[i][k]))
				if d < best_distance:
					best_distance = d
					best = i
		return best

	## A string over the pin of a third photo would look joined to it, so it goes around that pin.
	func _around_pins(from: StringName, to: StringName, tight: float) -> PackedVector2Array:
		for bow: float in [0.0, 18.0, -18.0, 30.0, -30.0, 42.0, -42.0, 54.0, -54.0, 66.0, -66.0, 80.0, -80.0]:
			var points: PackedVector2Array = hang(_pins[from], _pins[to], tight, bow)
			var is_free: bool = true
			for other: StringName in _pins:
				if other == from or other == to:
					continue
				for i: int in range(1, points.size()):
					if _pins[other].distance_to(Geometry2D.get_closest_point_to_segment(_pins[other], points[i - 1], points[i])) < 34.0:
						is_free = false
			if is_free:
				return points
		return hang(_pins[from], _pins[to], tight, 0.0)

	static func hang(a: Vector2, b: Vector2, tight: float, bow: float = 0.0) -> PackedVector2Array:
		var sag: float = lerpf(20.0 + absf(b.x - a.x) * 0.055, 3.0, tight)
		var out := PackedVector2Array()
		for i: int in range(41):
			var t: float = i / 40.0
			out.append(a.lerp(b, t) + 4.0 * t * (1.0 - t) * (Vector2(0.0, sag) + (b - a).normalized().orthogonal() * bow))
		return out

	func _draw() -> void:
		for points: PackedVector2Array in curves:
			_shadow(points)
		for i: int in range(curves.size()): # the tied ones lie behind and are darker, so the loose ones stand out
			if is_tied[i]:
				_thread(curves[i], 5.4, -0.30)
				_wind(curves[i][0], curves[i][3], true)
				_wind(curves[i][-1], curves[i][-4], true)
		var pins_with_tail: Array[Vector2] = [] # two loose ends at one pin would look like legs
		for i: int in range(curves.size()):
			if is_tied[i]:
				continue
			for end: Array in [[curves[i][0], curves[i][1], i], [curves[i][-1], curves[i][-2], i + 7]]:
				if not pins_with_tail.has(end[0]):
					pins_with_tail.append(end[0])
					_tail(end[0], end[1], end[2])
			_thread(curves[i], 5.4, 0.22 if i == hovered else 0.0)
			_wind(curves[i][0], curves[i][3], false)
			_wind(curves[i][-1], curves[i][-4], false)
		if has_free_end:
			var points: PackedVector2Array = hang(free_from, free_end, 0.3)
			_shadow(points)
			_thread(points, 5.4, 0.0)
			_wind(free_from, points[3], false)
		if _fallen < 1.0:
			for piece: PackedVector2Array in _falling:
				var moved := PackedVector2Array()
				var held: Vector2 = piece[0] if piece == _falling[0] else piece[-1]
				for p: Vector2 in piece:
					moved.append(p + Vector2(0.0, 260.0 * _fallen * _fallen * clampf(p.distance_to(held) / 160.0, 0.0, 1.0)))
				if moved.size() > 1:
					draw_polyline(moved, Color(RED, 1.0 - _fallen), 5.0, true)

	func _shadow(points: PackedVector2Array) -> void:
		var shade := PackedVector2Array()
		for i: int in range(points.size()):
			var t: float = i / float(points.size() - 1)
			shade.append(points[i] + Vector2(3.0, 5.0) + Vector2(3.0, 7.0) * 4.0 * t * (1.0 - t)) # further from the board in the middle
		draw_polyline(shade, Color(0.0, 0.006, 0.015, 0.20), 9.0, true)
		draw_polyline(shade, Color(0.0, 0.006, 0.015, 0.34), 5.0, true)

	## Two strands twisted around each other.
	func _thread(points: PackedVector2Array, width: float, glow: float) -> void: # glow below 0 is darker
		draw_polyline(points, DARK, width + 1.6, true)
		draw_polyline(points, (RED.lightened(glow) if glow > 0.0 else RED.darkened(-glow)), width - 0.8, true)
		var walked: float = 0.0
		for i: int in range(1, points.size()):
			var step: Vector2 = points[i] - points[i - 1]
			var along: Vector2 = step.normalized()
			var across: Vector2 = along.orthogonal() * width * 0.42
			while walked < step.length():
				var at: Vector2 = points[i - 1] + along * walked
				draw_line(at + across - along * 2.6, at - across + along * 2.6, Color(DARK, 0.75), 1.3, true)
				draw_line(at + across * 0.55 + along * 1.2, at - across * 0.35 + along * 4.2, Color(LIGHT, 0.55 + glow), 1.2, true)
				walked += 7.5
			walked -= step.length()

	## The string goes around the pin, under its head.
	func _wind(pin: Vector2, toward: Vector2, twice: bool) -> void:
		for r: float in ([13.5, 10.0] if twice else [10.5]):
			draw_arc(pin + Vector2(0.0, 1.5), r, 0.0, TAU, 28, DARK, 5.2, true)
			draw_arc(pin + Vector2(0.0, 1.5), r, 0.0, TAU, 28, RED, 3.2, true)
			draw_arc(pin + Vector2(0.0, 1.5), r + 0.6, -2.7, -1.2, 10, Color(LIGHT, 0.6), 1.1, true)
		if twice: # a small knot next to the pin
			var along: Vector2 = (toward - pin).normalized()
			var k: Vector2 = pin + along * 24.0
			draw_circle(k + Vector2(1.5, 3.0), 6.0, Color(0.0, 0.006, 0.015, 0.35), true, -1.0, true)
			draw_circle(k, 5.8, DARK, true, -1.0, true)
			draw_circle(k - Vector2(0.4, 0.8), 4.6, RED, true, -1.0, true)
			draw_line(k + along.orthogonal() * 3.6 - along * 2.0, k - along.orthogonal() * 3.6 + along * 2.0, Color(DARK, 0.9), 1.6, true)
			draw_line(k - along.orthogonal() * 2.4 - along * 2.6, k - along.orthogonal() * 0.4 - along * 3.4, Color(LIGHT, 0.7), 1.2, true)

	## The free end that hangs from a pin.
	func _tail(pin: Vector2, toward: Vector2, seed_number: int) -> void:
		var side: float = -1.0 if toward.x > pin.x else 1.0
		var bend: float = 5.0 + (seed_number * 37 % 7)
		var points := PackedVector2Array()
		for i: int in range(9):
			var t: float = i / 8.0
			points.append(pin + Vector2(side * (7.0 + bend * sin(t * 2.4)), 5.0 + 34.0 * t))
		_shadow(points)
		_thread(points, 4.6, 0.0)
		var end: Vector2 = points[-1]
		for f: float in [-0.45, 0.05, 0.5]:
			draw_line(end, end + Vector2(sin(f) * 9.0, cos(f) * 9.0), RED, 1.4, true)


## Feels where the mouse is on a loose string, shows small scissors there and cuts it with a click.
## Everywhere else the mouse goes through to the photos.
class _StringTouch extends Control:
	const STEEL := Color(0.66, 0.74, 0.81)
	var cut_at: Vector2 = Vector2.INF
	var _board: DeductionBoardModal
	var _index: int = -1

	func setup(board: DeductionBoardModal) -> void:
		_board = board
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_exited.connect(func() -> void: point_at(Vector2.INF))

	func _has_point(point: Vector2) -> bool:
		if _board._is_dragging:
			return false
		return _board._string_layer.find(point) != -1 and _board._can_cut_at(point)

	func point_at(point: Vector2) -> void:
		var old: int = _index
		_index = _board._string_layer.find(point) if point.is_finite() else -1
		cut_at = point
		if _index != -1:
			var curve: PackedVector2Array = _board._string_layer.curves[_index]
			var best: float = INF
			for k: int in range(1, curve.size()):
				var p: Vector2 = Geometry2D.get_closest_point_to_segment(point, curve[k - 1], curve[k])
				if p.distance_to(point) < best:
					best = p.distance_to(point)
					cut_at = p
		if old != _index:
			_board._string_layer.hovered = _index
			_board._string_layer.queue_redraw()
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if not event is InputEventMouse:
			return
		var point: Vector2 = (event as InputEventMouse).position
		var pulls: bool = _board._is_dragging
		_board._on_mouse(event, _board._clue_at(_board._press_point) if _board._held_clue != &"" else _board._clue_at(point), point)
		if event is InputEventMouseMotion:
			point_at(point if not _board._is_dragging and _has_point(point) else Vector2.INF)
		elif (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not event.is_pressed():
			_board._held_clue = &""
			if not pulls and _index != -1:
				_board._cut_string(_index)
		accept_event()

	func _draw() -> void:
		if _index == -1:
			return
		for is_shadow: bool in [true, false]:
			draw_set_transform(cut_at + (Vector2(4.0, 8.0) if is_shadow else Vector2.ZERO), -0.5, Vector2(1.45, 1.45))
			_scissors(is_shadow)

	## Open steel scissors, drawn from below: the string lies between the blades.
	func _scissors(is_shadow: bool) -> void:
		var shade := Color(0.0, 0.006, 0.015, 0.40)
		var edge: Color = shade if is_shadow else Color(0.09, 0.13, 0.18)
		for side: float in [-1.0, 1.0]:
			var tip := Vector2(side * 9.5, -14.0)
			var ring := Vector2(-side * 9.5, 33.0)
			var blade := PackedVector2Array([tip, Vector2(side * 5.6, -10.0), Vector2(-side * 3.4, 13.0), Vector2(-side * 5.4, 22.0), Vector2(-side * 1.4, 23.0), Vector2(side * 2.6, 13.5), Vector2(side * 8.4, -6.0)])
			blade.append(tip)
			draw_colored_polygon(blade.slice(0, -1), shade if is_shadow else STEEL)
			draw_arc(ring, 7.6, 0.0, TAU, 28, edge, 5.6, true)
			if is_shadow:
				continue
			draw_polyline(blade, edge, 1.1, true)
			draw_arc(ring, 7.6, 0.0, TAU, 28, STEEL, 3.6, true)
			draw_arc(ring, 8.2, PI * 1.05, PI * 1.6, 12, Color(1.0, 1.0, 1.0, 0.75), 1.1, true)
			draw_line(tip.lerp(Vector2(side * 2.6, 13.5), 0.12), Vector2(side * 0.6, 9.0), Color(1.0, 1.0, 1.0, 0.85), 1.1, true)
		if not is_shadow:
			draw_circle(Vector2(0.0, 11.5), 2.6, edge, true, -1.0, true)
			draw_circle(Vector2(-0.4, 11.1), 1.5, Color(0.86, 0.91, 0.95), true, -1.0, true)


## A small paper slip on the board: how many strings hang, and how many of them are wrong.
class _Slip extends Control:
	var is_result: bool = false # it tells good news that should stay for a moment
	var _hanging: int = 0
	var _places: int = 3
	var _is_wrong: bool = false
	var _title: Label
	var _text: Label
	var _paper: Texture2D = PaperLook.surface("paper")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title = PaperLook.label("", 34, PaperLook.INK, PaperLook.pen_font())
		_text = PaperLook.label("", 23, PaperLook.INK)
		var box := VBoxContainer.new()
		box.position = Vector2(26.0, 74.0)
		box.custom_minimum_size.x = 356.0
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 2)
		add_child(box)
		for l: Label in [_title, _text]:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(l)

	func write(title: String, text: String, is_wrong: bool, hanging: int, places: int = 3) -> void:
		_title.text = title
		_title.add_theme_color_override("font_color", PaperLook.RED if is_wrong else PaperLook.PEN)
		_title.add_theme_font_size_override("font_size", 38 if is_wrong else 30)
		_text.text = text
		_text.visible = text != ""
		_hanging = hanging
		_places = places
		_is_wrong = is_wrong
		queue_redraw()

	func _draw() -> void:
		var sheet := PaperLook.sheet_box(PaperLook.PAPER, 14)
		draw_style_box(sheet, Rect2(Vector2.ZERO, size))
		if _paper != null:
			draw_texture_rect_region(_paper, Rect2(Vector2.ZERO, size), Rect2(120.0, 300.0, size.x, size.y))
		for y: float in [66.0, 110.0, 154.0]: # a page from a notebook
			draw_line(Vector2(14.0, y + 0.5), Vector2(size.x - 14.0, y + 0.5), Color(0.36, 0.50, 0.64, 0.22), 1.4, true)
		var width: float = minf(98.0, (size.x - 56.0) / maxf(_places, 1.0) - 12.0)
		for i: int in range(_places): # one short piece of string for every string that hangs
			var from := Vector2(30.0 + i * (width + 14.0), 42.0)
			if i < _hanging:
				draw_polyline(PackedVector2Array([from + Vector2(2.0, 4.0), from + Vector2(width * 0.5, 9.0), from + Vector2(width + 2.0, 4.0)]), Color(0.0, 0.01, 0.02, 0.28), 5.0, true)
				draw_polyline(PackedVector2Array([from, from + Vector2(width * 0.25, 3.2), from + Vector2(width * 0.5, 4.4), from + Vector2(width * 0.75, 3.2), from + Vector2(width, 0.0)]), Color(0.36, 0.010, 0.026), 6.0, true)
				draw_polyline(PackedVector2Array([from, from + Vector2(width * 0.25, 3.2), from + Vector2(width * 0.5, 4.4), from + Vector2(width * 0.75, 3.2), from + Vector2(width, 0.0)]), Color(0.76, 0.045, 0.070), 3.6, true)
			else:
				draw_line(from + Vector2(0.0, 5.0), from + Vector2(width, 5.0), Color(PaperLook.FAINT, 0.75), 2.4, true) # an empty blank
