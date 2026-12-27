extends Node3D

## A TEST of the club, step 1: the plain hall with real sizes. You walk around, go to the strip and fence with the real calls.
## Nothing in the game opens it. In Godot: open scenes/club/club_test.tscn and press F6.

const Num := preload("res://scenes/fencing/fencing_numbers.gd")
const WORDS: String = "res://data/locale/club_en.en.translation"
const WALK_SPEED: float = 3.2
const EYES: float = 1.58
const TURN: float = 0.0024

enum Page { START, WALK, BOUT, END }

var page: Page = Page.START
var bout: ClubBout
var walker: CharacterBody3D
var lockers: ClubLockers

var _camera: Camera3D
var _pitch: float = -0.06
var _menu: PanelContainer
var _box: VBoxContainer
var _hint: Label
var _style: StringName = &"A"
var _changed: int = 0


func _ready() -> void:
	if not OS.has_feature("editor"):
		_changed = Num.read_file(OS.get_executable_path().get_base_dir().path_join("numbers.txt"))
	var words := load(WORDS) as Translation
	if words != null:
		TranslationServer.add_translation(words)
	TranslationServer.set_locale("en")
	var hall := ClubHall.new()
	add_child(hall)
	lockers = ClubLockers.new()
	add_child(lockers)
	var referee := ClubReferee.new()
	referee.position = ClubHall.REFEREE_PLACE
	referee.rotation.y = deg_to_rad(28.0) # a little turned to you
	add_child(referee)
	bout = ClubBout.new()
	bout.referee = referee
	bout.machine = hall.machine
	add_child(bout)
	bout.finished.connect(_on_finished)
	_build_walker()
	_build_screen()
	_show_start()


func _build_walker() -> void:
	walker = CharacterBody3D.new()
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.65
	col.shape = cap
	col.position.y = 0.85
	walker.add_child(col)
	walker.position = ClubLockers.COME_IN
	walker.rotation.y = deg_to_rad(112.0) # you just came in by the back door
	add_child(walker)
	_camera = Camera3D.new()
	_camera.position.y = EYES
	_camera.fov = 60.0
	_camera.near = 0.05
	_camera.rotation.x = _pitch
	walker.add_child(_camera)


func can_fence() -> bool:
	return page == Page.WALK and absf(walker.position.x) < 6.0 and walker.position.z < 1.55


func start_bout(style: StringName, random_seed: int = 0) -> void:
	_style = style
	page = Page.BOUT
	_menu.visible = false
	_hint.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	bout.start(style, random_seed)


func start_walk() -> void:
	page = Page.WALK
	_menu.visible = false
	bout.stop()
	_camera.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	_hint.visible = can_fence()
	if page != Page.WALK:
		return
	var way := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		way.z -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		way.z += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		way.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		way.x += 1.0
	way = (walker.global_basis * way).normalized() * WALK_SPEED
	walker.velocity = Vector3(way.x, walker.velocity.y - 9.8 * delta if not walker.is_on_floor() else 0.0, way.z)
	walker.move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and page == Page.WALK:
		walker.rotate_y(-event.relative.x * TURN)
		_pitch = clampf(_pitch - event.relative.y * TURN, -1.25, 1.25)
		_camera.rotation.x = _pitch
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode:
		KEY_E:
			if can_fence():
				start_bout(&"A")
		KEY_ESCAPE:
			if page == Page.START:
				get_tree().quit()
			else:
				bout.stop()
				_show_start()


func _on_finished(r: Dictionary) -> void:
	_show_end(r)


# --- pages ----------------------------------------------------------------------------------------------------

func _show_start() -> void:
	page = Page.START
	_camera.make_current()
	_open_menu()
	_box.add_child(_label("Fencing club: the plain hall", 46))
	_box.add_child(_label("Épée. First to 5 touches. Grey walls and boxes for now.", 24, 0.8))
	_box.add_child(_space(8))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 10)
	for row: Array in [["1 or left mouse", "Attack"], ["2 or right mouse", "Block"], ["3 or S", "Step back"], ["W", "Step forward"], ["4 or T", "Say “Touché” when you are hit, or say nothing"], ["V", "Your own eyes / from behind"], ["Esc", "Stop"]]:
		grid.add_child(_key(row[0]))
		grid.add_child(_label(row[1], 24))
	_box.add_child(grid)
	_box.add_child(_space(4))
	_box.add_child(_label("Real attack: her arm, then her front foot. Trick: only the arm.", 24))
	_box.add_child(_label("After a block you are very fast: hit back.", 24))
	if _changed > 0:
		_box.add_child(_label("numbers.txt: %d changed" % _changed, 20, 0.7))
	_box.add_child(_space(10))
	_buttons([["Walk around", start_walk], ["Fence with Sterling", start_bout.bind(&"A")], ["Fence the other member", start_bout.bind(&"B")], ["Quit", get_tree().quit]])


func _show_end(r: Dictionary) -> void:
	page = Page.END
	var other: String = "Sterling" if _style == &"A" else "The other member"
	_open_menu()
	_box.add_child(_label(tr("CLUB_RESULT") % (["Hale", r.you, r.other] if r.won else [other, r.other, r.you]), 46))
	_box.add_child(_space(4))
	_box.add_child(_label("%s attacked: %d" % [other, r.other_attacks], 24))
	_box.add_child(_label("You were hit: %d" % r.hits_taken, 24))
	_box.add_child(_label("You said “Touché”: %d" % r.touches_said, 24))
	_box.add_child(_space(10))
	_buttons([["Again", start_bout.bind(_style)], ["Fence the other member" if _style == &"A" else "Fence with Sterling", start_bout.bind(&"B" if _style == &"A" else &"A")], ["Walk around", start_walk], ["Keys", _show_start]])


func _open_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for c: Node in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_menu.visible = true
	_menu.size = Vector2.ZERO
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if page == Page.START else Control.PRESET_CENTER)
	_menu.offset_left = 90.0 if page == Page.START else 0.0
	_menu.grow_horizontal = Control.GROW_DIRECTION_END if page == Page.START else Control.GROW_DIRECTION_BOTH


func _build_screen() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_menu = PanelContainer.new()
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.add_theme_stylebox_override("panel", _flat(Color(0.055, 0.075, 0.10, 0.93), 52.0, 38.0))
	layer.add_child(_menu)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 13)
	_menu.add_child(_box)
	_hint = _label("[E] Fence with Sterling", 28)
	_hint.add_theme_stylebox_override("normal", _flat(Color(0.055, 0.075, 0.10, 0.90), 24.0, 8.0))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_bottom = -130.0
	_hint.visible = false
	layer.add_child(_hint)


func _buttons(rows: Array) -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	_box.add_child(line)
	for i: int in range(rows.size()):
		var b := Button.new()
		b.text = rows[i][0]
		b.custom_minimum_size = Vector2(0, 58)
		b.add_theme_font_size_override("font_size", 24)
		b.add_theme_color_override("font_color", Color(0.93, 0.95, 0.97))
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var s: StyleBoxFlat = _flat({"normal": Color(0.17, 0.23, 0.30), "hover": Color(0.26, 0.34, 0.43), "pressed": Color(0.12, 0.17, 0.22), "focus": Color(0, 0, 0, 0)}[state], 22.0, 8.0)
			if state == "focus":
				s.set_border_width_all(2)
				s.border_color = Color(0.93, 0.95, 0.97, 0.8)
			b.add_theme_stylebox_override(state, s)
		b.pressed.connect(rows[i][1])
		line.add_child(b)
		if i == 0:
			b.grab_focus.call_deferred()


func _key(text: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _flat(Color(0.86, 0.88, 0.90), 14.0, 3.0))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var l := _label(text, 22)
	l.add_theme_color_override("font_color", Color(0.08, 0.11, 0.15))
	p.add_child(l)
	return p


func _label(text: String, points: int, strength: float = 1.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", Color(0.93, 0.95, 0.97, strength))
	return l


func _space(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	return c


func _flat(colour: Color, side: float, top: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.content_margin_left = side
	s.content_margin_right = side
	s.content_margin_top = top
	s.content_margin_bottom = top
	return s
