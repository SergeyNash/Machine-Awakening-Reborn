extends RefCounted

# Patrol position, deck height, type: scout, sentry, spider, relay.
const POSTS = [[627,262,0],[2380,54,1],[3210,54,3],[4780,262,2],[5430,54,0],[7860,262,1],[10380,262,2],[11895,262,0]]
var units := []
var shots := []
var sparks := []
var delay := 0.0
var reserve := 0
var piercing_tip := -1.0
var chain := 0
var clock := 0.0

func _init():
	for post in POSTS:
		units.append({"p":Vector2(post[0],post[1]-22),"hp":2 if post[2]!=3 else 1,"timer":0.0,"flash":0.0})

func reset():
	shots.clear()
	sparks.clear()
	chain = 0
	delay = 0
	for i in units.size():
		units[i].timer = 0.0
		units[i].p = Vector2(POSTS[i][0],POSTS[i][1]-(63 if POSTS[i][2]==0 else 22))

func button(r)->Vector2:
	return r.controls()[2]-Vector2(90,0)

func fire(r):
	if delay>0 or r.cooldown>0: return
	delay = 0.21
	var beat:bool = r.music.cursor>=0 and minf(r.music.phase,1-r.music.phase)<0.20
	chain = chain+1 if beat else 0
	var power := 3 if chain==3 else (2 if beat else 1)
	if chain==3:
		chain = 0
		if reserve==0 and piercing_tip<0: piercing_tip = 0
	if reserve>0:
		reserve -= 1
		power = 3
	var p:Vector2 = r.bot.position+Vector2(10*r.face,-5)
	var v := aim(r,p)
	shots.append({"p":p,"v":v*670,"power":power,"life":0.68})
	r.sound.play()

func aim(r,p:Vector2)->Vector2:
	var v := Vector2(r.face,0)
	var reach := 375.0
	for u in units:
		var d:Vector2 = u.p-p
		if u.hp>0 and d.x*r.face>0 and absf(d.y)<95 and d.length()<reach:
			reach = d.length()
			v = d.normalized()
	return v

func tick(r,dt:float)->bool:
	clock += dt
	if piercing_tip>=0: piercing_tip += dt
	delay = maxf(0,delay-dt)
	var b:Vector2 = r.bot.position
	for s in sparks.duplicate():
		s.age += dt
		if s.age>0.42: sparks.erase(s)
	for i in units.size():
		var u = units[i]
		var a = POSTS[i]
		if u.hp<=0 or absf(a[0]-b.x)>650: continue
		u.flash = maxf(0,u.flash-dt)
		var active:bool = absf(a[0]-b.x)<280 and absf(a[1]-b.y)<115
		if i==0 and not r.passed: active = false
		u.timer = u.timer+dt if active else 0.0
		match a[2]:
			0:
				var target := Vector2(a[0]+35*sin(clock*2),a[1]-63+9*cos(clock*4))
				if u.timer>0.45: target = b
				u.p = u.p.move_toward(target,dt*99)
			1:
				if u.timer>=1.55:
					u.timer = 0.0
					shots.append({"p":u.p,"v":Vector2(210*signf(b.x-u.p.x),0),"power":0,"life":1.8})
			2:
				var t := fmod(u.timer,2.1)
				u.p.y = a[1]-91+71*smoothstep(0.38,0.65,t)*(1-smoothstep(1.42,2.0,t))
	for s in shots.duplicate():
		if s.life<=0: continue
		s.life -= dt
		s.p += s.v*dt
		if s.power==0:
			if s.p.distance_to(b)<18: return true
			continue
		for enemy in shots:
			if enemy.power==0 and enemy.life>0 and enemy.p.distance_to(s.p)<15:
				enemy.life = 0
				sparks.append({"p":s.p,"age":0.0})
		for u in units:
			if u.hp<=0 or u.p.distance_to(s.p)>23: continue
			u.hp -= s.power
			u.flash = 0.1
			if u.hp<=0: sparks.append({"p":u.p,"age":0.0})
			if s.power<3:
				s.life = 0
				break
	shots = shots.filter(func(s): return s.life>0)
	for i in units.size():
		var u = units[i]
		if u.hp<=0: continue
		if POSTS[i][2]==3:
			if absf(b.x-u.p.x)<28:
				r.bot.position.x = u.p.x+28*(1 if b.x>u.p.x else -1)
				r.bot.velocity.x = 0
		elif u.p.distance_to(b)<26: return true
	return false

func paint(r):
	for i in units.size():
		var u = units[i]
		var p:Vector2 = u.p
		if u.hp<=0 or not r.onscreen(p.x-50,p.x+50): continue
		var kind:int = POSTS[i][2]
		var c := Color("ff6248" if kind!=3 else "ffd24c")
		if u.flash>0: c = Color.WHITE
		if kind==3:
			r.box(p.x-3,p.y-103,6,125,"ffae35")
			r.centered(p.x-90,p.y-64,180,"Выстрели в замок",13,"ffe697")
		if kind==2:
			r.draw_line(Vector2(p.x,POSTS[i][1]-155),p,Color("98bdd9"),2)
		if kind==1:
			r.alloy(p.x-20,p.y+9,40,13)
			var dir := signf(r.bot.position.x-p.x)
			r.draw_line(p,p+Vector2(dir*28,0),Color("577189"),10)
			if u.timer>1.0: r.draw_line(p,p+Vector2(dir*280,0),Color("ff51388a"),2)
		for d in [-1,1]:
			if kind==0:
				var q := p+Vector2(21*d,-4)
				r.draw_line(p,q,Color("93b6d2"),5)
				r.draw_line(q-Vector2(10,4),q+Vector2(10,-4),c,3)
				r.draw_line(q,q+Vector2(0,9+4*sin(clock*36)),Color("56eaff"),3)
			if kind==2:
				for k in 3:
					var knee := p+Vector2(d*(14+k*4),k*6-13)
					r.draw_polyline(PackedVector2Array([p,knee,knee+Vector2(d*7,12+3*sin(clock*12+k))]),c,2)
		r.plate(Rect2(p-Vector2(15,13),Vector2(30,26)),"142238","abcce0",6)
		r.draw_circle(p,9,Color("070e21"))
		r.draw_circle(p,5+sin(clock*6),c)
		r.draw_circle(p,2,Color.WHITE)
		if u.hp==2: r.box(p.x-8,p.y-18,16,2,"ff7656")
	paint_shots(r)

func paint_shots(r):
	for s in shots:
		var c := Color(["ff5932","52eaff","ffd448","e792ff"][s.power])
		r.draw_line(s.p,s.p-s.v.normalized()*19,c,4+s.power)
		r.draw_circle(s.p,5+s.power,c)
		r.draw_circle(s.p,3,Color.WHITE)
	for s in sparks:
		var t:float = s.age/0.42
		r.draw_circle(s.p,8+38*t,Color(1,0.8,0.3,1-t),false,3)
		for k in 10:
			var v := Vector2.RIGHT.rotated(k*TAU/10)
			r.draw_line(s.p+v*t*45,s.p+v*t*60,Color(1,0.4,0.1,1-t),3)

func reticle(r):
	var p := button(r)
	r.draw_circle(p,33,Color("061a30ec"))
	r.draw_circle(p,32,Color("ffcd59" if delay<=0 else "47778e"),false,2)
	r.draw_circle(p,14,Color("ffcd59"),false,2)
	for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		r.draw_line(p+d*9,p+d*21,Color.WHITE,2)
	r.draw_circle(p,4,Color("ffbd39"))

func hud(r):
	reticle(r)
	var p := button(r)
	if r.bot.position.x<680 and units[0].hp>0 and chain<2 and reserve==0:
		r.centered(p.x-49,p.y-40,98,"ОГОНЬ",12,"ffdb82")
	if reserve>0:
		r.plate(Rect2(p.x-52,p.y-60,104,22),"190e2cef","ce85ff",5)
		r.centered(p.x-52,p.y-44,104,"Пробой ×%d" % reserve,13,"f2d4ff")
		r.draw_circle(p,32,Color("d686ff"),false,2)
	elif chain==2:
		r.centered(p.x-78,p.y-40,156,"В такт — пробой",12,"f4caff")
	piercing_hud(r)
	for j in reserve: r.draw_circle(p+Vector2(j*11-11,23),4,Color("eb90ff"))
	for j in chain: r.draw_circle(p+Vector2(j*10-5,-26),3,Color.WHITE)

func piercing_hud(r):
	if r.music.diagnostics or r.second(): return
	var g = r.gallery
	var heading := ""
	var age := 0.0
	if g.claimed and g.pickup_age<4.5:
		heading = "Кристалл заряжает 3 следующих выстрела"
		age = g.pickup_age
	elif not g.claimed and r.passed and r.bot.position.x<1000 and (g.elapsed<0 or r.bot.position.y<220):
		heading = "Кристалл наверху даёт 3 пробивающих выстрела"
		age = clock
	elif piercing_tip>=0 and piercing_tip<3.5:
		heading = "Три выстрела в такт подряд дают пробой"
		age = piercing_tip
	else: return
	var x:float = roundf(r.get_viewport_rect().size.x/2)-234
	r.plate(Rect2(x,43,468,49),"0c1026f5","bb79ed",7)
	r.centered(x+5,63,352,heading,13,"e9baff")
	r.centered(x+5,82,352,"Снаряд проходит сквозь врага и бьёт следующего",13,"ffffff")
	# Show a single bolt passing through both targets, even on a quiet stretch.
	var travel := clampf(fmod(age,1.8)/1.4,0,1)*96
	for dx in [29,68]:
		var p := Vector2(x+359+dx,68)
		var hit := clampf((travel-dx)/12,0,1)
		r.draw_circle(p,10,Color("ff8563",1-hit*0.8),false,2)
		r.draw_circle(p,4,Color("ff8563",1-hit))
		if hit>0 and hit<1: r.draw_circle(p,10+hit*7,Color(1,0.8,1,1-hit),false,2)
	var head := Vector2(x+359+travel,68)
	r.draw_line(head-Vector2(minf(travel,23),0),head,Color("df85ff"),4)
	r.draw_circle(head,4,Color.WHITE)
