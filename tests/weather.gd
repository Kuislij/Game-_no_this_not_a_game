extends SceneTree
# Same frame with and without each effect. Catches an empty GPU instance buffer.
var g
var failed:=false
func _initialize(): run.call_deferred()
func image_at(name:String)->Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	pic.save_png("res://build/"+name+".png")
	return pic
func check_pixels(what:String,a:Image,b:Image,minimum:int):
	var n:=0
	var peak:=0.
	for x in range(0,a.get_width(),2):
		for y in range(0,a.get_height(),2):
			var diff:=absf(a.get_pixel(x,y).b-b.get_pixel(x,y).b)
			if diff>.034:n+=4
			peak=maxf(diff,peak)
	print(what," pixels ",n," peak ",peak)
	if n<minimum:
		failed=true
		push_error("Missing or faint effect "+what)
func run():
	g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	g.set_process_input(false)
	g.set_physics_process(false)
	g.set_process(false)
	g.sound.toggle()
	g.player.shake=.22
	g._enter("park")
	g.player.show()
	g.park.pendant.hide()
	g.sky.flakes.speed_scale=0.
	for i in 94: g._process(.033)
	for i in 7:await physics_frame
	var a:=await image_at("weather")
	g.sky.snow.hide()
	var b:=await image_at("weather-clear")
	check_pixels("Snow",a,b,12000)
	g._enter("row")
	g._enter("pan")
	for i in 434: g._process(.033)
	var stars:=g.flashes.get_node("Fans") as MultiMeshInstance3D
	print("Camera flashes ",stars.multimesh.instance_count," energy ",g.flashes.pulses.get_shader_parameter("energy"))
	await process_frame
	a=await image_at("flare")
	stars.hide()
	b=await image_at("flare-clear")
	check_pixels("Flashes",a,b,320)
	g.flashes.hide()
	a=await image_at("bank-clear")
	check_pixels("Glare",a,b,1200)
	g.queue_free()
	await process_frame
	await create_timer(.3).timeout
	quit(1 if failed else 0)
