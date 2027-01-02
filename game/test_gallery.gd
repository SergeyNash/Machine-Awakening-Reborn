extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var r = load("res://campaign.tscn").instantiate()
	r.screen = ""
	r.cleared = 1
	r.saved_mask = 7
	r.progress_path = "user://test-gallery.cfg"
	root.add_child(r)
	r.music.freeze_audio()
	for frame in 70:
		r.music.sample_clock(frame/60.0,0)
		if frame in [3,18,33]: r.combat.fire(r)
		await physics_frame
	if r.gallery.elapsed<0.76 or r.deaths:
		print("Switch failed ",r.gallery.elapsed," ",r.bot.position)
		quit(145)
		return
	var touched := {}
	r.held[1] = 1
	for frame in 245:
		r.music.sample_clock((frame%180)/60.0,0)
		if r.bot.is_on_floor():
			for i in r.gallery.DECKS.size():
				var d = r.gallery.DECKS[i]
				if d.grow(2).has_point(r.bot.position+Vector2(0,15)):
					touched[i] = true
			if r.bot.position.x<1050: r.jump=0.13
		await physics_frame
	if touched.size()!=5 or r.combat.reserve!=3 or r.deaths or r.bot.position.x<1380:
		print("Route failed ",touched," ",r.combat.reserve," ",r.deaths)
		quit(146)
		return
	r.combat.fire(r)
	if r.combat.reserve!=2 or r.combat.shots.back().power!=3:
		quit(147)
		return
	for expected in [1,0]:
		r.combat.delay = 0
		r.combat.fire(r)
		if r.combat.reserve!=expected or r.combat.shots.back().power!=3:
			quit(152)
			return
	r.combat.delay = 0
	r.music.phase = 0.5
	r.combat.fire(r)
	if r.combat.shots.back().power!=1:
		quit(153)
		return
	r.recover()
	if r.spawn_point()!=r.bot.position or r.bot.position.y!=247:
		quit(148)
		return
	print("Gallery OK")
	quit()
