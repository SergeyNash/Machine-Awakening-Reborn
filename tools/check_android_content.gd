extends SceneTree

func _initialize():
	run.call_deferred()

func tap(r,p:Vector2):
	var e := InputEventScreenTouch.new()
	e.index = 2
	e.position = p
	e.pressed = true
	r._input(e)
	e.pressed = false
	r._input(e)

func run():
	for key in ["foundry","train"]:
		var menu = load("res://campaign.tscn").instantiate()
		root.add_child(menu)
		current_scene = menu
		menu.select_action(key)
		menu.select_action("begin")
		await scene_changed
		var r = current_scene
		for k in 10: await physics_frame
		var seen := false
		for unit in r.guards.units:
			if r.guards.visible_unit(r,unit) and r.get_viewport_rect().has_point(unit.p-r.view):
				seen = true
		tap(r,r.guards.button(r))
		if not seen or r.guards.shots.is_empty():
			quit(81)
			return
		for node in r.NODES:
			if node[2] not in [1,2,4]: continue
			r.flags = 3 if node[2]==4 else 0
			r.home = Vector2i(node[0],node[1])
			r.restore()
			for k in 8: await physics_frame
			tap(r,r.controls()[2]-Vector2(101,0))
			if r.task!=node[2]:
				quit(82)
				return
			if key=="foundry":
				tap(r,r.pot.origin(r)+r.pot.cup(0).get_center())
				if r.pot.stage!=node[2] or r.pot.source!=0:
					quit(83)
					return
			else:
				tap(r,r.points.origin(r)+Vector2(120,130))
				if not r.points.switches[0] or r.points.destination!=mini(3,node[2]):
					quit(84)
					return
			r.back_requested()
		r.queue_free()
		await process_frame
	print("Android scenes OK")
	quit()
