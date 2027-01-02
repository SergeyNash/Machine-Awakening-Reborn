extends RefCounted

const AQUA = "54ffed"
const AMBER = "ffbe61"
const WHITE = "e9ffff"
const NIGHT = "030c1d"
const LENGTH = 45.0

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
	var blackout := smoothstep(7,10,t)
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
				var on := t<7.2+fposmod(i*0.36+k*0.13,1.8)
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
		r.box(x-10,h-92+j*12,20,5,AQUA if t<7.0+j*0.13 else "183759")
	r.draw_circle(hub,36,Color(NIGHT))
	for j in 12:
		var v := Vector2.from_angle(j*TAU/12)
		r.draw_line(hub+v*25,hub+v*31,Color(AQUA if t<7.0 else "37617e"),3)
	r.draw_arc(hub,35,0,TAU,60,Color("6785ab"),2)
	r.draw_line(hub,hub+Vector2.from_angle(-1.6+minf(t,7.0)*1.6)*21,Color(AMBER),3)
	r.draw_circle(hub,5,Color(AMBER))
	r.box(0,h,s.x,s.y-h+1,NIGHT)
	for j in 64:
		r.box(fposmod(j*137+sin(j+t)*6,s.x),h+4+fposmod(j*17,s.y-h),6+j%17,2,"22435e")
	r.box(0,h-4,s.x,7,"101e34")
	r.box(0,h-5,s.x,2,"688ba0")
	for j in range(ceili(s.x/70)):
		r.draw_line(Vector2(j*70,h),Vector2(j*70+40,h+43),Color("0c1a31"),10)
		r.box(j*70,h,9,65,"0c1a31")
	var travel := minf(t,7.0)+clampf(t-7,0,3)*(1-clampf(t-7,0,3)/6.0)
	var pos := Vector2(s.x*0.52-46-101*(8.5-travel),h-44)
	for j in 6:
		carriage(r,pos+Vector2(j*104,0),t<8.4,0.0,6-j)
	if t>6.8 and t<8.6:
		r.discharge(hub,t-6.8,"ffac46")
	if t>7 and t<10:
		for j in 18:
			var a := fposmod(t*3+j*0.12,1)
			var p := pos+Vector2(12+a*(j*4+10),37-52*a*(1-a))
			r.draw_line(p,p+Vector2(7,-2),Color(1,0.63,0.2,1-a),2)

static func knock(t:float)->float:
	var phase := fposmod(t,3.0)
	return 0.0 if phase>2.65 else 1.0-smoothstep(0,0.36,fposmod(phase,1.125))

static func passengers(r,t:float):
	var hit := knock(t)
	var sway := sin(6*t)*exp(-t)*6
	r.box(-80,0,800,360,"11243c")
	for i in 9:
		r.box(-80,44+i*26,800,2,"1f3850")
	r.box(-80,250,800,22,"a23b24")
	r.box(-80,250,800,3,"ef8551")
	for i in 3:
		var x := 38+i*150
		r.plate(Rect2(x,71,144,167),NIGHT,"597592",14)
		r.plate(Rect2(x+7,78,130,153),"74352c" if i==1 else "242944","0b1628",10)
		r.box(x+15,87,114,4,"e69964" if i==1 else "5e6272")
		r.glow(x+70,111,99,"ff8d426e" if i==1 else "83b8ff27")
		var p := Vector2(x+62+sway,147+(20 if i==1 else 0))
		r.draw_circle(p,22,Color(NIGHT))
		r.draw_line(p+Vector2(0,19),p+Vector2(0,61 if i==1 else 80),Color(NIGHT),52)
		r.draw_arc(p,22,3.6,5.9,18,Color("c88458"),2)
		if i==1:
			var hand := Vector2(x+105,145-hit*10)
			r.draw_line(p+Vector2(7,33),hand,Color(NIGHT),12)
			r.draw_circle(hand,8,Color(NIGHT))
			r.box(x+36,187,51,6,"e76b30")
			r.glow(hand.x,hand.y,39,Color(AMBER,hit))
			r.draw_circle(hand,10+26*(1-hit),Color(AMBER,hit),false,2)
		r.draw_line(Vector2(x+16,169),Vector2(x+57,89),Color("efefff16"),8)
		r.box(x+11,228,123,6,NIGHT)
	r.plate(Rect2(509,99,97,103),NIGHT,"996749")
	r.centered(509,124,97,"ВАГОН",15,WHITE)
	r.centered(509,182,97,"06",52,AMBER)
	for j in 8:
		r.box(510+j*12,212,9,5,AMBER if j in [0,3,6] and fposmod(t,3)>=j*0.375 else "36516a")

static func conduit(r,t:float):
	var path := PackedVector2Array([Vector2(66,85),Vector2(172,85),Vector2(172,195),Vector2(311,195),Vector2(311,126),Vector2(458,126),Vector2(458,238),Vector2(569,238)])
	for i in range(0,640,40):
		r.box(i,62,1,199,"122639")
	for i in range(62,270,40): r.box(0,i,640,1,"122639")
	r.draw_polyline(path,Color("1e3c56"),12)
	r.draw_polyline(path,Color("081222"),6)
	for p in path: r.draw_circle(p,8,Color("4a6478"))
	for j in 3:
		var k := clampf((t-j*0.55)*1.75,0,7)
		var n := mini(6,floori(k))
		var p := path[n].lerp(path[n+1],k-n)
		for i in n: r.draw_line(path[i],path[i+1],Color("c38146"),3)
		r.draw_line(path[n],p,Color(AMBER),3)
		r.glow(p.x,p.y,38,AMBER)
		r.draw_circle(p,5,Color.WHITE)
	r.centered(16,119,108,"ВАГОН 06",14,AMBER)
	r.centered(499,217,129,"РЕМЦЕХ",14,AQUA)

static func workshop(r,t:float,offset:Vector2):
	var wake := smoothstep(2.6,4.0,t)
	var reply := knock(t-9) if t>=9 else 0.0
	r.draw_texture_rect(r.hall,Rect2(-100-t*3,-18,824,412),false)
	r.box(-100,0,850,360,Color("03091c",0.86-wake*0.32))
	for i in 7:
		var x := 40+i*101-t*4
		r.draw_texture_rect_region(r.ATLAS,Rect2(x-60,114,96,84),Rect2(0,56*(i%3),64,56),Color("273f53"))
		r.box(x-43,190,92,9,NIGHT)
	r.alloy(15,251,604,26)
	var bot := Vector2(231+smoothstep(7,10,t)*67,206)
	var scale := Vector2(3.0,2.4+0.6*wake)
	r.draw_set_transform(offset+bot+Vector2(0,9*(1-wake)),0,scale)
	var frame := 4+int(t*9)%8 if t>7 and t<10 else 0
	r.draw_texture_rect_region(r.ATLAS,Rect2(-40,-37,64,56),Rect2(frame*64,56*r.model,64,56),Color("142136").lerp(Color.WHITE,wake))
	r.draw_set_transform(offset)
	if t>2.6: r.glow(bot.x+18,bot.y-39,45,Color(AQUA,wake*0.61))
	r.box(440,203,32,48,"1d3454")
	r.plate(Rect2(363,104,188,112),"031323","40647b",12)
	var c:String = AQUA if t>=9 else AMBER
	r.centered(363,131,188,"ОТВЕТ" if t>=9 else "ВАГОН 06",15,c)
	for j in 8:
		var on := j in [0,3,6] and fposmod(t,3)>=j*0.375
		r.box(382+j*19,155,15,20,c if on else "12304b")
	if t>=9:
		r.glow(374,186,72,Color(AQUA,reply))
		r.draw_line(bot+Vector2(24,-6),Vector2(360,190),Color("abc5d4"),9)
		r.draw_circle(Vector2(358+reply*6,190),8,Color(AQUA))

static func prologue(r,s:Vector2,t:float):
	r.box(0,0,s.x,s.y,NIGHT)
	if t<12:
		city(r,s,t)
	else:
		var offset := (s-Vector2(640,360))/2
		r.draw_set_transform(offset)
		if t<21: passengers(r,t-12)
		elif t<27: conduit(r,t-21)
		elif t<39:
			# The robot has its own local transform.
			workshop(r,t-27,offset)
		else:
			var pulse := knock(t-39)
			r.glow(320,148,180,Color(AQUA,0.14+pulse*0.22))
			r.centered(0,148,640,"ПРОБУЖДЕНИЕ МАШИНЫ",32,WHITE)
			r.centered(0,184,640,"П О С Л Е Д Н И Й    С И Г Н А Л",16,AQUA)
			for j in 8:
				r.box(224+j*24,211,19,5,AMBER if j in [0,3,6] and fposmod(t,3)>=j*0.375 else "284362")
	r.draw_set_transform(Vector2.ZERO)
	var lines := [
		[0,"Ночной поезд вёз последнюю смену домой."],
		[4,"Весь город питало одно Ядро."],
		[7,"Ядро остановилось. Свет погас."],
		[12,"Поезд замер на мосту. Двери заклинило."],
		[16,"Из шестого вагона кто-то постучал по трубе."],
		[21,"Три удара. Пауза. Снова три удара."],
		[27,"Далеко внизу, в Ремцехе, их услышал робот."],
		[31,"«Если кто-нибудь нас слышит… Мы ещё здесь!»"],
		[36,"Робот постучал в ответ."],
		[39,"Запусти Ремцех. Верни свет. Доберись до поезда."]]
	var line := ""
	for cue in lines:
		if t>=cue[0]: line = cue[1]
	r.plate(Rect2(s.x/2-273,s.y-66,546,45),"041124f5","284663",8)
	r.centered(0,s.y-37,s.x,line,17,WHITE)
	for cut in [0,12,21,27,39,45]:
		var alpha := 1-smoothstep(0,0.4,absf(t-cut))
		if alpha>0: r.box(0,0,s.x,s.y,Color(NIGHT,alpha))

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
