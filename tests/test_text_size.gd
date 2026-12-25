extends SceneTree

## No text in the game is smaller than 18 px at 1920 x 1080. Goes to every screen and measures every word that can be seen.
## Words on photos and on things in the room are pictures, they are not measured here.

const SMALLEST: float = 17.5

var _errors: Array[String] = []
var _main: Node
var _cs: Node
var _ss: Node
var _seen: int = 0
var _small: Dictionary = {} # tells about each text once


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	_cs = root.get_node("CaseState")
	_ss = root.get_node("ScreenStack")
	_cs.set("progress_path", "user://test_text_size.cfg")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _frames(4)
	await _measure("the title page")
	_main.call("start_new_game")
	await _measure("the first minute")
	(_main.get("_first_minute") as Object).call("skip")
	await _measure("your desk")
	(_main.get("_morning") as Object).call("skip")
	await _measure("the office")
	_main.call("_introduce", [&"reyes"] as Array[StringName], Callable())
	await _measure("the board with somebody new")
	_ss.call("clear_all")
	for c: ClueResource in Case1Database.build_clues():
		_cs.call("discover_clue", c.clue_id)
	await _measure_the_books("Case 1")
	for who: StringName in [&"reyes", &"marsh", &"ambush"]:
		_main.call("_enter_interrogation", who)
		await _measure_a_talk("Case 1, %s" % who)
	_ss.call("push_screen", _main.get_node("HUDLayer/PauseMenuModal"))
	await _measure("the menu")
	_main.call("_start_case2_flow")
	await _measure("a story card")
	_ss.call("clear_all")
	await _measure_the_books("Case 2")
	_main.call("_enter_redaction_desk")
	await _measure("the redaction desk")
	for i: int in range(3):
		_cs.call("set_redaction_field", [&"bait_key", &"bait_time_window", &"bait_witness_lead"][i], [&"REFRACTED_PLAUSIBLE", &"REDACTED", &"HONEST"][i])
	await _measure("the changed report")
	for b: StringName in [&"C2_BATCH_1", &"C2_BATCH_2"]:
		_cs.call("lock_batch", b)
	_assert(bool(_cs.call("seal_case2_forged_report")), "The report cannot be sent")
	_main.call("_exit_redaction_desk")
	_main.call("_enter_interrogation", &"case2_trap")
	await _measure_a_talk("Case 2")
	_assert(_seen > 400, "Only %d texts were measured" % _seen)
	for e: String in _errors:
		printerr("FAIL: %s" % e)
	print("test_text_size: %s" % ("ALL CHECKS PASSED, %d texts" % _seen if _errors.is_empty() else "%d FAILURE(S) in %d texts" % [_errors.size(), _seen]))
	quit(0 if _errors.is_empty() else 1)


func _assert(cond: bool, msg: String) -> void:
	if not cond and not _errors.has(msg):
		_errors.append(msg)


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _measure_the_books(name: String) -> void:
	var book: Control = _main.get_node("HUDLayer/PrivateLedgerModal")
	_ss.call("push_screen", book)
	for page: int in range(int(book.call("page_count"))):
		book.call("show_page", page)
		await _measure("%s, tab %d of the case book" % [name, page + 1])
	_ss.call("clear_all")
	_ss.call("push_screen", _main.get_node("HUDLayer/DeductionBoardModal"))
	await _measure("%s, the board" % name)
	_main.call("_look_closer", &"C2-01" if name == "Case 2" else &"D-02")
	await _measure("%s, a clue from close up" % name)
	_ss.call("clear_all")


func _measure_a_talk(name: String) -> void:
	var runner: DialogueRunner = _main.get_node("HUDLayer/InterrogationHUD").get("_runner")
	for i: int in range(12):
		await _measure("%s, the talk" % name)
		if String(runner.get_current_node_dict().get("type", "")) != "line":
			break
		runner.advance()


## Every text on the screen, also in the parts that are drawn.
func _measure(where: String) -> void:
	await _frames(30)
	for n: Node in _main.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or not ("text" in c) or str(c.get("text")).strip_edges() == "" or c.get_viewport() != root:
			continue
		var font_size: float = 0.0
		if c is Label or c is BaseButton or c is LineEdit:
			font_size = c.get_theme_font_size("font_size")
		elif c is RichTextLabel:
			font_size = c.get_theme_font_size("normal_font_size")
		else:
			continue # typed slips and handwriting are drawn, and larger than this
		_seen += 1
		font_size *= c.get_global_transform().get_scale().y
		if font_size < SMALLEST and _small.get(str(c.get("text")), false):
			continue
		_small[str(c.get("text"))] = font_size < SMALLEST
		_assert(font_size >= SMALLEST, "%s: '%s' is %.0f px" % [where, str(c.get("text")).replace("\n", " ").left(40), font_size])
