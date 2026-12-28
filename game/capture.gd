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
	room.story_open(7)
	await shot(room,"-story")
	room.queue_free()
	await process_frame
	var r = load("res://core.tscn").instantiate()
	r.store_path = "user://capture-core.cfg"
	root.add_child(r)
	r.set_physics_process(false)
	r.music.freeze_audio()
	for item in [[530,2,0,"-start"],[2110,2,7,"-heart"],[3660,2,3,"-map"],[2150,4,0,"-water"],[1800,0,0,"-beam"],[2230,2,7,"-mix"],[2230,2,15,"-light"],[2230,2,15,"-districts"],[2230,2,15,"-sunrise"]]:
		r.home = Vector2i(item[0],item[1])
		r.restore()
		r.view = r.focus()
		r.scroll = r.view.x
		r.elapsed = 3.2
		r.beat = 1.15
		r.flags = item[2]
		r.map_open = item[3]=="-map"
		r.task = 8 if item[3]=="-mix" else 0
		r.verse = 2
		r.hits = 1
		r.reboot = {"-light":1.28,"-districts":6.6,"-sunrise":11.8}.get(item[3],0.0)
		r.won = r.reboot>10.5
		await shot(r,item[3])
	r.queue_free()
	for k in 12:
		await process_frame
	quit()
