extends RefCounted

const SURFACE := preload("res://memory/opera/patina/castings.gdshader")
const PACKED := preload("res://memory/opera/patina/relief.png")
const NORMALS := preload("res://memory/opera/patina/grain.png")

static func _cast(tint: Color, alloy: float, gilt := 0., roof := 0.) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("metal",alloy)
	mat.set_shader_parameter("gilt",gilt)
	mat.set_shader_parameter("roof",roof)
	mat.set_shader_parameter("relief",PACKED)
	mat.set_shader_parameter("grain",NORMALS)
	return mat

static func finishes() -> Dictionary:
	return {
		"Ink": _cast(Color("295259"),0.),
		"Bronze": _cast(Color("bd915b"),1.),
		"Gold": _cast(Color("e6b968"),1.,1.),
		"Copper": _cast(Color("417970"),1.,0.,1.),
	}
