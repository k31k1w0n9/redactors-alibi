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
