extends SceneTree

var _checked: int = 0
var _failed: int = 0


func _initialize() -> void:
	_scan_dir("res://fx")
	print("compile_shaders: checked=%d failed=%d" % [_checked, _failed])
	quit(1 if _failed > 0 or _checked == 0 else 0)


func _scan_dir(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		printerr("Missing dir: %s" % path)
		_failed += 1
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not fname.begins_with(".") and fname.ends_with(".gdshader"):
			var full: String = path.path_join(fname)
			_checked += 1
			var shader := load(full) as Shader
			if shader == null:
				printerr("SHADER ERROR (load null): %s" % full)
				_failed += 1
			else:
				var uniforms: Array = shader.get_shader_uniform_list()
				if uniforms.is_empty():
					printerr("SHADER ERROR (empty uniform list / compile fail): %s" % full)
					_failed += 1
				else:
					print("  OK: %s (%d uniforms)" % [full, uniforms.size()])
		fname = dir.get_next()
	dir.list_dir_end()
