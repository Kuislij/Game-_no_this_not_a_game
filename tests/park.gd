extends SceneTree
## Controlled views of the park for comparing silhouettes against the linked photographs.
func _initialize():
	run.call_deferred()

func run():
	var g = load("res://memory/episode.tscn").instantiate()
	g.test_inputs = true
	root.add_child(g)
	current_scene = g
	g.sound.toggle()
	g.set_process(false)
	await process_frame
	await picture("menu")
	g.start()
	g.t=2.3
	g._process(.01)
	await picture("glass")
	g.t=5.8
	g._process(.01)
	await picture("cat")
	g.hud.hide()
	g.park.spirit.hide()
	for stop in [["forge",Vector3.ZERO],["strings",g.park.VIOLIN],["cup",g.park.CUP]]:
		g._look(stop[1]+Vector3(0.18,1,2.79),stop[1]+Vector3.UP*.94,47)
		g.sky.flakes.position=g.cine.position+Vector3.UP*2
		await picture(stop[0])
	g._enter("park")
	g.player.show()
	g.hud.show()
	await create_timer(.2).timeout
	g._process(.02)
	await picture("path")
	g.queue_free()
	await create_timer(.3).timeout
	quit()

func picture(id):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/park_"+id+".png")

