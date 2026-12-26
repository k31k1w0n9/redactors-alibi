extends RefCounted

## The quiet pose of the fencer's body. Made by tools/club/people/rest_out.py, don't change it by hand.
## +x = the right side, y = up, -z = where the chest looks. y of a limb goes along it, z is the side where the knee or the elbow points.

const JOINT: Dictionary = {
	&"pelvis": Vector3(-0.00000, 0.90462, -0.01776),
	&"spine_01": Vector3(-0.00000, 0.98610, 0.02422),
	&"spine_02": Vector3(0.00000, 1.05465, 0.00628),
	&"spine_03": Vector3(-0.00000, 1.13736, 0.00170),
	&"neck_01": Vector3(-0.00000, 1.46521, -0.00517),
	&"head": Vector3(-0.00000, 1.57502, -0.04469),
	&"clavicle_r": Vector3(0.02384, 1.39156, -0.02426),
	&"upperarm_r": Vector3(0.17403, 1.37023, -0.02186),
	&"lowerarm_r": Vector3(0.34155, 1.18369, -0.02348),
	&"hand_r": Vector3(0.46533, 1.05663, -0.18482),
	&"thigh_r": Vector3(0.10461, 0.89529, -0.00962),
	&"calf_r": Vector3(0.14713, 0.48818, -0.04289),
	&"foot_r": Vector3(0.18414, 0.07207, -0.02655),
	&"clavicle_l": Vector3(-0.02384, 1.39156, -0.02426),
	&"upperarm_l": Vector3(-0.17403, 1.37023, -0.02186),
	&"lowerarm_l": Vector3(-0.34155, 1.18369, -0.02348),
	&"hand_l": Vector3(-0.46533, 1.05663, -0.18482),
	&"thigh_l": Vector3(-0.10461, 0.89529, -0.00962),
	&"calf_l": Vector3(-0.14713, 0.48818, -0.04289),
	&"foot_l": Vector3(-0.18414, 0.07207, -0.02655),
}

static var FRAME: Dictionary[StringName, Transform3D] = {
	&"pelvis": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 0.90462, -0.01776)),
	&"spine_01": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 0.98610, 0.02422)),
	&"spine_02": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(0.00000, 1.05465, 0.00628)),
	&"spine_03": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.13736, 0.00170)),
	&"neck_01": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.46521, -0.00517)),
	&"head": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.57502, -0.04469)),
	&"clavicle_r": Transform3D(Vector3(-0.01600, 0.00000, 0.99987), Vector3(0.98995, -0.14054, 0.01584), Vector3(0.14052, 0.99007, 0.00225), Vector3(0.02384, 1.39156, -0.02426)),
	&"upperarm_r": Transform3D(Vector3(-0.74347, -0.66726, -0.04488), Vector3(0.66814, -0.74401, -0.00648), Vector3(-0.02906, -0.03480, 0.99897), Vector3(0.17403, 1.37023, -0.02186)),
	&"lowerarm_r": Transform3D(Vector3(-0.74347, -0.66726, -0.04488), Vector3(0.51621, -0.52992, -0.67284), Vector3(0.42518, -0.52340, 0.73842), Vector3(0.34155, 1.18369, -0.02348)),
	&"hand_r": Transform3D(Vector3(0.50204, -0.55025, 0.66722), Vector3(0.43018, -0.51041, -0.74460), Vector3(0.75027, 0.66084, -0.01954), Vector3(0.46533, 1.05663, -0.18482)),
	&"thigh_r": Transform3D(Vector3(0.99459, 0.10387, 0.00000), Vector3(0.10353, -0.99132, -0.08102), Vector3(-0.00842, 0.08058, -0.99671), Vector3(0.10461, 0.89529, -0.00962)),
	&"calf_r": Transform3D(Vector3(0.99607, 0.08860, -0.00000), Vector3(0.08853, -0.99531, 0.03907), Vector3(0.00346, -0.03892, -0.99924), Vector3(0.14713, 0.48818, -0.04289)),
	&"foot_r": Transform3D(Vector3(0.04530, -0.00000, -0.99897), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.99897, -0.00000, 0.04530), Vector3(0.18414, 0.07207, -0.02655)),
	&"clavicle_l": Transform3D(Vector3(-0.01600, -0.00000, -0.99987), Vector3(-0.98995, -0.14054, 0.01584), Vector3(-0.14052, 0.99007, 0.00225), Vector3(-0.02384, 1.39156, -0.02426)),
	&"upperarm_l": Transform3D(Vector3(-0.74347, 0.66726, 0.04488), Vector3(-0.66814, -0.74401, -0.00648), Vector3(0.02906, -0.03480, 0.99897), Vector3(-0.17403, 1.37023, -0.02186)),
	&"lowerarm_l": Transform3D(Vector3(-0.74347, 0.66726, 0.04488), Vector3(-0.51621, -0.52992, -0.67284), Vector3(-0.42518, -0.52340, 0.73842), Vector3(-0.34155, 1.18369, -0.02348)),
	&"hand_l": Transform3D(Vector3(0.50204, 0.55025, -0.66722), Vector3(-0.43018, -0.51041, -0.74460), Vector3(-0.75027, 0.66084, -0.01954), Vector3(-0.46533, 1.05663, -0.18482)),
	&"thigh_l": Transform3D(Vector3(0.99459, -0.10387, 0.00000), Vector3(-0.10353, -0.99132, -0.08102), Vector3(0.00842, 0.08058, -0.99671), Vector3(-0.10461, 0.89529, -0.00962)),
	&"calf_l": Transform3D(Vector3(0.99607, -0.08860, 0.00000), Vector3(-0.08853, -0.99531, 0.03907), Vector3(-0.00346, -0.03892, -0.99924), Vector3(-0.14713, 0.48818, -0.04289)),
	&"foot_l": Transform3D(Vector3(-0.04530, -0.00000, -0.99897), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.99897, 0.00000, -0.04530), Vector3(-0.18414, 0.07207, -0.02655)),
}


static func long(from: StringName, to: StringName) -> float:
	return (JOINT[to] as Vector3).distance_to(JOINT[from])


## A frame at the first joint: y goes to the next one, z is the part of "side" across it.
static func frame(from: Vector3, to: Vector3, side: Vector3) -> Transform3D:
	var y: Vector3 = (to - from).normalized()
	var z: Vector3 = (side - y * side.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), from)


## Where the knee or the elbow is, when both ends are known.
static func bend(from: Vector3, to: Vector3, first: float, second: float, side: Vector3) -> Vector3:
	var way: Vector3 = to - from
	var d: float = clampf(way.length(), 0.05, first + second - 0.002)
	var dir: Vector3 = way.normalized()
	var along: float = (first * first - second * second + d * d) / (2.0 * d)
	var up: float = sqrt(maxf(0.0, first * first - along * along))
	return from + dir * along + (side - dir * side.dot(dir)).normalized() * up
