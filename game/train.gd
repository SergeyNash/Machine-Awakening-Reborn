extends "res://reactor.gd"

const CYAN = "69eeff"
const AMBER = "ffa940"
const CAR = 760
var distance := 0.0

func _init():
	world_id = 4
	title = "Разгон"
	store_path = "user://train14.cfg"
	NAMES_R = ["Крыша","Салон","Ходовая"]
	COLORS = [CYAN,"f5c377","bd9fff"]
	BOUNDS = [[100,3660],[100,4510],[100,3660]]
	LINKS = [[330,1],[550,0],[1030,1],[1790,0],[2010,1],[2560,0],[3190,1],[3480,0]]
	NODES = [[1350,0,1,"А • АНТЕННА"],[2740,2,2,"Н • НАСОС"],[2910,1,4,"С • СТРЕЛКА"],[4340,1,8,"К • КАБИНА"],[260,0,16,"ПАМЯТЬ I"],[3480,2,32,"ПАМЯТЬ II"]]
	WALLS = [[1360,1,0],[2430,1,1],[3630,1,4],[3220,0,2]]
	TRAPS = [[0,1030,4,0],[0,2010,6,4],[0,2810,6,2],[1,1170,2,0],[1,4070,7,0],[2,1280,1,3],[2,1770,2,0],[2,2530,5,3]]
	PITS = []
	for n in 3:
		for i in range(1,6 if n==1 else 5): PITS.append([n,i*CAR])
	symbols = {1:"А",2:"Н",4:"С",8:"К",16:"I",32:"II"}
	legend = "А Антенна    Н Насос    С Стрелка    К Кабина"
	messages = {1:"Сигнал принят • открыт проход в салоне",2:"Насос работает • путь по крыше открыт",4:"Стрелка переведена • в кабину!",8:"Поезд на запасном пути"}
	memories = ["Запись проводника. Все дети в шестом вагоне.", "Кто-то открыл шлюзы, когда мы были в пути."]
	ending_line = "За стеклом вода. Под ней мигают окна города."

func objective()->String:
	match flags&7:
		0: return "Антенна А наверху • насос Н внизу"
		1: return "Включи насос Н под вагоном 04"
		2: return "Включи антенну А на крыше вагона 02"
		3: return "Переведи стрелку С в салоне"
	return "В кабину К • вагон 06"

func pattern()->Array:
	match task:
		1: return [0,3,6]
		2: return [0,1,4,5]
		4: return [1,3,5,7]
	return [0,2,3,5,6]

func _physics_process(dt):
	if not stopped and not map_open and not task:
		distance += dt*(230+count_bits(flags&7)*60)*(1-smoothstep(0,2.4,reboot))
	super._physics_process(dt)

func safe_start(p)->bool:
	var t := fposmod(beat+p[3],8)
	return t>=3.8 and t<4.35 if p[2]>=6 else t>=3 and t<4.25

func tracks(p)->Array:
	var t := fposmod(beat+p[3],8)
	var result := []
	for i in (2 if p[2]>=6 else 1):
		var length := 1.65 if p[2]==7 else 2.45 if p[2]==6 else 3.0
		var phase := t-i*(2.15 if p[2]==7 else 1.35)
		if phase>=0 and phase<length:
			result.append(p[1]+106-212*phase/length)
	return result

func moving_hit()->bool:
	for p in TRAPS:
		if p[0]!=row or p[2]<4: continue
		for x in tracks(p):
			if absf(bot.position.x-x)<24 and (p[2] in [4,6] or bot.position.y>floor_at(row)-45): return true
	return false

func map_pos(x,n)->Vector2:
	return Vector2(59+x*0.109,90+n*66)

func diagram(s):
	super.diagram(s)
	draw_set_transform((s-Vector2(600,360))/2)
	for i in 6:
		var x := 59+(i+0.5)*CAR*0.109
		centered(x-26,65,52,"%02d"%(i+1),11,CYAN)
		if i: box(x-42,71,1,170,"99cbff48")
	draw_set_transform(Vector2.ZERO)

func tunnel(s):
	box(0,0,s.x,s.y,"030b1d")
	for i in range(-1,ceili(s.x/190)+2):
		var x := i*190-fposmod(distance*0.28+view.x*0.19,190)
		box(x,0,182,s.y,"10223a")
		for j in 9:
			box(x+8,12+j*41,164,37,"142840")
			box(x+20,15+j*41,138,2,"33506a")
	for i in range(-1,ceili(s.x/370)+2):
		var x := i*370-fposmod(distance+view.x*0.7,370)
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

func car_body(i:int,n:int):
	var left := i*CAR+48
	var y := floor_at(n)
	var c:String = COLORS[n]
	var w:int = mini(CAR-96,BOUNDS[n][1]-left)
	if w<10: return
	if n==1:
		box(left,y-306,w,306,"05172ab5")
		for j in 5:
			var x := left+14+j*130
			plate(Rect2(x,y-161,111,85),"1326315a","628ca6",10)
			box(x+3,y-151,105,4,"93f9ff")
			box(x+7,y-87,97,5,"093143")
			beam(x+112,y-238,13,238,"314357")
			box(x+58,y-155,4,72,"5e96ac")
			alloy(x+6,y-54,98,17)
			box(x+6,y-66,98,11,"355a7b")
		alloy(left,y-246,w,30)
		box(left,y-219,w,3,c)
	elif n==2:
		for j in 4:
			var x := left+79+j*164
			if x>left+w: break
			chrome(x-9,y-270,18,187)
			ring(Vector2(x,y-112),66,"7d91bb",distance/55)
			draw_line(Vector2(x,y-112),Vector2(x+35*cos(distance/55),y-112+35*sin(distance/55)),Color("162b46"),10)
		box(left,y-94,w,10,"354763")
		box(left,y-91,w,2,"abace4")
	else:
		for k in range(22,w-20,91):
			box(left+k,y-29,52,29,"0a2236")
			for j in 6: box(left+k+4+j*8,y-25,4,21,"3a5b74")
	box(left,y,w,106,"07162a")
	alloy(left,y,w,21)
	box(left,y,w,3,c)
	for j in range(6,w-54,66):
		box(left+j,y+24,60,35,"24425b")
		box(left+j+5,y+29,50,24,"112435")
		lamp(left+j+10,y+30,20,c)
	box(left,y+62,w,4,c)
	for end in [left,left+w-10]:
		for j in 4: box(end,y+5+j*15,10,9,AMBER)
	if left>100:
		box(left-96,y+64,96,10,"051220")
		for j in 6: box(left-94+j*16,y+66,9,4,AMBER)
		for j in 3:
			var a := Vector2(left-76+j*25,y+18)
			draw_polyline(PackedVector2Array([a+Vector2(-6,4),a+Vector2(0,-3),a+Vector2(6,4)]),Color(AMBER),2)

func trap_art(p):
	if p[2]<4:
		super.trap_art(p)
		return
	var x:int = p[1]
	var y := floor_at(p[0])
	var t := fposmod(beat+p[3],8)
	var c := MINT if safe_start(p) else RED if t<(3.8 if p[2]>=6 else 3.0) else GOLD
	var high:bool = p[2] in [4,6]
	for j in range(-108,108,18): box(x+j,y-4,10,4,c)
	for dx in [-110,110]:
		box(x+dx,y-50,3,48,c+"88")
		glow(x+dx,y-24,28,c+"99")
	if p[2]>=6:
		for i in 2:
			lamp(x-24+27*i,y-111,21,GOLD if t<i*(2.15 if high==false else 1.35) or t>6.5 else c)
	for bx in tracks(p):
		if high:
			chrome(bx-14,y-290,28,277)
			for k in 9: box(bx-13,y-25-k*25,26,10,"ff4629")
			alloy(bx-19,y-27,38,19)
			lamp(bx-15,y-15,30,RED)
		else:
			glow(bx,y-17,50,"ff542daa")
			box(bx,y-19,51,5,"ff8635")
			draw_colored_polygon(PackedVector2Array([Vector2(bx-15,y-16),Vector2(bx+11,y-26),Vector2(bx+11,y-6)]),Color("fff6bb"))
	var hint := "БЕГИ" if c==MINT else "ЖДИ"
	sign_at(x,y-127,("БАЛКА" if high else "ЗАЛП")+(" ×2 " if p[2]>=6 else " • ")+hint,c,146)
	box(x-65,y-120,130,4,"061324")
	box(x-65,y-120,130*(1-t/8),4,c)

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
	tunnel(s)
	draw_set_transform(-view.round())
	for n in 3:
		var y := floor_at(n)
		if y<view.y-110 or y>view.y+s.y+310: continue
		for i in 6:
			if i*CAR>view.x+s.x or (i+1)*CAR<view.x: continue
			car_body(i,n)
	for l in LINKS:
		var x:int = l[0]
		if absf(x-view.x-s.x/2)>s.x/2+85: continue
		var y := floor_at(l[1])
		for k in [-49,46]: chrome(x+k,y,5,HEIGHT)
		if ride_to>=0 and bot.position.x==x:
			tower.cabin(self,x,bot.position.y+15,ride_to<row,true)
		else:
			tower.cabin(self,x,y,false,true)
			tower.cabin(self,x,y+HEIGHT,true,true)
	for w in WALLS:
		var x:int = w[0]
		var y := floor_at(w[1])
		var unlocked := bool(w[2]&flags)
		var h := 82 if unlocked else 299
		alloy(x-18,y-299,36,h)
		for j in range(0,h-10,22): lamp(x-13,y-296+j,26,MINT if unlocked else RED)
		if not unlocked: sign_at(x,y-112,"Нужен "+symbols[w[2]] if w[2] else "Обход",GOLD,96)
	for p in TRAPS:
		if absf(p[1]-view.x-s.x/2)<s.x/2+128: trap_art(p)
	for n in NODES:
		if absf(n[0]-view.x-s.x/2)<s.x/2+130: machine_at(n)
	draw_set_transform((bot.position-view).round(),0,Vector2(face,1))
	avatar()
	draw_set_transform(Vector2.ZERO)

func location_text()->String:
	return "%02d • %s" % [1+floori(bot.position.x/CAR),NAMES_R[row]]
