extends RefCounted

# Screen space keeps the whole flight visible even if the player reverses.
var shots:Array[float] = []
var armed := true
var width := 640.0

func reset():
	armed = true
	shots.clear()

func advance(distance:float,radius:float,count:int,w:float,dt:float):
	width = w
	if distance>radius+46: armed = true
	if armed and distance<=radius and shots.is_empty():
		armed = false
		for i in count: shots.append(1.03+i*0.68)
	for i in shots.size(): shots[i] -= dt/1.6
	if not shots.is_empty() and shots[0]*w < -50: shots.pop_front()

func hits(px:float)->bool:
	for u in shots:
		if absf(u*width-px)<23: return true
	return false

func draw(r,left:float,y:float):
	for u in shots:
		var x := left+u*width
		if x>left+width+16: continue
		var p := Vector2(x,y)
		r.glow(x,y,34,"ff53269d")
		for j in 3:
			r.draw_line(p+Vector2(12,j*4-4),p+Vector2(29+j%2*14,j*4-4),Color("ff722c96"),2)
		r.box(x-6,y-3,21,6,"320d1b")
		r.box(x-6,y-1,21,2,"fff2aa")
		for d in [-1,1]:
			r.draw_colored_polygon(PackedVector2Array([p+Vector2(5,0),p+Vector2(12,7*d),p+Vector2(18,7*d),p+Vector2(13,0)]),Color("ff682e"))
			r.draw_colored_polygon(PackedVector2Array([p+Vector2(-16,0),p+Vector2(1,10*d),p+Vector2(-3,0)]),Color("ffecab" if d<0 else "ff6832"))
			r.draw_line(p+Vector2(-15,0),p+Vector2(1,10*d),Color("ff522a"),1.5)
