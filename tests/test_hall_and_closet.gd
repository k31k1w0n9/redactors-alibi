extends SceneTree

## The hall of City Hall and Novak's closet, as in Keiki's pictures 2, 3 and 11 of 26 December 2026, and four quiet things that Keiki put into
## Case 1 ("Yes, add them"): a camera in the hall, a missing tape, a post box without a name and a key without a name.
## They are not clues. Nobody speaks about them, nothing can be picked up, and the 15 clue cards and all right pairs stay as they were.
## The sizes and the free floor come from look/furniture-rules.md and look/furniture-placing.md of the project files.

const TEST_PROGRESS: String = "user://test_hall_and_closet.cfg"
const TEST_SAVE: String = "user://test_hall_and_closet_save.json"
const Plan := preload("res://tests/plan_view.gd")
const STEP: float = 0.2
const HALL := Rect2(-5.2, -6.4, 2.46, 11.6)           # from above: x and z in metres. North of Office 304 it goes on for 4 m
const BOXES: Array[String] = ["", "Hale", "Leah", "Novak", "Reyes", "Sterling", "Victor"] # from left to right, as you stand before them
const CLUES: Array[String] = ["P-01", "P-02", "P-03", "P-04", "P-05", "P-06", "P-07", "P-08"]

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
		"_check_one_camera_and_what_it_sees", "_check_seven_post_boxes", "_check_the_full_box", "_check_one_tape_is_missing", "_check_the_recorder_is_broken",
		"_check_the_key_board", "_check_nothing_new_is_a_clue", "_check_the_closet_is_a_room_of_city_hall", "_check_a_person_can_use_everything",
		"_check_you_can_walk_to_everything", "_check_office_305_has_the_same_door", "_check_reyes_has_a_second_lock", "_check_every_letter_can_be_written", "_check_the_door_log_and_the_tape",
		"_check_the_bar_says_where_you_are", "_check_the_wall_beside_304_is_too_long", "_check_the_empty_hook_says_nothing_new", "_check_the_house_is_american",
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
	print("test_hall_and_closet: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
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


func _constant(what: String) -> Variant:
	return (_office().get_script() as Script).get_script_constant_map()[what]


func _thing(what: String) -> Node3D:
	var n := _office().find_child(what, true, false) as Node3D
	_assert(n != null, "%s is not there" % what)
	return n


func _box_of(node: Node3D) -> AABB:
	var all := AABB()
	var parts: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		parts.append(node)
	for n: Node in parts:
		var b: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		all = b if all.size == Vector3.ZERO else all.merge(b)
	return all


## The cards with a word on them that hang under this thing, from left to right as you stand before it
func _cards(on: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n: Node in on.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta(&"words"):
			out.append(n as Node3D)
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		var pa: Vector3 = on.to_local(a.global_position)
		var pb: Vector3 = on.to_local(b.global_position)
		return pa.x < pb.x if absf(pa.y - pb.y) < 0.06 else pa.y > pb.y)
	return out


func _words_on(cards: Array[Node3D]) -> Array[String]:
	var out: Array[String] = []
	for c: Node3D in cards:
		out.append(String(c.get_meta(&"words")))
	return out


func _walk() -> Dictionary:
	var p: CharacterBody3D = _main.get("_player")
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
			if not p.test_move(Transform3D(Basis.IDENTITY, reached[cell]), Vector3(way.x * STEP, 0.0, way.y * STEP)):
				reached[to] = Vector3(to.x * STEP, y, to.y * STEP)
				next.append(to)
	return reached


# --- the four quiet things ----------------------------------------------------------------------------------

## One camera in the hall, none in Office 304. It sees who comes to 304, and it has its back to the closet: so nobody can say who went to the closet.
func _check_one_camera_and_what_it_sees() -> void:
	var cameras: Array[Node] = _office().find_children("HallCamera*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.get_parent() == _office())
	_assert(cameras.size() == 1, "%d cameras, it should be 1" % cameras.size())
	if not cameras.is_empty():
		var cam := cameras[0] as Node3D
		var box: AABB = _box_of(cam)
		_assert(HALL.has_point(Vector2(box.get_center().x, box.get_center().z)), "The camera is not in the hall: %s" % box.get_center())
		_assert(box.position.y > 2.05, "Somebody hits the camera with the head: %s" % box)
		_assert(_cards(cam).is_empty(), "There are words at the camera")
		var eye := cam.find_child("CameraHead", true, false) as Node3D
		_assert(eye != null, "The camera has no head that looks somewhere")
		if eye != null:
			for near: String in ["Door304", "HallWindowOutside"]:
				_assert(not _box_of(cam).intersects(_box_of(_thing(near)).grow(0.02)), "The camera hangs over %s" % near)
			_assert(_box_of(eye).end.y < 2.80, "The camera is too close to the ceiling: only its cable goes up there")
			var looks: Vector3 = eye.global_basis.z.normalized()
			var from: Vector3 = eye.global_position
			var closet: Vector3 = _constant("CLOSET_DOOR_AT")
			var door: Vector3 = _constant("DOOR_AT")
			var to_closet: float = rad_to_deg(looks.angle_to(closet + Vector3(0.0, 1.0, 0.0) - from))
			var to_304: float = rad_to_deg(looks.angle_to(door + Vector3(-0.35, 1.0, 0.0) - from))
			_assert(to_closet > 80.0, "The camera sees the closet door, %.0f degrees off its middle" % to_closet)
			_assert(to_304 < 48.0, "The camera does not see who stands before 304: %.0f degrees" % to_304)
	_finished = true


func _check_seven_post_boxes() -> void:
	var shelf: Node3D = _thing("PostBoxes")
	if shelf != null:
		var cards: Array[Node3D] = _cards(shelf).filter(func(c: Node3D) -> bool: return not c.name.begins_with("BoxNote"))
		_assert(_words_on(cards) == BOXES, "The name cards say %s" % [_words_on(cards)])
		var letters: Array = cards.filter(func(c: Node3D) -> bool: return c.has_meta(&"letter_size")).map(func(c: Node3D) -> float: return c.get_meta(&"letter_size"))
		_assert(letters.size() == 6 and letters.max() - letters.min() < 0.00001, "One typewriter wrote all the cards, but the letters are %s m high" % [letters])
		_assert(not letters.is_empty() and letters.min() > 0.0150, "The names on the boxes are only %.4f m high" % letters.min())
		var box: AABB = _box_of(shelf)
		_assert(box.position.x < HALL.position.x + 0.02 and box.end.x < HALL.position.x + 0.40, "The boxes do not hang flat on the wall of the hall: %s" % box)
		var middle: float = (cards[0].global_position.y + box.end.y) * 0.5 if not cards.is_empty() else 0.0
		_assert(middle > 1.20 and middle < 1.62, "The boxes hang at %.2f m, a person can't use them" % middle)
	_finished = true


## The box with the empty card is full of letters, right beside Hale's, and Novak wonders. The other boxes are nearly empty.
func _check_the_full_box() -> void:
	var shelf: Node3D = _thing("PostBoxes")
	if shelf != null:
		var letters: Array[int] = []
		for i: int in range(7):
			letters.append(shelf.find_children("Letter%d_*" % i, "Node3D", true, false).size())
		_assert(letters[0] >= 6, "Only %d letters are in the box without a name" % letters[0])
		for i: int in range(1, 7):
			_assert(letters[i] <= 1, "Box %d has %d letters. Only one box is full" % [i, letters[i]])
		var note := shelf.find_child("BoxNote", true, false) as Node3D
		_assert(note != null, "Novak's note is not there")
		if note != null:
			_assert(String(note.get_meta(&"words")).replace("\n", " ") == "This box is always full. Whose is it?", "The note says '%s'" % note.get_meta(&"words"))
			var full: Node3D = _cards(shelf).filter(func(c: Node3D) -> bool: return not c.name.begins_with("BoxNote"))[0]
			_assert(absf(note.global_position.z - full.global_position.z) < 0.06, "The note does not hang at the full box")
			_assert(note.global_position.y > 0.98, "The note hangs too low to read")
	_finished = true


## Every day has a number. 62 is the day that never was: its tape is not there. Nobody says a word about it, and no date and no month is on a tape.
func _check_one_tape_is_missing() -> void:
	var shelf: Node3D = _thing("DayTapes")
	if shelf != null:
		var cards: Array[Node3D] = _cards(shelf)
		var said: Array[String] = _words_on(cards)
		_assert(said.has("061") and said.has("063"), "The tapes 061 and 063 are not both there: %s" % [said])
		_assert(not said.has("062"), "Tape 062 is there")
		for i: int in range(said.size()):
			_assert(said[i].length() == 3 and said[i].is_valid_int(), "A tape says '%s'. Only the number of the day may stand there" % said[i])
			if i > 0:
				var missing: int = int(said[i]) - int(said[i - 1]) - 1
				var free: float = cards[i].global_position.distance_to(cards[i - 1].global_position)
				_assert(missing == (1 if said[i] == "063" else 0), "%s stands beside %s" % [said[i], said[i - 1]])
				_assert((free > 0.060) == (missing == 1), "From tape %s to %s it is %.3f m" % [said[i - 1], said[i], free])
	_finished = true


## Novak ordered a new part for the recorder, because somebody cut the tape out. So no picture is on the screen, and no lamp is on.
func _check_the_recorder_is_broken() -> void:
	var set_: Node3D = _thing("ClosetRecorder")
	if set_ != null:
		for n: Node in set_.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			for i: int in range(mi.mesh.get_surface_count()):
				var m := mi.get_active_material(i) as StandardMaterial3D
				_assert(m == null or not m.emission_enabled or m.emission.get_luminance() * m.emission_energy_multiplier < 0.01, "%s shines on the broken recorder" % (m.resource_name if m != null else ""))
		_assert(set_.find_children("*", "Light3D", true, false).is_empty(), "A light is on at the recorder")
	_finished = true


## The last key belongs to a door that nobody names. MK-3 is not on its hook: it lies on the table, under the yellow oil.
func _check_the_key_board() -> void:
	var board: Node3D = _thing("KeyBoard")
	if board != null:
		var said: Array[String] = _words_on(_cards(board))
		_assert(said.size() == 6 and said[-1] == "", "The labels say %s. The last one must be empty" % [said])
		_assert(said.count("") == 1, "More than one label is empty: %s" % [said])
		for word: String in said:
			for never: String in ["303", "304", "305", "K-14"]: # MK-3 locks 304, and K-14 hangs on another list (Case 2)
				_assert(not word.contains(never) or word.begins_with("MK-"), "A label says %s" % word)
		_assert(said.has("MK-3"), "The hook of MK-3 is not there")
		for i: int in range(said.size()):
			var keys: int = board.find_children("Key%d_*" % i, "Node3D", true, false).size()
			_assert(keys == (0 if said[i] == "MK-3" else 1), "%d keys hang under '%s'" % [keys, said[i]])
	var tag: Node3D = _thing("Clue_P-07")
	if tag != null:
		_assert(_words_on(_cards(tag)) == ["MK-3"], "The key on the table says %s" % [_words_on(_cards(tag))])
	_finished = true


func _check_nothing_new_is_a_clue() -> void:
	var found: Array[String] = []
	for n: Node in _office().find_children("*", "", true, false):
		if n.get(&"clue_id") != null and n.get(&"prompt_key") != null:
			found.append(String(n.get(&"clue_id")))
	found.sort()
	_assert(found == ["LAMP", "LIST"] + CLUES + ["club_map"], "You can look at %s" % [found])
	var db: Script = load("res://data/case1_database.gd")
	_assert((db.call("build_clues") as Array).size() == 15, "Case 1 has %d clue cards" % (db.call("build_clues") as Array).size())
	var closet: Node3D = _thing("Clue_P-07")
	if closet != null: # the prompt "Novak's closet" comes at the oil and the key, not at the tapes, the screen or the key board
		var shape := closet.find_children("*", "CollisionShape3D", true, false)[0] as CollisionShape3D
		var half: Vector3 = (shape.shape as BoxShape3D).size * 0.5
		var box: AABB = shape.global_transform * AABB(-half, half * 2.0)
		for other: String in ["DayTapes", "ClosetRecorder", "KeyBoard"]:
			var it: Node3D = _thing(other)
			_assert(it == null or not box.intersects(_box_of(it)), "The clue box of the closet covers %s" % other)
	_finished = true


# --- the room -----------------------------------------------------------------------------------------------

## Keiki: "won't that be too inconsistent". The closet has the walls, the skirting, the lamp and the door of the building.
func _check_the_closet_is_a_room_of_city_hall() -> void:
	var room: Rect2 = _constant("CLOSET")
	_assert(room.position.y >= HALL.end.y + 0.1 and room.position.x >= HALL.position.x - 0.05 and room.end.x <= HALL.end.x + 0.6, "The closet is not behind the end of the hall: %s" % room)
	_assert(room.size.x > 1.8 and room.size.y > 1.8 and room.get_area() < 9.0, "The closet is %.1f x %.1f m" % [room.size.x, room.size.y])
	var plaster: StandardMaterial3D = (_thing("WestCorridorWall").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override as StandardMaterial3D
	for wall: String in ["ClosetWest", "ClosetEast", "ClosetSouth"]:
		var n: Node3D = _thing(wall)
		if n == null:
			continue
		var mat := (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override as StandardMaterial3D
		_assert(mat != null and mat.albedo_texture == plaster.albedo_texture and mat.albedo_color.is_equal_approx(plaster.albedo_color), "%s has another paint than the building" % wall)
	_assert(not _office().find_children("Skirting*Closet*", "", true, false).is_empty(), "The closet has no skirting board")
	var lamps: int = 0
	for n: Node in _office().find_children("*", "OmniLight3D", true, false):
		var at: Vector3 = (n as Node3D).global_position
		if room.has_point(Vector2(at.x, at.z)):
			lamps += 1
	_assert(lamps >= 1 and lamps <= 2, "%d lights in the closet" % lamps)
	_assert(_office().find_child("CorridorCrimsonSconceBox", true, false) == null and _office().find_child("CorridorCrimsonRim", true, false) == null, "The red lamp of the old closet is still in the hall")
	_finished = true


## What a caretaker needs: a door that is wide enough and stands open, a table to work at, and shelf, keys and post boxes where a hand can reach.
func _check_a_person_can_use_everything() -> void:
	var room: Rect2 = _constant("CLOSET")
	var door: Node3D = _thing("ClosetDoor")
	var leaf: Node3D = door.find_child("DoorLeaf304", true, false) as Node3D if door != null else null
	_assert(leaf != null, "The closet door has no leaf")
	if leaf != null:
		var flat: Rect2 = Plan.covers(leaf)
		_assert(flat.end.y < HALL.end.y + 0.02 and flat.size.y < 0.36, "The door of the closet does not stand flat at the wall of the hall: %s" % flat)
		_assert(flat.size.x > 0.85, "The door is only %.2f m wide" % flat.size.x)
	var at: Dictionary = {}
	for thing: String in ["ClosetTable", "ClosetBroom", "BreakerBox", "KeyBoard", "DayTapes", "ClosetRecorder"]:
		var n: Node3D = _thing(thing)
		at[thing] = Plan.covers(n, 9.0) if n != null else Rect2()
		_assert(n == null or room.grow(0.03).encloses(at[thing]), "%s stands in the wall: %s" % [thing, at[thing]])
	var table: Rect2 = at["ClosetTable"]
	var top: float = _box_of(_thing("ClosetTable")).end.y
	_assert(top > 0.70 and top < 0.80, "The table is %.2f m high" % top)
	_assert(table.position.y - room.position.y > 1.07, "Only %.2f m before the table: nobody can stand and work there" % (table.position.y - room.position.y))
	_assert(table.end.y > room.end.y - 0.10, "The table does not stand at the wall")
	var tapes: AABB = _box_of(_thing("DayTapes"))
	_assert(tapes.position.y > 1.10 and tapes.end.y < 1.70, "The tapes stand at %.2f to %.2f m" % [tapes.position.y, tapes.end.y])
	_assert(_box_of(_thing("ClosetRecorder")).end.y < tapes.position.y + 0.12, "The screen is higher than the shelf over it")
	_assert(table.grow(0.02).encloses(at["ClosetRecorder"]), "The recorder looks over the edge of the table")
	var keys: AABB = _box_of(_thing("KeyBoard"))
	_assert(keys.get_center().y > 1.30 and keys.get_center().y < 1.60, "The key board hangs at %.2f m" % keys.get_center().y)
	for thing: String in ["ClosetTable", "ClosetBroom"]: # you stand before the key board
		var free := Rect2(room.position.x, keys.position.z, Plan.WALK, keys.size.z)
		_assert(not free.intersects(at[thing]), "%s stands before the key board" % thing)
	var post: Rect2 = Plan.covers(_thing("PostBoxes"), 9.0)
	_assert(HALL.end.x - post.end.x > 1.5, "Only %.2f m are free before the post boxes" % (HALL.end.x - post.end.x))
	_finished = true


func _check_you_can_walk_to_everything() -> void:
	_office().call("hold_door_open", true)
	await physics_frame
	await physics_frame
	var places: Array = _walk().values()
	var room: Rect2 = _constant("CLOSET")
	var inside: int = 0
	for p: Vector3 in places:
		if room.has_point(Vector2(p.x, p.z)):
			inside += 1
		_assert(room.has_point(Vector2(p.x, p.z)) or HALL.grow(0.01).has_point(Vector2(p.x, p.z)) or p.x > -2.75 and p.z < 2.4 or absf(p.x - (_constant("CLOSET_DOOR_AT") as Vector3).x) < 0.5, "You can walk to %s" % p)
	_assert(inside >= 12, "You can stand at only %d places in the closet" % inside)
	for thing: Array in [["DayTapes", 1.1], ["ClosetRecorder", 1.0], ["KeyBoard", 0.9], ["PostBoxes", 0.8]]:
		var n: Node3D = _thing(thing[0])
		if n == null:
			continue
		var at: Vector3 = _box_of(n).get_center()
		var near: float = INF
		for p: Vector3 in places:
			near = minf(near, Vector2(p.x - at.x, p.z - at.z).length())
		_assert(near < float(thing[1]), "You can't come closer than %.2f m to %s" % [near, thing[0]])
	_finished = true


## Beside Office 304 the wall is too long, with room for one more door. Nothing hangs there, and nobody says why (Keiki, 26 December: "Build both").
func _check_the_wall_beside_304_is_too_long() -> void:
	var north := AABB(Vector3(-5.35, 0.02, -6.55), Vector3(2.72, 2.90, 4.10))
	var wall: Dictionary = {}
	for n: Node in _office().find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var box: AABB = _office().global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		if not north.has_point(box.get_center()):
			continue
		var flat: bool = minf(box.size.x, box.size.z) < 0.22 and maxf(box.size.x, box.size.z) > 0.9 # a wall, its low paint, its rail, its skirting
		_assert(flat or box.position.y > 2.7, "%s is in the empty part of the hall: %s" % [mi.get_path().get_concatenated_names().get_slice("/Office", 1), box])
		if flat and absf(box.end.x - box.position.x) < 0.22 and absf(box.get_center().x + 2.7) < 0.12:
			wall[mi.name] = box
	_assert(not wall.is_empty(), "There is no wall north of Office 304")
	for n: Node in _office().find_children("*", "", true, false):
		if n is Label3D or n.has_meta(&"words"):
			_assert(not north.has_point(_office().to_local((n as Node3D).global_position)), "Something is written in the empty part of the hall")
	var free: float = -1.48 - HALL.position.y
	_assert(free > 4.0, "Only %.1f m of wall beside door 304, no room for one more door" % free)
	# you can walk there, up to the end
	var last: float = INF
	for p: Vector3 in _walk().values():
		if p.x < -2.8:
			last = minf(last, p.z)
	_office().call("hold_door_open", true)
	await physics_frame
	await physics_frame
	for p: Vector3 in _walk().values():
		if p.x < -2.8:
			last = minf(last, p.z)
	_assert(last < HALL.position.y + 0.6, "You can only walk to %.1f" % last)
	# the lights hang in equal steps
	var lights: Array = (_constant("HALL_LIGHTS") as Array).duplicate()
	lights.sort()
	_assert(lights.size() == 3 and lights[0] > HALL.position.y + 0.8, "The lights hang at %s" % [lights])
	for i: int in range(1, lights.size() - 1):
		_assert(absf((lights[i] - lights[i - 1]) - (lights[i + 1] - lights[i])) < 0.12, "The lights do not hang in equal steps: %s" % [lights])
	_finished = true


## Office 305 is a room of the same house: a door with ribbed glass like 304, not a dark corner. The map of the house hangs beside it.
func _check_office_305_has_the_same_door() -> void:
	var door: Node3D = _thing("Door305")
	var map: Node3D = _thing("Clue_P-08")
	if door != null and map != null:
		_assert(door.find_child("DoorLeaf304", true, false) != null, "The door of 305 is another kind of door")
		_assert(absf(door.global_position.x - (_constant("DOOR_AT") as Vector3).x) < 0.02, "The door of 305 is not in the wall of the hall")
		_assert(_box_of(door).size.y > 2.0, "The door of 305 is too low")
		var shapes: Array[Node] = map.find_children("*", "CollisionShape3D", true, false)
		_assert(shapes.size() == 2, "The clue should be the map and the glass of the door")
		var on_the_glass: bool = false
		for s: Node in shapes:
			on_the_glass = on_the_glass or (s as Node3D).global_position.distance_to(door.global_position + Vector3(0.0, 1.46, 0.0)) < 0.25
		_assert(on_the_glass, "You can't look at the glass of the door")
		var model: Rect2 = Plan.covers(map, 9.0)
		var frame: Rect2 = Plan.covers(door)
		_assert(Plan.between(model, frame) > 0.10, "The map hangs over the door frame")
		_assert(Plan.between(model, Plan.covers(_thing("HallWindowOutside"), 9.0)) > 0.10, "The map hangs over the window of 304")
	_finished = true


## Reyes was afraid of his own boss, so there is a second lock on his door, and it is new. Only from the hall, only on 305. It is no clue: nobody speaks about it.
func _check_reyes_has_a_second_lock() -> void:
	_finished = true
	var lock := _office().find_child("SecondLock", true, false) as Node3D
	_assert(lock != null, "The door of 305 has one lock")
	if lock == null:
		return
	_assert(_office().find_children("SecondLock*", "", true, false).size() == 1 and _thing("Door305").is_ancestor_of(lock), "Another door has a second lock too")
	var leaf := _thing("Door305").find_child("DoorLeaf304", true, false) as Node3D
	var handle: Vector3 = leaf.to_local((leaf.find_child("DoorHandle304", true, false) as Node3D).global_position)
	var at: Vector3 = leaf.to_local(lock.global_position)
	_assert(absf(at.x - handle.x) < 0.05 and at.y - handle.y > 0.12 and at.y - handle.y < 0.35, "The second lock is not over the first one: %s, the handle is at %s" % [at, handle])
	var box: AABB = _box_of(lock)
	var wood: float = INF # how far the lock is from the wood behind it
	var mesh: TriangleMesh = (leaf as MeshInstance3D).mesh.generate_triangle_mesh()
	var hit: Dictionary = mesh.intersect_ray(Vector3(at.x, at.y + 0.034, 0.5), Vector3.FORWARD)
	if not hit.is_empty():
		wood = at.z - (hit["position"] as Vector3).z
	_assert(absf(wood) < 0.0015, "The lock is %.4f m away from the wood" % wood)
	_assert(box.position.x < leaf.to_global(Vector3(0.0, 0.0, 0.045)).x, "The lock is not on the side of the hall")
	for shape: Node in _thing("Clue_P-08").find_children("*", "CollisionShape3D", true, false):
		var area: AABB = (shape as Node3D).global_transform * AABB(-((shape as CollisionShape3D).shape as BoxShape3D).size * 0.5, ((shape as CollisionShape3D).shape as BoxShape3D).size)
		_assert(not area.intersects(box), "The second lock is a part of a clue")


func _check_every_letter_can_be_written() -> void:
	for n: Node in _office().find_children("*", "MeshInstance3D", true, false):
		if not n.has_meta(&"words"):
			continue
		var words: String = n.get_meta(&"words")
		for line: String in words.split("\n"):
			_assert(not StrokeLetters.missing(line, bool(n.get_meta(&"by_hand"))), "'%s' has a letter that nobody can draw" % line)
	_finished = true


## The clue "Door log" has two parts: the print of the card readers, and what the hall tape shows. The computer knows that the tape was cut, not who did it.
func _check_the_door_log_and_the_tape() -> void:
	var log_: PackedStringArray = String(TranslationServer.translate("CLUE_D02_SUMMARY")).split("\n")
	_assert(log_.size() == 6 and log_[5] == "Cut out until 9:08, lights on.", "The last line of the door log is '%s'" % log_[-1])
	_assert(log_[4] == "Hall tape: 8:48 lights off.", "The tape is not cut at the times of the dark hall")
	_assert("lights" not in "".join(log_.slice(0, 4)), "A card reader at the doors can't know about the lamps")
	_finished = true


## The bar at the top names the place where you stand, also after a talk with somebody.
func _check_the_bar_says_where_you_are() -> void:
	var player: Node3D = _main.get("_player")
	var label: Label = (_main.get("_hud") as Object).get("_room_label")
	var places: Array[Array] = [
		[Vector3(0.6, 0.1, 1.5), "CITY HALL, OFFICE 304"], [Vector3(-4.0, 0.1, 1.5), "CITY HALL, 3RD FLOOR HALL"],
		[Vector3(-3.9, 0.1, 6.3), "CITY HALL, NOVAK'S CLOSET"], [Vector3(-4.0, 0.1, -1.9), "CITY HALL, 3RD FLOOR HALL"], [Vector3(-1.6, 0.1, -0.9), "CITY HALL, OFFICE 304"],
	]
	for place: Array in places:
		player.global_position = place[0]
		for i: int in range(3):
			await process_frame
		_assert(label.text == place[1], "At %s the bar says: %s" % [place[0], label.text])
	player.global_position = places[2][0]
	_main.call("_enter_interrogation", &"reyes")
	for i: int in range(3):
		await process_frame
	_assert(not label.text.contains("CLOSET"), "In a talk the bar says: %s" % label.text)
	_main.call("_exit_interrogation")
	for i: int in range(3):
		await process_frame
	_assert(label.text == places[2][1], "After the talk the bar says: %s" % label.text)
	_finished = true


## Hook MK-3 is empty because this key lies on the table in the same room, with its name on it. That is the clue P-07, so the board gives nothing away.
func _check_the_empty_hook_says_nothing_new() -> void:
	var board: Node3D = _office().find_child("KeyBoard", true, false)
	var things: Node3D = _office().find_child("Model_P07", true, false)
	_assert(board != null and things != null, "The key board or the things on the table are missing")
	if board != null and things != null:
		_assert(_constant("CLOSET").has_point(Vector2(things.global_position.x, things.global_position.z)), "Key MK-3 doesn't lie in the closet")
		var names: Array[String] = []
		for card: Node in things.find_children("Card*", "", true, false):
			names.append(str(card.get_meta("words", "")))
		_assert(names.size() == 1 and names[0] == "MK-3", "The key on the table is called %s" % [names])
	_assert(tr("CLUE_P07_SUMMARY").contains("key MK-3"), "The clue doesn't name the key any more")
	_finished = true


## Every fix here has a page in look/whole-game-check.md: signs since the law of 1990, a card reader for the door log, the key of the dead man, sockets, and boxes for the old tapes.
func _check_the_house_is_american() -> void:
	var said: Array[String] = []
	for n: Node in _office().find_children("RoomNumber", "Label3D", true, false):
		said.append((n as Label3D).text)
		_assert(absf((n as Node3D).global_position.y - 1.524) < 0.05, "The sign %s does not hang 60 inches high" % said[-1])
	said.sort()
	_assert(said == (["304", "305"] as Array[String]), "The signs in the hall say %s" % [said])
	var door_side: float = _thing("Door304").global_position.z
	for thing: String in ["RoomSign304", "CardReader304", "VictorsKey", "WallSwitch"]:
		_assert(_thing(thing) != null and _thing(thing).global_position.z > door_side + 0.40, "%s is not on the side of the knob" % thing)
	_assert(_thing("PoliceTapeRest") != null and _thing("PoliceTapeRest").global_position.z < door_side - 0.40, "The rest of the police tape is not on the other side of the door")
	_assert(_office().find_children("WallSocket*", "", true, false).size() >= 2 and _office().find_children("PhonePlug*", "", true, false).size() >= 1, "Where do the cables end?")
	var last: int = 0
	for days: String in _constant("YEAR_BOXES"):
		var from_to: PackedStringArray = days.split("-")
		_assert(int(from_to[0]) == last + 1 and int(from_to[1]) > int(from_to[0]), "The boxes do not hold every day: %s" % days)
		last = int(from_to[1])
	_assert(last == 284, "The last box ends with day %d, but Victor died on day 284" % last) # 11 October
	_finished = true
