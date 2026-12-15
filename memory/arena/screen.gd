extends Node3D
const Replay := preload("res://memory/arena/scoreboard.gd")
const Batch := preload("res://memory/arena/batch.gd")
const POSITION := Vector3(0,12.8,-124.0)
const SIZE := Vector2(39.,17.5)
const STEEL := Color("677687")
const BLACK := Color("111522")
var replay := Replay.new()
var monitor := SubViewport.new()

func build() -> void:
	position = POSITION
	monitor.size = Vector2i(Replay.WIDTH, Replay.HEIGHT)
	monitor.disable_3d = true
	monitor.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(monitor)
	monitor.add_child(replay)
	var display := MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = SIZE
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = monitor.get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	panel.material = mat
	display.mesh = panel
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(display)
	var frame := Batch.new()
	var x := Vector3.RIGHT*SIZE.x*.5
	var y := Vector3.UP*SIZE.y*.5
	for edge: int in [-1,1]:
		frame.beam(x*edge-y, x*edge+y,.33,BLACK)
		frame.beam(x*edge+y, x*edge+Vector3(0,14,-44),.085,STEEL)
		frame.beam(x*edge+y, x*2.7*edge+Vector3(0,13,-1),.115,STEEL)
		frame.beam(y*edge-x, y*edge+x,.35,BLACK)
		frame.beam(y*edge-x, y*edge+x,.073,STEEL)
	for j in 16:
		frame.beam(y-x+Vector3.RIGHT*j*SIZE.x/16., y-x+Vector3.RIGHT*(j+1)*SIZE.x/16.+Vector3.UP*.8,.065,STEEL)
	frame.beam(y-x+Vector3.UP*.77,y+x+Vector3.UP*.77,.1,STEEL)
	frame.add(self, "Rigging")

func tick(elapsed: float) -> void:
	if floori(elapsed*24.) != floori(replay.time*24.):
		replay.time = elapsed
		replay.queue_redraw()
		monitor.render_target_update_mode = SubViewport.UPDATE_ONCE
