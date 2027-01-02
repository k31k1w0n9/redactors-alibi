extends RefCounted

## Who wears what in the club (look/club-gear-plan.md). The shapes come from tools/club/people/make_people.sh.
## fencing_figure.gd moves the bones. This file only puts the clothes on them.

const AT: String = "res://scenes/club/people/"
## Two bodies: Hale is lean and quick, Corinne Sterling is tall with broad shoulders. Each one has clothes that fell over this body.
const BODIES: Dictionary[StringName, Dictionary] = {
	&"hale": {"rest": preload("res://scenes/fencing/fencer_rest_hale.gd"), "at": AT + "hale/"},
	&"sterling": {"rest": preload("res://scenes/fencing/fencer_rest.gd"), "at": AT},
}
const SELF_LAYER_BIT: int = 2 # what your own eyes don't see: your head

## Pieces that bend with the body, and pieces that sit on one bone.
const SOFT: Array[StringName] = [&"jacket", &"breeches", &"strap", &"socks", &"neck", &"hand_l", &"glove_r", &"glove_own", &"cuff_r", &"patch_name", &"patch_arm", &"patch_thigh_r", &"patch_thigh_l", &"patch_elbow", &"high_r", &"high_l", &"shadow"]
const STIFF: Dictionary[StringName, StringName] = {
	&"shoe_r": &"foot_r", &"sole_r": &"foot_r", &"shoe_l": &"foot_l", &"sole_l": &"foot_l", &"highsole_r": &"foot_r", &"highsole_l": &"foot_l",
	&"club_dark": &"head", &"club_lining": &"head", &"club_band": &"head", &"club_trim": &"head", &"club_bib": &"head", &"club_rivets": &"head", &"club_strap": &"head", &"club_tongue": &"head", &"club_wire": &"head",
	&"own_dark": &"head", &"own_lining": &"head", &"own_shell": &"head", &"own_frame": &"head", &"own_bib": &"head", &"own_silver": &"head", &"own_plate": &"head", &"own_straps": &"head", &"own_wire": &"head",
	&"cap": &"head", &"hair": &"head", &"strands": &"head",
}
const PEOPLE_LAYER: int = 8 # the light through the windows leaves this layer out: see on_person()
const SKIN := Color(0.91, 0.700, 0.620) # warm in the blue light of the hall, as in Keiki's picture 01
const STEEL := Color(0.405, 0.425, 0.45)
const PLAIN_STEEL := Color(0.500, 0.515, 0.535) # the round front of a club mask: plain wire
const BLUE_STEEL := Color(0.135, 0.185, 0.285) # Sterling's own colour. It is darker than the club's: nobody can say who looks out of it
const BLUE_WIRE := Color(0.330, 0.385, 0.485) # the round front of it: you look through it, so it needs a little more light to read as wire

## Gloves. Three kinds, and you see at once which is which (Keiki, 2 January 2027). Where each colour ends is in the points: see glove.py.
## Old club gloves are plain and pale, grey from years of hands. Sterling's own has the layout of an old Leon Paul glove, without the name.
## The left-hand glove on Mr. Varga's bench is the only one with black finger tips and a ribbed patch. It is a hint, so nobody else may wear one like it.
const OLD_LEATHER := Color(0.880, 0.862, 0.815)
const BLUE_SUEDE := Color(0.235, 0.350, 0.455)
const BLACK_LEATHER := Color(0.046, 0.047, 0.053)
const BLACK_PAD := Color(0.050, 0.053, 0.066)

## Shoes that you could buy in America by 2005 (look/fencer-head-to-toe.md): the shoe, its leather guards, the small piece at the heel, the sole and the rubber under it.
const NEW_SHOE: Array[Color] = [Color(0.955, 0.960, 0.965), Color(0.665, 0.690, 0.725), Color(0.050, 0.080, 0.190), Color(0.860, 0.865, 0.865), Color(0.470, 0.430, 0.370)]
const GREY_SHOE: Array[Color] = [Color(0.640, 0.660, 0.685), Color(0.520, 0.540, 0.565), Color(0.520, 0.540, 0.565), Color(0.500, 0.460, 0.400), Color(0.500, 0.460, 0.400)]
const OLD_SHOE: Array[Color] = [Color(0.880, 0.860, 0.810), Color(0.790, 0.765, 0.705), Color(0.790, 0.765, 0.705), Color(0.760, 0.735, 0.670), Color(0.520, 0.465, 0.385)]

## jacket, breeches, socks, shoes, mask, hair or cap, what is on the back, and the badge.
const WEARS: Dictionary[StringName, Dictionary] = {
	&"hale": {"body": &"hale", "jacket": Color(0.938, 0.930, 0.902), "breeches": Color(0.958, 0.958, 0.956), "socks": Color(0.94, 0.938, 0.932), "shoes": GREY_SHOE, "glove": &"old", "glove_colour": OLD_LEATHER, "mask": &"club", "head": &"hair", "name": "patch_guest", "badge": "", "thighs": false},
	&"sterling": {"body": &"sterling", "jacket": Color(0.972, 0.970, 0.966), "breeches": Color(0.972, 0.970, 0.966), "socks": Color(0.965, 0.963, 0.958), "shoes": NEW_SHOE, "glove": &"own", "glove_colour": Color(0.955, 0.955, 0.950), "mask": &"own", "head": &"cap", "cap": Color(0.030, 0.042, 0.085), "name": "patch_sterling", "badge": "patch_shield", "thighs": true},
	&"member": {"body": &"sterling", "jacket": Color(0.89, 0.87, 0.83), "breeches": Color(0.89, 0.87, 0.83), "socks": Color(0.85, 0.85, 0.84), "shoes": OLD_SHOE, "high": true, "glove": &"old", "glove_colour": Color(0.850, 0.826, 0.772), "mask": &"club", "head": &"cap", "cap": Color(0.93, 0.935, 0.94), "name": "", "badge": "patch_club", "thighs": false, "mended": true},
}

static var _kept: Dictionary[String, Material] = {}
static var _shaders: Dictionary[String, Shader] = {}
static var _hall_at := Vector3(240.0, 0.0, 0.0)

var bones := Skeleton3D.new()
var parts: Dictionary[StringName, MeshInstance3D] = {}
var body: StringName = &""
var _index: Dictionary[StringName, int] = {}
var _under: Array[TouchShadow] = []


## Builds the skeleton and all pieces of this body under the figure.
func put_on(figure: Node3D, hidden_from_you: bool, which: StringName) -> void:
	body = which
	var frames: Dictionary[StringName, Transform3D] = BODIES[body].rest.FRAME
	figure.add_child(bones)
	var skin := Skin.new()
	for id: StringName in frames:
		_index[id] = bones.add_bone(id)
		bones.set_bone_rest(_index[id], frames[id])
		skin.add_bind(_index[id], frames[id].affine_inverse())
	for id: StringName in SOFT:
		if not ResourceLoader.exists(BODIES[body].at + id + ".res"): # only the other member has high shoes
			continue
		var m: MeshInstance3D = _piece(id)
		bones.add_child(m)
		m.skin = skin
		m.skeleton = NodePath("..")
		if id == &"shadow": # a plain body inside the clothes throws the shadow, so that the folds have no spots
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		elif id != &"hand_l" and id != &"glove_r" and id != &"glove_own" and id != &"cuff_r":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for id: StringName in STIFF:
		if not ResourceLoader.exists(BODIES[body].at + id + ".res"): # Hale has no cap, and Sterling's hair never shows
			continue
		var m: MeshInstance3D = _piece(id)
		figure.add_child(m)
		if id == &"strands": # thin hair would draw dark fingers on the white back
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if hidden_from_you and STIFF[id] == &"head":
			m.layers = SELF_LAYER_BIT
	for id: StringName in [&"sole_r", &"sole_l", &"highsole_r", &"highsole_l"]: # the shoes really touch the strip
		if parts.has(id):
			_under.append(TouchShadow.below(figure, parts[id], 0.0))
	if hidden_from_you:
		parts[&"neck"].layers = SELF_LAYER_BIT
	for id: StringName in parts:
		if id != &"shadow" and parts[id].layers == 1:
			parts[id].layers = PEOPLE_LAYER


## Takes everything away again: somebody with another body comes.
func take_off() -> void:
	for id: StringName in parts:
		parts[id].queue_free()
	parts.clear()
	for s: TouchShadow in _under:
		s.queue_free()
	_under.clear()
	bones.queue_free()


func dress(who: StringName) -> void:
	var w: Dictionary = WEARS[who]
	for id: StringName in parts:
		var name: String = id
		if name.begins_with("club_") or name.begins_with("own_"):
			parts[id].visible = name.begins_with(String(w.mask) + "_")
	if parts.has(&"cap"):
		parts[&"cap"].visible = w.head == &"cap"
		parts[&"cap"].material_override = cloth(w.get("cap", Color.WHITE))
	parts[&"jacket"].material_override = cloth(w.jacket)
	parts[&"breeches"].material_override = cloth(w.breeches)
	parts[&"strap"].material_override = cloth(w.breeches)
	parts[&"socks"].material_override = cloth(w.socks, 0.6)
	for side: String in ["_r", "_l"]:
		for high: bool in [false, true]:
			var upper := StringName(("high" if high else "shoe") + side)
			var sole := StringName(("highsole" if high else "sole") + side)
			if not parts.has(upper):
				continue
			parts[upper].visible = high == w.get("high", false)
			parts[sole].visible = parts[upper].visible
			parts[upper].material_override = shoe(w.shoes[0], w.shoes[1], w.shoes[2], 0.62, 0.30)
			parts[sole].material_override = shoe(w.shoes[3], w.shoes[4], w.shoes[4], 0.80, 0.16)
	parts[&"glove_r"].visible = w.glove == &"old"
	parts[&"glove_r"].material_override = old_glove(w.glove_colour)
	if parts.has(&"glove_own"): # Sterling's body wears two gloves: the other member an old one of the club, she her own
		parts[&"glove_own"].visible = w.glove == &"own"
		parts[&"glove_own"].material_override = own_glove(w.glove_colour)
	parts[&"cuff_r"].material_override = old_glove(w.glove_colour) if w.glove == &"old" else glove_cloth(w.glove_colour)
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
	if parts.has(&"patch_elbow"):
		parts[&"patch_elbow"].visible = w.get("mended", false)
		parts[&"patch_elbow"].material_override = _patch("patch_elbow")
	for id: StringName in parts:
		parts[id].material_override = on_person(parts[id].material_override)


## lunge and stand go from 0 to 1, arm = how far the sword arm is out, hang = how far it hangs down between two touches: then its sleeve has the folds of somebody who stands.
func move(frames: Dictionary[StringName, Transform3D], lunge: float, stand: float, arm: float, hang: float = 0.0) -> void:
	for id: StringName in frames:
		bones.set_bone_pose(_index[id], frames[id])
	for id: StringName in STIFF:
		if parts.has(id):
			parts[id].transform = frames[STIFF[id]]
	var whole := Vector3((1.0 - lunge) * (1.0 - stand), lunge * (1.0 - stand), stand)
	var down: float = maxf(stand, hang)
	var sleeve := Vector3((1.0 - arm) * (1.0 - down), arm * (1.0 - down), down)
	for id: StringName in parts:
		parts[id].set_instance_shader_parameter(&"pose", whole)
		parts[id].set_instance_shader_parameter(&"pose_arm", sleeve)
	for id: StringName in [&"jacket", &"breeches", &"strap", &"cuff_r", &"patch_name", &"patch_arm", &"patch_thigh_r", &"patch_thigh_l", &"patch_elbow"]:
		if not parts.has(id):
			continue
		var m: MeshInstance3D = parts[id]
		for i: int in 3: # guard, guard_arm, lunge, lunge_arm, stand, stand_arm
			m.set_blend_shape_value(i * 2, whole[i])
			m.set_blend_shape_value(i * 2 + 1, sleeve[i])


func _piece(id: StringName) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = String(id).to_pascal_case()
	m.mesh = load(BODIES[body].at + id + ".res")
	m.material_override = material_of(id)
	parts[id] = m
	return m


static func material_of(id: StringName) -> Material:
	match id:
		&"own_silver", &"club_rivets":
			return _metal(Color(0.72, 0.74, 0.78), 0.32)
		&"neck", &"hand_l":
			return skin_colour()
		&"glove_r":
			return old_glove()
		&"glove_own":
			return own_glove()
		&"cuff_r":
			return glove_cloth()
		&"club_wire":
			return wire(PLAIN_STEEL)
		&"club_band":
			return wire(STEEL, true)
		&"own_wire":
			return wire(BLUE_WIRE)
		&"own_shell":
			return wire(BLUE_STEEL, true)
		&"club_dark", &"own_dark": # what you see of a face: only that somebody is there
			var somebody: ShaderMaterial = cloth(Color(0.30, 0.265, 0.25), 0.0, 0.0, 0.9, 0.03)
			somebody.set_meta(&"fill", 0.50)
			return somebody
		&"club_trim":
			return cloth(Color(0.034, 0.036, 0.041), 0.7, 0.0, 0.95, 0.04) # a flat band of black cloth
		&"club_strap":
			return cloth(Color(0.98, 0.98, 0.96), 0.5, 1.0)
		&"club_lining", &"own_lining":
			return black_cloth()
		&"own_frame":
			return cloth(Color(0.036, 0.054, 0.115), 0.7, 0.0, 0.95, 0.04)
		&"own_plate", &"own_straps":
			return lacquer()
		&"hair":
			return dark_hair()
		&"strands":
			return strips(Color(0.026, 0.028, 0.038), Color(0.085, 0.092, 0.120), 0.085, 0.030)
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


## The white cloth of a glove and its cuff: finer than the cloth of a jacket.
static func glove_cloth(colour := Color(0.90, 0.90, 0.885)) -> ShaderMaterial:
	return cloth(colour, 0.6, 0.0, 0.88, 0.12)


## An old glove of the club: soft pale leather. The grey places come with the points.
static func old_glove(colour := OLD_LEATHER) -> ShaderMaterial:
	return cloth(colour, 0.35, 0.0, 0.74, 0.22)


## Sterling's own glove: white suede on the back, blue suede in the hand, along the front of the fingers and as a strip beside the first finger.
static func own_glove(colour := Color(0.955, 0.955, 0.950)) -> ShaderMaterial:
	return _once("own_glove%s" % colour, func() -> Material:
		var mat: ShaderMaterial = cloth(colour, 0.9, 0.0, 0.94, 0.08).duplicate()
		mat.set_shader_parameter("shoe", 1.0)
		mat.set_shader_parameter("guard", BLUE_SUEDE)
		mat.set_shader_parameter("heel", colour)
		return mat)


## The glove that is a hint: white cloth, black leather on the finger tips, the thumb and the palm, and a dark pad with ribs at the edge of the little finger.
## The layout is from Keiki's photo of 2 January 2027, without the brand. There is only one in the whole club.
static func hint_glove(colour := Color(0.90, 0.90, 0.885)) -> ShaderMaterial:
	return _once("hint_glove%s" % colour, func() -> Material:
		var mat: ShaderMaterial = glove_cloth(colour).duplicate()
		mat.set_shader_parameter("shoe", 1.0)
		mat.set_shader_parameter("ribbed", 1.0)
		mat.set_shader_parameter("guard", BLACK_LEATHER)
		mat.set_shader_parameter("heel", BLACK_PAD)
		return mat)


## The guard of a sword: a dark steel bowl, see fencer_cloth.gdshader.
static func bowl() -> ShaderMaterial:
	return _once("bowl", func() -> Material:
		var mat: ShaderMaterial = cloth(Color(1.0, 1.0, 1.0), 0.0, 0.0, 0.3, 0.5).duplicate()
		mat.set_shader_parameter("bowl", 1.0)
		return mat)


## One mesh, three colours: the points know where the leather guards around the toe, the laces and the heel begin.
static func shoe(main: Color, guard: Color, heel: Color, rough: float, gloss: float) -> ShaderMaterial:
	return _once("shoe%s%s%s" % [main, guard, heel], func() -> Material:
		var mat: ShaderMaterial = cloth(main, 0.15, 0.0, rough, gloss).duplicate()
		mat.set_shader_parameter("shoe", 1.0)
		mat.set_shader_parameter("guard", guard)
		mat.set_shader_parameter("heel", heel)
		return mat)


## Old knitting: a few broad, calm ribs from top to bottom.
static func knit(colour: Color) -> ShaderMaterial:
	return _once("knit%s" % colour, func() -> Material:
		var mat: ShaderMaterial = cloth(colour, 1.0, 0.0, 0.96, 0.10).duplicate()
		mat.set_shader_parameter("knitted", 0.55)
		return mat)


## A face or old hands: the colours are in the points.
static func face() -> ShaderMaterial:
	return _once("face", func() -> Material:
		var mat: ShaderMaterial = cloth(Color.WHITE, 0.0, 0.0, 0.68, 0.10).duplicate()
		mat.set_shader_parameter("skin", 1.0)
		return mat)


## A face whose lines, eyelids and colours are painted, like the faces of the other people in the game.
static func painted_face(picture: Texture2D) -> ShaderMaterial:
	return _once("painted%s" % picture.resource_path, func() -> Material:
		var mat: ShaderMaterial = cloth(Color.WHITE, 0.0, 0.0, 0.72, 0.10).duplicate()
		mat.set_shader_parameter("fill", 0.115)
		mat.set_meta(&"painted", picture) # on_person() gives it to the shader
		return mat)


## Hair in strips with soft ends: see person_hair.gdshader.
static func strips(dark: Color, light: Color, shine: float, hangs: float = 0.0, soft_root: float = 0.0) -> ShaderMaterial:
	return _once("strips%s" % light, func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load(AT + ("person_hair_combed.gdshader" if soft_root > 0.0 else "person_hair.gdshader"))
		mat.set_shader_parameter("strands", load(AT + "hair_strips.png"))
		mat.set_shader_parameter("dark", dark)
		mat.set_shader_parameter("light", light)
		mat.set_shader_parameter("shine_power", shine)
		mat.set_shader_parameter("hangs", hangs)
		mat.set_shader_parameter("soft_root", soft_root)
		mat.set_meta(&"on_person", true)
		return mat)


static func white_hair() -> StandardMaterial3D:
	return _once("white_hair", func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(Color.WHITE, 0.62)
		m.vertex_color_use_as_albedo = true
		m.metallic_specular = 0.35
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.metallic_specular = 0.05 # dull: it never shines behind the wire
		return m)


static func eye() -> StandardMaterial3D:
	return _once("eye", func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(Color.WHITE, 0.12)
		m.vertex_color_use_as_albedo = true
		m.set_meta(&"fill", 0.34)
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


## The cushion inside a mask.
static func black_cloth() -> StandardMaterial3D:
	return _once("black_cloth", func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(Color(0.014, 0.016, 0.020), 0.95)
		m.vertex_color_use_as_albedo = true
		m.metallic_specular = 0.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)


static func dark_hair() -> StandardMaterial3D:
	return _once("dark_hair", func() -> Material:
		var m: StandardMaterial3D = ClubParts.paint(Color(0.024, 0.026, 0.034), 0.80)
		m.vertex_color_use_as_albedo = true
		m.metallic_specular = 0.10
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)


## The wire of a mask: the round front that you look through, or the band around the head with black cloth behind it.
static func wire(steel: Color, band: bool = false) -> ShaderMaterial:
	return _once("mask_wire%s%s" % [steel, band], func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load(AT + ("mask_band.gdshader" if band else "mask_wire.gdshader"))
		mat.set_shader_parameter("steel", steel)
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
			m.shader = _person_shader((from as ShaderMaterial).shader.resource_path, "PERSON PAINTED" if from.has_meta(&"painted") else "PERSON")
			if from.has_meta(&"painted"):
				m.set_shader_parameter("picture", from.get_meta(&"painted"))
			if from.has_meta(&"fill"):
				m.set_shader_parameter("fill", from.get_meta(&"fill"))
		else:
			var old: BaseMaterial3D = from
			var print_: Texture2D = old.albedo_texture
			m.shader = _person_shader(AT + "fencer_cloth.gdshader", "PERSON" if print_ == null else "PERSON PATCH")
			m.set_shader_parameter("tint", old.albedo_color)
			m.set_shader_parameter("threads", 0.0)
			m.set_shader_parameter("rough", old.roughness)
			m.set_shader_parameter("gloss", old.metallic_specular)
			m.set_shader_parameter("metal", 1.0 if old.metallic > 0.5 else 0.0)
			m.set_shader_parameter("fill", old.get_meta(&"fill", 0.0))
			if print_ != null:
				m.set_shader_parameter("picture", print_)
				m.render_priority = 1
		m.set_meta(&"on_person", true)
		m.set_shader_parameter("hall_at", _hall_at)
		return m)


## Where the hall stands in the world, so that people get brighter in the light of a window.
static func stand_in(hall_at: Vector3) -> void:
	_hall_at = hall_at
	for m: Variant in _kept.values():
		if is_instance_valid(m) and m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("hall_at", hall_at)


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


## A blade or a cord that stays a clean line from far away: see thin_line.gdshader.
static func thin(light: Color, dark: Color, shine: float = 0.0) -> ShaderMaterial:
	return _once("thin%s" % light, func() -> Material:
		var mat := ShaderMaterial.new()
		mat.shader = load(AT + "thin_line.gdshader")
		mat.set_shader_parameter("light_side", light)
		mat.set_shader_parameter("dark_side", dark)
		mat.set_shader_parameter("shine", shine)
		return mat)


## The band for it, as the arrays of a mesh. wide = half the width in metres, at the beginning and at the end.
static func line(path: PackedVector3Array, wide_from: float, wide_to: float) -> Array:
	var verts := PackedVector3Array()
	var ways := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	var n: int = path.size()
	for i: int in range(n):
		var way: Vector3 = (path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized()
		for s: float in [-1.0, 1.0]:
			verts.append(path[i])
			ways.append(way)
			uv.append(Vector2(s, lerpf(wide_from, wide_to, float(i) / float(n - 1))))
		if i > 0:
			var k: int = i * 2
			index.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	return arrays


static func _once(id: String, make: Callable) -> Material:
	if not _kept.has(id) or not is_instance_valid(_kept[id]):
		_kept[id] = make.call()
	return _kept[id]
