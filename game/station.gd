extends "res://reactor.gd"

var security := preload("res://security.gd").new()
const LIFTS := 64
var circuit := preload("res://circuits.gd").new()
var panel_id := 0
var powered := false
var bridge:StaticBody2D

func _init():
	NAMES_R = ["Корона","Охлаждение","Турбинный зал","Клапаны","Водозабор"]
	NODES[2] = [240,2,4,"С • РАЗВОДКА"]
	NODES[3] = [2400,2,8,"Р • РЕАКТОР"]
	legend = "А • Б  Питание    С  Разводка    Р  Реактор"
	messages[1] = "А включён • работает верхний лифт"
	messages[2] = "Б включён • лазер на ярусе 3 отключён"
	messages[4] = "Оба контура готовы • к Р в центре"
	BOUNDS[0][0] = 1280
	BOUNDS[1][0] = 630
	BOUNDS[3][0] = 820
	BOUNDS[4][0] = 560
	# Keep the landing pads clear of the drawbridge.
	PITS.erase([2,1980])

func layout():
	super.layout()
	var y := floor_at(2)
	# Replace the uninterrupted middle deck by two banks.
	terrain = preload("res://terrain.gd").new()
	for slab in LEDGES.duplicate():
		if slab.position.y==y:
			LEDGES.erase(slab)
	LEDGES.append(Rect2(0,y,1840,24))
	LEDGES.append(Rect2(2060,y,2420,24))
	for slab in LEDGES: terrain.index_rect(slab)
	bridge = StaticBody2D.new()
	bridge.position = Vector2(1950,y+9)
	shape(bridge,Vector2(220,18),true)
	bridge.collision_layer = 0
	add_child(bridge)

func _ready():
	super._ready()
	var cfg := ConfigFile.new()
	if cfg.load(store_path)==OK and not (int(cfg.get_value("r","flags",0))&8):
		security.disabled = int(cfg.get_value("r","disabled",0)) & 255
		powered = bool(cfg.get_value("r","power",true))
	update_grid()

func save_extra(cfg:ConfigFile):
	cfg.set_value("r","power",powered)
	cfg.set_value("r","disabled",security.disabled)

func update_grid():
	bridge.collision_layer = 1 if flags&3 else 0
	if flags&1 and not LINKS.has([2240,0]): LINKS.append([2240,0])
	if flags&2 and not LINKS.has([2590,3]): LINKS.append([2590,3])
	if flags&2: TRAPS.erase([2,2950,0,0])
	route_flags = -1

func objective()->String:
	if not powered: return "Включи лифты на ярусе 3"
	match flags&7:
		0: return "Запитай А наверху и Б внизу"
		1: return "Насосы Б • ярус 1"
		2: return "Оптика А • ярус 5"
		3: return "Соедини контуры • С слева, ярус 3"
	return "Запусти Р в центре • ярус 3"

func extra_action()->String:
	if not powered and link()>=0: return "Ток"
	if node_here() in [1,2,4,8] and not flags&node_here(): return "Схема"
	return ""

func interaction_hint()->String:
	if not powered: return "У лифта нажми «Ток»"
	var tip := security.hint(self)
	if tip!="": return tip
	if node_here()==8 and flags&4: return "Замкни цепь и повтори ритм"
	return ""

func interact():
	if not bot.is_on_floor() or ride_to>=0 or cooldown>0 or panel_id: return
	var id := node_here()
	if not powered and link()>=0: id = LIFTS
	if id==LIFTS or (id in [1,2] and not flags&id) or (id==4 and flags&7==3) or (id==8 and flags&7==7):
		panel_id = id
		circuit.start(0 if id==LIFTS else 4 if id==8 else 3 if id==4 else 1+count_bits(flags&3))
		held.clear()
		bot.velocity = Vector2.ZERO
		jump = 0
		queue_redraw()
	else: super.interact()

func proceed():
	if circuit.solved<1: return
	var id := panel_id
	panel_id = 0
	if id==LIFTS:
		powered = true
		save_here(roundi(bot.position.x))
		say("Лифты включены")
		super.interact()
	elif id==8:
		super.interact()
	else:
		task = id
		activate_node()
		update_grid()

func back_requested():
	if panel_id and not stopped:
		if circuit.solved<0: panel_id = 0
		queue_redraw()
	else: super.back_requested()

func can_fire()->bool:
	return powered and not panel_id and not task and not stopped and not won and not map_open and ride_to<0 and reboot<=0 and cooldown<=0

func restore():
	super.restore()
	security.reset()

func walk(dt):
	if powered: security.tick(self,dt)
	super.walk(dt)

func moving_hit()->bool:
	return security.hit

func touch(id,pos,down):
	if reboot>0 and not won: return
	if down and can_fire() and pos.distance_to(security.button(self))<38:
		held.erase(id)
		security.fire(self)
		return
	if not panel_id or stopped:
		super.touch(id,pos,down)
		return
	if not down: return
	var p:Vector2 = pos-circuit.origin(self)
	if circuit.BUTTON.has_point(p):
		if circuit.solved<0: panel_id = 0
		else: proceed()
		return
	if circuit.solved>=0: return
	for i in 15:
		if Rect2(circuit.point(i)-Vector2(29,29),Vector2(58,58)).has_point(p) and circuit.cells[i]>0:
			circuit.turn(i)
			sound.play()
			return

func _input(e):
	if reboot>0 and not won: return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_X and can_fire():
		security.fire(self)
		return
	if panel_id and not stopped and e is InputEventKey:
		if e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE: back_requested()
			elif e.keycode in [KEY_ENTER,KEY_SPACE]: proceed()
		return
	super._input(e)

const Ignition = preload("res://ignition.gd")
var ignition_beat := 0.0

func activate_node():
	super.activate_node()
	if reboot<=0: return
	security.reset()
	held.clear()
	ignition_beat = 0
	music.arrange(1,3.0)
	var frozen := music.stream_paused
	music.change(active,36)
	if frozen: music.freeze_audio()
	else: music.resume_music()

func _physics_process(dt):
	if reboot>0:
		if stopped: return
		elapsed += dt
		reboot += dt
		music.tick()
		# Keep the ending reachable even if the device loses audio output.
		ignition_beat = maxf(ignition_beat,maxf(music.clock,reboot-0.45)/music.STEP)
		music.arrange(1+mini(4,floori(ignition_beat/6)),dt*3)
		won = ignition_beat>=32
		queue_redraw()
		return
	if panel_id and not stopped:
		music.tick()
		if circuit.solved>=0: circuit.solved += dt
		queue_redraw()
		return
	if ride_to>=0: security.reset()
	super._physics_process(dt)

func _draw():
	if reboot>0 and not stopped and not won:
		Ignition.draw(self,get_viewport_rect().size,ignition_beat)
		return
	if panel_id and not stopped: circuit.draw(self)
	else:
		super._draw()
		if can_fire():
			security.reticle(self)
			var p := security.button(self)
			centered(p.x-55,p.y-40,110,"В такт • пробой" if security.chain==2 else "Огонь",12,GOLD)

func draw_lift(x,y)->bool:
	if powered: return false
	for h in [y,y+HEIGHT]:
		alloy(x-59,h,118,15)
		sign_at(x,h-64,"БЕЗ ТОКА",GOLD,106)
	return true

func draw_water(s):
	if powered and ride_to<0: security.paint(self)
	if row>=3 or ride_to>=3:
		var y := floor_at(4)+4
		box(view.x,y,s.x,152,"0a577da1")
		for i in 26:
			var x:float = view.x+i*s.x/26
			box(x,y+3*sin(i+elapsed*2),s.x/26,2,"7dfaff")
			box(x,y+10+fposmod(i*31+elapsed*6,110),12,2,"46c0dc")
	if absf(view.x+s.x/2-2400)>s.x/2+650: return
	var y := floor_at(2)
	if absf(view.y-y)<335:
		if flags&3:
			alloy(1840,y,220,18)
			for k in 11: lamp(1843+20*k,y+3,14,MINT)
		else:
			for k in 11: box(1843+20*k,y+18,14,2,RED)
		if flags&2: sign_at(2950,y-76,"Лазер отключён",MINT,154)

func draw_backdrop_machines(s):
	if view.x>2730 or view.x+s.x<2070: return
	var top := floor_at(0)-296
	var bottom := floor_at(4)
	var a := maxf(top,view.y-4)
	var b := minf(bottom,view.y+s.y+4)
	if b<=a: return
	var pulse := 1.0-smoothstep(0,0.65,music.phase)
	var running := bool(flags&8)
	box(2224,a,352,b-a,"040c1def")
	for d in [-1,1]:
		var color:String = "44ebff" if d<0 else "ffac44"
		var live := bool(flags&(1 if d<0 else 2))
		var x:int = 2400+d*116
		chrome(x-11,a,22,b-a)
		box(x-6,a,12,b-a,"071427")
		box(x-3,a,6,b-a,color if live else "284058")
		for i in 8:
			var h := a+fposmod(i*70+d*elapsed*75,560)
			if h<b-12 and live: lamp(x-5,h,10,color)
		for y in range(floori(a/74)*74,ceili(b),74):
			draw_line(Vector2(x+d*21,y),Vector2(x+d*67,y+65),Color("405772"),9)
			alloy(x-20,y,40,13)
		box(x+d*69,a,6,b-a,"607d96")
	for n in 5:
		var y := floor_at(n)-119
		if y<view.y-162 or y>view.y+s.y+162: continue
		var c:String = MINT if running else ("61caff" if flags&1 else "385473") if n<2 else ("ffb65c" if flags&2 else "5c4650")
		if n==2: c = MINT if flags&4 else "765aaa"
		var p := Vector2(2400,y)
		glow(p.x,p.y,187,c+"83")
		for k in 6:
			var q := p+Vector2(0,45*k-109)
			var radius := 75+8*sin(elapsed*1.6+k) if running else 74.0
			box(q.x-radius,q.y,2*radius,21,"142541")
			for i in 10:
				var dx := fposmod(i*15+elapsed*(58 if running else 11),150)
				box(q.x-75+dx,q.y+3,7,14,c+"99")
			box(q.x-76,q.y+19,152,2,c)
		if n==2:
			for i in 12:
				var angle := TAU*i/12+elapsed*(1.6 if running else 0.06)
				draw_arc(p,107+3*pulse,angle,angle+0.38,8,Color(c),5)
