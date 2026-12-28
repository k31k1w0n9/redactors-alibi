extends RefCounted

## What makes a body look alive: it breathes, one leg carries more of it than the other, and its parts start one after the other: hips, back, chest, head, and the free arm last.
## Only small numbers. Where they come from: look/body-movement.md in Keiki's files. The rules of the bout never read this file.

## Every person moves in an own way.
## breath = breaths in a minute, bounce = the small spring of the knees in metres, sway = how far the body goes from one foot to the other in metres,
## tilt = how much lower the hip of the free leg is, in degrees, late = how long the chest, the head and the free arm wait (1 = like most people), proud = chest and chin up, in degrees,
## round = how round the back is in the guard (1 = like most fencers), sword = how much lower the shoulder of the sword arm hangs, in degrees
const WAYS: Dictionary[StringName, Dictionary] = {
	&"hale": {"breath": 15.0, "bounce": 0.007, "sway": 0.026, "tilt": 4.5, "late": 1.15, "proud": 0.0, "round": 1.0, "sword": 5.0}, # quiet: soft knees, nothing extra
	&"sterling": {"breath": 12.0, "bounce": 0.009, "sway": 0.017, "tilt": 2.5, "late": 0.85, "proud": 2.0, "round": 0.55, "sword": 3.0}, # controlled: upright, and everything arrives in time
	&"member": {"breath": 17.0, "bounce": 0.010, "sway": 0.030, "tilt": 5.0, "late": 1.35, "proud": -1.5, "round": 1.25, "sword": 6.5},
}
const HARD_BREATH: float = 1.7 # so many times faster after a few attacks
const CHANGE_LEG: float = 17.0 # somebody who waits changes the leg about every so many seconds


var life: float = 1.0 # 0 = no breath and no sway, to measure a pose

var breath: float = 0.0 # 0..1: the air goes in and out
var weight: float = 0.0 # which leg carries the body: 1 = the front leg, -1 = the back leg
var spring: float = 0.0 # metres: the small bounce of the knees
var drift := Vector3.ZERO # metres: how far the hips are from the middle, towards the foot that carries them
var point := Vector3.ZERO # metres: the sword hand is never quite still
var hip_tilt: float = 0.0 # radians, plus = the right hip is higher
var chest_tilt: float = 0.0
var chest: float = 0.0 # how far the chest is in the attack. It comes after the hips
var head: float = 0.0
var blade: float = 0.0 # how far the shoulder blade went forward with the sword arm
var free_arm: float = 0.0 # how far the back arm is. It starts last, and goes a little too far
var sink: float = 0.0 # metres: when the front foot lands, the body comes down a little and up again
var going_home: float = 0.0 # 0..1: on the way back the body stays low first
var head_hit: float = 0.0
var drag: float = 0.0 # metres: the free arm hangs behind when the body moves
var way: Dictionary = WAYS[&"member"]

var _air: float = randf() # where this breath is, 0..1
var _tired: float = 0.0
var _was: float = 0.0
var _front_was: float = 1.0
var _rear_was: float = 1.0
var _soft: Dictionary[StringName, SoftFollow] = {}


func _follow(id: StringName, goal: float, quick: float, delta: float, round_out: float = 1.0) -> float:
	if not _soft.has(id):
		_soft[id] = SoftFollow.new()
	return _soft[id].follow(goal, quick, delta, round_out)


## p = how far the hips are in the attack, front and rear = 0..1 the way of a foot through the air (1 = it stands), quiet = nothing happens, upright = between two touches or while waiting
func move(delta: float, time: float, p: float, reach: float, front: float, rear: float, quiet: bool, upright: float, home: bool, flinch: float, speed: float) -> void:
	var late: float = way.late
	_tired = clampf(_tired + absf(p - _was) * 0.16 - delta / 14.0, 0.0, 1.0)
	_was = p
	var rate: float = lerpf(1.0, HARD_BREATH, _tired)
	_air = fposmod(_air + delta * way.breath / 60.0 * rate, 1.0)
	breath = (smoothstep(0.0, 0.40, _air) - smoothstep(0.46, 0.98, _air)) * (1.0 + 0.7 * _tired) * life

	var calm: float = _follow(&"calm", 1.0 if quiet else 0.0, 9.0, delta) * (1.0 - upright) * (1.0 - p)
	var more: float = 0.74 + 0.26 * sin(time * 0.61 + 1.3 * sin(time * 0.23)) # never twice the same
	spring = way.bounce * more * sin(time * 7.0) * calm * life

	var steps: float = sin(PI * rear) - sin(PI * front) # the foot in the air carries nothing
	var idle: float = (0.62 * sin(time * 0.83) + 0.38 * sin(time * 0.37 + 2.0)) * calm * life
	var lean_on: float = clampf(sin(TAU * time / (CHANGE_LEG * 2.0) + 0.8 * sin(time * 0.11)) * 7.0, -1.0, 1.0) * upright * life # most of the time one leg, then the other
	weight = _follow(&"weight", clampf(steps + idle + lean_on, -1.0, 1.0), lerpf(22.0, 3.2, upright * (1.0 - minf(1.0, absf(steps)))), delta)
	drift = Vector3(way.sway * weight * lerpf(1.0, 1.5, upright), -0.10 * way.sway * absf(weight), 0.0)
	point = Vector3(0.0, 0.007 * sin(time * 1.9 + 0.7 * sin(time * 0.8)), 0.006 * sin(time * 1.3 + 1.0)) * calm * life
	var tilt: float = deg_to_rad(lerpf(lerpf(0.65, 0.80, absf(steps)) * way.tilt, way.tilt, upright)) * weight * (1.0 - p)
	hip_tilt = _follow(&"hip", tilt, 30.0, delta)
	chest_tilt = _follow(&"chest_tilt", -0.65 * tilt, 15.0 / late, delta)

	going_home = _follow(&"home", 1.0 if home else 0.0, 14.0, delta)
	chest = _follow(&"chest", p, lerpf(21.0, 15.0, going_home) / late, delta, 0.82) # on the way back the legs pull, and the chest comes after them
	head = _follow(&"head", chest, 17.0 / late, delta)
	blade = _follow(&"blade", reach, 30.0, delta)
	free_arm = _follow(&"free_arm", smoothstep(0.12, 0.95, p), 14.5 / late, delta, 0.62)
	drag = _follow(&"drag", -0.028 * clampf(speed / 1.3, -1.0, 1.0), 13.0, delta, 0.55)
	head_hit = _follow(&"head_hit", sin(PI * flinch), 13.0, delta)

	sink = _follow(&"sink", 0.0, 17.0, delta, 0.42)
	if delta > 0.001: # every foot that comes down is caught by the knees. After a long attack you see it best
		if front >= 1.0 and _front_was < 1.0:
			_soft[&"sink"].speed -= 0.50 * p if p > 0.45 else (0.22 if home else 0.11)
		if rear >= 1.0 and _rear_was < 1.0:
			_soft[&"sink"].speed -= 0.09
	_front_was = front
	_rear_was = rear
