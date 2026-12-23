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
	# Deterministic gameplay recording at 20 fps, three physics ticks per picture.
	room.idle_time = 3.93
	var strip := Image.create(640*6,304*14,false,Image.FORMAT_RGBA8)
	for i in 84:
		if i==23 or i==62:
			room.held[0]=1 if i==23 else 0
		if i==26:
			room.jump=0.13
		if i==39 or i==78:
			room.held.clear()
		for tick in 3:
			room._physics_process(1.0/60)
		await process_frame
		await RenderingServer.frame_post_draw
		var shot_image := root.get_texture().get_image()
		shot_image.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(shot_image,Rect2i(0,240,640,304),Vector2i((i%6)*640,(i/6)*304))
	var dest := ProjectSettings.globalize_path("res://").path_join("../build/workshop-motion.png").simplify_path()
	quit(strip.save_png(dest))
