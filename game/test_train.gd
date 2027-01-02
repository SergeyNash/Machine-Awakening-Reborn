extends "res://test_reactor.gd"

func load_room(path):
	r = load("res://train.tscn").instantiate()
	r.store_path = path
	root.add_child(r)
	r.music.freeze_audio()
	for k in 6: await step()

func run():
	var path := "user://test-train.cfg"
	for order in 2:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await load_room(path)
		var upper := [550,1350,1790,2140,2010]
		var lower := [2740,3480]
		if order==0:
			for x in upper+lower+[3190]: await use(x)
		else:
			for x in [330,2740,2010,1790,1350,1790]: await use(x)
		if r.flags!=(51 if order==0 else 3):
			quit(60)
			return
		await go(4180)
		r.touch(7,r.controls()[2]-Vector2(101,0),true)
		var o = r.points.origin(r)
		r.touch(7,o+r.points.RUN.get_center(),true)
		if r.task!=4 or r.points.travel>=0:
			quit(64)
			return
		for i in [0,3]: r.touch(7,o+Vector2(120+i*94,130),true)
		r.touch(7,o+r.points.RUN.get_center(),true)
		for k in 115: await step()
		r.queue_free()
		await process_frame
		await load_room(path)
		if r.row!=1 or not (r.flags&4):
			quit(61)
			return
		await use(5840)
		for k in 180: await step()
		if r.won or r.reboot<=0:
			quit(65)
			return
		for k in 90: await step()
		if not r.won:
			quit(66)
			return
		if r.flags!=(63 if order==0 else 15):
			quit(62)
			return
		r.queue_free()
		await process_frame
	for lane in [1,2]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await load_room(path)
		r.home = Vector2i(5520 if lane==1 else 2530,lane)
		r.restore()
		r.view = r.focus()
		var jumps := 0
		for k in 325:
			if jumps<2 and r.bot.is_on_floor():
				for u in r.volley.shots:
					if u>0.5 and u<0.67:
						r.jump = 0.13
						jumps += 1
						break
			await step()
			if r.deaths: break
		if r.deaths!=1 or jumps!=2:
			quit(63)
			return
		r.queue_free()
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await load_room(path)
	await go(620)
	r.jump = 0.13
	await go(886)
	r.touch(7,r.controls()[2]-Vector2(101,0),true)
	if not r.passage(880,1500,1):
		quit(67)
		return
	r.queue_free()
	await process_frame
	await load_room(path)
	if r.home.x!=886 or not r.passage(880,1500,1):
		quit(68)
		return
	r.queue_free()
	await process_frame
	print("Train OK")
	for k in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
