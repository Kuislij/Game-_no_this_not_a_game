extends Node3D
const Wire := preload("res://memory/winter/forge.gd")
const snow := preload("res://memory/winter/snow.tres")
const UP := Vector3.UP
const RT := Vector3.RIGHT
const BK := Vector3.BACK
var rand := RandomNumberGenerator.new()
var bark := StandardMaterial3D.new()
var plank:=ShaderMaterial.new()
var bulb := StandardMaterial3D.new()
var iron: ShaderMaterial
var brass: ShaderMaterial
var foglight := ShaderMaterial.new()
var shade := StandardMaterial3D.new()

func build(park):
	rand.seed=66352
	plank.shader=preload("res://memory/winter/wood.gdshader")
	plank.set_shader_parameter("pine_rgb",preload("res://memory/opera/touch/pine_rgb.jpg"))
	plank.set_shader_parameter("pine_rao",preload("res://memory/opera/touch/pine_rao.jpg"))
	plank.set_shader_parameter("pine_n",preload("res://memory/opera/touch/pine_n.jpg"))
	iron=park.figures.patina
	brass=park.figures.gold
	bark.albedo_texture = preload("res://memory/winter/bark_brown_02_Diffuse.jpg")
	bark.normal_enabled = true
	bark.normal_texture = preload("res://memory/winter/bark_brown_02_nor_gl.jpg")
	bark.roughness_texture = preload("res://memory/winter/bark_brown_02_Rough.jpg")
	bark.uv1_scale = Vector3(1.25,0.72,1.25)
	bark.uv1_triplanar = true
	bark.uv1_world_triplanar = true
	bark.albedo_color=Color("908c8b")
	bulb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb.albedo_color = Color("fff1bd")
	foglight.shader = preload("res://memory/winter/halo.gdshader")
	var grad := GradientTexture2D.new()
	grad.width=128
	grad.height=128
	grad.fill=GradientTexture2D.FILL_RADIAL
	grad.fill_from=Vector2(.5,.5)
	grad.fill_to=Vector2(1,.5)
	grad.gradient=Gradient.new()
	grad.gradient.colors=PackedColorArray([Color("222c44c5"),Color("33485a44"),Color("45678700")])
	grad.gradient.offsets=PackedFloat32Array([0.0,0.35,1.0])
	shade.albedo_texture=grad
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var trees: Array = []
	for i in 4:
		var w := Wire.new()
		var white := Wire.new()
		branch(w,white,Vector3.ZERO,Vector3(rand.randf_range(-.3,.3),2.6,rand.randf_range(-.4,.4)),.158,5)
		for j in 9:
			var dir:=RT.rotated(UP,TAU*j/9.)
			var lateral:=dir.cross(UP)*sin(j*3.1)
			w.sweep([dir*.073+UP*(1.01-.073*j),dir*.101+UP*.236,dir*.182+UP*.084+lateral*.062,dir*.52+lateral*.144-UP*.074],[.041,.079,.094,.035],8,5)
		var trunk := w.commit(self,bark)
		white.commit(trunk,snow)
		trees.append(trunk)
	for side in [-1,1]:
		for i in 28:
			var x: float = side*(rand.randf_range(3.55,5.4) if i<12 else rand.randf_range(6.1,14.0))
			var z: float = (i if i<12 else i-12)*(-4.58 if i<12 else -3.4)+7+rand.randf_range(-1.3,1.3)
			var p := Vector3(x,0,z)
			var tree := trees[i].duplicate() as Node3D if i<4 else trees[rand.randi_range(0,3)].duplicate() as Node3D
			add_child(tree)
			tree.position=p
			tree.rotation.y=rand.randf_range(-PI,PI)
			tree.scale=Vector3.ONE*rand.randf_range(.8,1.56)
			tree.visibility_range_end=27
			tree.get_child(0).visibility_range_end=27
			if absf(x)<6:
				park.solid(p+UP*1.7,Vector3(.32,3.4,.32))
				occlusion(p,Vector2.ONE*1.75)
				drift(park,p,rand.randf_range(.5,1.1))
		for z in [3,-4,-12,-20,-28,-36,-42]:
			lamp(park,Vector3(2.42*side,0,z))
		for z in [-1,-9,-16,-25,-33,-40]:
			bench(park,Vector3(2.94*side,0,z),side)
		for j in 17:
			drift(park,Vector3(rand.randf_range(3.6,5.9)*side,-.04,5-3*j),rand.randf_range(.62,1.7))
	for src in trees:
		src.queue_free()
	for z in [-6,-14,-23,-31,-39]:
		arch(park,Vector3(0,0,z))
	for p in [Vector3.ZERO,park.VIOLIN,park.CUP]:
		occlusion(p,Vector2(1.15,.85))

func occlusion(p:Vector3,s:Vector2):
	var plane := PlaneMesh.new()
	plane.size=s
	var obj := MeshInstance3D.new()
	obj.mesh=plane
	obj.material_override=shade
	obj.position=p+UP*.002
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)

func branch(w,white,base:Vector3,d:Vector3,r:float,level:int):
	var swing := Vector3(rand.randf_range(-1,1),rand.randf_range(-.35,.35),rand.randf_range(-1,1))*d.length()*(.104 if level>2 else .129)
	var end := base+d
	var mid := base+d*.58+swing
	var thickness := r*(.67 if level>0 else .06)
	var twist:=swing.cross(d.normalized())*.37
	if level>=2:
		w.sweep([base,base.lerp(mid,.31)+twist,mid,mid.lerp(end,.54)-twist*.45,end],[r,r*.915,r*.825,r*.757,thickness],12 if level>=4 else 6,3 if level>2 else 1)
	else:
		w.sweep([base,mid,end],[r,r*.81,thickness],5,1)
	if level>1 and absf(d.normalized().y)<.88:
		white.sweep([base+UP*r*.92,base.lerp(mid,.31)+twist+UP*r*.89,mid+UP*r*.85,mid.lerp(end,.54)-twist*.45+UP*r*.74,end+UP*thickness],[r*.3,r*.52,r*.48,r*.45,r*.15],5,3 if level>2 else 1)
	if level<=0:
		return
	var angle := rand.randf_range(-PI,PI)
	for j in (4 if level>=4 else 3):
		angle+=2.38
		var sprout := Vector3(cos(angle),rand.randf_range(.06,1.12),sin(angle))
		var dir := (d.normalized()*(1.72 if j==0 else .68)+sprout).normalized()
		var start := mid.lerp(end,rand.randf_range(.15,.83)) if j>1 else end
		branch(w,white,start,dir*d.length()*rand.randf_range(.53,.8),r*(.67 if j==0 else .43),level-1)

func drift(park,p:Vector3,s:float):
	var mound = park.figures.pearl(self,p,Vector3(s,s*.17,s*.72),snow)
	mound.rotation.y = rand.randf_range(-PI,PI)

func lamp(park,p:Vector3):
	var f=park.figures
	park.solid(p+UP*1.06,Vector3(.16,2.1,.16))
	occlusion(p,Vector2.ONE*.91)
	f.lathe(self,p+UP*1.09,.043,.027,2.18,iron,14)
	for spec in [[.052,.128,.116,.104],[.205,.09,.06,.22],[.318,.067,.067,.05],[1.84,.051,.056,.075],[2.125,.129,.15,.057],[2.33,.102,.164,.371],[2.566,.217,.024,.153]]:
		f.lathe(self,p+UP*spec[0],spec[1],spec[2],spec[3],bulb if spec[0]==2.33 else iron,8)
	for y in [.349,1.876,2.155]:
		f.lathe(self,p+UP*y,.061,.061,.015,brass,14)
	f.lathe(self,p+UP*2.589,.222,.024,.135,snow,8)
	f.pearl(self,p+UP*2.67,Vector3(.025,.051,.025),brass)
	var w := Wire.new()
	for i in 8:
		var n := RT.rotated(UP,TAU*i/8)
		w.rod(n*.105+UP*2.132,n*.164+UP*2.523,.009)
		w.sweep([UP*1.915,n*.091+UP*2.025,n*.097+UP*2.135],.007)
	w.commit(self,iron,p)
	var glow := QuadMesh.new()
	glow.size=Vector2.ONE*2.7
	var halo = f.piece(self,glow,p+UP*2.33,foglight)
	halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.position = p+UP*2.14
	light.light_color = Color("ffac56")
	light.light_energy = 1.28
	light.omni_range = 4.5
	light.omni_attenuation=1.36
	light.distance_fade_enabled=true
	light.distance_fade_begin=6
	light.distance_fade_length=6
	add_child(light)

func bench(park,p:Vector3,side:float):
	park.solid(p+UP*.23,Vector3(.63,.45,1.87))
	park.solid(p+UP*.61+RT*.277*side,Vector3(.091,.55,1.87))
	occlusion(p,Vector2(1.2,2.35))
	for i in 5:
		var wood = park.box(self,p+Vector3(i*.11-.22,.423,0),Vector3(.104,.048,1.95),Color("653b2b"))
		wood.material_override=plank
		if i<4:
			park.box(self,p+Vector3((.264+.015*i)*side,.529+.115*i,0),Vector3(.044,.094,1.95),Color("663f33")).material_override=plank
	park.box(self,p+UP*.455,Vector3(.54,.022,1.95),Color.WHITE).material_override=snow
	park.box(self,p+Vector3(.31*side,.933,0),Vector3(.072,.022,1.95),Color.WHITE).material_override=snow
	var w := Wire.new()
	for z in [-.79,.79]:
		w.sweep([Vector3(-.257,0,z),Vector3(-.192,.174,z),Vector3(-.27,.383,z),Vector3(0,.393,z),Vector3(.224,.399,z),Vector3(.214,.193,z),Vector3(.27,0,z)],.017)
		for i in 4:
			var stud:=Vector3((.239+.015*i)*side,.529+.115*i,z)
			w.rod(stud,stud-RT*.008*side,.009,.007)
		w.rod(Vector3(.21*side,.32,z),Vector3(.337*side,.915,z),.015)
		w.ring(Vector3(0,.23,z),RT*.135,UP*.135,.011)
		w.sweep([Vector3(-.22*side,.448,z),Vector3(-.295*side,.56,z),Vector3(-.27*side,.628,z),Vector3(.13*side,.626,z),Vector3(.25*side,.539,z)],.016)
	w.commit(self,iron,p)

func arch(park,p:Vector3):
	var w := Wire.new()
	var deco := Wire.new()
	var snowcap := Wire.new()
	for side in [-1,1]:
		var points := []
		for i in 33:
			var angle := (i/32.0)*PI*.5
			points.append(Vector3(side*1.96*cos(angle),3.31*sin(angle),0))
		for z in [-.065,.065]:
			var rail := []
			for point in points:
				rail.append(point+BK*z)
			w.sweep(rail,.032,8,1)
		for j in range(1,32,2):
			var q:Vector3=points[j]
			w.rod(q-BK*.095,q+BK*.095,.018)
			var leaf: Vector3 = (points[j+1]-q).normalized()
			if j>8:
				var inward: Vector3 = leaf.cross(BK)*(-side)
				var spiral := []
				for i in 27:
					var v := i/26.0
					spiral.append(q+inward*.112+(inward*(-cos(v*TAU*1.3))+leaf*sin(v*TAU*1.3))*(.112-.091*v))
				deco.sweep(spiral,.009,6,1)
		snowcap.sweep(points.slice(16).map(func(a):return a+UP*.036),.041,8,1)
		park.solid(p+Vector3(side*1.91,.83,0),Vector3(.23,1.66,.25))
		park.figures.lathe(self,p+RT*side*1.95+UP*.16,.138,.119,.32,iron,10)
	w.commit(self,iron,p)
	deco.commit(self,brass,p)
	snowcap.commit(self,snow,p)
