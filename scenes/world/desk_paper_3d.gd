class_name DeskPaper3D
extends MeshInstance3D

## A DeskPaper that lies in the room. It is drawn once and then kept as a normal picture.

var lines: PackedStringArray = PackedStringArray()

var _view: SubViewport
var _mat: StandardMaterial3D


static func make(kind: StringName, width: float, roughness: float = 0.75) -> DeskPaper3D:
	var paper := DeskPaper3D.new()
	paper._setup(kind, width, roughness)
	return paper


func _setup(kind: StringName, width: float, roughness: float) -> void:
	lines = DeskPaper.words(kind)
	var pixels: Vector2 = DeskPaper.SIZES[kind]
	var plane := PlaneMesh.new()
	plane.size = Vector2(width, width * pixels.y / pixels.x)
	mesh = plane
	_mat = StandardMaterial3D.new()
	_mat.roughness = roughness
	_mat.metallic_specular = 0.25
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material_override = _mat
	_view = SubViewport.new()
	_view.size = Vector2i(pixels)
	_view.disable_3d = true
	_view.gui_disable_input = true
	_view.msaa_2d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if kind == &"not_true": # only ink, no paper
		_view.transparent_bg = true
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_view.add_child(DeskPaper.new(kind))
	add_child(_view)


func _ready() -> void:
	_mat.albedo_texture = _view.get_texture()
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_view):
		return
	var picture: Image = _view.get_texture().get_image()
	if picture == null or picture.is_empty():
		return
	picture.generate_mipmaps() # or small letters flicker while you walk
	_mat.albedo_texture = ImageTexture.create_from_image(picture)
	_view.queue_free()
