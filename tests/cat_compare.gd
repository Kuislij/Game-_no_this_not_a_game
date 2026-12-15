extends SceneTree
## Compare two captures from cat_view.gd using the same camera and light.
## Run with --headless --script res://tests/cat_compare.gd -- before after output.png

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3:
		push_error("Expected old directory, new directory and output PNG")
		quit(1)
		return
	var poses := ["near","side","walk22","back"]
	var sheet := Image.create_empty(1440,405*poses.size(),false,Image.FORMAT_RGB8)
	for row in poses.size():
		for side in 2:
			var path := args[side].path_join("cat_"+poses[row]+".png")
			var source := Image.load_from_file(path)
			if not source or source.is_empty():
				push_error("Missing image "+path)
				quit(1)
				return
			source.convert(Image.FORMAT_RGB8)
			source.resize(720,405,Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(source,Rect2i(0,0,720,405),Vector2i(side*720,row*405))
	var status := sheet.save_png(args[2])
	quit(0 if status==OK else 1)
