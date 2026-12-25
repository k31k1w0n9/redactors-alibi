extends SceneTree

## Office 304 has a look of its own: a small, quiet, nearly empty room, and one pane of its glass wall is black.
## These checks keep it quiet, keep other games' things out of it, and keep it playable: every clue can still be reached on foot.

const TEST_PROGRESS: String = "user://test_office_look.cfg"
const TEST_SAVE: String = "user://test_office_look_save.json"
const OFFICE := Rect2(-2.6, -2.4, 5.2, 4.8)          # Office 304 from above: x and z in metres
const DOORWAY_Z := Vector2(0.60, 1.90)               # the only way out, in the wall with the glass
const DETECTIVE_THINGS: Array[String] = ["fedora", "ashtray", "banker_lamp", "pendant", "chair_slatted", "light_switch", "glass_cupboard", "brass_lamp", "filing_cabinet", "cassette_recorder", "notebook_pen"]
const MOST_THINGS_ON_THE_DESK: int = 7               # phone, mug and blotter, pills, red lamp, folder, list, one bundle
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
		"_check_no_private_detective_things", "_check_one_pane_is_black", "_check_the_room_is_nearly_empty",
		"_check_the_shadow_is_on_the_right", "_check_the_middle_of_the_first_view_is_empty_wall",
		"_check_every_clue_can_be_reached_on_foot", "_check_there_is_only_one_way_out",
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


## Everything that hangs under this node, as one box in the room.
func _box_of(node: Node3D) -> AABB:
	var all := AABB()
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (n as MeshInstance3D).global_transform * (n as MeshInstance3D).get_aabb()
		all = b if all.size == Vector3.ZERO else all.merge(b)
	return all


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


func _check_one_pane_is_black() -> void:
	var glass: Node3D = _office().find_child("Partition304", true, false) as Node3D
	_assert(glass != null, "There is no glass wall")
	if glass != null:
		var black: int = 0
		for pane: Node in glass.find_children("*Pane*", "MeshInstance3D", true, false):
			var mat := (pane as MeshInstance3D).material_override as StandardMaterial3D
			black += 1 if mat != null and mat.albedo_color.get_luminance() < 0.02 else 0
		_assert(black == 1, "%d panes are black, it must be one" % black)
		_assert(glass.find_children("FlutedPane*", "MeshInstance3D", true, false).size() <= 6, "The glass wall has too many panes to be quiet")
	_finished = true


## Keiki: the first try was "too overwhelming and dense". So: few things on the desk, one lamp on the ceiling, nothing in rows.
func _check_the_room_is_nearly_empty() -> void:
	var desk: Rect2 = (_office().get_script() as Script).get_script_constant_map()["DESK"]
	var things: Array[String] = []
	for n: Node in _office().get_children():
		var it := n as Node3D
		if it == null or n is Light3D or String(n.name).ends_with("Collider"):
			continue
		var box: AABB = _box_of(it)
		var mid: Vector3 = box.get_center()
		if box.size != Vector3.ZERO and desk.has_point(Vector2(mid.x, mid.z)) and box.position.y > 0.70 and box.position.y < 1.0:
			things.append(String(it.name))
	_assert(things.size() >= 5 and things.size() <= MOST_THINGS_ON_THE_DESK, "%d things are on the desk: %s" % [things.size(), things])
	var lamps: int = 0
	for n: Node in _office().get_children():
		if n is Node3D and String(n.scene_file_path).contains("lamp") and _box_of(n as Node3D).end.y > 2.0:
			lamps += 1
	_assert(lamps == 1, "%d lamps hang in the room, it must be one" % lamps)
	_finished = true


# --- the first view ----------------------------------------------------------------------------------------

func _check_the_shadow_is_on_the_right() -> void:
	var walker: Node3D = _office().find_child("CorridorSilhouette", true, false) as Node3D
	var chest: Vector2 = _on_screen(walker.global_position + Vector3(0.0, 1.2, 0.0))
	_assert(chest.x > 0.70 and chest.x < 0.98, "The shadow stands at %.2f of the picture" % chest.x)
	var black: MeshInstance3D = _office().find_child("BlackPane", true, false) as MeshInstance3D
	_assert(black != null, "There is no black pane")
	if black != null:
		var at: Vector2 = _on_screen(black.global_transform * black.get_aabb().get_center())
		_assert(at.x > 0.60 and at.x < 0.97 and at.y > 0.05 and at.y < 0.9, "You can't see the black pane at the start: %s" % at)
	_finished = true


## You stand close to a desk and look at an empty wall. That is the mood of the room.
func _check_the_middle_of_the_first_view_is_empty_wall() -> void:
	var middle := Rect2(0.47, 0.22, 0.20, 0.26) # the lamp hangs left of it, the glass is right of it
	for n: Node in _office().find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		if box.size.x > 1.9 or box.size.z > 1.9 or not mi.is_visible_in_tree() or box.position.x < _camera().global_position.x + 0.3 or box.position.x > OFFICE.end.x + 0.1 or box.position.z > OFFICE.end.y:
			continue # walls, floor and ceiling, or not in front of you, or behind a wall
		_assert(not middle.intersects(_screen_rect(box)), "%s is in the middle of the first view" % n.get_path())
	_finished = true


# --- the room can still be played --------------------------------------------------------------------------

func _check_every_clue_can_be_reached_on_foot() -> void:
	var p: CharacterBody3D = _player()
	var places: Dictionary = _floor_you_can_walk_on()
	_assert(places.size() > 150, "You can only walk to %d places" % places.size())
	var ids: Array[StringName] = [&"P-01", &"P-02", &"P-03", &"P-04", &"P-05", &"P-06", &"P-07", &"P-08", &"LIST"]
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


func _check_there_is_only_one_way_out() -> void:
	var door := StaticBody3D.new()                   # shut the doorway, then nobody may leave the office
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.12, 2.2, DOORWAY_Z.y - DOORWAY_Z.x + 0.2)
	col.shape = shape
	door.add_child(col)
	door.position = Vector3(OFFICE.position.x, 1.1, (DOORWAY_Z.x + DOORWAY_Z.y) * 0.5)
	_office().add_child(door)
	await physics_frame
	await physics_frame
	for place: Vector3 in _floor_you_can_walk_on().values():
		if not OFFICE.has_point(Vector2(place.x, place.z)):
			_assert(false, "With the door shut you can still walk to %s" % place)
			break
	_finished = true
