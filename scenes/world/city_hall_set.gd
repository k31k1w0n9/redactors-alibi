class_name CityHallSet
extends RefCounted

## The City Hall set: what every room of the building has in common, written down once. Keiki, 26 December 2026: Marsh's office looked
## like another building. So walls, floor, skirting, ceiling, lamp, windows and doors are the same everywhere, and only a few pieces of
## furniture say who is better paid.
## Used by Office 304 and by Marsh's office. Use it for Hale's office and the hall too.

const PROPS: String = "res://assets/environment/props/prop_%s.glb"
const PLASTER: String = "res://assets/environment/textures/plaster_office304/"

const CEILING: float = 2.655                # metres above the floor
const SKIRTING := Vector2(0.112, 0.017)     # how high, how thick
const LAMP: String = "pendant_cone_v2"      # the hanging metal lamp
const LAMP_SIZE: float = 1.064
const DOOR: String = "door_304"             # a painted door with ribbed glass in its top half
const WINDOW: String = "window_grey_blinds"
const LAYER_LAMP: int = 2                   # the metal shade is not lit by its own bulb


static func wall() -> StandardMaterial3D:
	return Office304Builder.painted_mat(PLASTER, Color(1.0, 0.957, 0.925), 0.52, 0.32)


static func floor_tiles() -> StandardMaterial3D:
	return Office304Builder.pbr_mat("large_floor_tiles_02", Color(0.20, 0.30, 0.40), Vector3(0.50, 0.50, 0.50), 0.56, 0.05, 0.50)


static func skirting() -> StandardMaterial3D:
	return Office304Builder.matte_mat(Color(0.165, 0.227, 0.286), 0.5)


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
