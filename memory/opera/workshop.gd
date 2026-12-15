extends Node3D
## Static details share one MultiMesh per mesh / surface class. All dimensions in metres.

enum { STONE, METAL, VELVET, LIT, GLASS, PLAIN, SLAB, ICE, BODY, HEAD, PIT_BODY, PIT_HEAD, CRYSTAL, PATINA, GILT, WALNUT }
const IVORY := Color("f5e8ce")
const BRASS := Color("cc9c52")
const DARK := Color("2c2930")
const LIGHT := Color("ffe6ac")
const WINE := Color("872138")
const SEAT := Color("772334")
const SHELL := Color("dac5a8")
const WOOD := Color("542535")
const BLACK := Color("181524")
const FONT := preload("res://assets/nunito.ttf")

var _batches := {}
var _surfaces := {}
var _mesh := {}
var _body: StaticBody3D
var _root := Transform3D.IDENTITY
var rng := RandomNumberGenerator.new()

func setup() -> void:
	rng.seed = 19410412
	var bulb := SphereMesh.new()
	bulb.radial_segments = 12
	bulb.rings = 6
	bulb.radius = 0.5
	bulb.height = 1.0
	var pipe := CylinderMesh.new()
	pipe.height = 1.0
	pipe.radial_segments = 16
	var tile := BoxMesh.new()
	_mesh = { "bulb": bulb, "pipe": pipe, "tile": tile }

func _surface(kind: int) -> Material:
	if kind in _surfaces:
		return _surfaces[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.87
	if kind in [STONE,SLAB,VELVET]:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * (0.50 if kind == SLAB else (2.5 if kind == VELVET else 0.394))
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.normal_enabled = true
		m.normal_scale = 0.48
		if kind == STONE:
			m.albedo_texture = preload("res://memory/opera/white_plaster_02_diff_1k.jpg")
			m.normal_texture = preload("res://memory/opera/white_plaster_02_nor_gl_1k.jpg")
			m.albedo_color = Color(1.39,1.44,1.51)
			m.normal_scale = 0.32
		elif kind == SLAB:
			m.albedo_texture = preload("res://memory/opera/granite_tile_04_diff_1k.jpg")
			m.normal_texture = preload("res://memory/opera/granite_tile_04_nor_gl_1k.jpg")
			m.albedo_color = Color(2.05,2.1,2.3)
		else:
			m.albedo_texture = preload("res://memory/opera/velour_velvet_diff_1k.jpg")
			m.normal_texture = preload("res://memory/opera/velour_velvet_nor_gl_1k.jpg")
			m.albedo_color = Color(1.46,4.0,3.55)
			m.normal_scale = 0.18
	elif kind == ICE:
		_surfaces[kind] = preload("res://memory/winter/snow.tres")
		return _surfaces[kind]
	if kind == LIT:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif kind == METAL:
		m.metallic = 0.54
		m.roughness = 0.31
	elif kind == VELVET:
		m.rim_enabled = true
		m.rim = 0.28
		m.rim_tint = 0.73
	elif kind == GLASS:
		m.roughness = 0.14
		m.metallic = 0.25
	_surfaces[kind] = m
	return m

func place(form: String, p: Vector3, size: Vector3, tint: Color, kind: int, b: Basis) -> void:
	var key := form + str(kind)
	if not _batches.has(key):
		_batches[key] = [_mesh[form], kind, [], PackedColorArray()]
	var group: Array = _batches[key]
	group[2].push_back(_root * Transform3D(b.scaled_local(size), p))
	group[3].push_back(tint)

func box(p: Vector3, size: Vector3, col: Color, kind := STONE, b := Basis.IDENTITY) -> void:
	place("tile",p,size,col,kind,b)

func ball(p: Vector3, size: Vector3, col: Color, kind := STONE, b := Basis.IDENTITY) -> void:
	place("bulb",p,size,col,kind,b)

func column(p: Vector3, diameter: float, h: float, col: Color, kind := STONE, b := Basis.IDENTITY) -> void:
	place("pipe",p,Vector3(diameter,h,diameter),col,kind,b)

func line(a: Vector3, b: Vector3, r: float, col: Color, kind := METAL) -> void:
	var v := b-a
	if v.length_squared() < 0.0000001:
		return
	column((a+b)*0.5, 2*r, v.length(), col, kind, Basis(Quaternion(Vector3.UP,v.normalized())))

func flush(target: Node3D = self) -> void:
	for key: String in _batches:
		var group: Array = _batches[key]
		var transforms: Array = group[2]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = group[0]
		batch.instance_count = transforms.size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,transforms[i])
			batch.set_instance_color(i,group[3][i])
		var node := MultiMeshInstance3D.new()
		node.name = key
		node.multimesh = batch
		node.material_override = _surface(group[1])
		if group[1] in [LIT,BODY,HEAD,PIT_BODY,PIT_HEAD,CRYSTAL]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		target.add_child(node)
	_batches.clear()

func solid(p: Vector3, size: Vector3, b := Basis.IDENTITY) -> void:
	if not _body:
		_body = StaticBody3D.new()
		_body.name = "Stonework"
		add_child(_body)
	var hull := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hull.shape = shape
	hull.transform = _root * Transform3D(b,p)
	_body.add_child(hull)

func script_sign(p: Vector3, text: String, height: float, color: Color, b := Basis.IDENTITY) -> void:
	var letters := Label3D.new()
	letters.font = preload("res://memory/fonts/CormorantGaramond.ttf")
	letters.text = text
	letters.font_size = 100
	letters.pixel_size = height / 74.0
	letters.outline_size = 0
	letters.modulate = color
	letters.transform = _root * Transform3D(b,p)
	add_child(letters)

func bulb_at(p: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var glow := OmniLight3D.new()
	glow.position = _root * p
	glow.light_color = color
	glow.light_energy = energy
	glow.omni_range = reach
	glow.omni_attenuation = 0.85
	add_child(glow)
	return glow


func frame(p: Vector3,w: float,h: float,r: float,d: float,col: Color,k := STONE) -> void:
	for s in [-1,1]:
		box(p+Vector3.RIGHT*w*0.5*s,Vector3(r,h+r,d),col,k)
		box(p+Vector3.UP*h*0.5*s,Vector3(w,r,d),col,k)

func arch(p: Vector3, r: float, thickness: float, depth: float, col: Color, k := STONE, pieces := 32) -> void:
	for j in pieces:
		var b := Basis(Vector3.BACK,PI / pieces * (j+0.5))
		box(p+b.x*r,Vector3(thickness, (2*r+thickness)*tan(PI/(2*pieces))*1.012,depth),col,k,b)

func ellipse(p: Vector3, rx: float, rz: float, w: float, h: float, col: Color, k := STONE,
		start := 0.0, end := TAU, n := 64) -> void:
	var a := p+Vector3(rx*sin(start),0,rz*cos(start))
	for i in n:
		var angle := lerpf(start,end,float(i+1)/n)
		var b := p+Vector3(rx*sin(angle),0,rz*cos(angle))
		var delta := b-a
		box((a+b)*0.5,Vector3(delta.length()+w*0.1,h,w),col,k,Basis(Vector3.UP,-atan2(delta.z,delta.x)))
		a = b

func group_node(label: String, p: Vector3, target: Node3D = self) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = p
	target.add_child(pivot)
	return pivot

func surface_node(model: Mesh, mat: Material, p: Vector3, b := Basis.IDENTITY) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = model
	node.material_override = mat
	node.position = p
	node.basis = b
	add_child(node)
	return node
