extends RefCounted

## The quiet pose of the body of Sterling. Made by tools/club/people/rest_out.py, don't change it by hand.
## +x = the right side, y = up, -z = where the chest looks. y of a limb goes along it, z is the side where the knee or the elbow points.

const JOINT: Dictionary = {
	&"pelvis": Vector3(0.00000, 0.98972, -0.01659),
	&"spine_01": Vector3(-0.00000, 1.07076, 0.02402),
	&"spine_02": Vector3(0.00000, 1.13878, 0.00721),
	&"spine_03": Vector3(-0.00000, 1.21824, 0.00203),
	&"neck_01": Vector3(-0.00000, 1.54776, -0.01057),
	&"head": Vector3(-0.00000, 1.65548, -0.04474),
	&"clavicle_r": Vector3(0.02714, 1.47429, -0.02199),
	&"upperarm_r": Vector3(0.20502, 1.45207, -0.02171),
	&"lowerarm_r": Vector3(0.37207, 1.26596, -0.02287),
	&"hand_r": Vector3(0.49669, 1.13998, -0.18646),
	&"thigh_r": Vector3(0.10452, 0.98042, -0.00819),
	&"calf_r": Vector3(0.15866, 0.52502, -0.04127),
	&"foot_r": Vector3(0.19893, 0.07159, -0.02554),
	&"clavicle_l": Vector3(-0.02714, 1.47429, -0.02199),
	&"upperarm_l": Vector3(-0.20502, 1.45207, -0.02171),
	&"lowerarm_l": Vector3(-0.37207, 1.26596, -0.02287),
	&"hand_l": Vector3(-0.49669, 1.13998, -0.18646),
	&"thigh_l": Vector3(-0.10452, 0.98042, -0.00819),
	&"calf_l": Vector3(-0.15866, 0.52502, -0.04127),
	&"foot_l": Vector3(-0.19893, 0.07159, -0.02554),
}

static var FRAME: Dictionary[StringName, Transform3D] = {
	&"pelvis": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(0.00000, 0.98972, -0.01659)),
	&"spine_01": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.07076, 0.02402)),
	&"spine_02": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(0.00000, 1.13878, 0.00721)),
	&"spine_03": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.21824, 0.00203)),
	&"neck_01": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.54776, -0.01057)),
	&"head": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.65548, -0.04474)),
	&"clavicle_r": Transform3D(Vector3(-0.00154, -0.00000, 1.00000), Vector3(0.99229, -0.12394, 0.00153), Vector3(0.12394, 0.99229, 0.00019), Vector3(0.02714, 1.47429, -0.02199)),
	&"upperarm_r": Transform3D(Vector3(-0.74331, -0.66687, -0.05265), Vector3(0.66798, -0.74417, -0.00465), Vector3(-0.03608, -0.03862, 0.99860), Vector3(0.20502, 1.45207, -0.02171)),
	&"lowerarm_r": Transform3D(Vector3(-0.74331, -0.66687, -0.05265), Vector3(0.51673, -0.52240, -0.67830), Vector3(0.42484, -0.53139, 0.73290), Vector3(0.37207, 1.26596, -0.02287)),
	&"hand_r": Transform3D(Vector3(0.50105, -0.55537, 0.66371), Vector3(0.42609, -0.50922, -0.74776), Vector3(0.75325, 0.65747, -0.01851), Vector3(0.49669, 1.13998, -0.18646)),
	&"thigh_r": Transform3D(Vector3(0.99301, 0.11805, 0.00000), Vector3(0.11775, -0.99043, -0.07193), Vector3(-0.00849, 0.07143, -0.99741), Vector3(0.10452, 0.98042, -0.00819)),
	&"calf_r": Transform3D(Vector3(0.99608, 0.08847, -0.00000), Vector3(0.08842, -0.99548, 0.03454), Vector3(0.00306, -0.03441, -0.99940), Vector3(0.15866, 0.52502, -0.04127)),
	&"foot_r": Transform3D(Vector3(0.04242, -0.00000, -0.99910), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.99910, -0.00000, 0.04242), Vector3(0.19893, 0.07159, -0.02554)),
	&"clavicle_l": Transform3D(Vector3(-0.00154, 0.00000, -1.00000), Vector3(-0.99229, -0.12394, 0.00153), Vector3(-0.12394, 0.99229, 0.00019), Vector3(-0.02714, 1.47429, -0.02199)),
	&"upperarm_l": Transform3D(Vector3(-0.74331, 0.66687, 0.05265), Vector3(-0.66798, -0.74417, -0.00465), Vector3(0.03608, -0.03862, 0.99860), Vector3(-0.20502, 1.45207, -0.02171)),
	&"lowerarm_l": Transform3D(Vector3(-0.74331, 0.66687, 0.05265), Vector3(-0.51673, -0.52240, -0.67830), Vector3(-0.42484, -0.53139, 0.73290), Vector3(-0.37207, 1.26596, -0.02287)),
	&"hand_l": Transform3D(Vector3(0.50105, 0.55537, -0.66371), Vector3(-0.42609, -0.50922, -0.74776), Vector3(-0.75325, 0.65747, -0.01851), Vector3(-0.49669, 1.13998, -0.18646)),
	&"thigh_l": Transform3D(Vector3(0.99301, -0.11805, 0.00000), Vector3(-0.11775, -0.99043, -0.07193), Vector3(0.00849, 0.07143, -0.99741), Vector3(-0.10452, 0.98042, -0.00819)),
	&"calf_l": Transform3D(Vector3(0.99608, -0.08847, 0.00000), Vector3(-0.08842, -0.99548, 0.03454), Vector3(-0.00306, -0.03441, -0.99940), Vector3(-0.15866, 0.52502, -0.04127)),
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
