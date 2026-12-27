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
	room.story_open(2)
	await shot(room,"-story")
	room.queue_free()
	await process_frame
	var r = load("res://foundry.tscn").instantiate()
	r.store_path = "user://capture-foundry.cfg"
	root.add_child(r)
	r.set_physics_process(false)
	r.music.freeze_audio()
	r.beat = 1.4
	r.elapsed = 3.2
	for item in [[3400,3,"-lift"],[2210,2,"-furnace"],[830,0,"-flow"],[4080,2,"-train"],[1980,2,"-map"]]:
		r.home = Vector2i(item[0],item[1])
		r.restore()
		r.view = r.focus()
		r.scroll = r.view.x
		r.map_open = item[2]=="-map"
		r.flags = 3 if item[2] in ["-furnace","-lift"] else 7 if item[2]=="-train" else 0
		await shot(r,item[2])
	r.queue_free()
	for k in 12:
		await process_frame
	quit()
