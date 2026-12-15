extends RefCounted
## Eight guests nearest the cat. One independent set of parameters per person,
## shared, immutable maps. UV.x stores 0..8 divided by 8, UV.y = 0.5 + rest.z
## for cloth, denim, leather and rubber, before the Blender-to-glTF axis change.

const CLOTHING := preload("res://memory/opera/patrons/front/wardrobe.gdshader")
const TWEED := preload("res://memory/opera/patrons/front/tweed.png")
const SHELL := preload("res://memory/opera/patrons/front/shell.png")
const KNIT := preload("res://memory/opera/patrons/front/knit.png")
const LEATHER := preload("res://memory/opera/patrons/front/leather.png")
const DENIM := preload("res://memory/opera/patrons/front/denim.png")
const RIME := preload("res://memory/opera/patrons/front/rime.png")

# Finish, weave scale, knit loop scale, jean fade, polished leather, snow retention.
# 0 = diagonal overcoat wool, 1 = brushed wool, 2 = down, 3 = canvas, 4 = ripstop.
const RECIPES := {
	37: [0,1.08,1.55,.18,.77,.71],
	39: [1,.93,1.74,.34,.86,.37],
	42: [1,1.25,2.13,.14,.95,.81],
	44: [2,1.03,1.88,.55,.49,.63],
	47: [0,1.26,1.54,.06,.88,.78],
	48: [3,1.06,1.75,.58,.35,.64],
	54: [2,1.07,2.33,.36,.61,.92],
	69: [4,.94,1.85,.85,.25,.59],
}

static func material(guest_id:int) -> ShaderMaterial:
	var recipe:Array = RECIPES.get(guest_id,RECIPES[37])
	var cloth := ShaderMaterial.new()
	cloth.shader = CLOTHING
	cloth.set_shader_parameter("outer_map",SHELL if recipe[0] >= 2 else TWEED)
	cloth.set_shader_parameter("knit_map",KNIT)
	cloth.set_shader_parameter("jeans_map",DENIM)
	cloth.set_shader_parameter("hide_map",LEATHER)
	cloth.set_shader_parameter("rime_map",RIME)
	cloth.set_shader_parameter("cut",recipe[0])
	cloth.set_shader_parameter("scale_weave",recipe[1])
	cloth.set_shader_parameter("scale_knit",recipe[2])
	cloth.set_shader_parameter("wash",recipe[3])
	cloth.set_shader_parameter("polish",recipe[4])
	cloth.set_shader_parameter("retention",recipe[5])
	cloth.set_shader_parameter("green_hat",guest_id == 54)
	cloth.set_shader_parameter("guest",guest_id)
	cloth.set_shader_parameter("swatch",Vector2(fposmod(.41421356*guest_id,1.),fposmod(.61803399*guest_id,1.)))
	cloth.set_shader_parameter("tint",Vector3.ONE)
	cloth.set_shader_parameter("dye",0.)
	return cloth
