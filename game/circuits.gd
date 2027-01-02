extends RefCounted

# Connector bits clockwise from north. Each terminal is evaluated by
# connectivity, so any electrically valid arrangement is accepted.
const DIR := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const COLORS := ["506582","44ffed","ffb648","ff574e"]
const LABELS := ["Лифты","Проводники","Разветвитель","Два контура","Обход аварии"]
const HELP := ["Коснись плитки, чтобы соединить вход и выход","Поворачивай проводники от входа к выходу","Подай ток на оба выхода","Соедини пары одного цвета. Не замыкай линии","Обойди повреждённые секции и запитай оба выхода"]
# Columns run left to right. -1 denotes a burnt-out socket.
const BOARDS := [
	[0,0,0,0,0, 10,10,5,10,10, 0,0,0,0,0],
	[0,3,5,6,0, 10,9,0,3,10, 0,0,0,0,0],
	[0,0,3,5,10, 10,5,14,0,0, 0,0,12,10,5],
	[10,12,0,12,10, 0,3,5,6,0, 5,10,5,10,5],
	[0,3,5,6,-1, 5,14,-1,3,5, 0,9,5,10,5]
]
const BUTTON := Rect2(175,278,210,42)
var stage := 0
var cells := []
var voltage := []
var depth := []
var solved := -1.0
var inputs := {}
var outputs := {}

func start(n:int):
	stage = n
	cells = BOARDS[n].duplicate()
	inputs = {0:1,10:2} if n==3 else {5:1}
	outputs = {9:1,14:1} if n==4 else {9:1} if n<2 else {4:1,14:2 if n==3 else 1}
	solved = -1
	trace()

func trace():
	voltage.resize(15)
	voltage.fill(0)
	depth.resize(15)
	depth.fill(0)
	for source in inputs:
		if not (cells[source]&8): continue
		var queue := [source]
		var bit:int = inputs[source]
		voltage[source] |= bit
		while queue.size()>0:
			var i:int = queue.pop_front()
			for d in 4:
				if not cells[i]&(1<<d): continue
				if (d==1 and i%5==4) or (d==3 and i%5==0): continue
				var j:int = i+[-5,1,5,-1][d]
				if j<0 or j>=15 or cells[j]<=0 or voltage[j]&bit: continue
				if cells[j]&(1<<((d+2)%4)):
					voltage[j] |= bit
					depth[j] = depth[i]+1
					queue.append(j)
	if 3 in voltage: return
	for target in outputs:
		if voltage[target]!=outputs[target] or not cells[target]&2: return
	solved = 0.0

func point(i:int)->Vector2:
	return Vector2(158+61*(i%5),108+61*floori(i/5.0))

func turn(i:int):
	if solved>=0 or cells[i]<=0: return
	cells[i] = ((cells[i]<<1)&15)|(cells[i]>>3)
	trace()

func origin(r)->Vector2:
	return (r.get_viewport_rect().size-Vector2(560,330))/2

func draw(r):
	var s:Vector2 = r.get_viewport_rect().size
	r.box(0,0,s.x,s.y,"030b1a")
	r.draw_set_transform(origin(r))
	r.plate(Rect2(0,0,560,330),"081932","39869a",14)
	r.centered(0,30,560,"СХЕМА %d / 5    •    %s" % [stage+1,LABELS[stage]],18,r.MINT)
	var tip:String = HELP[stage]
	if 3 in voltage: tip = "Короткое замыкание! Раздели линии"
	if solved>=0: tip = "Цепь замкнута • питание подано"
	r.centered(0,58,560,tip,14,r.GOLD if 3 in voltage else r.ICE)
	var wave := fmod(maxf(0,solved),2.1)*9
	for i in 15:
		var p := point(i)
		var c:String = COLORS[voltage[i]]
		r.plate(Rect2(p-Vector2(28,28),Vector2(56,56)),"102842" if cells[i]>0 else "051021",c if cells[i]>0 else "19304a",6)
		if cells[i]<0:
			for side in [-1,1]:
				var v := Vector2(11,side*11)
				r.draw_line(p-v,p+v,Color("ff574e"),4)
		if cells[i]<=0: continue
		for d in 4:
			if not cells[i]&(1<<d): continue
			var q:Vector2 = p+DIR[d]*31
			r.draw_line(p,q,Color(c),8)
			r.draw_line(p,q,Color("ffffff55"),2)
		r.draw_circle(p,10,Color("091328"))
		r.draw_circle(p,6,Color(c))
		if solved>=0 and voltage[i] and absf(wave-depth[i])<0.7:
			r.glow(p.x,p.y,43,c)
			r.draw_circle(p,8,Color.WHITE)
		if inputs.has(i) or outputs.has(i):
			var src := inputs.has(i)
			var bit:int = inputs[i] if src else outputs[i]
			var x := 85 if src else 475
			var color:String = COLORS[bit]
			var on:bool = src or (voltage[i]==bit and cells[i]&2)
			r.draw_line(Vector2(x,p.y),p+Vector2(-30 if src else 30,0),Color(color),4)
			r.draw_circle(Vector2(x,p.y),13,Color("061020"))
			r.draw_circle(Vector2(x,p.y),11,Color(color),on,2 if not on else -1)
			r.centered(x-44,p.y-18,88,("Вход " if src else "Выход ")+("Б" if bit==2 else "А") if stage==3 else ("Вход" if src else "Выход"),12,color)
	if solved<0 or solved>=1:
		r.plate(BUTTON,r.MINT if solved>=0 else r.INK,r.ICE)
		r.centered(175,305,210,"Продолжить" if solved>=0 else "Закрыть",16,r.INK if solved>=0 else r.ICE)
	else: r.box(175,298,210*solved,3,r.MINT)
	r.draw_set_transform(Vector2.ZERO)
