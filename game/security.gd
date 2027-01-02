extends "res://combat.gd"

# Floor, x, type. Ground sentries guard dry, solid stretches of deck.
const DRONE := 0
const GUARD := 1
const BAYS := [[1,1010,DRONE],[0,2110,GUARD],[0,3330,DRONE],[3,1200,DRONE],[4,1720,GUARD],[4,3390,DRONE],[2,1330,GUARD],[1,3240,GUARD]]
const VIOLET := "c38fff"
const POWER := "ffbf49"
var disabled := 0
var hit := false
var lane := -1

func _init():
	units.clear()
	for i in BAYS.size():
		var a = BAYS[i]
		units.append({"index":i,"row":a[0],"x":a[1],"guard":a[2]==GUARD,"hp":3 if a[2]==GUARD else 2,"p":Vector2.ZERO,"repair":0.0,"fire_at":-1,"flash":0.0})

func reset():
	shots.clear()
	sparks.clear()
	chain = 0
	hit = false
	delay = 0
	lane = -1
	for u in units:
		u.fire_at = -1

func button(r)->Vector2:
	return r.controls()[2]-Vector2(184,0)

func generator(u)->Vector2:
	return u.p+Vector2(0,-95)

func visible_unit(r,u)->bool:
	return u.row==r.row and not disabled&(1<<u.index) and absf(r.bot.position.x-u.x)<540 and r.passage(r.bot.position.x,u.x,r.row)

func aim(r,p:Vector2)->Vector2:
	var best := Vector2(r.face,0)
	var reach := 365.0
	for u in units:
		if not visible_unit(r,u) or (u.x-r.bot.position.x)*r.face<0: continue
		var goal:Vector2 = generator(u) if u.guard and u.repair<=0 else u.p
		var delta := goal-p
		if delta.length()<reach:
			reach = delta.length()
			best = delta.normalized()
	return best

func hint(r)->String:
	for u in units:
		if not visible_unit(r,u) or absf(u.x-r.bot.position.x)>280: continue
		if u.guard:
			if u.repair>0: return "Бей стража! До ремонта • %d" % ceili(u.repair)
			return "Сбей жёлтый генератор над щитом"
		return "Дрон • сбей разряд или прыгай"
	return ""

func tick(r,dt:float)->bool:
	if lane!=r.row:
		reset()
		lane = r.row
	hit = false
	delay = maxf(0,delay-dt)
	clock += dt
	var b:Vector2 = r.bot.position
	var beat:float = r.music.cursor+r.music.phase
	var floor_y:float = r.floor_at(r.row)
	for s in sparks.duplicate():
		s.age += dt
		if s.age>0.42: sparks.erase(s)
	for u in units:
		if u.row!=r.row or disabled&(1<<u.index): continue
		u.flash = maxf(0,u.flash-dt)
		u.p = Vector2(u.x,floor_y-(26.0 if u.guard else 71.0+7*sin(clock*3+u.index)))
		if u.get("turret",false): u.p.y = floor_y-63
		if u.guard:
			u.repair = maxf(0,u.repair-dt/r.music.STEP)
			if absf(b.x-u.x)<37:
				r.bot.position.x = u.x+(-37 if b.x<=u.x else 37)
				r.bot.velocity.x = 0
		elif absf(b.x-u.x)>275 or not visible_unit(r,u):
			u.fire_at = -1
		elif u.fire_at<0:
			u.fire_at = ceili((beat+1.6)/4.0)*4
		elif beat>=u.fire_at:
			u.fire_at += 4
			var to := Vector2(b.x,floor_y-19)-Vector2(u.p)
			shots.append({"p":u.p,"v":to.normalized()*224,"power":0,"life":1.55})
	for s in shots.duplicate():
		if s.life<=0: continue
		s.life -= dt
		var prev:Vector2 = s.p
		s.p += s.v*dt
		if not r.passage(prev.x,s.p.x,r.row) or s.p.y>floor_y+4:
			s.life = 0
			continue
		if s.power==0:
			if s.p.distance_to(b)<18: hit = true
			continue
		for e in shots:
			if e.power==0 and e.life>0 and s.p.distance_to(e.p)<16:
				e.life = 0
				sparks.append({"p":e.p,"age":0.0})
		for u in units:
			if not visible_unit(r,u): continue
			if u.guard and u.repair<=0:
				if s.p.distance_to(generator(u))<=18:
					u.repair = 8.0
					sparks.append({"p":generator(u),"age":0.0})
					s.life = 0
					break
				if s.p.distance_to(u.p)<31 and s.v.y> -120:
					s.life = 0
					break
				continue
			if s.p.distance_to(u.p)>22: continue
			u.hp -= s.power
			u.flash = 0.1
			if u.hp<=0:
				disabled |= 1<<u.index
				sparks.append({"p":u.p,"age":0.0})
			if s.power<3 or u.hp>0:
				s.life = 0
				break
	shots = shots.filter(func(s): return s.life>0)
	return hit

func paint(r):
	for u in units:
		if not visible_unit(r,u) or lane!=r.row: continue
		var p:Vector2 = u.p
		if u.guard:
			var g := generator(u)
			var live:bool = u.repair<=0
			var tint:String = POWER if live else "557087"
			r.draw_line(g,p,Color("071126"),8)
			r.draw_line(g,p,Color(tint),3)
			r.plate(Rect2(g-Vector2(20,17),Vector2(40,34)),"0a1a31",tint,8)
			r.draw_polyline(PackedVector2Array([g+Vector2(4,-11),g+Vector2(-6,1),g+Vector2(4,1),g+Vector2(-3,11)]),Color(tint),4)
			if live:
				r.glow(g.x,g.y,45,POWER+"85")
				r.draw_circle(p,36,Color("63ddff36"))
				r.draw_arc(p,36,0,TAU,40,Color("71f4ff"),2)
				for k in 3:
					var a:float = clock*2+k*TAU/3
					r.draw_arc(p,39,a,a+0.9,10,Color.WHITE,2)
			else:
				var bot := g+Vector2(31+u.repair*6,7*sin(clock*5))
				r.draw_line(bot,g,Color("66ffdfa2"),2)
				r.plate(Rect2(bot-Vector2(12,9),Vector2(24,18)),"123449",r.MINT,4)
				r.box(bot.x-6,bot.y-1,12,3,r.MINT)
				r.box(bot.x-1,bot.y-6,3,12,r.MINT)
				r.draw_arc(g,24,-PI/2,-PI/2+TAU*(1-u.repair/8.0),32,Color(r.MINT),3)
			for side in [-1,1]:
				r.alloy(p.x+side*13-6,p.y+7,12,19)
				r.plate(Rect2(p.x+side*19-6,p.y-13,12,21),"394f6a","9ab9d6",4)
		else:
			var left:float = u.fire_at-r.music.cursor-r.music.phase
			var charging:bool = left>=0 and left<=1
			if u.get("turret",false):
				r.alloy(p.x-17,p.y+9,34,54)
				var aim_at:Vector2 = (r.bot.position-p).normalized()
				r.draw_line(p,p+aim_at*39,Color("4b6685"),12)
				r.draw_line(p+aim_at*33,p+aim_at*39,Color("ff782e"),12)
			for side in [-1,1]:
				if u.get("turret",false): break
				var wing := p+Vector2(24*side,6*sin(clock*9))
				r.draw_line(p,wing,Color("6b82aa"),7)
				r.draw_circle(wing,7,Color("131631"))
				r.draw_circle(wing,5,Color(VIOLET))
				r.draw_line(wing+Vector2(-9,-7),wing+Vector2(9,-7),Color("adceff"),2)
			if charging:
				r.glow(p.x,p.y,72,"ff5a3899")
				r.draw_circle(p,24+left*15,Color("ff8753"),false,2)
				r.centered(p.x-15,p.y-28,30,"!",20,POWER)
		r.plate(Rect2(p-Vector2(16,14),Vector2(32,28)),"ffffff" if u.flash>0 else "12233d","b8d7f0",7)
		r.box(p.x-12,p.y-6,24,12,"041126")
		r.box(p.x-8,p.y-3,16,5,"ff6945" if u.guard else VIOLET)
		for j in u.hp: r.box(p.x-4*u.hp+j*8,p.y+9,6,2,"ff9969")
	paint_shots(r)
	for s in shots:
		if s.power!=0: continue
		var v:Vector2 = s.v.normalized()
		r.draw_polyline(PackedVector2Array([s.p,s.p-v*11+v.orthogonal()*6,s.p-v*15-v.orthogonal()*5,s.p-v*28]),Color(VIOLET),3)
		r.draw_circle(s.p,5,Color.WHITE)
