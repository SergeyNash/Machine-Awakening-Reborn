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
	room.story_open(5)
	await shot(room,"-story")
	room.queue_free()
	await process_frame
	for item in [["prism",1030,1,0,"-mirror"],["prism",2440,0,1,"-ruby"],["prism",2500,2,4,"-map"],["reactor",240,2,8,"-core"],["foundry",2350,2,4,"-forge"],["tides",2750,4,0,"-dive"],["tides",730,4,2,"-drain"],["train",3900,1,0,"-train"]]:
		var r = load("res://"+item[0]+".tscn").instantiate()
		r.store_path = "user://capture-"+item[0]+".cfg"
		root.add_child(r)
		r.set_physics_process(false)
		r.music.freeze_audio()
		r.home = Vector2i(item[1],item[2])
		r.restore()
		r.view = r.focus()
		r.scroll = r.view.x
		r.elapsed = 3.2
		r.beat = 1.2
		r.flags = item[3]*2-1 if item[3] else 0
		r.last_node = item[3]
		r.switch_time = 2.68
		r.map_open = item[4]=="-map"
		await shot(r,item[4])
		r.queue_free()
		await process_frame
	for k in 12:
		await process_frame
	quit()
