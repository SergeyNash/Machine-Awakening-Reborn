extends RefCounted

var switches := [false,false,true,false]
var PAIRS = [0,1,1,2]
const RUN = Rect2(304,266,214,48)
const EXIT = Rect2(42,266,140,48)
var travel := -1.0
var destination := 3

func _init(id:int=4):
	if id in [1,2]:
		destination = id
		switches = [false,false,false,false]
	if id==2: PAIRS = [1,0,1,2]


func origin(r)->Vector2:
	return (r.get_viewport_rect().size-Vector2(560,340))/2

func lane(i:int,k:int)->int:
	if switches[k] and i in [PAIRS[k],PAIRS[k]+1]:
		return 2*PAIRS[k]+1-i
	return i

func path()->PackedVector2Array:
	var pts := PackedVector2Array([Vector2(45,99)])
	var i := 0
	for k in 4:
		pts.append(Vector2(82+k*94,99+i*40))
		i = lane(i,k)
		pts.append(Vector2(160+k*94,99+i*40))
	pts.append(Vector2(488,99+i*40))
	return pts

func ready()->bool:
	return path()[-1].y==99+40*destination

func tap(r,p:Vector2):
	if travel>=0: return
	if EXIT.has_point(p): r.back_requested()
	elif RUN.has_point(p) and ready(): travel = 0
	elif Rect2(74,76,376,168).has_point(p):
		var k := floori((p.x-74)/94)
		switches[k] = not switches[k]
		r.sound.play()

func draw(r):
	var s:Vector2 = r.get_viewport_rect().size
	r.box(0,0,s.x,s.y,"030b19")
	r.draw_set_transform(origin(r))
	r.plate(Rect2(5,5,550,330),r.INK,r.CYAN,16)
	r.centered(0,35,560,["","АНТЕННА • НАПРАВЬ СИГНАЛ","НАСОС • СОЕДИНИ ТРУБЫ","МОСТ РАЗРУШЕН"][destination],20,r.AMBER)
	r.centered(0,60,560,"Переключай секции касанием. Соедини вход с зелёным выходом.",15,r.ICE)
	for k in 4:
		var x := 82+k*94
		r.plate(Rect2(x-6,76,90,168),"0d2f42" if switches[k] else "102038","457496")
		for i in 4:
			var a := Vector2(x,99+i*40)
			var b := Vector2(x+78,99+lane(i,k)*40)
			r.draw_line(a,b,Color("71869e"),5)
			r.draw_line(a,b,Color("152233"),2)
	for i in 4:
		var y := 99+i*40
		r.draw_line(Vector2(442,y),Vector2(488,y),Color("668296"),4)
		r.draw_circle(Vector2(495,y),12,Color(r.MINT if i==destination else r.RED))
		r.centered(480,y+5,30,"✓" if i==destination else "×",16,r.INK)
	var pts := path()
	r.draw_polyline(pts,Color(r.MINT if ready() else r.GOLD),5,true)
	var t := clampf(travel*5.5,0,8.99)
	var p := pts[floori(t)].lerp(pts[floori(t)+1],fmod(t,1))
	r.plate(Rect2(p-Vector2(15,10),Vector2(30,20)),r.GOLD,"ffffff",4)
	r.box(p.x+3,p.y-6,8,7,r.INK)
	r.plate(EXIT,r.INK,"728597")
	r.centered(42,296,140,"Назад",16,r.ICE)
	r.plate(RUN,r.MINT if ready() else "193041","4c7b91")
	r.centered(304,296,214,"Путь готов" if travel>=0 else ("Перевести" if destination==3 else "Включить") if ready() else "Тупик",17,r.INK if ready() else r.GOLD)
	r.draw_set_transform(Vector2.ZERO)
