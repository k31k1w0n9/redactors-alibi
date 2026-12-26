class_name KeyTips
extends Control

## The key lines of Case 1: each key is shown once, right when the player needs it, and gone for good once it was used.
## A key that the player already used is never shown. In Case 5 we learn who types these lines.

const LINES: Dictionary = {
	&"walk": "TIP_WALK", &"pick": "TIP_PICK", &"book": "TIP_BOOK",
	&"blank": "TIP_BLANK", &"board": "TIP_BOARD", &"string": "TIP_STRING",
}
const NO_CLUES: Array[StringName] = [Office304Builder.LIST, Office304Builder.LAMP] # you can look at them, and Hale thinks something. Nothing is picked up
const WAIT: float = 0.7                     # a line comes a moment after it is needed
const PATIENCE: float = 14.0                # lines about the book and the board go away if nobody wants them, and come back with the next clue
const WALKED: float = 0.6                   # metres

var _player: PlayerController
var _hud: HUDController
var _book: Control
var _board: Control
var _slip: TypedSlip
var _shown: StringName = &""
var _needed: StringName = &""
var _needed_for: float = 0.0
var _shown_for: float = 0.0
var _tired_at: int = -1                     # how many clues there were when a line was not wanted
var _walked: float = 0.0
var _last_place := Vector3.INF
var _aimed: StringName = &""


## All key lines as they stand on the screen, without the key brackets.
static func all_words() -> PackedStringArray:
	var out := PackedStringArray()
	for id: StringName in LINES:
		out.append(TypedSlip.plain(TranslationServer.translate(LINES[id])))
	return out


func setup(player: PlayerController, hud: HUDController, book: PrivateLedgerModal, board: Control) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player = player
	_hud = hud
	_book = book
	_board = board
	_slip = TypedSlip.new()
	_slip.modulate.a = 0.0
	add_child(_slip)
	player.aimed_clue_changed.connect(_on_aimed)
	player.clue_interacted.connect(func(id: StringName) -> void:
		if id not in NO_CLUES:
			CaseState.learn_key(&"pick")
	)
	book.blank_opened.connect(func() -> void: CaseState.learn_key(&"blank"))
	CaseState.board_links_changed.connect(func() -> void:
		if not CaseState.board_links.is_empty():
			CaseState.learn_key(&"string")
	)
	ScreenStack.stack_changed.connect(func(_open: bool) -> void:
		if ScreenStack.top_screen() == _book:
			CaseState.learn_key(&"book")
		elif ScreenStack.top_screen() == _board:
			CaseState.learn_key(&"board")
	)


## Which line is on the screen now. &"" = none.
func shown_tip() -> StringName:
	return _shown


func _on_aimed(clue_id: StringName, _prompt_key: StringName) -> void:
	_aimed = clue_id if clue_id not in NO_CLUES else &""
	_look()


func _process(delta: float) -> void:
	_watch_the_feet()
	_needed_for += delta
	_shown_for += delta
	_look()
	_slip.modulate.a = move_toward(_slip.modulate.a, 1.0 if _shown != &"" else 0.0, delta * (4.0 if _shown != &"" else 6.0))


func _watch_the_feet() -> void:
	if not _player.is_active or CaseState.knows_key(&"walk"):
		_last_place = Vector3.INF
		return
	var here: Vector3 = _player.global_position * Vector3(1.0, 0.0, 1.0)
	if _last_place != Vector3.INF:
		_walked += minf(here.distance_to(_last_place), 0.3)
	_last_place = here
	if _walked > WALKED:
		CaseState.learn_key(&"walk")


func _look() -> void:
	var now: StringName = _what_is_needed()
	if now != _needed:
		_needed = now
		_needed_for = 0.0
	var show: StringName = _needed if _needed_for >= WAIT or _needed == &"pick" or _needed == _shown else &""
	if show == &"book" or show == &"board":
		if _shown == show and _shown_for > PATIENCE:
			_tired_at = CaseState.count_picked_up()
		if _tired_at == CaseState.count_picked_up():
			show = &""
	if show != _shown:
		_shown = show
		_shown_for = 0.0
		if show != &"":
			_put(show)
	_hud.cover_prompt(_needed == &"pick")


func _what_is_needed() -> StringName:
	if CaseState.active_case != 1:
		return &""
	var top: Control = ScreenStack.top_screen()
	if top == _book:
		return &"blank" if not CaseState.knows_key(&"blank") and (_book as PrivateLedgerModal).has_open_blank() else &""
	if top == _board:
		return &"string" if not CaseState.knows_key(&"string") else &""
	if top != null or not _player.is_active:
		return &""
	if not CaseState.knows_key(&"pick") and _aimed != &"":
		return &"pick"
	if not CaseState.knows_key(&"walk"):
		return &"walk"
	if not CaseState.knows_key(&"book"):
		return &"book" if CaseState.count_picked_up() >= 1 else &""
	if not CaseState.knows_key(&"board"):
		return &"board" if CaseState.count_picked_up() >= 2 else &""
	return &""


func _put(id: StringName) -> void:
	_slip.text = tr(String(LINES[id]))
	_slip.rotation_degrees = -0.7
	match id:
		&"string":
			_slip.put_at(Vector2(size.x * 0.5, 46.0))
		&"blank": # on the empty part of the page, under the blanks
			var zoom: float = minf(size.x / PaperLook.STAGE.x, size.y / PaperLook.STAGE.y)
			_slip.put_at(size * 0.5 + (Vector2(1300.0, 712.0) - PaperLook.STAGE * 0.5) * zoom)
		_:
			_slip.put_at(Vector2(size.x * 0.5, size.y - 78.0))
	AudioManager.play_paper_rustle()
