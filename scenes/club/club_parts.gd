class_name ClubParts
extends RefCounted

## What the hall and the locker room of the club share: plaster, wood, paint, doors, and walls that nobody walks through.

const PROPS: String = "res://assets/environment/props/"
## Whole file names, so that tools/build/not_in_the_zip.py finds them.
const WOOD_UP: Array[String] = ["prop_wall_panel_mo_woodv2_albedo.png", "prop_wall_panel_mo_woodv2_normal.png", "prop_wall_panel_mo_woodv2_orm.png"]
const WOOD_FLAT: Array[String] = ["prop_wall_panel_mo_wood2_albedo.png", "prop_wall_panel_mo_wood2_normal.png", "prop_wall_panel_mo_wood2_orm.png"]
const PLASTER: String = "res://assets/environment/textures/plaster_office304/"
const CASING: float = 0.11 # the wood around a door
const WOOD_THICK: float = 0.034

static var _kept: Dictionary[String, Material] = {}


static func plaster() -> StandardMaterial3D:
	return _once("plaster", func() -> Material: return picture(PLASTER + "albedo.png", PLASTER + "normal.png", PLASTER + "orm.png", Color(0.98, 0.90, 0.84), 0.42, 0.35))


static func pale_plaster() -> StandardMaterial3D:
	return _once("pale", func() -> Material: return picture(PLASTER + "albedo.png", PLASTER + "normal.png", PLASTER + "orm.png", Color(1.22, 1.12, 1.04), 0.42, 0.25))


## Dark wood. up = the grain goes up, as in the fields and the doors. If not, it lies flat, as in the rails.
static func wood(up: bool, tint: Color = Color(0.66, 0.74, 0.82)) -> StandardMaterial3D:
	return _once("wood%s%s" % [up, tint], func() -> Material:
		var files: Array = WOOD_UP if up else WOOD_FLAT
		var m: StandardMaterial3D = picture(PROPS + files[0], PROPS + files[1], PROPS + files[2], tint, 0.9, 0.35)
		m.metallic_specular = 0.45
		return m)


static func boards() -> ShaderMaterial:
	return _once("boards", func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scenes/club/club_floor.gdshader")
		mat.set_shader_parameter("wood", load(PROPS + "prop_wall_panel_mo_wood2_albedo.png"))
		mat.set_shader_parameter("wood_normal", load(PROPS + "prop_wall_panel_mo_wood2_normal.png"))
		mat.set_shader_parameter("tint", Color(0.86, 0.94, 1.0))
		return mat)


## The white cotton of jackets, gloves and masks.
static func cotton() -> ShaderMaterial:
	return _once("cotton", func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scenes/club/club_cloth.gdshader")
		var noise := FastNoiseLite.new()
		noise.frequency = 0.022
		noise.fractal_octaves = 4
		var crease := NoiseTexture2D.new()
		crease.width = 512
		crease.height = 512
		crease.seamless = true
		crease.generate_mipmaps = true
		crease.noise = noise
		mat.set_shader_parameter("crease", crease)
		return mat)


static func wire() -> ShaderMaterial:
	return _once("wire", func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scenes/club/club_wire.gdshader")
		return mat)


static func brass() -> StandardMaterial3D:
	return _once("brass", func() -> Material: return paint(Color(0.44, 0.43, 0.40), 0.36, 0.8))


static func paint(colour: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.metallic = metal
	return m


## A picture that lies on every surface by its place in the world, so big walls need no picture coordinates.
static func picture(albedo: String, normal: String, orm: String, tint: Color, scale_by: float, bumps: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(albedo)
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(normal)
	m.normal_scale = bumps
	m.roughness_texture = load(orm)
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 8.0
	m.uv1_scale = Vector3.ONE * scale_by
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Each material is made only once.
static func _once(id: String, make: Callable) -> Material:
	if not _kept.has(id) or not is_instance_valid(_kept[id]):
		_kept[id] = make.call()
	return _kept[id]


## Nobody can walk through this box.
static func stop(parent: Node3D, size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	body.add_child(shape)
	body.position = at
	parent.add_child(body)
	return body


## The wood around a door hole. a, b = the two sides of the hole on the floor plan, seen from the room: a is on the left when you look at the wall.
## The room is on the side (-dz, dx) of the way from a to b, as in ClubShapes.
static func door_frame(parent: Node3D, a: Vector2, b: Vector2, floor_y: float, high: float, deep: float = 0.05) -> void:
	var along: Vector2 = (b - a).normalized()
	var inside := Vector2(-along.y, along.x)
	var up := ClubShapes.new()
	var flat := ClubShapes.new()
	var size := func(l: float, h: float, d: float) -> Vector3: return Vector3(absf(along.x) * l + absf(inside.x) * d, h, absf(along.y) * l + absf(inside.y) * d)
	for side: float in [-1.0, 1.0]:
		var p: Vector2 = (a if side < 0.0 else b) + along * side * CASING * 0.5 + inside * deep * 0.5
		up.box(Vector3(p.x, floor_y + (high + CASING) * 0.5, p.y), size.call(CASING, high + CASING, deep))
	var m: Vector2 = (a + b) * 0.5 + inside * (deep * 0.5 + 0.005)
	flat.box(Vector3(m.x, floor_y + high + CASING * 0.5, m.y), size.call(a.distance_to(b) + CASING * 2.0 + 0.04, CASING, deep + 0.01))
	up.add_to(parent, "DoorFrameUp", wood(true))
	flat.add_to(parent, "DoorFrameTop", wood(false))


## A wooden door with 4 fields and a round knob. a, b = its two edges, as above.
static func door_leaf(parent: Node3D, a: Vector2, b: Vector2, floor_y: float, high: float, knob_at_a: bool = true, up_wood: Material = null, flat_wood: Material = null) -> void:
	var up := ClubShapes.new()
	var flat := ClubShapes.new()
	flat.panels(up, a, b, floor_y + 0.01, floor_y + 0.86, 2, 0.04)
	flat.panels(up, a, b, floor_y + 0.86, floor_y + high, 2, 0.04)
	up.add_to(parent, "DoorUp", up_wood if up_wood != null else wood(true))
	flat.add_to(parent, "DoorFlat", flat_wood if flat_wood != null else wood(false))
	var along: Vector2 = (b - a).normalized()
	var inside := Vector2(-along.y, along.x)
	var at: Vector2 = (a + along * 0.065 if knob_at_a else b - along * 0.065) + inside * 0.075
	knob(parent, Vector3(at.x, floor_y + 1.02, at.y), 0.026)


static func knob(parent: Node3D, at: Vector3, size: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 1.8
	ball.radial_segments = 24
	ball.rings = 12
	m.mesh = ball
	m.material_override = brass()
	m.position = at
	parent.add_child(m)
	return m


## One of the models from tools/club/make_fencer.py
static func thing(parent: Node3D, model: String, material: Material, at: Transform3D = Transform3D.IDENTITY) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = model.to_pascal_case()
	m.mesh = load("res://scenes/club/models/fencer_%s.res" % model)
	m.material_override = material
	m.transform = at
	parent.add_child(m)
	return m


## A fencing mask with nobody in it.
## An empty glove that lies on its palm, the fingers to +x. Left hand: seen from above, the thumb is on the right side of the fingers.
static func glove(parent: Node3D, is_left: bool, at: Transform3D) -> Node3D:
	var g := Node3D.new()
	g.name = "LeftGlove" if is_left else "RightGlove"
	g.transform = at
	parent.add_child(g)
	thing(g, "glove_flat", cotton(), Transform3D(Basis.from_scale(Vector3(1.0, 1.0, -1.0 if is_left else 1.0))))
	return g


static func empty_mask(parent: Node3D, at: Transform3D) -> Node3D:
	var mask := Node3D.new()
	mask.name = "Mask"
	mask.transform = at
	parent.add_child(mask)
	thing(mask, "bib", cotton())
	thing(mask, "wire", wire())
	thing(mask, "wire_back", wire())
	thing(mask, "trim", cotton())
	return mask
