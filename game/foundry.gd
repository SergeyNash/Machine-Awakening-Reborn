extends "res://reactor.gd"

var cooled := {}
const FLOW = "ff6b20"

func _init():
	world_id = 3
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
	TRAPS = [[0,940,3,0],[0,1420,2,1],[0,2190,3,4],[0,2660,1,3],[0,3130,2,0],[0,3710,3,1],[1,1150,1,0],[1,1450,3,0],[1,3230,1,3],[2,1720,2,1],[2,2940,3,1],[2,3950,1,5],[3,1470,3,3],[3,3010,2,2],[3,3720,3,5],[4,1370,1,0],[4,2540,3,1],[4,3110,2,0],[4,3770,3,5]]
	PITS = [[0,1190],[0,2430],[0,2880],[2,3500],[3,1730],[4,2810],[4,3580]]

func objective()->String:
	match flags&7:
		0: return "Найди форму Ф и металл М"
		1: return "Спустись на склад металла М"
		2: return "Поднимись к форме Ф"
		3: return "Отлей шестерню в печи П"
	return "Установи шестерню на поезд Т"

func pattern()->Array:
	match task:
		1: return [0,2,6]
		2: return [1,3,4]
		4: return [0,1,4,6]
	return [0,3,4,6,7]

func extra_danger(p)->bool:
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
