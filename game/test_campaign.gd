extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://campaign.tscn")
	var path = "user://test-tower.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("tower","version",1)
	cfg.set_value("tower","cleared",1)
	cfg.save(path)
	var menu = scene.instantiate()
	menu.progress_path = path
	root.add_child(menu)
	if menu.cleared!=3:
		quit(10)
		return
	menu.select_action("new")
	if menu.screen!="confirm":
		quit(11)
		return
	menu.select_action("reset")
	menu.select_action("tower")
	menu.select_action("play")
	await physics_frame
	var r = current_scene
	r.record_path = "user://test-room.cfg"
	r.music.change(7)
	r.music.stream_paused = true
	r.active = 7
	var checked := false
	var last := 0
	for t in 6000:
		r.music.sample_clock((t%180)/60.0,0)
		if t>=46:
			r.held[1] = 1
		var x = r.bot.position.x
		if x>=3850 and x<3900 and not r.duo and not r.panel:
			r.open_panel()
			for n in [2,3,4,10]:
				r.touch(7,r.buttons()[n].get_center(),true)
			print("Duo pending ",r.pending)
		if r.panel:
			r.held.clear()
		if x>=3910 and x<3940 and (r.music.cursor%8!=4 or r.music.phase<0.7):
			r.held.clear()
		for gate in r.GATES:
			if r.shuttle(gate):
				var t2 = r.gate_phase(gate)
				if x>=gate.x-43 and x<gate.x-20 and t2<7.3:
					r.held.clear()
				if x>gate.x+18 and x<gate.x+160 and t2<3.25:
					r.held.clear()
				continue
			if x>=gate.x-65 and x<gate.x-40:
				var phase = r.gate_phase(gate)
				if phase<3.1 or phase>3.9:
					r.held.clear()
		if (x>4810 and x<5250 or x>7750) and r.bot.is_on_floor():
			r.jump = 0.13
		if last!=r.cleared:
			last = r.cleared
			if last==9:
				var reload_test = scene.instantiate()
				reload_test.progress_path = path
				root.add_child(reload_test)
				if reload_test.saved_mask!=7 or reload_test.duo!=28 or reload_test.cleared!=9:
					quit(21)
					return
				reload_test.queue_free()
				print("Independent tracks OK")
			print("Beacon ",last," ",r.bot.position)
		if not checked and last==4:
			r.touch(0,Vector2(45,21),true)
			if not r.suspended or r.screen!="tower":
				quit(12)
				return
			r.select_action("resume")
			r.music.stream_paused = true
			var copy = scene.instantiate()
			copy.progress_path = path
			root.add_child(copy)
			copy.select_action("play")
			r.queue_free()
			await physics_frame
			r = current_scene
			r.record_path = "user://test-room.cfg"
			r.music.stream_paused = true
			if not r.raised or r.active!=7 or abs(r.bot.position.y-39)>1:
				quit(13)
				return
			r.bot.position = Vector2(2140,145)
			await physics_frame
			if r.falls!=1 or r.bot.position.distance_to(Vector2(1890,39))>1:
				quit(14)
				return
			checked = true
		await physics_frame
		r.music.stream_paused = true
		if r.won or r.deaths>1:
			break
	print("Door ",r.won," at ",r.bot.position," deaths ",r.deaths," strike ",r.strike_pos)
	if r.duo!=28 or r.active!=7 or not checked or not r.won or r.percent()!=100 or r.deaths!=1:
		quit(16)
		return
	print("Campaign OK")
	quit()
