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
	room.set_process(false)
	await shot(room,"")
	room.start_film(false)
	for cut in [[4.2,"city"],[8.98,"prologue"],[18.05,"car"],[24.4,"wire"],[33.6,"robot"],[36.15,"reply"],[42.2,"title"]]:
		room.story_time = cut[0]
		await shot(room,"-"+cut[1])
	room.finish_film()
	room.select_action("credits")
	room.story_time = 2.6
	await shot(room,"-credits")
	room.select_action("story")
	await shot(room,"-archive")
	for chapter in 8:
		room.story_open(chapter)
		room.story_time = 1.2
		await shot(room,"-intro"+str(chapter))
	room.cleared = room.marks.size()+1
	room.reactor_status = 8
	room.show_page("tower")
	await shot(room,"-tower")
	room.screen = ""
	room.passed = true
	room.active = 73
	room.duo = 20
	room.elapsed = 3.2
	room.music.freeze_audio()
	room.cleared = 1
	room.scroll = 599
	room.bot.position = Vector2(811,132)
	room.camera_y = -115
	room.gallery.elapsed = 1
	room.combat.units[0].hp = 0
	room.terrain.update(room,room.bot.position,root.get_visible_rect().size)
	await shot(room,"-gallery")
	room.show_page("workshop_map")
	await shot(room,"-workshop-map")
	room.show_page("")
	room.bot.position = Vector2(988,77)
	room.scroll = 758
	room.camera_y = -170
	room.gallery.claimed = true
	room.gallery.pickup_age = 0.81
	room.combat.reserve = 3
	await shot(room,"-piercing")
	room.combat.reserve = 0
	room.gallery.pickup_age = 10
	room.camera_y = 0
	for frame in [[3930,2,0.06,"press"],[9470,7,0.46,"rotor"],[11270,0,0.24,"beam"]]:
		room.bot.position = Vector2(frame[0],247)
		room.scroll = frame[0]-root.get_visible_rect().size.x*0.29
		room.terrain.update(room,room.bot.position,root.get_visible_rect().size)
		room.music.cursor = frame[1]
		room.music.phase = frame[2]
		room.works.sync(room)
		await shot(room,"-"+frame[3])
	room.queue_free()
	await process_frame
	var station = load("res://reactor.tscn").instantiate()
	station.store_path = "user://capture-station.cfg"
	root.add_child(station)
	station.set_physics_process(false)
	station.powered = true
	station.flags = 7
	station.update_grid()
	station.home = Vector2i(2295,2)
	station.restore()
	station.view = station.focus()
	station.elapsed = 3.8
	await shot(station,"-station")
	station.home = Vector2i(1170,2)
	station.restore()
	station.view = station.focus()
	station.security.tick(station,0.0)
	await shot(station,"-shield")
	station.security.units[6].repair = 5.2
	await shot(station,"-repair")
	station.home = Vector2i(800,1)
	station.restore()
	station.view = station.focus()
	station.music.cursor = 2
	station.music.phase = 0.1
	station.security.tick(station,0.0)
	station.music.cursor = 3
	await shot(station,"-drone")
	station.panel_id = 4
	for stage in 5:
		station.circuit.start(stage)
		await shot(station,"-circuit"+str(stage))
	station.panel_id = 0
	station.flags = 15
	station.home = Vector2i(2400,2)
	station.restore()
	station.view = station.focus()
	station.last_node = 8
	for b in [2,9,20,30]:
		station.ignition_beat = b
		station.reboot = b*0.375
		station.switch_time = station.elapsed-station.reboot
		await shot(station,"-ignition"+str(b))
	station.queue_free()
	await process_frame
	var forge = load("res://foundry.tscn").instantiate()
	forge.store_path = "user://capture-forge.cfg"
	root.add_child(forge)
	forge.set_physics_process(false)
	forge.music.freeze_audio()
	forge.home = Vector2i(530,2)
	forge.restore()
	forge.view = forge.focus()
	forge.beat = 1.0
	forge.guards.tick(forge,0.0)
	await shot(forge,"-start27")
	forge.task = 1
	forge.pot = preload("res://crucible.gd").new(1)
	await shot(forge,"-startcups")
	forge.task = 0
	forge.pot = preload("res://crucible.gd").new()
	forge.home = Vector2i(2830,2)
	forge.flags = 3
	forge.restore()
	forge.view = forge.focus()
	forge.beat = 0.4
	await shot(forge,"-forge1")
	forge.beat = 3.2
	await shot(forge,"-forge2")
	forge.task = 4
	forge.pot.select(0)
	forge.pot.select(1)
	forge.pot.tick(0.27)
	await shot(forge,"-forge3")
	forge.pot.fill = [4,4,0]
	forge.pot.flow = 0
	forge.pot.casting = 2
	await shot(forge,"-forge4")
	forge.queue_free()
	await process_frame
	for level in ["train","prism","core"]:
		var r = load("res://"+level+".tscn").instantiate()
		r.store_path = "user://capture-"+level+".cfg"
		root.add_child(r)
		r.set_physics_process(false)
		r.music.freeze_audio()
		if level=="train":
			r.guards.tick(r,0.0)
			await shot(r,"-starttrain")
			r.task = 1
			r.points = preload("res://turnout.gd").new(1)
			await shot(r,"-startpoints")
			r.task = 0
			r.points = preload("res://turnout.gd").new()
		for place in [[1350,0],[2790,1],[2590,2]] if level=="train" else [[1050,1],[1840,0],[2040,2]] if level=="prism" else [[2110,2],[1820,0],[2200,4]]:
			r.home = Vector2i(place[0],place[1])
			r.restore()
			r.view = r.focus()
			r.scroll = r.view.x
			r.elapsed = 3.2
			r.beat = 0.2
			await shot(r,"-"+level+str(place[1]))
		if level=="train":
			r.flags = 2
			for spot in [[3290,0],[1920,1],[2910,2],[3320,1]]:
				r.home = Vector2i(spot[0],spot[1])
				r.restore()
				r.view = r.focus()
				r.guards.tick(r,0.0)
				await shot(r,"-coach"+str(spot[0]))
			r.task = 4
			await shot(r,"-junction")
			r.task = 0
			r.reboot = 1.99
			await shot(r,"-bypass")
			r.reboot = 0
			r.home = Vector2i(2640,2)
			r.restore()
			r.view = r.focus()
			r.scroll = r.view.x
			r.last_node = 2
			r.flags = 2
			r.switch_time = r.elapsed-0.39
			await shot(r,"-activation")
			r.last_node = 0
		if level=="prism":
			r.stopped = true
			await shot(r,"-pause")
			r.stopped = false
			for i in 5:
				r.board = i
				r.stage = i+1
				r.lit = (1<<i)-1
				r.turns = [0,0,0]
				if i==3: r.turns[0] = 1
				if i==4: r.turns[0] = 2
				await shot(r,"-optics"+str(i+1))
			r.board = -1
		if level=="core":
			r.home = Vector2i(3930,0)
			r.restore()
			r.ride_to = 1
			r.travel = 0.5
			r.bot.position.y += r.HEIGHT/2.0
			r.view = r.focus()
			await shot(r,"-lift")
			r.ride_to = -1
		if level=="train":
			r.volley.advance(true,4,root.get_visible_rect().size.x,0.0)
			r.volley.advance(true,4,root.get_visible_rect().size.x,1.0)
			r.volley.advance(true,4,root.get_visible_rect().size.x,1.9)
			await shot(r,"-arrow")
		r.task = 8 if level=="train" else 1
		r.beat = 7.98
		await shot(r,"-"+level+"-wait")
		r.beat = 0.93
		await shot(r,"-"+level+"-console")
		if level=="core":
			r.task = 0
			r.reboot = 15.4
			r.won = true
			r.music.cursor = 3
			r.flags = 63
			await shot(r,"-ending")
			root.size = Vector2i(1600,900)
			await process_frame
			await shot(r,"-wide-ending")
		r.queue_free()
		await process_frame
	for k in 12:
		OS.delay_msec(20)
		await process_frame
	quit()
