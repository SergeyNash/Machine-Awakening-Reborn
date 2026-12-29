extends "res://reactor.gd"

const PINK = "ff91ec"
const SKY = "73ebff"
# Floor, mirror, receiving facet (top to bottom).
const MIRRORS = [[1,1110,2],[0,1890,0],[0,3020,1],[3,1360,0],[4,2220,2],[4,3130,1],[2,2020,2],[2,3520,0],[2,3960,1]]
var angles := {}
var blue := {}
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
	if paired(nearby()): return "I — оба луча   •   II — только голубой"
	if nearby()>=0: return "Поверни луч к золотому ромбу"
	return super.interaction_hint()

func paired(i:int)->bool:
	return i>=0 and i not in [0,3]

func draw_special(p:Vector2)->bool:
	if not paired(nearby()): return false
	for j in 2:
		var a := p-Vector2(82*j,0)
		var c:String = PINK if j==0 else ICE
		draw_circle(a,35,Color(INK))
		draw_circle(a,33,Color(c),false,2)
		centered(a.x-32,a.y+6,64,"I" if j==0 else "II",20,c)
	return true

func can_adjust()->bool:
	return not (won or stopped or task or map_open or ride_to>=0 or reboot>0 or cooldown>0) and bot.is_on_floor() and paired(nearby())

func touch(id,pos,down):
	if down and can_adjust() and pos.distance_to(controls()[2]-Vector2(183,0))<38:
		held.erase(id)
		turn_beams(nearby(),false)
		return
	super.touch(id,pos,down)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F and can_adjust():
		turn_beams(nearby(),false)
		return
	super._input(e)

func terrain_action()->bool:
	var i := nearby()
	if i<0: return false
	turn_beams(i,true)
	return true

func turn_beams(i:int,both:bool):
	var m = MIRRORS[i]
	var initial:int = (m[2]+2-i%2)%3
	if both: angles[i] = (angles.get(i,initial)+1)%3
	if paired(i): blue[i] = (blue.get(i,initial)+1)%3
	sound.play()
	if angles.get(i,-1)==m[2] and (not paired(i) or blue[i]==(m[2]+1+i%2)%3):
		lit |= 1<<i
		say("Луч пойман • проход открыт")
		save_here(m[1])

func walk(dt):
	var x := bot.position.x
	super.walk(dt)
	if cooldown>0: return
	for i in MIRRORS.size():
		var m = MIRRORS[i]
		if m[0]==row and not lit&(1<<i) and absf(bot.position.x-m[1])<33:
			bot.position.x = m[1]+(33 if x>m[1] else -33)
			bot.velocity.x = 0

# All crystals on one depth plane share the same facets. Bake them once.
var facets:Array[ImageTexture] = []
var horizon:ImageTexture

func prepare_sky():
	var gradient := Image.create(1,64,false,Image.FORMAT_RGBA8)
	for i in 64:
		gradient.set_pixel(0,i,Color("120831").lerp(Color("994493"),i/64.0))
	horizon = ImageTexture.create_from_image(gradient)
	for j in 2:
		var img := Image.create(104,240,false,Image.FORMAT_RGBA8)
		img.fill(Color.TRANSPARENT)
		var left := Color("9966df88" if j==0 else "384693")
		var right := Color("66dfff77" if j==0 else "272460")
		for y in range(1,240):
			var t := y/240.0
			var x0 := roundi(56-55*t)
			var x1 := roundi(56+47*t)
			var m := roundi(56+10*t/0.45)
			var l := m if t<0.45 else roundi(66-65*(t-0.45)/0.55)
			var r := m if t<0.45 else roundi(66+37*(t-0.45)/0.55)
			if l>x0: img.fill_rect(Rect2i(x0,y,l-x0,1),left)
			if x1>r: img.fill_rect(Rect2i(r,y,x1-r,1),right)
			if r>l: img.fill_rect(Rect2i(l,y,r-l,1),Color("1c144d"))
			if t<0.45: img.set_pixel(m,y,Color("d8eaff94"))
		facets.append(ImageTexture.create_from_image(img))

func skyline(s,_y0):
	draw_set_transform(Vector2.ZERO)
	if facets.is_empty(): prepare_sky()
	draw_texture_rect(horizon,Rect2(Vector2.ZERO,s),false)
	for j in 2:
		for i in 14:
			var x := fposmod(i*113-scroll*(0.1+j*0.2),s.x+200)-100
			if x< -49 or x>s.x+56: continue
			var h:int = 110+(i*79+j*18)%210
			draw_texture_rect(facets[j],Rect2(x-56,s.y-h,104,h),false)
	for i in (48 if fx else 16):
		var star := Vector2(fposmod(i*131-scroll*0.3,s.x),fposmod(i*77-elapsed*6,s.y))
		box(star.x,star.y,2+i%2,2+i%2,"fff0ffc2")

func draw_water(s):
	for i in MIRRORS.size():
		var m = MIRRORS[i]
		var x:int = m[1]
		var y := floor_at(m[0])
		if absf(x-view.x-s.x/2)>s.x/2+174 or absf(y-view.y-240)>260: continue
		var on := bool(lit&(1<<i))
		var slot:int = m[2] if on else angles.get(i,(m[2]+2-i%2)%3)
		var c:String = MINT if on else PINK
		for j in (2 if paired(i) else 1):
			var offset := 26*(2*j-1) if paired(i) else 0
			var target:int = (m[2]+1+i%2)%3 if j else m[2]
			var idx:int = target if on else blue.get(i,(m[2]+2-i%2)%3) if j else slot
			var tx := x+77+offset
			c = MINT if on else "47deff" if j else PINK
			var pivot := Vector2(x-64,y-100+offset)
			var end := Vector2(tx,y-148+idx*48)
			for a in [Vector2(x-155,y-100+offset),end]:
				draw_line(pivot,a,Color(c+"44"),11)
				draw_line(pivot,a,Color(c),4)
				draw_line(pivot,a,Color.WHITE,1)
			for k in 3:
				var a := Vector2(tx,y-148+k*48)
				var col:String = (MINT if on else (ICE if j else GOLD)) if k==target else "656183"
				draw_circle(a,15,Color(INK))
				draw_colored_polygon(PackedVector2Array([a+Vector2.UP*13,a+Vector2.RIGHT*10,a+Vector2.DOWN*13,a+Vector2.LEFT*10]),Color(col))
				draw_circle(a,4,Color.WHITE if idx==k else Color(INK))
			ring(pivot,22,c,elapsed)
			var dir := Vector2(18,0).rotated((idx-1)*0.45)
			draw_line(pivot-dir,pivot+dir,Color.WHITE,5)
		if not on:
			box(x-8,y-176,16,176,"be51ff85")
			box(x-2,y-176,4,176,PINK)
		lamp(x-24,y-6,48,c)
		if absf(x-bot.position.x)>155: sign_at(x,y-179,"ОТКРЫТО" if on else "ЛУЧ → РОМБ",c,146)

func machine_at(n):
	super.machine_at(n)
	if n[2]>8: return
	var p := Vector2(n[0],floor_at(n[1])-(123 if n[2]==8 else 84))
	var c:String = PINK if n[2]==1 else SKY if n[2]==2 else "fff4cd"
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*33,p+Vector2.RIGHT*25,p+Vector2.DOWN*33,p+Vector2.LEFT*25]),Color(c))
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*33,p+Vector2.RIGHT*25,p+Vector2.DOWN*33]),Color("8037ae99"))
	if flags&n[2]:
		for i in 5: draw_line(p,p+Vector2(350,0).rotated(-0.4+i*0.16),Color([PINK,"ffc970","baffab",SKY,"a788ff"][i]+"a8"),3)
