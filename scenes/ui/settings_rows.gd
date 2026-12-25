class_name SettingsRows
extends VBoxContainer

## Sound, picture and glass settings. The title page and the menu in the game show the same rows.

const NAME_WIDTH: float = 230.0

var glass_was_set: bool = false             # did the player move the glass slider here?

var _controls: Dictionary = {}
var _is_filling: bool = false               # refresh() moves the sliders, not the player


func _init() -> void:
	add_theme_constant_override("separation", 14)


func _ready() -> void:
	var volume := _slider(&"volume", func(v: float) -> void: AudioManager.set_master_volume(v))
	var mute := CheckButton.new()
	mute.text = "Mute"
	mute.toggled.connect(func(on: bool) -> void:
		if not _is_filling:
			AudioManager.set_muted(on)
	)
	_controls[&"mute"] = mute
	_row("Sound", [volume, mute])
	var quality := Button.new()
	quality.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quality.pressed.connect(func() -> void:
		SpeedPanel.set_low_quality(not SpeedPanel.low_quality)
		refresh()
	)
	_controls[&"quality"] = quality
	var full := CheckButton.new()
	full.text = "Full screen [F11]"
	full.toggled.connect(func(on: bool) -> void:
		if not _is_filling:
			SpeedPanel.set_full_screen(on)
	)
	_controls[&"full_screen"] = full
	_row("Picture", [quality, full])
	var glass := _slider(&"clear_glass", func(v: float) -> void:
		glass_was_set = true
		CaseState.set_optical_clarity(v)
	)
	_row("Clearer glass", [glass])
	refresh()


func control(id: StringName) -> Control:
	return _controls.get(id, null)


## Shows what is set now.
func refresh() -> void:
	if _controls.is_empty():
		return
	_is_filling = true
	(_controls[&"volume"] as HSlider).value = AudioManager.master_volume
	(_controls[&"mute"] as CheckButton).button_pressed = AudioManager.muted
	(_controls[&"quality"] as Button).text = "Quality: %s [F5]" % ("Low" if SpeedPanel.low_quality else "High")
	(_controls[&"full_screen"] as CheckButton).button_pressed = SpeedPanel.is_full_screen()
	(_controls[&"clear_glass"] as HSlider).value = CaseState.optical_clarity
	_is_filling = false


func _slider(id: StringName, on_change: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v: float) -> void:
		if not _is_filling:
			on_change.call(v)
	)
	_controls[id] = s
	return s


func _row(text: String, parts: Array[Control]) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(NAME_WIDTH, 0.0)
	row.add_child(label)
	for part: Control in parts:
		row.add_child(part)
