extends RefCounted

const NAMES = ["ГРУЗОВОЙ","ДЕПО","ПАССАЖИРСКИЙ","ЭНЕРГОБЛОК","БРОНЕВАГОН","СТРЕЛКИ","МАШИННЫЙ","ЛОКОМОТИВ"]
var city:ImageTexture
var factory:ImageTexture

# Bake both strips once, keeping the moving scenery to a few draws per frame.
func strip(near:bool)->ImageTexture:
	var img := Image.create(960,360,false,Image.FORMAT_RGBA8)
	if not near:
		for y in 360:
			img.fill_rect(Rect2i(0,y,960,1),Color("060d26").lerp(Color("ac5366"),minf(1,y/235.0)))
		for i in 106:
			img.fill_rect(Rect2i(i*139%960,i*i*23%151,2,1),Color("f8ceaf"))
	for j in 24:
		var x := j*40
		var h := (151 if near else 60)+(j*77+j*j*3)%98
		var c := Color("0d2033" if near else "292946")
		img.fill_rect(Rect2i(x,h,39,360-h),c)
		img.fill_rect(Rect2i(x,h,2,360-h),Color("565273"))
		if j%3==0:
			img.fill_rect(Rect2i(x+12,h-50,9,50),c)
			img.fill_rect(Rect2i(x+12,h-51,9,3),Color("ff714c"))
		for k in range(h+6,334,10):
			for a in 4:
				if (k*13+j+a*3)%7<3:
					img.fill_rect(Rect2i(x+4+a*9,k,5,3),Color("46b2ca" if near else "ed965b"))
	return ImageTexture.create_from_image(img)

func outside(r,s:Vector2):
	if not city:
		city = strip(false)
		factory = strip(true)
	for z in 2:
		var shift := fposmod((r.distance+r.view.x)*(0.11 if z==0 else 0.34),960)
		for j in range(ceili(s.x/960)+1):
			r.draw_texture_rect(city if z==0 else factory,Rect2(j*960-shift,0,960,s.y),false)
	for j in range(ceili(s.x/386)+2):
		var x := j*386-fposmod(r.distance+r.view.x*0.86,386)
		r.box(x,0,17,s.y,"09172b")
		r.box(x+3,0,3,s.y,"394858")
		r.draw_line(Vector2(x,40),Vector2(x+83,0),Color("09172b"),10)
		r.lamp(x-5,82,27,"ff9861")
		r.box(x,90,386,2,"101b32")
		r.box(x,94,386,1,"101b32")
	for j in 18:
		r.box(fposmod(j*129-r.distance*1.6,s.x+88)-88,25+j*17,41+j%4*15,1,"b0e8ff48")

func fittings(r,i:int,left:int,y:int):
	var c:String = ["ffb348","92d3fa","73efdf","6af8ff","ff6441","ffd25f","fa963d","51ffef"][i]
	for j in 5:
		var x := left+64+j*130
		if absf(x-r.bot.position.x)>550: continue
		match i:
			0:
				var p := x+sin(r.distance/108)*17
				r.plate(Rect2(p-44,y-88,88,87),"66402f","e29441",6)
				for k in 6: r.box(p-36+k*13,y-80,6,70,"342637")
				r.box(p-45,y-34,90,9,"ff9f3c")
			1,6:
				r.ring(Vector2(x,y-82),45,c,r.distance/85+j)
				r.chrome(x-9,y-38,18,38)
			2:
				for d in [-1,1]:
					r.plate(Rect2(x+23*d-17,y-64,34,52),"1a5561","62b3bc",6)
					r.box(x+23*d-17,y-24,34,8,"0b283b")
				r.box(x-1,y-215,2,41,c)
				r.draw_circle(Vector2(x,y-166),8,Color(c),false,2)
			3:
				r.alloy(x-23,y-142,46,142)
				for k in 7:
					r.box(x-16,y-20-k*16,32,9,c if k<3+int(r.beat)%5 else "142037")
			4:
				for k in 4: r.box(x-54+k*32,y-147,8,90,"222c3d")
				r.lamp(x-40,y-77,80,c)
			5:
				for k in 3: r.box(x-62,y-40+k*9,130,4,c)
			7:
				r.alloy(x-46,y-42,92,42)
				r.lamp(x-34,y-35,65,c)
		if j==2:
			r.plate(Rect2(x-99,y-210,198,29),"031325",c)
			r.centered(x-99,y-190,198,"%02d  •  %s"%[8-i,NAMES[i]],14,c)

func escape(r,s:Vector2,t:float):
	outside(r,s)
	var y := s.y*0.57
	r.box(0,y+19,s.x,s.y,"0c435b")
	for j in 42:
		r.box(fposmod(j*109-t*122,s.x+65)-65,y+27+j*7,49,2,"62f3f778")
	for d in [0.0,0.72]:
		r.alloy(d*s.x,y,0.28*s.x,17)
		for k in 3: r.box(d*s.x+22+k*64,y+17,18,90,"11243a")
	r.draw_line(Vector2.ZERO+Vector2(0,y),Vector2(s.x,y-76),Color("0a1a2c"),22)
	r.draw_line(Vector2(0,y-8),Vector2(s.x,y-84),Color(r.MINT),3)
	var front := lerpf(s.x*0.16,s.x+265,smoothstep(0,3.8,t))
	for i in 8:
		var x := front-i*104
		r.draw_set_transform(Vector2(x,y-76*x/s.x-13),-atan(76/s.x))
		r.plate(Rect2(-98,-43,96,39),"123454","68afbb",7)
		for j in 4: r.box(-89+j*21,-35,15,12,"ffcb73")
		for dx in [-75,-20]: r.draw_circle(Vector2(dx,-4),7,Color("080f20"))
		if i==0: r.glow(0,-18,54,"ffc65b")
	r.draw_set_transform(Vector2.ZERO)
	r.plate(Rect2(s.x/2-210,s.y-70,420,39),r.INK,r.MINT)
	r.centered(s.x/2-210,s.y-44,420,"Мост позади. Впереди затопленный шлюз.",16,r.ICE)
