extends Node
## A small, diegetic mix for the square outside the opera house.
## Parent with the exterior, tick from the director and call hold() on overlays.
const CROWD := preload("res://memory/opera/square_sound/foyer.ogg")
const STRINGS := preload("res://memory/opera/square_sound/tuning.ogg")
const WIND := preload("res://memory/opera/square_sound/draft.ogg")
const BOOTS := [
	preload("res://memory/opera/square_sound/boot1.ogg"),
	preload("res://memory/opera/square_sound/boot2.ogg"),
	preload("res://memory/opera/square_sound/boot3.ogg"),
	preload("res://memory/opera/square_sound/boot4.ogg"),
	preload("res://memory/opera/square_sound/boot5.ogg"),
	preload("res://memory/opera/square_sound/boot6.ogg")
]
const DOORS := Vector3(1.7, 2.34, 3.86)
const GROUP := Vector3(22.84, 1.53, 9.84)
const WINDOW := Vector3(21.86, 4.65, -9.60)

var _crowd: AudioStreamPlayer3D
var _group: AudioStreamPlayer3D
var _beds: Array[Node] = []
var _strings: AudioStreamPlayer3D
var _wind: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer3D] = []
var _paused := false
var _running := false
var _curtain := false
var _fade := 0.0
var _duck := 1.0
var _air := 0.0
var _listener := Vector3.ZERO
var _cooldown := Vector3.ZERO
var _last := -1
var _rng := RandomNumberGenerator.new()

func _space(at: Vector3, width: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	add_child(p)
	p.global_position = at
	# Gain follows the camera and cat together during the descending shot.
	# Leave only panning to the 3D mixer. No custom bus bypasses Master.
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.attenuation_filter_db = 0.0
	p.panning_strength = width
	p.volume_db = -80.
	return p

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_rng.seed = 12041941
	_crowd = _space(DOORS, .44)
	_crowd.stream = CROWD
	# A second group chatters by the bench. Offset the loop and pitch to keep
	# individual syllables from arriving at both sides at the same time.
	_group = _space(GROUP, .29)
	_group.stream = CROWD
	_group.pitch_scale = .962
	_strings = _space(WINDOW, .64)
	_strings.stream = STRINGS
	_wind = AudioStreamPlayer.new()
	add_child(_wind)
	_wind.volume_db = -80.
	_wind.stream = WIND
	_beds.assign([_crowd, _group, _strings, _wind])
	for p in _beds:
		p.stream.loop = true
	for i in 6:
		_pool.append(_space(Vector3.ZERO, .74))

func hold(paused: bool) -> void:
	_paused = paused
	if not _wind:
		return
	for p in _beds:
		p.stream_paused = paused
	for p in _pool:
		p.stream_paused = paused

func tick(dt: float, eye: Vector3, cat: Vector3, phase: String, gust: float, speaking := false) -> void:
	if not _wind or _paused or dt <= 0.:
		return
	if phase not in ["wide", "climb", "curtain"]:
		if _running:
			for p in _beds:
				p.stop()
				p.volume_db = -80.
			for p in _pool:
				p.stop()
		_running = false
		_fade = 0.
		return
	if not _running:
		_running = true
		_air = clampf(gust,0.,1.)
		for p in _beds:
			p.play(12.57 if p == _group else 0.)
	_curtain = phase == "curtain"
	_listener = eye.lerp(cat, .17 if phase == "wide" else .62)
	_cooldown = (_cooldown - Vector3.ONE * dt).max(Vector3.ZERO)
	_fade = move_toward(_fade, 0. if _curtain else 1., dt / (1.45 if _curtain else 1.65))
	_duck = lerpf(_duck, .24 if speaking else 1., 1. - exp(-dt * (18. if speaking else 2.35)))
	_air = lerpf(_air, clampf(gust,0.,1.), 1. - exp(-dt * 3.4))
	var mix := smoothstep(0., 1., _fade) * _duck
	var street := smoothstep(-8., 4., _listener.z)
	var doors := 1. / (1. + _listener.distance_squared_to(DOORS) / 274.)
	var group := 1. / (1. + _listener.distance_squared_to(GROUP) / 85.)
	var window := 1. / (1. + _listener.distance_squared_to(WINDOW) / 34.)
	# Fade voices around the corner and let the tuning violin carry us to the curtain.
	_crowd.volume_linear = maxf(.00001, mix * (.023 + .231 * doors) * (.17 + .83 * street))
	_group.volume_linear = maxf(.00001, mix * .087 * group * street)
	_strings.volume_linear = maxf(.00001, mix * (.007 + .160 * window))
	_wind.volume_linear = maxf(.00001, mix * (.009 + .105 * _air) * (.68 + .32 * street))
	for p in _pool:
		if p.playing:
			p.volume_linear = maxf(.00001, p.get_meta("level",0.) * mix)

func step(at: Vector3, strength := 1.0) -> void:
	# Called by the pedestrians, never by the cat's own footfall signal.
	if not _running or _paused or _curtain or strength <= 0.:
		return
	var distance := at.distance_to(_listener)
	if distance >= 20.:
		return
	# Independent budgets keep footsteps on the far side of the square from
	# masking the onset of a boot crunch a metre from the listener.
	var band := 0 if distance < 4.2 else (1 if distance < 9.5 else 2)
	if _cooldown[band] > 0.:
		return
	for p in _pool:
		if p.playing:
			continue
		var gain := clampf(strength, 0., 1.3) * .236 / (1. + distance * distance / 19.)
		gain *= 1. - smoothstep(12., 20., distance)
		_last = (_last + _rng.randi_range(1, BOOTS.size() - 1)) % BOOTS.size()
		p.global_position = at
		p.stream = BOOTS[_last]
		p.pitch_scale = _rng.randf_range(.915, 1.066)
		p.set_meta("level", gain)
		p.volume_linear = maxf(.00001, gain * _duck * smoothstep(0., 1., _fade))
		p.play()
		_cooldown[band] = Vector3(.138, .249, .428)[band]
		return
