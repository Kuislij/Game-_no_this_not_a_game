extends Node
## Opt-in inspection only. No changes to the route, camera or weather in ordinary play.
## Recreate each still in the live stage with a fixed lens and a deterministic clock.
const SEED:=12041941
const VIEW:=Vector2i(1920,1080)
const DT:=1./60.
const STREET:=[
	["01-front",Vector3(22.65,.001,15),Vector3(9.86,3.55,28.5),Vector3(2.04,9.67,-1),55.,1.625],
	["02-lantern",Vector3(22.65,.001,11.94),Vector3(23.185,.31,11.208),Vector3(22.65,.21,11.9),39.,11.25],
	["03-behind",Vector3(22.65,.001,7.64),Vector3(22.65,.6576,9.157),Vector3(22.65,.391,7.64),60.16,15.57],
	["04-tiles",Vector3(22.65,.001,3.8),Vector3(23.18,.143,4.76),Vector3(22.6,.15,3.32),50.,17.9],
	["05-step",Vector3(22.65,1.8696,-1.5),Vector3(23.67,2.159,-.84),Vector3(22.62,2.03,-1.57),43.,22.47],
	["06-ledge",Vector3(22.65,3.381,-8.812),Vector3(22.88,3.885,-7.41),Vector3(22.45,3.63,-8.91),55.,30.4],
	["07-bench",Vector3(22.65,.48,1.3),Vector3(23.73,.69,2.37),Vector3(22.685,.47,1.29),54.,20.3],
	["08-passage",Vector3(22.65,.001,10.655),Vector3(22.65,.6576,12.172),Vector3(22.65,.391,10.655),60.16,13.33],
	["09-stairs",Vector3(-1.36,.002,6.58),Vector3(-.6,.188,7.38),Vector3(-1.39,.24,5.71),56.,17.9],
	["10-profile",Vector3(22.65,.001,11.94),Vector3(23.69,.294,11.91),Vector3(22.65,.211,11.98),34.,11.25],
]
var host
var root_window:Window
var out:String
var log_file:FileAccess
var cam:Camera3D
var actor
var errors:=0
var args:=OS.get_cmdline_user_args()

func play(episode):
	host=episode
	reparent(get_tree().root)
	root_window=get_tree().root
	root_window.mode=Window.MODE_WINDOWED
	root_window.borderless=true
	root_window.size=VIEW
	root_window.position=Vector2i.ZERO
	host.set_process(false)
	host.set_physics_process(false)
	host.set_process_input(false)
	host.test_inputs=true
	host.hud.hide()
	host.optics.hide()
	host.optics.screen.hide()
	var folder:="plates"
	for arg in args:
		if arg.begins_with("--frames="):folder=arg.trim_prefix("--frames=")
	var base:=ProjectSettings.globalize_path("res://build") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	out=base.path_join(folder)
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		push_error("Cannot write "+out)
		get_tree().quit(1)
		return
	log_file=FileAccess.open(out.path_join("settings.txt"),FileAccess.WRITE)
	if not log_file:
		get_tree().quit(1)
		return
	await get_tree().process_frame
	cam=host.cine
	cam.make_current()
	actor=host.player.hero
	log_data(["Game",host.revision,host.scene_file_path,actor.coat_root.scene_file_path])
	log_data(["Render",Engine.get_version_info().string,RenderingServer.get_current_rendering_method(),RenderingServer.get_video_adapter_name()])
	await RenderingServer.frame_post_draw
	log_data(["Buffer: window / saved pixels / canvas / 3D scale / MSAA enum / SSAA enum / TAA / aniso enum",root_window.size,root_window.get_texture().get_image().get_size(),root_window.get_visible_rect().size,
		root_window.scaling_3d_scale,root_window.msaa_3d,root_window.screen_space_aa,root_window.use_taa,
		ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level")])
	await raster()
	seed(SEED)
	if not "--street-only" in args:await neutral()
	if not "--neutral-only" in args:await square()
	host.sound.reset()
	host.sound.music.stop()
	host.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(.58).timeout
	log_data(["End",errors])
	log_file.close()
	get_tree().quit(1 if errors else 0)

func log_data(values:Array):
	var line:=""
	for v in values:line+=str(v)+"  "
	log_file.store_line(line)
	log_file.flush()
	print(line)

func raster():
	# Read the actual dimensions out of the depth texture, before 2D stretch.
	# Black/white bars survive tonemapping and conversion to 8-bit.
	var surface:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.,2.)
	surface.mesh=quad
	surface.extra_cull_margin=500.
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m:=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
uniform sampler2D z : hint_depth_texture, filter_nearest, repeat_disable;
void vertex(){ POSITION=vec4(VERTEX.xy,1.,1.); }
void fragment(){
	ivec2 dims=textureSize(z,0);
	int col=int(floor(32.*SCREEN_UV.x));
	int num=col<16 ? dims.x : dims.y;
	ALBEDO=vec3(float((num>>(col%16))&1));
	ALPHA=1.;
}
"""
	m.render_priority=127
	surface.material_override=m
	add_child(surface)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic:=root_window.get_texture().get_image()
	var measured:=Vector2i.ZERO
	for i in 32:
		if pic.get_pixel(int((i+.5)*pic.get_width()/32.),pic.get_height()/2).r>.5:
			measured[i/16]+=1<<(i%16)
	log_data(["Depth",measured])
	surface.free()
	if measured!=VIEW:
		errors+=1
		push_error("Unexpected scene depth dimensions "+str(measured))

func take(label:String,eye:Vector3,target:Vector3,angle:float):
	cam.global_position=eye
	cam.look_at(target,Vector3.UP)
	cam.fov=angle
	cam.make_current()
	for i in 3:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic:=root_window.get_texture().get_image()
	var path:=out.path_join(label+".png")
	if pic==null or pic.is_empty() or pic.get_size()!=VIEW or pic.save_png(path)!=OK:
		errors+=1
		push_error("Capture failed "+path)
	else:log_data([label,cam.global_transform,cam.fov,cam.near,cam.far,host.player.position,pic.get_size()])

func neutral():
	host.place.hide()
	host.player.visible=true
	host.player.spawn(Vector3.ZERO,0.)
	host.player.position=Vector3.ZERO
	var stage:=Node3D.new()
	add_child(stage)
	var ground:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(90,90)
	ground.mesh=plane
	var paper:=StandardMaterial3D.new()
	paper.albedo_color=Color("85878a")
	paper.roughness=1.
	ground.material_override=paper
	stage.add_child(ground)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("818389")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.356
	cam.environment=env
	for v in [[Vector3(-46.,142.,0.),.46],[Vector3(-24.,-48.,0.),.185]]:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=v[0]
		light.light_energy=v[1]
		light.shadow_enabled=v[1]>.31
		light.directional_shadow_max_distance=4.
		light.shadow_bias=.015
		light.shadow_normal_bias=.59
		stage.add_child(light)
	actor.pose(.0,.0,-1.,"")
	for i in 90:actor.pose(DT,.0,-1.,"")
	log_data(["Neutral",env.tonemap_mode,env.tonemap_exposure,env.ambient_light_energy])
	await take("00-neutral",Vector3(.715,.339,-.85),Vector3(0.,.21,-.055),34.)
	await take("00-side",Vector3(1.24,.281,.07),Vector3(0.,.233,.081),31.5)
	await take("00-face",Vector3(.212,.32,-.76),Vector3(.0,.297,-.241),31.)
	await take("00-back",Vector3(.187,.284,.944),Vector3(0.,.211,.065),36.)
	stage.free()
	cam.environment=null
	host.place.show()

func square():
	seed(SEED)
	host._enter("wide")
	host._enter("climb")
	cam.make_current()
	host.optics.show()
	host.optics.screen.show()
	var winter=host.sky
	var env:Environment=winter.env
	log_data(["Outside",SEED,721,env.tonemap_mode,env.tonemap_exposure,env.ambient_light_color,env.ambient_light_energy,
		winter.sun.rotation_degrees,winter.sun.light_color,winter.sun.light_energy])
	var snow=winter.snow
	var elapsed:=.0
	for point in STREET:
		var actor_at:Vector3=point[1]
		var eye:Vector3=point[2]
		var target:Vector3=point[3]
		host.player.spawn(actor_at,.0)
		host.player.position=actor_at
		actor.pose(.0,.0,-1.,"")
		for i in 48:actor.pose(DT,.0,-1.,"")
		cam.global_position=eye
		cam.look_at(target,Vector3.UP)
		cam.fov=point[4]
		cam.make_current()
		var t:float=point[5]
		var phase:="wide" if t<7.5 else "climb"
		host.t=t if phase=="wide" else t-7.5
		host.total=t
		snow.clock=.0
		snow.travel=.0
		var gust:=.0
		while snow.clock<t-.00001:
			var dt:=minf(DT,t-snow.clock)
			gust=snow.move(dt,"wide" if snow.clock<7.5 else "climb",maxf(.0,snow.clock-(7.5 if snow.clock>=7.5 else .0)),eye)
		winter.flakes.position=eye+Vector3(-1,3,-2)
		host.place.weather(phase,host.t,gust,winter)
		if host.place.crowd:
			while elapsed<t-.000001:
				var dt:=minf(.05,t-elapsed)
				host.place.crowd.advance(dt,host,gust)
				elapsed+=dt
			for i in 8:host.place.crowd.advance(DT,host,gust)
		host.optics.update(host)
		log_data(["Snow",t,snow.clock,snow.travel,gust,env.fog_depth_begin,env.fog_depth_end])
		await take(point[0],eye,target,point[4])
