extends SceneTree
# Bake weathered turbine housing, impeller, steel and steam once, off device.
var sheet := Image.create(512,512,false,Image.FORMAT_RGBA8)
var rng := RandomNumberGenerator.new()
func _initialize():
	rng.seed = 4198
	for y in 256:
		for x in 256:
			var p := Vector2(x-128,y-128)
			var r := p.length()
			var a := p.angle()
			var grain := rng.randf_range(-0.09,0.09)
			var side := 0.6+0.32*cos(a+0.92)+grain
			var c := Color("020e20")
			if r<=122:
				if r<95:
					var heat := clampf(1.0-pow(r/95.0,2.4)+grain,0,1)
					if x%7==0 or y%7==0:
						heat *= 0.76
					c = Color("02334d").lerp(Color("65ffef"),heat)
				else:
					var rim := int(r)-95
					var joint := fposmod(a*24/TAU,1)
					var light := [0.03,0.09,0.2,0.45,0.8,0.22,0.09,0.11,0.15,0.06,0.9,0.6,0.43,0.49,0.38,0.4,0.42,0.32,0.35,0.3,0.22,0.14,0.08,0.53,0.8,0.2,0.12,0.04]
					var l:float = light[rim]*side
					if joint<0.05 and rim>10 and rim<22:
						l=0.01
					if joint>0.95 and rim>10 and rim<22:
						l+=0.18
					if absf(joint-0.5)<0.1 and rim>=14 and rim<=18:
						l=0.85 if rim==14 else 0.03
					c = Color("01091b").lerp(Color("92bfe2"),l)
					if rim>=6 and rim<=8 and fposmod(a*5/TAU+0.05,1)<0.18 and x%9!=0:
						c = Color("ffe576" if rim==7 else "fa6e16")
				sheet.set_pixel(x,y,c)
			if r<=96:
				var u := fposmod(a*10/TAU+0.35*pow(r/95.0,1.7),1)
				if u<0.54:
					var l := (0.03+0.23*u+grain*0.48)*(0.55+r/180)
					if u<0.025:
						l+=0.37
					elif u<0.08 or u>0.48:
						l*=0.35
					if int(r) in [30,31,86]:
						l+=0.08
					c=Color("020919").lerp(Color("49d5e0"),l)
					sheet.set_pixel(256+x,y,c)
				if r<=25:
					var h := 0.23+grain+0.14*cos(a+1.5)
					if int(r) in [9,15,16,23,24]:
						h=0.02
					if int(r) in [10,17,22]:
						h=side
					if r>17 and r<21 and fposmod(a*8/TAU,1)<0.18:
						h=0.02
					sheet.set_pixel(256+x,y,Color("031020").lerp(Color("6ba8be"),h))
			var noise := grain+0.02*sin(y*1.3)+0.04*sin(x*0.43)
			sheet.set_pixel(x,y+256,Color(0.01,0.025,0.08,absf(noise)*2.1) if noise<0 else Color(0.68,0.9,1,noise*1.6))
			var d := r/114.0
			var alpha := maxf(0,1-d+0.11*sin(x*0.17)*cos(y*0.2)+0.13*sin(x*0.09+y*0.07)+grain)
			sheet.set_pixel(x+256,y+256,Color(0.79,0.93,1,alpha*alpha))
	for y in 512:
		for x in 512:
			var c := sheet.get_pixel(x,y)
			if y>=256:
				c.a = snappedf(c.a,0.0625)
			else:
				c = Color(snappedf(c.r,0.025),snappedf(c.g,0.025),snappedf(c.b,0.025),c.a)
			sheet.set_pixel(x,y,c)
	quit(sheet.save_png("res://foundry.png"))
