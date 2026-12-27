extends Node
## Procedural audio. The web build synthesised everything with WebAudio; here
## the same note tables, noise bursts and envelopes are rendered into
## AudioStreamWAV buffers in memory. The one recorded piece is the lantern
## game's night theme: a calm loop and an attack loop, played locked together.

const RATE := 22050
const MUSIC_RATE := 8000
const CHORDS := [
	[220.0, 261.63, 329.63],   # Am
	[174.61, 220.0, 261.63],   # F
	[196.0, 246.94, 293.66],   # G
	[130.81, 196.0, 261.63],   # C
]
const THEME_CALM := "res://assets/audio/night_calm.ogg"
const THEME_ATTACK := "res://assets/audio/night_attack.ogg"
## Loudness of the theme against the synthesised effects, which are quiet.
const THEME_DB := -10.0
const ATTACK_DB := -3.0
const THEME_FADE := 2.0
const ATTACK_RISE := 1.2
const ATTACK_FALL := 3.0
## The attack layer stays this long after the last threat, so it never flickers.
const ATTACK_HOLD := 4.0
const SCALE := [440.0, 523.25, 587.33, 659.25, 783.99, 880.0, 1046.5]

var muted: bool = false
var night: bool = false

var _sfx_cache: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0

var _music: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _plucks: Dictionary = {}
var _next_pluck: float = 2.2

var _theme: AudioStreamPlayer
var _theme_mix: AudioStreamSynchronized
var _theme_on: bool = false
var _threat: bool = false
var _threat_hold: float = 0.0
## Both run 0 to 1, as loudness, not decibels.
var _theme_level: float = 0.0
var _attack_level: float = 0.0


func _ready() -> void:
	for i in range(16):
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		add_child(player)
		_players.append(player)
	_build_wind()
	_build_music()
	_build_theme()
	_next_pluck = Time.get_ticks_msec() / 1000.0 + 2.2


func _process(delta: float) -> void:
	_update_theme(delta)
	if muted or _theme_on:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now >= _next_pluck:
		var note: float = SCALE[randi() % SCALE.size()]
		var stream: AudioStreamWAV = _plucks.get(note)
		if stream != null:
			_play(stream, -26.0 if night else -24.0)
		_next_pluck = now + 0.9 + randf() * 1.6


# --------------------------------------------------------------------------
# Public API
# --------------------------------------------------------------------------

func sfx(name: String) -> void:
	if muted:
		return
	var stream: AudioStreamWAV
	if name == "cricket":
		# Each chirp gets a fresh random pitch, like the WebAudio version.
		stream = _build_sfx(name)
	else:
		stream = _sfx_cache.get(name)
		if stream == null:
			stream = _build_sfx(name)
			if stream == null:
				return
			_sfx_cache[name] = stream
	if stream != null:
		_play(stream)


func set_night(value: bool) -> void:
	if night == value:
		return
	night = value
	if _music != null:
		var tween := create_tween()
		tween.tween_property(_music, "volume_db", -22.0 if value else -20.0, 1.5)


## The lantern game's night theme. It takes over from the ambient pad while on,
## and starts from its first bar each time.
func set_theme(value: bool) -> void:
	if _theme_on == value:
		return
	_theme_on = value
	if value:
		_threat = false
		_threat_hold = 0.0
		_attack_level = 0.0
		_theme.play()


## While true, the theme's drums and fast strings join the calm layer.
func set_threat(value: bool) -> void:
	_threat = value


## Loudness of the two buses. 1 is the mix as it was made.
func set_levels(music: float, effects: float) -> void:
	for pair in [["Music", music], ["Effects", effects]]:
		var bus := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(pair[1], 0.0001)))
		AudioServer.set_bus_mute(bus, pair[1] <= 0.0)


func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


# --------------------------------------------------------------------------
# Playback
# --------------------------------------------------------------------------

func _play(stream: AudioStreamWAV, volume_db: float = -5.0) -> void:
	var player: AudioStreamPlayer = null
	for p in _players:
		if not p.playing:
			player = p
			break
	if player == null:
		player = _players[_pool_cursor % _players.size()]
		_pool_cursor += 1
	player.stream = stream
	player.volume_db = volume_db
	player.play()


func _build_wind() -> void:
	var seconds := 4.0
	var rate := MUSIC_RATE
	var samples := int(seconds * rate)
	var buf := PackedFloat32Array()
	buf.resize(samples)
	var lp := 0.0
	var a := clampf(TAU * 420.0 / rate, 0.0, 1.0)
	for i in range(samples):
		var x := randf() * 2.0 - 1.0
		lp += a * (x - lp)
		buf[i] = lp * 0.045
	var stream := _to_stream(buf, rate, true)
	_wind = AudioStreamPlayer.new()
	# Set before it plays: in a browser a playing sound keeps the bus it started on.
	_wind.bus = &"Music"
	_wind.stream = stream
	_wind.volume_db = -6.0
	add_child(_wind)
	_wind.play()


func _build_music() -> void:
	var rate := MUSIC_RATE
	var chord_dur := 6.8
	var samples := int(chord_dur * 4.0 * rate)
	var buf := PackedFloat32Array()
	buf.resize(samples)

	for ci in range(CHORDS.size()):
		var chord: Array = CHORDS[ci]
		var t0 := ci * chord_dur
		for freq in chord:
			for detune in [-4.0, 4.0]:
				var f: float = freq * pow(2.0, detune / 1200.0)
				var fpos := 0.0
				var start := int(t0 * rate)
				var n := int(chord_dur * rate)
				for i in range(n):
					var idx := start + i
					if idx >= samples:
						break
					var t := float(i) / rate
					fpos += f / rate
					fpos -= floor(fpos)
					var tri := 4.0 * absf(fpos - 0.5) - 1.0
					var env: float
					if t < 2.2:
						env = (t / 2.2) * 0.035
					else:
						env = 0.035 * (1.0 - (t - 2.2) / (chord_dur - 2.2))
					buf[idx] += tri * maxf(0.0, env)

	var stream := _to_stream(buf, rate, true)
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	_music.stream = stream
	_music.volume_db = -20.0
	add_child(_music)
	_music.play()

	for note in SCALE:
		_plucks[note] = _build_pluck(note)


func _build_theme() -> void:
	_theme_mix = AudioStreamSynchronized.new()
	_theme_mix.stream_count = 2
	_theme_mix.set_sync_stream(0, load(THEME_CALM))
	_theme_mix.set_sync_stream(1, load(THEME_ATTACK))
	_theme = AudioStreamPlayer.new()
	_theme.bus = &"Music"
	_theme.stream = _theme_mix
	# The web build plays samples by default, which cannot be layered.
	_theme.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_theme)
	_mix_theme()


func _update_theme(delta: float) -> void:
	_theme_level = move_toward(_theme_level, 1.0 if _theme_on else 0.0, delta / THEME_FADE)
	_threat_hold = ATTACK_HOLD if _threat else maxf(0.0, _threat_hold - delta)
	var attacking := _theme_on and _threat_hold > 0.0
	_attack_level = move_toward(_attack_level, 1.0 if attacking else 0.0,
		delta / (ATTACK_RISE if attacking else ATTACK_FALL))
	_mix_theme()
	if _theme_level <= 0.0 and not _theme_on and _theme.playing:
		_theme.stop()


func _mix_theme() -> void:
	_theme.volume_db = THEME_DB + linear_to_db(maxf(_theme_level, 0.0001))
	_theme_mix.set_sync_stream_volume(1, ATTACK_DB + linear_to_db(maxf(_attack_level, 0.0001)))
	_music.stream_paused = _theme_level >= 1.0


func _build_pluck(freq: float) -> AudioStreamWAV:
	var dur := 1.0
	var samples := int(dur * RATE)
	var buf := PackedFloat32Array()
	buf.resize(samples)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / RATE
		phase += TAU * freq / RATE
		var s := sin(phase)
		var env := minf(1.0, t / 0.01) * pow(0.0001, t / 0.9)
		buf[i] = s * env * 0.05
	return _to_stream(buf, RATE)


# --------------------------------------------------------------------------
# SFX synthesis
# --------------------------------------------------------------------------

func _build_sfx(name: String) -> AudioStreamWAV:
	var rate := RATE
	var dur := 0.3
	match name:
		"bite": dur = 0.1
		"biteHit": dur = 0.14
		"kill": dur = 0.22
		"crit": dur = 0.2
		"hurt": dur = 0.25
		"gather": dur = 0.2
		"pickup": dur = 0.16
		"build": dur = 0.25
		"upgrade": dur = 0.4
		"dash": dur = 0.2
		"bark": dur = 0.3
		"arrow": dur = 0.08
		"fire": dur = 0.18
		"explode": dur = 0.3
		"wave": dur = 1.05
		"dawn": dur = 0.9
		"lose": dur = 1.4
		"ui": dur = 0.07
		"error": dur = 0.14
		"boss": dur = 1.3
		"cricket": dur = 0.3
		_: return null

	var buf := PackedFloat32Array()
	buf.resize(int((dur + 0.05) * rate))

	match name:
		"bite":
			_mix_noise(buf, rate, 0.08, 0.09, 1800, "bandpass")
			_mix_tone(buf, rate, 220, 0.06, "square", 0.05, 120)
		"biteHit":
			_mix_noise(buf, rate, 0.11, 0.13, 900, "bandpass")
			_mix_tone(buf, rate, 150, 0.1, "square", 0.07, 60)
		"kill":
			_mix_noise(buf, rate, 0.18, 0.13, 420, "bandpass")
			_mix_tone(buf, rate, 340, 0.16, "square", 0.05, 70, 0.02)
		"crit":
			_mix_tone(buf, rate, 880, 0.09, "square", 0.06, 1320)
			_mix_tone(buf, rate, 1320, 0.12, "square", 0.04, 1760, 0.05)
		"hurt":
			_mix_tone(buf, rate, 190, 0.22, "sawtooth", 0.09, 70)
			_mix_noise(buf, rate, 0.15, 0.08, 500, "lowpass")
		"gather":
			_mix_tone(buf, rate, 520, 0.08, "triangle", 0.09)
			_mix_tone(buf, rate, 780, 0.1, "triangle", 0.07, 0.0, 0.06)
		"pickup":
			_mix_tone(buf, rate, 660, 0.07, "square", 0.05)
			_mix_tone(buf, rate, 990, 0.09, "square", 0.04, 0.0, 0.05)
		"build":
			_mix_tone(buf, rate, 110, 0.16, "square", 0.08, 80)
			_mix_noise(buf, rate, 0.12, 0.08, 700, "bandpass")
			_mix_tone(buf, rate, 660, 0.12, "triangle", 0.06, 0.0, 0.1)
		"upgrade":
			var notes := [523.0, 659.0, 784.0, 1046.0]
			for i in range(notes.size()):
				_mix_tone(buf, rate, notes[i], 0.16, "triangle", 0.06, 0.0, i * 0.06)
		"dash":
			_mix_noise(buf, rate, 0.18, 0.1, 1500, "highpass")
			_mix_tone(buf, rate, 320, 0.14, "sine", 0.04, 620)
		"bark":
			_mix_tone(buf, rate, 220, 0.13, "sawtooth", 0.1, 110)
			_mix_tone(buf, rate, 180, 0.18, "square", 0.08, 70, 0.09)
			_mix_noise(buf, rate, 0.14, 0.1, 600, "lowpass")
		"arrow":
			_mix_noise(buf, rate, 0.06, 0.045, 2400, "highpass")
		"fire":
			_mix_noise(buf, rate, 0.16, 0.07, 800, "lowpass")
		"explode":
			_mix_noise(buf, rate, 0.28, 0.14, 420, "lowpass")
			_mix_tone(buf, rate, 90, 0.24, "sine", 0.1, 40)
		"wave":
			_mix_tone(buf, rate, 98, 0.7, "sawtooth", 0.08, 84)
			_mix_tone(buf, rate, 147, 0.8, "sawtooth", 0.05, 110, 0.22)
			_mix_noise(buf, rate, 0.7, 0.03, 300, "lowpass")
		"dawn":
			var dawn_notes := [392.0, 523.0, 659.0, 784.0, 1046.0]
			for i in range(dawn_notes.size()):
				_mix_tone(buf, rate, dawn_notes[i], 0.5, "triangle", 0.06, 0.0, i * 0.12)
		"lose":
			var lose_notes := [392.0, 330.0, 262.0, 196.0, 131.0]
			for i in range(lose_notes.size()):
				_mix_tone(buf, rate, lose_notes[i], 0.5, "sawtooth", 0.055, 0.0, i * 0.16)
		"ui":
			_mix_tone(buf, rate, 600, 0.05, "square", 0.04)
		"error":
			_mix_tone(buf, rate, 160, 0.12, "square", 0.05, 120)
		"boss":
			_mix_tone(buf, rate, 70, 1.2, "sawtooth", 0.09, 55)
			_mix_noise(buf, rate, 1.0, 0.05, 200, "lowpass")
		"cricket":
			var base := 3200.0 + randf() * 900.0
			for i in range(3):
				_mix_tone(buf, rate, base, 0.045, "sine", 0.012, base * 0.94, i * 0.075)

	return _to_stream(buf, rate)


func _osc(type: String, phase: float) -> float:
	match type:
		"square":
			return 1.0 if sin(phase) >= 0.0 else -1.0
		"sawtooth":
			return 2.0 * (phase / TAU - floor(phase / TAU + 0.5))
		"triangle":
			return 4.0 * absf(phase / TAU - floor(phase / TAU + 0.5)) - 1.0
		_:
			return sin(phase)


func _mix_tone(buf: PackedFloat32Array, rate: int, freq: float, dur: float, type: String,
		vol: float, slide_to: float = 0.0, when: float = 0.0) -> void:
	var start := int(when * rate)
	var n := int(dur * rate)
	var phase := 0.0
	for i in range(n):
		var idx := start + i
		if idx >= buf.size():
			break
		var t := float(i) / rate
		var f := freq
		if slide_to > 0.0:
			f = freq * pow(slide_to / freq, t / dur)
		phase += TAU * f / rate
		var env := minf(1.0, t / 0.008) * pow(0.0001, t / dur)
		buf[idx] += _osc(type, phase) * env * vol


func _mix_noise(buf: PackedFloat32Array, rate: int, dur: float, vol: float, freq: float,
		filter: String, when: float = 0.0) -> void:
	var start := int(when * rate)
	var n := int(dur * rate)
	var a := clampf(TAU * freq / rate, 0.0, 1.0)
	var lp := 0.0
	var lp2 := 0.0
	for i in range(n):
		var idx := start + i
		if idx >= buf.size():
			break
		var t := float(i) / rate
		var x := randf() * 2.0 - 1.0
		lp += a * (x - lp)
		var y: float
		match filter:
			"lowpass":
				y = lp
			"highpass":
				y = x - lp
			"bandpass":
				lp2 += clampf(a * 2.2, 0.0, 1.0) * (x - lp2)
				y = lp2 - lp
			_:
				y = x
		buf[idx] += y * pow(0.0001, t / dur) * vol


func _to_stream(buf: PackedFloat32Array, rate: int, looped: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in range(buf.size()):
		var v := clampi(int(round(buf[i] * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = buf.size()
	return stream
