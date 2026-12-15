extends SceneTree
func _initialize(): start.call_deferred()
func start():
	var g=load("res://memory/episode.tscn").instantiate()
	root.add_child(g)
	current_scene=g
	var replay=load("res://review/square_walk.gd").new()
	g.add_child(replay)
	replay.play(g)
