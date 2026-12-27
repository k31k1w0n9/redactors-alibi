class_name WrittenCards
extends Node

## Writes the words on the blank cards of a model: names on the post boxes, labels on the key board, numbers on the tapes.
## A model from tools/blender has its cards as own parts, "Card0", "Card1", ... This puts one flat picture before each of them.
## All cards of a room share one picture, which is drawn once. An empty word leaves the card empty.
## Letters: StrokeLetters, so no font and no picture file is needed.

const CELL := Vector2(384.0, 96.0)          # px for one card. A card is as wide as its cell or less
const COLUMNS: int = 4
const TYPED_INK := Color(0.055, 0.070, 0.095)
const PEN_INK := Color(0.050, 0.085, 0.200)

var _cards: Array[Dictionary] = []          # card, words, by_hand, px, mat, scale, high
var _view: SubViewport


## Every card of the model gets its word, in the order of the numbers in the node names.
## With one_size the longest word sets the size of the letters for all of them, as if one typewriter wrote the whole row.
func put(model: Node3D, words: Array[String], by_hand: bool, one_size: bool = false) -> void:
	var first: int = _cards.size()
	for n: Node in model.find_children("Card*", "MeshInstance3D", true, false):
		var card := n as MeshInstance3D
		var i: int = String(card.name).trim_prefix("Card").to_int()
		if i >= words.size():
			push_error("%s has no word for %s" % [model.name, card.name])
			continue
		card.set_meta(&"words", words[i])
		card.set_meta(&"by_hand", by_hand)
		if words[i] != "":
			_write(card, words[i], by_hand)
	var row: Array[Dictionary] = _cards.slice(first)
	var smallest: float = row.reduce(func(least: float, c: Dictionary) -> float: return minf(least, c["scale"]), INF)
	for card: Dictionary in row:
		if one_size:
			card["scale"] = smallest
		(card["card"] as Node3D).set_meta(&"letter_size", card["scale"] * _letter_high(by_hand) / CELL.y * card["high"]) # in metres


func _write(card: MeshInstance3D, words: String, by_hand: bool) -> void:
	var box: AABB = card.get_aabb()
	var upright: bool = box.size.y > box.size.x * 1.5 # a narrow card on the back of a tape: the line runs downwards
	var size := Vector2(box.size.y, box.size.x) if upright else Vector2(box.size.x, box.size.y)
	var quad := QuadMesh.new()
	quad.size = size * 0.98
	var mi := MeshInstance3D.new()
	mi.name = "Words"
	mi.mesh = quad
	mi.position = Vector3(box.get_center().x, box.get_center().y, box.end.z + 0.0004)
	mi.rotation_degrees.z = -90.0 if upright else 0.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.85
	mat.metallic_specular = 0.2
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = mat
	card.add_child(mi)
	var px := Vector2(minf(CELL.x, CELL.y * size.x / size.y), CELL.y)
	var scale: float = minf((px.x - 28.0) / StrokeLetters.width(words, 1.0, by_hand, 0.92), px.y * (0.66 if by_hand else 0.50) / _letter_high(by_hand))
	_cards.append({"card": card, "words": words, "by_hand": by_hand, "px": px, "mat": mat, "scale": scale, "high": quad.size.y})


func _letter_high(by_hand: bool) -> float:
	return 700.0 if by_hand else 560.0


## Draws the picture. Call it once, after the last put()
func finish() -> void:
	var rows: int = ceili(float(_cards.size()) / COLUMNS)
	var sheet := Vector2(CELL.x * COLUMNS, CELL.y * maxi(rows, 1))
	_view = SubViewport.new()
	_view.size = Vector2i(sheet)
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.msaa_2d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	var paper := Control.new()
	paper.size = sheet
	paper.draw.connect(_draw_sheet.bind(paper))
	_view.add_child(paper)
	for i: int in range(_cards.size()):
		var at: Vector2 = _cell(i)
		var px: Vector2 = _cards[i]["px"]
		var mat: StandardMaterial3D = _cards[i]["mat"]
		mat.uv1_scale = Vector3(px.x / sheet.x, px.y / sheet.y, 1.0)
		mat.uv1_offset = Vector3(at.x / sheet.x, at.y / sheet.y, 0.0)
		mat.albedo_texture = _view.get_texture()
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_view):
		return
	var picture: Image = _view.get_texture().get_image()
	if picture == null or picture.is_empty():
		return
	picture.generate_mipmaps() # or small letters flicker while you walk
	var kept: ImageTexture = ImageTexture.create_from_image(picture)
	for card: Dictionary in _cards:
		(card["mat"] as StandardMaterial3D).albedo_texture = kept
	_view.queue_free()


func _cell(i: int) -> Vector2:
	return Vector2((i % COLUMNS) * CELL.x, floorf(float(i) / COLUMNS) * CELL.y)


func _draw_sheet(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.735, 0.742, 0.710)) # old paper
	for i: int in range(_cards.size()):
		var words: String = _cards[i]["words"]
		var by_hand: bool = _cards[i]["by_hand"]
		var px: Vector2 = _cards[i]["px"]
		var high: float = _letter_high(by_hand)
		var scale: float = _cards[i]["scale"]
		var at: Vector2 = _cell(i) + Vector2((px.x - StrokeLetters.width(words, scale, by_hand, 0.92)) * 0.5, (px.y + high * scale) * 0.5)
		for s: Dictionary in StrokeLetters.write(words, at, scale, by_hand, 0.92, 0.06):
			StrokeLetters.draw_stroke(on, s, high * scale * (0.13 if by_hand else 0.135), PEN_INK if by_hand else TYPED_INK, by_hand)
