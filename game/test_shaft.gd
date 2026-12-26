extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://campaign.tscn")
	var path = "user://test-shaft.cfg"
	var r = scene.instantiate()
	r.screen = ""
	r.cleared = 28
	r.landing = 1
	r.progress_path = path
	r.tower.unlocked = 1
	r.tower.code = 5
	r.duo = 20
	root.add_child(r)
	r.music.freeze_audio()
	var sh = r.tower
	for i in 550:
		r.music.sample_clock((i%180)/60.0,0)
		var x = r.bot.position.x-sh.X
		var step = roundi((sh.height(1)-15-r.bot.position.y)/50.0)
		if r.bot.is_on_floor():
			if step==0 and x<550:
				r.held[1]=1
			else:
				r.jump=0.13
				r.held[1]=1 if step in [0,1,3,5] else 0
		if x>775 and r.held.get(1)==1: r.held.clear()
		if x<635 and r.held.get(1)==0: r.held.clear()
		await physics_frame
		if sh.secret: break
	print("Secret ",sh.secret," floor ",sh.level," at ",r.bot.position)
	if not sh.secret or sh.level!=2:
		quit(41)
		return
	r.queue_free()
	await process_frame
	var menu = scene.instantiate()
	menu.progress_path = path
	root.add_child(menu)
	menu.select_action("play")
	await physics_frame
	r = current_scene
	sh = r.tower
	r.music.freeze_audio()
	if not sh.secret or sh.level!=2 or sh.unlocked!=1 or sh.code!=5:
		quit(42)
		return
	r.bot.position = Vector2(sh.X+300,sh.height(2)+100)
	await physics_frame
	if r.falls!=1 or sh.level!=2:
		quit(43)
		return
	for i in 5: await physics_frame
	sh.activate(r)
	for i in 200:
		r.music.sample_clock((i%180)/60.0,0)
		await physics_frame
	if sh.level!=1:
		quit(44)
		return
	sh.notes = [2,0,1]
	sh.editing = true
	sh.choose(r,0)
	if sh.demo<=0 or sh.draft or sh.unlocked!=1:
		quit(45)
		return
	for i in 180: await physics_frame
	if sh.demo>0:
		quit(46)
		return
	sh.choose(r,-1)
	sh.level = -1
	r.checkpoint = 4700
	r.recover()
	for i in [1,2]:
		r.bot.position = Vector2(r.freight.STOPS[i],r.freight.origin(i,1)-15)
		r.bot.velocity.x = 100
		var deaths_before = r.deaths
		for j in 90:
			r.music.sample_clock(1.5+j/60.0,0)
			if j==2: r.jump=0.13
			await physics_frame
			if r.deaths>deaths_before: break
		if r.deaths==deaths_before:
			quit(47)
			return
		r.cooldown = 0
	print("Replay and hazardous departures OK")
	print("Shaft resume, fall and descent OK")
	r.queue_free()
	for i in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
