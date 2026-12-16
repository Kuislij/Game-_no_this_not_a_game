extends MeshInstance3D
## Front relief for the menu lens. The depth profile and joint pivots
## are fitted to the 1024 x 1536 portrait, in camera space at rest.
const SIZE:=Vector2(1024,1536)
const STEP:=8
const ANGLE:=.000295
const ORIGIN:=Vector2(.222,-.00015)
static var relief:ArrayMesh
var paint:=ShaderMaterial.new()

# The front surface of a rounded volume. Radii are in artwork pixels,
# distances down the lens axis in metres.
static func _cap(p:Vector2,c:Vector2,r:Vector2,mid:float,depth:float)->float:
	var uv:=(p-c)/r
	var r2:=uv.length_squared()
	if r2>=1.28:return 1.048
	var surface:=mid-depth*sqrt(maxf(0.,1.-r2))
	return lerpf(surface,1.048,smoothstep(.86,1.28,r2))

static func _depth(p:Vector2)->float:
	var height:=p.y
	var z:=_cap(p,Vector2(526,856),Vector2(303,584),1.038,.141)
	if height<690.:
		# Skull, cheeks, muzzle, bridge and the two corneal domes.
		z=minf(z,_cap(p,Vector2(526,340),Vector2(306,256),.953,.092))
		z=minf(z,_cap(p,Vector2(548,382),Vector2(55,106),.875,.054))
		for s in [-1,1]:
			z=minf(z,_cap(p,Vector2(532+122*s,377),Vector2(149,134),.928,.078))
			z=minf(z,_cap(p,Vector2(549+42*s,442),Vector2(93,77),.898,.072))
			z=minf(z,_cap(p,Vector2(536+102*s,315-9*s),Vector2(55,54),.895,.049))
			var ear:=Vector2(p.x+s*.41*(height-135.),height)
			z=minf(z,_cap(ear,Vector2(517+181*s,158),Vector2(117,190),.98,.042))
	if height>500.:
		# Rounded thighs, forelegs, pair of mittens and a curled tail.
		for s in [-1,1]:
			z=minf(z,_cap(p,Vector2(526+201*s,1104),Vector2(216,353),1.014,.092))
			var leg:=Vector2(537+s*(77+62*(1.-smoothstep(896.,1345.,height))),1053)
			z=minf(z,_cap(p,leg,Vector2(109,432),.965,.083))
			z=minf(z,_cap(p,Vector2(547+79*s,1424),Vector2(88,78),.927,.091))
		z=minf(z,_cap(p,Vector2(269,1364),Vector2(225,126),.948,.088))
		# Leather case, front plate and objective.
		var q:=(p-Vector2(541,804)).abs()-Vector2(86,63)
		z=lerpf(z,.865,1.-smoothstep(2.,16.,maxf(q.x,q.y)))
		z=lerpf(z,.846,1.-smoothstep(39.,53.,p.distance_to(Vector2(543,818))))
	# Follow the ground at the contact edge, including the tucked back paw.
	if height>1240.:
		z=minf(z,.184/(.0115+ANGLE*(height-768.)))
	return z

static func _point(p:Vector2,d:float)->Vector3:
	var film:=ORIGIN+(p-SIZE*.5)*Vector2(ANGLE,-ANGLE)
	return Vector3(film.x,film.y,-1.)*d

static func _cast()->ArrayMesh:
	# Blend the depth at the joins to keep the surface continuous when
	# the head tips toward the light.
	var verts:=PackedVector3Array()
	var tex:=PackedVector2Array()
	var index:=PackedInt32Array()
	var columns:=int(SIZE.x/STEP)+1
	for y in range(0,int(SIZE.y)+1,STEP):
		for x in range(0,int(SIZE.x)+1,STEP):
			var p:=Vector2(x,y)
			var n:=verts.size()
			verts.append(Vector3(0.,0.,_depth(p)))
			tex.append(p/SIZE)
			if x and y:
				var a:=n-columns-1
				index.append_array(PackedInt32Array([a,a+1,n,a,n,n-1]))
	var smoothed:=verts.duplicate()
	for j in 3:
		for i in range(columns,verts.size()-columns):
			if i%columns==0 or i%columns==columns-1:continue
			smoothed[i].z=(4.*verts[i].z+verts[i-1].z+verts[i+1].z+verts[i-columns].z+verts[i+columns].z)*.125
		verts=smoothed.duplicate()
	for i in verts.size():
		verts[i]=_point(tex[i]*SIZE,verts[i].z)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=tex
	arrays[Mesh.ARRAY_INDEX]=index
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func _init():
	if not relief:relief=_cast()
	mesh=relief
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.shader=preload("res://memory/title/eyes.gdshader")
	paint.set_shader_parameter("tabby",preload("res://memory/title/Ember.png"))
	paint.render_priority=3
	material_override=paint

func _rotate(center:Vector2,depth:float,rotation:Vector3)->Transform3D:
	var pivot:=_point(center,depth)
	var b:=Basis.from_euler(rotation)
	return Transform3D(b,pivot-b*pivot)

func animate(t:float,mouse:Vector2):
	var breath:=sin(1.71*t)+.18*sin(3.42*t-.81)
	var twitch:=fposmod(t,9.3)
	var flick:=smoothstep(4.0,4.12,twitch)*(1.-smoothstep(4.14,4.45,twitch))
	var curiosity:=smoothstep(.0,.85,twitch-4.1)*(1.-smoothstep(5.58,6.51,twitch))
	var angle:=Vector3(.009*breath-.024*mouse.y,.025*sin(t*.71)+.034*mouse.x,-.088+.013*sin(t*1.04)+.076*curiosity)
	var nod:=_rotate(Vector2(542,369),.867,angle)
	var ear:=_rotate(Vector2(687,197),.93,Vector3(-.07,-.044,-.061)*flick)
	paint.set_shader_parameter("nod",nod)
	paint.set_shader_parameter("ear",ear)
	paint.set_shader_parameter("breath",breath)
	paint.set_shader_parameter("clock",t)
	var beat:=fposmod(t,6.83)
	var blink:=smoothstep(2.93,3.06,beat)*(1.-smoothstep(3.13,3.40,beat))
	paint.set_shader_parameter("blink",blink)
