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
	room.queue_free()
	await process_frame
	for level in ["train","prism","core"]:
		var r = load("res://"+level+".tscn").instantiate()
		r.store_path = "user://capture-"+level+".cfg"
		r.check_tablet = true
		root.add_child(r)
		r.set_physics_process(false)
		r.music.freeze_audio()
		for place in [[1350,0],[2790,1],[2590,2]] if level=="train" else [[1050,1],[2320,0],[2040,2]] if level=="prism" else [[2110,2],[1820,0],[2200,4]]:
			r.home = Vector2i(place[0],place[1])
			r.restore()
			r.view = r.focus()
			r.scroll = r.view.x
			r.elapsed = 3.2
			r.beat = 0.2
			await shot(r,"-"+level+str(place[1]))
		r.task = 1
		await shot(r,"-"+level+"-console")
		r.queue_free()
		await process_frame
	for k in 12:
		await process_frame
	quit()
