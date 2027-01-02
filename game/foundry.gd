extends "res://reactor.gd"

var guards := preload("res://security.gd").new()
var cooled := {}
const FLOW = "ff6b20"

func _init():
	world_id = 3
	guards.units.resize(6)
	for i in 6:
		var u = guards.units[i]
		u.row = [2,1,0,3,4,2][i]
		u.x = [820,1220,1890,1850,3450,3230][i]
		u.guard = false
		u.hp = 2
		u.turret = i in [2,4]
	store_path = "user://foundry13.cfg"
	title = "Литейная"
	legend = "Ф Форма   М Металл   П Печь   Т Поезд"
	symbols = {1:"Ф",2:"М",4:"П",8:"Т",16:"I",32:"II"}
	ending_line = "Путь к Разгону открыт. Из тоннеля ответил гудок."
	messages = {1:"Форма закреплена • шлюз открыт",2:"Металл загружен в печь",4:"Шестерня готова • к поезду",8:"Привод поезда ожил"}
	memories = ["Последний поезд ушёл без машиниста.", "На борту остались детские голоса."]
	NAMES_R = ["Модели","Краны","Отливка","Шлаки","Руда"]
	COLORS = ["ffc072","ff9053","ff693d","ffae52","e98c8b"]
	BOUNDS = [[360,4220],[320,3970],[250,4490],[620,4220],[440,4360]]
	LINKS = [[850,1],[1180,2],[1690,0],[3440,0],[2680,1],[1970,2],[2280,3],[3400,3],[3750,1],[1040,3]]
	NODES = [[600,0,1,"Ф • ФОРМА"],[4070,4,2,"М • МЕТАЛЛ"],[2350,2,4,"П • ПЕЧЬ"],[4240,2,8,"Т • ПОЕЗД"],[4000,0,16,"ПАМЯТЬ I"],[630,4,32,"ПАМЯТЬ II"]]
	WALLS = [[1460,2,1],[3190,2,4],[2140,1,0],[2980,1,4],[2660,3,2],[1890,4,0]]
	TRAPS = [[0,940,3,0],[0,1420,2,1],[0,2190,5,4],[0,2660,1,3],[0,3130,2,0],[0,3710,3,1],[1,1150,1,0],[1,1450,3,0],[1,3230,1,3],[2,685,5,0],[2,1720,2,1],[2,2940,5,1],[2,3950,1,5],[3,1470,5,3],[3,3010,2,2],[3,3720,3,5],[4,1370,1,0],[4,2540,5,1],[4,3110,2,0],[4,3770,3,5]]
	PITS = [[0,1190],[0,2430],[0,2880],[2,3500],[3,1730],[4,2810],[4,3580]]

func objective()->String:
	match flags&7:
		0: return "Для отливки найди форму Ф и металл М"
		1: return "Спустись на склад металла М"
		2: return "Поднимись к форме Ф"
		3: return "Печь П • раздели металл в трёх ковшах"
	return "Установи шестерню на поезд Т"

func pattern()->Array:
	match task:
		1: return [0,2,6]
		2: return [1,3,4]
		4: return [0,1,4,6]
	return [0,3,4,6,7]

func extra_danger(p)->bool:
	if p[2]==5: return fposmod(beat+p[3],8)<3
	return p[2]==3 and elapsed>=cooled.get(p[1],0.0)

func pour()->int:
	for p in TRAPS:
		if p[0]==row and p[2]==3 and absf(p[1]-bot.position.x)<154 and extra_danger(p): return p[1]
	return -1

func extra_action()->String:
	return "Вода" if pour()>=0 else ""

func water_ready()->bool:
	return bot.is_on_floor() and cooldown<=0 and fposmod(beat,4)<=1.65

func draw_special(p:Vector2)->bool:
	var ready := water_ready()
	var c := MINT if ready else GOLD
	var t := fposmod(beat,4)
	if ready: glow(p.x,p.y,74,MINT+"90")
	draw_circle(p,36,Color(c if ready else INK))
	draw_circle(p,35,Color(c),false,2)
	draw_arc(p,40,-PI/2,-PI/2+TAU*(1-t/1.65 if ready else clampf((t-1.65)/2.35,0,1)),48,Color(c),4,true)
	centered(p.x-35,p.y-2,70,"ВОДА",12,INK if ready else ICE)
	centered(p.x-35,p.y+16,70,"ЖМИ" if ready else "ЖДИ",15,INK if ready else GOLD)
	return true

func terrain_action()->bool:
	var x := pour()
	if x<0: return false
	if not water_ready():
		say("Дождись зелёной кнопки «ЖМИ»")
		duration = 0.4
		return true
	cooled[x] = elapsed+music.PERIOD
	sound.play()
	say("Поток остановлен • беги!")
	duration = 1.2
	return true

func trap_art(p):
	if p[2]==5:
		geyser(p)
		return
	if p[2]!=3:
		super.trap_art(p)
		return
	var x:int = p[1]
	var y := floor_at(p[0])
	var hot := extra_danger(p)
	var c := FLOW if hot else MINT
	chrome(x-19,y-300,38,172)
	alloy(x-35,y-157,70,30)
	alloy(x-38,y-9,76,15)
	lamp(x-24,y-133,48,c)
	if hot:
		glow(x,y-62,112,"ff5109a0")
		for i in 12:
			var a := Vector2(x+sin(i+elapsed*9)*7,y-127+fposmod(i*11+elapsed*165,118))
			box(a.x-6,a.y,12,12,"ff6a08")
		box(x-4,y-127,8,121,"ffdf73")
		for j in 15:
			var t := fposmod(elapsed*2+j*0.37,1)
			box(x+sin(j*3)*38*t,y-11-34*sin(t*PI),3,3,"ffda71")
	else:
		var remain:float = cooled[x]-elapsed
		box(x-32,y-17,64*remain/music.PERIOD,5,MINT)
		for j in 8:
			var t := fposmod(elapsed+j*0.36,1)
			draw_circle(Vector2(x+sin(j*6)*18,y-24-85*t),6+12*t,Color(0.7,1,1,0.28*(1-t)))
	var near := pour()==x
	var hint := "Вода • 1 или 5"
	if near: hint = "ЖМИ «ВОДА»" if water_ready() else "Жди зелёного"
	sign_at(x,y-159,hint if hot else "Проходи",MINT if not hot or (near and water_ready()) else GOLD,146)

func skyline(s,y0):
	super.skyline(s,y0)
	draw_set_transform(Vector2.ZERO)
	box(0,0,s.x,s.y,"380907a1")
	for i in range(-1,ceili(s.x/410)+1):
		var x := i*410-fposmod(view.x*0.42,410)
		for j in 4:
			var a := x+j*27
			chrome(a,0,19,310)
			box(a+5,0,8,290,"ff70485e")
		alloy(x-8,83,115,22)
		alloy(x-8,196,115,22)
		glow(x+45,192,146,"ff460966")
		for j in 25:
			var t := fposmod(j*0.37+elapsed*0.21,1)
			box(x+126+j*11+sin(t*12+j)*11,s.y*(1-t),2,3,"ffb550")
	for j in range(0,int(s.x)+9,8):
		var h := 36+sin(j*0.036+elapsed*2)*4
		box(j,s.y-h,8,h,"ad3011")
		box(j,s.y-h,8,3,"ffaf38")

func machine_at(n):
	if n[2]>8:
		super.machine_at(n)
		return
	var x:int = n[0]
	var y := floor_at(n[1])
	var c := MINT if flags&n[2] else GOLD
	if n[2]==8:
		alloy(x-111,y-120,219,94)
		alloy(x-92,y-146,109,33)
		for i in 3: box(x-81+i*30,y-136,22,17,c)
		for dx in [-76,0,76]: ring(Vector2(x+dx,y-34),33,c,reboot*3)
		lamp(x+82,y-92,21,c)
	else:
		for d in [-1,1]: chrome(x+d*63-5,y-144,10,145)
		alloy(x-75,y-144,150,22)
		alloy(x-66,y-38,132,38)
		var center := Vector2(x,y-80)
		if n[2]==4:
			glow(x,y-73,130,FLOW)
			box(x-53,y-118,106,77,"c5300e")
			box(x-53,y-71+sin(elapsed*3)*5,106,24,"ffbf54")
		if n[2]==2:
			for i in 3: alloy(x-50+34*i,y-68-i*8,32,28+i*8)
		else:
			for i in 12:
				var v := Vector2.RIGHT.rotated(i*TAU/12+elapsed*0.4)
				draw_line(center+v*28,center+v*41,Color(c),10)
			ring(center,33,c,elapsed*0.4)
	sign_at(x,y-154,n[3],c)

var pot := preload("res://crucible.gd").new()

func interaction_hint()->String:
	if node_here()==4 and flags&4: return "Пульт • повторить отливку"
	if node_here()==4 and flags&7==3: return "Печь • раздели расплав поровну"
	for p in TRAPS:
		if p[0]==row and p[2]==5 and absf(p[1]-bot.position.x)<210:
			return "Фонтан • беги на зелёный"
	return ""

func can_fire()->bool:
	return not task and not stopped and not won and not map_open and ride_to<0 and reboot<=0 and cooldown<=0

func walk(dt):
	guards.tick(self,dt)
	super.walk(dt)

func restore():
	guards.reset()
	super.restore()

func moving_hit()->bool:
	return guards.hit

func draw_water(_s):
	guards.paint(self)

func save_extra(cfg:ConfigFile):
	cfg.set_value("r","enemies",guards.disabled)

func _ready():
	super._ready()
	var cfg := ConfigFile.new()
	if cfg.load(store_path)==OK and not int(cfg.get_value("r","flags",0))&8:
		guards.disabled = int(cfg.get_value("r","enemies",0))&63

func geyser(p):
	var x:int = p[1]
	var y := floor_at(p[0])
	var t := fposmod(beat+p[3],8)
	var hot := extra_danger(p)
	var c := RED if hot else MINT if t<6 else GOLD
	alloy(x-39,y-8,78,23)
	for side in [-1,1]:
		alloy(x+side*32-6,y-23,12,22)
		lamp(x+side*32-5,y-21,10,c)
	box(x-20,y-8,40,9,FLOW)
	glow(x,y-8,73,"ff72069f")
	if hot:
		var h := 135+sin(t*TAU)*14
		glow(x,y-70,106,"ff571bba")
		for i in 16:
			var u := i/16.0
			var w := 17-9*u
			var a := x+sin(i*0.68-t*11)*4
			box(a-w,y-9-h*u,w*2,11,"ff5314")
			box(a-w/2,y-9-h*u,w,11,"ffde60")
		for i in 24:
			var u := fposmod(i*0.618+t*0.6,1)
			box(x+sin(i*19)*u*55,y-h-46*u+163*u*u,3,5,"ffad2e")
	elif t>=6:
		for i in 14:
			var u := fposmod(i*0.37+t,1)
			box(x+sin(i*3)*17,y-10-24*u*(t-6),3,3,GOLD)
	sign_at(x,y-177,"ВЫБРОС" if hot else "БЕГИ" if t<6 else "ОТОЙДИ",c,112)
	box(x-48,y-159,96,5,INK)
	box(x-48,y-159,96*(1-t/3 if hot else (8-t)/5),5,c)

func touch(id,pos,down):
	if task in [1,2,4] and not stopped:
		if down: pot.tap(self,pos-pot.origin(self))
		return
	if down and can_fire() and pos.distance_to(guards.button(self))<36:
		held.erase(id)
		guards.fire(self)
		return
	super.touch(id,pos,down)

func _input(e):
	if task in [1,2,4] and not stopped and e is InputEventKey:
		if e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE: back_requested()
			elif e.keycode in [KEY_1,KEY_2,KEY_3]: pot.select(e.keycode-KEY_1)
			elif e.keycode==KEY_ENTER and pot.casting>=1.6: activate_node()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_X and can_fire():
		guards.fire(self)
		return
	super._input(e)

func _physics_process(dt):
	if task in [1,2,4] and not stopped: pot.tick(dt)
	if ride_to>=0: guards.reset()
	super._physics_process(dt)

func _draw():
	if task in [1,2,4] and not stopped: pot.draw(self)
	else:
		super._draw()
		if can_fire(): guards.reticle(self)

# A save from before the casting puzzle can already include the gear.
# Replay at the furnace without changing the saved checkpoint.
func interact():
	if node_here()==4 and flags&4 and not task and ride_to<0 and cooldown<=0 and bot.is_on_floor():
		pot = preload("res://crucible.gd").new()
		task = 4
		held.clear()
		bot.velocity = Vector2.ZERO
		jump = 0
		return
	super.interact()
	if task in [1,2,4]: pot = preload("res://crucible.gd").new(task)

func activate_node():
	if task==4 and flags&4:
		task = 0
		say("Отливка готова • к поезду Т")
		return
	super.activate_node()

func action_label()->String:
	return "Ковши" if node_here() in [1,2,4] else "Пульт"
