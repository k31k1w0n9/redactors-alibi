extends SceneTree

## Office 304 has a look of its own: the lamps and the light of test-11, a nearly empty room, and Victor's own things, which say that he was
## here a minute ago. The glass has no text on it.
## These checks keep it quiet, keep other games' things out of it, and keep it playable: every clue can still be reached on foot.

const TEST_PROGRESS: String = "user://test_office_look.cfg"
const TEST_SAVE: String = "user://test_office_look_save.json"
const OFFICE := Rect2(-2.6, -2.4, 5.2, 4.8)          # Office 304 from above, as it lies in the house: x and z in metres
const ROOM := Rect2(-2.4, -2.4, 4.8, 5.2)            # the same room, as you see it when you come in: x to the right, z towards the door
const DOORWAY_Z := Vector2(-1.49, -0.41)             # the only way out: a door with ribbed glass in its top half
const DETECTIVE_THINGS: Array[String] = ["fedora", "ashtray", "chair_slatted", "glass_cupboard", "brass_lamp", "filing_cabinet", "cassette_recorder", "notebook_pen"]
const MOST_THINGS_ON_THE_DESK: int = 10              # phone, mug and pad, pills, red lamp, folder, list, recorder, glasses, pencil, computer
const VICTORS_THINGS: Array[String] = ["VictorsChair", "CoatStand", "RoundGlasses", "TapeRecorder"]
const Plan := preload("res://tests/plan_view.gd")
const STEP: float = 0.2                              # how fine the floor is searched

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
	_cs.set("save_path", TEST_SAVE)
	for check: String in [
		"_check_no_private_detective_things", "_check_nothing_is_written_on_the_glass", "_check_the_room_is_quiet",
		"_check_you_see_the_visitors_chair_first", "_check_the_window_beside_the_door", "_check_the_red_lamp_lights_his_papers", "_check_the_calendar_has_no_3_march",
		"_check_you_see_victors_things_first", "_check_the_shadow_stands_behind_the_door", "_check_the_door_falls_shut_behind_you", "_check_the_door_opens_and_nobody_is_there", "_check_the_old_lamps_and_their_light_are_back",
		"_check_it_is_an_office", "_check_the_basic_office_things", "_check_victor_can_use_his_things", "_check_there_is_room_to_open_and_walk", "_check_the_hall_is_painted_like_the_building", "_check_red_tape_and_old_books", "_check_it_is_the_late_1990s", "_check_the_clock_fits_the_story",
		"_check_every_clue_can_be_reached_on_foot", "_check_there_is_only_one_way_out", "_check_the_shoe_marks_look_like_shoes",
	]:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(check):
			continue
		var before: int = _errors.size()
		await _boot()
		_finished = false
		await call(check)
		_assert(_finished, "%s stopped early" % check)
		print("  %s: %s" % ["OK" if _errors.size() == before else "FAILED", check.trim_prefix("_check_").replace("_", " ")])
		_ss.call("clear_all")
		_main.queue_free()
		await process_frame
		await process_frame
	for e: String in _errors:
		printerr("FAIL: %s" % e)
	print("test_office_look: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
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
	for i: int in range(4):
		await physics_frame


func _office() -> Node3D:
	return _main.get("_office")


func _player() -> CharacterBody3D:
	return _main.get("_player")


func _camera() -> Camera3D:
	return _player().get("camera")


func _constant(what: String) -> Variant:
	return (_office().get_script() as Script).get_script_constant_map()[what]


## Everything that hangs under this node, as one box in the room.
func _box_of(node: Node3D) -> AABB:
	var all := AABB()
	for n: Node in node.find_children("*", "MeshInstance3D", true, false) + ([node] if node is MeshInstance3D else []):
		var b: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		all = b if all.size == Vector3.ZERO else all.merge(b)
	return all


## Victor's furniture stands in one piece in the room, turned to the door. In this node x goes to the right and z to the visitor.
func _furniture() -> Node3D:
	return _office().find_child("Furniture304", true, false) as Node3D


## The box around a thing, as you see it when you come in (ROOM)
func _seen_box(node: Node3D) -> AABB:
	return _furniture().global_transform.affine_inverse() * _box_of(node)


func _seen_spot(node: Node3D) -> Vector3:
	return _furniture().to_local(node.global_position)


## The floor under a thing, as you see it when you come in (ROOM)
func _seen_floor(node: Node3D, below: float = 1.2) -> Rect2:
	var flat: Rect2 = Plan.covers(node, below)
	var box: AABB = _furniture().global_transform.affine_inverse() * AABB(Vector3(flat.position.x, 0.0, flat.position.y), Vector3(flat.size.x, 1.0, flat.size.y))
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func _thing(what: String) -> Node3D:
	return _office().find_child(what, true, false) as Node3D


## You stand somewhere in the room (ROOM) and look at something
func _stand(at: Vector3, look_at_: Vector3) -> void:
	var p: CharacterBody3D = _player()
	p.set("is_active", false)
	p.global_position = _furniture().to_global(Vector3(at.x, 0.05, at.z))
	var way: Vector3 = _furniture().to_global(look_at_) - (p.global_position + Vector3(0.0, 1.58, 0.0))
	p.rotation.y = atan2(-way.x, -way.z)
	_camera().rotation.x = atan2(way.y, Vector2(way.x, way.z).length())
	p.force_update_transform()


## The same builder also makes the hall and Novak's closet
func _in_the_office(node: Node3D) -> bool:
	var mid: Vector3 = _box_of(node).get_center()
	return OFFICE.has_point(Vector2(mid.x, mid.z))


## Where a thing is in the picture: 0..1 from the left and from the top.
func _on_screen(at: Vector3) -> Vector2:
	var cam: Camera3D = _camera()
	if cam.is_position_behind(at):
		return Vector2(-1.0, -1.0)
	return cam.unproject_position(at) / Vector2(root.get_visible_rect().size)


func _screen_rect(box: AABB) -> Rect2:
	var r := Rect2(_on_screen(box.get_endpoint(0)), Vector2.ZERO)
	for i: int in range(1, 8):
		r = r.expand(_on_screen(box.get_endpoint(i)))
	return r


## Every place on the floor that the player can walk to from the start. The key is a grid cell, the value is the place.
func _floor_you_can_walk_on() -> Dictionary:
	var p: CharacterBody3D = _player()
	var home: Transform3D = p.global_transform
	var y: float = home.origin.y + 0.01
	var reached: Dictionary = {}
	var start := Vector2i(roundi(home.origin.x / STEP), roundi(home.origin.z / STEP))
	reached[start] = Vector3(start.x * STEP, y, start.y * STEP)
	var next: Array[Vector2i] = [start]
	while not next.is_empty():
		var cell: Vector2i = next.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to: Vector2i = cell + way
			if reached.has(to):
				continue
			var here := Transform3D(Basis.IDENTITY, reached[cell])
			if not p.test_move(here, Vector3(way.x * STEP, 0.0, way.y * STEP)):
				reached[to] = Vector3(to.x * STEP, y, to.y * STEP)
				next.append(to)
	return reached


# --- the four rules ----------------------------------------------------------------------------------------

func _check_no_private_detective_things() -> void:
	for n: Node in _office().find_children("*", "", true, false):
		for thing: String in DETECTIVE_THINGS:
			_assert(not n.scene_file_path.contains(thing), "%s is in Office 304" % n.scene_file_path.get_file())
	_finished = true


## Keiki: "what's that text on the window seems odd". So: plain ribbed glass and the shadow behind it.
func _check_nothing_is_written_on_the_glass() -> void:
	var door := _office().find_child("Door304", true, false) as Node3D
	_assert(door != null, "Office 304 has no door")
	_finished = true
	if door == null:
		return
	for n: Node in door.find_children("*", "", true, false):
		_assert(not (n is Label3D) and not String(n.name).contains("Letters"), "%s is on the glass" % n.name)
		var mat := (n as MeshInstance3D).material_override as StandardMaterial3D if n is MeshInstance3D else null
		_assert(mat == null or mat.albedo_texture == null, "%s puts a picture on the glass" % n.name)
	_assert(_office().find_child("Partition304", true, false) == null, "The big glass wall is still there")


## Keiki: the first try was "too overwhelming and dense". So: few things on the desk, one lamp on the ceiling, only a clock and one certificate on the wall you look at.
func _check_the_room_is_quiet() -> void:
	var desk: Rect2 = _constant("DESK")
	var side: Rect2 = _constant("DESK_SIDE")
	var things: Array[String] = []
	for n: Node in _furniture().get_children():
		var it := n as Node3D
		if it == null or n is Light3D or String(n.name).ends_with("Collider"):
			continue
		var box: AABB = _seen_box(it)
		var mid: Vector3 = box.get_center()
		if box.size != Vector3.ZERO and (desk.has_point(Vector2(mid.x, mid.z)) or side.has_point(Vector2(mid.x, mid.z))) and box.position.y > 0.70 and box.position.y < 1.0:
			things.append(String(it.name))
	_assert(things.size() >= 5 and things.size() <= MOST_THINGS_ON_THE_DESK, "%d things are on the desk: %s" % [things.size(), things])
	var lamps: int = 0
	for n: Node in _office().get_children() + _furniture().get_children():
		if n is Node3D and (n.scene_file_path.contains("lamp") or n.scene_file_path.contains("pendant")) and _box_of(n as Node3D).end.y > 2.0 and _in_the_office(n as Node3D):
			lamps += 1
	_assert(lamps == 1, "%d lamps hang in the room, it must be one" % lamps)
	var ahead: Vector3 = -_camera().global_basis.z
	for n: Node in _office().find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		var mid: Vector3 = box.get_center()
		var on_it: bool = mid.x > OFFICE.end.x - 0.25 if absf(ahead.x) > absf(ahead.z) else mid.z < OFFICE.position.y + 0.25
		if on_it and mi.is_visible_in_tree() and maxf(box.size.x, box.size.z) < 1.9 and box.position.y > 1.2 and OFFICE.has_point(Vector2(mid.x, mid.z)) and not String(n.get_path()).contains("OfficeClock") and not String(n.get_path()).contains("Certificate"):
			_assert(false, "%s hangs on the wall you look at" % n.get_path())
	_finished = true


# --- the first view ----------------------------------------------------------------------------------------

## Keiki, 27 December: "Door for both hale and victors office should probably put beside window like the original hales room as open door should first see
## visitors chair in sight than first see working desk". You start in the open door.
func _check_you_see_the_visitors_chair_first() -> void:
	_finished = true
	var here: Vector3 = _furniture().to_local(_player().global_position)
	_assert(absf(_player().global_position.z - (DOORWAY_Z.x + DOORWAY_Z.y) * 0.5) < 0.2 and absf(_player().global_position.x - OFFICE.position.x) < 0.45, "You don't start in the door: %s" % _player().global_position)
	_assert(float(_office().call("door_open")) == 1.0, "The door is not open when you come in")
	var way: Array[float] = []
	for thing: String in ["modern_arm_chair_01", "VictorsDesk", "VictorsChair"]:
		var box: AABB = _seen_box(_thing(thing))
		var near := Vector2(clampf(here.x, box.position.x, box.end.x), clampf(here.z, box.position.z, box.end.z))
		way.append(near.distance_to(Vector2(here.x, here.z)))
		var seen: Rect2 = _screen_rect(_box_of(_thing(thing)))
		_assert(seen.get_center().x > 0.20 and seen.get_center().x < 0.80, "%s is at the side of the first view: %s" % [thing, seen])
	_assert(way[0] < way[1] and way[1] < way[2], "First the chair, then the desk, then who sits there. It is %s m" % [way])
	_assert(way[0] < 1.5, "The visitor's chair is %.2f m from the door" % way[0])
	var chair: Rect2 = _seen_floor(_thing("modern_arm_chair_01"))
	_assert(Plan.between(chair, _seen_floor(_thing("DoorLeaf304"), 9.0)) > 0.20, "The open door nearly touches the visitor's chair")
	_assert(chair.end.y < ROOM.end.y - Plan.WALK, "Nobody can walk past the visitor's chair")
	# and who works here looks at the door
	var to_door: Vector3 = (_thing("Door304").global_position - _thing("VictorsDesk").global_position) * Vector3(1.0, 0.0, 1.0)
	_assert(_furniture().global_basis.z.dot(to_door.normalized()) > 0.85, "Victor doesn't look at the door from his chair")


## The window that belongs to it. The wall with the door is the wall of the hall, so this window looks into the hall, like in many old offices.
## Keiki: "these offices even they are bad people or not should still hv privacy rit". So its blinds are shut on both sides.
func _check_the_window_beside_the_door() -> void:
	_finished = true
	var inside: Node3D = _thing("HallWindow")
	var outside: Node3D = _thing("HallWindowOutside")
	_assert(inside != null and outside != null, "There is no window beside the door")
	if inside == null or outside == null:
		return
	for window: Node3D in [inside, outside]:
		var box: AABB = _box_of(window)
		_assert(window.scene_file_path.contains("blinds"), "The window has no blinds")
		_assert(box.position.z - DOORWAY_Z.y > 0.30 and box.position.z - DOORWAY_Z.y < 1.1, "The window is %.2f m from the door" % (box.position.z - DOORWAY_Z.y))
		_assert(box.end.z < OFFICE.end.y - 0.3 and box.position.y > 0.80 and box.end.y < 2.45, "The window doesn't fit into the wall: %s" % box)
	_assert(_box_of(inside).get_center().x > -2.62 and _box_of(outside).get_center().x < -2.72, "The blinds don't hang on both sides of the wall: %s and %s" % [_box_of(inside), _box_of(outside)])
	# you can't walk or look through it
	var space: PhysicsDirectSpaceState3D = _office().get_world_3d().direct_space_state
	var middle: Vector3 = _box_of(inside).get_center()
	for y: float in [0.6, 1.5]:
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-1.6, y, middle.z), Vector3(-3.6, y, middle.z)))
		_assert(not hit.is_empty() and (hit["position"] as Vector3).x > -2.80, "There is a hole in the wall at the window, %.1f m high" % y)


## Keiki, 27 December: "The lamp position on Victors room is weird now". A lamp stands at the paper, away from the hand that writes, with its open side to him
## (look/furniture-placing.md). The police say that Victor fell on it, so it stands right in front of his chair. And it hides no clue.
func _check_the_red_lamp_lights_his_papers() -> void:
	_finished = true
	var lamp: Node3D = _thing("CrimsonBankerLamp")
	var box: AABB = _seen_box(lamp)
	var pad: AABB = _seen_box(_thing("Clue_P-02").find_child("Model_P02", true, false) as Node3D)
	var paper := Rect2(-0.10 - 0.14 - 0.33, 0.08 + 0.015 - 0.22, 0.66, 0.44) # his writing pad, without the mug
	_assert(pad.grow(0.02).has_point(Vector3(paper.get_center().x, pad.get_center().y, paper.get_center().y)), "The pad is not where this check looks for it")
	_assert(Plan.between(Rect2(box.position.x, box.position.z, box.size.x, box.size.z), paper) < 0.10, "The red lamp is %.2f m from his papers" % Plan.between(Rect2(box.position.x, box.position.z, box.size.x, box.size.z), paper))
	var middle: float = paper.get_center().x
	_assert((_seen_spot(lamp).x - middle) * (_seen_spot(_thing("RedPencil")).x - middle) < 0.0, "The lamp stands on the side of the hand that writes: it only makes a shadow")
	var to_him: Vector3 = (_thing("VictorsChair").global_position - lamp.global_position) * Vector3(1.0, 0.0, 1.0)
	_assert(lamp.global_basis.z.normalized().dot(to_him.normalized()) > 0.80, "The open side of the lamp doesn't look to Victor")
	_assert(to_him.length() < 1.45, "He could not fall on it: it is %.2f m from his chair" % to_him.length())
	for light: String in ["CrimsonLampOmni", "CrimsonLampDown"]:
		_assert(Vector2(_seen_spot(_thing(light)).x - _seen_spot(lamp).x, _seen_spot(_thing(light)).z - _seen_spot(lamp).z).length() < 0.02, "%s doesn't come from the lamp" % light)
	for eye: Vector3 in [Vector3(0.0, 1.63, 1.40), Vector3(-0.45, 1.63, 1.05), _furniture().to_local(_camera().global_position)]:
		for id: String in ["P-01", "P-02", "P-03", "LIST"]:
			_assert(not box.intersects_segment(eye, _seen_spot(_thing("Clue_" + id))), "From %s the red lamp hides %s" % [eye, id])


## One of the quiet signs that Keiki chose on 27 December ("Build all"). A page of March hangs in Victor's room: 1, 2, 4, 5. No year, and nobody speaks about it.
func _check_the_calendar_has_no_3_march() -> void:
	_finished = true
	var page: Node3D = _thing("VictorsCalendar")
	_assert(page != null, "There is no calendar in Victor's room")
	if page == null:
		return
	var said: Array = (page.get("lines") as PackedStringArray)
	_assert(said[0] == "MARCH", "At the top of the calendar stands '%s'" % said[0])
	var days: PackedStringArray = " ".join(said.slice(1)).split(" ", false)
	for day: int in range(1, 32):
		_assert(days.has(str(day)) == (day != 3), "%d March is %s" % [day, "there" if days.has(str(day)) else "not there"])
	_assert(said[2] == "1 2 4 5" and said[3].begins_with("6 "), "The month begins on a Tuesday, so the first week ends with the 5: %s" % said[2])
	_assert(days.find("4") == days.find("2") + 1, "After the 2 comes %s" % days[days.find("2") + 1])
	for word: String in said:
		_assert(not word.contains("19") or word.split(" ", false).has("19"), "A year stands on the calendar: %s" % word)
	# it hangs on the wall behind Victor's chair, at eye height, and not in the wall
	var at: AABB = _seen_box(page)
	_assert(at.get_center().y > 1.30 and at.get_center().y < 1.75 and at.position.z - ROOM.position.y < 0.03, "It doesn't hang on the wall behind his chair: %s" % at)
	_assert(maxf(at.size.x, at.size.y) < 0.60, "The calendar is too big: this is a quiet sign")
	var middle: Vector3 = at.get_center()
	var from: Vector3 = _furniture().to_global(middle + Vector3(0.0, 0.0, 0.60))
	var hit: Dictionary = _office().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, _furniture().to_global(middle - Vector3(0.0, 0.0, 0.30))))
	_assert(not hit.is_empty() and from.distance_to(hit["position"]) > from.distance_to(_furniture().to_global(middle)), "The calendar hangs in the wall")
	# you see it at your first look from the door, and nothing stands or hangs before it
	var seen: Rect2 = _screen_rect(_box_of(page))
	_assert(Rect2(0.10, 0.05, 0.80, 0.70).encloses(seen), "You don't see the calendar from the door: %s" % seen)
	for thing: String in ["PendantFixture1968", "CoatStand", "Bookcase", "OldComputer", "OfficeClock", "Certificate"]:
		_assert(_thing(thing) != null and not _screen_rect(_box_of(_thing(thing))).intersects(seen), "From the door %s hides the calendar" % thing)
	# where you stand to look at his papers and the pills, you can read the days
	var day: float = float((load("res://scenes/ui/desk_paper.gd") as Script).get_script_constant_map()["CALENDAR_DAY"]) / 960.0
	for place: Array in [[Vector3(-0.10, 0.0, -1.35), 22.0], [Vector3(-0.85, 0.0, 1.05), 6.5]]:
		_stand(place[0], middle)
		var high: float = _screen_rect(_box_of(page)).size.y * 1080.0 * day
		_assert(high > place[1], "From %s a day is only %.1f px high" % [place[0], high])


func _check_you_see_victors_things_first() -> void:
	for thing: String in VICTORS_THINGS:
		var it := _office().find_child(thing, true, false) as Node3D
		_assert(it != null, "%s is not in the room" % thing)
		if it != null:
			var at: Vector2 = _screen_rect(_box_of(it)).get_center()
			_assert(Rect2(0.02, 0.05, 0.96, 0.93).has_point(at), "You don't see %s at the start: %s" % [thing, at])
	_finished = true


func _pane() -> MeshInstance3D:
	return _office().find_child("FlutedPane304", true, false) as MeshInstance3D


func _shadow() -> Node3D:
	return _office().find_child("CorridorSilhouette", true, false) as Node3D


## Keiki: "usually the window is like on the door". So: ribbed glass only in the top half of the door, and somebody's head and shoulders in it.
## You see it from Victor's chair, when you look back at the shut door.
func _check_the_shadow_stands_behind_the_door() -> void:
	_finished = true
	var pane: MeshInstance3D = _pane()
	_assert(pane != null, "The door has no glass")
	if pane == null:
		return
	_stand(Vector3(-0.05, 0.0, -1.30), Vector3(-0.60, 1.30, 2.80))
	await create_timer(7.5).timeout # the door falls shut, and somebody comes back to it
	_assert(float(_office().call("door_open")) == 0.0, "The door is still open when you are at Victor's chair")
	var glass: AABB = pane.global_transform * pane.get_aabb()
	_assert(glass.position.y > 0.90 and glass.end.y < 2.05, "The glass is not only in the top half: %s" % glass)
	_assert(glass.size.z < 0.80, "The glass is too wide for a door: %.2f m" % glass.size.z)
	var picture: Rect2 = _screen_rect(glass)
	_assert(Rect2(0.1, 0.05, 0.8, 0.9).encloses(picture), "From Victor's chair the door is not in the picture: %s" % picture)
	_assert(_shadow().is_visible_in_tree(), "Nobody stands there")
	# Sterling wears her hair up since Keiki's pictures 9 and 10. The shadow must not show somebody with other hair
	var bob: Node3D = _shadow().find_child("Marsh_Body_toigo_curled_under_bob", true, false)
	_assert(bob == null or not bob.is_visible_in_tree(), "The shadow has the old hair")
	_assert(_shadow().find_child("HairUp", true, false) != null, "The shadow has no hair")
	for y: float in [1.35, 1.70]:
		var at: Vector2 = _on_screen(Vector3(_shadow().global_position.x, y, _shadow().global_position.z))
		_assert(picture.has_point(at), "The shadow at %.2f m is at %s, the glass is at %s" % [y, at, picture])
	for thing: String in ["CrimsonBankerLamp", "OldComputer", "modern_arm_chair_01"]:
		_assert(not _screen_rect(_box_of(_thing(thing))).intersects(picture), "%s stands before the glass" % thing)


## You come in through the open door and go to the desk. Behind you the door falls shut, and when you look back, somebody stands there.
func _check_the_door_falls_shut_behind_you() -> void:
	_finished = true
	_stand(Vector3(-0.90, 0.0, 1.75), Vector3(-0.85, 0.8, 0.0)) # at the visitor's chair
	await create_timer(1.4).timeout
	_assert(float(_office().call("door_open")) == 1.0, "The door shuts while you still stand in it")
	_assert(not _shadow().is_visible_in_tree(), "Somebody stands in the open door")
	_stand(Vector3(0.35, 0.0, 0.98), Vector3(0.0, 0.8, 0.0)) # at the desk, where you see the papers
	await create_timer(1.4).timeout
	_assert(float(_office().call("door_open")) == 0.0, "The door doesn't fall shut behind you: %.2f" % float(_office().call("door_open")))
	await create_timer(5.6).timeout
	_assert(_shadow().is_visible_in_tree() and absf(_shadow().global_position.z - (DOORWAY_Z.x + DOORWAY_Z.y) * 0.5) < 0.6, "Nobody comes to the shut door")
	var spill := _thing("DoorSpill") as Light3D
	_assert(spill != null and (not spill.visible or spill.light_energy < 0.01), "The light of the hall comes through the shut door")


## You walk to the door, the shadow goes, the door swings open, and nobody is there. When you go back to the desk it falls shut again.
func _check_the_door_opens_and_nobody_is_there() -> void:
	_finished = true
	var pane: MeshInstance3D = _pane()
	if pane == null:
		_assert(false, "There is no door to open")
		return
	var p: CharacterBody3D = _player()
	p.set("is_active", false)
	var door := Vector3(OFFICE.position.x, 0.0, (DOORWAY_Z.x + DOORWAY_Z.y) * 0.5)
	p.global_position = _furniture().to_global(Vector3(-0.08, 0.05, -0.90)) # where Victor sat: he sees the shadow, too
	p.rotation.y = PI * 0.5
	await create_timer(7.0).timeout
	_assert(_shadow().is_visible_in_tree() and absf(_shadow().global_position.z - door.z) < 0.45, "Victor could not see the shadow from his chair")
	p.global_position = door + Vector3(1.55, 0.05, 0.75)
	await create_timer(1.4).timeout
	_assert(float(_office().call("door_open")) == 0.0, "The door opens before you are there")
	_assert(not _shadow().is_visible_in_tree() or _shadow().global_position.z > DOORWAY_Z.y + 0.3, "Somebody still stands there when you come close")
	p.global_position = door + Vector3(0.88, 0.05, 0.90) # before the window
	p.rotation.y = atan2(0.88, 0.85)
	_camera().rotation.x = -0.35
	p.force_update_transform()
	p.call("_update_aim_target")
	_assert(p.get("_last_clue_id") == &"P-06", "You can't look at the lock of the shut door")
	_assert(p.test_move(p.global_transform, Vector3(0.0, 0.0, -0.9)) or p.test_move(p.global_transform.translated(Vector3(0.0, 0.0, -0.9)), Vector3(-1.6, 0.0, 0.0)), "You can walk through the shut door")
	await create_timer(1.6).timeout
	_assert(float(_office().call("door_open")) == 1.0, "The door does not open: %.2f" % float(_office().call("door_open")))
	_assert(not _shadow().is_visible_in_tree(), "You see the man himself in the open door")
	_assert(not p.test_move(p.global_transform, Vector3(0.0, 0.0, -0.9)) and not p.test_move(p.global_transform.translated(Vector3(0.0, 0.0, -0.9)), Vector3(-1.6, 0.0, 0.0)), "Something is in the way in the open door")
	p.global_position = Vector3(1.30, 0.05, -1.2)
	await create_timer(2.6).timeout
	_assert(float(_office().call("door_open")) == 0.0, "The door stays open")


## Keiki: "the lamp and the lights shaped oddly now I like the original ones better". So: both lamps of test-11, and its light, number by number.
func _check_the_old_lamps_and_their_light_are_back() -> void:
	var lamps: Array[String] = []
	for n: Node in _office().get_children() + _furniture().get_children():
		if (n.scene_file_path.contains("lamp") or n.scene_file_path.contains("pendant")) and _in_the_office(n as Node3D):
			lamps.append(n.scene_file_path.get_file())
	lamps.sort()
	_assert(lamps == (["prop_banker_lamp_red_v2.glb", "prop_pendant_cone_v2.glb"] as Array[String]), "The lamps are %s" % [lamps])
	var look: Dictionary = (load("res://scenes/world/office_304_look.gd") as Script).get_script_constant_map()["LOOK"]
	var test_11: Dictionary = {"pendant_energy": 4.3, "cut_high": 4.0, "cut_low": -14.0, "spill": 0.07, "side": 0.76, "down": 0.62, "lamp_down_energy": 3.0, "shade_glow": 0.80}
	for key: String in test_11:
		_assert(is_equal_approx(float(look[key]), float(test_11[key])), "%s is %s, in test-11 it was %s" % [key, look[key], test_11[key]])
	_assert(_office().find_child("LampAir304", true, false) == null, "There is a cone in the air")
	_finished = true


## Keiki: "Missing bin (which usually can find evidence inside), light switch, and I like cabinets more than closet feels more like an office,
## and add a clock maybe". The switch is beside the door, where a hand looks for it.
func _check_it_is_an_office() -> void:
	var bin := _office().find_child("WasteBin", true, false) as Node3D
	_assert(bin != null and _office().find_child("PaperBalls", true, false) != null, "There is no bin with paper in it")
	if bin != null:
		var rim: Vector2 = _on_screen(Vector3(bin.global_position.x, _box_of(bin).end.y, bin.global_position.z))
		_assert(Rect2(0.02, 0.05, 0.96, 0.93).has_point(rim), "You don't see the bin at the start: %s" % rim)
	var switch := _office().find_child("WallSwitch", true, false) as Node3D
	_assert(switch != null, "There is no light switch")
	if switch != null:
		var at: Vector3 = _box_of(switch).get_center()
		_assert(absf(at.x - OFFICE.position.x) < 0.06 and at.y > 1.0 and at.y < 1.4, "The light switch is not on the wall with the door: %s" % at)
		_assert(at.z > DOORWAY_Z.y + 0.08 and at.z < DOORWAY_Z.y + 0.45, "The light switch is not beside the handle of the door: %s" % at)
	var cabinets := (_office().find_child("Clue_P-04", true, false) as Node3D).find_child("Model_P04", true, false) as Node3D
	_assert(cabinets.scene_file_path.contains("credenza"), "The cabinets are %s" % cabinets.scene_file_path.get_file())
	_finished = true


## Keiki: "Just add in like basic office stuff that it's currently missing". One clue says that Victor typed on a computer, that it made a
## call of 4 seconds, and that somebody turned it off at 21:01. So it stands on the same desk as the phone, and its screen is dark.
func _check_the_basic_office_things() -> void:
	var at: Dictionary = {}
	for thing: String in ["OldComputer", "FaxMachine", "LetterTray", "NoticeBoard", "OfficeClock", "Clue_P-03", "Model_P04"]:
		var it := _office().find_child(thing, true, false) as Node3D
		_assert(it != null, "%s is not in the room" % thing)
		at[thing] = _box_of(it) if it != null else AABB()
	_finished = true
	if at.values().has(AABB()):
		return
	var gap: Vector3 = at["OldComputer"].get_center() - at["Clue_P-03"].get_center()
	_assert(Vector2(gap.x, gap.z).length() < 2.10, "The computer is %.2f m from the phone, they don't stand on the same desk" % Vector2(gap.x, gap.z).length())
	var phone: Rect2 = _screen_rect(at["Clue_P-03"])
	_assert(Rect2(0.0, 0.0, 1.0, 1.0).encloses(phone) and not phone.intersects(_screen_rect(at["OldComputer"])), "The computer hides the phone")
	for n: Node in _office().find_child("OldComputer", true, false).find_children("*", "MeshInstance3D", true, false):
		for i: int in range((n as MeshInstance3D).mesh.get_surface_count()):
			_assert(not ((n as MeshInstance3D).get_active_material(i) as StandardMaterial3D).emission_enabled, "The computer is on")
	_assert(absf(at["FaxMachine"].position.y - at["Model_P04"].end.y) < 0.02, "The fax machine doesn't stand on the cabinets")
	_assert(absf(_seen_box(_thing("FaxMachine")).get_center().x - _seen_box(_thing("OfficeClock")).get_center().x) < 0.35, "The fax machine is not under the clock")
	_assert(absf(at["LetterTray"].position.y - at["Model_P04"].end.y) < 0.02, "The letter tray doesn't stand on the cabinets")
	_assert(at["NoticeBoard"].position.y > 1.0 and _seen_box(_thing("NoticeBoard")).get_center().x < ROOM.position.x + 0.2, "The notice board is not on the wall at your left (Keiki's picture 4)")


## Keiki: "Computer place looks weird". So: every thing stands where Victor, who sits in his chair, would use it.
func _check_victor_can_use_his_things() -> void:
	_finished = true
	var chair: Vector3 = _seen_spot(_thing("VictorsChair"))
	var seat := Vector2(chair.x, chair.z)
	var desk: Rect2 = _constant("DESK")
	var side: Rect2 = _constant("DESK_SIDE")
	var pad: Vector3 = _seen_box(_thing("Model_P02")).get_center()
	_assert(seat.y < desk.position.y and absf(seat.x - pad.x) < 0.32, "The chair does not stand behind the writing pad: %s and %s" % [seat, pad])
	for thing: String in ["OldComputer", "TapeRecorder"]:
		var it: Node3D = _thing(thing)
		var ahead: Vector3 = _furniture().global_basis.inverse() * it.global_basis.z
		var front := Vector2(ahead.x, ahead.z).normalized()
		var way: Vector2 = seat - Vector2(_seen_spot(it).x, _seen_spot(it).z)
		_assert(front.dot(way.normalized()) > 0.70, "%s does not look to Victor: %.2f" % [thing, front.dot(way.normalized())])
		_assert(way.length() < 1.45, "%s is %.2f m from his chair" % [thing, way.length()])
	# Keiki: "As currently computer still odd in place, like does not blend in". So all of it stands on the steel top, where the two parts of the desk meet
	var top: float = _box_of(_office().find_child("VictorsDesk", true, false) as Node3D).end.y
	for n: Node in _office().find_child("OldComputer", true, false).find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			for v: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var p: Vector3 = _furniture().to_local(mi.global_transform * v)
				if not (desk.has_point(Vector2(p.x, p.z)) or side.has_point(Vector2(p.x, p.z))) or p.y < top - 0.004:
					var corner := Vector2(side.position.x, desk.position.y) # the inner corner of the desk is round
					if p.y < top - 0.004 or Vector2(p.x, p.z).distance_to(corner) > 0.12:
						_assert(false, "A part of the computer is not on the desk: %s" % p)
						return
	var body := _office().find_child("VictorsDesk", true, false) as Node3D
	_assert((_furniture().global_basis.inverse() * body.global_basis).z.z > 0.9 and _seen_box(body).position.z < side.position.y + 0.02, "The desk is turned the wrong way")
	var bin: Vector3 = _seen_spot(_thing("WasteBin"))
	_assert(bin.x - side.end.x > 0.2 and bin.x - side.end.x < 0.7 and bin.z > side.position.y, "The bin does not stand beside the desk")
	var cabinets: AABB = _seen_box(_thing("Model_P04"))
	_assert(bin.z - cabinets.end.z > 0.72, "The bin stands before the drawers of the cabinets")


## Keiki, 26 December, on the furniture: "research of basic office setup [...] before any new ideas in furniture placements". Seen from above: his chair rolls
## back, the two glass doors of the bookcase and the lowest drawers open, and nobody has to squeeze through.
func _check_there_is_room_to_open_and_walk() -> void:
	_finished = true
	var at: Dictionary = {}
	for thing: String in ["VictorsChair", "Bookcase", "Model_P04", "WasteBin", "CoatStand", "modern_arm_chair_01"]:
		at[thing] = _seen_floor(_thing(thing))
	var desk: Rect2 = _constant("DESK")
	var side: Rect2 = _constant("DESK_SIDE")
	var chair: Rect2 = at["VictorsChair"]
	var books: Rect2 = at["Bookcase"]
	var cabinets: Rect2 = at["Model_P04"]
	_assert(desk.position.y - books.end.y > Plan.BEHIND_A_DESK, "Only %.2f m from the desk to the bookcase: his chair can't roll back" % (desk.position.y - books.end.y))
	_assert(chair.position.y - books.end.y > Plan.SQUEEZE, "Only %.2f m between his chair and the bookcase: its doors can't open" % (chair.position.y - books.end.y))
	var doors := Rect2(books.position.x, books.end.y, books.size.x, books.size.x * 0.5) # two doors, each half as wide as the bookcase
	# his own chair has wheels, so it may stand a little before the first drawer
	var drawers := Rect2(cabinets.position.x, cabinets.end.y, cabinets.size.x, Plan.A_DRAWER)
	for thing: String in at:
		_assert(thing == "Bookcase" or not doors.intersects(at[thing]), "%s stands before the doors of the bookcase" % thing)
		_assert(thing in ["Model_P04", "VictorsChair"] or not drawers.intersects(at[thing]), "%s stands before the drawers of the cabinets" % thing)
	_assert(Plan.between(side, cabinets) > Plan.SQUEEZE, "Only %.2f m between the side of the desk and the cabinets" % Plan.between(side, cabinets))
	_assert(chair.end.x < side.position.x and side.position.x - chair.position.x > Plan.WALK, "His chair touches the side of the desk")
	_assert(desk.position.x - ROOM.position.x > Plan.WALK, "No way round the left end of the desk")
	_assert(ROOM.end.x - side.end.x > Plan.WALK, "No way round the right end of the desk")
	var visitor: Rect2 = at["modern_arm_chair_01"]
	_assert(visitor.position.y > desk.end.y and ROOM.end.y - visitor.end.y > Plan.WALK, "The visitor's chair can't be pushed back")


## Keiki's picture 3 of 26 December: the hall has two tones of blue, a thin dark rail between them and a flat light in the ceiling. The rail stops at the
## door, and the light hangs where the light of the hall comes from.
func _check_the_hall_is_painted_like_the_building() -> void:
	_finished = true
	for wall: String in ["HallWest1", "HallWest2", "HallWest3", "HallEast1", "HallEast2", "HallEast3", "HallEast4", "HallEast5", "HallNorth1", "HallNorth2", "HallSouth1", "HallSouth2"]:
		var low := _office().find_child("Low" + wall, true, false) as Node3D
		var rail := _office().find_child("Rail" + wall, true, false) as Node3D
		_assert(low != null and rail != null, "%s has no lower tone or no rail" % wall)
		if low == null or rail == null:
			continue
		var tone: AABB = low.global_transform * (low as MeshInstance3D).get_aabb()
		var bar: AABB = rail.global_transform * (rail as MeshInstance3D).get_aabb()
		_assert(absf(bar.get_center().y - tone.end.y) < 0.04 and bar.get_center().y > 0.85 and bar.get_center().y < 1.05, "The rail of %s runs at %.2f m" % [wall, bar.get_center().y])
		var over_the_door: bool = bar.end.z > DOORWAY_Z.x + 0.02 and bar.position.z < DOORWAY_Z.y - 0.02 or bar.end.z > 3.16 and bar.position.z < 4.18 # 304 and the stairs
		_assert(not (wall.begins_with("HallEast") and over_the_door), "The rail of %s crosses the door" % wall)
	var lights: Array[Node3D] = []
	for n: Node in _office().get_children():
		if n is Node3D and (n.scene_file_path.is_empty() and n.find_child("Glow", true, false) != null):
			lights.append(n as Node3D)
	_assert(lights.size() == 4, "%d flat lights hang in the hall, it should be 4" % lights.size())
	for lamp: Node3D in lights:
		var box: AABB = _box_of(lamp)
		_assert(box.position.x > -5.2 and box.end.x < -2.74 and box.position.y > 2.85, "A flat light does not hang at the ceiling of the hall: %s" % box)
		var near: float = INF
		for l: Node in _office().find_children("*", "SpotLight3D", true, false):
			near = minf(near, (l as Node3D).global_position.distance_to(box.get_center()))
		_assert(near < 0.45, "No light comes from the flat light: %.2f m" % near)


## Keiki, on old lawyers' offices: "those also fits the games feeling". Two small things: papers tied with flat red tape, and a short row of old books.
func _check_red_tape_and_old_books() -> void:
	_finished = true
	var cabinets: AABB = _box_of(_office().find_child("Model_P04", true, false) as Node3D)
	for thing: String in ["TapedBundle", "TapedBundleInTray", "Bookcase"]:
		var it := _office().find_child(thing, true, false) as Node3D
		_assert(it != null, "%s is not in the room" % thing)
		if it != null and thing == "TapedBundle":
			_assert(absf(_box_of(it).position.y - cabinets.end.y) < 0.02, "%s does not stand on the cabinets" % thing)


## Keiki's picture of 26 December: a computer of the late 1990s, a small bookcase with glass, one certificate. No year stands anywhere.
func _check_it_is_the_late_1990s() -> void:
	_finished = true
	for thing: String in ["OldComputer", "Bookcase", "Certificate", "TapeRecorder"]:
		var it := _office().find_child(thing, true, false) as Node3D
		_assert(it != null, "%s is not in the room" % thing)
		if it != null:
			_assert(Rect2(0.0, 0.0, 1.0, 1.05).encloses(_screen_rect(_box_of(it))), "You don't see all of %s at the start: %s" % [thing, _screen_rect(_box_of(it))])
	for old: String in ["prop_old_computer", "prop_flat_recorder"]:
		for n: Node in _office().find_children("*", "", true, false):
			_assert(not n.scene_file_path.contains(old), "%s is still in the room" % old)


## It is Wednesday morning, after Leah's tea at 07:35. A clock that stands still, or one that shows 20:56, would look like a clue.
func _check_the_clock_fits_the_story() -> void:
	var clock := _office().find_child("OfficeClock", true, false) as Node3D
	_assert(clock != null, "There is no clock")
	if clock != null:
		_assert(Rect2(0.02, 0.05, 0.96, 0.93).encloses(_screen_rect(_box_of(clock))), "You don't see the clock at the start")
		var hour := clock.find_child("HourHand", true, false) as Node3D
		var minute := clock.find_child("MinuteHand", true, false) as Node3D
		var second := clock.find_child("SecondHand", true, false) as Node3D
		var hours: float = fposmod(-hour.rotation.z / TAU, 1.0) * 12.0
		var minutes: float = fposmod(-minute.rotation.z / TAU, 1.0) * 60.0
		_assert(hours * 60.0 > 7 * 60 + 36 and hours * 60.0 < 8 * 60 + 5, "The clock shows %.2f hours" % hours)
		_assert(absf(fmod(hours, 1.0) * 60.0 - minutes) < 1.0, "The two hands don't fit together: %.2f and %.1f" % [hours, minutes])
		var before: float = second.rotation.z
		await create_timer(1.2).timeout
		_assert(not is_equal_approx(before, second.rotation.z), "The clock stands still")
	for n: Node in _office().find_children("wall_clock*", "MeshInstance3D", true, false):
		_assert(not (n as MeshInstance3D).is_visible_in_tree(), "There are two clocks")
	_finished = true


# --- the room can still be played --------------------------------------------------------------------------

func _check_every_clue_can_be_reached_on_foot() -> void:
	var p: CharacterBody3D = _player()
	_office().call("hold_door_open", true)
	await physics_frame
	await physics_frame
	var places: Dictionary = _floor_you_can_walk_on()
	_assert(places.size() > 150, "You can only walk to %d places" % places.size())
	var ids: Array[StringName] = [&"P-01", &"P-02", &"P-03", &"P-04", &"P-05", &"P-06", &"P-07", &"P-08", &"LIST", &"LAMP"]
	for id: StringName in ids:
		var box: Node3D = _office().find_child("Clue_%s" % id, true, false) as Node3D
		_assert(box != null, "%s is not in the room" % id)
		if box == null:
			continue
		var at: Vector3 = (box.find_children("*", "CollisionShape3D", true, false)[0] as Node3D).global_position
		var found: bool = false
		for place: Vector3 in places.values():
			if Vector2(place.x - at.x, place.z - at.z).length() > 2.2:
				continue
			p.global_position = place
			var way: Vector3 = at - (place + Vector3(0.0, 1.58, 0.0))
			p.rotation.y = atan2(-way.x, -way.z)
			_camera().rotation.x = atan2(way.y, Vector2(way.x, way.z).length())
			p.force_update_transform()
			p.call("_update_aim_target")
			if p.get("_last_clue_id") == id:
				found = true
				break
		_assert(found, "%s can't be reached on foot" % id)
	_finished = true


## P-05: two marks of shoes with a narrow heel. They lie on the free rug beside the visitor's chair, so you can see them when you stand there.
func _check_the_shoe_marks_look_like_shoes() -> void:
	var place: Vector3 = _constant("VISITOR_AT")
	var box: AABB = AABB(place - Vector3(0.61, 0.0, 0.49), Vector3(1.22, 0.9, 0.98)) # the box around the clue
	var rug: MeshInstance3D = null
	for n: Node in _office().find_child("Model_P05", true, false).find_children("*", "MeshInstance3D", true, false):
		if n.name == "RunnerWeave":
			rug = n
		if String(n.name).begins_with("HeelPrint"):
			_assert(not (n as MeshInstance3D).is_visible_in_tree(), "The old white disc %s still lies there" % n.name)
	_assert(rug != null, "The rug is gone")
	var chair := Rect2(place.x - 0.337, place.z - 0.265, 0.674, 0.81) # with its arms
	for foot: String in ["ShoeMarkLeft", "ShoeMarkRight"]:
		var mark: MeshInstance3D = _office().find_child(foot, true, false)
		_assert(mark != null, "%s is missing" % foot)
		if mark == null or rug == null:
			continue
		var home: Transform3D = _furniture().global_transform.affine_inverse()
		var at: AABB = home * mark.global_transform * mark.get_aabb()
		var weave: AABB = home * rug.global_transform * rug.get_aabb()
		var middle := Vector2(at.get_center().x, at.get_center().z)
		_assert(at.size.z > 0.22 and at.size.z < 0.32, "%s is %.2f m long" % [foot, at.size.z])
		_assert(not chair.grow(0.02).has_point(middle), "%s is under the chair" % foot)
		_assert(weave.grow(0.02).encloses(at), "%s isn't on the rug: %s in %s" % [foot, at, weave])
		_assert(box.grow(0.01).encloses(at), "%s is outside of the clue" % foot)
		_assert(at.position.y > weave.end.y and at.end.y < weave.end.y + 0.003, "%s is at %.4f, the rug is at %.4f" % [foot, at.position.y, weave.end.y])
	_finished = true


func _check_there_is_only_one_way_out() -> void:
	_stand(Vector3(0.35, 0.0, 1.00), Vector3(0.0, 0.8, 0.0))
	await create_timer(1.3).timeout
	for place: Vector3 in _floor_you_can_walk_on().values(): # the door is shut, so nobody may leave the office
		if not OFFICE.has_point(Vector2(place.x, place.z)):
			_assert(false, "With the door shut you can still walk to %s" % place)
			break
	_finished = true
