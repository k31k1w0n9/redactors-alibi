class_name SeatedBody
extends LivingBody
## A person who sits at a table and talks. The hands lie on the table, and the body moves over them: it breathes, leans, nods and gets a shock.
## Eyes go first, then the head, then the body. Somebody who lies holds still on purpose: research says that liars don't fidget more. You see it in a short breath, tight shoulders and fingers that press.

## Every person has an own way. breath = breaths in a minute, nod = how often this person nods while listening, head = how the head leans while listening (degrees), hand = which hand talks,
## beat = how much the head goes along with the words (degrees), gesture = how high this hand goes (metres), shift = how much this person looks for another way to sit, shock = how much a shock shows,
## calm = after so many seconds the shock is hidden again. wrist, bend and close = how the hands lie: see soft_hand.gd. table = the height of what the fingertips lie on, from the person's own floor. Without it they lie where the model has them.
const WAYS: Dictionary[StringName, Dictionary] = {
	&"reyes": { # smart and a little sly: he looks up at you from a lowered head, and one finger waits for its moment
		"breath": 14.0, "nod": 0.8, "head": Vector3(1.6, 0.0, 3.0), "hand": "_l", "beat": 2.8, "gesture": 0.042, "shift": 1.0, "shock": 1.0, "calm": 3.4,
		"wrist": {"_l": Vector3(11.0, 0.0, 0.0), "_r": Vector3(8.0, 0.0, 3.0)}, "close": 0.45, "table": 1.107, "lies": {"finger": 1},
		"bend": {"_l": [Vector3(4, 12, 14), Vector3(40, 24, 12), Vector3(40, 31, 16), Vector3(40, 37, 18), Vector3(40, 42, 22)], "_r": [Vector3(2, 16, 10), Vector3(40, 19, 9), Vector3(40, 28, 13), Vector3(40, 39, 20), Vector3(40, 46, 24)]},
	},
	&"marsh": { # posh and controlled: a straight back, a high chin, few words with the hands
		"breath": 11.5, "nod": 0.30, "head": Vector3(-1.8, 0.0, -1.4), "hand": "_r", "beat": 1.7, "gesture": 0.026, "shift": 0.55, "shock": 0.80, "calm": 2.4,
		"wrist": {"_l": Vector3.ZERO, "_r": Vector3.ZERO}, "close": 0.0, "lies": {"finger": 2},
		"bend": {"_l": [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO], "_r": [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]},
	},
}
## lean = from the hips, plus is towards you. turn = the body, shoulders = how much they are pulled up, chin = plus is down (all in degrees). breath = how deep, quick = how fast, quiet = how still, hold = how much the fingers press (degrees)
const STATES: Dictionary[StringName, Dictionary] = {
	&"COMPOSED": {"lean": 0.0, "turn": 0.0, "shoulders": 0.0, "chin": 0.0, "breath": 1.0, "quick": 1.0, "quiet": 0.0, "hold": 0.0},
	&"EVASIVE": {"lean": -2.0, "turn": 5.0, "shoulders": 1.0, "chin": 0.8, "breath": 0.8, "quick": 1.1, "quiet": 0.45, "hold": 5.0},
	&"DECEPTION": {"lean": -4.2, "turn": 7.0, "shoulders": 3.4, "chin": 1.5, "breath": 0.34, "quick": 1.45, "quiet": 0.92, "hold": 15.0},
	&"TRAP_SPRUNG": {"lean": -5.0, "turn": -2.0, "shoulders": 2.4, "chin": 0.0, "breath": 1.35, "quick": 1.5, "quiet": 0.55, "hold": 9.0},
}
## Where somebody is different from that.
const OWN: Dictionary[StringName, Dictionary] = {
	&"marsh": { # she never leans away from a question. She sits up even more
		&"EVASIVE": {"lean": -0.8, "turn": -4.0, "shoulders": 0.4, "chin": -1.8},
		&"DECEPTION": {"lean": -2.4, "turn": -5.5, "shoulders": 1.8, "chin": -3.0, "hold": 11.0},
		&"TRAP_SPRUNG": {"lean": -3.6, "turn": 2.0, "shoulders": 1.6, "chin": -1.5},
	},
}
const SHOCK_HOLDS: float = 1.0 # so long nobody breathes after a shock
const FREE: Array[Vector3] = [Vector3(-6, 4, 2), Vector3(2, 16, 8), Vector3(10, 24, 12), Vector3(18, 32, 16), Vector3(24, 36, 18)] # the fingers of a hand that talks, open and soft

var state: StringName = &"COMPOSED"

var _states: Dictionary[StringName, Dictionary] = {}
var _shock: float = 99.0 # seconds since the shock
var _since: float = 99.0 # seconds in this state
var _said: float = 0.0 # seconds since the first word
var _nod_in: float = 2.2
var _nod: float = 99.0
var _shift_in: float = 7.0
var _shift := Vector3.ZERO # lean, tilt, side
var _beat_in: float = 0.0
var _beat: float = 0.0
var _beat_side: float = 0.0
var _finger_in: float = 4.0
var _finger: float = 99.0


## Works only for a model with joints in its arms and fingers. Returns null for the others.
static func for_person(who: StringName, skeleton: Skeleton3D) -> SeatedBody:
	if skeleton == null or not WAYS.has(who):
		return null
	var b := SeatedBody.new()
	b.name = "SeatedBody"
	b._way = WAYS[who]
	if not b._take(skeleton, ["eye_l", "eye_r"]):
		b.free()
		return null
	for id: StringName in STATES:
		b._states[id] = STATES[id].merged(OWN.get(who, {}).get(id, {}), true)
	for hand: String in ["_l", "_r"]:
		if b._way.has("table"):
			b._hands[hand].rest_on(Plane(Vector3.UP, b._way.table))
		else:
			b._hands[hand].rest_where_they_are(b._rest[StringName("hand" + hand)], Vector3.UP)
		b._hands[hand].close = b._way.close
	b._rng.seed = 7 + String(who).length()
	b._time = b._rng.randf() * 9.0
	return b


func go_to(next: StringName, instant: bool) -> void:
	if next == &"TRAP_SPRUNG" and state != next and not instant:
		_shock = 0.0
	if next != state:
		_since = 0.0
	state = next if STATES.has(next) else &"COMPOSED"
	if instant:
		_soft.clear()
		_shock = 99.0
		_since = 99.0
		_shift = Vector3.ZERO
		_nod = 99.0
		_finger = 99.0
		talks = 0.0
		_beat = 0.0
		_beat_side = 0.0
		_move(0.0)


## This person speaks, and the head and one hand go along with the words. 0 letters = this person listens.
func says(letters: int) -> void:
	talks = clampf(letters / LETTERS_A_SECOND, 0.8, 7.0) if letters > 0 else 0.0
	_said = 0.0
	_beat_in = 0.10
	_nod = 99.0


func _move(delta: float) -> void:
	var s: Dictionary = _states[state]
	_time += delta
	_shock += delta
	_since += delta
	talks = maxf(0.0, talks - delta)
	_said += delta
	var free: float = 1.0 - _follow(&"quiet", s.quiet, 5.0, delta) # how freely this person moves now
	var speaks: float = _follow(&"speaks", 1.0 if talks > 0.0 and _shock > 0.9 else 0.0, 5.0, delta)
	var composed: float = _follow(&"composed", smoothstep(_way.calm - 1.6, _way.calm, _shock) if state == &"TRAP_SPRUNG" else 0.0, 4.0, delta) # after a shock this person pulls the face and the body together again
	_small_things(delta, free)

	# the breath. After a shock it stops, and then comes one long breath out. Somebody who lies takes short, small ones
	var full: float = 0.0
	if _shock < SHOCK_HOLDS:
		if _shock < 0.02:
			_air = 0.42 # a quick breath in
		full = 1.0
	else:
		full = _breathe(delta, float(_way.breath) * s.quick)
	full = _follow(&"full", full, 14.0 if _shock < 0.4 else 9.0, delta)
	var breath: float = full * _follow(&"breath", s.breath, 4.0, delta)

	# a shock goes from the eyes down: head, shoulders, body, hands
	var jolt: float = _jolt(0.03, 0.10, 0.80)
	var up: float = _jolt(0.09, 0.14, 1.10)
	var back: float = _jolt(0.15, 0.22, 1.20)
	var pull: float = _jolt(0.22, 0.22, 1.50)

	var tight: float = 1.0 - 0.55 * composed
	var lean: float = deg_to_rad(_follow(&"lean", s.lean * tight + 3.4 * speaks * (1.0 if state != &"DECEPTION" else 0.3) + _shift.x * free, 5.5 if _shock > 0.6 else 13.0, delta, 0.9) - 4.2 * back - 1.0 * breath)
	var tilt: float = deg_to_rad(_follow(&"tilt", _shift.y * free, 3.2, delta))
	var turn: float = deg_to_rad(_follow(&"turn", s.turn + 0.8 * rad_to_deg(_look.y) * 0.18 + _shift.y * free, 5.0, delta))
	var side: float = _follow(&"side", _shift.z * free, 3.0, delta)

	# hips and back: the lower back bends, the chest turns. A breath lifts the chest
	var chest := Transform3D(Basis.IDENTITY, Vector3(side, 0.0, 0.0))
	for i: int in 3:
		var id: StringName = SPINE[i]
		var bend := Basis.from_euler(Vector3(lean * [0.55, 0.25, 0.20][i], turn * [0.20, 0.25, 0.55][i], tilt * [1.0, -0.8, -0.9][i]))
		var joint: Vector3 = _rest[id].origin
		chest = chest * Transform3D(bend, joint - bend * joint)
		_put(id, chest * _rest[id])

	# the shoulders go up with a breath, with a shock, and stay high when somebody is tense
	var tense: float = _follow(&"shoulders", s.shoulders * tight, 5.0, delta)
	var hold: float = _follow(&"hold", s.hold * tight, 4.5, delta)
	for hand: String in ["_l", "_r"]:
		var sign: float = 1.0 if hand == "_l" else -1.0
		var talks_now: float = _gesture(speaks, delta) if hand == _way.hand else 0.0
		var here: Transform3D = _shoulder(hand, chest, deg_to_rad(tense + 2.2 * breath + 7.5 * _way.shock * up + 0.5 * sign * rad_to_deg(tilt) + 1.5 * talks_now), deg_to_rad(3.0 * talks_now + 2.5 * up))
		_hand_and_arm(hand, here, pull, talks_now, hold, free, delta)

	# the head: eyes first, then the head, the neck, and the body last
	var listen: Vector3 = _way.head * (1.0 - speaks) * free * (0.0 if state == &"TRAP_SPRUNG" else 1.0)
	var beat: float = _follow(&"beat", _beat, 11.0, delta, 0.8)
	var aside: float = _follow(&"beat_side", _beat_side, 6.0, delta)
	var nod: float = 3.0 * sin(TAU * _nod / 0.95) * (1.0 - smoothstep(0.9, 1.9, _nod)) if _nod < 1.9 else 0.0
	var drift := Vector3(0.7 * sin(_time * 0.53) + 0.3 * sin(_time * 1.27), 1.1 * sin(_time * 0.41 + 1.0), 0.6 * sin(_time * 0.33 + 2.0)) * free
	var want: Vector3 = _look + Vector3(deg_to_rad(s.chin * tight + listen.x + beat + nod + drift.x), deg_to_rad(aside + drift.y), deg_to_rad(listen.z + drift.z))
	_head_and_eyes(chest, want, Vector3(-0.75 * lean, -0.55 * turn, 0.55 * tilt), 9.0 if _shock > 0.6 else 24.0, delta, deg_to_rad(6.0 * _way.shock * jolt), deg_to_rad(drift.y + aside))


## 0..1..0: starts late, is quick, and goes away slowly.
func _jolt(late: float, quick: float, slow: float) -> float:
	var t: float = _shock - late
	if t <= 0.0 or t > quick + slow * 2.5:
		return 0.0
	return smoothstep(0.0, quick, t) * (1.0 - smoothstep(quick + slow * 0.6, quick + slow * 2.5, t))


## Now and then: another way to sit, a small nod while listening, a word that gets some weight, a finger that goes up and down.
func _small_things(delta: float, free: float) -> void:
	if delta <= 0.0:
		return
	_shift_in -= delta * free
	if _shift_in <= 0.0:
		_shift_in = _rng.randf_range(9.0, 17.0)
		_shift = Vector3(_rng.randf_range(-2.2, 1.6), _rng.randf_range(1.4, 2.8) * (-1.0 if _shift.y > 0.0 else 1.0), 0.0) * _way.shift
		_shift.z = 0.006 * _shift.y
	_nod += delta
	if talks <= 0.0 and free > 0.7:
		_nod_in -= delta * float(_way.nod)
		if _nod_in <= 0.0:
			_nod_in = _rng.randf_range(5.0, 9.0)
			_nod = 0.0
	_finger += delta
	if talks <= 0.0:
		_finger_in -= delta
		if _finger_in <= 0.0:
			_finger_in = _rng.randf_range(3.5, 8.0) if state != &"DECEPTION" else _rng.randf_range(1.6, 3.2)
			_finger = 0.0
	if talks > 0.0 and _shock > 1.0:
		_beat_in -= delta
		if _beat_in <= 0.0: # a word with weight: the head goes down with it and up again, never in a fixed rhythm
			var is_down: bool = _beat <= 0.1
			_beat_in = _rng.randf_range(0.16, 0.26) if is_down else _rng.randf_range(0.30, 0.85)
			_beat = float(_way.beat) * _rng.randf_range(0.6, 1.25) * maxf(free, 0.18) if is_down else -0.25 * float(_way.beat) * free
			if is_down:
				_beat_side = _rng.randf_range(-1.8, 1.8) * free
	else:
		_beat = 0.0
		_beat_side = 0.0


## 0..1: how far the hand that talks is open. It goes up with the first words, moves with the heavy ones, and lies down before the last.
func _gesture(speaks: float, delta: float) -> float:
	var is_open: bool = talks > 0.55 and _said > 0.15 and state != &"DECEPTION" and _shock > 1.5
	return _follow(&"hand_up", (0.80 + 0.20 * sin(_said * 2.3) - 0.10 * _beat) * float(is_open) * minf(1.0, speaks * 2.0), 6.5, delta, 0.8)


func _hand_and_arm(hand: String, shoulder: Transform3D, pull: float, opens: float, hold: float, free: float, delta: float) -> void:
	var rest: Transform3D = _rest[StringName("hand" + hand)]
	var out: float = signf(rest.origin.x)
	var first: float = 1.0 if hand == _way.hand else 0.85
	var to: Vector3 = rest.origin + Vector3(0.010 * out, 0.020, -0.052) * pull * _way.shock * first # a shock pulls the hands back over the table
	to += Vector3(0.018 * out, 1.0 * _way.gesture, -0.016) * opens
	var lies: Vector3 = _way.wrist[hand]
	var turn := Basis(Vector3.RIGHT, deg_to_rad(lies.x + 6.0 * pull)) * Basis(Vector3.UP, deg_to_rad(lies.z)) # the wrist lies on the table, and the knuckles are a little higher
	var roll: float = deg_to_rad(34.0 * opens) # the thumb goes up and the palm looks to the middle
	var place := Transform3D(rest.basis * Basis(Vector3.UP, -out * roll) * turn * Basis(Vector3.RIGHT, deg_to_rad(-6.0 * opens)), to)
	var h: SoftHand = _hands[hand]
	h.more = hold + 26.0 * pull * _way.shock
	var idle: float = sin(PI * clampf(_finger / 0.55, 0.0, 1.0)) if hand == _way.hand else 0.0
	for f: int in 5:
		h.bend[f] = (_way.bend[hand][f] as Vector3).lerp(FREE[f] if _way.has("table") else Vector3(-4.0 - f, -4.0, -2.0), clampf(opens * 1.3, 0.0, 1.0)) + Vector3(0.0, 1.6 * sin(_time * (0.37 + 0.05 * f) + f * 1.7) * free, 0.0)
		h.lift[f] = idle * (13.0 if state != &"DECEPTION" else 6.0) if f == _way.lies.finger else 0.0
	_arm(hand, shoulder, place)
	h.pose(place, delta)
