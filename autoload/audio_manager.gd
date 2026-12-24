extends Node

## 100% original procedural PCM foley synthesizer (zero external audio assets).
## Generates subtle 1968 civic noir clicks, paper rustles, steel locks, glass slides,
## fractures, Plausibility Valve ticks, and footsteps in memory at startup.

const MIX_RATE: int = 22050
const SETTINGS_PATH: String = "user://audio_settings.cfg"

var master_volume: float = 0.72
var muted: bool = false

var _streams: Dictionary[StringName, AudioStreamWAV] = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _loops: Dictionary[StringName, AudioStreamPlayer] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	for i: int in range(6):
		var p := AudioStreamPlayer.new()
		p.name = "FoleyPlayer_%d" % i
		add_child(p)
		_players.append(p)
	_build_streams()


func _exit_tree() -> void:
	for p: AudioStreamPlayer in _players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for p: AudioStreamPlayer in _loops.values():
		p.stop()
		p.stream = null
	_players.clear()
	_streams.clear()


func set_master_volume(linear: float) -> void:
	master_volume = clampf(linear, 0.0, 1.0)
	_save_settings()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	_save_settings()


func play_ui_click() -> void:
	_play(&"ui_click", -8.0, randf_range(0.96, 1.05))


func play_paper_rustle() -> void:
	_play(&"paper", -6.0, randf_range(0.94, 1.06))


func play_batch_lock() -> void:
	_play(&"batch_lock", -3.0, 1.0)


func play_batch_reject() -> void:
	_play(&"batch_reject", -4.0, 1.0)


func play_glass_slide() -> void:
	_play(&"glass_slide", -5.0, randf_range(0.95, 1.04))


func play_glass_crack() -> void:
	_play(&"glass_crack", -1.5, randf_range(0.96, 1.04))


func play_valve_tick(risk: float) -> void:
	var pitch: float = lerpf(0.88, 1.48, clampf(risk, 0.0, 1.0))
	_play(&"valve_tick", -6.0, pitch)


func play_scanner_blink() -> void:
	_play(&"scanner_blink", -5.0, 1.0)


func play_footstep(is_corridor: bool) -> void:
	var pitch: float = randf_range(1.06, 1.18) if is_corridor else randf_range(0.84, 0.96)
	_play(&"footstep", -14.0, pitch)


# --- the first minute of a new game ------------------------------------------------------------------------

## Makes the sounds of the page, the door and the lamp. Only once, and only when a new game needs them.
func prepare_opening() -> void:
	if _streams.has(&"pen") or DisplayServer.get_name() == "headless":
		return
	_streams[&"pen"] = _make_pen_loop(0.9)
	_streams[&"room_hum"] = _make_hum_loop(1.0)
	_streams[&"door_unlock"] = _make_bolt(0.46)
	_streams[&"door_creak"] = _make_creak(2.1)
	_streams[&"light_off"] = _make_relay(0.60)
	_streams[&"phone_far"] = _make_bell(1.35, 0.13)
	_streams[&"phone"] = _make_bell(1.35, 1.0)
	_streams[&"mug"] = _make_clink(0.40)


func play_pen_tap() -> void:
	_play(&"footstep", -17.0, 2.6)


func play_lock_tick() -> void:
	_play(&"valve_tick", -9.0, randf_range(0.50, 0.58))


func play_door_unlock() -> void:
	_play(&"door_unlock", 0.0, 1.0)


func play_door_creak() -> void:
	_play(&"door_creak", -5.0, 1.0)


func play_light_off() -> void:
	_play(&"light_off", 1.0, 1.0)


## The phone. far: heard through a dream, or whatever it was.
func play_phone_ring(is_far: bool = false) -> void:
	_play(&"phone_far" if is_far else &"phone", -7.0 if is_far else -8.0, 1.0)


func play_receiver(is_down: bool) -> void:
	_play(&"footstep", -7.0, 1.7 if is_down else 2.2)


func play_mug() -> void:
	_play(&"mug", -8.0, 1.0)


func play_clock_flap() -> void:
	_play(&"valve_tick", -15.0, randf_range(1.5, 1.8))


## A sound that goes on until its level is 0 again. level 1 = normal.
func set_loop(id: StringName, level: float, pitch: float = 1.0) -> void:
	var p: AudioStreamPlayer = _loops.get(id, null)
	if level <= 0.001 or muted or master_volume <= 0.001 or DisplayServer.get_name() == "headless":
		if p != null:
			p.stop()
		return
	if p == null:
		p = AudioStreamPlayer.new()
		p.stream = _streams.get(id, null)
		add_child(p)
		_loops[id] = p
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(master_volume * level) + (-10.0 if id == &"pen" else -15.0)
	if not p.playing:
		p.play()


func _play(id: StringName, db_offset: float, pitch: float) -> void:
	if muted or master_volume <= 0.001 or _players.is_empty() or DisplayServer.get_name() == "headless":
		return
	var stream: AudioStreamWAV = _streams.get(id, null)
	if stream == null:
		return
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(master_volume) + db_offset
	p.play()


func _build_streams() -> void:
	_streams[&"ui_click"] = _make_click(0.042, 1380.0, 420.0)
	_streams[&"paper"] = _make_filtered_noise(0.14, 0.25, 0.55, 19)
	_streams[&"batch_lock"] = _make_steel_lock(0.32)
	_streams[&"batch_reject"] = _make_reject_buzz(0.28)
	_streams[&"glass_slide"] = _make_glass_slide(0.34)
	_streams[&"glass_crack"] = _make_glass_crack(0.38)
	_streams[&"valve_tick"] = _make_click(0.055, 920.0, 260.0)
	_streams[&"scanner_blink"] = _make_scanner_beep(0.36)
	_streams[&"footstep"] = _make_footstep(0.095)


func _wav_from_samples(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in range(samples.size()):
		var s: int = clampi(int(roundf(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		data.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _make_click(dur: float, f_hi: float, f_lo: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 95.0)
		var sig: float = 0.55 * sin(TAU * f_hi * t) + 0.45 * sin(TAU * f_lo * t)
		out[i] = sig * env * 0.65
	return _wav_from_samples(out)


func _make_filtered_noise(dur: float, attack: float, smoothness: float, seed_val: int) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var lp: float = 0.0
	var hp_prev: float = 0.0
	for i: int in range(n):
		var u: float = float(i) / float(maxi(1, n - 1))
		var env: float = clampf(u / maxf(attack, 0.01), 0.0, 1.0) * pow(1.0 - u, 1.5)
		var white: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 1.0 - smoothness)
		var bp: float = lp - hp_prev * 0.86
		hp_prev = lp
		out[i] = bp * env * 0.55
	return _wav_from_samples(out)


func _make_steel_lock(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var thud: float = sin(TAU * (155.0 - 45.0 * minf(t * 10.0, 1.0)) * t) * exp(-t * 24.0) * 0.72
		var latch: float = 0.0
		if t > 0.055:
			var tl: float = t - 0.055
			latch = (0.45 * sin(TAU * 520.0 * tl) + 0.30 * sin(TAU * 785.0 * tl)) * exp(-tl * 16.0)
		out[i] = (thud + latch) * 0.78
	return _wav_from_samples(out)


func _make_reject_buzz(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var pulse: float = 1.0 if (t < 0.10 or (t > 0.14 and t < 0.25)) else 0.0
		var sig: float = 0.55 * sin(TAU * 138.0 * t) + 0.35 * sin(TAU * 207.0 * t)
		out[i] = sig * pulse * exp(-t * 4.5) * 0.58
	return _wav_from_samples(out)


func _make_glass_slide(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / maxf(dur, 0.01)
		var env: float = sin(PI * u)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.22)
		var rail_hum: float = 0.18 * sin(TAU * (310.0 + 95.0 * u) * t)
		out[i] = (lp * 0.48 + rail_hum) * env * 0.55
	return _wav_from_samples(out)


func _make_glass_crack(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 805
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var snap: float = rng.randf_range(-1.0, 1.0) * exp(-t * 46.0) * 0.72
		var ping: float = (0.38 * sin(TAU * 2420.0 * t) + 0.28 * sin(TAU * 3710.0 * t)) * exp(-t * 19.0)
		var second: float = 0.0
		if t > 0.048:
			var ts: float = t - 0.048
			second = (rng.randf_range(-1.0, 1.0) * 0.42 + 0.30 * sin(TAU * 2980.0 * ts)) * exp(-ts * 32.0)
		out[i] = (snap + ping + second) * 0.76
	return _wav_from_samples(out)


func _make_scanner_beep(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var gate: float = 1.0 if (t < 0.095 or (t > 0.175 and t < 0.275)) else 0.0
		var sig: float = 0.60 * sin(TAU * 680.0 * t) + 0.25 * sin(TAU * 1360.0 * t)
		out[i] = sig * gate * 0.45
	return _wav_from_samples(out)


func _make_footstep(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 304
	var lp: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.16)
		var heel: float = sin(TAU * 112.0 * t) * exp(-t * 48.0) * 0.65
		out[i] = (heel + lp * exp(-t * 36.0) * 0.35) * 0.65
	return _wav_from_samples(out)


func _loop_from_samples(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav: AudioStreamWAV = _wav_from_samples(samples)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples.size()
	return wav


## A felt pen on paper: soft noise with a little squeak. The end is mixed into the start, so the loop has no click.
func _make_pen_loop(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var fade: int = n / 6
	var raw := PackedFloat32Array()
	raw.resize(n + fade)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var low: float = 0.0
	var lower: float = 0.0
	for i: int in range(n + fade):
		var t: float = float(i) / float(MIX_RATE)
		var white: float = rng.randf_range(-1.0, 1.0)
		low = lerpf(low, white, 0.42)
		lower = lerpf(lower, low, 0.10)
		var rub: float = 0.72 + 0.28 * sin(TAU * 11.0 * t) * sin(TAU * 3.1 * t)
		raw[i] = (low - lower) * rub * 0.62 + 0.020 * sin(TAU * (1510.0 + 60.0 * sin(TAU * 5.0 * t)) * t) * rub
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var k: float = clampf(float(i) / float(fade), 0.0, 1.0)
		out[i] = raw[i] * k + (raw[n + i] * (1.0 - k) if i < fade else 0.0)
	return _loop_from_samples(out)


## An old lamp behind a door. Whole numbers of waves, so the loop has no click.
func _make_hum_loop(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		out[i] = 0.34 * sin(TAU * 100.0 * t) + 0.16 * sin(TAU * 200.0 * t + 0.7) + 0.09 * sin(TAU * 300.0 * t) + 0.035 * sin(TAU * 700.0 * t) * (0.7 + 0.3 * sin(TAU * 3.0 * t))
	return _loop_from_samples(out)


## A heavy bolt that nobody turned: it slides back, then falls into place.
func _make_bolt(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var v: float = 0.0
		for hit: Array in [[0.0, 0.42, 1.0], [0.135, 0.95, 0.82]]:
			var th: float = t - float(hit[0])
			if th < 0.0:
				continue
			var tone: float = float(hit[2])
			v += float(hit[1]) * (0.52 * sin(TAU * 84.0 * tone * th) * exp(-th * 17.0) + 0.24 * sin(TAU * 431.0 * tone * th) * exp(-th * 30.0) + 0.15 * sin(TAU * 1127.0 * tone * th) * exp(-th * 44.0) + 0.38 * rng.randf_range(-1.0, 1.0) * exp(-th * 150.0))
		out[i] = v * 0.92
	return _wav_from_samples(out)


## A hinge that sticks and slips: short pulls that come faster while the door moves, heard through wood.
func _make_creak(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	var phase: float = 0.0
	var a1: float = 0.0
	var a2: float = 0.0
	var b1: float = 0.0
	var b2: float = 0.0
	var air: float = 0.0
	for i: int in range(n):
		var u: float = float(i) / float(n)
		var speed: float = sin(PI * u)
		phase += (24.0 + 58.0 * speed + 9.0 * sin(u * 31.0)) / float(MIX_RATE)
		var pull: float = 0.0
		if phase >= 1.0:
			phase -= 1.0 + rng.randf_range(-0.12, 0.12)
			pull = rng.randf_range(0.6, 1.0)
		# two ringing parts of the door, about 390 and 910 Hz
		var a: float = pull + 1.972 * a1 - 0.9845 * a2
		a2 = a1
		a1 = a
		var b: float = pull + 1.900 * b1 - 0.9670 * b2
		b2 = b1
		b1 = b
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.05)
		out[i] = (a * 0.050 + b * 0.040) * pow(speed, 1.4) * 0.55 + air * speed * 0.30
	return _wav_from_samples(out)


## The lamp goes off: a switch far away, a low knock, and a wire that rings for a moment.
func _make_relay(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		out[i] = 0.42 * rng.randf_range(-1.0, 1.0) * exp(-t * 190.0) + 0.58 * sin(TAU * (92.0 - 40.0 * minf(t * 6.0, 1.0)) * t) * exp(-t * 11.0) + 0.05 * sin(TAU * 2310.0 * t) * exp(-t * 7.0)
	return _wav_from_samples(out)


## Two small bells and a hammer between them. clear 1 = in front of you, 0.1 = far away.
func _make_bell(dur: float, clear: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var soft: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var v: float = 0.0
		for bell: int in range(2): # the hammer hits 11 times a second, once left, once right
			var since: float = fposmod(t - 0.045 * bell, 0.09)
			var hit: float = t - since
			var loud: float = 1.0 if hit < 0.86 and hit >= 0.0 else 0.0
			var ring: float = exp(-since * 9.0) * loud
			if hit >= 0.86: # the last hit rings out
				ring = exp(-(t - 0.86) * 6.0) * 0.9
			var f: float = 1046.0 if bell == 0 else 1318.0
			v += ring * (0.26 * sin(TAU * f * t) + 0.13 * sin(TAU * f * 2.76 * t) + 0.06 * sin(TAU * f * 5.40 * t))
			v += 0.10 * loud * rng.randf_range(-1.0, 1.0) * exp(-since * 420.0)
		soft = lerpf(soft, v, clear)
		out[i] = soft * (1.0 if clear > 0.5 else 1.5)
	return _wav_from_samples(out)


## A full mug on a wooden desk.
func _make_clink(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i: int in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var v: float = 0.0
		for hit: Array in [[0.0, 1.0], [0.062, 0.42]]:
			var th: float = t - float(hit[0])
			if th >= 0.0:
				v += float(hit[1]) * (0.34 * sin(TAU * 1730.0 * th) * exp(-th * 34.0) + 0.18 * sin(TAU * 2910.0 * th) * exp(-th * 46.0) + 0.30 * sin(TAU * 148.0 * th) * exp(-th * 38.0) + 0.16 * rng.randf_range(-1.0, 1.0) * exp(-th * 240.0))
		out[i] = v * 0.8
	return _wav_from_samples(out)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		master_volume = clampf(float(cfg.get_value("audio", "volume", 0.72)), 0.0, 1.0)
		muted = bool(cfg.get_value("audio", "muted", false))


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", master_volume)
	cfg.set_value("audio", "muted", muted)
	cfg.save(SETTINGS_PATH)
