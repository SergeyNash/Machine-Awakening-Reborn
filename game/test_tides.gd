extends "res://test_reactor.gd"

func load_room(path):
	r = load("res://tides.tscn").instantiate()
	r.store_path = path
	root.add_child(r)
	r.music.freeze_audio()
	for k in 6: await step()

func run():
	var path := "user://test-tides.cfg"
	for order in 2:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await load_room(path)
		var upper := [820,1560,2440]
		var lower := [1130,1930,730,1930,1130]
		var route := upper+[3750,3390,2670,2220,1930,730,4050,3220,2220] if order==0 else lower+upper+[3390,2670]
		for x in route: await use(x)
		if r.flags!=(51 if order==0 else 3):
			quit(70)
			return
		await use(2440)
		r.queue_free()
		await process_frame
		await load_room(path)
		if r.row!=2 or not (r.flags&4):
			quit(71)
			return
		await use(4240)
		if r.flags!=(63 if order==0 else 15):
			quit(72)
			return
		r.queue_free()
		await process_frame
	print("Tides OK")
	for k in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
