extends RefCounted
# Form the rolled paper edge in millimetres. The print and its caption sit on
# the flat emulsion at the centre, off the small upward curl of the corners.
static func mount(park,shots:Array):
	var stock:=ShaderMaterial.new()
	stock.shader=preload("res://memory/winter/statuary/stock.gdshader")
	var shape:=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows:=[]
	for trim in [Vector2(7.,1.02), Vector2(1.,1.03), Vector2(.3,1.),Vector2(0.,.65),Vector2(0.,-.74),Vector2(.33,-1.02)]:
		var row:=PackedVector3Array()
		for q in 4:
			for j in 6:
				var a:float=q*PI*.5+PI*.5*j/5.
				var mid:=Vector2(159.7 if q==0 or q==3 else -159.7,105.7 if q<2 else -105.7)
				var edge:Vector2=mid+Vector2(cos(a),sin(a))*maxf(.14,2.8-trim.x)
				if trim.x>2.:edge-=mid.sign()*(trim.x-2.8)
				var lift:=.86*(1.-smoothstep(.6,7.,trim.x))
				row.append(Vector3(edge.x,trim.y+lift,edge.y)*.001)
		rows.append(row)
	for j in 24:
		var k:=(j+1)%24
		for p in [Vector3.ZERO+Vector3.UP*.00102,rows[0][j],rows[0][k],Vector3.DOWN*.00016,rows[-1][k],rows[-1][j]]:
			shape.add_vertex(p)
		for i in rows.size()-1:
			var r:PackedVector3Array=rows[i]
			var s:PackedVector3Array=rows[i+1]
			for point in [r[j],s[j],s[k],r[j],s[k],r[k]]:shape.add_vertex(point)
	shape.index()
	shape.generate_normals()
	var paper_mesh:=shape.commit()
	for i in 2:
		var at:=Vector3((i-.5)*.358,.003, .365+i*.03)
		var paper:MeshInstance3D=park.part(park.photos,paper_mesh,at,stock)
		paper.rotation.y=-.12 if i==0 else .1
		var frame:=PlaneMesh.new()
		frame.size=Vector2(.301,.169)
		var m:=ShaderMaterial.new()
		m.shader=preload("res://memory/winter/develop.gdshader")
		m.set_shader_parameter("capture",shots[i])
		m.set_shader_parameter("time_open",0.)
		var photo:MeshInstance3D=park.part(paper,frame,Vector3(0,.00115,-.008),m)
		photo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pen:=Label3D.new()
		pen.text=[" I     /     Донбасс Опера"," II     /     Донбасс Арена"][i]
		pen.font=preload("res://memory/fonts/CormorantGaramond.ttf")
		pen.font_size=74
		pen.pixel_size=.000227
		pen.outline_size=0
		pen.modulate=Color("343330")
		pen.position=Vector3(0,.00126,.091)
		pen.rotation.x=-PI/2
		paper.add_child(pen)
