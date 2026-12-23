extends SceneTree

var _errors: Array[String] = []
const SIZES: Array[Vector2i] = [
	Vector2i(1920, 1080),
	Vector2i(2560, 1080),
	Vector2i(1440, 1080),
]


func _initialize() -> void:
	await process_frame
	for sz: Vector2i in SIZES:
		await _sweep_viewport(sz)
	await _test_screen_stack_focus_trap()

	if _errors.is_empty():
		print("test_ui_layout: ALL CHECKS PASSED (%d resolutions + focus trap)" % SIZES.size())
		quit(0)
	else:
		for e: String in _errors:
			printerr("FAIL: %s" % e)
		print("test_ui_layout: %d FAILURE(S)" % _errors.size())
		quit(1)


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_errors.append(msg)


func _load_ui(path: String) -> Control:
	var script := load(path) as GDScript
	if script == null:
		_errors.append("Failed to load UI script: %s" % path)
		return null
	var inst: Object = script.new()
	if inst == null or not (inst is Control):
		_errors.append("Failed to instantiate Control from: %s" % path)
		return null
	return inst as Control


func _sweep_viewport(sz: Vector2i) -> void:
	var vp := SubViewport.new()
	vp.size = sz
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)

	var bounds := Rect2(Vector2.ZERO, Vector2(sz))
	var hud: Control = _load_ui("res://scenes/ui/hud_controller.gd")
	var ledger: Control = _load_ui("res://scenes/ui/private_ledger_modal.gd")
	var terminal: Control = _load_ui("res://scenes/ui/audit_terminal_modal.gd")
	var board: Control = _load_ui("res://scenes/ui/deduction_board_modal.gd")
	var ihud: Control = _load_ui("res://scenes/ui/interrogation_hud.gd")
	var modals: Array[Control] = [ledger, terminal, board, ihud]

	if hud != null:
		vp.add_child(hud)
	for m: Control in modals:
		if m != null:
			vp.add_child(m)

	await process_frame
	await process_frame

	if hud != null:
		_assert(bounds.grow(2.0).encloses(hud.get_global_rect()), "HUD out of bounds at %s: %s" % [str(sz), str(hud.get_global_rect())])

	for m: Control in modals:
		if m == null:
			continue
		m.visible = true
		if m.has_method("start_encounter"):
			m.call("start_encounter", &"marsh")
		elif m.has_method("focus_primary"):
			m.call("focus_primary")
		await process_frame
		await process_frame
		_assert(bounds.grow(2.0).encloses(m.get_global_rect()), "Modal %s out of bounds at %s: %s" % [m.get_class(), str(sz), str(m.get_global_rect())])
		_assert(vp.gui_get_focus_owner() != null, "Focus owner null after opening %s at %s" % [m.get_script().resource_path, str(sz)])
		m.visible = false

	vp.queue_free()
	await process_frame
	print("  OK: viewport %dx%d bounds & focus verified" % [sz.x, sz.y])


func _test_screen_stack_focus_trap() -> void:
	var ss := root.get_node_or_null("ScreenStack")
	_assert(ss != null, "ScreenStack autoload missing")
	if ss == null:
		return
	ss.call("clear_all")

	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	root.add_child(vp)

	var a: Control = _load_ui("res://scenes/ui/private_ledger_modal.gd")
	var b: Control = _load_ui("res://scenes/ui/audit_terminal_modal.gd")
	if a == null or b == null:
		vp.queue_free()
		return
	vp.add_child(a)
	vp.add_child(b)
	await process_frame

	ss.call("push_screen", a)
	await process_frame
	_assert(a.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "Top modal A focus should be INHERITED")

	ss.call("push_screen", b)
	await process_frame
	_assert(a.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED, "Covered modal A focus should be DISABLED")
	_assert(b.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "Top modal B focus should be INHERITED")
	_assert(vp.gui_get_focus_owner() != null, "Focus owner null when modal B pushed")

	ss.call("pop_screen")
	await process_frame
	_assert(a.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "Restored modal A focus should be INHERITED")
	_assert(not b.visible, "Popped modal B should be hidden")

	ss.call("clear_all")
	vp.queue_free()
	await process_frame
	print("  OK: ScreenStack modal focus trap verified")
