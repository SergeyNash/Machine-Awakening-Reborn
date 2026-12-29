extends "res://test_reactor.gd"

func load_room(path):
	r = load("res://prism.tscn").instantiate()
	r.store_path = path
	root.add_child(r)
	r.music.freeze_audio()
	for k in 6: await step()

func run():
	var path := "user://test-prism.cfg"
	for order in 2:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await load_room(path)
		r.pause_game()
		r.touch(7,r.pause_action(4).get_center(),true)
		if not r.confirming_restart:
			quit(120)
			return
		r.touch(7,r.pause_action(3).get_center(),true)
		r.touch(7,r.pause_action(3).get_center(),true)
		if r.stopped or not r.map_open:
			quit(121)
			return
		r.toggle_map()
		r.music.freeze_audio()
		var upper := [810,1420,2440]
		var lower := [1090,1660,810,1660,1090]
		var route := upper+[750,3650,2640,2770,1660,810,4100,3730,2770] if order==0 else lower+upper+[3650,2640]
		for x in route: await use(x)
		if r.flags!=(51 if order==0 else 3):
			quit(70)
			return
		await use(2500)
		var mask = r.lit
		if r.last_node!=4 or not mask:
			quit(73)
			return
		r.queue_free()
		await process_frame
		await load_room(path)
		if r.row!=2 or not (r.flags&4) or r.lit!=mask or r.last_node!=0:
			quit(71)
			return
		await use(4320)
		if r.flags!=(63 if order==0 else 15):
			quit(72)
			return
		r.queue_free()
		await process_frame
	print("Prism OK")
	for k in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
