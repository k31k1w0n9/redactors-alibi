class_name ClueInspectModal
extends Control

## One clue or one person from close up: a large photo and its text on a sheet of paper.
## It opens when you pick up a clue, and with a right click on any photo: on the board, in the case book, in a talk.
## [Esc], the button or another right click close it.

const SHEET := Vector2(1330.0, 640.0)
const PHOTO := Vector2(680.0, 510.0)
const FACE := Vector2(400.0, 512.0)
const TEXT_WIDTH: float = 490.0

var _stage: Control
var _sheet: Panel
var _photo_holder: Control
var _title_label: Label
var _meta_label: Label
var _summary_label: Label
var _close_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	resized.connect(func() -> void: PaperLook.fit_stage(_stage, size))
	PaperLook.fit_stage(_stage, size)


func show_clue(clue: ClueResource) -> void:
	if clue == null:
		return
	var meta: String = clue.get_place_text()
	if CaseState.active_case == 2:
		meta = "Public: everybody knows this" if clue.is_public_known else "Secret: only you know this"
	_show(PaperLook.photo(clue.clue_id), PHOTO, tr(String(clue.title_key)), meta, CaseState.get_clue_text(clue))


func show_person(id: StringName) -> void:
	if People.has(id):
		_show(PaperLook.photo(People.ALL[id]["photo"]), FACE, People.words(id, "name"), People.words(id, "job"), People.words(id, "text"))


func text_fits() -> bool:
	return _summary_label.position.y + _summary_label.get_combined_minimum_size().y <= _close_btn.position.y


func _show(photo: Texture2D, photo_size: Vector2, title: String, meta: String, text: String) -> void:
	AudioManager.play_paper_rustle()
	for old: Node in _photo_holder.get_children():
		_photo_holder.remove_child(old)
		old.queue_free()
	var pic: Control = PaperLook.taped_photo(photo, photo_size, -0.9, 14.0)
	pic.position = Vector2(44.0 + (PHOTO.x - photo_size.x) * 0.5, 52.0)
	_photo_holder.add_child(pic)
	_title_label.text = title
	_meta_label.text = meta
	_summary_label.text = text


func focus_primary() -> void:
	_close_btn.grab_focus()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		ScreenStack.pop_screen()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0157, 0.0275, 0.0431, 0.82)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)

	_sheet = Panel.new()
	_sheet.size = SHEET
	_sheet.position = (PaperLook.STAGE - SHEET) * 0.5
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_theme_stylebox_override("panel", PaperLook.sheet_box(PaperLook.PAPER, 26))
	_stage.add_child(_sheet)
	var paper := TextureRect.new()
	paper.texture = PaperLook.surface("paper")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = SHEET
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(paper)
	_photo_holder = Control.new()
	_photo_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_photo_holder)

	var x: float = SHEET.x - TEXT_WIDTH - 44.0
	_title_label = PaperLook.label("", 42, PaperLook.INK, PaperLook.print_font())
	_meta_label = PaperLook.label("", 24, PaperLook.FAINT)
	_summary_label = PaperLook.label("", 30, PaperLook.INK)
	var y: float = 50.0
	for l: Label in [_title_label, _meta_label, _summary_label]:
		l.position = Vector2(x, y)
		l.custom_minimum_size.x = TEXT_WIDTH
		l.size.x = TEXT_WIDTH
		_sheet.add_child(l)
		y += 60.0
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_close_btn = Button.new()
	_close_btn.text = "OK [Esc]"
	_close_btn.add_theme_font_size_override("font_size", 22)
	_close_btn.size = Vector2(130.0, 52.0)
	_close_btn.position = SHEET - _close_btn.size - Vector2(40.0, 34.0)
	_close_btn.pressed.connect(func() -> void: ScreenStack.pop_screen())
	_sheet.add_child(_close_btn)
