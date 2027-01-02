extends RefCounted

# Optional crane gantry above the two original beat bridges.
const DECKS := [Rect2(565,202,153,13),Rect2(749,147,134,13),Rect2(916,92,155,13),Rect2(1100,147,118,13),Rect2(1252,202,119,13)]
const SWITCH := Vector2(668,239)
const CELL := Vector2(988,66)
const CYAN := "55ffed"
const BRASS := "ffc258"
var elapsed := -1.0
var slabs := []
var claimed := false
var pickup_age := -1.0

func setup(r):
	for deck in DECKS:
		var body := StaticBody2D.new()
		body.position = deck.get_center()
		r.shape(body,deck.size,true)
		body.collision_layer = 0
		r.add_child(body)
		slabs.append(body)

func progress(i:int)->float:
	return smoothstep(0,0.22,elapsed-0.13*i)

func tick(r,dt:float):
	if elapsed<0:
		if not r.passed or r.bot.position.x>850: return
		for shot in r.combat.shots:
			if shot.power>0 and shot.p.distance_to(SWITCH)<21:
				elapsed = 0
				shot.life = 0
				r.sound.play()
				break
		if elapsed<0: return
	if elapsed<1:
		elapsed += dt
		for i in slabs.size():
			if progress(i)>=1: slabs[i].collision_layer = 1
	if not claimed and r.bot.position.distance_to(CELL)<34:
		claimed = true
		pickup_age = 0
		r.combat.reserve = 3
		r.sound.play()
	elif claimed: pickup_age += dt

func paint(r):
	if not r.onscreen(520,1410): return
	var c:String = CYAN if elapsed>=0 else BRASS
	r.box(665,234,6,28,"41516b")
	r.plate(Rect2(652,223,32,32),"05172a",c,7)
	r.draw_circle(SWITCH,10,Color(c),false,2)
	r.draw_circle(SWITCH,4,Color.WHITE)
	if elapsed<0 and r.passed:
		r.plate(Rect2(557,116,226,43),"061226ed",BRASS)
		r.centered(557,134,226,"Выстрели в жёлтую мишень",13,BRASS)
		r.centered(557,151,226,"Откроется верхний путь",12,"ddffff")
		r.draw_line(Vector2(668,160),Vector2(668,220),Color(BRASS),1)
	for i in DECKS.size():
		var d:Rect2 = DECKS[i]
		var t := progress(i)
		for x in [d.position.x+9,d.end.x-9]:
			r.box(x-2,d.position.y-245,4,245,"051425")
			r.box(x,d.position.y-245,1,245,"497282")
			r.box(x-4,d.position.y-5,9,9,"172f46")
		if t<=0:
			for j in 5: r.box(d.position.x+10+j*(d.size.x-20)/5,d.position.y,8,2,"ffbe5180")
			continue
		var w := d.size.x*t
		var x := d.get_center().x-w/2
		var y := d.position.y
		r.box(x,y,w,13,"061626")
		if w>18:
			r.alloy(x,y,w,11)
			for j in range(9,int(w)-7,17):
				r.draw_line(Vector2(x+j,y+10),Vector2(x+j+4,y+4),Color(BRASS),3)
		r.box(x,y,w,2,CYAN if t>=1 else BRASS)
		if t<1: r.glow(x+w,y,29,BRASS)
	if not claimed:
		var p := CELL+Vector2(0,3*sin(r.elapsed*4))
		r.glow(p.x,p.y,51,"dd8bffbd")
		r.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*14,p+Vector2.RIGHT*10,p+Vector2.DOWN*14,p+Vector2.LEFT*10]),Color("d175ff"))
		r.draw_line(p+Vector2.UP*8,p+Vector2.DOWN*8,Color.WHITE,4)
	elif pickup_age<1.6:
		r.discharge(CELL,pickup_age,"e189ff")
		r.centered(872,40,232,"3 пробивающих выстрела",14,"f9d5ff")

# A slower layer of distant city lights behind the hall's structural bays.
func background(r,s:Vector2,y0:float):
	var left := roundf(r.scroll*0.36)
	var y := y0-roundf(r.camera_y*0.14)
	r.draw_set_transform(Vector2(-left,y))
	for n in range(floori((left-430)/828.0),ceili((left+s.x)/828.0)):
		var x := n*828+192
		if x+390<left or x>left+s.x: continue
		var hot := n%2==1
		var accent := "ff944d" if hot else "58dfef"
		r.plate(Rect2(x,26,382,238),"051328","243a50",23)
		for j in 12:
			r.box(x+18,36+17*j,346,17,Color("111834").lerp(Color("ac4933" if hot else "096779"),j/12.0))
		if r.fx: r.glow(x+251,154,192,accent+"60")
		for i in 12:
			var a := x+19+i*29
			var h := 42+posmod(i*71+n*39,107)
			r.box(a,240-h,27,h,"071729")
			r.box(a+6,218-h,3,23,"0e2032")
			r.box(a+6,217-h,3,2,accent)
			for k in 4:
				r.box(a+4,245-h+k*8,6+(k+i)%3*4,2,accent+"80")
		for dx in [12,111,268,360]:
			r.box(x+dx,35,10,214,"08192b")
			r.box(x+dx,35,2,214,"42607a")
		r.box(x+9,223,364,31,"071528")
		r.box(x+12,223,358,2,"496174")
		# Travelling crane with a suspended load.
		var hook := x+191+sin(r.elapsed*0.39+n)*123
		var drop := 109+23*sin(r.elapsed*0.72)
		r.box(x+9,51,364,12,"061321")
		r.box(hook-25,46,50,24,"25344a")
		r.box(hook-19,64,38,3,accent)
		for d in [-12,12]: r.box(hook+d,68,2,drop-68,"061826")
		r.plate(Rect2(hook-26,drop,52,36),"162535","52657a",5)
		for j in 4: r.box(hook-18+j*10,drop+6,5,24,"08182b")
		r.box(hook-18,drop+27,36,2,accent)

func welders(r):
	for site in [Vector2(62,262),Vector2(2770,54),Vector2(4630,262),Vector2(7280,262),Vector2(10060,262),Vector2(11900,262)]:
		if not r.onscreen(site.x-100,site.x+130): continue
		var cycle := fposmod(r.elapsed*0.52+site.x,3)
		var arc := sin(cycle*TAU/3)
		var pivot:Vector2 = site+Vector2(-56,-172)
		var elbow:Vector2 = site+Vector2(28+arc*19,-141+arc*7)
		var tip:Vector2 = site+Vector2(54+arc*36,-79-minf(1,absf(cycle-1.5)*0.82)*18)
		r.box(site.x-87,site.y-75,190,8,"0a1a2b")
		r.box(site.x-86,site.y-75,188,2,"587087")
		for joint in [[pivot,elbow],[elbow,tip]]:
			r.draw_line(joint[0],joint[1],Color("041426"),19)
			r.draw_line(joint[0],joint[1],Color("785034"),13)
			r.draw_line(joint[0],joint[1],Color("d49048"),6)
			r.draw_circle(joint[0],15,Color("061826"))
			r.draw_circle(joint[0],10,Color("476582"))
			r.draw_circle(joint[0],6,Color("0c2235"))
			r.draw_circle(joint[0],2,Color("7ee3dc"))
		r.box(tip.x-6,tip.y-12,12,12,"16344a")
		if r.fx and cycle>1.12 and cycle<1.88:
			r.glow(tip.x,tip.y,58+14*cos(48*r.elapsed),"63eaffcf")
			r.draw_circle(tip,3,Color.WHITE)
			for k in 9:
				var age := fposmod(r.elapsed*2.7+k*0.37,1)
				var v := Vector2(12+k*5,-43+k*3)
				var p:Vector2 = tip+v*age+Vector2(0,age*age*57)
				r.draw_line(p,p+Vector2(3,age*6-2),Color(1,0.68,0.26,1-age),1.5)
