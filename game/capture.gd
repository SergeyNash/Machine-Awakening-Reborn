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
	room.open_panel()
	room.draft = 73
	room.edit(9)
	await create_timer(0.55).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://").path_join("../build/workshop-panel.png").simplify_path())
	quit(err)
