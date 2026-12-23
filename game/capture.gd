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
	var room = load("res://main.tscn").instantiate()
	root.add_child(room)
	for i in 10:
		await process_frame
	room.set_physics_process(false)
	await shot(room,"")
	room.fx = false
	await shot(room,"-eco")
	room.fx = true
	room.active = 7
	room.music.change(7)
	room.music.sample_clock(1.7,0)
	room.update_press()
	room.bot.position.x = 354
	await shot(room,"-open")
	room.music.sample_clock(2.98,0)
	room.music.sample_clock(0.048,0)
	room.update_press()
	room.bot.position.x = 571
	await shot(room,"-hit")
	room.scroll = 500
	room.passed = true
	room.bot.position.x = 647
	room.music.sample_clock(1.55,0)
	room.update_press()
	await shot(room,"-gate")
	quit()
