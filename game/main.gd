extends Node2D

const BUILD = "dev"
const LEFT = 288
const RIGHT = 532
const LEDGES = [Rect2(0,262,1900,110),Rect2(614,211,124,16),Rect2(802,162,140,16),Rect2(1012,209,114,16),Rect2(1150,159,115,16),Rect2(1330,117,129,16),Rect2(1540,172,100,16),Rect2(1700,216,190,16)]
var panel := false
var draft := 0
var active := 0
var preview := false
var pending := false
var deaths := 0
var cooldown := 0.0
var passed := false
var hint := ""
var extension := 1.0

func near_console():
	return absf(bot.position.x-160)<78 and bot.is_on_floor()

func open_panel():
	if near_console() and not passed:
		panel = true
		draft = active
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
		music.change(active)
		preview = false

func edit(n:int):
	if pending:
		return
	var listening := preview
	cancel_preview()
	hint = ""
	if n == 11:
		panel = false
	elif n == 8:
		draft = 0
	elif n < 8:
		if count_bits(draft)<3 or draft & (1<<n):
			draft ^= 1<<n
		else:
			hint = "Сначала сними один удар"
	elif count_bits(draft)!=3:
		hint = "Выбери три удара"
	elif n == 9:
		if not listening:
			preview = true
			music.change(draft)
	elif n == 10:
		pending = true
		hint = "Запуск с первой доли"

func buttons():
	var s := get_viewport_rect().size
	var x := s.x/2-224
	var y := s.y-112
	var out := []
	for i in 8:
		out.append(Rect2(x+56*i,y,52,47))
	for i in 3:
		out.append(Rect2(x+150*i,y+53,146,46))
	out.append(Rect2(x+452,y,46,47))
	return out

func update_press():
	if music.cursor>=8:
		if pending:
			active = draft
			pending = false
			panel = false
			music.change(active)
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
			cooldown = 0.75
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
	if cooldown>0:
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
	if near_console() and not passed and (pos.distance_to(controls()[2]-Vector2(101,0))<45 or pos.distance_to(Vector2(160-scroll,238+(get_viewport_rect().size.y-360)/2))<36):
		open_panel()
		return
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
		if panel:
			if e.keycode == KEY_ESCAPE:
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
			KEY_E: open_panel()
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
	var last = update_press()
	if panel:
		return
	if cooldown>0:
		cooldown -= dt
		scroll = lerpf(scroll,0,1-exp(-10*dt))
		return
	var old_x := bot.position.x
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
	resist(old_x,last)
	if passed:
		bot.position.x = maxf(RIGHT+9,bot.position.x)
	bot.position.x = clampf(bot.position.x,12,1880)
	var w := get_viewport_rect().size.x
	scroll = lerpf(scroll,clampf(bot.position.x-w*0.39,0,maxf(0,1900-w)),1-exp(-8*dt))
	won = passed and bot.position.x > 1780 and bot.position.y < 205 and bot.is_on_floor()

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
	draw_set_transform(Vector2(s.x*0.5-308,8),0,Vector2(0.75,0.75)) if panel else draw_set_transform(Vector2(-roundf(scroll),y0))
	# Non-solid demonstration on the rear production line.
	var power := "61ffdc" if active else "ffac44"
	box(160,254,128,4,power)
	box(144,221,32,41,"061526")
	box(147,224,26,17,power)
	box(150,227,20,11,"103349")
	for i in 3:
		box(152+i*6,229,3,7,power)
	var py := 113+roundi(117*extension)
	for x in [330,410,490]:
		box(x-26,40,52,37,"081728")
		box(x-12,73,24,py-73,"376079")
		box(x-7,73,5,py-73,"80baca")
	box(LEFT,py,244,28,"041523")
	box(LEFT+2,py+2,240,8,"45677a")
	var warn := music.hit(music.cursor+1) and music.phase>0.42
	for i in 15:
		var x := LEFT+6+i*16
		draw_line(Vector2(x,py+24),Vector2(x+8,py+12),Color("ff513a" if warn else "ffaf30"),7)
	box(LEFT,258,244,4,"fff5c3" if extension>0.95 else "357585")
	if active and not panel and not passed and cooldown<=0:
		label(95,87,"Дождись длинной паузы и беги",13)
	if not panel and not active:
		label(307,204,"Настрой пресс на пульте",14)
	if passed:
		for i in range(600,1800,120):
			box(i,52,52,5,"74ffe3")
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
	if panel:
		draw_set_transform(bot.position*0.75+Vector2(s.x*0.5-308,8),0,Vector2(face*0.75,0.75))
	else:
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
	label(inset,35,"0.3   ·   "+BUILD,10)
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
	if panel:
		var targets = buttons()
		var count = count_bits(draft)
		box(0,s.y-146,s.x,146,"041326fc")
		box(0,s.y-146,s.x,2,"45dfd6")
		label(center-224,s.y-122,"ПРЕСС   %d/3" % count,14)
		label(center-108,s.y-122,hint if hint else "Оставь длинную паузу для прохода",12)
		for i in targets.size():
			var r = targets[i]
			var on = (draft & (1<<i)) != 0 if i<8 else i==10 and count==3
			draw_rect(r,Color("107570" if on else "102d40"))
			draw_rect(r,Color("75fff1" if on else "386478"),false,2)
			var title = str(i+1) if i<8 else ["Очистить","Стоп" if preview else "Слушать","Запустить","×"][i-8]
			draw_string(ThemeDB.fallback_font,r.position+Vector2(0,29),title,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,16,Color.WHITE)
			if preview and i==music.cursor:
				box(r.position.x,r.position.y,52,4,"ffae40")
	elif near_console() and not passed:
		var key = controls()[2]-Vector2(101,0)
		draw_circle(key,38,Color("125363"))
		draw_arc(key,38,0,TAU,48,Color("70ffdf"),2)
		label(key.x-25,key.y+5,"Пульт",15)
		label(111,194+y0,"Пульт · E",12)
	if cooldown>0:
		box(center-156,80,312,43,"081527ee")
		label(center-143,107,"Пресс! Сдвинь удары ближе друг к другу",13)
	for i in 4:
		if panel and i!=3:
			continue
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
