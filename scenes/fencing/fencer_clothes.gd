extends RefCounted

## Who wears what in the club (look/club-gear-plan.md). The shapes come from tools/club/people/make_people.sh.
## fencing_figure.gd moves the bones. This file only puts the clothes on them.

const Rest := preload("res://scenes/fencing/fencer_rest.gd")
const AT: String = "res://scenes/club/people/"
const SELF_LAYER_BIT: int = 2 # what your own eyes don't see: your head

## Pieces that bend with the body, and pieces that sit on one bone.
const SOFT: Array[StringName] = [&"jacket", &"breeches", &"strap", &"socks", &"neck", &"hand_l", &"glove_r", &"cuff_r", &"patch_name", &"patch_arm", &"patch_thigh_r", &"patch_thigh_l", &"shadow"]
const STIFF: Dictionary[StringName, StringName] = {
	&"shoe_r": &"foot_r", &"sole_r": &"foot_r", &"shoe_l": &"foot_l", &"sole_l": &"foot_l",
	&"club_wire": &"head", &"club_dark": &"head", &"club_trim": &"head", &"club_lining": &"head", &"club_bib": &"head", &"club_strap": &"head", &"club_tongue": &"head",
	&"own_wire": &"head", &"own_dark": &"head", &"own_frame": &"head", &"own_shell": &"head", &"own_silver": &"head", &"own_bib": &"head",
	&"cap": &"head", &"hair": &"head", &"strands": &"head",
}
const PEOPLE_LAYER: int = 8 # the light through the windows leaves this layer out: see on_person()
const SKIN := Color(0.78, 0.63, 0.55)

## jacket, breeches, socks, shoes, mask, hair or cap, what is on the back, and the badge.
const WEARS: Dictionary[StringName, Dictionary] = {
	&"hale": {"jacket": Color(0.955, 0.952, 0.945), "breeches": Color(0.955, 0.952, 0.945), "socks": Color(0.94, 0.938, 0.932), "shoes": Color(0.88, 0.885, 0.88), "mask": &"club", "head": &"hair", "name": "patch_guest", "badge": "", "thighs": false},
	&"sterling": {"jacket": Color(0.972, 0.970, 0.966), "breeches": Color(0.972, 0.970, 0.966), "socks": Color(0.965, 0.963, 0.958), "shoes": Color(0.97, 0.975, 0.98), "mask": &"own", "head": &"", "name": "patch_sterling", "badge": "patch_shield", "thighs": true},
	&"member": {"jacket": Color(0.89, 0.87, 0.83), "breeches": Color(0.89, 0.87, 0.83), "socks": Color(0.85, 0.85, 0.84), "shoes": Color(0.76, 0.75, 0.71), "mask": &"club", "head": &"cap", "name": "", "badge": "patch_club", "thighs": false},
}

static var _kept: Dictionary[String, Material] = {}
static var _shaders: Dictionary[String, Shader] = {}

var bones := Skeleton3D.new()
var parts: Dictionary[StringName, MeshInstance3D] = {}
var _index: Dictionary[StringName, int] = {}


## Builds the skeleton and all pieces under the figure.
func put_on(figure: Node3D, hidden_from_you: bool) -> void:
	figure.add_child(bones)
	var skin := Skin.new()
	for id: StringName in Rest.FRAME:
		_index[id] = bones.add_bone(id)
		bones.set_bone_rest(_index[id], Rest.FRAME[id])
		skin.add_bind(_index[id], Rest.FRAME[id].affine_inverse())
	for id: StringName in SOFT:
		var m: MeshInstance3D = _piece(id)
		bones.add_child(m)
		m.skin = skin
		m.skeleton = NodePath("..")
		if id == &"shadow": # a plain body inside the clothes throws the shadow, so that the folds have no spots
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		elif id != &"hand_l" and id != &"glove_r" and id != &"cuff_r":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for id: StringName in STIFF:
		var m: MeshInstance3D = _piece(id)
		figure.add_child(m)
		if id == &"strands": # thin hair would draw dark fingers on the white back
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if hidden_from_you and STIFF[id] == &"head":
			m.layers = SELF_LAYER_BIT
	if hidden_from_you:
		parts[&"neck"].layers = SELF_LAYER_BIT
	for id: StringName in parts:
		if id != &"shadow" and parts[id].layers == 1:
			parts[id].layers = PEOPLE_LAYER


func dress(who: StringName) -> void:
	var w: Dictionary = WEARS[who]
	for id: StringName in STIFF:
		var name: String = id
		parts[id].visible = not (name.begins_with("club_") or name.begins_with("own_")) or name.begins_with(String(w.mask) + "_")
	parts[&"cap"].visible = w.head == &"cap"
	parts[&"hair"].visible = w.head == &"hair"
	parts[&"strands"].visible = w.head == &"hair"
	parts[&"jacket"].material_override = cloth(w.jacket)
	parts[&"breeches"].material_override = cloth(w.breeches)
	parts[&"strap"].material_override = cloth(w.breeches)
	parts[&"socks"].material_override = cloth(w.socks, 0.6, 1.0)
	for id: StringName in [&"shoe_r", &"shoe_l"]:
		parts[id].material_override = cloth(w.shoes, 0.0, 0.0, 0.55, 0.4)
	parts[&"patch_name"].visible = w.name != ""
	if w.name != "":
		parts[&"patch_name"].material_override = _patch(w.name)
	parts[&"patch_arm"].visible = w.badge != ""
	if w.badge != "":
		parts[&"patch_arm"].material_override = _patch(w.badge)
	for id: StringName in [&"patch_thigh_r", &"patch_thigh_l"]:
		parts[id].visible = w.thighs
		if w.thighs:
			parts[id].material_override = _patch(w.badge)
	for id: StringName in parts:
		parts[id].material_override = on_person(parts[id].material_override)


## lunge and stand go from 0 to 1, arm = how far the sword arm is out.
func move(frames: Dictionary[StringName, Transform3D], lunge: float, stand: float, arm: float) -> void:
	for id: StringName in frames:
		bones.set_bone_pose(_index[id], frames[id])
	for id: StringName in STIFF:
		parts[id].transform = frames[STIFF[id]]
	var body := Vector3((1.0 - lunge) * (1.0 - stand), lunge * (1.0 - stand), stand)
	var sleeve := Vector3((1.0 - arm) * (1.0 - stand), arm * (1.0 - stand), stand)
	for id: StringName in parts:
		parts[id].set_instance_shader_parameter(&"pose", body)
	for id: StringName in [&"jacket", &"breeches", &"strap", &"patch_name", &"patch_arm", &"patch_thigh_r", &"patch_thigh_l"]:
		var m: MeshInstance3D = parts[id]
		for i: int in 3: # guard, guard_arm, lunge, lunge_arm, stand, stand_arm
			m.set_blend_shape_value(i * 2, body[i])
			m.set_blend_shape_value(i * 2 + 1, sleeve[i])


func _piece(id: StringName) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = String(id).to_pascal_case()
	m.mesh = load(AT + id + ".res")
	m.material_override = material_of(id)
	parts[id] = m
	return m


static func material_of(id: StringName) -> Material:
	match id:
		&"own_silver":
			return _metal(Color(0.72, 0.74, 0.78), 0.32)
		&"neck", &"hand_l":
			return skin_colour()
		&"glove_r", &"cuff_r":
			return leather()
		&"sole_r", &"sole_l":
			return cloth(Color(0.42, 0.40, 0.37), 0.0, 0.0, 0.8, 0.3)
		&"club_wire", &"own_wire":
			return wire()
		&"club_dark", &"own_dark":
			return ClubParts.paint(Color(0.010, 0.012, 0.016), 0.95)
		&"club_trim":
			return cloth(Color(0.045, 0.048, 0.055), 0.0, 0.0, 0.5, 0.4)
		&"club_strap":
			return cloth(Color(0.52, 0.54, 0.58), 0.5, 1.0)
		&"club_lining":
			return cloth(Color(0.62, 0.64, 0.68), 0.6)
		&"own_frame", &"own_shell":
			return lacquer()
		&"hair", &"strands":
			return dark_hair()
	return cloth(Color(0.93, 0.935, 0.94))


static func cloth(colour: Color, threads: float = 1.0, ribs: float = 0.0, rough: float = 0.9, gloss: float = 0.18) -> ShaderMaterial:
	return _once("cloth%s%s%s%s" % [colour, threads, ribs, rough], func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load(AT + "fencer_cloth.gdshader")
		mat.set_shader_parameter("tint", colour)
		mat.set_shader_parameter("threads", threads)
		mat.set_shader_parameter("ribs", ribs)
		mat.set_shader_parameter("rough", rough)
		mat.set_shader_parameter("gloss", gloss)
		mat.set_shader_parameter("crease", ClubParts.cotton().get_shader_parameter("crease"))
		return mat)


static func leather() -> ShaderMaterial:
	return cloth(Color(0.90, 0.90, 0.885), 0.25, 0.0, 0.62, 0.38)


## Old knitting: thick ribs from top to bottom.
static func knit(colour: Color) -> ShaderMaterial:
	return _once("knit%s" % colour, func() -> Material:
		var mat: ShaderMaterial = cloth(colour, 1.0, 0.0, 0.96, 0.10).duplicate()
		mat.set_shader_parameter("knitted", 1.0)
		return mat)


## A face or old hands: the colours are in the points.
static func face() -> ShaderMaterial:
	return _once("face", func() -> Material:
		var mat: ShaderMaterial = cloth(Color.WHITE, 0.0, 0.0, 0.62, 0.12).duplicate()
		mat.set_shader_parameter("skin", 1.0)
		return mat)


static func white_hair() -> StandardMaterial3D:
	return _once("white_hair", func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(Color.WHITE, 0.62)
		m.vertex_color_use_as_albedo = true
		m.metallic_specular = 0.35
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)


static func eye() -> StandardMaterial3D:
	return _once("eye", func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(Color.WHITE, 0.12)
		m.vertex_color_use_as_albedo = true
		return m)


static func skin_colour() -> StandardMaterial3D:
	return _once("skin", func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(SKIN, 0.60)
		m.metallic_specular = 0.12
		return m)


static func lacquer() -> StandardMaterial3D:
	return _once("lacquer", func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(Color(0.040, 0.070, 0.185), 0.55)
		m.metallic_specular = 0.22
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)


static func dark_hair() -> StandardMaterial3D:
	return _once("dark_hair", func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(Color(0.052, 0.052, 0.066), 0.66)
		m.vertex_color_use_as_albedo = true
		m.metallic_specular = 0.10
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)


static func wire() -> ShaderMaterial:
	return _once("mask_wire", func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load(AT + "mask_wire.gdshader")
		return mat)


static func _metal(colour: Color, rough: float) -> StandardMaterial3D:
	return _once("metal%s%s" % [colour, rough], func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(colour, rough, 0.8)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)


static func _patch(file: String) -> StandardMaterial3D:
	return _once(file, func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(Color.WHITE, 0.8)
		m.albedo_texture = load(AT + file + ".png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.render_priority = 1
		return m)


## People get their light from person_light.gdshaderinc: soft, with soft shadows that are baked for each pose.
## They still throw a real shadow on the floor.
static func on_person(from: Material) -> Material:
	if from == null or from.has_meta(&"on_person"):
		return from
	return _once("person%d" % from.get_instance_id(), func() -> Material:
		var m := ShaderMaterial.new()
		if from is ShaderMaterial:
			m = from.duplicate()
			m.shader = _person_shader((from as ShaderMaterial).shader.resource_path, "PERSON")
		else:
			var old: BaseMaterial3D = from
			var print_: Texture2D = old.albedo_texture
			m.shader = _person_shader(AT + "fencer_cloth.gdshader", "PERSON" if print_ == null else "PERSON PATCH")
			m.set_shader_parameter("tint", old.albedo_color)
			m.set_shader_parameter("threads", 0.0)
			m.set_shader_parameter("rough", old.roughness)
			m.set_shader_parameter("gloss", old.metallic_specular)
			m.set_shader_parameter("metal", 1.0 if old.metallic > 0.5 else 0.0)
			if print_ != null:
				m.set_shader_parameter("picture", print_)
				m.render_priority = 1
		m.set_meta(&"on_person", true)
		return m)


static func _person_shader(path: String, words: String) -> Shader:
	var key: String = path + words
	if not _shaders.has(key):
		var s := Shader.new()
		var code: String = (load(path) as Shader).code
		for word: String in words.split(" "):
			code = code.replace("shader_type spatial;", "shader_type spatial;\n#define %s" % word)
		s.code = code
		_shaders[key] = s
	return _shaders[key]


static func _once(id: String, make: Callable) -> Material:
	if not _kept.has(id) or not is_instance_valid(_kept[id]):
		_kept[id] = make.call()
	return _kept[id]
