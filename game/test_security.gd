extends SceneTree

var r
func _initialize():
	run.call_deferred()

func run():
	r = load("res://reactor.tscn").instantiate()
	r.store_path = "user://test-security.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(r.store_path))
	root.add_child(r)
	r.set_physics_process(false)
	r.music.freeze_audio()
	var g = r.security
	r.powered = true
	r.home = Vector2i(1170,2)
	r.restore()
	r.face = 1
	var guard = g.units[6]
	g.tick(r,0.0)
	g.shots.append({"p":guard.p-Vector2(24,0),"v":Vector2(670,0),"life":0.65,"power":3})
	g.tick(r,1.0/60)
	if guard.hp!=3 or not g.shots.is_empty():
		quit(170)
		return
	r.touch(7,g.button(r),true)
	for k in 26: g.tick(r,1.0/60)
	if guard.repair<7 or guard.hp!=3:
		quit(171)
		return
	var before = guard.repair
	r.pause_game()
	r._physics_process(3)
	r.touch(7,r.pause_action(2).get_center(),true)
	r.music.freeze_audio()
	if guard.repair!=before:
		quit(172)
		return
	for k in 182: g.tick(r,1.0/60)
	if guard.repair>0:
		quit(173)
		return
	for j in 4:
		r.touch(7,g.button(r),true)
		for k in 26: g.tick(r,1.0/60)
	if not g.disabled&(1<<6):
		quit(174)
		return
	r.home = Vector2i(800,1)
	r.restore()
	if g.button(r).distance_to(r.controls()[2]-Vector2(101,0))<80:
		quit(175)
		return
	for k in 2:
		r.music.cursor = 2+4*k
		r.music.phase = 0.1
		g.tick(r,0)
		if not g.shots.is_empty():
			quit(176)
			return
		r.music.cursor += 2
		g.tick(r,0)
		g.tick(r,0)
		if g.shots.size()!=1 or g.shots[0].power!=0:
			print(r.row,r.bot.position,g.units[0],g.shots,r.music.cursor)
			quit(177)
			return
		g.shots.clear()
	r.save_here(800)
	var copy = load("res://reactor.tscn").instantiate()
	copy.store_path = r.store_path
	root.add_child(copy)
	if copy.security.disabled!=g.disabled:
		quit(178)
		return
	print("Security OK")
	copy.queue_free()
	r.queue_free()
	await process_frame
	quit()
