extends Node3D

## A test: one plain epee bout to 5 touches. It starts on its own and needs nothing from Case 1.
## In Godot: open scenes/fencing/fencing_test.tscn and press F6.
## The rules are in fencing_bout.gd, the two people in fencing_person.gd, and ALL NUMBERS in fencing_numbers.gd.

const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Person := preload("res://scenes/fencing/fencing_person.gd")
const Figure := preload("res://scenes/fencing/fencing_figure.gd")
const Room := preload("res://scenes/fencing/fencing_room.gd")
const Sounds := preload("res://scenes/fencing/fencing_sounds.gd")
const Board := preload("res://scenes/fencing/fencing_board.gd")

enum Page { START, BOUT, END }

var bout: Bout
var person: Person
var helper: RefCounted = null # only for tests and films: somebody who plays for you
var page: Page = Page.START
var side_view: bool = false
var last_random_seed: int = 0

var _you: Figure
var _other: Figure
var _camera: Camera3D
var _sounds: Sounds
var _board: Board
var _menu: PanelContainer
var _menu_box: VBoxContainer
var _big: Label
var _said: Label
var _rest: float = 0.0
var _read: int = 0
var _freeze: float = 0.0
var _big_left: float = 0.0
var _said_left: float = 0.0
var _lands: Array[Dictionary] = []
var _was_side: bool = false
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _style: StringName = &"A"
var _changed_numbers: int = 0
var _forward: bool = false
var _back: bool = false


func _ready() -> void:
	if not OS.has_feature("editor"):
		_changed_numbers = Num.read_file(OS.get_executable_path().get_base_dir().path_join("numbers.txt"))
	add_child(Room.new())
	_you = Figure.new()
	_you.is_you = true
	add_child(_you)
	_other = Figure.new()
	_other.rotation.y = PI
	add_child(_other)
	_camera = Camera3D.new()
	_camera.near = 0.03
	_camera.current = true
	add_child(_camera)
	_sounds = Sounds.new()
	add_child(_sounds)
	_build_screen()
	_new_bout(&"A", 0)
	_show_start()


# --- the bout -------------------------------------------------------------------------------------------------

func _new_bout(style: StringName, random_seed: int) -> void:
	_style = style
	last_random_seed = random_seed
	bout = Bout.new(random_seed)
	person = Person.new(bout, 1, style)
	helper = null
	_read = 0
	_rest = 0.0
	_lands.clear()
	_board.other_name = "Person " + String(style)
	_board.note = ""
	_eye = Vector3.ZERO


func start_bout(style: StringName, random_seed: int = 0) -> void:
	_new_bout(style, random_seed)
	page = Page.BOUT
	_menu.visible = false
	_board.visible = true
	_forward = false
	_back = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if page != Page.START:
		_run(delta)
	_draw_fencers(delta)
	_move_camera(delta)
	_draw_words(delta)


func _run(delta: float) -> void:
	if _freeze > 0.0:
		_freeze -= delta
		return
	_rest += delta
	while _rest >= Bout.TICK:
		_rest -= Bout.TICK
		if page != Page.BOUT:
			bout.phase_t += Bout.TICK
			continue
		bout.tick()
		if person != null:
			person.think()
		if helper != null:
			helper.think()
		_read_events()
	for i: int in range(_lands.size() - 1, -1, -1):
		if bout.now >= float(_lands[i].at):
			if bout.fencer(_lands[i].who).foot == Bout.Foot.LUNGE:
				_sounds.play(&"land", -5.0)
			_lands.remove_at(i)


func _read_events() -> void:
	while _read < bout.events.size():
		var e: Dictionary = bout.events[_read]
		_read += 1
		var loud: float = 0.0 if e.who == 0 else 1.0
		match e.what:
			&"step_forward", &"step_back":
				_sounds.play(&"step", -13.0 + loud, 1.0 if e.who == 0 else 0.88)
			&"arm_out":
				_sounds.play(&"arm", -14.0 + loud)
			&"foot_goes":
				_sounds.play(&"push", -5.0 + loud, 1.0 if e.who == 0 else 0.92)
				_lands.append({"at": bout.now + bout.fencer(e.who).lunge_time * 0.92, "who": e.who})
			&"blocked":
				_sounds.play(&"clash", -3.0)
				_freeze = 0.045
			&"hit":
				_sounds.play(&"touch", -8.0)
			&"halt":
				_freeze = 0.07
				_you.flinch = 1.0 if bout.last_hit[1] else 0.0
				_other.flinch = 1.0 if bout.last_hit[0] else 0.0
				_say_what_happened()
			&"time":
				_sounds.play(&"touch", -10.0, 0.7)
				_say_time()
			&"en_garde":
				_board.note = ""
				_say_big("En garde!", Num.EN_GARDE_EARLY + 0.1)
			&"ready":
				_say_big("Prêts?", Num.READY_TIME)
			&"fence":
				_say_big("Allez!", 0.6)
			&"touche":
				_said.text = "“Touché.”"
				_said_left = 1.3
			&"over":
				_show_end()


func _say_what_happened() -> void:
	var off: bool = bout.events.size() >= 2 and bout.events[-2].what == &"off_strip"
	if off:
		_say_big("Halte! Off the strip!", 1.4)
		_sounds.play(&"touch", -10.0, 0.7)
	elif not bout.last_counted:
		_say_big("Double touch! This one doesn't count.", 1.6)
	elif bout.last_hit[0] and bout.last_hit[1]:
		_say_big("Double touch!", 1.2)
	else:
		_say_big("Halte!", 0.8)


func _say_time() -> void:
	if bout.winner >= 0:
		_say_big("Time!", 1.5)
	else:
		_say_big("Time! One more minute.", 1.6)
		_board.note = "No touch: you win" if bout.favoured == 0 else "No touch: you lose"


# --- keys -----------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and page == Page.BOUT and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			bout.attack(0)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			bout.block(0)
		return
	var key := event as InputEventKey
	if key == null or key.echo:
		return
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	match code:
		KEY_W, KEY_UP:
			_forward = key.pressed
			_walk()
		KEY_S, KEY_DOWN:
			_back = key.pressed
			_walk()
	if not key.pressed:
		return
	match code:
		KEY_V:
			side_view = not side_view
			_eye = Vector3.ZERO
		KEY_J when page == Page.BOUT:
			bout.attack(0)
		KEY_K when page == Page.BOUT:
			bout.block(0)
		KEY_T when page == Page.BOUT:
			bout.say_touche()
		KEY_ESCAPE:
			if page == Page.START:
				get_tree().quit()
			else:
				_new_bout(_style, 0)
				_show_start()


func _walk() -> void:
	if page == Page.BOUT:
		bout.walk(0, -1 if _back else (1 if _forward else 0))


# --- pictures -------------------------------------------------------------------------------------------------

func _draw_fencers(delta: float) -> void:
	_you.position.x = bout.a.own if page != Page.START else -0.2 # on the first page both stand near, only to look at
	_other.position.x = -bout.b.own if page != Page.START else 2.2
	var fencing: bool = bout.phase == Bout.Phase.FENCE
	if _freeze > 0.0:
		delta = 0.0001
	_draw_one(0, _you, _other, delta, fencing)
	_draw_one(1, _other, _you, delta, fencing)


func _draw_one(who: int, me: Figure, foe: Figure, delta: float, fencing: bool) -> void:
	var f: Bout.Fencer = bout.fencer(who)
	var g: Bout.Fencer = bout.fencer(1 - who)
	var aim: Vector3 = foe.to_global(Vector3(0.20 + g.disp * 0.8, 1.16 - 0.2 * g.disp, 0.03))
	var touching: bool = f.hit_at > 0.0 and bout.phase == Bout.Phase.HALT and bout.phase_t < 0.56 or (f.hit_at > 0.0 and fencing)
	if f.ext > 0.3:
		var place: Vector3 = me.landing_place(foe, f.target, f, g.ext > 0.6) if touching else foe.target_place(f.target)
		if g.ext > 0.5 and g.arm != Bout.Arm.CAUGHT and not touching:
			place = foe.arm_place()
		aim = aim.lerp(place, smoothstep(0.3, 0.9, f.ext))
	me.salute = move_toward(me.salute, 1.0 if who == 1 and _said_left > 0.35 and bout.phase_t > 0.62 else 0.0, delta * 4.0)
	me.show_fencer(f, delta, fencing, aim, touching)


func _move_camera(delta: float) -> void:
	var eye: Vector3
	var look: Vector3
	if page == Page.START:
		eye = Vector3(-0.75, 1.35, 5.4)
		look = Vector3(-0.75, 1.05, 0.0)
		_camera.fov = 40.0
		_camera.cull_mask = 0xFFFFF
		_eye = eye
		_look = look
	elif side_view:
		var gap: float = _other.position.x - _you.position.x
		var middle: float = (_other.position.x + _you.position.x) * 0.5
		eye = Vector3(middle, 1.35, 4.2 + clampf(gap - 2.6, 0.0, 3.0) * 0.75)
		look = Vector3(middle, 1.02, 0.0)
		_camera.fov = 37.0
		_camera.cull_mask = 0xFFFFF
	else:
		eye = _you.eyes()
		look = Vector3(_other.position.x - bout.b.disp * 0.7, 0.86, 0.0)
		_camera.fov = 52.0
		_camera.cull_mask = 0xFFFFF & ~Figure.SELF_LAYER_BIT
	if _eye == Vector3.ZERO or side_view != _was_side: # a new view comes at once
		_was_side = side_view
		_eye = eye
		_look = look
	_eye = _eye.lerp(eye, 1.0 - exp(-delta * (7.0 if side_view else 26.0)))
	_look = _look.lerp(look, 1.0 - exp(-delta * (7.0 if side_view else 14.0)))
	_camera.position = _eye
	_camera.look_at(_look)


func _draw_words(delta: float) -> void:
	_big_left -= delta
	_said_left -= delta
	_big.visible = _big_left > 0.0 and page == Page.BOUT
	_said.visible = _said_left > 0.0
	_board.left = bout.score[0]
	_board.right = bout.score[1]
	_board.seconds = bout.clock
	var lit: bool = bout.phase == Bout.Phase.HALT or bout.phase == Bout.Phase.OVER
	_board.left_lamp = move_toward(_board.left_lamp, 1.0 if lit and bout.last_hit[0] else 0.0, delta * (30.0 if lit else 3.0))
	_board.right_lamp = move_toward(_board.right_lamp, 1.0 if lit and bout.last_hit[1] else 0.0, delta * (30.0 if lit else 3.0))
	_board.queue_redraw()


# --- pages ----------------------------------------------------------------------------------------------------

func _build_screen() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_board = Board.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_board)
	_big = _label("", 54)
	_big.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_big.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_big.offset_top = 215.0
	_outline(_big)
	layer.add_child(_big)
	_said = _label("", 44)
	_said.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_said.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_said.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_said.offset_bottom = -130.0
	var dark := StyleBoxFlat.new()
	dark.bg_color = Color(0.055, 0.065, 0.08, 0.88)
	dark.content_margin_left = 26.0
	dark.content_margin_right = 26.0
	dark.content_margin_top = 6.0
	dark.content_margin_bottom = 8.0
	_said.add_theme_stylebox_override("normal", dark)
	layer.add_child(_said)
	_menu = PanelContainer.new()
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.055, 0.065, 0.08, 0.93)
	back.content_margin_left = 56.0
	back.content_margin_right = 56.0
	back.content_margin_top = 40.0
	back.content_margin_bottom = 44.0
	_menu.add_theme_stylebox_override("panel", back)
	layer.add_child(_menu)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 14)
	_menu.add_child(_menu_box)


func _show_start() -> void:
	page = Page.START
	_clear_menu()
	_board.visible = false
	_menu_box.add_child(_label("Fencing test", 46))
	_menu_box.add_child(_label("Épée. First to 5 touches. The whole body counts.", 24, 0.8))
	_menu_box.add_child(_space(10))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 10)
	for row: Array in [["W", "Step forward"], ["S", "Step back"], ["Left mouse", "Attack"], ["Right mouse", "Block"], ["T", "Say “Touché” when you are hit, or say nothing"], ["V", "Your eyes / from the side"], ["Esc", "Stop"]]:
		grid.add_child(_key(row[0]))
		grid.add_child(_label(row[1], 24))
	_menu_box.add_child(grid)
	_menu_box.add_child(_space(6))
	_menu_box.add_child(_label("After a block you are very fast: hit back.", 24))
	_menu_box.add_child(_label("Your fake: attack, then S at once. Only your arm goes.", 24))
	if _changed_numbers > 0:
		_menu_box.add_child(_label("numbers.txt: %d changed" % _changed_numbers, 20, 0.7))
	_menu_box.add_child(_space(14))
	_buttons([["Fence person A", start_bout.bind(&"A")], ["Fence person B", start_bout.bind(&"B")], ["Quit", get_tree().quit]])


func _show_end() -> void:
	page = Page.END
	_clear_menu()
	_menu_box.add_child(_label("You won" if bout.winner == 0 else "You lost", 46))
	_menu_box.add_child(_label("%d : %d against person %s" % [bout.score[0], bout.score[1], _style], 30))
	_menu_box.add_child(_space(6))
	if bout.hits_taken == 0:
		_menu_box.add_child(_label("Nobody hit you.", 24))
	else:
		_menu_box.add_child(_label("You were hit: %d" % bout.hits_taken, 24))
		_menu_box.add_child(_label("You said “Touché”: %d" % bout.touches_said, 24))
		_menu_box.add_child(_label("You said nothing: %d" % (bout.hits_taken - bout.touches_said), 24))
	_menu_box.add_child(_space(14))
	var next: StringName = &"B" if _style == &"A" else &"A"
	_buttons([["Again", start_bout.bind(_style)], ["Fence person " + String(next), start_bout.bind(next)], ["Keys", _show_start]])


func _clear_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for c: Node in _menu_box.get_children():
		_menu_box.remove_child(c)
		c.queue_free()
	_menu.visible = true
	_menu.size = Vector2.ZERO
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if page == Page.START else Control.PRESET_CENTER)
	_menu.offset_left = 110.0 if page == Page.START else 0.0
	_menu.grow_horizontal = Control.GROW_DIRECTION_END if page == Page.START else Control.GROW_DIRECTION_BOTH


func _buttons(rows: Array) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	_menu_box.add_child(line)
	for i: int in range(rows.size()):
		var b := Button.new()
		b.text = rows[i][0]
		b.custom_minimum_size = Vector2(180, 60)
		b.add_theme_font_size_override("font_size", 24)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var s := StyleBoxFlat.new()
			s.bg_color = {"normal": Color(0.22, 0.25, 0.30), "hover": Color(0.32, 0.36, 0.43), "pressed": Color(0.15, 0.17, 0.20), "focus": Color(0, 0, 0, 0)}[state]
			s.content_margin_left = 24.0
			s.content_margin_right = 24.0
			if state == "focus":
				s.set_border_width_all(2)
				s.border_color = Color(0.93, 0.94, 0.95, 0.8)
			b.add_theme_stylebox_override(state, s)
		b.add_theme_color_override("font_color", Color(0.93, 0.94, 0.95))
		b.pressed.connect(func() -> void: _sounds.play(&"click", -8.0))
		b.pressed.connect(rows[i][1])
		line.add_child(b)
		if i == 0:
			b.grab_focus.call_deferred()


func _key(text: String) -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.86, 0.87, 0.89)
	s.set_corner_radius_all(5)
	s.content_margin_left = 14.0
	s.content_margin_right = 14.0
	s.content_margin_top = 3.0
	s.content_margin_bottom = 3.0
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var l := _label(text, 22)
	l.add_theme_color_override("font_color", Color(0.08, 0.09, 0.11))
	p.add_child(l)
	return p


func _label(text: String, points: int, strength: float = 1.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", Color(0.93, 0.94, 0.95, strength))
	return l


func _outline(l: Label) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))


func _space(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	return c


func _say_big(text: String, time: float) -> void:
	_big.text = text
	_big_left = time
