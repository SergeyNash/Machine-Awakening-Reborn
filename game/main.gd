extends Node2D

const BUILD = "dev"
const LEFT = 288
const RIGHT = 532
const LEDGES = [Rect2(0,262,686,110),Rect2(918,262,222,110),Rect2(1372,262,528,110),Rect2(1480,211,122,16),Rect2(1630,161,96,16),Rect2(1740,216,150,16)]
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
	for gate in GATES:
		var bridge := StaticBody2D.new()
		add_child(bridge)
		bridge.position = Vector2(gate.x+SPAN/2,270)
		shape(bridge,Vector2(SPAN,16),true)
		bridges.append(bridge)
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
			KEY_F: fx = not fx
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
	update_bridges()
	land = maxf(0,land-dt)
	var last = update_press()
	if panel:
		return
	if cooldown>0:
		cooldown -= dt
		scroll = lerpf(scroll,maxf(0,bot.position.x-get_viewport_rect().size.x*0.39),1-exp(-10*dt))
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
	var airborne := not bot.is_on_floor()
	bot.move_and_slide()
	if airborne and bot.is_on_floor():
		land = 0.1
	if bot.position.y>333:
		falls += 1
		deaths += 1
		cooldown = 0.8
		held.clear()
		jump = 0
		grace = 0
		bot.position = Vector2(checkpoint,247)
		bot.velocity = Vector2.ZERO
		return
	if bot.is_on_floor() and bot.position.x>946:
		checkpoint = 1032 if bot.position.x<1400 else 1420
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
	skyline(s,y0)
	draw_set_transform(Vector2(s.x*0.5-308,8),0,Vector2(0.75,0.75)) if panel else draw_set_transform(Vector2(-roundf(scroll),y0))
	for gate in GATES:
		bridge_art(gate)
	mist(266,240)
	mist(552,240)
	mist(1002,264)
	mist(1452,261)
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
		beam(x-30,44,60,31,"2e4b66")
		box(x-17,75,34,8,"0a1a2e")
		box(x+6,83,4,py-83,"a0bbcf")
		box(x-11,50,22,3,"ff7936" if extension>0.8 else power)
	beam(LEFT-6,py-11,256,17,"34546d")
	if extension>0.95 and music.pattern and fx:
		for i in 18:
			var a := Vector2(LEFT+i*13,257)
			var b := Vector2(sin(i*57)*18,-12-i%5*4)
			draw_line(a+b*music.phase*6,a+b*(music.phase*6+0.3),Color("ffcc67"),2)
		halo(Vector2(410,256),79,Color.ORANGE)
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
		if r.size.y>20:
			steel(r)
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
	avatar()
	draw_set_transform(Vector2.ZERO)
	box(0,0,s.x,44,"041325df")
	label(inset,19,"РЕМЦЕХ   /   01" if fx else "РЕМЦЕХ   /   ЭКО",14)
	label(inset,35,"0.4   ·   "+BUILD,10)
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
		label(center-143,107,"Люк открылся! Дождись закрытия" if passed else "Пресс! Сдвинь удары ближе друг к другу",13)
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

const GATES = [Vector2(686,3),Vector2(1140,7)]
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

func skyline(s,y0):
	draw_set_transform(Vector2(-roundf(scroll*0.14),y0))
	for j in 18:
		var x := j*95
		var y := 58+(j*57)%118
		box(x,y,87,370-y,"082537")
		for n in 6:
			box(x+8+n*12,y+7,6,2,"29828a")
			box(x+9+n*12,y+16,3,56,"11384a")
	draw_set_transform(Vector2(-roundf(scroll*0.48),y0))
	for j in 5:
		var x := 95+j*372
		if x>s.x+scroll*0.48+200 or x<scroll*0.48-210:
			continue
		var hub := Vector2(x,157)
		if j%2==0:
			for ring in [[122,"061021"],[118,"345a78"],[114,"112e47"],[104,"061628"],[96,"157b88"],[89,"26d6ca"]]:
				draw_circle(hub,ring[0],Color(ring[1]))
			for i in 32:
				var a := i*TAU/32
				var pin := hub+Vector2.RIGHT.rotated(a)*111
				draw_circle(pin,3,Color("07192b"))
				draw_circle(pin,1,Color("6cabc5"))
				if i%8==1:
					draw_arc(hub,100,a,a+0.21,6,Color("ffb849"),3)
			for i in 10:
				var v := Vector2.RIGHT.rotated(i*TAU/10+elapsed*0.48)
				draw_colored_polygon(PackedVector2Array([hub+v*15,hub+v.rotated(0.28)*91,hub+v.rotated(0.70)*91,hub+v.rotated(0.46)*15]),Color("09334a"))
				draw_line(hub+v*17,hub+v.rotated(0.28)*90,Color("157384"),3)
			for ring in [[26,"031424"],[21,"2d607b"],[17,"082737"],[10,"0e5362"]]:
				draw_circle(hub,ring[0],Color(ring[1]))
			halo(hub,125,Color("00e4d5"))
		else:
			for k in 6:
				var pipe := x-115+k*42
				box(pipe,0,35,350,"061c2d")
				box(pipe+4,0,19,350,"11475c")
				box(pipe+8,0,4,350,"206478")
				for h in [80,182,302]:
					beam(pipe-2,h,39,12,"16344b")
		if fx:
			for k in 4:
				var start := Vector2(x+144+k*5,45)
				draw_colored_polygon(PackedVector2Array([start,start+Vector2(28,0),start+Vector2(155,225),start+Vector2(24,225)]),Color("26ffed0c"))
		for h in [55,200]:
			beam(x+100,h,230,12,"163c51")
			box(x+100,h-16,230,2,"19475a")
			for k in 12:
				box(x+102+k*19,h-16,2,16,"19475a")
				box(x+104+k*19,h+6,5,2,"ffb550" if k%4==0 else "468691")
		for k in 2:
			var px := x+114+32*k
			box(px,0,28,370,"041220")
			box(px+4,0,16,370,"173553")
			box(px+6,0,3,370,"34617a")
			for h in [66,152,239,325]:
				beam(px-3,h,34,19,"224561")
				box(px+11,h-24,5,19,"ff973b")
				box(px+12,h-21,2,14,"ffec9a")
				halo(Vector2(px+14,h-15),30,Color.ORANGE)
		for k in 3:
			draw_arc(Vector2(x+48,-53-k*9),129,0.2,2.9,32,Color("051523"),3)
	if fx:
		for i in 54:
			var pos := Vector2(fmod(i*129+elapsed*8,s.x),fposmod(i*73-elapsed*15,285))
			draw_rect(Rect2(pos+Vector2(roundf(scroll*0.48),0),Vector2(2,2)),Color("afffff65"))

func mist(x,y):
	if not fx:
		return
	for i in 12:
		var age := fmod(i/12.0+elapsed*0.47,1.0)
		var p := Vector2(x+sin(i*31+age*4)*age*23,y-age*62)
		draw_circle(p,3+age*12,Color(0.63,0.92,1,0.17*(1-age)))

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
		for flip in [0,1]:
			var a := Vector2(i+flip*58,y+19)
			var b := Vector2(i+58-flip*58,y+71)
			draw_line(a,b,Color("183047"),7)
			draw_line(a,b,Color("315471"),2)
		beam(i,y+17,12,74,"23405a")
		beam(i,y+78,60,13,"142f44")
		box(i+16,y+17,24,3,"48c4cd")
		if fx:
			halo(Vector2(i+26,y+19),22,Color("00bbdf"))

func avatar():
	var walk := bot.is_on_floor() and absf(bot.velocity.x)>3
	var air := not bot.is_on_floor()
	var swing := sin(elapsed*22) if walk else 0.0
	var bob := roundi(absf(swing)*2+land*24)
	for side in [-1,1]:
		var foot: int = side*(5+roundi(swing*3))
		var up := (4 if side==1 else 0) if air else maxi(0,roundi(side*swing*5))
		box(foot-3,6,6,8-up,"31516a")
		box(foot-4,10-up,10,6,"04101c")
		box(foot-3,10-up,8,4,"b1ccdf")
		box(foot-2,10-up,5,2,"ffffff")
	for i in 18:
		var dy := roundi(sin(i*0.36-elapsed*11)*i*0.16+i*(0.0 if walk else 0.39))
		box(-8-i,dy+bob-3,2,5,"ce361d")
		box(-8-i,dy+bob-3,2,2,"ff922a")
	beam(-10,bob-1,19,13,"89a7b9")
	box(-4,bob+3,10,6,"e8fafa")
	box(-2,bob+4,4,3,"167b9b")
	box(-12,bob+2,7,7,"42657a")
	box(-11,bob+2,5,5,"e0fcff")
	box(-10,bob-3,21,5,"df4b19")
	box(-9,bob-3,19,2,"ffaf38")
	box(-12,bob-17,25,14,"051427")
	box(-9,bob-20,19,18,"7397b4")
	box(-11,bob-16,23,11,"c4dbe8")
	box(-8,bob-19,17,5,"f6ffff")
	box(-5,bob-19,5,2,"f78734")
	box(-6,bob-16,19,12,"456d85")
	box(-4,bob-15,16,10,"021527")
	for x in [-1,7]:
		box(x,bob-13,3,1 if fmod(elapsed,4.1)<0.12 else 6,"4affff")
	draw_circle(Vector2(-9,bob-10),4,Color("17344c"))
	draw_circle(Vector2(-9,bob-10),2,Color("ff9c36"))
	halo(Vector2(5,bob-10),11,Color("21faff"))
