extends Node

@onready var _office: Office304Builder = $World3D/Office304Builder
@onready var _player: PlayerController = $World3D/PlayerController
@onready var _bay: InterrogationBay3D = $World3D/InterrogationBay3D
@onready var _redaction_desk: RedactionDesk = $World3D/RedactionDesk3D
@onready var _hud: HUDController = $HUDLayer/HUDController
@onready var _interrogation_hud: InterrogationHUD = $HUDLayer/InterrogationHUD
@onready var _redaction_hud: RedactionDeskHUD = $HUDLayer/RedactionDeskHUD
@onready var _inspect_modal: ClueInspectModal = $HUDLayer/ClueInspectModal
@onready var _board_modal: DeductionBoardModal = $HUDLayer/DeductionBoardModal
@onready var _ledger_modal: PrivateLedgerModal = $HUDLayer/PrivateLedgerModal
@onready var _overnight_modal: OvernightSequenceModal = $HUDLayer/OvernightSequenceModal
@onready var _pause_modal: PauseMenuModal = $HUDLayer/PauseMenuModal
@onready var _breach_layer: CanvasLayer = $BreachGlassLayer
@onready var _breach_pane: ColorRect = $BreachGlassLayer/BreachGlassPane
@onready var _hud_layer: CanvasLayer = $HUDLayer

const HUD_LAYER: int = 2
const AT_THE_DESK: float = 0.75             # metres from the edge of Victor's desk

var _in_interrogation: bool = false
var _in_redaction: bool = false
var _breach_active: bool = false
var _breach_tween: Tween
var _title: TitleScreen = null # only alive on the title page
var _first_minute: FirstMinute = null # only alive at the start of a new game
var _morning: MorningDesk = null # only alive between the first minute and Office 304
var _club: ClubVisit = null # only alive while you are in the Civic Club
var _home := Transform3D.IDENTITY            # where you stood in City Hall before the club
var _key_tips: KeyTips
var _thought: HandLine                       # what Hale thinks, in the office
var _thinking: Tween
var _people: PeopleBoard
var _after_people: Callable = Callable()     # what goes on when the board with somebody new is closed


func _ready() -> void:
	_player.aimed_clue_changed.connect(_on_aimed_clue_changed)
	_player.clue_interacted.connect(_on_clue_interacted)
	_hud.action_requested.connect(_on_hud_action)

	_interrogation_hud.exit_requested.connect(_leave_interrogation)
	_interrogation_hud.line_spoken.connect(_bay.person_says)
	_interrogation_hud.encounter_requested.connect(_enter_interrogation)
	_interrogation_hud.ledger_requested.connect(_on_bay_open_ledger)
	_interrogation_hud.case2_requested.connect(_start_case2_flow)
	_interrogation_hud.ending_requested.connect(_play_case2_ending)
	_interrogation_hud.case3_breach_requested.connect(_on_case3_breach_triggered)

	_redaction_hud.exit_requested.connect(_exit_redaction_desk)
	_redaction_hud.open_ledger_requested.connect(func() -> void: ScreenStack.push_screen(_ledger_modal))
	_redaction_hud.open_clues_requested.connect(_toggle_tab.bind(PrivateLedgerModal.CLUES))
	_redaction_hud.desk_visual_changed.connect(_on_redaction_visual_changed)
	_redaction_hud.report_forged.connect(_on_case2_report_forged)

	_ledger_modal.report_filed.connect(_on_report_filed)
	_ledger_modal.open_redaction_requested.connect(_on_ledger_open_redaction)
	_ledger_modal.zoom_wanted.connect(_look_closer)
	_ledger_modal.person_zoom_wanted.connect(_look_closer_at_person)
	_board_modal.zoom_wanted.connect(_look_closer)
	_interrogation_hud.zoom_wanted.connect(_look_closer)
	_overnight_modal.sequence_finished.connect(_on_overnight_sequence_finished)

	_pause_modal.case1_restart_requested.connect(_restart_case1_flow)
	_pause_modal.case2_start_requested.connect(_start_case2_flow)
	_pause_modal.state_loaded.connect(_on_state_loaded)
	_pause_modal.title_requested.connect(_leave_to_title)

	CaseState.glass_state_changed.connect(_on_glass_state_changed)
	CaseState.optical_clarity_changed.connect(_on_optical_clarity_changed)
	ScreenStack.stack_changed.connect(_on_stack_changed)

	_on_optical_clarity_changed(CaseState.optical_clarity)
	_player.camera.current = true
	_key_tips = KeyTips.new()
	_key_tips.name = "KeyTips"
	_hud_layer.add_child(_key_tips)
	_hud_layer.move_child(_key_tips, _pause_modal.get_index()) # over the book and the board, under the menu
	_key_tips.setup(_player, _hud, _ledger_modal, _board_modal)
	_thought = HandLine.new()
	_thought.name = "Thought"
	_thought.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_thought.offset_top = -270.0
	_thought.offset_bottom = -150.0
	_thought.shade = 0.8
	_hud_layer.add_child(_thought)
	_hud_layer.move_child(_thought, _hud.get_index() + 1)
	_people = PeopleBoard.new()
	_people.name = "PeopleBoard"
	_hud_layer.add_child(_people)
	_hud_layer.move_child(_people, _pause_modal.get_index())
	_people.closed.connect(_on_people_closed)
	var way := ClubWay.new() # the map of the house on the wall also shows the way to the club
	way.position = Office304Builder.MAP_AT
	way.rotation_degrees.y = -90.0
	_office.add_child(way)
	show_title()


func _process(_delta: float) -> void:
	_think_at_victors_desk()
	if _club != null and _club.is_inside():
		_hud.show_place(_club.place_name())
	elif not _in_interrogation and not _in_redaction:
		_hud.show_place(_office.place_name(_player.global_position))


## [Tab] also means "next button" for Godot, so the notes key is handled before the buttons see it.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_ledger") and not _story_is_open() and _title == null and not _is_intro_open() and not _club_is_busy():
		if not ScreenStack.is_modal_open() or ScreenStack.top_screen() in [_ledger_modal, _board_modal]:
			_toggle_modal(_ledger_modal)
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _title != null and ScreenStack.top_screen() == _title:
		return # it has its own keys
	if _first_minute != null and ScreenStack.top_screen() == _first_minute:
		if event.is_action_pressed("ui_cancel"):
			if _first_minute.can_skip:
				_first_minute.skip()
			else:
				ScreenStack.push_screen(_pause_modal)
		return
	if _morning != null and ScreenStack.top_screen() == _morning:
		if event.is_action_pressed("ui_cancel"):
			if _morning.can_skip:
				_morning.skip()
			else:
				ScreenStack.push_screen(_pause_modal)
		return
	if _is_somebody_new():
		if event.is_action_pressed("ui_cancel"):
			ScreenStack.pop_screen()
		return
	if _club_is_busy():
		if event.is_action_pressed("ui_cancel"):
			ScreenStack.push_screen(_pause_modal)
		return
	if _story_is_open():
		if event.is_action_pressed("ui_cancel"):
			_overnight_modal.skip()
		return
	if event.is_action_pressed("ui_cancel"):
		if ScreenStack.is_modal_open():
			ScreenStack.pop_screen()
		elif _in_redaction:
			_exit_redaction_desk()
		elif _in_interrogation:
			_leave_interrogation()
		else:
			ScreenStack.push_screen(_pause_modal)
	elif event.is_action_pressed("toggle_board"):
		_toggle_modal(_board_modal)
	elif event.is_action_pressed("toggle_ledger"):
		_toggle_modal(_ledger_modal)
	elif event.is_action_pressed("toggle_terminal"):
		_toggle_tab(PrivateLedgerModal.CLUES)
	elif event.is_action_pressed("toggle_people"):
		_toggle_tab(PrivateLedgerModal.PEOPLE)
	elif event.is_action_pressed("toggle_interrogation"):
		if _in_interrogation:
			_leave_interrogation()
		else:
			_enter_default_interrogation()
	elif event.is_action_pressed("toggle_redaction"):
		if _in_redaction:
			_exit_redaction_desk()
		else:
			_try_enter_redaction_desk()
	elif event.is_action_pressed("toggle_breach_preview"):
		_set_breach_active(not _breach_active)
	elif event is InputEventMouseButton and event.pressed and not _in_interrogation and not _in_redaction and not ScreenStack.is_modal_open():
		_capture_mouse_if_windowed(true)


func _on_hud_action(action_name: StringName) -> void:
	match action_name:
		&"board":
			_toggle_modal(_board_modal)
		&"ledger":
			_toggle_modal(_ledger_modal)
		&"interrogation":
			if _in_interrogation:
				_leave_interrogation()
			else:
				_enter_default_interrogation()
		&"redaction":
			if _in_redaction:
				_exit_redaction_desk()
			else:
				_try_enter_redaction_desk()


## Your desk at night, and the page with Start game.
func show_title() -> void:
	ScreenStack.clear_all()
	_set_breach_active(false)
	_exit_redaction_desk()
	_exit_interrogation()
	_title = TitleScreen.new()
	_title.name = "TitleScreen"
	_hud_layer.add_child(_title)
	_hud_layer.move_child(_title, _hud.get_index() + 1)
	_hud.visible = false
	_title.begin($World3D)
	_title.start_requested.connect(start_new_game)
	_title.continue_requested.connect(_continue_saved_game)
	_title.quit_requested.connect(get_tree().quit)
	ScreenStack.push_screen(_title)


## From the menu in the game. What you did is saved first. The intro is not a game yet, so nothing is saved there.
func _leave_to_title() -> void:
	if not _is_intro_open():
		CaseState.save_to_disk()
	show_title()


func _continue_saved_game() -> void:
	var glass: float = CaseState.optical_clarity
	var keep_glass: bool = _title.settings.glass_was_set
	if not CaseState.load_from_disk():
		_title.say_broken()
		return
	if keep_glass:
		CaseState.set_optical_clarity(glass)
	_on_state_loaded()
	_open_eyes()


func _close_title() -> void:
	var title: TitleScreen = _title
	_title = null
	title.be_quiet()
	title.world.queue_free()
	title.queue_free()
	_hud.visible = true
	_player.camera.current = true


func _is_intro_open() -> bool:
	return _first_minute != null or _morning != null


# --- the Civic Club ----------------------------------------------------------------------------------------

## From the map in the hall: one black card, then you stand at the back door of the club.
func _go_to_club() -> void:
	_home = _player.global_transform
	_play_story(func() -> void: _overnight_modal.play(StoryBeats.to_the_club(), &"club", "Go in"))
	_club = ClubVisit.new()
	_club.name = "ClubVisit"
	_club.visible = false
	_hud_layer.add_child(_club)
	_hud_layer.move_child(_club, _hud.get_index() + 1)
	_club.build.call_deferred($World3D) # while you read the card
	_club.people_came.connect(func(ids: Array[StringName]) -> void: _introduce(ids, _club.go_on))
	_club.goal_changed.connect(func() -> void: _hud.set_own_goal(_club.goal()))
	_club.left.connect(func() -> void:
		ScreenStack.clear_all()
		_exit_interrogation()
		_open_eyes()
	)


func _enter_club() -> void:
	if _club == null:
		return
	_show_city_hall(false)
	_club.enter(_player)
	_hud.set_own_goal(_club.goal())


## You are back in City Hall, where you left it. Every way out of the club comes through here.
func _close_club() -> void:
	if _club == null:
		return
	var was_inside: bool = _club.is_inside()
	_club.close()
	_club = null
	_show_city_hall(true)
	_hud.set_own_goal("")
	_hud.visible = true
	if was_inside:
		_player.global_transform = _home
		_player.velocity = Vector3.ZERO


## Nobody sees City Hall from the club, so it is not drawn. The key lines belong to Office 304.
func _show_city_hall(is_shown: bool) -> void:
	_office.visible = is_shown
	_bay.visible = is_shown
	_redaction_desk.visible = is_shown
	_key_tips.visible = is_shown
	_key_tips.process_mode = Node.PROCESS_MODE_INHERIT if is_shown else Node.PROCESS_MODE_DISABLED
	_hud.cover_prompt(false)


## Somebody talks, or you fence: only [Esc] works then.
func _club_is_busy() -> bool:
	return _club != null and ScreenStack.top_screen() == _club


## Throws away what you did, and starts from the first page.
func start_new_game() -> void:
	ScreenStack.clear_all()
	_set_breach_active(false)
	CaseState.reset_case()
	_exit_redaction_desk()
	_exit_interrogation()
	_start_first_minute()


## A new game starts with a page and a pen. It is built now and gone before Case 1 starts.
func _start_first_minute() -> void:
	_first_minute = FirstMinute.new()
	_first_minute.name = "FirstMinute"
	_hud_layer.add_child(_first_minute)
	_hud_layer.move_child(_first_minute, _hud.get_index() + 1)
	_hud.visible = false
	_first_minute.begin($World3D, CaseState.has_seen_first_minute())
	_first_minute.finished.connect(_on_first_minute_finished)
	ScreenStack.push_screen(_first_minute)


func _on_first_minute_finished() -> void:
	CaseState.remember_first_minute()
	ScreenStack.clear_all()
	_start_morning(true)


## Your own desk: what your job is, and why Victor. Then Office 304. "after_pen": you come from the first minute.
func _start_morning(after_pen: bool) -> void:
	_morning = MorningDesk.new()
	_morning.name = "MorningDesk"
	_hud_layer.add_child(_morning)
	_hud_layer.move_child(_morning, _hud.get_index() + 1)
	_hud.visible = false
	_morning.begin($World3D, CaseState.has_seen_morning(), after_pen)
	_morning.finished.connect(_on_morning_finished)
	_morning.people_came.connect(func(ids: Array[StringName]) -> void: _introduce(ids, _morning.go_on))
	ScreenStack.push_screen(_morning)


func _on_morning_finished() -> void:
	CaseState.remember_morning()
	CaseState.meet_everybody_from_the_desk()
	ScreenStack.clear_all()
	_exit_interrogation()
	_open_eyes()


func _close_morning() -> void:
	var morning: MorningDesk = _morning
	_morning = null
	morning.world.queue_free()
	morning.queue_free()
	_hud.visible = true
	_player.camera.current = true


## The office comes out of the dark.
func _open_eyes() -> void:
	var black := ColorRect.new()
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.0, 0.0, 0.0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(black)
	var t: Tween = black.create_tween()
	t.tween_interval(0.15)
	t.tween_property(black, "color:a", 0.0, 0.9)
	t.tween_callback(black.queue_free)


func _close_first_minute() -> void:
	var minute: FirstMinute = _first_minute
	_first_minute = null
	minute.world.queue_free()
	minute.queue_free()
	_hud.visible = true
	_player.camera.current = true


func _story_is_open() -> bool:
	return ScreenStack.top_screen() == _overnight_modal


func _play_story(start: Callable) -> void:
	ScreenStack.clear_all()
	ScreenStack.push_screen(_overnight_modal)
	start.call()


func _toggle_modal(modal: Control) -> void:
	if ScreenStack.top_screen() == modal:
		ScreenStack.pop_screen()
	else:
		_open_on_top(modal)


func _open_on_top(modal: Control) -> void:
	modal.get_parent().move_child(modal, _overnight_modal.get_index() - (1 if modal.get_index() < _overnight_modal.get_index() else 0)) # over the board or the book, under story and menu
	ScreenStack.push_screen(modal)


## [T] and [P]: opens the case book at this tab, turns to it, or closes the book if it is open there.
func _toggle_tab(tab: int) -> void:
	if ScreenStack.top_screen() != _ledger_modal:
		_ledger_modal.show_page(tab)
		_open_on_top(_ledger_modal)
	elif _ledger_modal.open_page() != tab:
		_ledger_modal.show_page(tab, true)
	else:
		ScreenStack.pop_screen()


## A right click on a photo: the same clue or person from close up.
func _look_closer(clue_id: StringName) -> void:
	var clue: ClueResource = Case2Database.get_clue_by_id(clue_id) if CaseState.active_case == 2 else Case1Database.get_clue_by_id(clue_id)
	if clue != null:
		_inspect_modal.show_clue(clue)
		_open_on_top(_inspect_modal)


func _look_closer_at_person(id: StringName) -> void:
	_inspect_modal.show_person(id)
	_open_on_top(_inspect_modal)


## Somebody new: everything waits, the board shows who it is, then "then" goes on.
func _introduce(ids: Array[StringName], then: Callable) -> void:
	_after_people = then
	_people.introduce(ids)
	ScreenStack.push_screen(_people)


func _is_somebody_new() -> bool:
	return ScreenStack.top_screen() == _people and not _people.newcomers().is_empty()


## Later in this frame, because the screens are still changing. If the whole scene is gone too, nothing goes on.
func _on_people_closed() -> void:
	var then: Callable = _after_people
	_after_people = Callable()
	if then.is_valid():
		(func() -> void:
			if then.is_valid():
				then.call()
		).call_deferred()


func _on_stack_changed(modal_open: bool) -> void:
	if modal_open and _thought.text != "":
		_thinking.kill()
		_thought.clear()
	if _title != null and not modal_open:
		_close_title()
	if _first_minute != null and not modal_open:
		_close_first_minute()
	if _morning != null and not modal_open:
		_close_morning()
	_player.is_active = (not modal_open) and (not _in_interrogation) and (not _in_redaction)
	if _club != null:
		_hud.visible = not _club_is_busy()
	if _club_is_busy():
		_capture_mouse_if_windowed(true) # everything in the club goes on with [E] or a click, and the bout needs the mouse
	elif modal_open or _in_interrogation or _in_redaction:
		_capture_mouse_if_windowed(false)
	else:
		_capture_mouse_if_windowed(true)


func _on_aimed_clue_changed(clue_id: StringName, prompt_key: StringName) -> void:
	if not _in_interrogation and not _in_redaction:
		_hud.set_inspect_prompt(clue_id, prompt_key)


func _on_clue_interacted(clue_id: StringName) -> void:
	if _club != null:
		_club.use(clue_id)
		return
	if clue_id == ClubWay.ID:
		_go_to_club()
		return
	if clue_id in KeyTips.NO_CLUES:
		_think(tr("%s_THOUGHT" % clue_id))
		return
	var clue: ClueResource = Case1Database.get_clue_by_id(clue_id)
	if clue == null:
		return
	CaseState.discover_clue(clue_id)
	_look_closer(clue_id)


## Hale's own words for a moment, in handwriting. Nothing is picked up.
## What you just did comes first: it takes the place of the thought before.
func _think(words: String, stays: float = 1.6, when_written: Callable = Callable()) -> void:
	if _thought.text == words:
		return
	if _thought.text != "":
		_thinking.kill()
		_thought.clear()
	_thinking = create_tween()
	_thought.write_on(_thinking, words)
	if when_written.is_valid():
		_thinking.tween_callback(when_written)
	_thinking.tween_interval(stays)
	_thinking.tween_property(_thought, "modulate:a", 0.0, 0.5)
	_thinking.tween_callback(_thought.clear)


## The most important rule of the pen, once in a game: when you stand at Victor's desk for the first time.
## If you open something while Hale still writes, it comes again the next time.
func _think_at_victors_desk() -> void:
	if CaseState.active_case != 1 or _club != null or not _player.is_active or ScreenStack.is_modal_open() or (_thinking != null and _thinking.is_valid()) or CaseState.get_flag_bool(&"thought_at_victors_desk"):
		return
	if _office.way_to_the_desk(_player.global_position) > AT_THE_DESK:
		return
	_think(tr("DESK_THOUGHT"), 2.4, CaseState.set_flag.bind(&"thought_at_victors_desk", true))


func _enter_default_interrogation() -> void:
	if CaseState.active_case == 2:
		if CaseState.get_flag_bool(&"case2_report_forged"):
			_enter_interrogation(&"case2_trap")
		else:
			CaseState.post_toast("Send your false report first.", true)
			_enter_redaction_desk()
		return
	if CaseState.get_flag_bool(&"case1_report_filed") and not CaseState.get_flag_bool(&"case1_leak_exposed"):
		_enter_interrogation(&"ambush")
	elif not CaseState.has_clue(&"T-01"):
		_enter_interrogation(&"reyes")
	elif CaseState.needs_club():
		if _club == null:
			CaseState.post_toast(tr("CLUB_NOT_HERE"))
	else:
		_enter_interrogation(&"marsh")


func _enter_interrogation(encounter_id: StringName) -> void:
	ScreenStack.clear_all()
	_close_club()
	_in_redaction = false
	_redaction_hud.visible = false
	_in_interrogation = true
	_player.is_active = false
	_bay.set_suspect(&"reyes" if encounter_id == &"reyes" else &"marsh")
	_bay.open_marshs_safe(encounter_id in [&"ambush", &"case2_trap"]) # Thursday and Friday
	_bay.bay_camera.current = true
	var title: String = "WEDNESDAY — CORINNE STERLING"
	match encounter_id:
		&"reyes":
			title = "WEDNESDAY — TOMAS REYES"
		&"ambush":
			title = "THURSDAY 08:05 — CORINNE STERLING"
		&"case2_trap":
			title = "FRIDAY 08:10 — CORINNE STERLING"
	_hud.set_mode(true, title, false)
	if encounter_id == &"reyes" and not CaseState.has_met(&"reyes"):
		_interrogation_hud.visible = false
		_introduce([&"reyes"] as Array[StringName], _start_talk.bind(encounter_id))
	else:
		_start_talk(encounter_id)


func _start_talk(encounter_id: StringName) -> void:
	if not _in_interrogation or ScreenStack.is_modal_open():
		return
	_interrogation_hud.start_encounter(encounter_id)
	_capture_mouse_if_windowed(false)


## The player leaves the talk. Once Sterling is caught, the ending comes first, but only one time.
func _leave_interrogation() -> void:
	if CaseState.active_case == 2 and CaseState.get_flag_bool(&"case2_trap_sprung") and not CaseState.get_flag_bool(&"case2_ending_seen"):
		_play_case2_ending()
	else:
		_exit_interrogation()


func _play_case2_ending() -> void:
	CaseState.set_flag(&"case2_ending_seen", true)
	_play_story(_overnight_modal.play_case2_ending)


func _exit_interrogation() -> void:
	_close_club()
	_in_interrogation = false
	_interrogation_hud.visible = false
	_set_breach_active(false)
	_player.camera.current = true
	_player.is_active = not ScreenStack.is_modal_open()
	_hud.set_mode(false, _office.place_name(_player.global_position), false)
	if not ScreenStack.is_modal_open():
		_capture_mouse_if_windowed(true)


func _on_bay_open_ledger() -> void:
	_exit_interrogation()
	_ledger_modal.show_page(_ledger_modal.first_open_question())
	ScreenStack.push_screen(_ledger_modal)


func _try_enter_redaction_desk() -> void:
	if CaseState.active_case == 1:
		if CaseState.get_flag_bool(&"case1_leak_exposed"):
			_start_case2_flow()
		return
	_enter_redaction_desk()


func _enter_redaction_desk() -> void:
	ScreenStack.clear_all()
	_close_club()
	_in_interrogation = false
	_interrogation_hud.visible = false
	_in_redaction = true
	_player.is_active = false
	_redaction_desk.camera.current = true
	_hud.set_mode(false, "REDACTION DESK", true)
	_redaction_hud.open_desk()
	_capture_mouse_if_windowed(false)


func _exit_redaction_desk() -> void:
	_in_redaction = false
	_redaction_hud.visible = false
	_player.camera.current = true
	_player.is_active = not ScreenStack.is_modal_open()
	_hud.set_mode(false, _office.place_name(_player.global_position), false)
	if not ScreenStack.is_modal_open():
		_capture_mouse_if_windowed(true)


func _on_redaction_visual_changed(lenses: Array[StringName], risk: float, truth_locked: bool) -> void:
	if _redaction_desk != null:
		_redaction_desk.apply_redaction_state(lenses, risk, truth_locked)


func _on_ledger_open_redaction() -> void:
	ScreenStack.clear_all()
	_enter_redaction_desk()


func _on_report_filed() -> void:
	_play_story(_overnight_modal.play_case1_overnight_leak)


func _on_case2_report_forged(bait_tags: Dictionary) -> void:
	_exit_redaction_desk()
	var lines: PackedStringArray = PackedStringArray()
	for field_id: Variant in bait_tags.keys():
		lines.append(tr(String(Case2Database.get_report_line_key(field_id, CaseState.get_redaction_mode(field_id)))))
	_play_story(_overnight_modal.play_case2_overnight_bait.bind(lines))


func _on_overnight_sequence_finished(target_encounter: StringName) -> void:
	match target_encounter:
		&"club":
			_enter_club()
		&"office", &"case2_end":
			_exit_interrogation()
		&"case2_desk":
			_enter_redaction_desk()
		_:
			_enter_interrogation(target_encounter)


func _start_case2_flow() -> void:
	ScreenStack.clear_all()
	_exit_interrogation()
	CaseState.start_case2()
	_play_story(_overnight_modal.play_case2_opening)


func _restart_case1_flow() -> void:
	ScreenStack.clear_all()
	_set_breach_active(false)
	CaseState.reset_case()
	_exit_redaction_desk()
	_exit_interrogation()
	_start_morning(false)


func _on_state_loaded() -> void:
	ScreenStack.clear_all()
	_set_breach_active(false)
	if CaseState.active_case == 2:
		_enter_redaction_desk()
	else:
		_exit_redaction_desk()
		_exit_interrogation()
	CaseState.post_toast("Saved game loaded.")


## The glass slides over the whole screen, then the talk comes in front of it so the last lines can be read.
func _on_case3_breach_triggered() -> void:
	_set_breach_active(true)
	_breach_tween.chain().tween_callback(func() -> void: _hud_layer.layer = _breach_layer.layer + 1)


func _on_glass_state_changed(_suspect_id: StringName, state: StringName) -> void:
	_bay.set_glass_state(state)


func _on_optical_clarity_changed(clarity: float) -> void:
	_office.set_optical_clarity(clarity)
	_bay.set_optical_clarity(clarity)
	if _redaction_desk != null:
		_redaction_desk.set_optical_clarity(clarity)
	var mat := _breach_pane.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("optical_clarity", clarity)


func _set_breach_active(active: bool) -> void:
	if _breach_active == active and _breach_pane.visible == active:
		return
	_breach_active = active
	_breach_pane.visible = true
	_hud_layer.layer = HUD_LAYER
	var mat := _breach_pane.material as ShaderMaterial
	if _breach_tween != null and _breach_tween.is_valid():
		_breach_tween.kill()
	_breach_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var target_left: float = 0.0 if _breach_active else 1920.0
	var target_crack: float = 0.85 if _breach_active else 0.0
	_breach_tween.tween_property(_breach_pane, "position:x", target_left, 0.42)
	if mat != null:
		_breach_tween.tween_method(
			func(v: float) -> void: mat.set_shader_parameter("crack_amount", v),
			float(mat.get_shader_parameter("crack_amount")) if mat.get_shader_parameter("crack_amount") != null else 0.0,
			target_crack,
			0.38
		)
	if not _breach_active:
		_breach_tween.chain().tween_callback(func() -> void: _breach_pane.visible = false)


func _capture_mouse_if_windowed(capture: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE)
