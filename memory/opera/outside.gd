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
	bulb_at(Vector3(21.924,1.59,5.202),Color("ffcf9f"),1.10,4.64).light_specular=.13
	bulb_at(Vector3(21.596,1.59,1.82),Color("ffdbb0"),.915,3.53)
	bulb_at(Vector3(22.31,4.79,-2.67),Color("ffddba"),1.29,4.81)
	bulb_at(Vector3(20.63,1.81,11.61),Color("ffd19b"),1.89,5.537)
	bulb_at(Vector3(20.76,1.08,14.22),Color("ffd6aa"),1.08,4.32)
	bulb_at(Vector3(24.68,1.88,7.53),Color("ffe0af"),.96,4.39)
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
	var square:=preload("res://memory/opera/craft/square.scn").instantiate()
	add_child(square)
	for road:MeshInstance3D in square.get_children():
		road.material_override=paving
	# Each visual riser and its cap are bevelled in Blender. Bounds stay exact.
	for i in 6:
		var y := (i+1)*0.14
		var z := 5.95-i*0.36
		solid(Vector3(0,y*0.5,z),Vector3(16.0,y,0.36))
	for side in [-1,1]:
		var x: float = side*13.4
		solid(Vector3(x,0.48,4.35),Vector3(10.8,0.96,1.0))
	solid(Vector3(0,0.42,1.98),Vector3(39.8,0.84,3.98))
	_install_stonework()

func _install_stonework() -> void:
	var model := preload("res://memory/opera/craft/carved.glb").instantiate()
	add_child(model)
	var ice := ShaderMaterial.new()
	ice.shader = preload("res://memory/opera/craft/ice.gdshader")
	var warm := StandardMaterial3D.new()
	warm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	warm.albedo_color = Color("ffce88")
	var chalk := StandardMaterial3D.new()
	chalk.uv1_triplanar = true
	chalk.uv1_world_triplanar = true
	chalk.albedo_texture=preload("res://memory/opera/white_plaster_02_diff_1k.jpg")
	chalk.normal_enabled=true
	chalk.normal_texture=preload("res://memory/opera/white_plaster_02_nor_gl_1k.jpg")
	chalk.normal_scale=.36
	chalk.roughness=.83
	var snow := ShaderMaterial.new()
	snow.shader=preload("res://memory/opera/craft/windpack.gdshader")
	snow.set_shader_parameter("loose_crh",preload("res://memory/opera/thaw/loose_crh.jpg"))
	snow.set_shader_parameter("loose_n",preload("res://memory/opera/thaw/loose_n.jpg"))
	snow.set_shader_parameter("press_crh",preload("res://memory/opera/thaw/press_crh.jpg"))
	var mats := {
		"Stone":_surface(SLAB), "Chalk":chalk,
		"Warm":warm, "Glaze":ice, "Powder":snow
	}
	mats.merge(preload("res://memory/opera/patina/patina.gd").finishes())
	var skyline := preload("res://memory/opera/craft/terrace.glb").instantiate()
	add_child(skyline)
	for mass:MeshInstance3D in skyline.find_children("*","MeshInstance3D",true,false):
		if mass.name=="Windows":
			var windows:=ShaderMaterial.new()
			windows.shader=preload("res://memory/opera/craft/windows.gdshader")
			mass.material_override=windows
		else:
			var distant:=StandardMaterial3D.new()
			distant.vertex_color_use_as_albedo=true
			distant.vertex_color_is_srgb=false
			distant.roughness=.92
			mass.material_override=distant
		mass.layers=2
		mass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for item:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var key:=item.name.get_slice("_",1)
		item.material_override=mats[key]
		if key in ["Glaze","Warm"] or item.name=="Gutter_Powder":
			item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

var _wing:CollisionShape3D
var _lip:CollisionShape3D

func _front() -> void:
	solid(Vector3(0,9,-30),Vector3(44,18,60))
	_wing=_body.get_child(-1)
	# Taper the approach to the projecting moulding. Guide the walking
	# capsule clear of the brass trim, including room for the front toes.
	for side in [-1,1]:
		solid(Vector3(22.43,3.449,-9.6+.835*side),Vector3(.291,.138,.320),Basis(Vector3.UP,-side*.284))
	solid(Vector3(22.307,3.449,-9.6),Vector3(.614,.138,1.46))
	_lip=_body.get_child(-1)
	preload("res://memory/opera/architecture/facade.gd").mount(self,_surface(SLAB),_surface(LIT))

func _walkway() -> void:
	# Hand-built bench and progressively higher supports for contextual jumps.
	var bench := steps[0]
	solid(bench-Vector3.UP*0.055, Vector3(1.87,0.11,0.66))
	var base := steps[1]
	solid(base-Vector3.UP*0.545,Vector3(0.84,1.09,0.84))
	for i in [2,3]:
		var p := steps[i]
		solid(p-Vector3.UP*0.09,Vector3(1.45,0.18,0.92))
	var ledge := Vector3(22.48,3.38,-7.5)
	solid(ledge-Vector3.UP*0.135,Vector3(1.18,0.27,7.3))

const POSTERS := preload("res://memory/opera/posters.svg")
const CLOTH_SHADER := preload("res://memory/opera/lace.gdshader")
const GLASS_BLUE := Color("3c4655")
const INK := Color("251a21")
var banners:Array[ShaderMaterial]=[]
var _clock := 0.0
var _fabric: Array[ShaderMaterial] = []
var _reflection: Node3D
var _rays: OmniLight3D

func tick(dt: float) -> void:
	_clock += dt
	for i in banners.size(): banners[i].set_shader_parameter("mark",_clock+i*.8)
	var episode:=get_parent()
	var touch:float=episode.t if episode.get("phase")=="curtain" else .0
	for mat in _fabric:
		mat.set_shader_parameter("show_time",_clock)
		mat.set_shader_parameter("touch",touch)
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
	elif w<1.01:
		var glazing:=ShaderMaterial.new()
		glazing.shader=preload("res://memory/opera/craft/marquee.gdshader")
		glazing.set_shader_parameter("ink",POSTERS)
		glazing.set_shader_parameter("panel",Vector2(paint.uv1_offset.x,paint.uv1_offset.y))
		glazing.set_shader_parameter("frost",preload("res://memory/opera/thaw/loose_crh.jpg"))
		glazing.set_shader_parameter("frost_n",preload("res://memory/opera/thaw/loose_n.jpg"))
		surface=glazing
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

func _side_windows() -> void:
	# The static wall, reveals and fittings are in the facade. Preserve the
	# sequence consumed by the two original 6 × 23 courses of tinted stone.
	for i in 276:
		rng.randf()
	_root = Transform3D(Basis(Vector3.UP,PI/2),Vector3(22,0,-0.01))
	_open_window()
	_root = Transform3D.IDENTITY

# Open the recess and use the exact landing surface for the crossing.
func open_casement() -> void:
	_wing.shape.size.x=42.4
	_wing.position.x=-.8
	for side in [-1,1]:
		var z:float=-9.6+side*.712
		var end:=.0 if side>0 else -60.
		solid(Vector3(21.2,9.,(z+end)*.5),Vector3(1.6,18.,absf(end-z)))
	solid(Vector3(21.2,1.759,-9.6),Vector3(1.6,3.518,1.424))
	solid(Vector3(21.2,12.2,-9.6),Vector3(1.6,11.6,1.424))
	_lip.shape.size=Vector3(.392,.08,1.424)
	_lip.position=Vector3(22.196,3.478,-9.6)

# Recess the rehearsal backdrop beyond the landing, with a returned
# timber lining and a flush, brass-edged sill over the outer moulding.
func _reveal() -> void:
	var centre:=Vector3(9.59,4.956,-.22)
	box(Vector3(9.59,3.468,-.612),Vector3(2.1,.08,2.008),PANEL,WALNUT)
	for i in 12:
		box(Vector3(9.59,3.509,-1.522+i*.166),Vector3(2.1 if i<6 else 1.454,.018,.166),PANEL,WALNUT)
	line(Vector3(8.863,3.51,.391),Vector3(10.317,3.51,.391),.008,BRASS,GILT)
	box(centre+Vector3.UP*1.478,Vector3(1.56,.078,1.29),PANEL,WALNUT)
	for side in [-1,1]:
		var jamb:Vector3=centre+Vector3.RIGHT*side*.755
		box(jamb,Vector3(.086,2.94,1.29),PANEL,WALNUT)
		for h in [-1.4,-1.274,.235,1.39]:
			box(jamb+Vector3(-side*.047,h,0),Vector3(.022,.058,1.29),PANEL,WALNUT)
			box(jamb+Vector3(-side*.060,h+.009,0),Vector3(.008,.009,1.29),BRASS,GILT)
		for depth in [.49,.12,-.25,-.61]:
			box(jamb+Vector3(-side*.046,-.52,depth),Vector3(.02,1.45,.048),PANEL,WALNUT)
		box(Vector3(9.59+side*1.03,4.956,-1.23),Vector3(.048,2.95,.916),WINE,VELVET)
		var end:Vector3=jamb-Vector3.BACK*.635
		box(end,Vector3(.192,2.91,.121),PANEL,WALNUT)
		for h in [-1.25,-1.23,-.83,-.79,.24,.31]:
			box(end+Vector3.UP*h,Vector3(.206,.012,.135),BRASS,GILT)
	# A gallery beyond the two deep reveals. The brass rail and lit
	# sconces pick up real parallax as we cross the sill with Ember.
	var rail:=Vector3(9.59,3.52,-1.589)
	for h in [.021,.392,.518]:
		box(rail+Vector3.UP*h,Vector3(2.16,.031,.048),PANEL,WALNUT)
		line(rail+Vector3(-1.08,h+.016,0),rail+Vector3(1.08,h+.016,0),.009,BRASS,GILT)
	for i in range(-6,7):
		var foot:=rail+Vector3.RIGHT*i*.168
		column(foot+Vector3.UP*.266,.023,.518,IRON,PATINA)
		for h in [.051,.308,.453]:
			ball(foot+Vector3.UP*h,Vector3(.038,.062,.038),BRASS,GILT)
		if i<6:
			arch(foot+Vector3(.084,.276,0),.084,.008,.013,BRASS,GILT,10)
			for s in [.004,.164]:
				column(foot+Vector3(s,.148,0),.009,.255,BRASS,GILT)
		if absi(i)==3:
			column(foot+Vector3.UP*.562,.056,.091,BRASS,GILT)
			ball(foot+Vector3.UP*.671,Vector3(.141,.176,.141),LIGHT,LIT)
			var flare:=ShaderMaterial.new()
			flare.shader=preload("res://memory/winter/halo.gdshader")
			flare.set_shader_parameter("tint",Color("ffb854"))
			var haze:=QuadMesh.new()
			haze.size=Vector2(.556,.556)
			surface_node(haze,flare,_root*(foot+Vector3(.0,.671,.075))).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bulb_at(foot+Vector3.UP*.653,Color("ffb96a"),.29,1.18).light_specular=.22
	var room := ShaderMaterial.new()
	room.shader = preload("res://memory/opera/rehearsal.gdshader")
	var pane := QuadMesh.new()
	pane.size=Vector2(4.85,4.38)
	surface_node(pane,room,_root*(centre+Vector3.FORWARD*2.85),_root.basis)
	bulb_at(centre+Vector3(0,-.51,-.42),Color("ffd098"),.99,2.36).light_specular=.32

func _open_window() -> void:
	var p := Vector3(9.59,4.956,0.14)
	# Walnut frame, mullions and an opening just above the snowy ledge.
	_reveal()
	for s in [-1,1]:
		var sill := Finish.sill_mesh(s,rng)
		surface_node(sill,_surface(Finish.DRIFT),_root*(p-Vector3.UP*1.4525),_root.basis)
		line(p+Vector3(.647*s,-1.445,.164),p+Vector3(.647*s,-1.424,.164),.019,BRASS,GILT)
	var linen := preload("res://memory/opera/architecture/voile.glb").instantiate()
	var fabric: Mesh = linen.find_children("*","MeshInstance3D",true,false)[0].mesh
	linen.free()
	for s in [-1,1]:
		var mat := ShaderMaterial.new()
		mat.shader = CLOTH_SHADER
		mat.set_shader_parameter("weft",preload("res://memory/opera/prima/satin.png"))
		mat.set_shader_parameter("fibres",preload("res://memory/opera/velour_velvet_diff_1k.jpg"))
		mat.set_shader_parameter("edge",float(s))
		var drape := surface_node(fabric,mat,_root*(p+Vector3(s*0.382,-0.032,0.209)),_root.basis)
		drape.visibility_range_end = 16.0
		drape.lod_bias = 1.24
		drape.extra_cull_margin = 1.0
		_fabric.append(mat)
	line(p+Vector3(-1.04,1.451,0.199),p+Vector3(1.04,1.451,0.199),0.022,BRASS)
	bulb_at(p+Vector3(0,-0.822,0.67),Color("ffc884"),.96,4.59)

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
	for j in 4:
		var b := Basis(Vector3.UP,j*PI/2)
		_poster(b.z*0.545+Vector3.UP*1.23,0.976,[3,4,0,5][j],j*PI/2)
	_root = Transform3D.IDENTITY
	for i in [2,3]:
		_poster_side(steps[i])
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
	var castings := preload("res://memory/opera/street/foundry.gd").new()
	castings.name = "Street"
	add_child(castings)

func _lamp(p: Vector3) -> void:
	bulb_at(p+Vector3.UP*3.63,Color("ffd199"),2.18,6.85)
	var haze := QuadMesh.new()
	haze.size = Vector2(2.84,2.84)
	var flare := ShaderMaterial.new()
	flare.shader = preload("res://memory/winter/halo.gdshader")
	flare.set_shader_parameter("tint",Color("dfab70"))
	flare.render_priority=-99
	var glow := surface_node(haze,flare,p+Vector3(0,3.71,0.28))
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_node("Street").lamp(p)

var _glint := ShaderMaterial.new()

func _avenue_lights() -> void:
	# Two receding pools show the direction of the avenue at the window.
	# Reuse the same castings at a lower LOD beyond the rail.
	var halo:=QuadMesh.new()
	halo.size=Vector2.ONE*3.1
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://memory/winter/halo.gdshader")
	glow.set_shader_parameter("tint",Color("d69147"))
	glow.render_priority=-99
	for p:Vector3 in [Vector3(26.76,0,-18.48),Vector3(26.75,0,-29.65),Vector3(33.64,0,-25.34)]:
		get_node("Street").lamp(p,true)
		var at:=p+Vector3.UP*3.77
		var flare:=surface_node(halo,glow,at+Vector3.BACK*.23)
		flare.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _avenue() -> void:
	# Leave a clear line from the square to the first jump. Beyond the rail
	# silhouettes dissolve into the same depth fog as the park.
	_grove()
	_avenue_lights()
	var line_x := 27.01
	get_node("Street").square(steps[0],line_x)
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


func _grove() -> void:
	var trees: Array[Vector3] = [Vector3(26.9,0,9.43),Vector3(26.9,0,-0.51),Vector3(27.29,0,-11.30),
			Vector3(27.76,0,-14.53),Vector3(34.85,0,10.12),Vector3(35.39,0,-3.93),
			Vector3(-10.8,0,15.4),Vector3(-18.42,0,12.56),
			Vector3(29.48,0,-18.04),Vector3(34.73,0,-11.73),Vector3(31.87,0,-24.76),
			Vector3(35.12,0,-20.71),Vector3(29.11,0,3.98)]
	get_node("Street").grove(trees)
	for p in trees:
		solid(p+Vector3.UP*2.7,Vector3(0.36,5.4,0.36))

func _poster_side(p: Vector3) -> void:
	# Two small display cases beneath the service canopies.
	_poster(p+Vector3(-0.499,-0.887,0),0.626,4 if p.y>2.2 else 1,PI*0.5)
