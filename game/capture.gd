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
	room.scroll = 1390
	room.lift_y = 150
	room.camera_y = -112
	room.bot.position = Vector2(1690,135)
	room.checkpoint = 1420
	await shot(room,"-lift")
	room.lift_y = 54
	room.raised = true
	for item in [[2360,54,"-platform"],[3870,262,"-console"],[4520,262,"-belt"]]:
		room.scroll = item[0]-245
		room.bot.position = Vector2(item[0],item[1]-15)
		room.camera_y = item[1]-262
		for mark in room.marks:
			if mark<item[0]:
				room.checkpoint = mark
		await shot(room,item[2])
	room.bot.position = Vector2(3860,247)
	room.scroll = 3740
	room.duo = 28
	room.music.change(7,28)
	room.music.sample_clock(1.50,0)
	await shot(room,"-pair")
	room.panel = true
	room.draft = 20
	room.four = true
	await shot(room,"-editor")
	room.panel = false
	room.stopped = true
	room.mixer = true
	room.music.arrange(5,3.0)
	await shot(room,"-mix")
	room.cleared = 12
	room.show_page("home")
	await shot(room,"-home")
	quit()
