class_name LivingBody
extends Node
## What every person of the talk scenes has in common: breath, a back that bends, shoulders, arms that find their hands, soft fingers, and eyes that go before the head.
## SeatedBody sits at a table, StandingBody walks and stands. Real numbers and where they come from: look/body-movement.md in Keiki's files.
## The joints come from tools/blender/bodies/give_joints.py.

const SPINE: Array[StringName] = [&"spine_01", &"spine_02", &"spine_03"]
const LETTERS_A_SECOND: float = 17.0

var talks: float = 0.0 # seconds that are left of this answer

var _skel: Skeleton3D
var _way: Dictionary
var _bone: Dictionary[StringName, int] = {}
var _rest: Dictionary[StringName, Transform3D] = {} # where every joint is in the quiet pose, in the skeleton's own space
var _look := Vector3.ZERO # where the head should look: the scene decides that
var _soft: Dictionary[StringName, SoftFollow] = {}
var _hands: Dictionary[String, SoftHand] = {}
var _time: float = 0.0
var _air: float = 0.0
var _rng := RandomNumberGenerator.new()


## Takes the joints of this skeleton. false = this model doesn't have them all.
func _take(skeleton: Skeleton3D, more: Array[String] = []) -> bool:
	_skel = skeleton
	for id: String in ["spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l", "clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"] + more:
		var i: int = skeleton.find_bone(id)
		if i == -1:
			return false
		_bone[StringName(id)] = i
		_rest[StringName(id)] = skeleton.get_bone_global_rest(i)
	for hand: String in ["_l", "_r"]:
		if skeleton.find_bone("pinky_03" + hand) == -1:
			return false
		_hands[hand] = SoftHand.new(skeleton, hand)
	return true


## Where the head looks, in radians. It gets there by itself, eyes first.
func look(euler: Vector3) -> void:
	_look = euler


## How far a joint went from its quiet place: something that lies on this part of the body can go along.
func carried(id: StringName) -> Transform3D:
	return _skel.get_bone_global_pose(_bone[id]) * _rest[id].affine_inverse()


func _process(delta: float) -> void:
	if _skel.is_visible_in_tree():
		_move(minf(delta, 0.05))


func _move(_delta: float) -> void:
	pass


func _follow(id: StringName, goal: float, quick: float, delta: float, round_out: float = 1.0) -> float:
	if not _soft.has(id):
		_soft[id] = SoftFollow.new()
	return _soft[id].follow(goal, quick, delta, round_out)


## In 0.4 of the time, out 0.6. 0 = empty, 1 = full.
func _breathe(delta: float, in_a_minute: float) -> float:
	_air = fposmod(_air + delta * in_a_minute / 60.0, 1.0)
	return smoothstep(0.0, 0.40, _air) - smoothstep(0.46, 0.98, _air)


## The head turns to where it should look. The eyes are there first, the neck takes a part, and the body under it leans without taking the eyes along.
func _head_and_eyes(chest: Transform3D, want: Vector3, level: Vector3, quick: float, delta: float, kick: float = 0.0, eye_turn: float = 0.0) -> void:
	var at := Vector3(_follow(&"head_x", want.x, quick * 1.2, delta, 0.85) - kick, _follow(&"head_y", want.y, quick, delta), _follow(&"head_z", want.z, quick * 0.55, delta))
	var neck_turn := Basis.from_euler(at * 0.4 + level * 0.5)
	var joint: Vector3 = _rest[&"neck_01"].origin
	var neck: Transform3D = chest * Transform3D(neck_turn, joint - neck_turn * joint)
	_put(&"neck_01", neck * _rest[&"neck_01"])
	var head_turn := Basis.from_euler(at * 0.6 + level * 0.5)
	joint = _rest[&"head"].origin
	var head: Transform3D = neck * Transform3D(head_turn, joint - head_turn * joint)
	_put(&"head", head * _rest[&"head"])
	var eyes: float = _follow(&"eyes", want.y, 38.0, delta) # they are there before the head, and go back a little when it comes
	for eye: StringName in [&"eye_l", &"eye_r"]:
		if _bone.has(eye):
			var place: Transform3D = head * _rest[eye]
			_put(eye, Transform3D(place.basis * Basis(Vector3.UP, _look.y * 1.6 + clampf(eyes - at.y, -0.12, 0.12) + clampf(-eye_turn, -0.05, 0.05)), place.origin))


## One shoulder goes up (radians) and to the front (radians). Gives back how the shoulder moved.
func _shoulder(hand: String, chest: Transform3D, lift: float, ahead: float = 0.0) -> Transform3D:
	var clavicle := StringName("clavicle" + hand)
	var side: float = 1.0 if hand == "_l" else -1.0
	var joint: Vector3 = _rest[clavicle].origin
	var raise := Basis(Vector3.BACK, side * lift) * Basis(Vector3.UP, -side * ahead)
	var here: Transform3D = chest * Transform3D(raise, joint - raise * joint)
	_put(clavicle, here * _rest[clavicle])
	return here


## The hand goes to its place. The elbow finds its own place between it and the shoulder.
func _arm(hand: String, shoulder: Transform3D, to: Transform3D) -> void:
	var u := StringName("upperarm" + hand)
	var l := StringName("lowerarm" + hand)
	var a: Vector3 = _rest[u].origin
	var b: Vector3 = _rest[l].origin
	var c: Vector3 = _rest[StringName("hand" + hand)].origin
	var from: Vector3 = shoulder * a
	var upper: float = a.distance_to(b)
	var fore: float = b.distance_to(c)
	var way: Vector3 = to.origin - from
	var d: float = clampf(way.length(), 0.05, upper + fore - 0.002)
	way = way.normalized()
	var along: float = (upper * upper - fore * fore + d * d) / (2.0 * d)
	var out: Vector3 = b - a - (c - a) * ((b - a).dot(c - a) / (c - a).length_squared()) # where the elbow points in the quiet pose
	var pole: Vector3 = (out - way * out.dot(way)).normalized()
	var elbow: Vector3 = from + way * along + pole * sqrt(maxf(0.0, upper * upper - along * along))
	_put(u, Transform3D(_turned(a, b, out, from, elbow, pole) * _rest[u].basis, from))
	_put(l, Transform3D(_turned(b, c, out, elbow, to.origin, pole) * _rest[l].basis, elbow))
	_put(StringName("hand" + hand), to)


## The turn that brings a limb from its quiet place (a to b) to its new place.
static func _turned(a: Vector3, b: Vector3, out: Vector3, new_a: Vector3, new_b: Vector3, new_out: Vector3) -> Basis:
	return Basis.looking_at(new_b - new_a, new_out) * Basis.looking_at(b - a, out).transposed()


func _put(id: StringName, place: Transform3D) -> void:
	_skel.set_bone_global_pose(_bone[id], place)
