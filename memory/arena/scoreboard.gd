extends Node2D
## Авторская анимация для большого экрана. Отдельная сцена, без записи матча.
const FACE := preload("res://assets/nunito.ttf")
const INK := Color("111725")
const WHITE := Color("fff5df")
const SKY := Color("202e45")
const SUN := Color("ffb553")
const FIRE := Color("ee5720")
const WIDTH := 1216
const HEIGHT := 544
var time := -1.0

func _text(line: String, baseline: Vector2, width: float, size: int, color: Color) -> void:
	var needed := FACE.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if needed > width:
		size = floori(size * width/needed)
	draw_string(FACE,baseline-Vector2(width*.5,0),line,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func _draw() -> void:
	draw_rect(Rect2(0,0,WIDTH,HEIGHT),INK)
	if time < 0:
		for i in 11:
			draw_line(Vector2(-330+i*173,HEIGHT),Vector2(i*173,0), SKY if i%2 else FIRE,53.)
		draw_rect(Rect2(0,136,WIDTH,272),INK)
		_text("ДОНБАСС  АРЕНА",Vector2(WIDTH*.5,317),WIDTH-56,121,WHITE)
		return
	draw_rect(Rect2(0,0,WIDTH,95), SKY)
	draw_rect(Rect2(0,95,WIDTH,5), FIRE)
	_text("Воспоминание · Стамбул · 20 мая 2009",Vector2(608,70),WIDTH-44.,63,WHITE)
	_text("Шахтёр",Vector2(245,233),445.,117,WHITE)
	_text("2:1",Vector2(608,245),280.,164,SUN)
	_text("Вердер",Vector2(973,233),445.,117,WHITE)
	for i in 39:
		draw_rect(Rect2(0,277+i*7,WIDTH,7),FIRE.lerp(SUN, float(i)/38.))
	for i in 64:
		var x := fposmod(i*133.55 + 35.*sin(time*2.7+i), WIDTH)
		var y := 281.0+fposmod(i*103.7 + 118.0*time, HEIGHT-281)
		draw_line(Vector2(x,y), Vector2(x+10.*sin(time*7.0+i),y+9.0), WHITE if i%3 else INK,5.)
	for i in 9:
		var phase := time*5.8 + i*2.1
		var jump := maxf(0.,sin(phase)) * (13. + i%3*8.)
		var p := Vector2(608+(i-4)*143 + sin(.57*phase)*9.,443-jump+(i%2*22))
		var raise := cos(phase*.47)
		_player(p,raise, i)

func _player(p: Vector2, t: float, id: int) -> void:
	draw_circle(p,23.,INK)
	draw_circle(p+Vector2(-1,-8),22.-(id%4),INK)
	for s: int in [-1,1]:
		draw_circle(p+Vector2(22*s,3),4.6,INK)
	draw_rect(Rect2(p.x-14,p.y+15,28,30),INK)
	var torso := p+Vector2(0,46)
	draw_colored_polygon(PackedVector2Array([
		torso+Vector2(-45,-8), torso+Vector2(45,-8),
		torso+Vector2(34,160),torso+Vector2(-33,160)
	]),INK)
	var lift := smoothstep(.18,1.2,time)
	for side: int in [-1,1]:
		var shoulder := torso +Vector2(33*side,2)
		var elbow := shoulder + Vector2(37*side, -8-31*t)
		var hand := elbow + Vector2((id%3-1)*25*side,-72+14*t)
		if id == 4:
			elbow = p+Vector2(68*side,9.-24.*lift)
			hand = p+Vector2(17*side,-39.-36.*lift)
		draw_line(shoulder,elbow,INK,22.)
		draw_line(shoulder,shoulder.lerp(elbow,.63),INK,34.)
		draw_line(elbow,hand,INK,19.)
		draw_circle(elbow,11.,INK)
		draw_circle(hand,12.,INK)
		draw_circle(hand+Vector2(7*side,-6),6.,INK)
		draw_circle(hand+Vector2(-10*side,2),5.,INK)
	if id == 4:
		var base := p+Vector2(0,-38.-36.*lift)
		draw_colored_polygon(PackedVector2Array([
			base+Vector2(-13,10), base+Vector2(-32,-61),
			base+Vector2(32,-61),base+Vector2(13,10)
		]),WHITE)
		draw_line(base+Vector2(-31,-53),base+Vector2(31,-53),SUN,5.)
		draw_line(base+Vector2(-21,8),base+Vector2(21,8),INK,12.)
