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
	room.story_open(3)
	await shot(room,"-story")
	room.queue_free()
	await process_frame
	var r = load("res://foundry.tscn").instantiate()
	r.store_path = "user://capture-foundry.cfg"
	root.add_child(r)
	r.set_physics_process(false)
	r.music.freeze_audio()
	r.elapsed = 3.2
	r.home = Vector2i(1384,1)
	r.restore()
	r.view = r.focus()
	r.scroll = r.view.x
	r.bot.velocity.y = 1
	for k in 6:
		await physics_frame
		r.bot.velocity.y = 10
		r.bot.move_and_slide()
	for b in [3.3,4.2]:
		r.beat = b
		await shot(r,"-wait" if b<4 else "-water")
	r.queue_free()
	await process_frame
	r = load("res://train.tscn").instantiate()
	r.store_path = "user://capture-train.cfg"
	root.add_child(r)
	r.set_physics_process(false)
	r.music.freeze_audio()
	r.beat = 1.2
	r.elapsed = 3.2
	r.distance = 983
	for item in [[885,0,"-roof"],[650,1,"-inside"],[4180,1,"-cab"],[2690,2,"-pump"],[1970,1,"-map"]]:
		r.home = Vector2i(item[0],item[1])
		r.restore()
		r.view = r.focus()
		r.scroll = r.view.x
		r.map_open = item[2]=="-map"
		r.flags = 7 if item[2]=="-cab" else 1
		await shot(r,item[2])
	r.queue_free()
	for k in 12:
		await process_frame
	quit()
