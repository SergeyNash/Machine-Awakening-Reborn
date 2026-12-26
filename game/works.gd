extends RefCounted

const AQUA = "43ffdb"
const AMBER = "ffb943"
const RED = "ff634c"
const START = 8940
const END = 9350
const HUB = Vector2(9630,157)
const GUN = 11100
const BEAMS = [11420,11670]
var phase := 0.0
var rail:StaticBody2D
var attached := false
var returning := false
var travelled := false
var head := Vector2(START,190)
var length := 0.0
var arm := Vector2.ZERO
var round_x := 0.0
var pulses := [false,false]
var warning := [false,false]

func setup(room):
	rail = StaticBody2D.new()
	room.add_child(rail)
	room.shape(rail,Vector2(232,16),true)
	sync(room)

func sync(room):
	phase = fposmod(room.music.cursor+room.music.phase,8.0)
	var u := smoothstep(0.7,3.8,phase)-smoothstep(4.7,7.8,phase)
	head = Vector2(lerpf(START,END,u),192-87*sin(PI*u))
	arm = HUB+Vector2.DOWN.rotated(phase*TAU/8)*99
	length = 232*(smoothstep(1,2,phase)-smoothstep(6.5,7.5,phase))
	rail.position = Vector2(9900+length-116,270)
	rail.collision_layer = int(length>0)
	round_x = GUN-60*phase
	for i in 2:
		var mask:int = room.active if i==0 else room.duo
		var k := floori(phase)
		pulses[i] = (mask & (1<<k))!=0 and room.music.phase<0.72
		warning[i] = (mask & (1<<((k+1)%8)))!=0 and room.music.phase>=0.35

func carry(r,dt)->bool:
	var b:CharacterBody2D = r.bot
	if travelled and not attached:
		if b.position.x>END or b.position.x<9300: return false
		b.position.x = END
		b.velocity.x = 0
		if b.is_on_floor() and phase>=3.8 and phase<4.7:
			attached = true
			returning = true
		else:
			return false
	if not attached and b.position.x>=START and b.position.x<9300:
		b.position.x = START
		b.velocity.x = 0
		if b.is_on_floor() and phase<0.7:
			attached = true
			returning = false
	if not attached:
		return false
	r.jump = 0
	b.velocity = Vector2.ZERO
	b.position = head+Vector2(0,55)
	r.scroll = lerpf(r.scroll,b.position.x-r.get_viewport_rect().size.x*0.39,1-exp(-10*dt))
	if (not returning and phase>=3.8 and phase<5) or (returning and (phase>=7.8 or phase<0.7)):
		b.position = Vector2(START-2 if returning else END+2,247)
		attached = false
		travelled = not returning
	return true

func push(b:CharacterBody2D,dt:float):
	var x := b.position.x
	if b.is_on_floor():
		if x>=7910 and x<8030 or x>=8460 and x<8580 and phase<2:
			b.velocity.y = -550
		if x>=10250 and x<10450:
			b.position.x += (106 if phase<4 else -106)*dt

func danger(p:Vector2)->bool:
	if p.distance_to(Geometry2D.get_closest_point_to_segment(p,HUB,arm))<25:
		return true
	if absf(p.x-10600)<24 and phase<3:
		return true
	if phase<4 and absf(p.x-round_x)<21 and absf(p.y-242)<25:
		return true
	for i in 2:
		if pulses[i] and absf(p.x-BEAMS[i])<13:
			return true
	return false

func contact(r)->bool:
	if r.bot.position.x<9400 or not danger(r.bot.position):
		return false
	r.failure(false)
	r.deaths += 1
	r.held.clear()
	r.jump = 0
	r.grace = 0
	r.bot.velocity = Vector2.ZERO
	r.recover()
	return true

func zone(x:float)->String:
	if x<8270: return "ТУРБИНА"
	if x<8790: return "ПАР"
	if x<9450: return "МАГНИТ"
	if x<9780: return "РОТОР"
	if x<10200: return "МОСТ"
	if x<10470: return "РЕВЕРС"
	if x<10700: return "РАЗРЯД"
	if x<11180: return "СТРЕЛА"
	if x<11720: return "ЛАЗЕРЫ"
	return "ВЫХОД"

func advice(x:float)->String:
	if x<9500: return "Дождись захвата под магнитом"
	if x<9780: return "Проходи, когда лопасть уходит вверх"
	if x<10200: return "Дождись полного выдвижения моста"
	if x<10700: return "Дождись, пока погаснет дуга"
	if x<11180: return "Перепрыгни стрелу или пережди залп"
	return "Проходи между ударами пульта"

func signboard(r,x,y,title,c,w=144):
	r.plate(Rect2(x-w/2,y,w,25),"031829ed",c,5)
	r.centered(x-w/2,y+17,w,title,11,c)

func paint(r):
	for x in [7970,8520]:
		if not r.onscreen(x-110,x+100): continue
		var steam:bool = x==8520
		var on:bool = not steam or phase<2
		var c := AQUA if on else AMBER
		r.alloy(x-59,262,118,36)
		for j in 8:
			r.box(x-54+j*14,266,10,26,"011524")
			r.box(x-53+j*14,270,8,2,c)
		if not steam:
			for dx in [-31,31]:
				var hub := Vector2(x+dx,289)
				r.draw_circle(hub,23,Color("021326"))
				for k in 6:
					var v := Vector2.RIGHT.rotated(TAU*(k/6.0+phase/2))
					r.draw_line(hub+v*5,hub+v.rotated(0.35)*20,Color("72caca"),6)
				r.draw_circle(hub,5,Color(AMBER))
		if on:
			for j in 11:
				var p := fposmod(j*0.371+phase*0.55,1)
				var a := Vector2(x-52+j*8,256-139*p)
				if steam:
					r.draw_circle(a,6+p*19,Color(0.74,0.98,1,0.42*(1-p)))
				else:
					r.draw_line(a,a+Vector2(0,-25),Color(0.3,1,0.96,0.7*(1-p)),2)
			for k in 3:
				var tip := Vector2(x,231-k*39-fposmod(phase,1)*18)
				r.draw_polyline(PackedVector2Array([tip+Vector2(-13,10),tip,tip+Vector2(13,10)]),Color(AQUA),3)
		signboard(r,x,83,"ПАР   ↑" if steam and on else "ЖДИ СТРУЮ" if steam else "ПОТОК   ↑",c,114)
	if r.onscreen(8860,9420):
		r.beam(8870,57,554,17,"275175")
		for i in 32:
			r.box(8890+i*16,60,8,3,"8ebdcc")
		var x := head.x
		var y := head.y
		r.chrome(x-8,68,16,y-68)
		r.alloy(x-38,53,76,23)
		r.alloy(x-36,y-14,72,25)
		for d in [-1,1]:
			r.alloy(x+24*d-10,y,20,28)
			r.lamp(x+24*d-9,y+24,18,AQUA)
		r.glow(x,y+30,54,AQUA)
		for k in 3:
			r.draw_arc(head+Vector2(0,12),17+k*6,0.65,2.49,18,Color(AQUA),1.5)
		if travelled and not attached:
			signboard(r,END+55,130,"← ОБРАТНО",AQUA,100)
		if not travelled and not attached:
			signboard(r,START-83,134,"ВСТАНЬ ПОД МАГНИТ",AMBER,162)
			r.lamp(START-19,259,38,AMBER)
		for n in 10:
			r.box(9010+n*30,302,16,2,"ff894a")
	if r.onscreen(9490,9760):
		r.chrome(9619,0,22,157)
		r.draw_arc(HUB,99,0,TAU,64,Color("3b7590"),2)
		for j in 32:
			var v := Vector2.DOWN.rotated(j*TAU/32)
			r.draw_line(HUB+v*92,HUB+v*98,Color(AMBER if j%4==0 else "5490a8"),3)
		var axis := (arm-HUB).normalized()
		var normal := axis.orthogonal()
		for j in 9:
			var a := axis.rotated(-0.09*j)
			r.draw_line(HUB+a*93,HUB+a.rotated(-0.09)*93,Color(1,0.28,0.08,0.6-j*0.06),4)
		r.draw_line(HUB,arm,Color("031321"),26)
		for d in [-1,1]:
			var v:Vector2 = normal*d
			r.draw_line(HUB+v*8,arm+v*7,Color("52718d"),6)
			r.draw_line(HUB+v*10,arm+v*9,Color("add3df"),2)
		for j in 6:
			var at := HUB+axis*(24+j*10)
			r.draw_line(at-normal*5,at+normal*5+axis*4,Color(AMBER if j%2==0 else "945a36"),4)
		for part in [[26,"031220"],[22,"779db4"],[18,"16283f"],[11,"070d21"],[7,AQUA],[4,"eaffff"]]:
			r.draw_circle(HUB,part[0],Color(part[1]))
		for j in 8:
			var pin := HUB+axis.rotated(j*TAU/8)*15
			r.draw_circle(pin,2,Color("b1d6db"))
		r.glow(arm.x,arm.y,50,"ff3b2577")
		for j in 10:
			var v := axis.rotated(j*TAU/10+phase*PI)
			r.draw_colored_polygon(PackedVector2Array([arm+v.rotated(-0.23)*13,arm+v*19,arm+v.rotated(0.31)*14]),Color("ff9460"))
		for part in [[15,"351423"],[13,RED],[10,"8b2422"],[7,"ffaf38"],[4,"fff5c3"]]:
			r.draw_circle(arm,part[0],Color(part[1]))
	if r.onscreen(9880,10150):
		r.box(9900,262,232,140,"021022")
		for i in range(0,int(length),29):
			var w := minf(29,length-i)
			if w>6:
				r.alloy(9900+i,262,w,22)
		if length>1:
			r.box(9900,262,length,3,AQUA if phase<5.5 else AMBER)
		signboard(r,10016,159,"ПЕРЕХОДИ" if phase>=2 and phase<3.6 else "МОСТ   /   ЖДИ",AQUA if phase>=2 and phase<3.6 else AMBER)
	if r.onscreen(10240,10460):
		var d := 1 if phase<4 else -1
		var c := AQUA if d==1 else AMBER
		r.box(10250,262,200,24,"041629")
		for j in 10:
			var p := Vector2(10258+fposmod(j*18+phase*d*36,180),274)
			r.draw_polyline(PackedVector2Array([p+Vector2(-5*d,-6),p+Vector2(3*d,0),p+Vector2(-5*d,6)]),Color(c),3)
		r.box(10250,262,200,2,c)
		signboard(r,10350,160,"РЕВЕРС   →" if d==1 else "РЕВЕРС   ←",c,115)
	if r.onscreen(10540,10660):
		var c := RED if phase<3 else AMBER if phase>=7 else AQUA
		r.chrome(10589,0,22,96)
		for y in [88,262]:
			r.alloy(10572,y,56,19)
			r.lamp(10583,y+8,34,c)
		if phase<3 or phase>=7:
			for i in 3:
				var p := Vector2(10600,106)
				for k in range(1,14):
					var q := Vector2(10600+sin(k*44+i*4+floor(phase*15))*11,106+12*k)
					if phase<3 or k<4:
						r.draw_line(p,q,Color("85dbff" if i else "ffcb76"),2)
					p = q
			r.glow(10600,170,96,"3b97ff83")
		signboard(r,10600,59,"РАЗРЯД" if phase<3 else "ИСКРЫ" if phase>=7 else "СВОБОДНО",c,116)
	if r.onscreen(10780,11170):
		var charging := phase>=7
		var recoil := 7*maxf(0,1-phase*3)
		r.chrome(GUN-8,0,16,209)
		r.alloy(GUN-23,191,46,26)
		r.alloy(GUN-3+recoil,212,37,48)
		r.chrome(GUN-8+recoil,227,29,30)
		r.box(GUN-9+recoil,235,22,14,"041123")
		for j in 3:
			r.lamp(GUN+14,217+j*7,14,AMBER if phase>=7+j*0.3 else "487a91")
		for j in 18:
			r.box(10860+j*13,242,7,2 if charging else 1,AMBER if charging else "ce77567a")
		if charging: r.glow(GUN-8,242,44,"ff7a3388")
		if phase<4:
			var p := Vector2(round_x,242)
			r.glow(round_x,242,34,"ff53269d")
			for j in 3:
				r.draw_line(p+Vector2(12,j*4-4),p+Vector2(29+j%2*14,j*4-4),Color("ff722c96"),2)
			r.box(round_x-6,239,21,6,"320d1b")
			r.box(round_x-6,241,21,2,"fff2aa")
			for d in [-1,1]:
				r.draw_colored_polygon(PackedVector2Array([p+Vector2(5,0),p+Vector2(12,7*d),p+Vector2(18,7*d),p+Vector2(13,0)]),Color("ff682e"))
				r.draw_colored_polygon(PackedVector2Array([p+Vector2(-16,0),p+Vector2(1,10*d),p+Vector2(-3,0)]),Color("ffecab" if d<0 else "ff6832"))
				r.draw_line(p+Vector2(-15,0),p+Vector2(1,10*d),Color("ff522a"),1.5)
		signboard(r,10944,136,"ПРЫГАЙ   ↑" if phase<4 else "ЗАЛП   ←" if phase>7 else "СВОБОДНО",AMBER if phase<4 or phase>7 else AQUA)
	for i in 2:
		var x:int = BEAMS[i]
		if not r.onscreen(x-100,x+100): continue
		var c := RED if pulses[i] else AMBER if warning[i] else AQUA
		r.chrome(x-9,0,18,118)
		r.alloy(x-26,92,52,29)
		for y in [116,262]:
			r.lamp(x-16,y,32,c)
		if pulses[i]:
			r.box(x-8,122,16,139,"ff373858")
			r.box(x-3,122,6,139,RED)
			r.box(x-1,122,2,139,"fffaca")
			r.glow(x,185,84,"ff483663")
		elif warning[i]:
			for k in 9:
				r.box(x-1,124+k*15,2,7,c)
		signboard(r,x,54,"ПУЛЬТ   0"+str(i+1),c,122)
		var pattern:int = r.active if i==0 else r.duo
		for k in 8:
			r.box(x-54+14*k,81,10,6,AMBER if pattern & (1<<k) else "24506a")
			if k==int(phase): r.box(x-54+14*k,89,10,2,"ffffff")
