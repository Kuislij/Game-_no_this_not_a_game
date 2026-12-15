extends RefCounted
## House finishes are separate from the architectural materials of the square.
## Use the same scans on stage, in the pit and in the box without loading copies.

static func velvet(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("fibres",preload("res://memory/opera/velour_velvet_diff_1k.jpg"))
	material.set_shader_parameter("nap_n",preload("res://memory/opera/velour_velvet_nor_gl_1k.jpg"))
	material.set_shader_parameter("nap_r",preload("res://memory/opera/salon/velour_velvet_rough_1k.jpg"))
	return material

static func wood() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://memory/opera/salon/joinery.gdshader")
	material.set_shader_parameter("pine_rgb",preload("res://memory/opera/touch/pine_rgb.jpg"))
	material.set_shader_parameter("pine_n",preload("res://memory/opera/touch/pine_n.jpg"))
	material.set_shader_parameter("pine_rao",preload("res://memory/opera/touch/pine_rao.jpg"))
	return material

static func brass() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://memory/opera/salon/brass.gdshader")
	material.set_shader_parameter("metal_crw",preload("res://memory/opera/touch/enamel_crw.jpg"))
	material.set_shader_parameter("metal_n",preload("res://memory/opera/touch/enamel_n.jpg"))
	return material
