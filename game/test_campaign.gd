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
	var check = scene.instantiate()
	check.progress_path = path
	root.add_child(check)
	for world in ["reactor","foundry","train","tides","prism","surge","core"]:
		check.set(world+"_status",0)
	check.film_path = "user://test-film.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(check.film_path))
	check.start_film(true)
	check._process(7.5)
	if not check.music.stream_paused:
		quit(150)
		return
	check.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	check._process(5.0)
	check.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	if check.story_time!=7.5 or not check.music.stream_paused:
		quit(151)
		return
	check._process(4.6)
	if not check.signal_started or check.screen!="prologue":
		quit(135)
		return
	check.select_action("end_film")
	if check.screen!="home" or not FileAccess.file_exists(check.film_path) or check.cleared!=3:
		quit(136)
		return
	check.select_action("prologue")
	check._process(44.0)
	if check.screen!="prologue":
		quit(149)
		return
	check._process(1.1)
	if check.screen!="stories":
		quit(137)
		return
	check.select_action("credits")
	check.select_action("end_film")
	if check.screen!="stories":
		quit(138)
		return
	for i in 8:
		check.story_open(i)
		for j in 3:
			var width := ThemeDB.fallback_font.get_string_size(check.STORY[i][j+1],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
			if width>526:
				print("Long line ",i,j,width)
				quit(139)
				return
	print("Prologue, replay and eight story cards OK")
	check.cleared = 0
	check.core_status = 8
	check.reactor_status = 48
	if check.completed_worlds().count(true)!=1 or check.completed_worlds().find(false)!=0:
		quit(110)
		return
	check.cleared = check.marks.size()+1
	if check.completed_worlds().find(false)!=1:
		quit(111)
		return
	for world in ["reactor","foundry","train","tides","prism","surge"]:
		check.set(world+"_status",15)
	if check.completed_worlds().count(true)!=8:
		quit(112)
		return
	check.free()
	var menu = scene.instantiate()
	menu.progress_path = path
	menu.options_path = "user://test-mix.cfg"
	root.add_child(menu)
	if menu.cleared!=3:
		quit(10)
		return
	menu.select_action("listen")
	if not menu.music.started or menu.music.stage!=1:
		quit(22)
		return
	menu.select_action("listen")
	menu.music.offset_ms = 0
	menu.music.mix_level = 80
	menu.save_options()
	menu.select_action("new")
	if menu.screen!="confirm":
		quit(11)
		return
	menu.select_action("reset")
	if menu.screen!="intro":
		quit(30)
		return
	menu.select_action("begin")
	await physics_frame
	var r = current_scene
	r.record_path = "user://test-room.cfg"
	r.pause_game()
	r.touch(7,r.pause_action(1).get_center(),true)
	r.touch(7,r.mix_key(1).get_center(),true)
	r.touch(7,r.mix_key(2).get_center(),true)
	r.touch(7,r.pause_action(2).get_center(),true)
	if r.music.offset_ms!=10 or r.music.mix_level!=70 or r.stopped:
		quit(23)
		return
	r.music.change(7)
	r.music.stream_paused = true
	r.active = 7
	var checked := false
	var last := 0
	for t in 12500:
		r.music.sample_clock((t%180)/60.0,0)
		if r.tower.level>=0:
			var sh = r.tower
			var px = r.bot.position.x-sh.X
			r.held.clear()
			if sh.editing:
				if sh.demo==0 and not sh.success:
					var j = sh.notes[sh.draft]
					r.touch(7,sh.cell(r.get_viewport_rect().size,j).get_center(),true)
			elif sh.target==-1 and sh.ending==0:
				if sh.near(r)==1:
					r.touch(7,sh.control(r),true)
				else:
					var direction = 1 if sh.level%2==0 else -1
					r.held[1] = 1 if direction==1 else 0
					if r.bot.is_on_floor() and ((direction==1 and px>208 and px<255) or (direction==-1 and px<390 and px>345) or (sh.level==2 and ((px>590 and px<629) or (px>790 and px<829)))):
						r.jump=0.13
			await physics_frame
			if t%120==0: print("Shaft ",sh.level," ",px," ",r.bot.position.y," ",sh.target)
			if r.won or r.deaths>1: break
			continue
		if t>=46:
			r.held[1] = 1
		var x = r.bot.position.x
		if r.can_fire() and t%14==0:
			r.touch(8,r.combat.button(r),true)
			r.music.stream_paused = true
		if x>=3850 and x<3900 and not r.duo and not r.panel:
			r.open_panel()
			for n in [12,1,2,10]:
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
		if r.freight.index>0 and r.freight.beat<2.3: r.jump=0.13
		var beat = fposmod(r.music.cursor+r.music.phase,8)
		for window in [[9480,0.3,1.3],[9840,1.65,2.4],[10520,2.6,3.4],[11360,2.5,3.3],[11610,4.5,5.3]]:
			if x>=window[0] and x<window[0]+25 and (beat<window[1] or beat>window[2]):
				r.held.clear()
		if r.works.round_x>x and r.works.round_x-x<r.get_viewport_rect().size.x*0.17: r.jump=0.13
		if last!=r.cleared:
			last = r.cleared
			if last==9:
				var reload_test = scene.instantiate()
				reload_test.progress_path = path
				root.add_child(reload_test)
				if reload_test.saved_mask!=7 or reload_test.duo!=20 or reload_test.cleared!=9:
					quit(21)
					return
				reload_test.queue_free()
				print("Independent tracks OK")
			print("Beacon ",last," ",r.bot.position)
		if not checked and last==4:
			r.touch(0,Vector2(45,21),true)
			if not r.suspended or r.screen!="workshop_map":
				quit(12)
				return
			r.select_action("resume")
			r.music.stream_paused = true
			var copy = scene.instantiate()
			copy.progress_path = path
			copy.options_path = "user://test-mix.cfg"
			root.add_child(copy)
			copy.select_action("play")
			r.queue_free()
			await physics_frame
			r = current_scene
			r.record_path = "user://test-room.cfg"
			r.music.stream_paused = true
			if r.music.offset_ms!=10 or r.music.mix_level!=70 or not r.raised or r.active!=7 or abs(r.bot.position.y-39)>1:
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
	if r.music.stage!=5 or r.duo!=20 or r.active!=7 or not checked or not r.won or r.percent()!=100 or r.deaths!=1:
		quit(16)
		return
	r.queue_free()
	await process_frame
	cfg.set_value("tower","version",2)
	cfg.set_value("tower","cleared",17)
	cfg.set_value("tower","pattern",7)
	cfg.set_value("tower","pair",20)
	cfg.save(path)
	var old = scene.instantiate()
	old.progress_path = path
	root.add_child(old)
	if old.cleared!=16 or old.duo!=20:
		quit(27)
		return
	old.queue_free()
	var trial = scene.instantiate()
	trial.screen = ""
	trial.cleared = 25
	trial.duo = 20
	trial.progress_path = path
	root.add_child(trial)
	trial.music.freeze_audio()
	trial.bot.position = Vector2(10815,247)
	trial.held[1] = 1
	var jumped := false
	for frame in 110:
		trial.music.sample_clock(frame/60.0,0)
		if frame==59:
			trial.jump = 0.13
		await physics_frame
		if abs(trial.works.round_x-trial.bot.position.x)<10 and trial.bot.position.y<210:
			jumped = true
	if trial.deaths or not jumped or trial.bot.position.x<11150:
		print("Jump failed ",trial.bot.position,trial.strike_pos)
		quit(28)
		return
	print("Projectile jump and save migration OK")
	trial.held.clear()
	for k in 85:
		trial.music.sample_clock(((110+k)%180)/60.0,0)
		await physics_frame
		if trial.deaths: break
	if trial.deaths!=1 or absf(trial.strike_pos.x-11200)>90:
		quit(135)
		return
	var gun = trial.combat
	gun.reset()
	trial.cooldown = 0
	trial.music.cursor = 2
	for power in [1,2,2,3]:
		trial.music.phase = 0.5 if power==1 else 0.05
		gun.delay = 0
		gun.fire(trial)
		if gun.shots.back().power!=power:
			quit(136)
			return
	var salvo = trial.works.volley
	for spacing in [3,4]:
		salvo.reset()
		var launches := []
		var previous := 1.5
		for k in 601:
			var beat := k/20.0
			salvo.advance(true,spacing,960,beat)
			if k<105 and (salvo.shots.is_empty() or salvo.shots[0]>=previous):
				quit(137)
				return
			if k<105: previous = salvo.shots[0]
			for u in salvo.shots:
				if is_equal_approx(u,1.0): launches.append(roundi(beat))
		if previous>=0 or launches.size()!=ceili(30.0/spacing):
			quit(138)
			return
		for i in launches.size():
			if launches[i]!=1+i*spacing:
				quit(155)
				return
		for k in 130: salvo.advance(false,spacing,960,30+k/20.0)
		if not salvo.shots.is_empty():
			quit(156)
			return
	print("Combat and full screen volley OK")
	trial.queue_free()
	print("Campaign OK")
	for tick in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
