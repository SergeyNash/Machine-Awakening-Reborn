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
	for item in [[7850,1.3,"-fan"],[8420,1.1,"-steam"],[9145,2.25,"-magnet"],[9470,0.8,"-rotor"],[9820,1.66,"-bridge"],[10300,1.4,"-arc"],[10870,2.0,"-shot"],[11335,2.32,"-lasers"]]:
		room.music.change(7,20)
		room.music.sample_clock(item[1]*room.music.STEP,0)
		room.works.sync(room)
		room.scroll = item[0]-180
		room.bot.position = Vector2(item[0],247)
		if item[2]=="-magnet":
			room.bot.position = room.works.head+Vector2(0,55)
			room.works.attached = true
		else:
			room.works.attached = false
		room.works.travelled = item[0]>9300
		for mark in room.marks:
			if mark<item[0]:
				room.checkpoint = mark
		await shot(room,item[2])
	quit()
