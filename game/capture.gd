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
	room.active = 7
	room.passed = true
	room.music.change(7)
	room.music.sample_clock(1.63,0)
	room.duo = 20
	room.duo = 20
	room.raised = true
	room.tower.code = 5
	var sh = room.tower
	for item in [[1,375,"-shaft"],[2,480,"-puzzle"],[3,480,"-lift"],[6,760,"-final"],[6,1080,"-reactor"]]:
		sh.arrive(room,item[0],item[1],false)
		sh.editing = item[2]=="-puzzle"
		room.scroll = sh.X+clampf(item[1],300,860)-320
		room.camera_y = sh.height(item[0])-261
		if item[2]=="-lift":
			sh.target = 4
			sh.ride_x = 120
			room.bot.position = Vector2(sh.X+120,sh.height(3)-180)
			room.camera_y -= 165
		if item[2]=="-reactor": sh.ending = 3.3
		await shot(room,item[2])
	quit()
