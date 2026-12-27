extends Node

## Three helper keys for testing speed. They change no story, clue or existing control.
## F3: show or hide the speed numbers. F5: picture quality High / Low (remembered for next time). F11: full screen on / off (remembered too).

const SETTINGS_PATH: String = "user://picture_quality.cfg"
const KEY_SPEED: Key = KEY_F3
const KEY_QUALITY: Key = KEY_F5
const KEY_FULL_SCREEN: Key = KEY_F11

var low_quality: bool = false
var fine_picture: bool = false # a place that is drawn 1.5 times finer (the fencing club), so that no edge shows steps
var _panel: PanelContainer
var _label: Label
var _show_speed: bool = false
var _note_left: float = 0.0
var _refresh_left: float = 0.0
var _slowest: float = 0.0 # longest frame in the last few seconds
var _slowest_age: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_panel()
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		low_quality = bool(cfg.get_value("picture", "low", false))
		if bool(cfg.get_value("picture", "full_screen", false)):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if low_quality:
		_apply_quality.call_deferred()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_SPEED:
		_show_speed = not _show_speed
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), _show_speed)
		_refresh_left = 0.0
	elif key.keycode == KEY_QUALITY:
		set_low_quality(not low_quality)
	elif key.keycode == KEY_FULL_SCREEN:
		set_full_screen(not is_full_screen())
	else:
		return
	get_viewport().set_input_as_handled()


func set_low_quality(on: bool) -> void:
	low_quality = on
	_apply_quality()
	_note_left = 2.5
	_refresh_left = 0.0
	_remember("low", on)


## The club asks for this when you come in, and gives it back when you leave. Low quality never uses it.
func set_fine_picture(on: bool) -> void:
	fine_picture = on
	get_viewport().scaling_3d_scale = 1.5 if on and not low_quality else 1.0


func is_full_screen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func set_full_screen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	_remember("full_screen", on)


func _remember(key: String, value: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH) # keep what is already there
	cfg.set_value("picture", key, value)
	cfg.save(SETTINGS_PATH)


## High is exactly what project.godot asks for. Low turns off smooth edges (MSAA), soft light bounce and fine shadows.
func _apply_quality() -> void:
	var view := get_viewport()
	set_fine_picture(fine_picture)
	view.msaa_3d = Viewport.MSAA_DISABLED if low_quality else int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")) as Viewport.MSAA
	view.positional_shadow_atlas_size = 2048 if low_quality else int(ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/atlas_size"))
	var soft: int = RenderingServer.SHADOW_QUALITY_SOFT_LOW if low_quality else int(ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality"))
	RenderingServer.positional_soft_shadow_filter_set_quality(soft as RenderingServer.ShadowQuality)
	var fog: int = 48 if low_quality else int(ProjectSettings.get_setting("rendering/environment/volumetric_fog/volume_size"))
	RenderingServer.environment_set_volumetric_fog_volume_size(fog, fog)
	var env: Environment = view.find_world_3d().environment
	if env != null:
		if not env.has_meta("high_ssil"):
			env.set_meta("high_ssil", env.ssil_enabled)
		env.ssil_enabled = bool(env.get_meta("high_ssil")) and not low_quality


func _process(delta: float) -> void:
	_note_left = maxf(0.0, _note_left - delta)
	_slowest_age += delta
	if delta > _slowest or _slowest_age > 4.0:
		_slowest = delta
		_slowest_age = 0.0
	_panel.visible = _show_speed or _note_left > 0.0
	_refresh_left -= delta
	if not _panel.visible or _refresh_left > 0.0:
		return
	_refresh_left = 0.4
	var quality: String = "Quality: %s  [F5]" % ("Low" if low_quality else "High")
	if not _show_speed:
		_label.text = quality
		return
	var gpu_ms: float = RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	var size: Vector2i = get_window().size
	_label.text = "FPS %d   lowest %d   graphics card %.1f ms   %d x %d   %s" % [Engine.get_frames_per_second(), roundi(1.0 / maxf(_slowest, 0.0001)), gpu_ms, size.x, size.y, quality]


func _build_panel() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.offset_top = 46.0
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.055, 0.085, 0.92)
	box.set_corner_radius_all(4)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	_panel.add_theme_stylebox_override("panel", box)
	layer.add_child(_panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", Color(0.86, 0.91, 0.95))
	_panel.add_child(_label)
