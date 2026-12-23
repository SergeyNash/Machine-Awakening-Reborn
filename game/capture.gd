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
	room.open_panel()
	for n in [0,3,6]:
		room.touch(1,room.buttons()[n].get_center(),true)
	room.touch(1,room.buttons()[9].get_center(),true)
	room.music.stream_paused = true
	room.music.sample_clock(1.47,0)
	room.update_press()
	await shot(room,"-panel")
	room.pause_game()
	await shot(room,"-pause")
	room.touch(0,room.pause_action(2).get_center(),true)
	room.touch(1,room.buttons()[11].get_center(),true)
	root.size = Vector2i(1600,720)
	await process_frame
	room.open_panel()
	room.edit(1)
	await shot(room,"-wide")
	quit()
