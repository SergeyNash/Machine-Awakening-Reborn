extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var r = load("res://campaign.tscn").instantiate()
	r.practice = true
	r.screen = ""
	r.cleared = 12
	r.duo = 20
	root.add_child(r)
	r.music.freeze_audio()
	var peak_y := 100.0
	for i in 155:
		r.music.sample_clock((i%180)/60.0,0)
		if i>=3:
			r.held[1] = 1
			if r.bot.is_on_floor() and r.bot.position.x<6100:
				r.jump = 0.13
		await physics_frame
		peak_y = minf(peak_y,r.bot.position.y)
		if i%30==0: print("Branch ",r.bot.position," camera ",r.camera_y)
	if peak_y> -135 or r.deaths or r.bot.position.x<6270:
		quit(31)
		return
	r.checkpoint = 1890
	r.recover()
	r.bot.position = Vector2(1810,39)
	r.held.clear()
	r.held[0]=0
	for i in 210:
		await physics_frame
	print("Down ",r.bot.position)
	if r.raised or r.bot.position.x>=1640 or r.bot.position.y<240:
		quit(32)
		return
	r.checkpoint = 9420
	r.recover()
	for i in 240:
		r.music.sample_clock((i%180)/60.0,0)
		await physics_frame
		if not r.works.travelled and r.bot.position.x<8910:
			break
	print("Return ",r.bot.position)
	if r.works.travelled or r.bot.position.x>8910:
		quit(33)
		return
	var count := 0
	for x in range(0,12200,64):
		r.terrain.update(r,Vector2(x,0),Vector2(640,360))
		count = maxi(count,r.terrain.live.size())
	print("Nearby floors ",count," / ",r.LEDGES.size())
	r.terrain.update(r,Vector2(6000,-2200),Vector2(640,360))
	if count>=r.LEDGES.size() or not r.terrain.live.is_empty():
		quit(34)
		return
	r.terrain.update(r,Vector2(6000,0),Vector2(640,360))
	if r.terrain.live.is_empty():
		quit(35)
		return
	if r.press_mask(1,224)!=131:
		quit(36)
		return
	r.checkpoint = 11730
	r.recover()
	r.held.clear()
	var keys = r.controls()
	r.touch(3,keys[1],true)
	for i in 12: await physics_frame
	r.touch(4,keys[2],true)
	for i in 6: await physics_frame
	r.touch(5,keys[0],true)
	await physics_frame
	if r.bot.is_on_floor() or r.bot.velocity.x>=0 or r.bot.velocity.y>=0:
		quit(37)
		return
	r.touch(5,keys[0],false)
	await physics_frame
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = keys[0]
	r._input(drag)
	await physics_frame
	if r.bot.velocity.x>=0 or r.face!=-1:
		quit(38)
		return
	r.held.clear()
	r.bot.position = Vector2(12170,247)
	r.bot.velocity = Vector2.ZERO
	r.held[3]=1
	for i in 20: await physics_frame
	if r.tower.level!=0 or r.bot.position.x>12255 or r.bot.velocity.x<=0:
		quit(39)
		return
	r.held[3]=0
	for i in 36: await physics_frame
	if r.tower.level!=-1 or r.bot.position.x>=12200:
		quit(40)
		return
	print("Press wrap, touch reversal, drag and bidirectional crossing OK")
	print("World OK")
	r.queue_free()
	for tick in 15:
		OS.delay_msec(20)
		await process_frame
	quit()
