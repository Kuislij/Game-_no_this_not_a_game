extends RefCounted

static var grain:NoiseTexture2D
static func clouds()->NoiseTexture2D:
	if grain:return grain
	var noise:=FastNoiseLite.new()
	noise.seed=1941
	noise.frequency=.021
	noise.fractal_octaves=5
	grain=NoiseTexture2D.new()
	grain.width=384
	grain.height=384
	grain.seamless=true
	grain.noise=noise
	return grain

static func night(env:Environment,stadium:bool):
	var sky:=Sky.new()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://memory/winter/december.gdshader")
	material.set_shader_parameter("field",clouds())
	material.set_shader_parameter("stadium",stadium)
	sky.sky_material=material
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
