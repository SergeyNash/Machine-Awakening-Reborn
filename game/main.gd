extends Node2D

const Cinema = preload("res://cinema.gd")
const BUILD = "dev"
const LEFT = 288
const RIGHT = 532
var LEDGES = [Rect2(0,262,686,110),Rect2(918,262,222,110),Rect2(1372,262,528,110),Rect2(1480,211,122,16),Rect2(1630,161,96,16),Rect2(1740,216,150,16)]
var panel := false
var draft := 0
var four := false
var mixer := false

func required_hits()->int:
	return 2 if four else 3

func valid_score(mask:int)->bool:
	return mask>0 and mask<=255 and (count_bits(mask)==3 or (count_bits(mask)==2 and (mask & 170)==0))

func score_stage()->int:
	if not active: return 0
	if tower.level>=0: return 3+count_bits(tower.unlocked) if not tower.secret else 5
	if not raised and checkpoint<1800: return 1
	if checkpoint<2720: return 2
	if not duo: return 3
	return 5 if checkpoint>=5330 else 4

var active := 0
var preview := false
var pending := false
var launch_step := 8
var deaths := 0
var cooldown := 0.0
var passed := false
var hint := ""
var extension := 1.0

func near_console():
	return absf(bot.position.x-console_x())<(99 if second() else 78) and bot.is_on_floor() and (not passed or second())

func open_panel():
	if near_console():
		panel = true
		draft = duo if second() else active
		four = count_bits(draft)==2
		held.clear()
		jump = 0
		bot.velocity = Vector2.ZERO
		hint = ""

func count_bits(mask:int) -> int:
	var n := 0
	for i in 8:
		n += (mask>>i)&1
	return n

func cancel_preview():
	if preview:
		music.change(active,duo)
		preview = false

func edit(n:int):
	if pending:
		return
	var listening := preview
	cancel_preview()
	hint = ""
	if n == 12:
		four = not four
		draft = 0
	elif n == 11:
		panel = false
	elif n == 8:
		draft = 0
	elif n < 8:
		if four:
			if n>=4: return
			n *= 2
		if count_bits(draft)<required_hits() or draft & (1<<n):
			draft ^= 1<<n
		else:
			hint = "Сначала сними один удар"
	elif count_bits(draft)!=required_hits():
		hint = "Выбери два удара" if four else "Выбери три удара"
	elif n == 9:
		if not listening:
			preview = true
			music.change(active,draft) if second() else music.change(draft)
	elif n == 10:
		launch_step = (maxi(music.cursor,0)/8+1)*8 if second() else 8
		pending = true
		hint = "Запуск с первой доли"

func buttons():
	var s := get_viewport_rect().size
	var x := s.x/2-268
	var y := s.y-111
	var out := []
	for i in 8:
		out.append(Rect2(x+134*i,y,132,52) if four and i<4 else (Rect2() if four else Rect2(x+67*i,y,65,52)))
	for i in 3:
		out.append(Rect2(x+28+160*i,y+55,158,48))
	out.append(Rect2(x+492,y-41,44,41))
	out.append(Rect2(x,y-41,126,40))
	return out

func update_press():
	if music.cursor>=(launch_step if pending else 8):
		if pending:
			if second():
				duo = draft
				duo_changed()
			else:
				active = draft
			switch_time = elapsed
			switch_point = Vector2(console_x(),218+deck(console_x()))
			pending = false
			panel = false
			music.change(active,duo)
		elif preview:
			cancel_preview()
	var last := extension
	extension = music.lift if music.pattern else 1.0
	return last

func resist(old_x:float, last:float):
	if passed:
		return
	var x := bot.position.x
	var low := LEFT-9
	var high := RIGHT+9
	var edge := 141+117*extension
	if old_x <= low and x>low and bot.position.y-15 < edge:
		bot.position.x = low
		bot.velocity.x = 0
	elif old_x>low and old_x<high and minf(old_x,x)<high:
		if extension>last and bot.position.y-15 < edge:
			deaths += 1
			failure(false)
			held.clear()
			jump = 0
			bot.position = Vector2(158,247)
			bot.velocity = Vector2.ZERO
			return
		if bot.position.y-15 < edge:
			bot.position.y = edge+15
			bot.velocity.y = maxf(0,bot.velocity.y)
	if bot.position.x>=high:
		passed = true

var music := preload("res://transport.gd").new()
var bot := CharacterBody2D.new()
var held := {}
var jump := 0.0
var grace := 0.0
var scroll := 0.0
var stopped := false
var won := false
var elapsed := 0.0
var face := 1
var sound := AudioStreamPlayer.new()
var inset := 12.0

var hall: Texture2D = preload("res://hall.webp")
var light: Texture2D

var section := 0
var extra := 0
var freight := preload("res://freight.gd").new()
var tower := preload("res://shaft.gd").new()
var works := preload("res://works.gd").new()
var marks := [593,1032,1420]
var camera_y := 0.0
var ride := 0.0
var raised := false
var lift_y := 262.0

const PLAN = preload("res://workshop.gd")
var terrain := preload("res://terrain.gd").new()
var solid := {}
var heights := {}
var anchor_y := {}
var descending := false
var lead := 0.39

func deck(x:float)->float:
	if not section: return 0
	if x>=1600 and x<1800: return lift_y-262
	for x0 in freight.STOPS:
		if absf(x-x0)<=23: return 0
	for span in heights.get(floori(x/512),[]):
		if x>=span.position.x and x<span.end.x:
			return span.position.y-262
	return 0

func add_span(r:Rect2):
	for k in range(floori(r.position.x/512),ceili(r.end.x/512)):
		if not heights.has(k): heights[k] = []
		heights[k].append(r)

func layout():
	if section:
		extra = PLAN.WIDTH-1900
		LEDGES = PLAN.DECKS.duplicate()
		LEDGES.append_array(PLAN.EXTRA)
		LEDGES.append_array(PLAN.UPPER)
		for r in PLAN.DECKS:
			add_span(r)
			if int(r.position.x) in PLAN.SOLID_X: solid[r] = true
		for gap in PLAN.GAPS: add_span(gap)
		GATES = []
		for gate in PLAN.GATES:
			GATES.append(Vector2(gate.x,gate.z))
			add_span(Rect2(gate.x,gate.y,SPAN,0))
		marks = []
		for point in PLAN.BEACONS:
			marks.append(int(point.x))
			anchor_y[int(point.x)] = point.y-15
	for rect in LEDGES: terrain.index_rect(rect)

func spawn_point()->Vector2:
	return Vector2(checkpoint,anchor_y.get(int(checkpoint),247))

var gallery := preload("res://gallery.gd").new()
var combat := preload("res://combat.gd").new()

func can_fire()->bool:
	return section!=0 and tower.level<0 and not stopped and not won and not panel and not near_console() and cooldown<=0

func recover():
	combat.reset()
	works.volley.reset()
	freight.reset()
	bot.position = spawn_point()
	bot.velocity = Vector2.ZERO
	if section:
		raised = checkpoint>=1800
		lift_y = 54 if raised else 262
		works.travelled = checkpoint>=9300
		works.attached = false
		ride = 0
		descending = false
	terrain.update(self,bot.position,get_viewport_rect().size)

func follow_height(dt):
	var y := bot.position.y
	var target := y-247 if bot.is_on_floor() or ride>0 or freight.index>=0 else clampf(camera_y,y-258,y-133)
	if cooldown>0: target = y-247
	camera_y = lerpf(camera_y,target,1-exp(-10*dt))
	if absf(bot.velocity.x)>50:
		lead = lerpf(lead,0.61 if bot.velocity.x<0 else 0.39,1-exp(-4*dt))

func shaft_ride(dt)->bool:
	if not section: return false
	if ride==0:
		if raised:
			if bot.position.x>1690 or bot.velocity.x>=0 or not bot.is_on_floor(): return false
			descending = true
		elif bot.position.x<1690 or not bot.is_on_floor() or bot.velocity.x<=0:
			bot.position.x = minf(bot.position.x,1740)
			return false
	ride = minf(1,ride+dt/2.2)
	lift_y = 54+208*smoothstep(0,1,ride) if descending else 262-208*smoothstep(0,1,ride)
	bot.position = Vector2(1690,lift_y-15)
	bot.velocity = Vector2.ZERO
	jump = 0
	if ride>=1:
		raised = not descending
		descending = false
		ride = 0
	return true

func shaft_art():
	for x in [1610,1760]:
		beam(x,-184,12,480,"223b52")
		for n in 16:
			lamp(x+1,-176+n*29,10,MINT if -176+n*29>=lift_y else GOLD)
	var y := lift_y
	alloy(1600,y,180,18)
	box(1600,y,180,3,MINT)
	for x in [1610,1760]:
		chrome(x,y-42,10,42)
		glow(x,y-44,24,MINT)
	plate(Rect2(1630,y-102,120,28),INK,MINT)
	centered(1630,y-83,120,"ЛИФТ   ↓" if descending or raised else "ЛИФТ   ↑",14,MINT)

func _ready():
	layout()
	var record := ConfigFile.new()
	if record.load(record_path)==OK:
		var seconds = record.get_value("workshop","seconds",0.0)
		if typeof(seconds)==TYPE_FLOAT and is_finite(seconds) and seconds>0:
			best_time = seconds
	get_viewport().size_changed.connect(queue_redraw)
	var cfg := ConfigFile.new()
	if cfg.load("user://robot.cfg")==OK:
		var robot = cfg.get_value("visual","robot",0)
		if typeof(robot)==TYPE_INT:
			model = clampi(robot,0,2)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var image := Image.create(64,64,false,Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var a := maxf(0,1.0-Vector2(x-31.5,y-31.5).length()/32.0)
			image.set_pixel(x,y,Color(1,1,1,a*a*0.68))
	light = ImageTexture.create_from_image(image)
	add_child(music)
	terrain.update(self,Vector2(94,247),get_viewport_rect().size)
	for gate in GATES:
		var bridge := StaticBody2D.new()
		add_child(bridge)
		bridge.position = Vector2(gate.x+SPAN/2,270+deck(gate.x))
		shape(bridge,Vector2(104 if shuttle(gate) else SPAN,16),true)
		bridges.append(bridge)
	if section:
		gallery.setup(self)
		works.setup(self)
		tower.setup(self)
	add_child(bot)
	shape(bot,Vector2(18,30),false)
	bot.position = Vector2(94,247)
	add_child(sound)
	var wave := AudioStreamWAV.new()
	var samples := PackedByteArray()
	for i in 3000:
		samples.append(int(75*sin(i*0.072+i*i*0.000018)*(1-i/3000.0)) & 255)
	wave.data = samples
	wave.mix_rate = 22050
	sound.stream = wave
	if OS.get_name() == "Android":
		var safe := DisplayServer.get_display_safe_area()
		var width := DisplayServer.screen_get_size().x
		inset += maxf(safe.position.x,width-safe.end.x)*get_viewport_rect().size.x/width

func shape(body, size, platform):
	var col := CollisionShape2D.new()
	col.shape = RectangleShape2D.new()
	col.shape.size = size
	body.add_child(col)
	col.one_way_collision = platform

func controls():
	var s := get_viewport_rect().size
	return [Vector2(inset+38,s.y-47),Vector2(inset+118,s.y-47),s-Vector2(inset+45,51),Vector2(s.x-inset-23,26)]

var confirming_restart := false

func pause_map():
	pass

func restart_world():
	get_tree().reload_current_scene()

# Wall-clock intervals between gameplay frames, independent of the physics tick.
var frame_times:Array[int] = []
var previous_us := 0

func sample_frame(now:int,playing:bool):
	if not playing:
		previous_us = 0
		return
	if previous_us==0: frame_times.clear()
	previous_us = now
	frame_times.append(now)
	while frame_times.size()>2 and frame_times[1]<=now-5000000:
		frame_times.pop_front()

func _process(_dt):
	sample_frame(Time.get_ticks_usec(),not stopped and not won)

func frame_report()->String:
	if frame_times.size()<2: return ""
	var span := int(frame_times.back()) - frame_times[0]
	if span<500000: return ""
	var worst := 0
	for i in range(1,frame_times.size()):
		worst = maxi(worst,frame_times[i]-frame_times[i-1])
	return "За %.1f с    •    %.0f FPS    •    самый долгий кадр  %.0f мс" % [span/1e6,(frame_times.size()-1)*1e6/span,worst/1000.0]

func pause_game():
	queue_redraw()
	stopped = true
	music.freeze_audio()
	sound.stop()
	held.clear()
	jump = 0

func back_requested():
	if won: return
	if stopped:
		touch(-1,pause_action(1 if mixer else 2).get_center(),true)
	else:
		pause_game()
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		back_requested()
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		pause_game()

func touch(id, pos, down):
	held.erase(id)
	if not down:
		return
	if stopped and not won:
		queue_redraw()
		if mixer:
			for i in 4:
				if mix_key(i).has_point(pos):
					if i<2:
						music.offset_ms = clampi(music.offset_ms+[-10,10][i],-250,250)
					else:
						music.mix_level = clampi(music.mix_level+[-10,10][i-2],0,100)
					return
			if pause_action(0).has_point(pos):
				music.offset_ms = 0
				music.mix_level = 80
			if pause_action(1).has_point(pos):
				mixer = false
			if pause_action(2).has_point(pos):
				mixer = false
				stopped = false
				music.resume_music()
			return
		if confirming_restart:
			if pause_action(5).has_point(pos): restart_world()
			elif pause_action(3).has_point(pos) or pause_action(2).has_point(pos): confirming_restart = false
			return
		if pause_action(3).has_point(pos):
			pause_map()
			return
		if pause_action(4).has_point(pos):
			confirming_restart = true
			return
		if pause_action(5).has_point(pos):
			get_tree().change_scene_to_file("res://campaign.tscn")
			return
		for i in 3:
			if card(i).has_point(pos):
				choose(i)
				return
		if pause_action(0).has_point(pos):
			fx = not fx
			return
		if pause_action(1).has_point(pos):
			mixer = true
			return
		if not pause_action(2).has_point(pos):
			return
	if stopped or won:
		if won:
			if Time.get_ticks_msec()-finished_at>450:
				get_tree().reload_current_scene()
			return
		stopped = false
		music.resume_music()
		return
	music.resume_music()
	if cooldown>0:
		return
	if tower.level>=0 and tower.tap(self,pos): return
	if pos.x<120 and pos.y<44:
		fx = not fx
		return
	if panel:
		var targets = buttons()
		for i in targets.size():
			if targets[i].has_point(pos):
				edit(i)
				return
		if pos.distance_to(controls()[3])<24:
			pause_game()
		return
	if can_fire() and pos.distance_to(combat.button(self))<38:
		combat.fire(self)
		return
	if near_console() and (pos.distance_to(controls()[2]-Vector2(101,0))<45 or pos.distance_to(Vector2(console_x()-scroll,238+(get_viewport_rect().size.y-360)/2))<36):
		open_panel()
		return
	if pos.y < 45 and absf(pos.x-get_viewport_rect().size.x/2)<114:
		music.diagnostics = not music.diagnostics
		return
	var buttons = controls()
	for i in 4:
		if (i<2 and Rect2(buttons[i]-Vector2(39,34),Vector2(78,68)).has_point(pos)) or (i>=2 and pos.distance_to(buttons[i]) <= [39,39,45,24][i]):
			if i == 3:
				pause_game()
			else:
				held[id] = i
				if i == 2:
					jump = 0.13
			return

func horizontal_input()->int:
	# Newest direction wins while both thumbs are down.
	var result := 0
	for button in held.values():
		if button==0 or button==1:
			result = 1 if button==1 else -1
	return result

func steer(direction:int,dt:float):
	var turn := not bot.is_on_floor() and direction*bot.velocity.x<0
	if turn: bot.velocity.x = 0
	bot.velocity.x = move_toward(bot.velocity.x,direction*215,(3600 if not bot.is_on_floor() and direction else 1800)*dt)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_X and can_fire():
		combat.fire(self)
		return
	if e is InputEventScreenDrag:
		if held.get(e.index,-1) in [0,1] and not stopped and not panel:
			for i in 2:
				if Rect2(controls()[i]-Vector2(40,42),Vector2(80,84)).has_point(e.position) and held[e.index]!=i:
					held.erase(e.index)
					held[e.index] = i
		return
	if e is InputEventScreenTouch:
		touch(e.index,e.position,e.pressed and not e.canceled)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		touch(-1,e.position,e.pressed)
	elif e is InputEventKey and not e.echo:
		held.erase(e.keycode+100)
		if not e.pressed:
			return
		if stopped and not won and e.keycode>=KEY_1 and e.keycode<=KEY_3:
			choose(e.keycode-KEY_1)
			return
		if stopped or won:
			touch(-1,pause_action(2).get_center(),true)
			return
		music.resume_music()
		if tower.level>=0 and tower.key(self,e.keycode): return
		if panel:
			if e.keycode == KEY_TAB:
				edit(12)
			elif e.keycode in [KEY_DELETE, KEY_BACKSPACE]:
				edit(8)
			elif e.keycode == KEY_ESCAPE:
				edit(11)
			elif e.keycode>=KEY_1 and e.keycode<=KEY_8:
				edit(e.keycode-KEY_1)
			elif e.keycode == KEY_ENTER:
				edit(10)
			elif e.keycode == KEY_SPACE:
				edit(9)
			elif e.keycode == KEY_P:
				pause_game()
			return
		if cooldown>0:
			return
		match e.keycode:
			KEY_F: fx = not fx
			KEY_E: open_panel()
			KEY_LEFT,KEY_A: held[e.keycode+100] = 0
			KEY_RIGHT,KEY_D: held[e.keycode+100] = 1
			KEY_SPACE,KEY_UP,KEY_W: jump = 0.13
			KEY_ESCAPE,KEY_P: pause_game()

func _physics_process(dt):
	if stopped or won:
		return
	queue_redraw()
	if music.started:
		play_time += dt
	music.tick()
	music.arrange(score_stage(),dt)
	elapsed += dt
	terrain.update(self,bot.position,get_viewport_rect().size)
	if tower.level>=0:
		tower.tick(self,dt)
		return
	update_bridges()
	land = maxf(0,land-dt)
	braking = maxf(0,braking-dt)
	takeoff = maxf(0,takeoff-dt)
	dust = maxf(0,dust-dt)
	var last = update_press()
	if panel:
		return
	if section:
		works.sync(self)
		follow_height(dt)
		if cooldown<=0 and freight.update(self,dt): return
		if cooldown<=0 and works.carry(self,dt):
			return
		if cooldown<=0 and shaft_ride(dt):
			return
	if cooldown>0:
		cooldown -= dt
		if cooldown<0.46:
			scroll = lerpf(scroll,clampf(bot.position.x-get_viewport_rect().size.x*0.39,0,maxf(0,1900+extra-get_viewport_rect().size.x)),1-exp(-14*dt))
		return
	var old_x := bot.position.x
	var direction := horizontal_input()
	if bot.is_on_floor() and absf(bot.velocity.x)>170 and direction!=signf(bot.velocity.x) and braking<=0:
		braking = 0.14
		puff(-signi(roundi(bot.velocity.x)),0.65)
	if direction:
		if absf(bot.velocity.x)<2:
			takeoff = 0.09
		face = direction
	steer(direction,dt)
	grace = 0.09 if bot.is_on_floor() else grace-dt
	bot.velocity.y += 970*dt
	if jump > 0 and grace > 0:
		bot.velocity.y = -385
		jump = 0
		grace = 0
		sound.play()
	jump -= dt
	var impact := bot.velocity.y
	var airborne := not bot.is_on_floor()
	if section and bot.is_on_floor():
		for belt in BELTS:
			if bot.position.x>=belt.x and bot.position.x<belt.y:
				bot.position.x += belt.z*dt
	if section:
		works.push(bot,dt)
	bot.move_and_slide()
	if section: gallery.tick(self,dt)
	if section and combat.tick(self,dt):
		failure(false)
		deaths += 1
		held.clear()
		jump = 0
		grace = 0
		recover()
		return
	if section and works.contact(self):
		return
	if section and duplex_collision(old_x):
		return
	if airborne and bot.is_on_floor():
		if impact>120:
			land = 0.16
			puff(0,clampf(impact/350.0,0.5,1.4))
	if bot.position.y>333+deck(bot.position.x):
		falls += 1
		deaths += 1
		failure(true)
		held.clear()
		jump = 0
		grace = 0
		recover()
		return
	if bot.is_on_floor() and passed:
		for mark in marks:
			if bot.position.x>=mark-16 and absf(bot.position.y-anchor_y.get(mark,247))<3:
				checkpoint = maxf(checkpoint,mark)
	resist(old_x,last)
	if bot.is_on_floor() and absf(bot.velocity.x)>3:
		run_pixels += absf(bot.position.x-old_x)
		idle_time = 0
	elif bot.is_on_floor():
		idle_time += dt
	else:
		idle_time = 0
	if passed:
		bot.position.x = maxf(1609 if raised else RIGHT+9,bot.position.x)
	bot.position.x = clampf(bot.position.x,12,tower.X+16 if section else 1880)
	var w := get_viewport_rect().size.x
	scroll = lerpf(scroll,clampf(bot.position.x-w*lead,0,maxf(0,1900+extra-w+(w if section else 0.0))),1-exp(-8*dt))
	if section and passed and bot.position.x>=tower.X:
		tower.code = 5 if active&1 else 10
		tower.level = 0
		save_landing()
	elif not section and passed and bot.position.x>1780 and bot.position.y<205 and bot.is_on_floor():
		won = true
		finish()

func save_landing():
	pass

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),Color(color))

func label(x,y,msg,size=12):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("d4ffff"))

func _draw():
	var s := get_viewport_rect().size
	var y0 := roundf((s.y-360)/2)
	box(0,0,s.x,s.y,"041323")
	skyline(s,y0)
	if tower.level>0 or tower.target>=0 or tower.editing:
		tower.paint(self,s,y0)
		return
	y0 -= roundf(camera_y)
	var focus := 3105 if second() else 308
	draw_set_transform(Vector2(s.x*0.5-focus,8),0,Vector2(0.75,0.75)) if panel else draw_set_transform(Vector2(-roundf(scroll),y0))
	view_start = (focus-s.x/2)/0.75 if panel else scroll
	view_end = view_start+s.x/(0.75 if panel else 1.0)
	if section and not panel: gallery.welders(self)
	gantry()
	for gate in GATES:
		if onscreen(gate.x-30,gate.x+SPAN+30):
			if section and not panel:
				draw_set_transform(Vector2(-roundf(scroll),y0+deck(gate.x)))
			if shuttle(gate):
				carriage_art(gate)
			else:
				bridge_art(gate)
	if section and not panel:
		draw_set_transform(Vector2(-roundf(scroll),y0))
		if onscreen(1590,1800):
			shaft_art()
	mist(266,240)
	mist(552,240)
	mist(1002,264)
	mist(1452,261)
	if onscreen(80,600):
		machine()
	if passed:
		for i in range(600,1800+extra,120):
			box(i,52+deck(i),52,5,"74ffe3")
	if not section and onscreen(1460+extra,1890+extra) and not panel:
		draw_set_transform(Vector2(extra-roundf(scroll),y0))
		exit_art()
		draw_set_transform(Vector2(-roundf(scroll),y0))
	for r in terrain.live:
		if section and (r.position.x==1600 or r.position.x>=tower.X):
			continue
		if not onscreen(r.position.x-46,r.end.x+46):
			continue
		var x = r.position.x
		var y = r.position.y
		box(x,y,r.size.x,r.size.y,"071729")
		if r.size.y>20:
			steel(r)
		for i in range(int(x),int(r.end.x)-15,30):
			if not onscreen(i-3,i+32):
				continue
			alloy(i,y,mini(30,int(r.end.x)-i),14)
		box(x,y,r.size.x,2,"c0ffff")
		for i in range(int(x)+12,int(r.end.x)-28,88):
			if not onscreen(i-35,i+55):
				continue
			lamp(i,y+10,18,"ff9028" if i%3==0 else "27e1ff")
	if section:
		line_art()
		if not panel: freight.paint(self)
		if not panel and onscreen(7700,11760):
			works.paint(self)
	for i in marks.size():
		if section and not panel:
			draw_set_transform(Vector2(-roundf(scroll),y0+deck(marks[i])))
		milestone(marks[i],i+1)
	if section and not panel:
		draw_set_transform(Vector2(-roundf(scroll),y0))
	if section and not panel and onscreen(5660,6296):
		plate(Rect2(5702,-89,173,29),INK,MINT)
		centered(5702,-69,173,"↑  ОБХОД    →  ПЛАТФОРМА",11,ICE)
		for slab in PLAN.UPPER:
			var a:Vector2 = slab.position+Vector2(18,-17+sin(elapsed*3)*2)
			draw_polyline(PackedVector2Array([a+Vector2(-6,4),a+Vector2(0,-2),a+Vector2(6,4)]),Color(MINT),2)
	if section and not panel and view_end>tower.X:
		tower.structure(self,s,y0+roundf(camera_y))
		draw_set_transform(Vector2(-roundf(scroll),y0))
	if section and not panel:
		gallery.paint(self)
		combat.paint(self)
		works.volley.draw(self,scroll,242)
	if cooldown<0.24:
		shadows()
	particles()
	if elapsed-switch_time<1.65:
		draw_set_transform(Vector2(-roundf(scroll),y0))
		discharge(switch_point,elapsed-switch_time,MINT)
	if panel:
		draw_set_transform(bot.position*0.75+Vector2(s.x*0.5-focus,8),0,Vector2(face*0.75,0.75))
	else:
		draw_set_transform(bot.position.round()-Vector2(roundf(scroll),-y0),0,Vector2(face,1))
	if cooldown<0.24:
		avatar()
		rim_light()
	draw_set_transform(Vector2.ZERO)
	if not won and not stopped:
		hud(s,y0)
		if can_fire(): combat.hud(self)
		if tower.level==0: tower.prompt(self,s)
	if stopped and not won:
		selection(s)
	elif won:
		result_hud(s)

var GATES = [Vector2(686,3),Vector2(1140,7)]
const SPAN = 232
var bridges := []
var checkpoint := 593.0
var falls := 0
var fx := true
var land := 0.0

func gate_phase(gate:Vector2) -> float:
	return fposmod(music.cursor+music.phase-gate.y,8.0) if music.cursor>=0 else 4.0

func update_bridges():
	for i in GATES.size():
		if absf(GATES[i].x-bot.position.x)>1000: continue
		if shuttle(GATES[i]):
			var body: StaticBody2D = bridges[i]
			var x := carriage(GATES[i])
			if bot.is_on_floor() and absf(bot.position.y-body.position.y+23)<1 and absf(bot.position.x-body.position.x)<60 and bot.position.x>GATES[i].x and bot.position.x<GATES[i].x+SPAN:
				bot.position.x += x-body.position.x
			body.position.x = x
			continue
		var opened := gate_phase(GATES[i])<3
		bridges[i].collision_layer = 0 if opened else 1

func halo(pos:Vector2, radius:float, tint:Color):
	if not fx:
		return
	tint.a = 0.065
	for j in 6:
		draw_circle(pos,radius*(1.0-j*0.15),tint)

func beam(x,y,w,h,shade):
	box(x,y,w,h,"03101e")
	box(x+2,y+2,w-4,h-4,shade)
	box(x+3,y+2,w-6,2,"5189a0")
	box(x+4,y+h-5,w-8,3,"102337")
	for edge in [x+4,x+w-7]:
		box(edge,y+4,3,3,"92bacc")

func glow(x,y,r,c):
	if fx:
		draw_texture_rect(light,Rect2(x-r,y-r,r*2,r*2),false,Color(c))

func lamp(x,y,w,c):
	box(x-2,y-2,w+4,8,"030c19")
	box(x,y,w,4,c)
	box(x+1,y+1,w-2,2,"fffbd4")
	glow(x+w/2,y+2,w*1.7,c)

func alloy(x,y,w,h):
	box(x-1,y-1,w+2,h+2,"030817")
	box(x,y,w,h,"152742")
	box(x+1,y+1,w-2,h-4,"345477")
	box(x+2,y+1,w-4,1,"8caeca")
	box(x+2,y+3,w-4,2,"456b8a")
	box(x+2,y+h-5,w-4,2,"203153")
	for k in range(4,int(w)-4,6):
		var n := (int(x)+k*17)%19
		box(x+k,y+3,2+(n%4),h-6,"a1dcff18" if n%2 else "00081e32")
		box(x+k,y+2+n%(int(h)-5),2,1,"82b2c688")
	patina(x,y,w,h)
	for u in [x+3,x+w-6]:
		for v in [y+3,y+h-6]:
			box(u,v,3,3,"081329")
			box(u,v,2,1,"b0d0e9")

var chrome_tiles := {}
const CHROME_TONES = ["060b1e","26415e","597893","253855","4d6c90","a1d9e3","e2ffff","8aaaaf","657894","394563","162038","593f40","f09043","0d1d32"]

func chrome(x,y,w,h):
	var width := int(w)
	if width>0 and width==w and width<=128:
		if not chrome_tiles.has(width):
			var img := Image.create(width,1,false,Image.FORMAT_RGBA8)
			for i in 14:
				img.fill_rect(Rect2i(floori(i*w/14.0),0,ceili(w/14.0),1),Color(CHROME_TONES[i]))
			chrome_tiles[width] = ImageTexture.create_from_image(img)
		draw_texture_rect(chrome_tiles[width],Rect2(x,y,w,h),false)
	else:
		for i in 14:
			box(x+floori(i*w/14.0),y,ceili(w/14.0),h,CHROME_TONES[i])
	patina(x,y,w,h,0.55)
	if fx:
		var shine: float = y+h*(0.32+0.29*sin(2.4*elapsed+x*0.04))
		draw_texture_rect(light,Rect2(x-w/2,shine-22,w*2,44),false,Color("b1ecff6c"))
	box(x,y,w,6,"020b21a0")
	box(x,y+h-5,w,5,"090a26aa")

const METAL = preload("res://foundry.png")

func patina(x,y,w,h,opacity=1.0):
	draw_texture_rect_region(METAL,Rect2(x,y,w,h),Rect2(posmod(int(x),maxi(1,256-int(w))),256+posmod(int(y),maxi(1,256-int(h))),w,h),Color(1,1,1,opacity))

func rim_light():
	if not fx:
		return
	var travel := 113.0+117*extension
	var lamp_pos := Vector2(410,travel+28)
	var warm := clampf(1.0-bot.position.distance_to(lamp_pos)/192.0,0,1)
	var cyan := clampf(1.0-absf(bot.position.x-160)/100,0,1)
	if warm>0 or cyan>0:
		var tint := Color("44fffc").lerp(Color("ff9c36"),warm/maxf(0.01,warm+cyan))
		tint.a = 0.19*(warm+cyan)
		draw_texture_rect(light,Rect2(-27,-41,60,60),false,tint)

func shaft(x,y,dx,length,span,tint):
	for n in 5:
		var left := Vector2(x+n*4,y)
		var right := left+Vector2(span-n*3,0)
		draw_colored_polygon(PackedVector2Array([left,right,right+Vector2(dx+35,length),left+Vector2(dx,length)]),tint)

func gantry():
	for x in ([0,566,947,1390,1755] if not section else [0,566,1390+extra]):
		if not onscreen(x-5,x+96):
			continue
		var y := 262 if x!=1755+extra else 216
		var length := 52 if x==0 else 89
		for i in [0,length/2,length]:
			box(x+i-1,y-31,5,31,"071229")
			box(x+i,y-29,2,28,"d48336")
			box(x+i,y-29,1,22,"ffcf73")
			box(x+i-2,y-7,7,7,"16385c")
		for h in [16,31]:
			box(x-1,y-h-1,length+4,5,"071229")
			box(x,y-h,length+2,2,"ee9337")
			box(x,y-h,length+2,1,"fff0a5")
	for x in [2,637,1078,1417,1818]:
		if section and x>1600:
			continue
		if not onscreen(x-50,x+80):
			continue
		box(x-3,0,42,110,"081122")
		chrome(x,0,36,101)
		for y in [35,78]:
			alloy(x-4,y,44,17)
		lamp(x+8,95,20,"ff8f2d")
		if fx:
			shaft(x+6,100,-36,160,20,Color("ffbb5507"))
	for j in GATES.size()+1:
		var x := 694+j*449 if not section else int(GATES[j].x)+8 if j<GATES.size() else 1592+extra
		if not onscreen(x-60,x+235):
			continue
		if section and deck(x)<0:
			continue
		draw_polyline(PackedVector2Array([Vector2(x-54,0),Vector2(x-54,66),Vector2(x-26,92),Vector2(x+194,92),Vector2(x+228,58),Vector2(x+228,0)]),Color("031020"),12)
		for i in 6:
			box(x+i*32,89,29,2,"43627b")
		if passed:
			lamp(x+59,93,42,"60ffde")

func shadows():
	if not fx:
		return
	var d := 0.2+0.8*extension
	for n in 4:
		var x := 283+n*8
		draw_rect(Rect2(x,262,254-16*n,28*d),Color(0,0.015,0.05,0.13*d))
	for i in 10:
		var x := LEFT+6+i*24
		var pulse := maxf(0,1-music.phase*4) if music.hit(music.cursor) else 0.0
		var ink := Color(1,0.39+0.27*pulse,0.09,0.16+d*0.49)
		draw_texture_rect(light,Rect2(x-9,248,34,32+19*d),false,ink)
		draw_rect(Rect2(x,262,13,2),ink)
	var floor_y := 262.0+deck(bot.position.x)
	for r in terrain.live:
		if bot.position.x>=r.position.x and bot.position.x<=r.end.x and bot.position.y+13<=r.position.y:
			floor_y = minf(floor_y,r.position.y)
	var height := maxf(0,floor_y-bot.position.y-15)
	var stretch := clampf((bot.position.x-410)/110,-1,1)*height*0.18
	var shadow := Color(0.0,0.02,0.06,0.94-height*0.006)
	draw_texture_rect(light,Rect2(bot.position.x-23+stretch,floor_y-5,46,12),false,shadow)

func skyline(s,y0):
	var w := 824.0
	var offset := roundf(scroll*0.27)
	draw_set_transform(Vector2(-offset,y0))
	for i in range(floori(offset/w),ceili((s.x+offset)/w)):
		draw_texture_rect(hall,Rect2(i*w+(w if i%2 else 0),-26,-w if i%2 else w,412),false)
	box(0,-26,s.x+offset,420,Color("04112749").lerp(Color("37185466"),clampf(-camera_y/208,0,1)))
	if fx:
		for i in 3:
			shaft(185+i*370,0,64+sin(elapsed*0.36)*9,265,50,Color("3efff908"))
	if section and tower.level<0 and not panel: gallery.background(self,s,y0)
	var drift := roundf(scroll*0.59)
	for j in range(maxi(0,floori((drift-214)/690)),ceili((drift+s.x+132)/690)):
		var hub := Vector2(82+690*j-drift,151+y0)
		if section and j%2==1: continue
		if hub.x>s.x+132 or hub.x< -132:
			continue
		draw_set_transform(hub)
		draw_texture_rect_region(METAL,Rect2(-128,-128,256,256),Rect2(0,0,256,256))
		var angle := elapsed*0.45
		draw_set_transform(hub,angle)
		draw_texture_rect_region(METAL,Rect2(-128,-128,256,256),Rect2(256,0,256,256))
		draw_set_transform(hub)
		glow(0,0,96,"1afff530")
		if fx:
			for n in 5:
				var p := Vector2.RIGHT.rotated((n-0.05)*TAU/5)*102
				glow(p.x,p.y,25,"ff8c2c9f")
			for n in 10:
				var a := angle+n*TAU/10
				draw_arc(Vector2.ZERO,90,a,a+0.19,7,Color(0.42,1,1,0.13+0.11*cos(a)),1)
	draw_set_transform(Vector2(-drift,y0))
	for i in 3:
		draw_arc(Vector2(282,-108-i*9),164,0.3,2.77,42,Color("020919"),3+i)
	if fx:
		for i in 60:
			var pos := Vector2(fmod(i*129+elapsed*8,s.x),fposmod(i*73-elapsed*15,285))
			draw_rect(Rect2(pos+Vector2(drift,0),Vector2(2,2)),Color("afffff86"))

func machine():
	var power := "47ffdc" if active else "ff951b"
	box(160,253,132,7,"030b15")
	box(160,255,132,3,power)
	for i in 4:
		var x := 192+i*29
		box(x,252,4,9,"172944")
		glow(x+12,255,18,"ff981d66")
	alloy(140,240,40,22)
	alloy(138,218,44,25)
	box(141,220,37,19,"05112b")
	box(143,221,33,16,"0a3846")
	for i in 7:
		var h := 4+roundi(6*absf(sin(i+elapsed*2)))
		box(145+i*4,235-h,3,h,"54fef7")
	lamp(149,246,16,power)
	glow(160,230,33,"08ffff60")
	if not panel and not active:
		var yy := 205+roundi(3*sin(elapsed*4))
		draw_polyline(PackedVector2Array([Vector2(153,yy),Vector2(160,yy+6),Vector2(167,yy)]),Color("ffb52e"),3)
	var py := 113+roundi(117*extension)
	for side in [-1,1]:
		var u: int = 410+side*94
		var pipe := PackedVector2Array([Vector2(u,20),Vector2(u+side*35,50),Vector2(u+side*35,py-42),Vector2(u,py-16)])
		draw_polyline(pipe,Color("051120"),9)
		draw_polyline(pipe,Color("3b5c78"),3)
		draw_polyline(pipe,Color("71503b"),1)
		for h in [59,py-51]:
			box(u+side*35-5,h,10,5,"142332")
			box(u+side*35-5,h,10,1,"ffad51")
	for x in [316,410,504]:
		var w := 54 if x==410 else 21
		chrome(x-w/2,50,w,py-50)
		alloy(x-w/2-9,0,w+18,75)
		alloy(x-w/2-4,70,w+8,15)
		alloy(x-w/2-5,py-27,w+10,19)
		for y in [42,58]:
			alloy(x-w/2-12,y,w+24,14)
		box(x-5,8,10,27,"0a0b14")
		for i in 3:
			box(x-3,10+i*8,6,6,power)
		lamp(x-8,80,16,power)
		lamp(x-8,py-15,16,power)
		for k in range(88,py-27,27):
			box(x-w/2,k,w,1,"02142875")
		if x!=410:
			mist(x+(-19 if x<410 else 19),py-19)
	for i in 4:
		alloy(LEFT+i*61,py-10,61,23)
	var warn := music.hit(music.cursor+1) and music.phase>0.42
	var impact := 1.0-smoothstep(0,0.42,music.phase) if music.hit(music.cursor) else 0.0
	press_face(410,py+28,244,"ff5728" if warn else "ffbb32",warn,impact)
	if music.hit(music.cursor) and music.phase<0.7 and fx:
		for i in 22:
			var t := music.phase*0.375
			var a := Vector2(LEFT+i*11,257)
			var v := Vector2(sin(i*57)*140,-85-i%6*28)
			var p := a+v*t+Vector2(0,650*t*t)
			if p.y<260:
				draw_line(p,p+(v+Vector2(0,1300*t))*0.021,Color("ffdf73"),1.4)
				glow(p.x,p.y,7,"ff7a0cb0")
		glow(410,256,105,"ff9e38ae")


func mist(x,y):
	if not fx or not onscreen(x-55,x+55):
		return
	for i in 12:
		var age := fmod(i/12.0+elapsed*0.47,1.0)
		var p := Vector2(x+sin(i*31+age*4)*age*23,y-age*62)
		var radius := 7+age*20
		draw_texture_rect_region(METAL,Rect2(p-Vector2.ONE*radius,Vector2.ONE*radius*2),Rect2(256,256,256,256),Color(0.92,1,1,(0.53+extension*0.15)*(1-age)))

func bridge_art(gate:Vector2):
	var t := gate_phase(gate)
	var x := gate.x
	var warning := t>=6.8
	var angle := 1.44*(smoothstep(0,0.38,t)-smoothstep(2.62,3,t))
	var shade := "ff6335" if warning else ("ffb844" if t<3 else "75ffed")
	box(x,262,SPAN,160,"030c1a")
	for i in 7:
		box(x+10+32*i,287,8,90,"0b283d")
		box(x+12+32*i,293,2,61,"226883")
	for side in [1,-1]:
		var origin := Vector2(x if side==1 else x+SPAN,262)
		var dir := Vector2(side*cos(angle),sin(angle))
		var end := origin+dir*(SPAN*0.5)
		draw_line(origin+Vector2(0,10),end+Vector2(0,10),Color("183951"),18)
		draw_line(origin,end,Color(shade),4)
		for k in 7:
			var pin := origin+dir*(k*15+7)
			draw_line(pin+Vector2(0,14),pin+Vector2(side*6,5),Color("bf8234"),5)
		draw_circle(origin,10,Color("051323"))
		draw_circle(origin,7,Color("42728a"))
		draw_circle(origin,3,Color(shade))
		halo(origin,27,Color(shade))
	if warning:
		for k in 5:
			var v := x+54+k*31
			draw_polyline(PackedVector2Array([Vector2(v-6,235),Vector2(v,242),Vector2(v+6,235)]),Color("ffb857"),3)
	if passed and bot.position.x>=x-150 and bot.position.x<x+SPAN:
		box(x+21,161,190,38,"021526e8")
		label(x+33,178,"ЛЮК   /   "+("ОТКРОЕТСЯ" if warning else ("ОТКРЫТ" if t<3 else "ЗАКРЫТ")),13)
		box(x+33,187,166,4,"334760")
		box(x+33,187,166*(1-t/3 if t<3 else (8-t)/5),4,shade)

func steel(r:Rect2):
	var x := r.position.x
	var y := r.position.y
	for i in range(int(x),int(r.end.x)-58,60):
		if not onscreen(i-12,i+70):
			continue
		for flip in [0,1]:
			var a := Vector2(i+flip*58,y+19)
			var b := Vector2(i+58-flip*58,y+71)
			draw_line(a,b,Color("183047"),7)
			draw_line(a,b,Color("315471"),2)
		patina(i,y+22,58,50,0.65)
		for h in [29,49,65]:
			box(i+2,y+h,6,3,"275675")
		beam(i,y+17,12,74,"23405a")
		beam(i,y+78,60,13,"142f44")
		alloy(i-2,y+18,16,14)
		for j in 5:
			box(i+16+j*7,y+76,5,2,"345780")
		box(i+16,y+17,24,2,"238192")
		if fx:
			halo(Vector2(i+26,y+19),22,Color("00bbdf"))

const ATLAS = preload("res://robots.png")
const NAMES = ["Мастер","Искра","Клёпка"]
var model := 0

var idle_time := 0.0
var run_pixels := 0.0
var braking := 0.0
var takeoff := 0.0
var strike_pos := Vector2.ZERO
var failure_length := 0.0
var fall_out := false
var dust_origin := Vector2.ZERO
var dust := 0.0
var dust_dir := 0
var dust_force := 0.0

func failure(is_fall:bool):
	works.arrow_strike = false
	strike_pos = bot.position
	fall_out = is_fall
	failure_length = 0.8 if is_fall else 0.75
	cooldown = failure_length
	idle_time = 0
	run_pixels = 0
	braking = 0
	land = 0
	dust = 0
	takeoff = 0

func puff(direction:int, strength:float):
	dust = 0.24
	dust_origin = bot.position+Vector2(0,14)
	dust_dir = direction
	dust_force = strength

func near_danger() -> bool:
	if not active or music.cursor<0 or panel or cooldown>0:
		return false
	var x := bot.position.x
	if not passed and x>LEFT-74 and x<RIGHT+10:
		return music.hit(music.cursor+1) and music.phase>0.15
	for gate in GATES:
		if not shuttle(gate) and x>gate.x-75 and x<gate.x+SPAN+20 and gate_phase(gate)>=6.8:
			return true
	return false

func pose() -> int:
	if cooldown>0:
		return 30 if cooldown>0.095 else 15
	if panel:
		return 25+int(elapsed*4)%3
	if bot.position.y>268:
		return 28+int(elapsed*12)%2
	if not bot.is_on_floor():
		if absf(bot.velocity.y)<78:
			return 21
		if bot.velocity.y<0:
			return 12
		return 22 if bot.velocity.y>275 else 13
	if land>0:
		if land>0.115:
			return 23
		return 14 if land>0.065 else 24
	if near_danger():
		return 18
	if braking>0.04:
		return 19
	if absf(bot.velocity.x)>3:
		if takeoff>0:
			return 20
		return 4+int(run_pixels/10.0)%8
	var t := fmod(idle_time,7.8)
	if t>1.75 and t<2.24:
		return 16
	if t>=2.24 and t<2.74:
		return 17
	if t>4.4 and t<5.4:
		return [25,26,27,26,25][mini(4,int((t-4.4)*5))]
	if fmod(t,3.8)>3.66:
		return 3
	return [0,1,2,1][int(t*4)%4]

func particles():
	if fx and dust>0:
		var t := 0.24-dust
		for i in 10:
			var side := dust_dir if dust_dir!=0 else (1 if i%2 else -1)
			var pos := dust_origin+Vector2(side*(4+t*(44+9*i)),-sin(t*12.7)*(3+i%5)*dust_force)
			var radius := 3+t*18
			draw_texture_rect_region(METAL,Rect2(pos-Vector2.ONE*radius,Vector2.ONE*radius*2),Rect2(256,256,256,256),Color(0.7,0.96,1,dust*3))
	if cooldown<=0:
		return
	var t := failure_length-cooldown
	if t<0.44:
		if fall_out or strike_pos.x>=7700:
			for i in 7:
				var pos := strike_pos+Vector2(sin(i*12)*t*81,300*t*t-80*t-i*5)
				draw_rect(Rect2(pos,Vector2(3,5)),Color(0.14,0.9,1,1-t*2))
			var lost := strike_pos+Vector2(0,180*t+450*t*t)
			draw_texture_rect_region(ATLAS,Rect2(lost-Vector2(40,37),Vector2(64,56)),Rect2(64*29,56*model,64,56))
		else:
			if t<0.115:
				var h := maxf(5,43-t*390)
				draw_texture_rect_region(ATLAS,Rect2(strike_pos.x-40,262-h,64,h),Rect2(64*31,56*model,64,56))
			for i in 16:
				var p := Vector2(strike_pos.x,256)+Vector2((i-7.5)*22*t,-(65+23*(i%6))*t+415*t*t)
				if p.y<262:
					draw_rect(Rect2(p,Vector2(3+i%3,3)),Color("ffb638" if i%2 else "c3edff"))
					glow(p.x,p.y,8,"ff941cb0")
	if cooldown<0.36:
		var r := cooldown*88
		for i in 10:
			var spot := bot.position+Vector2.RIGHT.rotated(TAU*i/10+cooldown*6)*r
			box(spot.x,spot.y,2,3,"6dffff")
		glow(bot.position.x,bot.position.y,38,"76fffda8")

func avatar():
	var frame := pose()
	if bot.is_on_floor():
		box(-13,14,26,2,"020919ac")
	var source := Rect2(64*frame,56*model,64,56)
	var warmth := clampf(1.0-bot.position.distance_to(Vector2(410,141+117*extension))/185,0,1)
	var tint := Color("d3f6ff").lerp(Color("ffcb96"),warmth) if fx else Color.WHITE
	if fx:
		draw_texture_rect_region(ATLAS,Rect2(-41,-38,64,56),source,Color("51dfff99") if warmth<0.42 else Color("ff9b53cc"))
		if bot.is_on_floor():
			draw_texture_rect_region(ATLAS,Rect2(-40,16,64,-13),source,Color(0.55,0.83,1,0.21))
	draw_texture_rect_region(ATLAS,Rect2(-40,-37,64,56),source,tint)
	if frame==18:
		box(-2,-36,3,7,"ffb43d")
		box(-2,-27,3,2,"ffeb96")
		glow(6,-13,13,"ff8d2489")
	elif frame!=3:
		glow(6,-13,9,"21efff42")

func card(i:int) -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x/2-270+i*184,s.y/2-108,172,145)

func choose(i:int):
	model = i
	var cfg := ConfigFile.new()
	cfg.set_value("visual","robot",i)
	cfg.save("user://robot.cfg")
	queue_redraw()

func centered(x,y,width,msg,size,tint):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_CENTER,width,size,Color(tint))

const ICE = "a0f7ff"
const MINT = "41ffda"
const GOLD = "ffb82e"
const INK = "021728"

func plate(r:Rect2,bg,edge,cut=6):
	var a := r.position
	var b := r.end
	var points := PackedVector2Array([a+Vector2(cut,0),Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut),a+Vector2(0,cut),a+Vector2(cut,0)])
	draw_colored_polygon(points,Color(bg))
	draw_polyline(points,Color(edge),1.2,true)
	draw_line(a+Vector2(cut+1,2),Vector2(b.x-cut-1,a.y+2),Color("ffffff2a"),1)
	draw_line(Vector2(a.x+cut,b.y-2),b-Vector2(cut,2),Color("00112744"),2)

func slash(x,y,n):
	for i in n:
		draw_line(Vector2(x+i*5,y+8),Vector2(x+6+i*5,y),Color("378091"),1)

func marker(x,y):
	glow(x,y,15,"ff9c32aa")
	draw_colored_polygon(PackedVector2Array([Vector2(x-6,y),Vector2(x+6,y),Vector2(x,y+7)]),Color(GOLD))

func tick_icon(p,shade):
	draw_polyline(PackedVector2Array([p+Vector2(-5,0),p+Vector2(-1,4),p+Vector2(6,-4)]),Color(shade),2,true)

func hud(s,y0):
	var cx := roundi(s.x/2)
	for k in 12:
		draw_rect(Rect2(0,k*4,s.x,4),Color(0.005,0.038,0.082,0.96-k*0.077))
	if section and not panel and not tower.editing:
		preload("res://workshop_map.gd").mini(self)
	else:
		plate(Rect2(inset,9,30,24),"042534ef",ICE,4)
		for i in 3:
			box(inset+6+i*8,15,3,4,MINT)
		box(inset+8,23,14,2,MINT)
		label(inset+39,19,"РЕМЦЕХ",12)
		draw_string(ThemeDB.fallback_font,Vector2(inset+39,33),zone(),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(GOLD))
		if not fx:
			label(inset+90,33,"ЭКО",10)
	var mask:int = draft if panel else (duo if second() or (bot.position.x>=11540 and bot.position.x<11730) else active)
	for i in 8:
		var x := cx-99+i*25
		var chosen := (mask & (1<<i))!=0
		var current := music.cursor>=0 and music.cursor%8==i and (not panel or preview or pending)
		plate(Rect2(x,10,21,21),MINT if chosen else "031b2cda","daffff" if chosen else "6daaba",3)
		centered(x,25,21,str(i+1),12,INK if chosen else ICE)
		if current:
			marker(x+10.5,2)
			box(x,34,21,2,"51472a")
			box(x,34,21*music.phase,2,GOLD)
	if second() and not music.diagnostics and not panel and duo:
		plate(Rect2(cx-123,39,246,23),"031827ef","54849a")
		centered(cx-123,55,246,"Пресс 02 повторяет 01 через 2 доли",12,ICE)
	var pause_pos:Vector2 = controls()[3]
	plate(Rect2(pause_pos-Vector2(16,16),Vector2(32,32)),"032132ee",ICE,5)
	for dx in [-5,2]:
		box(pause_pos.x+dx,pause_pos.y-7,3,14,ICE)
	if music.diagnostics and not panel:
		centered(cx-135,85,270,"%d FPS   ·   %s" % [Engine.get_frames_per_second(),time_label(play_time)],12,MINT)
		plate(Rect2(cx-164,43,328,25),"021424ed","2a6a81")
		centered(cx-164,60,328,"Цикл %d    Вывод %d мс    Опозд. %d мс    Пропуск %d" % [music.cursor/8+1,music.latency*1000,music.max_late*1000,music.skipped],11,ICE)
	if panel:
		editor_hud(s)
	else:
		pads(y0)
		if not passed and cooldown<=0 and not music.diagnostics and bot.position.x<LEFT:
			var msg := ""
			if active:
				msg = "Беги после последнего удара" if active==7 else "Дождись длинной паузы"
			elif bot.position.x>230:
				msg = "←  Вернись к пульту"
			elif idle_time>2:
				msg = "Нажми «Пульт» и задай ритм"
			if msg!="":
				plate(Rect2(cx-125,49,250,26),"031725ed","266473")
				centered(cx-125,67,250,msg,13,ICE)
	if cooldown>0:
		plate(Rect2(cx-163,80,326,38),"071928f5",GOLD)
		centered(cx-163,104,326,"Стрелы летят в ритм • прыгай" if works.arrow_strike else works.advice(strike_pos.x) if strike_pos.x>=7700 else "Дождись платформы у края" if fall_out and (absf(strike_pos.x-2556)<120 or absf(strike_pos.x-6016)<120) else "Люк открылся! Дождись закрытия" if fall_out else "Пресс! Сдвинь удары ближе друг к другу",13,"ffe8b5")

func editor_hud(s:Vector2):
	var targets = buttons()
	var count = count_bits(draft)
	var ready_to_play := count==required_hits() and not pending
	var x := s.x/2-268
	var y := s.y-152
	box(0,y+3,s.x,150,"020e1bf8")
	plate(Rect2(x-8,y+1,552,148),"031825fc","33899e",10)
	slash(x+5,y+14,4)
	plate(targets[12].grow(-3),"0b3747",MINT)
	centered(x,y+24,126,"4 доли  ⇄" if four else "8 долей  ⇄",14,MINT)
	var status = hint if hint else ("Прослушивание" if preview else ("Оставь паузу для прохода" if count==required_hits() else ("Выбери две доли" if four else "Выбери три доли")))
	draw_string(ThemeDB.fallback_font,Vector2(x+144,y+22),status,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(GOLD))
	box(x+127,y+15,5,5,GOLD)
	centered(x+420,y+23,58,str(count)+" / "+str(required_hits()),15,MINT if count==required_hits() else ICE)
	box(x+4,y+33,481,1,"245063")
	var close:Vector2 = targets[11].get_center()
	plate(Rect2(close-Vector2(13,13),Vector2(26,26)),INK,"45738a" if pending else ICE,4)
	for d in [-1,1]:
		draw_line(close+Vector2(-6,-6*d),close+Vector2(6,6*d),Color(ICE),2,true)
	for i in (4 if four else 8):
		var r:Rect2 = targets[i]
		var step := i*2 if four else i
		var on := (draft & (1<<step))!=0
		if on:
			glow(r.get_center().x,r.get_center().y,46,"06ffcd5c")
		plate(r.grow(-2),MINT if on else "052236","bafff0" if on else "408b9c")
		if on:
			plate(r.grow(-5),"38f5ce","22d6bd",4)
			box(r.position.x+12,r.end.y-8,r.size.x-24,2,"069c94")
		centered(r.position.x,r.position.y+32,r.size.x,str(i+1),21,INK if on else "b8e3ee")
		if preview and music.cursor%8 in [step,step+int(four)]:
			marker(r.get_center().x,r.position.y-6)
	for i in 3:
		var r:Rect2 = targets[i+8]
		var hot:bool = i==2 and ready_to_play
		var enabled:bool = not pending and (count>0 if i==0 else ready_to_play)
		var col = INK if hot else (ICE if enabled else "638292")
		var p := r.get_center()
		plate(r.grow(-3),GOLD if hot else "062638","ffe5a0" if hot else ("73e4e6" if enabled else "305365"))
		var icon := p-Vector2(51,0)
		if i==0:
			draw_rect(Rect2(icon.x-5,p.y-4,10,11),Color(col),false,1.6)
			draw_line(icon+Vector2(-7,-6),icon+Vector2(7,-6),Color(col),2)
			draw_line(icon+Vector2(-2,-8),icon+Vector2(2,-8),Color(col),2)
		elif i==1 and not preview:
			draw_arc(icon,7,PI,TAU,12,Color(col),2,true)
			for side in [-1,1]:
				box(icon.x+side*6-1,p.y,3,6,col)
		elif i==1:
			box(icon.x-5,p.y-5,10,10,col)
		else:
			draw_colored_polygon(PackedVector2Array([icon+Vector2(-4,-7),icon+Vector2(7,0),icon+Vector2(-4,7)]),Color(col))
		centered(r.position.x+14,p.y+5,r.size.x-14,["Очистить","Стоп" if preview else "Слушать","Запустить" if not pending else "Запуск…"][i],15,col)
	slash(x+4,y+123,4)
	slash(x+509,y+123,4)

func pads(y0):
	var keys = controls()
	for i in 3:
		var p:Vector2 = keys[i]
		var pressed := held.values().has(i)
		var fill = "117578ec" if pressed else "03182ad0"
		if i<2:
			plate(Rect2(p-Vector2(35,25),Vector2(70,50)),fill,MINT if pressed else "79cbd5",10)
		else:
			draw_circle(p,37,Color(fill))
			draw_arc(p,37,0,TAU,48,Color(MINT if pressed else ICE),1.6,true)
			draw_arc(p,33,PI*1.1,PI*1.9,24,Color("53bac4"),1,true)
		var down := i==2 and ((freight.index>=0 and freight.origin(freight.index,freight.direction)==54) or descending or (tower.target>=0 and tower.target<tower.level))
		var v:Vector2 = [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN if down else Vector2.UP][i]
		draw_polyline(PackedVector2Array([p-v*6+v.orthogonal()*11,p+v*6,p-v*6-v.orthogonal()*11]),Color("deffff"),3,true)
		if i==2:
			draw_line(p+Vector2(-11,-13*v.y),p+Vector2(11,-13*v.y),Color(ICE),2)
	if near_console():
		var p:Vector2 = keys[2]-Vector2(101,0)
		glow(p.x,p.y,49,"16ffcf51")
		draw_circle(p,32,Color("073846ef"))
		draw_arc(p,32,0,TAU,48,Color(MINT),1.8,true)
		for j in 3:
			box(p.x-10+j*9,p.y-15,2,14,ICE)
			box(p.x-12+j*9,p.y-13+j%2*6,6,4,MINT)
		centered(p.x-30,p.y+16,60,"Пульт",12,"ddffff")
		if not OS.has_feature("mobile") and not DisplayServer.is_touchscreen_available():
			plate(Rect2(console_x()-scroll-14,173+y0,28,21),INK,ICE,4)
			centered(console_x()-scroll-14,188+y0,28,"E",12,ICE)

func pause_action(i:int)->Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x/2-270+(i%3)*184,s.y/2+(99 if i<3 else 45),172,46)

func selection(s:Vector2):
	box(0,0,s.x,s.y,"010d1be8")
	var x := s.x/2-270
	var y := s.y/2-153
	if mixer:
		mixer_hud(x,y)
		return
	if confirming_restart:
		centered(x,y+89,540,"Начать мир заново?",23,GOLD)
		centered(x,y+133,540,"Сбросится только прогресс текущего мира.",15,ICE)
		for j in [3,5]:
			var button := pause_action(j)
			plate(button,INK,GOLD if j==5 else ICE)
			centered(button.position.x,button.position.y+28,172,"Отмена" if j==3 else "Начать заново",15,ICE)
		return
	for j in [3,4,5]:
		var button := pause_action(j)
		plate(button,"092838",MINT if j==5 else "519fae")
		centered(button.position.x,button.position.y+28,172,["Карта мира","Мир заново","Главное меню"][j-3],14,MINT if j==5 else ICE)
	centered(x,y+320,540,frame_report(),12,ICE)
	slash(x,y+12,4)
	label(x+33,y+22,"П А У З А",17)
	centered(x+168,y+22,205,"ВЫБОР РОБОТА",13,ICE)
	draw_string(ThemeDB.fallback_font,Vector2(x+402,y+21),"0.26.2   ·   "+BUILD,HORIZONTAL_ALIGNMENT_RIGHT,138,11,Color("79afbb"))
	box(x,y+34,540,1,"376078")
	for i in 3:
		var r := card(i)
		var a := r.position
		var selected := model==i
		plate(r,"07323e" if selected else "061d2f",MINT if selected else "326379",10)
		for n in 8:
			box(a.x+12+n*21,a.y+31,1,78,"71e9ee0d")
		for n in 6:
			box(a.x+8,a.y+31+n*15,156,1,"71e9ee0d")
		centered(a.x,a.y+23,172,"0"+str(i+1)+"   /   "+NAMES[i].to_upper(),13,MINT if selected else ICE)
		glow(a.x+88,a.y+70,54,"06cdb933")
		draw_texture_rect_region(ATLAS,Rect2(a.x+28,a.y+21,116,101),Rect2(0,56*i,64,56))
		box(a.x+14,a.y+113,144,1,MINT if selected else "295872")
		if selected:
			tick_icon(a+Vector2(39,128),MINT)
		centered(a.x+(12 if selected else 0),a.y+133,172,"Выбран" if selected else "Выбрать",13,MINT if selected else ICE)
	for i in 3:
		var r := pause_action(i)
		plate(r,GOLD if i==2 else "092838","ffe7a7" if i==2 else "519fae")
		centered(r.position.x,r.position.y+28,r.size.x,["Свет  ·  "+("Вкл" if fx else "Эко"),"Звук и ритм","Продолжить"][i],14,INK if i==2 else ICE)

var view_start := 0.0
var view_end := 640.0
var play_time := 0.0
var best_time := 0.0
var record_path := "user://workshop.cfg"
var new_record := false
var finished_at := 0

func onscreen(a:float,b:float) -> bool:
	return b>=view_start and a<=view_end

func time_label(seconds:float) -> String:
	var tenths := roundi(seconds*10)
	return "%02d:%02d.%d" % [tenths/600,(tenths/10)%60,tenths%10]

func finish():
	music.freeze_audio()
	held.clear()
	finished_at = Time.get_ticks_msec()
	if best_time<=0 or play_time<best_time:
		new_record = true
		best_time = play_time
		var record := ConfigFile.new()
		record.set_value("workshop","seconds",play_time)
		record.save(record_path)

func zone() -> String:
	if tower.level>=0: return "ШАХТА  %02d" % tower.level
	if not passed:
		return "ПРЕСС"
	if section:
		var x := bot.position.x
		if x>=540 and x<1375 and bot.position.y<214: return "КРАНОВЫЙ ПУТЬ"
		if x>=5750 and x<6296 and bot.position.y<10: return "ОБХОД"
		if x>=7700: return works.zone(x)
		if x>=1450 and x<1820: return "ЛИФТ"
		if x>=2310 and x<2672 or x>=5770 and x<6132: return "ПЕРЕЕЗД"
		if x>=1820 and x<3300: return "ГАЛЕРЕЯ"
		if x>=3300 and x<3750 or x>=6750 and x<7200: return "СПУСК"
		if second(): return "ПАРА"
		if x>=4450 and x<4700: return "ЛЕНТА"
		if x>=3750 and x<4800: return "ТОННЕЛЬ"
		if x>=4800 and x<5250: return "ПОДЪЁМ"
		if x>=5250 and x<6750: return "МОСТ"
	for i in GATES.size():
		if bot.position.x<GATES[i].x+SPAN:
			return "ЛЮК  %02d" % (i+1)
	return "ВЫХОД"

func exit_art():
	var opening := smoothstep(1580,1760,bot.position.x-extra) if passed else 0.0
	alloy(1741,108,130,108)
	plate(Rect2(1746,113,120,103),"04162d","5d8193",10)
	box(1756,136,100,80,"0f525f")
	for i in 5:
		box(1760+i*4,136,92-i*8,80,"31f6cb38")
	plate(Rect2(1758,115,96,18),"031725",MINT,4)
	centered(1758,128,96,"ШАХТА  ↑" if section else "В Ы Х О Д",11,MINT)
	var w := roundi(48*(1-opening))
	for side in [-1,1]:
		var x: int = 1806+side*50
		box(x-3,136,6,80,"061124")
		for i in 6:
			box(x-1,141+12*i,3,7,MINT if passed else GOLD)
		if w>=4:
			var start: int = 1759 if side<0 else 1853-w
			box(start,136,w,80,"112640")
			for i in 5:
				box(start,140+i*15,w,2,"315779")
			box(start if side>0 else start+w-3,136,3,80,"6b9eb6")
	glow(1806,185,76*opening,"7effdcba")
	lamp(1785,213,42,MINT)
	if passed:
		for i in 3:
			var x := 1489+150*i
			var y := 185 if i!=1 else 135
			if x+extra>bot.position.x+12:
				var p := Vector2(x,y+3*sin(elapsed*4))
				draw_polyline(PackedVector2Array([p+Vector2(-6,4),p+Vector2(0,-2),p+Vector2(6,4)]),Color(MINT),2,true)

func milestone(x:int,n:int):
	if not onscreen(x-64,x+30):
		return
	var live := passed and checkpoint>=x
	# Keep the checkpoint foot at the saved coordinate, clear of console 02.
	var post := x-32 if x==3840 else x
	if post!=x: draw_line(Vector2(x,257),Vector2(post,241),Color("7295a1"),3)
	var col := MINT if live else "7295a1"
	box(post-3,214,6,28 if post!=x else 48,"091729")
	box(post-1,216,2,26 if post!=x else 43,col)
	plate(Rect2(post-14,206,28,21),INK,col,4)
	if live:
		tick_icon(Vector2(post,217),col)
		glow(post,217,27,"43ffe088")
	else:
		centered(post-14,221,28,"%02d" % n,11,col)
	lamp(x-8,258,16,col)

func result_hud(s:Vector2):
	box(0,0,s.x,s.y,"001120ae")
	var x := s.x/2-194
	var y := s.y/2-124
	plate(Rect2(x,y,388,248),"031827fa","4bc9cb",16)
	slash(x+20,y+20,5)
	slash(x+338,y+20,5)
	centered(x,y+29,388,"Р Е М Ц Е Х",12,MINT)
	centered(x,y+61,388,"Питание восстановлено",23,"ecffff")
	for i in 8:
		var on := (active & (1<<i))!=0
		plate(Rect2(x+87+i*27,y+75,23,22),MINT if on else INK,MINT if on else "355970",3)
		centered(x+87+i*27,y+91,23,str(i+1),12,INK if on else ICE)
	for i in 3:
		var left := x+14+120*i
		centered(left,y+126,120,["ВРЕМЯ","ПОПЫТКИ","ПАДЕНИЯ"][i],10,"8bbac8")
		centered(left,y+149,120,[time_label(play_time),str(deaths+1),str(falls)][i],17,"e3ffff")
	centered(x,y+176,388,("Новый рекорд" if new_record else "Лучшее время") + "   " + time_label(best_time),13,MINT)
	plate(Rect2(x+84,y+190,220,43),GOLD,"ffe195")
	centered(x+84,y+217,220,"Меню" if record_path=="user://practice110.cfg" else "Карта башни",15,INK)

const BELTS = PLAN.BELTS
const RAMS = PLAN.RAMS
var duo := 0

func second()->bool:
	return section!=0 and bot.position.x>=3750 and bot.position.x<4450

func console_x()->int:
	return 3860 if second() else 160

func duo_changed():
	pass

func shuttle(g:Vector2)->bool:
	return int(g.x) in PLAN.SHUTTLES

func carriage(g:Vector2)->float:
	return g.x+116-64*cos(gate_phase(g)*TAU/8)

func carriage_art(g:Vector2):
	var x := carriage(g)
	box(g.x,262,232,140,"021022")
	for h in [280,297]:
		beam(g.x,h,232,5,"467389")
	for i in 12:
		box(g.x+8+i*19,290,5,3,"6999aa")
	for dx in [-42,30]:
		chrome(x+dx,275,12,30)
		lamp(x+dx,285,12,MINT)
	alloy(x-52,262,104,16)
	lamp(x-52,262,104,MINT)
	if g.x==5900: return
	plate(Rect2(x-54,165,108,25),INK,MINT)
	centered(x-54,182,108,"ПЛАТФОРМА",11,ICE)

func press_mask(i:int,pattern:int)->int:
	return pattern if i==0 else ((pattern<<2)|(pattern>>6)) & 255

func depth(i:int)->float:
	var pattern := press_mask(i,draft if preview and second() else duo)
	if not pattern or music.cursor<0:
		return 1
	var k := posmod(music.cursor,8)
	if pattern & (1<<k):
		return 1-smoothstep(0.13,0.78,music.phase)
	if pattern & (1<<((k+1)%8)):
		return smoothstep(0.72,1,music.phase)
	return 0

func duplex_collision(old_x:float)->bool:
	for i in 2:
		var x:int = RAMS[i]
		if absf(bot.position.x-x)>=68 or bot.position.y-15>=142+116*depth(i):
			continue
		if absf(old_x-x)>=67:
			bot.position.x = x+signf(old_x-x)*68
			bot.velocity.x = 0
		else:
			deaths += 1
			failure(false)
			recover()
			held.clear()
			jump = 0
			return true
	return false

func line_art():
	for belt in BELTS:
		if not onscreen(belt.x,belt.y):
			continue
		box(belt.x,262,belt.y-belt.x,20,INK)
		var d := signf(belt.z)
		for j in 7:
			var a := Vector2(belt.x+7+fposmod(j*(belt.y-belt.x-14)/7+elapsed*belt.z,belt.y-belt.x-14),272)
			draw_polyline(PackedVector2Array([a+Vector2(-4*d,-5),a+Vector2(3*d,0),a+Vector2(-4*d,5)]),Color(GOLD),3)
		lamp(belt.x,262,belt.y-belt.x,GOLD)
	if not onscreen(3770,4400):
		return
	chrome(3854,233,12,29)
	plate(Rect2(3835,210,50,31),INK,MINT)
	centered(3835,231,50,"02",15,MINT)
	if not duo and not panel:
		plate(Rect2(3770,143,173,27),INK,GOLD)
		centered(3770,162,173,"Пульт 02 • ритм",13,GOLD)
	for i in 2:
		var x:int = RAMS[i]
		var y := 142+116*depth(i)
		var pattern := press_mask(i,draft if panel else duo)
		var beat_index := posmod(music.cursor,8)
		var dropping := music.cursor>=0 and bool(pattern&(1<<((beat_index+1)%8))) and music.phase>0.42
		var impact := 1.0-smoothstep(0,0.42,music.phase) if music.cursor>=0 and pattern&(1<<beat_index) else 0.0
		var tint := "ff632e" if dropping else GOLD if y>180 else MINT
		for dx in [-42,22]:
			chrome(x+dx,66,20,y-90)
			alloy(x+dx-5,65,30,31)
		alloy(x-68,46,136,28)
		alloy(x-59,y-30,118,30)
		press_face(x,y,118,tint,dropping,impact)
		plate(Rect2(x-69,65,138,44),INK,tint)
		centered(x-68,79,136,"01  •  ПУЛЬТ" if i==0 else "02  •  +2 ДОЛИ",12,tint)
		for j in 8:
			var left := x-63+j*16
			var strike := bool(pattern & (1<<j))
			box(left,83,14,17,GOLD if strike else "14364b")
			centered(left,96,14,str(j+1),11,INK if strike else ICE)
			if music.cursor>=0 and music.cursor%8==j:
				box(left,102,14,4,"ffffff")

func mix_key(i:int)->Rect2:
	var s := get_viewport_rect().size
	return Rect2(s.x/2-260+(i%2)*454,s.y/2-47+64*(i/2),66,47)

func mixer_hud(x,y):
	centered(x,y+18,540,"З В У К    /    Р И Т М",16,MINT)
	for i in 5:
		var col := MINT if i<music.stage else "688595"
		plate(Rect2(x+108*i,y+37,104,39),"061d2f",col,5)
		centered(x+108*i,y+60,104,music.PARTS[i],13,col)
		box(x+108*i+6,y+69,92*music.gains[i],3,col)
	centered(x,y+94,540,"Партии вступают по мере запуска механизмов",12,ICE)
	for i in 4:
		var r := mix_key(i)
		plate(r,"093346",ICE)
		centered(r.position.x,r.position.y+30,66,"+" if i%2 else "−",22,MINT)
	centered(x+80,y+127,380,"Сдвиг механизмов    %+d мс" % music.offset_ms,16,GOLD)
	centered(x+80,y+146,380,"Если звук запаздывает, нажимай плюс",12,ICE)
	centered(x+80,y+194,380,"Громкость партий    %d%%" % music.mix_level,16,GOLD)
	centered(x+80,y+214,380,"Сигналы прессов остаются слышны",12,ICE)
	for i in 3:
		var r := pause_action(i)
		plate(r,GOLD if i==2 else "092838",ICE)
		centered(r.position.x,r.position.y+28,r.size.x,["Сбросить","Назад","Продолжить"][i],14,INK if i==2 else ICE)

var switch_time := -10.0
var switch_point := Vector2.ZERO

# The collision and the tell are driven by the caller's existing beat state.
func laser_column(x:float,top:float,bottom:float,hot:bool,warning:bool):
	var c := "ff4032" if hot else GOLD if warning else MINT
	var height := bottom-top
	var pulse := 0.5+0.5*sin(elapsed*18)
	if hot:
		box(x-10,top,20,height,"ff31151f")
		box(x-6,top,12,height,"ff261b74")
		box(x-3,top,6,height,c)
		box(x-1,top,2,height,"fff9c9")
		if fx:
			glow(x,(top+bottom)*0.5,83,"ff462453")
			for i in 4:
				var y := top+fposmod(elapsed*187+i*height/4,height-11)
				box(x+(-6 if i%2 else 4),y,2,10,"ffbb62")
			metal_sparks(x,bottom,19,elapsed,8)
	elif warning:
		for i in 10:
			box(x-1.5,top+(i+0.16)*height/10,3,height*0.055,c)
		for d in [-1,1]:
			var p := Vector2(x+d*(10+5*pulse),top+height/2)
			draw_polyline(PackedVector2Array([p+Vector2(d*5,-6),p,p+Vector2(d*5,6)]),Color(c),2)
	for d in [1,-1]:
		var y := top if d==1 else bottom
		box(x-17,y-(7 if d==1 else 0),34,7,"03101f")
		for side in [-1,1]:
			var a := Vector2(x+side*7,y)
			draw_line(a,a+Vector2(side*8,-d*6),Color("8da6c2"),4)
			draw_line(a,a+Vector2(side*5,-d*4),Color(c),2)
		box(x-7,y-2,14,4,c)
		if hot or warning:
			glow(x,y,36+9*pulse,c)
			box(x-4,y-1,8,2,"fffce2")
		else:
			box(x-3,y-2,6,4,INK)

func metal_sparks(x:float,y:float,reach:float,clock:float,count:int):
	if not fx: return
	for j in count:
		var age := fposmod(clock*3.4+j*0.38197,1)
		var d := -1 if j%2 else 1
		var v := Vector2(d*reach*(0.6+(j*13%9)*0.09),-reach*(1.1+(j*5%7)*0.27))
		var p := Vector2(x,y)+v*age+Vector2(0,age*age*reach*2.7)
		if p.y<y:
			draw_line(p,p+Vector2(v.x,v.y+age*reach*5.4)*0.13,Color("ffdb79" if j%3 else "fffde2",1-age),1.6)

func press_face(x:float,y:float,w:float,c:String,warning:bool,impact:float):
	var half := w/2
	var left := x-half
	var n := 10 if w>150 else 5
	var pitch := (w-8)/n
	box(left,y-19,w,19,INK)
	box(left+1,y-19,w-2,1,"b0c2d5")
	for j in n:
		var p := Vector2(left+4+j*pitch,y-4)
		var strip := PackedVector2Array([p,p+Vector2(10,0),p+Vector2(19,-13),p+Vector2(9,-13)])
		draw_colored_polygon(strip,Color(c))
		draw_line(strip[3],strip[2],Color("fffbe6aa"),1)
	box(left+2,y-2,w-4,2,c)
	box(x-13,y-2,26,1,"fffbd9")
	for side in [-1,1]:
		var edge:float = x+side*(half-4)
		box(edge-3,y-31,6,11,"071522")
		box(edge-2,y-29,4,7,c)
		box(edge-6,259,12,3,c)
		if warning:
			for i in 2:
				var a := Vector2(edge,y+13+11*i+5*sin(elapsed*17))
				if a.y<255:
					draw_polyline(PackedVector2Array([a+Vector2(-6,-4),a,a+Vector2(6,-4)]),Color(GOLD),2)
		if impact>0 and fx:
			glow(edge,258,58*impact,"ff862ba9")
			metal_sparks(edge,258,30,elapsed,7)
	if impact>0:
		box(left,259,w,2,Color("fff2ac",impact))
	elif warning:
		for j in n: box(left+5+j*pitch,260,pitch-8,2,GOLD)

func discharge(origin:Vector2,t:float,c:String):
	if t<0 or t>1.65: return
	var energy := 1.0-smoothstep(0.08,1.65,t)
	glow(origin.x,origin.y,150*energy,Color(c,energy))
	draw_circle(origin,22*exp(-7*t),Color(1,1,1,energy))
	for i in 2:
		var age := t-i*0.16
		if age<0: continue
		var r := 18+120*(1-exp(-2.2*age))
		draw_arc(origin,r,0,TAU,64,Color(c,energy*0.85),1+3*energy)
	for side in [-1,1]:
		var a := origin+Vector2(0,39)
		var b := a+Vector2(side*minf(410,410*t),0)
		draw_line(a,b,Color(c,energy*0.72),4)
		glow(b.x,b.y,42,Color(c,energy))
		draw_circle(b,5*energy,Color.WHITE)
	if not fx: return
	var lock := smoothstep(0.0,0.48,t)
	for i in 8:
		var angle := TAU*i/8+0.44*(1-lock)
		var v := Vector2.from_angle(angle)
		var pos := origin+v*(82-34*lock+18*smoothstep(0.64,1.3,t))
		var tint := Color(c,energy*0.93)
		draw_arc(origin,origin.distance_to(pos),angle-0.18,angle+0.18,10,tint,3)
		draw_line(pos+v*5,pos+v*12,tint,2)
		draw_circle(pos,2.4*energy,Color(1,1,1,energy))
	for i in 34:
		var v := Vector2(70+i*59%167,0).rotated(i*2.4)
		var pt := origin+v*t+Vector2(0,121*t*t)
		draw_line(pt,pt+(v+Vector2(0,242*t))*0.044,Color(c if i%3 else "fffacf",energy),2)
