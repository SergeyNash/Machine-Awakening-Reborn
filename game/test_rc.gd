extends SceneTree

func _initialize():
	run.call_deferred()

func back(scene):
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)

func run():
	if not OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/") or FileAccess.file_exists("user://display.cfg"):
		quit(101)
		return
	change_scene_to_file("res://campaign.tscn")
	await scene_changed
	if current_scene.screen!="prologue":
		quit(102)
		return
	back(current_scene)
	current_scene.select_action("play")
	current_scene.select_action("begin")
	var workshop = current_scene
	workshop.panel = true
	back(workshop)
	if workshop.panel or workshop.stopped:
		quit(110)
		return
	workshop.tower.editing = true
	back(workshop)
	if workshop.tower.editing or workshop.stopped:
		quit(111)
		return
	back(workshop)
	workshop.touch(7,workshop.pause_action(5).get_center(),true)
	await scene_changed
	for i in range(1,8):
		var m = current_scene
		if m.screen!="home" or m.completed_worlds().count(true)!=i-1:
			quit(103)
			return
		m.select_action(m.WORLD_KEYS[i])
		if m.screen!="intro" or m.chapter!=i:
			quit(104)
			return
		m.select_action("begin")
		await scene_changed
		var r = current_scene
		if r.music.mix_level!=80-10*(i-1) or r.music.offset_ms!=(i-1)*10:
			quit(105)
			return
		r.toggle_map()
		back(r)
		if r.map_open or r.stopped:
			quit(106)
			return
		back(r)
		r.touch(7,r.pause_action(4).get_center(),true)
		back(r)
		if not r.stopped or r.confirming_restart:
			quit(107)
			return
		r.touch(7,r.pause_action(1).get_center(),true)
		r.touch(7,r.mix_key(1).get_center(),true)
		r.touch(7,r.mix_key(2).get_center(),true)
		back(r)
		back(r)
		if r.mixer or r.stopped:
			quit(108)
			return
		r.flags = 63
		r.save_here(r.home.x)
		r.reboot = 1.0
		r.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
		r.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
		if r.stopped:
			quit(112)
			return
		r.menu()
		await scene_changed
	if current_scene.music.mix_level!=10 or current_scene.completed_worlds().count(true)!=7:
		quit(109)
		return
	print("RC OK")
	quit()
