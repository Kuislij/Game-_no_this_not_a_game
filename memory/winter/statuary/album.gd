extends RefCounted

# A continuous emulsion, with a round over at the cut edge. The centre
# needs subdivisions too, since the *whole* print bows in flight.
const GRID := Vector2i(32, 21)
const CORNER := Vector2(.1597, .1057)
const START := 6.36

static func _quad(st:SurfaceTool, a:Vector3, b:Vector3, c:Vector3, d:Vector3):
	if b!=c:
		for p in [a,b,c]:st.add_vertex(p)
	if a!=d:
		for p in [a,c,d]:st.add_vertex(p)

static func _sheet() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell:=CORNER*2./Vector2(GRID)
	const HALF:=.00072
	for j in GRID.y:
		for i in GRID.x:
			var p:=Vector2(i,j)*cell-CORNER
			var x:=Vector3.RIGHT*cell.x
			var z:=Vector3.BACK*cell.y
			var a:=Vector3(p.x,HALF,p.y)
			var b:=Vector3(p.x,-HALF,p.y)
			_quad(st,a,a+x,a+x+z,a+z)
			_quad(st,b,b+z,b+x+z,b+x)
	var last:=PackedVector3Array()
	for cut in [Vector2(0.,HALF), Vector2(.00245,HALF), Vector2(.0028,.00043),
			Vector2(.0028,-.00043), Vector2(.00245,-HALF), Vector2(0.,-HALF)]:
		var row:=PackedVector3Array()
		for q in 4:
			var corner:=CORNER*Vector2(1 if q==0 or q==3 else -1, 1 if q<2 else -1)
			for j in 5:
				var p:Vector2=corner+Vector2.from_angle((q+j*.25)*PI*.5)*cut.x
				row.append(Vector3(p.x,cut.y,p.y))
			var count:=GRID.x if q%2==0 else GRID.y
			var edge:=corner*Vector2(-1,1) if q%2==0 else corner*Vector2(1,-1)
			for j in range(1,count):
				var p:Vector2=corner.lerp(edge,float(j)/count)+Vector2.from_angle((q+1)*PI*.5)*cut.x
				row.append(Vector3(p.x,cut.y,p.y))
		if not last.is_empty():
			for j in row.size():
				var k:=(j+1)%row.size()
				_quad(st,last[j],row[j],row[k],last[k])
		last=row
	st.index()
	st.generate_normals()
	return st.commit()

# Use a filtered copy for the moving oblique surface. Keep both captures
# full resolution and untouched for the album and the exported PNG files.
static func _emulsion(shot:Texture2D) -> Texture2D:
	if not shot:return null
	var img:=shot.get_image()
	if img.get_width()>=1920:img.shrink_x2()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func mount(park,shots:Array):
	var mesh:=_sheet()
	var contact:=PlaneMesh.new()
	contact.size=Vector2(.44,.332)
	contact.subdivide_width=18
	contact.subdivide_depth=14
	for i in 2:
		var paper:=Node3D.new()
		park.photos.add_child(paper)
		paper.hide()
		var m:=ShaderMaterial.new()
		m.shader=preload("res://memory/winter/develop.gdshader")
		m.set_shader_parameter("capture",_emulsion(shots[i]))
		var photo:MeshInstance3D=park.part(paper,mesh,Vector3.ZERO,m)
		photo.extra_cull_margin=.04
		var pen:=Label3D.new()
		pen.text=[" I     /     Донбасс Опера"," II     /     Донбасс Арена"][i]
		pen.font=preload("res://memory/fonts/CormorantGaramond.ttf")
		pen.font_size=40
		pen.pixel_size=.00042
		pen.outline_size=0
		pen.modulate=Color("343330")
		pen.position=Vector3(0,.00108,.092)
		pen.rotation.x=-PI/2
		paper.add_child(pen)
		var shade:=ShaderMaterial.new()
		shade.shader=preload("res://memory/winter/statuary/stock.gdshader")
		shade.set_shader_parameter("bed",preload("res://memory/winter/snowfield/bed.png"))
		var shadow:MeshInstance3D=park.part(paper,contact,Vector3.ZERO,shade)
		shadow.top_level=true
		shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Sample the shot clock directly. No physics state or tweens survive a replay.
static func expose(photos:Node3D, time:float):
	for i in photos.get_child_count():
		var paper:=photos.get_child(i) as Node3D
		var age:=time-START-i*1.08
		paper.visible=age>=0.
		if age<0.:continue
		var photo:=paper.get_child(0) as MeshInstance3D
		var pen:=paper.get_child(1) as Label3D
		var shadow:=paper.get_child(2) as MeshInstance3D
		var side:=2.*i-1.
		var flight:=1.68+.13*i
		var u:=clampf(age/flight,0.,1.)
		var since:=maxf(0.,age-flight)
		var drift:=1.-smoothstep(.54,.98,u)
		var wave:=TAU*(u*1.32+i*.22)
		var skid:=exp(-since*12.)
		var yaw:=(-.12 if i==0 else .10)+side*(drift*(.46*cos(wave)-.13)+.061*skid)
		var pitch:=drift*(.42-.14*i+.32*cos(wave+.76))+.076*exp(-since*14.)*cos(since*20.)
		var roll:=drift*(-.24+.06*i+side*.41*sin(wave))+.118*side*exp(-since*10.)*cos(since*19.)
		paper.rotation=Vector3(pitch,yaw,roll)
		var curl:=drift*(.014*sin(wave+.25)+.006)+.006*exp(-since*11.)*cos(since*24.)
		var twist:=drift*.007*cos(wave+.52)
		# Let the low corner touch first. The remainder pivots onto the snow.
		var support:=absf(paper.basis.x.y)*.1625+absf(paper.basis.z.y)*.1085+maxf(0.,-curl)
		var height:=.93*(1.-u)*(1.+.21*u)+support*smoothstep(.57,1.,u)
		paper.position=Vector3(
			side*(.179-.15*(1.-u)+drift*.109*sin(wave-.55)+.016*skid),
			.00176+height,
			.365+i*.03-.017*skid+drift*(.068*cos(wave)-.024))
		var develop:=clampf((age-.39)/3.3,0.,1.)
		photo.material_override.set_shader_parameter("flex",Vector2(curl,twist))
		photo.material_override.set_shader_parameter("time_open",develop)
		pen.modulate.a=smoothstep(.16,.84,since)
		shadow.visible=height<.155
		if shadow.visible:
			shadow.position=Vector3(paper.position.x,.00118,paper.position.z)
			shadow.rotation.y=yaw
			shadow.material_override.set_shader_parameter("clearance",height)
