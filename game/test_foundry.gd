extends "res://test_reactor.gd"

func load_room(path):
	r = load("res://foundry.tscn").instantiate()
	r.store_path = path
	root.add_child(r)
	r.music.freeze_audio()
	for k in 5: await step()

func run():
	var path := "user://test-foundry.cfg"
	for order in 2:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await load_room(path)
		var upper := [850,1690,600,4000,1690,850]
		var lower := [1180,1040,630,1040,2280,4070,2280,1970 if order==0 else 1180]
		for x in (upper+lower if order==0 else lower+upper):
			await use(x)
		if r.flags!=51:
			quit(31)
			return
		await use(2350)
		if r.flags!=55:
			quit(32)
			return
		r.queue_free()
		await process_frame
		await load_room(path)
		if r.flags!=55 or r.row!=2:
			quit(33)
			return
		await use(4240)
		if r.flags!=63:
			quit(34)
			return
		r.queue_free()
		await process_frame
	print("Foundry OK")
	for k in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
