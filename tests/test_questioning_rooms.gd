extends SceneTree

## The two rooms of the questioning, after Keiki's pictures of 26 December 2026: Marsh sits in her own rich office, Reyes in the plain grey room.
## In her room there is no pane of ribbed glass, so the glass of her framed honour breaks instead. It has to be seen beside the text box.

const PIECES: Array[String] = ["boss_desk", "boss_desk_set", "boss_chair", "tall_bookcase", "tall_bookcase_b", "table_lamp_off", "club_sofa_red", "tea_table", "framed_honour", "woven_rug"]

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
		"_check_marsh_has_her_own_office", "_check_everything_from_the_picture_is_there", "_check_you_see_her_and_the_frame_beside_the_text", "_check_a_mistake_breaks_the_frame",
		"_check_the_trap_breaks_it_all_the_way", "_check_the_light_leaves_her_face_when_she_lies", "_check_her_sleeve_glows_when_she_says_so", "_check_the_keys_lie_on_a_dark_strip", "_check_the_licences_are_written_down",
	]:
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
		_assert(_office().visible != plain, "%s: the rich office is for Marsh only" % encounter)
		_assert((_bay.get_node("MarshRig") as Node3D).visible != plain, "%s: the wrong person sits there" % encounter)
	_finished = true


func _check_everything_from_the_picture_is_there() -> void:
	await _talk(&"marsh")
	for piece: String in PIECES:
		_assert(_piece(piece) != null, "Marsh's office has no %s" % piece)
	_assert(_office().find_children("WindowOutside*", "MeshInstance3D", true, false).size() == 3, "Three windows with blinds should be there")
	_assert(_office().find_child("BayPendant", true, false) == null, "The working lamp belongs to the plain room")
	_finished = true


func _check_you_see_her_and_the_frame_beside_the_text() -> void:
	await _talk(&"marsh")
	var skeleton := (_bay.get_node("MarshRig") as Node3D).find_child("Skeleton3D", true, false) as Skeleton3D
	var head: Vector2 = _on_screen(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin)
	_assert(head.x > 0.25 and head.x < 0.42 and head.y > 0.25 and head.y < 0.60, "Marsh should sit left of the text, her head is at %s" % head)
	var glass := _office().find_child("HonourGlass", true, false) as MeshInstance3D
	var half: Vector2 = (glass.mesh as QuadMesh).size * 0.5
	for corner: Vector3 in [Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0)] as Array[Vector3]:
		var at: Vector2 = _on_screen(glass.global_transform * corner)
		_assert(at.x > head.x + 0.02 and at.x < 0.56 and at.y > 0.07 and at.y < 0.56, "The frame that breaks must be seen between Marsh and the text, a corner is at %s" % at)
	var sofa: Vector2 = _on_screen(_piece("club_sofa_red").global_position + Vector3(0, 0.45, 0))
	_assert(sofa.x > 0.5 and sofa.x < 0.95 and sofa.y < 0.80, "The red sofa should be in the picture, it is at %s" % sofa)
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
	for file: String in ["marsh_office.py", "char_marsh_office.glb", "marsh_frame", "marsh_parquet", "marsh_powder"]:
		_assert(text.contains(file), "ASSETS_LICENSES.md says nothing about %s" % file)
	_finished = true
