extends RefCounted

const ACTIONS := ["start","controls","exit"]
const CAPTIONS := ["Начать игру","Управление","Выйти"]
const AXIS := 324.
const HONEY := Color("ffce82")
const MILK := Color("fff5df")
const FROST := Color("d7e5ef")
var veil:=GradientTexture2D.new()
var display:=FontVariation.new()
var chosen:=0
var emphasis:=[1.,0.,0.]
var mouse_focus:=false
var selection_time:=0.

func _init():
	veil.gradient=Gradient.new()
	veil.width=1024
	veil.gradient.colors=PackedColorArray([Color("051225f9"),Color("08182cef"),Color("0c1a31ce"),Color("101e3863"),Color("14244300")])
	veil.gradient.offsets=PackedFloat32Array([0.,.26,.55,.81,1.])
	display.base_font=preload("res://memory/fonts/CormorantGaramond.ttf")
	display.variation_opentype={"wght":650.}

func reset():
	selection_time=0.
	chosen=0
	emphasis=[1.,0.,0.]
	mouse_focus=false

func step(direction:int):
	mouse_focus=false
	selection_time=0.
	chosen=posmod(chosen+direction,ACTIONS.size())

func hover(id:String):
	var idx:=ACTIONS.find(id)
	if idx>=0:
		if chosen!=idx:selection_time=0.
		chosen=idx
		mouse_focus=true
	elif mouse_focus:
		selection_time=0.
		chosen=0
		mouse_focus=false

func choice()->String:
	return ACTIONS[chosen]

func tick(dt:float):
	selection_time+=dt
	for i in ACTIONS.size():
		emphasis[i]=move_toward(emphasis[i],1. if i==chosen else 0.,dt*5.6)

func _star(h,at:Vector2,r:float,c:Color):
	var points:=PackedVector2Array()
	for i in 8:
		points.append(at+Vector2.RIGHT.rotated(PI*.25*i)*r*(.32 if i%2 else 1.))
	h.draw_colored_polygon(points,c)

func _crest(h,y:float,t:float):
	var p:=Vector2(AXIS,y)
	# A viewfinder with ears. The three lines on each cheek taper out into the rule.
	var gold:=HONEY.lerp(MILK,.28)
	for s in [-1,1]:
		var edge:=PackedVector2Array()
		for q in [Vector2(0,14),Vector2(19,14),Vector2(23,10),Vector2(23,-11),Vector2(20,-23),Vector2(10,-14),Vector2(0,-14)]:
			edge.append(p+q*Vector2(s,1))
		h.draw_polyline(edge,gold,1.8,true)
		for j in [-1,0,1]:
			var a:=p+Vector2(29*s,j*5)
			var b:=p+Vector2((71 if j else 155)*s,j*9)
			h.draw_line(a,b,Color(HONEY,.76 if j else .95),1.25,true)
		_star(h,p+Vector2(s*167.,0),4.4+.68*sin(t*1.5),gold)
		h.draw_line(p+Vector2(178*s,0),p+Vector2(200*s,0),Color(HONEY,.63),1.,true)
	h.draw_arc(p,10.,0.,TAU,48,gold,1.8,true)
	h.draw_arc(p,6.6,.6,4.2,22,HONEY,1.2,true)
	_star(h,p+Vector2(3,-3),3.7+.55*cos(t*2.13),MILK)

func _label(h,text:String,y:float,size:int,font:Font,c:Color):
	var p:=Vector2(AXIS-317.,y)
	h.draw_string(font,p+Vector2(1,3),text,HORIZONTAL_ALIGNMENT_CENTER,634,size,Color("0209198d"))
	h.draw_string(font,p,text,HORIZONTAL_ALIGNMENT_CENTER,634,size,c)

func _item(h,id:String,caption:String,y:float,level:float):
	var box:=Rect2(AXIS-163.,y-28.,326.,56.)
	h.buttons[id]=box
	var v:=smoothstep(.0,1.,level)
	if v>.001:
		var frame:=PackedVector2Array()
		var width:=139.+v*21.
		for point in [Vector2(-1,0),Vector2(-.92,-1),Vector2(.92,-1),Vector2(1,0),Vector2(.92,1),Vector2(-.92,1)]:
			frame.append(Vector2(AXIS,y)+point*Vector2(width,27.))
		h.draw_colored_polygon(frame,Color("cb863d",v*.25))
		frame.append(frame[0])
		h.draw_polyline(frame,Color(HONEY,v*.98),1.5,true)
		for s in [-1,1]:
			_star(h,Vector2(AXIS+s*(width-24.),y),5.6,Color(HONEY,v))
		var u:=smoothstep(.06,1.24,fmod(selection_time,5.))
		var glint:=sin(PI*u)*v
		if glint>.024:
			var p:=Vector2(AXIS+lerpf(-1.,1.,u)*(width-30.),y-27.)
			for k in 5:
				h.draw_circle(p,2.+k*1.65,Color(HONEY,.076*glint))
			_star(h,p,2.+3.*glint,Color(MILK,glint))
	_label(h,caption,y+8.,23,h.FACE,FROST.lerp(Color("ffdb98"),v))

func draw(h,g,help:bool):
	h.draw_texture_rect(veil,Rect2(0,0,920 if help else 835,720),false)
	if help:
		_crest(h,71.,g.t)
		_label(h,"Управление",157,58,display,MILK)
		for i in h.CONTROLS.size():
			var y:float=213.+i*41.
			h.line(h.CONTROLS[i][0],133,y,18,HONEY)
			h.line(h.CONTROLS[i][1],288,y,19,FROST)
		_item(h,"back","Назад",617.,1.)
		_label(h,"Esc    Вернуться в меню",685.,14,h.FACE,FROST)
		return
	var ease:=exp(-g.t*3.)
	h.draw_set_transform(Vector2(0,roundf(9.*ease)))
	_crest(h,88.,g.t)
	_label(h,"Муршрут",218.,130,display,MILK)
	_label(h,"Два кадра до рассвета",303.,43,h.typeface,HONEY)
	h.draw_set_transform(Vector2.ZERO)
	for i in ACTIONS.size():
		_item(h,ACTIONS[i],CAPTIONS[i],407.+i*66.,emphasis[i])
	_hint(h,100.,"↑ ↓","Выбор")
	_hint(h,223.,"Enter","Открыть")
	_hint(h,376.,"F11","На весь экран")

func _hint(h,x:float,key:String,label:String):
	var width:=53 if key=="Enter" else 42
	h.draw_rect(Rect2(x,644,width,26),Color(FROST,.46),false,1.,true)
	h.line(key,x,662.,14,MILK,width,true)
	h.line(label,x+width+9,662.,14,Color(FROST,.92))
