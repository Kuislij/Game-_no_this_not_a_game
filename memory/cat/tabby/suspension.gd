extends RefCounted
## The case is the park's original miniature rangefinder. The leather
## lanyard and its skinning were redrawn around the new cat's shoulders.
const Model=preload("res://memory/cat/accessory/rangefinder.glb")
const Gauge=preload("res://memory/cat/tabby/gauges.gd")
const SIZE:=.814
const REST:=-.365
const BACK:=.0118*SIZE
var body:Node3D
var joints:=PackedInt32Array()
var anchors:=PackedVector3Array()
var weights:=PackedFloat32Array()
var count:=PackedInt32Array()
var last:=Vector3.ZERO
var speed:=Vector3.ZERO
var rate:=Vector3.ZERO
var swing:=Vector3.ZERO
var gap:=0.
var plate:=Transform3D.IDENTITY
var settling:=.0
var twist:=Vector3.ZERO

func fit(cat):
	body=Model.instantiate()
	cat.rig.add_child(body)
	for part:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		var surface:StandardMaterial3D=part.mesh.surface_get_material(0)
		surface.vertex_color_use_as_albedo=true
		surface.vertex_color_is_srgb=false
		var m:=ShaderMaterial.new()
		if part.name==&"Shine":
			m.shader=preload("res://memory/cat/tabby/glint.gdshader")
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif part.name==&"Cornea":
			m.shader=preload("res://memory/cat/iris.gdshader")
		else:
			m.shader=preload("res://memory/cat/brass.gdshader")
			m.set_shader_parameter("brass",part.name==&"Metal")
			m.set_shader_parameter("grain_map",preload("res://memory/cat/undercoat.png"))
		part.material_override=m
	for sample in Gauge.POINTS:
		var p:Vector3=sample[0]
		count.append(sample[1].size())
		for j in sample[1].size():
			var i:int=cat.index[sample[1][j]]
			joints.append(i)
			anchors.append(cat.rest[i].inverse()*p)
			weights.append(sample[2][j])

func _damped(dt:float,origin:Vector3,axes:Basis)->Vector3:
	var d:=origin-last
	last=origin
	if dt<=0. or dt>.12 or d.length()>.185:
		speed=Vector3.ZERO
		rate=Vector3.ZERO
		swing=Vector3.ZERO
		return swing
	# A damped impulse from a change of velocity, no oscillation for
	# constant motion. Integrate in world space, transform back only once.
	var velocity:=d/dt
	rate-=(velocity-speed).limit_length(2.4)*.23
	speed=velocity
	var dur:=dt
	while dur>0.:
		var h:=minf(.005,dur)
		rate+=(-345.*swing-28.*rate)*h
		swing=(swing+rate*h).limit_length(.023)
		dur-=h
	var v:=axes.transposed()*swing
	return Vector3(.0042*tanh(v.x/.011),.0025*tanh(v.y/.013),-.004*tanh(maxf(0.,-v.z)/.01))

func update(cat,dt:float,resting:=false):
	var base:Basis=cat.correction*cat.torso.basis
	var center:Vector3=cat.correction*(cat.torso*cat.home.Finder)
	# The GLB lowers the chin towards the chest during the walk and trot.
	# Let the case hang below the jaw, including while blending back to idle.
	if cat.preview:
		var head:Transform3D=cat.pose_now[cat.index.Head]
		var up:Vector3=(head.basis*cat.rest[cat.index.Head].basis.transposed()).y
		center-=up*maxf(0.,.078-up.dot(head.origin-center))
	var motion:=_damped(dt,cat.global_transform*center,cat.global_basis*base)
	center+=base*motion
	twist=Vector3(-motion.z*13.,-motion.x*7.4,motion.x*13.)
	var frame:=base*Basis.from_euler(twist)*Basis(Vector3.RIGHT,REST)
	var inverse:=frame.transposed()
	# Skin a sparse set of chest probes in the same frame as the case.
	# Outside the plate footprint use a continuous bevel so a point entering
	# the contact patch cannot make the lens pop towards the viewer.
	var nearest:=1.
	var k:=0
	var matrices:Array[Transform3D]=cat.pose_now
	for n in count:
		var p:=Vector3.ZERO
		for i in n:
			p+=(matrices[joints[k]]*anchors[k])*weights[k]
			k+=1
		var q:=inverse*(p-center)
		var bevel:=.93*maxf(0.,q.y-.017)+3.5*maxf(0.,-q.y-.017)+1.62*maxf(0.,absf(q.x)-.027)
		nearest=minf(nearest,q.z+bevel)
	var adjust:=nearest-BACK-.003
	if dt<=0.:settling=adjust
	settling=minf(adjust,lerpf(settling,adjust,1.-exp(-dt*21.)))
	var offset:=clampf(settling+motion.z,-.009,.002)
	center+=frame.z*offset
	gap=nearest-BACK-offset
	if resting:
		# As the cat folds up, the case comes to rest sideways on the ground.
		var low:float=cat.surface_level+.023
		var rest:=1.-smoothstep(low,low+.031,center.y)
		center+=base.x*.014*rest
		center.y=maxf(center.y,low)
		frame=frame*Basis(Vector3.BACK,-.24*rest)
	plate=Transform3D(frame,center)
	body.transform=Transform3D(frame.scaled(Vector3.ONE*SIZE),center)
	cat.bone("Finder",cat.correction.transposed()*center,cat.correction.transposed()*frame*Basis(Vector3.RIGHT,-REST))
	if cat.preview:
		cat.preview.attach_case(cat)
