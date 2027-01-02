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
		for i in count: shots.append(1.25+i*0.69)
	for i in shots.size(): shots[i] -= dt/1.6
	if not shots.is_empty() and shots[0]*w < -50: shots.pop_front()

func hits(px:float)->bool:
	for u in shots:
		if absf(u*width-px)<23: return true
	return false

func draw(r,left:float,y:float):
	for u in shots:
		var x := left+u*width
		if x>left+width+18:
			if u<1.26:
				var edge := left+width-36
				r.plate(Rect2(edge-17,y-30,47,37),"371425","ff9832")
				r.centered(edge-17,y-5,47,"‹‹",24,"ffe295")
				r.box(edge-17,y+10,47*clampf((1.26-u)*4,0,1),3,"ffb43b")
			continue
		var p := Vector2(x,y)
		# The bright blade is centred on the hit test. The wake fades behind it.
		var jet := 5.0*sin(39*r.elapsed)
		if r.fx:
			r.glow(x+4,y,39,"ff4815ae")
			r.draw_colored_polygon(PackedVector2Array([p+Vector2(12,-4),p+Vector2(61+jet,0),p+Vector2(12,4)]),Color("ff500d90"))
			for j in 3:
				var age := fposmod(r.elapsed*6+j*0.37,1)
				var a := p+Vector2(20+age*38,(j-1)*age*9)
				r.draw_line(a,a+Vector2(9,0),Color(1,0.64,0.18,1-age),1.5)
		r.box(x-8,y-5,25,10,"160c20")
		r.box(x-4,y-3,21,6,"e34515")
		r.box(x-4,y-1,31+jet,2,"fff2aa")
		for d in [-1,1]:
			var v := Vector2(0,d)
			var tip := p-Vector2(19,0)
			var wing := p+Vector2(2,0)+v*11
			var notch := p-Vector2(3,0)
			r.draw_colored_polygon(PackedVector2Array([tip,wing,notch]),Color("ffefb0" if d<0 else "ff7025"))
			r.draw_polyline(PackedVector2Array([tip,wing,notch]),Color("641326"),2)
			r.draw_line(tip,wing,Color("fffedf" if d<0 else "ff4925"),1)
			r.draw_colored_polygon(PackedVector2Array([p+Vector2(5,0)+v*3,p+Vector2(13,0)+v*9,p+Vector2(20,0)+v*9,p+Vector2(15,0)+v*3]),Color("ff832c"))
		r.draw_line(p-Vector2(16,0),p+Vector2(3,0),Color.WHITE,2)
		for j in 2:
			r.box(x+3+j*5,y-4,2,8,"ffbb58")
