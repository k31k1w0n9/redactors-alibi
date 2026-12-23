extends Node

signal stack_changed(modal_open: bool)

var _stack: Array[Control] = []


func push_screen(screen: Control) -> void:
	if screen == null:
		return
	if not _stack.is_empty():
		var prev: Control = _stack[_stack.size() - 1]
		if is_instance_valid(prev):
			_set_modal_active(prev, false)
	if _stack.has(screen):
		_stack.erase(screen)
	_stack.append(screen)
	screen.visible = true
	_set_modal_active(screen, true)
	_focus_screen(screen)
	stack_changed.emit(true)


func pop_screen() -> Control:
	if _stack.is_empty():
		return null
	var popped: Control = _stack.pop_back()
	if is_instance_valid(popped):
		_set_modal_active(popped, false)
		popped.visible = false
	if not _stack.is_empty():
		var next_top: Control = _stack[_stack.size() - 1]
		if is_instance_valid(next_top):
			_set_modal_active(next_top, true)
			_focus_screen(next_top)
	stack_changed.emit(not _stack.is_empty())
	return popped


func clear_all() -> void:
	while not _stack.is_empty():
		var popped: Control = _stack.pop_back()
		if is_instance_valid(popped):
			_set_modal_active(popped, false)
			popped.visible = false
	stack_changed.emit(false)


func is_modal_open() -> bool:
	return not _stack.is_empty()


func top_screen() -> Control:
	if _stack.is_empty():
		return null
	return _stack[_stack.size() - 1]


func _set_modal_active(ctrl: Control, active: bool) -> void:
	if active:
		ctrl.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		ctrl.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	else:
		ctrl.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		ctrl.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED


func _focus_screen(ctrl: Control) -> void:
	if ctrl.has_method("focus_primary"):
		ctrl.call("focus_primary")
		return
	var first_focusable: Control = _find_focusable(ctrl)
	if first_focusable != null:
		first_focusable.grab_focus()


func _find_focusable(node: Node) -> Control:
	if node is Control:
		var ctrl := node as Control
		if ctrl.visible and ctrl.focus_mode == Control.FOCUS_ALL and not (ctrl is BaseButton and (ctrl as BaseButton).disabled):
			return ctrl
	for child: Node in node.get_children():
		var found: Control = _find_focusable(child)
		if found != null:
			return found
	return null
