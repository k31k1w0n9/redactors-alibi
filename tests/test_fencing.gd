extends SceneTree

## Checks the fencing test (scenes/fencing). Run one check alone with its name after "--".
## godot --headless --path . --script res://tests/test_fencing.gd

const CHECKS: Array[StringName] = [&"_check_double_hits", &"_check_the_last_line", &"_check_fake_and_real_attack", &"_check_block_and_hit_back", &"_check_touche", &"_check_numbers_file", &"_check_good_and_bad_players", &"_check_no_trick_beats_both", "_check_pressing_without_looking", &"_check_keys_and_pages"]

var _bad: int = 0
var _num: GDScript
var _bout_script: GDScript
var _person_script: GDScript
var _players: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_num = load("res://scenes/fencing/fencing_numbers.gd")
	_bout_script = load("res://scenes/fencing/fencing_bout.gd")
	_person_script = load("res://scenes/fencing/fencing_person.gd")
	_players = load("res://tests/fencing_players.gd")
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for c: StringName in CHECKS:
		if only.is_empty() or String(c) in only:
			var before: int = _bad
			await call(c)
			print("%s %s" % ["ok  " if _bad == before else "BAD ", c])
	print("test_fencing: ALL CHECKS PASSED" if _bad == 0 else "test_fencing: %d FAILED" % _bad)
	quit(0 if _bad == 0 else 1)


func _want(ok: bool, text: String) -> void:
	if not ok:
		_bad += 1
		print("FAIL: ", text)


## A bout that is already fencing, with both people at this distance.
func _fencing(gap: float) -> RefCounted:
	var b: RefCounted = _bout_script.new(5)
	while b.phase != _bout_script.Phase.FENCE:
		b.tick()
	b.a.own = -gap * 0.5
	b.b.own = -gap * 0.5
	return b


func _go(b: RefCounted, seconds: float) -> void:
	for i: int in range(roundi(seconds / _bout_script.TICK)):
		b.tick()


func _happened(b: RefCounted, what: StringName, who: int) -> bool:
	return b.events.any(func(e: Dictionary) -> bool: return e.what == what and e.who == who)


# --- rules ----------------------------------------------------------------------------------------------------

func _check_double_hits() -> void:
	var b: RefCounted = _fencing(2.5)
	b.attack(0)
	b.attack(1)
	_go(b, 0.7)
	_want(b.score == [1, 1], "two attacks at the same moment must give both a point, but it is %s" % str(b.score))
	b = _fencing(2.4)
	b.attack(0)
	_go(b, 0.25)
	b.attack(1)
	_go(b, 0.7)
	_want(b.score == [1, 0], "the one who attacks 0.25 s earlier must hit alone, but it is %s" % str(b.score))
	b = _fencing(2.5)
	b.score = [4, 4] as Array[int]
	b.a.own -= 1.0
	b.b.own += 1.0 # both stand one metre away from the middle
	b.attack(0)
	b.attack(1)
	_go(b, 0.7)
	_want(b.score == [4, 4] and b.winner < 0 and not b.last_counted, "a double hit at 4:4 must not count")
	_go(b, 3.2)
	_want(absf(b.a.own - b.b.own + 2.0) < 0.05, "after a double hit at 4:4 both must stay where they are")
	b = _fencing(2.5)
	b.score = [4, 3] as Array[int]
	b.attack(0)
	b.attack(1)
	_go(b, 0.7)
	_want(b.score == [5, 4] and b.winner == 0, "a double hit at 4:3 must end the bout 5:4")


func _check_the_last_line() -> void:
	var b: RefCounted = _fencing(4.6)
	b.walk(0, -1)
	_go(b, 6.0)
	_want(b.score == [0, 1] and _happened(b, &"off_strip", 0), "behind the last line with both feet is a touch for the other one")
	_want(b.hits_taken == 0, "stepping off the strip is not a hit")


# --- moves ----------------------------------------------------------------------------------------------------

func _check_fake_and_real_attack() -> void:
	var b: RefCounted = _fencing(3.4)
	b.attack(0)
	_go(b, 0.9)
	_want(_happened(b, &"foot_goes", 0), "in a real attack the front foot must go")
	b = _fencing(3.4)
	b.attack(0)
	_go(b, 0.08)
	b.walk(0, -1)
	b.walk(0, 0)
	_go(b, 0.9)
	_want(_happened(b, &"arm_out", 0) and not _happened(b, &"foot_goes", 0), "attack and then back at once must move only the arm")
	_want(b.a.disp == 0.0, "in a fake the body must stay")
	b = _fencing(2.5)
	b.fake(1, 0.3)
	_go(b, 0.05)
	b.block(0)
	_go(b, 0.35)
	_want(_happened(b, &"block_air", 0) and not _happened(b, &"blocked", 0), "a block must not catch a fake")


func _check_block_and_hit_back() -> void:
	var b: RefCounted = _fencing(2.5)
	b.attack(1)
	_go(b, 0.32)
	b.block(0)
	_go(b, 0.05)
	b.attack(0) # pressed before the swords meet
	_go(b, 0.8)
	_want(_happened(b, &"blocked", 0), "a block in time must stop the attack")
	_want(b.score == [1, 0], "block, then attack must hit, but it is %s" % str(b.score))


func _check_touche() -> void:
	var b: RefCounted = _fencing(2.5)
	_want(not b.say_touche(), "nobody was hit, so there is nothing to say")
	b.attack(1)
	_go(b, 1.0)
	_want(b.hits_taken == 1 and b.say_touche() and not b.say_touche(), "one hit = one touché")
	_want(b.touches_said == 1, "the touché must be counted")
	_go(b, 4.0)
	b.a.own = -1.25
	b.b.own = -1.25
	b.attack(1)
	_go(b, 1.0)
	_go(b, 3.0)
	_want(b.hits_taken == 2 and not b.say_touche() and b.touches_said == 1, "after the walk back it is too late")


func _check_numbers_file() -> void:
	var before: float = _num.ARM_TIME
	var file := FileAccess.open("user://test_numbers.txt", FileAccess.WRITE)
	file.store_string("# words\nARM_TIME = 0.5 # slower\nNOT_A_NUMBER = 3\nLUNGE_HOLD = many\n")
	file.close()
	_want(_num.read_file("user://test_numbers.txt") == 1 and is_equal_approx(_num.ARM_TIME, 0.5), "one number must come from the text file")
	_num.ARM_TIME = before
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_numbers.txt"))


# --- many bouts -----------------------------------------------------------------------------------------------

func _wins(kind: StringName, style: StringName, bouts: int, sees: float = 0.0) -> float:
	var won: int = 0
	for i: int in range(bouts):
		var b: RefCounted = _bout_script.new(100 + i * 13)
		var p: RefCounted = _person_script.new(b, 1, style)
		var me: RefCounted = _players.new(b, kind)
		if sees > 0.0:
			me.sees = sees
		var steps: int = 0
		while b.phase != _bout_script.Phase.OVER and steps < 160000:
			b.tick()
			p.think()
			me.think()
			steps += 1
		_want(b.phase == _bout_script.Phase.OVER, "a bout of %s against %s never ended" % [kind, style])
		won += int(b.winner == 0)
	return float(won) / float(bouts)


func _check_good_and_bad_players() -> void:
	for style: StringName in [&"A", &"B"]:
		var good: float = _wins(&"good", style, 16)
		var bad: float = _wins(&"random", style, 16)
		print("     person %s: good wins %d %%, random wins %d %%" % [style, roundi(good * 100.0), roundi(bad * 100.0)])
		_want(good >= 0.65, "a good player must win most bouts against " + style)
		_want(bad <= 0.35, "a random player must lose most bouts against " + style)


func _check_no_trick_beats_both() -> void:
	for kind: StringName in [&"only_attack", &"walk_and_attack", &"wait_and_attack", &"attack_the_arm", &"fake_and_attack", &"block_the_arm"]:
		var a: float = _wins(kind, &"A", 10)
		var b: float = _wins(kind, &"B", 5)
		print("     %s: %d %% against A, %d %% against B" % [kind, roundi(a * 100.0), roundi(b * 100.0)])
		_want(a <= 0.6 or b <= 0.6, "%s beats both people" % kind)


## Block, attack, block, attack, in every rhythm a hand can have, and never a look at the other person.
func _check_pressing_without_looking() -> void:
	for every: float in [0.10, 0.17, 0.25, 0.35]:
		var won: float = _wins(&"mash", &"A", 12, every)
		print("     block and attack every %.2f s: %d %% against A" % [every, roundi(won * 100.0)])
		_want(won <= 0.6, "pressing block and attack every %.2f s beats A" % every)


# --- the scene, with real keys --------------------------------------------------------------------------------

func _press(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	root.push_input(e)


func _click(button: MouseButton) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = Vector2(960, 540)
	root.push_input(e)


func _frames(scene: Node, seconds: float) -> void:
	for i: int in range(roundi(seconds * 60.0)):
		scene._process(1.0 / 60.0)


func _all(node: Node, out: Array[Node]) -> Array[Node]:
	out.append(node)
	for c: Node in node.get_children():
		_all(c, out)
	return out


func _button(scene: Node, text: String) -> Button:
	for n: Node in _all(scene, []):
		if n is Button and n.text == text:
			return n
	return null


func _check_words(scene: Node, where: String) -> void:
	for n: Node in _all(scene, []):
		if (n is Label or n is Button) and n.is_visible_in_tree() and n.text != "":
			_want(n.get_theme_font_size("font_size") >= 18, "%s: text smaller than 18: %s" % [where, n.text])
			var low: String = String(n.text).to_lower()
			_want(not ("person" in low and ("waits" in low or "first" in low)), "%s: the screen tells which person is which: %s" % [where, n.text])


func _check_keys_and_pages() -> void:
	var scene: Node = load("res://scenes/fencing/fencing_test.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	await process_frame
	await process_frame
	_frames(scene, 0.1)
	_check_words(scene, "first page")
	_button(scene, "Fence person A").pressed.emit()
	_want(scene.page == scene.Page.BOUT, "the button must start a bout")
	_frames(scene, 1.0)
	var was: float = scene.bout.a.own
	_press(KEY_S, true)
	_frames(scene, 0.3)
	_press(KEY_S, false)
	_want(is_equal_approx(scene.bout.a.own, was), "nobody may move before Allez")
	var wait: int = 0
	while not _happened(scene.bout, &"fence", -1) and wait < 60:
		_frames(scene, 0.1)
		wait += 1
	was = scene.bout.a.own
	_press(KEY_S, true)
	_frames(scene, 0.4)
	_press(KEY_S, false)
	_want(scene.bout.a.own < was - 0.2, "S must step back")
	was = scene.bout.a.own
	_frames(scene, 0.4)
	_press(KEY_W, true)
	_frames(scene, 0.3)
	_press(KEY_W, false)
	_want(_happened(scene.bout, &"step_forward", 0), "W must step forward")
	_frames(scene, 0.4)
	for i: int in range(40): # until the bout lets us
		_click(MOUSE_BUTTON_LEFT)
		_frames(scene, 0.1)
	_want(_happened(scene.bout, &"arm_out", 0), "the left mouse button must attack")
	for i: int in range(60):
		_click(MOUSE_BUTTON_RIGHT)
		_frames(scene, 0.1)
	_want(_happened(scene.bout, &"block", 0), "the right mouse button must block")
	_press(KEY_V, true)
	_press(KEY_V, false)
	_want(scene.side_view, "V must change the view")
	var guard: int = 0
	while scene.page == scene.Page.BOUT and guard < 4000: # stand still and say touché every second time
		_frames(scene, 0.1)
		if scene.bout.can_say and scene.bout.hits_taken % 2 == 1:
			_press(KEY_T, true)
			_press(KEY_T, false)
		guard += 1
	_want(scene.page == scene.Page.END, "the bout must end with the last page")
	_want(scene.bout.touches_said >= 1 and scene.bout.touches_said < scene.bout.hits_taken, "T must count, and saying nothing too")
	await process_frame
	_check_words(scene, "last page")
	_want(_button(scene, "Again") != null, "the last page needs a button to fence again")
	_press(KEY_ESCAPE, true)
	_press(KEY_ESCAPE, false)
	_want(scene.page == scene.Page.START, "Esc must go back to the first page")
	scene.queue_free()
	await process_frame
