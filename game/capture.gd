extends SceneTree

func _initialize():
	capture.call_deferred()

func shot(room, suffix):
	room.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var path = ProjectSettings.globalize_path("res://").path_join("../build/workshop"+suffix+".png").simplify_path()
	if root.get_texture().get_image().save_png(path)!=OK:
		quit(1)

func capture():
	var room = load("res://campaign.tscn").instantiate()
	root.add_child(room)
	room.set_physics_process(false)
	room.screen = ""
	for i in 8:
		await process_frame
	await shot(room,"")
	room.active = 7
	room.passed = true
	room.music.change(7)
	room.music.sample_clock(1.63,0)
	room.duo = 20
	room.lift_y = 54
	room.raised = true
	room.music.arrange(5,3.0)
	for item in [[5780,39,-208,"-fork"],[6120,-117,-350,"-upper"],[1690,135,-112,"-lift"]]:
		room.scroll = item[0]-170
		room.bot.position = Vector2(item[0],item[1])
		room.camera_y = item[2]
		room.terrain.update(room,room.bot.position,room.get_viewport_rect().size)
		room.checkpoint = 5780
		if item[3]=="-lift":
			room.lift_y = 150
			room.descending = true
		await shot(room,item[3])
	quit()
