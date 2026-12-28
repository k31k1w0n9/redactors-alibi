class_name SoftHand
extends RefCounted
## The fingers of one hand. A quiet hand is never flat: every finger bends a little more than the one before it, and each one has its own speed.
## A finger that finds a table (or a book) stops there, so a hand can lift its wrist while the fingertips stay where they are.

const FINGERS: Array[StringName] = [&"thumb", &"index", &"middle", &"ring", &"pinky"]
const SPEED: Array[float] = [7.0, 9.5, 8.6, 7.8, 7.0] # the first finger is the quickest, the small one the slowest

## In degrees, added to how the model holds its fingers. x = at the knuckle, y = the middle joint, z = the last joint
var bend: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var close: float = 0.0 # 0 = the fingers are as far apart as in the model, 1 = side by side
var more: float = 0.0 # degrees: the whole hand holds on
var lift: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0] # degrees: one finger goes up by itself
var lies_on: Array[Plane] = [] # what the tip of each finger can't go through. Empty = the hand is in the air

var _skel: Skeleton3D
var _joint: Array[PackedInt32Array] = []
var _quiet: Array[Array] = [] # the three joints of each finger, seen from the one before
var _tip: PackedFloat32Array = []
var _apart: PackedFloat32Array = [] # radians: how far the model spreads this finger from the middle one
var _soft: Array[Vector3] = [] # where each joint is now, in degrees
var _pull: Array[Vector3] = []


func _init(skeleton: Skeleton3D, side: String) -> void:
	_skel = skeleton
	var middle := Vector3.ZERO
	var hand: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone("hand" + side))
	for f: StringName in FINGERS:
		var ids := PackedInt32Array()
		var quiet: Array[Transform3D] = []
		for k: int in 3:
			var i: int = skeleton.find_bone("%s_0%d%s" % [f, k + 1, side])
			ids.append(i)
			quiet.append(skeleton.get_bone_rest(i))
		_joint.append(ids)
		_quiet.append(quiet)
		_tip.append(quiet[2].origin.length() * 0.72)
		_soft.append(Vector3.ZERO)
		_pull.append(Vector3.ZERO)
	middle = (_quiet[2][0] as Transform3D).basis.y
	for f: int in 5:
		var way: Vector3 = (_quiet[f][0] as Transform3D).basis.y
		_apart.append(Vector2(way.x, way.y).angle_to(Vector2(middle.x, middle.y)) if f > 0 else 0.0)


## The fingertips lie on something that the model already touches, like a folder or a book. up = away from it.
func rest_where_they_are(hand: Transform3D, up: Vector3) -> void:
	lies_on.clear()
	for f: int in 5:
		lies_on.append(Plane(up, hand * ((_quiet[f][0] as Transform3D) * ((_quiet[f][1] as Transform3D) * ((_quiet[f][2] as Transform3D) * Vector3(0.0, _tip[f], 0.0))))))


func rest_on(table: Plane) -> void:
	lies_on.clear()
	for f: int in 5:
		lies_on.append(table)


## The pose of all fingers for a hand that is here, seen from the thing it lies on.
func pose(hand: Transform3D, delta: float) -> void:
	for f: int in 5:
		var goal := bend[f] + Vector3(-lift[f], more, 0.6 * more) * (1.0 if f > 0 else 0.45)
		if delta <= 0.0:
			_soft[f] = goal
			_pull[f] = Vector3.ZERO
		else: # like SoftFollow, for three joints at once
			var q: float = SPEED[f]
			var parts: int = clampi(ceili(delta / 0.012), 1, 5)
			var d: float = delta / parts
			for i: int in parts:
				_pull[f] += ((goal - _soft[f]) * q * q - 1.7 * q * _pull[f]) * d
				_soft[f] += _pull[f] * d
		var now: Vector3 = _soft[f] * (PI / 180.0)
		var root: Transform3D = _quiet[f][0]
		root.basis = Basis(Vector3.BACK, _apart[f] * close) * root.basis
		var second: Transform3D = _quiet[f][1]
		second.basis = second.basis * Basis(Vector3.RIGHT, -now.y)
		var third: Transform3D = _quiet[f][2]
		third.basis = third.basis * Basis(Vector3.RIGHT, -now.z)
		var knuckle: float = now.x
		if f > 0 and not lies_on.is_empty():
			knuckle = minf(knuckle, _until(hand * root, second * (third * Vector3(0.0, _tip[f], 0.0)), lies_on[f]))
		root.basis = root.basis * Basis(Vector3.RIGHT, -knuckle)
		_skel.set_bone_pose_rotation(_joint[f][0], root.basis.get_rotation_quaternion())
		_skel.set_bone_pose_rotation(_joint[f][1], second.basis.get_rotation_quaternion())
		_skel.set_bone_pose_rotation(_joint[f][2], third.basis.get_rotation_quaternion())


## How far this knuckle can bend until the fingertip touches the table.
static func _until(root: Transform3D, tip: Vector3, table: Plane) -> float:
	var way: Vector3 = root.basis * tip
	var axis: Vector3 = root.basis.x
	var flat: float = table.normal.dot(axis) * axis.dot(way)
	var a: float = table.normal.dot(way) - flat
	var b: float = -table.normal.dot(axis.cross(way))
	var c: float = -table.distance_to(root.origin) - flat
	var r: float = sqrt(a * a + b * b)
	if absf(c) >= r:
		return INF if c < 0.0 else 0.0
	return wrapf(atan2(b, a) + acos(c / r), -PI, PI)
