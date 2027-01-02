extends "res://reactor.gd"

const CYAN = "69eeff"
const AMBER = "ffa940"
const CAR = 760
var rail := preload("res://railway.gd").new()
var guards := preload("res://security.gd").new()
var points := preload("res://turnout.gd").new()
var distance := 0.0

func _init():
	world_id = 4
	home = Vector2i(190,1)
	guards.units.resize(6)
	for i in 6:
		var u = guards.units[i]
		u.row = [1,0,1,1,2,0][i]
		u.x = [3480,3390,4980,478,657,833][i]
		u.guard = false
		u.hp = 2
		u.turret = i==0
	title = "Разгон"
	store_path = "user://train14.cfg"
	NAMES_R = ["Крыша","Салон","Ходовая"]
	COLORS = [CYAN,"f5c377","bd9fff"]
	BOUNDS = [[100,5170],[100,6010],[100,5170]]
	LINKS = [[330,1],[550,0],[1030,1],[1790,0],[2010,1],[2560,0],[3190,1],[3580,0],[3970,1],[4750,0],[5150,1]]
	NODES = [[1350,0,1,"А • АНТЕННА"],[2740,2,2,"Н • НАСОС"],[4180,1,4,"С • СТРЕЛКА"],[5840,1,8,"К • КАБИНА"],[2140,1,16,"06 • ЗАПИСЬ"],[3480,2,32,"ПАМЯТЬ II"]]
	WALLS = [[1360,1,0],[2430,1,1],[4400,1,4],[3220,0,2]]
	TRAPS = [[0,1030,4,0],[0,2010,6,4],[0,2810,6,2],[1,1170,2,0],[0,4170,7,0],[1,5520,7,0],[2,4300,2,0],[2,1280,1,3],[2,1770,2,0],[2,2530,5,3]]
	PITS = []
	for n in [0,2]:
		for i in range(1,7): PITS.append([n,i*CAR])
	symbols = {1:"А",2:"Н",4:"С",8:"К",16:"I",32:"II"}
	legend = "А Антенна    Н Насос    С Стрелка    К Кабина"
	messages = {1:"Сигнал принят • открыт проход в салоне",2:"Насос работает • путь по крыше открыт",4:"Обход готов • подтверди в кабине К",8:"Поезд на запасном пути"}
	memories = ["Запись проводника. Все дети в шестом вагоне.", "Кто-то открыл шлюзы, когда мы были в пути."]
	ending_line = "Дети в укрытии. За окнами прибывает вода."

func objective()->String:
	match flags&7:
		0: return "Антенна А наверху • насос Н внизу"
		1: return "Включи насос Н под вагоном 05"
		2: return "Включи антенну А на крыше вагона 07"
		3: return "Переведи стрелку С • вагон 03"
	return "В кабину К • локомотив 01"

func pattern()->Array:
	match task:
		1: return [0,3,6]
		2: return [0,1,4,5]
		4: return [1,3,5,7]
	return [0,2,3,5,6]

var volley := preload("res://volley.gd").new()

func restore():
	if home==Vector2i(530,2) and flags==0: home = Vector2i(190,1)
	volley.reset()
	guards.reset()
	super.restore()

func _physics_process(dt):
	if task in [1,2,4] and not stopped and points.travel>=0:
		points.travel += dt
		if points.travel>=1.8: activate_node()
	if not stopped and not map_open and not task:
		if ride_to>=0:
			volley.reset()
			guards.reset()
		elif cooldown<=0 and reboot<=0:
			music.tick()
			var inside := false
			for p in TRAPS:
				if p[0]==row and p[2] in [5,7]:
					var double:bool = p[2]==7
					inside = inside or absf(bot.position.x-p[1])<=(245 if double else 135)
			volley.advance(inside,3 if row==1 else 4,get_viewport_rect().size.x,music.cursor+music.phase)
		distance += dt*(230+count_bits(flags&7)*60)*(1-smoothstep(0,2.4,reboot))
	super._physics_process(dt)
	if reboot>0: won = reboot>=4.2

func interaction_hint()->String:
	if row==1 and absf(bot.position.x-682)<105: return "Прыгай через груз"
	if extra_action()!="": return "Верни питание двери"
	if node_here()==4 and flags&4: return "Пульт • повторить стрелки"
	if link()>=0: return "Люк • "+("на крышу" if link()==0 else "под вагон" if link()==2 else "в салон")
	if row==1 and bot.position.x<300: return "Верхний и нижний пути через люки"
	if guards.hint(self)!="": return "Огонь • целься по ходу движения"
	if row==0 and approach(): return "Тоннель • дождись прохода балок"
	if row==1 and bot.position.x>5300: return "Мост разрушен • к пульту К"

	for u in volley.shots:
		if u*volley.width>=bot.position.x-view.x-23:
			return "Стрелы справа • каждые %d доли" % volley.interval
	return ""

func moving_hit()->bool:
	return guards.hit or train_hit() or (bot.position.y>floor_at(row)-45 and volley.hits(bot.position.x-view.x))

func map_pos(x,n)->Vector2:
	return Vector2(59+x*0.079,90+n*66)

func diagram(s):
	super.diagram(s)
	draw_set_transform((s-Vector2(600,360))/2)
	for i in 8:
		var x := 59+(i+0.5)*CAR*0.079
		centered(x-26,65,52,"%02d"%(8-i),11,CYAN)
		if i: box(x-30,71,1,170,"99cbff48")
	draw_set_transform(Vector2.ZERO)

var tunnel_tile:ImageTexture
var tile_height := 0

func tunnel(s):
	if tile_height!=ceili(s.y):
		tile_height = ceili(s.y)
		var img := Image.create(190,tile_height,false,Image.FORMAT_RGBA8)
		img.fill(Color("030b1d"))
		img.fill_rect(Rect2i(0,0,182,tile_height),Color("10223a"))
		for j in 9:
			img.fill_rect(Rect2i(8,12+j*41,164,37),Color("142840"))
			img.fill_rect(Rect2i(20,15+j*41,138,2),Color("33506a"))
		tunnel_tile = ImageTexture.create_from_image(img)
	var offset := fposmod(distance*0.28+view.x*0.19,190)
	for i in range(ceili(s.x/190)+1):
		draw_texture(tunnel_tile,Vector2(i*190-offset,0))
	for i in range(-1,ceili(s.x/370)+2):
		var x := i*370-fposmod(distance+view.x*0.7,370)
		if x+271<0 or x-17>s.x: continue
		beam(x,0,35,410,"20344b")
		for j in 4:
			box(x-17,60+j*90,62,7,"081527")
			box(x+4,35+j*90,27,6,"ffc666")
		for j in 2:
			var y := 100+j*160
			box(x+52,y,201,4,"52deff")
			box(x+56,y+5,186,1,"ffffff")
			glow(x+135,y,136,"39bfff63")
	for i in 28:
		var x := fposmod(i*129-distance*(1.3+i%3),s.x+130)-130
		box(x,14+i*12,32+i%5*20,1,"a6d9fd44")

func car_body(i:int,n:int,s):
	var left := i*CAR+48
	var y := floor_at(n)
	var c:String = COLORS[n]
	var w:int = mini(CAR-96,BOUNDS[n][1]-left)
	if w<10: return
	if n==1 and y-306<view.y+s.y:
		box(left,y-306,w,306,"05172ab5")
		for j in 5:
			var x := left+14+j*130
			if x+132<view.x or x>view.x+s.x: continue
			plate(Rect2(x,y-161,111,85),"1326315a","628ca6",10)
			box(x+3,y-151,105,4,"93f9ff")
			box(x+7,y-87,97,5,"093143")
			beam(x+112,y-238,13,238,"314357")
			box(x+58,y-155,4,72,"5e96ac")
			alloy(x+6,y-54,98,17)
			box(x+6,y-66,98,11,"355a7b")
		alloy(left,y-246,w,30)
		box(left,y-219,w,3,c)
		rail.fittings(self,i,left,y)
	elif n==2 and y-270<view.y+s.y:
		for j in 4:
			var x := left+79+j*164
			if x>left+w: break
			if x+78<view.x or x-78>view.x+s.x: continue
			chrome(x-9,y-270,18,187)
			if y-180>view.y+s.y or y-44<view.y: continue
			wheel(Vector2(x,y-112))
			if fx:
				for k in 6:
					var f := fposmod(distance/110+0.173*k,1)
					box(x-95*f,y-48-36*f*(1-f),6,2,"ffb938")
			draw_line(Vector2(x,y-112),Vector2(x+35*cos(distance/55),y-112+35*sin(distance/55)),Color("162b46"),10)
		box(left,y-94,w,10,"354763")
		box(left,y-91,w,2,"abace4")
	elif n==0:
		for k in range(22,w-20,91):
			if left+k+52<view.x or left+k>view.x+s.x: continue
			box(left+k,y-29,52,29,"0a2236")
			for j in 6: box(left+k+4+j*8,y-25,4,21,"3a5b74")
	if y>view.y+s.y: return
	box(left,y,w,106,"07162a")
	alloy(left,y,w,21)
	box(left,y,w,3,c)
	for j in range(6,w-54,66):
		if left+j+70<view.x or left+j-12>view.x+s.x: continue
		box(left+j,y+24,60,35,"24425b")
		box(left+j+5,y+29,50,24,"112435")
		lamp(left+j+10,y+30,20,c)
	box(left,y+62,w,4,c)
	for end in [left,left+w-10]:
		for j in 4: box(end,y+5+j*15,10,9,AMBER)
	if left>100:
		if n==1:
			alloy(left-96,y,96,20)
			box(left-96,y,96,3,AMBER)
		box(left-96,y+64,96,10,"051220")
		for j in 6: box(left-94+j*16,y+66,9,4,AMBER)
		for j in 3:
			var a := Vector2(left-76+j*25,y+18)
			draw_polyline(PackedVector2Array([a+Vector2(-6,4),a+Vector2(0,-3),a+Vector2(6,4)]),Color(AMBER),2)

func machine_at(n):
	if n[2]>8:
		super.machine_at(n)
		return
	var x:int = n[0]
	var y := floor_at(n[1])
	var c := MINT if flags&n[2] else GOLD
	if n[2]==1:
		chrome(x-8,y-136,16,136)
		for j in 3:
			draw_arc(Vector2(x,y-75),28+j*17,PI*1.1,PI*1.9,25,Color(c),3,true)
		glow(x,y-75,62,c)
	elif n[2]==8:
		plate(Rect2(x-107,y-155,214,155),"0b192c","619ac2",18)
		for j in 2:
			plate(Rect2(x-94+j*97,y-140,90,77),"155378","69ecff",8)
			for k in 6: box(x-90+j*97+fposmod(k*31-distance,61),y-128+k*10,19,2,"a0fcff")
		alloy(x-98,y-52,196,51)
		for j in 8: lamp(x-88+j*22,y-45,13,c)
	else:
		ring(Vector2(x,y-78),52,c,elapsed)
		if n[2]==4:
			var d := -1 if flags&4 else 1
			draw_line(Vector2(x,y-46),Vector2(x+d*38,y-112),Color("ffffff"),6)
	alloy(x-40,y-24,80,24)
	lamp(x-32,y-17,64,c)
	sign_at(x,y-158,n[3],c,160)

func landscape(s):
	if bot.position.x>1850 and bot.position.x<3060: tunnel(s)
	else: rail.outside(self,s)
	draw_set_transform(-view.round())
	for n in 3:
		var y := floor_at(n)
		if y<view.y-110 or y>view.y+s.y+310: continue
		for i in 8:
			if i*CAR>view.x+s.x or (i+1)*CAR<view.x: continue
			car_body(i,n,s)
	for l in LINKS:
		var x:int = l[0]
		if absf(x-view.x-s.x/2)>s.x/2+85: continue
		var y := floor_at(l[1])
		if y+HEIGHT<view.y-40 or y>view.y+s.y+120: continue
		for k in [-22,18]: chrome(x+k,y,5,HEIGHT)
		for j in range(10,HEIGHT,18): box(x-18,y+j,36,4,"76a8bb")
		for end in [0,1]:
			var h:int = y+end*HEIGHT
			alloy(x-43,h,86,16)
			for j in 6: box(x-38+j*13,h+3,9,7,MINT)
			sign_at(x,h-63,"↑" if end else "↓",MINT,44)
	for w in WALLS:
		var x:int = w[0]
		var y := floor_at(w[1])
		if x<view.x-64 or x>view.x+s.x+64 or y<view.y or y>view.y+s.y+300: continue
		var unlocked := bool(w[2]&flags)
		var h := 82 if unlocked else 299
		alloy(x-18,y-299,36,h)
		for j in range(0,h-10,22): lamp(x-13,y-296+j,26,MINT if unlocked else RED)
		if not unlocked: sign_at(x,y-112,"Нужен "+symbols[w[2]] if w[2] else "Обход",GOLD,96)
	for p in TRAPS:
		if p[2] in [5,7]:
			if row==p[0] and absf(p[1]-view.x-s.x/2)<s.x/2+90:
				sign_at(p[1],floor_at(row)-120,"ДВА ПРЫЖКА" if p[2]==7 else "ПРЫГАЙ",AMBER,144)
			continue
		if view.y-12<=floor_at(p[0]) and floor_at(p[0])<=view.y+s.y+324 and absf(p[1]-view.x-s.x/2)<s.x/2+128: trap_art(p)
	for n in NODES:
		if view.y-12<=floor_at(n[1]) and floor_at(n[1])<=view.y+s.y+224 and absf(n[0]-view.x-s.x/2)<s.x/2+130: machine_at(n)
	if row==1 and view.x<990:
		var fy := floor_at(1)
		var cx := cargo_x()
		plate(Rect2(cx-22,fy-33,44,33),"642818",AMBER,4)
		for j in 4: draw_line(Vector2(cx-20+j*10,fy-4),Vector2(cx-13+j*10,fy-27),Color(GOLD),4)
		alloy(867,fy-74,38,74)
		lamp(873,fy-64,26,GOLD if WALLS.has([1360,1,0]) else MINT)
		sign_at(886,fy-85,"ДВЕРЬ",GOLD,84)
	guards.paint(self)
	volley.draw(self,view.x,floor_at(row)-20)
	draw_set_transform((bot.position-view).round(),0,Vector2(face,1))
	avatar()
	draw_set_transform(Vector2.ZERO)

func location_text()->String:
	return "%02d • %s" % [8-floori(bot.position.x/CAR),NAMES_R[row]]

func wheel(p:Vector2):
	draw_circle(p,66,Color("080f24"))
	draw_circle(p,62,Color("7d91bb"),false,5)
	draw_circle(p,44,Color("456186"),false,3)
	for j in 6:
		var v := Vector2.from_angle(distance/55+j*TAU/6)
		draw_line(p+v*15,p+v*56,Color("697b99"),6)
	draw_circle(p,17,Color("7d91bb"))
	draw_circle(p,10,Color("fffbe6"))

func mini_pos(x,n)->Vector2:
	return Vector2(inset+8+x*0.0164,13+18*n)

func focus()->Vector2:
	var s := get_viewport_rect().size
	var y := floor_at(row)-15.0 if ride_to<0 else bot.position.y
	return Vector2(clampf(bot.position.x-s.x/2,0,maxf(0,6080-s.x)),y-s.y/2-60+sin(distance/17)*0.85)

func can_fire()->bool:
	return not task and not stopped and not map_open and not won and ride_to<0 and cooldown<=0 and reboot<=0

func walk(dt):
	if row==1 and absf(bot.position.x-cargo_x())<33 and bot.position.y>floor_at(1)-46:
		bot.position.x = cargo_x()+(-33 if bot.position.x<cargo_x() else 33)
		bot.velocity.x = 0
	guards.tick(self,dt)
	super.walk(dt)

func steer(d:int,dt:float):
	super.steer(d,dt)
	if row==0 and d>0: bot.velocity.x = minf(bot.velocity.x,205-count_bits(flags&7)*2)

func touch(id,pos,down):
	if reboot>0 and not won: return
	if task in [1,2,4] and not stopped:
		if down: points.tap(self,pos-points.origin(self))
		return
	if down and can_fire() and pos.distance_to(guards.button(self))<36:
		held.erase(id)
		guards.fire(self)
		return
	super.touch(id,pos,down)

func back_requested():
	if task in [1,2,4] and points.travel>=0 and not stopped: return
	super.back_requested()

func _input(e):
	if reboot>0 and not won: return
	if e is InputEventKey and not stopped:
		if task in [1,2,4]:
			if e.pressed and not e.echo and e.keycode==KEY_ESCAPE: back_requested()
			return
		if e.keycode==KEY_X and e.pressed and not e.echo and can_fire():
			guards.fire(self)
			return
	super._input(e)

func _draw():
	if reboot>0 and not stopped and not won:
		rail.escape(self,get_viewport_rect().size,reboot)
		return
	if task in [1,2,4] and not stopped:
		points.draw(self)
		return
	super._draw()
	if can_fire():
		guards.reticle(self)
		if row==0 and approach():
			for x in [inset+19,get_viewport_rect().size.x-inset-19]:
				lamp(x-12,96,24,RED if int(beat*2)%2==0 else GOLD)

func approach()->bool:
	for p in TRAPS:
		if p[0]==0 and p[2] in [4,6] and absf(p[1]-bot.position.x)<268: return true
	return false

func _ready():
	super._ready()
	var cfg := ConfigFile.new()
	if flags&8: return
	if cfg.load(store_path)==OK and not int(cfg.get_value("r","flags",0))&8:
		guards.disabled = int(cfg.get_value("r","enemies",0))&63
		if cfg.get_value("r","door",false): open_door()

func save_extra(cfg:ConfigFile):
	cfg.set_value("r","enemies",guards.disabled)
	cfg.set_value("r","door",not WALLS.has([1360,1,0]))

func open_door():
	WALLS.erase([1360,1,0])
	route_flags = -1

func extra_action()->String:
	return "Дверь" if row==1 and absf(bot.position.x-886)<55 and WALLS.has([1360,1,0]) else ""

func interact():
	var id := node_here()
	if id==4 and flags&4 and not task and ride_to<0 and cooldown<=0 and bot.is_on_floor():
		task = 4
		held.clear()
		bot.velocity = Vector2.ZERO
		jump = 0
	else: super.interact()
	if task in [1,2,4]: points = preload("res://turnout.gd").new(task)

func activate_node():
	if task==4 and flags&4:
		task = 0
		say("Обход уже включён")
		return
	super.activate_node()

func terrain_action()->bool:
	if extra_action()=="": return false
	open_door()
	save_here(886)
	sound.play()
	say("Питание двери восстановлено")
	return true

func cargo_x()->float:
	return 682+19*sin(distance/145)

func action_label()->String:
	return "Стрелки" if node_here() in [1,2,4] else "Пульт"
