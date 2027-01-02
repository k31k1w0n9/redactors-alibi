extends RefCounted

## The quiet pose of the body of Sterling. Made by tools/club/people/rest_out.py, don't change it by hand.
## +x = the right side, y = up, -z = where the chest looks. y of a limb goes along it, z is the side where the knee or the elbow points.

const JOINT: Dictionary = {
	&"pelvis": Vector3(-0.00000, 0.98984, -0.01666),
	&"spine_01": Vector3(-0.00000, 1.07062, 0.02395),
	&"spine_02": Vector3(0.00000, 1.13849, 0.00716),
	&"spine_03": Vector3(-0.00000, 1.21782, 0.00200),
	&"neck_01": Vector3(-0.00000, 1.54776, -0.01057),
	&"head": Vector3(-0.00000, 1.65548, -0.04474),
	&"clavicle_r": Vector3(0.02444, 1.47429, -0.02199),
	&"upperarm_r": Vector3(0.18000, 1.45206, -0.02172),
	&"lowerarm_r": Vector3(0.34683, 1.26595, -0.02287),
	&"hand_r": Vector3(0.47145, 1.13998, -0.18645),
	&"thigh_r": Vector3(0.10446, 0.98039, -0.00826),
	&"calf_r": Vector3(0.15854, 0.52494, -0.04127),
	&"foot_r": Vector3(0.19893, 0.07159, -0.02554),
	&"clavicle_l": Vector3(-0.02444, 1.47429, -0.02199),
	&"upperarm_l": Vector3(-0.18000, 1.45206, -0.02172),
	&"lowerarm_l": Vector3(-0.34683, 1.26595, -0.02287),
	&"hand_l": Vector3(-0.47145, 1.13998, -0.18645),
	&"thigh_l": Vector3(-0.10446, 0.98039, -0.00826),
	&"calf_l": Vector3(-0.15854, 0.52494, -0.04127),
	&"foot_l": Vector3(-0.19893, 0.07159, -0.02554),
}

static var FRAME: Dictionary[StringName, Transform3D] = {
	&"pelvis": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 0.98984, -0.01666)),
	&"spine_01": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.07062, 0.02395)),
	&"spine_02": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(0.00000, 1.13849, 0.00716)),
	&"spine_03": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.21782, 0.00200)),
	&"neck_01": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.54776, -0.01057)),
	&"head": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.65548, -0.04474)),
	&"clavicle_r": Transform3D(Vector3(-0.00173, -0.00000, 1.00000), Vector3(0.98994, -0.14146, 0.00171), Vector3(0.14146, 0.98994, 0.00024), Vector3(0.02444, 1.47429, -0.02199)),
	&"upperarm_r": Transform3D(Vector3(-0.74373, -0.66634, -0.05342), Vector3(0.66747, -0.74462, -0.00463), Vector3(-0.03669, -0.03910, 0.99856), Vector3(0.18000, 1.45206, -0.02172)),
	&"lowerarm_r": Transform3D(Vector3(-0.74373, -0.66634, -0.05342), Vector3(0.51674, -0.52237, -0.67832), Vector3(0.42409, -0.53209, 0.73283), Vector3(0.34683, 1.26595, -0.02287)),
	&"hand_r": Transform3D(Vector3(0.50106, -0.55537, 0.66371), Vector3(0.42609, -0.50921, -0.74776), Vector3(0.75325, 0.65747, -0.01851), Vector3(0.47145, 1.13998, -0.18645)),
	&"thigh_r": Transform3D(Vector3(0.99302, 0.11791, 0.00000), Vector3(0.11761, -0.99046, -0.07178), Vector3(-0.00846, 0.07128, -0.99742), Vector3(0.10446, 0.98039, -0.00826)),
	&"calf_r": Transform3D(Vector3(0.99605, 0.08874, 0.00000), Vector3(0.08869, -0.99546, 0.03455), Vector3(0.00307, -0.03441, -0.99940), Vector3(0.15854, 0.52494, -0.04127)),
	&"foot_r": Transform3D(Vector3(0.04242, -0.00000, -0.99910), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.99910, -0.00000, 0.04242), Vector3(0.19893, 0.07159, -0.02554)),
	&"clavicle_l": Transform3D(Vector3(-0.00173, 0.00000, -1.00000), Vector3(-0.98994, -0.14146, 0.00171), Vector3(-0.14146, 0.98994, 0.00024), Vector3(-0.02444, 1.47429, -0.02199)),
	&"upperarm_l": Transform3D(Vector3(-0.74373, 0.66634, 0.05342), Vector3(-0.66747, -0.74462, -0.00463), Vector3(0.03669, -0.03910, 0.99856), Vector3(-0.18000, 1.45206, -0.02172)),
	&"lowerarm_l": Transform3D(Vector3(-0.74373, 0.66634, 0.05342), Vector3(-0.51674, -0.52237, -0.67832), Vector3(-0.42409, -0.53209, 0.73283), Vector3(-0.34683, 1.26595, -0.02287)),
	&"hand_l": Transform3D(Vector3(0.50106, 0.55537, -0.66371), Vector3(-0.42609, -0.50921, -0.74776), Vector3(-0.75325, 0.65747, -0.01851), Vector3(-0.47145, 1.13998, -0.18645)),
	&"thigh_l": Transform3D(Vector3(0.99302, -0.11791, 0.00000), Vector3(-0.11761, -0.99046, -0.07178), Vector3(0.00846, 0.07128, -0.99742), Vector3(-0.10446, 0.98039, -0.00826)),
	&"calf_l": Transform3D(Vector3(0.99605, -0.08874, -0.00000), Vector3(-0.08869, -0.99546, 0.03455), Vector3(-0.00307, -0.03441, -0.99940), Vector3(-0.15854, 0.52494, -0.04127)),
	&"foot_l": Transform3D(Vector3(-0.04242, -0.00000, -0.99910), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.99910, 0.00000, -0.04242), Vector3(-0.19893, 0.07159, -0.02554)),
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
