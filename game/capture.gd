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
	await shot(room,"")
	room.story_open(6)
	await shot(room,"-story")
	room.queue_free()
	await process_frame
	for item in [[1050,1,1.2,"-arc"],[1050,1,4.0,"-run"],[1480,1,0.6,"-magnet"],[3410,0,1.0,"-antenna"],[2360,2,3.8,"-map"],[3310,2,0.5,"-ground"],[4270,2,2.4,"-door"]]:
		var r = load("res://surge.tscn").instantiate()
		r.store_path = "user://capture-surge.cfg"
		root.add_child(r)
		r.set_physics_process(false)
		r.music.freeze_audio()
		r.home = Vector2i(item[0],item[1])
		r.restore()
		if item[3]=="-magnet":
			r.ride_to = 0
			r.travel = 0.5
			r.bot.position.y -= r.HEIGHT/2
		r.view = r.focus()
		r.scroll = r.view.x
		r.elapsed = 3.2
		r.beat = item[2]
		r.flags = 7 if item[3] in ["-ground","-door"] else 3 if item[3]=="-map" else 0
		if item[3]=="-antenna":
			r.last_node = 1
			r.flags = 1
			r.switch_time = 2.8
		r.map_open = item[3]=="-map"
		await shot(r,item[3])
		r.queue_free()
		await process_frame
	for k in 12:
		await process_frame
	quit()
