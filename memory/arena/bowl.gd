extends Node3D
## Чаша — семейство параллельных скруглённых прямоугольников, без растяжки
## плотности зрителей в углах. Земля в метрах относительно прохода.
const Batch := preload("res://memory/arena/batch.gd")
const C := Vector3(0,0,-87.5)
const GRASS_Y := -14.65
const UP := Vector3.UP
const SECTIONS := 176
const LAMP := Color("fbffff")
const WHITE := Color("d3dcdb")
const STEEL := Color("536581")
const ORANGE := Color("ec541c")
const DARK := Color("1b202c")
const PALE := Color("b7794c")
const RED := Color("9b2d16")

var geometry := Batch.new()
var rand := RandomNumberGenerator.new()
var crowd := ShaderMaterial.new()
var lights := ShaderMaterial.new()
var people := PackedFloat32Array()
var flags := PackedFloat32Array()
var pennants := ShaderMaterial.new()
var distant_count := 0
var seat_fraction := 0.

func build() -> void:
	rand.seed = 20090520
	_grass()
	# Профиль, число рядов, глубина проступи и подъём.
	_tier(0, 15.6, -14.2, 31, 0.80, 0.40)
	_tier(1, 41.5, 0.0, 13, 0.82, 0.47)
	_tier(2, 50.2, 8.6, 21, 0.84, 0.53)
	_roof()
	geometry.add(self, "SteelAndTerraces")
	lights.shader = preload("res://memory/arena/bowl_lights.gdshader")
	$SteelAndTerraces.material_override = lights
	geometry = null
	_fill()

func tick(clock: float, after_goal: float) -> void:
	crowd.set_shader_parameter("story_time", clock)
	crowd.set_shader_parameter("cheer", after_goal)
	lights.set_shader_parameter("cheer", after_goal)
	pennants.set_shader_parameter("story_time",clock)
	pennants.set_shader_parameter("cheer",after_goal)

func _grass() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(90.0, 125.0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://memory/arena/grass.gdshader")
	plane.material = mat
	var grass := MeshInstance3D.new()
	grass.mesh = plane
	grass.position = C + UP*GRASS_Y
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)
	for end: int in [-1,1]:
		var goal := C + Vector3(0,GRASS_Y,52.5 * end)
		var bar := goal+UP*2.44
		var deep := Vector3.BACK*(2.1*end)
		for edge: int in [-1,1]:
			var r := Vector3.RIGHT*(edge * 3.66)
			geometry.beam(goal+r,bar+r,.075,WHITE)
			geometry.beam(goal+r+deep,bar+r+deep,.03,STEEL)
			geometry.beam(bar+r,bar+r+deep,.032,WHITE)
			geometry.beam(goal+r,goal+r+deep,.032,WHITE)
			var corner := goal+Vector3.RIGHT*(34.*edge)
			geometry.beam(corner,corner+UP*1.52,.04,WHITE)
			geometry.quad(corner+UP*1.53,corner+Vector3(.4,1.5,.1),corner+Vector3(.4,1.2,.1),corner+UP*1.23,ORANGE)
		geometry.beam(bar-Vector3.RIGHT*3.66,bar+Vector3.RIGHT*3.66,.08,LAMP)
		for i in 41:
			var r := Vector3.RIGHT*(i-20.0)*.183
			geometry.beam(goal+r+deep,bar+r+deep,.012,WHITE)
			geometry.beam(bar+r+deep,bar+r,.012,WHITE)
		for i in 14:
			var q := goal+deep+UP*(2.44*i/13.)
			geometry.beam(q+Vector3.RIGHT*3.66,q-Vector3.RIGHT*3.66,.012,WHITE)
			for edge: int in [-1,1]:
				var r := Vector3.RIGHT*edge*3.66
				geometry.beam(q+r,q+r-deep,.012,WHITE)

# 24 пролёта у ворот, 36 вдоль кромки, 14 на каждом скруглении.
func _rim(i: int, r: float, y: float) -> Vector3:
	var h := posmod(i,88)
	var s := -1.0 if posmod(i,SECTIONS) >= 88 else 1.0
	var p: Vector2
	if h < 24:
		p = Vector2(56.0*h/24.-28.,46.+r)
	elif h < 38:
		p = Vector2(28.,46.) + Vector2.from_angle(PI*.5*(38-h)/14.)*r
	elif h < 74:
		p = Vector2(28.+r,46.-92.0*(h-38.)/36.)
	else:
		p = Vector2(28.,-46.) + Vector2.from_angle(PI*.5*(74-h)/14.)*r
	return C+Vector3(p.x*s,y,p.y*s)

func _panel(i: int, r0: float, y0: float, r1: float, y1: float, tint: Color, other := Color.TRANSPARENT) -> void:
	geometry.quad(_rim(i,r0,y0), _rim(i+1,r0,y0), _rim(i+1,r1,y1), _rim(i,r1,y1), tint,other)

func _tier(level: int, r: float, y: float, rows: int, depth: float, rise: float) -> void:
	for i in SECTIONS:
		var opening := posmod(i+3,6) == 0
		var section := posmod(i,88)
		if i>=38 and section in [6,18,45,56,67]:
			if level==2:
				_ribbon(i,r-.839,y-.449,.949,"ДОНБАСС  АРЕНА")
			elif level==0:
				_ribbon(i,r-2.151,y-.094,.68,"ШАХТЁР   •   ДОНЕЦК")
		if level > 0:
			_panel(i,r-.68,y-2.62,r-.68,y-.96,DARK,STEEL)
			_panel(i,r-.68,y-.96,r-.68,y+.08,RED if i%7 else ORANGE, ORANGE)
			if i < 7 or i > 16 or level == 2:
				_panel(i,r-.68,y+.08,r-.68,y+.155,WHITE)
			_panel(i,r-.68,y-.96,r-.68,y-1.05,PALE)
			if level == 2:
				_panel(i,r-.713,y-2.37,r-.713,y-1.49,DARK if i%7 else Color("934628"),Color("677283") if i%7 else Color("df9553"))
				_panel(i,r-.714,y-1.51,r-.714,y-1.45,STEEL if i%6 else LAMP)
				geometry.beam(_rim(i,r-.72,y-2.38),_rim(i,r-.72,y-1.41),.086,DARK)
				_suite(i,r,y)
			_panel(i,r-.68,y-2.62,r+13.,y-2.62,DARK)
			if level == 2:
				_panel(i,r-.54,y-3.39,r-.54,y-2.61,PALE if i%3 else STEEL, DARK)
				_panel(i,r-.54,y-3.32,r-.54,y-3.26,LAMP if i%4 else STEEL)
		else:
			_panel(i,r-.25,y-.65,r-.25,y+.46,Color("24212c"))
			_panel(i,r-2.,y-.51,r-2.,y+.30, RED if i%4 else DARK, ORANGE if i%4 else STEEL)
			_panel(i,r-2.,y+.30,r-2.,y+.36,WHITE)
		var hand := _rim(i,r-.44,y+.83)
		var foot := _rim(i,r-.44,y)
		if hand.distance_to(Vector3.ZERO) > 10:
			geometry.beam(foot,hand,.035,STEEL)
			geometry.beam(hand,_rim(i+1,r-.44,y+.83),.046,WHITE)
		for k in rows:
			var d := r + k*depth
			var h := y + k*rise
			var a := _rim(i,d,h)
			var b := _rim(i+1,d,h)
			var entry := opening and k > rows-8 and k < rows-2
			var stripe := (i>1 and i<22) or (i>89 and i<110) or (i>39 and i<72) or (i>127 and i<160)
			var black := stripe and (level == 0 or (level == 1 and (i < 25 or (i>88 and i<112))))
			var coat := Color("242027") if black else Color("8c291a")
			var stair := Color("242331") if entry else Color("74798a")
			if level != 1 or i < 7 or i > 16 or k > 1:
				_panel(i,d-depth*.5,h,d+depth*.5,h,stair if opening else coat, DARK)
				_panel(i,d+depth*.5,h,d+depth*.5,h+rise,DARK, stair if opening else coat)
			if opening and not entry and a.distance_to(Vector3.ZERO)>10.0:
				_steps(i,d,h,k,depth,rise)
			if opening and k == rows-7 and a.distance_to(Vector3.ZERO) > 10.:
				var ra := _rim(i,d-.3,h)
				var rb := _rim(i+1,d-.3,h)
				geometry.quad(ra,rb,rb+UP*2.25,ra+UP*2.25,DARK)
				geometry.beam(ra+UP*2.25, rb+UP*2.25,.075,WHITE)
				for p in [ra, rb]:
					geometry.beam(p,p+UP*2.25,.055,STEEL)
				var mid := (ra+rb)*.5
				var green := Color("329469")
				geometry.beam(ra.lerp(rb,.31)+UP*2.21,ra.lerp(rb,.69)+UP*2.21,.171,green)
				geometry.beam(mid+UP*2.075,mid+UP*2.303,.12,LAMP)
				for lip: Vector3 in [ra,rb]:
					var edge := lip.lerp(mid,.142)
					var tangent := (mid-lip).normalized()
					var outside := (C-lip).normalized()*.633
					geometry.beam(edge+UP*.925,edge+outside+UP*.925,.056,WHITE)
					geometry.beam(edge+outside+UP*.925,edge+outside,.052,STEEL)
					geometry.beam(edge+tangent*.045+UP*2.41,edge+tangent*.045+UP*2.72,.035,STEEL)
			if opening:
				continue
			var tangent := (b-a).normalized()
			# Дробный остаток переносим в следующий пролёт, иначе все короткие
			# сектора получают лишнее место и плотность заметно меняется.
			var available := a.distance_to(b)/.571 + seat_fraction
			var count := floori(available)
			seat_fraction = available - count
			for j in count:
				var base := a.lerp(b, (j+0.5)/count)
				if base.z > -3.72 and absf(base.x) < 11.8 and base.y < 1.0:
					continue
				var tint := rand.randf()
				if black:
					tint *= .58
				_viewer(base, tangent, tint, i / float(SECTIONS))

func _viewer(p: Vector3, tangent: Vector3, tint: float, wave: float) -> void:
	var f := rand.randf()
	var v := rand.randf()
	# Флаги остаются по сторонам от линии взгляда на табло.
	if f > .9984 and absf(p.x)>10.0 and p.z < -17.5:
		var scale_x := (.739+.531*v)*(1. if tint<.34 else -1.)
		var b := tangent*scale_x
		flags.append_array(PackedFloat32Array([
			b.x,0,-b.z,p.x,
			0,.88+v*.211,0,p.y,
			b.z,0,b.x,p.z,
			1.,1.,1.,1.,v,wave,fposmod(f*4124.,1.),tint
		]))
	# Буфер MultiMesh: три строки матрицы 3×4 и четыре параметра шейдера.
	people.append_array(PackedFloat32Array([
		tangent.x,0,-tangent.z,p.x,
		0,1.0,0,p.y,
		tangent.z,0,tangent.x,p.z,
		# В Compatibility при INSTANCE_CUSTOM явно заполняем и цвет экземпляра.
		1.,1.,1.,1.,f,wave,v,tint
	]))

func _fill() -> void:
	var sprite := QuadMesh.new()
	sprite.size = Vector2(.92,2.24)
	sprite.center_offset = Vector3(0,1.12,0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = sprite
	distant_count = int(people.size() / 20)
	mm.instance_count = distant_count
	mm.buffer = people
	var item := MultiMeshInstance3D.new()
	item.name = "Crowd"
	item.multimesh = mm
	crowd.shader = preload("res://memory/arena/stands.gdshader")
	item.material_override = crowd
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	people.clear()
	_flag_mesh()

func _roof_point(i: int,t: float) -> Vector3:
	var d := _rim(i,48.,0.)-C
	var n := Vector2(d.x/76., d.z/94.).normalized()
	var x := n.x * (57.+49.*t)
	var z := n.y * (77.+49.*t)
	# Подъём к северной трибуне, выпуклая внутренняя кромка.
	return C + Vector3(x,27.7-.048*z+.023*x+3.1*sin(t*PI),z)

func _roof() -> void:
	var lamps := PackedVector3Array()
	for i in SECTIONS:
		var base := _roof_point(i,.86)
		var below := _rim(i,68.,19.65)
		geometry.quad(below, _rim(i+1,68.,19.65), _roof_point(i+1,.86),base,Color("141927"),Color("1c2a43"))
		geometry.beam(below,base,.14,STEEL)
		var rib := _roof_point(i,.56) - UP*4.8
		var near_rib := _roof_point(i+1,.56) - UP*4.8
		geometry.beam(below,near_rib,.092,Color("586485"))
		geometry.beam(below,rib,.081,STEEL)
		geometry.beam(below.lerp(rib,.39),_rim(i+1,68.,19.65).lerp(near_rib,.39),.082,STEEL)
		geometry.beam(below+UP*.19,_rim(i+1,68.,19.84),.081,RED if i%4==0 else PALE)
		if i%3==0:
			geometry.beam(_rim(i,67.,19.8),_roof_point(i,.36)-UP*4.,.23,Color("485575"))
		for j in 10:
			var a := _roof_point(i,j*.1)
			var b := _roof_point(i+1,j*.1)
			var c := _roof_point(i+1,(j+1)*.1)
			var d := _roof_point(i,(j+1)*.1)
			var web := 2.4+sin(.314159*j)*2.8
			var low := a-UP*web
			var next := d-UP*(2.4+sin(.314159*(j+1))*2.8)
			var t := float(j)/10.
			var top := Color("556986").lerp(Color("16213d"), t) if j < 3 else Color("1e2943").lerp(Color("101227"), t)
			geometry.quad(a,b,c,d,top,top.darkened(.09))
			geometry.beam(a,b,.055,STEEL)
			geometry.beam(a,d,.048,WHITE if j < 3 else STEEL)
			if i%2 == 0:
				geometry.beam(low,next,.093,Color("8999ad"))
				geometry.beam(low,a,.056,STEEL)
				geometry.beam(low,d,.068,STEEL)
				geometry.beam(low,_roof_point(i+2,j*.1)-UP*web,.069,STEEL)
				geometry.beam(low,b,.049,STEEL)
			if j in [1,3,5,7]:
				var cross := b-UP*web
				geometry.beam(low,cross,.057,Color("66758d"))
				geometry.beam(low,b,.049,Color("6d7f9d"))
				geometry.beam(cross,a,.054,Color("536079"))
				geometry.beam(low+UP*.453,cross+UP*.453,.041,STEEL)
			if j==3 and i%14==1:
				_speakers(low,b-a)
			if j == 2 and (i+1)%5 != 0:
				var origin := low-UP*.48
				var span := b-a
				geometry.beam(origin,origin+span,.39,DARK)
				for k in 4:
					var lamp := origin + span*((k+.5)*.25)
					geometry.beam(lamp-span*.101-UP*.34,lamp+span*.101-UP*.34,.24,LAMP)
				if i%5 == 2:
					lamps.append(origin+span*.5-UP*.45)
		var lip := _roof_point(i,0.)
		var edge := _roof_point(i+1,0.)
		geometry.beam(lip,edge,.15,WHITE)
		geometry.beam(lip-UP*2.38,edge-UP*2.38,.13,STEEL)
		geometry.beam(lip,edge-UP*2.38,.074,WHITE)
		geometry.beam(edge,lip-UP*2.38,.069,STEEL)
		geometry.beam(lip-UP*1.41,edge-UP*1.41,.054,STEEL)
	_glare(lamps)

func _glare(points: PackedVector3Array) -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.,.04,.12,.32,1.])
	gradient.colors = PackedColorArray([Color(1.,1.,1.), Color(.98,.98,1.,.79), Color(.58,.68,1.,.295), Color(.33,.41,.69,.138), Color(.20,.24,.46,0.)])
	var tex := GradientTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(.5,.5)
	tex.fill_to = Vector2(.5,0.)
	tex.gradient = gradient
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = tex
	mat.disable_receive_shadows = true
	var panel := QuadMesh.new()
	panel.size = Vector2(23.,23.)
	panel.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = panel
	mm.instance_count = points.size()
	for i in points.size():
		var p := points[i]
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,p + Vector3.DOWN*0.25 + .6*(C-p).normalized()))
	var lights := MultiMeshInstance3D.new()
	lights.name = "Floodlights"
	lights.multimesh = mm
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lights)
func _flag_mesh() -> void:
	var vertices := PackedVector3Array([
		Vector3(-.013,1.19,0),Vector3(.013,1.19,0),
		Vector3(-.013,3.513,0),Vector3(.013,3.513,0)
	])
	var uvs := PackedVector2Array([Vector2.LEFT,Vector2.LEFT,Vector2.LEFT,Vector2.LEFT])
	var triangles := PackedInt32Array([0,2,1,1,2,3])
	for i in 23:
		var u := i/22.
		for j in 9:
			var v := j/8.
			vertices.append(Vector3(1.879*u,3.441-1.12*v,0.0))
			uvs.append(Vector2(u,v))
			if i<22 and j<8:
				var k := 4+i*9+j
				triangles.append_array(PackedInt32Array([k,k+9,k+1,k+1,k+9,k+10]))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uvs
	data[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = int(flags.size()/20)
	mm.buffer = flags
	var item := MultiMeshInstance3D.new()
	item.name = "Flags"
	item.multimesh = mm
	pennants.shader = preload("res://memory/arena/flags.gdshader")
	item.material_override = pennants
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	flags.clear()
# Бетонный проход разбит на полуступени. Поручни прерываются у портала.
func _steps(i:int, d:float, y:float, k:int, depth:float, rise:float) -> void:
	var a := _rim(i,d,y)
	var b := _rim(i+1,d,y)
	var c := _rim(i,d+depth*.5,y+rise*.5)
	var f := _rim(i+1,d+depth*.5,y+rise*.5)
	var nose := Color("bba995")
	geometry.quad(a,b,b+UP*rise*.5,a+UP*rise*.5,Color("4a4b54"),Color("73717a"))
	geometry.quad(a+UP*rise*.5,b+UP*rise*.5,f,c,Color("6c7583"))
	geometry.beam(a+UP*rise*.5,b+UP*rise*.5,.024,nose)
	if k%4==0:
		geometry.beam(a.lerp(b,.072)+UP*.137,a.lerp(b,.219)+UP*.137,.051,PALE)
		geometry.beam(a.lerp(b,.781)+UP*.137,a.lerp(b,.928)+UP*.137,.051,PALE)
	for side in [.086,.914]:
		var root := a.lerp(b,side)
		var behind := _rim(i,d+depth,y+rise).lerp(_rim(i+1,d+depth,y+rise),side)
		if k%2==0:
			geometry.beam(root,root+UP*.96,.029,STEEL)
		geometry.beam(root+UP*.97,behind+UP*.97,.031,Color("98a2ae"))
		geometry.beam(root+UP*.49,behind+UP*.49,.023,STEEL)

func _suite(i: int,r:float,y:float) -> void:
	var left := _rim(i,r-.757,y-2.37)
	var right := _rim(i+1,r-.757,y-2.37)
	var window := Color("343749") if i%5 else Color("705148")
	for k in 3:
		var a := left.lerp(right,(k+.05)/3.)
		var b := left.lerp(right,(k+.95)/3.)
		var warm := posmod(i*43+k*17,13)<3
		var reflected := Color("d2a775") if warm else Color("586985")
		geometry.quad(a,b,b+UP*.826,a+UP*.826,window,reflected)
		geometry.beam(a,a+UP*.834,.031,DARK)
		if warm:
			geometry.beam(a.lerp(b,.224)+UP*.725,a.lerp(b,.776)+UP*.725,.04,Color("ffdfaa"))
	geometry.beam(left+UP*.34,right+UP*.34,.023,STEEL)
	geometry.beam(left,right,.042,WHITE)

func _speakers(at:Vector3,span:Vector3) -> void:
	var center := at+span*.43
	var x := span.normalized()*.568
	var path := (C-at).normalized()
	var carrier := center-UP*.849
	for s in [-1,1]:
		geometry.beam(center+x*s,carrier+x*s,.039,STEEL)
	geometry.beam(carrier+x,carrier-x,.081,STEEL)
	for j in 6:
		var upper := carrier-UP*.342*j+path*j*j*.018
		var lower := upper-UP*.307+path*(.06*j)
		geometry.quad(upper-x,upper+x,lower+x,lower-x,Color("1f2631"),Color("131622"))
		geometry.beam(lower+x,lower-x,.019,STEEL)
		geometry.beam(lower,lower+UP*.061+path*.05,.039,PALE)

func _ribbon(i:int,r:float,y:float,height:float,line:String) -> void:
	var anchor := _rim(i,r,y)
	var tangent := (_rim(i+1,r,y)-_rim(i-1,r,y)).normalized()
	var label := Label3D.new()
	label.text=line
	label.font=preload("res://assets/nunito.ttf")
	label.font_size=92
	label.pixel_size=height/92.
	label.outline_size=0
	label.modulate=Color("d4c2b4")
	label.position=anchor
	label.rotation.y=atan2(-tangent.z,tangent.x)+PI
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(label)
