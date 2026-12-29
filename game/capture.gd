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
	room.cleared = room.marks.size()+1
	room.reactor_status = 8
	room.show_page("tower")
	await shot(room,"-tower")
	room.queue_free()
	await process_frame
	for level in ["train","prism","core"]:
		var r = load("res://"+level+".tscn").instantiate()
		r.store_path = "user://capture-"+level+".cfg"
		root.add_child(r)
		r.set_physics_process(false)
		r.music.freeze_audio()
		for place in [[1350,0],[2790,1],[2590,2]] if level=="train" else [[1050,1],[1840,0],[2040,2]] if level=="prism" else [[2110,2],[1820,0],[2200,4]]:
			r.home = Vector2i(place[0],place[1])
			r.restore()
			r.view = r.focus()
			r.scroll = r.view.x
			r.elapsed = 3.2
			r.beat = 0.2
			await shot(r,"-"+level+str(place[1]))
		if level=="prism":
			r.stopped = true
			await shot(r,"-pause")
			r.stopped = false
			for i in 5:
				r.board = i
				r.stage = i+1
				r.lit = (1<<i)-1
				r.turns = [0,0,0]
				if i==3: r.turns[0] = 1
				if i==4: r.turns[0] = 2
				await shot(r,"-optics"+str(i+1))
			r.board = -1
		if level=="core":
			r.home = Vector2i(3930,0)
			r.restore()
			r.ride_to = 1
			r.travel = 0.5
			r.bot.position.y += r.HEIGHT/2.0
			r.view = r.focus()
			await shot(r,"-lift")
			r.ride_to = -1
		if level=="train":
			r.volley.advance(0,210,1,root.get_visible_rect().size.x,0.42)
			await shot(r,"-arrow")
		r.task = 1
		r.beat = 7.98
		await shot(r,"-"+level+"-wait")
		r.beat = 0.93
		await shot(r,"-"+level+"-console")
		r.queue_free()
		await process_frame
	for k in 12:
		await process_frame
	quit()
