class_name Office304Builder
extends Node3D

## Procedurally assembles an original 1968 Municipal Civic Compliance Bureau wing:
## Office 304, East Corridor + Utility Closet 302, and Office 305 alcove.
## Instantiates all 13 Blender 4.2 .glb props (CC0 Poly Haven + bespoke) + MPFB2 rigged corridor silhouette.

const FLUTED_3D_SHADER_PATH: String = "res://fx/fluted_glass_3d.gdshader"

const GLB_DESK: String = "res://assets/environment/props/prop_executive_desk_1968.glb"
const GLB_BANKER_LAMP: String = "res://assets/environment/props/prop_banker_lamp_crimson.glb"
const GLB_PENDANT: String = "res://assets/environment/props/prop_pendant_fixture_1968.glb"
const GLB_BRASS_LAMP: String = "res://assets/environment/props/prop_brass_lamp_spotless.glb"
const GLB_P01: String = "res://assets/environment/props/prop_vesperin_bottle_p01.glb"
const GLB_P02: String = "res://assets/environment/props/prop_blotter_tea_mug_p02.glb"
const GLB_P03: String = "res://assets/environment/props/prop_bakelite_phone_p03.glb"
const GLB_P04: String = "res://assets/environment/props/prop_steel_credenza_p04.glb"
const GLB_P05: String = "res://assets/environment/props/prop_visitor_chair_runner_p05.glb"
const GLB_P06: String = "res://assets/environment/props/prop_series68_door_p06.glb"
const GLB_P07: String = "res://assets/environment/props/prop_closet302_bench_p07.glb"
const GLB_P08: String = "res://assets/environment/props/prop_grounds_plan_p08.glb"
const GLB_DRESSING: String = "res://assets/environment/props/prop_office304_dressing.glb"
const GLB_MARSH_SIL: String = "res://assets/characters/char_marsh_1968.glb"

const COL_VOID: Color = Color(0.0392, 0.0588, 0.0784)         # #0A0F14
const COL_NAVY: Color = Color(0.0588, 0.1059, 0.1608)         # #0F1B29
const COL_NAVY_DEEP: Color = Color(0.0902, 0.1529, 0.2196)    # #172738
const COL_SLATE_WALL: Color = Color(0.1647, 0.2549, 0.3412)   # #2A4157
const COL_SLATE_MID: Color = Color(0.2196, 0.3333, 0.4392)    # #385570
const COL_ICY_SLATE: Color = Color(0.3882, 0.5333, 0.6392)    # #6388A3
const COL_CRIMSON: Color = Color(0.7686, 0.0471, 0.0784)      # #C40C14

var _glass_materials: Array[ShaderMaterial] = []
var _corridor_walker: Node3D = null
var _walker_time: float = 0.0
var _mat_wall: StandardMaterial3D
var _mat_wall_alt: StandardMaterial3D
var _mat_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_mullion: StandardMaterial3D
var _mat_void: StandardMaterial3D


func _ready() -> void:
	_init_materials()
	_build_architecture()
	_build_office_304_props()
	_build_corridor_and_closet_302()
	_build_office_305_alcove()
	_build_lighting()
	_build_corridor_walker()


func _process(delta: float) -> void:
	if _corridor_walker != null:
		_walker_time += delta * 0.42
		_corridor_walker.position.z = lerpf(-1.6, 4.2, 0.5 + 0.5 * sin(_walker_time))


func set_optical_clarity(clarity: float) -> void:
	var c: float = clampf(clarity, 0.0, 1.0)
	for mat: ShaderMaterial in _glass_materials:
		mat.set_shader_parameter("optical_clarity", c)


func _init_materials() -> void:
	_mat_wall = _pbr_mat("plaster_grey_04", Color(0.26, 0.40, 0.54), Vector3(0.45, 0.45, 0.45), 0.92, 0.0, 0.42)
	_mat_wall_alt = _pbr_mat("plaster_grey_04", Color(0.22, 0.35, 0.48), Vector3(0.45, 0.45, 0.45), 0.92, 0.0, 0.42)
	_mat_floor = _pbr_mat("large_floor_tiles_02", Color(0.20, 0.30, 0.40), Vector3(0.50, 0.50, 0.50), 0.56, 0.05, 0.50)
	_mat_ceiling = _pbr_mat("brushed_concrete_04", Color(0.24, 0.34, 0.44), Vector3(0.45, 0.45, 0.45), 0.95, 0.0, 0.45)
	_mat_mullion = _pbr_mat("blue_metal_plate", Color(0.18, 0.28, 0.38), Vector3(0.75, 0.75, 0.75), 0.58, 0.35, 0.50)
	_mat_void = _matte_mat(COL_VOID, 0.98)


func _pbr_mat(tex_id: String, tint: Color, uv_scale: Vector3, rough_val: float = 1.0, metal_val: float = 1.0, normal_str: float = 0.65) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var base_path: String = "res://assets/environment/textures/%s/" % tex_id
	var diff := load(base_path + "diff_1k.jpg") as Texture2D
	var nor := load(base_path + "nor_gl_1k.jpg") as Texture2D
	var arm := load(base_path + "arm_1k.jpg") as Texture2D
	m.albedo_color = tint
	if diff != null:
		m.albedo_texture = diff
	if nor != null:
		m.normal_enabled = true
		m.normal_texture = nor
		m.normal_scale = normal_str
	if arm != null:
		m.ao_enabled = true
		m.ao_texture = arm
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness_texture = arm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic_texture = arm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.roughness = rough_val
	m.metallic = metal_val
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = uv_scale
	return m


func _matte_mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _build_architecture() -> void:
	var mat_terrazzo: StandardMaterial3D = _pbr_mat("terrazzo_tiles", Color(0.32, 0.44, 0.56), Vector3(0.75, 0.75, 0.75), 0.62, 0.05, 0.50)
	var mat_runner: StandardMaterial3D = _pbr_mat("dirty_carpet", Color(0.76, 0.07, 0.09), Vector3(1.15, 1.15, 1.15), 1.0, 0.0)

	_add_solid_box(self, "MainFloor", Vector3(-0.05, -0.1, 1.4), Vector3(5.3, 0.2, 7.6), _mat_floor)
	_add_solid_box(self, "CorridorFloor", Vector3(-3.95, -0.1, 1.4), Vector3(2.7, 0.2, 7.6), mat_terrazzo)
	_add_visual_box(self, "OfficeCrimsonRunner", Vector3(-1.55, 0.006, 0.35), Vector3(0.96, 0.012, 3.8), mat_runner)
	_add_solid_box(self, "MainCeiling", Vector3(-1.3, 3.3, 1.4), Vector3(7.8, 0.2, 7.6), _mat_ceiling)

	_add_solid_box(self, "NorthWall", Vector3(-1.3, 1.6, -2.5), Vector3(7.8, 3.2, 0.2), _mat_wall)
	_add_solid_box(self, "EastWall", Vector3(2.7, 1.6, 1.4), Vector3(0.2, 3.2, 7.6), _mat_wall)
	_add_solid_box(self, "SouthWall", Vector3(-1.3, 1.6, 5.3), Vector3(7.8, 3.2, 0.2), _mat_wall)
	_add_solid_box(self, "WestCorridorWall", Vector3(-5.3, 1.6, 1.4), Vector3(0.2, 3.2, 7.6), _mat_wall_alt)

	# Architectural baseboards, wainscoting panels, chair rails & concrete ceiling beams
	_add_visual_box(self, "BaseboardNorth", Vector3(-1.3, 0.08, -2.38), Vector3(7.8, 0.16, 0.04), _mat_mullion)
	_add_visual_box(self, "BaseboardEast", Vector3(2.58, 0.08, 1.4), Vector3(0.04, 0.16, 7.6), _mat_mullion)
	_add_visual_box(self, "BaseboardSouth", Vector3(-1.3, 0.08, 5.18), Vector3(7.8, 0.16, 0.04), _mat_mullion)
	_add_visual_box(self, "WainscotNorth", Vector3(0.0, 0.48, -2.38), Vector3(5.2, 0.96, 0.03), _mat_mullion)
	_add_visual_box(self, "ChairRailNorth", Vector3(0.0, 0.985, -2.365), Vector3(5.2, 0.05, 0.06), _mat_mullion)
	_add_visual_box(self, "WainscotEast", Vector3(2.58, 0.48, 1.4), Vector3(0.03, 0.96, 7.6), _mat_mullion)
	_add_visual_box(self, "ChairRailEast", Vector3(2.565, 0.985, 1.4), Vector3(0.06, 0.05, 7.6), _mat_mullion)
	_add_visual_box(self, "CeilingBeamA", Vector3(-1.3, 3.09, -1.2), Vector3(7.8, 0.22, 0.20), _mat_mullion)
	_add_visual_box(self, "CeilingBeamB", Vector3(-1.3, 3.09, 1.2), Vector3(7.8, 0.22, 0.20), _mat_mullion)
	_add_visual_box(self, "CeilingBeamC", Vector3(-1.3, 3.09, 3.6), Vector3(7.8, 0.22, 0.20), _mat_mullion)

	# West Office 304 fluted privacy glass corridor partition (open doorway z=0.6..1.9)
	_add_solid_box(self, "PartitionBase304", Vector3(-2.6, 0.52, -0.9), Vector3(0.12, 1.04, 3.0), _mat_mullion)
	_add_fluted_glass_pane("FlutedPane304_A", Vector3(-2.6, 2.02, -0.9), Vector3(0.0, 90.0, 0.0), Vector2(2.86, 1.92), 72.0)
	_add_visual_box(self, "Mullion304_Top", Vector3(-2.6, 3.04, -0.9), Vector3(0.14, 0.16, 3.0), _mat_mullion)
	_add_visual_box(self, "Mullion304_Mid", Vector3(-2.6, 2.02, -0.9), Vector3(0.14, 2.0, 0.08), _mat_mullion)
	_add_visual_box(self, "DoorHeader304", Vector3(-2.6, 2.68, 1.25), Vector3(0.14, 1.04, 1.32), _mat_mullion)

	# Divider between Office 304 and Office 305 (z=2.4) with live fluted upper pane
	_add_solid_box(self, "Divider304_305_Base", Vector3(0.0, 0.52, 2.4), Vector3(5.2, 1.04, 0.12), _mat_mullion)
	_add_fluted_glass_pane("FlutedPane305", Vector3(0.0, 2.02, 2.4), Vector3(0.0, 0.0, 0.0), Vector2(5.0, 1.92), 96.0)
	_add_visual_box(self, "Divider305_Top", Vector3(0.0, 3.04, 2.4), Vector3(5.2, 0.16, 0.14), _mat_mullion)
	_add_solid_box(self, "DoorPier305", Vector3(-2.6, 1.6, 2.15), Vector3(0.14, 3.2, 0.5), _mat_mullion)


func _build_office_304_props() -> void:
	# Original 1968 cantilevered executive desk (.glb) + invisible collision volume
	_spawn_glb(self, GLB_DESK, "ExecutiveDesk1968", Vector3(0.20, 0.0, -0.35))
	_add_collider_box(self, "DeskCollider", Vector3(0.20, 0.37, -0.35), Vector3(2.08, 0.75, 0.96))

	# Bundled Office 304 CC0 Poly Haven set dressing (coordinates relative to room origin)
	_spawn_glb(self, GLB_DRESSING, "Office304Dressing", Vector3.ZERO)

	# Signature crimson banker's lamp (.glb)
	_spawn_glb(self, GLB_BANKER_LAMP, "CrimsonBankerLamp", Vector3(-0.52, 0.745, -0.58), Vector3(0.0, 14.0, 0.0))

	# Suspended conical overhead pendant mounted flush to ceiling y=3.20m
	_spawn_glb(self, GLB_PENDANT, "PendantFixture1968", Vector3(0.20, 3.20, -0.20))

	# Spotless brass lamp on east shelf (contrasts with credenza corner P-04)
	_add_solid_box(self, "EastShelf", Vector3(2.38, 0.95, -0.80), Vector3(0.38, 0.06, 1.20), _mat_mullion)
	_spawn_glb(self, GLB_BRASS_LAMP, "SpotlessBrassLamp", Vector3(2.35, 0.98, -0.80))

	# P-01: Vesperin 25mg bottle, oil-smeared cap & 4 remaining tablets
	var p01 := _add_clue_box(&"P-01", &"PROMPT_INSPECT_P01", Vector3(0.76, 0.815, -0.42), Vector3(0.20, 0.16, 0.18))
	_spawn_glb(p01, GLB_P01, "Model_P01", Vector3(0.0, -0.07, 0.0), Vector3(0.0, -24.0, 0.0))

	# P-02: Lifted steel blotter exposing clear amber tea spill + chalky mug
	var p02 := _add_clue_box(&"P-02", &"PROMPT_INSPECT_P02", Vector3(0.10, 0.795, -0.15), Vector3(0.68, 0.12, 0.44))
	_spawn_glb(p02, GLB_P02, "Model_P02", Vector3(0.0, -0.05, 0.0))

	# P-03: Bakelite rotary PBX phone with helical coiled cord
	var p03 := _add_clue_box(&"P-03", &"PROMPT_INSPECT_P03", Vector3(-0.18, 0.825, -0.56), Vector3(0.30, 0.18, 0.26))
	_spawn_glb(p03, GLB_P03, "Model_P03", Vector3(0.0, -0.08, 0.0), Vector3(0.0, -18.0, 0.0))

	# P-04: Rear 4-bay Steel Filing Credenza (exact 98 cm height)
	var p04 := _add_clue_box(&"P-04", &"PROMPT_INSPECT_P04", Vector3(0.20, 0.49, -1.96), Vector3(2.22, 0.99, 0.65))
	_spawn_glb(p04, GLB_P04, "Model_P04", Vector3(0.0, -0.49, 0.0))
	_add_collider_box(self, "CredenzaCollider", Vector3(0.20, 0.49, -1.96), Vector3(2.06, 0.984, 0.62))

	# P-05: Mid-century tubular visitor chair + floor runner with pale limestone heel marks
	var p05 := _add_clue_box(&"P-05", &"PROMPT_INSPECT_P05", Vector3(0.25, 0.43, 1.05), Vector3(1.22, 0.86, 0.98))
	_spawn_glb(p05, GLB_P05, "Model_P05", Vector3(0.0, -0.43, 0.0), Vector3(0.0, 180.0, 0.0))
	_add_collider_box(self, "VisitorChairCollider", Vector3(0.25, 0.42, 1.25), Vector3(0.56, 0.84, 0.56))


func _build_corridor_and_closet_302() -> void:
	# P-06: Series-68 door & brass mortise lockset swung clear of the z=0.68..1.90 walkway
	var p06 := _add_clue_box(&"P-06", &"PROMPT_INSPECT_P06", Vector3(-2.12, 1.06, 0.56), Vector3(0.98, 2.12, 0.24))
	_spawn_glb(p06, GLB_P06, "Model_P06", Vector3(0.0, -1.06, 0.0), Vector3(0.0, 12.0, 0.0))

	# P-07: Utility Closet 302 workbench with ruptured ballast #3E-4, Breaker 3E & MK-3 key
	var p07 := _add_clue_box(&"P-07", &"PROMPT_INSPECT_P07", Vector3(-4.55, 0.78, 3.85), Vector3(0.84, 1.58, 1.44))
	_spawn_glb(p07, GLB_P07, "Model_P07", Vector3(0.0, -0.78, 0.0))
	_add_collider_box(self, "Bench302Collider", Vector3(-4.55, 0.44, 3.85), Vector3(0.76, 0.88, 1.40))


func _build_office_305_alcove() -> void:
	# P-08: Mounted relief Corridor Grounds Plan highlighting the 45m East Service Alley
	var p08 := _add_clue_box(&"P-08", &"PROMPT_INSPECT_P08", Vector3(-1.35, 1.56, 2.48), Vector3(1.16, 0.88, 0.14))
	_spawn_glb(p08, GLB_P08, "Model_P08", Vector3.ZERO)


func _build_lighting() -> void:
	var probe := ReflectionProbe.new()
	probe.name = "Office304ReflectionProbe"
	probe.position = Vector3(-1.3, 1.6, 1.4)
	probe.size = Vector3(10.0, 4.2, 9.0)
	probe.box_projection = true
	add_child(probe)

	var spot_304 := SpotLight3D.new()
	spot_304.name = "PendantSpot304"
	spot_304.position = Vector3(0.20, 2.22, -0.20)
	spot_304.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	spot_304.light_color = Color(0.84, 0.91, 0.98)
	spot_304.light_energy = 5.2
	spot_304.spot_range = 7.0
	spot_304.spot_angle = 64.0
	spot_304.spot_attenuation = 1.4
	spot_304.shadow_enabled = true
	add_child(spot_304)

	var lamp_glow := OmniLight3D.new()
	lamp_glow.name = "CrimsonLampOmni"
	lamp_glow.position = Vector3(-0.52, 0.95, -0.55)
	lamp_glow.light_color = Color(0.92, 0.06, 0.09)
	lamp_glow.light_energy = 2.4
	lamp_glow.omni_range = 1.75
	lamp_glow.omni_attenuation = 1.8
	lamp_glow.shadow_enabled = true
	add_child(lamp_glow)

	var blue_fill := OmniLight3D.new()
	blue_fill.name = "RoomBlueFillOmni"
	blue_fill.position = Vector3(1.1, 2.35, 1.4)
	blue_fill.light_color = Color(0.24, 0.44, 0.64)
	blue_fill.light_energy = 1.6
	blue_fill.omni_range = 7.5
	add_child(blue_fill)

	var spot_corridor := SpotLight3D.new()
	spot_corridor.name = "CorridorSpot"
	spot_corridor.position = Vector3(-3.85, 2.95, 0.1)
	spot_corridor.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	spot_corridor.light_color = Color(0.45, 0.68, 0.88)
	spot_corridor.light_energy = 5.6
	spot_corridor.spot_range = 8.4
	spot_corridor.spot_angle = 72.0
	spot_corridor.shadow_enabled = true
	add_child(spot_corridor)

	var spot_corridor_s := SpotLight3D.new()
	spot_corridor_s.name = "CorridorSpotSouth"
	spot_corridor_s.position = Vector3(-3.85, 2.95, 3.2)
	spot_corridor_s.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	spot_corridor_s.light_color = Color(0.38, 0.60, 0.80)
	spot_corridor_s.light_energy = 4.6
	spot_corridor_s.spot_range = 7.5
	spot_corridor_s.spot_angle = 68.0
	spot_corridor_s.shadow_enabled = true
	add_child(spot_corridor_s)

	var sconce_mat := StandardMaterial3D.new()
	sconce_mat.albedo_color = Color(0.77, 0.05, 0.08)
	sconce_mat.emission_enabled = true
	sconce_mat.emission = Color(0.92, 0.06, 0.09)
	sconce_mat.emission_energy_multiplier = 2.6
	sconce_mat.roughness = 0.25
	_add_visual_box(self, "CorridorCrimsonSconceBox", Vector3(-5.15, 2.25, -2.05), Vector3(0.08, 0.28, 0.12), sconce_mat)

	var corridor_crimson := SpotLight3D.new()
	corridor_crimson.name = "CorridorCrimsonRim"
	var sc_pos := Vector3(-4.85, 2.25, -2.05)
	var sc_tgt := Vector3(-4.40, 0.80, -2.10)
	corridor_crimson.transform = Transform3D(Basis.looking_at((sc_tgt - sc_pos).normalized(), Vector3.UP), sc_pos)
	corridor_crimson.light_color = Color(0.92, 0.06, 0.09)
	corridor_crimson.light_energy = 3.2
	corridor_crimson.spot_range = 3.2
	corridor_crimson.spot_angle = 32.0
	corridor_crimson.spot_attenuation = 1.6
	add_child(corridor_crimson)


func _build_corridor_walker() -> void:
	var walker: Node3D = _spawn_glb(self, GLB_MARSH_SIL, "CorridorSilhouette", Vector3(-3.65, 0.0, 0.0), Vector3(0.0, 90.0, 0.0))
	if walker != null:
		_apply_material_recursive(walker, _mat_void)
	_corridor_walker = walker


func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for child: Node in node.get_children():
		_apply_material_recursive(child, mat)


func _spawn_glb(
	parent: Node,
	path: String,
	node_name: String,
	pos: Vector3,
	rot_deg: Vector3 = Vector3.ZERO,
	scale_vec: Vector3 = Vector3.ONE
) -> Node3D:
	var scene := load(path) as PackedScene
	if scene == null:
		push_error("Office304Builder: failed to load GLB '%s'" % path)
		return null
	var inst := scene.instantiate() as Node3D
	if inst == null:
		push_error("Office304Builder: root is not Node3D for '%s'" % path)
		return null
	inst.name = node_name
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = scale_vec
	parent.add_child(inst)
	return inst


func _add_fluted_glass_pane(node_name: String, pos: Vector3, rot_deg: Vector3, pane_size: Vector2, ribs: float) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	var quad := QuadMesh.new()
	quad.size = pane_size
	mesh_inst.mesh = quad
	mesh_inst.position = pos
	mesh_inst.rotation_degrees = rot_deg
	var shader := load(FLUTED_3D_SHADER_PATH) as Shader
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("rib_count", ribs)
	mat.set_shader_parameter("distortion", 0.019)
	mat.set_shader_parameter("optical_clarity", CaseState.optical_clarity)
	mesh_inst.material_override = mat
	_glass_materials.append(mat)
	add_child(mesh_inst)


func _add_clue_box(clue_id: StringName, prompt_key: StringName, pos: Vector3, box_size: Vector3) -> ClueInteractable3D:
	var body := ClueInteractable3D.new()
	body.name = "Clue_%s" % String(clue_id)
	body.clue_id = clue_id
	body.prompt_key = prompt_key
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body


func _add_collider_box(parent: Node, node_name: String, pos: Vector3, box_size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


func _add_solid_box(parent: Node, node_name: String, pos: Vector3, box_size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = box_size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	parent.add_child(body)


func _add_visual_box(parent: Node, node_name: String, pos: Vector3, box_size: Vector3, mat: Material) -> void:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	mesh_inst.position = pos
	var box := BoxMesh.new()
	box.size = box_size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	parent.add_child(mesh_inst)
