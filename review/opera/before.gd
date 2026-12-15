extends "res://memory/opera/workshop.gd"
## Approach from the square. The playable strip along the side wing is original scenery.
var spawn := Vector3(22.65,0,15)
var steps: Array[Vector3] = [
	Vector3(22.65,0.48,1.3), Vector3(22.65,1.09,-0.1),
	Vector3(22.65,1.87,-1.5), Vector3(22.65,2.64,-2.9), Vector3(22.65,3.38,-4.3)
]
var window := Vector3(22.65,3.38,-9.6)
var wide_from := Vector3(16,6.65,29)
var wide_at := Vector3(4,9.52,-1)
const SNOW := Color("eaf3ff")
const GRANITE := Color("745554")
const CREAM := Color("d9caba")
const CHALK := Color("e9e3dc")
const ASH := Color("c6cbc5")
const IRON := Color("344245")
const TEAL := Color("336056")
const PANEL := Color("533e37")

func build() -> void:
	setup()
	_evening()
	_lantern_materials()
	_square()
	_front()
	flush()
	_portal()
	flush()
	_wings()
	_side_windows()
	flush()
	_walkway()
	_fittings()
	flush()
	_avenue()
	flush()

func _evening() -> void:
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://memory/opera/plaster.gdshader")
	stone.set_shader_parameter("limestone",preload("res://memory/opera/white_plaster_02_diff_1k.jpg"))
	stone.set_shader_parameter("pores",preload("res://memory/opera/white_plaster_02_nor_gl_1k.jpg"))
	_surfaces[STONE] = stone
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://memory/opera/foyer.gdshader")
	_surfaces[GLASS] = glass
	var day = get_node_or_null("Winter")
	if day == null:
		return
	day.env.background_color = Color("e4eef6")
	day.env.ambient_light_color = Color("b2cbea")
	day.env.ambient_light_energy = 0.397
	day.env.fog_light_color = Color("e4eef6")
	day.env.fog_depth_curve = 1.53
	day.sun.rotation_degrees = Vector3(-24,58,0)
	day.sun.light_energy = 0.308
	day.sun.light_color = Color("ffddb5")
	day.sun.shadow_opacity = 0.92
	day.sun.directional_shadow_max_distance = 57.0
	day.sun.directional_shadow_split_1 = 0.058
	day.sun.directional_shadow_split_2 = 0.149
	day.sun.directional_shadow_split_3 = 0.381
	for light in day.get_children():
		if light is DirectionalLight3D and light!=day.sun:
			light.light_energy = 0.097
			light.light_color = Color("cae5ff")

func _square() -> void:
	solid(Vector3(0,-0.25,0), Vector3(180,0.5,180))
	box(Vector3(0,-0.25,0),Vector3(180,0.5,180),SNOW,ICE)
	# Broad stairs and terraced granite forecourt.
	for i in 6:
		var y := (i+1)*0.14
		var z := 5.95-i*0.36
		box(Vector3(0, y*0.5, z),Vector3(16.0,y,0.36),GRANITE,SLAB)
		box(Vector3(0, y-0.017, z+0.006),Vector3(16.02,0.036,0.37),SNOW,ICE)
		solid(Vector3(0,y*0.5,z),Vector3(16.0,y,0.36))
	for side in [-1,1]:
		var x: float = side*13.4
		box(Vector3(x,0.46,4.35),Vector3(10.8,0.92,1.0),GRANITE,SLAB)
		box(Vector3(x,0.935,4.35),Vector3(10.89,0.055,1.09),SNOW,ICE)
		solid(Vector3(x,0.48,4.35),Vector3(10.8,0.96,1.0))
	solid(Vector3(0,0.42,1.98),Vector3(39.8,0.84,3.98))
	box(Vector3(0,0.42,1.98),Vector3(39.8,0.84,3.98),GRANITE,SLAB)
	box(Vector3(0,0.823,1.98),Vector3(39.8,0.034,3.98),SNOW,ICE)

func _front() -> void:
	solid(Vector3(0,9,-30),Vector3(44,18,60))
	box(Vector3(0,9.3,-19),Vector3(44,18.6,32),CREAM)
	box(Vector3(0,6.12,-43),Vector3(42.4,12.24,16),CREAM)
	box(Vector3(0,12.29,-43),Vector3(43.1,0.17,16.3),SNOW,ICE)
	box(Vector3(0,2.35,-1.5),Vector3(44,4.70,3),ASH)
	box(Vector3(0,2.35,0.04),Vector3(44.25,4.70,0.08),ASH)
	box(Vector3(0,4.71,-1.4),Vector3(44.25,0.19,3.7),IVORY)
	for side in [-1,1]:
		box(Vector3(side * 17.0,11.6,-1.5),Vector3(10.0,13.8,3),CREAM)
	box(Vector3(0,17.4,-1.5),Vector3(24,2.4,3),CREAM)
	for i in 6:
		var x := (i-2.5)*4.8
		column(Vector3(x,9.4,-0.53),1.16,9.4,CHALK)
		box(Vector3(x,13.96,-0.58),Vector3(1.48,0.44,1.48),IVORY)
	for i in range(-2,3):
		var x := i * 4.8
		box(Vector3(x,9.45,-2.9),Vector3(3.55,9.4,0.21),DARK)

func _walkway() -> void:
	# Hand-built bench and progressively higher supports for contextual jumps.
	var bench := steps[0]
	solid(bench-Vector3.UP*0.055, Vector3(1.87,0.11,0.66))
	for i in 6:
		box(bench + Vector3(0,-0.054,0.11*(i-2.5)),Vector3(1.86,0.076,0.103),PANEL,WALNUT)
	box(bench-Vector3.UP*0.012,Vector3(1.87,0.024,0.66),SNOW,ICE)
	for side in [-1,1]:
		for z in [-0.26,0.26]:
			var foot := bench+Vector3(side*0.69,0,z)
			column(foot-Vector3.UP*0.27,0.07,0.42,IRON,PATINA)
	var base := steps[1]
	box(base-Vector3.UP*0.57,Vector3(0.74,1.04,0.74),GRANITE,SLAB)
	box(base-Vector3.UP*0.023,Vector3(0.85,0.046,0.85),SNOW,ICE)
	solid(base-Vector3.UP*0.545,Vector3(0.84,1.09,0.84))
	for i in [2,3]:
		var p := steps[i]
		box(p-Vector3.UP*0.11,Vector3(1.45,0.13,0.9),TEAL,METAL)
		box(p-Vector3.UP*0.025,Vector3(1.46,0.05,0.92),SNOW,ICE)
		solid(p-Vector3.UP*0.09,Vector3(1.45,0.18,0.92))
	var ledge := Vector3(22.48,3.38,-7.5)
	box(ledge-Vector3.UP*0.16,Vector3(1.18,0.22,7.3),CHALK)
	box(ledge-Vector3.UP*0.027,Vector3(1.18,0.054,7.3),SNOW,ICE)
	solid(ledge-Vector3.UP*0.135,Vector3(1.18,0.27,7.3))


const POSTERS := preload("res://memory/opera/posters.svg")
const CLOTH_SHADER := preload("res://memory/opera/lace.gdshader")
const GLASS_BLUE := Color("3c4655")
const INK := Color("251a21")
var _clock := 0.0
var _touch := 0.0
var _fabric: Array[ShaderMaterial] = []
var _reflection: Node3D
var _rays: OmniLight3D

func tick(dt: float) -> void:
	_clock += dt
	if get_parent().get("phase")=="curtain":
		_touch += dt
	for mat in _fabric:
		mat.set_shader_parameter("show_time",_clock)
		mat.set_shader_parameter("touch",_touch)
	if _reflection:
		var progress := fmod(_clock+5.0,12.0)/12.0
		_reflection.position.z = lerpf(16.0,-0.6,smoothstep(0.0,1.0,progress))
		_reflection.position.x = 22.65+0.14*sin(_clock*0.81)
		_rays.light_energy = sin(progress*PI)*0.43
		_glint.set_shader_parameter("strength",sin(progress*PI))

func _poster(p: Vector3,w: float,idx: int,turn := 0.0) -> void:
	var basis_local := Basis(Vector3.UP,turn)
	var origin := _root
	_root = origin*Transform3D(basis_local,p)
	var model := QuadMesh.new()
	model.size = Vector2(w,w*1.75)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = POSTERS
	paint.uv1_scale = Vector3(1.0/3.0-0.002,0.498,1)
	paint.uv1_offset = Vector3((idx%3)/3.0+0.001,0.501 if idx>=3 else 0.001,0)
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paint.roughness = 0.79
	paint.albedo_color = Color(0.94,0.92,0.88)
	paint.emission_enabled = true
	paint.emission_texture = POSTERS
	paint.emission_energy_multiplier = 0.17 if w<2.8 else 0.094
	var quad := surface_node(model,paint,_root.origin,_root.basis)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box(Vector3(0,0,-0.050),Vector3(w+0.022,w*1.75+0.038,0.038),PANEL,PLAIN)
	for s in [-1,1]:
		column(Vector3(0,s*0.874*w,-0.008),0.033,w+0.075,IRON,PATINA,Basis(Vector3.BACK,PI/2))
		if w>2.9:
			# Cable clamps on the back rail of the loggia.
			var top := Vector3(s*0.467*w,0.872*w,-0.016)
			line(top,top+Vector3(s*0.11,1.796,0.02),0.012,IRON)
			line(Vector3(s*0.47*w,-0.863*w,0),Vector3(s*0.58*w,-0.861*w,0.29),0.012,IRON)
			ball(top,Vector3.ONE*0.087,BRASS,GILT)
		else:
			box(Vector3(s*(w*0.5+0.011),0,-0.011),Vector3(0.016,1.75*w,0.032),IRON,PATINA)
	_root = origin

func _capital(p: Vector3,r: float) -> void:
	if not _mesh.has("acanthus"):
		_sculpt()
	place("acanthus",p,Vector3.ONE*r,IVORY,STONE,Basis.IDENTITY)
	for y in [0.0,0.12,0.63,0.71]:
		column(p+Vector3.UP*y*r,(1.02+0.16*y)*r,0.056*r,CHALK)
	for i in 12:
		var b := Basis(Vector3.UP,TAU*i/12)
		var center := p + (b.z*0.538+Vector3.UP*0.32)*r
		ball(center,Vector3(0.18,0.55,0.112)*r,IVORY,STONE,b*Basis(Vector3.RIGHT,0.32))
		ball(center+b.z*0.068*r+Vector3.UP*0.21*r,Vector3(0.157,0.151,0.164)*r,CHALK)
	for i in 4:
		var b := Basis(Vector3.UP,PI/4+PI/2*i)
		ball(p+(b.z*0.647+Vector3.UP*0.55)*r,Vector3(0.159,0.31,0.162)*r,IVORY,STONE,b)
	box(p+Vector3.UP*0.789*r,Vector3(1.29,0.12,1.29)*r,IVORY)

func _sculpt() -> void:
	# Rolled acanthus leaves and the paired scrolls under the corners of
	# the abacus. One continuous relief mesh is shared by every capital.
	var relief := Wire.new()
	for j in 12:
		var b := Basis(Vector3.UP,TAU*j/12)
		var leaf: Array = []
		for v in [Vector3(0,.085,.494),Vector3(0,.294,.563),Vector3(0,.48,.607),
				Vector3(0,.57,.694),Vector3(0,.49,.754),Vector3(0,.446,.719)]:
			leaf.append(b*v)
		relief.sweep(leaf,[.017,.041,.067,.053,.041,.002],9,4)
		for s in [-1,1]:
			for k in 3:
				var y := 0.202+0.078*k
				var r := 0.533+.019*k
				relief.sweep([b*Vector3(0,y-.078,r),b*Vector3(.059*s,y,r+.063),
					b*Vector3(.104*s,y+.089,r+.071),b*Vector3(.133*s,y+.068,r+.096)],
					[.018,.027,.039,.0008],7,3)
	for k in 4:
		var b := Basis(Vector3.UP,PI/4+PI/2*k)
		for s in [-1,1]:
			var path: Array=[b*Vector3(s*.084,.31,.532),b*Vector3(s*.095,.55,.609)]
			var widths: Array=[.061,.078]
			for j in 31:
				var a := PI*(-.31+2.55*j/30.0)
				var r := .134-.109*j/30.0
				path.append(b*Vector3(.088*s,.596+cos(a)*r,.784+sin(a)*r))
				widths.append(.052-.032*j/30.0 if j<30 else .001)
			relief.sweep(path,widths,8,2)
	var cast := relief.commit(self,_surface(STONE))
	_mesh["acanthus"] = cast.mesh
	cast.free()

func _portal() -> void:
	for i in range(-2,3):
		var x := i*4.8
		var base := Vector3(x,14.18,0)
		# The vaulted loggia goes back three metres, with a second arched window.
		_barrel_vault(base)
		arch(base+Vector3(0,0,0.056),1.926,0.105,0.19,CHALK)
		arch(base+Vector3(0,0,0.025),2.047,0.068,0.11,IVORY)
		for depth in [0.105,0.878,1.65,2.43]:
			arch(base+Vector3(0,0,-depth),1.871,0.088,0.091,IVORY)
		arch(base+Vector3(0,0,-2.61),1.424,0.182,0.26,CHALK)
		column(base+Vector3(0,0,-2.72),2.77,0.106,GLASS_BLUE,GLASS,Basis(Vector3.RIGHT,PI/2))
		for j in range(-2,3):
			var dx := j*0.539
			var h := sqrt(1.94-dx*dx)
			box(base+Vector3(dx,h*0.5,-2.607),Vector3(0.076,h,0.066),PANEL)
		box(base+Vector3(0,-0.032,-2.597),Vector3(2.94,0.093,0.111),PANEL)
		box(base+Vector3(0,-0.295,-2.618),Vector3(3.12,0.43,0.188),CREAM)
		box(base+Vector3(0,-0.47,-2.51),Vector3(3.27,0.072,0.118),CHALK)
		for y in [6.36,9.94,12.7]:
			var h := 2.79 if y<7 else 1.77
			var center := Vector3(x,y,-2.68)
			frame(center,2.95,h+0.04,0.176,0.21,IVORY)
			box(center,Vector3(2.84,h,0.13),GLASS_BLUE,GLASS)
			for k in range(-1,2):
				box(center+Vector3(k*0.69,0,0.12),Vector3(0.077,h,0.066),PANEL)
			box(center+Vector3(0,h*0.18,0.13),Vector3(2.92,0.082,0.081),PANEL)
		for y in [8.36,11.31]:
			box(Vector3(x,y,-2.783),Vector3(2.77,0.891,0.131),CREAM)
			frame(Vector3(x,y,-2.78),2.72,0.803,0.085,0.26,CHALK)
			frame(Vector3(x,y,-2.69),2.46,0.611,0.054,0.082,IVORY)
		for sign_x in [-1,1]:
			box(Vector3(x+sign_x*1.937,9.64,-2.775),Vector3(0.46,9.6,0.42),CHALK)
		bulb_at(Vector3(x,13.13,-1.45),Color("ffab51"),2.11,5.63)
		bulb_at(Vector3(x,6.17,-1.54),Color("ffb960"),1.85,4.33)
		if abs(i)<=1:
			_poster(Vector3(x,8.556,-0.79),3.49,i+1)
			line(Vector3(x-2.16,13.4,-0.79),Vector3(x+2.16,13.4,-0.79),0.038,IRON)
			_door(Vector3(x,2.391,0.145))
		flush()
	for i in 6:
		var x := (i-2.5)*4.8
		_capital(Vector3(x,13.054,-0.53),1.19)
		for y in [4.78,4.89,5.02]:
			column(Vector3(x,y,-0.53),1.38-(y-4.78)*0.57,0.137,IVORY)
		box(Vector3(x,4.73,-0.52),Vector3(1.47,0.153,1.56),CHALK)
		bulb_at(Vector3(x,6.21,0.54),Color("ffdb9c"),1.29,4.9)
		flush()
	_poster(Vector3(-8.66,2.576,0.17),1.47,5)
	_poster(Vector3(-10.52,2.576,0.17),1.469,4)
	_poster(Vector3(8.10,2.576,0.17),1.46,3)
	# Smaller notices beneath the ticket office glass.
	box(Vector3(10.46,2.52,0.14),Vector3(2.38,1.91,0.081),PANEL,PLAIN)
	frame(Vector3(10.46,2.52,0.144),2.35,1.92,0.079,0.158,IRON,PATINA)
	for j in 3:
		_poster(Vector3(9.747+0.718*j,2.546,0.225),0.633,[2,5,0][j])
	# Copper letters on the narrow temporary winter banner.
	box(Vector3(0,4.69,0.449),Vector3(14.55,0.96,0.085),IRON,PATINA)
	script_sign(Vector3(0,4.7,0.505),"Д О Н Б А С С      О П Е Р А",0.412,IVORY)
	for y in [4.26,5.12]:
		box(Vector3(0,y,0.491),Vector3(14.52,0.027,0.04),BRASS,GILT)

func _door(p: Vector3) -> void:
	bulb_at(p+Vector3(0,1.14,0.86),Color("ffd491"),1.07,2.86)
	frame(p,2.71,3.19,0.22,0.36,CHALK)
	box(p,Vector3(2.56,3.18,0.12),INK)
	for s in [-1,1]:
		var a := p+Vector3(s*0.57,-0.12,0.09)
		frame(a,1.094,2.718,0.106,0.12,PANEL)
		for y in [-0.75,0.58]:
			frame(a+Vector3.UP*y,0.82,1.06,0.061,0.17,PANEL)
		box(a+Vector3.UP*0.56,Vector3(0.795,1,0.09),GLASS_BLUE,GLASS)
		column(a+Vector3(-s*0.36,-0.11,0.14),0.048,0.46,BRASS,GILT)
	for i in 3:
		box(p+Vector3(0,1.69+i*0.056,0),Vector3(3.12+0.12*i,0.069,0.36+i*0.071),IVORY)
	box(p+Vector3(0,1.532,0.13),Vector3(1.42,0.047,0.22),LIGHT,LIT)

func _wings() -> void:
	for s in [-1,1]:
		var x: float = 17.99*s
		bulb_at(Vector3(x,5.77,1.33),Color("ffc165"),1.23,5.52)
		box(Vector3(x,4.87,0.36),Vector3(0.67,0.143,0.31),IRON,PATINA)
		box(Vector3(x,4.95,0.39),Vector3(0.61,0.039,0.29),LIGHT,LIT)
		box(Vector3(x,11.68,0.091),Vector3(7.50,13.94,0.219),CREAM)
		for row in 18:
			var y := 5.13+row*0.578
			for i in 6:
				var count := 5+row%2
				if i>=count:
					continue
				var w := 6.26/count
				var c := CREAM.darkened(rng.randf()*0.039)
				box(Vector3(x+(i-(count-1)*0.5)*w,y,0.201),Vector3(w-0.017,0.562,0.057),c)
		for sign_x in [-1,1]:
			var edge: float = x+sign_x*3.35
			box(Vector3(edge,10.06,0.25),Vector3(0.47,10.68,0.31),CHALK)
			for i in 5:
				box(Vector3(edge,6.41+i*1.81,0.25),Vector3(0.54,0.141,0.45),IVORY)
		box(Vector3(x,15.38,0.18),Vector3(7.56,0.231,0.72),IVORY)
		frame(Vector3(x,16.98,0.218),5.72,2.31,0.21,0.25,IVORY)
		frame(Vector3(x,12.98,0.316),1.524,1.95,0.144,0.24,IVORY)
		for y in [11.92,14.04]:
			ball(Vector3(x,y,0.45),Vector3(0.33,0.51,0.51),CHALK)
			for d in [-1,1]:
				ball(Vector3(x+d*0.161,y,0.484),Vector3(0.107,0.27,0.151),IVORY)
		for i in 2:
			_plain_window(Vector3(x+i*1.89*s-0.925*s,2.96,0.115),1.43,1.47)
		for i in 5:
			box(Vector3(x,1.38+i*0.655,0.118),Vector3(7.83,0.019,0.06),Color("9d9a8d"))
		flush()
	for y in [1.32,4.32,4.51,4.64]:
		box(Vector3(0,y,0.093),Vector3(44,0.073,0.223),CHALK)
	# Dentils below the main cornice and the higher inset parapet.
	for i in 92:
		box(Vector3((i-45.5)*0.487,18.3,0.306),Vector3(0.197,0.297,0.62),IVORY)
	for i in 5:
		box(Vector3(0,18.05+0.253*i,-2),Vector3(44.43+i*0.236,0.16,4.83+0.214*i),IVORY)
	box(Vector3(0,18.75,-1.53),Vector3(44.5,0.74,4.16),CREAM)
	box(Vector3(0,19.28,-1.53),Vector3(45.44,0.19,4.92),TEAL,METAL)
	box(Vector3(0,19.42,-1.51),Vector3(45.52,0.14,4.97),SNOW,ICE)
	_root = Transform3D(Basis.IDENTITY, Vector3(0,0.97,2.67))
	box(Vector3(0,19.91,-8.71),Vector3(30.42,2.84,8.42),CREAM)
	for i in 15:
		var x := (i-7)*1.568
		box(Vector3(x,19.79,-4.42),Vector3(0.48,1.48,0.267),IVORY)
		box(Vector3(x,20.01,-4.268),Vector3(0.153,0.302,0.121),CHALK)
	for y in [19.25,20.41,20.66,21.32]:
		box(Vector3(0,y,-4.49),Vector3(30.73,0.144,0.58),IVORY)
	box(Vector3(0,21.52,-8.51),Vector3(30.81,0.113,8.92),SNOW,ICE)
	_root = Transform3D.IDENTITY
	box(Vector3(0,22.3,-32),Vector3(27.5,7.77,11),CREAM)
	for i in 7:
		var x := (i-3)*2.65
		arch(Vector3(x,24.38,-26.44),1.13,0.124,0.26,CHALK)
		box(Vector3(x-1.30,23.16,-26.49),Vector3(0.23,2.55,0.41),IVORY)
	for y in [21.64,25.89,26.21]:
		box(Vector3(0,y,-32),Vector3(27.86,0.224,11.73),CHALK)

func _plain_window(p: Vector3,w: float,h: float) -> void:
	frame(p+Vector3.BACK*0.01,w+0.09,h+0.10,0.135,0.22,CHALK)
	box(p+Vector3.BACK*0.03,Vector3(w,h,0.09),GLASS_BLUE,GLASS)
	frame(p+Vector3.BACK*0.089,w-0.055,h-0.065,0.079,0.096,PANEL)
	box(p+Vector3.BACK*0.105,Vector3(0.044,h,0.043),PANEL)
	box(p+Vector3(0,h*0.195,0.113),Vector3(w,0.056,0.057),PANEL)
	box(p+Vector3(0,-h*0.5,0.096),Vector3(w+0.295,0.067,0.34),SNOW,ICE)


func _side_windows() -> void:
	for s in [-1,1]:
		_root = Transform3D(Basis(Vector3.UP,s*PI/2),Vector3(s*22,0,-0.01))
		box(Vector3(17.5*s,1.603,0.008),Vector3(35,3.206,0.062),ASH)
		for j in 6:
			for i in 23:
				var x: float = (0.712+i*1.35+(j%2)*0.675)*s
				box(Vector3(x,0.31+j*0.531,0.048),Vector3(1.335,0.518,0.059),ASH.darkened(rng.randf()*0.061))
		box(Vector3(15.55*s,0.292,0.082),Vector3(31.27,0.577,0.16),GRANITE,SLAB)
		for y in [0.59,3.00,3.19,3.29,11.06,11.33,17.89,18.42]:
			box(Vector3(17.5*s,y,0.078),Vector3(35.09,0.083,0.23),IVORY)
		box(Vector3(18.9*s,18.61,0.055),Vector3(32.2,0.13,0.54),TEAL,METAL)
		box(Vector3(18.9*s,18.73,0.055),Vector3(32.4,0.12,0.56),SNOW,ICE)
		for i in 5:
			for y in [2.26,6.49,10.05]:
				_plain_window(Vector3((36.95+i*2.85)*s,y,-0.79),1.42,2.1)
		for i in 2:
			var x: float = (1.493+2.056*i)*s
			_plain_window(Vector3(x,5.87,0.0),1.31,2.77)
			_plain_window(Vector3(x,9.506,0.0),1.31,2.20)
			_plain_window(Vector3(x,14.578,0.0),1.31,1.42)
		for i in 10:
			var a: float = s*(6.79+2.80*i)
			if not (s==1 and i==1):
				_plain_window(Vector3(a,4.914,0.04),1.39,2.39)
				frame(Vector3(a,6.99,0.039),1.435,1.122,0.067,0.105,IVORY)
				_plain_window(Vector3(a,9.349,0.04),1.39,2.179)
			if i>1:
				_plain_window(Vector3(a,1.781,0.084),1.37,1.79)
			for dx in [-0.88,0.88]:
				box(Vector3(a+dx,7.19,0.026),Vector3(0.103,7.30,0.15),IVORY)
			_plain_window(Vector3(a,13.55,0.04),1.72,3.23)
			arch(Vector3(a,15.151,0.1),1.16,0.122,0.23,IVORY)
			column(Vector3(a,15.14,0.06),1.64,0.15,GLASS_BLUE,GLASS,Basis(Vector3.RIGHT,PI/2))
			column(Vector3(a-1.397,13.285,0.24),0.326,3.64,CHALK)
			_capital(Vector3(a-1.397,14.811,0.235),0.365)
			column(Vector3(a-1.397,16.0,0.058),0.526,0.168,IVORY,STONE,Basis(Vector3.RIGHT,PI/2))
		if s==1:
			_sill()
			_open_window()
	_root = Transform3D.IDENTITY

func _open_window() -> void:
	var p := Vector3(9.59,4.956,0.14)
	# Walnut frame, mullions and an opening just above the snowy ledge.
	var room := ShaderMaterial.new()
	room.shader = preload("res://memory/opera/rehearsal.gdshader")
	var pane := QuadMesh.new()
	pane.size=Vector2(1.693,3.114)
	surface_node(pane,room,_root*(p+Vector3.BACK*.056),_root.basis)
	frame(p,1.83,3.203,0.142,0.254,CHALK)
	frame(p+Vector3.BACK*0.07,1.62,3.038,0.115,0.131,PANEL,WALNUT)
	frame(p+Vector3.BACK*0.11,1.524,2.966,0.041,0.062,PANEL,WALNUT)
	frame(p+Vector3.BACK*0.123,1.47,2.922,0.013,0.033,BRASS,GILT)
	box(p+Vector3(0,-1.505,.139),Vector3(1.926,.105,.224),PANEL,WALNUT)
	box(p+Vector3(0,-1.543,.178),Vector3(2.003,.036,.311),PANEL,WALNUT)
	for s in [-1,1]:
		for h in [-1.22,-.052]:
			var pintle := p+Vector3(.746*s,h,.15)
			box(pintle,Vector3(.063,.151,.021),BRASS,GILT)
			column(pintle+Vector3(-.031*s,0,.013),.032,.176,BRASS,GILT)
			for sign_y in [-1,1]:
				ball(pintle+Vector3(.014*s,.049*sign_y,.01),Vector3.ONE*.016,IRON,PATINA)
		for j in 9:
			var pos := p+Vector3((.51+.044*j)*s,-1.459,.211+rng.randf_range(-.022,.019))
			ball(pos,Vector3(.188,rng.randf_range(.011,.043),.111),SNOW,ICE)
		line(p+Vector3(.647*s,-1.445,.164),p+Vector3(.647*s,-1.424,.164),.019,BRASS,GILT)
	for j in [0.26,1.032]:
		box(p+Vector3(0,j,0.112),Vector3(1.64,0.073,0.111),PANEL,WALNUT)
	box(p+Vector3(0,0.872,0.116),Vector3(0.068,1.321,0.091),PANEL,WALNUT)
	for s in [-1,1]:
		var mat := ShaderMaterial.new()
		mat.shader = CLOTH_SHADER
		mat.set_shader_parameter("fibres",preload("res://memory/opera/velour_velvet_diff_1k.jpg"))
		mat.set_shader_parameter("edge",float(s))
		var model := PlaneMesh.new()
		model.orientation = PlaneMesh.FACE_Z
		model.size = Vector2(0.719,2.85)
		model.subdivide_width = 89
		model.subdivide_depth = 55
		var drape := surface_node(model,mat,_root*(p+Vector3(s*0.382,-0.032,0.209)),_root.basis)
		drape.extra_cull_margin = 1.0
		_fabric.append(mat)
	line(p+Vector3(-1.04,1.451,0.199),p+Vector3(1.04,1.451,0.199),0.022,BRASS)
	bulb_at(p+Vector3(0,-0.822,0.67),Color("ffb365"),1.01,4.59)

func _fittings() -> void:
	for side in [-1,1]:
		for i in 2:
			var p := Vector3(side*(9.04+7.82*i),0.94,4.37)
			_lamp(p)
			solid(p+Vector3.UP*2,Vector3(0.35,4,0.35))
	for p in [Vector3(25.47,0,4.1),Vector3(26.63,0,-7.33),Vector3(18.91,0,11.44)]:
		_lamp(p)
		solid(p+Vector3.UP*1.97,Vector3(0.327,3.94,0.327))
	# A poster column just off the open footpath.
	var poster := Vector3(21.22,0,4.726)
	_root = Transform3D(Basis(Vector3.UP,0.452),poster)
	solid(Vector3(0,1.16,0),Vector3(1.169,2.32,1.165))
	column(Vector3(0,1.18,0),1.08,2.35,IRON,PATINA)
	for j in 4:
		var b := Basis(Vector3.UP,j*PI/2)
		_poster(b.z*0.545+Vector3.UP*1.23,0.976,[3,4,0,5][j],j*PI/2)
		column(b*Vector3(0.499,1.23,0.499),0.047,2.03,BRASS,GILT)
	for y in [0.11,0.282,2.175,2.403]:
		column(Vector3(0,y,0),1.49,0.154,IRON,PATINA)
		column(Vector3(0,y+0.069,0),1.50,0.013,BRASS,GILT)
	column(Vector3(0,2.264,0),1.334,0.363,LIGHT,LIT)
	ball(Vector3(0,2.468,0),Vector3(1.576,0.425,1.576),SNOW,ICE)
	column(Vector3(0,2.69,0),0.075,0.319,IRON,PATINA)
	ball(Vector3(0,2.835,0),Vector3.ONE*0.113,BRASS,GILT)
	_root = Transform3D.IDENTITY
	# Arching cast iron under a slatted bench and the chained display plinth.
	var bench := steps[0]
	for s in [-1,1]:
		var a := bench+Vector3(s*0.723,-0.224,0)
		line(a+Vector3(0,-0.127,-0.259),a+Vector3(0,0.13,0.259),0.025,IRON)
		line(a+Vector3(0,-0.127,0.259),a+Vector3(0,0.13,-0.259),0.025,IRON)
		line(a+Vector3(0,0.116,-0.30),a+Vector3(0,0.116,0.30),0.044,IRON)
		for z in [-0.26,0.26]:
			column(a+Vector3(0,-0.231,z),0.122,0.068,IRON,PATINA)
			column(a+Vector3(0.019,0.103,z),0.138,0.052,BRASS,GILT)
		var elbow := Vector3(s*0.809,-0.104,0)
		for j in 15:
			var d1 := 0.162*Vector3(0,sin(j*PI/15),cos(j*PI/15))
			var d2 := 0.162*Vector3(0,sin((j+1)*PI/15),cos((j+1)*PI/15))
			line(bench+elbow+d1,bench+elbow+d2,0.021,IRON)
		line(bench+elbow+Vector3(0,-0.219,0.16),bench+elbow+Vector3.BACK*0.16,0.018,IRON)
	for i in [2,3]:
		var p := steps[i]
		for s in [-1,1]:
			var a := p+Vector3(-0.626,-0.15,0.371*s)
			box(a+Vector3(0,-0.274,0),Vector3(0.224,0.771,0.141),IRON,PATINA)
			for y in [-0.543,-0.064]:
				ball(a+Vector3(0.122,y,0),Vector3(0.035,0.075,0.075),BRASS,GILT)
			line(a,a+Vector3.DOWN*0.57,0.035,IRON)
			line(a+Vector3.DOWN*0.56,a+Vector3.RIGHT*1.235,0.032,IRON)
			line(a,a+Vector3.RIGHT*1.314,0.043,IRON)
			for k in 6:
				var start := a + Vector3.RIGHT*(0.206+0.154*k)
				line(start,start+Vector3.DOWN*(0.465-0.069*k),0.013,IRON)
			box(p+Vector3(-0.60,-0.863,0.371*s),Vector3(0.19,1.41,0.137),PANEL,PLAIN)
		box(p+Vector3(0.67,-0.163,0.0),Vector3(0.034,0.132,0.91),TEAL,METAL)
		box(p+Vector3(-0.606,-0.858,0),Vector3(0.125,1.388,0.741),INK,PLAIN)
		_poster_side(p)
		for s in [-1,1]:
			box(p+Vector3(0,-0.122,0.465*s),Vector3(1.46,0.021,0.032),BRASS,GILT)
	var base := steps[1]
	for y in [-0.979,-0.876,-0.203,-0.112]:
		box(base+Vector3.UP*y,Vector3(0.834,0.062,0.836),GRANITE,SLAB)
	for i in 4:
		_root = Transform3D(Basis(Vector3.UP,i*PI/2),base)
		frame(Vector3(0,-0.538,0.369),0.579,0.525,0.021,0.033,BRASS,GILT)
		box(Vector3(0,-0.538,0.375),Vector3(0.198,0.198,0.016),BRASS,GILT,Basis(Vector3.BACK,PI/4))
	_root = Transform3D.IDENTITY
	for j in 7:
		var p := Vector3(22.45,3.076,-4.13-j*1.08)
		box(p,Vector3(1.046,0.127,0.235),IVORY)
		box(p+Vector3(-0.114,-0.163,0),Vector3(0.72,0.119,0.147),CHALK,STONE,Basis(Vector3.BACK,0.37))
	for y in [3.097,3.231]:
		box(Vector3(23.09,y,-7.5),Vector3(0.039,0.046,7.32),TEAL,METAL)
	# Narrow travelling pool from the window guides the approach.
	_reflection = group_node("Window reflection",Vector3(22.65,0,14.6))
	_rays = bulb_at(Vector3(0,0.19,0),Color("ffb34e"),0.41,2.37)
	_rays.reparent(_reflection,false)
	_glint.shader = preload("res://memory/opera/glint.gdshader")
	var pane := PlaneMesh.new()
	pane.size = Vector2(1.26,3.8)
	var projection := surface_node(pane,_glint,Vector3.UP*0.004)
	projection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	projection.reparent(_reflection,false)

func _lantern_materials() -> void:
	for finish in [PATINA,GILT]:
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://memory/winter/metal.gdshader")
		enamel.set_shader_parameter("tint",Color("34505a") if finish==PATINA else Color("b18c52"))
		enamel.set_shader_parameter("polish",.39 if finish==PATINA else .67)
		enamel.set_shader_parameter("patina",preload("res://memory/winter/rusty_metal_02_Diffuse.jpg"))
		enamel.set_shader_parameter("hammered",preload("res://memory/winter/rusty_metal_02_nor_gl.jpg"))
		enamel.set_shader_parameter("grain",preload("res://memory/winter/rusty_metal_02_Rough.jpg"))
		_surfaces[finish]=enamel
	var grain:=ShaderMaterial.new()
	grain.shader=preload("res://memory/opera/walnut.gdshader")
	grain.set_shader_parameter("grain_map",preload("res://memory/winter/bark_brown_02_Diffuse.jpg"))
	_surfaces[WALNUT]=grain
	var horn := CylinderMesh.new()
	horn.radial_segments = 8
	horn.height=1.0
	horn.top_radius=0.5
	horn.bottom_radius=0.329
	_mesh["lantern"] = horn
	var crown := CylinderMesh.new()
	crown.radial_segments=8
	crown.height=1.0
	crown.top_radius=0.122
	crown.bottom_radius=0.5
	_mesh["crown"] = crown

func _lamp(p: Vector3) -> void:
	bulb_at(p+Vector3.UP*3.45,Color("ffd087"),1.01,5.74)
	var haze := QuadMesh.new()
	haze.size = Vector2(3.41,3.41)
	var flare := ShaderMaterial.new()
	flare.shader = preload("res://memory/winter/halo.gdshader")
	flare.set_shader_parameter("tint",Color("e9a458"))
	var glow := surface_node(haze,flare,p+Vector3(0,3.71,0.28))
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var iron := Wire.new()
	var snow := Wire.new()
	iron.sweep([Vector3.ZERO,Vector3.UP*.316,Vector3.UP*.64,Vector3.UP*1.1,Vector3.UP*3.29,Vector3.UP*3.76],[.149,.139,.091,.057,.046,.023],16,3)
	for y in [0.04,0.204,0.296,0.41]:
		column(p+Vector3.UP*y,0.378-y*0.302,0.103,IRON,PATINA)
	for y in [0.121,0.365,0.73,2.973,3.047,3.151,3.61]:
		column(p+Vector3.UP*y,0.17+maxf(.0,.44-y)*0.331,0.023,BRASS,GILT)
	for i in 12:
		var b := Basis(Vector3.UP,TAU*i/12)
		iron.sweep([b.z*.131+Vector3.UP*.477,b.z*.106+Vector3.UP*.689,b.z*.061+Vector3.UP*1.09,b.z*.048+Vector3.UP*2.88],
			[.011,.013,.008,.006],5,2)
		if i%3==0:
			ball(p+b.z*.107+Vector3.UP*.606,Vector3(.034,.118,.049),BRASS,GILT,b)
	for i in 5:
		var a := Vector3.UP*3.813
		if i<4:
			var dir := Basis(Vector3.UP,PI/4+i*PI/2).z
			a += dir*.494-Vector3.UP*.401
			iron.sweep([Vector3.UP*2.988,Vector3.UP*3.013+dir*.238,a-Vector3.UP*.263,a],[.038,.029,.026,.043],9,5)
			iron.sweep([Vector3.UP*3.304,Vector3.UP*3.193+dir*.281,a-Vector3.UP*.127],.017,7,5)
			iron.ring(Vector3.UP*3.124+dir*.281,dir*.102,Vector3.UP*.071,.011,19)
			iron.sweep([Vector3.UP*2.754,Vector3.UP*2.927+dir*.16,Vector3.UP*2.993+dir*.274,
				Vector3.UP*2.925+dir*.312,Vector3.UP*2.875+dir*.229,Vector3.UP*2.921+dir*.202],.013,7,4)
			snow.sweep([Vector3.UP*3.019+dir*.141,Vector3.UP*3.071+dir*.28,a-Vector3.UP*.239],[.035,.04,.019],6,4)
			ball(p+a-Vector3.UP*.123,Vector3(.102,.153,.102),BRASS,GILT)
		else:
			column(p+a-Vector3.UP*.183,.061,.44,IRON,PATINA)
		place("lantern",p+a+Vector3.UP*.212,Vector3(.361,.416,.361),Color("ffedc5"),LIT,Basis.IDENTITY)
		place("lantern",p+a-Vector3.UP*.029,Vector3(.291,.059,.291),IRON,PATINA,Basis.IDENTITY)
		for y in [0.0,0.407]:
			column(p+a+Vector3.UP*y,.28+y*.37,.049,IRON,PATINA)
			column(p+a+Vector3.UP*(y+.017),.281+y*.372,.012,BRASS,GILT)
		place("crown",p+a+Vector3.UP*.489,Vector3(.496,.133,.496),IRON,PATINA,Basis.IDENTITY)
		place("crown",p+a+Vector3.UP*.515,Vector3(.49,.121,.49),SNOW,ICE,Basis.IDENTITY)
		for j in 8:
			var radial := Basis(Vector3.UP,TAU*j/8).z
			iron.rod(a+radial*.123,a+radial*.186+Vector3.UP*.42,.009,.012,7)
			iron.rod(a+radial*.246+Vector3.UP*.40,a+radial*.054+Vector3.UP*.554,.008,.007,6)
			ball(p+a+radial*.217+Vector3.UP*.396,Vector3.ONE*.03,BRASS,GILT)
			iron.sweep([a+radial*.142+Vector3.UP*.118,a+radial*.201+Vector3.UP*.269,a+radial*.153+Vector3.UP*.326],.006,5,4)
		iron.rod(a+Vector3.UP*.552,a+Vector3.UP*.744,.044,.004,9)
		ball(p+a+Vector3.UP*.634,Vector3(.057,.092,.057),BRASS,GILT)
	iron.commit(self,_surface(PATINA),p)
	snow.commit(self,_surface(ICE),p)

var _glint := ShaderMaterial.new()

func _avenue() -> void:
	# Leave a clear line from the square to the first jump. Beyond the rail
	# silhouettes dissolve into the same depth fog as the park.
	_grove()
	var line_x := 27.01
	for i in 16:
		var p := Vector3(line_x,0,12.31-1.83*i)
		column(p+Vector3.UP*0.515,0.075,1.03,IRON,PATINA)
		ball(p+Vector3.UP*1.04,Vector3.ONE*0.117,BRASS,GILT)
		ball(p+Vector3.UP*1.082,Vector3(0.138,0.082,0.131),SNOW,ICE)
		for y in [0.20,0.79]:
			line(p+Vector3.UP*y,p+Vector3(0,y,-1.834),0.025,IRON)
		for j in 9:
			var start := p+Vector3(0,0.22,-0.203*(j+0.5))
			line(start,start+Vector3.UP*0.56,0.009,IRON)
			box(start+Vector3.UP*0.34,Vector3(0.032,0.081,0.081),BRASS,GILT,Basis(Vector3.RIGHT,PI/4))
		ball(p+Vector3(0,-0.16,-0.70),Vector3(1.6,rng.randf_range(0.63,1.07),3.51),SNOW,ICE)
	solid(Vector3(line_x,0.5,-2.62),Vector3(0.09,1,29.89))
	# Off-camera bounds stop the route extending into the unrendered back of the house.
	var bounds := StaticBody3D.new()
	bounds.collision_layer = 2
	add_child(bounds)
	for s in [-1,1]:
		for i in 2:
			var shape := BoxShape3D.new()
			shape.size = Vector3(92,5,0.32) if i==0 else Vector3(0.32,5,64)
			var col := CollisionShape3D.new()
			col.shape = shape
			col.position = Vector3(0,2.4,s*29) if i==0 else Vector3(s*34,2.4,0)
			bounds.add_child(col)

const Wire := preload("res://memory/winter/forge.gd")
const Garden := preload("res://memory/winter/garden.gd")

func _grove() -> void:
	# Continue the park's bare branches across the white transition.
	var nursery := Garden.new()
	nursery.rand.seed = 19411215
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = preload("res://memory/winter/bark_brown_02_Diffuse.jpg")
	bark.normal_enabled = true
	bark.normal_texture = preload("res://memory/winter/bark_brown_02_nor_gl.jpg")
	bark.roughness_texture = preload("res://memory/winter/bark_brown_02_Rough.jpg")
	bark.uv1_scale = Vector3(1.39,0.69,1.39)
	bark.uv1_triplanar = true
	bark.uv1_world_triplanar = true
	bark.albedo_color = Color("ac9f95")
	var trees: Array[MeshInstance3D] = []
	for i in 3:
		var wood := Wire.new()
		var snow := Wire.new()
		var trunk := Vector3(rng.randf_range(-.21,.213),rng.randf_range(1.91,2.38),rng.randf_range(-.27,.28))
		nursery.branch(wood,snow,Vector3.ZERO,trunk,0.164,5)
		for j in 6:
			var a := TAU*j/6
			var foot := Vector3(cos(a),0,sin(a))
			wood.sweep([foot*.085+Vector3.UP*.94,foot*.108+Vector3.UP*.35,foot*.26+Vector3.UP*.12,foot*.48-Vector3.UP*.05],[.033,.079,.084,.046],7,4)
		var sprout := wood.commit(self,bark)
		snow.commit(sprout,_surface(ICE))
		trees.push_back(sprout)
	nursery.free()
	var twigs := Wire.new()
	var berries := Color("91341d")
	var frost := Wire.new()
	var index := 0
	for p: Vector3 in [Vector3(26.9,0,9.43),Vector3(26.9,0,-0.51),Vector3(27.29,0,-11.30),
			Vector3(27.76,0,-14.53),Vector3(34.85,0,10.12),Vector3(35.39,0,-3.93),
			Vector3(-10.8,0,15.4),Vector3(-18.42,0,12.56),
			Vector3(29.48,0,-18.04),Vector3(34.73,0,-11.73),Vector3(31.87,0,-24.76),
			Vector3(35.12,0,-20.71),Vector3(29.11,0,3.98)]:
		var tree := trees[index%3]
		if index>=3:
			tree=tree.duplicate()
			add_child(tree)
		index+=1
		tree.position=p
		tree.rotation.y=rng.randf_range(-PI,PI)
		tree.scale=Vector3.ONE*rng.randf_range(0.94,1.28)
		solid(p+Vector3.UP*2.7,Vector3(0.36,5.4,0.36))
		ball(p,Vector3(1.33,0.37,1.52),SNOW,ICE)
		if p.x<26.0:
			continue
		for k in 6:
			var branch := p+Vector3(rng.randf_range(.15,1.46),-.12,rng.randf_range(-1.5,1.55))
			for j in 5:
				var tip := branch+Vector3(rng.randf_range(-.39,.42),rng.randf_range(.62,1.6),rng.randf_range(-.91,.86))
				var half := branch.lerp(tip,.5)+Vector3(rng.randf_range(-.17,.16),.14,.017)
				twigs.sweep([branch,half,tip],[.015,.009,.002],5,2)
				for m in 4:
					var root := half.lerp(tip,rng.randf_range(.0,.7))
					var end := root+Vector3(rng.randf_range(-.22,.19),rng.randf_range(.03,.24),rng.randf_range(-.27,.24))
					twigs.rod(root,end,.005,.001,4)
					if m==0 and rng.randf()<.31:
						for q in 7:
							ball(end+Vector3(rng.randf_range(-.046,.046),rng.randf_range(-.023,.022),rng.randf_range(-.044,.045)),Vector3.ONE*rng.randf_range(.013,.029),berries,PLAIN)
					if m%2==0:
						frost.rod(root+Vector3.UP*.008,end+Vector3.UP*.005,.008,.003,5)
	twigs.commit(self,bark)
	frost.commit(self,_surface(ICE))

func _poster_side(p: Vector3) -> void:
	# Two small display cases beneath the service canopies.
	_poster(p+Vector3(-0.499,-0.887,0),0.626,4 if p.y>2.2 else 1,PI*0.5)
	var height := p.y*0.5-0.14
	for s in [-1,1]:
		var anchor := Vector3(22.146,height,p.z+s*0.369)
		box(anchor,Vector3(0.173,height*2,0.075),IRON,PATINA)
		box(anchor-Vector3.UP*(height-0.139),Vector3(0.281,0.278,0.166),IRON,PATINA)
		for y in [0.087,0.209]:
			box(anchor-Vector3.UP*(height-y),Vector3(0.311,0.031,0.183),BRASS,GILT)
		box(anchor-Vector3.UP*(height-0.022),Vector3(0.342,0.045,0.222),GRANITE,SLAB)

func _barrel_vault(base: Vector3) -> void:
	# Continuous intrados and spandrel. Darken the return where it meets the
	# recessed entrance wall to keep depth legible from across the square.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 42
	for j in N:
		var a := PI*j/N
		var b := PI*(j+1)/N
		var n0 := Vector3(cos(a),sin(a),0)
		var n1 := Vector3(cos(b),sin(b),0)
		var x := n0*1.882
		var y := n1*1.882
		for k in [0,1,2,0,2,3]:
			var pos := [x,y,Vector3(y.x,2.19,0),Vector3(x.x,2.19,0)][k] as Vector3
			surface.set_normal(Vector3.BACK)
			surface.set_color(CREAM)
			surface.add_vertex(pos)
		for k in [0,1,2,0,2,3]:
			var deep: bool = k==1 or k==2
			surface.set_normal(-n0 if k<2 else -n1)
			surface.set_color(CREAM.darkened(0.33 if deep else 0.08))
			surface.add_vertex((x if k<2 else y)+Vector3.FORWARD*(2.94 if deep else 0.))
	for s in [-1,1]:
		box(base+Vector3(2.141*s,1.095,-1.47),Vector3(0.518,2.19,2.94),CREAM)
	surface_node(surface.commit(),_surface(STONE),base)

func _sill() -> void:
	# The close-up on the side wall is only a paw's length from the lens.
	# Restore the reveals, drip edge, brass catches and ashlar joints here.
	for j in 13:
		var y := 3.557+0.423*j
		box(Vector3(7.5,y,0.005),Vector3(7.31,0.394,0.02),CREAM)
		for x in [4.91,8.20,11.0]:
			var width := 1.53 if x<5.0 else .912
			var p := Vector3(x,y,.014)
			box(p,Vector3(width,.417,.044),CREAM)
			box(p+Vector3(0,.204,.014),Vector3(width,.012,.023),ASH)
	for x in [5.813,7.777,8.486,10.691]:
		var reveal := Vector3(x,4.941,.058)
		box(reveal,Vector3(.112,3.13,.114),IVORY)
		for s in [-1,1]:
			box(reveal+Vector3(s*.056,0,.041),Vector3(.021,3.122,.053),CHALK)
		for y in [3.437,3.517,3.576]:
			box(Vector3(x,y,.083),Vector3(.186,.054,.178),CHALK)
	var p := Vector3(6.79,4.914,.091)
	frame(p+Vector3.BACK*.06,1.25,2.284,.034,.052,PANEL,WALNUT)
	frame(p+Vector3.BACK*.088,1.209,2.248,.012,.014,BRASS,GILT)
	for s in [-1,1]:
		var timber := p+Vector3(.312*s,0,.077)
		frame(timber,.574,2.245,.034,.041,PANEL,WALNUT)
		var latch := timber+Vector3(-.25*s,-.627,.038)
		box(latch,Vector3(.032,.119,.021),BRASS,GILT)
		line(latch,latch+Vector3(0,.0,.064),.011,BRASS,GILT)
		line(latch+Vector3(0,.0,.064),latch+Vector3(.087*s,-.017,.064),.011,BRASS,GILT)
		for k in 3:
			var bracket := p+Vector3(.663*s,-.912+k*.746,.063)
			column(bracket,.026,.13,BRASS,GILT)
			box(bracket+Vector3(.032*s,0,-.013),Vector3(.071,.083,.01),BRASS,GILT)
	for i in 3:
		box(p+Vector3(0,-1.238-.029*i,.046),Vector3(1.776-.079*i,.037,.355-.043*i),CHALK)
	var lip := Wire.new()
	var above: Array = []
	var powder: Array = []
	for i in 18:
		var x := 6.08+0.087*i
		above.append(Vector3(x,3.746,.194))
		powder.append(rng.randf_range(.021,.044))
		if i%4==0:
			var chip := Vector3(x,3.75,.271)
			place("crown",chip-Vector3.UP*.021,Vector3(.022,rng.randf_range(.083,.138),.019),SNOW,ICE,Basis(Vector3.RIGHT,PI))
	# A folded zinc edge and uneven snow deposits emphasize the walkway's width.
	box(Vector3(7.49,3.312,1.059),Vector3(7.311,.038,.052),IRON,PATINA)
	for i in 12:
		box(Vector3(4.075+i*.619,3.27,1.065),Vector3(.026,.106,.064),IRON,PATINA)
	lip.sweep(above,powder,8,3,2.)
	for edge in [0.059,1.019]:
		var at_wall: bool = edge<.5
		above.clear()
		powder.clear()
		for j in (36 if at_wall else 55):
			var x := 3.87+.134*j
			var thick := .019+.017*pow(sin(x*1.801),4)+rng.randf_range(.001,.007)
			above.append(Vector3(x,3.362,edge+rng.randf_range(-.011,.011)))
			powder.append(thick*(1.71 if at_wall else 1.))
		lip.sweep(above,powder,8,3,2.)
	lip.commit(self,_surface(ICE)).transform = _root
