class_name ClueCard
extends Button

## A clue as a small photo with its name under it. Used in the case book, and in a talk when you show clues.
## Left click is up to the screen it lies on. Right click asks for a closer look.

signal zoom_wanted(clue_id: StringName)
signal pointed(clue_id: StringName)         # the mouse or the keyboard is on it
signal left(clue_id: StringName)            # and now it is gone

const WHITE := Color(0.93, 0.945, 0.96)
const POINTED := Color(0.36, 0.56, 0.74)
const BORDER: float = 6.0

var clue_id: StringName = &""
var is_picked: bool = false:
	set(value):
		is_picked = value
		_style()

var _name_label: Label
var _name_height: float = 0.0


static func make(clue: ClueResource, card_size: Vector2, name_height: float = 48.0) -> ClueCard:
	var card := ClueCard.new()
	card.clue_id = clue.clue_id
	card._name_height = name_height
	card.custom_minimum_size = card_size
	card.size = card_size
	card.pivot_offset = card_size * 0.5
	var pic := TextureRect.new()
	pic.texture = PaperLook.photo(clue.clue_id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.position = Vector2(BORDER, BORDER)
	pic.size = card_size - Vector2(BORDER * 2.0, BORDER * 2.0 + name_height)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pic)
	card._name_label = PaperLook.label("", 18, PaperLook.INK, narrow_font())
	card._name_label.position = Vector2(3.0, card_size.y - name_height - 4.0)
	card._name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card._name_label.custom_minimum_size = Vector2(card_size.x - 6.0, name_height)
	card._name_label.size = card._name_label.custom_minimum_size
	card._name_label.text = TranslationServer.translate(clue.title_key) # last, or the label is as wide as its words
	card._name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card._name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card._name_label.add_theme_constant_override("line_spacing", -4)
	card.add_child(card._name_label)
	card._style()
	card.mouse_entered.connect(func() -> void: card.pointed.emit(card.clue_id))
	card.focus_entered.connect(func() -> void: card.pointed.emit(card.clue_id))
	card.mouse_exited.connect(func() -> void: card.left.emit(card.clue_id))
	card.focus_exited.connect(func() -> void: card.left.emit(card.clue_id))
	return card


static func narrow_font() -> Font:
	var f := FontVariation.new()
	f.base_font = ThemeDB.fallback_font
	f.variation_transform = Transform2D(Vector2(0.88, 0.0), Vector2(0.0, 1.0), Vector2.ZERO)
	return f


func shown_name() -> String:
	return _name_label.text


func name_fits() -> bool:
	return _name_label.size.x <= size.x - 5.0 and _name_label.get_line_count() * (_name_label.get_line_height() - 4.0) <= _name_height + 1.0


func _style() -> void:
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var edge: Color = PaperLook.RED if is_picked else WHITE if state == "normal" else POINTED
		var box := PaperLook.sheet_box(Color.TRANSPARENT if state == "focus" else WHITE, 0 if state == "focus" else 8, edge, 4)
		add_theme_stylebox_override(state, box)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		zoom_wanted.emit(clue_id)
