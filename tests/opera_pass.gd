extends SceneTree
# Diagnostic listener. Normal street playback supplies every input and camera.
var game
var playback
var dest: String
var args: PackedStringArray
var clip: FileAccess
var pipe_ref:Dictionary={}
var stream_limit:=0
var index := 0
var rows := []
var shots := {}
var last := 0
var epoch := 0.
var clay := StandardMaterial3D.new()
var neutral := Environment.new()

func _initialize(): start.call_deferred()

func start():
	args = OS.get_cmdline_user_args()
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.unfocusable=true
	root.size=Vector2i(1920,1080)
	root.position=Vector2i(1670,875)
	await process_frame
	game=load("res://memory/episode.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	playback=load("res://review/square_walk.gd").new()
	game.add_child(playback)
	for arg in args:
		if arg.begins_with("--frames="):
			dest="res://build/"+arg.trim_prefix("--frames=")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	if "--film" in args: clip=FileAccess.open(dest+"route.rgba",FileAccess.WRITE)
	for arg in args:
		if arg.begins_with("--movie="):
			var ffmpeg:=arg.trim_prefix("--movie=")
			var params:=PackedStringArray(["-loglevel","error","-nostdin","-y","-f","rawvideo","-pix_fmt","rgba","-video_size","1920x1080","-framerate","60","-i","pipe:0","-vf","scale=out_color_matrix=bt709:out_range=tv,format=yuv420p","-threads","5","-an","-c:v","libx264","-preset","fast","-crf","16","-colorspace","bt709","-color_trc","bt709","-color_primaries","bt709","-movflags","+faststart",ProjectSettings.globalize_path(dest+"route.mp4")])
			pipe_ref=OS.execute_with_pipe(ffmpeg,params,true)
			if not pipe_ref.has("stdio"):
				quit(3)
				return
			clip=pipe_ref.stdio
			if "--probe" in args:stream_limit=72
	playback.play(game)
	while game.phase!="wide":await process_frame
	if "--clay" in args: matte()
	game.tree_exiting.connect(finish)
	RenderingServer.frame_post_draw.connect(sample)

func matte():
	clay.albedo_color=Color(.56,.565,.57)
	clay.roughness=.78
	clay.cull_mode=BaseMaterial3D.CULL_DISABLED
	neutral.background_mode=Environment.BG_COLOR
	neutral.background_color=Color("abb2b9")
	neutral.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	neutral.ambient_light_color=Color.WHITE
	neutral.ambient_light_energy=.51
	neutral.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	for item in game.place.find_children("*","Light3D",true,false): item.visible=false
	var key:=DirectionalLight3D.new()
	key.shadow_enabled=true
	key.directional_shadow_max_distance=58.
	key.shadow_blur=1.65
	key.rotation_degrees=Vector3(-36,37,0)
	key.light_energy=.84
	game.place.add_child(key)
	game.player.visible=false
	game.sky.visible=false
	if game.place.crowd and not "--wardrobe" in args:game.place.crowd.visible=false
	for node in game.place.find_children("*","GeometryInstance3D",true,false):
		if node.extra_cull_margin>=100. or node is GPUParticles3D or node is CPUParticles3D:
			node.visible=false
		elif node is MeshInstance3D or node is MultiMeshInstance3D:
			if node.material_override is ShaderMaterial and node.material_override.shader.resource_path.get_file() in ["glint.gdshader","aura.gdshader","halo.gdshader","storm.gdshader","skitter.gdshader","lace.gdshader","support.gdshader","track.gdshader","powder.gdshader","breath.gdshader"]:
				node.visible=false
			else:
				node.material_override=clay
	for layer in game.find_children("*","CanvasLayer",true,false):layer.visible=false
	game.cine.environment=neutral
	game.player.view.environment=neutral

func sample():
	var tick:=Time.get_ticks_usec()
	if not is_instance_valid(game):return
	var cam:=root.get_camera_3d()
	if not cam:return
	if last>0 and (game.phase=="climb" or (game.phase=="wide" and game.t>1.)):
		rows.append([game.phase,game.step,game.t,tick-last,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.])
		if not epoch:epoch=Time.get_unix_time_from_system()
	last=tick
	var snap:=""
	if "--extras" in args and game.phase=="climb":
		if game.t>20.3:snap="17-ledger"
		elif game.t>18.35:snap="16-eaves"
		elif game.step>=2 and game.t>13.86:snap="15-stone"
	if snap and not shots.has(snap):
		root.get_texture().get_image().save_png(dest+snap+".png")
		shots[snap]=null
	for mark in playback.marks:
		if not shots.has(mark) or shots[mark]==null:
			shots[mark]=[index,str(cam.global_transform),cam.fov,str(game.player.position)]
	if snap:shots[snap]=shots[snap] if shots[snap]!=null else [index,str(cam.global_transform),cam.fov,str(game.player.position)]
	if clip:
		var frame:=root.get_texture().get_image()
		if frame.get_format()!=Image.FORMAT_RGBA8: frame.convert(Image.FORMAT_RGBA8)
		if not clip.store_buffer(frame.get_data()):
			push_error("Recording interrupted")
			clip.close()
			clip=null
			quit(3)
	index+=1
	if index==stream_limit:
		clip.close()
		clip=null
		quit()

func finish():
	var end:=Time.get_unix_time_from_system()
	RenderingServer.frame_post_draw.disconnect(sample)
	if clip:clip.close()
	var total_us:=0
	for entry in rows:total_us+=int(entry[3])
	var record={"fps":1000000.*rows.size()/maxi(1,total_us),"frames":index,"samples":rows,"shots":shots,"start":epoch,"end":end,
		"gpu":RenderingServer.get_video_adapter_name(),"pid":OS.get_process_id(),"audio":AudioServer.get_driver_name(),
		"vsync":DisplayServer.window_get_vsync_mode(),"method":RenderingServer.get_current_rendering_method(),
		"msaa":root.msaa_3d,"size":[root.size.x,root.size.y],"at_window":game.near and game.step==5}
	var f:=FileAccess.open(dest+"report.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(record))
	print("Review ",index," frames, ",record.size," ",record.audio," ",record.method," ",record.at_window)
