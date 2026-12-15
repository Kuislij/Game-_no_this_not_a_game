extends SceneTree
# Replay the same route as the packaged --route-check, using the project's main scene.
func _initialize():
	begin.call_deferred()

func begin():
	var game=load("res://memory/episode.tscn").instantiate()
	game.test_inputs=true
	root.add_child(game)
	current_scene=game
	game.set_process_input(false)
	var replay=load("res://review/route.gd").new()
	root.add_child(replay)
	replay.begin(game)
