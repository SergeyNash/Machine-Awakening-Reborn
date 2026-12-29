extends "res://reactor.gd"

const PINK = "ff91ec"
const SKY = "73ebff"
# Floor, mirror, receiving facet (top to bottom).
const MIRRORS = [[1,1110,2],[0,1890,0],[0,3020,1],[3,1360,0],[4,2220,2],[4,3130,1],[2,2020,2],[2,3520,0],[2,3960,1]]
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
	return "Оптика" if nearby()>=0 else ""

func interaction_hint()->String:
	return "Открой оптику у заслона" if nearby()>=0 else ""

const CONTINUE_RECT := Rect2(190,275,180,43)
const TRAVEL := 1.15
var solved_time := -1.0
var solved_color := 0
var board := -1
var stage := 1
var turns := [0,0,0]
const LIGHT = ["586681","ff575f","54fa94","ffe15d","529aff","fb74ff","51faff","ffffff"]
const TINT = ["Нет света","Красный","Зелёный","Жёлтый","Синий","Пурпурный","Голубой","Белый"]

func terrain_action()->bool:
	var i := nearby()
	if i<0: return false
	solved_time = -1.0
	board = i
	stage = mini(5,1+String.num_int64(lit,2).count("1"))
	turns = [0,0,0]
	held.clear()
	jump = 0
	queue_redraw()
	return true

func origin()->Vector2:
	return (get_viewport_rect().size-Vector2(560,330))/2

func target_mask()->int:
	if solved_time>=0: return solved_color
	return [3,5,6][String.num_int64(lit,2).count("1")%3]

func point(j:int)->Vector2:
	if stage>=4: return Vector2(130,100+72*j)
	if stage==1: return Vector2(245,165)
	var flip := 1 if board%2 else -1
	return Vector2(120+j*122,165+(49 if j==1 else -49)*flip)

func goal_angle(j:int)->int:
	if stage>=4: return 1-j
	if j==stage-1: return 0
	return 1 if point(j+1).y>point(j).y else -1

func angle_at(j:int)->int:
	return (turns[j]+5+(board+j)%2+goal_angle(j))%3-1

func mix()->int:
	var mask := 0
	for j in 3:
		if (turns[j]==1 if stage==4 else angle_at(j)==goal_angle(j)): mask |= 1<<j
	return mask

func rotate_glass(j:int):
	if board<0 or solved_time>=0: return
	turns[j] = (turns[j]+1)%(2 if stage==4 else 3)
	sound.play()
	queue_redraw()
	if stage<4:
		for k in stage:
			if angle_at(k)!=goal_angle(k): return
	elif mix()!=target_mask(): return
	solved_color = target_mask()
	solved_time = 0.0
	lit |= 1<<board
	save_here(MIRRORS[board][1])

func confirm_solution():
	if board<0 or solved_time<TRAVEL: return
	board = -1
	solved_time = -1.0
	say("Свет принят • проход открыт")
	queue_redraw()

func touch(id,pos,down):
	if board<0 or stopped or map_open:
		super.touch(id,pos,down)
		return
	held.erase(id)
	if not down: return
	var local:Vector2 = pos-origin()
	if solved_time>=0:
		if CONTINUE_RECT.has_point(local): confirm_solution()
		return
	if CONTINUE_RECT.has_point(local):
		board = -1
		queue_redraw()
		return
	for j in mini(stage,3):
		if local.distance_to(point(j))<34:
			rotate_glass(j)
			return

func _input(e):
	if board<0 or stopped or map_open:
		super._input(e)
	elif e is InputEventKey and e.pressed and not e.echo:
		if solved_time>=0:
			if e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: confirm_solution()
			return
		if e.keycode==KEY_ESCAPE:
			board = -1
			queue_redraw()
		elif e.keycode>=KEY_1 and e.keycode<KEY_1+mini(stage,3):
			rotate_glass(e.keycode-KEY_1)
	elif e is InputEventScreenTouch:
		touch(e.index,e.position,e.pressed and not e.canceled)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		touch(-1,e.position,e.pressed)

func _physics_process(dt):
	if board<0 or stopped or map_open:
		super._physics_process(dt)
	else:
		if solved_time>=0: solved_time += dt
		elapsed += dt
		music.tick()
		queue_redraw()

func ray(a:Vector2,b:Vector2,c:String):
	draw_line(a,b,Color(c+"33"),12)
	draw_line(a,b,Color(c),5)
	draw_line(a,b,Color.WHITE,1)

func crystal(p:Vector2,c:String):
	var poly := PackedVector2Array([p+Vector2.UP*25,p+Vector2.RIGHT*19,p+Vector2.DOWN*25,p+Vector2.LEFT*19])
	draw_colored_polygon(poly,Color(c))
	draw_line(poly[0],poly[1],Color.WHITE,2)
	draw_line(poly[0],poly[3],Color.WHITE,2)
	draw_line(poly[3],poly[1],Color(INK+"66"),2)

func pulse_segment(a:Vector2,b:Vector2,c:String,t:float):
	if t<0 or t>1: return
	var head := a.lerp(b,t)
	draw_line(a.lerp(b,maxf(0,t-0.28)),head,Color(c+"99"),10)
	draw_circle(head,12,Color(c+"55"))
	draw_circle(head,6,Color.WHITE)

func draw_solution():
	var t := fmod(solved_time,TRAVEL+1.5)/TRAVEL
	var goal := Vector2(452,172)
	var color:String = LIGHT[solved_color]
	if stage<4:
		color = GOLD
		goal = Vector2(492,point(stage-1).y)
		var prev := Vector2(31,point(0).y)
		for j in stage+1:
			var dest := goal if j==stage else point(j)
			pulse_segment(prev,dest,PINK,t*(stage+1)-j)
			prev = dest
	else:
		var prism := Vector2(305,172)
		for j in 3:
			if solved_color&(1<<j):
				pulse_segment(point(j),prism,LIGHT[1<<j],t/0.6)
		pulse_segment(prism,goal,color,(t-0.6)/0.4)
	if solved_time>=TRAVEL:
		draw_circle(goal,27,Color(color),false,2)
		if t>=1 and t<1.5:
			var glow := Color(color)
			glow.a = 1-(t-1)*2
			draw_circle(goal,27+36*(t-1),glow,false,3)

func _draw():
	if board<0 or stopped or map_open:
		super._draw()
		return
	var s := get_viewport_rect().size
	box(0,0,s.x,s.y,INK)
	draw_set_transform(origin())
	plate(Rect2(0,0,560,330),"081931",SKY,14)
	var hint:String = ["","Коснись зеркала • направь луч в ромб","Передай луч через оба зеркала","Обойди заслон через три зеркала","Касайся источников, чтобы смешать свет","Направь два луча в призму, третий отведи"][stage]
	if solved_time>=0:
		hint = "Луч достиг цели" if stage<4 else "Получен нужный цвет • "+TINT[solved_color]
	centered(0,32,560,"ПРИЗМА   /   "+("ОТРАЖЕНИЕ" if stage<4 else "СМЕШЕНИЕ"),17,SKY)
	centered(0,58,560,hint,15,ICE)
	var focus_pt := Vector2(305,172)
	if stage>=4:
		var tint := mix()
		var target := target_mask()
		ray(focus_pt,Vector2(452,172),LIGHT[tint])
		crystal(focus_pt,LIGHT[tint])
		crystal(Vector2(452,172),LIGHT[target])
		centered(370,119,164,"ЦЕЛЬ",12,ICE)
		centered(373,143,158,TINT[target],16,LIGHT[target])
		centered(222,221,166,TINT[tint],14,ICE)
		var recipe:String = ["","","","Красный + зелёный","","Красный + синий","Зелёный + синий"][target]
		centered(194,253,340,recipe if stage==4 or solved_time>=0 else "Смешай свет двух цветов",14,GOLD)
	else:
		ray(Vector2(31,point(0).y),point(0),PINK)
		crystal(Vector2(492,point(stage-1).y),GOLD)
		if stage==3:
			alloy(222,point(0).y-25,42,50)
			centered(219,point(0).y+5,48,"×",18,GOLD)
	var live := true
	for j in mini(stage,3):
		var p := point(j)
		var c:String = LIGHT[1<<j] if stage>=4 else PINK
		var angle := angle_at(j)
		var aligned := angle==goal_angle(j)
		var dest := p+Vector2(77,angle*35)
		if stage>=4:
			centered(8,p.y+5,84,TINT[1<<j],13,ICE)
			if stage==4:
				if turns[j]: ray(p,focus_pt,c)
			else:
				if aligned: dest = focus_pt
				ray(p,dest,c)
		elif live:
			if stage==3 and j==0 and angle==0: dest = p+Vector2(102,0)
			if aligned: dest = point(j+1) if j+1<stage else Vector2(492,p.y)
			ray(p,dest,c)
			live = aligned
		draw_circle(p,28,Color(INK))
		draw_circle(p,26+sin(elapsed*4),Color(c),false,2)
		if stage==4:
			draw_circle(p,17,Color(c if turns[j] else "334766"))
			centered(p.x-20,p.y+6,40,"−" if turns[j] else "+",20,INK if turns[j] else ICE)
		else:
			var bar := Vector2(19,angle*10)
			draw_line(p-bar,p+bar,Color(c),7)
			draw_line(p-bar,p+bar,Color.WHITE,3)
	if solved_time>=0:
		draw_solution()
		if solved_time>=TRAVEL:
			plate(CONTINUE_RECT,MINT,ICE)
			centered(190,302,180,"Продолжить",16,INK)
		else:
			box(190,295,180,4,"334766")
			box(190,295,180*solved_time/TRAVEL,4,MINT)
	else:
		plate(CONTINUE_RECT,INK,SKY)
		centered(190,302,180,"Закрыть",15,ICE)
	draw_set_transform(Vector2.ZERO)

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
		var c:String = MINT if on else PINK
		var pivot := Vector2(x,y-98)
		ray(pivot-Vector2(90,0),pivot,c)
		ray(pivot,pivot+Vector2(90,0 if on else -40),c)
		ring(pivot,28,c,elapsed)
		crystal(pivot,c)
		if not on:
			box(x-8,y-176,16,176,"be51ff85")
			box(x-2,y-176,4,176,PINK)
		lamp(x-24,y-6,48,c)
		if absf(x-bot.position.x)>155: sign_at(x,y-179,"ОТКРЫТО" if on else "ОПТИКА",c,146)

func machine_at(n):
	super.machine_at(n)
	if n[2]>8: return
	var p := Vector2(n[0],floor_at(n[1])-(123 if n[2]==8 else 84))
	var c:String = PINK if n[2]==1 else SKY if n[2]==2 else "fff4cd"
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*33,p+Vector2.RIGHT*25,p+Vector2.DOWN*33,p+Vector2.LEFT*25]),Color(c))
	draw_colored_polygon(PackedVector2Array([p+Vector2.UP*33,p+Vector2.RIGHT*25,p+Vector2.DOWN*33]),Color("8037ae99"))
	if flags&n[2]:
		for i in 5: draw_line(p,p+Vector2(350,0).rotated(-0.4+i*0.16),Color([PINK,"ffc970","baffab",SKY,"a788ff"][i]+"a8"),3)

func back_requested():
	if board>=0 and not stopped and not map_open:
		if solved_time>=0: return
		board = -1
		queue_redraw()
	else: super.back_requested()
