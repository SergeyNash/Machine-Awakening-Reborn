extends RefCounted

const CAP = [8,5,3]
var goal := [4,4,0]
var stage := 4

func _init(id:int=4):
	stage = id
	if id==1: goal = [5,0,3]
	if id==2: goal = [3,2,3]

const HOT = "ff992e"
const MINT = "51ffdf"
const INK = "051529"
var fill := [8,0,0]
var history := []
var source := -1
var target := -1
var flow := 0.0
var advice := ""
var casting := 0.0

func move(a:Array,i:int,j:int)->Array:
	var b := a.duplicate()
	var n := mini(a[i],CAP[j]-a[j])
	b[i] -= n
	b[j] += n
	return b

# Breadth-first search gives one useful move even after a detour.
func hint()->Vector2i:
	var queue := [[fill,Vector2i(-1,-1)]]
	var seen := {str(fill):true}
	while not queue.is_empty():
		var pair:Array = queue.pop_front()
		for i in 3:
			for j in 3:
				var b := move(pair[0],i,j)
				if seen.has(str(b)): continue
				seen[str(b)] = true
				var first:Vector2i = Vector2i(i,j) if pair[1].x<0 else pair[1]
				if b==goal: return first
				queue.append([b,first])
	return Vector2i(-1,-1)

func select(i:int):
	if flow>0 or fill==goal: return
	advice = ""
	if i==source:
		source = -1
	elif source<0:
		if fill[i]>0: source = i
		else: advice = "В этом ковше нет металла"
	elif fill[i]==CAP[i]:
		advice = "Ковш полон. Выбери другой"
	else:
		history.append(fill)
		target = i
		fill = move(fill,source,target)
		flow = 0.45

func tick(dt:float):
	if flow>0:
		flow = maxf(0,flow-dt)
		if flow==0: source = -1
	elif fill==goal: casting += dt

func origin(r)->Vector2:
	return (r.get_viewport_rect().size-Vector2(560,340))/2

func cup(i:int)->Rect2:
	return Rect2(31+170*i,78,158,158)

func button(i:int)->Rect2:
	return Rect2(32+i*168,276,160,46)

func tap(r,p:Vector2):
	if flow>0: return
	if fill==goal:
		if casting>=1.6 and button(1).has_point(p):
			r.activate_node()
		return
	for i in 3:
		if cup(i).has_point(p):
			select(i)
			r.sound.play()
			return
		if button(i).has_point(p):
			source = -1
			advice = ""
			if i==0: r.back_requested()
			elif i==1 and not history.is_empty(): fill = history.pop_back()
			elif i==2:
				var h := hint()
				advice = "Перелей из ковша %d в ковш %d" % [h.x+1,h.y+1]
			return

func draw(r):
	var s:Vector2 = r.get_viewport_rect().size
	r.box(0,0,s.x,s.y,"030b1b")
	r.draw_set_transform(origin(r))
	r.plate(Rect2(4,4,552,332),INK,HOT,16)
	if stage!=4 and casting>0:
		r.centered(0,49,560,"ФОРМА ЗАКРЕПЛЕНА" if stage==1 else "МЕТАЛЛ ЗАГРУЖЕН",20,MINT)
		for i in 3:
			var x := 110+170*i
			r.alloy(x-43,100,86,121)
			r.box(x-36,107,72,107,INK)
			r.box(x-36,214-12*fill[i],72,12*fill[i],HOT)
			r.glow(x,185,76,HOT+"77")
			r.centered(x-58,249,116,"%d / %d" % [fill[i],CAP[i]],18,MINT)
		if casting>=1.6:
			r.plate(button(1),MINT,MINT)
			r.centered(200,305,160,"Продолжить",16,INK)
		r.draw_set_transform(Vector2.ZERO)
		return
	if casting>0:
		var t := smoothstep(0,1.3,casting)
		var c := Color(HOT).lerp(Color(MINT),t)
		r.centered(0,40,560,"ШЕСТЕРНЯ ГОТОВА" if casting>=1.6 else "ОТЛИВКА",21,c)
		var hub := Vector2(280,159)
		r.glow(280,159,142,c)
		for k in 12:
			var v := Vector2.RIGHT.rotated(k*TAU/12+t*PI/3)
			r.draw_line(hub+v*60,hub+v*89,c if k<ceili(12*t) else Color("273e53"),22)
		r.draw_arc(hub,55,0,TAU,80,Color("263a4d"),36)
		r.draw_arc(hub,55,0,TAU*t,80,c,36)
		r.ring(hub,45,MINT if t>=1 else HOT,t*PI)
		for d in [-1,1]:
			var x:int = 280+166*d
			r.alloy(x-35,91,70,102)
			r.box(x-25,183-82*(1-t),50,82*(1-t),HOT)
			if t<1: r.draw_line(Vector2(x,171),hub+Vector2(d*66,12),Color(HOT),9*(1-t))
		if casting>=1.6:
			r.plate(button(1),MINT,MINT)
			r.centered(200,305,160,"Забрать",18,INK)
		r.draw_set_transform(Vector2.ZERO)
		return
	r.centered(0,34,560,{1:"ПРОГРЕЙ ФОРМУ",2:"РАЗДЕЛИ МЕТАЛЛ",4:"ОТЛЕЙ ШЕСТЕРНЮ"}[stage],20,HOT)
	r.centered(0,58,560,"Отмерь по меткам слева направо  •  %d   /   %d   /   %d" % goal,15,"fff0cb")
	for i in 3:
		var rect := cup(i)
		var x := rect.get_center().x
		var amount := float(fill[i])
		if flow>0: amount = lerpf(amount,history.back()[i],flow/0.45)
		var c:String = MINT if i==source else HOT if goal[i]>0 and amount==goal[i] else "406481"
		r.plate(rect,"0c2338",c,10)
		r.centered(x-75,101,150,"КОВШ "+str(i+1),14,c if c!="406481" else "ddfaff")
		var top:int = 198-CAP[i]*10
		r.alloy(x-48,top-5,96,206-top)
		r.box(x-39,top,78,198-top,"08101f")
		if amount>0:
			r.box(x-39,198-10*amount,78,10*amount,"ff581c")
			r.box(x-39,198-10*amount,78,3,"ffe28b")
			r.glow(x,198-5*amount,59,"ff75188a")
		for n in CAP[i]: r.box(x-39,197-n*10,9,1,"fff7ba")
		if goal[i]>0: r.box(x-52,197-10*goal[i],104,2,MINT)
		r.centered(x-70,226,140,"%d / %d" % [roundi(amount),CAP[i]],18,"ffffff")
	if flow>0:
		var a := cup(source).get_center().x
		var b := cup(target).get_center().x
		var points := PackedVector2Array([Vector2(a,117),Vector2(a,70),Vector2(b,70),Vector2(b,117)])
		r.draw_polyline(points,Color("ff661e"),7)
		r.draw_polyline(points,Color("fff68c"),2)
		r.draw_circle(Vector2(lerpf(a,b,1-flow/0.45),70),6,Color.WHITE)
	var tip := "Сначала выбери, откуда лить. Затем выбери, куда."
	if source>=0: tip = "Льётся до полного ковша или пока первый не опустеет"
	if advice!="": tip = advice
	r.centered(0,260,560,tip,15,MINT)
	for i in 3:
		r.plate(button(i),"10293e","396384")
		r.centered(button(i).position.x,305,160,["Выйти","Отменить ход","Подсказка"][i],15,"dbffff")
	r.draw_set_transform(Vector2.ZERO)
