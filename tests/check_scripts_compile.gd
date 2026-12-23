extends SceneTree

var _checked: int = 0
var _failed: int = 0


func _initialize() -> void:
	_scan_dir("res://")
	print("check_scripts_compile: checked=%d failed=%d" % [_checked, _failed])
	quit(1 if _failed > 0 or _checked == 0 else 0)


func _scan_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not fname.begins_with("."):
			var full: String = path.path_join(fname)
			if dir.current_is_dir():
				if fname != ".godot":
					_scan_dir(full)
			elif fname.ends_with(".gd"):
				_checked += 1
				var script := load(full) as GDScript
				if script == null:
					printerr("BROKEN SCRIPT (load null): %s" % full)
					_failed += 1
				else:
					# Verify script compiled without parse errors
					var source_check: Error = OK
					if not script.can_instantiate() and script.get_script_method_list().is_empty():
						source_check = FAILED
					if source_check != OK:
						printerr("BROKEN SCRIPT (compile failed): %s" % full)
						_failed += 1
					else:
						print("  OK: %s" % full)
		fname = dir.get_next()
	dir.list_dir_end()
