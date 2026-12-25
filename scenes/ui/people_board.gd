class_name PeopleBoard
extends Control

## When somebody new comes into the story, the game waits: the new photo comes close, is pinned to the board and gets its strings.
## The paper on the right says who it is and what they do. [E] goes on. Two people can come at once: they share one stop.
## To look at everybody again there is the page with people in the case book [P]. Both use PeopleWeb.

signal closed()

const NOTE := Rect2(1434.0, 112.0, 412.0, 700.0)
const NOTE_TEXT_BOTTOM: float = 676.0
const ASK_AT := Vector2(1640.0, 880.0)
const CLOSE_UP := Vector2(770.0, 560.0)     # where a new photo is shown first
const CLOSE_UP_SCALE: float = 2.3
const PAIR_SCALE: float = 1.9
const PAIR_STEP: float = 440.0
const DARK: float = 0.80                    # the frozen room can still be seen at the edges

var _dim: ColorRect                         # over the frozen room
var _stage: Control
var _sheet: Control                         # the board with everything on it
var _web: PeopleWeb
var _note: Panel
var _note_text: VBoxContainer
var _ask: TypedSlip
var _newcomers: Array[StringName] = []      # who is being introduced
var _told: Array[StringName] = []           # who the paper is about
var _story: Tween
var _is_moving: bool = false
var _was_open: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	visible = false
	_build_ui()
	resized.connect(func() -> void: PaperLook.fit_stage(_stage, size))
	PaperLook.fit_stage(_stage, size)
	visibility_changed.connect(_on_visibility_changed)


# --- what the game asks for --------------------------------------------------------------------------------

## Stops for somebody new, or for two people at once. Push the board on the screen stack after this.
func introduce(ids: Array[StringName]) -> void:
	for id: StringName in ids:
		CaseState.meet(id)
	show_people(CaseState.people_met)
	_newcomers = ids.duplicate()
	show_note(ids)
	for id: StringName in _web.people():
		_web.card(id).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_web.card(id).focus_mode = Control.FOCUS_NONE
	_play_introduction()


## Hangs up these people and nobody else.
func show_people(ids: Array[StringName]) -> void:
	_stop_story()
	_newcomers = []
	_web.show_people(ids)
	show_note(_told.filter(_web.people().has))


## Writes on the paper who somebody is. One person gets a photo there too, two people share the paper.
func show_note(ids: Array) -> void:
	_told.assign(ids)
	for old: Node in _note_text.get_children():
		_note_text.remove_child(old)
		old.queue_free()
	for id: StringName in _told:
		if _told.size() == 1:
			var pic := TextureRect.new()
			pic.texture = PaperLook.photo(People.ALL[id]["photo"])
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.custom_minimum_size = Vector2(204.0, 262.0) if People.words(id, "text").length() < 110 else Vector2(144.0, 185.0) # your own card says the most
			pic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_note_text.add_child(pic)
		elif id != _told[0]:
			var line := ColorRect.new()
			line.color = Color(PaperLook.FAINT, 0.5)
			line.custom_minimum_size = Vector2(0.0, 2.0)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var gap := MarginContainer.new()
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gap.add_theme_constant_override("margin_top", 20)
			gap.add_theme_constant_override("margin_bottom", 14)
			gap.add_child(line)
			_note_text.add_child(gap)
		for l: Label in [
			PaperLook.label(People.words(id, "name"), 34, PaperLook.INK, PaperLook.print_font()),
			PaperLook.label(People.words(id, "job"), 23, PaperLook.FAINT), PaperLook.label(People.words(id, "text"), 26, PaperLook.INK),
		]:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 362.0
			_note_text.add_child(l)


# --- what is on it (for the checks) ------------------------------------------------------------------------

func focus_primary() -> void:
	grab_focus()


func web() -> PeopleWeb:
	return _web


func newcomers() -> Array[StringName]:
	return _newcomers


## Does the board wait for the player to go on?
func is_waiting() -> bool:
	return visible and not _newcomers.is_empty() and not _is_moving


## How large a photo is now. 1 = in its place.
func photo_size(id: StringName) -> float:
	return _web.card(id).scale.x


## How well a photo can be seen now, 0..1.
func seen(id: StringName) -> float:
	return _web.card(id).modulate.a


func dark_behind() -> float:
	return _dim.color.a


func note_words() -> PackedStringArray:
	var out := PackedStringArray()
	for l: Node in _note_text.get_children():
		if l is Label:
			out.append((l as Label).text)
	return out


func note_fits() -> bool:
	return _note_text.position.y + _note_text.get_combined_minimum_size().y <= NOTE_TEXT_BOTTOM


# --- the introduction --------------------------------------------------------------------------------------

## Where a new photo is shown first, and how large.
func _close_up(index: int) -> Vector2:
	return CLOSE_UP + Vector2((index - (_newcomers.size() - 1) * 0.5) * PAIR_STEP, 0.0)


func _close_up_scale() -> float:
	return CLOSE_UP_SCALE if _newcomers.size() == 1 else PAIR_SCALE


func _play_introduction() -> void:
	_is_moving = true
	_ask.visible = false
	for id: StringName in _newcomers:
		_web.card(id).z_index = 1
	_web.grow_strings(_newcomers, 0.0)
	_web.show_new_tags(_newcomers, false)
	_web.show_others(_newcomers, 0.0)
	_sheet.position.y = PaperLook.STAGE.y
	_dim.color.a = 0.0
	AudioManager.play_paper_rustle()
	_story = create_tween()
	_story.tween_property(_sheet, "position:y", 0.0, 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_story.parallel().tween_property(_dim, "color:a", DARK, 0.30)
	_story.parallel().tween_method(_hold_close, 0.0, 1.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_story.tween_interval(0.75 if _newcomers.size() == 1 else 1.1)
	for i: int in range(_newcomers.size()): # one after the other
		_story.tween_method(_bring_home.bind(i), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_story.tween_callback(AudioManager.play_pen_tap) # the pin goes in
		_story.tween_callback(func() -> void: _web.card(_newcomers[i]).z_index = 0)
	_story.tween_method(func(k: float) -> void: _web.grow_strings(_newcomers, k), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_story.tween_callback(_finish_introduction)


func _hold_close(k: float) -> void:
	for i: int in range(_newcomers.size()):
		var card: Button = _web.card(_newcomers[i])
		card.scale = Vector2.ONE * _close_up_scale() * lerpf(1.10, 1.0, k)
		card.position = _close_up(i) - _web.card_size * 0.5
		card.rotation = lerpf(-0.05, -0.015, k) * (1.0 if i == 0 else -1.0)


func _bring_home(k: float, index: int) -> void:
	var id: StringName = _newcomers[index]
	var card: Button = _web.card(id)
	card.scale = Vector2.ONE * lerpf(_close_up_scale(), 1.0, k)
	card.position = _close_up(index).lerp(_web.home(id), k) - _web.card_size * 0.5
	card.rotation = lerpf(-0.015 * (1.0 if index == 0 else -1.0), deg_to_rad(People.ALL[id]["turn"]), k)
	if index == _newcomers.size() - 1: # the last one uncovers the board
		_web.show_others(_newcomers, k)


## Everything is in its place. A fast player gets here with one press.
func _finish_introduction() -> void:
	_stop_story()
	for i: int in range(_newcomers.size()):
		_web.card(_newcomers[i]).z_index = 0
		_bring_home(1.0, i)
	_sheet.position.y = 0.0
	_dim.color.a = DARK
	_web.show_others(_newcomers, 1.0)
	_web.grow_strings(_newcomers, 1.0)
	_web.show_new_tags(_newcomers, true)
	_ask.visible = true


func _stop_story() -> void:
	if _story != null and _story.is_valid():
		_story.kill()
	_is_moving = false


func _press() -> void:
	if _newcomers.is_empty():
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
		_newcomers = []
		closed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not _newcomers.is_empty():
		accept_event()
		_press()


func _unhandled_input(event: InputEvent) -> void:
	if ScreenStack.top_screen() == self and not _newcomers.is_empty() and event.is_action_pressed("interact"):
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
	_sheet = Control.new()
	_sheet.size = PaperLook.STAGE
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_sheet)
	var art := DeductionBoardModal._BoardArt.new()
	art.size = PaperLook.STAGE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(art)
	_web = PeopleWeb.new()
	_sheet.add_child(_web)
	_build_note()
	_ask = TypedSlip.new()
	_ask.text = tr("MORNING_NEXT")
	_ask.put_at(ASK_AT)
	_ask.visible = false
	_sheet.add_child(_ask)


## The paper on the right, like the one on the board with clues.
func _build_note() -> void:
	_note = Panel.new()
	_note.position = NOTE.position
	_note.size = NOTE.size
	_note.pivot_offset = NOTE.size * 0.5
	_note.rotation_degrees = 0.8
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_theme_stylebox_override("panel", PaperLook.sheet_box(PaperLook.PAPER, 16))
	_sheet.add_child(_note)
	var paper := TextureRect.new()
	paper.texture = PaperLook.surface("paper")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = NOTE.size
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.add_child(paper)
	_note_text = VBoxContainer.new()
	_note_text.position = Vector2(28.0, 42.0)
	_note_text.custom_minimum_size.x = 362.0
	_note_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_text.add_theme_constant_override("separation", 6)
	_note.add_child(_note_text)
	var tack := DeductionBoardModal._Pin.new()
	tack.position = NOTE.position + Vector2(NOTE.size.x * 0.5, 16.0)
	tack.color = Color(0.36, 0.52, 0.66)
	_sheet.add_child(tack)
