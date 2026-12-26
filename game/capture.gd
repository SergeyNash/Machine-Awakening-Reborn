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
	room.raised = true
	for item in [[9480,0.84,"-pendulum"],[10850,1.9,"-arrow"],[5055,1.0,"-lift"]]:
		room.bot.position = Vector2(item[0],247)
		room.scroll = item[0]-200
		room.terrain.update(room,room.bot.position,room.get_viewport_rect().size)
		room.music.sample_clock(item[1]*room.music.STEP,0)
		room.works.sync(room)
		if item[2]=="-lift":
			room.freight.index = 1
			room.freight.floor_y = 262
		await shot(room,item[2])
	var sh = room.tower
	sh.arrive(room,1,120,false)
	room.scroll = sh.X-20
	room.camera_y = sh.height(1)-261
	sh.notes = [2,0,1]
	sh.editing = true
	sh.draft = 1
	await shot(room,"-puzzle")
	quit()
