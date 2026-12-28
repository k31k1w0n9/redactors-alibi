class_name Office304Builder
extends Node3D

## Builds one floor of City Hall in October 2005:
## Office 304, the hall outside with all its doors, and Novak's closet behind the south end of the hall.
## Keiki, 28 December: "Version B". Odd numbers are on the west side of the hall, even numbers on the east side, as in most American houses.
## So 301 and 305 are across from 302 and 304, and between them is a long empty wall.
## The look of Office 304: the lamps and the light of test-11 in a small, nearly empty room. Victor's own things say that a man was here
## a minute ago: glasses, a jacket on the chair, a hat and an umbrella. Everything stands where he would use it from his chair.
## The door has ribbed glass in its top half, and somebody stands behind it. The window beside it looks into the hall, its blinds are shut.
## Keiki, 27 December: from the open door you see the visitor's chair first, then the desk. So all furniture stands in one node, `_room`,
## and FURNITURE turns this node to the door. Places of furniture are written as you see them from the door: x to the right, z to you.
## tests/test_office_look.gd keeps these rules.
## Instantiates all 13 Blender 4.2 .glb props (CC0 Poly Haven + bespoke) + MPFB2 rigged corridor silhouette.

const LIST: StringName = &"LIST"           # Victor's list. Not a clue: nothing in the case book, the board or the hints speaks about it
const LAMP: StringName = &"LAMP"           # his red lamp. Not a clue either: Hale only says what everybody can see
const FURNITURE := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(0.2, 0, 0)) # a quarter turn: Victor looks at the door
const FLUTED_3D_SHADER_PATH: String = "res://fx/fluted_glass_3d.gdshader"

const DESK_AT := Vector3(-0.10, 0.745, 0.08)      # the middle of the long part of Victor's desk. A visitor stands on the south side of it
const DESK_TURN: float = 0.0                     # the desk and all things on it can turn a little in the room
const DESK := Rect2(-1.40, -0.40, 2.60, 0.96)      # the long part from above: x and z in metres
const DESK_SIDE := Rect2(0.53, -0.93, 0.67, 0.53)  # the side part goes back towards the cabinets. The computer stands where the two parts meet, and the drawers of the cabinets can still open
const GLB_P01: String = "res://assets/environment/props/prop_pill_bottle_p01.glb"
## Phone, mug and blotter drawn like target picture 1. Set to false to get the first black dial phone and tea cup back.
## Both versions show the same clue facts and use the same clue boxes.
const CLUE_PROPS_LIKE_PICTURE: bool = true
const GLB_P02: String = "res://assets/environment/props/prop_pad_tea_mug_p02_v3.glb"
const GLB_P03: String = "res://assets/environment/props/prop_bakelite_phone_p03_v2.glb"
const GLB_P02_FIRST: String = "res://assets/environment/props/prop_blotter_tea_mug_p02.glb"
const GLB_P03_FIRST: String = "res://assets/environment/props/prop_bakelite_phone_p03.glb"
const SHOE_MARK: String = "res://assets/environment/textures/shoe_mark.png" # drawn by tools/pictures/shoe_marks.py
const GLB_P05: String = "res://assets/environment/props/prop_visitor_chair_runner_p05.glb"
const GLB_P06: String = "res://assets/environment/props/prop_door_304.glb"   # the same kind of door as 303
const GLB_P07: String = "res://assets/environment/props/prop_novak_table_p07.glb" # the burst part of the lamp, the oil, key MK-3 and the gloves
const GLB_P08: String = "res://assets/environment/props/prop_grounds_plan_p08.glb"
const GLB_FOLDER: String = "res://assets/environment/props/prop_manila_folder_v2.glb"
# the lamps of test-11
const GLB_BANKER_LAMP: String = "res://assets/environment/props/prop_banker_lamp_red_v2.glb"
const GLB_PENDANT: String = "res://assets/environment/props/prop_pendant_cone_v2.glb"
# the quiet room (tools/blender/v2/quiet304)
const GLB_P04: String = "res://assets/environment/props/prop_steel_credenza_p04_v2.glb" # the row of file cabinets
const GLB_SWITCH: String = "res://assets/environment/props/prop_light_switch_v2.glb"
const GLB_CLOCK: String = "res://assets/environment/props/prop_office_clock.glb"
const GLB_PAPER_BALLS: String = "res://assets/environment/props/prop_paper_balls.glb"
const GLB_BUNDLE: String = "res://assets/environment/props/prop_taped_bundles.glb"
# the office of the late 1990s (tools/blender/v2/office90s)
const GLB_DESK: String = "res://assets/environment/props/prop_desk_l_shape.glb"
const GLB_COMPUTER: String = "res://assets/environment/props/prop_office_pc_90s.glb"
const GLB_RECORDER: String = "res://assets/environment/props/prop_reel_recorder_black.glb"
const GLB_BOOKCASE: String = "res://assets/environment/props/prop_bookcase_glass.glb"
const GLB_CERTIFICATE: String = "res://assets/environment/props/prop_certificate.glb"
const GLB_BIN: String = "res://assets/environment/props/prop_wire_bin.glb"
# what Victor left here (tools/blender/v2/lived304)
const GLB_CHAIR: String = "res://assets/environment/props/prop_arm_chair_jacket.glb"
const GLB_COAT_STAND: String = "res://assets/environment/props/prop_coat_stand.glb"
const GLB_GLASSES: String = "res://assets/environment/props/prop_round_glasses.glb"
const GLB_PENCIL: String = "res://assets/environment/props/prop_pencil_red.glb"
const GLB_FAX: String = "res://assets/environment/props/prop_fax_machine.glb"
const GLB_TRAY: String = "res://assets/environment/props/prop_letter_tray.glb"
const GLB_BOARD: String = "res://assets/environment/props/prop_notice_board.glb"
const GLB_BUNDLE_THIN: String = "res://assets/environment/props/prop_taped_bundle_thin.glb"
# the hall and Novak's closet (tools/blender/v2/novak_closet), Keiki's pictures 2, 3 and 11 of 26 December
const GLB_DOOR: String = "res://assets/environment/props/prop_door_hall.glb"      # the door of 304 without the scratch and the oil
const GLB_KEY: String = "res://assets/environment/props/prop_key_on_hook.glb"     # Victor's own key, without a name
const GLB_READER: String = "res://assets/environment/props/prop_card_reader.glb" # why the house knows who went through a door, and when
const GLB_POLICE_TAPE: String = "res://assets/environment/props/prop_police_tape_rest.glb"
const GLB_TAPE_BOXES: String = "res://assets/environment/props/prop_tape_boxes.glb"
const GLB_NEW_LOCK: String = "res://assets/environment/props/prop_new_lock.glb"
const GLB_CAMERA: String = "res://assets/environment/props/prop_hall_camera.glb"
# what an American office floor must have (tools/blender/v2/american, the rules stand in look/whole-game-check.md of the project files)
const GLB_STAIRS: String = "res://assets/environment/props/prop_door_stairs.glb"
const GLB_EXIT: String = "res://assets/environment/props/prop_exit_sign.glb"
const GLB_ELEVATOR: String = "res://assets/environment/props/prop_elevator_door.glb"
const GLB_EXTINGUISHER: String = "res://assets/environment/props/prop_fire_extinguisher.glb"
const GLB_ALARM: String = "res://assets/environment/props/prop_alarm_box.glb"
const GLB_BATTERY_LAMP: String = "res://assets/environment/props/prop_battery_lamp.glb"
const GLB_POST_BOXES: String = "res://assets/environment/props/prop_post_boxes.glb"
const GLB_TABLE: String = "res://assets/environment/props/prop_work_table.glb"
const GLB_TAPES: String = "res://assets/environment/props/prop_day_tapes.glb"
const GLB_VIDEO: String = "res://assets/environment/props/prop_closet_recorder.glb"
const GLB_KEYS: String = "res://assets/environment/props/prop_key_board.glb"
const GLB_BREAKER: String = "res://assets/environment/props/prop_breaker_box.glb"
const GLB_BROOM: String = "res://assets/environment/props/prop_broom.glb"
const GLB_MARSH_SIL: String = "res://assets/characters/char_marsh_1968.glb"

const ROOM_SCALE: float = 1.064           # room is this much larger than the one measured in the picture
const OFFICE_CEILING_Y: float = CityHallSet.CEILING
const LAYER_PENDANT: int = 2              # the pendant shade is not lit by its own bulb
const LAYER_RED_LAMP: int = 4             # the red lamp body is not lit by its own down light

const LAMP_AT := Vector3(-0.038, 1.709, -0.091)    # the bulb of the hanging lamp
## The small red lamp on the desk: right, near. It stands at the front corner of his writing pad, on his left: so his right hand makes no shadow on the paper,
## it hides no clue from you, and he could really fall on it, as the police say (look/furniture-placing.md of the project files)
const RED_LAMP := Vector2(0.345, 0.29)
const RED_LAMP_TURN: float = 166.0                 # its open side looks to Victor

const DOOR_AT := Vector3(-2.700, 0.0, -0.95)      # the door is in the west wall, between the office and the hall. This is the middle of it
const DOOR_WIDTH: float = 1.06                    # with its frame
const DOOR_TOP: float = 2.165
const DOOR_ANGLE: float = 94.0                    # it opens into the room, away from Victor's desk
const DOOR_SECONDS: float = 0.85
const DOOR_NEAR: float = 1.75                     # it opens when you come this close and look at it ...
const DOOR_FAR: float = 2.05                      # ... and falls shut when you are this far away again. So it shuts behind you when you come to the desk
const HALL_CEILING: float = 2.985
const HALL := Rect2(-5.2, -9.0, 2.46, 14.2)       # the hall from above: x and z in metres. North is -z
const HALL_LIGHTS: Array[float] = [3.44, -0.11, -3.66, -7.21] # the flat lights in the ceiling of the hall, along its length, in equal steps
const WALKER_AT := Vector3(-3.05, 0.0, -1.20)     # somebody stands right behind the glass of the door, in the hall
const WALKER_GONE: float = 4.6                    # and walks off that far to the south
const WALKER_FLEES: float = 1.95                  # when you come this close to the door, he goes. From the desk you still see him
const WINDOW := Rect2(0.48, 0.98, 0.80, 1.36)     # beside the door, in the wall to the hall, blinds shut on both sides: z, sill, width, height

const CHAIR_AT := Vector3(-0.05, 0.0, -0.93)      # Victor's chair, behind his writing pad
const PAD := Vector2(-0.14, 0.015)                # his writing pad on the desk: right, near
const FOLDER := Vector2(-0.125, 0.015)            # his folder lies on the pad
const FOLDER_TURN: float = -22.0
const FOLDER_SIZE: float = 1.22
const COMPUTER := Vector2(0.965, -0.17)           # the computer stands in the corner of the desk: he turns his chair to the left and types
const COMPUTER_TURN: float = 215.0                # the screen looks to the chair
const BIN_AT := Vector3(1.50, 0.0, -0.72)         # the waste paper bin, close to the side part of the desk and not before the drawers of the cabinets
# the standard pieces of a City Hall office. Hale has the same rank as Victor, so MorningDesk3D puts them into the same places (like_victors)
const BOOKCASE_AT := Vector3(-0.56, 0.0, -2.390)
const COAT_STAND_AT := Vector3(-1.36, 0.0, -2.08)
const CABINETS_AT := Vector3(1.31, 0.0, -1.96)
const CABINETS_TOP: float = 0.984
const FAX_AT := Vector3(1.38, CABINETS_TOP, -1.98)
const PAPERS_AT := Vector3(0.84, CABINETS_TOP, -1.98) # his papers with red tape. Hale's are white and lie in the same place
const WALL_CLOCK_AT := Vector3(1.32, 1.98, -2.400)
const NOTICE_BOARD_AT := Vector3(-2.40, 1.56, 0.10) # on the wall at your left when you come in (Keiki's picture 4)
const CERTIFICATE_AT := Vector3(-1.02, 1.33, -2.399) # Hale had one in the same place
const CERTIFICATE_SIZE := Vector2(0.375, 0.285)
const TRAY_AT := Vector3(2.02, CABINETS_TOP, -1.98) # on the cabinets
const CALENDAR_AT := Vector3(0.09, 1.46, -2.397)  # on the wall behind his chair, between the bookcase and the cabinets: you see it from the door
const SWITCH_AT := Vector3(-2.600, 1.20, DOOR_AT.z + DOOR_WIDTH * 0.5 + 0.19)
const KEY_AT := Vector3(-2.600, 1.44, SWITCH_AT.z + 0.115) # Victor's key hangs beside the door, inside. So nobody took it: clue P-06
## Two double sockets and one phone plug in every office: place among the furniture, where it looks, phone or not
const WALL_PLATES: Array = [[Vector3(-2.400, 0.0, 0.62), 90.0, false], [Vector3(2.400, 0.0, -0.66), -90.0, false], [Vector3(2.400, 0.0, -0.86), -90.0, true]]
const VISITOR_AT := Vector3(-0.85, 0.0, 1.05)     # the chair for a visitor, on its piece of carpet: the first thing you see from the door
const RUNNER := Rect2(-1.33, 0.62, 0.96, 2.12)    # the red carpet from the door to the desk
const CLOCK_CASE_1: float = 7.0 * 60.0 + 50.0     # it is ten to eight when you first come in: Leah brought the tea at 07:35, and Sterling waits until 08:05 the next day
const CLOCK_EVENING: float = 21.0 * 60.0 + 15.0   # Wednesday, when you come back from the club
const CLOCK_CASE_2: float = 11.0 * 60.0 + 25.0    # Thursday, after the plan at 11:20

# all other doors of the hall stay shut. The number is where the middle of the door is, along the hall
const DOOR_301_Z: float = -7.70                   # west side
const DOOR_305_Z: float = 3.55                    # west side, the office of Reyes. From 301 to 305 there is only wall, and nobody says why
const DOOR_302_Z: float = -5.20                   # east side
const ELEVATOR_Z: float = -7.90                   # east side
const ELEVATOR_WIDTH: float = 1.084               # with its frame
const ELEVATOR_TOP: float = 2.215
const STAIRS_1_X: float = -3.97                   # the way out at the north end. A floor needs two, far from each other (29 CFR 1910.36)
const STAIRS_2_Z: float = 3.67                    # the way out on the east side, across from 305: who leaves here must pass the door of Reyes
const EXIT_HIGH: float = 2.42                     # the middle of the red signs over both
const BESIDE_DOOR: float = DOOR_WIDTH * 0.5 + 0.190 # from the middle of a door to its number, on the side of the knob
const EXTINGUISHER_Z: float = 2.72
const ALARM_HIGH: float = 1.17                    # a fire alarm box hangs under the sign of each way out, its handle 3 1/2 to 4 1/2 feet high
const MAP_AT := Vector3(-5.175, 1.50, 2.00)       # the map of the house hangs between the post boxes and the door of 305 ...
const MAP_TURN: float = 90.0                      # ... and looks across the hall
const CAMERA_AT := Vector3(-2.740, 2.32, -0.06)   # the only camera of this floor hangs between door 304 and the window ...
const CAMERA_LOOKS_AT := Vector3(-4.00, 0.90, -1.80) # ... and looks at whoever comes to 304. The closet is behind its back
const POST_BOXES_AT := Vector3(-5.200, 1.23, 0.50)
## From left to right. The first card is empty: nobody knows whose box that is, and it is always full. Novak has put a note there
const POST_BOXES: Array[String] = ["", "Hale", "Leah", "Novak", "Reyes", "Sterling", "Victor"]
const CLOSET := Rect2(-5.2, 5.4, 2.46, 2.30)      # Novak's closet from above, behind the south end of the hall
const CLOSET_DOOR_AT := Vector3(-3.73, 0.0, 5.295) # its door stands open, flat at the wall of the hall
const CLOSET_DOOR_ANGLE: float = 167.0
const CLOSET_LAMP := Vector3(-3.86, 2.03, 6.66)
const TABLE_AT := Vector3(-3.50, 0.0, 7.385)
## Every day has a number, and that is all that stands on a tape. The place of 062 is free. Nobody speaks about it.
const DAY_TAPES: Array[String] = ["059", "060", "061", "063", "064", "065"]
const BATTERY_TAG: Array[String] = ["Waiting for a battery."]
const YEAR_BOXES: Array[String] = ["001-100", "101-200", "201-284"] # yesterday was day 284
## MK-3 is not on its hook: it lies on the table. The last key has no name. Never a room number here: MK-3 opens many doors, and K-14 hangs on another list.
const KEY_HOOKS: Array[String] = ["MK-1", "MK-2", "MK-3", "MK-4", "MK-5", ""]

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
var _walker_fled: float = 0.0                     # 0 = he stands at the door, 1 = he is gone
var _room: Node3D = null                          # all furniture of Office 304, with its lamps
var _door_leaf: Node3D = null
var _door_open: float = 0.0
var _door_wanted: bool = false
var _door_held: bool = false                      # for tests and pictures: the door stays open
var _door_spill: SpotLight3D = null               # the light of the hall that falls in while the door is open
var _glass_lights: Array[OmniLight3D] = []        # they only stand for the glass of door 304 as you see it from inside
var _door_blocks: Array[CollisionShape3D] = []    # the shut door, and the floor that it swings over
var _clock_hands: Array[Node3D] = []              # hour, minute, second
var _clock_evening: bool = false
var _clock_seconds: float = 0.0                   # how long you have been in this part of the house
var _mat_wall: StandardMaterial3D
var _mat_wall_alt: StandardMaterial3D
var _mat_floor: StandardMaterial3D
var _mat_ceiling: StandardMaterial3D
var _mat_mullion: StandardMaterial3D
var _mat_void: StandardMaterial3D
var _mat_plaster: StandardMaterial3D
var _mat_trim: StandardMaterial3D


func _ready() -> void:
	_init_materials()
	_room = Node3D.new()
	_room.name = "Furniture304"
	_room.transform = FURNITURE
	add_child(_room)
	_build_architecture()
	_build_office_304_props()
	var cards := WrittenCards.new()
	cards.name = "WrittenCards"
	add_child(cards)
	_build_hall_things(cards)
	_build_closet(cards)
	cards.finish()
	_build_hall_doors()
	_build_lighting()
	_build_corridor_walker()
	_door_wanted = true # you come in, so the door is open
	_set_door(1.0)
	_bake_global_light()


func _process(delta: float) -> void:
	_turn_clock(delta)
	_work_door(delta)


## How far the door is open: 0 = shut, 1 = wide open.
func door_open() -> float:
	return _door_open


## How far somebody stands from the edge of Victor's desk, on the floor.
func way_to_the_desk(at: Vector3) -> float:
	var here: Vector3 = _room.to_local(at)
	var spot := Vector2(here.x, here.z)
	return spot.distance_to(spot.clamp(DESK.position, DESK.end))


func place_name(at: Vector3) -> String:
	var here: Vector3 = to_local(at)
	if here.x > DOOR_AT.x:
		return "CITY HALL, OFFICE 304"
	return "CITY HALL, NOVAK'S CLOSET" if here.z > CLOSET_DOOR_AT.z else "CITY HALL, 3RD FLOOR HALL"


func hold_door_open(on: bool) -> void:
	_door_held = on
	if on:
		_set_door(1.0)


## The door opens when you walk up to it, and falls shut when you are gone. You only ever see a shadow behind its glass:
## when you come close he walks off, and in the open door nobody is there.
func _work_door(delta: float) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null or _door_leaf == null:
		return
	var from: Vector3 = to_local(eye.global_position)
	var way := Vector2(DOOR_AT.x - from.x, DOOR_AT.z - from.z)
	if way.length() > 12.0: # the player is in another place of the game
		return
	var look: Vector3 = -(global_basis.inverse() * eye.global_basis.z)
	var looks_at_it: bool = Vector2(look.x, look.z).normalized().dot(way.normalized()) > 0.60
	if way.length() < DOOR_NEAR and looks_at_it:
		_door_wanted = true
	elif way.length() > DOOR_FAR:
		_door_wanted = false
	var somebody_there: bool = _corridor_walker != null and _corridor_walker.visible and _corridor_walker.position.z < DOOR_AT.z + 0.85
	var goal: float = 1.0 if (_door_wanted and not somebody_there) or _door_held or _door_open > 0.0 and _door_wanted else 0.0
	if not is_equal_approx(_door_open, goal):
		if _door_open <= 0.0 and not _door_held:
			_door_sound(&"play_door_creak")
		_set_door(move_toward(_door_open, goal, delta / DOOR_SECONDS))
	if _corridor_walker == null:
		return
	# he stands behind the glass a while, walks off along the hall and comes back
	_walker_time = fmod(_walker_time + delta, 26.0) if _walker_fled <= 0.0 else 0.0
	var go: float = smoothstep(9.0, 16.0, _walker_time) - smoothstep(18.0, 26.0, _walker_time)
	if way.length() < WALKER_FLEES or _door_open > 0.0:
		_walker_fled = minf(1.0, _walker_fled + delta / 0.7)
	elif way.length() > DOOR_FAR:
		_walker_fled = maxf(0.0, _walker_fled - delta / 5.0)
	_corridor_walker.position.z = lerpf(WALKER_AT.z, WALKER_GONE, go) + _walker_fled * 2.0
	_corridor_walker.visible = from.x > -2.6 and _door_open <= 0.0 and _walker_fled < 1.0
	light_the_glass(1.0 - _door_open if from.x > -2.6 else 0.0)


## The shape behind the ribbed glass needs a pale wall behind it. In the hall itself all light comes from the lamps in the ceiling, so there these two
## lights are off: else the camera and the post boxes would throw a shadow that no lamp explains. 1 = you are in Office 304 and its door is shut
func light_the_glass(amount: float) -> void:
	for light: OmniLight3D in _glass_lights:
		light.light_energy = float(light.get_meta(&"full")) * amount
		light.visible = amount > 0.01


func _set_door(amount: float) -> void:
	_door_open = amount
	_door_leaf.rotation_degrees.y = DOOR_ANGLE * smoothstep(0.0, 1.0, amount)
	CityHallSet.shine_through_door(_door_spill, amount)
	for shape: CollisionShape3D in _door_blocks: # nobody walks into a door that is still swinging
		shape.disabled = amount >= 1.0


func _door_sound(what: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method(what):
		am.call(what)


## The clock runs, but only while you are here. A clock that stands still looks like a clue.
func _turn_clock(delta: float) -> void:
	if _clock_hands.is_empty():
		return
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye != null and absf(to_local(eye.global_position).x) < 6.0:
		_clock_seconds += delta
	if CaseState.is_evening() != _clock_evening: # the clock went on while you were in the club
		_clock_evening = CaseState.is_evening()
		_clock_seconds = 0.0
	var minutes: float = (CLOCK_EVENING if _clock_evening else (CLOCK_CASE_1 if CaseState.active_case == 1 else CLOCK_CASE_2)) + _clock_seconds / 60.0
	_clock_hands[0].rotation.z = -TAU * fposmod(minutes / 720.0, 1.0)
	_clock_hands[1].rotation.z = -TAU * fposmod(minutes / 60.0, 1.0)
	_clock_hands[2].rotation.z = -TAU * floorf(fposmod(_clock_seconds, 60.0)) / 60.0


func set_optical_clarity(clarity: float) -> void:
	var c: float = clampf(clarity, 0.0, 1.0)
	for mat: ShaderMaterial in _glass_materials:
		mat.set_shader_parameter("optical_clarity", c)


func _init_materials() -> void:
	_mat_wall = pbr_mat("plaster_grey_04", Color(0.26, 0.40, 0.54), Vector3(0.45, 0.45, 0.45), 0.92, 0.0, 0.42)
	_mat_wall_alt = pbr_mat("plaster_grey_04", Color(0.22, 0.35, 0.48), Vector3(0.45, 0.45, 0.45), 0.92, 0.0, 0.42)
	_mat_floor = CityHallSet.floor_tiles()
	_mat_ceiling = pbr_mat("brushed_concrete_04", Color(0.24, 0.34, 0.44), Vector3(0.45, 0.45, 0.45), 0.95, 0.0, 0.45)
	_mat_mullion = pbr_mat("blue_metal_plate", Color(0.18, 0.28, 0.38), Vector3(0.75, 0.75, 0.75), 0.58, 0.35, 0.50)
	_mat_void = matte_mat(COL_VOID, 0.98)
	_mat_plaster = CityHallSet.wall()
	_mat_trim = CityHallSet.skirting()


static func pbr_mat(tex_id: String, tint: Color, uv_scale: Vector3, rough_val: float = 1.0, metal_val: float = 1.0, normal_str: float = 0.65) -> StandardMaterial3D:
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


static func painted_mat(dir: String, tint: Color, uv_scale: float, normal_str: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.albedo_texture = load(dir + "albedo.png") as Texture2D
	m.roughness_texture = load(dir + "orm.png") as Texture2D
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.normal_enabled = true
	m.normal_texture = load(dir + "normal.png") as Texture2D
	m.normal_scale = normal_str
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv_scale
	return m


## The stone floor of the hall. It must be hard: Reyes hears sharp heels on it
static func hall_floor() -> StandardMaterial3D:
	var m: StandardMaterial3D = pbr_mat("terrazzo_tiles", Color(0.42, 0.60, 0.83), Vector3(0.75, 0.75, 0.75), 0.62, 0.0, 0.35)
	m.metallic_specular = 0.0 # stone with small stones in it, worn dull. A round white spot on it would look like a lamp that is not there
	return m


## The red carpet of the offices
static func red_carpet() -> StandardMaterial3D:
	return pbr_mat("dirty_carpet", Color(0.76, 0.07, 0.09), Vector3(1.15, 1.15, 1.15), 1.0, 0.0)


static func matte_mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _build_architecture() -> void:
	var mat_terrazzo: StandardMaterial3D = hall_floor()
	var north: float = HALL.position.y
	var hall_long: float = HALL.size.y

	_add_solid_box(self, "MainFloor", Vector3(-0.05, -0.1, 1.4), Vector3(5.3, 0.2, 7.6), _mat_floor)
	_add_solid_box(self, "CorridorFloor", Vector3(-3.95, -0.1, HALL.get_center().y), Vector3(2.7, 0.2, hall_long), mat_terrazzo)
	_add_visual_box(_room, "OfficeCrimsonRunner", Vector3(RUNNER.get_center().x, 0.006, RUNNER.get_center().y), Vector3(RUNNER.size.x, 0.012, RUNNER.size.y), red_carpet())
	_add_solid_box(self, "MainCeiling", Vector3(-1.3, 3.3, 1.4), Vector3(7.8, 0.2, 7.6), _mat_ceiling)

	_add_solid_box(self, "HallNorthCeiling", Vector3(-3.95, 3.3, (north - 2.4) * 0.5), Vector3(2.7, 0.2, -2.4 - north), _mat_ceiling)

	_add_solid_box(self, "NorthWall", Vector3(0.0, 1.6, -2.5), Vector3(5.2, 3.2, 0.2), _mat_plaster)
	_add_solid_box(self, "EastWall", Vector3(2.7, 1.6, 1.4), Vector3(0.2, 3.2, 7.6), _mat_plaster)
	var closet_gap := Vector2(CLOSET_DOOR_AT.x - DOOR_WIDTH * 0.5, CLOSET_DOOR_AT.x + DOOR_WIDTH * 0.5)
	_add_solid_box(self, "SouthWallWest", Vector3((-5.4 + closet_gap.x) * 0.5, 1.6, 5.3), Vector3(closet_gap.x + 5.4, 3.2, 0.2), _mat_plaster)
	_add_solid_box(self, "SouthWallEast", Vector3((closet_gap.y + 2.6) * 0.5, 1.6, 5.3), Vector3(2.6 - closet_gap.y, 3.2, 0.2), _mat_plaster)
	_add_solid_box(self, "SouthWallHead", Vector3(CLOSET_DOOR_AT.x, (DOOR_TOP + 3.2) * 0.5, 5.3), Vector3(DOOR_WIDTH, 3.2 - DOOR_TOP, 0.2), _mat_plaster)

	_build_hall()

	# Plain painted walls with a low skirting board, and a lower plaster ceiling inside Office 304
	_add_visual_box(self, "BaseboardNorth", Vector3(0.0, 0.056, -2.392), Vector3(5.2, 0.112, 0.017), _mat_trim)
	_add_visual_box(self, "BaseboardEast", Vector3(2.592, 0.056, 1.4), Vector3(0.017, 0.112, 7.6), _mat_trim)
	_add_visual_box(self, "Office304Ceiling", Vector3(-0.05, OFFICE_CEILING_Y + 0.05, -0.03), Vector3(5.3, 0.10, 4.74), _mat_plaster)

	# West wall of Office 304: plain plaster, the only door and the window beside it
	var gap := Vector2(DOOR_AT.z - DOOR_WIDTH * 0.5, DOOR_AT.z + DOOR_WIDTH * 0.5)
	var w: Rect2 = WINDOW # z, sill, width, height
	_add_solid_box(self, "WestWallFront", Vector3(-2.67, 1.6, (gap.y + w.position.x) * 0.5), Vector3(0.14, 3.2, w.position.x - gap.y), _mat_plaster)
	_add_solid_box(self, "WestWallFar", Vector3(-2.67, 1.6, (w.end.x + 2.4) * 0.5), Vector3(0.14, 3.2, 2.4 - w.end.x), _mat_plaster)
	_add_solid_box(self, "WestWallBelow", Vector3(-2.67, w.position.y * 0.5, w.get_center().x), Vector3(0.14, w.position.y, w.size.x), _mat_plaster)
	_add_solid_box(self, "WestWallAbove", Vector3(-2.67, (w.end.y + 3.2) * 0.5, w.get_center().x), Vector3(0.14, 3.2 - w.end.y, w.size.x), _mat_plaster)
	_build_hall_window()
	_add_visual_box(self, "WestWallHead", Vector3(-2.67, (DOOR_TOP + 3.2) * 0.5, DOOR_AT.z), Vector3(0.14, 3.2 - DOOR_TOP, DOOR_WIDTH), _mat_plaster)
	_add_visual_box(self, "BaseboardWestRear", Vector3(-2.592, 0.056, (gap.x - 2.4) * 0.5), Vector3(0.017, 0.112, gap.x + 2.4), _mat_trim)
	_add_visual_box(self, "BaseboardWest", Vector3(-2.592, 0.056, (gap.y + 2.4) * 0.5), Vector3(0.017, 0.112, 2.4 - gap.y), _mat_trim)
	_build_door()

	# South wall, between Office 304 and the stairs: plain plaster
	_add_solid_box(self, "SouthWall304", Vector3(0.0, 1.6, 2.44), Vector3(5.2, 3.2, 0.12), _mat_plaster)
	_add_visual_box(self, "BaseboardSouth304", Vector3(0.0, 0.056, 2.372), Vector3(5.2, 0.112, 0.017), _mat_trim)


## The hall outside: two tones of blue on every wall, a thin dark rail between them, a dark edge under a pale ceiling with flat lights in it (Keiki's
## picture 3 of 26 December). The lights hang where the light of the hall comes from.
func _build_hall() -> void:
	var west: float = HALL.position.x
	var east: float = HALL.end.x
	var north: float = HALL.position.y
	var south: float = HALL.end.y
	# where a door stands in a long wall: its middle, its width, its height
	var in_west: Array[Vector3] = [Vector3(DOOR_301_Z, DOOR_WIDTH, DOOR_TOP), Vector3(DOOR_305_Z, DOOR_WIDTH, DOOR_TOP)]
	var in_east: Array[Vector3] = [Vector3(ELEVATOR_Z, ELEVATOR_WIDTH, ELEVATOR_TOP), Vector3(DOOR_302_Z, DOOR_WIDTH, DOOR_TOP), Vector3(DOOR_AT.z, DOOR_WIDTH, DOOR_TOP), Vector3(STAIRS_2_Z, DOOR_WIDTH, DOOR_TOP)]
	var in_north: Array[Vector3] = [Vector3(STAIRS_1_X, DOOR_WIDTH, DOOR_TOP)]
	var in_south: Array[Vector3] = [Vector3(CLOSET_DOOR_AT.x, DOOR_WIDTH, DOOR_TOP)]
	_wall_with_doors("WestCorridorWall", Vector3(west - 0.10, 0.0, north), Vector3(west - 0.10, 0.0, south), 0.20, in_west)
	_wall_with_doors("WestWallRear", Vector3(-2.67, 0.0, north), Vector3(-2.67, 0.0, DOOR_AT.z - DOOR_WIDTH * 0.5), 0.14, in_east.slice(0, 2)) # Office 304 builds its own part
	_wall_with_doors("WestWallSouth", Vector3(-2.67, 0.0, 2.4), Vector3(-2.67, 0.0, south), 0.14, in_east.slice(3))
	_wall_with_doors("HallNorthWall", Vector3(west - 0.10, 0.0, north - 0.10), Vector3(east + 0.14, 0.0, north - 0.10), 0.20, in_north)
	for side: Array in [
		["HallWest", Vector3(west, 0.0, north), Vector3(west, 0.0, south), Vector3.RIGHT, in_west],
		["HallEast", Vector3(east, 0.0, north), Vector3(east, 0.0, south), Vector3.LEFT, in_east],
		["HallNorth", Vector3(west, 0.0, north), Vector3(east, 0.0, north), Vector3.BACK, in_north],
		["HallSouth", Vector3(west, 0.0, south), Vector3(east, 0.0, south), Vector3.FORWARD, in_south],
	]:
		var part: int = 0
		for piece: Array in _pieces_between(side[1], side[2], side[4]):
			part += 1
			CityHallSet.dress_hall_wall(self, "%s%d" % [side[0], part], piece[0], piece[1], side[3])
		CityHallSet.dark_edge(self, side[0], side[1], side[2], side[3], HALL_CEILING)
	_add_visual_box(self, "HallCeiling", Vector3(HALL.get_center().x, HALL_CEILING + 0.02, HALL.get_center().y), Vector3(east - west + 0.02, 0.04, south - north), matte_mat(Color(0.60, 0.63, 0.64), 0.95))
	for z: float in HALL_LIGHTS:
		CityHallSet.flat_light(self, Vector3(-3.97, HALL_CEILING, z))


## The parts of a wall that are left when you take its doors out: for each part where it begins and where it ends
func _pieces_between(a: Vector3, b: Vector3, doors: Array[Vector3]) -> Array[Array]:
	var way: Vector3 = (b - a).normalized()
	var out: Array[Array] = []
	var from: float = 0.0
	for door: Vector3 in doors:
		var middle: float = (Vector3(door.x, 0.0, door.x) - a).dot(way)
		out.append([a + way * from, a + way * (middle - door.y * 0.5)])
		from = middle + door.y * 0.5
	out.append([a + way * from, b])
	return out


## One wall of the hall from a to b (its middle line on the floor), with a hole for each door, and a block where a shut door stands
func _wall_with_doors(id: String, a: Vector3, b: Vector3, thick: float, doors: Array[Vector3]) -> void:
	var way: Vector3 = (b - a).normalized()
	var deep: Vector3 = Vector3(absf(way.z), 0.0, absf(way.x)) * thick
	var part: int = 0
	for piece: Array in _pieces_between(a, b, doors):
		var long: Vector3 = piece[1] - piece[0]
		_add_solid_box(self, id if part == 0 else "%s%d" % [id, part + 1], (piece[0] + piece[1]) * 0.5 + Vector3(0.0, 1.6, 0.0), long.abs() + deep + Vector3(0.0, 3.2, 0.0), _mat_plaster)
		if part < doors.size():
			var door: Vector3 = doors[part]
			var at: Vector3 = piece[1] + way * door.y * 0.5
			_add_visual_box(self, "%sHead%d" % [id, part + 1], at + Vector3(0.0, (door.z + 3.2) * 0.5, 0.0), (way * door.y).abs() + deep + Vector3(0.0, 3.2 - door.z, 0.0), _mat_plaster)
			_add_collider_box(self, "%sShutDoor%d" % [id, part + 1], at + Vector3(0.0, 1.1, 0.0), (way * door.y).abs() + deep * 0.7 + Vector3(0.0, 2.2, 0.0))
		part += 1


## The window between Office 304 and the hall, one model on each side of the wall. The blinds are always shut: from the hall nobody sees who works here,
## and from inside you only see thin lines of light.
func _build_hall_window() -> void:
	var w: Rect2 = WINDOW
	for side: Array in [["HallWindow", -2.600, 90.0, Color(0.42, 0.55, 0.66)], ["HallWindowOutside", -2.740, -90.0, Color(0.10, 0.15, 0.20)]]:
		var at := Vector3(side[1], w.position.y, w.get_center().x)
		var window: Node3D = _spawn_glb(self, CityHallSet.PROPS % CityHallSet.WINDOW, side[0], at, Vector3(0.0, side[2], 0.0), Vector3(w.size.x / 1.06, 1.0, 1.0))
		var behind := StandardMaterial3D.new() # what you see between the slats: a little light of the hall, or the dark room
		behind.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		behind.albedo_color = side[3]
		(window.find_child("WindowOutside", true, false) as MeshInstance3D).material_override = behind
	_add_collider_box(self, "HallWindowCollider", Vector3(-2.67, w.get_center().y, w.get_center().x), Vector3(0.14, w.size.y, w.size.x))


## An old City Hall door, like 303. Plain ribbed glass in its top half: you see a shape, never a face.
## The frame looks along its own z axis: +z is the hall, -z is Office 304. The leaf hangs on the north side, the handle is on the south side.
func _build_door() -> void:
	var door: Node3D = _spawn_glb(self, GLB_P06, "Door304", DOOR_AT, Vector3(0.0, -90.0, 0.0))
	_door_leaf = door.find_child("DoorLeaf304", true, false) as Node3D
	var size := Vector2(0.664, 0.944)
	for side: String in ["FlutedPane304", "OtherSide304"]:
		var face := QuadMesh.new()
		face.size = size
		var pane := MeshInstance3D.new()
		pane.name = side
		pane.mesh = face
		pane.position = Vector3(0.464, 1.460, 0.018 if side == "FlutedPane304" else 0.028)
		pane.rotation_degrees.y = 180.0 if side == "FlutedPane304" else 0.0
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var mat: ShaderMaterial = _make_fluted_material(roundf(size.x / 0.0175))
		mat.set_shader_parameter("rib_dark", 0.18)
		mat.set_shader_parameter("rib_light", 0.08)
		mat.set_shader_parameter("rib_edge", 0.24)
		mat.set_shader_parameter("rib_uneven", 0.12)
		mat.set_shader_parameter("smear", 0.003)
		mat.set_shader_parameter("seen_tint", Vector3(1.08, 1.0, 0.90))
		pane.material_override = mat
		_door_leaf.add_child(pane)
	# ribbed glass scatters light: an unseen sheet stops hard shadows from the hall from landing on the office walls
	var sheet := MeshInstance3D.new()
	sheet.name = "GlassShadowSheet"
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x + 0.04, size.y + 0.04, 0.004)
	sheet.mesh = bm
	sheet.position = Vector3(0.464, 1.460, 0.023)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_door_leaf.add_child(sheet)
	# the hall side, beside the knob: the number, and a card reader. On the other post a rest of the police tape
	var beside: float = DOOR_AT.z + DOOR_WIDTH * 0.5
	CityHallSet.room_sign(self, Vector3(-2.740, 0.0, beside + 0.190), -90.0, "304")
	_spawn_glb(self, GLB_READER, "CardReader304", Vector3(-2.740, 1.12, beside + 0.115), Vector3(0.0, -90.0, 0.0))
	_spawn_glb(self, GLB_POLICE_TAPE, "PoliceTapeRest", Vector3(-2.7552, 1.42, DOOR_AT.z - 0.503), Vector3(0.0, -90.0, 0.0))
	# P-06: the lock. The hall side of it has the fresh key scratch and the oil: you see it when the door is open
	var p06 := _add_clue_box(&"P-06", &"PROMPT_INSPECT_P06", Vector3.ZERO, Vector3(0.90, 2.07, 0.05))
	remove_child(p06)
	_door_leaf.add_child(p06)
	p06.position = Vector3(0.460, 1.045, 0.023)
	# what you can't walk through while the door is not open: the door itself, and the floor that it swings over
	var body := StaticBody3D.new()
	body.name = "DoorBlock"
	body.collision_layer = PlayerController.LAYER_FEET # you can still look at the lock through it
	add_child(body)
	body.position = DOOR_AT
	for box: Array in [[Vector3(0.05, 1.1, 0.0), Vector3(0.16, 2.2, DOOR_WIDTH + 0.04)], [Vector3(0.52, 1.1, 0.0), Vector3(0.80, 2.2, 0.94)]]:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = box[1]
		col.shape = shape
		col.position = box[0]
		body.add_child(col)
		_door_blocks.append(col)


## A place on Victor's desk, as a visitor sees it: right runs from the left end (-1.30) to the right end (1.30), near from Victor's side (-0.48) to yours (0.48).
## The side part goes on to near = -1.21, for right from 0.63 to 1.30.
static func on_desk(right: float, near: float, up: float = 0.0) -> Vector3:
	return DESK_AT + Vector3(right, up, near).rotated(Vector3.UP, deg_to_rad(DESK_TURN))


func _build_office_304_props() -> void:
	# The desk + invisible collision volume. Everything on it keeps its own clue box.
	var dc := Vector3(DESK_AT.x, 0.0, DESK_AT.z)
	_spawn_glb(_room, GLB_DESK, "VictorsDesk", dc) # its drawers look to Victor
	for part: Rect2 in [DESK, DESK_SIDE]:
		_add_collider_box(_room, "DeskCollider" if part == DESK else "DeskSideCollider", Vector3(part.get_center().x, 0.37, part.get_center().y), Vector3(part.size.x, 0.75, part.size.y))
	# a wire bin with crumpled paper in it. No clue is in it
	var bin: Node3D = _spawn_glb(_room, GLB_BIN, "WasteBin", BIN_AT)
	_spawn_glb(bin, GLB_PAPER_BALLS, "PaperBalls", Vector3(0.0, 0.300, 0.0), Vector3(0.0, 35.0, 0.0))
	_add_collider_box(_room, "BinCollider", BIN_AT + Vector3(0.0, 0.20, 0.0), Vector3(0.33, 0.40, 0.33))
	# beside the handle of the door, where a hand looks for it
	_spawn_glb(self, GLB_SWITCH, "WallSwitch", SWITCH_AT, Vector3(0.0, 90.0, 0.0), Vector3.ONE * CityHallSet.SWITCH_SIZE)
	_spawn_glb(self, GLB_KEY, "VictorsKey", KEY_AT, Vector3(0.0, 90.0, 0.0))
	for plate: Array in WALL_PLATES:
		CityHallSet.wall_plate(_room, plate[0], plate[1], plate[2])
	var clock: Node3D = _spawn_glb(_room, GLB_CLOCK, "OfficeClock", WALL_CLOCK_AT, Vector3.ZERO, Vector3.ONE * 1.15)
	# his computer, in the corner of the desk: a grey office computer of the late 1990s. It has a phone line, because it made the call
	# of 4 seconds. Somebody turned it off at 21:01 (clue D-03), so the screen is dark
	var pc_at: Vector3 = on_desk(COMPUTER.x, COMPUTER.y)
	_spawn_glb(_room, GLB_COMPUTER, "OldComputer", pc_at, Vector3(0.0, DESK_TURN + COMPUTER_TURN, 0.0), Vector3.ONE * 0.94)
	_add_collider_box(_room, "ComputerCollider", pc_at + Vector3(0.0, 0.25, 0.0), Vector3(0.46, 0.50, 0.46))
	_spawn_glb(_room, GLB_FAX, "FaxMachine", FAX_AT, Vector3(0.0, 6.0, 0.0))
	_spawn_glb(_room, GLB_BOARD, "NoticeBoard", NOTICE_BOARD_AT, Vector3(0.0, 90.0, 0.0))
	for hand: String in ["HourHand", "MinuteHand", "SecondHand"]:
		_clock_hands.append(clock.find_child(hand, true, false) as Node3D)
	_turn_clock(0.0)

	# What Victor left here. Not clues, they cannot be inspected
	_spawn_glb(_room, GLB_CHAIR, "VictorsChair", CHAIR_AT, Vector3(0.0, -24.0, 0.0))
	_add_collider_box(_room, "ChairCollider", CHAIR_AT + Vector3(0.0, 0.42, 0.0), Vector3(0.50, 0.84, 0.50))
	_spawn_glb(_room, GLB_COAT_STAND, "CoatStand", COAT_STAND_AT, Vector3(0.0, 20.0, 0.0))
	_add_collider_box(_room, "CoatStandCollider", COAT_STAND_AT + Vector3(0.0, 0.90, 0.0), Vector3(0.40, 1.80, 0.40))
	var bookcase: Node3D = _spawn_glb(_room, GLB_BOOKCASE, "Bookcase", BOOKCASE_AT)
	(bookcase.find_child("BookcaseGlass", true, false) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_collider_box(_room, "BookcaseCollider", BOOKCASE_AT + Vector3(0.0, 0.52, 0.17), Vector3(0.83, 1.04, 0.35))
	_spawn_glb(_room, GLB_CERTIFICATE, "Certificate", CERTIFICATE_AT)
	_spawn_glb(_room, GLB_GLASSES, "RoundGlasses", on_desk(0.095, -0.075, 0.0125), Vector3(0.0, DESK_TURN - 12.0, 0.0), Vector3.ONE * 1.08)
	var tray: Node3D = _spawn_glb(_room, GLB_TRAY, "LetterTray", TRAY_AT, Vector3(0.0, -4.0, 0.0)) # on the cabinets
	_spawn_glb(tray, GLB_BUNDLE_THIN, "TapedBundleInTray", Vector3(0.0, 0.0885, 0.004), Vector3(0.0, 2.0, 0.0))
	_spawn_glb(_room, GLB_BUNDLE, "TapedBundle", PAPERS_AT, Vector3(0.0, 82.0, 0.0)) # on the cabinets
	_spawn_glb(_room, GLB_RECORDER, "TapeRecorder", on_desk(0.72, 0.245), Vector3(0.0, DESK_TURN + 200.0, 0.0)) # its keys look to Victor
	_spawn_glb(_room, GLB_FOLDER, "ManilaFolder", on_desk(FOLDER.x, FOLDER.y, 0.0040), Vector3(0.0, DESK_TURN + FOLDER_TURN, 0.0), Vector3.ONE * FOLDER_SIZE)
	# a page that Victor printed looks out of his folder. You can look at it, but it is no clue, has no string and no hint
	var list: DeskPaper3D = DeskPaper3D.make(&"list", 0.135)
	list.name = "VictorsList"
	list.transform = Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(DESK_TURN + FOLDER_TURN), 0.0)), on_desk(FOLDER.x, FOLDER.y, 0.0070)) * Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(2.5), 0.0)), Vector3(0.006, 0.0, 0.102))
	_room.add_child(list)
	_add_clue_box(LIST, &"LIST_ASK", list.position + Vector3(0.0, 0.010, 0.0), Vector3(0.20, 0.06, 0.18), _room).rotation = list.rotation
	_spawn_glb(_room, GLB_PENCIL, "RedPencil", on_desk(-0.345, 0.005, 0.0040), Vector3(0.0, DESK_TURN + 62.0, 0.0)) # at his right hand
	# a page of March on the wall. 3 March is not on it, and nobody speaks about it
	var calendar: DeskPaper3D = DeskPaper3D.make(&"calendar", 0.420, 0.85)
	calendar.name = "VictorsCalendar"
	calendar.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(90.0), 0.0, 0.0)), CALENDAR_AT)
	_room.add_child(calendar)

	# The red desk lamp and the wide black hanging lamp of test-11
	var lamp: Node3D = _spawn_glb(_room, GLB_BANKER_LAMP, "CrimsonBankerLamp", on_desk(RED_LAMP.x, RED_LAMP.y), Vector3(0.0, DESK_TURN + RED_LAMP_TURN, 0.0), Vector3.ONE * ROOM_SCALE)
	_set_layers(lamp, LAYER_RED_LAMP)
	_add_clue_box(LAMP, &"LAMP_ASK", on_desk(RED_LAMP.x, RED_LAMP.y, 0.17), Vector3(0.26, 0.34, 0.20), _room).rotation_degrees.y = RED_LAMP_TURN
	_set_glow(lamp, "RedShadeGlass", float(Office304Look.LOOK["shade_glow"]))
	_set_surface(lamp, "RedShadeGlass", Color(0.60, 0.30, 0.30), 0.12, 0.45)
	_set_glow(lamp, "RedShadeInside", float(Office304Look.LOOK["shade_inside_glow"]))
	_set_glow(lamp, "LampBulb", float(Office304Look.LOOK["lamp_bulb_glow"]))
	var pendant: Node3D = _spawn_glb(_room, GLB_PENDANT, "PendantFixture1968", LAMP_AT - Vector3(0.0, 0.012, 0.0), Vector3.ZERO, Vector3.ONE * ROOM_SCALE)
	_set_layers(pendant, LAYER_PENDANT, true)
	_set_glow(pendant, "PendantBulb", float(Office304Look.LOOK["pendant_bulb_glow"]))
	_set_glow(pendant, "WhiteEnamel", float(Office304Look.LOOK["pendant_inside_glow"]), Office304Look.LOOK["pendant_inside_color"] as Color)

	# P-01: the orange pill bottle of an American drugstore, "Qty 30" on the label, 18 pills left (14 in it, 4 on the desk), oil on the cap
	var p01 := _add_clue_box(&"P-01", &"PROMPT_INSPECT_P01", on_desk(-0.65, -0.18, 0.090), Vector3(0.15, 0.18, 0.14), _room)
	p01.rotation_degrees.y = DESK_TURN
	_spawn_glb(p01, GLB_P01, "Model_P01", Vector3(-0.02, -0.09, 0.0), Vector3(0.0, 50.0, 0.0))

	# P-02: writing pad with a lifted corner over the clear amber tea spill + chalky mug. Its box is flat, so that the page in the folder can be picked
	var p02 := _add_clue_box(&"P-02", &"PROMPT_INSPECT_P02", on_desk(PAD.x, PAD.y, 0.015), Vector3(0.77, 0.03, 0.48), _room)
	p02.rotation_degrees.y = DESK_TURN
	_spawn_glb(p02, GLB_P02 if CLUE_PROPS_LIKE_PICTURE else GLB_P02_FIRST, "Model_P02", Vector3(0.0, -0.015, 0.0))
	_add_clue_shape(p02, Vector3(-0.530, 0.035, -0.015), Vector3(0.15, 0.10, 0.12))

	# P-03: the grey phone, cord twisted towards the visitor side, chip on the left cradle prong
	var p03 := _add_clue_box(&"P-03", &"PROMPT_INSPECT_P03", on_desk(-0.96, 0.19, 0.080), Vector3(0.36, 0.18, 0.34), _room)
	p03.rotation_degrees.y = DESK_TURN
	_spawn_glb(p03, GLB_P03 if CLUE_PROPS_LIKE_PICTURE else GLB_P03_FIRST, "Model_P03", Vector3(0.026, -0.08, -0.024), Vector3(0.0, 24.0, 0.0), Vector3.ONE * (0.936 if CLUE_PROPS_LIKE_PICTURE else 1.0))

	# P-04: a row of low steel file cabinets, all drawers shut. The corner next to Victor's chair has the trace
	var p04 := _add_clue_box(&"P-04", &"PROMPT_INSPECT_P04", CABINETS_AT + Vector3(0.0, 0.49, 0.0), Vector3(2.22, 0.99, 0.65), _room)
	_spawn_glb(p04, GLB_P04, "Model_P04", Vector3(0.0, -0.49, 0.0))
	_add_collider_box(_room, "CabinetCollider", CABINETS_AT + Vector3(0.0, 0.49, 0.0), Vector3(2.06, 0.984, 0.62))

	# P-05: Mid-century tubular visitor chair + floor runner with pale limestone heel marks
	var p05 := _add_clue_box(&"P-05", &"PROMPT_INSPECT_P05", VISITOR_AT + Vector3(0.0, 0.43, 0.0), Vector3(1.22, 0.86, 0.98), _room)
	var chair: Node3D = _spawn_glb(p05, GLB_P05, "Model_P05", Vector3(0.0, -0.43, 0.0), Vector3(0.0, 180.0, 0.0))
	for disc: String in ["HeelPrintA", "HeelPrintB"]: # the first marks were two white discs
		(chair.find_child(disc, true, false) as Node3D).visible = false
	_add_shoe_mark(p05, "ShoeMarkLeft", VISITOR_AT + Vector3(0.415, 0.0172, 0.08), 4.0, false)
	_add_shoe_mark(p05, "ShoeMarkRight", VISITOR_AT + Vector3(0.472, 0.0174, -0.25), -5.0, true)
	_add_collider_box(_room, "VisitorChairCollider", VISITOR_AT + Vector3(0.0, 0.42, 0.20), Vector3(0.56, 0.84, 0.56))


## The damp mark of a shoe with a narrow heel, with white stone dust in it. It lies flat on the rug and points to the desk.
func _add_shoe_mark(clue: Node3D, mark_name: String, at: Vector3, turn: float, right_foot: bool) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(0.104, 0.26)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(SHOE_MARK) as Texture2D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.75
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if right_foot:
		mat.uv1_scale.x = -1.0
	var mark := MeshInstance3D.new()
	mark.name = mark_name
	mark.mesh = sheet
	mark.material_override = mat
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mark.rotation_degrees.y = turn
	clue.add_child(mark)
	mark.position = at - clue.position


func _set_layers(node: Node, layer: int, no_shadow: bool = false) -> void:
	if node == null:
		return
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.layers = layer
		if no_shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _set_material(node: Node, mat_name: String, mat: Material) -> void:
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src: Material = mi.get_active_material(i)
			if src != null and src.resource_name == mat_name:
				mi.set_surface_override_material(i, mat)


func _set_surface(node: Node, mat_name: String, tint: Color, specular: float, roughness: float) -> void:
	if node == null:
		return
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null or src.resource_name != mat_name:
				continue
			var m := src.duplicate() as StandardMaterial3D
			m.resource_name = mat_name
			m.albedo_color *= tint
			m.metallic_specular = specular
			m.roughness = roughness
			mi.set_surface_override_material(i, m)


## The map says which house this is, so it can be read in the dark: a little of its own light, like a lit sign.
func _light_up_map(map: Node3D) -> void:
	for n: Node in map.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src != null and src.resource_name == "mat_p08_blueprint":
				var m := src.duplicate() as StandardMaterial3D
				m.emission_enabled = true
				m.emission_texture = m.albedo_texture
				m.emission_energy_multiplier = 0.42
				mi.set_surface_override_material(i, m)


func _set_glow(node: Node, mat_name: String, energy: float, color: Color = Color(0, 0, 0, 0)) -> void:
	if node == null:
		return
	for n: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i: int in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null or src.resource_name != mat_name:
				continue
			var m := src.duplicate() as StandardMaterial3D
			m.resource_name = mat_name
			m.emission_enabled = true
			m.emission_energy_multiplier = energy
			if color.a > 0.0:
				m.emission = color
			mi.set_surface_override_material(i, m)


## What hangs in the hall: one camera, and a shelf with seven post boxes. Not clues, and nobody speaks about them.
func _build_hall_things(cards: WrittenCards) -> void:
	var camera: Node3D = _spawn_glb(self, GLB_CAMERA, "HallCamera", CAMERA_AT, Vector3(0.0, -90.0, 0.0), Vector3.ONE * 1.2)
	var head := camera.find_child("CameraHead", true, false) as Node3D
	head.global_basis = global_basis * Basis.looking_at(CAMERA_LOOKS_AT - to_local(head.global_position), Vector3.UP, true) * Basis.from_scale(Vector3.ONE * 1.2)
	var boxes: Node3D = _spawn_glb(self, GLB_POST_BOXES, "PostBoxes", POST_BOXES_AT, Vector3(0.0, 90.0, 0.0))
	cards.put(boxes, POST_BOXES, false, true)
	_add_collider_box(self, "PostBoxCollider", POST_BOXES_AT + Vector3(0.11, 0.17, 0.0), Vector3(0.22, 0.36, 1.27))
	var note: DeskPaper3D = DeskPaper3D.make(&"box_note", 0.172, 0.85)
	note.name = "BoxNote"
	note.set_meta(&"words", "\n".join(note.lines))
	note.set_meta(&"by_hand", true)
	var full := boxes.find_child("Card0", true, false) as Node3D
	note.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(90.0), 0.0, deg_to_rad(-2.5)), EULER_ORDER_ZXY), Vector3(full.position.x + 0.006, 0.032, full.position.z + 0.006)) # over the lower edge of the box, where you can read it
	boxes.add_child(note)


## Novak's closet: a small real room of the house behind the end of the hall. One wall has all the things, the middle is free, the door opens into the hall.
## The recorder is broken since somebody cut the tape, so its screen is dark (Keiki's picture 11 shows a picture on it).
func _build_closet(cards: WrittenCards) -> void:
	var c: Vector2 = CLOSET.get_center()
	var out: float = 0.2
	_add_solid_box(self, "ClosetFloor", Vector3(c.x, -0.1, (5.2 + CLOSET.end.y + out) * 0.5), Vector3(CLOSET.size.x + out * 2.0, 0.2, CLOSET.end.y + out - 5.2), _mat_floor)
	_add_visual_box(self, "ClosetCeiling", Vector3(c.x, OFFICE_CEILING_Y + 0.05, c.y), Vector3(CLOSET.size.x + out, 0.10, CLOSET.size.y + out), _mat_plaster)
	_add_solid_box(self, "ClosetWest", Vector3(CLOSET.position.x - out * 0.5, 1.6, c.y + out * 0.5), Vector3(out, 3.2, CLOSET.size.y + out), _mat_plaster)
	_add_solid_box(self, "ClosetEast", Vector3(CLOSET.end.x + out * 0.5, 1.6, c.y + out * 0.5), Vector3(out, 3.2, CLOSET.size.y + out), _mat_plaster)
	_add_solid_box(self, "ClosetSouth", Vector3(c.x, 1.6, CLOSET.end.y + out * 0.5), Vector3(CLOSET.size.x, 3.2, out), _mat_plaster)
	_add_visual_box(self, "SkirtingClosetWest", Vector3(CLOSET.position.x + 0.0085, 0.056, c.y), Vector3(0.017, 0.112, CLOSET.size.y), _mat_trim)
	_add_visual_box(self, "SkirtingClosetEast", Vector3(CLOSET.end.x - 0.0085, 0.056, c.y), Vector3(0.017, 0.112, CLOSET.size.y), _mat_trim)
	_add_visual_box(self, "SkirtingClosetSouth", Vector3(c.x, 0.056, CLOSET.end.y - 0.0085), Vector3(CLOSET.size.x, 0.112, 0.017), _mat_trim)
	var door: Node3D = _spawn_glb(self, GLB_DOOR, "ClosetDoor", CLOSET_DOOR_AT)
	(door.find_child("DoorLeaf304", true, false) as Node3D).rotation_degrees.y = CLOSET_DOOR_ANGLE
	CityHallSet.ribbed_panes(door, 0.0)
	_add_collider_box(self, "ClosetLeafCollider", Vector3(CLOSET_DOOR_AT.x - 0.92, 1.05, 5.09), Vector3(0.92, 2.1, 0.20))

	# Everything on the wall opposite the door, as you see it when you come in: screen and tapes left, the oil in the middle, fuse box and broom right
	var wall: float = CLOSET.end.y
	var turned := Vector3(0.0, 180.0, 0.0)
	_spawn_glb(self, GLB_TABLE, "ClosetTable", TABLE_AT, turned)
	_add_collider_box(self, "ClosetTableCollider", TABLE_AT + Vector3(0.0, 0.375, 0.0), Vector3(1.40, 0.75, 0.58))
	# under the table: a whole year of the hall. Novak keeps every day
	cards.put(_spawn_glb(self, GLB_TAPE_BOXES, "TapeBoxes", TABLE_AT + Vector3(0.0, 0.0, 0.01), turned), YEAR_BOXES, true)
	_spawn_glb(self, GLB_VIDEO, "ClosetRecorder", TABLE_AT + Vector3(0.43, 0.75, -0.01), Vector3(0.0, 174.0, 0.0))
	cards.put(_spawn_glb(self, GLB_TAPES, "DayTapes", Vector3(-3.40, 1.33, wall), turned), DAY_TAPES, true)
	# why the hall was really dark: a lamp with its own battery must go on when the light goes off, and this one waited here (New York, 1987)
	cards.put(_spawn_glb(self, GLB_BATTERY_LAMP, "BatteryLamp", Vector3(-3.70, 1.33, wall - 0.105), Vector3(0.0, 176.0, 0.0)), BATTERY_TAG, true)
	_spawn_glb(self, GLB_BREAKER, "BreakerBox", Vector3(-4.62, 1.50, wall), turned)
	_spawn_glb(self, GLB_BROOM, "ClosetBroom", Vector3(-5.00, 0.0, wall - 0.205), Vector3(8.2, 0.0, 3.0))
	cards.put(_spawn_glb(self, GLB_KEYS, "KeyBoard", Vector3(CLOSET.position.x, 1.46, 6.52), Vector3(0.0, 90.0, 0.0)), KEY_HOOKS, false)

	# P-07: the burst part of the hall lamp, the yellow oil that drips on key MK-3, and Novak's rough cloth gloves
	var p07 := _add_clue_box(&"P-07", &"PROMPT_INSPECT_P07", TABLE_AT + Vector3(-0.27, 0.85, 0.0), Vector3(0.74, 0.26, 0.54))
	p07.rotation_degrees = turned
	var things: Node3D = _spawn_glb(p07, GLB_P07, "Model_P07", Vector3(-0.03, -0.10, 0.04))
	cards.put(things, ["MK-3"] as Array[String], false)


## The doors of the hall that stay shut: 301, 302 and 305 like 304, the two ways out and the elevator.
func _build_hall_doors() -> void:
	var west: float = HALL.position.x
	var east: float = HALL.end.x
	var north: float = HALL.position.y
	for room: Array in [["301", DOOR_301_Z, true, 0.0], ["302", DOOR_302_Z, false, 0.0], ["305", DOOR_305_Z, true, 0.42]]: # number, where, on the west side, the light behind its glass
		var z: float = room[1]
		var turn: float = 90.0 if room[2] else -90.0
		var door: Node3D = _spawn_glb(self, GLB_DOOR, "Door" + str(room[0]), Vector3(west - 0.04 if room[2] else DOOR_AT.x, 0.0, z), Vector3(0.0, turn, 0.0))
		CityHallSet.ribbed_panes(door, room[3])
		CityHallSet.room_sign(self, Vector3(west if room[2] else east, 0.0, z + (-BESIDE_DOOR if room[2] else BESIDE_DOOR)), turn, room[0])
	CityHallSet.room_sign(self, Vector3(CLOSET_DOOR_AT.x + BESIDE_DOOR, 0.0, HALL.end.y), 180.0, "CLOSET") # nobody may take it for a way out (29 CFR 1910.37)
	# the two ways out. Each has a red sign that shines from its own battery, its name, and a fire alarm box
	_spawn_glb(self, GLB_STAIRS, "StairDoor1", Vector3(STAIRS_1_X, 0.0, north - 0.04))
	_way_out("ExitFlat", Vector3(STAIRS_1_X, EXIT_HIGH, north), 0.0, Vector3(STAIRS_1_X + BESIDE_DOOR, 0.0, north), "STAIR 1")
	_spawn_glb(self, GLB_STAIRS, "StairDoor2", Vector3(DOOR_AT.x, 0.0, STAIRS_2_Z), Vector3(0.0, -90.0, 0.0))
	_way_out("ExitFlag", Vector3(east, EXIT_HIGH, STAIRS_2_Z), -90.0, Vector3(east, 0.0, STAIRS_2_Z + BESIDE_DOOR), "STAIR 2") # it stands out from the wall, so you see it from far away
	_spawn_glb(self, GLB_ELEVATOR, "ElevatorDoor", Vector3(east, 0.0, ELEVATOR_Z), Vector3(0.0, -90.0, 0.0))
	_spawn_glb(self, GLB_EXTINGUISHER, "FireExtinguisher", Vector3(east, 0.0, EXTINGUISHER_Z), Vector3(0.0, -90.0, 0.0))
	_add_collider_box(self, "ExtinguisherCollider", Vector3(east - 0.07, 0.90, EXTINGUISHER_Z), Vector3(0.14, 0.60, 0.16))
	# Reyes had a second lock put on his door, and it is new. Not a clue, and nobody speaks about it
	_spawn_glb(find_child("Door305", true, false).find_child("DoorLeaf304", true, false) as Node3D, GLB_NEW_LOCK, "SecondLock", Vector3(0.858, 1.255, 0.046))
	# P-08 is both: what you see through the glass of Reyes's door, and the way out of the house on the map beside it
	var p08 := _add_clue_box(&"P-08", &"PROMPT_INSPECT_P08", MAP_AT, Vector3(1.16, 0.88, 0.14))
	p08.rotation_degrees.y = MAP_TURN
	_add_clue_shape(p08, Vector3(MAP_AT.z - DOOR_305_Z, 1.46 - MAP_AT.y, 0.0), Vector3(0.70, 0.98, 0.12))
	_light_up_map(_spawn_glb(p08, GLB_P08, "Model_P08", Vector3.ZERO))


## The red sign over a way out with its small red light, and what hangs beside the door on the side of the knob
func _way_out(kind: String, over: Vector3, yaw: float, beside: Vector3, stair: String) -> void:
	var exit: Node3D = _spawn_glb(self, GLB_EXIT, kind + "Sign", over, Vector3(0.0, yaw, 0.0))
	for n: Node in exit.find_children("Exit*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).visible = n.name == kind
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look: Dictionary = Office304Look.LOOK
	var glow: OmniLight3D = _omni(kind + "Light", over + Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw)) * 0.26 + Vector3(0.0, -0.02, 0.0), look["exit_color"], look["exit_energy"], 2.6, 1.0)
	glow.light_specular = 0.2
	glow.light_volumetric_fog_energy = 0.0
	CityHallSet.room_sign(self, beside, yaw, stair)
	_spawn_glb(self, GLB_ALARM, "AlarmBox" + stair.right(1), Vector3(beside.x, ALARM_HIGH, beside.z), Vector3(0.0, yaw, 0.0))


func _build_lighting() -> void:
	var look: Dictionary = Office304Look.LOOK
	# Hanging lamp: one round light with a soft map of its shade, so it is right from every side of the room
	var pendant: OmniLight3D = _omni("PendantSpot304", LAMP_AT, look["pendant_color"], look["pendant_energy"], look["pendant_range"], look["pendant_attenuation"], _room)
	pendant.light_size = look["pendant_size"]
	pendant.shadow_enabled = true
	pendant.shadow_bias = 0.03
	pendant.shadow_blur = 1.2
	pendant.light_specular = 0.10
	pendant.light_cull_mask = 0xFFFFF & ~LAYER_PENDANT
	pendant.light_projector = Office304Look.shade_map()
	# Light that comes back up from the desk and the papers
	_omni("DeskBounce", on_desk(0.0, 0.08, 0.235), look["bounce_color"], look["bounce_energy"], 4.8, 0.8, _room).light_specular = 0.0

	var lamp_pos: Vector3 = on_desk(RED_LAMP.x, RED_LAMP.y, 0.218)
	var red: OmniLight3D = _omni("CrimsonLampOmni", lamp_pos, look["lamp_color"], look["lamp_energy"], 2.5, 1.3, _room)
	red.light_volumetric_fog_energy = 0.3
	red.light_cull_mask = 0xFFFFF & ~LAYER_PENDANT
	red.shadow_enabled = true # the desk stops the red light, the red glass does not
	red.shadow_caster_mask = 0xFFFFFFFF & ~LAYER_RED_LAMP
	var red_down := SpotLight3D.new()
	red_down.name = "CrimsonLampDown"
	red_down.position = lamp_pos
	red_down.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	red_down.light_color = look["lamp_down_color"]
	red_down.light_energy = look["lamp_down_energy"]
	red_down.spot_range = 1.25
	red_down.spot_angle = 68.0
	red_down.spot_angle_attenuation = 0.8
	red_down.light_volumetric_fog_energy = 0.3
	red_down.light_cull_mask = 0xFFFFF & ~LAYER_RED_LAMP
	red_down.shadow_enabled = true
	red_down.shadow_caster_mask = 0xFFFFFFFF & ~LAYER_RED_LAMP
	_room.add_child(red_down)

	# While the door is open, the light of the hall falls on the visitor's chair
	_door_spill = CityHallSet.door_light(self, Vector3(-2.72, 2.04, -0.92), Vector3(-1.30, 0.30, -0.80))

	# Cool light behind the ribbed glass, in the corridor
	var back: OmniLight3D = _omni("CorridorGlassLight", Vector3(-3.77, 2.33, 0.39), look["corridor_color"], look["corridor_energy"], 5.3, 1.0)
	back.shadow_enabled = true
	back.light_specular = 0.0
	# a pale wall behind whoever stands there
	var pale: OmniLight3D = _omni("PaleWallCorridor", Vector3(-4.35, 1.45, -1.70), look["corridor_color"], look["pale_wall_energy"], 2.4, 0.9)
	pale.light_specular = 0.0
	pale.light_volumetric_fog_energy = 0.0
	pale.shadow_enabled = true # or it leaks through the wall into Office 304
	_glass_lights = [back, pale]
	for light: OmniLight3D in _glass_lights:
		light.set_meta(&"full", light.light_energy)
	for i: int in range(HALL_LIGHTS.size()): # one light under each flat lamp of the hall
		var spot := SpotLight3D.new()
		spot.name = "HallSpot%d" % (i + 1)
		spot.position = Vector3(-3.97, HALL_CEILING - 0.035, HALL_LIGHTS[i])
		spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		spot.light_color = look["hall_color"]
		spot.light_energy = look["hall_energy"]
		spot.spot_range = 7.5
		spot.spot_angle = 78.0
		spot.shadow_enabled = true
		spot.light_specular = 0.4
		add_child(spot)
		# the milky pane also lights the ceiling around it a little, as in Keiki's picture 3
		var around: OmniLight3D = _omni("HallGlow%d" % (i + 1), Vector3(-3.97, HALL_CEILING - 0.42, HALL_LIGHTS[i]), look["hall_color"], look["hall_glow"], 2.6, 1.0)
		around.light_specular = 0.0
		around.light_volumetric_fog_energy = 0.0

	# Novak's closet: the hanging lamp of the house, and a little light that comes back from its pale walls
	var lamp: OmniLight3D = CityHallSet.hang_lamp(self, CLOSET_LAMP, look["closet_energy"])
	lamp.name = "ClosetLampLight"
	lamp.light_color = look["closet_color"]
	lamp.omni_range = 4.2
	var fill: OmniLight3D = _omni("ClosetFill", Vector3(-3.75, 1.30, 6.05), look["corridor_color"], look["closet_fill"], 2.8, 0.8)
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.0


func _omni(node_name: String, pos: Vector3, color: Color, energy: float, reach: float, attenuation: float, parent: Node3D = self) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = node_name
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = attenuation
	parent.add_child(l)
	return l


## Soft light bouncing between walls. Baked once when the room is built (needs a real renderer, so tests skip it).
func _bake_global_light() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_bake_box("OfficeWingGI", Vector3(-1.35, 1.6, 1.4), Vector3(8.6, 3.7, 8.4), VoxelGI.SUBDIV_128)
	# the north end of the hall. It goes 1.4 m into the first box, so there is no line on the wall where one ends, and it stops in the wall of Office 304
	_bake_box("HallNorthGI", Vector3(-4.135, 1.6, -5.4), Vector3(3.03, 3.7, 8.0), VoxelGI.SUBDIV_64)


func _bake_box(id: String, at: Vector3, box_size: Vector3, fine: VoxelGI.Subdiv) -> void:
	var gi := VoxelGI.new()
	gi.name = id
	gi.position = at
	gi.size = box_size
	gi.subdiv = fine
	add_child(gi)
	gi.bake(self)
	if gi.data != null:
		gi.data.energy = float(Office304Look.LOOK["gi_energy"])
		gi.data.use_two_bounces = true
		gi.data.propagation = 0.75


func _build_corridor_walker() -> void:
	var walker: Node3D = _spawn_glb(self, GLB_MARSH_SIL, "CorridorSilhouette", WALKER_AT, Vector3(0.0, 52.0, 0.0))
	if walker != null:
		# Sterling wears her hair up: the long hair of this first model goes, a round head with a knot at the back stays
		(walker.find_child("Marsh_Body_toigo_curled_under_bob", true, false) as Node3D).visible = false
		var hair := Node3D.new()
		hair.name = "HairUp"
		walker.add_child(hair)
		for part: Array in [[Vector3(0.0, 1.577, 0.026), Vector3(0.164, 0.190, 0.198)], [Vector3(0.0, 1.560, -0.082), Vector3(0.078, 0.078, 0.062)]]:
			var ball := MeshInstance3D.new()
			ball.mesh = SphereMesh.new()
			ball.position = part[0]
			ball.scale = part[1]
			hair.add_child(ball)
		_apply_material_recursive(walker, _mat_void)
		for n: Node in walker.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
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
	mesh_inst.material_override = _make_fluted_material(ribs)
	mesh_inst.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mesh_inst)


func _make_fluted_material(ribs: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load(FLUTED_3D_SHADER_PATH) as Shader
	mat.set_shader_parameter("rib_count", ribs)
	mat.set_shader_parameter("distortion", 0.012)
	mat.set_shader_parameter("optical_clarity", CaseState.optical_clarity)
	_glass_materials.append(mat)
	return mat


func _add_clue_box(clue_id: StringName, prompt_key: StringName, pos: Vector3, box_size: Vector3, parent: Node3D = self) -> ClueInteractable3D:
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
	parent.add_child(body)
	return body


func _add_clue_shape(body: ClueInteractable3D, pos: Vector3, box_size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	col.position = pos
	body.add_child(col)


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
