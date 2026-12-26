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
	room.queue_free()
	await process_frame
	var r = load("res://reactor.tscn").instantiate()
	r.store_path = "user://capture-reactor.cfg"
	root.add_child(r)
	r.set_physics_process(false)
	r.music.freeze_audio()
	r.beat = 1.4
	for item in [[410,2,"-core"],[1310,1,"-laser"],[1450,3,"-pumps"],[2400,0,"-station"],[2400,2,"-map"],[800,4,"-rhythm"]]:
		r.home = Vector2i(item[0],item[1])
		r.restore()
		r.view = r.focus()
		r.scroll = r.view.x
		r.map_open = item[2]=="-map"
		if r.map_open: r.flags = 1
		if item[2]=="-rhythm": r.task = 2
		await shot(r,item[2])
	quit()
