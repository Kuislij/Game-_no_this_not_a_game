extends Node3D
## A travelling line of light between the iron camera and the living cat.
## Keep each skinned mesh's own material / texture setup during the wipe.
const DECLARE := """
uniform vec3 reveal_normal;
uniform float reveal_plane;
uniform float density;
"""
const CLIP := """
	vec3 wpos=(INV_VIEW_MATRIX * vec4(VERTEX,1.)).xyz;
	float goldline=dot(wpos,reveal_normal)-reveal_plane;
	goldline+=.012*sin(wpos.y*84.+sin(wpos.x*63.))+.006*sin(wpos.z*233.+wpos.y*127.);
	float screen_grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	if(screen_grain>=density) discard;
"""
const EDGE := """
	float tint_reveal=smoothstep(-.095,.075,goldline);
	float edge_light=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.);
	ALBEDO=mix(vec3(.037,.068,.094),ALBEDO,tint_reveal);
	EMISSION=EMISSION*tint_reveal+vec3(.4,.51,.57)*edge_light*.35*(1.-tint_reveal)
		+vec3(1.,.58,.22)*(.75*exp(-79.*abs(goldline))+.22*exp(-16.*abs(goldline)));
"""
const STANDARD := """shader_type spatial;
render_mode cull_disabled;
void fragment() {
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.42;
}
"""
var passes := []
var shadow := []
var wrapped := false
var sparks := MultiMeshInstance3D.new()
var flare := OmniLight3D.new()
var seeds: Array[Vector3]=[]
var node: Node3D
var pendant: Node3D
var original := Vector3.ZERO

func build(actor, prop:Node3D):
	node=actor
	pendant=prop
	original=prop.position
	var programs:Dictionary={}
	for m:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
		if m.get_parent()==actor: continue
		var main := m.material_override
		var shader_mat := ShaderMaterial.new()
		var src := STANDARD
		if main is ShaderMaterial:
			shader_mat=main.duplicate()
			src=main.shader.code
		if not programs.has(src):
			var shader:=Shader.new()
			var idx:=src.find("void fragment")
			var start:=src.find("{",idx)
			var end:=src.rfind("}")
			shader.code=src.left(idx)+DECLARE+src.substr(idx,start-idx+1)+CLIP+src.substr(start+1,end-start-1)+EDGE+src.substr(end)
			programs[src]=shader
		shader_mat.shader=programs[src]
		passes.append([m,main,shader_mat])
	for item in actor.get_children():
		if item is MeshInstance3D: shadow.append(item)
	flare.light_color=Color("ffb454")
	flare.omni_range=1.13
	flare.omni_attenuation=1.55
	add_child(flare)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://memory/winter/ember.gdshader")
	quad.material=glow
	mm.mesh=quad
	mm.instance_count=187
	var rand:=RandomNumberGenerator.new()
	rand.seed=37
	for i in mm.instance_count:
		seeds.append(Vector3(rand.randf(),rand.randf(),rand.randf()))
	sparks.multimesh=mm
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
	reset()

func dress(amount:float,dir:Vector3):
	var active:=amount<.999
	if active!=wrapped:
		wrapped=active
		for row in passes:
			row[0].material_override=row[2] if active else row[1]
	if active:
		var cut:float=dir.dot(node.global_position)+lerpf(.69,-1.12,amount)
		for row in passes:
			row[2].set_shader_parameter("reveal_normal",dir)
			row[2].set_shader_parameter("reveal_plane",cut)
			row[2].set_shader_parameter("density",smoothstep(.0,.225,amount))
		if amount<.107:
			for m in shadow: m.hide()

func trail(a:Vector3,b:Vector3,t:float,width:float):
	visible=t>0. and t<1.
	if not visible:return
	var center:=a.lerp(b,t)
	flare.position=center+Vector3.UP*.13
	flare.light_energy=sin(t*PI)*.265
	sparks.position=center
	var mm:=sparks.multimesh
	for i in seeds.size():
		var v:=seeds[i]
		var u:=clampf(t+(v.x-.55)*.32,0.,1.)
		var d:=sin(u*PI)*width*pow(v.y,1.8)
		var pos:=a.lerp(b,u)+Vector3(cos(v.z*TAU+u*5.),sin(v.z*TAU+u*7.)+.6,cos(v.x*12.+u*2.))*d
		var size:=.014+v.y*.045 if i%7 else .11
		var basis:=Basis.from_scale(Vector3.ONE*size)
		mm.set_instance_transform(i,Transform3D(basis,pos-center))
		mm.set_instance_color(i,Color(1.,.5+.43*v.y,.21+.52*v.y,sin(u*PI)*(.34+.66*v.x)))

func step(phase:String,t:float,lens:Vector3):
	var rise:=phase=="wake"
	var time:=t if rise else lerpf(3.43,.04,smoothstep(4.32,6.51,t))
	var r:=smoothstep(1.14,3.04,time)
	var k:=1.-smoothstep(.66,1.35,time)
	pendant.visible=k>.015
	pendant.scale=Vector3.ONE*maxf(k,.005)
	pendant.position=original+Vector3(.04,-.24,.085)*(1.-k)
	var at:=Vector3(-.14,.015,.32) if rise else Vector3(.02,.07,.095)
	if time<1.38:
		trail(lens,at,smoothstep(.43,1.86,time),.143)
	else:
		trail(at,Vector3(.63,.16,.29) if rise else Vector3(.055,.245,.52),smoothstep(.97,3.32,time),.317)
	dress(r,Vector3(1,-.76,0) if rise else Vector3(0,-.52,-1))

func reset():
	visible=false
	pendant.scale=Vector3.ONE
	pendant.position=original
	dress(1.,Vector3.RIGHT)
