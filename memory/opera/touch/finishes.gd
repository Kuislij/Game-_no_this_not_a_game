extends RefCounted
## Specific finishes on the side path only. The hall and front remain independent.
const DRIFT := 46
const SEAT := 47

static func plaster() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://memory/opera/touch/wall.gdshader")
	m.set_shader_parameter("lime_cra",preload("res://memory/opera/touch/lime_cra.jpg"))
	m.set_shader_parameter("lime_n",preload("res://memory/opera/touch/lime_n.jpg"))
	return m

static func timber() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://memory/opera/touch/wood.gdshader")
	m.set_shader_parameter("pine_rgb",preload("res://memory/opera/touch/pine_rgb.jpg"))
	m.set_shader_parameter("pine_rao",preload("res://memory/opera/touch/pine_rao.jpg"))
	m.set_shader_parameter("pine_n",preload("res://memory/opera/touch/pine_n.jpg"))
	return m

static func metal(tint:Color,brass:=false,painted:=false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://memory/opera/touch/enamel.gdshader")
	m.set_shader_parameter("tint",tint)
	m.set_shader_parameter("brass",brass)
	m.set_shader_parameter("painted",painted)
	m.set_shader_parameter("enamel_crw",preload("res://memory/opera/touch/enamel_crw.jpg"))
	m.set_shader_parameter("enamel_n",preload("res://memory/opera/touch/enamel_n.jpg"))
	return m

static func frost(bench:=false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://memory/opera/touch/frost.gdshader")
	m.set_shader_parameter("bench",bench)
	m.set_shader_parameter("loose_crh",preload("res://memory/opera/thaw/loose_crh.jpg"))
	m.set_shader_parameter("loose_n",preload("res://memory/opera/thaw/loose_n.jpg"))
	return m

static func drift_mesh() -> PlaneMesh:
	# A shallow skin above the six slats. A tapered lip meets the wood
	# exactly where the exposed parts of the seat begin.
	var snow := PlaneMesh.new()
	snow.size = Vector2(1.86,.652)
	snow.subdivide_width = 119
	snow.subdivide_depth = 41
	return snow

static func sill_mesh(side: int,rng:RandomNumberGenerator) -> ArrayMesh:
	# Two swept drifts on the sill. Reuse the eighteen original samples per end
	# so opening the window never changes the seed of the following scenery.
	var widths:=PackedFloat32Array()
	var heights:=PackedFloat32Array()
	for i in 9:
		widths.append(rng.randf_range(.04,.062))
		heights.append(rng.randf_range(.011,.026))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 65:
		var t:=i/8.
		var j:=mini(7,floori(t))
		var u:=smoothstep(0.,1.,t-j)
		var radius:=lerpf(widths[j],widths[j+1],u)
		var height:=lerpf(heights[j],heights[j+1],u)
		var strip:=(1.-smoothstep(6.7,8.,t))*smoothstep(0.,2.8,t)
		for k in 13:
			var v:=k/6.-1.
			var hill:=height*strip*(1.-v*v)*(.81-.26*v+.12*sin(2.5*v+t*3.))
			var x:=(.38+.554*i/64.)*side
			st.add_vertex(Vector3(x,hill-.0011,.19+v*radius+.007*sin(t*3.)*strip))
			if i==0 or k==0: continue
			var a:=i*13+k-14
			if side>0:
				for n in [0,13,1,1,13,14]: st.add_index(a+n)
			else:
				for n in [0,1,13,1,14,13]: st.add_index(a+n)
	st.generate_normals()
	return st.commit()
