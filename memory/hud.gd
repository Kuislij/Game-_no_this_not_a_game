extends Control
const INK := Color("16222a")
const PAPER := Color("f9f6ec")
const GOLD := Color("ffcb89")
const GLASS := Color("14202ad5")
const FACE := preload("res://memory/fonts/GolosText.ttf")
const SERIF := preload("res://memory/fonts/CormorantGaramond.ttf")
const FULL := Rect2(0,0,1280,720)
const INFO := [
	["2001","Парк кованых фигур","В мастерской Виктора Бурдука кота выковали в одной плоскости. Сквозь его силуэт видна вся аллея."],
	["12 апреля 1941 года","Донбасс Опера","В этот день в новом здании открыли сезон. Первой прозвучала опера Михаила Глинки „Иван Сусанин“."],
	["Память о победе","Донбасс Арена","20 мая 2009 года в Стамбуле „Шахтёр“ победил „Вердер“ со счётом 2:1 и выиграл Кубок УЕФА."]
]
var g
var buttons := {}
var shade := GradientTexture2D.new()

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color("101c25f5"),Color("14202acd"),Color("14202a00")])
	shade.gradient.offsets = PackedFloat32Array([0.0,0.44,1.0])

func hit(at: Vector2) -> String:
	for id in buttons:
		if buttons[id].has_point(at):
			return id
	return ""

func line(s:String,x:float,y:float,size:int,c:=PAPER,w:=-1,center:=false,font:Font=FACE):
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,size,c)

func btn(id:String,s:String,r:Rect2,main:=false):
	buttons[id] = r
	var hot := r.has_point(get_local_mouse_position())
	draw_rect(r,(GOLD if hot else PAPER) if main else (Color("425461") if hot else GLASS))
	line(s,r.position.x,r.get_center().y+6,18,INK if main else PAPER,int(r.size.x),true)

func _draw():
	buttons.clear()
	if not g or g.saving:
		return
	match g.phase:
		"menu":
			draw_texture_rect(shade,Rect2(0,0,850,720),false)
			line("Д О Н Е Ц К    /    З И М А",82,119,15,GOLD)
			line("Муршрут",74,250,104,PAPER,-1,false,SERIF)
			line("Два кадра до рассвета",82,303,36,PAPER,-1,false,SERIF)
			draw_line(Vector2(82,357),Vector2(388,357),Color("ffffff60"),1)
			btn("start","Память города     ↵",Rect2(82,410,306,54),true)
			btn("classic","Три открытки",Rect2(82,474,306,51))
			btn("exit","Выйти",Rect2(82,535,306,51))
			line("Enter    начать         F11    полный экран",82,654,15)
		"end":
			draw_rect(Rect2(0,0,1280,111),GLASS)
			line("Муршрут   ·   Конец демоверсии",0,72,48,PAPER,1280,true,SERIF)
			btn("album","Посмотреть снимки",Rect2(277,610,250,55),true)
			btn("start","Пройти ещё раз",Rect2(536,610,250,55))
			btn("menu","В меню",Rect2(795,610,198,55))
		"iron":
			if g.t>1.8: prompt("E     Разбудить кота")
		"park","back","climb","row":
			_walk()
		"still","victory":
			if g.finder:
				for x in [-1,1]:
					for y in [-1,1]:
						var p := Vector2(640+x*565,360+y*291)
						draw_polyline(PackedVector2Array([p-Vector2(32*x,0),p,p-Vector2(0,32*y)]),PAPER,1.5,true)
				prompt("ЛКМ    Снять      ·      ПКМ    Отложить камеру")
			else:
				prompt("Мышь    Выбрать ракурс      ·      ПКМ    Видоискатель")
	if g.phase in ["park","back","climb","row"] and g.player.jump<0:
		_film()
	if g.card_left>0 and not g.finder and g.player.jump<0:
		_card(g.card,Rect2(36,468,386,163))
	if g.sound.subtitle!="" and not g.finder and g.phase!="menu":
		draw_rect(Rect2(448,531,795,75),GLASS)
		draw_multiline_string(FACE,Vector2(470,561),g.sound.subtitle,HORIZONTAL_ALIGNMENT_LEFT,751,19,2,PAPER)
	_transition()
	if g.overlay!="":
		buttons.clear()
		_panel()
	if DisplayServer.get_name()!="headless" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW if hit(get_local_mouse_position())=="" else Input.CURSOR_POINTING_HAND)

func prompt(s:String):
	var width := FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+46
	draw_rect(Rect2(640-width/2,648,width,43),GLASS)
	line(s,0,676,17,PAPER,1280,true)

func _film():
	draw_rect(Rect2(1096,28,150,62),GLASS)
	for i in 2:
		var r := Rect2(1106+69*i,42,60,34)
		if i<g.shots.size() and g.shots[i]:
			draw_texture_rect(g.shots[i],r,false)
		else:
			draw_rect(r,Color("ffffff7e"),false)
			line("0"+str(i+1),r.position.x,64,14,PAPER,60,true)
	for j in 17:
		for y in [33,81]:
			draw_rect(Rect2(1107+8*j,y,4,3),Color("fff9e766"))

func _card(id:int,r:Rect2):
	draw_rect(r,GLASS)
	var p := r.position
	draw_line(p,p+Vector2(0,r.size.y),GOLD,2)
	line(INFO[id][0],p.x+21,p.y+28,15,GOLD)
	line(INFO[id][1],p.x+20,p.y+66,33,PAPER,-1,false,SERIF)
	draw_multiline_string(FACE,p+Vector2(21,95),INFO[id][2],HORIZONTAL_ALIGNMENT_LEFT,r.size.x-39,16,3,PAPER)

func _walk():
	if g.player.jump>=0:
		return
	var cam: Camera3D = g.player.view
	var loc: Vector3 = g.goal+Vector3.UP*(0.14 if g.phase in ["row","climb"] else 1.05)
	var diff: Vector3 = loc-cam.global_position
	var mark := cam.unproject_position(loc) if not cam.is_position_behind(loc) else Vector2(1250 if cam.global_basis.x.dot(diff)>0 else 30,360)
	mark = mark.clamp(Vector2(44,100),Vector2(1236,495))
	draw_circle(mark,11,GLASS,true,-1,true)
	draw_arc(mark,10,0,TAU,32,GOLD,1.5,true)
	draw_circle(mark,3,PAPER,true,-1,true)
	if g.jump_ok:
		prompt("Пробел    Прыгнуть")
	elif g.near:
		prompt({"park":"E    Коснуться смычка","back":"E    Коснуться кубка","climb":"E    Отодвинуть занавеску"}[g.phase])
	elif g.phase=="park" and g.t<8:
		prompt("WASD    Идти     ·     Мышь    Осмотреться     ·     Shift    Бежать     ·     F    Мяукнуть")
	else:
		var tip := "Идите к «Скрипачке»"
		if g.phase=="climb":
			tip = "Пройдите по карнизу к окну" if g.step==g.place.steps.size() else ("Подойдите к скамье у боковой стены" if g.step==0 else "Посмотрите на следующую опору")
		elif g.phase=="back":
			tip = "Найдите кованый Кубок УЕФА"
		elif g.phase=="row":
			tip = "Пройдите вдоль ряда к свободному креслу"
		prompt(tip)

func _panel():
	match g.overlay:
		"pause":
			draw_rect(Rect2(65,70,509,580),GLASS)
			line("Пауза",104,148,58,PAPER,-1,false,SERIF)
			line("Чувствительность",106,228,18)
			line("Тряска камеры",106,293,18)
			for i in 2:
				var y := 202+65*i
				btn(["less","down"][i],"−",Rect2(326,y,40,40))
				btn(["more","up"][i],"+",Rect2(489,y,40,40))
				line("%d %%"%roundi(g.sensitive/0.00006 if i==0 else g.player.shake*100),367,y+26,17,GOLD,121,true)
			btn("sound","Звук выключен" if g.sound.muted else "Звук включён",Rect2(105,348,425,48))
			btn("back","Продолжить",Rect2(105,439,425,48),true)
			btn("menu","В меню",Rect2(105,498,425,48))
			line("Tab    Блокнот       M    Звук       F11    На весь экран",105,602,15)
		"notes":
			draw_rect(Rect2(38,181,1204,358),GLASS)
			line("Блокнот",62,249,50,PAPER,-1,false,SERIF)
			for id in g.notes:
				_card(id,Rect2(60+id*392,283,375,184))
			if not g.notes:
				line("Здесь останутся воспоминания о встречах.",65,352,21)
			btn("back","Вернуться",Rect2(520,505,240,54),true)
		"album":
			draw_rect(FULL,Color("0d171cf8"))
			if g.shots[g.inspected]:
				draw_texture_rect(g.shots[g.inspected],Rect2(132,41,1016,571.5),false)
			btn("switch","Следующий снимок",Rect2(640,642,245,48),true)
			btn("back","Вернуться",Rect2(895,642,245,48))
			line(INFO[1+g.inspected][1],131,677,36,PAPER,-1,false,SERIF)

func _transition():
	var a := 0.0
	if g.phase in g.CUTS:
		var duration: float = g.LENGTH[g.phase]
		a = smoothstep(duration-1.05,duration,g.t)
		if g.phase in ["flash","paper"]:
			a = maxf(a,1-smoothstep(0,0.75,g.t))
	elif g.phase in ["show","back","wide","row","dawn"]:
		a = 1-smoothstep(0,0.85,g.t)
	if a>0:
		draw_rect(FULL,Color(0.99,0.985,0.96,a))
	if g.phase=="dawn":
		draw_rect(FULL,Color(1,0.97,0.86,maxf(0,1-absf(g.t-5.7)*1.5)))
