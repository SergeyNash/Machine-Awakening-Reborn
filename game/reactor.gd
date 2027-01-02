extends "res://main.gd"

const STORE = "user://reactor12.cfg"
const HEIGHT = 336
var NAMES_R = ["Корона","Оптика","Распределитель","Насосы","Охладитель"]
var COLORS = ["ff9147","ffbb69","bc96ff","40c4ff","52ffee"]
var BOUNDS = [[480,4360],[460,4240],[0,4480],[510,4520],[460,4420]]
# X and the upper floor. Every lift is reversible.
var LINKS = [[800,1],[1080,2],[1600,0],[3200,0],[3840,1],[4160,2],[2400,3],[3200,3],[2640,1],[2120,2]]
var NODES = [[2400,0,1,"А • ОПТИКА"],[800,4,2,"Б • НАСОСЫ"],[2400,2,4,"С • СВЯЗЬ"],[240,2,8,"Р • РЕАКТОР"],[4190,0,16,"ПАМЯТЬ I"],[4250,4,32,"ПАМЯТЬ II"]]
var WALLS = [[2040,1,0],[2800,3,0],[1510,2,1],[3440,2,2]]
# Floor, centre, type (laser, vent, coil), phase offset.
var TRAPS = [[0,1930,0,0],[0,2830,2,3],[0,3610,0,4],[1,1170,0,2],[1,2910,2,4],[1,3500,0,6],[2,1790,2,3],[2,2950,0,0],[2,3170,2,4],[3,1360,1,1],[3,1870,1,5],[3,3520,1,0],[3,3840,2,4],[4,1210,1,0],[4,1950,2,2],[4,2820,1,4],[4,3620,2,1]]
var PITS = [[0,3880],[1,1410],[2,1980],[3,1610],[4,1540],[4,2270],[4,3920]]
const RED = "ff573d"
var world_id := 2
var title := "Реактор"
var legend := "А, Б  Контуры    С  Связь    Р  Реактор"
var symbols := {1:"А",2:"Б",4:"С",8:"Р",16:"I",32:"II"}
var messages := {1:"А запущен • открыт западный шлюз",2:"Б запущен • открыт восточный шлюз",4:"Питание подано • к реактору",8:"Реактор запущен"}
var memories := ["В день остановки нас отвели под город.", "Снизу до сих пор зовут по старой линии."]
var ending_line := "В Литейной загорелись печи."
var store_path := STORE
var row := 2
var flags := 0
var home := Vector2i(530,2)
var ride_to := -1
var travel := 0.0
var map_open := false
var task := 0
var hits := 0
var missed := false
var message := ""
var duration := 0.0
var beat := 0.0
var reboot := 0.0
var view := Vector2.ZERO


func floor_at(n:int)->int:
	return 262+(n-4)*HEIGHT

func layout():
	GATES = []
	LEDGES = []
	for n in BOUNDS.size():
		var x:int = BOUNDS[n][0]
		for pit in PITS:
			if pit[0]!=n: continue
			LEDGES.append(Rect2(x,floor_at(n),pit[1]-48-x,24))
			x = pit[1]+48
		LEDGES.append(Rect2(x,floor_at(n),BOUNDS[n][1]-x,24))
	for rect in LEDGES: terrain.index_rect(rect)

func _ready():
	super._ready()
	passed = true
	active = 73
	var cfg := ConfigFile.new()
	if cfg.load("user://display.cfg")==OK:
		music.mix_level = clampi(int(cfg.get_value("display","mix",80)),0,100)
		music.offset_ms = clampi(int(cfg.get_value("display","offset",0)),-250,250)
		fx = cfg.get_value("display","effects",true)
	if cfg.load(store_path)==OK:
		flags = int(cfg.get_value("r","flags",0)) & 63
		var point = cfg.get_value("r","home",home)
		if point is Vector2i and point.y in range(BOUNDS.size()) and point.x>=BOUNDS[point.y][0] and point.x<=BOUNDS[point.y][1]:
			home = point
		deaths = int(cfg.get_value("r","deaths",0))
		play_time = float(cfg.get_value("r","time",0))
		if flags&8:
			flags = 0
			home = Vector2i(530,2)
			deaths = 0
			play_time = 0
	restore()
	view = focus()
	music.change(active,36)
	music.resume_music()

func save_here(x:int):
	home = Vector2i(x,row)
	var cfg := ConfigFile.new()
	cfg.set_value("r","home",home)
	cfg.set_value("r","flags",flags)
	cfg.set_value("r","deaths",deaths)
	cfg.set_value("r","time",play_time)
	save_extra(cfg)
	if cfg.save(store_path)!=OK: say("Не удалось сохранить")

func save_extra(_cfg:ConfigFile):
	pass

func restore():
	row = home.y
	bot.position = Vector2(home.x,floor_at(row)-15)
	bot.velocity = Vector2.ZERO
	held.clear()
	jump = 0
	grace = 0
	terrain.update(self,bot.position,get_viewport_rect().size)

func focus()->Vector2:
	var s := get_viewport_rect().size
	var y := floor_at(row)-15.0 if ride_to<0 else bot.position.y
	return Vector2(clampf(bot.position.x-s.x*0.5,0,maxf(0,4640-s.x)),y-s.y/2-60)

func say(t:String):
	message = t
	duration = 2.3

func link()->int:
	for p in LINKS:
		if absf(bot.position.x-p[0])<59 and row in [p[1],p[1]+1]:
			return p[1]+1 if row==p[1] else p[1]
	return -1

func node_here()->int:
	for p in NODES:
		if p[1]==row and absf(bot.position.x-p[0])<64: return p[2]
	return 0

func objective()->String:
	match flags&7:
		0: return "Найди А наверху и Б внизу"
		1: return "Контур Б • нижний ярус"
		2: return "Контур А • верхний ярус"
		3: return "Включи связь в центре карты"
	return "Вернись к реактору слева"

func pattern()->Array:
	match task:
		1: return [0,4]
		2: return [1,4,6]
		4: return [0,3,6]
	return [0,2,5,7]

# Retain a short, bounded grace period only for the exact cue shown to the player.
var shown_at := -1000
var shown_task := 0
var shown_index := -1

func cue_ready()->bool:
	return floori(beat)==pattern()[hits]

func pulse():
	var target:int = pattern()[hits]
	var tablet_panel := world_id in [4,6,8]
	if tablet_panel:
		music.tick()
		beat = fposmod(music.cursor+music.phase,8)
	if not accept_cue(target):
		hits = 0
		missed = true
		return
	apply_hit()

func accept_cue(target:int)->bool:
	var delta := fposmod(beat-target+4,8)-4
	var late := world_id in [4,6,8] and delta>=1 and delta<=1.24 and shown_task==task and shown_index==hits and Time.get_ticks_msec()-shown_at<=100
	shown_index = -1
	return cue_ready() or late

func remember_cue(ready:bool):
	shown_index = hits if ready else -1
	shown_task = task
	shown_at = Time.get_ticks_msec()

func apply_hit():
	missed = false
	hits += 1
	sound.pitch_scale = 1+0.18*hits
	sound.play()
	if hits<pattern().size(): return
	activate_node()

func activate_node():
	last_node = task
	switch_time = elapsed
	flags |= task
	save_here(roundi(bot.position.x))
	say(messages[task])
	if task==8: reboot = 0.01
	task = 0
	sound.pitch_scale = 1

func extra_action()->String:
	return ""

func terrain_action()->bool:
	return false

func interact():
	if not bot.is_on_floor() or ride_to>=0 or cooldown>0: return
	if terrain_action(): return
	var id := node_here()
	if id:
		if flags&id: say(memories[0 if id==16 else 1] if id>8 else "Уже включено")
		elif (id==4 and flags&3!=3) or (id==8 and not (flags&4)): say(objective())
		elif id>8:
			flags |= id
			save_here(roundi(bot.position.x))
			say(memories[0 if id==16 else 1])
			duration = 5
		else:
			task = id
			shown_index = -1
			hits = 0
			missed = false
			held.clear()
			bot.velocity = Vector2.ZERO
			jump = 0
		return
	ride_to = link()
	if ride_to>=0:
		for p in LINKS:
			if p[1]==mini(row,ride_to) and absf(bot.position.x-p[0])<59:
				bot.position.x = p[0]
				break
		travel = 0
		jump = 0
		bot.velocity = Vector2.ZERO
		held.clear()

func toggle_map():
	map_open = not map_open
	held.clear()
	if map_open: music.freeze_audio()
	else: music.resume_music()
	queue_redraw()

func menu():
	get_tree().change_scene_to_file("res://campaign.tscn")

func pause_map():
	stopped = false
	if not map_open: toggle_map()

func restart_world():
	if FileAccess.file_exists(store_path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(store_path))!=OK:
		confirming_restart = false
		return
	get_tree().reload_current_scene()

func _notification(what):
	if reboot>0 and stopped and what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
		stopped = false
		music.resume_music()

func back_requested():
	if won:
		if reboot>3: menu()
	elif stopped: super.back_requested()
	elif map_open: toggle_map()
	elif task:
		task = 0
		sound.pitch_scale = 1
	elif reboot<=0: super.back_requested()

func persist_settings():
	var cfg := ConfigFile.new()
	cfg.load("user://display.cfg")
	cfg.set_value("display","mix",music.mix_level)
	cfg.set_value("display","offset",music.offset_ms)
	cfg.set_value("display","effects",fx)
	if cfg.save("user://display.cfg")!=OK: push_warning("Settings write failed")

func touch(id,pos,down):
	held.erase(id)
	if not down: return
	var s := get_viewport_rect().size
	if won:
		if reboot>3: menu()
		return
	if stopped:
		var before := [fx,music.mix_level,music.offset_ms]
		super.touch(id,pos,down)
		if before!=[fx,music.mix_level,music.offset_ms]: persist_settings()
		if not stopped and map_open: music.freeze_audio()
		return
	if map_open:
		if Rect2(s/2+Vector2(-249,99),Vector2(145,46)).has_point(pos): menu()
		else: toggle_map()
		return
	if task:
		if Rect2(s/2+Vector2(-90,76),Vector2(180,48)).has_point(pos):
			task = 0
			sound.pitch_scale = 1
		elif Rect2(s/2+Vector2(-175,0),Vector2(350,70)).has_point(pos): pulse()
		return
	if pos.y<60 and pos.x<inset+124:
		toggle_map()
		return
	if pos.distance_to(controls()[3])<26:
		pause_game()
		return
	if ride_to>=0 or reboot>0: return
	if pos.distance_to(controls()[2]-Vector2(101,0))<44:
		interact()
		return
	if pos.y>s.y-120: super.touch(id,pos,down)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and not stopped:
		if won:
			if reboot>3: menu()
			return
		if task:
			if e.keycode==KEY_ESCAPE:
				task = 0
				sound.pitch_scale = 1
			elif e.keycode in [KEY_SPACE,KEY_ENTER]: pulse()
			return
		if map_open or e.keycode==KEY_M:
			toggle_map()
			return
		if e.keycode==KEY_E:
			interact()
			return
		if ride_to>=0: return
	var previous_fx := fx
	super._input(e)
	if fx!=previous_fx: persist_settings()

func _process(_dt):
	sample_frame(Time.get_ticks_usec(),not stopped and not map_open and not won)

func _physics_process(dt):
	if stopped or map_open: return
	queue_redraw()
	elapsed += dt
	play_time += dt
	music.tick()
	music.arrange(mix_stage(),dt)
	beat = fposmod(music.cursor+music.phase,8)
	duration = maxf(0,duration-dt)
	if reboot>0:
		reboot += dt
		won = reboot>2.5
		return
	if task: return
	cooldown = maxf(0,cooldown-dt)
	terrain.update(self,bot.position,get_viewport_rect().size)
	if ride_to>=0:
		travel = advance_ride(dt)
		bot.position.y = lerpf(floor_at(row),floor_at(ride_to),smoothstep(0,1,travel))-15
		if travel>=1:
			row = ride_to
			ride_to = -1
			save_here(roundi(bot.position.x))
	elif cooldown<=0:
		walk(dt)
	view = view.lerp(focus(),1-exp(-10*dt))
	scroll = view.x

func walk(dt):
	var d := horizontal_input()
	if d: face = d
	steer(d,dt)
	grace = 0.09 if bot.is_on_floor() else grace-dt
	bot.velocity.y += (480 if submerged() else 970)*dt
	if jump>0 and grace>0:
		bot.velocity.y = -325 if submerged() else -385
		jump = 0
		grace = 0
		sound.play()
	jump -= dt
	bot.move_and_slide()
	bot.position.x = clampf(bot.position.x,BOUNDS[row][0]+14,BOUNDS[row][1]-14)
	for w in WALLS:
		if w[1]==row and not (flags&w[2]) and absf(bot.position.x-w[0])<31:
			bot.position.x = w[0]+signf(bot.position.x-w[0])*31
			bot.velocity.x = 0
	run_pixels += absf(bot.velocity.x)*dt
	idle_time = idle_time+dt if not d else 0
	var lost := bot.position.y>floor_at(row)+48 or moving_hit()
	for p in TRAPS:
		if p[0]!=row or absf(bot.position.x-p[1])>22: continue
		var hot := fposmod(beat+p[3],8)<3
		if extra_danger(p) or (p[2]==0 and hot) or (p[2]==1 and hot and bot.position.y>floor_at(row)-62) or (p[2]==2 and bot.position.y>floor_at(row)-48):
			lost = true
	if lost:
		deaths += 1
		restore()
		cooldown = 0.52
		say("Возврат к последней точке")

func moving_hit()->bool:
	return false

func extra_danger(_p)->bool:
	return false

func sign_at(x,y,t,c,w=138):
	plate(Rect2(x-w/2,y-22,w,26),"060f22ef",c,5)
	centered(x-w/2,y-4,w,t,13,c)

# Two reusable arc strips per ring. Feather the edges in local units.
var rotors := {}

func spin_strip(p:Vector2,radius:float,spin:float,c:String,kind:int):
	var key := "%d:%s:%s" % [kind,radius,c]
	if not rotors.has(key):
		var vertices := PackedVector3Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		var count := 14 if kind==2 else 16
		var length := [0.32,0.21,0.33][kind] as float
		var half := 2.5 if kind==0 else 1.0
		var radii := [radius-half-0.42,radius-half+0.42,radius+half-0.42,radius+half+0.42]
		for k in count:
			var tint := Color(c)
			if kind==0 and k%4: tint = Color("697b99")
			if kind==2 and k%2==0: tint = Color("ffebbc")
			for i in 13:
				var unit := Vector2.from_angle(k*TAU/count+length*i/12.0)
				var base := vertices.size()
				for j in 4:
					var v:Vector2 = unit*radii[j]
					vertices.append(Vector3(v.x,v.y,0))
					colors.append(Color(tint,0.0 if j==0 or j==3 else 1.0))
					if i and j:
						var a := base+j
						indices.append_array(PackedInt32Array([a-5,a-4,a,a-5,a,a-1]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		rotors[key] = mesh
	draw_mesh(rotors[key],null,Transform2D(spin,p))

func ring(p:Vector2,radius:float,c,spin:float):
	glow(p.x,p.y,radius*1.9,c+"83")
	draw_circle(p,radius,Color("080f24"))
	if world_id in [4,6,8] and reboot<=0:
		spin_strip(p,radius-3,spin,c,0)
		spin_strip(p,radius*0.68,-spin,c,1)
	else:
		for i in 16:
			var a := spin+i*TAU/16
			draw_arc(p,radius-3,a,a+0.32,9,Color(c if i%4==0 else "697b99"),5,true)
			draw_arc(p,radius*0.68,-a,-a+0.21,6,Color(c),2,true)
	draw_circle(p,radius*0.5,Color(c+"46"))
	draw_circle(p,radius*0.27,Color(c))
	draw_circle(p,radius*0.16,Color("fffbe6"))

func machine_at(n):
	var x:int = n[0]
	var y := floor_at(n[1])
	var on := bool(flags&n[2])
	var c:String = MINT if on else COLORS[n[1]]
	if n[2]>8:
		if not on:
			ring(Vector2(x,y-48+sin(elapsed*3)*6),22,GOLD,elapsed)
			sign_at(x,y-100,n[3],GOLD)
			if node_here()==n[2]: sign_at(x,y-135,"История города • по желанию",ICE,238)
		return
	var radius := 85 if n[2]==8 else 46
	var p := Vector2(x,y-radius-38)
	for k in [-1,1]:
		var edge:int = x+k*(radius+17)
		chrome(edge-7,y-208,14,207)
		for j in 6:
			lamp(edge-6,y-28-j*30,12,c if on or beat>j else "355275")
		draw_line(p,Vector2(edge,y-16),Color("354465"),14)
	ring(p,radius,c,elapsed*(0.6 if on else 0.13)+reboot+spin_up(n[2]))
	if n[2]==8:
		draw_arc(p,76,-PI/2,-PI/2+TAU*(0.01+0.98*minf(1,reboot/2)),72,Color(MINT),4)
	alloy(x-40,y-28,80,28)
	lamp(x-34,y-23,68,c)
	sign_at(x,y-150 if radius==46 else y-162,n[3],c,160)

func trap_art(p):
	if p[2]>=4:
		train_art(p)
		return
	var x:int = p[1]
	var y := floor_at(p[0])
	var t := fposmod(beat+p[3],8)
	var hot := t<3
	var c := RED if hot else GOLD if t>=7 else MINT
	if p[2]==2:
		alloy(x-20,y-12,40,12)
		for i in 5:
			var a := Vector2(x-16+i*8,y-10)
			draw_colored_polygon(PackedVector2Array([a+Vector2(-4,0),a+Vector2(0,-19),a+Vector2(4,0)]),Color("ff7148"))
		glow(x,y-10,40,"ff481488")
		sign_at(x,y-94,"Прыжок",GOLD,86)
		return
	alloy(x-26,y-7,52,15)
	lamp(x-20,y-8,40,c)
	if p[2]==0:
		chrome(x-7,y-323,14,160)
		alloy(x-24,y-174,48,20)
		lamp(x-16,y-157,32,c)
		laser_column(x,y-142,y-8,hot,t>=7)
	else:
		for i in 8:
			var h := fposmod(elapsed*2+i*0.13,1)
			var a := Vector2(x+sin(i*5+h)*15,y-8-h*(84 if hot else 18))
			draw_circle(a,4+h*7,Color(c,0.68*(1-h)))
	glow(x,y-14,58,c+"91")
	plate(Rect2(x-62,y-181,124,39),INK,c)
	centered(x-60,y-166,120,"ЛАЗЕР" if p[2]==0 else "ПАР",11,c)
	for j in 8:
		box(x-54+j*14,y-161,11,8,RED if (j+p[3])%8<3 else "296475")
		if floori(beat)==j: box(x-54+j*14,y-150,11,3,"ffffff")

func draw_backdrop_machines(_s):
	pass

func landscape(s):
	skyline(s,(s.y-360)/2)
	draw_set_transform(Vector2.ZERO)
	box(0,0,s.x,s.y,Color("13092b64").blend(Color(COLORS[row]+"1d")))
	draw_set_transform(-view.round())
	for n in 5:
		var y := floor_at(n)
		if y<view.y-50 or y>view.y+s.y+300: continue
		var c:String = COLORS[n]
		for k in range(floori(view.x/320),ceili((view.x+s.x)/320)+1):
			var x := k*320
			if x>view.x+s.x+40: continue
			beam(x,y-308,16,308,"242b4a")
			for j in 7: box(x+3,y-295+j*40,9,18,c+"74")
			box(x,y-256,320,8,"091826")
			box(x,y-252,320,2,c+"83")
			if fx:
				glow(x+110,y-227,148,c+"47")
				for j in 10:
					box(x+28+j*29,y-fposmod(elapsed*(8+j)+j*175,260),2,3,c+"a0")
		for edge in BOUNDS[n]:
			if edge<view.x-44 or edge>view.x+s.x+44: continue
			beam(edge-10,y-302,20,303,"374769")
			for j in 9: lamp(edge-6,y-18-j*29,12,c)
	draw_backdrop_machines(s)
	for rect in LEDGES:
		var y:int = int(rect.position.y)
		if y<view.y-42 or y>view.y+s.y: continue
		var a := maxi(int(rect.position.x),int(view.x)-40)
		var b := mini(int(rect.end.x),int(view.x+s.x)+40)
		if a>=b: continue
		var c:String = COLORS[4+(y-262)/HEIGHT]
		box(a,y,b-a,50,"09162b")
		var start := int(rect.position.x)+floori((a-rect.position.x)/80)*80
		for x in range(start,b,80):
			var w := mini(80,int(rect.end.x)-x)
			if w>7: alloy(x,y,w,19)
			if w>=40: lamp(x+10,y+11,24,c)
			draw_line(Vector2(x,y+21),Vector2(x+w,y+46),Color("344063"),6)
		box(a,y,b-a,2,"e6ffff")
	for pit in PITS:
		var y := floor_at(pit[0])
		if y+39<view.y or y+35>view.y+s.y or absf(pit[1]-view.x-s.x/2)>s.x/2+50: continue
		for j in 6: box(pit[1]-44+j*16,y+35,9,3,RED)
	for p in LINKS:
		var x:int = p[0]
		if x<view.x-80 or x>view.x+s.x+80: continue
		var y := floor_at(p[1])
		if y+HEIGHT<view.y-38 or y>view.y+s.y+120: continue
		for k in [-54,54]:
			beam(x+k,y,6,HEIGHT,"304665")
			for j in 11: box(x+k,y+20+j*29,5,10,"42fffe92")
		if draw_lift(x,y): continue
		var moving := ride_to>=0 and bot.position.x==x
		if moving: tower.cabin(self,x,bot.position.y+15,ride_to<row,true)
		else:
			if y+25>=view.y: tower.cabin(self,x,y,false,true)
			if y+HEIGHT-112<=view.y+s.y: tower.cabin(self,x,y+HEIGHT,true,true)
	for w in WALLS:
		var y := floor_at(w[1])
		var x:int = w[0]
		if x<view.x-78 or x>view.x+s.x+78 or y<view.y-12 or y>view.y+s.y+310: continue
		var open := bool(flags&w[2])
		var h := 103 if open else 304
		alloy(x-19,y-304,38,h)
		for i in range(0,h-14,24):
			if view.y-48<=y-300+i and y-300+i<=view.y+s.y+48: lamp(x-14,y-300+i,28,MINT if open else RED)
		if w[2]: sign_at(x,y-152,"Открыто" if open else "Нужен "+symbols[w[2]],MINT if open else GOLD,112)
	draw_water(s)
	for p in TRAPS:
		if absf(floor_at(p[0])-view.y-230)<340 and p[1]>view.x-80 and p[1]<view.x+s.x+80: trap_art(p)
	for n in NODES:
		if absf(floor_at(n[1])-view.y-230)<340 and n[0]>view.x-130 and n[0]<view.x+s.x+130: machine_at(n)
	draw_set_transform((bot.position-view).round(),0,Vector2(face,1))
	avatar()
	draw_set_transform(Vector2.ZERO)

func map_pos(x,n)->Vector2:
	return Vector2(59+x*0.109,79+n*41)

func diagram(s):
	box(0,0,s.x,s.y,"02081ceb")
	draw_set_transform((s-Vector2(600,360))/2)
	plate(Rect2(24,18,552,324),"070f25f9","6487a7",15)
	centered(35,47,530,title+"   /   "+objective(),15,ICE)
	for i in BOUNDS.size():
		draw_line(map_pos(BOUNDS[i][0],i),map_pos(BOUNDS[i][1],i),Color(COLORS[i]),4)
		centered(28,84+i*41,24,str(BOUNDS.size()-i),12,COLORS[i])
	for p in LINKS:
		var a := map_pos(p[0],p[1])
		var spacing := map_pos(p[0],p[1]+1).y-a.y
		draw_line(a,a+Vector2(0,spacing),Color("93bede"),3)
		for d in [0,spacing]: draw_circle(a+Vector2(0,d),5,Color(ICE))
	for w in WALLS:
		if not flags&w[2]:
			var a := map_pos(w[0],w[1])
			box(a.x-4,a.y-11,8,22,RED)
	for n in NODES:
		if n[2]>8 and not (flags&n[2]): continue
		var a := map_pos(n[0],n[1])
		var c := MINT if flags&n[2] else GOLD
		plate(Rect2(a-Vector2(16,12),Vector2(32,24)),INK,c,4)
		centered(a.x-16,a.y+5,32,symbols[n[2]],14,c)
	var me := map_pos(bot.position.x,row)
	if node_here() and (node_here()<16 or flags&node_here()):
		me.y += 20 if row==0 else -21
		draw_line(me+Vector2(0,-6 if row==0 else 6),me+Vector2(0,-10 if row==0 else 10),Color.WHITE,2)
	draw_circle(me,7,Color("ffffff"),false,2)
	draw_circle(me,3,Color("ffffff"))
	centered(30,272,540,"● Вы    "+legend+"    ▌ Заслон",12,ICE)
	plate(Rect2(51,281,145,42),INK,"63869d")
	centered(51,307,145,"В меню",15,ICE)
	centered(200,302,350,"Память %d/2 • необязательно" % count_bits(flags&48),14,MINT)
	centered(200,319,350,"Коснись карты для возврата",11,ICE)
	draw_set_transform(Vector2.ZERO)

func rhythm(s):
	if world_id not in [4,6,8]: box(0,0,s.x,s.y,"03091ddf")
	draw_set_transform(s/2)
	plate(Rect2(-242,-139,484,278),"06162afc",MINT,16)
	centered(-220,-105,440,"СИНХРОНИЗАЦИЯ   •   "+str(hits)+" / "+str(pattern().size()),16,MINT)
	centered(-225,-77,450,"Начни снова с первой отметки" if missed else "Нажми в момент вспышки жёлтой доли",15,ICE)
	for i in 8:
		var j := pattern().find(i)
		var c := MINT if j>=0 and j<hits else GOLD if j>=0 else "203952"
		var x := -191+i*48
		plate(Rect2(x,-60,44,41),c,ICE if floori(beat)==i else INK)
		centered(x,-33,44,str(i+1),18,ICE if j<0 else INK)
		if floori(beat)==i: box(x,-15,44,4,"ffffff")
	var ready := cue_ready()
	if world_id in [4,6,8]:
		remember_cue(ready)
	plate(Rect2(-175,0,350,70),GOLD if ready else INK,GOLD)
	centered(-175,43,350,"ЖМИ" if ready else "Жди долю "+str(pattern()[hits]+1),23,INK if ready else GOLD)
	centered(-90,105,180,"Закрыть",15,ICE)
	draw_set_transform(Vector2.ZERO)

func _draw():
	var s := get_viewport_rect().size
	# No world submission behind the opaque console on the expensive stages.
	if task and world_id in [4,6,8] and not stopped and not map_open:
		draw_set_transform(Vector2.ZERO)
		box(0,0,s.x,s.y,INK)
		rhythm(s)
		return
	landscape(s)
	draw_activation()
	if stopped:
		selection(s)
		return
	if map_open:
		diagram(s)
		return
	if task:
		rhythm(s)
		return
	if reboot>0:
		if reboot<1.75: return
		box(0,0,s.x,s.y,Color(0.23,1,0.92,0.42*exp(-reboot)))
		plate(Rect2(s.x/2-210,60,420,193),INK,MINT)
		centered(s.x/2-200,98,400,messages[8],24,MINT)
		centered(s.x/2-200,130,400,ending_line,15,ICE)
		for j in 2:
			if flags & (16<<j):
				centered(s.x/2-200,158+j*22,400,memories[j],13,GOLD)
		centered(s.x/2-200,224,400,"Память %d/2    •    %s" % [count_bits(flags&48),"В меню" if won else "Подача энергии…"],15,ICE)
		return
	pads(0)
	var cx := s.x/2
	draw_navigation(cx)
	sign_at(s.x-inset-24,36,"Ⅱ",ICE,44)
	for i in 8:
		var x := cx-94+i*24
		var on := floori(beat)==i
		plate(Rect2(x,10,20,22),GOLD if on else INK,COLORS[row],4)
		centered(x,26,20,str(i+1),12,INK if on else ICE)
	plate(Rect2(cx-182,35,364,22),"040f24ec","30435b",4)
	centered(cx-181,51,362,message if duration>0 else objective(),13,GOLD if duration>0 else ICE)
	plate(Rect2(s.x-inset-175,12,116,24),INK,"39516c",4)
	centered(s.x-inset-175,29,116,location_text(),11,COLORS[row])
	if ride_to<0 and (link()>=0 or node_here() or extra_action()!=""):
		var p:Vector2 = controls()[2]-Vector2(101,0)
		if extra_action()!="" and draw_special(p): return
		draw_circle(p,36,Color(INK))
		draw_circle(p,34,Color(GOLD),false,2)
		centered(p.x-34,p.y+5,68,extra_action() if extra_action()!="" else ("Вверх" if link()<row else "Вниз") if link()>=0 else ("Архив" if node_here()>8 else action_label()),14,GOLD)

func action_label()->String:
	return "Пульт"

func draw_special(_p:Vector2)->bool:
	return false

func location_text()->String:
	return str(BOUNDS.size()-row)+" • "+NAMES_R[row]

func draw_lift(_x,_y)->bool:
	return false

func draw_water(_s):
	pass

# A waypoint represents a departure from one end of a lift, or a terminal.
# Propagate travel costs backwards only when a lock or objective changes.
var routes := []
var route_flags := -1

func passage(a,b,n)->bool:
	for w in WALLS:
		if w[1]==n and not (flags&w[2]) and minf(a,b)<w[0] and w[0]<maxf(a,b):
			return false
	return true

func objective_mask()->int:
	if flags&8: return 0
	if flags&3!=3: return 3 & ~flags
	return 4 if not (flags&4) else 8

func rebuild_routes():
	route_flags = flags
	routes.clear()
	var goals := objective_mask()
	for node in NODES:
		if node[2]&goals:
			routes.append({"x":node[0],"floor":node[1],"to":node[1],"cost":0.0,"goal":node})
	for p in LINKS:
		for i in 2:
			routes.append({"x":p[0],"floor":p[1]+i,"to":p[1]+1-i,"cost":INF,"goal":[]})
	for k in routes.size():
		var changed := false
		for a in routes:
			if a.cost==0: continue
			for b in routes:
				if a.to!=b.floor or b.cost==INF: continue
				var cost := 325.0+absf(a.x-b.x)+float(b.cost)
				if cost<a.cost and passage(a.x,b.x,a.to):
					a.cost = cost
					a.goal = b.goal
					changed = true
		if not changed: break

func waypoint()->Dictionary:
	if flags!=route_flags: rebuild_routes()
	var best := {}
	var distance := INF
	for p in routes:
		if p.floor!=row: continue
		var cost := absf(bot.position.x-p.x)+float(p.cost)
		if cost<distance and passage(bot.position.x,p.x,row):
			distance = cost
			best = p
	return best

func mini_pos(x,n)->Vector2:
	return Vector2(inset+8+x*0.022,13+36.0*n/(BOUNDS.size()-1))

func interaction_hint()->String:
	return ""

func draw_navigation(cx):
	var goals := objective_mask()
	plate(Rect2(inset,5,116,52),INK,MINT,6)
	for n in BOUNDS.size():
		draw_line(mini_pos(BOUNDS[n][0],n),mini_pos(BOUNDS[n][1],n),Color(COLORS[n] if n==row else "548098"),2)
	for l in LINKS:
		draw_line(mini_pos(l[0],l[1]),mini_pos(l[0],l[1]+1),Color("8bb7cf"),1.5)
	for w in WALLS:
		if not flags&w[2]:
			var a := mini_pos(w[0],w[1])
			box(a.x-1.5,a.y-3,3,6,RED)
	for n in NODES:
		if not (goals & n[2]): continue
		var goal := mini_pos(n[0],n[1])
		draw_colored_polygon(PackedVector2Array([goal+Vector2.UP*5,goal+Vector2.RIGHT*4,goal+Vector2.DOWN*5,goal+Vector2.LEFT*4]),Color(GOLD))
	var me := mini_pos(bot.position.x,lerpf(row,ride_to,travel) if ride_to>=0 else row)
	draw_circle(me,5,Color(INK))
	draw_circle(me,3.5,Color.WHITE)
	var tip := interaction_hint() if ride_to<0 else ""
	if not tip.is_empty():
		plate(Rect2(cx-134,58,268,20),"041329f5","795f33",4)
		centered(cx-133,73,266,tip,13,GOLD)


func submerged()->bool:
	return false

var last_node := 0

func spin_up(id)->float:
	if id!=last_node: return 0
	return TAU*smoothstep(0,1.5,elapsed-switch_time)

func draw_activation():
	var t := elapsed-switch_time
	if last_node==0 or t>1.65: return
	var point:Array = NODES[0]
	for n in NODES:
		if n[2]==last_node: point=n
	var p := Vector2(point[0],floor_at(point[1])-(123 if last_node==8 else 84))-view.round()
	var c:String = [MINT,MINT,"7cfff1","ffad38","8cefff","53e9ff","ff94f7","c7ff61","ffc46b"][world_id]
	discharge(p,t,c)
	var power := smoothstep(0,1.1,t)
	match world_id:
		2:
			for side in [-1,1]:
				for i in 9:
					if i>power*9: break
					var a := p+Vector2(side*(56+i*29),66)
					lamp(a.x,a.y,22,MINT)
		3:
			if last_node==4:
				box(p.x-5,p.y-78,10,78*minf(t*3,1),"ffda62")
				for k in 12:
					var v := Vector2(1,0).rotated(k*TAU/12+power*PI)
					draw_line(p+v*23*power,p+v*32*power,Color("ffcd52"),9)
				draw_arc(p,20*power,0,TAU,48,Color("fff2ad"),13)
		4:
			for i in 17:
				var pos := Vector2(fposmod(i*113-650*t*t,get_viewport_rect().size.x),83+i*9)
				draw_line(pos,pos+Vector2(75*power,0),Color(0.6,0.94,1,0.55*(1-power)),2)
		5:
			for i in 3:
				var age := clampf(t-i*0.16,0,1.3)
				var arc := PackedVector2Array()
				for j in 41:
					var v := Vector2.from_angle(j*TAU/40)*(12+age*134)
					arc.append(p+Vector2(v.x,v.y*0.29+54))
				draw_polyline(arc,Color(c,0.87*(1-age/1.3)),2)
			if fx:
				for i in 12:
					var age := clampf(t-i*0.043,0,1)
					var a := p+Vector2((i*57%150)-75+9*sin(i+5*age),55-163*age)
					draw_circle(a,2+i%4,Color("caffff",1-age),false,1)
		6:
			var spectrum := ["ff576d","ff995d","ffdf54","52ffa5","5afffa","649bff","d680ff"]
			for i in 7:
				var dir := Vector2(410*minf(1,4*t),0).rotated(-0.9+power*0.72+i*0.08)
				draw_line(p,p+dir,Color(spectrum[i],0.72*(1-power)),5)
		7:
			for side in [-1,1]:
				var bolt := PackedVector2Array([p])
				for j in range(1,10):
					var dy := sin(j*24+floorf(t*17))*17*(1-power)
					bolt.append(p+Vector2(side*j*31*minf(1,t*3),dy+4*j))
				draw_polyline(bolt,Color(c,0.42*(1-power)),7)
				draw_polyline(bolt,Color("f7ffff",1-power),2)
		8:
			for i in 7:
				var age := clampf((t-i*0.055)*0.95,0,1)
				var v := Vector2.from_angle(TAU*i/7-PI/2)
				var a := p+v*lerpf(160,27,smoothstep(0,1,age))
				draw_line(a,a+v*18,Color(c,1-age),3)
				draw_circle(a,4*(1-age),Color.WHITE)

func advance_ride(dt:float)->float:
	return minf(1,travel+dt/1.5)


func mix_stage()->int:
	return 2+count_bits(flags&7)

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

func train_hit()->bool:
	for p in TRAPS:
		if p[0]!=row or p[2] not in [4,6]: continue
		for x in tracks(p):
			if absf(bot.position.x-x)<24 and (p[2] in [4,6] or bot.position.y>floor_at(row)-45): return true
	return false

func train_art(p):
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


# Reuse one brushed metal detail strip instead of hundreds of per-frame rectangles.
var brushed:ImageTexture
func alloy(x,y,w,h):
	if world_id not in [4,6,8]:
		super.alloy(x,y,w,h)
		return
	if brushed==null:
		var img := Image.create(768,20,false,Image.FORMAT_RGBA8)
		img.fill(Color("345477"))
		for k in range(4,764,6):
			var n := (k*17)%19
			img.fill_rect(Rect2i(k,3,2+n%4,14),Color("405e85" if n%2 else "2a4567"))
			img.fill_rect(Rect2i(k,2+n%15,2,1),Color("7196ad"))
		for j in [0,1,3,16,18]:
			img.fill_rect(Rect2i(0,j,768,1),Color("8caeca" if j==1 else "203153"))
		brushed = ImageTexture.create_from_image(img)
	box(x-1,y-1,w+2,h+2,"030817")
	draw_texture_rect_region(brushed,Rect2(x,y,w,h),Rect2(0,0,w,20))
	patina(x,y,w,h)
	for u in [x+3,x+w-6]:
		for v in [y+3,y+h-6]:
			box(u,v,3,3,"081329")
			box(u,v,2,1,"b0d0e9")
