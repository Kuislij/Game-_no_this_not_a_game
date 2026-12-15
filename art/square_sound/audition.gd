extends SceneTree
# Diagnostic for a separate, disposable project. See docs/SQUARE_SOUND.md.
const Street := preload("res://memory/opera/square_sound/square.gd")
var square := Street.new()
var dry := AudioEffectCapture.new()
var both := AudioEffectCapture.new()
var failed := false

func _initialize():
	run.call_deferred()

func bed(name: String, gain: float, loop := true) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	root.add_child(player)
	player.stream = load("res://audio/" + name + ".ogg")
	player.stream.loop = loop
	player.volume_linear = gain
	player.play()
	return player

func save_tap(stream: AudioEffectCapture, name: String):
	var buf := stream.get_buffer(stream.get_frames_available())
	print(name, " frames ",buf.size()," lost ",stream.get_discarded_frames())
	if buf.size() < AudioServer.get_mix_rate() * 14 or stream.get_discarded_frames()>0:
		failed = true
	else:
		var peak := 0.
		var sum_sq := 0.
		var hold_peak := 0.
		var start_hold := int(AudioServer.get_mix_rate() * 5.2)
		var end_hold := int(AudioServer.get_mix_rate() * 5.8)
		for i in buf.size():
			var x := maxf(absf(buf[i].x), absf(buf[i].y))
			peak = maxf(peak, x)
			sum_sq += buf[i].length_squared()
			if i > start_hold and i < end_hold:
				hold_peak = maxf(hold_peak, x)
		var rms := linear_to_db(sqrt(sum_sq / buf.size() / 2.))
		print("%s RMS %.2f dBFS, peak %.2f dBFS, paused peak %.2f dBFS" % [name, rms, linear_to_db(peak), linear_to_db(maxf(hold_peak,1.e-8))])
		if rms < -60. or peak > .94 or hold_peak > .0001:
			failed = true
	var file := FileAccess.open("res://"+name+".f32",FileAccess.WRITE)
	file.store_buffer(buf.to_byte_array())
	file.close()

func run():
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.current = true
	root.add_child(square)
	if not square._wind:
		printerr("Requires a display. Use --audio-driver Dummy with a window.")
		quit(1)
		return
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"SquareTest")
	for p in square.get_children():
		p.bus = "SquareTest"
	dry.buffer_length = 22.
	both.buffer_length = 22.
	AudioServer.add_bus_effect(bus,dry)
	AudioServer.add_bus_effect(0,both)
	print("Capture rate ", AudioServer.get_mix_rate())
	var score := bed("winter",.46)
	var wind := bed("wind",.58)
	var winter_paw := bed("step",.50,false)
	var pause := false
	var previous := 0.
	var boots := .87
	var group := .98
	var queue := .42
	var fabric := false
	var saved_time := 0.
	while previous < 18.:
		await process_frame
		var t := dry.get_frames_available() / float(AudioServer.get_mix_rate())
		var dt := t - previous
		previous = t
		var off := t>5. and t<6.
		if off!=pause:
			if off:
				saved_time = square._crowd.get_playback_position()
			else:
				var error := absf(saved_time - square._crowd.get_playback_position())
				print("Pause drift ",error)
				if error>.12:
					failed = true
			pause=off
			square.hold(pause)
			for p in [score, wind, winter_paw]:
				p.stream_paused = pause
		var wide := t<4.
		var curtain := t>=15.
		var speaking := t>8. and t<10.
		var phase := "wide" if wide else ("curtain" if curtain else "climb")
		if t>=16.8:
			phase = "show"
		score.volume_linear = .18 if speaking else .46
		wind.volume_linear = .29 if speaking else .58
		var p := smoothstep(4.,14.,t)
		var cat := Vector3(22.65, smoothstep(9.,12.,t)*3.38, 15.0 - 24.5*p)
		var eye := Vector3(9.86,3.55,28.5).lerp(cat+Vector3(0,.8,1.53),smoothstep(.93,4.0,t))
		camera.look_at_from_position(eye,Vector3(1.,9.,0.) if t<3. else cat+Vector3.FORWARD)
		var gust := (.5+.5*sin(t*1.41))
		square.tick(dt, eye, cat, phase, gust, speaking)
		if t>7.5 and t<7.9:
			AudioServer.set_bus_mute(0,true)
			if not AudioServer.is_bus_mute(0):
				failed=true
		else:
			AudioServer.set_bus_mute(0,false)
		if not pause and (t>boots or curtain):
			boots = t+.49
			square.step(Vector3(21.3,.01,5.3+1.77*sin(t)))
			if t>4. and t<9.5:
				winter_paw.play()
		if t > group:
			group = t+.372
			square.step(Vector3(25.1-t*.53,.01,9.5))
		if t > queue:
			queue = t+.195
			square.step(Vector3(16.1-t*.28,.01,11.23))
		if curtain and not fabric:
			fabric=true
			bed("fabric",1.,false)
	if square._running or square._wind.playing:
		failed=true
	save_tap(dry,"square")
	save_tap(both,"combined")
	for p in root.get_children():
		if p is AudioStreamPlayer:
			p.stop()
	for p in square.get_children():
		p.bus = "Master"
	await create_timer(.14).timeout
	AudioServer.remove_bus_effect(0,0)
	AudioServer.remove_bus(bus)
	await create_timer(.35).timeout
	print("Street mixer ", "FAILED" if failed else "OK")
	quit(1 if failed else 0)
