extends Control
## Canvas layout in the logical viewport. Buttons and pointer hit areas share the same rectangles.
const FONT := preload("res://assets/nunito.ttf")
const INK := Color("102541")
const DEEP := Color("0c1e39")
const BLUE := Color("214263")
const SILK := Color("fff7e6")
const GOLD := Color("ffbf55")
const MINT := Color("70ebd5")
const RED := Color("ff736c")
const CLOUD := Color("c2d9ed")
const COVER := Color("091b36db")
const ALL := Rect2(0,0,1280,720)
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
var game
var buttons := {}
var boxes := {}
var flakes := []
var gradient: GradientTexture2D
var mouse := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 108
	for i in 155:
		flakes.append(Vector4(rng.randf()*1280,rng.randf()*720,rng.randf_range(0.9,3.0),rng.randf_range(0.23,0.84)))
	gradient = GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0.0,0.39,0.78,1.0])
	gradient.gradient.colors = PackedColorArray([Color("0a1c37"),Color("0a1c37f9"),Color("0a1c372f"),Color("0a1c3700")])
	gradient.fill_from = Vector2(0,0.5)
	gradient.fill_to = Vector2(1,0.5)


func hit(p: Vector2) -> String:
	for id in buttons:
		if buttons[id].has_point(p):
			return id
	return ""


func _box(r: Rect2, color: Color, radius := 14, line := Color.TRANSPARENT) -> void:
	var key := [color,radius,line]
	if not boxes.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		if line.a > 0.0:
			style.set_border_width_all(2)
			style.border_color = line
		style.corner_detail = 10
		boxes[key] = style
	draw_style_box(boxes[key],r)


func _text(s: String, x: float, y: float, size: int, color := SILK, w := -1.0, align := LEFT) -> void:
	# All y coordinates in this file are text baselines.
	if w > 0:
		while size > 12 and FONT.get_string_size(s,LEFT,-1,size).x > w:
			size -= 1
	draw_string(FONT,Vector2(x,y),s,align,w,size,color)


func _button(id: String, title: String, r: Rect2, primary := false, size := 20, selected := false) -> void:
	buttons[id] = r
	var active: bool = game.overlay == "" or id in ["back","menu","quit"]
	var hot: bool = r.has_point(mouse) and active
	var color := (Color("ffda86") if hot else GOLD) if primary else (Color("30587a") if hot else BLUE)
	_box(r,color,13,GOLD if selected else Color.TRANSPARENT)
	_text(title,r.position.x+9,r.get_center().y+size*0.34,size,INK if primary else SILK,r.size.x-18,CENTER)


func _star(at: Vector2, r: float, col: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.UP.rotated(PI*i/4)*(r if i%2 == 0 else r*0.37))
	draw_colored_polygon(points,col)


func _camera_icon(p: Vector2, s: float, color: Color, lens: Color, ears := false) -> void:
	if ears:
		for sign_x in [-1,1]:
			var q := p + Vector2(0.7*sign_x,-0.46)*s
			draw_colored_polygon(PackedVector2Array([q, q+Vector2(0,-0.67)*s, q+Vector2(-0.74*sign_x,0)*s]), GOLD)
	else:
		_box(Rect2(p+Vector2(-0.38,-0.8)*s,Vector2(0.76,0.44)*s),color,4)
	_box(Rect2(p+Vector2(-1,-0.6)*s,Vector2(2,1.22)*s),color,roundi(s*0.23))
	draw_circle(p,0.5*s,lens,true,-1,true)
	draw_circle(p,0.32*s,MINT,true,-1,true)
	draw_circle(p-Vector2(0.09,0.09)*s,0.1*s,SILK,true,-1,true)
	draw_circle(p+Vector2(-0.72,-0.31)*s,0.087*s,RED,true,-1,true)


func _snow() -> void:
	for f: Vector4 in flakes:
		var t: float = game.clock
		var point := Vector2(fposmod(f.x+sin(t*0.75+f.y)*22+t*6,1280),fposmod(f.y+t*11*f.z,720))
		draw_circle(point,f.z,Color(1.0,1.0,1.0,f.w),true,-1,true)


func _draw() -> void:
	if not game or game.data.is_empty():
		return
	mouse = get_local_mouse_position()
	buttons.clear()
	_snow()
	match game.mode:
		"menu": _menu()
		"roam": _roam()
		"focus": _focus()
		"shot":
			if game.flash > 0:
				draw_rect(ALL,Color(1,0.98,0.92,game.flash/0.42))
		"quiz": _quiz()
		"card": _card(game.stage,false)
		"end": _finish()
	if game.overlay != "":
		buttons.clear()
		_overlay()
	if DisplayServer.get_name() != "headless":
		var pointer := Input.CURSOR_POINTING_HAND if hit(mouse) != "" else Input.CURSOR_ARROW
		if Input.get_current_cursor_shape() != pointer:
			Input.set_default_cursor_shape(pointer)


func _menu() -> void:
	draw_texture_rect(gradient, Rect2(0,0,952,720),false)
	_camera_icon(Vector2(102,106),32,SILK,INK,true)
	_text("З И М Н И Й   Ф О Т О К В Е С Т",157,113,16,MINT)
	_text("Муршрут",68,251,93,SILK)
	_text("Донецк в трёх кадрах",74,306,35,GOLD)
	_text("Помоги коту собрать три открытки.",76,381,23)
	_text("Ищи искры, оживляй город",76,415,23,CLOUD)
	_text("и замечай детали, которые легко",76,447,23,CLOUD)
	_text("пропустить на обычной прогулке.",76,479,23,CLOUD)
	_button("start","Начать прогулку",Rect2(76,526,279,62),true,24)
	_button("help","Как играть",Rect2(372,526,158,62))
	_button("memory","Память города",Rect2(76,657,240,45))
	_text("Enter   начать                F11   полный экран",77,639,17,CLOUD)
	_button("sound","Звук  " + ("выкл" if game.muted else "вкл"),Rect2(1031,28,125,44),false,17)
	_button("quit","Выйти",Rect2(1166,28,90,44),false,17)


func _roam() -> void:
	for trail in game.trails:
		var age: float = game.clock-trail[1]
		draw_circle(game.floor_point(trail[0]), 3.3,Color(0.16,0.38,0.62,clampf(0.54-age*0.135,0,0.54)),true,-1,true)
	if not game.destination.is_empty():
		var marker: Vector2 = game.floor_point(game.destination.back())
		draw_arc(marker,12,0,TAU,30,Color("3781b0"),2,true)
	for i in 3:
		if not game.collected[i]:
			var at: Vector2 = game.floor_point(game.data.spots[i])
			var bob := sin(float(game.clock)*2.5+i)*4
			draw_set_transform(at,0,Vector2(1,0.52))
			draw_circle(Vector2.ZERO,23,Color("253e6959"))
			draw_arc(Vector2.ZERO,26+bob*0.5,0,TAU,40,Color("37639d"),2,true)
			draw_set_transform(Vector2.ZERO)
			var pin := at+Vector2(0,-37+bob)
			draw_line(at,pin,Color("4c6886"),3,true)
			draw_circle(pin,27,Color("ffad3f45"),true,-1,true)
			draw_circle(pin,22,INK,true,-1,true)
			draw_arc(pin,22,0,TAU,48,GOLD,2.7,true)
			_star(pin,15,GOLD)
			_star(pin+Vector2(12,-10),5,SILK)
	var found: int = game.collected.count(true)
	if found == 3:
		var pad: Vector2 = game.floor_point(game.PAD)
		draw_set_transform(pad,0,Vector2(1,0.54))
		draw_circle(Vector2.ZERO,47,Color("41dabf57"))
		draw_arc(Vector2.ZERO,45+sin(float(game.clock)*3)*3,0,TAU,55,Color("088677"),4,true)
		draw_set_transform(Vector2.ZERO)
		var pin := pad + Vector2(0,-47)
		if game.near_pad():
			pin += Vector2(53,-27)
		draw_circle(pin,26,INK,true,-1,true)
		_camera_icon(pin,17,SILK,INK)
	_box(Rect2(24,22,378,88),Color("0c203af6"),17)
	_text("ДОНЕЦК     /     0%d   ИЗ   03" % (game.stage+1),47,54,16,MINT)
	_text(game.data.name,46,89,27,SILK,334)
	_box(Rect2(845,22,275,68),INK,17)
	for i in 3:
		_star(Vector2(879+i*31,56),12,GOLD if i<found else Color("567893"))
	_text("Искры   %d / 3"%found,976,63,18,SILK)
	_button("notes","Tab   Блокнот",Rect2(845,98,173,39),false,16)
	_button("sound","М   " + ("Выкл" if game.muted else "Звук"),Rect2(1027,98,93,39),false,16)
	_button("pause","Пауза  II",Rect2(1130,22,126,68),false,19)
	if game.info_time > 0.0:
		_box(Rect2(171,145,938,51),Color("102541f5"),13)
		_star(Vector2(200,170),11,GOLD)
		_text(game.info,224,178,20,SILK,860,CENTER)
	if found == 3:
		_button("focus","Пробел    •    Открыть камеру" if game.near_pad() else "Иди к значку камеры   →",Rect2(411,634,458,61),true,22)
	else:
		_box(Rect2(241,637,798,58),INK,16)
		_text("Собери три искры",266,674,22,GOLD)
		_text("Иди к ним мышью, стрелками или WASD",506,673,19,SILK,507,RIGHT)


func _frame(at: Vector2, radius: float, color: Color) -> void:
	for sx in [-1,1]:
		for sy in [-1,1]:
			var r := at+Vector2(sx,sy)*radius
			draw_polyline(PackedVector2Array([r-Vector2(sx*22,0),r,r-Vector2(0,sy*22)]),color,4,true)


func _focus() -> void:
	_box(Rect2(25,23,155,48),INK,13)
	_button("leave","Esc   Назад",Rect2(25,23,155,48),false,18)
	_box(Rect2(341,22,598,73),INK,18)
	_text(game.data.task,350,55,27,SILK,580,CENTER)
	var hint: String = game.data.guide
	if game.feedback < 0:
		hint = ["Мимо! Дождись, пока бегунок войдёт в полосу.","Присмотрись к фонтану перед стадионом.","Ещё раз! Смотри на порядок клавиш."][game.stage]
	_text(hint,357,81,18,RED if game.feedback < 0 else CLOUD,566,CENTER)
	if game.stage == 0:
		_box(Rect2(298,560,684,130),INK,18)
		_box(Rect2(344,594,592,14),BLUE,7)
		var x: float = 344+592*game.ZONES[game.count]
		_box(Rect2(x-68,590,136,22),GOLD,8)
		var cursor := Vector2(344+592*game.slider,601)
		draw_circle(cursor,13,DEEP,true,-1,true)
		draw_circle(cursor,9,SILK,true,-1,true)
		_text("Пробел или щелчок   •   Удар",350,657,21,SILK,416)
		for i in 3:
			_star(Vector2(823+i*39,649),14,MINT if i<game.count else Color("547495"))
	elif game.stage == 1:
		var ring: Color = MINT if game.aim.distance_to(game.project(game.Town.BALL)) <= 62 else SILK
		draw_arc(game.aim,54,0,TAU,72,INK,6,true)
		draw_arc(game.aim,54,0,TAU,72,ring,2.5,true)
		_frame(game.aim,64,INK)
		draw_circle(game.aim,5,INK,true,-1,true)
		draw_circle(game.aim,3,ring,true,-1,true)
		_box(Rect2(263,600,754,70),INK,16)
		_text("Мышь или стрелки    •    Прицел",282,643,20,SILK,354,CENTER)
		_button("shoot","Пробел    •    Снять",Rect2(663,610,339,50),true,20)
	else:
		_box(Rect2(295,555,690,142),INK,18)
		var state := "Запомни мелодию" if game.listening() else "Твоя очередь   %d / 4" % game.count
		_text(state,320,594,21,MINT)
		_button("repeat","R   Повторить",Rect2(807,566,156,38),false,16)
		for i in 3:
			var r := Rect2(318+i*218,618,207,59)
			buttons["number%d"%i] = r
			var active: bool = game.pulse == i
			var offset := 4 if active else 0
			r.position.y += offset
			_box(r, [GOLD, MINT, RED][i] if active else SILK,10)
			_text(["1    Ре","2    Фа-диез","3    Ля"][i],r.position.x,655+offset,22,INK,207,CENTER)


func _photo(n: int, r: Rect2) -> void:
	_box(r.grow(9),SILK,8)
	if n < game.shots.size() and game.shots[n]:
		draw_texture_rect(game.shots[n],r,false)
	else:
		draw_rect(r,BLUE)
		_camera_icon(r.get_center(),30,SILK,INK,true)


func _quiz() -> void:
	draw_rect(ALL,COVER)
	_photo(game.stage,Rect2(400,60,480,270))
	_text("ПОДПИШИ ОТКРЫТКУ    /    0%d" % (game.stage+1),100,391,17,GOLD,1080,CENTER)
	_text(game.data.question,95,442,33,SILK,1090,CENTER)
	for i in 3:
		var id := "number%d"%i
		var r := Rect2(123+i*349,485,335,74)
		_button(id,"%d     %s" % [i+1,game.data.answers[i]],r,false,22,game.choice==i)
		if i in game.tried:
			draw_line(r.position+Vector2(18,39),r.end-Vector2(18,35),RED,3,true)
	var msg := "Выбери ответ мышью или клавишей 1, 2, 3"
	if not game.tried.is_empty():
		msg = "Попробуй ещё раз. Подсказка есть в блокноте."
	_text(msg,100,608,20,CLOUD if game.tried.is_empty() else RED,1080,CENTER)
	_button("notes","Tab   Блокнот",Rect2(540,633,200,49),false,17)


func _card(n: int, review: bool) -> void:
	draw_rect(ALL,COVER)
	var info: Dictionary = game.Route.STOPS[n]
	_box(Rect2(109,118,1062,448),SILK,22)
	_photo(n,Rect2(133,144,560,315))
	_text(info.name,137,519,31,INK,545)
	draw_dashed_line(Vector2(718,148),Vector2(718,536),Color("c7baa6"),2,7)
	_text("ДОНЕЦК    /    0%d" % (n+1),749,186,17,BLUE)
	_star(Vector2(1101,182),27, Color("df831a") if game.stamps[n] else Color("61859f"))
	_text(info.stamp,746,271,33,INK,388)
	draw_multiline_string(FONT,Vector2(748,320),info.fact,LEFT,377,22,-1,BLUE)
	_text("Золотая марка" if game.stamps[n] else "Серебряная марка",749,521,19,Color("98561a") if game.stamps[n] else BLUE)
	if review:
		_button("back","Вернуться в альбом",Rect2(463,607,354,62),true,21)
	else:
		var label := "В альбом" if n == 2 else "Дальше    /    "+str(game.Route.STOPS[n+1].short)
		_button("next",label + "     →",Rect2(463,607,354,62),true,22)


func _finish() -> void:
	draw_rect(ALL,COVER)
	_text("ДОНЕЦК    /    ЗИМНИЙ АЛЬБОМ",50,84,18,MINT,1180,CENTER)
	_text("Три открытки готовы!",60,157,53,SILK,1160,CENTER)
	for i in 3:
		var r := Rect2(65+i*392,231,366,286)
		var active: bool = game.viewed == i or r.has_point(mouse)
		if active:
			_box(r.grow(5),GOLD,18)
		_box(r,SILK,13)
		_photo(i,Rect2(r.position+Vector2(11,11),Vector2(344,193.5)))
		_text(game.Route.STOPS[i].name,r.position.x+15,487,22,INK,285)
		_star(Vector2(r.end.x-31,478),16,Color("df831a") if game.stamps[i] else Color("61859f"))
		buttons["number%d"%i] = r
	_text("Искры   9 / 9        Золотые марки   %d / 3        Время   %02d:%02d" % [game.earned,int(game.elapsed/60.0),int(game.elapsed)%60],40,578,22,SILK,1200,CENTER)
	_button("album","Открыть кадр",Rect2(291,616,222,60),true,21)
	_button("start","Пройти ещё раз",Rect2(530,616,240,60))
	_button("menu","В меню",Rect2(787,616,202,60))


func _overlay() -> void:
	if game.overlay == "album":
		_card(game.viewed,true)
		return
	draw_rect(ALL,COVER)
	_box(Rect2(202,112,876,496),INK,25,BLUE)
	match game.overlay:
		"notes":
			_text("Блокнот    /    "+game.data.name,247,189,33,SILK,790)
			for i in 3:
				_star(Vector2(259,259+85*i),13,GOLD if game.collected[i] else BLUE)
				var line: String = game.data.notes[i] if game.collected[i] else "Ищи искру на снегу"
				draw_multiline_string(FONT,Vector2(290,266+85*i),line,LEFT,717,21,-1,CLOUD)
		"help":
			_text("Как собрать альбом",247,189,38)
			for i in 4:
				var entry := ["Собери по три искры в каждом месте. Иди к ним мышью, стрелками или WASD.",
					"Встань у значка камеры и нажми пробел. В каждом кадре тебя ждёт новое задание.",
					"Выбери верную подпись с первой попытки и получи золотую марку. Факты сохраняются в блокноте.",
					"Tab   блокнот         Esc   назад или пауза         М   звук"][i] as String
				draw_multiline_string(FONT,Vector2(251,251+i*71),entry,LEFT,775,21,-1,CLOUD if i<3 else MINT)
		"pause":
			_text("Прогулка на паузе",235,199,38,SILK,810,CENTER)
			_text("В главном меню текущий маршрут сбросится.",236,261,21,CLOUD,810,CENTER)
			_button("menu","Q    В главное меню",Rect2(455,309,370,60))
			_button("quit","Выйти из игры",Rect2(455,391,370,60))
	_button("back","Вернуться",Rect2(462,505,356,64),true,22)

