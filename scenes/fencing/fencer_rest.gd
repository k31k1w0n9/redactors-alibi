extends RefCounted

## The quiet pose of the fencer's body. Made by tools/club/people/rest_out.py, don't change it by hand.
## +x = the right side, y = up, -z = where the chest looks. y of a limb goes along it, z is the side where the knee or the elbow points.

const JOINT: Dictionary = {
	&"pelvis": Vector3(-0.00000, 0.98832, -0.01738),
	&"spine_01": Vector3(-0.00000, 1.06805, 0.02370),
	&"spine_02": Vector3(0.00000, 1.13503, 0.00615),
	&"spine_03": Vector3(-0.00000, 1.21093, 0.00167),
	&"neck_01": Vector3(-0.00000, 1.51567, -0.00506),
	&"head": Vector3(-0.00000, 1.62313, -0.04374),
	&"clavicle_r": Vector3(0.02333, 1.44667, -0.02374),
	&"upperarm_r": Vector3(0.17031, 1.42272, -0.02139),
	&"lowerarm_r": Vector3(0.33438, 1.24030, -0.02298),
	&"hand_r": Vector3(0.45603, 1.11643, -0.18086),
	&"thigh_r": Vector3(0.10237, 0.97918, -0.00941),
	&"calf_r": Vector3(0.15843, 0.52292, -0.04197),
	&"foot_r": Vector3(0.19744, 0.07053, -0.02598),
	&"clavicle_l": Vector3(-0.02333, 1.44667, -0.02374),
	&"upperarm_l": Vector3(-0.17031, 1.42272, -0.02139),
	&"lowerarm_l": Vector3(-0.33438, 1.24030, -0.02298),
	&"hand_l": Vector3(-0.45603, 1.11643, -0.18086),
	&"thigh_l": Vector3(-0.10237, 0.97918, -0.00941),
	&"calf_l": Vector3(-0.15843, 0.52292, -0.04197),
	&"foot_l": Vector3(-0.19744, 0.07053, -0.02598),
}

static var FRAME: Dictionary[StringName, Transform3D] = {
	&"pelvis": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 0.98832, -0.01738)),
	&"spine_01": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.06805, 0.02370)),
	&"spine_02": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(0.00000, 1.13503, 0.00615)),
	&"spine_03": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.21093, 0.00167)),
	&"neck_01": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.51567, -0.00506)),
	&"head": Transform3D(Vector3(1.00000, 0.00000, 0.00000), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.00000, 0.00000, 1.00000), Vector3(-0.00000, 1.62313, -0.04374)),
	&"clavicle_r": Transform3D(Vector3(-0.01600, 0.00000, 0.99987), Vector3(0.98686, -0.16080, 0.01579), Vector3(0.16078, 0.98699, 0.00257), Vector3(0.02333, 1.44667, -0.02374)),
	&"upperarm_r": Transform3D(Vector3(-0.74285, -0.66770, -0.04852), Vector3(0.66870, -0.74350, -0.00648), Vector3(-0.03175, -0.03726, 0.99880), Vector3(0.17031, 1.42272, -0.02139)),
	&"lowerarm_r": Transform3D(Vector3(-0.74285, -0.66770, -0.04852), Vector3(0.51840, -0.52785, -0.67278), Vector3(0.42360, -0.52493, 0.73825), Vector3(0.33438, 1.24030, -0.02298)),
	&"hand_r": Transform3D(Vector3(0.50039, -0.55170, 0.66726), Vector3(0.42359, -0.51615, -0.74442), Vector3(0.75510, 0.65514, -0.02459), Vector3(0.45603, 1.11643, -0.18086)),
	&"thigh_r": Transform3D(Vector3(0.99254, 0.12195, 0.00000), Vector3(0.12165, -0.99006, -0.07065), Vector3(-0.00862, 0.07012, -0.99750), Vector3(0.10237, 0.97918, -0.00941)),
	&"calf_r": Transform3D(Vector3(0.99630, 0.08591, 0.00000), Vector3(0.08586, -0.99569, 0.03518), Vector3(0.00302, -0.03505, -0.99938), Vector3(0.15843, 0.52292, -0.04197)),
	&"foot_r": Transform3D(Vector3(0.04530, -0.00000, -0.99897), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.99897, -0.00000, 0.04530), Vector3(0.19744, 0.07053, -0.02598)),
	&"clavicle_l": Transform3D(Vector3(-0.01600, 0.00000, -0.99987), Vector3(-0.98686, -0.16080, 0.01579), Vector3(-0.16078, 0.98699, 0.00257), Vector3(-0.02333, 1.44667, -0.02374)),
	&"upperarm_l": Transform3D(Vector3(-0.74285, 0.66770, 0.04852), Vector3(-0.66870, -0.74350, -0.00648), Vector3(0.03175, -0.03726, 0.99880), Vector3(-0.17031, 1.42272, -0.02139)),
	&"lowerarm_l": Transform3D(Vector3(-0.74285, 0.66770, 0.04852), Vector3(-0.51840, -0.52785, -0.67278), Vector3(-0.42360, -0.52493, 0.73825), Vector3(-0.33438, 1.24030, -0.02298)),
	&"hand_l": Transform3D(Vector3(0.50039, 0.55170, -0.66726), Vector3(-0.42359, -0.51615, -0.74442), Vector3(-0.75510, 0.65514, -0.02459), Vector3(-0.45603, 1.11643, -0.18086)),
	&"thigh_l": Transform3D(Vector3(0.99254, -0.12195, 0.00000), Vector3(-0.12165, -0.99006, -0.07065), Vector3(0.00862, 0.07012, -0.99750), Vector3(-0.10237, 0.97918, -0.00941)),
	&"calf_l": Transform3D(Vector3(0.99630, -0.08591, -0.00000), Vector3(-0.08586, -0.99569, 0.03518), Vector3(-0.00302, -0.03505, -0.99938), Vector3(-0.15843, 0.52292, -0.04197)),
	&"foot_l": Transform3D(Vector3(-0.04530, -0.00000, -0.99897), Vector3(0.00000, 1.00000, 0.00000), Vector3(0.99897, 0.00000, -0.04530), Vector3(-0.19744, 0.07053, -0.02598)),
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
