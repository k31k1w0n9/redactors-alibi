extends Node3D

## A plain grey room with a fencing strip: 14 m long and 1.5 m wide, with the real lines.

const STRIP_LONG: float = 14.0
const STRIP_WIDE: float = 1.5


func _ready() -> void:
	_box(Vector3(24, 0.2, 13), Vector3(0, -0.13, 1.6), Color(0.235, 0.245, 0.26), 0.62) # floor
	_box(Vector3(24, 5, 0.2), Vector3(0, 2.4, -3.4), Color(0.43, 0.44, 0.455), 0.95) # long wall
	_box(Vector3(24, 5, 0.2), Vector3(0, 2.4, 7.9), Color(0.43, 0.44, 0.455), 0.95)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.2, 5, 13), Vector3(side * 10.4, 2.4, 1.6), Color(0.40, 0.41, 0.425), 0.95) # short walls
		_box(Vector3(0.24, 1.15, 13), Vector3(side * 10.4, 0.55, 1.6), Color(0.25, 0.255, 0.265), 0.8) # darker lower part
	_box(Vector3(24, 1.15, 0.24), Vector3(0, 0.55, -3.4), Color(0.25, 0.255, 0.265), 0.8)
	_box(Vector3(24, 0.2, 13), Vector3(0, 4.6, 1.6), Color(0.27, 0.28, 0.295), 0.95) # ceiling
	# the strip
	_box(Vector3(STRIP_LONG + 3.0, 0.03, STRIP_WIDE), Vector3(0, -0.015, 0), Color(0.40, 0.415, 0.435), 0.42)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(2.0, 0.031, STRIP_WIDE), Vector3(side * 6.0, -0.015, 0), Color(0.50, 0.44, 0.30), 0.5) # the last 2 metres
		_line(side * 7.0, 0.05, STRIP_WIDE)
		_line(side * 2.0, 0.04, STRIP_WIDE)
		_box(Vector3(STRIP_LONG + 3.0, 0.033, 0.025), Vector3(0, -0.0145, side * (STRIP_WIDE * 0.5 - 0.012)), Color(0.78, 0.79, 0.80), 0.6)
	for i: int in range(5): # the centre line is broken
		_box(Vector3(0.04, 0.033, 0.17), Vector3(0, -0.0145, -0.60 + 0.30 * float(i)), Color(0.88, 0.88, 0.88), 0.6)
	_lights()


func _line(x: float, wide: float, long: float) -> void:
	_box(Vector3(wide, 0.033, long), Vector3(x, -0.0145, 0), Color(0.88, 0.88, 0.88), 0.6)


func _box(size: Vector3, at: Vector3, colour: Color, rough: float) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	var skin := StandardMaterial3D.new()
	skin.albedo_color = colour
	skin.roughness = rough
	b.material = skin
	m.mesh = b
	m.position = at
	add_child(m)


func _lights() -> void:
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		var lamp := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(2.4, 0.06, 0.32)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(0.93, 0.96, 1.0)
		b.material = glow
		lamp.mesh = b
		lamp.position = Vector3(x, 4.40, 0.9)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
		var light := SpotLight3D.new()
		light.position = Vector3(x, 4.3, 0.9)
		light.rotation_degrees = Vector3(-90, 0, 0)
		light.spot_angle = 66.0
		light.spot_attenuation = 0.7
		light.spot_range = 9.0
		light.light_energy = 3.0
		light.light_size = 0.35
		light.light_color = Color(0.95, 0.97, 1.0)
		light.shadow_enabled = true
		light.shadow_blur = 1.6
		light.shadow_bias = 0.03
		add_child(light)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.20, 0.21, 0.23)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.82, 0.87)
	env.ambient_light_energy = 0.46
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.ssao_enabled = true
	env.ssao_radius = 0.5
	env.ssao_intensity = 1.8
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
