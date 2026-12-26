extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var scene = load("res://campaign.tscn")
	var path = "user://test-shaft.cfg"
	var r = scene.instantiate()
	r.screen = ""
	r.cleared = 28
	r.landing = 3
	r.progress_path = path
	r.tower.unlocked = 4
	r.tower.code = 5
	r.duo = 20
	root.add_child(r)
	r.music.freeze_audio()
	var sh = r.tower
	for i in 550:
		r.music.sample_clock((i%180)/60.0,0)
		var x = r.bot.position.x-sh.X
		var step = roundi((sh.height(3)-15-r.bot.position.y)/50.0)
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
	if not sh.secret or sh.level!=4:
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
	if not sh.secret or sh.level!=4 or sh.unlocked!=4 or sh.code!=5:
		quit(42)
		return
	r.bot.position = Vector2(sh.X+300,sh.height(4)+100)
	await physics_frame
	if r.falls!=1 or sh.level!=4:
		quit(43)
		return
	for i in 5: await physics_frame
	sh.activate(r)
	for i in 200:
		r.music.sample_clock((i%180)/60.0,0)
		await physics_frame
	if sh.level!=3:
		quit(44)
		return
	print("Shaft resume, fall and descent OK")
	r.queue_free()
	for i in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
