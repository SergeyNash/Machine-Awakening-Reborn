extends "res://reactor.gd"

const PINK = "ff91ec"
const SKY = "73ebff"
# Floor, mirror, receiving facet (top to bottom).
const MIRRORS = [[1,1110,2],[0,1890,0],[0,3020,1],[3,1360,0],[4,2220,2],[4,3130,1],[2,2020,2],[2,3520,0],[2,3960,1]]
var angles := {}
var lit := 0

func _init():
	world_id = 6
	store_path = "user://prism16.cfg"
	title = "Призма"
	NAMES_R = ["Купол","Галерея","Спектр","Грани","Архив"]
	COLORS = ["ff94da","daa3ff","70f7ff","998bff","7bbfff"]
	BOUNDS = [[550,4150],[330,4220],[200,4500],[440,4120],[380,4320]]
	LINKS = [[810,1],[1420,0],[3650,0],[2640,1],[1090,2],[1660,3],[3730,3],[2770,2]]
	NODES = [[2440,0,1,"Р • РУБИН"],[810,4,2,"С • САПФИР"],[2500,2,4,"Ф • ФОКУС"],[4320,2,8,"Л • ЛИНЗА"],[750,0,16,"ПАМЯТЬ I"],[4100,4,32,"ПАМЯТЬ II"]]
	WALLS = [[1640,2,2],[2970,2,4],[2360,1,0],[2150,3,1]]
	PITS = [[0,1200],[1,3870],[3,2680],[4,1320]]
	TRAPS = [[0,2700,1,3],[1,2820,2,0],[3,1880,0,3],[4,2700,2,0]]
	symbols = {1:"Р",2:"С",4:"Ф",8:"Л",16:"I",32:"II"}
	legend = "Р Рубин    С Сапфир    Ф Фокус    Л Линза"
	messages = {1:"Рубин зажёг купол",2:"Сапфир открыл путь к фокусу",4:"Лучи сведены • линза справа",8:"Сигнал расшифрован"}
	memories = ["В этих стёклах хранятся голоса города.","Свет маяка повторяет наш старый позывной."]
	ending_line = "Из района Всплеск ответили «Мы здесь»."

func objective()->String:
	match flags&7:
		0: return "Зажги рубин Р и сапфир С"
		1: return "Сапфир С • в архиве"
		2: return "Рубин Р • под куполом"
		3: return "Сведи лучи в фокусе Ф"
	return "Передай сигнал через линзу Л"

func pattern()->Array:
	match task:
		1: return [0,2,3,6]
		2: return [1,4,5,7]
		4: return [0,1,3,6,7]
	return [0,2,3,5,6]

func _ready():
	super._ready()
	if not flags&8 and (flags or home!=Vector2i(530,2)):
		var cfg := ConfigFile.new()
		if cfg.load(store_path)==OK: lit = int(cfg.get_value("r","mirrors",0))

func save_here(x:int):
	super.save_here(x)
	var cfg := ConfigFile.new()
	if cfg.load(store_path)==OK:
		cfg.set_value("r","mirrors",lit)
		cfg.save(store_path)

func nearby()->int:
	for i in MIRRORS.size():
		var m = MIRRORS[i]
		if m[0]==row and not lit&(1<<i) and absf(bot.position.x-m[1])<155: return i
	return -1

func extra_action()->String:
	return "Поворот" if nearby()>=0 else ""

func interaction_hint()->String:
	if nearby()>=0: return "Поверни луч к золотому ромбу"
	return super.interaction_hint()

func terrain_action()->bool:
	var i := nearby()
	if i<0: return false
	var m = MIRRORS[i]
	angles[i] = (angles.get(i,(m[2]+1+i%2)%3)+1)%3
	sound.play()
	if angles[i]==m[2]:
		lit |= 1<<i
		say("Луч пойман • проход открыт")
		save_here(m[1])
	return true

func walk(dt):
	var x := bot.position.x
	super.walk(dt)
	if cooldown>0: return
	for i in MIRRORS.size():
		var m = MIRRORS[i]
		if m[0]==row and not lit&(1<<i) and absf(bot.position.x-m[1])<33:
			bot.position.x = m[1]+(33 if x>m[1] else -33)
			bot.velocity.x = 0

func skyline(s,y0):
	draw_set_transform(Vector2.ZERO)
	for i in 32:
		draw_rect(Rect2(0,i*s.y/32,s.x,s.y/32+1),Color("120831").lerp(Color("994493"),i/32.0))
	for j in 2:
		for i in 14:
			var x := fposmod(i*113-scroll*(0.1+j*0.2),s.x+200)-100
			var h:int = 110+(i*79+j*18)%210
			var a := Vector2(x,s.y-h)
			var b := Vector2(x-55,s.y)
			var d := Vector2(x+47,s.y)
			var mid := Vector2(x+10,s.y-0.55*h)
			draw_colored_polygon(PackedVector2Array([a,b,mid]),Color("9966df88" if j==0 else "384693"))
			draw_colored_polygon(PackedVector2Array([a,d,mid]),Color("66dfff77" if j==0 else "272460"))
			draw_colored_polygon(PackedVector2Array([b,d,mid]),Color("1c144d"))
			draw_line(a,mid,Color("d8eaff94"),1)
	for i in 68:
		var star := Vector2(fposmod(i*131-scroll*0.3,s.x),fposmod(i*77-elapsed*6,s.y))
		draw_circle(star,1+i%2,Color("fff0ffc2"))

func draw_water(s):
	for i in MIRRORS.size():
		var m = MIRRORS[i]
		var x:int = m[1]
		var y := floor_at(m[0])
		if absf(x-view.x-s.x/2)>s.x/2+174 or absf(y-view.y-240)>260: continue
		var on := bool(lit&(1<<i))
		var slot:int = m[2] if on else angles.get(i,(m[2]+1+i%2)%3)
		var pivot := Vector2(x-64,y-100)
		var c:String = MINT if on else PINK
		var end := Vector2(x+77,y-148+slot*48)
		for a in [Vector2(x-155,y-100),end]:
			draw_line(pivot,a,Color(c+"44"),11)
			draw_line(pivot,a,Color(c),4)
			draw_line(pivot,a,Color.WHITE,1)
		for k in 3:
			var a := Vector2(x+77,y-148+k*48)
			var col:String = (MINT if on else GOLD) if k==m[2] else "656183"
			draw_circle(a,15,Color(INK))
			draw_colored_polygon(PackedVector2Array([a+Vector2.UP*13,a+Vector2.RIGHT*10,a+Vector2.DOWN*13,a+Vector2.LEFT*10]),Color(col))
			draw_circle(a,4,Color.WHITE if slot==k else Color(INK))
		ring(pivot,22,c,elapsed)
		var dir := Vector2(18,0).rotated((slot-1)*0.45)
		draw_line(pivot-dir,pivot+dir,Color.WHITE,5)
		if not on:
			box(x-8,y-176,16,176,"be51ff85")
			box(x-2,y-176,4,176,PINK)
		lamp(x-24,y-6,48,c)
		sign_at(x,y-179,"ОТКРЫТО" if on else "ЛУЧ → РОМБ",c,146)

func machine_at(n):
	super.machine_at(n)
	if n[2]>8: return
	var p := Vector2(n[0],floor_at(n[1])-(123 if n[2]==8 else 84))
	var c:String = PINK if n[2]==1 else SKY if n[2]==2 else "fff4cd"
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*33,p+Vector2.RIGHT*25,p+Vector2.DOWN*33,p+Vector2.LEFT*25]),Color(c))
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*33,p+Vector2.RIGHT*25,p+Vector2.DOWN*33]),Color("8037ae99"))
	if flags&n[2]:
		for i in 5: draw_line(p,p+Vector2(350,0).rotated(-0.4+i*0.16),Color([PINK,"ffc970","baffab",SKY,"a788ff"][i]+"a8"),3)
