class_name CityHallSet
extends RefCounted

## The City Hall set: what every room of the building has in common, written down once. Keiki, 26 December 2026: Marsh's office looked
## like another building. So walls, floor, skirting, ceiling, lamp, windows and doors are the same everywhere, and only a few pieces of
## furniture say who is better paid.
## Used by Office 304, Marsh's office, the hall and the hall of the first minute. Use it for Hale's office too.

const PROPS: String = "res://assets/environment/props/prop_%s.glb"
const PLASTER: String = "res://assets/environment/textures/plaster_office304/"

const CEILING: float = 2.655                # metres above the floor
const SKIRTING := Vector2(0.112, 0.017)     # how high, how thick
const LAMP: String = "pendant_cone_v2"      # the hanging metal lamp
const LAMP_SIZE: float = 1.064
const DOOR: String = "door_304"             # a painted door with ribbed glass in its top half
const WINDOW: String = "window_grey_blinds"
const RAIL := Vector3(0.96, 0.034, 0.024)   # in the hall: how high it runs, how wide, how far it stands out
const LAYER_LAMP: int = 2                   # the metal shade is not lit by its own bulb


static func wall() -> StandardMaterial3D:
	return Office304Builder.painted_mat(PLASTER, Color(1.0, 0.957, 0.925), 0.52, 0.32)


static func floor_tiles() -> StandardMaterial3D:
	return Office304Builder.pbr_mat("large_floor_tiles_02", Color(0.20, 0.30, 0.40), Vector3(0.50, 0.50, 0.50), 0.56, 0.05, 0.50)


static func skirting() -> StandardMaterial3D:
	return Office304Builder.matte_mat(Color(0.165, 0.227, 0.286), 0.5)


## The hall: the lower part of its walls is a darker blue, with a thin dark rail between the two tones
static func hall_low() -> StandardMaterial3D:
	return Office304Builder.painted_mat(PLASTER, Color(0.56, 0.62, 0.70), 0.52, 0.32)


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
		mi.mesh = box
		mi.material_override = part[3]
		mi.position.y = part[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.add_child(mi)
	return light


## The hanging lamp with its light: cold, and nothing above the edge of the shade, so the ceiling stays dark.
## bulb = where the bulb hangs. energy = 1 is the lamp of Office 304
static func hang_lamp(parent: Node3D, bulb: Vector3, energy: float = 1.0) -> OmniLight3D:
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
	var even: Dictionary = look.duplicate()
	even["side"] = 0.0 # the same to all sides
	l.light_projector = Office304Look.shade_map(even)
	parent.add_child(l)
	return l
