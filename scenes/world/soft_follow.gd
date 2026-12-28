class_name SoftFollow
extends RefCounted
## A number that follows another one like a weight on a spring. Bodies use it, so that the head, the chest and the arms don't all start and stop in the same moment.

var at: float = 0.0
var speed: float = 0.0
var is_new: bool = true


## quick: how fast it follows (10 = it needs about a third of a second). round_out: 1 = it stops where it should. Less = it goes a little too far and comes back.
func follow(goal: float, quick: float, delta: float, round_out: float = 1.0) -> float:
	if is_new:
		is_new = false
		at = goal
	var parts: int = clampi(ceili(delta / 0.004), 1, 15)
	var d: float = delta / parts
	for i: int in parts:
		speed += ((goal - at) * quick * quick - 2.0 * round_out * quick * speed) * d
		at += speed * d
	return at
