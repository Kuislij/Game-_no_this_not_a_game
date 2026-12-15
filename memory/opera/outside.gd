extends "res://memory/opera/workshop.gd"
## Approach from the square. The playable strip along the side wing is original scenery.
const Finish = preload("res://memory/opera/touch/finishes.gd")
const Night=preload("res://memory/winter/december.gd")
var crowd
var storm:=ShaderMaterial.new()
var crystals:=ShaderMaterial.new()
var spawn := Vector3(22.65,0,15)
var steps: Array[Vector3] = [
	Vector3(22.65,0.48,1.3), Vector3(22.65,1.09,-0.1),
	Vector3(22.65,1.87,-1.5), Vector3(22.65,2.64,-2.9), Vector3(22.65,3.38,-4.3)
]
var window := Vector3(22.65,3.38,-9.6)
var wide_from := Vector3(9.86,3.55,28.5)
var wide_at := Vector3(2.04,9.67,-1)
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
	_side_windows()
	flush()
	_walkway()
	_fittings()
	flush()
	_avenue()
	flush()
	# The poster case lights the turn. The side casement picks out the next shelf.
	# Actual local sources along the playable aisle. Lower sources represent
	# warm bounce from the glazed kiosk and the snow below the lamp.
	bulb_at(Vector3(21.924,1.59,5.202),Color("ffbb75"),1.21,4.64).light_specular=.13
	bulb_at(Vector3(21.596,1.59,1.82),Color("ffcd86"),.955,3.53)
	bulb_at(Vector3(22.31,4.79,-2.67),Color("ffd19c"),1.39,4.81)
	bulb_at(Vector3(20.63,1.81,11.61),Color("ffba70"),2.17,5.537)
	bulb_at(Vector3(20.76,1.08,14.22),Color("ffbf76"),1.32,4.32)
	bulb_at(Vector3(24.68,1.88,7.53),Color("ffd791"),1.03,4.39)
	for x in [-4.8,0.,4.8]:
		bulb_at(Vector3(x,3.15,1.35),Color("ffbf70"),2.17,5.09)
	for point:OmniLight3D in find_children("*","OmniLight3D",true,false):
		point.light_cull_mask=1
	if get_parent().get("player") and not "--review-models" in OS.get_cmdline_user_args():
		crowd=preload("res://memory/opera/crowd.gd").new()
		add_child(crowd)
		crowd.build(get_parent().player)

func _evening() -> void:
	_surfaces[STONE] = Finish.plaster()
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://memory/opera/foyer.gdshader")
	_surfaces[GLASS] = glass
	var day = get_node_or_null("Winter")
	if day == null:
		return
	Night.night(day.env,false)
	day.env.ambient_light_color=Color("a7bddc")
	day.env.ambient_light_energy=.227
	day.env.fog_light_color=Color("355070")
	day.env.fog_light_energy=.95
	day.env.fog_sky_affect=.0
	day.env.fog_depth_curve=1.28
	day.sun.rotation_degrees=Vector3(-36,139,0)
	day.sun.light_energy=.223
	day.sun.light_color=Color("92c3ff")
	day.sun.shadow_opacity=.69
	day.sun.directional_shadow_max_distance=39.
	day.sun.directional_shadow_split_1=.089
	day.sun.directional_shadow_split_2=.195
	day.sun.directional_shadow_split_3=.44
	for light in day.get_children():
		if light is DirectionalLight3D and light!=day.sun:
			light.rotation_degrees=Vector3(-16,113,0)
			light.light_energy=.115
			light.light_color=Color("98c4ee")
	var veil:=QuadMesh.new()
	veil.size=Vector2(2,2)
	storm.shader=preload("res://memory/opera/storm.gdshader")
	storm.set_shader_parameter("field",Night.clouds())
	storm.render_priority=-94
	var air:=surface_node(veil,storm,Vector3.ZERO)
	air.extra_cull_margin=300.
	air.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.visible=not "--plain" in OS.get_cmdline_user_args() and not "--review-models" in OS.get_cmdline_user_args()

	var spray:=MultiMeshInstance3D.new()
	var flakes:=MultiMesh.new()
	flakes.transform_format=MultiMesh.TRANSFORM_3D
	flakes.use_colors=true
	flakes.use_custom_data=true
	flakes.mesh=QuadMesh.new()
	flakes.instance_count=7264
	var gen:=RandomNumberGenerator.new()
	gen.seed=721
	for i in flakes.instance_count:
		flakes.set_instance_transform(i,Transform3D.IDENTITY)
		flakes.set_instance_color(i,Color.WHITE)
		flakes.set_instance_custom_data(i,Color(gen.randf(),gen.randf(),gen.randf(),gen.randf()))
	spray.multimesh=flakes
	crystals.shader=preload("res://memory/opera/skitter.gdshader")
	spray.material_override=crystals
	spray.extra_cull_margin=160.
	spray.visible=air.visible
	spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)

func weather(phase:String,age:float,gust:float,day):
	var reveal:=1.-smoothstep(1.85,7.5,age) if phase=="wide" else 0.
	storm.set_shader_parameter("wind",day.snow.travel)
	storm.set_shader_parameter("gust",gust)
	crystals.set_shader_parameter("gust",gust)
	crystals.set_shader_parameter("age",day.snow.clock)
	crystals.set_shader_parameter("wind",day.snow.travel)
	storm.set_shader_parameter("reveal",reveal)
	storm.set_shader_parameter("entry",1.-smoothstep(.46,2.17,age) if phase=="wide" else 0.)
	day.env.fog_depth_begin=lerpf(2.4,22.,reveal)
	day.env.fog_depth_end=lerpf(28.-gust*9.,74.,reveal)
	day.env.fog_light_color=Color("283d5b").lerp(Color("445d7c"),gust)

func _square() -> void:
	solid(Vector3(0,-0.25,0), Vector3(180,0.5,180))
	var paving := ShaderMaterial.new()
	paving.shader = preload("res://memory/opera/paving.gdshader")
	paving.set_shader_parameter("setts_rgb", preload("res://memory/opera/thaw/setts_rgb.jpg"))
	paving.set_shader_parameter("setts_n", preload("res://memory/opera/thaw/setts_n.jpg"))
	paving.set_shader_parameter("setts_rah", preload("res://memory/opera/thaw/setts_rah.jpg"))
	paving.set_shader_parameter("press_crh", preload("res://memory/opera/thaw/press_crh.jpg"))
	paving.set_shader_parameter("press_n", preload("res://memory/opera/thaw/press_n.jpg"))
	paving.set_shader_parameter("loose_crh", preload("res://memory/opera/thaw/loose_crh.jpg"))
	paving.set_shader_parameter("loose_n", preload("res://memory/opera/thaw/loose_n.jpg"))
	paving.set_shader_parameter("traffic", preload("res://memory/opera/thaw/traffic.jpg"))
	paving.set_shader_parameter("bases",Vector4(steps[0].x,steps[0].z,steps[1].x,steps[1].z))
	var plinth := ShaderMaterial.new()
	plinth.shader = preload("res://memory/opera/thaw/plinth.gdshader")
	plinth.set_shader_parameter("plinth_rgb", preload("res://memory/opera/thaw/plinth_rgb.jpg"))
	plinth.set_shader_parameter("plinth_n", preload("res://memory/opera/thaw/plinth_n.jpg"))
	plinth.set_shader_parameter("plinth_rah", preload("res://memory/opera/thaw/plinth_rah.jpg"))
	_surfaces[SLAB] = plinth
	var square:=PlaneMesh.new()
	square.size=Vector2(180.,180.)
	var road:=surface_node(square,paving,Vector3.ZERO)
	road.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var front:=preload("res://memory/opera/portico.glb").instantiate()
	add_child(front)
	var surfaces:={}
	for part:MeshInstance3D in front.find_children("*","MeshInstance3D"):
		var key:=part.name.get_slice("_",1)
		if key not in surfaces:
			var mat:StandardMaterial3D=part.mesh.surface_get_material(0)
			match key:
				"Opal": surfaces[key]=_surface(LIT)
				"Granite": surfaces[key] = _surface(SLAB)
				"Ice": surfaces[key]=preload("res://memory/winter/snow.tres")
				"Amber","Glaze":
					var window_mat:=ShaderMaterial.new()
					window_mat.shader=preload("res://memory/opera/loggia.gdshader")
					window_mat.set_shader_parameter("lamps",1. if key=="Amber" else .18)
					surfaces[key]=window_mat
				_:
					var plaster:=ShaderMaterial.new()
					plaster.shader=preload("res://memory/opera/portico.gdshader")
					plaster.set_shader_parameter("plaster",preload("res://memory/opera/white_plaster_02_diff_1k.jpg"))
					plaster.set_shader_parameter("detail",preload("res://memory/opera/white_plaster_02_nor_gl_1k.jpg"))
					plaster.set_shader_parameter("tint",mat.albedo_color)
					plaster.set_shader_parameter("copper",key in ["Bronze","Slate"])
					surfaces[key]=plaster
		part.material_override=surfaces[key]
		part.lod_bias=2.8
		part.layers=2


func _walkway() -> void:
	# Hand-built bench and progressively higher supports for contextual jumps.
	var bench := steps[0]
	solid(bench-Vector3.UP*0.055, Vector3(1.87,0.11,0.66))
	for i in 6:
		box(bench + Vector3(0,-0.054,0.11*(i-2.5)),Vector3(1.86,0.076,0.103),PANEL,WALNUT)
	surface_node(Finish.drift_mesh(),_surface(Finish.SEAT),bench)
	for side in [-1,1]:
		for z in [-0.26,0.26]:
			var foot := bench+Vector3(side*.723,0,z)
			column(foot-Vector3.UP*.268,.069,.407,IRON,PATINA)
			column(foot-Vector3.UP*.415,.089,.079,IRON,PATINA)
			column(foot-Vector3.UP*.409,.102,.008,IRON,METAL)
			column(foot-Vector3.UP*.384,.094,.009,BRASS,GILT)
	var base := steps[1]
	box(base-Vector3.UP*1.065,Vector3(.864,.108,.864),GRANITE,SLAB)
	box(base-Vector3.UP*0.57,Vector3(0.74,1.04,0.74),GRANITE,SLAB)
	box(base-Vector3.UP*0.023,Vector3(0.85,0.046,0.85),SNOW,Finish.DRIFT)
	solid(base-Vector3.UP*0.545,Vector3(0.84,1.09,0.84))
	for i in [2,3]:
		var p := steps[i]
		box(p-Vector3.UP*0.11,Vector3(1.45,0.13,0.9),TEAL,METAL)
		box(p-Vector3.UP*0.025,Vector3(1.46,0.05,0.92),SNOW,Finish.DRIFT)
		solid(p-Vector3.UP*0.09,Vector3(1.45,0.18,0.92))
	var ledge := Vector3(22.48,3.38,-7.5)
	box(ledge-Vector3.UP*0.16,Vector3(1.18,0.22,7.3),CHALK)
	box(ledge-Vector3.UP*0.027,Vector3(1.18,0.054,7.3),SNOW,Finish.DRIFT)
	solid(ledge-Vector3.UP*0.135,Vector3(1.18,0.27,7.3))


const POSTERS := preload("res://memory/opera/posters.svg")
const CLOTH_SHADER := preload("res://memory/opera/lace.gdshader")
const GLASS_BLUE := Color("3c4655")
const INK := Color("251a21")
var banners:Array[ShaderMaterial]=[]
var _clock := 0.0
var _touch := 0.0
var _fabric: Array[ShaderMaterial] = []
var _reflection: Node3D
var _rays: OmniLight3D

func tick(dt: float) -> void:
	_clock += dt
	for i in banners.size(): banners[i].set_shader_parameter("mark",_clock+i*.8)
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
	var surface:Material=paint
	if w>2.9:
		model.subdivide_width=47
		model.subdivide_depth=58
		var satin:=ShaderMaterial.new()
		satin.shader=preload("res://memory/opera/banner.gdshader")
		satin.set_shader_parameter("ink",POSTERS)
		satin.set_shader_parameter("panel",Vector2(paint.uv1_offset.x,paint.uv1_offset.y))
		banners.append(satin)
		surface=satin
	var quad := surface_node(model,surface,_root.origin,_root.basis)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if w<2.9: box(Vector3(0,0,-0.050),Vector3(w+0.022,w*1.75+0.038,0.038),PANEL,PLAIN)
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
	# Projection pools are local to the individual recessed vaults.
	for i in range(-2,3):
		var x := i*4.8
		bulb_at(Vector3(x,13.89,-1.69),Color("ffb762"),1.76,4.82)
		bulb_at(Vector3(x,7.36,-1.49),Color("ffc576"),1.43,5.32)
		if abs(i)<=1:
			_poster(Vector3(x,8.52,-.72),3.49,i+1)
			line(Vector3(x-2.16,13.4,-.79),Vector3(x+2.16,13.4,-.79),.038,IRON)
			bulb_at(Vector3(x,3.97,.78),Color("ffe7bf"),1.11,3.31)
	for i in 6:
		bulb_at(Vector3((i-2.5)*4.8,6.72,.76),Color("ffdaaf"),.87,5.02)
	for s in [-1,1]:
		var x:float=17.99*s
		bulb_at(Vector3(x,5.41,1.31),Color("ffb459"),1.53,5.79)
		box(Vector3(x,4.87,.36),Vector3(.67,.143,.31),IRON,PATINA)
		box(Vector3(x,4.95,.39),Vector3(.61,.039,.29),LIGHT,LIT)
	_poster(Vector3(-8.66,2.576,0.17),1.47,5)
	_poster(Vector3(-10.52,2.576,0.17),1.469,4)
	_poster(Vector3(8.10,2.576,0.17),1.46,3)
	# Smaller notices beneath the ticket office glass.
	box(Vector3(10.46,2.52,0.14),Vector3(2.38,1.91,0.081),PANEL,PLAIN)
	frame(Vector3(10.46,2.52,0.144),2.35,1.92,0.079,0.158,IRON,PATINA)
	for j in 3:
		_poster(Vector3(9.747+0.718*j,2.546,0.225),0.633,[2,5,0][j])
	# Copper letters on the narrow temporary winter banner.
	box(Vector3(0,4.69,0.521),Vector3(14.55,0.96,0.085),IRON,PATINA)
	script_sign(Vector3(0,4.7,0.577),"Д О Н Б А С С      О П Е Р А",0.412,IVORY)
	for y in [4.26,5.12]:
		box(Vector3(0,y,0.563),Vector3(14.52,0.027,0.04),BRASS,GILT)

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
		var sill := Finish.sill_mesh(s,rng)
		surface_node(sill,_surface(Finish.DRIFT),_root*(p-Vector3.UP*1.4525),_root.basis)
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
			column(a+Vector3(0,0.103,z),0.113,0.052,BRASS,GILT)
			column(a+Vector3(0,0.072,z),0.086,0.014,IRON,METAL)
		# Pin the diagonal braces together. The ends meet the post centre.
		line(a-Vector3.RIGHT*.041,a+Vector3.RIGHT*.041,.031,IRON,PATINA)
		for face in [-1,1]:
			ball(a+Vector3(.041*face,0,0),Vector3(.018,.04,.04),BRASS,GILT)
		# A continuous bent rod returns to the transverse rail below the seat.
		# The original individual cylinders left a visible seam at each joint.
		var elbow := Vector3(s*.809,-.104,0.)
		var hoop := Wire.new()
		var curve := [Vector3(-s*.135,-.034,.162), Vector3(-s*.022,-.034,.162)]
		for j in 17:
			curve.append(.162*Vector3(0,sin(j*PI/16),cos(j*PI/16)))
		curve.append_array([Vector3(-s*.022,-.034,-.162), Vector3(-s*.135,-.034,-.162)])
		hoop.sweep(curve,.021,16,3)
		hoop.commit(self,_surface(METAL),bench+elbow)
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
	_surfaces[WALNUT] = Finish.timber()
	_surfaces[PATINA] = Finish.metal(Color("294047"))
	_surfaces[GILT] = Finish.metal(Color("ae8552"),true)
	_surfaces[METAL] = Finish.metal(Color("30514f"),false,true)
	_surfaces[Finish.DRIFT] = Finish.frost()
	_surfaces[Finish.SEAT] = Finish.frost(true)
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
	bulb_at(p+Vector3.UP*3.63,Color("ffbf77"),2.44,6.85)
	var haze := QuadMesh.new()
	haze.size = Vector2(3.41,3.41)
	var flare := ShaderMaterial.new()
	flare.shader = preload("res://memory/winter/halo.gdshader")
	flare.set_shader_parameter("tint",Color("e9a458"))
	flare.render_priority=-99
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

func _avenue_lights() -> void:
	# Two receding pools show the direction of the avenue at the window.
	# Very simple silhouettes outside the fence, no extra point lights.
	var halo:=QuadMesh.new()
	halo.size=Vector2.ONE*3.1
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://memory/winter/halo.gdshader")
	glow.set_shader_parameter("tint",Color("d69147"))
	glow.render_priority=-99
	for p:Vector3 in [Vector3(26.76,0,-18.48),Vector3(26.75,0,-29.65),Vector3(33.64,0,-25.34)]:
		column(p+Vector3.UP*1.77,.112,3.54,IRON,PATINA)
		column(p+Vector3.UP*3.54,.48,.12,IRON,PATINA)
		var at:=p+Vector3.UP*3.81
		column(at,.327,.43,Color("ffd49a"),LIT)
		column(at+Vector3.UP*.28,.526,.15,IRON,PATINA)
		ball(at+Vector3.UP*.34,Vector3(.279,.103,.279),SNOW,ICE)
		for j in 4:
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,j*PI*.5+.76)
			line(at+dir*.17-Vector3.UP*.23,at+dir*.21+Vector3.UP*.24,.021,IRON)
		var flare:=surface_node(halo,glow,at+Vector3.BACK*.23)
		flare.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _avenue() -> void:
	# Leave a clear line from the square to the first jump. Beyond the rail
	# silhouettes dissolve into the same depth fog as the park.
	_grove()
	_avenue_lights()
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
