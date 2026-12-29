extends RefCounted

const AQUA = "54ffed"
const AMBER = "ffbe61"
const WHITE = "e9ffff"
const NIGHT = "030c1d"
const LENGTH = 13.5

# The same carriage and illuminated panes bookend the trip.
static func carriage(r,p:Vector2,lit:bool,flash:float,number:int=6):
	var x := p.x
	var y := p.y
	r.box(x-3,y-3,102,40,NIGHT)
	r.box(x,y,96,32,"264361")
	r.box(x+3,y+1,90,2,"7297b1")
	r.box(x,y+24,96,4,"ce5937")
	for j in 4:
		var u := x+6+j*17
		r.box(u-1,y+5,16,16,NIGHT)
		r.box(u,y+6,14,13,"ffd384" if lit else "0e263b")
		if lit: r.box(u,y+6,14,3,"fff5c3")
	r.box(x+75,y+5,18,16,NIGHT)
	r.centered(x+75,y+17,18,"0"+str(number),10,AMBER if number==6 else "96adc3")
	for dx in [14,80]:
		r.draw_circle(p+Vector2(dx,34),6,Color(NIGHT))
		r.draw_circle(p+Vector2(dx,34),3,Color("48708a"))
	if number==6 and (lit or flash>0.02):
		r.glow(x+47,y+12,46,Color(AMBER,0.28+0.65*flash))
		r.box(x+40,y+6,14,13,Color("fff3ac",flash))
		r.draw_circle(p+Vector2(46,12),3,Color(NIGHT))
		r.box(x+43,y+15,6,5,NIGHT)
		r.draw_line(p+Vector2(48,17),p+Vector2(52,12-3*flash),Color(NIGHT),1.7)

static func city(r,s:Vector2,t:float):
	var h := s.y*0.64
	var x := s.x*0.68
	var blackout := smoothstep(1.7,3.8,t)
	for k in 38:
		var shade := Color("03091c").lerp(Color("296380").lerp(Color("322d5b"),blackout),k/37.0)
		r.box(0,k*h/38,s.x,h/38+1,shade)
	r.glow(x+72,h-133,148,"87ccec7a")
	r.draw_circle(Vector2(x+72,h-133),32,Color("badfed"))
	for j in 45:
		r.box(fposmod(j*123-t*2,s.x),fposmod(j*37,h-50),1.5,1.5,"b6e6ff99")
	for layer in 2:
		var w := 29+layer*16
		for i in range(-1,ceili(s.x/w)+2):
			var u := i*w-fposmod(t*(1+layer*2),w)
			var height := 35+posmod(i*43+layer*17,85)-layer*15
			var y := h-height
			var c := "233856" if layer==0 else "0b1930"
			r.box(u,y,w-2,height+1,c)
			r.box(u+6,y-9,w*0.43,10,c)
			r.box(u+10,y-23,2,20,c)
			for k in 4:
				if y+k*12>h-12: break
				var on := t<1.6+fposmod(i*0.36+k*0.13,1.8)
				r.box(u+5,y+5+k*12,w*0.51,3,("ffca77" if i%3==0 else "58dfec") if on else "293e58")
	# Relay tower, broken clock and suspension cables.
	var hub := Vector2(x,h-129)
	for d in [-1,1]:
		var line := PackedVector2Array()
		for j in 17:
			var u := j/16.0
			line.append(hub+Vector2(d*(16+u*320),18+u*215-u*u*168))
		r.draw_polyline(line,Color(NIGHT),3)
		r.box(x+d*21-5,h-161,10,162,"071325")
		r.box(x+d*21-1,h-170,2,175,"436582")
	r.box(x-15,h-194,30,195,NIGHT)
	r.box(x-2,h-213,4,43,"437096")
	for j in 7:
		r.box(x-10,h-92+j*12,20,5,AQUA if t<2.8+j*0.13 else "183759")
	r.draw_circle(hub,36,Color(NIGHT))
	for j in 12:
		var v := Vector2.from_angle(j*TAU/12)
		r.draw_line(hub+v*25,hub+v*31,Color(AQUA if t<2.8 else "37617e"),3)
	r.draw_arc(hub,35,0,TAU,60,Color("6785ab"),2)
	r.draw_line(hub,hub+Vector2.from_angle(-1.6+minf(t,2.8)*1.6)*21,Color(AMBER),3)
	r.draw_circle(hub,5,Color(AMBER))
	r.box(0,h,s.x,s.y-h+1,NIGHT)
	for j in 64:
		r.box(fposmod(j*137+sin(j+t)*6,s.x),h+4+fposmod(j*17,s.y-h),6+j%17,2,"22435e")
	r.box(0,h-4,s.x,7,"101e34")
	r.box(0,h-5,s.x,2,"688ba0")
	for j in range(ceili(s.x/70)):
		r.draw_line(Vector2(j*70,h),Vector2(j*70+40,h+43),Color("0c1a31"),10)
		r.box(j*70,h,9,65,"0c1a31")
	var pos := Vector2(s.x*0.58-46-350*(1-smoothstep(0,3.4,t)),h-44)
	var phase := fposmod(maxf(0,t-4.5),3.0)
	if r.signal_started and r.music.clock>=0: phase = fposmod(r.music.clock,3.0)
	var beat := 1.0-smoothstep(0,0.36,fposmod(phase,1.125))
	if phase>2.65: beat = 0
	for j in 6:
		carriage(r,pos+Vector2(j*104,0),t<2.85,beat if j==0 and t>=4.5 else 0.0,6-j)
	if t>=4.5:
		for j in 3:
			var age := phase-1.125*j
			if age>=0 and age<0.92:
				r.draw_arc(pos+Vector2(47,12),15+age*76,0,TAU,48,Color(AMBER,1-age),2)
	var robot := Vector2(s.x*0.26,h+9)
	r.alloy(robot.x-84,robot.y+32,166,19)
	r.draw_set_transform(robot,0,Vector2(2.1,2.1))
	r.draw_texture_rect_region(r.ATLAS,Rect2(-40,-37,64,56),Rect2(0,56*r.model,64,56),Color.WHITE if t>7.5 else Color("46718c"))
	r.draw_set_transform(Vector2.ZERO)
	if t>7.5: r.glow(robot.x+11,robot.y-25,35,"68fffc97")
	for i in 8:
		var active := i in [0,3,6] and t>4.5 and phase>=i*0.375
		r.box(robot.x-42+i*11,robot.y+38,8,4,AMBER if active else "1a344a")
	var text := ["В ту ночь последний поезд шёл через весь город.","Когда погасла башня, поезд встал над водой.","Кто-то постучал по стеклу шестого вагона.","В пустом цехе один робот услышал стук.","И постучал в ответ."]
	var index := 0 if t<2.8 else 1 if t<5.4 else 2 if t<8.4 else 3 if t<11.2 else 4
	r.plate(Rect2(s.x/2-260,s.y-70,520,42),"061327f2","284663",8)
	r.centered(0,s.y-43,s.x,text[index],17,WHITE)
	r.centered(0,s.y-9,s.x,"ПРОЛОГ    /    ШЕСТОЙ ВАГОН",10,AQUA)

static func credits(r,s:Vector2,t:float):
	r.box(0,0,s.x,s.y,"030b1d")
	var x := s.x/2
	var y := s.y/2
	for j in 7:
		var p := Vector2(x-105+j*35,y-126)
		var c:String = ["55f7db","bd96ff","ff964b","88bfff","32fcff","ff86ce","d2ff79"][j]
		var h := 5+12*absf(sin(t*3.1+j*0.76))
		r.glow(p.x,p.y,34,c+"80")
		r.box(p.x-9,p.y-h,18,2*h,c)
	r.centered(0,y-70,s.x,"ПРОБУЖДЕНИЕ МАШИНЫ",27,WHITE)
	r.centered(0,y-43,s.x,"M A C H I N E   A W A K E N I N G   /   R E B O R N",12,AQUA)
	r.centered(0,y-5,s.x,"Идея и руководство проектом",13,"8fabca")
	r.centered(0,y+19,s.x,"SergeyNash",20,WHITE)
	r.centered(0,y+48,s.x,"Разработка с ChatGPT и Codex   •   Godot 4",14,"afc9df")
	r.centered(0,y+87,s.x,"Спасибо всем, кто помог городу проснуться.",16,AMBER)
	r.centered(0,y+111,s.x,"И тебе за то, что ответил.",15,WHITE)

static func emblem(r,p:Vector2,i:int,c:String,t:float):
	var phase := fposmod(maxf(0,t-4.5),3.0)
	if r.signal_started and r.music.clock>=0: phase = fposmod(r.music.clock,3.0)*TAU/3
	var tint := Color(c)
	r.glow(p.x,p.y,51,c+"68")
	match i:
		0:
			for d in [-1,1]:
				var y := p.y+sin(phase+d)*7
				r.box(p.x+10*d-3,p.y-17,6,y-p.y+18,"869db6")
				r.box(p.x+10*d-8,y,16,6,c)
			r.box(p.x-21,p.y+17,42,2,c)
		1,7:
			for j in 8:
				var a := phase+j*TAU/8
				r.draw_arc(p,18,a,a+0.54,8,tint,3)
			r.draw_circle(p,7+2*sin(phase*3),tint)
			if i==7: r.draw_circle(p,4,Color.WHITE)
		2:
			for j in 9:
				var v := Vector2.from_angle(phase+j*TAU/9)
				r.draw_line(p+v*12,p+v*21,tint,6)
			r.draw_circle(p,13,tint,false,5)
		3:
			r.plate(Rect2(p-Vector2(29,14),Vector2(58,26)),NIGHT,c,6)
			for j in 4: r.box(p.x-23+j*12,p.y-8,9,10,c)
			r.box(p.x-27,p.y+6,54,2,c)
			for j in [-1,1]:
				r.draw_circle(p+Vector2(17*j,14),4,tint)
		4:
			for j in 3:
				var points := PackedVector2Array()
				for k in 27: points.append(p+Vector2(k*2-26,9*j-9+4*sin(phase*2+k*0.4+j)))
				r.draw_polyline(points,tint,2)
		5:
			var a := p+Vector2(0,-18)
			var b := p+Vector2(18,15)
			var d := p+Vector2(-18,15)
			r.draw_polyline(PackedVector2Array([a,b,d,a]),tint,2)
			r.draw_line(p+Vector2(-33,0),p,Color.WHITE,2)
			for j in 3: r.draw_line(p,p+Vector2(33,(j-1)*11),Color(["ff596c","4bffa1","6abfff"][j]),2)
		6:
			var points := PackedVector2Array()
			for v in [Vector2(8,-20),Vector2(-9,2),Vector2(6,0),Vector2(-7,19)]: points.append(p+v)
			r.draw_polyline(points,tint,5)
