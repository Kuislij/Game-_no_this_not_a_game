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

var glass := preload("res://memory/caption.gd").new()
var base := GradientTexture2D.new()
var typeface := FontVariation.new()
var goal_key := ""
var float_time := 0.0
var cursor := Vector2.ZERO
var drift := 0.0
var prev_yaw := 0.0
var selected := {}
var finding := 0.0
var card_active := false

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for tex in [shade,base]:
		tex.gradient = Gradient.new()
		tex.width=512
		tex.gradient.colors=PackedColorArray([Color("081522ed"),Color("112330bd"),Color("10202e00")])
		tex.gradient.offsets=PackedFloat32Array([0.0,.4,1.0])
	base.fill_from=Vector2(0,1)
	base.fill_to=Vector2.ZERO
	typeface.base_font=SERIF
	typeface.variation_opentype={"wght":550.0}
	add_child(glass)

func tick(dt:float):
	var turn := angle_difference(prev_yaw,g.player.yaw+g.aim.x)
	drift=lerpf(drift,clampf(turn/maxf(dt,.001),-2,2),1.-exp(-dt*5.))
	prev_yaw=g.player.yaw+g.aim.x
	finding=move_toward(finding,1. if g.finder else 0.,dt*5.)
	cursor=cursor.lerp((get_local_mouse_position()-Vector2(640,360))/Vector2(640,360),1.-exp(-dt*5.))
	var id:int=clampi(g.card,0,2)
	card_active=g.card_left>0 and not g.finder and g.player.jump<0 and g.overlay=="" and g.sound.subtitle=="" and g.sound.queue.is_empty() and not g.near and g.phase in ["park","still","victory"]
	glass.sync(id,INFO[id],card_active,dt,drift)
	if g.overlay!="" or g.finder or g.sound.subtitle!="" or g.phase not in ["park","still","victory"]:
		glass.hide()
	if card_active:
		g.card_left=maxf(0.,g.card_left-dt)
	var key:String=g.phase+str(g.step)+str(g.jump_ok)+str(g.near)+str(g.finder)
	if key!=goal_key:
		goal_key=key
		float_time=0.
	float_time+=dt
	for id_ in buttons:
		selected[id_]=move_toward(selected.get(id_,0.),1. if buttons[id_].has_point(get_local_mouse_position()) else 0.,dt*6.5)
	queue_redraw()

func hit(at: Vector2) -> String:
	for id in buttons:
		if buttons[id].has_point(at):
			return id
	return ""

func line(s:String,x:float,y:float,pt:int,c:=PAPER,w:=-1,center:=false,font:Font=FACE):
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,pt,c)

func btn(id:String,s:String,r:Rect2,main:=false):
	buttons[id] = r
	var h:float = selected.get(id,0.)
	var col := PAPER.lerp(GOLD,h)
	draw_rect(r,Color(1.,.92,.8,.046+.1*h))
	if main or h>.01:
		draw_line(r.position,r.position+Vector2(0,r.size.y),Color(GOLD,1. if main else h),2)
	line(s,r.position.x,r.get_center().y+6,18,col,int(r.size.x),true)

func _draw():
	buttons.clear()
	if not g or g.saving: return
	if g.overlay=="":
		match g.phase:
			"menu": _menu()
			"end":
				draw_texture_rect(base,Rect2(0,501,1280,219),false)
				draw_set_transform(Vector2(1280,162),PI)
				draw_texture_rect(base,Rect2(0,0,1280,162),false)
				draw_set_transform(Vector2.ZERO)
				line("Муршрут   ·   Конец демоверсии",0,72,44,PAPER,1280,true,typeface)
				btn("album","Посмотреть снимки",Rect2(277,610,250,55),true)
				btn("start","Пройти ещё раз",Rect2(536,610,250,55))
				btn("menu","В меню",Rect2(795,610,198,55))
			"iron":
				if g.t>2.16:
					var here:Vector2=g.cine.unproject_position(g.park.lens)
					_tag(here,"E","Разбудить",smoothstep(2.16,2.7,g.t))
			"park","back","climb","row": _walk()
			"still","victory": _finder()
		if g.sound.subtitle!="" and not g.finder and g.phase!="menu":
			_subtitle()
		if g.phase in ["park","back"] and g.t<4.2:
			_film()
		if g.phase=="paper":
			_paper()
	else:
		_panel()
	if DisplayServer.get_name()!="headless" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW if hit(get_local_mouse_position())=="" else Input.CURSOR_POINTING_HAND)

func _menu():
	draw_texture_rect(shade,Rect2(0,0,851,720),false)
	if g.revision!="dev":
		line(g.revision,30,694,12,Color(PAPER,.68))
	draw_set_transform((cursor*4.+Vector2(0,9.*exp(-g.t*3.))).round(),0.)
	var x:=94.
	line("Д О Н Е Ц К    ·    З И М А",x,144,13,GOLD)
	line("Муршрут",x-8,260,116,PAPER,-1,false,typeface)
	line("Два кадра до рассвета",x,316,37,Color("f7e8d2"),-1,false,SERIF)
	for i in 2:
		var id:String=["start","exit"][i]
		var y:=454.+61.*i
		buttons[id]=Rect2(x-8,y-35,260,51)
		var h:float=selected.get(id,0.)
		var s:float=1. if i==0 and selected.get("exit",0.)<.1 else h
		var col:=Color("d4dde2").lerp(GOLD,s)
		var w:=roundf(20.+24.*s)
		draw_line(Vector2(x,y-7),Vector2(x+w,y-7),col,1.4,true)
		if s>.01:
			for sign_ in [-1,1]:
				draw_line(Vector2(x+w-6,y-7+sign_*4),Vector2(x+w,y-7),Color(col,s),1.6,true)
		line(["Начать","Выйти"][i],x+13+w,y,22,col)
	line("Enter   Начать игру",x,647,14,Color("dbe4ecd9"))
	line("F11   На весь экран",x+170,647,14,Color("dbe4ecd9"))
	draw_set_transform(Vector2.ZERO)

func _subtitle():
	var s:String=g.sound.subtitle
	var a:=smoothstep(.0,.32,g.sound.left) if not g.sound.voice.playing else 1.
	var width:=minf(FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+4,846)
	var rows:=1 if width<846 else 2
	if rows==2:
		width=clampf(FACE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x*.58,527,846)
	var top:=680.-(rows-1)*27.
	draw_texture_rect(base,Rect2(0,top-105,1280,825-top),false,Color(1,1,1,a*.85))
	for k in [3,0]:
		var origin:=Vector2((1280-width)*.5,top)
		if k:
			draw_multiline_string_outline(FACE,origin,s,HORIZONTAL_ALIGNMENT_CENTER,width,21,3,k,Color(.02,.04,.055,a*.48))
		else:
			draw_multiline_string(FACE,origin,s,HORIZONTAL_ALIGNMENT_CENTER,width,21,3,Color(PAPER,a))

func _film():
	var a:=smoothstep(.15,.55,g.t)*(1.-smoothstep(3.35,4.2,g.t))
	draw_set_transform(Vector2(1094+95.*(1.-a),42),.038)
	draw_rect(Rect2(0,0,142,58),Color(INK,a*.83))
	for i in 2:
		var r := Rect2(9+65*i,11,59,35)
		if i<g.shots.size() and g.shots[i]:
			draw_texture_rect(g.shots[i],r,false,Color(1,1,1,a*smoothstep(.15,2.85,g.t)))
		else:
			draw_rect(r,Color(PAPER,a*.5),false)
			line("0"+str(i+1),r.position.x,34,13,Color(PAPER,a),59,true)
	for j in 17:
		for y in [4,51]:
			draw_rect(Rect2(5+8*j,y,4,3),Color(PAPER,.51*a))
	draw_set_transform(Vector2.ZERO)

func _finder():
	var z:=smoothstep(0,1,finding)
	if z>.0:
		for x in [-1,1]:
			for y in [-1,1]:
				var p := Vector2(640+x*(590-32*z),360+y*(310-27*z))
				var path:=PackedVector2Array([p-Vector2(26*x,0),p,p-Vector2(0,26*y)])
				draw_polyline(path,Color(INK,z*.55),4.,true)
				draw_polyline(path,Color(PAPER,z),1.6,true)
				var q:=Vector2(640+x*36,360+y*23)
				draw_polyline(PackedVector2Array([q-Vector2(9*x,0),q,q-Vector2(0,9*y)]),Color(PAPER,z*.72),1.3,true)
	if g.finder or g.t>1.3:
		if g.finder:
			_hint("ЛКМ","Снять    ·    Колесо   Зум" if float_time<4 else "Снять    ·    ПКМ   Опустить",true)
		else:
			_hint("ПКМ","Видоискатель",true)

func _hint(key:String,label:String,right:=false):
	var text := (key+"    " if key else "")+label
	var w:=FACE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+40.
	var a:=smoothstep(.0,.37,float_time)
	var x:=1237-w if right else 640.-w*.5
	var y:=562. if g.sound.subtitle!="" else 642.
	draw_set_transform(Vector2(x+drift*2.,y+18*(1.-a)),.019 if right else -.018)
	var corners:=PackedVector2Array([Vector2(0,0),Vector2(w,-1),Vector2(w-2,38),Vector2(2,40)])
	draw_colored_polygon(corners,Color(INK,.81*a))
	line(text,0,25,16,Color(PAPER,a),int(w),true)
	draw_set_transform(Vector2.ZERO)

func _tag(at:Vector2,key:String,label:String,alpha:=1.):
	var a:=smoothstep(.0,.29,float_time)*alpha
	var right:=at.x<850
	var dir:=1. if right else -1.
	var p:=at+Vector2(dir*(41.+12.*(1.-a)),-39.-2.*sin(g.total*2.7))
	var w:=FACE.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+65.
	var start:=p-Vector2(0 if right else w,20)
	draw_line(at,p,Color(INK,.75*a),2.6,true)
	draw_line(at,p,Color(PAPER,.85*a),1.1,true)
	draw_circle(at,5.,Color(INK,a),true,-1,true)
	draw_circle(at,3.,Color(PAPER,a),true,-1,true)
	draw_set_transform(start,-.045*dir-drift*.012,Vector2.ONE*(.93+.07*a))
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(w,-2),Vector2(w-2,43),Vector2(0,40)]),Color(INK,.9*a))
	draw_circle(Vector2(21,20),14,Color(PAPER,a),true,-1,true)
	if key=="space":
		draw_polyline(PackedVector2Array([Vector2(14,18),Vector2(14,23),Vector2(28,23),Vector2(28,18)]),Color(INK,a),1.8,true)
	else:
		line(key,7,26,17,Color(INK,a),28,true)
	line(label,45,26,17,Color(PAPER,a))
	draw_set_transform(Vector2.ZERO)
func _walk():
	if g.player.jump>=0: return
	var cam: Camera3D = g.player.view
	var loc: Vector3 = g.goal+Vector3.UP*(.11 if g.phase in ["row","climb"] else 1.05)
	if g.phase=="climb" and g.step>=g.place.steps.size(): loc.y+=.32
	var diff: Vector3 = loc-cam.global_position
	var raw := cam.unproject_position(loc) if not cam.is_position_behind(loc) else Vector2(1300 if cam.global_basis.x.dot(diff)>0 else -20,350)
	var mark:=raw.clamp(Vector2(50,119),Vector2(1230,495))
	if g.jump_ok:
		_tag(mark,"space","Прыгнуть")
	elif g.near:
		_tag(mark,"E",{"park":"Коснуться смычка","back":"Коснуться кубка","climb":"Отодвинуть штору"}[g.phase])
	else:
		var a:=smoothstep(.0,.48,float_time)
		var pulse:float=.5+.5*sin(g.total*3.)
		draw_circle(mark,7,Color(INK,a*.8),true,-1,true)
		draw_arc(mark,10.+pulse*3.,0,TAU,32,Color(INK,a*.48),2.8,true)
		draw_arc(mark,10.+pulse*3.,0,TAU,32,Color(PAPER,a*.92),1.4,true)
		draw_circle(mark,3.,Color(GOLD,a),true,-1,true)
		if mark.distance_to(raw)>12.:
			var dir:=(raw-mark).normalized()
			var normal:=dir.orthogonal()
			draw_polyline(PackedVector2Array([mark+dir*16-normal*5,mark+dir*21,mark+dir*16+normal*5]),INK,2.,true)
		if g.phase=="park" and g.t<5.8 and g.player.speed<.05:
			_hint("W A S D","Идти",true)
		elif not card_active and (float_time<4.8 or g.player.speed<.05):
			var tip:=""
			match g.phase:
				"park": tip="Найдите «Скрипачку»"
				"climb": tip="К окну по карнизу" if g.step==g.place.steps.size() else ("К скамье у стены" if g.step==0 else "Повернитесь к опоре")
				"back": tip="Найдите кубок"
				"row": tip="К свободному креслу"
			_hint("",tip,true)

func _paper():
	var u:=smoothstep(.0,5.,g.t)
	var center:=Vector2(430+u*219+sin(u*13.)*68.,-30+416.*u)
	draw_set_transform(center,u*9.,Vector2.ONE*(.24+u*1.1))
	var tone:=Color(1,.985,.94,1.-smoothstep(.78,.97,u))
	draw_rect(Rect2(-13,-8,26,16*sin(17.*u)),tone)
	for i in 6:
		var b:=Vector2.RIGHT.rotated(TAU*i/6.)
		var col:=Color(1,1,1,smoothstep(.71,.97,u))
		draw_line(Vector2.ZERO,b*19,col,2,true)
		for j in [-1,1]:
			draw_line(b*11,b*11+b.rotated(.72*j)*6,col,1.3,true)
	draw_set_transform(Vector2.ZERO)

func _card(id:int,r:Rect2):
	draw_rect(r,GLASS)
	var p := r.position
	draw_line(p,p+Vector2(0,r.size.y),GOLD,2)
	line(INFO[id][0],p.x+21,p.y+28,15,GOLD)
	line(INFO[id][1],p.x+20,p.y+66,33,PAPER,-1,false,SERIF)
	draw_multiline_string(FACE,p+Vector2(21,95),INFO[id][2],HORIZONTAL_ALIGNMENT_LEFT,r.size.x-39,16,3,PAPER)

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
			line("M    Звук       F11    На весь экран       Esc    Назад",105,602,15)
			draw_rect(Rect2(635,70,578,580),GLASS)
			line("Управление",675,148,48,PAPER,-1,false,typeface)
			var rows:=[["W A S D","Идти"],["Мышь","Осмотреться"],["Shift","Бежать"],["Пробел","Прыгнуть к метке"],["E","Коснуться"],["F","Мяукнуть"],["ПКМ","Поднять фотоаппарат"],["ЛКМ","Снять"],["Tab","Открыть блокнот"]]
			for i in rows.size():
				line(rows[i][0],676,214+i*49,17,GOLD)
				line(rows[i][1],820,214+i*49,18)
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
			btn("save","Сохранить оба" if g.print_dir.is_empty() else "Открыть папку",Rect2(501,642,213,48))
			btn("switch","Другой снимок",Rect2(728,642,217,48),true)
			if g.print_status!="":
				line(g.print_status,133,702,14,GOLD)
			btn("back","Вернуться",Rect2(955,642,192,48))
			line(INFO[1+g.inspected][1],131,677,36,PAPER,-1,false,SERIF)
