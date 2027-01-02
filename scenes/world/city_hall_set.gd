class_name CityHallSet
extends RefCounted

## The City Hall set: what every room of the building has in common, written down once. Keiki, 26 December 2026: Sterling's office looked
## like another building. So walls, floor, skirting, ceiling, lamp, windows and doors are the same everywhere, and only a few pieces of
## furniture say who is better paid.
## Used by Office 304, Sterling's office, the hall and the hall of the first minute. Use it for Hale's office too.

const PROPS: String = "res://assets/environment/props/prop_%s.glb"
const PLASTER: String = "res://assets/environment/textures/plaster_office304/"

const CEILING: float = 2.655                # metres above the floor
const SKIRTING := Vector2(0.112, 0.017)     # how high, how thick
const LAMP: String = "pendant_cone_v2"      # the hanging metal lamp
const LAMP_SIZE: float = 1.064
const DOOR: String = "door_hall"            # a painted door with ribbed glass in its top half. Never door_304: its scratch and oil are clue P-06
const WINDOW: String = "window_grey_blinds"
const RAIL := Vector3(0.96, 0.034, 0.024)   # in the hall: how high it runs, how wide, how far it stands out
const EDGE := Vector2(0.058, 0.030)         # under the ceiling of the hall: how high, how thick
const LAYER_LAMP: int = 2                   # the metal shade is not lit by its own bulb
const SIGN_HIGH: float = 1.524              # the middle of a room number: 60 inches over the floor, on the side of the door knob (American law since 1991)
const SOCKET_HIGH: float = 0.42             # the middle of a wall socket
const SWITCH_SIZE: float = 0.86             # so its plate is 2 3/4 x 4 1/2 inches, like every light switch in America
## The numbers for blind people, as raised dots: 1 2 3 go down on the left, 4 5 6 on the right. "#" says that a number comes
const BRAILLE: Dictionary = {"#": [3, 4, 5, 6], "1": [1], "2": [1, 2], "3": [1, 4], "4": [1, 4, 5], "5": [1, 5], "6": [1, 2, 4], "7": [1, 2, 4, 5], "8": [1, 2, 5], "9": [2, 4], "0": [2, 4, 5],
	"A": [1], "C": [1, 4], "E": [1, 5], "I": [2, 4], "L": [1, 2, 3], "O": [1, 3, 5], "R": [1, 2, 3, 5], "S": [2, 3, 4], "T": [2, 3, 4, 5], " ": []}


static func wall() -> StandardMaterial3D:
	return Office304Builder.painted_mat(PLASTER, Color(1.0, 0.957, 0.925), 0.52, 0.32)


static func floor_tiles() -> StandardMaterial3D:
	return Office304Builder.pbr_mat("large_floor_tiles_02", Color(0.20, 0.30, 0.40), Vector3(0.50, 0.50, 0.50), 0.56, 0.05, 0.50)


static func skirting() -> StandardMaterial3D:
	return Office304Builder.matte_mat(Color(0.165, 0.227, 0.286), 0.5)


## The hall: the lower part of its walls is a darker blue, with a thin dark rail between the two tones
static func hall_low() -> StandardMaterial3D:
	return Office304Builder.painted_mat(PLASTER, Color(0.50, 0.53, 0.58), 0.52, 0.32)


## Paints the lower half of a hall wall and puts rail and skirting on it. a, b = the two ends of the wall on the floor, out = away from the wall
static func dress_hall_wall(parent: Node3D, part_name: String, a: Vector3, b: Vector3, out: Vector3) -> void:
	var middle: Vector3 = (a + b) * 0.5
	var along: Vector3 = (b - a).abs()
	var low: float = RAIL.x - RAIL.y * 0.5
	for part: Array in [
		["Low", low * 0.5, low, 0.006, hall_low()],
		["Rail", RAIL.x, RAIL.y, RAIL.z, skirting()],
		["Skirting", SKIRTING.x * 0.5, SKIRTING.x, SKIRTING.y, skirting()],
	]:
		var mi := MeshInstance3D.new()
		mi.name = str(part[0]) + part_name
		var box := BoxMesh.new()
		var thick: float = part[3]
		box.size = along + out.abs() * thick + Vector3(0.0, part[2], 0.0)
		mi.mesh = box
		mi.material_override = part[4]
		mi.position = middle + out * thick * 0.5 + Vector3(0.0, part[1], 0.0)
		parent.add_child(mi)


## The thin dark edge between a wall of the hall and its ceiling (Keiki's picture 3 of 26 December). It runs over the doors too
static func dark_edge(parent: Node3D, part_name: String, a: Vector3, b: Vector3, out: Vector3, ceiling: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Edge" + part_name
	var box := BoxMesh.new()
	box.size = (b - a).abs() + out.abs() * EDGE.y + Vector3(0.0, EDGE.x, 0.0)
	mi.mesh = box
	mi.material_override = skirting()
	mi.position = (a + b) * 0.5 + out * EDGE.y * 0.5 + Vector3(0.0, ceiling - EDGE.x * 0.5, 0.0)
	parent.add_child(mi)


## The light behind the ribbed glass: brighter where the lamp hangs, dark at the edges, broken by the ribs as in the other office doors.
static func ribbed_glow() -> ImageTexture:
	const RIBS: int = 38
	var size := Vector2i(912, 160)
	var img: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	var columns := PackedFloat32Array()
	for x: int in range(size.x):
		var in_rib: float = fposmod(float(x) * RIBS / size.x, 1.0) * 2.0 - 1.0 # -1 to 1 across one rib
		var uneven: float = 0.94 + 0.06 * sin(floorf(float(x) * RIBS / size.x) * 2.4)
		columns.append((0.46 + 0.54 * sqrt(maxf(0.0, 1.0 - in_rib * in_rib))) * (0.86 + 0.14 * in_rib) * uneven)
	for y: int in range(size.y):
		for x: int in range(size.x):
			var off := Vector2(float(x) / size.x - 0.58, (float(y) / size.y - 0.30) * 0.80)
			var glow: float = lerpf(1.0, 0.13, smoothstep(0.0, 0.82, off.length()))
			var v: float = glow * columns[x]
			img.set_pixel(x, y, Color(v, v * 0.985, v * 0.96))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## The number or the name beside a door, on the side of the knob. at = on the wall, yaw = where it looks. Never call it for 303 outside the first minute
static func room_sign(parent: Node3D, at: Vector3, yaw: float, number: String) -> Node3D:
	var plate := (load(PROPS % "door_plate") as PackedScene).instantiate() as Node3D
	plate.name = "RoomSign" + number.to_pascal_case()
	plate.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled_local(Vector3.ONE * 1.25), Vector3(at.x, SIGN_HIGH, at.z))
	parent.add_child(plate)
	var text := Label3D.new()
	text.name = "RoomNumber"
	text.text = number
	text.font = PaperLook.print_font()
	text.font_size = 128
	text.pixel_size = 0.00050 if number.length() < 4 else 0.00029 # letters 5/8 inch high at least
	text.outline_size = 0
	text.modulate = Color(0.62, 0.68, 0.72)
	text.shaded = true
	text.double_sided = false
	text.position = Vector3(0.0, 0.0085, 0.0108)
	plate.add_child(text)
	var dots: PackedVector2Array = []
	var written: String = "#" + number if number.is_valid_int() else number.replace(" ", " #")
	for i: int in range(written.length()):
		for dot: int in BRAILLE[written[i]]:
			dots.append(Vector2((i - (written.length() - 1) * 0.5) * 0.0062 + (0.0023 if dot > 3 else 0.0) - 0.00115, -0.0395 - 0.0023 * ((dot - 1) % 3)))
	var ball := SphereMesh.new()
	ball.radius = 0.00075
	ball.height = 0.0015
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = Office304Builder.matte_mat(text.modulate, 0.5)
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = ball
	field.instance_count = dots.size()
	for i: int in range(dots.size()):
		field.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(dots[i].x, dots[i].y, 0.0100)))
	var raised := MultiMeshInstance3D.new()
	raised.name = "RaisedDots"
	raised.multimesh = field
	raised.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.add_child(raised)
	return plate


## A wall socket or a phone plug near the floor. at = on the wall, yaw = where it looks
static func wall_plate(parent: Node3D, at: Vector3, yaw: float, phone: bool = false) -> Node3D:
	var plate := (load(PROPS % ("phone_jack" if phone else "wall_outlet")) as PackedScene).instantiate() as Node3D
	plate.name = "PhonePlug" if phone else "WallSocket"
	plate.position = Vector3(at.x, SOCKET_HIGH, at.z)
	plate.rotation_degrees.y = yaw
	parent.add_child(plate, true)
	return plate


## The same thing in another color: every part made of that material gets it.
static func paint(thing: Node3D, material: String, color: Color) -> void:
	for n: Node in thing.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src != null and src.resource_name == material:
				var m := src.duplicate() as BaseMaterial3D
				m.albedo_color = color
				mi.set_surface_override_material(i, m)


## A flat light in the ceiling of the hall: a dark frame with a milky pane that shines a little. at = on the ceiling
static func flat_light(parent: Node3D, at: Vector3, size: Vector2 = Vector2(0.60, 1.20), glow: float = 1.6) -> Node3D:
	var light := Node3D.new()
	light.name = "FlatCeilingLight"
	light.position = at
	parent.add_child(light)
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.80, 0.86, 0.90)
	pane.emission_enabled = true
	pane.emission = Color(0.86, 0.93, 0.97)
	pane.emission_energy_multiplier = glow
	for part: Array in [[size + Vector2(0.07, 0.07), 0.030, -0.015, skirting()], [size, 0.004, -0.032, pane]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3((part[0] as Vector2).x, part[1], (part[0] as Vector2).y)
		mi.name = "Glow" if part[3] == pane else "Frame"
		mi.mesh = box
		mi.material_override = part[3]
		mi.position.y = part[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.add_child(mi)
	return light


## A door like the one of Office 304, with light from the hall behind its ribbed glass. at = on the wall, the middle of the door on the floor.
## The room is at +z before it is turned
static func shut_door(parent: Node3D, at: Vector3, yaw: float, glow: float, color: Color) -> Node3D:
	var door := (load(PROPS % DOOR) as PackedScene).instantiate() as Node3D
	door.name = "OfficeDoor"
	door.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw + 180.0)), at - Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.0, 0.0, 0.07))
	parent.add_child(door)
	ribbed_panes(door, glow, color, false)
	return door


## The light of the hall that falls into a room while its door is open: from the top of the door to the floor inside
static func door_light(parent: Node3D, from: Vector3, to: Vector3) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.name = "DoorSpill"
	l.position = from
	l.basis = Basis.looking_at(to - from)
	l.light_color = Office304Look.LOOK["hall_color"]
	l.light_energy = 0.0
	l.spot_range = 6.0
	l.spot_angle = 46.0
	l.light_specular = 0.1
	l.shadow_enabled = true
	l.visible = false
	parent.add_child(l)
	return l


## How strong that light is: 0 = the door is shut, 1 = it is open
static func shine_through_door(light: SpotLight3D, amount: float) -> void:
	light.light_energy = float(Office304Look.LOOK["door_spill"]) * smoothstep(0.15, 1.0, amount)
	light.visible = amount > 0.15


## Puts ribbed glass into the top half of a door of this house, on both sides. glow = the light behind it, 0 = none.
## ribs_in_light = you also see the ribs where light falls on the glass from your side
static func ribbed_panes(door: Node3D, glow: float, color: Color = Color(0.72, 0.84, 0.92), ribs_in_light: bool = true) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.36, 0.40)
	mat.roughness = 0.42
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var ribs: ImageTexture = ribbed_glow()
	if ribs_in_light:
		mat.albedo_texture = ribs
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mat.emission = color
		mat.emission_texture = ribs
		mat.emission_energy_multiplier = glow
	for side: Array in [["RibbedPane", 0.018, 180.0], ["RibbedPaneHall", 0.028, 0.0]]:
		var pane := MeshInstance3D.new()
		pane.name = side[0]
		var quad := QuadMesh.new()
		quad.size = Vector2(0.664, 0.944)
		pane.mesh = quad
		pane.position = Vector3(0.464, 1.460, side[1])
		pane.rotation_degrees.y = side[2]
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.material_override = mat
		(door.find_child("DoorLeaf304", true, false) as Node3D).add_child(pane)


## The hanging lamp with its light: cold, and nothing above the edge of the shade, so the ceiling stays dark.
## bulb = where the bulb hangs. energy = 1 is the lamp of Office 304. stronger_to = the way to the owner of the room, who gets more of its light, or
## zero: the same to all sides
static func hang_lamp(parent: Node3D, bulb: Vector3, energy: float = 1.0, stronger_to := Vector3.ZERO) -> OmniLight3D:
	var model := (load(PROPS % LAMP) as PackedScene).instantiate() as Node3D
	model.name = "HangingLamp"
	model.position = bulb - Vector3(0.0, 0.012, 0.0)
	model.scale = Vector3.ONE * LAMP_SIZE
	parent.add_child(model)
	var look: Dictionary = Office304Look.LOOK
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = LAYER_LAMP
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null or not src.resource_name in ["PendantBulb", "WhiteEnamel"]:
				continue
			var m := src.duplicate() as StandardMaterial3D
			m.emission_enabled = true
			m.emission_energy_multiplier = float(look["pendant_bulb_glow"] if src.resource_name == "PendantBulb" else look["pendant_inside_glow"])
			if src.resource_name == "WhiteEnamel":
				m.emission = look["pendant_inside_color"]
			mi.set_surface_override_material(i, m)
	var l := OmniLight3D.new()
	l.name = "HangingLampLight"
	l.position = bulb
	l.light_color = look["pendant_color"]
	l.light_energy = float(look["pendant_energy"]) * energy
	l.omni_range = look["pendant_range"]
	l.omni_attenuation = look["pendant_attenuation"]
	l.light_size = look["pendant_size"]
	l.shadow_enabled = true
	l.shadow_bias = 0.03
	l.shadow_blur = 1.2
	l.light_specular = 0.10
	l.light_cull_mask = 0xFFFFF & ~LAYER_LAMP
	if stronger_to == Vector3.ZERO:
		var even: Dictionary = look.duplicate()
		even["side"] = 0.0
		l.light_projector = Office304Look.shade_map(even)
	else:
		l.light_projector = Office304Look.shade_map()
		l.rotation.y = atan2(-stronger_to.x, -stronger_to.z)
	parent.add_child(l)
	return l
