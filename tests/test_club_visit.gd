extends SceneTree

## The evening at the Civic Club inside the real game (look/club-plan.md of the project files): the way there, every talk, your locker,
## the bout, the teacher's book and the way back. The bout itself has its own checks: test_fencing.gd and test_club_bout.gd.

const TEST_PROGRESS: String = "user://test_club_visit.cfg"
const TEST_SAVE: String = "user://test_club_visit_save.json"
const Players := preload("res://tests/fencing_players.gd")

var _errors: Array[String] = []
var _finished: bool = false
var _main: Node
var _cs: Node
var _ss: Node
var _said: PackedStringArray = []
var _tr: Callable = func(key: String) -> String: return String(TranslationServer.translate(key))


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	_cs = root.get_node("CaseState")
	_ss = root.get_node("ScreenStack")
	_cs.set("progress_path", TEST_PROGRESS)
	_cs.set("save_path", TEST_SAVE)
	for check: String in [
		"_check_marsh_is_not_in_her_office", "_check_the_map_shows_the_way", "_check_the_whole_evening", "_check_the_locker_first", "_check_you_can_win",
		"_check_you_can_leave_and_come_back", "_check_the_menu_stops_the_club", "_check_no_way_out_leaves_the_club_behind", "_check_old_saved_games",
		"_check_saving_inside", "_check_two_gloves", "_check_the_locker_cards", "_check_the_score_sheet", "_check_nobody_is_in_your_locker", "_check_the_light_is_everywhere", "_check_the_evening_in_city_hall", "_check_the_words",
	]:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(check):
			continue
		var before: int = _errors.size()
		await _boot()
		_finished = false
		await call(check)
		_assert(_finished, "%s stopped early" % check)
		print("  %s: %s" % ["OK" if _errors.size() == before else "FAILED", check.trim_prefix("_check_").replace("_", " ")])
		Engine.time_scale = 1.0
		_ss.call("clear_all")
		_main.queue_free()
		await process_frame
		await process_frame
	for path: String in [TEST_SAVE, TEST_PROGRESS]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for e: String in _errors:
		printerr("FAIL: %s" % e)
	print("test_club_visit: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
	quit(0 if _errors.is_empty() else 1)


# --- helpers -----------------------------------------------------------------------------------------------

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


func _boot() -> void:
	_ss.call("clear_all")
	_cs.call("reset_case")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_ss.call("clear_all")
	_cs.call("meet_everybody_from_the_desk")
	_cs.call("meet", &"reyes")
	for i: int in range(4):
		await physics_frame


func _club() -> Variant: # ClubVisit. Its name can not stand here, because this file is read before the game
	return _main.get("_club")


func _const(script: String, id: String) -> Variant:
	return (load(script) as GDScript).get_script_constant_map()[id]


func _place(id: String) -> Vector3:
	return _const("res://scenes/club/club_visit.gd", id)


func _player() -> Variant:
	return _main.get("_player")


func _hud() -> Control:
	return _main.get("_hud")


func _goal() -> String:
	return (_hud().get("_goal_label") as Label).text


func _key(code: Key) -> void:
	for is_down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = is_down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await process_frame


func _until(is_true: Callable, what: String, seconds: float = 20.0) -> bool:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if is_true.call():
			return true
		await process_frame
	_assert(false, "This never came: %s" % what)
	return false


## Stands somewhere in the club and looks at something. Places as in ClubHall.
func _stand(at: Vector3, look_at: Vector3) -> void:
	var p: Variant = _player()
	p.global_position = _club().world.to_global(at)
	p.velocity = Vector3.ZERO
	var way: Vector3 = _club().world.to_global(look_at) - (p.global_position + Vector3(0, 1.58, 0))
	p.look(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	for i: int in range(3):
		await physics_frame


func _aims_at() -> StringName:
	return _player().get("_last_clue_id")


## Presses [E] through a talk until you can walk again. Remembers every line.
func _listen() -> void:
	var end: int = Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < end:
		await process_frame
		if not _ss.call("is_modal_open") or _club().step == &"BOUT":
			return
		if _ss.call("top_screen") == _main.get("_people"):
			var board: Node = _main.get("_people")
			if board.call("is_waiting"):
				_said.append("(board: %s)" % " / ".join(board.call("note_words")).replace("\n", " "))
				await _key(KEY_E)
		elif _club().is_waiting():
			var line: String = _club().talk.line_text()
			if line != "" and (_said.is_empty() or _said[-1] != line):
				_said.append(line)
			await _key(KEY_E)
	_assert(false, "A talk never ends. Last line: %s" % (_said[-1] if not _said.is_empty() else "-"))


func _to_the_club() -> void:
	_said.clear()
	_cs.call("discover_clue", &"T-01")
	_cs.call("discover_clue", &"P-08")
	Engine.time_scale = 6.0
	_main.call("_go_to_club")
	await process_frame
	await process_frame
	await _key(KEY_ESCAPE) # skips the card
	await _until(func() -> bool: return _club() != null and _club().is_inside() and _club().talk.darkness() <= 0.0, "the lockers")
	for i: int in range(3):
		await physics_frame


func _meet_the_teacher() -> void:
	await _stand(Vector3(0.9, 0.0, 1.9), Vector3(-0.6, 1.2, 3.0))
	await _until(func() -> bool: return _ss.call("is_modal_open"), "the talk with the teacher")
	await _listen()


func _open_locker() -> void:
	await _stand(Vector3(4.95, 0.0, 4.95), _club().lockers.locker_place())
	_assert(_aims_at() == &"club_locker", "You can not open your locker (you aim at '%s')" % _aims_at())
	await _key(KEY_E)
	await _listen()


## who_wins: a player of tests/fencing_players.gd fences for you.
func _fence(good: bool) -> void:
	await _stand(Vector3(2.0, 0.0, 1.45), Vector3(2.0, 1.2, 0.0))
	_assert(_aims_at() == &"club_marsh", "You can not fence with Sterling (you aim at '%s')" % _aims_at())
	await _key(KEY_E)
	await _listen()
	_assert(_club().step == &"BOUT", "The bout does not start, the visit is at %s" % _club().step)
	if good:
		_club().bout.helper = Players.new(_club().bout.bout, &"good")
	await _until(func() -> bool: return _club().step != &"BOUT", "the end of the bout", 90.0)
	await _listen()


# --- checks -------------------------------------------------------------------------------------------------

func _check_marsh_is_not_in_her_office() -> void:
	_assert(not _cs.call("needs_club"), "The club comes before Reyes")
	_cs.call("discover_clue", &"T-01")
	_assert(_cs.call("needs_club") and _goal() == _tr.call("CLUB_GOAL_GO"), "The goal after Reyes is: %s" % _goal())
	await _key(KEY_I)
	_assert(not _main.get("_in_interrogation"), "[I] still opens Sterling's office")
	_assert((_hud().get("_toast_label") as Label).text == _tr.call("CLUB_NOT_HERE"), "[I] does not say where Sterling is")
	_cs.call("set_flag", &"club_visited", true)
	_main.call("_exit_interrogation")
	_assert(_goal().contains("[I]"), "After the club, the goal is: %s" % _goal())
	await _key(KEY_I)
	_assert(_main.get("_in_interrogation"), "After the club, [I] does not open Sterling's office")
	_finished = true


func _check_the_map_shows_the_way() -> void:
	var map := (_main.get("_office") as Node3D).to_global(_const("res://scenes/world/office_304_builder.gd", "MAP_AT"))
	var p: Variant = _player()
	var aim: Callable = func() -> void:
		p.global_position = map + Vector3(1.5, -map.y, 0.0)
		var way: Vector3 = map - (p.global_position + Vector3(0, 1.58, 0))
		p.look(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
		for i: int in range(4):
			await physics_frame
	await aim.call()
	_assert(_aims_at() == &"P-08", "Before Reyes the map gives '%s', not its clue" % _aims_at())
	_cs.call("discover_clue", &"T-01")
	await aim.call()
	_assert(_aims_at() == &"P-08", "You never looked at the map, but it is not the clue any more")
	await _key(KEY_E)
	_assert(_cs.call("has_clue", &"P-08") and _club() == null, "The first [E] does not give the clue")
	await _key(KEY_ESCAPE)
	await aim.call()
	_assert(_aims_at() == _const("res://scenes/club/club_way.gd", "ID"), "The map does not show the way (you aim at '%s')" % _aims_at())
	_assert((_hud().get("_prompt_label") as Label).text == "[E] " + _tr.call("CLUB_GO"), "The map says: %s" % (_hud().get("_prompt_label") as Label).text)
	await _key(KEY_E)
	_assert(_main.call("_story_is_open"), "No card on the way to the club")
	var card: Node = _main.get("_overnight_modal")
	_assert((card.get("_headline_label") as Label).text == _tr.call("CLUB_CARD_PLACE"), "The card has no name")
	_finished = true


func _check_the_whole_evening() -> void:
	var stood_at: Vector3 = _player().global_position
	await _to_the_club()
	_assert((_hud().get("_room_label") as Label).text == _tr.call("CLUB_PLACE_LOCKERS"), "The bar says: %s" % (_hud().get("_room_label") as Label).text)
	_assert(_club().bout.practice, "Nobody fences when you come in")
	_assert(not (_main.get("_office") as Node3D).visible, "City Hall is still drawn")
	_assert(not (_hud().get("_room_tag") as Control).visible, "The tag 304 hangs in the club")
	await _meet_the_teacher()
	_assert(_cs.call("has_met", &"varga"), "Mr. Varga is not on the board")
	_assert(_goal() == _tr.call("CLUB_GOAL_MASK"), "After the teacher, the goal is: %s" % _goal())
	_assert((_hud().get("_room_label") as Label).text == _tr.call("CLUB_PLACE_HALL"), "The bar says: %s" % (_hud().get("_room_label") as Label).text)
	await _stand(Vector3(2.0, 0.0, 1.45), Vector3(2.0, 1.2, 0.0))
	_assert(_aims_at() == &"", "You can fence without a mask")
	await _open_locker()
	_assert(_club().has_mask and not _club().lockers.mask.visible, "The mask is still in the locker")
	_assert(_club().lockers.find_children("*Glove*", "", true, false).is_empty(), "A glove lies in the locker. The hint is only on the bench")
	_assert(not _club().bout.practice, "The two members still fence")
	_assert(_goal() == _tr.call("CLUB_GOAL_FENCE"), "With the mask, the goal is: %s" % _goal())
	await _stand(_place("MEMBER_AT") + Vector3(-1.2, 0.0, 0.9), _place("MEMBER_AT") + Vector3(0, 1.2, 0))
	_assert(_aims_at() == &"club_member", "You can not talk to the other member (you aim at '%s')" % _aims_at())
	await _key(KEY_E)
	await _listen()
	_assert(_said[-1] == _tr.call("CLUB_MEMBER_NO"), "The other member says: %s" % _said[-1])
	await _fence(false)
	for key: String in ["CLUB_VARGA_MEMBERS", "CLUB_VARGA_MANY", "CLUB_VARGA_FREE", "CLUB_VARGA_GLOVE", "CLUB_VARGA_WHO", "CLUB_GLOVE_LEFT", "CLUB_HALE_LOCKER", "CLUB_MARSH_FENCE", "CLUB_VARGA_FOOT", "CLUB_VARGA_TOUCHE", "CLUB_VARGA_SALUTE", "CLUB_VARGA_HERS", "CLUB_VARGA_LOST", "CLUB_VARGA_TUESDAY", "CLUB_MARSH_ASK"]:
		_assert(_said.has(_tr.call(key)), "This line never came: %s" % key)
	_assert(not _said.has(_tr.call("CLUB_VARGA_WON")), "You lost, but he says that nobody beats her")
	_assert(_cs.call("get_flag_bool", &"club_visited") and _club().is_over, "The visit is not remembered")
	_assert((_hud().get("_toast_label") as Label).text == _tr.call("CLUB_NEW_LINE"), "No message about the new line")
	var bill: Resource = (load("res://data/case1_database.gd") as GDScript).get_clue_by_id(&"D-06")
	_assert(String(_cs.call("get_clue_text", bill)).ends_with(_tr.call("CLUE_D06_CLUB")), "The club bill has no new line")
	_assert(_goal().contains("[I]"), "At the end, the goal is: %s" % _goal())
	# the teacher shows his book again, if you want
	await _stand(Vector3(-0.5, 0.0, 1.5), _place("SEAT") + Vector3(0, 0.9, 0))
	_assert(_aims_at() == &"club_varga", "You can not talk to the teacher again")
	await _key(KEY_E)
	await _listen()
	await _go_home()
	_assert(_player().global_position.distance_to(stood_at) < 0.1, "You do not come back to the place where you left")
	await _key(KEY_I)
	_assert(_main.get("_in_interrogation"), "Sterling is not in her office after the club")
	_finished = true


func _go_home() -> void:
	await _stand(Vector3(7.6, 0.0, 5.02), Vector3(8.7, 1.2, 5.02))
	_assert(_aims_at() == &"club_back", "The back door does not open (you aim at '%s')" % _aims_at())
	await _key(KEY_E)
	await _until(func() -> bool: return _club() == null, "City Hall")
	await process_frame
	await physics_frame
	_assert((_main.get("_office") as Node3D).visible and _player().camera.environment == null, "City Hall does not look like before")
	_assert((_hud().get("_room_tag") as Control).visible and _hud().visible, "The bar at the top is not back")


## You may open your locker before you talk to anybody.
func _check_the_locker_first() -> void:
	await _to_the_club()
	await _open_locker()
	_assert(_club().bout.practice, "The two members must still fence, because the teacher can not say who is Sterling")
	await _stand(Vector3(2.0, 0.0, 1.45), Vector3(2.0, 1.2, 0.0))
	_assert(_aims_at() == &"", "You can fence before anybody spoke to you")
	await _meet_the_teacher()
	_assert(not _club().bout.practice and _goal() == _tr.call("CLUB_GOAL_FENCE"), "After both, the goal is: %s" % _goal())
	await _stand(Vector3(2.0, 0.0, 1.45), Vector3(2.0, 1.2, 0.0))
	_assert(_aims_at() == &"club_marsh", "After both you can not fence")
	_finished = true


func _check_you_can_win() -> void:
	await _to_the_club()
	await _meet_the_teacher()
	await _open_locker()
	for i: int in range(4): # the good player wins nearly always
		seed(11 + i)
		await _fence(true)
		if _club().result.won:
			break
		_cs.call("set_flag", &"club_visited", false)
		_club().close()
		_main.set("_club", null)
		await _to_the_club() # the teacher knows you now, so he does not talk to you a second time
		await _open_locker()
	_assert(_club().result.won, "The good player never wins")
	for key: String in ["CLUB_VARGA_WON", "CLUB_VARGA_PRIZE", "CLUB_VARGA_TUESDAY", "CLUB_MARSH_ASK"]:
		_assert(_said.has(_tr.call(key)), "You win, but this line never came: %s" % key)
	_assert(_cs.call("get_flag_bool", &"club_visited"), "You win, but the visit is not remembered")
	_finished = true


func _check_you_can_leave_and_come_back() -> void:
	await _to_the_club()
	await _meet_the_teacher()
	await _go_home()
	_assert(_cs.call("needs_club") and _goal() == _tr.call("CLUB_GOAL_GO"), "You left too early, but the goal is: %s" % _goal())
	await _to_the_club()
	_said.clear()
	await _open_locker()
	if not _club().has_mask:
		_assert(false, "The second time, there is no mask")
	await _stand(Vector3(2.0, 0.0, 1.45), Vector3(2.0, 1.2, 0.0))
	_assert(_aims_at() == &"club_marsh", "The second time you can not fence")
	_finished = true


func _check_the_menu_stops_the_club() -> void:
	await _to_the_club()
	await _meet_the_teacher()
	await _open_locker()
	await _stand(Vector3(2.0, 0.0, 1.45), Vector3(2.0, 1.2, 0.0))
	await _key(KEY_E)
	await _listen()
	_assert(_club().step == &"BOUT", "No bout")
	await _key(KEY_TAB)
	_assert(_ss.call("top_screen") == _club(), "[Tab] opens the case book in the middle of the bout")
	await _key(KEY_ESCAPE)
	_assert(_ss.call("top_screen") == _main.get("_pause_modal"), "[Esc] does not open the menu in the bout")
	await process_frame
	var clock: float = _club().bout.bout.now
	for i: int in range(20):
		await process_frame
	_assert(is_equal_approx(_club().bout.bout.now, clock), "The bout goes on behind the menu")
	await _key(KEY_ESCAPE)
	await process_frame
	_assert(_ss.call("top_screen") == _club(), "The menu does not close")
	for i: int in range(20):
		await process_frame
	_assert(_club().bout.bout.now > clock, "The bout does not go on after the menu")
	_finished = true


## The menu can throw you out of the club in the middle of everything.
func _check_no_way_out_leaves_the_club_behind() -> void:
	for way: String in ["show_title", "start_new_game", "_restart_case1_flow", "_start_case2_flow", "_on_state_loaded"]:
		await _to_the_club()
		_main.call(way)
		await process_frame
		await process_frame
		_assert(_club() == null, "%s leaves you in the club" % way)
		_assert((_main.get("_office") as Node3D).visible, "%s: City Hall is not drawn" % way)
		_assert((_main.get("_world") as Node).find_child("CivicClub", true, false) == null if _main.get("_world") != null else root.find_child("CivicClub", true, false) == null, "%s: the club is still there" % way)
		_assert(_player().global_position.x < 30.0, "%s: you still stand in the club" % way)
		_ss.call("clear_all")
		_cs.call("reset_case")
		_cs.call("meet_everybody_from_the_desk")
		await process_frame
	_finished = true


## A game that was saved before the club was built.
func _check_old_saved_games() -> void:
	_cs.call("discover_clue", &"T-01")
	_cs.call("set_flag", &"case1_marsh_cornered", true)
	_assert(not _cs.call("needs_club"), "Sterling is caught already, but the game wants the club")
	_assert(not _goal().contains("Club"), "Sterling is caught already, but the goal is: %s" % _goal())
	_cs.call("reset_case")
	_cs.call("start_case2")
	_assert(not _cs.call("needs_club"), "Case 2 wants the club")
	_finished = true


## Saved in the club: you start again in City Hall, and the club waits for you.
func _check_saving_inside() -> void:
	await _to_the_club()
	await _meet_the_teacher()
	_cs.call("save_to_disk")
	_main.call("show_title")
	await process_frame
	_main.call("_continue_saved_game")
	await process_frame
	_assert(_club() == null and _cs.call("needs_club"), "A game that was saved in the club does not start in City Hall")
	_assert(_cs.call("has_met", &"varga"), "Mr. Varga is forgotten")
	_finished = true


## Seen from above with the fingers away from you: is the thumb on the right side? The thumb is the widest point to one side.
func _thumb_is_right(glove: Node3D) -> bool:
	var m: MeshInstance3D = glove.get_child(0)
	var most: float = 0.0
	for p: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var q: Vector3 = m.transform * p
		if q.x > 0.0 and q.x < 0.06 and absf(q.z) > absf(most):
			most = q.z
	return most > 0.0


func _check_two_gloves() -> void:
	await _to_the_club()
	var bench: Node3D = _club().world.find_child("LeftGlove", false, false)
	var plain: Node3D = _club().world.find_child("RightGlove", false, false)
	_assert(bench != null and plain != null and bench.position.distance_to(_place("BENCH_GLOVE")) < 0.01, "The glove on the bench must be for the left hand, the plain one beside him for the right hand")
	_assert(_thumb_is_right(bench) and not _thumb_is_right(plain), "A left-hand glove on its palm has its thumb on the right")
	_assert(_club().world.find_children("LeftGlove", "", true, false).size() == 1, "There must be one left-hand glove in the whole club")
	var special: Array[String] = []
	for m: MeshInstance3D in _club().world.find_children("*", "MeshInstance3D", true, false):
		var cloth: ShaderMaterial = m.material_override as ShaderMaterial
		if m.is_visible_in_tree() and cloth != null and (cloth.get_shader_parameter("ribbed") == 1.0 or cloth.get_shader_parameter("pieces") == 1.0): # on a hand, or with no hand in it
			special.append(String(m.get_parent().name))
	_assert(special == ["LeftGlove"], "Only the glove on the bench has the ribbed patch and black finger tips, but: %s" % [special])
	await _meet_the_teacher()
	var many: int = _said.find(_tr.call("CLUB_VARGA_MANY"))
	_assert(many >= 0 and Array(_said.slice(many, many + 4)) == [_tr.call("CLUB_VARGA_MANY"), _tr.call("CLUB_VARGA_FREE"), _tr.call("CLUB_GLOVE_LEFT"), _tr.call("CLUB_VARGA_GLOVE")], "How you get in: %s" % [_said])
	_assert(bench.visible and not plain.visible, "You must keep the right-hand glove, and the other one goes back to the bench")
	await create_timer(1.0).timeout
	_assert(bench.position.distance_to(_place("BENCH_GLOVE")) < 0.01, "The left-hand glove does not lie on the bench again, but at %s" % bench.position)
	await _open_locker()
	await _fence(false)
	_assert(bench.visible and not plain.visible and bench.position.distance_to(_place("BENCH_GLOVE")) < 0.01, "After the bout only the glove on the bench is left. It is his one too many")
	_finished = true


## Mr. Varga writes a real score sheet: V for the winner, the touches for the one who lost, and all numbers add up. Both pages say the day, never "tonight".
func _check_the_score_sheet() -> void:
	var book: GDScript = load("res://scenes/club/club_book.gd")
	var sheet: Object = book.new()
	var days: Array = [book.TUESDAY]
	for r: Dictionary in [{"won": true, "you": 5, "other": 3, "other_attacks": 6, "other_hits_taken": 5}, {"won": false, "you": 2, "other": 5, "other_attacks": 7, "other_hits_taken": 2}]:
		sheet.set("numbers", r)
		days.append(sheet.call("wednesday"))
		_assert(" ".join(sheet.call("right_notes")).contains(_tr.call("CLUB_BOOK_ATTACKS") % r.other_attacks), "Your page does not tell her attacks")
	for rows: Array in days:
		var sums: Array = book.totals(rows)
		var all := PackedInt32Array([0, 0, 0, 0])
		for line: PackedInt32Array in sums:
			for k: int in 4:
				all[k] += line[k]
		var fights: int = 0
		for a: int in rows.size():
			_assert(rows[a][1][a] == book.OWN, "Somebody fences against themselves")
			for b: int in range(a + 1, rows.size()):
				var one: Vector2i = rows[a][1][b]
				var two: Vector2i = rows[b][1][a]
				if one == book.NOT_FENCED or two == book.NOT_FENCED:
					_assert(one == two, "A fight has only one side")
					continue
				fights += 1
				_assert(one.x + two.x == 1, "A fight has no winner, or two")
				var win: Vector2i = one if one.x == 1 else two
				var lost: Vector2i = two if one.x == 1 else one
				_assert(win.y == book.TO and lost.y < book.TO, "A fight ended %d : %d" % [win.y, lost.y])
		_assert(all[0] == fights and all[1] == all[2] and all[3] == 0, "The numbers of a page do not add up: %s" % all)
	_assert(book.totals(book.TUESDAY) == [PackedInt32Array([1, 7, 9, -2, 2]), PackedInt32Array([1, 5, 8, -3, 3]), PackedInt32Array([0, 7, 10, -3, 4]), PackedInt32Array([2, 10, 2, 8, 1])], "Tuesday is not the Tuesday of the story: %s" % [book.totals(book.TUESDAY)])
	_assert(book.TUESDAY[1][1][3].y == 0 and book.TUESDAY[3][1][1].x == 1, "Mr. Varga did not win 5 : 0 on Tuesday")
	_assert([book.mark(Vector2i(1, 5)), book.mark(Vector2i(1, 3)), book.mark(Vector2i(0, 4)), book.mark(Vector2i(0, 0)), book.mark(book.OWN), book.mark(book.NOT_FENCED)] == ["V", "V3", "4", "0", "", ""], "A box of the grid has the wrong mark")
	var empty := PackedInt32Array()
	for row: Array in book.TUESDAY:
		empty.append((row[1] as Array).count(book.NOT_FENCED))
	_assert(empty == PackedInt32Array([1, 1, 1, 1]), "One row has more empty boxes than the others, that is too easy to see")
	var notes: String = "\n".join(sheet.call("left_notes"))
	_assert(notes.contains("9:00 PM") and notes.contains(_tr.call("CLUB_BOOK_ATTACKS") % 0), "Tuesday's note does not tell the time and her attacks")
	for key: String in ["CLUB_BOOK_TUESDAY", "CLUB_BOOK_WEDNESDAY", "CLUB_BOOK_KEY", "CLUB_BOOK_BOUT_TUESDAY", "CLUB_BOOK_BOUT_WEDNESDAY", "CLUB_BOOK_ROWE", "CLUB_BOOK_RENN", "CLUB_BOOK_VARGA", "CLUB_BOOK_MARSH", "CLUB_BOOK_HALE", "CLUB_BOOK_NO_WORD", "CLUB_BOOK_ATTACKS", "CLUB_BOOK_TOUCHE"]:
		var words: String = _tr.call(key)
		_assert(words != key, "%s has no words" % key)
		_assert(not StrokeLetters.missing(words.replace("%d", "0"), true), "'%s' has a letter that his hand can't draw" % words)
		for wrong: String in ["tonight", "today", "yesterday"]:
			_assert(not words.to_lower().contains(wrong), "He writes '%s' in a book with days" % wrong)
	for sign_: String in ["R", "+", "=", "V", "TS", "TR", "Ind", "Pl", "-"]:
		_assert(not StrokeLetters.missing(sign_, true), "His hand can't draw '%s'" % sign_)
	_assert(String(_tr.call("CLUB_BOOK_TUESDAY")).begins_with("Tuesday, ") and String(_tr.call("CLUB_BOOK_WEDNESDAY")).begins_with("Wednesday, "), "The two pages name the day in two ways")
	sheet.free()
	_finished = true


## The jacket hangs flat on its hanger, the mask lies on the shelf, and the soft light is only there while the locker is open.
func _check_nobody_is_in_your_locker() -> void:
	await _to_the_club()
	var lockers: Node3D = _club().get("lockers")
	var jacket: MeshInstance3D = lockers.get_node("HungJacket")
	var box: AABB = jacket.mesh.get_aabb()
	_assert(box.size.z < 0.14 and box.size.y > 0.60, "The jacket is as thick as somebody: %s" % box.size)
	_assert(jacket.has_node("Hanger") and jacket.has_node("HangerHook"), "The jacket hangs in the air")
	var bib: MeshInstance3D = (lockers.get("mask") as Node3D).find_child("EmptyBibShelf", true, false)
	_assert(bib != null, "The mask has the bib of somebody's neck")
	var low: float = INF
	for v: Vector3 in bib.mesh.get_faces():
		low = minf(low, (bib.global_transform * v).y)
	var shelf: float = lockers.global_position.y + float(lockers.get("FLOOR")) + 1.429
	_assert(absf(low - shelf) < 0.006, "The mask is %.1f cm away from the shelf" % ((low - shelf) * 100.0))
	var light: OmniLight3D = lockers.get_node("SoftLight")
	_assert(not light.visible, "The light in the locker is on behind a shut door")
	lockers.call("open_locker", true)
	await process_frame
	await process_frame
	_assert(light.visible and light.light_energy > 0.5, "The open locker is dark")
	_finished = true


## The cold light from outside is not only in the hall. In the locker room it comes in over the back door and falls on the floor in front of your locker,
## the old lamp is weaker than it, and Mr. Varga's skin is warm in all this blue.
func _check_the_light_is_everywhere() -> void:
	await _to_the_club()
	var lockers: ClubLockers = _club().get("lockers")
	var light: SpotLight3D = lockers.get_node("AlleyLight")
	var glass: Rect2 = ClubLockers.GLASS
	_assert(glass.position.y > ClubLockers.FLOOR + ClubLockers.DOOR_HIGH + ClubParts.CASING and glass.end.y < ClubLockers.HIGH - 0.2, "The small window does not fit over the back door")
	_assert(glass.position.x > ClubLockers.ALLEY_DOOR.x and glass.end.x < ClubLockers.ALLEY_DOOR.y, "The small window is wider than the door")
	_assert(light.shadow_enabled and light.light_projector != null, "Without its picture the lamp throws a round spot and not a window")
	var middle := Vector3(ClubLockers.RIGHT, glass.get_center().y, glass.get_center().x)
	var way: Vector3 = (middle - light.position).normalized()
	_assert((-light.basis.z).angle_to(way) < 0.01, "The lamp in the alley does not look at the window")
	var lit: Vector3 = middle + way * ((ClubLockers.FLOOR - middle.y) / way.y)
	_assert(absf(lit.x - lockers.locker_place().x) < 0.6 and lit.z > ClubLockers.NEAR + 0.5 and lit.z < lockers.locker_place().z, "The light falls at %s and not in front of your locker" % lit)
	var lamp: OmniLight3D = lockers.get_node("LampLight")
	_assert(lamp.light_energy < 1.0 and lamp.light_color.b > lamp.light_color.r, "The old lamp must be weak and cold")
	_assert(lockers.has_node("Beam") and lockers.has_node("Roof"), "The beam in the air is missing, or the moon shines through the ceiling")
	var face: MeshInstance3D = _club().referee.find_child("NewFace", true, false)
	var skin: Color = (face.material_override as ShaderMaterial).get_shader_parameter("lit")
	var dark: Color = (face.material_override as ShaderMaterial).get_shader_parameter("shade")
	_assert(skin.r / skin.g > 1.09 and skin.g > skin.b, "Mr. Varga looks grey in the blue light")
	_assert(skin.r / skin.g < 1.15 and dark.r / dark.g < skin.r / skin.g, "Mr. Varga looks sunburnt when he talks")
	_finished = true



## Each card tells a little about its person: how the name is made, and one thing more.
func _check_the_locker_cards() -> void:
	await _to_the_club()
	var names: Array = _const("res://scenes/club/club_lockers.gd", "NAMES")
	var papers: Dictionary = {}
	for i: int in names.size():
		var door: Node3D = _club().lockers.find_child("Locker%d" % i, true, false)
		_assert(door != null and door.has_node("Name"), "Locker %d has no name" % i)
		if door == null:
			continue
		_assert(door.has_node("Hole") == (names[i] == &"CLUB_CARD_ROWE"), "Only Rowe's card has a hole like a train ticket, look at %s" % names[i])
		var is_ink: bool = door.get_node("Name") is MeshInstance3D
		_assert(is_ink == (names[i] in [&"CLUB_CARD_HALE", &"CLUB_CARD_VARGA", &"CLUB_CARD_RENN"]), "The name on %s is made in the wrong way" % names[i])
		papers[names[i]] = ((door.get_node("Card") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color
	_assert(papers[&"CLUB_CARD_HALE"].s > papers[&"CLUB_CARD_MARSH"].s + 0.2, "The card of M. Hale must be old and yellow")
	_finished = true


func _check_the_evening_in_city_hall() -> void:
	var office: Node3D = _main.get("_office")
	var time: Callable = func() -> float: # minutes of the clock in Office 304
		await process_frame
		return fposmod(-(office.get("_clock_hands")[0] as Node3D).rotation.z / TAU, 1.0) * 720.0
	var morning: float = await time.call()
	_cs.call("set_flag", &"club_visited", true)
	await process_frame
	var evening: float = await time.call()
	_assert(morning > 465.0 and morning < 500.0, "In the morning the clock says minute %.0f" % morning)
	_assert(evening > 554.0 and evening < 560.0, "After the club the clock says minute %.0f, not about 21:15" % evening)
	_main.call("_enter_interrogation", &"marsh")
	await process_frame
	var room: Node = (_main.get("_bay") as Node).get("_marsh_office")
	_assert(room.call("is_evening"), "Morning light in Sterling's window on Wednesday evening")
	_main.call("_exit_interrogation")
	_cs.call("set_flag", &"case1_report_filed", true)
	_main.call("_enter_interrogation", &"ambush")
	await process_frame
	_assert(not room.call("is_evening"), "No morning light in Sterling's window on Thursday at 08:05")
	_finished = true


## Every line of the club: short, plain, and nothing that the story forbids. The file has its own limit.
func _check_the_words() -> void:
	var all: int = 0
	var file := FileAccess.open("res://data/locale/club_en.csv", FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 2 or row[0] == "":
			continue
		var words: int = row[1].replace("\n", " ").split(" ", false).size()
		all += words
		_assert(words <= 14, "%s has %d words: %s" % [row[0], words, row[1]])
		for bad: String in ["303", "—", "–", "director", "Director", "head of", "20:56"]:
			_assert(not row[1].contains(bad), "%s says '%s'" % [row[0], bad])
		if row[0].begins_with("CLUB_VARGA") and not row[0] in ["CLUB_VARGA_HERS", "CLUB_VARGA_LOST", "CLUB_VARGA_WON", "CLUB_VARGA_TUESDAY", "CLUB_VARGA_FOOT"]:
			for about: String in [" he ", " she ", " his ", " her ", " him "]:
				_assert(not (" " + row[1].to_lower() + " ").contains(about), "%s speaks of '%s'" % [row[0], about.strip_edges()])
	_assert(all <= 300, "The club has %d words, the limit is 300" % all)
	print("    words in club_en.csv: %d" % all)
	_finished = true
