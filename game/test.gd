extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var room = load("res://main.tscn").instantiate()
	room.record_path = "user://test-workshop.cfg"
	root.add_child(room)
	for i in 8:
		await physics_frame
	var m = room.music
	for variant in 3:
		room.model = variant
		room.idle_time = 4.7
		if room.pose()!=26 or room.ATLAS.get_width()!=2048:
			quit(16)
			return
	room.model = 0
	var total = 0
	var viable = 0
	for mask in 256:
		if not room.valid_score(mask):
			continue
		total += 1
		m.pattern = mask
		var clearance = []
		for frame in 180:
			m.clock = -1
			m.sample_clock(frame/60.0,0)
			clearance.append(141+117*m.lift<=232)
		var windows = 0
		for start in 180:
			var safe = true
			for k in ceili(262.0*60/215):
				if not clearance[(start+k)%180]:
					safe = false
					break
			if safe:
				windows += 1
		if windows:
			viable += 1
		if mask==73 or mask==7:
			print("mask ",mask," safe frames ",windows)
		if (mask==73 and windows>0) or (mask==7 and windows<10):
			quit(12)
			return
	if total!=62:
		quit(24)
		return
	print("Patterns ",total," viable ",viable)
	m.skipped=0
	m.max_late=0
	m.change(73)
	m.skipped = 0
	var events = []
	m.beat.connect(func(i,hit): events.append([i,hit]))
	for frame in 18000:
		m.sample_clock((frame%180)/60.0,0.0)
		if frame == 59:
			m.sample_clock(0.9,0.0)
	if events.size()!=800 or m.skipped!=0:
		quit(4)
		return
	for i in 800:
		if events[i]!=[i,i%8 in [0,3,6]]:
			quit(5)
			return
	print("100 cycles OK")
	m.sample_clock(0.9,0.0)
	if m.skipped != 2:
		quit(6)
		return
	m.clock=-1
	m.cursor=-1
	m.previous=0
	m.loops=0
	m.change(0)
	var keys = room.controls()
	room.touch(0,keys[1],true)
	room.touch(1,keys[2],true)
	await physics_frame
	await physics_frame
	room.touch(1,keys[2],false)
	if room.bot.velocity.y >= 0 or room.held.size()!=1:
		quit(1)
		return
	room.pause_game()
	var frozen = m.clock
	var frozen_time = room.play_time
	var origin = room.bot.position
	for i in [1,2,0]:
		room.touch(8,room.card(i).get_center(),true)
		await physics_frame
		if room.model!=i or not room.stopped or room.bot.position!=origin or m.clock!=frozen:
			quit(15)
			return
	print("Three robot choices OK")
	await physics_frame
	if not m.stream_paused or frozen != m.clock or frozen_time != room.play_time:
		quit(7)
		return
	if not room.held.is_empty():
		quit(2)
		return
	for i in [0,1,0,1,0,2]:
		room.touch(0,room.pause_action(i).get_center(),true)
	if room.stopped or not room.fx or m.diagnostics:
		quit(18)
		return
	room.touch(0,keys[1],true)
	for i in 90:
		await physics_frame
	if room.bot.position.x>279 or room.deaths:
		quit(8)
		return
	room.touch(0,keys[0],true)
	for i in 35:
		await physics_frame
	room.touch(0,keys[0],false)
	room.open_panel()
	for i in [0,3,6,7]:
		room.touch(4,room.buttons()[i].get_center(),true)
	if room.draft!=73 or not room.panel:
		quit(9)
		return
	room.touch(3,room.buttons()[9].get_center(),true)
	if not room.preview:
		quit(19)
		return
	room.touch(4,room.buttons()[11].get_center(),true)
	print("Panel touch and pause OK")
	if m.pattern!=0 or room.active!=0:
		quit(10)
		return
	room.open_panel()
	for i in [0,3,6,10]:
		room.touch(4,room.buttons()[i].get_center(),true)
	m.sample_clock(2.9,0)
	m.sample_clock(0.01,0)
	room.update_press()
	m.stream_paused = true
	room.touch(0,keys[1],true)
	m.stream_paused = true
	for i in 180:
		m.sample_clock(i/60.0,0)
		await physics_frame
		if room.deaths:
			break
	if room.deaths!=1 or room.active!=73:
		quit(11)
		return
	for i in 55:
		await physics_frame
	room.open_panel()
	for i in [8,0,1,2,10]:
		room.touch(4,room.buttons()[i].get_center(),true)
	m.sample_clock(2.99,0)
	m.sample_clock(0.01,0)
	room.update_press()
	room.touch(0,keys[1],true)
	m.stream_paused = true
	var crossed = [false,false]
	var retry = false
	for i in 1500:
		if i<46:
			room.held.clear()
		elif i==46:
			room.held[0]=1
		m.sample_clock((i%180)/60.0,0)
		if room.passed and room.cooldown<=0:
			if room.falls:
				if not retry:
					print("Hatch retry ",room.bot.position," pattern ",room.active)
					if room.active!=7 or abs(room.bot.position.x-593)>1:
						quit(14)
						return
					retry = true
				room.held[0]=1
				for j in 2:
					var gate = room.GATES[j]
					if room.bot.position.x >= gate.x+room.SPAN+10:
						crossed[j] = true
					if room.bot.position.x>=gate.x-65 and room.bot.position.x<gate.x-40:
						var phase = room.gate_phase(gate)
						if phase<3.1 or phase>3.9:
							room.held.clear()
			if room.bot.position.x>1450 and room.bot.is_on_floor():
				room.jump=0.13
		await physics_frame
		if room.won:
			break
	if room.failure_length!=0.8 or not room.fall_out or room.cooldown>0:
		quit(17)
		return
	var saved := ConfigFile.new()
	if room.play_time<=0 or saved.load(room.record_path)!=OK or not is_equal_approx(saved.get_value("workshop","seconds"),room.best_time) or room.best_time>room.play_time:
		quit(20)
		return
	print("Timer and best time OK")
	print("Door ",room.won," ",room.bot.position," deaths ",room.deaths)
	var ok = room.won and room.deaths==2 and room.falls==1 and crossed==[true,true]
	room.music.stop()
	room.sound.stop()
	room.queue_free()
	await process_frame
	for tick in 15:
		OS.delay_msec(20)
		await process_frame
	quit(0 if ok else 3)
