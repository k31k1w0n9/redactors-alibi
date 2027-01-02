class_name ClubVisit
extends Control

## Wednesday evening at the Civic Club, between the talk with Reyes and the questions for Sterling.
## You come in through the lockers, meet the fencing teacher, take your mask, fence with Sterling, and see in the teacher's book that
## "Sterling" fenced like another person on Tuesday at 9:00 PM. Nobody says what it means. The player finds it alone.
##
## You walk with the game's own PlayerController. While somebody talks, or while you fence, this screen lies on the ScreenStack,
## so the rest of the game waits. Losing goes on like winning. You can leave at any time and come back.
##
## Rules of the story, please keep them:
## - Hale's face is never shown, and nobody says "he" or "she" about Hale. The salute is seen through Hale's own eyes
## - Sterling never takes her mask off on the strip, and no hair shows under any mask. But no line may say that she never shows her face
## - the glove on the bench is Mr. Varga's "one too many". It is for the left hand, so he puts it back, and it stays there.
##   The one that you get lies on his table

signal people_came(ids: Array[StringName]) # somebody new. The visit waits until go_on() is called
signal goal_changed()
signal left() # you go back to City Hall

const WORLD_AT := Vector3(240.0, 0.0, 0.0)
const SEAT := Vector3(-0.077, ClubHall.FLOOR, 2.703) # Mr. Varga on his bench
const MEMBER_AT := Vector3(4.90, ClubHall.FLOOR, -1.80) # the other member, at the windows
const MEET_FROM: float = 2.3 # metres: so close to the teacher, he speaks to you
const BOOK := Vector3(-0.60, ClubHall.FLOOR + ClubHall.BENCH_HIGH + 0.008, 2.78)
const BENCH_GLOVE := Vector3(-1.10, ClubHall.FLOOR + ClubHall.BENCH_HIGH + 0.001, 2.74)
## The back of the glove looks at you, the fingers up.
const GLOVE_IN_HAND := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
const OLD_GLOVE := Vector3(0.285, ClubHall.FLOOR + ClubHall.BENCH_HIGH + 0.001, 2.755) # on his other side: a plain one for the right hand. The light box stands on the table

const Figure := preload("res://scenes/fencing/fencing_figure.gd")

var world: Node3D
var hall: ClubHall
var lockers: ClubLockers
var bout: ClubBout
var referee: ClubReferee
var talk: ClubTalk
var step: StringName = &"WALK" # WALK, MEET, LOCKER, FENCE, SALUTE, BOUT, RESULT, BOOK, END, GO
var knows_varga: bool = false
var has_mask: bool = false
var is_over: bool = false # you have seen the book
var result: Dictionary = {}

var _player: PlayerController
var _eye: Camera3D
var _things: Dictionary[StringName, ClueInteractable3D] = {}
var _old_glove: Node3D
var _bench_glove: Node3D
var _book: ClubBook
var _story: Tween
var _on_press: Callable = Callable()
var _after_person: Callable = Callable()
var _walls: Array[CollisionShape3D] = [] # nobody walks through two people who fence


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book = ClubBook.new()
	_book.visible = false
	add_child(_book)
	talk = ClubTalk.new()
	add_child(talk)


## Builds the club under "parent". Nobody sees it until enter().
func build(parent: Node3D) -> void:
	world = Node3D.new()
	world.name = "CivicClub"
	world.position = WORLD_AT
	world.visible = false
	hall = ClubHall.new()
	hall.own_world = false
	world.add_child(hall)
	lockers = ClubLockers.new()
	world.add_child(lockers)
	referee = ClubReferee.new()
	world.add_child(referee)
	bout = ClubBout.new()
	bout.referee = referee
	world.add_child(bout)
	bout.member_at = Transform3D(Basis(Vector3.UP, deg_to_rad(-112.0)), MEMBER_AT) # looks at the strip
	_eye = Camera3D.new()
	_eye.near = 0.05
	world.add_child(_eye)
	_build_things()
	parent.add_child(world)
	bout.machine = hall.machine # the hall makes it when it comes into the tree
	bout.finished.connect(_on_bout_finished)
	_eye.environment = hall.air
	bout.camera().environment = hall.air
	_teacher_sits()
	bout.stop()
	world.process_mode = Node.PROCESS_MODE_DISABLED


## You stand behind the back door.
func enter(player: PlayerController) -> void:
	_player = player
	_player.global_position = world.to_global(ClubLockers.COME_IN)
	_player.velocity = Vector3.ZERO
	_player.look(deg_to_rad(74.0), -0.13) # at the light on the floor in front of your locker
	_player.camera.environment = hall.air
	_player.camera.make_current()
	SpeedPanel.set_fine_picture(true)
	visible = true
	world.visible = true
	world.process_mode = Node.PROCESS_MODE_INHERIT
	bout.start_practice(_player)
	knows_varga = CaseState.has_met(&"varga")
	_old_glove.visible = not knows_varga # the second time you have it already
	_set_things()
	talk.set_dark(1.0)
	var t: Tween = _new_story()
	t.tween_callback(AudioManager.play_door_creak)
	t.tween_interval(0.25)
	t.tween_method(talk.set_dark, 1.0, 0.0, 0.9)


## The line at the top of the screen.
func goal() -> String:
	if is_over:
		return CaseState.get_phase_objective()
	if knows_varga and not has_mask:
		return tr("CLUB_GOAL_MASK")
	return tr("CLUB_GOAL_FENCE") if knows_varga else tr("CLUB_NOT_HERE")


func place_name() -> String:
	var here: Vector3 = world.to_local(_player.global_position)
	return tr("CLUB_PLACE_LOCKERS" if here.z > ClubHall.BENCH_WALL + ClubHall.WALL_THICK * 0.5 else "CLUB_PLACE_HALL")


## Do you stand in the club already, or do you still read the card?
func is_inside() -> bool:
	return _player != null


## Does the visit wait for [E]?
func is_waiting() -> bool:
	return _on_press.is_valid()


# --- things to press ----------------------------------------------------------------------------------------

func _build_things() -> void:
	var locker: Vector3 = lockers.locker_place()
	_thing(&"club_locker", "CLUB_LOCKER", locker + Vector3(0, 0, -0.02), Vector3(ClubLockers.LOCKER.x, ClubLockers.LOCKER.y, ClubLockers.LOCKER.z + 0.08))
	_thing(&"club_back", "CLUB_BACK", Vector3(ClubLockers.RIGHT - 0.03, ClubHall.FLOOR + 1.05, (ClubLockers.ALLEY_DOOR.x + ClubLockers.ALLEY_DOOR.y) * 0.5), Vector3(0.14, 2.1, 0.95))
	_thing(&"club_varga", "PERSON_VARGA_NAME", SEAT + Vector3(0, 0.70, -0.12), Vector3(0.56, 1.40, 0.80))
	_thing(&"club_marsh", "CLUB_GOAL_FENCE", Vector3(2.0, 0.9, 0.0), Vector3(0.55, 1.8, 0.60))
	_thing(&"club_member", "CLUB_GOAL_FENCE", MEMBER_AT + Vector3(0, 0.9, 0), Vector3(0.55, 1.8, 0.60))
	_bench_glove = ClubParts.hint_glove(world, Transform3D(Basis(Vector3.UP, deg_to_rad(118.0)), BENCH_GLOVE))
	_old_glove = ClubParts.old_glove(world, Transform3D(Basis(Vector3.UP, deg_to_rad(80.0)), OLD_GLOVE))
	var body := StaticBody3D.new()
	body.collision_layer = PlayerController.LAYER_FEET
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(ClubHall.HALF_LONG * 2.0, 2.0, 2.0)
	shape.shape = box
	shape.position = Vector3(0, 1.0, -0.10)
	body.add_child(shape)
	world.add_child(body)
	_walls.append(shape)


func _thing(id: StringName, prompt: String, at: Vector3, box_size: Vector3) -> void:
	var t := ClueInteractable3D.new()
	t.name = String(id)
	t.clue_id = id
	t.prompt_key = StringName(prompt)
	t.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = box_size
	shape.shape = box
	t.add_child(shape)
	world.add_child(t)
	_things[id] = t


func thing(id: StringName) -> ClueInteractable3D:
	return _things[id]


## Which of them you can use now.
func _set_things() -> void:
	var on_strip: bool = not bout.practice and not is_over
	var use: Dictionary = {
		&"club_locker": not has_mask, &"club_back": true, &"club_varga": knows_varga and (bout.practice or is_over),
		&"club_marsh": on_strip, &"club_member": on_strip,
	}
	for id: StringName in use:
		_things[id].clue_id = id if use[id] else &"" # you can still not walk through it
	for id: StringName in [&"club_marsh", &"club_member"]:
		(_things[id].get_child(0) as CollisionShape3D).disabled = not on_strip
	for w: CollisionShape3D in _walls:
		w.disabled = not bout.practice


## [E] on something.
func use(id: StringName) -> void:
	if is_open():
		return
	match id:
		&"club_locker":
			_open_locker()
		&"club_back":
			_go_back()
		&"club_varga":
			if is_over:
				_open_screen()
				_look(Vector3(-0.36, 1.30, 1.50), _head_of_teacher(), 38.0, 0.7)
				_line("PERSON_VARGA_NAME", "CLUB_VARGA_TUESDAY", _show_book)
			else:
				_open_screen()
				_look(Vector3(-0.36, 1.30, 1.50), _head_of_teacher(), 38.0, 0.7)
				_line("PERSON_VARGA_NAME", "CLUB_VARGA_WHO", _close_screen)
		&"club_marsh":
			_ask_marsh()
		&"club_member":
			_open_screen()
			_look(MEMBER_AT + Vector3(-1.15, 1.50, 1.45), MEMBER_AT + Vector3(0, 1.30, 0), 40.0, 0.7)
			_line("CLUB_MEMBER", "CLUB_MEMBER_NO", _close_screen)


# --- the story ----------------------------------------------------------------------------------------------

## The game waits, and this screen has the keys.
func is_open() -> bool:
	return ScreenStack.is_modal_open()


func _open_screen() -> void:
	_eye.global_transform = _player.camera.global_transform
	_eye.fov = _player.camera.fov
	_eye.make_current()
	ScreenStack.push_screen(self)


## You walk again, and you look where the talk ended.
func _close_screen(turn_to: Vector3 = Vector3.INF) -> void:
	talk.quiet()
	step = &"WALK"
	if turn_to != Vector3.INF:
		var way: Vector3 = world.to_global(turn_to) - _player.camera.global_position
		_player.look(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	var home: Transform3D = world.global_transform.affine_inverse() * _player.camera.global_transform
	var t: Tween = _new_story()
	_move_eye(t, home, _player.camera.fov, 0.55)
	t.tween_callback(func() -> void:
		_player.camera.make_current()
		_set_things()
		goal_changed.emit()
		_pop()
	)


func _pop() -> void:
	if ScreenStack.top_screen() == self:
		ScreenStack.pop_screen()
	visible = true # the dark between two places is still seen while you walk


func _new_story() -> Tween:
	if _story != null and _story.is_valid():
		_story.kill()
	_story = create_tween()
	return _story


func _wait(then: Callable) -> void:
	talk.ask(tr("MORNING_NEXT"))
	_on_press = then


func _press() -> void:
	if talk.is_writing():
		talk.hurry_up()
	elif _on_press.is_valid():
		var then: Callable = _on_press
		_on_press = Callable()
		talk.ask("")
		then.call()


func _line(who: String, key: String, then: Callable) -> void:
	_on_press = Callable()
	talk.say(tr(who).to_upper(), tr(key), _wait.bind(then))
	if who == "PERSON_VARGA_NAME":
		referee.speak(0.35 + tr(key).length() * 0.028)


func _by_hand(key: String, then: Callable) -> void:
	_on_press = Callable()
	talk.think(tr(key), _wait.bind(then))


## The eye goes to a place in the club and looks at another one.
func _look(from: Vector3, to: Vector3, fov: float, seconds: float) -> void:
	var place := Transform3D(Basis.looking_at(to - from), from)
	if seconds <= 0.0: # a cut
		if _story != null and _story.is_valid():
			_story.kill()
		_eye.transform = place
		_eye.fov = fov
		return
	_move_eye(_new_story(), place, fov, seconds)


func _move_eye(t: Tween, to: Transform3D, fov: float, seconds: float) -> void:
	var from: Transform3D = _eye.transform
	t.tween_method(func(k: float) -> void: _eye.transform = from.interpolate_with(to, k), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_property(_eye, "fov", fov, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _head_of_teacher() -> Vector3:
	return world.to_local(referee.head_place())


func _teacher_sits() -> void:
	referee.position = SEAT
	referee.rotation = Vector3.ZERO
	referee.sit(true)
	referee.look_at_book(world.to_global(BOOK) if world.is_inside_tree() else WORLD_AT + BOOK)


## You come near the old man on the bench.
func _meet_teacher() -> void:
	step = &"MEET"
	_open_screen()
	referee.look_at_place(world.to_global(Vector3(-0.30, 1.32, 1.42)))
	_look(Vector3(-0.30, 1.32, 1.42), _head_of_teacher(), 38.0, 0.9)
	_story.tween_callback(func() -> void:
		if CaseState.has_met(&"varga") or people_came.get_connections().is_empty():
			_greet()
		else:
			_after_person = _greet
			people_came.emit([&"varga"] as Array[StringName])
	)


## The board with somebody new is closed again.
func go_on() -> void:
	var then: Callable = _after_person
	_after_person = Callable()
	if then.is_valid() and not is_queued_for_deletion():
		then.call()


## HOW HALE GETS IN: only here. Not a name lets you in, but a free place that nobody can explain: Mr. Varga always puts out one glove too many.
## It is for the left hand, and it looks like no other glove here. It is the only hint at its owner: nobody says whose it is.
func _greet() -> void:
	_line("PERSON_VARGA_NAME", "CLUB_VARGA_MEMBERS", func() -> void:
		talk.quiet()
		referee.look_at_place(world.to_global(BENCH_GLOVE))
		_look(Vector3(0.12, 1.46, 1.42), Vector3(-0.10, 0.86, 2.98), 50.0, 0.9)
		_story.tween_interval(0.25)
		_story.tween_callback(_line.bind("PERSON_VARGA_NAME", "CLUB_VARGA_MANY", func() -> void:
			referee.look_at_place(_eye.global_position)
			_line("PERSON_VARGA_NAME", "CLUB_VARGA_FREE", _take_extra_glove)
		))
	)


## You hold it in front of you, and it is for the wrong hand. He gives you another one.
func _take_extra_glove() -> void:
	talk.quiet()
	AudioManager.play_paper_rustle()
	var home: Transform3D = _bench_glove.transform
	var in_hand: Transform3D = _eye.transform * Transform3D(GLOVE_IN_HAND, Vector3(0.015, -0.035, -0.46))
	_new_story().tween_property(_bench_glove, "transform", in_hand, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_story.tween_callback(func() -> void:
		talk.say("", tr("CLUB_GLOVE_LEFT"), _wait.bind(func() -> void:
			var t: Tween = create_tween()
			t.tween_property(_bench_glove, "transform", home, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_old_glove.visible = false # this one you keep
			_line("PERSON_VARGA_NAME", "CLUB_VARGA_GLOVE", _say_who)
		))
	)


func _say_who() -> void:
	referee.look_at_place(world.to_global(Vector3(-0.9, 1.0, 0.0))) # at the two people on the strip
	_look(Vector3(-0.36, 1.30, 1.50), _head_of_teacher(), 38.0, 0.8)
	_line("PERSON_VARGA_NAME", "CLUB_VARGA_WHO", func() -> void:
		knows_varga = true
		if has_mask:
			_end_practice()
		_close_screen(Vector3(2.4, 1.3, 0.0) if has_mask else Vector3(4.0, 1.4, ClubHall.BENCH_WALL))
	)


## The locker with your name: a white jacket and a mask. It was never yours.
func _open_locker() -> void:
	step = &"LOCKER"
	_open_screen()
	var c: Vector3 = lockers.locker_place()
	_look(Vector3(c.x + 0.05, 1.50, c.z - 1.12), Vector3(c.x, 1.06, c.z + 0.1), 52.0, 0.7)
	AudioManager.play_door_unlock()
	lockers.open_locker()
	_story.tween_interval(0.5)
	_move_eye_later(Vector3(c.x + 0.03, 1.58, c.z - 0.86), Vector3(c.x + 0.01, 1.36, c.z + 0.2), 46.0, 0.8)
	_story.tween_callback(_by_hand.bind("CLUB_HALE_LOCKER", _take_mask))


## Like _look, but after what the story does now.
func _move_eye_later(from: Vector3, to: Vector3, fov: float, seconds: float) -> void:
	var goal_place := Transform3D(Basis.looking_at(to - from), from)
	var start: Array[Transform3D] = [Transform3D.IDENTITY]
	_story.tween_callback(func() -> void: start[0] = _eye.transform)
	_story.tween_method(func(k: float) -> void: _eye.transform = start[0].interpolate_with(goal_place, k), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_story.parallel().tween_property(_eye, "fov", fov, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _take_mask() -> void:
	has_mask = true
	lockers.mask.visible = false
	AudioManager.play_paper_rustle()
	if knows_varga:
		_end_practice() # nobody sees it: you look into your locker. The swords stop
	_close_screen()


## Sterling waits on the strip, and the other member goes to the windows.
func _end_practice() -> void:
	bout.stand_still()
	hall.machine.clear()
	bout.only_marsh = true
	bout.member_here = true


## [E] on Sterling.
func _ask_marsh() -> void:
	step = &"FENCE"
	_open_screen()
	_look(Vector3(0.30, 1.50, 0.62), Vector3(2.0, 1.36, 0.0), 40.0, 0.7)
	_line("CLUB_BOOK_MARSH", "CLUB_MARSH_FENCE", func() -> void:
		referee.look_at_place(world.to_global(Vector3(-0.95, 1.30, 0.62)))
		_look(Vector3(-1.05, 1.30, 0.62), Vector3(-0.22, 0.98, 2.42), 40.0, 0.0) # he sits beside the machine: you see its lamps
		_line("PERSON_VARGA_NAME", "CLUB_VARGA_FOOT", _line.bind("PERSON_VARGA_NAME", "CLUB_VARGA_TOUCHE", _go_to_line))
	)


# --- the salute, through your own eyes ------------------------------------------------------------------------

func _go_to_line() -> void:
	step = &"SALUTE"
	talk.quiet()
	var t: Tween = _new_story()
	t.tween_method(talk.set_dark, 0.0, 1.0, 0.25)
	t.tween_callback(func() -> void:
		bout.only_marsh = false
		bout.stand_still()
		_eye.cull_mask = 0xFFFFF & ~Figure.SELF_LAYER_BIT
		_own_view()
	)
	t.tween_method(talk.set_dark, 1.0, 0.0, 0.35)
	t.tween_callback(_line.bind("PERSON_VARGA_NAME", "CLUB_VARGA_SALUTE", _salute))


## From your own head: Sterling in front of you.
func _own_view() -> void:
	var from: Vector3 = world.to_local(bout.figure(0).eyes())
	_eye.transform = Transform3D(Basis.looking_at(Vector3(2.0, 1.22, 0.12) - from), from)
	_eye.fov = 52.0


func _salute() -> void:
	talk.quiet()
	bout.play_sound(&"arm")
	var t: Tween = _new_story()
	_salute_of(t, 0)
	t.parallel().tween_interval(0.35)
	t.chain()
	_salute_of(t, 1)
	t.tween_interval(0.2)
	t.tween_callback(_line.bind("PERSON_VARGA_NAME", "CLUB_VARGA_HERS", _mask_down))


## Sword up to the chin, a moment, and down again.
func _salute_of(t: Tween, who: int) -> void:
	t.tween_method(func(k: float) -> void: bout.salute(who, k), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.35)
	t.tween_method(func(k: float) -> void: bout.salute(who, k), 1.0, 0.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _mask_down() -> void:
	talk.quiet()
	bout.play_sound(&"cloth")
	var t: Tween = _new_story()
	t.tween_method(talk.set_mask, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.55)
	t.tween_method(talk.set_dark, 0.0, 1.0, 0.18)
	t.tween_callback(func() -> void:
		talk.set_mask(0.0)
		_eye.cull_mask = 0xFFFFF
		step = &"BOUT"
		bout.start(&"A")
	)
	t.tween_method(talk.set_dark, 1.0, 0.0, 0.25)


# --- after the bout -------------------------------------------------------------------------------------------

func _on_bout_finished(r: Dictionary) -> void:
	if step != &"BOUT":
		return
	step = &"RESULT"
	result = r
	_eye.global_transform = bout.camera().global_transform
	_eye.fov = bout.camera().fov
	_eye.make_current()
	bout.stand_still(true)
	referee.show_sign(&"rest")
	_look(Vector3(-3.55, 1.52, 1.35), Vector3(0.4, 1.05, 0.25), 46.0, 0.9)
	var words: String = tr("CLUB_RESULT") % ([tr("CLUB_BOOK_HALE"), r.you, r.other] if r.won else [tr("CLUB_BOOK_MARSH"), r.other, r.you])
	talk.say(tr("PERSON_VARGA_NAME").to_upper(), words, _wait.bind(_thank_each_other))


## Both salute again, then he says something nice.
func _thank_each_other() -> void:
	talk.quiet()
	bout.play_sound(&"arm")
	var t: Tween = _new_story()
	t.tween_method(func(k: float) -> void:
		bout.salute(0, k)
		bout.salute(1, k)
	, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.35)
	t.tween_method(func(k: float) -> void:
		bout.salute(0, k)
		bout.salute(1, k)
	, 1.0, 0.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if result.won:
		t.tween_callback(_line.bind("PERSON_VARGA_NAME", "CLUB_VARGA_WON", _line.bind("PERSON_VARGA_NAME", "CLUB_VARGA_PRIZE", _tell_of_tuesday)))
	else:
		t.tween_callback(_line.bind("PERSON_VARGA_NAME", "CLUB_VARGA_LOST", _tell_of_tuesday))


func _tell_of_tuesday() -> void:
	talk.quiet()
	var t: Tween = _new_story()
	t.tween_method(talk.set_dark, 0.0, 1.0, 0.25)
	t.tween_callback(func() -> void:
		_teacher_sits()
		referee.look_at_place(world.to_global(Vector3(-0.30, 1.32, 1.50)))
		bout.stop()
		hall.machine.clear() # he put the lamps out before he took his book
		bout.somebody_gone = true
		bout.member_here = false
		_eye.transform = Transform3D(Basis.looking_at(_head_of_teacher() - Vector3(-0.30, 1.32, 1.50)), Vector3(-0.30, 1.32, 1.50))
		_eye.fov = 40.0
	)
	t.tween_method(talk.set_dark, 1.0, 0.0, 0.35)
	t.tween_callback(_line.bind("PERSON_VARGA_NAME", "CLUB_VARGA_TUESDAY", _show_book))


func _show_book() -> void:
	talk.quiet()
	step = &"BOOK"
	AudioManager.play_paper_rustle()
	_book.open(result)
	_story = _new_story()
	_story.tween_interval(1.2)
	_story.tween_callback(_wait.bind(_shut_book))


func _shut_book() -> void:
	AudioManager.play_paper_rustle()
	_book.close()
	if is_over: # you only wanted to read it again
		_close_screen()
		return
	_look(Vector3(0.10, 1.50, 0.85), Vector3(2.0, 1.36, 0.0), 40.0, 0.0)
	bout.stand_still()
	bout.only_marsh = true
	_line("CLUB_BOOK_MARSH", "CLUB_MARSH_ASK", _finish_visit)


## Sterling goes. The old man stays with his book, and the glove that is one too many.
func _finish_visit() -> void:
	step = &"END"
	talk.quiet()
	is_over = true
	CaseState.set_flag(&"club_visited", true)
	CaseState.set_flag(&"club_result", {"you": int(result.you), "other": int(result.other), "attacks": int(result.other_attacks), "hits": int(result.other_hits_taken)})
	var t: Tween = _new_story()
	t.tween_method(talk.set_dark, 0.0, 1.0, 0.35)
	t.tween_callback(func() -> void:
		bout.stop()
		referee.look_at_book(world.to_global(BOOK))
		_player.global_position = world.to_global(Vector3(-0.10, ClubHall.FLOOR, 1.20))
		_player.look(deg_to_rad(-118.0), -0.05)
		_player.camera.make_current()
		_set_things()
		goal_changed.emit()
		_pop()
		CaseState.post_toast(tr("CLUB_NEW_LINE"))
	)
	t.tween_method(talk.set_dark, 1.0, 0.0, 0.6)


func _go_back() -> void:
	step = &"GO"
	_open_screen()
	AudioManager.play_door_creak()
	var t: Tween = _new_story()
	t.tween_method(talk.set_dark, 0.0, 1.0, 0.45)
	t.tween_interval(0.25)
	t.tween_callback(func() -> void: left.emit())


# --- the player's hand ----------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if ScreenStack.top_screen() != self or step == &"BOUT":
		return
	var button := event as InputEventMouseButton
	if event.is_action_pressed("interact") or (button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		_press()


func _process(_delta: float) -> void:
	if world == null or _player == null:
		return
	var goes: bool = not ScreenStack.is_modal_open() or ScreenStack.top_screen() == self
	_stop_or_go(goes)
	if goes and not ScreenStack.is_modal_open() and step == &"WALK" and not knows_varga and _player.is_active:
		var here: Vector3 = world.to_local(_player.global_position)
		var far := Vector2(here.x - SEAT.x, here.z - SEAT.z).length()
		if far < MEET_FROM and here.z < ClubHall.BENCH_WALL:
			_meet_teacher()


## While the menu or the case book lies over the club, everything waits.
func _stop_or_go(goes: bool) -> void:
	if (world.process_mode == Node.PROCESS_MODE_DISABLED) == not goes:
		return
	world.process_mode = Node.PROCESS_MODE_INHERIT if goes else Node.PROCESS_MODE_DISABLED
	talk.set_waiting(not goes)
	if _story != null and _story.is_valid():
		if goes:
			_story.play()
		else:
			_story.pause()


## The city hall takes the player back.
func close() -> void:
	if _story != null and _story.is_valid():
		_story.kill()
	talk.quiet()
	SpeedPanel.set_fine_picture(false)
	if _player != null:
		_player.camera.environment = null
		_player.camera.make_current()
	if world != null:
		world.queue_free()
	queue_free()
