class_name RedactionDesk
extends Node3D

## Redaction desk for Case 2, matched to target picture 2.
## Open scenes/case2/redaction_desk.tscn in the editor and press F6 to see the exact Target 2 look.
## When embedded_in_main is true, exposes live gameplay controls for one lens per report line,
## RdNeedle (Plausibility Valve), and RdTruthSlip (Steel Desk Slot) without altering standalone visuals.

const GLB_DESK: String = "res://assets/environment/case2/prop_redaction_desk_case2.glb"
const LENS_SHADER: String = "res://fx/case2_lens.gdshader"
const DISC_SHADER: String = "res://fx/case2_brushed_disc.gdshader"
const LAMP: Vector3 = Vector3(0.0, 0.418, -1.2) # middle of the lamp's rim
const WALL_Z: float = -1.41

## One table for the light. Change a number here, nothing else.
const LOOK: Dictionary = {
	# light
	"lamp_energy": 1.95, "lamp_color": Color(0.90, 0.945, 0.975), "lamp_height": 0.15, "lamp_tilt": 14.0, "lamp_angle": 60.0,
	"lamp_soft": 1.8, "lamp_attenuation": 0.8, "lamp_range": 3.2, "lamp_size": 0.07, "lamp_inside": 5.0, "shadow_bias": 0.004, "shadow_normal_bias": 0.4, "mirror": 0.6,
	"fill_energy": 0.15, "fill_color": Color(0.62, 0.78, 0.90), "ambient": 0.25, "ambient_color": Color(0.40, 0.50, 0.60),
	# picture
	"exposure": 0.95, "agx_contrast": 1.3, "contrast": 1.0, "saturation": 0.80,
	# surfaces: these multiply the colour that is already in the model
	"wall": Color(1.40, 1.37, 1.33), "wall_bumps": 0.12, "shade": Color(0.52, 0.56, 0.60),
	"desk_tint": Color(1.42, 1.38, 1.32), "desk_shine": 0.7, "body_tint": Color(1.7, 1.5, 1.32), "handle_tint": Color(2.2, 2.1, 2.0),
	"dial_tint": Color(1.18, 1.18, 1.17), "metal_grain": 0.3, "paper_tint": Color(1.0, 1.0, 1.0), "slip_tint": Color(1.25, 1.27, 1.28),
	"steel_tint": Color(0.95, 1.0, 1.04), "steel_dark_tint": Color(1.0, 1.06, 1.1), "gauge_tint": Color(1.1, 1.15, 1.2),
	"rail_tint": Color(0.95, 1.0, 1.05), "plate_tint": Color(1.6, 1.7, 1.75), "knob": 0.22,
	# glass
	"red": Color(0.92, 0.0, 0.10), "red_haze": Color(0.17, 0.028, 0.034), "disc": 0.28, "bulb": 14.0,
	"clear": Color(0.80, 0.90, 0.97), "clear_disc": 0.10, "clear_bulb": 0.55, "ribs": 37.0,
}

## Which model surface each tint above belongs to.
const TINTS: Dictionary = {
	"desk_tint": ["RdDeskTop"], "body_tint": ["RdDeskBody"], "handle_tint": ["RdHandle"], "dial_tint": ["RdDial"], "steel_tint": ["RdSteelLight"], "steel_dark_tint": ["RdSteelDark"],
	"gauge_tint": ["RdGaugeBody"], "rail_tint": ["RdRail"], "plate_tint": ["RdPlate"], "paper_tint": ["RdReport"], "slip_tint": ["RdSlip"],
}

## Where the three report lines lie along the steel rails.
const RAIL_ROW_Z: Array[float] = [-1.035, -0.925, -0.805]
## Each line gets its own lens frame. This is how much rail one frame takes, so two never touch.
const LINE_LENS_DEPTH: float = 0.078
const LINE_LENS_LIFT: float = 0.05

@export var embedded_in_main: bool = false

var camera: Camera3D
var look: Dictionary = LOOK.duplicate()

var _top_bar_layer: CanvasLayer
var _lens_clear_node: Node3D
var _lens_red_node: Node3D
var _needle_node: Node3D
var _truth_slip_node: Node3D
var _clear_lens_mat: ShaderMaterial
## One entry per report line: {&"CLEAR": ribbed lens, &"RED": red lens}. At most one of the two is visible.
var _line_lenses: Array[Dictionary] = []
var _line_lens_y: float = 0.0
var _needle_rest_basis: Basis = Basis.IDENTITY
var _slip_rest_pos: Vector3 = Vector3.ZERO
var _current_risk: float = 0.25
var _anim_tween: Tween


func _ready() -> void:
	_build_room()
	_build_desk()
	_build_light()
	_build_mirror()
	_build_camera()
	if not embedded_in_main:
		_build_top_bar()


func set_optical_clarity(clarity: float) -> void:
	if _clear_lens_mat != null:
		var c: float = clampf(clarity, 0.0, 1.0)
		_clear_lens_mat.set_shader_parameter("ribs", lerpf(float(look["ribs"]), 6.0, c))


## Shows the player's report on the desk:
## - lenses: what lies on report line 1, 2 and 3: &"NONE", &"CLEAR" (ribbed glass, hidden) or &"RED" (red glass, changed)
## - risk (0.0 = SAFE, 1.0 = RISK) turns the needle
## - truth_locked: false = the notes are not done yet, so the desk waits with both lenses at rest and the slip pulled out
func apply_redaction_state(lenses: Array[StringName], risk: float, truth_locked: bool, instant: bool = false) -> void:
	var animate: bool = not instant and is_inside_tree()
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC) if animate else null

	for rest_lens: Node3D in [_lens_clear_node, _lens_red_node]:
		if rest_lens != null:
			rest_lens.visible = not truth_locked
	for i: int in range(_line_lenses.size()):
		var wanted: StringName = lenses[i] if truth_locked and i < lenses.size() else &"NONE"
		for kind: StringName in _line_lenses[i]:
			var lens := _line_lenses[i][kind] as Node3D
			var is_new: bool = kind == wanted and not lens.visible
			lens.visible = kind == wanted
			if is_new and animate:
				lens.position.y = _line_lens_y + LINE_LENS_LIFT
			if lens.visible and animate:
				_anim_tween.tween_property(lens, "position:y", _line_lens_y, 0.28)
			else:
				lens.position.y = _line_lens_y

	var target_slip_pos: Vector3 = _slip_rest_pos if truth_locked else (_slip_rest_pos + Vector3(0.0, 0.040, 0.020))
	var clamped_risk: float = clampf(risk, 0.0, 1.0)
	if animate:
		if _truth_slip_node != null:
			_anim_tween.tween_property(_truth_slip_node, "position", target_slip_pos, 0.28)
		_anim_tween.tween_method(_apply_needle_risk, _current_risk, clamped_risk, 0.32)
	else:
		if _truth_slip_node != null:
			_truth_slip_node.position = target_slip_pos
		_apply_needle_risk(clamped_risk)


## The lens the player sees on report line 1, 2 and 3.
func get_line_lenses() -> Array[StringName]:
	var out: Array[StringName] = []
	for line: Dictionary in _line_lenses:
		var shown: StringName = &"NONE"
		for kind: StringName in line:
			if (line[kind] as Node3D).visible:
				shown = kind
		out.append(shown)
	return out


func get_needle_risk() -> float:
	return _current_risk


func _apply_needle_risk(risk_val: float) -> void:
	_current_risk = clampf(risk_val, 0.0, 1.0)
	if _needle_node == null:
		return
	# Rest pose in GLB sits at ~25% SAFE; rotating around local +Y sweeps cleanly across SAFE (+) -> RISK (-)
	var delta_deg: float = lerpf(36.0, -108.0, _current_risk)
	_needle_node.basis = _needle_rest_basis * Basis(Vector3.UP, deg_to_rad(delta_deg))


func _build_desk() -> void:
	var scene := load(GLB_DESK) as PackedScene
	if scene == null:
		push_error("RedactionDesk: failed to load '%s'" % GLB_DESK)
		return
	var desk := scene.instantiate() as Node3D
	desk.name = "Desk"
	add_child(desk)
	for n: Node in desk.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null:
				continue
			var m := src.duplicate() as StandardMaterial3D
			var id: String = src.resource_name
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if id in ["RdGaugeBody", "RdPlate", "RdSteelLight", "RdSteelDark"]:
				m.normal_scale *= look["metal_grain"]
			for key: String in TINTS:
				if id in TINTS[key]:
					m.albedo_color *= look[key]
			if id in ["RdReport", "RdSlip"]:
				m.metallic_specular = 0.15
				m.roughness = 1.0
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if id == "RdSlip" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			elif id == "RdDeskTop":
				m.metallic_specular = look["desk_shine"]
			elif id == "RdLampBlack":
				m.albedo_color = look["shade"]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif id == "RdLampInside":
				m.emission_enabled = true
				m.emission = Color(0.78, 0.87, 0.93)
				m.emission_energy_multiplier = look["lamp_inside"]
			mi.set_surface_override_material(i, m)
	# glass in the two sliding frames
	var red := _lens_glass(desk, "RdLensRed", Vector2(0.3110, 0.0390) * 1.5, 0.0015 * 1.5)
	red.set_shader_parameter("tint", look["red"])
	red.set_shader_parameter("tint_amount", 1.0)
	red.set_shader_parameter("haze", look["red_haze"])
	red.set_shader_parameter("disc_strength", look["disc"])
	red.set_shader_parameter("bulb_strength", look["bulb"])
	var clear := _lens_glass(desk, "RdLensClear", Vector2(0.3090, 0.0705) * 1.5, 0.0022 * 1.5)
	clear.set_shader_parameter("tint", look["clear"])
	clear.set_shader_parameter("tint_amount", 0.2)
	clear.set_shader_parameter("ribs", look["ribs"])
	clear.set_shader_parameter("disc_strength", look["clear_disc"])
	clear.set_shader_parameter("bulb_strength", look["clear_bulb"])
	_clear_lens_mat = clear
	_dress_frame(desk, "RdLensClear", 0.25369, 0.0177, 0.04720, Vector2(0.5512, 0.1312))
	_dress_frame(desk, "RdLensRed", 0.255, 0.0175, 0.04440, Vector2(0.5535, 0.0780))

	# Cache interactive mechanical sub-nodes & rest poses (exact Target 2 pose preserved until gameplay calls apply_redaction_state)
	_lens_clear_node = desk.find_child("RdLensClear", true, false) as Node3D
	_lens_red_node = desk.find_child("RdLensRed", true, false) as Node3D
	_needle_node = desk.find_child("RdNeedle", true, false) as Node3D
	_truth_slip_node = desk.find_child("RdTruthSlip", true, false) as Node3D
	if embedded_in_main and _lens_red_node != null:
		_build_line_lenses()
	if _needle_node != null:
		_needle_rest_basis = _needle_node.basis
	if _truth_slip_node != null:
		_slip_rest_pos = _truth_slip_node.position


## In the game every report line has its own small lens, made from the red lens frame: one with ribbed glass, one with red.
func _build_line_lenses() -> void:
	_line_lens_y = _lens_red_node.position.y
	for row_z: float in RAIL_ROW_Z:
		var line: Dictionary = {}
		for kind: StringName in [&"CLEAR", &"RED"]:
			var lens := _lens_red_node.duplicate() as Node3D
			lens.name = "Line%d%s" % [_line_lenses.size() + 1, String(kind).capitalize()]
			lens.position.z = row_z
			lens.visible = false
			if kind == &"CLEAR":
				(lens.get_node("RdLensRedGlass") as MeshInstance3D).material_override = _clear_lens_mat
			_lens_red_node.get_parent().add_child(lens)
			line[kind] = lens
		_line_lenses.append(line)


## Turned metal faces on the two knobs, and a soft low shadow in place of the hard one from the tall frame.
func _dress_frame(desk: Node3D, frame_name: String, knob_x: float, knob_r: float, knob_top: float, size: Vector2) -> void:
	var frame := desk.find_child(frame_name, true, false) as MeshInstance3D
	if frame == null:
		return
	frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bars: Array[Vector4] = [ # x, z, width, depth
		Vector4(knob_x, 0.0, 0.044, size.y), Vector4(-knob_x, 0.0, 0.044, size.y)]
	for b: Vector4 in bars:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(b.z, 0.004, b.w)
		mi.mesh = box
		mi.position = Vector3(b.x, 0.0150, b.y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		frame.add_child(mi)
	for side: float in [-1.0, 1.0]:
		var disc := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = knob_r * 0.90
		cyl.bottom_radius = knob_r * 0.93
		cyl.height = 0.0012
		cyl.radial_segments = 48
		disc.mesh = cyl
		disc.position = Vector3(knob_x * side, knob_top, 0.0)
		var mat := ShaderMaterial.new()
		mat.shader = load(DISC_SHADER) as Shader
		mat.set_shader_parameter("base_light", look["knob"])
		disc.material_override = mat
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frame.add_child(disc)


func _lens_glass(desk: Node3D, frame_name: String, size: Vector2, back: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(LENS_SHADER) as Shader
	mat.set_shader_parameter("lamp_center", LAMP)
	var frame := desk.find_child(frame_name, true, false) as Node3D
	if frame == null:
		push_error("RedactionDesk: '%s' is missing" % frame_name)
		return mat
	var glass := MeshInstance3D.new()
	glass.name = frame_name + "Glass"
	var quad := PlaneMesh.new()
	quad.size = size + Vector2(0.002, 0.002)
	glass.mesh = quad
	glass.position = Vector3(0.0, 0.0205, -back)
	glass.material_override = mat
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.add_child(glass)
	return mat


func _build_room() -> void:
	var wall_mat := StandardMaterial3D.new()
	var dir: String = "res://assets/environment/textures/plaster_office304/"
	wall_mat.albedo_color = look["wall"]
	wall_mat.albedo_texture = load(dir + "albedo.png") as Texture2D
	wall_mat.normal_enabled = true
	wall_mat.normal_texture = load(dir + "normal.png") as Texture2D
	wall_mat.normal_scale = look["wall_bumps"]
	wall_mat.roughness = 0.95
	wall_mat.uv1_triplanar = true
	wall_mat.uv1_scale = Vector3.ONE * 0.9
	_add_box("Wall", Vector3(0.0, 0.4, WALL_Z - 0.05), Vector3(6.0, 2.6, 0.1), wall_mat)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.10, 0.14, 0.18)
	floor_mat.roughness = 0.9
	_add_box("Floor", Vector3(0.0, -0.95, 0.5), Vector3(6.0, 0.1, 4.2), floor_mat)


func _add_box(node_name: String, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = pos
	mi.material_override = mat
	add_child(mi)


func _build_light() -> void:
	var lamp := SpotLight3D.new()
	lamp.name = "DeskLamp"
	lamp.position = LAMP + Vector3(0.0, look["lamp_height"], 0.0)
	lamp.rotation_degrees = Vector3(-90.0 - look["lamp_tilt"], 0.0, 0.0)
	lamp.light_color = look["lamp_color"]
	lamp.light_energy = look["lamp_energy"]
	lamp.spot_range = look["lamp_range"]
	lamp.spot_attenuation = look["lamp_attenuation"]
	lamp.spot_angle = look["lamp_angle"]
	lamp.spot_angle_attenuation = look["lamp_soft"]
	lamp.light_size = look["lamp_size"]
	lamp.shadow_enabled = true
	lamp.shadow_bias = look["shadow_bias"]
	lamp.shadow_normal_bias = look["shadow_normal_bias"]
	lamp.shadow_blur = 1.2
	add_child(lamp)
	var fill := OmniLight3D.new()
	fill.name = "RoomFill"
	fill.position = Vector3(0.0, 1.3, 0.35)
	fill.light_color = look["fill_color"]
	fill.light_energy = look["fill_energy"]
	fill.omni_range = 3.5
	fill.light_specular = 0.3
	add_child(fill)


## Lets the metal parts mirror the lamp, the paper and the wall. Drawn once, so it costs almost nothing while playing.
func _build_mirror() -> void:
	var probe := ReflectionProbe.new()
	probe.name = "DeskMirror"
	probe.position = Vector3(0.0, 0.40, -1.0)
	probe.size = Vector3(2.4, 1.0, 0.9)
	probe.origin_offset = Vector3(0.0, -0.20, 0.06)
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.intensity = look["mirror"]
	add_child(probe)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "DeskCamera"
	camera.position = Vector3(0.0045, 1.2363, 0.0)
	camera.rotation_degrees = Vector3(-49.2856, 0.0, 0.0)
	camera.fov = 30.4265
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0196, 0.0314, 0.0471)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = look["ambient_color"]
	env.ambient_light_energy = look["ambient"]
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = look["exposure"]
	env.set("tonemap_agx_white", 12.0)
	env.set("tonemap_agx_contrast", look["agx_contrast"])
	env.ssao_enabled = true
	env.ssao_radius = 0.12
	env.ssao_intensity = 2.0
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_contrast = look["contrast"]
	env.adjustment_saturation = look["saturation"]
	camera.environment = env
	add_child(camera)
	if not embedded_in_main:
		camera.current = true


## The slim bar from the picture: four small signs on the left, the room tag on the right.
func _build_top_bar() -> void:
	_top_bar_layer = CanvasLayer.new()
	_top_bar_layer.name = "TopBar"
	add_child(_top_bar_layer)
	var bar := Panel.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = 35.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", _flat_box(Color(0.047, 0.082, 0.125, 0.96), Color(0.210, 0.310, 0.400), Vector4(0, 0, 0, 2), 0))
	_top_bar_layer.add_child(bar)
	var signs := _BarSigns.new()
	signs.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	signs.size = Vector2(160.0, 34.0)
	signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar_layer.add_child(signs)
	var tag := Panel.new()
	tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tag.offset_left = -142.0
	tag.offset_right = -28.0
	tag.offset_bottom = 78.0
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_stylebox_override("panel", _flat_box(Color(0.063, 0.106, 0.153, 0.96), Color(0.290, 0.412, 0.510), Vector4(2, 0, 2, 2), 5))
	_top_bar_layer.add_child(tag)
	var label := Label.new()
	label.text = "304"
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_bottom = -12.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.906, 0.933, 0.953))
	label.add_theme_font_size_override("font_size", 40)
	tag.add_child(label)
	var line := ColorRect.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	line.offset_left = 18.0
	line.offset_right = -18.0
	line.offset_top = -17.0
	line.offset_bottom = -14.0
	line.color = Color(0.769, 0.047, 0.078)
	tag.add_child(line)


func _flat_box(bg: Color, edge: Color, widths: Vector4, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.border_width_left = int(widths.x)
	s.border_width_top = int(widths.y)
	s.border_width_right = int(widths.z)
	s.border_width_bottom = int(widths.w)
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	return s


class _BarSigns extends Control:
	func _draw() -> void:
		var c := Color(0.60, 0.70, 0.78)
		for i: int in range(3):
			draw_line(Vector2(15.0, 11.5 + i * 6.0), Vector2(35.0, 11.5 + i * 6.0), c, 2.0)
		draw_line(Vector2(53.0, 17.5), Vector2(70.0, 17.5), c, 3.0)
		draw_line(Vector2(61.5, 9.0), Vector2(61.5, 26.0), c, 3.0)
		draw_rect(Rect2(88.0, 10.5, 14.0, 14.0), c, false, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(122, 9), Vector2(134, 9), Vector2(134, 27), Vector2(128, 21), Vector2(122, 27)]), c)
