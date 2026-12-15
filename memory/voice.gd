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
var music := preload("res://scripts/music.gd").new()
var fx: Array[AudioStreamPlayer] = []
var bed := {}
var ambience := ""
var quiet := false
var muted := false

func _ready():
	add_child(music)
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
	if not ResourceLoader.exists(path):
		music.cue(id)
		return
	for p in fx:
		if not p.playing:
			p.stream = load(path)
			p.volume_db = gain
			p.play()
			return

func hold(paused: bool):
	for s in fx + bed.values() + [voice]:
		s.stream_paused = paused
	music._music.stream_paused = paused

func toggle():
	muted = not muted
	AudioServer.set_bus_mute(0,muted)

func tick(dt: float):
	left = maxf(left-dt,0)
	if left<=0 and not voice.playing:
		subtitle = ""
		if queue:
			var id: String = queue.pop_front()
			subtitle = CUES[id][1]
			left = CUES[id][2]
			var path: String = "res://audio/voice/ru/"+id+".ogg"
			if ResourceLoader.exists(path):
				voice.stream = load(path)
				voice.play()
	var lower := subtitle!="" or ambience in ["arena","hall"]
	if quiet != lower:
		quiet = lower
		music.set_quiet(quiet)
	for id in bed:
		var p: AudioStreamPlayer = bed[id]
		var vol := (0.29 if voice.playing else 0.58) if id==ambience else 0.0
		p.volume_linear = move_toward(p.volume_linear,vol,dt*0.33)
		if vol>0 and not p.playing:
			p.play()
		if vol==0 and p.volume_linear<0.0001:
			p.stop()

func reset():
	voice.stop()
	queue.clear()
	left = 0
	subtitle = ""
	for p in fx:
		p.stop()
	hold(false)

