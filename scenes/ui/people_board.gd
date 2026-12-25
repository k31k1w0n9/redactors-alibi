class_name PeopleBoard
extends Control

## The board with people [P]: a photo of everybody you have met, and red strings with a few words between them.
## When somebody new comes into the story, the game waits: the new photo comes close, is pinned to the board and gets its strings.
## The paper on the right says who it is and what they do. [E] goes on.
##
## Who hangs here is only a list (CaseState.people_met). Take one name out, and the photo and its strings are gone without a trace.
## The strings run behind the photos, so no string crosses a face.

signal closed()

const CARD := Vector2(206.0, 300.0)
const STRIP: float = 44.0
const NOTE := Rect2(1434.0, 112.0, 412.0, 700.0)
const NOTE_TEXT_BOTTOM: float = 676.0
const ASK_AT := Vector2(1640.0, 880.0)
const CLOSE_UP := Vector2(770.0, 560.0)     # where a new photo is shown first
const CLOSE_UP_SCALE: float = 2.3
const DARK: float = 0.80                    # the frozen room can still be seen at the edges
const WHITE := Color(0.93, 0.945, 0.96)

var _dim: ColorRect                         # over the frozen room
var _stage: Control
var _sheet: Control                         # the board with everything on it
var _header: HBoxContainer
var _close_btn: Button
var _strings: _Ties
var _card_layer: Control
var _pin_layer: Control
var _tag_layer: Control
var _note_photo: TextureRect
var _note_name: Label
var _note_job: Label
var _note_text: Label
var _ask: TypedSlip
var _cards: Dictionary[StringName, Button] = {}
var _people: Array[StringName] = []
var _newcomer: StringName = &""             # who is being introduced. Empty: you only look at the board
var _told: StringName = &""                 # who the paper is about
var _story: Tween
var _is_moving: bool = false
var _was_open: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	resized.connect(func() -> void: PaperLook.fit_stage(_stage, size))
	PaperLook.fit_stage(_stage, size)
	visibility_changed.connect(_on_visibility_changed)


func focus_primary() -> void:
	if _newcomer == &"":
		_close_btn.grab_focus()


# --- what the game asks for --------------------------------------------------------------------------------

## Stops for somebody new. Push the board on the screen stack after this.
func introduce(id: StringName) -> void:
	CaseState.meet(id)
	show_people(CaseState.people_met)
	_newcomer = id
	show_note(id)
	_header.visible = false
	for card: Button in _cards.values():
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_introduction()


## Only to look at: everybody you have met.
func open_for_reading() -> void:
	show_people(CaseState.people_met)
	_header.visible = true
	_dim.color.a = 1.0
	_ask.visible = false
	_sheet.position.y = 0.0
	show_note(People.HALE if _people.has(People.HALE) else (_people[0] if not _people.is_empty() else &""))


## Hangs up these people and nobody else.
func show_people(ids: Array[StringName]) -> void:
	_stop_story()
	_newcomer = &""
	for layer: Control in [_strings, _pin_layer, _tag_layer]:
		layer.modulate.a = 1.0
	_people.assign(ids.filter(People.has))
	_cards.clear()
	for layer: Control in [_card_layer, _pin_layer, _tag_layer]:
		for child: Node in layer.get_children():
			layer.remove_child(child)
			child.queue_free()
	for id: StringName in _people:
		_add_card(id)
	_strings.show_ties(People.ties_between(_people))
	for i: int in range(_strings.ties.size()):
		_add_tag(i)
	if not _people.has(_told):
		show_note(_people[0] if not _people.is_empty() else &"")


## Writes on the paper who somebody is.
func show_note(id: StringName) -> void:
	_told = id
	for l: Control in [_note_photo, _note_name, _note_job, _note_text]:
		l.visible = id != &""
	if id == &"":
		return
	_note_photo.texture = PaperLook.photo(People.ALL[id]["photo"])
	_note_name.text = People.words(id, "name")
	_note_job.text = People.words(id, "job")
	_note_text.text = People.words(id, "text")


# --- what is on it (for the checks) ------------------------------------------------------------------------

func newcomer() -> StringName:
	return _newcomer


## Does the board wait for the player to go on?
func is_waiting() -> bool:
	return visible and _newcomer != &"" and not _is_moving


func people() -> Array[StringName]:
	return _people


func ties() -> Array:
	return _strings.ties


func photo_count() -> int:
	return _card_layer.get_child_count()


func tag_count() -> int:
	return _tag_layer.get_child_count()


func name_under(id: StringName) -> String:
	return (_cards[id].get_node("Name") as Label).text


func photo_rect(id: StringName) -> Rect2:
	var middle: Vector2 = People.ALL[id]["at"]
	return _stage.get_global_transform() * Rect2(middle - CARD * 0.5, CARD)


func tag_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for tag: Control in _tag_layer.get_children():
		out.append(_stage.get_global_transform() * Rect2(tag.position, tag.size))
	return out


## How large a photo is now. 1 = in its place.
func photo_size(id: StringName) -> float:
	return _cards[id].scale.x


## How well a photo can be seen now, 0..1.
func seen(id: StringName) -> float:
	return _cards[id].modulate.a


func name_rect(id: StringName) -> Rect2:
	var label: Label = _cards[id].get_node("Name") as Label
	var wide: float = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	var middle: Vector2 = (People.ALL[id]["at"] as Vector2) - CARD * 0.5 + label.position + label.size * 0.5
	return Rect2(middle - Vector2(wide * 0.5, 11.0), Vector2(wide, 22.0))


func pin_places() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pin: Control in _pin_layer.get_children():
		out.append(pin.position)
	return out


func dark_behind() -> float:
	return _dim.color.a


func note_words() -> PackedStringArray:
	return PackedStringArray([_note_name.text, _note_job.text, _note_text.text]) if _told != &"" else PackedStringArray()


func note_fits() -> bool:
	return _note_text.position.y + _note_text.get_combined_minimum_size().y <= NOTE_TEXT_BOTTOM


# --- the introduction --------------------------------------------------------------------------------------

func _play_introduction() -> void:
	var card: Button = _cards[_newcomer]
	var home: Vector2 = card.position
	var turn: float = card.rotation
	_is_moving = true
	_ask.visible = false
	card.z_index = 1
	_strings.grow(_newcomer, 0.0)
	_show_new_tags(false)
	_show_others(0.0)
	_sheet.position.y = PaperLook.STAGE.y
	_dim.color.a = 0.0
	AudioManager.play_paper_rustle()
	_story = create_tween()
	_story.tween_property(_sheet, "position:y", 0.0, 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_story.parallel().tween_property(_dim, "color:a", DARK, 0.30)
	_story.parallel().tween_method(func(k: float) -> void:
		card.scale = Vector2.ONE * CLOSE_UP_SCALE * lerpf(1.10, 1.0, k)
		card.position = CLOSE_UP - CARD * 0.5
		card.rotation = lerpf(-0.05, -0.015, k)
	, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_story.tween_interval(0.75)
	_story.tween_method(func(k: float) -> void:
		card.scale = Vector2.ONE * lerpf(CLOSE_UP_SCALE, 1.0, k)
		card.position = (CLOSE_UP - CARD * 0.5).lerp(home, k)
		card.rotation = lerpf(-0.015, turn, k)
		_show_others(k)
	, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_story.tween_callback(AudioManager.play_pen_tap) # the pin goes in
	_story.tween_callback(func() -> void: card.z_index = 0)
	_story.tween_method(func(k: float) -> void: _strings.grow(_newcomer, k), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_story.tween_callback(_finish_introduction)


## Everything is in its place. A fast player gets here with one press.
func _finish_introduction() -> void:
	_stop_story()
	var card: Button = _cards.get(_newcomer)
	if card != null:
		card.z_index = 0
		card.scale = Vector2.ONE
		card.position = (People.ALL[_newcomer]["at"] as Vector2) - CARD * 0.5
		card.rotation = deg_to_rad(People.ALL[_newcomer]["turn"])
	_sheet.position.y = 0.0
	_dim.color.a = DARK
	_show_others(1.0)
	_strings.grow(_newcomer, 1.0)
	_show_new_tags(true)
	_ask.visible = true


## Everything that hung there before. It waits until the new photo goes to its place.
func _show_others(amount: float) -> void:
	for id: StringName in _cards:
		_cards[id].modulate.a = amount if id != _newcomer else 1.0
	for layer: Control in [_strings, _pin_layer, _tag_layer]:
		layer.modulate.a = amount


func _show_new_tags(is_shown: bool) -> void:
	for i: int in range(_strings.ties.size()):
		if _newcomer in _strings.ties[i]:
			(_tag_layer.get_child(i) as Control).visible = is_shown
			for pin: Node in _pin_layer.get_children():
				if pin.get_meta(&"tie", -1) == i:
					(pin as Control).visible = is_shown


func _stop_story() -> void:
	if _story != null and _story.is_valid():
		_story.kill()
	_is_moving = false


func _press() -> void:
	if _newcomer == &"":
		return
	if _is_moving:
		_finish_introduction()
	else:
		AudioManager.play_ui_click()
		ScreenStack.pop_screen()


func _on_visibility_changed() -> void:
	if visible:
		_was_open = true
	elif _was_open:
		_was_open = false
		_stop_story()
		_newcomer = &""
		closed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and _newcomer != &"":
		accept_event()
		_press()


func _unhandled_input(event: InputEvent) -> void:
	if ScreenStack.top_screen() == self and _newcomer != &"" and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_press()


# --- building ----------------------------------------------------------------------------------------------

func _build_ui() -> void:
	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.008, 0.016, 0.028)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_sheet = _layer(Control.new(), _stage)

	_header = HBoxContainer.new()
	_header.position = Vector2(DeductionBoardModal.BOARD.position.x + 8.0, 22.0)
	_header.size = Vector2(DeductionBoardModal.BOARD.size.x - 16.0, 48.0)
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_header)
	var title: Label = PaperLook.label(tr("PEOPLE_TITLE"), 30, Color(0.90, 0.925, 0.95))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.add_child(title)
	_close_btn = Button.new()
	_close_btn.text = "Close [Esc]"
	_close_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		ScreenStack.pop_screen()
	)
	_header.add_child(_close_btn)

	_layer(DeductionBoardModal._BoardArt.new(), _sheet)
	_strings = _layer(_Ties.new(), _sheet) as _Ties
	_card_layer = _layer(Control.new(), _sheet)
	_pin_layer = _layer(Control.new(), _sheet)
	_tag_layer = _layer(Control.new(), _sheet)
	_build_note()
	_ask = TypedSlip.new()
	_ask.text = tr("MORNING_NEXT")
	_ask.put_at(ASK_AT)
	_ask.visible = false
	_sheet.add_child(_ask)


func _layer(c: Control, parent: Control) -> Control:
	c.size = PaperLook.STAGE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


## The paper on the right, like the one on the board with clues.
func _build_note() -> void:
	var note := Panel.new()
	note.position = NOTE.position
	note.size = NOTE.size
	note.pivot_offset = NOTE.size * 0.5
	note.rotation_degrees = 0.8
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_theme_stylebox_override("panel", PaperLook.sheet_box(PaperLook.PAPER, 16))
	_sheet.add_child(note)
	var paper := TextureRect.new()
	paper.texture = PaperLook.surface("paper")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = NOTE.size
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(paper)
	_note_photo = TextureRect.new()
	_note_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_note_photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_note_photo.position = Vector2(28.0, 42.0)
	_note_photo.size = Vector2(204.0, 262.0)
	_note_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(_note_photo)
	_note_name = PaperLook.label("", 34, PaperLook.INK, PaperLook.print_font())
	_note_job = PaperLook.label("", 23, PaperLook.FAINT)
	_note_text = PaperLook.label("", 26, PaperLook.INK)
	var y: float = 316.0
	for l: Label in [_note_name, _note_job, _note_text]:
		l.position = Vector2(28.0, y)
		l.custom_minimum_size.x = 362.0
		l.size.x = 362.0
		note.add_child(l)
		y += 46.0 if l == _note_name else 48.0
	_note_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tack := DeductionBoardModal._Pin.new()
	tack.position = NOTE.position + Vector2(NOTE.size.x * 0.5, 16.0)
	tack.color = Color(0.36, 0.52, 0.66)
	_sheet.add_child(tack)


func _add_card(id: StringName) -> void:
	var card := Button.new()
	card.name = String(id)
	card.size = CARD
	card.pivot_offset = CARD * 0.5
	card.position = (People.ALL[id]["at"] as Vector2) - CARD * 0.5
	card.rotation_degrees = People.ALL[id]["turn"]
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var is_lit: bool = state != "normal"
		card.add_theme_stylebox_override(state, PaperLook.sheet_box(Color.TRANSPARENT if state == "focus" else WHITE, 0 if state == "focus" else 12, PaperLook.RED if is_lit else WHITE, 4))
	card.mouse_entered.connect(show_note.bind(id))
	card.focus_entered.connect(show_note.bind(id))
	_card_layer.add_child(card)
	_cards[id] = card
	var pic := TextureRect.new()
	pic.texture = PaperLook.photo(People.ALL[id]["photo"])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.position = Vector2(10.0, 10.0)
	pic.size = CARD - Vector2(20.0, STRIP + 14.0)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pic)
	card.add_child(PaperLook.soft_edge(Rect2(pic.position, pic.size), WHITE))
	var label := PaperLook.label(People.short_name(id), 24, PaperLook.INK)
	label.name = "Name"
	label.position = Vector2(4.0, CARD.y - STRIP - 2.0)
	label.size = Vector2(CARD.x - 8.0, STRIP)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_child(label)


## The words on a string: a small paper in its middle. And a pin at each end.
func _add_tag(index: int) -> void:
	var tie: Array = _strings.ties[index]
	var words: Label = PaperLook.label(People.tie_words(tie), 23, PaperLook.PEN, PaperLook.pen_font())
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_theme_constant_override("line_spacing", -3)
	var tag := PanelContainer.new()
	var box: StyleBoxFlat = PaperLook.sheet_box(PaperLook.PAPER, 6)
	box.set_content_margin_all(5.0)
	box.content_margin_left = 13.0
	box.content_margin_right = 13.0
	tag.add_theme_stylebox_override("panel", box)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(words)
	_tag_layer.add_child(tag)
	tag.size = tag.get_combined_minimum_size()
	tag.pivot_offset = tag.size * 0.5
	tag.position = _strings.middle(index) - tag.size * 0.5
	tag.rotation_degrees = [-1.6, 1.2, -1.1, 1.5, -0.8][index % 5]
	for at: Vector2 in [_strings.curves[index][0], _strings.curves[index][-1]]:
		var pin := DeductionBoardModal._Pin.new()
		pin.position = at
		pin.set_meta(&"tie", index)
		_pin_layer.add_child(pin)


## The strings, drawn like the ones on the board with clues, from edge to edge of two photos.
class _Ties extends DeductionBoardModal._Strings:
	var ties: Array = []
	var _amount: Array[float] = []

	func show_ties(new_ties: Array) -> void:
		ties = new_ties
		curves.clear()
		_amount.clear()
		for tie: Array in ties:
			var a: Vector2 = People.ALL[tie[0]]["at"]
			var b: Vector2 = People.ALL[tie[1]]["at"]
			curves.append(hang(_edge(a, b), _edge(b, a), 0.55))
			_amount.append(1.0)
		queue_redraw()

	## Draws only a part of the strings of one person. They start at the new photo.
	func grow(id: StringName, amount: float) -> void:
		for i: int in range(ties.size()):
			if id in ties[i]:
				_amount[i] = amount
				if ties[i][0] != id and curves[i][0].distance_to(People.ALL[ties[i][0]]["at"]) < curves[i][0].distance_to(People.ALL[id]["at"]):
					curves[i].reverse()
		queue_redraw()

	func middle(index: int) -> Vector2:
		return curves[index][curves[index].size() / 2]

	## Where the way from one photo to another leaves the first photo.
	func _edge(from: Vector2, to: Vector2) -> Vector2:
		var way: Vector2 = to - from
		var half: Vector2 = PeopleBoard.CARD * 0.5 - Vector2(7.0, -3.0) # the names stand low on the photos
		var k: float = minf(half.x / absf(way.x) if absf(way.x) > 0.01 else INF, half.y / absf(way.y) if absf(way.y) > 0.01 else INF)
		return from + way * k

	func _draw() -> void:
		for i: int in range(curves.size()):
			var points: PackedVector2Array = curves[i].slice(0, maxi(2, roundi(curves[i].size() * _amount[i])))
			if _amount[i] > 0.0:
				_shadow(points)
				_thread(points, 5.4, 0.0)
