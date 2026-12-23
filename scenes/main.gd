extends Node

@onready var _office: Office304Builder = $World3D/Office304Builder
@onready var _player: PlayerController = $World3D/PlayerController
@onready var _bay: InterrogationBay3D = $World3D/InterrogationBay3D
@onready var _hud: HUDController = $HUDLayer/HUDController
@onready var _interrogation_hud: InterrogationHUD = $HUDLayer/InterrogationHUD
@onready var _inspect_modal: ClueInspectModal = $HUDLayer/ClueInspectModal
@onready var _board_modal: DeductionBoardModal = $HUDLayer/DeductionBoardModal
@onready var _ledger_modal: PrivateLedgerModal = $HUDLayer/PrivateLedgerModal
@onready var _terminal_modal: AuditTerminalModal = $HUDLayer/AuditTerminalModal
@onready var _breach_pane: ColorRect = $BreachGlassLayer/BreachGlassPane

var _in_interrogation: bool = false
var _breach_active: bool = false
var _breach_tween: Tween


func _ready() -> void:
	_player.aimed_clue_changed.connect(_on_aimed_clue_changed)
	_player.clue_interacted.connect(_on_clue_interacted)
	_hud.action_requested.connect(_on_hud_action)
	_interrogation_hud.exit_requested.connect(_exit_interrogation)
	_interrogation_hud.encounter_requested.connect(_enter_interrogation)
	_ledger_modal.report_filed.connect(_on_report_filed)

	CaseState.glass_state_changed.connect(_on_glass_state_changed)
	CaseState.optical_clarity_changed.connect(_on_optical_clarity_changed)
	ScreenStack.stack_changed.connect(_on_stack_changed)

	_on_optical_clarity_changed(CaseState.optical_clarity)
	_player.camera.current = true
	_capture_mouse_if_windowed(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if ScreenStack.is_modal_open():
			ScreenStack.pop_screen()
		elif _in_interrogation:
			_exit_interrogation()
		else:
			_capture_mouse_if_windowed(Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED)
	elif event.is_action_pressed("toggle_board"):
		_toggle_modal(_board_modal)
	elif event.is_action_pressed("toggle_ledger"):
		_toggle_modal(_ledger_modal)
	elif event.is_action_pressed("toggle_terminal"):
		_toggle_modal(_terminal_modal)
	elif event.is_action_pressed("toggle_interrogation"):
		if _in_interrogation:
			_exit_interrogation()
		else:
			_enter_interrogation(&"marsh")
	elif event.is_action_pressed("toggle_breach_preview"):
		_toggle_breach_preview()
	elif event is InputEventMouseButton and event.pressed and not _in_interrogation and not ScreenStack.is_modal_open():
		_capture_mouse_if_windowed(true)


func _on_hud_action(action_name: StringName) -> void:
	match action_name:
		&"board":
			_toggle_modal(_board_modal)
		&"ledger":
			_toggle_modal(_ledger_modal)
		&"terminal":
			_toggle_modal(_terminal_modal)
		&"interrogation":
			if _in_interrogation:
				_exit_interrogation()
			else:
				_enter_interrogation(&"marsh")
		&"breach":
			_toggle_breach_preview()


func _toggle_modal(modal: Control) -> void:
	if ScreenStack.top_screen() == modal:
		ScreenStack.pop_screen()
	else:
		ScreenStack.push_screen(modal)


func _on_stack_changed(modal_open: bool) -> void:
	_player.is_active = not modal_open and not _in_interrogation
	if modal_open or _in_interrogation:
		_capture_mouse_if_windowed(false)
	else:
		_capture_mouse_if_windowed(true)


func _on_aimed_clue_changed(clue_id: StringName, prompt_key: StringName) -> void:
	if not _in_interrogation:
		_hud.set_inspect_prompt(clue_id, prompt_key)


func _on_clue_interacted(clue_id: StringName) -> void:
	var clue: ClueResource = Case1Database.get_clue_by_id(clue_id)
	if clue == null:
		return
	CaseState.discover_clue(clue_id)
	_inspect_modal.show_clue(clue)
	ScreenStack.push_screen(_inspect_modal)


func _enter_interrogation(encounter_id: StringName) -> void:
	ScreenStack.clear_all()
	_in_interrogation = true
	_player.is_active = false
	_bay.set_suspect(&"reyes" if encounter_id == &"reyes" else &"marsh")
	_bay.bay_camera.current = true
	var title: String = "GLASS BAY — TOMAS REYES" if encounter_id == &"reyes" else ("THU 08:05 — OVERNIGHT LEAK AMBUSH" if encounter_id == &"ambush" else "GLASS BAY — CORINNE MARSH")
	_hud.set_mode(true, title)
	_interrogation_hud.start_encounter(encounter_id)
	_capture_mouse_if_windowed(false)


func _exit_interrogation() -> void:
	_in_interrogation = false
	_interrogation_hud.visible = false
	_player.camera.current = true
	_player.is_active = not ScreenStack.is_modal_open()
	_hud.set_mode(false, "OFFICE 304 — DISTRICT 4 ANNEX")
	if not ScreenStack.is_modal_open():
		_capture_mouse_if_windowed(true)


func _on_report_filed() -> void:
	ScreenStack.clear_all()
	_enter_interrogation(&"ambush")


func _on_glass_state_changed(_suspect_id: StringName, state: StringName) -> void:
	_bay.set_glass_state(state)


func _on_optical_clarity_changed(clarity: float) -> void:
	_office.set_optical_clarity(clarity)
	_bay.set_optical_clarity(clarity)
	var mat := _breach_pane.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("optical_clarity", clarity)


func _toggle_breach_preview() -> void:
	_breach_active = not _breach_active
	_breach_pane.visible = true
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
