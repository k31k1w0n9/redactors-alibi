class_name ClubParts
extends RefCounted

## What the hall and the locker room of the club share: plaster, wood, paint, doors, and walls that nobody walks through.

const PROPS: String = "res://assets/environment/props/"
## Whole file names, so that tools/build/not_in_the_zip.py finds them.
const WOOD_UP: Array[String] = ["prop_wall_panel_mo_woodv2_albedo.png", "prop_wall_panel_mo_woodv2_normal.png", "prop_wall_panel_mo_woodv2_orm.png"]
const WOOD_FLAT: Array[String] = ["prop_wall_panel_mo_wood2_albedo.png", "prop_wall_panel_mo_wood2_normal.png", "prop_wall_panel_mo_wood2_orm.png"]
const PLASTER: String = "res://assets/environment/textures/plaster_office304/"
const WOOD := Color(0.785, 0.850, 0.925) # a dark red brown, as in Keiki's picture 01: measured in docs/club/club-light.md, part 9
const CASING: float = 0.11 # the wood around a door
const WOOD_THICK: float = 0.034

static var _kept: Dictionary[String, Material] = {}
static var _left: ArrayMesh


static func plaster() -> StandardMaterial3D:
	return _once("plaster", func() -> Material: return picture(PLASTER + "albedo.png", PLASTER + "normal.png", PLASTER + "orm.png", Color(0.64, 0.585, 0.565), 0.30, 0.06, 0.55))


static func pale_plaster() -> StandardMaterial3D:
	return _once("pale", func() -> Material: return picture(PLASTER + "albedo.png", PLASTER + "normal.png", PLASTER + "orm.png", Color(0.70, 0.68, 0.67), 0.30, 0.04, 0.40))


## Dark wood. up = the grain goes up, as in the fields and the doors. If not, it lies flat, as in the rails.
static func wood(up: bool, tint: Color = WOOD) -> StandardMaterial3D:
	return _once("wood%s%s" % [up, tint], func() -> Material:
		var files: Array = WOOD_UP if up else WOOD_FLAT
		var m: StandardMaterial3D = picture(PROPS + files[0], PROPS + files[1], PROPS + files[2], tint, 0.9, 0.10, 0.36)
		m.metallic_specular = 0.45
		return m)


static func boards() -> ShaderMaterial:
	return _once("boards", func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scenes/club/club_floor.gdshader")
		mat.set_shader_parameter("wood", calm_picture(PROPS + "prop_wall_panel_mo_wood2_albedo.png", 0.42))
		mat.set_shader_parameter("wood_normal", load(PROPS + "prop_wall_panel_mo_wood2_normal.png"))
		mat.set_shader_parameter("tint", Color(0.90, 1.00, 1.02))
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
## calm: how much of the picture's own spots and lines is left, 1 = all of them.
static func picture(albedo: String, normal: String, orm: String, tint: Color, scale_by: float, bumps: float, calm: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(albedo) if calm >= 1.0 else calm_picture(albedo, calm)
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


## The same picture with softer spots and lines: every point moves nearer to the middle colour of the picture.
static func calm_picture(file: String, keep: float) -> Texture2D:
	var img: Image = (load(file) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var one: Image = img.duplicate()
	one.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	var veil: Image = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	veil.fill(Color(one.get_pixel(0, 0), 1.0 - keep))
	img.blend_rect(veil, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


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


## Cloth with nobody in it. cotton = 1: thick old cotton, 0: leather. Where it is yellow or grey stands in the points.
static func still_cloth(tint: Color = Color(0.86, 0.855, 0.835), cotton_: float = 1.0, rough: float = 0.95, gloss: float = 0.10) -> ShaderMaterial:
	return _once("still%s%s" % [tint, cotton_], func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scenes/club/people/still_cloth.gdshader")
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("weave", cotton_)
		mat.set_shader_parameter("rough", rough)
		mat.set_shader_parameter("gloss", gloss)
		mat.set_shader_parameter("crease", cotton().get_shader_parameter("crease"))
		return mat)


## The same cloth in an open cupboard with its door to -z. The light of the room comes only in from the front, so folds and sides get darker than in the middle of a room.
## It is old cotton: cream, and more crumpled than clothes that somebody wears.
static func cloth_in_a_locker(tint: Color) -> ShaderMaterial:
	return _once("locker%s" % tint, func() -> Material:
		var mat: ShaderMaterial = still_cloth(tint).duplicate()
		mat.set_shader_parameter("in_a_box", 1.0)
		mat.set_shader_parameter("soft_folds", 1.4)
		return mat)


## A jacket on a wooden hanger, with nobody in it: flat, the sleeves fall straight down, the zip is open at the neck.
## It has the cut of all jackets here. It really fell over this hanger: tools/club/people/py/hang.py, and tidy.py made its cuffs, collar and hem clean. The front looks to +z.
## The zero point is the top of the middle of the hanger. The hook ends HANGER_HIGH above it, the jacket about 70 cm below it.
const HANGER_HIGH: float = 0.066

static func hung_jacket(parent: Node3D, material: Material, at: Transform3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "HungJacket"
	m.mesh = load("res://scenes/club/people/hale/jacket_hung.res")
	m.material_override = material
	m.transform = at
	parent.add_child(m)
	for part: Array in [["hanger", paint(Color(0.50, 0.37, 0.24), 0.45)], ["hanger_hook", paint(Color(0.52, 0.53, 0.55), 0.45, 0.25)]]:
		var p := MeshInstance3D.new()
		p.name = (part[0] as String).to_pascal_case()
		p.mesh = load("res://scenes/club/people/hale/%s.res" % part[0])
		p.material_override = part[1]
		m.add_child(p)
	return m


## The one glove in the club that looks different: black finger tips, a black thumb and a ribbed patch. It is for the LEFT hand, and it lies on Mr. Varga's bench.
## Seen from above, the thumb is on the right side of the fingers.
static func hint_glove(parent: Node3D, at: Transform3D) -> Node3D:
	return _glove_that_lies(parent, "LeftGlove", _left_glove(), at, _still_glove(Color(0.78, 0.755, 0.72), 0.45, true))


## A plain old glove of the club for the right hand.
static func old_glove(parent: Node3D, at: Transform3D) -> Node3D:
	return _glove_that_lies(parent, "RightGlove", load("res://scenes/club/people/glove_old.res"), at, _still_glove(Color(0.76, 0.705, 0.61), 0.0, false))


static func _still_glove(tint: Color, cotton_: float, layout: bool) -> ShaderMaterial:
	return _once("still_glove%s" % layout, func() -> Material:
		var mat: ShaderMaterial = still_cloth(tint, cotton_, 0.86, 0.16).duplicate()
		mat.set_shader_parameter("soft_folds", 0.35)
		if layout: # black finger tips, a black thumb and a dark pad with ribs
			var clothes: GDScript = load("res://scenes/fencing/fencer_clothes.gd")
			mat.set_shader_parameter("pieces", 1.0)
			mat.set_shader_parameter("guard", clothes.BLACK_LEATHER)
			mat.set_shader_parameter("heel", clothes.BLACK_PAD)
		return mat)


## An empty glove lies on its palm, the fingers to +x. It lies flat under the lamps, so it needs less white than one on a hand.
static func _glove_that_lies(parent: Node3D, called: String, mesh: Mesh, at: Transform3D, material: Material) -> Node3D:
	var g := Node3D.new()
	g.name = called
	g.transform = at
	parent.add_child(g)
	var m := MeshInstance3D.new()
	m.name = "GloveFlat"
	m.mesh = mesh
	m.material_override = material
	g.add_child(m)
	TouchShadow.below(parent, m, at.origin.y - 0.001, 0.022, Vector3(0.62, 0.62, 0.008), 0.74)
	return g


## The model is for the right hand, this turns it into a left one. A mirror with scale -1 would turn the light on it around.
static func _left_glove() -> ArrayMesh:
	if _left != null:
		return _left
	var from: ArrayMesh = load("res://scenes/club/people/glove_hint.res")
	var a: Array = from.surface_get_arrays(0)
	for what: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL]:
		var list: PackedVector3Array = a[what]
		for i: int in range(list.size()):
			list[i].z = -list[i].z
		a[what] = list
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i: int in range(0, index.size(), 3):
		var k: int = index[i + 1]
		index[i + 1] = index[i + 2]
		index[i + 2] = k
	a[Mesh.ARRAY_INDEX] = index
	_left = ArrayMesh.new()
	_left.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, from.surface_get_format(0) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return _left


## A club mask with nobody in it. lies = it leans back on a shelf and its soft bib bends under it. If not, it hangs on a hook and the bib falls down.
static func empty_mask(parent: Node3D, at: Transform3D, lies: bool = false) -> Node3D:
	return ClubGear.mask(parent, at, lies)
