extends "res://test_reactor.gd"

func load_room(path):
	r = load("res://foundry.tscn").instantiate()
	r.store_path = path
	root.add_child(r)
	r.music.freeze_audio()
	for k in 5: await step()

func lift_check(path)->bool:
	var cfg := ConfigFile.new()
	cfg.set_value("r","home",Vector2i(3400,3))
	cfg.set_value("r","flags",3)
	cfg.save(path)
	await load_room(path)
	for i in 150: await step()
	if r.deaths or not r.bot.is_on_floor() or r.flags!=3: return false
	for dock in r.LINKS:
		for n in [dock[1],dock[1]+1]:
			var supported := false
			for slab in r.LEDGES:
				if slab.position.y==r.floor_at(n) and slab.position.x<=dock[0]-64 and slab.end.x>=dock[0]+64:
					supported = true
			if not supported:
				print("Missing platform ",dock,n)
				return false
	for n in [4,3]:
		await use(3400)
		if r.row!=n or r.deaths or not r.bot.is_on_floor(): return false
	r.bot.position.y += 150
	for i in 60: await step()
	if r.deaths!=1 or not r.bot.is_on_floor(): return false
	await go(3240)
	if r.bot.position.x>3260 or r.flags!=3 or r.deaths!=1: return false
	await use(1970)
	await use(2350)
	if r.flags!=7 or r.deaths!=1: return false
	r.queue_free()
	await process_frame
	print("Slag lift OK")
	return true

func water_check(path)->bool:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await load_room(path)
	var jet = [2,2940,5,1]
	for phase in [0.0,2.99,3.0,7.99]:
		r.beat = phase-1
		if r.extra_danger(jet)!=(phase<3): return false
	var pot = r.pot
	pot.select(0)
	pot.select(2)
	pot.tick(0.5)
	pot.tap(r,pot.button(1).get_center())
	if pot.fill!=[8,0,0]: return false
	var states := [[8,0,0]]
	var idx := 0
	while idx<states.size():
		var start:Array = states[idx]
		idx += 1
		for i in 3:
			for j in 3:
				var next:Array = pot.move(start,i,j)
				if not states.has(next): states.append(next)
		pot.fill = start
		for k in 16:
			if pot.fill==pot.goal: break
			var h:Vector2i = pot.hint()
			if h.x<0: return false
			pot.fill = pot.move(pot.fill,h.x,h.y)
		if pot.fill!=pot.goal: return false
	print("Hints OK ",states.size())
	r.home = Vector2i(1384,1)
	r.restore()
	for i in 6: await step()
	var button = r.controls()[2]-Vector2(101,0)
	for t in [3.3,4.2,6.6,0.2]:
		r.cooled.clear()
		r.beat = t
		var ready = t==4.2 or t==0.2
		if r.water_ready()!=ready or r.pour()!=1450: return false
		r.touch(7,button,true)
		if r.cooled.has(1450)!=ready: return false
	r.queue_free()
	await process_frame
	print("Water touch OK")
	return true

func run():
	var path := "user://test-foundry.cfg"
	if not await water_check(path):
		quit(36)
		return
	if not await lift_check(path):
		quit(35)
		return
	for order in 2:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		await load_room(path)
		var upper := [850,1690,600,4000,1690,850]
		var lower := [1180,1040,630,1040,2280,4070,2280,1970 if order==0 else 1180]
		for x in (upper+lower if order==0 else lower+upper):
			await use(x)
		if r.flags!=51:
			quit(31)
			return
		await use(2350)
		if r.flags!=55:
			quit(32)
			return
		r.queue_free()
		await process_frame
		await load_room(path)
		if r.flags!=55 or r.row!=2:
			quit(33)
			return
		var checkpoint = r.home
		r.touch(7,r.controls()[2]-Vector2(101,0),true)
		if r.task!=4 or r.pot.fill!=[8,0,0] or r.home!=checkpoint:
			quit(37)
			return
		r.back_requested()
		await use(4240)
		if r.flags!=63:
			quit(34)
			return
		r.queue_free()
		await process_frame
	print("Foundry OK")
	for k in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
