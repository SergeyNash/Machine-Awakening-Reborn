extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var room = load("res://main.tscn").instantiate()
	root.add_child(room)
	for i in 8:
		await physics_frame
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
	quit(0 if room.won else 3)
