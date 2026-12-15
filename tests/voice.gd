extends SceneTree
# Round-trip using packaged effects as stand-ins. Never write into a player's voice folder.
func _initialize():
	run.call_deferred()

func run():
	var sound=load("res://memory/voice.gd").new()
	root.add_child(sound)
	var path:=ProjectSettings.globalize_path("res://build/test_voice")
	DirAccess.make_dir_recursive_absolute(path)
	var source:=ProjectSettings.globalize_path("res://audio/step.ogg")
	var ogg:=path.path_join("iron_cat.ogg")
	var wav:=path.path_join("violin.wav")
	var demo:=AudioStreamWAV.new()
	demo.format=AudioStreamWAV.FORMAT_8_BITS
	var buf:=PackedByteArray()
	buf.resize(4410)
	demo.data=buf
	demo.mix_rate=44100
	var ok:=demo.save_to_wav(wav)==OK and DirAccess.copy_absolute(source,ogg)==OK
	var a:AudioStream=sound.recording("iron_cat",path)
	var b:AudioStream=sound.recording("violin",path)
	ok=ok and a is AudioStreamOggVorbis and a.get_length()>0 and b is AudioStreamWAV and b.get_length()>.09
	ok=ok and sound.recording("no_such_line",path)==null
	print("External OGG, WAV and unknown cue: ",ok)
	sound.queue_free()
	await process_frame
	await create_timer(.2).timeout
	quit(0 if ok else 1)
