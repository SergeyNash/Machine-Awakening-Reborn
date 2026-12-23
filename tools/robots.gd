extends SceneTree
# Regenerate with godot --headless --path game -s ../tools/robots.gd
# Origin at the ground between the boots. All frames face right.
const PAL = ["060d20","15253d","324360","58728f","8daac1","c8e2eb","fafffc","7c2124","c53816","fa6214","ffa62f","ffed99","033452","047ba1","19ebff","d3ffff"]
var img := Image.create(64*32,56*3,false,Image.FORMAT_RGBA8)
var ox:int
var oy:int
func rect(x,y,w,h,c):
	img.fill_rect(Rect2i(ox+x,oy+y,w,h),Color(PAL[c]))
func cap(x,y,w,h,r,c):
	for i in h:
		var j := maxi(0,r-mini(i,h-i-1))
		rect(x+j,y+i,w-j*2,1,c)
func disc(x,y,r,c):
	for i in range(-r,r+1):
		var d := roundi(sqrt(r*r-i*i))
		rect(x-d,y+i,d*2+1,1,c)
func boot(x,y,far):
	rect(x-3,-10,6,9+y,0)
	rect(x-2,-9,4,6+y,3 if far else 4)
	rect(x-2,-7,4,2,1)
	cap(x-5,y-7,12,7,2,0)
	cap(x-4,y-6,10,4,1,3 if far else 5)
	rect(x-3,y-6,6,1,4 if far else 6)
	rect(x+1,y-4,5,2,2 if far else 3)
	rect(x-4,y-2,10,1,1)
	rect(x-3,y-2,4,1,9)
func hand(x,y,far):
	cap(x-4,y-5,9,11,2,0)
	cap(x-3,y-4,7,6,1,3 if far else 5)
	rect(x-2,y-4,4,2,4 if far else 6)
	rect(x-2,y+2,6,1,2)
	rect(x-2,y+4,2,1,3)
	rect(x+1,y+4,2,1,3)
func helmet(v,y,blink,f):
	var w:int = [30,26,34][v]
	var r:int = [6,7,3][v]
	var l:int = -w/2
	var h:int = [21,20,19][v]
	var top:int = y-h
	cap(l,top,w,h,r,0)
	cap(l+1,top+1,w-2,h-2,r-1,3)
	cap(l+1,top+1,w-3,h-5,r-1,5)
	cap(l+3,top+1,w-6,h-9,r-2,6)
	rect(l+6,top+3,4,1,4)
	if v==1:
		rect(-8,top-5,2,8,1)
		disc(-7,top-5,2,0)
		disc(-7,top-5,1,10)
		cap(-3,top-2,10,5,1,2)
		rect(-1,top-1,6,2,14)
	elif v==2:
		cap(-15,top-3,29,8,3,0)
		cap(-14,top-2,27,6,2,9)
		rect(-10,top-2,17,1,11)
		rect(-6,top-1,2,4,7)
		cap(-12,top+2,32,4,1,0)
		rect(-11,top+2,30,2,10)
	else:
		rect(-4,top+1,4,3,9)
		rect(-3,top+1,2,1,11)
		rect(3,top+1,6,1,5)
	var size:int = w/2+4
	var b:int = y-15 if v!=2 else y-13
	cap(-4,b-1,size,14 if v!=2 else 12,3,3)
	cap(-3,b,size-1,12 if v!=2 else 10,2,0)
	rect(0,b+1,size-6,1,12)
	rect(-2,b+3,1,5,12)
	rect(0,b+2,2,1,13)
	for base in [1,w/2-5]:
		var x:int = base + (-2 if f==16 else 1 if f in [17,20] else 0)
		if f in [18,28,29]:
			cap(x-1,b+2,5,7,1,10)
			rect(x,b+3,3,5,11)
			continue
		if f==31:
			for i in 5:
				rect(x-1+i,b+3+i,1,1,9)
				rect(x-1+i,b+7-i,1,1,9)
			continue
		if f in [25,26,27]:
			rect(x-1,b+6,5,2,14)
			rect(x,b+5,3,1,15)
			continue
		if blink:
			rect(x,b+6,3,1,14)
		else:
			var length:int = [6,5,3][v]
			cap(x-1,b+3,5,length+2,1,12)
			rect(x,b+3,3,length,14)
			rect(x+1,b+3,2,length-1,15)
			if v==1:
				rect(x-1,b+4,5,3,14)
			if v==2:
				rect(x-1,b+3,5,1,14)
	var ear:int = l+4
	for layer in [[6,0],[5,4],[4,2],[3,0],[2,9],[1,11]]:
		disc(ear,y-9,layer[0],layer[1])
	rect(ear-3,y-13,3,1,6)
	rect(ear+3,y-6,1,2,1)
	rect(2,y-2,6,1,5)
func paint(v,f):
	ox=f*64+40
	oy=v*56+52
	var running:bool = f>=4 and f<12
	var air:bool = f in [12,13,21,22,28,29]
	var swing := sin((f-4)*PI/4) if running else 0.0
	var y:int = [0,-1,-1,0,0,-1,-2,-1,0,-1,-2,-1,-1,0,3,1, 0,-1,2,3,1,-2,0,5,-2,0,-1,0,0,1,4,4][f]
	var stride := roundi(6*swing)
	if f in [19,20,23,30]:
		stride = 4
	if f==21:
		stride = -3
	var lean:int = -4 if f==19 else (4 if running or f==20 else 0)
	boot(6+stride,-4 if air else mini(0,roundi(cos(f*PI/4)*4)) if running else 0,true)
	boot(-5-stride,-2 if air else mini(0,-roundi(cos(f*PI/4)*4)) if running else 0,false)
	ox+=lean
	hand(11-stride/2,y-12-(7 if air else 0),true)
	cap(-9,y-20,19,15,3,0)
	cap(-7,y-17,16,9,2,4)
	rect(-3,y-16,11,6,6)
	rect(-1,y-15,7,4,1)
	rect(0,y-14,4,2,14)
	rect(6,y-9,2,1,9)
	if v==2:
		cap(-16,y-19,10,13,2,0)
		rect(-15,y-16,6,7,8)
		rect(-15,y-16,6,2,10)
	for i in 29:
		var bend := sin(i*0.28-f*PI/2)*i*0.13
		var sy := y-21+roundi(bend+i*(0.05 if running else 0.3))
		if f in [13,22,28,29]:
			sy-=i*9/10
		rect(-8-i,sy,1,6 if i<21 else 4,7)
		rect(-8-i,sy,1,4 if i<21 else 2,9)
		rect(-8-i,sy,1,1,10)
		if i>=19 and i<26:
			rect(-8-i,sy+6,1,2,8)
	if f not in [25,26,27,28,29,18,19]:
		hand(-8+stride,y-11-(4 if air else 0),false)
	var look:int = -2 if f in [16,18] else 2 if f in [17,25,26,27] else 0
	ox += look
	helmet(v,y-19,f in [3,23,30],f)
	ox -= look
	cap(-11,y-21,23,5,1,7)
	rect(-10,y-21,21,3,9)
	rect(-7,y-21,14,1,10)
	rect(5,y-19,5,1,8)
	disc(-10,y-19,2,8)
	rect(-11,y-21,3,2,10)
	if f in [25,26,27]:
		var height:int = [16,22,18][f-25]
		rect(-9,y-height,5,height-10,2)
		hand(-6,y-height,false)
		rect(-4,y-height-2,3,2,10)
	elif f in [18,19]:
		hand(-12,y-13,false)
		hand(13,y-17,true)
	elif f in [28,29]:
		for side in [-1,1]:
			var extra:int = 5 if ((f==29)==(side==1)) else 0
			rect(side*15-2,y-25-extra,5,13+extra,1)
			hand(side*15,y-26-extra,false)
func _initialize():
	for v in 3:
		for f in 32:
			paint(v,f)
	quit(img.save_png("res://robots.png"))
