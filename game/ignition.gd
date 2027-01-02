extends RefCounted

const CYAN = "43ffdf"
const AMBER = "ffae39"

static func cable(r,a:Vector2,b:Vector2,t:float,c:String):
	r.draw_line(a,b,Color("020919"),10)
	r.draw_line(a,b,Color("355066"),5)
	if t<=0: return
	var p := a.lerp(b,minf(t,1))
	r.draw_line(a,p,Color(c),5)
	r.draw_line(a,p,Color.WHITE,1)
	if t<1: r.glow(p.x,p.y,31,c)

static func grid(r,s:Vector2,b:float):
	var scale_factor := lerpf(1.95,1.0,smoothstep(6,14,b))
	var origin := s/2-Vector2(0,14)
	r.draw_set_transform(origin,0,Vector2.ONE*scale_factor)
	var reach := s.x/2+80
	for i in range(-2,3):
		var y := 52*i
		var t := b-10-absf(i)*2
		for side in [-1,1]:
			var c:String = CYAN if side<0 else AMBER
			var x:float = side*110
			r.alloy(x-27,y-16,54,32)
			cable(r,Vector2(0,y),Vector2(x,y),t/2,c)
			cable(r,Vector2(x,y),Vector2(side*reach,y),(b-16-absf(i))/4,c)
			r.ring(Vector2(x,y),13,c if t>=2 else "44556a",maxf(0,t-2)*1.3)
			for k in 5:
				var pos := Vector2(side*(162+k*59),y)
				var lit := b>16+absf(i)+4*absf(pos.x-x)/(reach-110)
				r.box(pos.x-16,y-10,32,20,"0a172a")
				if lit: r.lamp(pos.x-11,y-2,22,c)
				else: r.box(pos.x-11,y-2,22,4,"283653")
				if lit: r.glow(pos.x,y,33,c+"88")
		if i<2: cable(r,Vector2(0,y),Vector2(0,y+52),b-9,CYAN)
	for side in [-1,1]:
		var y:float = 144*side
		cable(r,Vector2(0,y),Vector2.ZERO,(b-4)/5,AMBER if side>0 else CYAN)
	var size := Vector2.ONE*172
	for layer in 2:
		var angle := (b-4)*minf(1.3,(b-4)*0.12) if layer else 0.0
		r.draw_set_transform(origin,angle,Vector2.ONE*scale_factor)
		r.draw_texture_rect_region(r.METAL,Rect2(-size/2,size),Rect2(layer*256,0,256,256))
	r.draw_set_transform(origin,0,Vector2.ONE*scale_factor)
	var power := smoothstep(4,10,b)
	r.ring(Vector2.ZERO,32,CYAN,b*power)
	r.draw_circle(Vector2.ZERO,4+12*power,Color.WHITE)
	r.glow(0,0,(80+26*cos(TAU*b))*power,CYAN)
	for i in 12:
		var a := i*TAU/12+b*0.23
		r.draw_arc(Vector2.ZERO,84,a,a+0.38,12,Color(AMBER if b>=4+i*0.5 else "374660"),3)

static func foundry(r,s:Vector2,b:float):
	r.draw_set_transform(s/2)
	var w := s.x/2
	r.alloy(-w,87,w*2,22)
	cable(r,Vector2(-w,-116),Vector2(w,-116),(b-23)/3,AMBER)
	for i in range(-1,2):
		var x := i*180
		var age := b-26-i
		var heat := smoothstep(0,1.5,age)
		cable(r,Vector2(x,-116),Vector2(x,-54),age+1,AMBER)
		r.alloy(x-68,-73,136,35)
		r.plate(Rect2(x-60,-46,120,105),"090f20","506278",12)
		for side in [-1,1]: r.alloy(x+side*64-8,-42,16,128)
		r.box(x-47,48-80*heat,94,80*heat,"ff5913")
		for k in 5:
			r.box(x-46+k*19,-34,16,84,"2d1f24")
			r.box(x-45+k*19,46-76*heat,14,76*heat,"ffbd37")
		r.alloy(x-72,46,144,14)
		r.box(x-40,60,80,25*heat,"ff7619")
		r.box(x-31,60,62,25*heat,"ffe98e")
		r.glow(x,25,156*heat,"ff8516")
		for k in 28:
			var u := fposmod(age*0.54+k*0.618,1)
			if u>heat: continue
			r.box(x+sin(7*k+u*2)*(35+30*u),76-u*180,2,4,Color(1,0.82,0.36,1-u))

static func draw(r,s:Vector2,b:float):
	if b<4:
		r.landscape(s)
		r.draw_activation()
	else:
		r.draw_texture_rect(r.hall,Rect2(Vector2.ZERO,s),false)
		r.box(0,0,s.x,s.y,"041225cf" if b<23 else "310e1f9f")
		if b<23: grid(r,s,b)
		else: foundry(r,s,b)
	r.draw_set_transform(Vector2.ZERO)
	for mark in [4,10,23]:
		var flash := maxf(0,1-absf(b-mark)*2.1)
		if flash>0: r.box(0,0,s.x,s.y,Color(0.82,1,1,flash*0.52))
	var msg := "Реактор набирает обороты"
	if b>=23: msg = "В Литейной зажигаются печи"
	elif b>=16: msg = "Энергия поступает в Литейную"
	elif b>=10: msg = "Подключение ярусов"
	r.plate(Rect2(s.x/2-161,s.y-53,322,37),"041325ed",AMBER if b>=23 else CYAN)
	r.centered(s.x/2-160,s.y-29,320,msg,16,"edffff")
