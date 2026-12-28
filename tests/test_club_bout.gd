extends SceneTree

## Checks the bout in the club (scenes/club): the real calls in the right order, the referee's arms, the lamps of the hit machine, the sizes of the hall, and the keys.
## godot --headless --path . --script res://tests/test_club_bout.gd

const CHECKS: Array[StringName] = [&"_check_words", &"_check_sizes", &"_check_calls", &"_check_lamps", &"_check_the_light", &"_check_bout_and_keys"]
const WORDS: String = "res://data/locale/club_en.en.translation"

var _bad: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for c: StringName in CHECKS:
		if only.is_empty() or String(c) in only:
			var before: int = _bad
			await call(c)
			print("%s %s" % ["ok  " if _bad == before else "BAD ", c])
	print("test_club_bout: ALL CHECKS PASSED" if _bad == 0 else "test_club_bout: %d FAILED" % _bad)
	quit(0 if _bad == 0 else 1)


func _want(ok: bool, text: String) -> void:
	if not ok:
		_bad += 1
		print("FAIL: ", text)


## The French calls must be written right, and every letter must be in the game's own letters.
func _check_words() -> void:
	var words := load(WORDS) as Translation
	_want(words != null, "club_en.csv must be imported")
	if words == null:
		return
	var right: Dictionary = {"CLUB_EN_GARDE": "En garde!", "CLUB_PRETS": "Prêts?", "CLUB_ALLEZ": "Allez!", "CLUB_HALTE": "Halte!", "CLUB_TOUCHE": "Touché"}
	var font: Font = ThemeDB.fallback_font
	for key: String in right:
		_want(String(words.get_message(key)) == right[key], "%s must be %s, but it is %s" % [key, right[key], words.get_message(key)])
	var file := FileAccess.open("res://data/locale/club_en.csv", FileAccess.READ)
	file.get_csv_line()
	var seen: int = 0
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 2:
			continue
		seen += 1
		_want(String(words.get_message(row[0])) == row[1].c_unescape(), "%s is not the newest text, import it again" % row[0])
		for letter: String in row[1].c_unescape():
			_want(letter == "\n" or font.has_char(letter.unicode_at(0)), "the letter %s of %s is missing in the font" % [letter, row[0]])
	_want(seen >= 15, "club_en.csv must have all words, but only %d were read" % seen)


## The hall must have the sizes of the plan, and the referee must stand far enough from the strip.
func _check_sizes() -> void:
	_want(is_equal_approx(ClubHall.HALF_LONG * 2.0, 17.4) and is_equal_approx(ClubHall.BENCH_WALL - ClubHall.WINDOW_WALL, 5.8), "the hall must be 17.4 x 5.8 m")
	var free: float = ClubHall.REFEREE_PLACE.z - 0.25 - ClubHall.STRIP_WIDE * 0.5
	_want(free >= 1.25, "the referee's feet must be 1.25 m or more from the strip, but it is %.2f" % free)
	_want(ClubHall.TABLE.position.y - ClubHall.STRIP_WIDE * 0.5 >= 1.25, "the table must be 1.25 m or more from the strip")


func _scene() -> Node:
	var scene: Node = load("res://scenes/club/club_test.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	scene.bout.set_process(false)
	await process_frame
	await process_frame
	return scene


func _frames(scene: Node, seconds: float) -> void:
	for i: int in range(roundi(seconds * 60.0)):
		scene.bout._process(1.0 / 60.0)
		if scene.bout.referee != null:
			scene.bout.referee._process(1.0 / 60.0)


func _press(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	root.push_input(e)


## En garde, Prêts, Allez, Halte, one arm up. In this order, before and after every hit.
func _check_calls() -> void:
	var scene: Node = await _scene()
	scene.start_bout(&"A", 7)
	var calls: Array[StringName] = []
	var signs: Dictionary = {}
	var read: int = 0
	var guard: int = 0
	while scene.page == scene.Page.BOUT and guard < 60 * 400:
		_frames(scene, 1.0 / 60.0)
		while read < scene.bout.bout.events.size():
			var e: Dictionary = scene.bout.bout.events[read]
			read += 1
			if e.what in [&"en_garde", &"ready", &"fence", &"halt", &"award", &"time"]:
				calls.append(e.what)
				signs[e.what] = scene.bout.referee.get_sign()
		guard += 1
	_want(scene.page == scene.Page.END, "the bout must end")
	var order: Array[StringName] = [&"en_garde", &"ready", &"fence", &"halt", &"award"]
	for i: int in range(calls.size()):
		var want: StringName = order[i % order.size()]
		_want(calls[i] == want or (want == &"halt" and calls[i] == &"time"), "call %d must be %s, but it is %s" % [i, want, calls[i]])
	_want(calls.size() >= 25, "5 touches need at least 25 calls, but there were %d" % calls.size())
	_want(signs.get(&"en_garde") == &"en_garde" and signs.get(&"ready") == &"prets" and signs.get(&"fence") == &"allez" and signs.get(&"halt") == &"halte", "the arms must show every call: %s" % str(signs))
	scene.queue_free()
	await process_frame


## The colour of who hit goes on at the moment of the hit, and stays on until the next "En garde!". White is for foil only: always dark.
func _check_lamps() -> void:
	var scene: Node = await _scene()
	var box: ClubBox = scene.bout.machine
	_want(box != null, "the bout must know the hit machine")
	_want((scene.bout.get("_sounds").get("_sounds") as Dictionary).has(&"touch"), "the box must have a sound")
	for practice: bool in [false, true]:
		if practice:
			scene.bout.start_practice(scene.walker, 5)
		else:
			scene.start_bout(&"A", 7)
		var on: Array[bool] = [false, false]
		var known: bool = false # before the first "En garde!" the last hit of an older bout may still be on
		var read: int = 0
		var hits: int = 0
		var guard: int = 0
		while hits < 4 and guard < 60 * 400:
			_frames(scene, 1.0 / 60.0)
			guard += 1
			while read < scene.bout.get("_read"):
				var e: Dictionary = scene.bout.bout.events[read]
				read += 1
				if e.what == &"en_garde":
					on = [false, false]
					known = true
				elif e.what == &"hit":
					on[e.who] = true
					hits += 1
			if known:
				_want(box.is_lit(0) == on[0] and box.is_lit(1) == on[1], "practice %s, %.2f s: the lamps are %s %s, but they must be %s" % [practice, scene.bout.bout.now, box.is_lit(0), box.is_lit(1), on])
			_want(_white_is_dark(box), "a white lamp is on")
		_want(hits >= 4, "practice %s: only %d hits were seen" % [practice, hits])
	# both hit in the same moment: both lamps
	scene.start_bout(&"A", 3)
	scene.bout.person = null
	while scene.bout.bout.phase != scene.bout.Bout.Phase.FENCE:
		_frames(scene, 1.0 / 60.0)
	scene.bout.bout.a.own = -1.3
	scene.bout.bout.b.own = -1.3
	scene.bout.bout.attack(0)
	scene.bout.bout.attack(1)
	_frames(scene, 1.0)
	_want(scene.bout.bout.last_hit == [true, true] and box.is_lit(0) and box.is_lit(1), "a double hit must turn on both lamps")
	scene.bout.stand_still()
	_frames(scene, 1.0)
	_want(box.is_lit(0) and box.is_lit(1), "the lamps must stay on after the bout, until somebody puts them out")
	scene.start_bout(&"A", 3)
	_frames(scene, 2.0)
	_want(not box.is_lit(0) and not box.is_lit(1), "at \"En garde!\" the lamps must go out")
	scene.queue_free()
	await process_frame


## One moon for everything: the hall and the shaders must have the same numbers, and the long shadows must follow the feet.
func _check_the_light() -> void:
	var code: String = FileAccess.get_file_as_string("res://scenes/club/club_patch.gdshaderinc")
	if not code.is_empty(): # the packed game has no text of it
		var way: Vector3 = ClubHall.WAY
		_want(code.contains("WAY = vec2(%.1f, %.2f)" % [way.x, way.y]), "the way of the light must be the same in club_hall.gd and club_patch.gdshaderinc")
		var back: Vector3 = -way.normalized()
		_want(code.contains("TO_MOON = vec3(%.5f, %.5f, %.5f)" % [back.x, back.y, back.z]), "TO_MOON must be the way back")
		_want(code.contains("WINDOW_WALL = %.2f;" % ClubHall.WINDOW_WALL), "the window wall must stand in the same place for the light")
	var high: float = rad_to_deg(asin(-ClubHall.WAY.normalized().y))
	_want(high > 25.0 and high < 35.0, "the moon stood about 29 degrees high that evening, here it is %.0f" % high)
	var scene: Node = await _scene()
	await _frames(scene, 0.3)
	var shade: ClubShade = null
	for n: Node in root.find_children("Shade", "ClubShade", true, false):
		shade = n
	_want(shade != null and shade.floors.size() == 2, "the floor and the strip must know the people")
	if shade != null:
		for m: ShaderMaterial in shade.floors:
			var balls: PackedVector4Array = m.get_shader_parameter("person")
			var ends: PackedVector4Array = m.get_shader_parameter("piece_b")
			_want(balls.size() == ClubShade.MOST and ends.size() == ClubShade.MOST * ClubShade.PIECES, "four people, %d pieces each" % ClubShade.PIECES)
			_want(balls[0].w > 0.6 and balls[0].w < 1.6, "the first person must be here, the ball is %.2f m" % balls[0].w)
			_want(ends[13].y > -0.04 and ends[13].y < 0.25, "the shadow must start at the foot, it is %.2f m high" % ends[13].y)
	scene.queue_free()
	await process_frame


func _white_is_dark(box: ClubBox) -> bool:
	for i: int in [0, 3]:
		var m := (box.find_child("Lamp%d" % i, true, false) as MeshInstance3D).material_override as ShaderMaterial
		var lit: Variant = m.get_shader_parameter("lit")
		if lit != null and float(lit) > 0.0:
			return false
	return true


func _check_bout_and_keys() -> void:
	var scene: Node = await _scene()
	scene.start_bout(&"A", 11)
	_frames(scene, 0.6)
	_press(KEY_W, true)
	_frames(scene, 0.4)
	_want(is_equal_approx(scene.bout.bout.a.own, -scene.Num.START_GAP * 0.5), "nobody may move before Allez")
	_press(KEY_W, false)
	_frames(scene, 1.4)
	_press(KEY_3, true)
	_frames(scene, 0.4)
	_press(KEY_3, false)
	_want(scene.bout.bout.a.own < -scene.Num.START_GAP * 0.5 - 0.1, "3 must step back")
	var guard: int = 0
	while scene.page == scene.Page.BOUT and guard < 6000:
		_press([KEY_1, KEY_2][guard % 2], true)
		_press([KEY_1, KEY_2][guard % 2], false)
		_frames(scene, 0.1)
		if scene.bout.bout.can_say and scene.bout.bout.hits_taken % 2 == 1:
			_press(KEY_4, true)
			_press(KEY_4, false)
		guard += 1
	var r: Dictionary = scene.bout.result()
	_want(scene.page == scene.Page.END, "the bout must end with the last page")
	_want(r.touches_said >= 1 or r.hits_taken == 0, "4 must say Touché")
	_want(r.other_attacks >= 1, "Sterling always attacks, so her attacks must be counted")
	var seen: Dictionary = {}
	for e: Dictionary in scene.bout.bout.events:
		seen[e.what] = true
	_want(seen.has(&"arm_out") and seen.has(&"block"), "1 must attack and 2 must block")
	scene.queue_free()
	await process_frame
