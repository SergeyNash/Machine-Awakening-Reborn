extends SceneTree

func _initialize():
	capture.call_deferred()

func capture():
	var room = load("res://main.tscn").instantiate()
	root.add_child(room)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var err = root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://").path_join("../build/workshop.png").simplify_path())
	room.pause_game()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://").path_join("../build/workshop-models.png").simplify_path())
	room.stopped = false
	for i in 3:
		room.model = i
		await physics_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://").path_join("../build/workshop-%d.png" % i).simplify_path())
	quit(err)
