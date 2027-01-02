extends SceneTree

## The two rooms of the questioning: Sterling sits in her own office, Reyes in the plain grey room.
## Her office is a room of City Hall like Victor's (Keiki, 26 December 2026: "aren't her room looks quite different from victor and hales
## room won't that be odd?"): the same walls, floor, skirting and lamp. Only the pieces below say that she is better paid.
## In her room there is no pane of ribbed glass, so the glass of her framed honour breaks instead. It has to be seen beside the text box.

## All that may stand in her office. A new piece needs a yes from Keiki
const PIECES: Array[String] = ["boss_desk", "arm_chair_leather", "bookcase_glass_tall", "club_sofa_red", "tea_table", "framed_honour", "small_safe"]
const OF_THE_BUILDING: Array[String] = ["window_grey_blinds", "pendant_cone_v2", "door_304", "round_back_chair"]
const Plan := preload("res://tests/plan_view.gd")

var _errors: Array[String] = []
var _finished: bool = false
var _main: Node
var _bay: Node3D
var _cs: Node
var _ss: Node


func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	_cs = root.get_node("CaseState")
	_ss = root.get_node("ScreenStack")
	_cs.set("progress_path", "user://test_questioning_rooms.cfg")
	for check: String in [
		"_check_marsh_has_her_own_office", "_check_only_these_pieces_are_hers", "_check_it_is_the_same_building_as_victors_room", "_check_each_piece_has_its_own_place", "_check_her_safe_is_shut_on_wednesday_only", "_check_you_see_her_and_the_frame_beside_the_text", "_check_a_mistake_breaks_the_frame",
		"_check_the_trap_breaks_it_all_the_way", "_check_the_light_leaves_her_face_when_she_lies", "_check_her_sleeve_glows_when_she_says_so", "_check_the_keys_lie_on_a_dark_strip", "_check_the_licences_are_written_down",
	]:
		if not OS.get_cmdline_user_args().is_empty() and not OS.get_cmdline_user_args().has(check):
			continue
		var before: int = _errors.size()
		_ss.call("clear_all")
		_cs.call("reset_case")
		_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(_main)
		await _frames(4)
		_ss.call("clear_all")
		_cs.call("meet", &"reyes")
		_bay = _main.get_node("World3D/InterrogationBay3D") as Node3D
		_finished = false
		await call(check)
		_assert(_finished, "%s stopped early" % check)
		print("  %s: %s" % ["OK" if _errors.size() == before else "FAILED", check.trim_prefix("_check_").replace("_", " ")])
		_ss.call("clear_all")
		_main.queue_free()
		await _frames(3)
	for e: String in _errors:
		printerr("FAIL: %s" % e)
	print("test_questioning_rooms: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
	quit(0 if _errors.is_empty() else 1)


# --- helpers -----------------------------------------------------------------------------------------------

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


func _frames(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _talk(encounter: StringName) -> void:
	_main.call("_enter_interrogation", encounter)
	await _frames(3)


func _office() -> Node3D:
	return _bay.get_node("MarshOffice") as Node3D


func _plain() -> Node3D:
	return _bay.get_node("PlainRoom") as Node3D


func _piece(piece: String) -> Node3D:
	return _office().find_child("prop_%s" % piece, true, false) as Node3D


func _frame_crack() -> float:
	var glass := _office().find_child("HonourGlass", true, false) as MeshInstance3D
	return float((glass.material_override as ShaderMaterial).get_shader_parameter("crack_amount"))


## Where a place in the bay is on the screen, 0 to 1
func _on_screen(place: Vector3) -> Vector2:
	var cam := _bay.get("bay_camera") as Camera3D
	return cam.unproject_position(place) / Vector2(root.get_visible_rect().size)


# --- checks ------------------------------------------------------------------------------------------------

func _check_marsh_has_her_own_office() -> void:
	for encounter: StringName in [&"marsh", &"reyes", &"ambush"] as Array[StringName]:
		await _talk(encounter)
		var plain: bool = encounter == &"reyes"
		_assert(_plain().visible == plain, "%s: the plain grey room is for Reyes only" % encounter)
		_assert(_office().visible != plain, "%s: the office with the sofa is for Sterling only" % encounter)
		_assert((_bay.get_node("MarshRig") as Node3D).visible != plain, "%s: the wrong person sits there" % encounter)
	_finished = true


func _check_only_these_pieces_are_hers() -> void:
	await _talk(&"marsh")
	for piece: String in PIECES:
		_assert(_piece(piece) != null, "Sterling's office has no %s" % piece)
	for n: Node in _office().get_children():
		if n.scene_file_path != "":
			var piece: String = n.scene_file_path.get_file().get_basename().trim_prefix("prop_")
			_assert(piece in PIECES or piece in OF_THE_BUILDING, "'%s' makes her office look like another building" % piece)
	_assert(_office().find_children("WindowOutside*", "MeshInstance3D", true, false).size() == 1, "One window with blinds is enough")
	_finished = true


## Keiki, 26 December 2026: "The sofa shouldnt be sticking close to the book shelves seems odd, and the coffee table should be in front of
## sofa not next to". The sizes are those of real offices, see tests/plan_view.gd
## Keiki, 27 December: "every characters and their respective environment", and "Build all": her safe is shut on Wednesday. After your report it is open and
## empty. Nobody speaks about it. You can see it past her, beside the text.
func _check_her_safe_is_shut_on_wednesday_only() -> void:
	_finished = true
	var safe: Node3D = _piece("small_safe")
	_assert(safe != null, "Sterling has no safe")
	if safe == null:
		return
	var door := safe.find_child("SafeDoor", true, false) as Node3D
	for day: Array in [[&"marsh", false], [&"ambush", true], [&"case2_trap", true], [&"marsh", false]]:
		await _talk(day[0])
		_assert((absf(door.rotation_degrees.y) > 70.0) == day[1] and (day[1] or absf(door.rotation_degrees.y) < 0.5), "In the talk '%s' the door of the safe stands at %.0f degrees" % [day[0], door.rotation_degrees.y])
	var walls: Rect2 = Plan.covers(safe)
	_assert(absf(safe.global_position.y - _office().global_position.y) < 0.01, "The safe does not stand on the floor")
	for piece: String in ["club_sofa_red", "tea_table", "bookcase_glass_tall", "boss_desk"]:
		_assert(Plan.between(walls, Plan.covers(_piece(piece))) > 0.25, "The safe stands too close to %s" % piece)
	await _talk(&"ambush")
	_assert(Plan.between(Plan.covers(safe), Plan.covers(_piece("club_sofa_red"))) > 0.10 and Plan.between(Plan.covers(safe), Plan.covers(_piece("tea_table"))) > 0.10, "The open door of the safe hits the sofa or the table")
	# nothing hides it: neither Sterling nor the table, and it does not lie under the text box
	var body: AABB = AABB()
	var first: bool = true
	for n: Node in safe.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == door or door.is_ancestor_of(mi):
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		body = box if first else body.merge(box)
		first = false
	var marsh := _bay.get("_marsh_rig") as Node3D
	var hidden: int = 0
	var all: int = 0
	for u: float in [0.12, 0.5, 0.88]:
		for v: float in [0.15, 0.5, 0.88]:
			var at := Vector3(lerpf(body.position.x, body.end.x, u), lerpf(body.position.y, body.end.y, v), body.end.z)
			var on: Vector2 = _on_screen(at)
			_assert(on.x > 0.36 and on.x < 0.97 and on.y > 0.10 and on.y < 0.93, "The safe is not in the picture: %s" % on)
			all += 1
			if _is_hidden(at, [marsh, _piece("tea_table"), _piece("club_sofa_red"), _piece("boss_desk")]):
				hidden += 1
	_assert(hidden <= 2, "%d of %d parts of the safe are hidden" % [hidden, all])


## Does something stand between the visitor's eyes and this place? The real shapes count, not their boxes
func _is_hidden(place: Vector3, by: Array) -> bool:
	var eye: Vector3 = (_bay.get("bay_camera") as Camera3D).global_position
	for piece: Node3D in by:
		for n: Node in piece.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree():
				continue
			var from: Vector3 = mi.global_transform.affine_inverse() * eye
			var to: Vector3 = mi.global_transform.affine_inverse() * place
			if mi.get_aabb().intersects_segment(from, to) == null:
				continue
			var mesh: TriangleMesh = mi.mesh.generate_triangle_mesh()
			if mesh != null and not mesh.intersect_segment(from, to).is_empty():
				return true
	return false


func _check_each_piece_has_its_own_place() -> void:
	await _talk(&"marsh")
	var sofa: Rect2 = Plan.covers(_piece("club_sofa_red"))
	var table: Rect2 = Plan.covers(_piece("tea_table"))
	var books: Rect2 = Plan.covers(_piece("bookcase_glass_tall"))
	var desk: Rect2 = Plan.covers(_piece("boss_desk"))
	var chair: Rect2 = Plan.covers(_piece("arm_chair_leather"))
	var door := _office().find_child("OfficeDoor", true, false) as Node3D
	_assert(Plan.between(sofa, books) > 0.90, "The sofa stands %.2f m from the bookcase, that looks odd" % Plan.between(sofa, books))
	# the sofa stands with its back at the right wall, so in front of it is to the left
	var gap: float = sofa.position.x - table.end.x
	_assert(gap >= Plan.TO_THE_SOFA.x and gap <= Plan.TO_THE_SOFA.y, "The table should stand in front of the sofa, 0.35 to 0.90 m away, it is %.2f" % gap)
	_assert(absf(table.get_center().y - sofa.get_center().y) < 0.15, "The table should stand in front of the middle of the sofa")
	_assert(table.size.y > table.size.x, "The long side of the table should run along the sofa")
	_assert(table.size.y > sofa.size.y * 0.55 and table.size.y < sofa.size.y * 0.75, "The table should be about two thirds as long as the sofa, it is %.2f of %.2f m" % [table.size.y, sofa.size.y])
	_assert(table.position.x - desk.end.x > Plan.WALK, "Nobody can walk between the desk and the table, %.2f m" % (table.position.x - desk.end.x))
	_assert(desk.size.x < 2.2 and desk.size.y < 1.1, "No office has a desk of %s m" % desk.size)
	var back: float = (_office().find_child("SkirtingBack", true, false) as Node3D).global_position.z
	_assert(desk.position.y - back > Plan.BEHIND_A_DESK and books.end.y < chair.position.y - 0.60, "Sterling cannot push her chair back")
	_assert(absf(books.get_center().x - chair.get_center().x) < 0.60, "The books are for work, so they stand behind her chair")
	_assert(door != null, "Her office has no door")
	if door != null:
		var way_in := Rect2(Plan.covers(door).get_center() + Vector2(-0.50, -1.0), Vector2(1.0, 0.95))
		for piece: String in PIECES:
			_assert(piece == "framed_honour" or not way_in.intersects(Plan.covers(_piece(piece))), "%s stands in the way of the door" % piece)
	# the frame hangs on free wall, not over the books
	_assert(Plan.between(Plan.covers(_piece("framed_honour"), 9.0), books) > 0.30, "The frame should hang on free wall")
	_finished = true


func _check_it_is_the_same_building_as_victors_room() -> void:
	await _talk(&"marsh")
	var office_304: Node = _main.get_node("World3D").find_child("SouthWall304", true, false).get_parent()
	for pair: Array in [["BackWall", "SouthWall304"], ["Ceiling", "Office304Ceiling"], ["SkirtingBack", "BaseboardSouth304"]]:
		var hers: StandardMaterial3D = _paint_of(_office().find_child(pair[0], true, false))
		var his: StandardMaterial3D = _paint_of(office_304.find_child(pair[1], true, false))
		_assert(hers != null and his != null, "No paint found on %s" % [pair])
		if hers != null and his != null:
			_assert(hers.albedo_color.is_equal_approx(his.albedo_color) and hers.albedo_texture == his.albedo_texture, "%s: not the paint of Victor's room" % pair[0])
	var tiles: StandardMaterial3D = _paint_of(_office().find_child("Floor", true, false))
	_assert(tiles.albedo_texture == _victors_tiles().albedo_texture and tiles.albedo_color.is_equal_approx(_victors_tiles().albedo_color), "Her floor should have the tiles of Victor's room")
	var under: float = (_office().find_child("Ceiling", true, false) as Node3D).position.y
	_assert(absf(under - (office_304.find_child("Office304Ceiling", true, false) as Node3D).position.y) < 0.01, "The ceilings should be at the same height")
	var lamp := _office().get_node("HangingLamp") as Node3D
	var victors := office_304.find_child("PendantFixture1968", true, false) as Node3D
	_assert(lamp.scene_file_path == victors.scene_file_path, "The same metal lamp should hang in both rooms")
	_assert((_office().get_node("HangingLampLight") as Light3D).light_color.is_equal_approx((office_304.find_child("PendantSpot304", true, false) as Light3D).light_color), "The lamps should have the same cold light")
	var at: Vector2 = _on_screen(lamp.global_position)
	_assert(at.x > 0.45 and at.x < 0.60 and at.y > 0.08 and at.y < 0.24, "You should see the lamp above the text box, it is at %s" % at)
	_finished = true


func _victors_tiles() -> StandardMaterial3D:
	return (load("res://scenes/world/city_hall_set.gd") as Script).call("floor_tiles") as StandardMaterial3D


func _paint_of(n: Node) -> StandardMaterial3D:
	if n == null:
		return null
	for mi: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
		if mi is MeshInstance3D:
			return (mi as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	return null


func _check_you_see_her_and_the_frame_beside_the_text() -> void:
	await _talk(&"marsh")
	var skeleton := (_bay.get_node("MarshRig") as Node3D).find_child("Skeleton3D", true, false) as Skeleton3D
	var head: Vector2 = _on_screen(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin)
	_assert(head.x > 0.25 and head.x < 0.42 and head.y > 0.25 and head.y < 0.60, "Sterling should sit left of the text, her head is at %s" % head)
	var glass := _office().find_child("HonourGlass", true, false) as MeshInstance3D
	var half: Vector2 = (glass.mesh as QuadMesh).size * 0.5
	for corner: Vector3 in [Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0)] as Array[Vector3]:
		var at: Vector2 = _on_screen(glass.global_transform * corner)
		_assert(at.x > head.x + 0.02 and at.x < 0.56 and at.y > 0.07 and at.y < 0.56, "The frame that breaks must be seen between Sterling and the text, a corner is at %s" % at)
	var sofa: Vector2 = _on_screen(_piece("club_sofa_red").global_position + Vector3(0, 0.45, 0))
	_assert(sofa.x > 0.5 and sofa.x < 0.95 and sofa.y < 0.80, "The red sofa should be in the picture, it is at %s" % sofa)
	var table: Vector2 = _on_screen(_piece("tea_table").global_position + Vector3(0, 0.45, 0))
	_assert(table.x > 0.55 and table.x < 0.90 and table.y > sofa.y and table.y < 0.85, "You should see the tea table in front of the sofa, it is at %s" % table)
	var books: Vector2 = _on_screen(_piece("bookcase_glass_tall").global_position + Vector3(0.35, 1.2, 0.3))
	_assert(books.x > 0.03 and books.x < head.x - 0.10, "You should see the books behind her chair, left of her head, they are at %s" % books)
	_finished = true


func _check_a_mistake_breaks_the_frame() -> void:
	await _talk(&"marsh")
	_assert(is_zero_approx(_frame_crack()), "The glass is whole as long as you make no mistake")
	_cs.emit_signal("integrity_changed", 3, 4)
	await create_timer(0.5).timeout
	_assert(_frame_crack() > 0.7, "A mistake should leave a crack in the frame, it is %.2f" % _frame_crack())
	_bay.call("set_glass_state", &"COMPOSED", true)
	_assert(_frame_crack() > 0.7, "The crack stays when she is calm again")
	_finished = true


func _check_the_trap_breaks_it_all_the_way() -> void:
	await _talk(&"case2_trap")
	_bay.call("set_glass_state", &"TRAP_SPRUNG", true)
	_assert(is_equal_approx(_frame_crack(), 1.0), "The trap should break the glass all the way, it is %.2f" % _frame_crack())
	_finished = true


func _check_the_light_leaves_her_face_when_she_lies() -> void:
	var face := _bay.get_node("BayFaceLight") as OmniLight3D
	await _talk(&"marsh")
	_bay.call("set_glass_state", &"COMPOSED", true)
	var calm: float = face.light_energy
	_bay.call("set_glass_state", &"DECEPTION", true)
	_assert(face.light_energy < calm * 0.75, "Her face should get darker when she lies")
	await _talk(&"reyes")
	_bay.call("set_glass_state", &"DECEPTION", true)
	_assert(is_equal_approx(face.light_energy, calm), "Reyes hides behind his glass, his light stays the same")
	_finished = true


func _check_her_sleeve_glows_when_she_says_so() -> void:
	await _talk(&"case2_trap")
	var powder := (_bay.get_node("MarshRig") as Node3D).find_child("SleevePowder", true, false) as Decal
	_assert(powder != null and not powder.visible, "No powder may show before she is caught")
	_bay.call("set_glass_state", &"TRAP_SPRUNG", true)
	_assert(powder.visible and powder.emission_energy > 0.5, "\"Why is my sleeve glowing?\": her sleeve should glow")
	var sleeve := (_bay.get_node("MarshRig") as Node3D).find_child("MarshCoat", true, false) as MeshInstance3D
	_assert(sleeve != null and sleeve.layers & powder.cull_mask != 0, "The powder must stick to her sleeve, not only to her hand")
	var at: Vector2 = _on_screen(powder.global_position)
	_assert(at.x > 0.35 and at.x < 0.55 and at.y > 0.6 and at.y < 0.9, "The glow should be on the sleeve that you see, it is at %s" % at)
	_bay.call("set_glass_state", &"COMPOSED", true)
	_assert(not powder.visible, "A new talk starts without the glow")
	_finished = true


func _check_the_keys_lie_on_a_dark_strip() -> void:
	await _talk(&"marsh")
	var hud: Control = _main.get("_hud") as Control
	var strip := hud.get("_bay_strip") as PanelContainer
	_assert(strip.visible, "The keys need their dark strip in the talk")
	var box := strip.get_theme_stylebox("panel") as StyleBoxFlat
	_assert(box.bg_color.a > 0.8 and box.bg_color.get_luminance() < 0.15, "The strip must be dark enough for white paper behind it")
	for label: Control in [hud.get("_hint_bar"), hud.get("_facts_row")]:
		_assert(strip.get_global_rect().grow(1.0).encloses(label.get_global_rect()), "%s stands beside the strip" % label.name)
	_finished = true


func _check_the_licences_are_written_down() -> void:
	var text: String = FileAccess.get_file_as_string("res://ASSETS_LICENSES.md")
	for file: String in ["marsh_office.py", "city_hall.py", "char_marsh_office.glb", "marsh_frame", "marsh_powder"]:
		_assert(text.contains(file), "ASSETS_LICENSES.md says nothing about %s" % file)
	_finished = true
