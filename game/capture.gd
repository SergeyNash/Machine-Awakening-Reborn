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
	room.story_open(4)
	await shot(room,"-story")
	room.queue_free()
	await process_frame
	var r = load("res://tides.tscn").instantiate()
	r.store_path = "user://capture-tides.cfg"
	root.add_child(r)
	r.set_physics_process(false)
	r.music.freeze_audio()
	r.elapsed = 3.2
	for item in [[1000,1,1,"-low"],[1000,1,9,"-high"],[1770,0,9,"-dock"],[2320,0,9,"-light"],[1560,1,5,"-jet"],[2440,2,2,"-map"]]:
		r.home = Vector2i(item[0],item[1])
		r.restore()
		r.view = r.focus()
		r.scroll = r.view.x
		r.music.cursor = item[2]
		r.music.phase = 0.25
		r.beat = fposmod(item[2]+0.25,8)
		r.sync_floats()
		r.waiting = item[3]=="-jet"
		r.flags = 1 if item[3]=="-low" else 0
		r.map_open = item[3]=="-map"
		await shot(r,item[3])
	r.queue_free()
	for k in 12:
		await process_frame
	quit()
