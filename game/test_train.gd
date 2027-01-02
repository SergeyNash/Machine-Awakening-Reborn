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
		var upper := [330,550,260,1350,1790,2010]
		var lower := [2740,3480]
		if order==0:
			for x in upper+lower+[3190]: await use(x)
		else:
			for x in [2740,2010,1790,1350,1790]: await use(x)
		if r.flags!=(51 if order==0 else 3):
			quit(60)
			return
		await use(2910)
		r.queue_free()
		await process_frame
		await load_room(path)
		if r.row!=1 or not (r.flags&4):
			quit(61)
			return
		await use(4340)
		if r.flags!=(63 if order==0 else 15):
			quit(62)
			return
		r.queue_free()
		await process_frame
	for lane in [1,2]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await load_room(path)
		r.home = Vector2i(4070 if lane==1 else 2530,lane)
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
	print("Train OK")
	for k in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
