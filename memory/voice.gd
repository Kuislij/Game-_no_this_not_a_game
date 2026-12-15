extends Node

const CUES := {
	"iron_cat": ["Первый шаг", "Утром в парке заметили следы. Странно. Вчера у этого кота были железные лапы.", 6.6],
	"violin": ["У смычка", "Тише. Слышишь, как настраивают скрипку?", 4.0],
	"window": ["Подсказка на площади", "Штора шевельнулась. Там, над козырьком.", 4.2],
	"opening": ["Зал замер", "В апреле сорок первого здесь впервые подняли занавес нового театра. В тот вечер давали „Ивана Сусанина“.", 8.6],
	"commentator": ["Свисток из повтора", "Всё! Финальный свисток! Донецкий „Шахтёр“ выигрывает Кубок УЕФА! Два — один!", 7.3],
	"return": ["Снимки у лап", "А утром в парке нашли две фотографии. Обе сняты с высоты кошачьих глаз.", 6.3],
}
var subtitle := ""
var left := 0.0
var queue: Array[String] = []
var voice := AudioStreamPlayer.new()
const Chimes := preload("res://scripts/music.gd")
var foley := {"focus":Chimes._foley(false),"photo":Chimes._foley(true),"start":Chimes._chime([69,74,78],.15)}
var music := AudioStreamPlayer.new()
var finale := false
var fx: Array[AudioStreamPlayer] = []
var bed := {}
var ambience := ""
var muted := false

func _ready():
	add_child(music)
	music.stream = preload("res://audio/winter.ogg")
	music.stream.loop = true
	music.volume_db = -9
	add_child(voice)
	for i in 7:
		var s := AudioStreamPlayer.new()
		add_child(s)
		fx.append(s)
	for id in ["wind","arena","applause","hall"]:
		var path: String = "res://audio/"+id+".ogg"
		if ResourceLoader.exists(path):
			var s := AudioStreamPlayer.new()
			s.stream = load(path)
			s.stream.loop = true
			s.volume_db = -64
			add_child(s)
			bed[id] = s

func say(id: String):
	queue.append(id)

func cue(id: String, gain := 0.0):
	var path: String = "res://audio/"+id+".ogg"
	if not foley.has(id) and not ResourceLoader.exists(path):
		return
	if DisplayServer.get_name()=="headless":
		return
	for p in fx:
		if not p.playing:
			p.stream = foley[id] if foley.has(id) else load(path)
			p.pitch_scale = randf_range(.91,1.08) if id.begins_with("step") or id=="seat" else 1.0
			p.volume_db = gain
			p.set_meta("gain",gain)
			p.set_meta("score",id in ["finish","solo","violin","string"])
			p.play()
			return

func hold(paused: bool):
	for s in fx + bed.values() + [voice]:
		s.stream_paused = paused
	music.stream_paused = paused

func toggle():
	muted = not muted
	AudioServer.set_bus_mute(0,muted)

func recording(id:String, directory:="") -> AudioStream:
	if not CUES.has(id): return null
	# Read only the six named tracks, next to the executable or in the PCK.
	if directory.is_empty() and not OS.has_feature("editor"):
		var install:=OS.get_executable_path().get_base_dir()
		if OS.has_feature("macos") and install.ends_with("/Contents/MacOS"):
			install=install.get_base_dir().get_base_dir().get_base_dir()
		directory=install.path_join("audio/voice/ru")
	if not directory.is_empty():
		for ext in [".ogg",".wav"]:
			var file:String=directory.path_join(id+ext)
			if not FileAccess.file_exists(file): continue
			var stream:AudioStream
			if ext==".ogg":
				stream=AudioStreamOggVorbis.load_from_file(file)
			else:
				stream=AudioStreamWAV.load_from_file(file)
			if stream:
				if stream is AudioStreamOggVorbis: stream.loop=false
				if stream is AudioStreamWAV: stream.loop_mode=AudioStreamWAV.LOOP_DISABLED
				return stream
			push_warning("Невозможно прочитать запись "+file)
	var path:String="res://audio/voice/ru/"+id+".ogg"
	if ResourceLoader.exists(path):
		var embedded:AudioStreamOggVorbis=load(path)
		embedded.loop=false
		return embedded
	return null

func tick(dt: float):
	left = maxf(left-dt,0)
	if left<=0 and not voice.playing:
		subtitle = ""
		if queue:
			var id: String = queue.pop_front()
			subtitle = CUES[id][1]
			left = CUES[id][2]
			var stream:=recording(id)
			if stream:
				voice.stream=stream
				left=maxf(left,stream.get_length()+.34)
				voice.play()
	if DisplayServer.get_name()=="headless":
		return
	var score := 0.0 if ambience in ["arena","hall"] or finale else (0.18 if subtitle!="" else 0.46)
	music.volume_linear = move_toward(music.volume_linear,score,dt*.57)
	for channel in fx:
		if channel.playing and channel.get_meta("score",false):
			var db:float = channel.get_meta("gain",0.0)
			channel.volume_db = move_toward(channel.volume_db,db-(7.0 if voice.playing else 0.0),dt*36)
	for id in bed:
		var p: AudioStreamPlayer = bed[id]
		var vol := (0.29 if voice.playing else 0.58) if id==ambience else 0.0
		p.volume_linear = move_toward(p.volume_linear,vol,dt*0.33)
		if vol>0 and not p.playing:
			p.play()
		if vol==0 and p.volume_linear<0.0001:
			p.stop()

func reset():
	finale = false
	if not music.playing and DisplayServer.get_name()!="headless":
		music.play()
	voice.stop()
	queue.clear()
	left = 0
	subtitle = ""
	for p in fx:
		p.stop()
	hold(false)
