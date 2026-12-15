extends Node
## Winter music box and sound effects. All samples are synthesized locally.

const HZ := 22050
const EIGHTH := 8820 # 6/8, dotted quarter = 50 BPM
# Each bar contains three harp pitches followed by six music-box steps (MIDI).
const SCORE := [
	[50, 57, 66,  78,  0, 81, 76,  0, 74],
	[43, 50, 59,  71,  0, 74, 78,  0,  0],
	[52, 59, 67,  79,  0, 83, 78,  0, 76],
	[45, 52, 61,  74,  0, 73, 71,  0, 69],
	[47, 54, 57,  74,  0,  0, 78, 81, 78],
	[45, 54, 61,  76,  0, 73, 69,  0,  0],
	[43, 50, 59,  71, 76, 79, 81,  0, 76],
	[45, 52, 61,  73,  0,  0,  0,  0, 76],
	[50, 57, 66,  78,  0, 81, 76,  0, 74],
	[43, 50, 59,  71,  0, 69, 71, 74, 78],
	[52, 59, 67,  79,  0, 83, 81,  0, 78],
	[45, 52, 55,  76,  0,  0,  0, 73, 76],
	[47, 54, 62,  78,  0, 76, 74,  0,  0],
	[43, 50, 59,  71,  0, 74, 78,  0, 76],
	[45, 52, 61,  76,  0, 69, 73,  0, 76],
	[50, 57, 66,  74,  0,  0,  0,  0, 69],
]

var _music := AudioStreamPlayer.new()
var _effects: Array[AudioStreamPlayer] = []
var _sounds := {}
var _queued: Array[String] = []
var _muted := false
var _thread := Thread.new()
var _step := 0
var _fade: Tween


func _ready() -> void:
	add_child(_music)
	for i in 6:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_effects.append(player)
	if not OS.has_feature("threads") or _thread.start(_render) != OK:
		_render()


func _render() -> void:
	# Hand off short cues first, before rendering the longer background track.
	var clips := {
		"start": _chime([69, 74, 78], 0.10),
		"pick": _chime([81, 86], 0.07),
		"success": _chime([74, 78, 81, 86], 0.10),
		"error": _chime([64, 59], 0.13),
		"finish": _chime([74, 78, 81, 83, 81, 86, 90], 0.14),
		"note0": _chime([74], 0.0), # D5
		"note1": _chime([78], 0.0), # F#5
		"note2": _chime([81], 0.0), # A5
		"photo": _foley(true),
		"step": _foley(false),
	}
	_load_clips.call_deferred(clips)
	_play_music.call_deferred(_compose())


func _load_clips(clips: Dictionary) -> void:
	_sounds = clips
	for id in _queued:
		cue(id)
	_queued.clear()


func _exit_tree() -> void:
	if _thread.is_started():
		_thread.wait_to_finish()


func _play_music(track: AudioStreamWAV) -> void:
	if _thread.is_started():
		_thread.wait_to_finish()
	if DisplayServer.get_name() == "headless":
		return
	_music.stream = track
	_music.play()
	_music.stream_paused = _muted


func set_muted(value: bool) -> void:
	_muted = value
	if _music.stream:
		_music.stream_paused = value
	if value:
		_queued.clear()
		for player in _effects:
			player.stop()


func set_quiet(quiet: bool) -> void:
	var target := -14.0 if quiet else 0.0
	if _fade:
		_fade.kill()
	if not _music.playing or _muted:
		_music.volume_db = target
		return
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", target, 0.16)


func cue(id: String) -> void:
	if _muted:
		return
	if _sounds.is_empty():
		if id != "step":
			_queued.append(id)
		return
	if not _sounds.has(id):
		return
	# Keep footsteps on their own voice so that a step never interrupts a chime.
	var player := _effects[0]
	if id == "step":
		_step = (_step + 1) % 4
		player.pitch_scale = [0.92, 1.04, 0.96, 1.10][_step]
	else:
		for i in range(1, _effects.size()):
			player = _effects[i]
			if not player.playing:
				break
	player.stream = _sounds[id]
	player.play()


static func _wav(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = HZ
	wav.data = bytes
	if loop:
		wav.loop_end = samples.size()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return wav


static func _note(midi: int, bell: bool, length: float) -> PackedFloat32Array:
	var data := PackedFloat32Array()
	data.resize(int(length * HZ))
	var freq := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var attack := 0.005 if bell else 0.028
	for i in data.size():
		var t := float(i) / HZ
		var phase := TAU * freq * t
		var env := minf(1.0, t / attack) * exp(-5.6 * t / length)
		var sound := sin(phase)
		if bell:
			sound += 0.29 * sin(phase * 2.003) + 0.19 * sin(phase * 5.42) * exp(-10.0 * t)
		else:
			sound += 0.24 * sin(phase * 1.005) + 0.28 * sin(phase * 2.0)
		data[i] = sound * env * minf(1.0, (length - t) * 50.0)
	return data


static func _mix(track: PackedFloat32Array, note: PackedFloat32Array, start: int, gain: float) -> void:
	# Tails at the end of the last bar naturally ring into the first.
	var size := track.size()
	for i in note.size():
		track[(start + i) % size] += note[i] * gain


static func _compose() -> AudioStreamWAV:
	var track := PackedFloat32Array()
	track.resize(SCORE.size() * EIGHTH * 6)
	var instruments := [{}, {}]
	for bar in SCORE.size():
		var pitches: Array = SCORE[bar]
		var start := bar * EIGHTH * 6
		for i in pitches.size():
			var midi: int = pitches[i]
			if midi == 0:
				continue
			var notes: Dictionary = instruments[int(i >= 3)]
			if not notes.has(midi):
				notes[midi] = _note(midi, i >= 3, 1.9 if i >= 3 else 2.6)
			if i < 3:
				_mix(track, notes[midi], start + i * EIGHTH, [0.11, 0.057, 0.055][i])
				if i == 1 and bar % 4 != 3:
					_mix(track, notes[midi], start + 4 * EIGHTH, 0.043)
			else:
				var when := start + (i - 3) * EIGHTH
				var gain := 0.094 if i % 3 == 0 else 0.071
				_mix(track, notes[midi], when, gain)
				_mix(track, notes[midi], when + int(0.27 * HZ), 0.10 * gain)
	return _wav(track, true)


static func _chime(pitches: Array, interval: float) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(int(HZ * (interval * (pitches.size() - 1) + 0.81)))
	for i in pitches.size():
		_mix(data, _note(pitches[i], true, 0.8), int(i * HZ * interval), 0.215)
	return _wav(data)


static func _foley(shutter: bool) -> AudioStreamWAV:
	var data := PackedFloat32Array()
	data.resize(int(HZ * 0.22))
	var rng := RandomNumberGenerator.new()
	rng.seed = 851
	var low := 0.0
	for i in data.size():
		var t := float(i) / HZ
		var noise := rng.randf_range(-1, 1)
		low += (noise - low) * 0.24
		if shutter:
			var snap := t if t < 0.085 else t - 0.085
			var freq := 620 if t < 0.085 else 390
			data[i] = (noise * 0.30 + sin(TAU * freq * snap) * 0.17) * exp(-110.0 * snap)
		else:
			var level := exp(-24.0 * t) + 0.48 * exp(-52.0 * absf(t - 0.067))
			data[i] = (low * 0.114 + noise * 0.02) * level * minf(1.0, t * 180.0)
	return _wav(data)
