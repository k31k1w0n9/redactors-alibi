class_name TouchShadow
extends MeshInstance3D
## The small dark shadow right where something touches the floor, a table or the bench. Without it things seem to float.
## Things that never move: under(). Shoes and gloves: below(), then the shadow goes along and gets weak when the thing is lifted.

static var _square: PlaneMesh
static var _look: ShaderMaterial

var _of: Node3D # what it belongs to, if that can move
var _ends: Array[Vector3] = [] # the two ends of its lower side, in its own place
var _ground: float = 0.0


static func _new() -> TouchShadow:
	if _square == null:
		_square = PlaneMesh.new()
		_square.size = Vector2(2.0, 2.0)
		_square.custom_aabb = AABB(Vector3(-1.5, -0.05, -1.5), Vector3(3.0, 0.1, 3.0))
		_look = ShaderMaterial.new()
		_look.shader = load("res://scenes/club/touch_shadow.gdshader")
		_look.render_priority = -1
	var s := TouchShadow.new()
	s.name = "TouchShadow"
	s.mesh = _square
	s.material_override = _look
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.set_process(false)
	return s


## at: the middle, on the ground. size: how long and wide the thing is there. strong: the dark middle and the soft part.
static func under(parent: Node3D, at: Vector3, size: Vector2, turn: float = 0.0, wide: float = 0.05, strong := Vector3(0.75, 0.40, 0.02), corner: float = 0.01) -> TouchShadow:
	var s: TouchShadow = _new()
	parent.add_child(s)
	s.transform = Transform3D(Basis(Vector3.UP, turn), at + Vector3(0.0, 0.0022, 0.0))
	s._size(size * 0.5, corner, wide, strong)
	return s


## of: a mesh that stands or lies on the ground (a sole, a glove). Its longest side goes along its own x or z.
static func below(parent: Node3D, of: MeshInstance3D, ground: float, wide: float = 0.075, strong := Vector3(0.95, 0.80, 0.045), thin: float = 0.80) -> TouchShadow:
	var s: TouchShadow = _new()
	parent.add_child(s)
	var box: AABB = of.mesh.get_aabb()
	var c: Vector3 = box.get_center()
	var along_x: bool = box.size.x >= box.size.z
	var half: float = (box.size.x if along_x else box.size.z) * 0.5
	var across: float = (box.size.z if along_x else box.size.x) * 0.5 * thin
	for side: float in [-1.0, 1.0]:
		s._ends.append(Vector3(c.x + (side * half if along_x else 0.0), box.position.y, c.z + (0.0 if along_x else side * half)))
	s._of = of
	s._ground = ground
	s._size(Vector2(half - 0.006, across), across * 0.95, wide, strong)
	s.set_process(true)
	s.visible = false # the first frame puts it in its place
	return s


func _size(half: Vector2, corner: float, wide: float, strong: Vector3) -> void:
	set_instance_shader_parameter(&"half_size", half)
	set_instance_shader_parameter(&"corner", minf(corner, minf(half.x, half.y)))
	set_instance_shader_parameter(&"wide", wide)
	set_instance_shader_parameter(&"strong", strong)


func _process(_delta: float) -> void:
	if _ends.is_empty(): # it lies under something that never moves
		set_process(false)
		return
	if not is_instance_valid(_of):
		queue_free()
		return
	visible = _of.is_visible_in_tree()
	if not visible:
		return
	var way: Transform3D = (get_parent() as Node3D).global_transform.affine_inverse() * _of.global_transform
	var a: Vector3 = way * _ends[0]
	var b: Vector3 = way * _ends[1]
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if flat.length() < 0.02:
		visible = false
		return
	var x: Vector3 = flat.normalized()
	transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3((a.x + b.x) * 0.5, _ground + 0.0022, (a.z + b.z) * 0.5))
	set_instance_shader_parameter(&"lift", Vector2(a.y - _ground, b.y - _ground))
