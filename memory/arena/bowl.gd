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
var bays: Array[Batch] = []
var gallery := preload("res://memory/arena/structure/concourse.gd").new()
var rand := RandomNumberGenerator.new()
var crowd := ShaderMaterial.new()
var lights := ShaderMaterial.new()
var soffit := ShaderMaterial.new()
var people := PackedFloat32Array()
var flags := PackedFloat32Array()
var pennants := ShaderMaterial.new()
var distant_count := 0
var seat_fraction := 0.

func build() -> void:
	rand.seed = 20090520
	preload("res://memory/arena/turf.gd").mount(self,geometry)
	# Секции по 45° отсекаются камерой независимо при взгляде вдоль рядов.
	var apron := geometry
	for i in 8:
		bays.append(Batch.new())
	# Профиль, число рядов, глубина проступи и подъём.
	_tier(0, 15.6, -14.2, 31, 0.80, 0.40)
	_tier(1, 41.5, 0.0, 13, 0.82, 0.47)
	_tier(2, 50.2, 8.6, 21, 0.84, 0.53)
	_roof()
	gallery.mount(self)
	lights.shader = preload("res://memory/arena/bowl_lights.gdshader")
	var stairs := Node3D.new()
	stairs.name = "SteelAndTerraces"
	add_child(stairs)
	for i in bays.size():
		bays[i].add(stairs,"Concrete%d" % i)
	if not apron.xyz.is_empty():
		apron.add(stairs,"Corners")
	for item in stairs.get_children():
		if item is MeshInstance3D:
			item.material_override = lights
	bays.clear()
	geometry = null
	_fill()

func tick(clock: float, after_goal: float) -> void:
	crowd.set_shader_parameter("story_time", clock)
	crowd.set_shader_parameter("cheer", after_goal)
	lights.set_shader_parameter("cheer", after_goal)
	soffit.set_shader_parameter("cheer",after_goal)
	gallery.finish.set_shader_parameter("cheer",after_goal)
	pennants.set_shader_parameter("story_time",clock)
	pennants.set_shader_parameter("cheer",after_goal)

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
		geometry = bays[floori(i/22.)]
		var opening := posmod(i+3,6) == 0
		var section := posmod(i,88)
		if i>=38 and section in [6,18,45,56,67]:
			if level==2:
				_ribbon(i,r-1.106,y-.407,.913,"ДОНБАСС  АРЕНА")
			elif level==0:
				_ribbon(i,r-2.329,y-.094,.692,"ШАХТЁР   •   ДОНЕЦК")
		_front(i,r,y,level)
		for k in rows:
			var d := r + k*depth
			var h := y + k*rise
			var a := _rim(i,d,h)
			var b := _rim(i+1,d,h)
			var entry := opening and k > rows-8 and k < rows-2
			var stripe := (i>1 and i<22) or (i>89 and i<110) or (i>39 and i<72) or (i>127 and i<160)
			var black := stripe and (level == 0 or (level == 1 and (i < 25 or (i>88 and i<112))))
			var coat := Color("242027") if black else Color("8c291a")
			var landing := level==1 and i>=7 and i<=16 and k<2
			var corridor := opening and a.distance_to(Vector3.ZERO)>10.
			if not landing:
				if not corridor:
					_panel(i,d-depth*.5,h,d+depth*.5,h,coat,DARK)
					_panel(i,d+depth*.5,h,d+depth*.5,h+rise,DARK,coat)
				elif not entry:
					_steps(i,d,h,k,depth,rise)
				elif k==rows-7:
					var limit := d-.5*depth
					gallery.span("Portal",_rim(i,limit,h),_rim(i+1,limit,h),i,level,rise/.47,depth/.82)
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
	crowd.set_shader_parameter("terraces",preload("res://memory/arena/bleachers/terraces.png"))
	item.material_override = crowd
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)
	people.clear()
	_flag_mesh()

func _fixture_bank(tag: String, mesh: Mesh, mounts: PackedVector3Array, limit := .0) -> void:
	var bank := MultiMesh.new()
	bank.transform_format = MultiMesh.TRANSFORM_3D
	bank.mesh = mesh
	bank.instance_count = mounts.size()
	for i in mounts.size():
		var p := mounts[i]
		var normal := C-p
		normal.y = 0.
		normal = normal.normalized()
		var axes := Basis(UP.cross(normal),UP,normal)
		bank.set_instance_transform(i,Transform3D(axes,p))
	var item := MultiMeshInstance3D.new()
	item.name = tag
	item.multimesh = bank
	if limit<0.:
		item.visibility_range_end = -limit
	elif limit>0.:
		item.visibility_range_begin = limit
	item.material_override = soffit
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(item)

func _roof() -> void:
	# Фермы и узлы в Blender. Пустышки в экспорте задают точки подвеса,
	# корпуса и оптика разделяются всеми прожекторными блоками.
	var model := preload("res://memory/arena/structure/Canopy.glb").instantiate()
	var lamps := PackedVector3Array()
	var stacks := PackedVector3Array()
	var halo := PackedVector3Array()
	var parts := {}
	soffit.shader = preload("res://memory/arena/structure/truss.gdshader")
	for element in model.get_children():
		var tag := str(element.name)
		if tag.begins_with("Lamp"):
			lamps.append(element.position)
			halo.append(element.position-UP*.97)
		elif tag.begins_with("Stack"):
			stacks.append(element.position)
		elif element is MeshInstance3D:
			if tag.begins_with("Sector"):
				element.owner = null
				model.remove_child(element)
				element.material_override = soffit
				element.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(element)
			else:
				parts[tag] = element.mesh
	model.free()
	# Шесть оптических чаш в каждом подвесе. В общем плане на одну
	# приходится 3–8 пикселей, достаточно укороченного профиля отражателя.
	_fixture_bank("NearOptics",parts["Projector"],lamps,-47.)
	_fixture_bank("Optics",parts["Spot"],lamps,47.)
	_fixture_bank("SoundRig",parts["Array"],stacks)
	_glare(halo)

func _glare(points: PackedVector3Array) -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.,.057,.136,.346,1.])
	gradient.colors = PackedColorArray([Color(.91,.97,1.,.714), Color(.79,.87,1.,.47), Color(.61,.74,1.,.184), Color(.37,.45,.69,.084), Color(.22,.28,.45,0.)])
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
	panel.size = Vector2(15.7,11.8)
	panel.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = panel
	mm.instance_count = points.size()
	for i in points.size():
		var p := points[i]
		mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,p + .71*(C-p).normalized()))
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

# Несущий пояс, навесные экраны и выступающая галерея лож.
func _front(i: int,r: float,y: float,level: int) -> void:
	var aisle := level==1 and i>=7 and i<=16
	var depth := 2. if level==0 else .779
	var top := .302 if level==0 else (-.194 if aisle else .025)
	var a := _rim(i,r-depth,y+top)
	var b := _rim(i+1,r-depth,y+top)
	gallery.span("Marquee",a,b,i,level,.926 if level==0 else 1.)
	if level==2:
		gallery.span("Suite",a,b,i,level)
		_panel(i,r-.63,y-3.397,r-.63,y-2.627,Color("3b4755"),DARK)
		_panel(i,r-.63,y-3.341,r-.63,y-3.252,PALE if i%4==0 else STEEL)
		_panel(i,r-.71,y-2.676,r+13.,y-2.676,DARK)
	elif level==1:
		_panel(i,r-.594,y-2.61,r-.594,y-1.03,DARK,Color("38414a"))
		_panel(i,r-.594,y-2.61,r+13.,y-2.61,DARK)
		if i%2==0:
			geometry.beam(_rim(i,r-.636,y-2.55),_rim(i,r-.636,y-1.044),.086,STEEL)
		_panel(i,r-.692,y-1.411,r-.692,y-1.34,PALE if i%3 else LAMP)
	else:
		_panel(i,r-.25,y-.65,r-.25,y+.46,Color("24212c"))
		_panel(i,r-2.,y-.511,r-.25,y-.511,Color("333541"))
	if not aisle:
		var hand := _rim(i,r-.44,y+.83)
		var foot := _rim(i,r-.44,y)
		var neighbour := _rim(i+1,r-.44,y+.83)
		geometry.rail(foot,hand,.038,STEEL)
		geometry.rail(hand,neighbour,.043,Color("a7aeb7"))
		geometry.beam(hand-UP*.36,neighbour-UP*.36,.026,STEEL)
		if hand.distance_to(neighbour)>3.5:
			var middle := hand.lerp(neighbour,.5)
			geometry.beam(middle-UP*.83,middle,.033,STEEL)

func _steps(i:int, d:float, y:float, k:int, depth:float, rise:float) -> void:
	# Две проступи на шаг кресел, алюминиевая оковка и дежурные огни.
	var start := d-depth*.5
	var finish := d+depth*.5
	var a := _rim(i,start,y)
	var b := _rim(i+1,start,y)
	var c := _rim(i,finish,y+rise)
	var f := _rim(i+1,finish,y+rise)
	var stone := Color("808696") if k%3 else Color("9396a1")
	var face := Color("535967")
	for half in 2:
		var radius := start+.5*depth*half
		var height := y+.5*rise*half
		_panel(i,radius,height,radius+.5*depth,height,stone,face)
		_panel(i,radius+.5*depth,height,radius+.5*depth,height+.5*rise,face,Color("747988"))
		_panel(i,radius+.5*depth-.023,height+.5*rise-.047,radius+.5*depth-.023,height+.5*rise,Color("b8a48c"))
	if k%3==0:
		var lip := b-a
		for pos: float in [.115,.801]:
			var p := a+lip*pos+UP*.114
			geometry.beam(p,p+lip*.084,.047,Color("ffcea0"))
	var lanes := [ .076,.924 ]
	if a.distance_to(b)>4.4:
		lanes.append(.5)
	for side: float in lanes:
		var root := a.lerp(b,side)
		var behind := c.lerp(f,side)
		if k%2==0:
			geometry.rail(root,root+UP*.97,.034,STEEL)
			geometry.beam(root,root+UP*.112,.063,DARK)
		geometry.rail(root+UP*.971,behind+UP*.971,.039,Color("acb8c5"))
		geometry.beam(root+UP*.476,behind+UP*.476,.026,STEEL)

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
