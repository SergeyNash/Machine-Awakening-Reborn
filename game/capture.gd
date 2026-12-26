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
	room.duo = 224
	room.raised = true
	room.music.sample_clock(6.08*room.music.STEP,0)
	room.works.sync(room)
	for item in [[4145,247,"-press"],[12170,247,"-route"],[6975,39,"-down"]]:
		room.bot.position = Vector2(item[0],item[1])
		room.scroll = item[0]-310
		room.camera_y = item[1]-247
		room.terrain.update(room,room.bot.position,room.get_viewport_rect().size)
		if item[2]=="-down":
			room.freight.index = 2
			room.freight.floor_y = 54
		await shot(room,item[2])
	quit()
