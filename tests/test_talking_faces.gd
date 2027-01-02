extends SceneTree
## Faces that change: every person who talks has the looks, the game switches them, eyes go before the mouth, blinks close the eyes, and a head without looks is no problem.
## godot --headless --path . --script res://tests/test_talking_faces.gd

const PEOPLE: Dictionary[String, String] = {"reyes": "res://assets/characters/char_reyes_1968_v2.glb", "sterling": "res://assets/characters/char_marsh_office.glb"}
const SHAPES: Array[StringName] = [&"blink", &"talk", &"evasive_eyes", &"evasive_mouth", &"lying_eyes", &"lying_mouth", &"caught_eyes", &"caught_mouth"]

var _errors: PackedStringArray = []
var _finished: bool = false


func _initialize() -> void:
	await process_frame
	_run()


func _check(is_right: bool, words: String) -> void:
	print("  [%s] %s" % ["ok" if is_right else "WRONG", words])
	if not is_right:
		_errors.append(words)


func _run() -> void:
	for who: String in PEOPLE:
		var rig := (load(PEOPLE[who]) as PackedScene).instantiate() as Node3D
		root.add_child(rig)
		_one_person(who, TalkingFace.for_person(rig))
		rig.queue_free()
	_check(TalkingFace.for_person(null) == null, "nobody there: no face, no error")
	var plain := Node3D.new()
	_check(TalkingFace.for_person(plain) == null, "a head without looks stays as it is")
	plain.free()
	_leah()
	await _in_the_game()
	_check(_finished, "every check was played to its end")
	print("test_talking_faces: %s" % ("ALL CHECKS PASSED" if _errors.is_empty() else "%d FAILURE(S)" % _errors.size()))
	quit(0 if _errors.is_empty() else 1)


func _one_person(who: String, face: TalkingFace) -> void:
	_check(face != null, "%s has a face that changes" % who)
	if face == null:
		return
	face.set_process(false)
	var head: MeshInstance3D = face._heads[0]
	for shape: StringName in SHAPES:
		_check(head.find_blend_shape_by_name(shape) >= 0, "%s: %s" % [who, shape])
	face.is_still = true
	for state: StringName in TalkingFace.LOOKS:
		face.go_to(state, true)
		for id: StringName in [&"evasive", &"lying", &"caught"]:
			var want: float = 1.0 if id == TalkingFace.LOOKS[state] else 0.0
			_check(is_equal_approx(face.shown(StringName(id + "_eyes")), want) and is_equal_approx(face.shown(StringName(id + "_mouth")), want), "%s, %s: %s is %d" % [who, state, id, want])
	# eyes first, then the mouth
	face.go_to(&"COMPOSED", true)
	face.go_to(&"DECEPTION", false)
	face._move(0.05, false)
	_check(face.shown(&"lying_eyes") > 0.2 and face.shown(&"lying_mouth") == 0.0, "%s: the eyes go first" % who)
	for i: int in 30:
		face._move(0.05, false)
	_check(face.shown(&"lying_mouth") > 0.95, "%s: then the mouth" % who)
	# the shock goes, but not all of it
	face.go_to(&"TRAP_SPRUNG", false)
	for i: int in 20:
		face._move(0.05, false)
	_check(face.shown(&"caught_eyes") > 0.95, "%s: caught" % who)
	for i: int in 120:
		face._move(0.05, false)
	_check(absf(face.shown(&"caught_eyes") - TalkingFace.PULLED_TOGETHER) < 0.05, "%s: the shock gets smaller and stays" % who)
	# the mouth talks and then it is shut
	face.go_to(&"COMPOSED", true)
	face.says(60)
	var most: float = 0.0
	for i: int in 60:
		face._move(0.05, false)
		most = maxf(most, face.shown(&"talk"))
	_check(most > 0.4, "%s: the mouth moves" % who)
	for i: int in 60:
		face._move(0.05, false)
	_check(face.shown(&"talk") == 0.0, "%s: the mouth is shut after the line" % who)
	# blinks: in 30 seconds some, but not too many, and the lid comes all the way down
	face.is_still = false
	var blinks: int = 0
	var was: float = 0.0
	most = 0.0
	for i: int in 1500:
		face._move(0.02, false)
		var now: float = face.shown(&"blink")
		blinks += 1 if now > 0.5 and was <= 0.5 else 0
		was = now
		most = maxf(most, now)
	_check(blinks >= 5 and blinks <= 14 and most > 0.98, "%s: %d blinks in 30 seconds, as real people do" % [who, blinks])


func _leah() -> void:
	var leah := (load("res://assets/characters/char_leah_1968.glb") as PackedScene).instantiate() as Node3D
	var head := leah.find_child("LeahFace", true, false) as MeshInstance3D
	for shape: StringName in [&"blink", &"talk", &"smile", &"worry"]:
		_check(head != null and head.find_blend_shape_by_name(shape) >= 0, "leah: %s" % shape)
	leah.free()


## The talk in the game: the state of the talk changes the face, and a new line moves the mouth.
func _in_the_game() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var bay: Node = main.get_node("World3D/InterrogationBay3D")
	for who: StringName in [&"sterling", &"reyes"]:
		root.get_node("CaseState").call("meet", who)
		main.call("_enter_interrogation", who)
		await process_frame
		var face := (bay.get("_active_rig") as Node).get_node_or_null("TalkingFace") as TalkingFace
		_check(face != null, "in the game: %s" % who)
		if face == null:
			continue
		bay.call("set_glass_state", &"EVASIVE", true)
		_check(face.look() == &"evasive", "in the game: %s looks away" % who)
		bay.call("set_glass_state", &"TRAP_SPRUNG", true)
		_check(face.look() == &"caught" and face.shown(&"caught_eyes") == 1.0, "in the game: %s is caught" % who)
		(main.get("_interrogation_hud") as Object).emit_signal("line_spoken", 40)
		_check(face._talks_for > 1.0, "in the game: a new line moves the mouth of %s" % who)
	main.queue_free()
	await process_frame
	_finished = true
