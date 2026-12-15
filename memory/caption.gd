extends TextureRect
## Two-times rasterization keeps the diagonals sharp as the plate turns.
const SANS := preload("res://memory/fonts/GolosText.ttf")
const SERIF := preload("res://memory/fonts/CormorantGaramond.ttf")
var ink := Control.new()
var sheet := SubViewport.new()
var text := []
var index := -1
var age := 0.0
var sway := 0.0
var opacity := 0.0

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.size = Vector2i(792,328)
	sheet.transparent_bg = true
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sheet)
	sheet.add_child(ink)
	ink.draw.connect(_print)
	texture = sheet.get_texture()
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = Vector2(511,253)
	material = ShaderMaterial.new()
	material.shader = preload("res://memory/glass.gdshader")
	hide()

func _print():
	if text.is_empty(): return
	var gold := Color("ffcd92")
	var white := Color("fcf6eb")
	ink.draw_string(SANS,Vector2(48,58),text[0],HORIZONTAL_ALIGNMENT_LEFT,600,29,gold)
	ink.draw_string(SERIF,Vector2(45,133),text[1],HORIZONTAL_ALIGNMENT_LEFT,710,71,white)
	ink.draw_multiline_string(SANS,Vector2(49,193),text[2],HORIZONTAL_ALIGNMENT_LEFT,691,33,3,white)
	ink.draw_line(Vector2(50,291),Vector2(692,291),Color("ffffff55"),1.5)
	for i in 3:
		ink.draw_rect(Rect2(703+18*i,287,10,9),gold if i==index else Color("ffffff77"))

func sync(id:int, content:Array, show_now:bool, dt:float, yaw:float):
	if index!=id:
		index=id
		text=content
		age=0.0
		opacity=0.0
		ink.queue_redraw()
		sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
	if show_now:
		age+=dt
	opacity=move_toward(opacity,1.0 if show_now else 0.0,dt*3.9)
	visible=opacity>0.001
	if not visible: return
	sway=lerpf(sway,clampf(yaw,-1.,1.),1.-exp(-dt*5.))
	var lift := 1.-smoothstep(.0,.69,age)
	var u := 1.-opacity
	rotation=deg_to_rad(-2.2-3.*lift+sway)
	position=Vector2(-13.-78.*lift+9.*sway,435.+u*22.+lift*24.)
	material.set_shader_parameter("angle",-.235-.65*lift+.06*sway)
	material.set_shader_parameter("appear",smoothstep(0.,1.,opacity))
	material.set_shader_parameter("light",age*1.35-.34)
