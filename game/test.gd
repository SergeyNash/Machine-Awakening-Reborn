extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var room = load("res://main.tscn").instantiate()
	root.add_child(room)
	for i in 8:
		await physics_frame
	var m = room.music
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
	await physics_frame
	if not m.stream_paused or frozen != m.clock:
		quit(7)
		return
	if not room.held.is_empty():
		quit(2)
		return
	room.touch(0,keys[1],true)
	room.touch(0,keys[1],true)
	for i in 660:
		if room.bot.is_on_floor():
			room.touch(1,keys[2],true)
			room.touch(1,keys[2],false)
		await physics_frame
		if room.won:
			break
	print("Door ",room.won," ",room.bot.position)
	var ok = room.won
	room.music.stop()
	room.sound.stop()
	room.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	quit(0 if ok else 3)
