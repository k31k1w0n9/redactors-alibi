class_name PeopleWeb
extends Control

## Photos of people, and red strings with a few words between them. The board that introduces somebody new uses it,
## and so does the page with people in the case book.
##
## Who hangs here is only a list. Take one name out, and the photo and its strings are gone without a trace.
## The strings run behind the photos, so no string crosses a face.

signal pointed(id: StringName)              # the mouse or the keyboard is on a photo
signal zoom_wanted(id: StringName)          # right click

const STRIP: float = 44.0
const WHITE := Color(0.93, 0.945, 0.96)

var card_size := Vector2(206.0, 300.0)
var places: Dictionary = {}                 # id -> middle of the photo. Empty: as in People.ALL
var facts: Dictionary = {}                  # id -> {"text", "is_sure"}: one line under the name. Only the case book has them
var fact_height: float = 0.0
var name_size: int = 24
var tag_size: int = 23

var _people: Array[StringName] = []
var _cards: Dictionary[StringName, Button] = {}
var _strings: _Ties
var _card_layer: Control
var _pin_layer: Control
var _tag_layer: Control


func _init() -> void:
	size = PaperLook.STAGE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strings = _layer(_Ties.new()) as _Ties
	_strings.web = self
	_card_layer = _layer(Control.new())
	_pin_layer = _layer(Control.new())
	_tag_layer = _layer(Control.new())


func _layer(c: Control) -> Control:
	c.size = PaperLook.STAGE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


## Hangs up these people and nobody else.
func show_people(ids: Array[StringName]) -> void:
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


func people() -> Array[StringName]:
	return _people


func ties() -> Array:
	return _strings.ties


func card(id: StringName) -> Button:
	return _cards.get(id)


func home(id: StringName) -> Vector2:
	return places.get(id, People.ALL[id]["at"])


# --- while somebody new is shown ----------------------------------------------------------------------------

## Draws only a part of the strings of these people. They start at the new photo.
func grow_strings(ids: Array[StringName], amount: float) -> void:
	for id: StringName in ids:
		_strings.grow(id, amount)


## Everything that hung there before.
func show_others(ids: Array[StringName], amount: float) -> void:
	for id: StringName in _cards:
		_cards[id].modulate.a = 1.0 if ids.has(id) else amount
	for layer: Control in [_strings, _pin_layer, _tag_layer]:
		layer.modulate.a = amount


func show_new_tags(ids: Array[StringName], is_shown: bool) -> void:
	for i: int in range(_strings.ties.size()):
		if ids.has(_strings.ties[i][0]) or ids.has(_strings.ties[i][1]):
			(_tag_layer.get_child(i) as Control).visible = is_shown
			for pin: Node in _pin_layer.get_children():
				if pin.get_meta(&"tie", -1) == i:
					(pin as Control).visible = is_shown


# --- for the checks ----------------------------------------------------------------------------------------

func photo_count() -> int:
	return _card_layer.get_child_count()


func tag_count() -> int:
	return _tag_layer.get_child_count()


func name_under(id: StringName) -> String:
	return (_cards[id].get_node("Name") as Label).text


func fact_under(id: StringName) -> String:
	var l := _cards[id].get_node_or_null("Fact") as Label
	return l.text if l != null else ""


func fact_fits(id: StringName) -> bool:
	var l := _cards[id].get_node_or_null("Fact") as Label
	return l == null or l.size.x <= card_size.x and l.get_line_count() * (l.get_line_height() - 3.0) <= fact_height + 1.0


func photo_rect(id: StringName) -> Rect2:
	return get_global_transform() * Rect2(home(id) - card_size * 0.5, card_size)


func tag_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for tag: Control in _tag_layer.get_children():
		out.append(get_global_transform() * Rect2(tag.position, tag.size))
	return out


func name_rect(id: StringName) -> Rect2:
	var label: Label = _cards[id].get_node("Name") as Label
	var wide: float = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	var middle: Vector2 = home(id) - card_size * 0.5 + label.position + label.size * 0.5
	return Rect2(middle - Vector2(wide * 0.5, 11.0), Vector2(wide, 22.0))


func pin_places() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pin: Control in _pin_layer.get_children():
		out.append(pin.position)
	return out


# --- building ----------------------------------------------------------------------------------------------

func _add_card(id: StringName) -> void:
	var b := Button.new()
	b.name = String(id)
	b.size = card_size
	b.pivot_offset = card_size * 0.5
	b.position = home(id) - card_size * 0.5
	b.rotation_degrees = People.ALL[id]["turn"]
	for state: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var is_lit: bool = state != "normal"
		b.add_theme_stylebox_override(state, PaperLook.sheet_box(Color.TRANSPARENT if state == "focus" else WHITE, 0 if state == "focus" else 12, PaperLook.RED if is_lit else WHITE, 4))
	b.mouse_entered.connect(pointed.emit.bind(id))
	b.focus_entered.connect(pointed.emit.bind(id))
	b.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			b.accept_event()
			zoom_wanted.emit(id)
	)
	_card_layer.add_child(b)
	_cards[id] = b
	var below: float = STRIP + 14.0 + fact_height
	var pic := TextureRect.new()
	pic.texture = PaperLook.photo(People.ALL[id]["photo"])
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.position = Vector2(10.0, 10.0)
	pic.size = card_size - Vector2(20.0, below)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(pic)
	b.add_child(PaperLook.soft_edge(Rect2(pic.position, pic.size), WHITE))
	var label := PaperLook.label(People.short_name(id), name_size, PaperLook.INK)
	label.name = "Name"
	label.position = Vector2(4.0, card_size.y - STRIP - 2.0 - fact_height)
	label.size = Vector2(card_size.x - 8.0, STRIP)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(label)
	if facts.has(id):
		var is_sure: bool = facts[id]["is_sure"]
		var fact := PaperLook.label("", 19, PaperLook.INK if is_sure else PaperLook.PEN, null if is_sure else PaperLook.pen_font())
		fact.name = "Fact"
		fact.position = Vector2(8.0, card_size.y - fact_height - 8.0)
		fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fact.custom_minimum_size = Vector2(card_size.x - 16.0, fact_height)
		fact.size = fact.custom_minimum_size
		fact.text = facts[id]["text"] # last, or the label is as wide as its words
		fact.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fact.add_theme_constant_override("line_spacing", -3)
		b.add_child(fact)


## The words on a string: a small paper in its middle. And a pin at each end.
func _add_tag(index: int) -> void:
	var tie: Array = _strings.ties[index]
	var words: Label = PaperLook.label(People.tie_words(tie), tag_size, PaperLook.PEN, PaperLook.pen_font())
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
	var web: PeopleWeb
	var ties: Array = []
	var _amount: Array[float] = []

	func show_ties(new_ties: Array) -> void:
		ties = new_ties
		curves.clear()
		_amount.clear()
		for tie: Array in ties:
			var a: Vector2 = web.home(tie[0])
			var b: Vector2 = web.home(tie[1])
			curves.append(hang(_edge(a, b), _edge(b, a), 0.55))
			_amount.append(1.0)
		queue_redraw()

	func grow(id: StringName, amount: float) -> void:
		for i: int in range(ties.size()):
			if id in ties[i]:
				_amount[i] = amount
				if ties[i][0] != id and curves[i][0].distance_to(web.home(ties[i][0])) < curves[i][0].distance_to(web.home(id)):
					curves[i].reverse()
		queue_redraw()

	## Where the small paper hangs: in the middle, or where People.TIES says (0..1, counted from the first person).
	func middle(index: int) -> Vector2:
		var line: PackedVector2Array = curves[index]
		var along: float = float(ties[index][3]) if ties[index].size() > 3 else 0.5
		if line[0].distance_squared_to(web.home(ties[index][0])) > line[0].distance_squared_to(web.home(ties[index][1])):
			along = 1.0 - along
		return line[clampi(roundi((line.size() - 1) * along), 0, line.size() - 1)]

	## Where the way from one photo to another leaves the first photo.
	func _edge(from: Vector2, to: Vector2) -> Vector2:
		var way: Vector2 = to - from
		var half: Vector2 = web.card_size * 0.5 - Vector2(7.0, -3.0) # the names stand low on the photos
		var k: float = minf(half.x / absf(way.x) if absf(way.x) > 0.01 else INF, half.y / absf(way.y) if absf(way.y) > 0.01 else INF)
		return from + way * k

	func _draw() -> void:
		for i: int in range(curves.size()):
			var points: PackedVector2Array = curves[i].slice(0, maxi(2, roundi(curves[i].size() * _amount[i])))
			if _amount[i] > 0.0:
				_shadow(points)
				_thread(points, 5.4, 0.0)
