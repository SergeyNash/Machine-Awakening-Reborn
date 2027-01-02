extends SceneTree

func _initialize():
	run.call_deferred()

func tap(r):
	var e := InputEventScreenTouch.new()
	e.position = root.get_visible_rect().size/2+Vector2(0,35)
	e.index = 3
	e.pressed = true
	r._input(e)
	e.pressed = false
	r._input(e)

func run():
	var mode := root.content_scale_mode
	var size := root.get_visible_rect().size
	for level in ["train","prism","core"]:
		var r = load("res://"+level+".tscn").instantiate()
		r.store_path = "user://console-test.cfg"
		root.add_child(r)
		if root.content_scale_mode!=mode or not root.get_visible_rect().size.is_equal_approx(size):
			quit(105)
			return
		r.set_physics_process(false)
		r.music.freeze_audio()
		r.task = 8 if level=="train" else 1
		r.beat = 7.99
		if r.cue_ready():
			quit(107)
			return
		# Last visible cue is green. Audio advanced before the next physics update.
		r.beat = 0.94
		r.queue_redraw()
		await process_frame
		await process_frame
		if r.shown_index!=0:
			quit(101)
			return
		r.shown_at = Time.get_ticks_msec()-65
		r.music.cursor = 1
		r.music.phase = 0.1
		tap(r)
		if r.hits!=1 or r.missed:
			quit(102)
			return
		# A stale green cue and an old physics beat must not give a free hit.
		r.hits = 0
		r.beat = 0.94
		r.shown_index = 0
		r.shown_at = Time.get_ticks_msec()-150
		tap(r)
		if r.hits!=0 or not r.missed:
			quit(103)
			return
		# A correct touch is accepted even if the previous frame said wait.
		r.beat = 7.1
		r.music.cursor = 0
		r.music.phase = 0.04
		tap(r)
		if r.hits!=1 or r.missed:
			quit(104)
			return
		if level=="core":
			r.task = 8
			r.motif = 73
			r.hits = 0
			r.release_time = 0
			r.remember_cue(true)
			r.music.cursor = 1
			r.music.phase = 0.08
			r.pulse()
			if r.hits!=1 or r.missed or absf(r.deadline-4.0)>0.001:
				quit(125)
				return
		r.sample_frame(0,false)
		for k in 401: r.sample_frame(1000+k*20000,true)
		var report:String = r.frame_report()
		if not report.contains("50 FPS") or not report.contains("20 мс") or not report.contains("5.0"):
			quit(126)
			return
		r.sample_frame(11000000,false)
		if r.frame_report()!=report:
			quit(127)
			return
		r.sample_frame(15000000,true)
		if r.frame_report()!="":
			quit(128)
			return
		r.queue_free()
		await process_frame
		if root.content_scale_mode!=mode:
			quit(106)
			return
	for i in 12:
		OS.delay_msec(20)
		await process_frame
	print("Console timing OK")
	quit()
