extends ColorRect
## Composite before graphics and captions so exposures keep the lighting, never the guides.
var screen:=MeshInstance3D.new()
var contact:=ShaderMaterial.new()
var glass := ShaderMaterial.new()

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.shader=preload("res://memory/optics.gdshader")
	material=glass
	var quad:=QuadMesh.new()
	quad.size=Vector2(2,2)
	screen.mesh=quad
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screen.extra_cull_margin=900.
	contact.shader=preload("res://memory/winter/contact.gdshader")
	contact.render_priority=-118
	screen.material_override=contact

func update(g):
	var cam:=get_viewport().get_camera_3d()
	contact.set_shader_parameter("planes",Vector2(cam.near,cam.far))
	contact.set_shader_parameter("gain",.54 if g.sky else .69)
	var t:float=g.t
	var soft:=0.
	var flash:=0.
	var blink:=0.
	var curtain:=0.
	var vignette:=.18
	var focus:=Vector2(.5,.5)
	var light:=0.
	var wintry:bool=g.sky!=null
	match g.phase:
		"menu":
			soft=.24
			focus=Vector2(.738,.28)
			vignette=.39
		"iron":
			soft=2.4-1.6*smoothstep(1.7,4.6,t)
			light=.64*exp(-absf(t-2.1)*4.)
		"wake":
			soft=1.5*(1.-smoothstep(3.,5.,t))
			light=1.8*exp(-absf(t-1.7)*1.9)
		"bow": flash=smoothstep(g.LENGTH.bow-1.45,g.LENGTH.bow,t)
		"wide","back","dawn":
			flash=1.-smoothstep(0.,1.4,t)
			if g.phase=="dawn":
				light=1.5*exp(-absf(t-5.3)*1.6)
				soft=1.2*(1.-smoothstep(6.,10.,t))
		"curtain": curtain=smoothstep(g.WindowEntry.FADE,g.WindowEntry.LENGTH,t)
		"show": curtain=1.-smoothstep(0.,.75,t)
		"flash","paper":
			flash=maxf(smoothstep(g.LENGTH[g.phase]-1.12,g.LENGTH[g.phase],t),1.-smoothstep(0.,.83,t))
		"eyes":
			blink=smoothstep(3.48,4.24,t)
			soft=blink*2.9
		"arena_wake": blink=1.-smoothstep(0.,.77,t)
		"pan":
			vignette=.28
			soft=1.69 if t>4.25 and t<9.8 else .0
	if g.overlay!="":
		soft=4.5
		vignette=.57
	glass.set_shader_parameter("softness",soft)
	glass.set_shader_parameter("focus",focus)
	glass.set_shader_parameter("snow",float(wintry))
	glass.set_shader_parameter("vignette",vignette)
	glass.set_shader_parameter("warmth",light)
	glass.set_shader_parameter("clock",g.total)
	glass.set_shader_parameter("flash",flash)
	glass.set_shader_parameter("blink",blink)
	glass.set_shader_parameter("curtain",curtain)
	glass.set_shader_parameter("find",g.hud.finding)
