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
	room.active = 7
	room.music.change(7)
	room.music.sample_clock(1.63,0)
	room.update_press()
	room.bot.position.x = 239
	await shot(room,"-press")
	room.passed = true
	room.scroll = 428
	room.bot.position.x = 647
	await shot(room,"-bridge")
	room.scroll = 1260
	room.bot.position = Vector2(1654,146)
	room.checkpoint = 1420
	await shot(room,"-exit")
	room.bot.position = Vector2(1802,201)
	room.won = true
	room.new_record = true
	room.play_time = 37.4
	room.best_time = room.play_time
	room.deaths = 2
	room.falls = 1
	await shot(room,"-summary")
	room.queue_free()
	await process_frame
	var map = load("res://campaign.tscn").instantiate()
	map.section = 2
	root.add_child(map)
	map.cleared = 2
	for page in ["home","tower","local"]:
		map.show_page(page)
		await shot(map,"-"+page)
	map.screen = ""
	map.set_physics_process(false)
	map.scroll = 1430
	map.bot.position = Vector2(1680,247)
	map.checkpoint = 1670
	map.passed = true
	map.active = 7
	map.music.change(7)
	map.music.sample_clock(1.63,0)
	await shot(map,"-cross")
	quit()
