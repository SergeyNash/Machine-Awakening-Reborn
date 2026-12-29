extends "res://test_reactor.gd"

func load_room(path):
	r = load("res://core.tscn").instantiate()
	r.store_path = path
	r.tower_file = "user://test-core-workshop.cfg"
	root.add_child(r)
	r.music.freeze_audio()
	for k in 6: await step()

func run():
	var path := "user://test-core.cfg"
	for order in 2:
		var workshop := "user://test-core-workshop.cfg"
		DirAccess.remove_absolute(ProjectSettings.globalize_path(workshop))
		if order==1:
			var data := ConfigFile.new()
			data.set_value("tower","cleared",4)
			data.set_value("tower","pattern",21)
			data.save(workshop)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await load_room(path)
		if r.motif!=(73 if order==0 else 21) or r.motif&r.reply or r.personal!=(order==1):
			quit(87)
			return
		var upper := [850,1500,660,3420,3930,3660]
		var lower := [1120,1780,3380,3950,3430]
		var route := upper+[3430,3950,3380,1150,1780,1120,850,1500,3930,3660] if order==0 else lower+[3660,3930,3420,3930,3660]
		for x in route: await use(x)
		if r.flags!=(51 if order==0 else 3) or r.deaths:
			quit(80)
			return
		await use(4350)
		r.queue_free()
		await process_frame
		await load_room(path)
		if r.flags&7!=7:
			quit(81)
			return
		if order==1:
			await go(2230)
			r.interact()
			for i in 560:
				await step()
				if r.verse==1: break
				if floori(r.beat)==r.pattern()[r.hits]: r.pulse()
			if r.verse!=1:
				quit(84)
				return
			r.queue_free()
			await process_frame
			await load_room(path)
			if r.verse!=1 or r.row!=2:
				quit(85)
				return
			r.interact()
			while r.elapsed<r.release_time or floori(r.beat)!=r.pattern()[0]: await step()
			r.pulse()
			for k in 190: await step()
			if r.hits!=0 or not r.missed or r.verse!=1:
				quit(86)
				return
			r.touch(7,r.get_viewport_rect().size/2+Vector2(0,95),true)
		await use(2230)
		if r.flags!=(63 if order==0 else 15) or r.deaths or r.verse!=2:
			quit(82)
			return
		for k in 660: await step()
		if not r.won:
			quit(83)
			return
		if order==0:
			r.touch(7,Vector2.ZERO,true)
		else:
			for k in 470: await step()
		if r.credits_time<0 or r.flags&8==0:
			quit(140)
			return
		r.queue_free()
		await process_frame
	print("Core OK")
	for k in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
