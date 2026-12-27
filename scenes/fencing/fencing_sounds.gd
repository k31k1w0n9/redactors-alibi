extends Node

## All sounds of the fencing test, made in code like in the rest of the game. No sound files.

const RATE: int = 22050

var _sounds: Dictionary[StringName, AudioStreamWAV] = {}
var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


func _ready() -> void:
	for i: int in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_sounds[&"step"] = _make(0.12, _step)
	_sounds[&"push"] = _make(0.20, _push)
	_sounds[&"land"] = _make(0.22, _land)
	_sounds[&"arm"] = _make(0.16, _arm)
	_sounds[&"clash"] = _make(0.55, _clash)
	_sounds[&"touch"] = _make(0.85, _touch)
	_sounds[&"click"] = _make(0.05, _click)
	_sounds[&"cloth"] = _make(0.20, _cloth) # a hit in the club: a soft thud on the jacket, and the tone of the box
	_sounds[&"clap"] = _make(0.16, _clap) # the referee claps at "Allez!" and "Halte!"


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null
	_sounds.clear()


func play(id: StringName, db: float = 0.0, pitch: float = 1.0) -> void:
	if not _sounds.has(id) or DisplayServer.get_name() == "headless":
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sounds[id]
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.play()


## Every sound is a small function of the time. noise is soft noise between -1 and 1.
func _make(length: float, wave: Callable) -> AudioStreamWAV:
	var n: int = int(length * float(RATE))
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var low: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		low = lerpf(low, white, 0.14)
		var end: float = clampf((length - t) * 90.0, 0.0, 1.0)
		data.encode_s16(i * 2, int(clampf(float(wave.call(t, white, low)) * end, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _step(t: float, _white: float, low: float) -> float:
	return (sin(TAU * 96.0 * t) * exp(-t * 55.0) * 0.5 + low * exp(-t * 42.0) * 0.9) * 0.6


## The shoe pushes off the strip: this is the sound of a real attack.
func _push(t: float, white: float, low: float) -> float:
	return (low * 1.5 + white * 0.12) * sin(PI * clampf(t / 0.16, 0.0, 1.0)) * 0.75


func _land(t: float, _white: float, low: float) -> float:
	return sin(TAU * (92.0 - 90.0 * t) * t) * exp(-t * 26.0) * 0.8 + low * exp(-t * 30.0) * 0.9


func _arm(t: float, white: float, low: float) -> float:
	return (white * 0.10 + low * 0.35) * sin(PI * clampf(t / 0.16, 0.0, 1.0)) * 0.5


## Two thin blades: high tones that don't fit together, and die away fast.
func _clash(t: float, white: float, _low: float) -> float:
	var ring: float = sin(TAU * 2130.0 * t) * 0.34 + sin(TAU * 3410.0 * t) * 0.26 + sin(TAU * 4985.0 * t) * 0.18 + sin(TAU * 6210.0 * t) * 0.10
	return ring * exp(-t * 11.0) * 0.62 + white * exp(-t * 120.0) * 0.55


## The box with the lamps.
func _touch(t: float, _white: float, _low: float) -> float:
	var tone: float = signf(sin(TAU * 880.0 * t)) * 0.16 + sin(TAU * 1760.0 * t) * 0.10
	return tone * clampf(t * 200.0, 0.0, 1.0) * clampf((0.62 - t) * 40.0, 0.0, 1.0)


func _click(t: float, white: float, _low: float) -> float:
	return (white * 0.4 + sin(TAU * 1500.0 * t) * 0.5) * exp(-t * 130.0)


func _cloth(t: float, white: float, low: float) -> float:
	return sin(TAU * (150.0 - 220.0 * t) * t) * exp(-t * 30.0) * 0.7 + low * exp(-t * 24.0) * 1.1 + white * exp(-t * 160.0) * 0.12


func _clap(t: float, white: float, low: float) -> float:
	return (white * 0.55 + low * 0.9) * exp(-t * 62.0) + low * exp(-t * 20.0) * 0.18
