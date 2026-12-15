extends Node3D
const Wire := preload("res://memory/winter/forge.gd")
const RT := Vector3.RIGHT
const BK := Vector3.BACK
var forged: Array[ShaderMaterial]=[]
var flake: MeshInstance3D
var tail: MeshInstance3D
var bow: MeshInstance3D
var on_statue: Array[ShaderMaterial]=[]
var camera_metal: Array[ShaderMaterial]=[]
var optics:=Node3D.new()
var previous_melt:=-1.
var previous_sun:=-1.
var previous_pulse:=-1.
var heartbeat: ShaderMaterial
var lens_coating: ShaderMaterial
var case_finish: ShaderMaterial

func metal(tint:Color,polish:float,frost:=.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://memory/winter/metal.gdshader")
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("polish",polish)
	mat.set_shader_parameter("frost",frost)
	mat.set_shader_parameter("patina",preload("res://memory/winter/forge/mottling.jpg"))
	mat.set_shader_parameter("hammered",preload("res://memory/winter/forge/struck_n.jpg"))
	mat.set_shader_parameter("winter",preload("res://memory/winter/forge/winter_sky.jpg"))
	mat.set_shader_parameter("sunrise",preload("res://memory/winter/forge/sunrise.jpg"))
	forged.append(mat)
	return mat

func piece(parent:Node3D, m: Mesh, p:Vector3,mat: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = m
	item.material_override = mat
	parent.add_child(item)
	item.position = p
	return item

const CAT := preload("res://memory/winter/statuary/Firecat.glb")
const PALETTE := {
	"Gunmetal":["343f4d",.52,.62], "Steel":["606e7a",.64,.52], "Oxide":["835233",.52,.25],
	"Bronze":["c88c56",.71,.19], "Gilt":["fcc775",.78,.09],
	"Forging":["42484e",.54,.70], "Eye":["42484e",.54,.70],
	"Plaque":["858278",.48,.21], "BrightPin":["afb6ba",.80,.05],
	"Brilliant":["c1cfda",.88,.08], "Jet":["121820",.36,.0], "Mahogany":["7e3929",.26,.12]
}

func build(park):
	add_child(optics)
	var model:=CAT.instantiate()
	add_child(model)
	var finishes:Dictionary={}
	for key in PALETTE:
		var props:Array=PALETTE[key]
		finishes[key]=metal(Color(props[0]),props[1],props[2])
	var glass:=ShaderMaterial.new()
	lens_coating=glass
	glass.shader=preload("res://memory/winter/optic.gdshader")
	finishes.Optic=glass
	var hide_mat:=ShaderMaterial.new()
	hide_mat.shader=preload("res://memory/winter/leather.gdshader")
	hide_mat.set_shader_parameter("dimples",preload("res://memory/winter/rusty_metal_02_nor_gl.jpg"))
	finishes.Hide=hide_mat
	case_finish=hide_mat
	var exterior:Dictionary={}
	for item:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		match item.name:
			"Plume":tail=item
			"Photograph":
				item.owner=null
				item.reparent(optics,false)
		for i in item.mesh.get_surface_count():
			var base:Material=item.mesh.surface_get_material(i)
			if base and base.resource_name=="Powder":
				item.set_surface_override_material(i,preload("res://memory/winter/snow.tres"))
			elif base and finishes.has(base.resource_name):
				var key:=base.resource_name
				var finish:ShaderMaterial=finishes[key]
				if PALETTE.has(key):
					if item.get_parent()==optics:
						finish.set_shader_parameter("moving",true)
						if not camera_metal.has(finish):
							camera_metal.append(finish)
					else:
						if not exterior.has(key):
							var skin:ShaderMaterial=finish.duplicate()
							skin.set_shader_parameter("moving",item==tail)
							skin.set_shader_parameter("baked",true)
							forged.append(skin)
							on_statue.append(skin)
							exterior[key]=skin
						finish=exterior[key]
						if key=="Eye":heartbeat=finish
				item.set_surface_override_material(i,finish)
	_label(self,"КОТ   ·   2001",Vector3(.14,.69,.024),.00029)
	_camera(park)
	_feet(park)
	preload("res://memory/winter/soloist/exhibits.gd").violin(self,park)
	preload("res://memory/winter/soloist/exhibits.gd").cup(self,park)

func _label(parent:Node3D,s:String,at:Vector3,px:float):
	var mark := Label3D.new()
	mark.text=s
	mark.font=preload("res://memory/fonts/GolosText.ttf")
	mark.font_size=46
	mark.outline_size=0
	mark.position=at
	mark.pixel_size=px
	parent.add_child(mark)

func _camera(park):
	var root:=optics
	root.position=park.lens-BK*.056
	park.pendant.position=root.position
	_label(root,"М  /  0 2",Vector3(-.039,.014,.0204),.000079)
	var snow := StandardMaterial3D.new()
	snow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var crystal := Wire.new()
	for i in 6:
		var a := i*TAU/6
		var b := RT.rotated(BK,a)
		crystal.rod(Vector3.ZERO,b*.012,.0008,.00038)
		for j in [-1,1]:
			crystal.rod(b*.006,b*.006+b.rotated(BK,.83*j)*.004,.00057,.00026)
	flake = crystal.commit(root,snow)
	flake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _feet(park):
	# The traced upright and the rear leg cross the ground at these points.
	var stop:=Gradient.new()
	stop.colors=PackedColorArray([Color("10202fdc"),Color("27364e9a"),Color("36445c28"),Color("45607800")])
	stop.offsets=PackedFloat32Array([0.,.39,.71,1.])
	var stain:=GradientTexture2D.new()
	stain.gradient=stop
	stain.fill=GradientTexture2D.FILL_RADIAL
	stain.fill_from=Vector2(.5,.5)
	stain.fill_to=Vector2(1.,.5)
	var shade:=StandardMaterial3D.new()
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_texture=stain
	var plate:=PlaneMesh.new()
	plate.size=Vector2(.124,.107)
	for p in [Vector3(.007,.002,0),Vector3(.119,.002,0)]:
		var shoe:=piece(park.spirit,plate,p,shade)
		shoe.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func illuminate(day:float):
	if is_equal_approx(day,previous_sun):return
	previous_sun=day
	for metalwork in forged:
		metalwork.set_shader_parameter("warmth",day)

func awaken(phase:String,time:float,lens:Vector3):
	# The camera rides out along its sling. An incandescent edge travels down
	# the straps and lens, timed to meet the existing rising arc of sparks.
	var stamp:=0.
	if phase=="wake":stamp=time
	elif phase=="dawn":stamp=lerpf(3.43,.04,smoothstep(4.32,6.51,time))
	elif phase not in ["iron","menu","end"]:stamp=3.43
	var melt:=smoothstep(.59,1.46,stamp)
	if is_equal_approx(melt,previous_melt):return
	previous_melt=melt
	optics.visible=melt<.999
	optics.position=lens-BK*.056+Vector3(.024,-.233,.149)*melt
	optics.rotation=Vector3(-.29,.34,-.16)*melt
	for item in camera_metal: item.set_shader_parameter("melt",melt)
	lens_coating.set_shader_parameter("melt",melt)
	case_finish.set_shader_parameter("melt",melt)
	for child in optics.get_children():
		if child is Label3D:child.visible=melt<.64

func pulse(phase:String,time:float):
	if phase not in ["wake","dawn","menu","iron"]:return
	var stamp:=0.
	if phase=="wake":stamp=time
	if phase=="dawn":stamp=lerpf(3.43,.04,smoothstep(4.32,6.51,time))
	var wave:=smoothstep(.07,1.85,stamp)
	if is_equal_approx(wave,previous_pulse):return
	previous_pulse=wave
	for item in on_statue:item.set_shader_parameter("charge",wave)
	heartbeat.set_shader_parameter("heart",smoothstep(.03,.34,stamp)*(1.-smoothstep(.47,1.42,stamp))*.51)
