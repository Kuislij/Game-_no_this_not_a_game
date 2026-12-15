extends Node3D
## Два табло на торцевых трибунах. Площадь каждого 92 м².
const Replay := preload("res://memory/arena/scoreboard.gd")
const Batch := preload("res://memory/arena/batch.gd")
const POSITION := Vector3(0,17.5,-182.)
const SIZE := Vector2(12.8,7.1875)
const STEEL := Color("515864")
const BLACK := Color("12161d")
var replay := Replay.new()
var monitor := SubViewport.new()

func build() -> void:
	position = POSITION
	monitor.size = Vector2i(Replay.WIDTH,Replay.HEIGHT)
	monitor.own_world_3d = true
	monitor.msaa_3d = Viewport.MSAA_4X
	monitor.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(monitor)
	monitor.add_child(replay)
	replay.build(monitor)
	var panel := QuadMesh.new()
	panel.size = SIZE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://memory/arena/led.gdshader")
	mat.set_shader_parameter("live",monitor.get_texture())
	panel.material = mat
	var frame := Batch.new()
	var x := Vector3.RIGHT*SIZE.x*.5
	var y := Vector3.UP*SIZE.y*.5
	var depth := Vector3.FORWARD*.86
	frame.quad(-x-y+depth,x-y+depth,x+y+depth,-x+y+depth,BLACK)
	for edge: int in [-1,1]:
		var side := x*edge
		var bar := y*edge
		frame.quad(side-y,side+y,side+y+depth,side-y+depth,STEEL,BLACK)
		frame.quad(bar-x,bar+x,bar+x+depth,bar-x+depth,BLACK,STEEL)
		frame.beam(side-y,side+y,.17,BLACK)
		frame.beam(side-y,side+y,.018,STEEL)
		frame.beam(bar-x,bar+x,.17,BLACK)
		frame.beam(bar-x,bar+x,.022,STEEL)
		var rear := side*.76+depth
		var foot := rear - Vector3(0,5.15,1.25)
		frame.beam(rear+y,foot,.23,STEEL)
		frame.beam(rear+y,foot+Vector3(0,0,-4),.15,STEEL)
		frame.beam(rear+y,foot+Vector3(0,0,-2.32),.127,BLACK)
		frame.beam(rear-y,foot+Vector3(0,0,-4),.145,BLACK)
		frame.beam(side-y,side-y+depth,.12,STEEL)
		frame.beam(side+y,side+y+depth,.12,STEEL)
	for j in 17:
		var r := Vector3.RIGHT*(j/16.-.5)*SIZE.x
		frame.beam(y+r+depth,y+r+depth+Vector3.UP*.37,.024,STEEL)
		frame.beam(y+r+depth,r-y+depth,.045,STEEL)
	frame.beam(y-x+depth+Vector3.UP*.37,y+x+depth+Vector3.UP*.37,.034,STEEL)
	for index in 2:
		var support := Node3D.new()
		support.name = "North" if index == 0 else "South"
		support.rotation.y = PI*index
		support.position.z = 189.*index
		add_child(support)
		var display := MeshInstance3D.new()
		display.mesh = panel
		display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		support.add_child(display)
		frame.add(support,"Rigging")

func tick(elapsed: float) -> void:
	if floori(elapsed*24.) != floori(replay.time*24.):
		replay.tick(elapsed)
		monitor.render_target_update_mode = SubViewport.UPDATE_ONCE
