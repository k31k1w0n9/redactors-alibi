class_name TitleDesk3D
extends MorningDesk3D

## The title page: the same desk, at night. One typed page, the desk lamp, the red digits of the clock and the black pen.
## The page is drawn flat by TitlePage and shown on the paper through a SubViewport.

const PAPER := Vector2(0.300, 0.363)        # metres, the same shape as FirstMinutePage.PAGE
const NIGHT: Dictionary = {
	"pane": 0.60, "window_energy": 1.3, "window_color": Color(0.52, 0.68, 0.88),
	"face_energy": 0.0, "face_color": Color(1.0, 1.0, 1.0),
	"desk_energy": 0.35, "desk_color": Color(0.72, 0.84, 0.95),
	"back_energy": 0.60, "back_color": Color(0.52, 0.66, 0.82), "rim_energy": 0.0, "hanging_lamp": 0.0, "door_glass": 0.10,
	"lamp_energy": 1.15, "lamp_color": Color(0.95, 0.97, 1.0), "lamp_glow": 4.0, "digits": 1.9, "digits_light": 0.10,
	"page_energy": 0.55, "page_color": Color(0.96, 0.97, 1.0),
	"ambient": 0.18, "ambient_color": Color(0.46, 0.57, 0.70), "exposure": 1.0, "contrast": 1.14, "saturation": 0.92,
}
const LOOK_AT_PAGE: Array = [Vector3(0.060, 1.180, 0.418), Vector3(-52.5, 0.0, 0.0)]
const LOOK_FROM_AFAR: Array = [Vector3(0.110, 1.300, 0.860), Vector3(-27.0, 0.0, 0.0)]

var page: TitlePage

var _view: SubViewport
var _sheet: MeshInstance3D
var _sheet_mat: ShaderMaterial
var _nib: Node3D


func _init() -> void:
	look = NIGHT


## 0 = you see the room, 1 = you read the page.
func lean_in(k: float) -> void:
	_eye_at = FirstMinute3D._pose(LOOK_FROM_AFAR).interpolate_with(FirstMinute3D._pose(LOOK_AT_PAGE), k)


## Puts the pen on the page. height: 0 = the tip touches the paper, 1 = a finger above it.
func set_pen(at: Vector2, height: float) -> void:
	_nib.position = _on_sheet(at) + Vector3(0.0, 0.0, 0.0003 + height * 0.013)
	_sheet_mat.set_shader_parameter("pen_tip", at)
	_sheet_mat.set_shader_parameter("pen_height", height)


## Where a point of the page is on the screen.
func screen_at(on_page: Vector2) -> Vector2:
	return camera.unproject_position(_sheet.global_transform * _on_sheet(on_page))


func _on_sheet(on_page: Vector2) -> Vector3:
	var uv: Vector2 = on_page / FirstMinutePage.PAGE
	return Vector3((uv.x - 0.5) * PAPER.x, (0.5 - uv.y) * PAPER.y, 0.0)


# --- building ----------------------------------------------------------------------------------------------

func _first_look() -> void:
	lean_in(0.0)
	set_focus(1.1)


func _build_leah() -> void:
	pass # nobody is here at night


func _build_things() -> void:
	_clock.hours = "11" # 19 minutes before midnight
	_clock.evening = true
	set_minutes(41.0)
	_view = SubViewport.new()
	_view.name = "PageView"
	_view.size = Vector2i(FirstMinutePage.PAGE)
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	page = TitlePage.new()
	_view.add_child(page)
	page.changed.connect(func() -> void: _view.render_target_update_mode = SubViewport.UPDATE_ONCE)
	_sheet_mat = ShaderMaterial.new()
	_sheet_mat.shader = load("res://fx/first_minute_page.gdshader") as Shader
	_sheet_mat.set_shader_parameter("page", _view.get_texture())
	_sheet_mat.set_shader_parameter("fibres", FirstMinutePage.fibres())
	_sheet_mat.set_shader_parameter("page_size", FirstMinutePage.PAGE)
	_sheet = MeshInstance3D.new()
	_sheet.name = "TitleSheet"
	var quad := QuadMesh.new()
	quad.size = PAPER
	_sheet.mesh = quad
	_sheet.material_override = _sheet_mat
	add_child(_sheet)
	_sheet.basis = Basis.from_euler(Vector3(deg_to_rad(-90.0), deg_to_rad(1.6), 0.0))
	_sheet.position = Vector3(0.075, TOP + 0.0020, 0.105)
	_nib = Node3D.new()
	_nib.name = "Pen"
	_sheet.add_child(_nib)
	var model := (load(PROPS + "prop_black_pen.glb") as PackedScene).instantiate() as Node3D
	model.basis = Basis(Quaternion(Vector3.UP, Vector3(0.50, -0.36, 0.79).normalized())) # leans the way a right hand holds it
	_nib.add_child(model)


func _build_light() -> void:
	super()
	_desk_light.shadow_enabled = false # one pen, one shadow
	var over := _spot(Vector3(-0.42, 1.52, 0.10), Vector3(0.075, TOP, 0.11), look["page_color"], look["page_energy"], 1.8, 27.0) # from the lamp, on the page
	over.spot_angle_attenuation = 1.3
	over.light_specular = 0.2
	over.light_size = 0.03


## Night over the houses.
func _sky() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.030, 0.055, 0.110))
	g.set_color(1, Color(0.012, 0.020, 0.036))
	g.add_point(0.60, Color(0.075, 0.125, 0.205))
	g.add_point(0.63, Color(0.014, 0.024, 0.042))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 16
	t.height = 256
	t.fill_from = Vector2(0.0, 0.0)
	t.fill_to = Vector2(0.0, 1.0)
	return t
