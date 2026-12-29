extends "res://surge.gd"

const SUN = "ffbe55"
const ROSE = "ff77a5"
const CYAN_CORE = "63ffff"
var verse := 0
var tower_file := "user://tower.cfg"
var motif := 73
var reply := 0
var personal := false
var deadline := -1.0
var release_time := 0.0


func _init():
	world_id = 8
	store_path = "user://core18.cfg"
	title = "Ядро"
	NAMES_R = ["Свет","Мосты","Сердце","Насосы","Глубина"]
	COLORS = ["ffc970","ff93be","ffecaa","6bf5ff","68aaff"]
	BOUNDS = [[360,4320],[380,4450],[190,4570],[330,4470],[410,4330]]
	LINKS = [[850,1],[1500,0],[3930,0],[3660,1],[1120,2],[1780,3],[3950,3],[3430,2],[750,3]]
	MAGNETS = [1500,3660,1780,3950]
	FIELDS = [[1,1170,0],[0,2950,4],[3,1450,2],[2,2850,5],[2,3990,0]]
	NODES = [[3420,0,1,"С • СВЕТ"],[3380,4,2,"В • ВОДА"],[4350,2,4,"Т • ТОК"],[2230,2,8,"Я • ЯДРО"],[660,0,16,"ПАМЯТЬ I"],[1150,4,32,"ПАМЯТЬ II"]]
	WALLS = [[1540,2,1],[3120,2,4],[2250,1,0],[2350,3,0]]
	PITS = [[0,1070],[0,2530],[1,3230],[3,2970],[4,2990]]
	TRAPS = [[0,1980,6,0],[1,2750,2,0],[3,2660,1,3],[4,2320,2,0],[2,1860,0,1],[2,2580,2,0]]
	symbols = {1:"С",2:"В",4:"Т",8:"Я",16:"I",32:"II"}
	legend = "С Свет    В Вода    Т Ток    Я Ядро"
	messages = {1:"Свет вернулся на крыши",2:"Насосы запущены",4:"Ток пошёл • назад к сердцу",8:"Город проснулся"}
	memories = ["Первый удар записал маленький робот из цеха.","Если мы потеряем связь, постучи. Мы ответим."]
	ending_line = "Ты слышишь нас? Мы слышим тебя."

func _ready():
	super._ready()
	var cfg := ConfigFile.new()
	if cfg.load(tower_file)==OK and cfg.get_value("tower","cleared",0)>0:
		var mask = cfg.get_value("tower","pattern",0)
		if typeof(mask)==TYPE_INT and valid_score(mask):
			motif = mask
			personal = true
	for k in [1,4,6,2,5,7,0,3]:
		if not motif&(1<<k): reply |= 1<<k
		if count_bits(reply)==3: break
	music.change(motif,0)
	if flags&4:
		if cfg.load(store_path)==OK: verse = clampi(int(cfg.get_value("r","verse",0)),0,2)

func save_here(x:int):
	super.save_here(x)
	var cfg := ConfigFile.new()
	if cfg.load(store_path)==OK:
		cfg.set_value("r","verse",verse)
		cfg.save(store_path)

func objective()->String:
	match flags&7:
		0: return "Верни свет (С) и воду (В)"
		1: return "Вода В • глубина"
		2: return "Свет С • самый верх"
		3: return "Подай ток Т • справа"
	return "Вернись к Ядру в центре"

func mix_stage()->int:
	if reboot>0: return 5
	if task==8: return 1+verse*2
	return 1+count_bits(flags&7)

func pattern()->Array:
	match task:
		1: return [0,2,3,6]
		2: return [1,3,5,6]
		4: return [0,2,4,5,7]
	var mask:int = [motif,reply,motif|reply][verse]
	var result := []
	for i in 8:
		if mask&(1<<i): result.append(i)
	return result

func interact():
	var old := task
	super.interact()
	if task==8 and old==0:
		deadline = -1
		play_part()

func pulse():
	if task!=8:
		super.pulse()
		return
	if elapsed<release_time: return
	music.tick()
	beat = fposmod(music.cursor+music.phase,8)
	var seq := pattern()
	var delta := fposmod(beat-seq[hits]+4,8)-4
	if not accept_cue(seq[hits]):
		hits = 0
		deadline = -1
		missed = true
		return
	if hits+1==seq.size() and verse<2:
		verse += 1
		hits = 0
		missed = false
		deadline = -1
		play_part()
		save_here(roundi(bot.position.x))
		sound.pitch_scale = 1.65
		sound.play()
		return
	apply_hit()
	if task==8:
		deadline = music.cursor+music.phase-delta+seq[hits]-seq[hits-1]+1.0

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST: return
	if reboot>0 and what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
		stopped = false
		music.resume_music()
	else:
		super._notification(what)

func _physics_process(dt):
	super._physics_process(dt)
	if stopped or map_open: return
	if task==8 and hits>0 and music.cursor+music.phase>=deadline:
		hits = 0
		missed = true
		deadline = -1
	if submerged():
		for stem in music.stems: stem.volume_db -= 6
	if reboot>0:
		won = reboot>=10.5
		if reboot>=CREDITS_AT and credits_time<0: credits_time = 0
		if credits_time>=0: credits_time += dt

const CREDITS_AT = 18.0
var credits_time := -1.0

func advance_ending():
	if credits_time<0:
		credits_time = 0.0
		queue_redraw()
	elif credits_time>0.4:
		menu()

func touch(id,pos,down):
	if reboot>0:
		if won and down: advance_ending()
		return
	super.touch(id,pos,down)

func _input(e):
	if reboot>0:
		if won and e is InputEventKey and e.pressed and not e.echo: advance_ending()
		return
	super._input(e)

func submerged()->bool:
	return row==4 and bot.position.x>1960 and bot.position.x<2720

func moving_hit()->bool:
	return super.moving_hit() or train_hit()

const DISTRICTS = ["Ремцех","Реактор","Литейная","Разгон","Приливы","Призма","Всплеск"]
const LIGHTS = ["55f7db","bd96ff","ff964b","88bfff","32fcff","ff86ce","d2ff79"]

func heart(p:Vector2,r:float,charge:int):
	var kick := pow(1.0-music.phase,4)
	glow(p.x,p.y,r*1.72,"ffa63fc0")
	draw_circle(p,r,Color("14142c"))
	for j in 3:
		var radius := r*(0.94-j*0.16)
		draw_arc(p,radius,0,TAU,92,Color("745242"),6,true)
		if reboot<=0:
			spin_strip(p,radius,elapsed*(0.16+j*0.11)*(-1 if j==1 else 1),SUN,2)
		else:
			for k in 14:
				var a := k*TAU/14+elapsed*(0.16+j*0.11)*(-1 if j==1 else 1)
				draw_arc(p,radius,a,a+0.33,10,Color(SUN if k%2 else "ffebbc"),2,true)
	for i in 7:
		var a := -PI/2+i*TAU/7
		var b := p+Vector2.from_angle(a)*r*0.79
		var c:String = LIGHTS[i] if i<charge else "586182"
		if i<charge:
			draw_line(b,p,Color(c+"aa"),2)
			glow(b.x,b.y,42,c)
		draw_circle(b,r*0.13,Color("130e23"))
		draw_circle(b,r*0.094,Color(c))
		draw_circle(b,r*0.045,Color.WHITE if i<charge else Color("152647"))
	ring(p,r*0.50,SUN,elapsed*(0.6+charge*0.18))
	glow(p.x,p.y,r*(0.6+kick*0.58),SUN)
	draw_circle(p,r*(0.12+0.08*kick),Color("fffce0"))

func machine_at(n):
	if n[2]!=8:
		super.machine_at(n)
		return
	var p := Vector2(n[0],floor_at(2)-101)
	for d in [-1,1]:
		for i in 3:
			var a := p+Vector2(d*78,31*i-31)
			var b := p+Vector2(d*199,60*i-62)
			var c:String = LIGHTS[i*2] if flags&(1<<i) else "3b4860"
			draw_line(a,b,Color("080c21"),11)
			draw_line(a,b,Color(c),4)
			draw_circle(a.lerp(b,fposmod(elapsed+i*0.33,1)),4,Color(c))
	heart(p,87,count_bits(flags&7)*2)
	sign_at(n[0],floor_at(2)-139,"ЯДРО • "+str(count_bits(flags&7))+" / 3",SUN,139)

func draw_water(s):
	super.draw_water(s)
	if row!=4 or view.x+s.x<1900 or view.x>2740: return
	var y := floor_at(4)
	box(1960,y-140,760,141,"056fa49f")
	for i in 38:
		var x := 1960+20*i
		if x<view.x-22 or x>view.x+s.x+55: continue
		box(x,y-142+sin(elapsed*3+i*0.6)*2,21,3,ARC)
		draw_line(Vector2(x,y-137),Vector2(x-55,y),Color("8affff18"),7)
		draw_circle(Vector2(x,y-fposmod(elapsed*27+i*39,135)),1+i%3,Color("cdffffaa"),false,1)
	sign_at(2320,y-143,"ПРИЛИВЫ • ПРЫЖОК",ARC,178)

# Draw each gear as a single rotated sprite instead of rebuilding all arcs per frame.
var cog:ImageTexture
var sunset:ImageTexture

func prepare_gears():
	var sky := Image.create(1,32,false,Image.FORMAT_RGBA8)
	for i in 32:
		sky.set_pixel(0,i,Color("100c29").lerp(Color("ac4438"),i/32.0))
	sunset = ImageTexture.create_from_image(sky)
	var img := Image.create(344,344,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var colors := PackedColorArray([Color("241630"),Color("78404a"),Color("693248"),Color("080f24"),Color("f19756"),Color("697b99"),Color("fffbe6")])
	for y in 344:
		for x in 344:
			var v := Vector2(x-171.5,y-171.5)*0.5
			var r := v.length()
			if r>85: continue
			var a := fposmod(v.angle()*16/TAU,1)
			var k := 0
			if r<8: k = 6
			elif r<13: k = 4
			elif r<22: k = 1
			elif r<42:
				k = 3
				if absf(r-29)<1.5 and a<0.6: k = 4
				if absf(r-39)<2.5 and a<0.8: k = 5 if absf(v.x)>9 and absf(v.y)>9 else 4
			elif r<71 and a<0.13: k = 2
			elif absf(r-78)<4.5 and a<0.72: k = 1
			img.set_pixel(x,y,colors[k])
	cog = ImageTexture.create_from_image(img)

func skyline(s,y0):
	draw_set_transform(Vector2.ZERO)
	if cog==null: prepare_gears()
	draw_texture_rect(sunset,Rect2(Vector2.ZERO,s),false)
	for i in 9:
		var x := fposmod(i*193-scroll*0.22,s.x+200)-90
		if x< -86 or x>s.x+86: continue
		var y:float = y0+118+i*137%145
		draw_set_transform(Vector2(x,y),elapsed*(0.13 if i%2 else -0.22))
		draw_texture_rect(cog,Rect2(-86,-86,172,172),false)
	draw_set_transform(Vector2.ZERO)
	if fx:
		for i in 32:
			var a := Vector2(fposmod(i*129-scroll*0.5,s.x),fposmod(i*59-elapsed*39,s.y))
			draw_line(a,a+Vector2(1,2+i%4),Color("ffcc8791"),1)

func rhythm(s):
	if task!=8:
		super.rhythm(s)
		return
	draw_set_transform(Vector2.ZERO)
	box(0,0,s.x,s.y,"030716ee")
	draw_set_transform((s-Vector2(600,360))/2)
	var seq := pattern()
	var target:int = seq[hits]
	var ready := elapsed>=release_time and cue_ready()
	remember_cue(ready)
	var col:String = [SUN,CYAN_CORE,MINT][verse]
	var name_line:String = ["Твой ритм из Ремцеха" if personal else "Ритм Ремцеха","Ответ города","Общий пульс"][verse]
	centered(0,31,600,"ЯДРО     /     "+str(verse+1)+" из 3     •     "+name_line,19,col)
	for i in 3:
		box(147+i*103,43,98,3,col if i<=verse else "3a3b50")
	centered(0,68,600,"Ещё раз • начни с первой отметки" if missed else "Нажимай «ЖМИ» на каждой отмеченной доле",14,ROSE if missed else ICE)
	for i in 8:
		var x := 70+i*58
		var j := seq.find(i)
		var c:String = SUN if motif&(1<<i) else CYAN_CORE
		var current := floori(beat)==i
		plate(Rect2(x,91,53,63),c if j>=0 and j<hits else INK,c if j>=0 else "36415b",7)
		if current: box(x+3,81,47,5,"ffffff")
		if j>=0:
			draw_circle(Vector2(x+26,109),7,Color(INK if j<hits else c))
		centered(x,142,53,str(i+1),17,INK if j>=0 and j<hits else c if j>=0 else "66748e")
		if i==target: box(x+4,158,45,4,col)
	centered(0,176,600,"Ремцех  +  город" if verse==2 else "Удары   "+str(hits)+" / "+str(seq.size()),14,col)
	plate(Rect2(125,183,350,67),col if ready else INK,col,12)
	centered(125,224,350,"ЖМИ" if ready else "Слушай…" if elapsed<release_time else "Жди долю "+str(target+1),23,INK if ready else col)
	centered(210,282,180,"Отойти от пульта",15,ICE)
	centered(0,336,600,"Пройденные части сохраняются",12,"99b4cf")
	draw_set_transform(Vector2.ZERO)

func play_part():
	var paused := music.stream_paused
	music.change([motif,reply,motif|reply][verse])
	if paused: music.freeze_audio()
	release_time = elapsed+2.7

func _draw():
	if reboot<=0:
		super._draw()
		return
	var s := get_viewport_rect().size
	draw_set_transform(Vector2.ZERO)
	if credits_time>=0:
		Cinema.credits(self,s,credits_time)
		centered(0,s.y/2+151,s.x,"Коснись экрана для возврата в меню",14,SUN)
		return
	if reboot<2.1:
		landscape(s)
		draw_set_transform(Vector2.ZERO)
		var pulse_origin := Vector2(2230,floor_at(2)-101)-view
		var amount := smoothstep(0,2.1,reboot)
		heart(pulse_origin.lerp(s/2,amount),87+74*amount,7)
		discharge(pulse_origin,reboot,SUN)
		for i in 7:
			var a := i*TAU/7+reboot
			spark(pulse_origin,pulse_origin+Vector2.from_angle(a)*reboot*205,LIGHTS[i],i,2)
		box(0,0,s.x,s.y,Color(1,0.93,0.73,smoothstep(1.46,2.1,reboot)))
	else:
		dawn(s,reboot-2.1)

func dawn(s,t:float):
	var morning := smoothstep(0,8,t)
	var horizon:float = s.y*0.68
	var center:float = s.x/2
	var width:float = (s.x-42)/7
	var sky := Color("030e29").lerp(Color("403566"),morning)
	var haze := Color("13455b").lerp(Color("ffac60"),morning)
	for k in 64:
		draw_rect(Rect2(0,k*s.y/64,s.x,s.y/64+1),sky.lerp(haze,smoothstep(0,44,k)))
	var sun := Vector2(center,horizon-150*morning)
	glow(sun.x,sun.y,215,"ffc971")
	draw_circle(sun,48,Color("ffeaad"))
	for i in 50:
		var x := fposmod(i*113+t*2,s.x)
		box(x,i*59%150,1,2,Color(1,1,1,0.8-0.65*morning))
	for i in 2:
		for k in 33:
			var x:float = k*s.x/31-16
			var h:int = 22+(k*71+29*i)%83
			box(x,horizon-h+i*23,s.x/30,h,["61395e89","202247bf"][i])
	var z:int = mini(6,floori(t/0.85))
	for i in 7:
		var start := t-i*0.85
		var x:float = 21+width*(i+0.5)
		var h:int = [73,107,82,57,98,126,87][i]
		var y:float = horizon-h
		var c:String = LIGHTS[i] if start>=0 else "384362"
		var w := minf(62,width-12)
		box(x-w/2,horizon-h,w,h+1,"10172e")
		box(x-w/2,y,4,h,"354662")
		for k in 4:
			for m in 3:
				var col:String = c if start>0.08*k else "25354c"
				box(x-20+m*15,horizon-10-k*11,9,5,col)
		var p := Vector2(x,y)
		if start>=0:
			glow(x,y,67,c+"ad")
			if start<0.7:
				draw_arc(p,7+start*80,0,TAU,48,Color(c,1-start/0.7),2)
		match i:
			0:
				for a in [-1,1]:
					var py := y-13+9*sin(elapsed*4+a) if start>=0 else y-9
					chrome(x+a*12-3,y-38,6,36)
					lamp(x+a*12-9,py,18,c)
				box(x-26,y-40,52,5,c)
			1: ring(p,27,c,maxf(0,start))
			2:
				for j in 3:
					box(x-23+j*18,y-25,12,30,"20223b")
					lamp(x-24+j*18,y-28,14,c)
					if start>0:
						for k in 8:
							draw_circle(Vector2(x-17+j*18+sin(k+t)*6,y-30-fposmod(k*7+t*23,36)),1.6,Color(c))
			3:
				box(x-26,y-12,52,15,"20223b")
				lamp(x-21,y-10,42,c)
			4:
				box(x-7,y-28,14,30,"172643")
				lamp(x-11,y-29,22,c)
				if start>=0:
					var v := Vector2(157,0).rotated(sin(t*1.7)*0.28)
					draw_colored_polygon(PackedVector2Array([p+Vector2.UP*29,p+v,p+v+Vector2.UP*45]),Color(c+"52"))
			5:
				draw_colored_polygon(PackedVector2Array([p+Vector2.UP*37,p+Vector2.RIGHT*20,p+Vector2.DOWN*21,p+Vector2.LEFT*20]),Color(c))
				draw_colored_polygon(PackedVector2Array([p+Vector2.UP*37,p+Vector2.RIGHT*20,p+Vector2.DOWN*21]),Color("45216799"))
			6:
				for a in [-17,17]:
					chrome(x+a-3,y-33,6,34)
					draw_circle(Vector2(x+a,y-33),6,Color(c))
				if start>=0: spark(p+Vector2(-17,-33),p+Vector2(17,-33),c,3,2)
		if i<6:
			var len_x := width*clampf(start/0.85,0,1)
			box(x,horizon-4,len_x,4,c)
	box(0,horizon,s.x,s.y-horizon,"0a1c37")
	for j in 110:
		var x:float = fposmod(j*113+8*sin(elapsed+j),s.x)
		box(x,horizon+6+j*23%89,3+j%19,2,Color(LIGHTS[mini(z,j%7)],0.35))
	box(0,horizon-36,s.x,5,"0b1326")
	if t>2.55:
		var front:float = lerpf(-70,center+334,smoothstep(2.55,9.5,t))
		for i in 5:
			var x:float = front-i*69
			alloy(x,horizon-54,66,18)
			for k in 4: box(x+5+k*15,horizon-50,10,7,"ffe6a4")
		var u := Vector2(front-381,horizon-76)
		var pulse := 1.0-smoothstep(0,0.8,music.phase) if motif&(1<<posmod(music.cursor,8)) else 0.0
		Cinema.carriage(self,u,true,pulse)
		if t>9.2:
			for i in 8:
				var active := bool(motif&(1<<i))
				box(center-47+i*12,horizon-91,9,5,SUN if active else "3b4860")
				if i==posmod(music.cursor,8): box(center-47+i*12,horizon-84,9,2,ICE)
		glow(front+66,horizon-44,32,"ffeb98")
	alloy(center-85,horizon+28,170,21)
	draw_set_transform(Vector2(center,horizon+6),0,Vector2(1.45,1.45))
	avatar()
	draw_set_transform(Vector2.ZERO)
	if t<6.2:
		sign_at(center,46,DISTRICTS[z]+"   •   "+str(z+1)+" / 7",LIGHTS[z],200)
		centered(0,s.y-24,s.x,"Сигнал принят. Передаём дальше.",16,ICE)
	else:
		for strip in 38:
			box(0,strip*3,s.x,3,Color(0.03,0.04,0.13,0.72*(1.0-smoothstep(20,37,strip))))
		centered(0,42,s.x,"ГОРОД ПРОСНУЛСЯ",27,"fff1c8")
		var line := ending_line
		if t>9.2: line = "В шестом вагоне девочка стучит в такт."
		if t>12.2: line = "«Я знала, что ты услышишь»."
		centered(0,66,s.x,line,15,"ffffff")
		centered(0,s.y-43,s.x,"Восемь миров   •   Память Ядра  %d/2" % count_bits(flags&48),14,ICE)
		if won: centered(0,s.y-17,s.x,"Коснись экрана, чтобы перейти к титрам",13,SUN)
	if t<0.75: box(0,0,s.x,s.y,Color(1,0.93,0.73,1-t/0.75))

func back_requested():
	if won: advance_ending()
	elif reboot<=0: super.back_requested()
