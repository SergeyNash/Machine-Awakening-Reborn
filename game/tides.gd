extends "res://reactor.gd"

const AQUA = "63ffea"
const BLUE = "59bdff"
const HALF = 98
# Row, centre and whether the crossing is a floating dock.
const CROSSINGS = [[0,1930,true],[0,2920,false],[1,1180,false],[1,3040,true],[2,1780,true],[2,3270,false],[2,3800,true],[3,1510,true],[3,2650,false],[4,1240,false],[4,2410,true],[4,3580,false]]
const JETS = [1560,2220,3220]
var floats := {}
var waiting := false

func _init():
	world_id = 5
	store_path = "user://tides15.cfg"
	title = "Приливы"
	NAMES_R = ["Маяк","Крыши","Канал","Трубы","Дно"]
	COLORS = ["8cdcff","4de5fe","57ffe0","65b7ff","ab9bff"]
	BOUNDS = [[670,3940],[360,4160],[220,4470],[600,4060],[450,4290]]
	LINKS = [[820,1],[1130,2],[1560,0],[3390,0],[2670,1],[2220,2],[1930,3],[3220,3]]
	NODES = [[2440,0,1,"М • МАЯК"],[730,4,2,"Д • ДРЕНАЖ"],[2440,2,4,"Ш • ШЛЮЗ"],[4240,2,8,"Л • ЛУЧ"],[3750,0,16,"ПАМЯТЬ I"],[4050,4,32,"ПАМЯТЬ II"]]
	WALLS = [[1450,2,2],[2940,2,4],[2070,1,0],[2920,3,1]]
	TRAPS = [[1,2340,2,0],[3,3530,1,3],[4,2860,2,0]]
	PITS = [[1,1860],[3,2420],[4,1610]]
	legend = "М Маяк    Д Дренаж    Ш Шлюз    Л Луч"
	symbols = {1:"М",2:"Д",4:"Ш",8:"Л",16:"I",32:"II"}
	messages = {1:"Маяк нашёл сигнал под водой",2:"Дренаж открыт • проход к шлюзу",4:"Шлюз открыт • к лучу Л",8:"Площадь снова над водой"}
	memories = ["Мы зажгли окна, чтобы поезд нас увидел.", "Раз в восемь ударов стекло отвечает светом."]
	ending_line = "Луч указал на стеклянную башню Призмы."

func objective()->String:
	match flags&7:
		0: return "Зажги маяк М и включи дренаж Д"
		1: return "Дренаж Д • внизу слева"
		2: return "Маяк М • на верхнем ярусе"
		3: return "Открой шлюз Ш в центре"
	return "Направь луч Л • справа от шлюза"

func pattern()->Array:
	match task:
		1: return [0,2,4,6]
		2: return [1,2,5,6]
		4: return [0,3,4,7]
	return [0,1,3,5,7]

func layout():
	GATES = []
	LEDGES = []
	for n in 5:
		var cuts := []
		for p in PITS:
			if p[0]==n: cuts.append([p[1],48])
		for p in CROSSINGS:
			if p[0]==n and p[2]:
				cuts.append([p[1],HALF])
				var body := StaticBody2D.new()
				add_child(body)
				shape(body,Vector2(HALF*2,16),true)
				floats[p[1]] = body
		cuts.sort_custom(func(a,b): return a[0]<b[0])
		var start:int = BOUNDS[n][0]
		for cut in cuts:
			LEDGES.append(Rect2(start,floor_at(n),cut[0]-cut[1]-start,24))
			start = cut[0]+cut[1]
		LEDGES.append(Rect2(start,floor_at(n),BOUNDS[n][1]-start,24))
	for rect in LEDGES: terrain.index_rect(rect)
	sync_floats()

func cycle()->float:
	return fposmod(music.cursor+music.phase,16)*0.5

func water()->float:
	# Two four-beat plateaus joined by short ramps.
	var t := cycle()
	return smoothstep(3.5,4.5,t) if t<7.5 and t>=0.5 else 1-smoothstep(7.5,8.5,t+8 if t<0.5 else t)

func sync_floats():
	for p in CROSSINGS:
		if p[2]:
			var body:StaticBody2D = floats[p[1]]
			body.position = Vector2(p[1],floor_at(p[0])+8+90*(1-water()))
			body.collision_layer = int(water()>0.999)

func can_start(p)->bool:
	var phase := fposmod(cycle()-(4 if p[2] else 0),8)
	return phase>=0.5 and phase<1.85

func walk(dt):
	sync_floats()
	super.walk(dt)

func moving_hit()->bool:
	for p in CROSSINGS:
		if row==p[0] and absf(bot.position.x-p[1])<HALF-3 and not p[2]:
			if bot.position.y+7>floor_at(row)+12-100*water(): return true
	return false

func jet_at(x)->bool:
	return x in JETS

func guidance(p)->String:
	if waiting: return "Жди прилива • нажимать не нужно"
	if extra_action()!="" and not p.is_empty() and p.x in JETS and absf(p.x-bot.position.x)<59: return "Нажми «Подъём» один раз"
	return super.guidance(p)

func is_jet()->bool:
	for x in JETS:
		if absf(bot.position.x-x)<59 and link()>=0: return true
	return false

func extra_action()->String:
	if is_jet() and link()<row: return "Струя"
	return ""

func terrain_action()->bool:
	if waiting:
		waiting = false
		duration = 0
		return true
	if extra_action()=="" or cycle()>=3.5 and cycle()<4.25: return false
	waiting = true
	held.clear()
	bot.velocity = Vector2.ZERO
	jump = 0
	say("Струя набирает давление")
	duration = 6
	return true

func _physics_process(dt):
	if waiting and not stopped and not map_open:
		if jump>0 or not is_jet():
			waiting = false
			duration = 0
		elif cycle()>=3.5 and cycle()<4.25:
			waiting = false
			held.clear()
			interact()
			duration = 0
	if waiting: held.clear()
	super._physics_process(dt)
	if submerged() and not stopped and not map_open:
		for stem in music.stems: stem.volume_db -= 6
	sync_floats()

func draw_special(p:Vector2)->bool:
	draw_circle(p,36,Color(INK))
	draw_circle(p,34,Color(AQUA),false,2)
	if waiting:
		var pressure := clampf(1-fposmod(3.5-cycle(),8)/7.25,0,1)
		draw_arc(p,38,-PI/2,-PI/2+TAU*pressure,48,Color(GOLD),4)
		centered(p.x-34,p.y+5,68,"Отмена",14,AQUA)
	else:
		centered(p.x-34,p.y-2,68,"↑",21,AQUA)
		centered(p.x-34,p.y+14,68,"Подъём",13,AQUA)
	return true

func skyline(s,y0):
	draw_set_transform(Vector2.ZERO)
	for i in 36:
		draw_rect(Rect2(0,i*s.y/36,s.x,s.y/36+1),Color("04132c").lerp(Color("23c1c5"),minf(1,i/24.0)))
	var moon := Vector2(s.x*0.68-scroll*0.022,y0+100)
	glow(moon.x,moon.y,105,"83faffcc")
	draw_circle(moon,34,Color("dfffff"))
	for i in 64:
		box(fposmod(i*113-scroll*0.04,s.x),fposmod(i*59,143),1,2,"c0ffff")
	var horizon:float = y0+209
	for j in 2:
		var step_x := 49+j*19
		var offset:float = scroll*(0.09+j*0.12)
		for i in range(floori(offset/step_x)-1,ceili((offset+s.x)/step_x)+1):
			var x:float = i*step_x-offset
			var h:int = 45+absi(i*73+17)%94-j*21
			var shade := "114965" if j==0 else "06203d"
			box(x,horizon-h,step_x-4,h,shade)
			box(x+8,horizon-h-9,19,10,shade)
			box(x+12,horizon-h-34,2,30,shade)
			lamp(x+11,horizon-h-35,4,GOLD)
			for k in range(10,h,12):
				for m in 4:
					if (k+i*3+m*7)%11<4: box(x+6+10*m,horizon-k,6,3,"7ae8fbab" if i%3 else "ffcf8199")
	box(0,horizon,s.x,s.y,"053958")
	for i in 90:
		var x := fposmod(i*73+elapsed*9-scroll*0.27,s.x)
		box(x,horizon+fposmod(i*43,152),4+i%20,1,"83efff75")

func draw_water(s):
	var level := water()
	for n in 5:
		var y := floor_at(n)
		if y<view.y-110 or y>view.y+s.y: continue
		var line := y+85-62*level
		box(view.x,line,s.x+2,112,"056b9ddf")
		for i in range(-1,ceili(s.x/12)+1):
			var x:float = floorf(view.x/12)*12+i*12
			var wave := sin(elapsed*3+x*0.07)*2
			box(x,line+wave,13,4,AQUA)
			box(x+wave,line+8+i*i%37,9+i%9,2,"54dfffad")
	for p in CROSSINGS:
		var y := floor_at(p[0])
		var x:int = p[1]
		if y<view.y-90 or y>view.y+s.y+160 or absf(x-view.x-s.x/2)>s.x/2+120: continue
		var phase := fposmod(cycle()-(4 if p[2] else 0),8)
		var running:bool = row==p[0] and absf(bot.position.x-x)<HALF and phase<3.5 and phase>=0.5
		var c:String = AQUA if can_start(p) or running else GOLD
		if p[2]:
			var deck := y+90*(1-level)
			alloy(x-HALF,deck,HALF*2,16)
			for k in 8: lamp(x-92+k*24,deck+7,15,c)
			box(x-HALF,deck,HALF*2,2,"ffffff")
		else:
			var surface := y+12-100*level
			box(x-HALF,surface,HALF*2,y+90-surface,"007cbedc")
			for i in 28:
				var a := x-HALF+i*7
				box(a,surface+sin(elapsed*5+i*0.45)*2,8,4,AQUA)
				box(a,surface+fposmod(i*31-elapsed*23,80),3,3,"b6ffffb0")
		for k in [-1,1]:
			box(x+k*HALF-3,y-43,6,44,"0b2947")
			lamp(x+k*HALF-6,y-45,12,c)
		var label := "ПОНТОН" if p[2] else "ОТЛИВ"
		sign_at(x,y-131,label+(" • БЕГИ" if can_start(p) or running else " • ЖДИ"),c,166)
		var remaining:float = (3.5-phase)/3 if running else (1.85-phase)/1.35 if can_start(p) else fposmod(phase-1.85,8)/6.65
		box(x-78,y-125,156,5,INK)
		box(x-78,y-125,156*remaining,5,c)

func draw_lift(x,y)->bool:
	if x not in JETS: return false
	var moving:bool = ride_to>=0 and bot.position.x==x
	var top:float = bot.position.y+15 if moving else y+HEIGHT-18-48*water()
	box(x-39,top,78,y+HEIGHT-top,"00c4ef99")
	for i in 17:
		var a:float = x-38+i*4.5
		box(a,top+sin(i+elapsed*9)*5,3,y+HEIGHT-top+3,"4efffda9")
		box(a,top-fposmod(elapsed*70+i*11,34),2,3,"afffff")
	for base in [y,y+HEIGHT]:
		lamp(x-45,base,90,AQUA)
		sign_at(x,base-90,"↓ Спуск" if base==y else "↑ Струя",AQUA,104)
	if moving or (waiting and absf(bot.position.x-x)<59):
		for j in 22:
			var t := fposmod(elapsed*1.6+j*0.37,1)
			draw_circle(Vector2(x+sin(j*3.2+t)*49,top-t*69),1+j%3,Color("caffffbc"),false,1)
	if moving: lamp(x-43,top,86,"ffffff")
	return true

func machine_at(n):
	if n[2] in [1,8]:
		var origin := Vector2(n[0],floor_at(n[1])-165)
		var angle := sin(elapsed*0.8)*0.34
		for side in [-1,1]:
			var ray := Vector2(side*390,0).rotated(angle)
			draw_colored_polygon(PackedVector2Array([origin,origin+ray.rotated(-0.15),origin+ray.rotated(0.15)]),Color("fff9aa82" if flags&n[2] else "7ddcff44"))
		glow(origin.x,origin.y,66,"fff9bbaa")
		draw_circle(origin,10,Color("fffccc"))
	super.machine_at(n)

func submerged()->bool:
	return row==4 and bot.position.x>2600 and bot.position.x<3110

func landscape(s):
	super.landscape(s)
	if row==4 and view.x<1050:
		draw_set_transform(-view.round())
		var drop := smoothstep(0,1.55,elapsed-switch_time) if last_node==2 else 1.0
		var high := 8+107*(1-drop if flags&2 else 1.0)
		for a in [515,885]:
			alloy(a,132,90,128)
			for k in 6: box(a+8+38*(k%2),141+36*floori(k/2.0),32,26,"ffda84" if flags&2 else "4777ad")
			box(a,262-high,90,high,"086ecdf1")
			box(a,262-high,90,3,AQUA)
		draw_set_transform(Vector2.ZERO)
	if row!=4 or absf(view.x+s.x/2-2855)>s.x/2+270: return
	draw_set_transform(-view.round())
	var y := floor_at(4)
	box(2600,y-152,510,154,"006acc62")
	for i in 34:
		var x := 2600+i*15
		var wave := sin(elapsed*3+i*0.47)*3
		box(x,y-154+wave,16,3,AQUA)
		draw_line(Vector2(x,y-149+wave),Vector2(x-54,y),Color("8affff18"),6)
		draw_circle(Vector2(x,y-fposmod(elapsed*22+i*43,145)),1+i%3,Color("d4ffff95"),false,1)
	for x in [2600,3110]:
		chrome(x-5,y-161,10,160)
		lamp(x-8,y-166,16,AQUA)
	sign_at(2855,y-166,"СИФОН • прыгай выше",AQUA,196)
	if submerged() and not stopped and not map_open:
		for i in 9:
			var t := fposmod(elapsed*1.25+i*0.11,1)
			var pos := bot.position+Vector2(12*face+sin(t*9+i)*8,-10-90*t)
			if pos.y>y-151: draw_circle(pos,1+3*t,Color("caffff"),false,1)
	draw_set_transform(Vector2.ZERO)
