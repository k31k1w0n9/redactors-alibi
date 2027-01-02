extends SceneTree

## Plays the first minute of a new game with a real mouse: the page, the pen, the door, the light, the cut to Case 1.
## Also: the skip, the menu, saved games, and that the room number is never written anywhere else.

const TEST_PROGRESS: String = "user://test_first_minute.cfg"
const TEST_SAVE: String = "user://test_first_minute_save.json"
const ROOM: String = "303"
const Plan := preload("res://tests/plan_view.gd")

var _errors: Array[String] = []
var _finished: bool = false
var _main: Node
var _cs: Node
var _ss: Node


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	_cs = root.get_node("CaseState")
	_ss = root.get_node("ScreenStack")
	_cs.set("progress_path", TEST_PROGRESS)
	for check: String in [
		"_check_a_new_game_opens_with_the_page", "_check_ink_follows_the_hand", "_check_a_click_is_not_enough",
		"_check_ink_beside_the_line_goes_away", "_check_the_whole_minute", "_check_the_dark_says_what_the_pen_does", "_check_the_moment_is_stored_once",
		"_check_nothing_else_is_stored", "_check_case2_stays_closed", "_check_first_time_has_no_skip",
		"_check_lamps_hit_their_target", "_check_no_light_beside_the_frame", "_check_the_room_is_warm_and_nobody_is_in_it", "_check_somebody_could_work_in_the_room", "_check_room_303_is_the_room_of_the_boss", "_check_seen_before_can_skip", "_check_other_keys_do_nothing", "_check_menu_stops_the_scene",
		"_check_an_old_save_can_be_loaded", "_check_restart_goes_to_the_case", "_check_room_number_is_only_here",
	]:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(check):
			continue
		var before: int = _errors.size()
		for path: String in [TEST_PROGRESS, TEST_SAVE]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await _boot()
		_finished = false
		await call(check)
		_assert(_finished, "%s stopped early" % check)
		print("  %s: %s" % ["OK" if _errors.size() == before else "FAILED", check.trim_prefix("_check_").replace("_", " ")])
		await _shut_down()
	for e: String in _errors:
		printerr("FAIL: %s" % e)
	print("test_first_minute: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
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
	await _frames(2)
	_main.call("start_new_game") # test_title_page.gd plays the title page
	await _frames(4)


func _shut_down() -> void:
	Engine.time_scale = 1.0
	_ss.call("clear_all")
	_main.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _minute() -> Variant: # no type: naming the class here would load it before the autoloads are ready
	var m: Variant = _main.get("_first_minute")
	return m if is_instance_valid(m) else null


## The next scene: test_morning_desk.gd plays it.
func _desk() -> Variant:
	var d: Variant = _main.get("_morning")
	return d if is_instance_valid(d) else null


func _menu() -> Control:
	return _main.get_node("HUDLayer/PauseMenuModal") as Control


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _frames(2)


func _mouse(at: Vector2, button: int = -1) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	root.push_input(motion, true)
	if button >= 0:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = at
		ev.global_position = at
		ev.pressed = button == 1
		root.push_input(ev, true)
	await process_frame


func _wait_for(step: StringName, seconds: float = 20.0) -> bool:
	Engine.time_scale = 6.0
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while is_instance_valid(_minute()) and _minute().step != step and Time.get_ticks_msec() < until:
		await process_frame
	Engine.time_scale = 1.0
	var ok: bool = is_instance_valid(_minute()) and _minute().step == step
	_assert(ok, "The scene never came to '%s'" % step)
	return ok


## Draws along the line that is next, from one part of it to another (0 = first letter, 1 = last letter).
func _draw(from: float, to: float, beside: float = 0.0) -> void:
	var ends: PackedVector2Array = _minute().line_on_screen()
	var off := Vector2(0.0, beside)
	await _mouse(ends[0].lerp(ends[1], from) + off, 1)
	for i: int in range(24):
		await _mouse(ends[0].lerp(ends[1], lerpf(from, to, (i + 1) / 24.0)) + off)
	Engine.time_scale = 4.0
	for i: int in range(40): # the pen is a little slower than the hand
		await _mouse(ends[0].lerp(ends[1], to) + off)
	Engine.time_scale = 1.0
	await _mouse(ends[0].lerp(ends[1], to) + off, 0)
	await _frames(2)


func _play_to_the_end() -> void:
	if await _wait_for(&"LINE_1"):
		await _draw(-0.02, 1.02)
	if await _wait_for(&"LINE_2"):
		await _draw(-0.02, 1.02)
	Engine.time_scale = 6.0
	var until: int = Time.get_ticks_msec() + 15000
	while _desk() == null and Time.get_ticks_msec() < until:
		await process_frame
	Engine.time_scale = 1.0
	await _frames(2)


func _visible_text(from: Node) -> String:
	var out := PackedStringArray()
	for n: Node in from.find_children("*", "Control", true, false):
		var c := n as Control
		if c.is_visible_in_tree() and (c is Label or c is BaseButton) and str(c.get("text")) != "":
			out.append(str(c.get("text")))
	return " ".join(out)


# --- the scene ---------------------------------------------------------------------------------------------

func _check_a_new_game_opens_with_the_page() -> void:
	_assert(_ss.call("top_screen") == _minute() and _minute() != null, "A new game should open with the page and the pen")
	_assert(not (_main.get_node("HUDLayer/HUDController") as Control).visible, "The game's own screen texts should wait")
	if await _wait_for(&"LINE_1"):
		_assert(_minute().page.words() == PackedStringArray(["3/03", "Room 303.", "The door was locked.", "", ""]), "The page says %s" % _minute().page.words())
		_assert(_minute().world.door_open() < 0.01 and _minute().world.is_room_lit(), "At first the door is closed and there is light in the room")
		_assert(_visible_text(_minute()) == "", "There should be no help text, only the page. It says: %s" % _visible_text(_minute()))
	_finished = true


func _check_ink_follows_the_hand() -> void:
	if not await _wait_for(&"LINE_1"):
		return
	await _draw(-0.02, 0.5)
	var half: float = _minute().page.covered()
	_assert(half > 0.35 and half < 0.68, "Half a line drawn should be about half black, it is %.2f" % half)
	_assert(_minute().step == &"LINE_1" and _minute().world.door_open() < 0.01, "Half a line must not open the door")
	await _draw(0.45, 1.02)
	_assert(_minute().page.covered(0) > 0.99, "The whole line should be black, it is %.2f" % _minute().page.covered(0))
	if await _wait_for(&"LINE_2"):
		_assert(_minute().world.door_open() > 0.9, "Now the door should be open")
		_assert(_minute().page.words() == PackedStringArray(["3/03", "Room 303.", "The door was locked.", "Good. One more.", "M. H. did not come back."]), "The page says %s" % _minute().page.words())
		_assert(_minute().world.is_room_lit(), "The light should still be on")
	_finished = true


func _check_a_click_is_not_enough() -> void:
	if not await _wait_for(&"LINE_1"):
		return
	var ends: PackedVector2Array = _minute().line_on_screen()
	_assert(ends[1].x - ends[0].x > 400.0, "The line should be long enough to draw over, it is %d px" % (ends[1].x - ends[0].x))
	for at: float in [0.1, 0.5, 0.9]:
		await _mouse(ends[0].lerp(ends[1], at), 1)
		await _mouse(ends[0].lerp(ends[1], at), 0)
		await _frames(20)
	_assert(_minute().page.covered() < 0.35, "Three clicks made %.2f of the line black" % _minute().page.covered())
	for i: int in range(20): # moving without holding the button
		await _mouse(ends[0].lerp(ends[1], i / 19.0))
	_assert(_minute().page.covered() < 0.35, "The pen should only draw while the button is held")
	_finished = true


func _check_ink_beside_the_line_goes_away() -> void:
	if not await _wait_for(&"LINE_1"):
		return
	await _draw(0.0, 1.0, 95.0)
	_assert(_minute().page.covered() < 0.01, "Ink beside the line should not count")
	_assert(_minute().page.has_stray_ink(), "Ink beside the line should be seen for a moment")
	Engine.time_scale = 6.0
	await create_timer(4.0).timeout
	Engine.time_scale = 1.0
	_assert(not _minute().page.has_stray_ink(), "The paper should drink the ink beside the line")
	_finished = true


## The scene stands far away from the middle of the world, so lamps must be aimed inside the scene.
func _check_lamps_hit_their_target() -> void:
	if not await _wait_for(&"LINE_1"):
		return
	var page_middle: Vector3 = _minute().world.find_child("Paper", true, false).global_position
	var doorway: Vector3 = _minute().world.global_position + Vector3(0.0, 0.62, 0.0)
	var hit_page: bool = false
	var hit_door: bool = false
	for n: Node in _minute().world.find_children("*", "SpotLight3D", true, false):
		var l := n as SpotLight3D
		var ahead: Vector3 = -l.global_basis.z
		hit_page = hit_page or (l.global_position.distance_to(page_middle) < l.spot_range and rad_to_deg(ahead.angle_to(page_middle - l.global_position)) < l.spot_angle * 0.6)
		hit_door = hit_door or (l.global_position.z < _minute().world.global_position.z and rad_to_deg(ahead.angle_to(doorway - l.global_position)) < l.spot_angle * 0.6)
	_assert(hit_page, "No lamp shines on the page")
	_assert(hit_door, "No light falls out of the room")
	_finished = true


## The walls must go in behind the door frame, or the light of the room shines through the gap.
func _check_no_light_beside_the_frame() -> void:
	if not await _wait_for(&"LINE_1"):
		return
	var frame: AABB = _box_of("DoorFrame303")
	_assert(_box_of("WallRight").position.x < frame.end.x - 0.01, "Gap between the frame and the right wall")
	_assert(_box_of("WallLeft").end.x > frame.position.x + 0.01, "Gap between the frame and the left wall")
	_assert(_box_of("WallTop").position.y < frame.end.y - 0.01, "Gap between the frame and the wall above it")
	_assert(_box_of("SkirtingRight").position.x < frame.end.x and _box_of("SkirtingLeft").end.x > frame.position.x, "The skirting stops before the frame")
	_finished = true


## Keiki's picture of 26 December: a warm old room full of books behind the door, in the same building as the other offices.
## Nobody is in it, and nothing in it says whose room it is.
func _check_the_room_is_warm_and_nobody_is_in_it() -> void:
	if not await _wait_for(&"LINE_1"):
		return
	var world: Node3D = _minute().world
	for piece: String in ["prop_bookcase_glass_tall", "prop_old_wood_desk", "prop_club_chair_tan", "prop_arm_chair_leather", "prop_banker_lamp_green", "prop_curtain_shut", "prop_pendant_cone_v2", "DeskPhone", "DeskScreen", "prop_light_switch_v2"]:
		_assert(world.find_child(piece, true, false) != null, "Room 303 has no %s" % piece)
	_assert(world.find_children("*", "Skeleton3D", true, false).is_empty(), "Nobody may stand in Room 303")
	var words: PackedStringArray = []
	for n: Node in world.find_children("*", "Label3D", true, false):
		words.append((n as Label3D).text)
	_assert(words == PackedStringArray([ROOM]), "Only the number beside the door may be readable there, not %s" % words)
	var number := world.find_child("RoomNumber", true, false) as Node3D
	for eye: StringName in [&"start", &"line_1", &"open"] as Array[StringName]:
		world.call("set_eye", eye)
		await _frames(2)
		var at: Vector2 = world.camera.unproject_position(number.global_position) / Vector2(root.get_visible_rect().size)
		_assert(at.x > 0.55 and at.x < 0.95 and at.y > 0.05 and at.y < 0.60, "%s: the number 303 should be seen beside the door, on the side of the knob, it is at %s" % [eye, at])
	_finished = true


## Keiki, 26 December, on the drawing from above: "Build both". Somebody can sit at the old desk and open the books, and a visitor in the soft chair looks at the desk.
func _check_somebody_could_work_in_the_room() -> void:
	if not await _wait_for(&"LINE_1"):
		return
	var world: Node3D = _minute().world
	var zero := Vector2(world.global_position.x, world.global_position.z)
	var at: Dictionary = {}
	for piece: String in ["prop_bookcase_glass_tall", "prop_old_wood_desk", "prop_club_chair_tan", "prop_arm_chair_leather", "prop_curtain_shut", "RoomRear", "RoomLeft", "RoomRight"]:
		at[piece] = Plan.covers(world.find_child(piece, true, false) as Node3D)
	var desk: Rect2 = at["prop_old_wood_desk"]
	var books: Rect2 = at["prop_bookcase_glass_tall"]
	var soft: Rect2 = at["prop_club_chair_tan"]
	_assert(desk.position.y - books.end.y > Plan.BEHIND_A_DESK, "Only %.2f m from the desk to the books" % (desk.position.y - books.end.y))
	_assert(at["prop_arm_chair_leather"].position.y - books.end.y > 0.30 and at["prop_arm_chair_leather"].position.y < desk.position.y, "The chair does not stand between the books and the desk")
	_assert(absf(books.position.y - at["RoomRear"].end.y) < 0.03 and absf(at["prop_curtain_shut"].position.y - at["RoomRear"].end.y) < 0.03, "The books or the curtain do not stand at the wall")
	# the soft chair is turned, so its corners count and not the box around it
	var chair := world.find_child("prop_club_chair_tan", true, false) as MeshInstance3D
	var box: AABB = chair.get_aabb()
	var nearest: float = INF
	for corner: Vector3 in [Vector3(box.position.x, 0, box.position.z), Vector3(box.end.x, 0, box.position.z), Vector3(box.position.x, 0, box.end.z), Vector3(box.end.x, 0, box.end.z)]:
		var p: Vector3 = chair.global_transform * corner
		nearest = minf(nearest, Plan.between(Rect2(p.x, p.z, 0.0, 0.0), desk))
	_assert(nearest > Plan.TO_THE_SOFA.x, "Only %.2f m from the soft chair to the desk" % nearest)
	var to_the_desk: Vector2 = (desk.get_center() - soft.get_center()).normalized()
	_assert(Vector2(chair.global_basis.z.x, chair.global_basis.z.z).normalized().dot(to_the_desk) > 0.70, "The soft chair does not look at the desk")
	var swing := Rect2(zero + Vector2(-0.50, -1.04), Vector2(1.0, 1.0))
	for piece: String in ["prop_old_wood_desk", "prop_club_chair_tan"]:
		_assert(not swing.intersects(at[piece]), "%s stands where the door swings" % piece)
	_assert(maxf(soft.position.x - at["RoomLeft"].end.x, at["RoomRight"].position.x - desk.end.x) > Plan.WALK, "No way to the chair behind the desk")
	# and you see all of it from the hall: the lamp, the books and the soft chair
	world.call("set_eye", &"open")
	await _frames(2)
	for piece: String in ["prop_banker_lamp_green", "prop_club_chair_tan", "prop_bookcase_glass_tall", "prop_old_wood_desk"]:
		var it := world.find_child(piece, true, false) as Node3D
		var seen: Vector2 = world.camera.unproject_position(it.global_position + Vector3(0.0, 0.40, 0.0))
		var way := PackedVector2Array()
		for x: float in [-0.46, 0.46]:
			way.append(world.camera.unproject_position(world.global_position + Vector3(x, 1.0, 0.0)))
		_assert(seen.x > way[0].x and seen.x < way[1].x, "%s hides behind the door frame: %.0f, the door goes from %.0f to %.0f" % [piece, seen.x, way[0].x, way[1].x])
	_finished = true


## Keiki, 26 December: "And why 303 is especially small". It is the room of the head of the department, so it is at least as big as Sterling's.
## The new part is only for Case 5: from the hall you still see the same quiet picture.
func _check_room_303_is_the_room_of_the_boss() -> void:
	if not await _wait_for(&"LINE_1"):
		return
	var world: Node3D = _minute().world
	var zero := Vector2(world.global_position.x, world.global_position.z)
	var at: Dictionary = {}
	for piece: String in ["RoomRear", "RoomLeft", "RoomRight", "TalkSofa", "TalkTable", "TalkChair1", "TalkChair2", "SecondCurtain", "prop_old_wood_desk", "prop_club_chair_tan"]:
		var it := world.find_child(piece, true, false) as Node3D
		_assert(it != null, "Room 303 has no %s" % piece)
		if it == null:
			return
		at[piece] = Plan.covers(it)
	var room := Rect2(at["RoomLeft"].end.x, at["RoomRear"].end.y, at["RoomRight"].position.x - at["RoomLeft"].end.x, zero.y - 0.14 - at["RoomRear"].end.y)
	var marsh: Dictionary = (load("res://scenes/world/marsh_office_3d.gd") as Script).get_script_constant_map()
	var hers: float = (float(marsh["RIGHT"]) - float(marsh["LEFT"])) * (float(marsh["FRONT"]) - float(marsh["BACK"]))
	_assert(room.get_area() > hers, "Room 303 has %.1f m2, Sterling's room has %.1f" % [room.get_area(), hers])
	_assert(absf(room.size.y - 5.2) < 0.02, "Room 303 is %.2f m deep, not in line with Office 304" % room.size.y)
	# the sofa has a corner of its own, with the table before it
	_assert(at["TalkSofa"].position.x - room.position.x < 0.12, "The sofa does not stand at the wall")
	var gap: float = Plan.between(at["TalkSofa"], at["TalkTable"])
	_assert(gap > Plan.TO_THE_SOFA.x and gap < Plan.TO_THE_SOFA.y, "%.2f m from the sofa to the table" % gap)
	for chair: String in ["TalkChair1", "TalkChair2"]:
		_assert(Plan.between(at[chair], at["TalkTable"]) > Plan.TO_THE_SOFA.x, "%s touches the table" % chair)
		_assert(minf(Plan.between(at[chair], at["prop_old_wood_desk"]), Plan.between(at[chair], at["prop_club_chair_tan"])) > Plan.WALK, "Nobody can walk between %s and the desk" % chair)
	_assert(Plan.between(at["TalkChair1"], at["TalkChair2"]) > 0.25, "The two soft chairs touch")
	# from the hall you see nothing of it: the line from your eye to every corner of a piece goes through the wall
	for eye: StringName in (world.get_script() as Script).get_script_constant_map()["EYE"]:
		world.call("set_eye", eye)
		await _frames(2)
		var from: Vector3 = world.to_local(world.camera.global_position)
		for piece: String in ["TalkSofa", "TalkTable", "TalkChair1", "TalkChair2", "SecondCurtain", "RoomLeft"]:
			var r: Rect2 = at[piece]
			for corner: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
				var p: Vector2 = corner - zero
				var x: float = from.x + (p.x - from.x) * from.z / (from.z - p.y)
				_assert(x < -0.47 or p.y > -0.1, "%s: you see %s through the door" % [eye, piece])
	_finished = true


func _box_of(node_name: String) -> AABB:
	var mi := _minute().world.find_child(node_name, true, false) as MeshInstance3D
	return mi.global_transform * mi.get_aabb()


func _check_the_whole_minute() -> void:
	if await _wait_for(&"LINE_1"):
		await _draw(-0.02, 1.02)
	if await _wait_for(&"LINE_2"):
		await _draw(-0.02, 1.02)
	if await _wait_for(&"DARK"):
		_assert(not _minute().world.is_room_lit(), "The light in the room should go off")
	await _play_to_the_end_of_the_cut()
	_assert(_desk() != null and _ss.call("top_screen") == _desk(), "After the page you sit at your own desk")
	_assert(_minute() == null, "The first minute should be gone from memory")
	_assert(root.get_camera_3d() == _desk().world.camera, "The desk should be on screen")
	_finished = true


## The last seconds are dark. Two handwritten lines say what the pen does, one after the other, and each one can be read.
func _check_the_dark_says_what_the_pen_does() -> void:
	var said: PackedStringArray = (load("res://scenes/ui/first_minute.gd") as Script).call("written_words")
	_assert(said == PackedStringArray(["What I black out never happened.", "Only I remember."]), "The dark says %s" % said)
	_minute()._on_line_blackened(1)
	await _wait_for(&"THOUGHT")
	_assert(_minute().thought.text == said[0], "The first line in the dark is '%s'" % _minute().thought.text)
	var read_for: float = 0.0
	Engine.time_scale = 4.0
	while _minute() != null and _minute().thought.text == said[0]:
		read_for += root.get_process_delta_time() if _minute().thought.written >= 1.0 else 0.0
		await process_frame
	_assert(read_for >= 0.9, "The first line can be read for only %.1f seconds" % read_for)
	_assert(_minute() != null and _minute().thought.text == said[1], "The second line never came")
	read_for = 0.0
	while _minute() != null and _desk() == null:
		read_for += root.get_process_delta_time() if _minute().thought.written >= 1.0 else 0.0
		await process_frame
	Engine.time_scale = 1.0
	_assert(read_for >= 0.9, "The second line can be read for only %.1f seconds" % read_for)
	_finished = true


func _play_to_the_end_of_the_cut() -> void:
	Engine.time_scale = 6.0
	var until: int = Time.get_ticks_msec() + 15000
	while _desk() == null and Time.get_ticks_msec() < until:
		await process_frame
	Engine.time_scale = 1.0
	await _frames(2)


# --- what the game remembers -------------------------------------------------------------------------------

func _check_the_moment_is_stored_once() -> void:
	_assert(str(_cs.get("first_line_at")) == "", "Before the first line there is no moment")
	var before: String = Time.get_datetime_string_from_system(false, true)
	if await _wait_for(&"LINE_1"):
		await _draw(-0.02, 0.4)
	var moment: String = str(_cs.get("first_line_at"))
	_assert(moment >= before and moment <= Time.get_datetime_string_from_system(false, true), "The moment should be now, it is '%s'" % moment)
	await _draw(0.35, 1.02)
	await _play_to_the_end_after_line_1()
	_assert(str(_cs.get("first_line_at")) == moment, "The moment should not change later")
	_assert(bool(_cs.call("save_to_disk", TEST_SAVE)), "Saving should work")
	_assert(str((JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE)) as Dictionary).get("first_line_at", "")) == moment, "The saved game should know the moment")
	# a second new game: the first moment stays
	_cs.set("first_line_at", "")
	await _shut_down()
	await create_timer(1.1).timeout
	await _boot()
	_assert(str(_cs.get("first_line_at")) == moment, "A new game should still know the first moment, it says '%s'" % _cs.get("first_line_at"))
	await _play_to_the_end()
	_assert(str(_cs.get("first_line_at")) == moment, "Only the very first line counts")
	_finished = true


func _play_to_the_end_after_line_1() -> void:
	if await _wait_for(&"LINE_2"):
		await _draw(-0.02, 1.02)
	await _play_to_the_end_of_the_cut()


func _check_nothing_else_is_stored() -> void:
	await _play_to_the_end()
	var cfg := ConfigFile.new()
	cfg.load(TEST_PROGRESS)
	var kept := PackedStringArray()
	for section: String in cfg.get_sections():
		for key: String in cfg.get_section_keys(section):
			kept.append(key)
	kept.sort()
	_assert(kept == PackedStringArray(["first_line_at", "first_minute_seen"]), "The game should store the moment and nothing else, it stores %s" % kept)
	_finished = true


func _check_case2_stays_closed() -> void:
	await _play_to_the_end()
	_assert(not bool(_cs.call("is_case2_unlocked")), "The first minute must not open Case 2 in the menu")
	var moment: String = str(_cs.get("first_line_at"))
	_cs.call("start_case2")
	_cs.call("reset_case")
	_assert(bool(_cs.call("is_case2_unlocked")), "Reaching Case 2 should still open it in the menu")
	_assert(moment != "" and str(_cs.get("first_line_at")) == moment, "Reaching Case 2 must not lose the moment")
	# a progress file from before the first minute
	var old := ConfigFile.new()
	old.set_value("progress", "case2_reached", true)
	old.save(TEST_PROGRESS)
	_assert(bool(_cs.call("is_case2_unlocked")) and not bool(_cs.call("has_seen_first_minute")), "Old progress should still count")
	_finished = true


# --- skip, menu, saved games -------------------------------------------------------------------------------

func _check_first_time_has_no_skip() -> void:
	await _wait_for(&"LINE_1")
	await _key(KEY_ESCAPE)
	_assert(_ss.call("top_screen") == _menu(), "The first time, [Esc] opens the menu")
	await _key(KEY_ESCAPE)
	_assert(_ss.call("top_screen") == _minute(), "[Esc] again goes back to the page")
	_finished = true


func _check_seen_before_can_skip() -> void:
	await _play_to_the_end()
	await _shut_down()
	await _boot()
	_assert(_ss.call("top_screen") == _minute(), "A second new game also opens with the page")
	_assert(_visible_text(_minute()).contains("[Esc]"), "Now the scene should say how to skip it")
	await _key(KEY_ESCAPE)
	_assert(_desk() != null and _ss.call("top_screen") == _desk() and _minute() == null, "[Esc] should go straight to your desk")
	_finished = true


func _check_other_keys_do_nothing() -> void:
	await _wait_for(&"LINE_1")
	for k: Key in [KEY_TAB, KEY_B, KEY_I, KEY_T, KEY_R, KEY_L, KEY_ENTER, KEY_SPACE, KEY_E]:
		await _key(k)
		_assert(_ss.call("top_screen") == _minute(), "Key %s should do nothing here" % OS.get_keycode_string(k))
	_assert(_minute() != null and _minute().step == &"LINE_1" and _minute().page.covered() < 0.01, "Keys should not draw")
	_finished = true


func _check_menu_stops_the_scene() -> void:
	await _wait_for(&"ARRIVE")
	await _key(KEY_ESCAPE)
	var before: StringName = _minute().step
	await create_timer(3.5).timeout
	_assert(_minute().step == before, "The scene should wait while the menu is open")
	await _key(KEY_ESCAPE)
	await _wait_for(&"LINE_1")
	_finished = true


func _check_an_old_save_can_be_loaded() -> void:
	# a saved game from before the first minute: it has no moment in it
	_cs.call("discover_clue", &"P-01")
	_cs.call("save_to_disk", TEST_SAVE)
	var data := JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE)) as Dictionary
	data.erase("first_line_at")
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	_cs.call("reset_case")
	await _wait_for(&"LINE_1")
	await _key(KEY_ESCAPE)
	_assert(bool(_cs.call("load_from_disk", TEST_SAVE)), "The old save should load")
	_ss.call("pop_screen")
	_menu().emit_signal("state_loaded")
	await _frames(3)
	_assert(_minute() == null and not bool(_ss.call("is_modal_open")), "Loading should leave the page and go to the office")
	_assert(bool(_cs.call("has_clue", &"P-01")), "The clue from the old save should be there")
	_assert((_main.get_node("World3D/PlayerController") as Node3D).get("camera").current, "The office should be on screen")
	_assert((_main.get_node("HUDLayer/HUDController") as Control).visible, "The screen texts should be back")
	# loading an old save must not lose a moment the game already knows
	_cs.call("remember_first_line")
	var moment: String = str(_cs.get("first_line_at"))
	_cs.call("load_from_disk", TEST_SAVE)
	_assert(moment != "" and str(_cs.get("first_line_at")) == moment, "An old save must not wipe the moment")
	_finished = true


func _check_restart_goes_to_the_case() -> void:
	await _wait_for(&"LINE_1")
	await _key(KEY_ESCAPE)
	_ss.call("pop_screen")
	_menu().emit_signal("case1_restart_requested")
	await _frames(3)
	_assert(_desk() != null and _ss.call("top_screen") == _desk() and _minute() == null, "'Restart Case 1' should start at your desk")
	_finished = true


# --- the room is gone after this ---------------------------------------------------------------------------

func _check_room_number_is_only_here() -> void:
	for path: String in ["res://data/locale/case1_en.csv", "res://data/locale/case2_en.csv"]:
		_assert(not FileAccess.get_file_as_string(path).contains(ROOM), "%s names the room" % path)
	for beats: Array[Dictionary] in [StoryBeats.case1_night(), StoryBeats.case2_opening(), StoryBeats.case2_night(PackedStringArray()), StoryBeats.case2_ending(), StoryBeats.people(1), StoryBeats.people(2)]:
		_assert(not str(beats).contains(ROOM), "A story card names the room: %s" % str(beats))
	for hint: Dictionary in BoardHints.for_case(1) + BoardHints.for_case(2):
		_assert(not tr("HINT_%s" % hint["id"]).contains(ROOM), "A hint names the room")
	_ss.call("clear_all")
	for c: ClueResource in Case1Database.build_clues():
		_cs.call("discover_clue", c.clue_id)
	for screen: String in ["DeductionBoardModal", "PrivateLedgerModal", "PauseMenuModal", "HUDController"]:
		var node := _main.get_node("HUDLayer/" + screen) as Control
		if screen != "HUDController":
			_ss.call("clear_all")
			_ss.call("push_screen", node)
		await _frames(2)
		_assert(not _visible_text(node).contains(ROOM), "%s names the room" % screen)
	for n: Node in _main.find_children("*%s*" % ROOM, "", true, false):
		_assert(String(n.name).begins_with("@"), "Something of the room is left in the world: %s" % n.get_path())
	_finished = true
