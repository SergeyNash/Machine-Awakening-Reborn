extends Node2D

const BUILD = "dev"
const LEDGES = [Rect2(0,262,1900,110),Rect2(310,213,122,16),Rect2(495,166,135,16),Rect2(732,205,105,16),Rect2(982,212,105,16),Rect2(1150,159,115,16),Rect2(1330,117,129,16),Rect2(1540,172,100,16),Rect2(1700,216,190,16)]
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

func _ready():
	add_child(music)
	for rect in LEDGES:
		var floor_body := StaticBody2D.new()
		add_child(floor_body)
		floor_body.position = rect.get_center()
		shape(floor_body,rect.size,true)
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

func pause_game():
	stopped = true
	music.stream_paused = true
	sound.stop()
	held.clear()
	jump = 0

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		pause_game()

func touch(id, pos, down):
	held.erase(id)
	if not down:
		return
	if stopped or won:
		if won:
			get_tree().reload_current_scene()
		stopped = false
		music.resume_music()
		return
	music.resume_music()
	if pos.y < 45 and absf(pos.x-get_viewport_rect().size.x/2)<114:
		music.diagnostics = not music.diagnostics
		return
	var buttons = controls()
	for i in 4:
		if pos.distance_to(buttons[i]) <= [39,39,45,24][i]:
			if i == 3:
				pause_game()
			else:
				held[id] = i
				if i == 2:
					jump = 0.13
			return

func _input(e):
	if e is InputEventScreenTouch:
		touch(e.index,e.position,e.pressed and not e.canceled)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		touch(-1,e.position,e.pressed)
	elif e is InputEventKey and not e.echo:
		held.erase(e.keycode+100)
		if not e.pressed:
			return
		if stopped or won:
			touch(-1,Vector2.ZERO,true)
			return
		music.resume_music()
		match e.keycode:
			KEY_LEFT,KEY_A: held[e.keycode+100] = 0
			KEY_RIGHT,KEY_D: held[e.keycode+100] = 1
			KEY_SPACE,KEY_UP,KEY_W: jump = 0.13
			KEY_ESCAPE,KEY_P: pause_game()

func _physics_process(dt):
	queue_redraw()
	if stopped or won:
		return
	music.tick()
	elapsed += dt
	var direction := int(held.values().has(1))-int(held.values().has(0))
	if direction:
		face = direction
	bot.velocity.x = move_toward(bot.velocity.x,direction*215,1800*dt)
	grace = 0.09 if bot.is_on_floor() else grace-dt
	bot.velocity.y += 970*dt
	if jump > 0 and grace > 0:
		bot.velocity.y = -385
		jump = 0
		grace = 0
		sound.play()
	jump -= dt
	bot.move_and_slide()
	bot.position.x = clampf(bot.position.x,12,1880)
	var w := get_viewport_rect().size.x
	scroll = lerpf(scroll,clampf(bot.position.x-w*0.39,0,maxf(0,1900-w)),1-exp(-8*dt))
	won = bot.position.x > 1780 and bot.position.y < 205 and bot.is_on_floor()

	if won:
		music.stream_paused = true

func box(x,y,w,h,color):
	draw_rect(Rect2(x,y,w,h),Color(color))

func label(x,y,msg,size=12):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("d4ffff"))

func _draw():
	var s := get_viewport_rect().size
	var y0 := roundf((s.y-360)/2)
	box(0,0,s.x,s.y,"041323")
	draw_set_transform(Vector2(-roundf(scroll*0.32),y0))
	for j in 6:
		var x := 161+j*319
		box(x-148,0,295,281,"092c3c")
		for i in 14:
			box(x-142+i*21,0,2,260,"0e4350")
		var hub := Vector2(x,144)
		draw_circle(hub,111,Color("051a29"))
		draw_circle(hub,99,Color("118893"))
		draw_circle(hub,95,Color("064152"))
		for i in 12:
			var v := Vector2.RIGHT.rotated(i*TAU/12+elapsed*0.36)
			draw_line(hub+v*17,hub+v.rotated(0.35)*91,Color("0c6571"),19)
			draw_line(hub+v*20,hub+v.rotated(0.35)*91,Color("21a7a4"),3)
		draw_circle(hub,20,Color("062235"))
		draw_circle(hub,9,Color("55fada"))
		for k in [0,20,238]:
			box(x-160,k,320,12,"041a29")
			box(x-160,k,320,2,"226070")
		box(x+127,0,30,270,"061628")
		for k in range(39,256,57):
			box(x+134,k,15,28,"a04b27")
			box(x+138,k,7,26,"ffca65")
	draw_set_transform(Vector2(-roundf(scroll),y0))
	# Non-solid demonstration on the rear production line.
	for x in [242,686,920,1489]:
		var y := 113+roundi(117*music.lift)
		box(x-36,44,72,29,"071421")
		box(x-31,49,62,4,"426780")
		box(x-14,70,28,y-70,"153549")
		box(x-7,70,6,y-70,"5898a7")
		box(x-40,y,80,28,"05132a")
		box(x-36,y+3,72,9,"36627b")
		for n in 6:
			draw_line(Vector2(x-36+n*12,y+23),Vector2(x-28+n*12,y+14),Color("ffb448"),5)
		box(x-42,258,84,4,"ffb43d" if music.lift>0.95 else "407383")
		if music.cursor>=0 and music.hit(music.cursor) and music.phase<0.24:
			box(x-40,255,80,5,"fffad9")
			for side in [-1,1]:
				for n in 4:
					var v := Vector2(side*(35+6*n),-25+n*6)
					var origin := Vector2(x+side*35,256)
					draw_line(origin+v*music.phase*3,origin+v*(music.phase*3+0.15),Color("ffcb58"),2)
	box(1760,139,92,77,"051629")
	box(1767,146,78,70,"147079")
	box(1772,150,68,66,"061929")
	label(1784,178,"ВЫХОД",12)
	box(1781,187,49,3,"56ffdc")
	for r in LEDGES:
		var x = r.position.x
		var y = r.position.y
		box(x,y,r.size.x,r.size.y,"051120")
		box(x,y,r.size.x,4,"64e2d9")
		box(x,y+4,r.size.x,9,"24516a")
		for i in range(4,int(r.size.x)-9,18):
			box(x+i,y+6,10,5,"0b283e")
		box(x,y+2,12,4,"ffad36")
		box(r.end.x-12,y+2,12,4,"ffad36")
	draw_set_transform(bot.position.round()-Vector2(roundf(scroll),-y0),0,Vector2(face,1))
	var leg := roundf(3*sin(elapsed*24)) if abs(bot.velocity.x)>1 and bot.is_on_floor() else 0.0
	box(-10+leg,10,8,5,"85acbc")
	box(2-leg,10,8,5,"c0e0e9")
	box(-8,1,16,10,"7395a9")
	box(-4,3,11,6,"e4faff")
	box(-21,-2+leg,17,5,"fa5b26")
	box(-10,-2,20,5,"ff982d")
	box(-12,-16,24,14,"a5bedd")
	box(-10,-18,20,12,"f4ffff")
	box(-6,-14,18,10,"031125")
	for x in [-2,6]:
		box(x,-12,3,6,"34fffe")
	draw_set_transform(Vector2.ZERO)
	box(0,0,s.x,44,"041325df")
	label(inset,19,"РЕМЦЕХ   /   01",14)
	label(inset,35,"0.2   ·   "+BUILD,10)
	var center := roundi(s.x/2)
	for i in 8:
		var x := center-104+i*26
		var active := music.cursor>=0 and music.cursor%8==i
		box(x,8,22,25,"ffb339" if music.hit(i) else "215063")
		box(x+2,10,18,21,"10646b" if active else "091d30")
		label(x+7,25,str(i+1),12)
		if active:
			box(x,35,22,4,"faffff")
			if music.hit(i) and music.phase<0.24:
				box(x,6,22,4,"ffffff")
	if music.diagnostics:
		box(center-153,45,306,25,"021424ed")
		label(center-145,62,"Цикл %d   Вывод %d мс   Опозд. %d мс   Пропуск %d" % [music.cursor/8+1,music.latency*1000,music.max_late*1000,music.skipped],11)
	elif not music.started:
		box(center-107,49,214,24,"041325ef")
		label(center-93,65,"Коснись, чтобы включить ритм",12)
	for i in 4:
		var p = controls()[i]
		var radius = [33,33,39,17][i]
		draw_circle(p,radius,Color("137277ed") if held.values().has(i) else Color("082538eb"))
		draw_arc(p,radius,0,TAU,48,Color("67dfed"),2,true)
		if i == 3:
			for dx in [-5,2]:
				box(p.x+dx,p.y-7,3,14,"ffffff")
		else:
			var v = [Vector2.LEFT,Vector2.RIGHT,Vector2.UP][i]
			for signum in [-1,1]:
				draw_line(p+v*8,p-v*6+v.orthogonal()*14*signum,Color.WHITE,4,true)
	if stopped or won:
		box(0,0,s.x,s.y,"021021dc")
		label(s.x/2-76,s.y/2-8,"ЦЕХ ПРОЙДЕН" if won else "ПАУЗА",20)
		label(s.x/2-103,s.y/2+24,"Коснись, чтобы повторить" if won else "Коснись, чтобы продолжить",14)
