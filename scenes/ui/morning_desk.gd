class_name MorningDesk
extends Control

## Between the first minute and Case 1: your own desk, on the morning when Victor is found.
## You come to work and stand in your own open door for three seconds, then you sit at the desk.
## It tells three things, mostly by what you do:
## - your job: the board says who you work for, then you check a small police report yourself, and stamp it FALSE
## - why Victor: his report comes next, closed too fast, and he wanted to tell you something
## - the pen: it lies here, empty since "that night", and Victor missed something in his papers
## [E] or a click goes on. [1] and [2] answer the first report.
## Everybody new is shown on the board with people first (PeopleBoard). Until it is closed, everything here waits.
##
## Nobody ever says what the page in the first minute was, and nobody names that room or that day again. Keep it that way.
## People say "Auditor" or "you", never "he" or "she" about the player.

signal finished()
signal people_came(ids: Array[StringName])  # somebody new, sometimes two at once. The scene waits until go_on() is called

const WORLD_AT := Vector3(120.0, 0.0, 0.0)
const RING_EVERY: float = 2.7
## Who says what, in which step.
const LINES: Dictionary = {
	&"CALL": ["MORNING_CALL_1", "MORNING_CALL_2", "MORNING_CALL_3", "MORNING_CALL_4"], &"LEAH": ["MORNING_LEAH_1"], &"CASE": ["MORNING_CASE_1", "MORNING_CASE_2"],
	&"NOTE": ["MORNING_NOTE_1"], &"DOUBT": ["MORNING_DOUBT_1", "MORNING_DOUBT_2", "MORNING_DOUBT_3"],
}

## After which line somebody is shown on the board. The call is not cut: Novak and Victor come together at its end.
const NEW_PEOPLE: Dictionary = {&"CALL": {3: [&"novak", &"victor"]}, &"LEAH": {0: [&"leah"]}, &"CASE": {1: [&"marsh"]}}

var world: MorningDesk3D
var step: StringName = &"DOOR"              # DOOR, BADGE, REPORT, RING, CALL, LEAH, CASE, NOTE, DOUBT, BOOK, GO
var can_skip: bool = false
var thought: HandLine                       # what you think, in your own handwriting

var _story: Tween                           # everything that happens without the player
var _on_press: Callable = Callable()        # what [E] does now. Empty: the scene is busy
var _after_person: Callable = Callable()     # what goes on after the board with somebody new
var _said: String = ""                      # the last thing that somebody said
var _can_answer: bool = false               # does the first report wait for "true" or "false"?
var _ring_in: float = 0.35
var _black: ColorRect
var _shade: TextureRect
var _name: Label
var _text: Label
var _when: TypedSlip                        # day and time
var _top: TypedSlip                         # what Leah typed for you: your job, a tip
var _ask: TypedSlip
var _answers: Array[TypedSlip] = []         # true, false
var _skip_label: Label


## Every line of the scene, in the order you meet it.
static func all_words() -> PackedStringArray:
	var out := PackedStringArray([_t("MORNING_LATER"), _t("MORNING_WHEN").replace("{time}", "07:04")])
	out.append_array(DeskPaper.words(&"badge"))
	out.append_array(_rows("MORNING_THOUGHT_PEN") + _rows("MORNING_JOB"))
	out.append_array(DeskPaper.words(&"report_1"))
	out.append(_t("MORNING_OPEN_AGAIN"))
	for id: StringName in LINES:
		if id == &"CASE":
			out.append_array(DeskPaper.words(&"report_2"))
		elif id == &"NOTE":
			out.append_array(DeskPaper.words(&"victors_note"))
		for key: String in LINES[id]:
			out.append(_t(key))
		if id == &"NOTE":
			out.append(_t("MORNING_THOUGHT_VICTOR"))
	out.append_array(DeskPaper.words(&"notes"))
	return out


## Everything that is said aloud.
static func spoken_words() -> PackedStringArray:
	var out := PackedStringArray()
	for id: StringName in LINES:
		for key: String in LINES[id]:
			out.append(_t(key))
	return out


## Everything that is typed on a slip, a report or the badge.
static func typed_words() -> PackedStringArray:
	var out := PackedStringArray([_t("MORNING_LATER"), _t("MORNING_WHEN").replace("{time}", "07:12"), _t("MORNING_LOOK_AGAIN"), _t("MORNING_OPEN_AGAIN")]) + _rows("MORNING_JOB")
	for key: String in ["MORNING_ANSWER", "MORNING_TAKE_BADGE", "MORNING_TAKE_BOOK", "MORNING_LEAVE", "MORNING_TRUE", "MORNING_FALSE"]:
		out.append(TypedSlip.plain(_t(key)))
	for kind: StringName in [&"notes", &"badge", &"report_1", &"report_2"]:
		out.append_array(DeskPaper.words(kind))
	return out


## Everything that is written by hand: your thoughts and Victor's note.
static func written_words() -> PackedStringArray:
	return _rows("MORNING_THOUGHT_PEN") + PackedStringArray([_t("MORNING_THOUGHT_VICTOR"), _t("REPORT_SIGNED")]) + DeskPaper.words(&"victors_note")


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))


static func _rows(key: String) -> PackedStringArray:
	return _t(key).replace("\\n", "\n").split("\n")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_shade = TextureRect.new() # a soft dark edge behind the words
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.01, 0.02, 0.0))
	g.set_color(1, Color(0.0, 0.01, 0.02, 0.90))
	g.add_point(0.40, Color(0.0, 0.01, 0.02, 0.74))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.0, 0.0)
	t.fill_to = Vector2(0.0, 1.0)
	_shade.texture = t
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_shade.offset_top = -300.0
	add_child(_shade)
	_name = _words(24, Color(1.0, 0.56, 0.52), -222.0, -184.0)
	_text = _words(36, Color(0.945, 0.960, 0.975), -178.0, -122.0)
	thought = HandLine.new()
	thought.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	thought.offset_top = -246.0
	thought.offset_bottom = -126.0
	add_child(thought)
	_ask = TypedSlip.new()
	add_child(_ask)
	for key: String in ["MORNING_TRUE", "MORNING_FALSE"]:
		var slip := TypedSlip.new()
		slip.text = tr(key)
		slip.visible = false
		add_child(slip)
		_answers.append(slip)
	_when = TypedSlip.new()
	add_child(_when)
	_black = ColorRect.new()
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.color = Color(0.0, 0.0, 0.0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_top = TypedSlip.new() # over the dark, so it can be read there too
	add_child(_top)
	_skip_label = PaperLook.label(tr("OPENING_SKIP"), 18, Color(0.62, 0.72, 0.80, 0.75))
	_skip_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip_label.offset_left = -190.0
	_skip_label.offset_right = -32.0
	_skip_label.offset_top = -54.0
	_skip_label.offset_bottom = -24.0
	_skip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_skip_label.visible = false
	add_child(_skip_label)
	resized.connect(_place_slips)
	_say("", "")
	_ask_for("")
	_tell("")
	_when.modulate.a = 0.0


func _words(font_size: int, color: Color, top: float, bottom: float) -> Label:
	var l: Label = PaperLook.label("", font_size, color)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = top
	l.offset_bottom = bottom
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.01, 0.02, 0.85)) # Leah's hands and jacket are bright
	l.add_theme_constant_override("outline_size", 10)
	add_child(l)
	return l


## Builds the desk under "parent" and starts in the dark. "after_pen": the player comes from the first minute.
func begin(parent: Node3D, may_skip: bool, after_pen: bool = false) -> void:
	can_skip = may_skip
	_skip_label.visible = can_skip
	world = MorningDesk3D.new()
	world.position = WORLD_AT
	parent.add_child(world)
	world.camera.current = true
	AudioManager.prepare_opening()
	var t: Tween = _new_story()
	if after_pen:
		_tell("MORNING_LATER")
		_top.modulate.a = 0.0
		t.tween_interval(0.35)
		t.tween_property(_top, "modulate:a", 1.0, 0.35)
		t.tween_interval(1.7)
		t.tween_property(_top, "modulate:a", 0.0, 0.35)
		t.tween_callback(_tell.bind(""))
	world.set_door(1.0)
	world.come_in(0.0)
	_show_time("07:04")
	t.tween_interval(0.25)
	t.tween_callback(AudioManager.play_door_creak)
	t.tween_property(_black, "color:a", 0.0, 0.8)
	t.parallel().tween_property(_when, "modulate:a", 1.0, 0.5).set_delay(0.6)
	t.parallel().tween_method(world.come_in, 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(1.0)
	for i: int in range(2):
		t.parallel().tween_callback(AudioManager.play_footstep.bind(false)).set_delay(1.5 + i * 0.75)
	t.tween_property(_black, "color:a", 1.0, 0.28)
	t.tween_callback(func() -> void:
		world.sit_down()
		step = &"BADGE"
	)
	t.tween_interval(0.12)
	t.tween_property(_black, "color:a", 0.0, 0.5)
	t.tween_interval(0.2)
	thought.write_on(t, tr("MORNING_THOUGHT_PEN"))
	t.tween_interval(0.3)
	t.tween_callback(_wait_for_press.bind("MORNING_TAKE_BADGE", _take_badge))


## Leaves the scene at once.
func skip() -> void:
	step = &"GO"
	_on_press = Callable()
	_can_answer = false
	_black.color.a = 1.0
	thought.clear()
	finished.emit()


## Does the scene wait for the player?
func is_waiting() -> bool:
	return _on_press.is_valid() or _can_answer


## What is being said now.
func line_text() -> String:
	return _text.text


## The last thing that somebody said, also when the words are gone.
func last_line() -> String:
	return _said


## What stands on the slip at the top.
func slip_text() -> String:
	return _top.text if _top.visible else ""


## Where the answer "true" or "false" can be clicked.
func answer_rect(is_true: bool) -> Rect2:
	return _answers[0 if is_true else 1].get_global_rect().grow(10.0)


# --- the story ---------------------------------------------------------------------------------------------

func _new_story() -> Tween:
	if _story != null and _story.is_valid():
		_story.kill()
	_story = create_tween()
	return _story


func _wait_for_press(ask: String, then: Callable) -> void:
	_ask_for(ask)
	_on_press = then


func _press() -> void:
	if not _on_press.is_valid():
		return
	var then: Callable = _on_press
	_on_press = Callable()
	_ask_for("")
	then.call()


## Somebody new. The board shows who it is, then the story goes on with "then".
func _meet(ids: Array, then: Callable) -> void:
	var new_ones: Array[StringName] = []
	new_ones.assign(ids.filter(func(id: StringName) -> bool: return not CaseState.has_met(id)))
	if new_ones.is_empty() or people_came.get_connections().is_empty():
		then.call()
		return
	_after_person = then
	people_came.emit(new_ones)


## The board is closed again.
func go_on() -> void:
	var then: Callable = _after_person
	_after_person = Callable()
	if then.is_valid() and not is_queued_for_deletion() and step != &"GO":
		then.call()


func _look(t: Tween, id: StringName, seconds: float) -> MethodTweener:
	return world.move_eye(t, id, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The badge comes close, then the board says what it means.
func _take_badge() -> void:
	thought.clear()
	_say("", "")
	AudioManager.play_paper_rustle()
	var t: Tween = _new_story()
	t.tween_property(_when, "modulate:a", 0.0, 0.3)
	t.parallel().tween_method(world.set_badge, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.9)
	t.tween_callback(_meet.bind([People.HALE], _read_first_report))


## The badge goes to your jacket. Under your eyes lies the first report of the day.
func _read_first_report() -> void:
	var t: Tween = _new_story()
	t.tween_method(world.set_badge, 1.0, 2.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_look(t.parallel(), &"report", 1.1).set_delay(0.1)
	t.tween_callback(func() -> void:
		step = &"REPORT"
		_tell("MORNING_JOB")
	)
	t.tween_interval(0.9)
	t.tween_callback(_wait_for_answer.bind(true))


func _wait_for_answer(is_open: bool) -> void:
	_can_answer = is_open
	for slip: TypedSlip in _answers:
		slip.visible = is_open


## The first report. The photo shows that it is false. That has a result: the police must look again.
func _answer(is_true: bool) -> void:
	if not _can_answer:
		return
	var t: Tween = _new_story()
	if is_true:
		AudioManager.play_paper_rustle()
		_tell("MORNING_LOOK_AGAIN")
		t.tween_method(world.lift_photo, 0.0, 1.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.9)
		t.tween_method(world.lift_photo, 1.0, 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		return
	_wait_for_answer(false)
	_tell("")
	world.lift_photo(0.0)
	t.tween_method(world.set_stamp, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_callback(AudioManager.play_batch_lock)
	t.tween_callback(world.leave_print)
	t.tween_interval(0.16)
	t.tween_method(world.set_stamp, 1.0, 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_tell.bind("MORNING_OPEN_AGAIN"))
	t.tween_interval(2.3)
	t.tween_callback(_tell.bind(""))
	t.tween_callback(AudioManager.play_paper_rustle)
	t.tween_method(world.push_first_report, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.15)
	t.tween_callback(_phone_rings)


## Eight minutes later, the phone.
func _phone_rings() -> void:
	step = &"RING"
	_ring_in = 0.0
	world.set_ringing(true)
	var t: Tween = _new_story()
	t.tween_interval(0.35)
	_look(t, &"phone", 1.0)
	t.parallel().tween_method(_turn_clock, 4.0, 12.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_show_time.bind("07:12"))
	t.tween_property(_when, "modulate:a", 1.0, 0.3)
	t.tween_callback(_wait_for_press.bind("MORNING_ANSWER", _pick_up))


func _pick_up() -> void:
	step = &"CALL"
	world.set_ringing(false)
	AudioManager.play_receiver(false)
	var t: Tween = _new_story()
	t.tween_property(_when, "modulate:a", 0.0, 0.4)
	t.parallel().tween_method(world.set_receiver, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_look(t.parallel(), &"call", 1.1)
	t.tween_callback(_next_line.bind(0))


## Says the next line of this step. After the last one, the story goes on.
func _next_line(index: int) -> void:
	var lines: Array = LINES[step]
	_say(tr("MORNING_CARETAKER" if step == &"CALL" else "MORNING_LEAH"), tr(lines[index]))
	var seconds: float = 0.35 + _text.text.length() * 0.028
	if step != &"CALL":
		world.say(seconds, 0.45 if step == &"LEAH" or index == 2 else 0.0) # a kind face, but somebody is dead
	var t: Tween = _new_story()
	t.tween_property(_text, "visible_ratio", 1.0, seconds).from(0.0)
	var is_last: bool = index == lines.size() - 1
	if step == &"DOUBT" and is_last: # one step back, for the book in her arms
		_look(t.parallel(), &"leah", 1.0)
	var after: Dictionary = {&"CALL": _hang_up, &"LEAH": _show_case, &"CASE": _show_note, &"NOTE": _think_of_the_pen, &"DOUBT": _take_book}
	var then: Callable = after[step] if is_last else _next_line.bind(index + 1)
	var newcomers: Array = NEW_PEOPLE.get(step, {}).get(index, [])
	if not newcomers.is_empty():
		then = _meet.bind(newcomers, then)
	t.tween_callback(_wait_for_press.bind("MORNING_TAKE_BOOK" if step == &"DOUBT" and is_last else "MORNING_NEXT", then))


## Some time goes by on the clock. Then Leah stands there with tea.
func _hang_up() -> void:
	_say("", "")
	var t: Tween = _new_story()
	t.tween_method(world.set_receiver, 1.0, 0.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_look(t.parallel(), &"clock", 1.1)
	t.parallel().tween_callback(AudioManager.play_receiver.bind(true)).set_delay(0.55)
	t.tween_interval(0.35)
	t.tween_method(_turn_clock, 12.0, 35.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for i: int in range(2): # somebody in the hall
		t.tween_callback(AudioManager.play_footstep.bind(true))
		t.tween_interval(0.40)
	t.tween_callback(world.set_leah_here.bind(true)) # behind your door, which is still shut
	t.tween_callback(AudioManager.play_door_creak)
	t.tween_method(world.set_door, 0.0, 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_look(t.parallel(), &"leah", 1.1).set_delay(0.20)
	t.parallel().tween_method(world.set_focus, 0.95, 3.6, 0.7).set_delay(0.25)
	t.parallel().tween_method(world.walk_leah_in, 0.0, 1.0, 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).set_delay(0.45)
	for down: float in [1.03, 1.40, 1.73, 2.07, 2.43]: # when her feet come down
		t.parallel().tween_callback(AudioManager.play_footstep.bind(false)).set_delay(down)
	t.parallel().tween_method(world.set_door, 1.0, 0.0, 0.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN).set_delay(2.05) # it falls shut behind her
	t.parallel().tween_method(world.set_focus, 3.6, 1.9, 0.9).set_delay(1.75)
	t.parallel().tween_callback(AudioManager.play_mug).set_delay(2.80)
	t.tween_callback(world.set_mug_here.bind(true))
	t.tween_callback(func() -> void: step = &"LEAH")
	t.tween_callback(_next_line.bind(0))


func _turn_clock(value: float) -> void: # a clock with red digits makes no sound
	world.set_minutes(value)


## The same kind of paper as before. Only this time it is about somebody you know.
func _show_case() -> void:
	step = &"CASE"
	_say("", "")
	var t: Tween = _new_story()
	_look(t, &"case", 0.95)
	t.parallel().tween_method(world.set_focus, 1.9, 0.95, 0.8)
	t.tween_callback(AudioManager.play_paper_rustle)
	t.tween_method(world.set_case, 0.0, 1.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.3)
	t.tween_callback(_next_line.bind(0))


func _show_note() -> void:
	step = &"NOTE"
	_say("", "")
	var t: Tween = _new_story()
	t.tween_callback(AudioManager.play_paper_rustle)
	_look(t, &"note", 0.95)
	t.parallel().tween_method(world.set_note, 0.0, 1.0, 0.70).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.25)
	t.tween_interval(0.2)
	t.tween_callback(_next_line.bind(0))


## The note lies next to the pen.
func _think_of_the_pen() -> void:
	_say("", "")
	var t: Tween = _new_story()
	t.tween_interval(0.2)
	thought.write_on(t, tr("MORNING_THOUGHT_VICTOR"))
	t.tween_interval(0.4)
	t.tween_callback(_wait_for_press.bind("MORNING_NEXT", _look_up))


func _look_up() -> void:
	step = &"DOUBT"
	thought.clear()
	_say("", "")
	var t: Tween = _new_story()
	_look(t, &"leah_near", 1.1)
	t.parallel().tween_method(world.set_focus, 0.95, 1.5, 0.9)
	t.tween_callback(_next_line.bind(0))


func _take_book() -> void:
	step = &"BOOK"
	_say("", "")
	var t: Tween = _new_story()
	_look(t, &"book", 0.85)
	t.parallel().tween_method(world.set_focus, 1.9, 0.95, 0.7)
	t.tween_callback(AudioManager.play_paper_rustle)
	t.tween_method(world.set_book, 0.0, 1.0, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.5)
	t.tween_callback(_wait_for_press.bind("MORNING_LEAVE", _leave))


func _leave() -> void:
	step = &"GO"
	var t: Tween = _new_story()
	t.tween_property(_black, "color:a", 1.0, 0.55)
	t.parallel().tween_callback(AudioManager.play_door_unlock).set_delay(0.35)
	t.tween_interval(0.55)
	t.tween_callback(func() -> void: finished.emit())


# --- words on the screen -----------------------------------------------------------------------------------

func _say(who: String, what: String) -> void:
	_name.text = who
	_text.text = what
	_said = what if what != "" else _said


func _show_time(time: String) -> void:
	_when.text = tr("MORNING_WHEN").replace("{time}", time)
	_place_slips()


## Typed by Leah, at the top of the picture. In the dark it stands in the middle.
func _tell(key: String) -> void:
	_top.visible = key != ""
	_top.modulate.a = 1.0
	if key != "":
		_top.text = tr(key)
		_place_slips()


func _ask_for(key: String) -> void:
	_ask.visible = key != ""
	if key != "":
		_ask.text = tr(key)
		_place_slips()


func _place_slips() -> void:
	_ask.put_at(Vector2(size.x * 0.5, size.y - 78.0))
	_when.position = Vector2(48.0, 48.0)
	_top.put_at(Vector2(size.x * 0.5, size.y * 0.5 if _black.color.a > 0.9 else 76.0))
	_answers[0].put_at(Vector2(size.x * 0.5 - 170.0, size.y - 78.0))
	_answers[1].put_at(Vector2(size.x * 0.5 + 170.0, size.y - 78.0))


# --- the player's hand -------------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _can_answer:
			for is_true: bool in [true, false]:
				if answer_rect(is_true).has_point((event as InputEventMouseButton).global_position):
					_answer(is_true)
		else:
			_press()


func _unhandled_input(event: InputEvent) -> void:
	if ScreenStack.top_screen() != self:
		return
	var key := event as InputEventKey
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_press()
	elif key != null and key.pressed and not key.echo and key.keycode in [KEY_1, KEY_KP_1, KEY_2, KEY_KP_2]:
		get_viewport().set_input_as_handled()
		_answer(key.keycode in [KEY_1, KEY_KP_1])


func _process(delta: float) -> void:
	if world == null:
		return
	var is_open: bool = ScreenStack.top_screen() == self
	_stop_or_go(is_open)
	_shade.visible = _text.text != "" or thought.text != ""
	if is_open and step == &"RING":
		_ring_in -= delta
		if _ring_in <= 0.0:
			_ring_in = RING_EVERY
			AudioManager.play_phone_ring()


## While the menu lies over the scene, everything waits.
func _stop_or_go(is_open: bool) -> void:
	if (world.process_mode == Node.PROCESS_MODE_DISABLED) == not is_open:
		return
	world.process_mode = Node.PROCESS_MODE_INHERIT if is_open else Node.PROCESS_MODE_DISABLED
	if _story != null and _story.is_valid():
		if is_open:
			_story.play()
		else:
			_story.pause()
			AudioManager.set_loop(&"pen", 0.0)
