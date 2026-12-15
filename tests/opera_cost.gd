extends SceneTree
# Paired render-only samples. Keep the actual W key, weather, camera and pose frozen
# across ABBA windows, including all collision shapes and skeletons. Hide only
# the crowd node (people, carried items, breath and tracks). No disk I/O in samples.
var dest := "res://build/cost"
var game
var ticks := [["wide",1.58],["climb",3.87]]
var rows := PackedStringArray(["scene,people,block,frame,delta_us,draw_calls,primitives,video_mib"])

func _initialize(): start.call_deferred()

func start():
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.unfocusable=true
	root.size=Vector2i(1920,1080)
	root.position=Vector2i(1670,875)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):dest="res://build/"+arg.trim_prefix("--frames=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	await process_frame
	game=load("res://memory/episode.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	var playback=load("res://review/sequence.gd").new()
	game.add_child(playback)
	playback.play_take(game,"weather")
	for mark in ticks:
		while game.phase!=mark[0] or game.t<mark[1]-.0001:await process_frame
		# Processing stops at the next frame, after all current animation updates.
		await RenderingServer.frame_post_draw
		var clock:float=game.t
		var crowd=game.place.crowd
		var cam:=root.get_camera_3d()
		print("Hold ",game.phase," ",clock," ",cam.global_transform," ",cam.fov," ",root.size)
		if game.phase=="climb":
			var reduced:=0
			var loaded:=0
			for guest in crowd.people:
				var person=guest.actor
				if "_coarse" in person and person._coarse!=null:
					loaded+=1
					if person._coarse==person.actor.mesh:reduced+=1
			print("Distance meshes available ",loaded," active ",reduced)
		paused=true
		var phase_name:String=game.phase
		var number:=0
		for show_group in [true,false,false,true]:
			crowd.visible=show_group
			for j in 18:await RenderingServer.frame_post_draw
			var last:=Time.get_ticks_usec()
			for j in 48:
				await RenderingServer.frame_post_draw
				var now:=Time.get_ticks_usec()
				rows.append("%s,%d,%d,%d,%d,%d,%d,%.2f"%[phase_name,int(show_group),number,j,now-last,
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.])
				last=now
			number+=1
		if game.t!=clock:
			printerr("Playback clock moved during hold")
			quit(1)
			return
		paused=false
	var f:=FileAccess.open(dest+"/visibility.csv",FileAccess.WRITE)
	f.store_string("\n".join(rows)+"\n")
	f.close()
	print("Samples ",rows.size()-1)
	# Let the original playback finish and release the episode itself.
	# Its normal walk and shutter checks remain active.
