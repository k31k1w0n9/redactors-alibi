class_name ClubLockers
extends Node3D

## The small room between the white stone alley and the fencing hall: six lockers, a bench, a mat with white dust.
## Everybody changes behind the other shut door, so this room says nothing about who Hale is.
## The places are from look/club-plan.md. It uses the same x and z as ClubHall.

const LEFT: float = 2.9
const RIGHT: float = 8.7
const NEAR: float = 3.65 # the wall to the hall
const FAR: float = 6.45 # the wall with the lockers
const HIGH: float = 3.0
const FLOOR: float = ClubHall.FLOOR
const WOOD_TOP: float = 1.3

const LOCKER := Vector3(0.60, 1.80, 0.50)
const FIRST: float = 4.65 # where the first locker starts
const NAMES: Array[StringName] = [&"CLUB_CARD_HALE", &"CLUB_CARD_MARSH", &"CLUB_CARD_ROWE", &"CLUB_CARD_RENN", &"CLUB_CARD_VARGA", &"CLUB_CARD_GUESTS"]
const BENCH := Rect2(5.62, 3.70, 2.30, 0.36)
const ALLEY_DOOR := Vector2(4.55, 5.50) # z, in the right wall
const LOUNGE_DOOR := Vector2(4.70, 5.65) # z, in the left wall
const CHANGE_DOOR := Vector2(3.35, 4.25) # x, in the wall of the lockers
const DOOR_HIGH: float = 2.10
const MAT := Rect2(7.98, 4.58, 0.68, 0.90)
const COME_IN := Vector3(7.75, FLOOR, 5.02) # you stand in front of the back door
const LOCKER_WOOD := Color(0.73, 0.79, 0.82)
const LAMP := Vector3(6.0, 2.42, 5.05)

const LAMP_ENERGY: float = 0.72 # a weak old lamp. The light that you see comes from outside, as in the hall
const LAMP_COLOUR := Color(0.80, 0.90, 1.0)
const SOFT_ENERGY: float = 0.64

## The small window over the back door (from z, from y, wide, high). Old American houses have one over many doors, and it lets light in: docs/club/club-light.md.
const GLASS := Rect2(4.62, 2.27, 0.81, 0.43)
const GLASS_DEEP := Vector3(0.20, 0.11, 0.045) # how deep the hole is, where the frame stands, how wide its wood is
const ALLEY_LAMP := Vector3(RIGHT + 7.0, 6.85, 4.70) # one lamp high up in the alley: its light falls on the floor in front of your locker
const ALLEY_COLOUR := Color(0.60, 0.80, 1.0)
const ALLEY_ENERGY: float = 7.0
const BEAM: float = 0.15

var locker_door: Node3D # the door of the locker "M. Hale"
var mask: Node3D # the mask in it. You take it
var _open: float = 0.0
var _want: float = 0.0
var _soft_light: OmniLight3D
var _beam: ShaderMaterial
var _kept: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}
var _low: int = -1


func _ready() -> void:
	_build_room()
	_build_doors()
	_build_lockers()
	_build_bench()
	_build_mat()
	_build_light()


func _process(delta: float) -> void:
	if _open != _want:
		_open = move_toward(_open, _want, delta * 1.5)
		locker_door.rotation.y = deg_to_rad(104.0) * smoothstep(0.0, 1.0, _open)
		_soft_light.light_energy = SOFT_ENERGY * smoothstep(0.1, 1.0, _open)
		_soft_light.visible = _open > 0.1
	var panel: Node = get_node_or_null(^"/root/SpeedPanel") # some checks run without it
	var low: int = int(panel != null and bool(panel.get(&"low_quality")))
	if low != _low:
		_low = low
		_beam.set_shader_parameter("fine", 1 if low else 5)


func open_locker(at_once: bool = false) -> void:
	_want = 1.0
	if at_once:
		_open = 0.999


func shut_locker() -> void:
	_want = 0.0


func is_open() -> bool:
	return _want > 0.5


## Where you look when you stand in front of your locker.
func locker_place() -> Vector3:
	return Vector3(FIRST + LOCKER.x * 0.5, FLOOR + 1.25, FAR - LOCKER.z)


func _build_room() -> void:
	var walls := ClubShapes.new()
	var top: float = HIGH
	var a := Vector2(LEFT, NEAR)
	var b := Vector2(RIGHT, NEAR)
	var c := Vector2(RIGHT, FAR)
	var d := Vector2(LEFT, FAR)
	# the wall to the hall has the hole that you walk through
	_wall(walls, a, Vector2(ClubHall.DOOR.x, NEAR), FLOOR, top)
	_wall(walls, Vector2(ClubHall.DOOR.y, NEAR), b, FLOOR, top)
	_wall(walls, Vector2(ClubHall.DOOR.x, NEAR), Vector2(ClubHall.DOOR.y, NEAR), FLOOR + ClubHall.DOOR_HIGH, top)
	# the wall to the alley has the back door, and the small window over it
	var g0 := Vector2(RIGHT, GLASS.position.x)
	var g1 := Vector2(RIGHT, GLASS.end.x)
	_wall(walls, b, g0, FLOOR, top)
	_wall(walls, g0, g1, FLOOR, GLASS.position.y)
	_wall(walls, g0, g1, GLASS.end.y, top)
	_wall(walls, g1, c, FLOOR, top)
	_wall(walls, c, d, FLOOR, top)
	_wall(walls, d, a, FLOOR, top)
	walls.quad(Vector3(LEFT, top, NEAR), Vector3(RIGHT, top, NEAR), Vector3(RIGHT, top, FAR), Vector3(LEFT, top, FAR), Vector3.DOWN)
	walls.add_to(self, "Walls", ClubParts.plaster())
	_build_glass()
	var boards := ClubShapes.new()
	boards.quad(Vector3(LEFT, FLOOR, ClubHall.BENCH_WALL), Vector3(RIGHT, FLOOR, ClubHall.BENCH_WALL), Vector3(RIGHT, FLOOR, FAR), Vector3(LEFT, FLOOR, FAR), Vector3.UP)
	boards.add_to(self, "Boards", ClubParts.boards(), false)
	# the wood goes around the room between the doors and the lockers
	var flat := ClubShapes.new()
	var up := ClubShapes.new()
	var k: float = ClubParts.CASING
	var lockers_from: float = FIRST - 0.02
	var lockers_to: float = FIRST + LOCKER.x * 6.0 + 0.02
	for path: PackedVector2Array in [
		PackedVector2Array([Vector2(ClubHall.DOOR.y + k, NEAR), b, Vector2(RIGHT, ALLEY_DOOR.x - k)]),
		PackedVector2Array([Vector2(RIGHT, ALLEY_DOOR.y + k), c, Vector2(lockers_to, FAR)]),
		PackedVector2Array([Vector2(lockers_from, FAR), Vector2(CHANGE_DOOR.y + k, FAR)]),
		PackedVector2Array([Vector2(CHANGE_DOOR.x - k, FAR), d, Vector2(LEFT, LOUNGE_DOOR.y + k)]),
		PackedVector2Array([Vector2(LEFT, LOUNGE_DOOR.x - k), a, Vector2(ClubHall.DOOR.x - k, NEAR)]),
	]:
		_wood_along(flat, up, path)
	flat.add_to(self, "WoodFlat", _carved(ClubParts.wood(false)))
	up.add_to(self, "WoodUp", _carved(ClubParts.wood(true)))
	var trim := ClubShapes.new()
	trim.moulding([a, b, c, d], [Vector2(0.0, top - 0.16), Vector2(0.012, top - 0.16), Vector2(0.018, top - 0.13), Vector2(0.05, top - 0.09), Vector2(0.085, top - 0.045), Vector2(0.10, top - 0.035), Vector2(0.10, top)], true)
	trim.add_to(self, "Cornice", ClubParts.pale_plaster())
	var roof := ClubShapes.new() # a thick roof, or the moon shines through the edge of the ceiling
	roof.box(Vector3((LEFT + RIGHT) * 0.5 - 0.6, top + 0.35, (NEAR + FAR) * 0.5 + 0.30), Vector3(RIGHT - LEFT + 1.8, 0.6, FAR - NEAR + 1.0))
	roof.add_to(self, "Roof", ClubParts.pale_plaster()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	# nobody walks through these
	var mid: float = (NEAR + FAR) * 0.5
	ClubParts.stop(self, Vector3(0.2, HIGH, FAR - NEAR + 0.6), Vector3(LEFT - 0.08, HIGH * 0.5, mid))
	ClubParts.stop(self, Vector3(0.2, HIGH, FAR - NEAR + 0.6), Vector3(RIGHT + 0.08, HIGH * 0.5, mid))
	ClubParts.stop(self, Vector3(RIGHT - LEFT, HIGH, 0.2), Vector3((LEFT + RIGHT) * 0.5, HIGH * 0.5, FAR + 0.08))
	ClubParts.stop(self, Vector3(RIGHT - LEFT, 0.2, FAR - ClubHall.BENCH_WALL + 0.2), Vector3((LEFT + RIGHT) * 0.5, FLOOR - 0.1, (FAR + ClubHall.BENCH_WALL) * 0.5))


## The same warm wood as in the hall, with light upper edges and dark grooves: see club_wall_light.gdshader. The moon never gets in here.
## It is dull everywhere: the lamp is near, and every smooth spot in the old varnish would shine white.
func _carved(wood: StandardMaterial3D) -> StandardMaterial3D:
	if _kept.has(wood):
		return _kept[wood]
	var own: StandardMaterial3D = wood.duplicate()
	_kept[wood] = own
	own.roughness_texture = null
	own.roughness = 0.72
	var glow := ShaderMaterial.new()
	glow.shader = load("res://scenes/club/club_wall_light.gdshader")
	glow.set_shader_parameter("patch_strong", 0.0)
	glow.set_shader_parameter("carved", 1.0)
	glow.set_shader_parameter("window_wall", 1.0)
	glow.set_shader_parameter("in_hall", 0.0)
	glow.render_priority = -20 # under everything that you can see through
	own.next_pass = glow
	return own


## The window over the back door: the thick wall, a frame with one bar, and the night behind it.
func _build_glass() -> void:
	var z0: float = GLASS.position.x
	var z1: float = GLASS.end.x
	var y0: float = GLASS.position.y
	var y1: float = GLASS.end.y
	var out: float = RIGHT + GLASS_DEEP.x
	var hole := ClubShapes.new()
	hole.quad(Vector3(RIGHT, y0, z0), Vector3(out, y0, z0), Vector3(out, y0, z1), Vector3(RIGHT, y0, z1), Vector3.UP)
	hole.quad(Vector3(RIGHT, y1, z0), Vector3(out, y1, z0), Vector3(out, y1, z1), Vector3(RIGHT, y1, z1), Vector3.DOWN)
	hole.quad(Vector3(RIGHT, y0, z0), Vector3(out, y0, z0), Vector3(out, y1, z0), Vector3(RIGHT, y1, z0), Vector3.BACK)
	hole.quad(Vector3(RIGHT, y0, z1), Vector3(out, y0, z1), Vector3(out, y1, z1), Vector3(RIGHT, y1, z1), Vector3.FORWARD)
	hole.add_to(self, "GlassHole", ClubParts.pale_plaster(), false)
	var frame := ClubShapes.new()
	var x: float = RIGHT + GLASS_DEEP.y
	var w: float = GLASS_DEEP.z
	var mid := Vector2((z0 + z1) * 0.5, (y0 + y1) * 0.5)
	for side: float in [0.0, 1.0]:
		frame.box(Vector3(x, lerpf(y0 + w * 0.5, y1 - w * 0.5, side), mid.x), Vector3(0.05, w, z1 - z0))
		frame.box(Vector3(x, mid.y, lerpf(z0 + w * 0.5, z1 - w * 0.5, side)), Vector3(0.05, y1 - y0 - w * 2.0, w))
	frame.box(Vector3(x, mid.y, mid.x), Vector3(0.045, y1 - y0 - w * 2.0, 0.035))
	frame.add_to(self, "GlassFrame", _carved(ClubParts.wood(false)), false)
	var night := StandardMaterial3D.new() # the lit wall on the other side of the alley, out of focus
	night.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fall := Gradient.new()
	fall.set_color(0, Color(0.20, 0.31, 0.45))
	fall.set_color(1, Color(0.46, 0.60, 0.74))
	var picture := GradientTexture2D.new()
	picture.gradient = fall
	picture.fill_from = Vector2(0.0, 1.0)
	picture.fill_to = Vector2(0.0, 0.0)
	night.albedo_texture = picture
	var pane := MeshInstance3D.new()
	pane.name = "Night"
	var square := QuadMesh.new()
	square.size = Vector2(GLASS.size.x, GLASS.size.y)
	pane.mesh = square
	pane.material_override = night
	pane.position = Vector3(x + 0.015, mid.y, mid.x)
	pane.rotation.y = -PI * 0.5 # it looks into the room
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)


func _wall(into: ClubShapes, from: Vector2, to: Vector2, low: float, high: float) -> void:
	into.moulding([from, to], [Vector2(0.0, low), Vector2(0.0, high)])


func _wood_along(flat: ClubShapes, up: ClubShapes, path: PackedVector2Array) -> void:
	flat.moulding(path, [Vector2(0.0, FLOOR), Vector2(0.050, FLOOR), Vector2(0.050, FLOOR + 0.125), Vector2(0.044, FLOOR + 0.140), Vector2(0.034, FLOOR + 0.150), Vector2(0.0, FLOOR + 0.150)])
	var high: float = WOOD_TOP - 0.035
	flat.moulding(path, [Vector2(0.0, high - 0.010), Vector2(0.036, high - 0.010), Vector2(0.046, high + 0.004), Vector2(0.050, high + 0.012), Vector2(0.066, high + 0.016), Vector2(0.066, high + 0.030), Vector2(0.060, high + 0.035), Vector2(0.0, high + 0.035)])
	for i: int in range(path.size() - 1):
		var long: float = path[i].distance_to(path[i + 1])
		var more := Vector2(-0.034 if i > 0 else 0.0, -0.034 if i < path.size() - 2 else 0.0)
		flat.panels(up, path[i], path[i + 1], FLOOR + 0.145, high, maxi(1, roundi(long / 0.95)), 0.034, more)


func _build_doors() -> void:
	# to the hall: it stands open against the wall
	ClubParts.door_frame(self, Vector2(ClubHall.DOOR.x, NEAR), Vector2(ClubHall.DOOR.y, NEAR), FLOOR, ClubHall.DOOR_HIGH)
	var leaf := Node3D.new()
	leaf.name = "OpenDoor"
	add_child(leaf)
	ClubParts.door_leaf(leaf, Vector2(0.0, 0.0), Vector2(ClubHall.DOOR.y - ClubHall.DOOR.x - 0.01, 0.0), 0.0, ClubHall.DOOR_HIGH - 0.01, false)
	var back := ClubShapes.new() # the other side of the open door
	back.box(Vector3(0.495, ClubHall.DOOR_HIGH * 0.5, 0.0), Vector3(0.99, ClubHall.DOOR_HIGH - 0.02, 0.012))
	back.add_to(leaf, "DoorBack", ClubParts.wood(true))
	leaf.position = Vector3(ClubHall.DOOR.y + 0.02, FLOOR, NEAR + 0.075)
	leaf.rotation.y = deg_to_rad(-4.0)
	# the back door to the alley
	ClubParts.door_frame(self, Vector2(RIGHT, ALLEY_DOOR.x), Vector2(RIGHT, ALLEY_DOOR.y), FLOOR, DOOR_HIGH)
	ClubParts.door_leaf(self, Vector2(RIGHT - 0.002, ALLEY_DOOR.x), Vector2(RIGHT - 0.002, ALLEY_DOOR.y), FLOOR, DOOR_HIGH)
	# two shut doors: the lounge, and where people change
	ClubParts.door_frame(self, Vector2(LEFT, LOUNGE_DOOR.y), Vector2(LEFT, LOUNGE_DOOR.x), FLOOR, DOOR_HIGH)
	ClubParts.door_leaf(self, Vector2(LEFT + 0.002, LOUNGE_DOOR.y), Vector2(LEFT + 0.002, LOUNGE_DOOR.x), FLOOR, DOOR_HIGH)
	ClubParts.door_frame(self, Vector2(CHANGE_DOOR.y, FAR), Vector2(CHANGE_DOOR.x, FAR), FLOOR, DOOR_HIGH)
	ClubParts.door_leaf(self, Vector2(CHANGE_DOOR.y, FAR - 0.002), Vector2(CHANGE_DOOR.x, FAR - 0.002), FLOOR, DOOR_HIGH)
	var woods: Array[Material] = [ClubParts.wood(true), ClubParts.wood(false)]
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false): # by their wood, not by their name: every door has the same parts, and Godot gives the second one another name
		if m.material_override in woods:
			m.material_override = _carved(m.material_override)


func _build_lockers() -> void:
	var up := ClubShapes.new()
	var flat := ClubShapes.new()
	var front: float = FAR - LOCKER.z
	var wide: float = LOCKER.x * 6.0
	var x0: float = FIRST
	var low: float = FLOOR + 0.09
	var high: float = FLOOR + LOCKER.y
	var t: float = 0.020
	flat.box(Vector3(x0 + wide * 0.5, FLOOR + 0.045, FAR - LOCKER.z * 0.5 + 0.015), Vector3(wide - 0.02, 0.09, LOCKER.z - 0.03)) # foot
	flat.box(Vector3(x0 + wide * 0.5, high + 0.018, FAR - LOCKER.z * 0.5 - 0.012), Vector3(wide + 0.05, 0.036, LOCKER.z + 0.024)) # top
	flat.box(Vector3(x0 + wide * 0.5, low + t * 0.5, FAR - LOCKER.z * 0.5), Vector3(wide, t, LOCKER.z))
	flat.box(Vector3(x0 + wide * 0.5, high - t * 0.5, FAR - LOCKER.z * 0.5), Vector3(wide, t, LOCKER.z))
	up.box(Vector3(x0 + wide * 0.5, (low + high) * 0.5, FAR - 0.008), Vector3(wide, high - low, 0.012))
	for i: int in range(7):
		up.box(Vector3(clampf(x0 + LOCKER.x * i, x0 + t * 0.5, x0 + wide - t * 0.5), (low + high) * 0.5, FAR - LOCKER.z * 0.5), Vector3(t, high - low, LOCKER.z))
	flat.box(Vector3(x0 + LOCKER.x * 0.5, FLOOR + 1.42, FAR - LOCKER.z * 0.5 + 0.01), Vector3(LOCKER.x - 0.03, 0.018, LOCKER.z - 0.05)) # the shelf in your locker
	up.add_to(self, "LockersUp", _carved(ClubParts.wood(true, LOCKER_WOOD)))
	flat.add_to(self, "LockersFlat", _carved(ClubParts.wood(false, LOCKER_WOOD)))
	for i: int in range(6):
		var door := Node3D.new()
		door.name = "Locker%d" % i
		# seen from the room, the hinge is on the right side: smaller x is on the right, because you look to +z
		door.position = Vector3(x0 + LOCKER.x * float(i) + 0.012, low + 0.006, front - 0.002)
		add_child(door)
		_locker_door(door, LOCKER.x - 0.024, high - low - 0.012, NAMES[i])
		if i == 0:
			locker_door = door
	ClubParts.stop(self, Vector3(wide, LOCKER.y, LOCKER.z), Vector3(x0 + wide * 0.5, FLOOR + LOCKER.y * 0.5, FAR - LOCKER.z * 0.5))
	# what hangs and lies in your locker
	var middle: float = x0 + LOCKER.x * 0.5
	var under: float = FLOOR + 1.411 # the lower side of the shelf
	var hangs := Vector3(middle + 0.010, under - 0.020 - ClubParts.HANGER_HIGH, FAR - 0.215)
	ClubParts.hung_jacket(self, ClubParts.cloth_in_a_locker(Color(0.87, 0.815, 0.74)), Transform3D(Basis(Vector3.UP, PI + 0.13), hangs)) # a hanger on one hook is never quite straight
	var hook := ClubShapes.new()
	hook.box(Vector3(hangs.x, under - 0.0015, hangs.z), Vector3(0.018, 0.003, 0.030))
	hook.box(Vector3(hangs.x, under - 0.011, hangs.z), Vector3(0.005, 0.020, 0.005))
	hook.box(Vector3(hangs.x, under - 0.0215, hangs.z - 0.006), Vector3(0.005, 0.004, 0.017))
	hook.add_to(self, "Hook", ClubParts.brass())
	mask = ClubParts.empty_mask(self, Transform3D(Basis(Vector3.UP, PI + deg_to_rad(24.0)), Vector3(middle + 0.030, FLOOR + 1.429 + ClubGear.MASK_STANDS, FAR - 0.140)), true) # it leans on the back of the locker
	# the lamp stands high, so the shelf keeps its light away from the jacket. This is the light that comes back from the pale walls and the floor: weak, from the side, with soft shadows
	_soft_light = OmniLight3D.new()
	_soft_light.name = "SoftLight"
	_soft_light.position = Vector3(middle + 0.55, FLOOR + 1.25, front - 0.45)
	_soft_light.light_color = Color(0.80, 0.88, 1.0)
	_soft_light.light_energy = SOFT_ENERGY
	_soft_light.omni_range = 1.9
	_soft_light.omni_attenuation = 0.8
	_soft_light.light_specular = 0.1
	_soft_light.light_size = 0.10
	_soft_light.shadow_enabled = true
	_soft_light.shadow_bias = 0.03
	_soft_light.shadow_blur = 1.5
	_soft_light.visible = false # only while your locker is open
	add_child(_soft_light)


## One door with a name card. The door hangs at x = 0 and looks to -z.
func _locker_door(door: Node3D, wide: float, high: float, name_key: StringName) -> void:
	var up := ClubShapes.new()
	var flat := ClubShapes.new()
	var from := Vector2(wide, 0.0)
	var to := Vector2(0.0, 0.0)
	flat.panels(up, from, to, 0.0, high * 0.60, 1, 0.022)
	flat.panels(up, from, to, high * 0.60, high, 1, 0.022)
	up.box(Vector3(wide * 0.5, high * 0.5, 0.004), Vector3(wide, high, 0.008))
	up.add_to(door, "Up", _carved(ClubParts.wood(true, LOCKER_WOOD)))
	flat.add_to(door, "Flat", _carved(ClubParts.wood(false, LOCKER_WOOD)))
	var slits := ClubShapes.new()
	for k: int in range(4): # slits for air
		slits.box(Vector3(wide * 0.5, high - 0.215 - 0.024 * float(k), -0.0206), Vector3(0.17, 0.007, 0.002))
	slits.add_to(door, "Slits", ClubParts.paint(Color(0.015, 0.016, 0.02), 0.95), false)
	ClubParts.knob(door, Vector3(wide - 0.045, high * 0.56, -0.036), 0.013)
	_name_card(door, Vector3(wide * 0.5, high * 0.60, -0.0235), name_key)


## Every card tells a little about its person. Nobody talks about it:
## "M. Hale" is old and yellow, from an old typewriter, and the ink is pale. Somebody has had this locker for a very long time.
## Sterling's is new, white and printed, in a silver frame. Mr. Varga wrote his own, in the careful hand of his book.
## Rowe's has a round hole at the end, like a checked train ticket (Case 3).
## Renn printed his own on the big machine at his work: green stripes, small holes at both ends, a name made of dots (Case 4).
func _name_card(door: Node3D, at: Vector3, name_key: StringName) -> void:
	var paper := Color(0.80, 0.81, 0.79)
	var metal: Material = ClubParts.brass()
	match name_key:
		&"CLUB_CARD_HALE":
			paper = Color(0.70, 0.62, 0.47)
		&"CLUB_CARD_MARSH":
			paper = Color(0.93, 0.94, 0.95)
			metal = ClubParts.paint(Color(0.80, 0.83, 0.88), 0.30, 0.95)
		&"CLUB_CARD_VARGA":
			paper = Color(0.80, 0.77, 0.68)
	var frame := ClubShapes.new()
	frame.box(at, Vector3(0.176, 0.064, 0.006))
	frame.add_to(door, "CardFrame", metal)
	var card := ClubShapes.new()
	card.box(at + Vector3(0.0, 0.0, -0.0027), Vector3(0.160, 0.048, 0.003))
	card.add_to(door, "Card", ClubParts.paint(paper, 0.9))
	var front: Vector3 = at + Vector3(0.0, 0.0, -0.0045)
	if name_key == &"CLUB_CARD_HALE":
		_ink(door, tr(name_key), front, false, 0.0255, Color(0.27, 0.20, 0.15), 0.0017)
		return
	if name_key == &"CLUB_CARD_VARGA":
		_ink(door, tr(name_key), front, true, 0.030, Color(0.05, 0.08, 0.20), 0.0015)
		return
	if name_key == &"CLUB_CARD_RENN":
		_computer_paper(door, front)
		_dots(door, tr(name_key), front + Vector3(0.0, 0.0, -0.0004), 0.0036, Color(0.10, 0.12, 0.17))
		return
	if name_key == &"CLUB_CARD_ROWE":
		_hole(door, front + Vector3(-0.0655, 0.0, 0.0), 0.0062) # you look from -z, so -x is the right end
	var text := Label3D.new()
	text.name = "Name"
	text.text = tr(name_key)
	text.font_size = 64
	text.pixel_size = 0.00046
	text.outline_size = 0
	text.modulate = Color(0.08, 0.10, 0.13)
	text.shaded = true
	text.double_sided = false
	text.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	text.position = front
	text.rotation.y = PI
	door.add_child(text)


## A round hole through the card: you see the dark behind it, and the light edge of the paper at the bottom.
func _hole(door: Node3D, at: Vector3, radius: float) -> void:
	for ring: Array in [["HoleEdge", radius * 1.10, Vector3(0.0, -radius * 0.10, 0.0), Color(0.93, 0.94, 0.93)], ["Hole", radius, Vector3(0.0, 0.0, -0.0002), Color(0.030, 0.026, 0.026)]]:
		var st := _flat_ink()
		_dot(st, at + (ring[2] as Vector3), Vector2.ZERO, ring[1], 20)
		_add_ink(door, st, ring[0], ring[3])


## Paper for a big old computer: pale green stripes, and small holes at both ends that pull it through the printer.
func _computer_paper(door: Node3D, at: Vector3) -> void:
	var green := ClubShapes.new()
	for y: float in [0.0165, -0.0055]:
		green.box(at + Vector3(0.0, y - 0.0015, 0.0), Vector3(0.160, 0.011, 0.0002))
	green.add_to(door, "Stripes", ClubParts.paint(Color(0.60, 0.74, 0.67), 0.9), false)
	var st := _flat_ink()
	for x: float in [-0.0735, 0.0735]:
		for y: float in [0.0165, 0.0055, -0.0055, -0.0165]:
			_dot(st, at + Vector3(0.0, 0.0, -0.0003), Vector2(x, y), 0.0023, 12)
	_add_ink(door, st, "SmallHoles", Color(0.030, 0.026, 0.026))


## The letters of an old computer printer: 5 points wide, 7 points high. "#" = a point of ink.
const PRINTER: Dictionary = {
	"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
	"e": [".....", ".....", ".###.", "#...#", "#####", "#....", ".###."],
	"n": [".....", ".....", "#.##.", "##..#", "#...#", "#...#", "#...#"],
}


func _dots(door: Node3D, words: String, at: Vector3, step: float, colour: Color) -> void:
	var st := _flat_ink()
	var wide: float = (words.length() * 6 - 2) * step
	for i: int in words.length():
		var rows: Array = PRINTER[words[i]]
		for y: int in rows.size():
			for x: int in 5:
				if rows[y][x] == "#":
					_dot(st, at, Vector2(wide * 0.5 - (i * 6 + x) * step, (3 - y) * step), step * 0.54, 8)
	_add_ink(door, st, "Name", colour)


func _flat_ink() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3(0.0, 0.0, -1.0))
	return st


static func _dot(st: SurfaceTool, at: Vector3, middle: Vector2, radius: float, corners: int) -> void:
	for k: int in corners:
		_corner(st, at, middle)
		_corner(st, at, middle + Vector2.from_angle(TAU * float(k) / corners) * radius)
		_corner(st, at, middle + Vector2.from_angle(TAU * float(k + 1) / corners) * radius)


func _add_ink(door: Node3D, st: SurfaceTool, id: String, colour: Color) -> void:
	var m := MeshInstance3D.new()
	m.name = id
	m.mesh = st.commit()
	var ink := StandardMaterial3D.new()
	ink.albedo_color = colour
	ink.roughness = 0.95
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = ink
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(m)


## A name in the game's own letters, typed or by hand, as flat ink on a card. high = how tall the letters are, in metres.
func _ink(door: Node3D, words: String, at: Vector3, by_hand: bool, high: float, colour: Color, thick: float) -> void:
	var lines: Array[Dictionary] = StrokeLetters.write(words, Vector2.ZERO, 1.0, by_hand, 1.0, 0.10 if by_hand else 0.0)
	var room := Rect2(lines[0].points[0], Vector2.ZERO)
	for line: Dictionary in lines:
		for p: Vector2 in line.points:
			room = room.expand(p)
	var size: float = minf(high / room.size.y, 0.136 / room.size.x)
	var st := _flat_ink()
	for line: Dictionary in lines:
		var last := Vector2.INF
		var long: float = 0.0
		for i: int in range(1, line.points.size()):
			long += line.points[i].distance_to(line.points[i - 1]) * size
		var full_stop: bool = long < thick # a typed full stop hits the card harder than a line, and you must see it from your place
		for p: Vector2 in line.points:
			var here: Vector2 = (p - room.get_center()) * size * Vector2(-1.0, -1.0) # you look at it from -z, so left is +x
			_dot(st, at, here, thick * (1.05 if full_stop else 0.5), 12 if full_stop else 6) # round ends
			if last != Vector2.INF and not last.is_equal_approx(here):
				var side: Vector2 = (here - last).normalized().orthogonal() * thick * 0.5
				for c: Vector2 in [last + side, here + side, here - side, last + side, here - side, last - side]:
					_corner(st, at, c)
			last = here
	_add_ink(door, st, "Name", colour)


static func _corner(st: SurfaceTool, at: Vector3, p: Vector2) -> void:
	st.add_vertex(at + Vector3(p.x, p.y, 0.0))


func _build_bench() -> void:
	var c: Vector2 = BENCH.get_center()
	var w := ClubShapes.new()
	var deep: float = (BENCH.size.y - 0.010) / 3.0
	for i: int in 3:
		w.box(Vector3(c.x, FLOOR + 0.445, BENCH.position.y + 0.015 + deep * (float(i) + 0.5) + 0.005 * float(i)), Vector3(BENCH.size.x, 0.032, deep))
	for side: float in [-1.0, 0.0, 1.0]:
		var x: float = c.x + side * (BENCH.size.x * 0.5 - 0.15)
		w.box(Vector3(x, FLOOR + 0.215, c.y + 0.015), Vector3(0.05, 0.43, BENCH.size.y - 0.06))
	# a long board with hooks above it. Nothing hangs there
	w.box(Vector3(c.x, FLOOR + 1.62, NEAR + 0.012), Vector3(BENCH.size.x, 0.11, 0.024))
	w.add_to(self, "Bench", _carved(ClubParts.wood(false, Color(0.70, 0.76, 0.83))))
	var hooks := ClubShapes.new()
	for i: int in 6:
		var x: float = c.x + (float(i) - 2.5) * 0.38
		hooks.box(Vector3(x, FLOOR + 1.615, NEAR + 0.028), Vector3(0.022, 0.060, 0.008))
		hooks.box(Vector3(x, FLOOR + 1.592, NEAR + 0.055), Vector3(0.009, 0.009, 0.050))
		hooks.box(Vector3(x, FLOOR + 1.606, NEAR + 0.077), Vector3(0.009, 0.034, 0.009))
	hooks.add_to(self, "Hooks", ClubParts.brass())
	ClubParts.stop(self, Vector3(BENCH.size.x, 0.46, BENCH.size.y), Vector3(c.x, FLOOR + 0.23, c.y))


## The mat at the back door is white with the dust of the alley. Nobody talks about it.
func _build_mat() -> void:
	var c: Vector2 = MAT.get_center()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scenes/club/club_mat.gdshader")
	mat.set_shader_parameter("half_size", MAT.size * 0.5)
	var m := MeshInstance3D.new()
	m.name = "Mat"
	var b := BoxMesh.new()
	b.size = Vector3(MAT.size.x, 0.014, MAT.size.y)
	m.mesh = b
	m.material_override = mat
	m.position = Vector3(c.x, FLOOR + 0.007, c.y)
	add_child(m)
	var dust := MeshInstance3D.new() # the dust goes a little further than the mat
	dust.name = "Dust"
	var plane := PlaneMesh.new()
	plane.size = Vector2(1.9, 1.5)
	dust.mesh = plane
	var soft := ShaderMaterial.new()
	soft.shader = load("res://scenes/club/club_dust.gdshader")
	soft.set_shader_parameter("middle", Vector2(c.x - 0.55, c.y))
	dust.material_override = soft
	dust.position = Vector3(c.x - 0.55, FLOOR + 0.002, c.y)
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)


func _build_light() -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.80, 0.86, 0.92)
	glass.emission_enabled = true
	glass.emission = LAMP_COLOUR
	glass.emission_energy_multiplier = 0.32
	glass.roughness = 0.35
	var globe := MeshInstance3D.new()
	globe.name = "Globe"
	var ball := SphereMesh.new()
	ball.radius = 0.125
	ball.height = 0.25
	globe.mesh = ball
	globe.material_override = glass
	globe.position = LAMP
	globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(globe)
	var rod := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.010
	tube.bottom_radius = 0.010
	tube.height = HIGH - LAMP.y - 0.11
	rod.mesh = tube
	rod.material_override = ClubParts.brass()
	rod.position = Vector3(LAMP.x, (HIGH + LAMP.y + 0.11) * 0.5, LAMP.z)
	rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rod)
	var light := OmniLight3D.new()
	light.name = "LampLight"
	light.position = LAMP
	light.light_color = LAMP_COLOUR
	light.light_energy = LAMP_ENERGY
	light.omni_range = 6.5
	light.omni_attenuation = 1.1
	light.light_size = 0.12
	light.light_specular = 0.04 # more makes white spots on the old plaster
	light.shadow_enabled = true
	light.shadow_bias = 0.04
	light.shadow_blur = 1.4
	add_child(light)
	_build_alley_light()


## The light that comes in over the back door, like the light of the tall windows in the hall: a patch on the floor, and a beam in the air.
## The lamp in the alley is an old mercury lamp: it gives a cold, bluish white light, and in 2005 many of them still hung outside.
func _build_alley_light() -> void:
	var middle := Vector3(RIGHT, GLASS.get_center().y, GLASS.get_center().x)
	var way: Vector3 = middle - ALLEY_LAMP
	var light := SpotLight3D.new()
	light.name = "AlleyLight"
	light.transform = Transform3D(Basis.looking_at(way), ALLEY_LAMP)
	light.light_color = ALLEY_COLOUR
	light.light_energy = ALLEY_ENERGY
	light.light_specular = 0.15
	light.spot_range = 24.0
	light.spot_attenuation = 0.0
	light.spot_angle = rad_to_deg(atan(0.62 / way.length()))
	light.spot_angle_attenuation = 0.01 # the shape comes from the window and not from the lamp
	light.light_projector = _shape_of_the_glass(light.transform)
	light.shadow_enabled = true # without it Godot does not use the picture of the window
	light.shadow_bias = 0.05
	light.shadow_blur = 1.5
	add_child(light)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scenes/club/club_beam_small.gdshader")
	mat.set_shader_parameter("lamp", ALLEY_LAMP)
	mat.set_shader_parameter("glass_x", RIGHT)
	mat.set_shader_parameter("glass", Vector4(GLASS.position.x, GLASS.position.y, GLASS.end.x, GLASS.end.y))
	mat.set_shader_parameter("strong", BEAM)
	mat.render_priority = 100
	var m := MeshInstance3D.new()
	m.name = "Beam"
	var b := BoxMesh.new() # the room from the back door to your locker. The shader finds the beam in it
	b.size = Vector3(5.2, HIGH, 2.2)
	m.mesh = b
	m.position = Vector3(RIGHT - 2.6, FLOOR + HIGH * 0.5, 5.35)
	m.material_override = mat
	m.layers = ClubHall.BEAM_LAYER
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	mat.set_shader_parameter("box_at", m.position)
	_beam = mat


## What the lamp throws: the small window with its bar, and soft edges.
func _shape_of_the_glass(from: Transform3D) -> Texture2D:
	const N: int = 192
	var wide: float = 0.62 / (Vector3(RIGHT, GLASS.get_center().y, GLASS.get_center().x) - from.origin).length()
	var soft: float = 0.045
	var img: Image = Image.create(N, N, false, Image.FORMAT_RGB8)
	for py: int in N:
		for px: int in N:
			var look := Vector3((float(px) + 0.5) / N * 2.0 - 1.0, 1.0 - (float(py) + 0.5) / N * 2.0, 0.0) * wide
			look.z = -1.0
			var d: Vector3 = from.basis * look
			var p: Vector3 = from.origin + d * ((RIGHT - from.origin.x) / d.x)
			var c: Vector2 = Vector2(p.z, p.y) - GLASS.get_center()
			var half: Vector2 = GLASS.size * 0.5 - Vector2.ONE * GLASS_DEEP.z
			var far: float = maxf(absf(c.x) - half.x, absf(c.y) - half.y)
			var k: float = (1.0 - smoothstep(-soft, soft, far)) * lerpf(0.45, 1.0, smoothstep(0.0, 0.065, absf(c.x)))
			img.set_pixel(px, py, Color(k, k, k))
	return ImageTexture.create_from_image(img)
