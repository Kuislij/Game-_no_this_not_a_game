extends SceneTree

func _initialize():
	begin.call_deferred()

func begin():
	seed(12041941)
	var g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	var test=load("res://review/plates.gd").new()
	g.add_child(test)
	test.play(g)
