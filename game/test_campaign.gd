extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://campaign.tscn")
	var path = "user://test-tower.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("tower","version",1)
	cfg.set_value("tower","cleared","bad")
	cfg.save(path)
	var menu = scene.instantiate()
	menu.progress_path = path
	root.add_child(menu)
	if menu.notice=="" or menu.cleared!=0:
		quit(10)
		return
	menu.select_action("new")
	if menu.screen!="intro":
		quit(11)
		return
	menu.select_action("tower")
	menu.select_action("local")
	menu.select_action(1)
	if menu.switching:
		quit(12)
		return
	menu.cleared = 1
	menu.save_progress()
	menu.select_action("new")
	if menu.screen!="confirm":
		quit(13)
		return
	menu.queue_free()
	await process_frame
	for i in [1,2]:
		var r = scene.instantiate()
		r.progress_path = path
		root.add_child(r)
		if r.cleared!=i:
			quit(14)
			return
		r.select_action(i)
		await physics_frame
		r = current_scene
		r.progress_path = path
		r.record_path = "user://test-room.cfg"
		r.touch(0,Vector2(45,21),true)
		if not r.suspended or r.screen!="local":
			quit(15)
			return
		r.select_action("resume")
		r.music.stream_paused = true
		r.music.change(7)
		r.music.stream_paused = true
		r.active = 7
		for t in 2000:
			r.music.sample_clock((t%180)/60.0,0)
			if t>=46:
				r.held[1] = 1
			for gate in r.GATES:
				if r.bot.position.x>=gate.x-65 and r.bot.position.x<gate.x-40:
					var phase = r.gate_phase(gate)
					if phase<3.1 or phase>3.9:
						r.held.clear()
			if r.bot.position.x>1450+r.extra and r.bot.is_on_floor():
				r.jump = 0.13
			await physics_frame
			if r.won:
				break
		print("Section ",i+1," door ",r.won," at ",r.bot.position," deaths ",r.deaths)
		if not r.won or r.cleared!=i+1 or r.deaths:
			quit(16)
			return
		r.finished_at -= 500
		r.touch(0,Vector2(300,250),true)
		if r.screen!="local":
			quit(17)
			return
		r.queue_free()
		await process_frame
	print("Campaign OK")
	quit()
