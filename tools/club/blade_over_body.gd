extends SceneTree

## In epee the mask and the whole body count. So a blade that lies over the other person on the screen, without a lamp, looks like a point that the game stole.
## This looks at every frame of a bout through the game's camera, without pictures, and counts how long that happens, for both fencers.
## godot --headless --path . --script tools/club/blade_over_body.gd -- 130 good:5:0.36,middle:3:0.39
## seconds, then the bouts: kind of player (see tests/fencing_players.gd) : seed : how fast the player sees something

const Bout := preload("res://scenes/fencing/fencing_bout.gd")
const Players := preload("res://tests/fencing_players.gd")
## The body as simple tubes: from bone, to bone, half the width in metres.
const TUBES: Array[Array] = [
	[&"pelvis", &"spine_02", 0.17], [&"spine_02", &"neck_01", 0.19], [&"thigh_r", &"calf_r", 0.10], [&"thigh_l", &"calf_l", 0.10],
	[&"calf_r", &"foot_r", 0.07], [&"calf_l", &"foot_l", 0.07], [&"upperarm_r", &"lowerarm_r", 0.075], [&"lowerarm_r", &"hand_r", 0.06], [&"upperarm_l", &"lowerarm_l", 0.075],
]
const MASK: float = 0.145
const NEAR: float = 0.10 # the point is so near that it looks like a hit


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var hall := ClubHall.new()
	root.add_child(hall)
	var referee := ClubReferee.new()
	root.add_child(referee)
	referee.position = ClubHall.REFEREE_PLACE
	referee.sit(true)
	await process_frame
	referee.set_process(false)
	for job: String in args[1].split(","):
		var part: PackedStringArray = job.split(":")
		var club := ClubBout.new()
		club.referee = referee
		club.machine = hall.machine
		root.add_child(club)
		await process_frame
		club.set_process(false)
		seed(int(part[1]))
		club.start(&"A", int(part[1]))
		club.helper = Players.new(club.bout, StringName(part[0]))
		club.helper.sees = float(part[2])
		var over: Array[int] = [0, 0]
		var near: Array[int] = [0, 0]
		var longest: Array[int] = [0, 0]
		var longest_near: Array[int] = [0, 0]
		while club.running and club.bout.now < float(args[0]):
			club._process(1.0 / 60.0)
			for who: int in 2:
				var seen: Array = _look(club, who)
				over[who] = over[who] + 1 if seen[0] and seen[1] < 0.60 else 0
				near[who] = near[who] + 1 if seen[0] and seen[1] < NEAR else 0
				longest[who] = maxi(longest[who], over[who])
				longest_near[who] = maxi(longest_near[who], near[who])
		for who: int in 2:
			print("%s, seed %s, blade of %s: over the other body for %d frames at most, and nearly on it for %d (60 frames = 1 second)" % [part[0], part[1], ["Hale", "Sterling"][who], longest[who], longest_near[who]])
		club.queue_free()
		await process_frame
	quit()


## [does the last quarter of the blade lie over the other body on the screen, how far is the point from the body in metres]. Never while a hit counts.
func _look(club: ClubBout, who: int) -> Array:
	var me: Node3D = club._you if who == 0 else club._other
	var foe: Node3D = club._other if who == 0 else club._you
	var f: Bout.Fencer = club.bout.fencer(who)
	var hit: bool = f.hit_at > 0.0 and (club.bout.phase == Bout.Phase.FENCE or (club.bout.phase == Bout.Phase.HALT and club.bout.phase_t < 0.62))
	if hit or club.is_waiting or me.salute > 0.05:
		return [false, 9.0]
	var from: Vector3 = me.to_global(me._hand + me._dir * me.BLADE_AT)
	var tip: Vector3 = me._parts[&"button"].global_position
	var tubes: Array[Array] = []
	for t: Array in TUBES:
		tubes.append([foe.to_global(foe._bone[t[0]].origin), foe.to_global(foe._bone[t[1]].origin), t[2]])
	var head: Vector3 = foe.to_global(foe._bone[&"head"] * Vector3(0.0, 0.05, -0.03))
	tubes.append([head + Vector3(0.0, 0.05, 0.0), head - Vector3(0.0, 0.05, 0.0), MASK])
	var camera: Camera3D = club.camera()
	var to_eye: Transform3D = camera.global_transform.affine_inverse()
	var zoom: float = 1.0 / tan(deg_to_rad(camera.fov) * 0.5)
	var is_over: bool = false
	var gap: float = 9.0
	for t: Array in tubes:
		gap = minf(gap, tip.distance_to(Geometry3D.get_closest_point_to_segment(tip, t[0], t[1])) - float(t[2]))
		var a: Vector3 = to_eye * (t[0] as Vector3)
		var b: Vector3 = to_eye * (t[1] as Vector3)
		var flat_a: Vector2 = Vector2(a.x, a.y) / -a.z * zoom
		var flat_b: Vector2 = Vector2(b.x, b.y) / -b.z * zoom
		for i: int in 5:
			var p: Vector3 = to_eye * from.lerp(tip, 1.0 - 0.0625 * i)
			var flat: Vector2 = Vector2(p.x, p.y) / -p.z * zoom
			var on: Vector2 = Geometry2D.get_closest_point_to_segment(flat, flat_a, flat_b)
			var far: float = lerpf(-a.z, -b.z, flat_a.distance_to(on) / maxf(0.0001, flat_a.distance_to(flat_b)))
			if flat.distance_to(on) < float(t[2]) * zoom / far and -p.z < far + 0.05: # in front of the body, not behind it
				is_over = true
	return [is_over, gap]
