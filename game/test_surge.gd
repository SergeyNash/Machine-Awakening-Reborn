extends "res://test_reactor.gd"

func load_room(path):
	r = load("res://surge.tscn").instantiate()
	r.store_path = path
	root.add_child(r)
	r.music.freeze_audio()
	for k in 6: await step()

func run():
	var path := "user://test-surge.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await load_room(path)
	r.home = Vector2i(1480,1)
	r.restore()
	for i in 8: await step()
	r.interact()
	for i in 175: await step()
	if not r.magnetic() or r.travel!=0.5 or r.flipped:
		quit(77)
		return
	while r.ready_now(): await step()
	r.touch(7,r.controls()[2]-Vector2(101,0),true)
	if r.flipped:
		quit(78)
		return
	while not r.ready_now(): await step()
	r.touch(7,r.controls()[2]-Vector2(101,0),true)
	for i in 55: await step()
	if r.row!=0 or r.ride_to>=0:
		quit(79)
		return
	r.queue_free()
	await process_frame
	for order in 2:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await load_room(path)
		var upper := [900,1480,3410]
		var lower := [1190,1990,2910,1990,1190]
		var route := [900,1480,660,3410,3970,2710,2620,3730,2910,980,1990,1190] if order==0 else lower+upper+[3970,2710]
		for x in route: await use(x)
		if r.flags!=(51 if order==0 else 3) or r.deaths:
			quit(74)
			return
		await use(2360)
		r.queue_free()
		await process_frame
		await load_room(path)
		if r.row!=2 or not (r.flags&4):
			quit(75)
			return
		await use(4370)
		if r.flags!=(63 if order==0 else 15) or r.deaths:
			quit(76)
			return
		r.queue_free()
		await process_frame
	print("Surge OK")
	for k in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
