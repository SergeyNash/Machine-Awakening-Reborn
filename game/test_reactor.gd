extends SceneTree
var r
var frame := 0
func _initialize():
	run.call_deferred()

func step():
	frame += 1
	r.music.sample_clock((frame%180)/60.0,0)
	await physics_frame

func go(x:int):
	var start = r.deaths
	for j in 1450:
		var px:float = r.bot.position.x
		var d := signi(roundi(x-px))
		r.held.clear()
		if absf(x-px)<14:
			for k in 10: await step()
			if absf(r.bot.position.x-x)<30 and r.bot.is_on_floor(): return
			continue
		if r.world_id in [3,4] and r.can_fire() and j%14==0: r.touch(8,r.guards.button(r),true)
		if r.world_id==2 and r.can_fire() and j%14==0:
			r.touch(8,r.security.button(r),true)
		var wait := false
		if r.world_id in [7,8]:
			for field in r.FIELDS:
				if field[0]!=r.row: continue
				var gap:float = (field[1]-px)*d
				if gap<82 or gap>115: continue
				if r.contact()>=0:
					wait = true
					r.touch(7,r.controls()[2]-Vector2(101,0),true)
				elif field[1]<3420 or field[0]!=2:
					var phase := fposmod(r.beat+field[2],8)
					if phase<3.35 or phase>5.1: wait = true
		if r.world_id==6 and r.nearby()>=0 and r.bot.is_on_floor():
			r.interact()
			if r.board>=0:
				var level:int = r.stage
				for k in mini(level,3):
					for attempt in 3:
						if r.solved_time>=0: break
						if level<4:
							if r.angle_at(k)==r.goal_angle(k): break
						elif (r.mix()&(1<<k))==(r.target_mask()&(1<<k)): break
						r.touch(9,r.origin()+r.point(k),true)
				var snapshot = r.turns.duplicate()
				var confirm = r.origin()+r.CONTINUE_RECT.get_center()
				r.touch(9,confirm,true)
				r.back_requested()
				if r.board<0 or r.solved_time<0:
					quit(118)
					return
				for tick in 175: await step()
				r.touch(9,r.origin()+r.point(0),true)
				if r.board<0 or r.turns!=snapshot or (level>=4 and r.mix()!=r.target_mask()):
					quit(117)
					return
				r.touch(9,confirm,true)
				if r.board>=0:
					quit(119)
					return
				print("Optics OK ",level)
		if r.has_method("can_start"):
			for crossing in r.CROSSINGS:
				var gap:float = (crossing[1]-px)*d
				if crossing[0]==r.row and gap>101 and gap<124 and not r.can_start(crossing): wait = true
		for p in r.TRAPS:
			if p[0]!=r.row: continue
			var ahead:float = (p[1]-px)*d
			if p[2] in [4,6] and ahead>146 and ahead<159:
				var phase := fposmod(r.beat+p[3],8)
				if not r.safe_start(p) or phase> (4.05 if p[2]>=6 else 3.6): wait = true
			if (p[2]==0 or (r.world_id==3 and p[2]==5)) and ahead>70 and ahead<85:
				var t := fposmod(r.beat+p[3],8)
				if t<3.1 or t>5.4: wait = true
			if p[2]==3 and ahead>28 and ahead<145 and r.extra_danger(p):
				wait = true
				if r.bot.is_on_floor(): r.interact()
			if p[2] in [1,2] and ahead>75 and ahead<83 and r.bot.is_on_floor(): r.jump=0.13
		if r.world_id==4 and r.bot.is_on_floor():
			for u in r.volley.shots:
				var gap:float = u-(px-r.view.x)/r.volley.width
				if gap>0 and gap<0.17: r.jump=0.13
		for p in r.PITS:
			var ahead:float = (p[1]-px)*d
			if p[0]==r.row and ahead>78 and ahead<85 and r.bot.is_on_floor(): r.jump=0.13
		if not wait: r.held[1]=1 if d>0 else 0
		await step()
		if r.deaths!=start: break
	print("Blocked ",r.row," ",r.bot.position," target ",x," frame ",frame)
	quit(11)
	await physics_frame

func wire():
	var layouts := [
		[0,0,0,0,0,10,10,10,10,10,0,0,0,0,0],
		[0,6,10,12,0,10,9,0,3,10,0,0,0,0,0],
		[0,0,6,10,10,10,10,13,0,0,0,0,3,10,10],
		[10,12,0,6,10,0,3,10,9,0,10,10,10,10,10],
		[0,6,10,12,-1,10,13,-1,3,10,0,3,10,10,10]]
	var c = r.circuit
	var origin = c.origin(r)
	for i in 15:
		for j in 3:
			if c.cells[i]==layouts[c.stage][i] or c.solved>=0: break
			r.touch(7,origin+c.point(i),true)
	var confirm = origin+c.BUTTON.get_center()
	r.touch(7,confirm,true)
	if not r.panel_id or c.solved<0:
		print("Circuit failed ",c.stage,c.cells,c.voltage)
		quit(166)
		return
	for k in 75: await step()
	r.touch(7,confirm,true)
	if r.panel_id:
		quit(167)
		return
	print("Wired ",c.stage+1)

func use(x:int):
	await go(x)
	r.touch(7,r.controls()[2]-Vector2(101,0),true)
	if r.world_id==2 and r.panel_id: await wire()
	if r.world_id==4 and r.task in [1,2]:
		var o = r.points.origin(r)
		for i in ([0] if r.task==1 else [1,2]): r.touch(7,o+Vector2(120+i*94,130),true)
		r.touch(7,o+r.points.RUN.get_center(),true)
		for k in 115: await step()
		if r.task: quit(176)
	if r.world_id==3 and r.task in [1,2]:
		var o = r.pot.origin(r)
		for i in ([0,2] if r.task==1 else [0,1,1,2]):
			r.touch(7,o+r.pot.cup(i).get_center(),true)
			if r.pot.flow>0:
				for k in 30: await step()
		for k in 105: await step()
		r.touch(7,o+r.pot.button(1).get_center(),true)
		if r.task: quit(177)
	if r.world_id==3 and r.task==4:
		var pot = r.pot
		var offset = pot.origin(r)
		for i in [0,1,1,2,2,0,1,2,0,1,1,2,2,0]:
			r.touch(7,offset+pot.cup(i).get_center(),true)
			if pot.flow>0:
				for k in 30: await step()
		if pot.fill!=[4,4,0] or r.flags&4:
			quit(171)
			return
		for k in 105: await step()
		r.touch(7,offset+pot.button(1).get_center(),true)
		if not r.flags&4:
			quit(172)
			return
		print("Casting OK")
	if r.world_id==8 and x in [3930,3950] and (roundi(r.bot.position.x)!=x or r.magnetic()!=(x==3950)):
		quit(108)
		return
	for i in (1900 if r.world_id==8 else 430):
		if r.world_id in [7,8] and r.magnetic() and r.travel>=0.5 and not r.flipped and r.ready_now():
			r.touch(7,r.controls()[2]-Vector2(101,0),true)
		await step()
		if r.task and floori(r.beat)==r.pattern()[r.hits]:
			r.touch(8,r.get_viewport_rect().size/2+Vector2(0,35),true)
			if r.world_id==2 and r.reboot>0: frame = 0
		if r.ride_to<0 and not r.task and not (r.world_id==5 and r.waiting): break
	for k in 4: await step()
	print("Station ",x," row ",r.row," flags ",r.flags)

func load_room(path):
	r = load("res://reactor.tscn").instantiate()
	r.store_path = path
	root.add_child(r)
	r.music.freeze_audio()
	for k in 4: await step()

func run():
	var path := "user://test-reactor.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await load_room(path)
	r.toggle_map()
	r.toggle_map()
	r.music.freeze_audio()
	for x in [800,1600,2400,4190,3200,3840,4160,3200,4250,800]: await use(x)
	if r.flags!=51:
		quit(12)
		return
	r.queue_free()
	await process_frame
	await load_room(path)
	if r.row!=4 or r.flags!=51 or not r.powered or r.bridge.collision_layer!=1 or not r.LINKS.has([2240,0]) or not r.LINKS.has([2590,3]) or r.TRAPS.has([2,2950,0,0]):
		quit(13)
		return
	for x in [2400,2120,240,2400]: await use(x)
	if r.flags!=63:
		quit(14)
		return
	var saved := ConfigFile.new()
	if saved.load(path)!=OK or saved.get_value("r","flags")!=63 or r.won or r.reboot<=0:
		quit(168)
		return
	r.music.freeze_audio()
	for i in 740:
		await step()
		if i==350:
			r.touch(7,Vector2(320,180),true)
			if r.won or r.can_fire() or r.map_open:
				quit(169)
				return
	if not r.won or r.music.stage!=5:
		quit(170)
		return
	print("Ignition OK")
	r.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await load_room(path)
	await go(1478)
	if r.bot.position.x>1480:
		quit(15)
		return
	r.bot.position.y += 120
	await step()
	if r.deaths!=1 or r.bot.position.x!=530:
		quit(16)
		return
	for k in 40: await step()
	for x in [1080,2400,800,3200,4160,3840,3200,2400,3200,2640,240,2400]: await use(x)
	if r.flags!=15:
		quit(17)
		return
	print("Reactor OK")
	r.queue_free()
	for k in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
