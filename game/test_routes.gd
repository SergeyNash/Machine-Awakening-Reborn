extends SceneTree

func _initialize():
	for world in ["reactor","foundry","train","tides","prism","surge","core"]:
		var room = load("res://"+world+".tscn").instantiate()
		for state in [0,1,2,3,7]:
			room.flags = state
			for start in room.LINKS:
				for side in 2:
					room.row = start[1]+side
					room.bot.position.x = start[0]
					var ok := false
					for i in 20:
						var p:Dictionary = room.waypoint()
						if p.is_empty(): break
						if room.guidance(p)=="": break
						if p.to==room.row:
							ok = p.goal[2] in ([1,2] if state==0 else [2] if state==1 else [1] if state==2 else [4] if state==3 else [8])
							break
						room.row = p.to
						room.bot.position.x = p.x
					if not ok:
						print("Route failed ",world,state,start,side)
						quit(1)
						return
		room.bot.free()
		room.sound.free()
		room.music.free()
		room.free()
	print("Routes OK")
	quit()
