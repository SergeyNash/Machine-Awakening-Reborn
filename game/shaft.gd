extends RefCounted

const X = 12200
const BASE = 216
const RISE = 340
const TOP = 6
const GOAL = 1080
const GREEN = "46ffde"
const GOLD = "ffbf4a"
const INK = "031729"
const ICE = "aeedff"
var level := -1
var target := -1
var start_clock := 0.0
var ride_x := 0.0
var code := 0
var unlocked := 0
var draft := 0
var secret := false
var editing := false
var last_signal := -1
var tip := ""
var flash := 0.0
var ending := 0.0
var floors := []
var pads := []

func height(i:int)->float:
	return BASE-i*RISE

func side(i:int)->int:
	return 480 if i%2==0 else 120

func setup(room):
	for i in range(TOP+1):
		floors.append(Rect2(X,height(i),255,24))
		floors.append(Rect2(X+345,height(i),810 if i==TOP else 255,24))
	for j in 6:
		pads.append(Rect2(X+(610 if j%2==0 else 718),height(3)-50*(j+1),95,13))
	pads.append(Rect2(X+598,height(4),123,14))
	for rect in floors+pads:
		room.terrain.index_rect(rect)

func arrive(r,i:int,px:float,save:=true):
	level = i
	target = -1
	r.bot.position = Vector2(X+px,height(level)-15)
	r.bot.velocity = Vector2.ZERO
	r.jump = 0
	r.grace = 0
	r.terrain.update(r,r.bot.position,r.get_viewport_rect().size)
	if save:
		r.save_landing()

func needs_key()->bool:
	return level in [2,4] and not (unlocked & (1<<level))

func expected()->int:
	if level==2: return code
	return ((code<<1)&15)|(code>>3)

func near(r)->int:
	if target>=0 or not r.bot.is_on_floor() or absf(r.bot.position.y+15-height(level))>3: return 0
	var x:float = r.bot.position.x-X
	if level<TOP and absf(x-side(level))<69: return 1
	if level>0 and absf(x-side(level-1))<55: return -1
	return 0

func activate(r):
	var d := near(r)
	if d==0: return
	if d>0 and needs_key():
		if not code: code = 5 if r.active&1 else 10
		editing = true
		draft = 0
		tip = ""
		r.held.clear()
		r.bot.velocity = Vector2.ZERO
		r.jump = 0
		return
	target = level+d
	ride_x = side(mini(level,target))
	start_clock = maxf(r.music.clock,0.0)
	r.bot.velocity = Vector2.ZERO
	r.jump = 0
	r.held.clear()

func choose(r,i:int):
	if i<0:
		editing = false
		r.sound.pitch_scale = 1.0
		return
	draft ^= 1<<i
	if r.count_bits(draft)<2: return
	if draft!=expected():
		tip = "Попробуй ещё раз"
		draft = 0
		return
	r.sound.pitch_scale = 1.0
	unlocked |= 1<<level
	editing = false
	r.save_landing()
	activate(r)

func control(r)->Vector2:
	return r.controls()[2]-Vector2(101,0)

func cell(s:Vector2,i:int)->Rect2:
	return Rect2(s.x/2-168+i*85,s.y/2-16,80,62)

func tap(r,p:Vector2)->bool:
	if ending>0 or target>=0: return p.distance_to(r.controls()[3])>26
	if editing:
		var s:Vector2 = r.get_viewport_rect().size
		for i in 4:
			if cell(s,i).has_point(p):
				choose(r,i)
				return true
		if Rect2(s.x/2-90,s.y/2+74,180,44).has_point(p):
			choose(r,-1)
		return true
	if near(r)!=0 and p.distance_to(control(r))<44:
		activate(r)
		return true
	return false

func key(r,k)->bool:
	if editing:
		if k>=KEY_1 and k<=KEY_4: choose(r,k-KEY_1)
		if k==KEY_ESCAPE: choose(r,-1)
		return true
	if k==KEY_E:
		activate(r)
		return true
	return (target>=0 or ending>0) and k not in [KEY_P,KEY_ESCAPE]

func lit(r,i:int)->bool:
	var beat := posmod(r.music.cursor,8)
	var mask := code if i==0 else ((code<<1)&15)|(code>>3)
	return (mask & (1<<(beat/2)))!=0

func tick(r,dt:float):
	var b:CharacterBody2D = r.bot
	var s:Vector2 = r.get_viewport_rect().size
	flash = maxf(0,flash-dt)
	if editing:
		if last_signal!=r.music.cursor:
			last_signal = r.music.cursor
			if last_signal>=0 and last_signal%2==0 and code & (1<<((last_signal%8)/2)):
				r.sound.pitch_scale = 1.3+0.12*(last_signal%8)
				r.sound.play()
		return
	if ending>0:
		ending += dt
		if ending>=4.5:
			r.won = true
			r.finish()
		return
	if target>=0:
		var t := clampf((r.music.clock-start_clock)/r.music.PERIOD,0,1)
		b.position = Vector2(X+ride_x,lerpf(height(level),height(target),smoothstep(0,1,t))-15)
		if t>=1:
			arrive(r,target,ride_x)
	else:
		var dir := int(r.held.values().has(1))-int(r.held.values().has(0))
		if dir: r.face = dir
		b.velocity.x = move_toward(b.velocity.x,dir*215,1800*dt)
		r.grace = 0.09 if b.is_on_floor() else r.grace-dt
		b.velocity.y += 970*dt
		if r.jump>0 and r.grace>0:
			b.velocity.y = -385
			r.jump = 0
			r.grace = 0
			r.sound.play()
		r.jump -= dt
		b.move_and_slide()
		b.position.x = clampf(b.position.x,X+15,X+(GOAL if level==TOP else 812 if level in [3,4] else 586))
		r.run_pixels += absf(b.velocity.x)*dt
		if level==0 and b.position.x<=X+16 and dir<0 and b.is_on_floor():
			level = -1
			b.position = Vector2(X-80,201)
			b.velocity = Vector2(-100,0)
			r.scroll = maxf(0,X-s.x)
			r.camera_y = 0
			r.save_landing()
			return
		if level==3 and b.position.x>X+598 and b.position.y<=height(4)-14 and b.is_on_floor():
			secret = true
			flash = 1.6
			arrive(r,4,557)
		var lost := b.position.y>height(level)+82
		var shock := false
		if level==TOP:
			for i in 2:
				if absf(b.position.x-X-670-i*200)<23 and b.position.y>height(TOP)-55 and lit(r,i):
					shock = true
			if b.position.x>=X+GOAL-1 and b.is_on_floor():
				ending = 0.01
				r.held.clear()
				b.velocity = Vector2.ZERO
		if lost or shock:
			r.deaths += 1
			if lost: r.falls += 1
			flash = 0.85
			r.held.clear()
			arrive(r,level,side(level-1),false)
	var focus := clampf(b.position.x-X,310,860) if level in [3,4,TOP] else 300.0
	r.scroll = lerpf(r.scroll,X+focus-s.x/2,1-exp(-8*dt))
	var y := height(level)-261 if target<0 else b.position.y-246
	if level in [3,4] and b.position.x>X+585 and target<0:
		y = minf(y,b.position.y-200)
	r.camera_y = lerpf(r.camera_y,y,1-exp(-10*dt))

func cabin(r,x,y,up,live):
	var c := GREEN if live else GOLD
	for dx in [-55,45]:
		r.chrome(x+dx,y-104,10,110)
		r.lamp(x+dx,y-93,10,c)
	r.alloy(x-64,y-109,128,14)
	r.box(x-44,y-94,88,92,"031629b8")
	for j in 6:
		r.box(x-40+j*15,y-92,3,91,"36879566")
	r.plate(Rect2(x-24,y-82,48,38),INK,c)
	var d := -1 if up else 1
	for j in 2:
		var p := Vector2(x,y-69+j*12)
		r.draw_polyline(PackedVector2Array([p+Vector2(-10,-d*4),p+Vector2(0,d*4),p+Vector2(10,-d*4)]),Color(c),3)
	r.alloy(x-64,y,128,19)
	for j in 9:
		r.draw_line(Vector2(x-60+j*13,y+15),Vector2(x-53+j*13,y+4),Color(c),5)
	r.glow(x,y-44,67,"18ebfa36")

func paint(r,s:Vector2,y0:float):
	var ox:float = X-roundf(r.scroll)
	var oy:float = y0-roundf(r.camera_y)
	r.draw_set_transform(Vector2.ZERO)
	r.box(0,0,s.x,s.y,"00122666")
	r.draw_set_transform(Vector2(ox,oy))
	var top := -oy-100
	for x in [46,187,413,554]:
		r.beam(x-6,top,12,s.y+220,"19415a")
		for j in range(floori(top/48),ceili((top+s.y+160)/48)):
			r.alloy(x-8,j*48,16,10)
			r.box(x-2,j*48+13,3,23,"58cdde61")
	for x in [120,480]:
		r.box(x-6,top,4,s.y+220,"020f20")
		r.box(x+3,top,4,s.y+220,"32627a")
	for i in 7:
		var y := height(i)
		if y+oy< -60 or y+oy>s.y+240: continue
		r.plate(Rect2(237,y-191,126,56),"031727de","35778a",8)
		r.centered(237,y-172,126,"Я Р У С",11,ICE)
		r.centered(237,y-143,126,"%02d  /  06" % i,24,GREEN if i<=level else ICE)
		for edge in [0,345]:
			var width := 810 if i==TOP and edge==345 else 255
			for dx in range(0,width-14,32):
				r.alloy(edge+dx,y,mini(32,width-dx),21)
			r.box(edge,y,width,2,"c0ffff")
			for dx in range(10,width-30,65):
				r.lamp(edge+dx,y+15,14,GREEN if i<=level else GOLD)
			for dx in range(6,width-50,60):
				r.draw_line(Vector2(edge+dx,y+22),Vector2(edge+dx+44,y+51),Color("183752"),6)
				r.draw_line(Vector2(edge+dx+44,y+51),Vector2(edge+dx+60,y+22),Color("306079"),5)
			r.beam(edge,y+46,width,9,"2d5372")
		if i<TOP and not (target>=0 and mini(level,target)==i):
			var dock := i+1 if level>i else i
			if dock==i: cabin(r,side(i),y,true,not (i in [2,4] and not (unlocked & (1<<i))))
		if i>0 and level>=i and not (target>=0 and maxi(level,target)==i):
			cabin(r,side(i-1),y,false,false)
	if target>=0:
		cabin(r,ride_x,r.bot.position.y+15,target>level,true)
	if level in [3,4]:
		for slab in pads:
			var a:Vector2 = slab.position-Vector2(X,0)
			r.alloy(a.x,a.y,slab.size.x,13)
			r.box(a.x,a.y,slab.size.x,2,"5dc5e9")
	if level==TOP:
		finale(r,height(TOP))
	r.draw_set_transform(r.bot.position.round()+Vector2(ox-X,oy),0,Vector2(r.face,1))
	r.avatar()
	r.draw_set_transform(Vector2.ZERO)
	if r.stopped and not r.won:
		r.selection(s)
	elif r.won:
		r.result_hud(s)
	elif ending>0:
		r.box(0,0,s.x,s.y,Color(0.35,1,0.87,0.16*maxf(0,1-ending)))
		r.plate(Rect2(s.x/2-215,40,430,68),"031827eb",GREEN,10)
		r.centered(s.x/2-215,68,430,"Ремцех пробуждается" if ending<2 else "Питание восстановлено",20,GREEN)
		r.centered(s.x/2-215,92,430,"Запуск магистрали…" if ending<2 else "Следующий мир  •  Реактор",13,ICE)
	elif editing:
		console(r,s)
	else:
		r.hud(s,y0)
		var d := near(r)
		if d:
			var p := control(r)
			r.draw_circle(p,35,Color(INK))
			r.draw_arc(p,33,0,TAU,48,Color(GREEN),2,true)
			r.centered(p.x-34,p.y+5,68,"Пульт" if d>0 and needs_key() else "Вверх" if d>0 else "Вниз",13,GREEN)
		var msg := ""
		if flash>0: msg = "Тайный ход  •  найден" if secret and level==4 and not r.deaths else "Снова на площадке"
		elif target>=0: msg = "Грузовой лифт    %02d   →   %02d" % [level,target]
		elif level==6: msg = "Перепрыгни импульсы и дойди до ворот"
		elif level==0 and r.bot.position.x<X+68: msg = "←  Назад в Ремцех"
		elif d>0: msg = "Настрой пульт" if needs_key() else "Нажми «Вверх»"
		else: msg = "Перепрыгни на правую площадку  →" if level%2==0 else "←  Перепрыгни на левую площадку"
		if not r.music.diagnostics:
			r.plate(Rect2(s.x/2-168,47,336,27),"031928ec","36758c")
			r.centered(s.x/2-168,65,336,msg,13,ICE)

func console(r,s:Vector2):
	var x := s.x/2
	var y := s.y/2
	r.box(0,0,s.x,s.y,"000c1dcc")
	r.plate(Rect2(x-218,y-134,436,264),"041a2cf9",GREEN,14)
	r.centered(x-210,y-106,420,"СИНХРОНИЗАЦИЯ   /   %02d" % level,15,GREEN)
	r.centered(x-212,y-77,424,"Повтори два сигнала" if level==2 else "Сдвинь оба сигнала на одну долю вправо",16,ICE)
	for i in 4:
		var rect := cell(s,i)
		var on := bool(draft & (1<<i))
		r.plate(Rect2(rect.position.x+9,y-56,62,20),GOLD if code & (1<<i) else "102d42","376075",3)
		r.plate(rect,GREEN if on else "092941",GREEN if on else ICE)
		r.centered(rect.position.x,y+24,80,str(i+1),22,INK if on else ICE)
		if r.music.cursor%8/2==i:
			r.box(rect.position.x+5,y-23,70,3,GREEN)
	r.centered(x-200,y+65,400,tip if tip else ("После четвёртой идёт первая" if level==4 else "Запомни рисунок для четвёртого яруса"),12,GOLD)
	r.plate(Rect2(x-90,y+74,180,44),INK,"4f899d")
	r.centered(x-90,y+101,180,"Закрыть",14,ICE)

func finale(r,y):
	for i in 2:
		var x := 670+i*200
		var on := lit(r,i) and ending<=0
		var c := "ff633f" if on else GREEN
		r.alloy(x-29,y-8,58,18)
		r.lamp(x-19,y-9,38,c)
		if on:
			for k in 6:
				r.draw_line(Vector2(x-19+7*k,y-9),Vector2(x-19+7*k,y-37+4*sin(k+r.elapsed*14)),Color(c),3)
			r.glow(x,y-24,48,"ff643789")
		for k in 4:
			var pattern := code if i==0 else ((code<<1)&15)|(code>>3)
			r.box(x-41+k*21,y-103,18,8,GOLD if pattern & (1<<k) else "305674")
			if r.music.cursor%8/2==k: r.box(x-41+k*21,y-91,18,3,GREEN)
	r.alloy(995,y-192,157,191)
	r.box(1006,y-181,135,180,"052130")
	var opening := smoothstep(0.6,3.8,ending)
	r.glow(1073,y-73,123,"58ffdfaa")
	for d in [-1,1]:
		var w := roundi(64*(1-opening))
		if w>=8: r.alloy(1009 if d<0 else 1137-w,y-143,w,141)
		for j in 8:
			r.lamp(1062+d*64,y-135+j*17,20,GREEN if ending*3>j else GOLD)
	r.plate(Rect2(1007,y-180,133,33),INK,GREEN)
	r.centered(1007,y-158,133,"Р Е А К Т О Р",15,GREEN)
