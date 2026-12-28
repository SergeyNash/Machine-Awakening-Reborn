extends "res://reactor.gd"

const LIME = "caff59"
const ARC = "8dfaff"
const MAGNETS = [1480,3970,1990,3730,2710]
# Each pair of pylons shares one discharge. The last field needs a ground contact.
const FIELDS = [[1,1180,0],[0,2160,2],[0,2980,6],[1,3520,4],[2,1950,3],[3,1580,5],[4,2460,0],[4,3320,4],[3,3150,2],[2,3420,0],[2,3920,4]]
var flipped := false
var grounded := -1
var flash := -10.0

func _init():
	world_id = 7
	store_path = "user://surge17.cfg"
	title = "Всплеск"
	NAMES_R = ["Гроза","Катушки","Сеть","Кабели","Земля"]
	COLORS = ["e3ff75","99faff","bcff54","5aedcf","ffad63"]
	BOUNDS = [[380,4270],[450,4380],[170,4590],[390,4280],[320,4220]]
	LINKS = [[900,1],[1480,0],[3970,0],[2710,1],[1190,2],[1990,3],[3730,3],[2620,2],[680,3]]
	NODES = [[3410,0,1,"А • АНТЕННА"],[2910,4,2,"З • ЗЕМЛЯ"],[2360,2,4,"Ш • ШИНА"],[4370,2,8,"Я • К ЯДРУ"],[660,0,16,"ПАМЯТЬ I"],[980,4,32,"ПАМЯТЬ II"]]
	WALLS = [[1630,2,1],[3040,2,4],[2130,1,0],[2320,3,0]]
	PITS = [[0,1060],[0,2570],[1,3100],[3,3530],[4,1510]]
	TRAPS = [[0,1780,2,0],[1,2420,1,3],[3,920,1,6],[4,1190,2,0]]
	symbols = {1:"А",2:"З",4:"Ш",8:"Я",16:"I",32:"II"}
	legend = "А Антенна    З Земля    Ш Шина    Я К Ядру"
	messages = {1:"Антенна поймала разряд",2:"Заземление защищает укрытие",4:"Шина под током • выход справа",8:"Укрытие спасено"}
	memories = ["Мы считали секунды между вспышками.","Мы слышим, как бьётся сердце башни."]
	ending_line = "Дверь в Ядро открылась. За ней слышен пульс."

func objective()->String:
	match flags&7:
		0: return "Включи антенну А и заземление З"
		1: return "Заземление З • на нижнем ярусе"
		2: return "Антенна А • над городом"
		3: return "Соедини шину Ш в центре"
	return "К двери Я • справа"

func pattern()->Array:
	match task:
		1: return [0,2,5,6]
		2: return [1,3,4,7]
		4: return [0,1,4,5,7]
	return [0,2,3,5,6,7]

func magnetic()->bool:
	return ride_to>=0 and roundi(bot.position.x) in MAGNETS

func ready_now()->bool:
	return fposmod(beat,4)<1.9

func advance_ride(dt:float)->float:
	if travel==0: flipped = false
	if magnetic() and not flipped: return minf(0.5,travel+dt/1.5)
	return super.advance_ride(dt)

func switch_poles():
	if not flipped and travel>=0.5 and ready_now():
		flipped = true
		flash = elapsed
		sound.play()

func touch(id,pos,down):
	if down and magnetic() and not stopped and not map_open and pos.distance_to(controls()[2]-Vector2(101,0))<44:
		held.erase(id)
		switch_poles()
		return
	super.touch(id,pos,down)

func _input(e):
	if magnetic() and not stopped and not map_open and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_E:
		switch_poles()
		return
	super._input(e)

func contact()->int:
	for p in FIELDS:
		if p[0]==2 and p[1]>=3420 and row==2 and absf(bot.position.x-p[1])<155 and grounded!=p[1]: return p[1]
	return -1

func terrain_action()->bool:
	var x := contact()
	if x<0: return false
	if ready_now():
		grounded = x
		flash = elapsed
		sound.play()
		say("Проход обесточен • проходи")
	return true

func extra_action()->String:
	return "Отвод" if contact()>=0 else ""

func guidance(p)->String:
	if contact()>=0: return "На «ЖМИ» отведи ток в землю"
	if not p.is_empty() and p.x in MAGNETS and absf(p.x-bot.position.x)<59 and link()>=0: return "В середине пути смени полюс"
	return super.guidance(p)

func live(p)->bool:
	if p[0]==2 and p[1]>=3420: return p[1]!=grounded
	return fposmod(beat+p[2],8)<3.25

func moving_hit()->bool:
	for p in FIELDS:
		if p[0]==row and absf(bot.position.x-p[1])<59 and live(p): return true
	return false

func walk(dt):
	if grounded>=0 and absf(bot.position.x-grounded)>180: grounded = -1
	super.walk(dt)

func draw_special(p:Vector2)->bool:
	var active_now := ready_now() and (not magnetic() or travel>=0.5)
	var c:String = MINT if active_now else GOLD
	draw_circle(p,37,Color(INK))
	draw_circle(p,34,Color(c),false,2)
	draw_arc(p,38,-PI/2,-PI/2+TAU*(1-fposmod(beat,4)/4),48,Color(c),3)
	centered(p.x-34,p.y-2,68,"ПОЛЮС" if magnetic() else "ОТВОД",12,ICE)
	centered(p.x-34,p.y+16,68,"ЖМИ" if active_now else "ЖДИ",14,c)
	return true

func _draw():
	super._draw()
	if stopped or map_open: return
	if magnetic() and not flipped:
		draw_special(controls()[2]-Vector2(101,0))
		sign_at(get_viewport_rect().size.x/2,88,"Смени полюс • нажми на зелёный",LIME,274)
	if elapsed-flash<0.6:
		discharge(bot.position-view,elapsed-flash,LIME)

func spark(a:Vector2,b:Vector2,tint:String,seed_id:int,width:float):
	var points := PackedVector2Array([a])
	var norm := (b-a).orthogonal().normalized()
	for i in range(1,12):
		var shake := sin(i*24.9+seed_id+floorf(elapsed*13)*i*1.72)
		points.append(a.lerp(b,i/12.0)+norm*shake*width*2.7)
	points.append(b)
	if fx: draw_polyline(points,Color(tint+"54"),width*4)
	draw_polyline(points,Color(tint),width)
	if width>=2: draw_polyline(points,Color.WHITE,1.1)

func skyline(s,y0):
	draw_set_transform(Vector2.ZERO)
	var storm := (1.0-smoothstep(0,0.65,beat))*(0.15 if flags&4 else 1.0)
	for i in 28:
		var col := Color("031627").lerp(Color("389d87"),i/27.0)
		draw_rect(Rect2(0,i*s.y/28,s.x,s.y/28+1),col.lerp(Color("8ebeb8"),storm*0.17))
	var horizon:float = y0+242
	for i in 24:
		var x := fposmod(i*135-scroll*0.1,s.x+200)-90
		draw_circle(Vector2(x,y0+10+i*43%60),54+i*39%48,Color("08203983"))
	for i in 28:
		var x := fposmod(i*87-scroll*0.13,s.x+80)-40
		var h:int = 37+i*73%76
		box(x,horizon-h,38,h,"092b3c")
		for j in 6:
			box(x+8+j%2*14,horizon-h+8+floorf(j/2.0)*9,6,3,"ffec9b" if flags&4 else "c8fc827d" if (j+i)%3 else "0b4054")
	for i in range(-1,ceili(s.x/245)+2):
		var x := i*245-fposmod(scroll*0.28,245)
		var peak := Vector2(x,y0+74)
		for side in [-1,1]:
			draw_line(peak,Vector2(x+side*35,horizon+42),Color("041c2a"),6)
			for k in 6:
				draw_line(peak+Vector2(side*k*5,31*k),peak+Vector2(-side*(k+1)*5,31*(k+1)),Color("082337"),3)
		for k in 2:
			var a := peak+Vector2(0,23+k*30)
			draw_line(a-Vector2(49,0),a+Vector2(49,0),Color("061827"),7)
			for j in 12:
				var u := j/12.0
				draw_line(a+Vector2(245*u,33*sin(PI*u)),a+Vector2(245*(u+1.0/12),33*sin(PI*(u+1.0/12))),Color("0a2637"),2)
		lamp(x-4,peak.y,8,LIME)
		if storm>0.2 and i%2==1:
			spark(peak-Vector2(41,106),peak,ARC,i,2)
			glow(x,peak.y,104,Color(ARC,storm))
	if fx:
		for i in 108:
			var a := Vector2(fposmod(i*97-elapsed*76,s.x),fposmod(i*151+elapsed*247,s.y))
			draw_line(a,a+Vector2(-3,10),Color("b8fefc49"),1)

func draw_water(s):
	for p in FIELDS:
		var x:int = p[1]
		var y := floor_at(p[0])
		if absf(x-view.x-s.x/2)>s.x/2+128 or absf(y-view.y-240)>246: continue
		var phase := fposmod(beat+p[2],8)
		var manual:bool = p[0]==2 and x>=3420
		var hot := live(p)
		var clear:bool = not hot and (manual or phase<5.35)
		var c:String = RED if hot else LIME if clear else GOLD
		for side in [-1,1]:
			var a:int = x+side*58
			chrome(a-7,y-124,14,119)
			for j in 6:
				alloy(a-14,y-112+j*11,28,8)
				box(a-11,y-109+j*11,22,2,c)
			draw_circle(Vector2(a,y-122),13,Color("102237"))
			draw_circle(Vector2(a,y-122),9,Color(c))
			if hot:
				spark(Vector2(a,y-122),Vector2(x+side*26,y-8),ARC,side,3)
			elif not clear:
				for k in 7:
					var v := Vector2.from_angle(k*0.85+elapsed*9)
					draw_line(Vector2(a,y-122)+v*14,Vector2(a,y-122)+v*23,Color(GOLD),2)
		if hot:
			spark(Vector2(x-54,y-109),Vector2(x+54,y-109),LIME,7,3)
			glow(x,y-78,99,"55eeffac")
		alloy(x-68,y-8,136,9)
		for j in 8: box(x-61+j*16,y-6,11,4,c)
		var hint := "БЕГИ" if clear else "ИСКРЫ • ЖДИ" if not hot else "РАЗРЯД • ЖДИ"
		if manual: hint = "ОТВЕДИ ТОК" if hot else "ПРОХОДИ"
		sign_at(x,y-143,hint,c,156)
		if not manual:
			box(x-71,y-138,142,4,INK)
			box(x-71,y-138,142*(1-phase/8),4,c)

func draw_lift(x,y)->bool:
	if x not in MAGNETS: return false
	var moving:bool = ride_to>=0 and bot.position.x==x
	var c:String = LIME if moving and flipped else ARC
	for side in [-1,1]:
		for i in 14:
			var z:float = y+fposmod(i*24+elapsed*75*side,HEIGHT)
			box(x+side*45-3,z,6,11,c)
	for base in [y,y+HEIGHT]:
		if not moving:
			sign_at(x,base-86,"МАГНИТ ↓" if base==y else "МАГНИТ ↑",LIME,114)
			alloy(x-55,base,110,14)
			lamp(x-39,base+4,78,c)
	if moving:
		var deck := bot.position.y+15
		alloy(x-55,deck,110,16)
		lamp(x-38,deck+4,76,c)
		for side in [-1,1]:
			var a := Vector2(x+side*45,deck)
			spark(a,a-Vector2(0,73),c,side,2)
			draw_circle(a-Vector2(0,73),12,Color(c))
			centered(a.x-12,a.y-68,24,"+" if (side==1)!=flipped else "−",16,INK)
	return true

func machine_at(n):
	if n[2]==8:
		var x:int = n[0]
		var y := floor_at(n[1])
		var open := smoothstep(0.1,1.5,reboot)
		box(x-87,y-204,174,204,"052638")
		glow(x,y-94,152,Color(LIME,open))
		for k in 6:
			var r := 79-k*10
			draw_arc(Vector2(x,y-94),r,0,TAU,48,Color("d4ff99"),2)
		for side in [-1,1]:
			var edge:int = x+side*roundi(81*open)
			var left := edge-82 if side<0 else edge
			alloy(left,y-196,82,196)
			chrome(edge-4,y-196,8,195)
			for k in 7:
				lamp(left+19,y-22-k*23,44,LIME if flags&4 else RED)
		sign_at(x,y-145,n[3],LIME,160)
		return
	super.machine_at(n)
	if n[2]>8: return
	var hub := Vector2(n[0],floor_at(n[1])-(123 if n[2]==8 else 84))
	var on := bool(flags&n[2])
	for i in 6:
		var tip := hub+Vector2.from_angle(i*PI/3+elapsed*0.42)*36
		draw_circle(tip,5,Color(LIME if on else ARC))
		if on: spark(tip,hub,LIME,i,1.2)
	glow(hub.x,hub.y,76,LIME if on else ARC)
	draw_circle(hub,14,Color(INK))
	draw_colored_polygon(PackedVector2Array([hub+Vector2(4,-13),hub+Vector2(-8,2),hub+Vector2(0,2),hub+Vector2(-4,13),hub+Vector2(9,-3),hub+Vector2(1,-3)]),Color(LIME if on else ARC))
