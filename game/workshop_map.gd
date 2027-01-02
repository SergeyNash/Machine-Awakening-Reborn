extends RefCounted

const MINT := "54ffed"
const GOLD := "ffbf49"

static func pos(x:float,y:float)->Vector2:
	if x>=12200: return Vector2(434+(x-12200)*0.111,199+(y-262)*0.19)
	return Vector2(34+x*400/12200,199+(y-262)*0.19)

static func mini(r):
	var x:float = r.inset
	r.plate(Rect2(x,5,121,48),"04192af5","56d5e0",6)
	r.centered(x+3,19,115,"КАРТА",11,MINT)
	var a:Vector2 = r.bot.position
	var shaft:bool = r.tower.level>=0
	var left:float = 12200 if shaft else clampf(a.x-1200,0,9800)
	var k := 0.091 if shaft else 0.043
	var sy := 0.029 if shaft else 0.053
	var loc := Vector2(x+9,45)
	for slab in (r.tower.floors+r.tower.pads if shaft else r.PLAN.DECKS+r.PLAN.EXTRA+r.PLAN.UPPER+r.gallery.DECKS):
		var u:float = maxf(0,(slab.position.x-left)*k)
		var v:float = minf(103,(slab.end.x-left)*k)
		if u<v: r.box(loc.x+u,loc.y+(slab.position.y-262)*sy,v-u,2,"81d3e4")
	if not shaft:
		for gate in r.GATES:
			var u:float = (gate.x-left)*k
			if u>=0 and u<94: r.box(loc.x+u,loc.y+r.deck(gate.x)*sy,9,2,GOLD)
	var p := loc+Vector2(clampf((a.x-left)*k,0,103),clampf((a.y-262)*sy,-22,0))
	r.draw_circle(p,4,Color("061423"))
	r.draw_circle(p,3,Color.WHITE)

static func full(r,x:float,y:float):
	r.draw_set_transform(Vector2(x,y))
	r.plate(Rect2(8,8,584,344),"051429fa","537c97",14)
	r.centered(0,39,600,"РЕМЦЕХ    •    "+r.zone(),18,MINT)
	r.centered(0,64,600,"Точки сохранения   %d / %d" % [mini(r.cleared,r.marks.size()),r.marks.size()],13,"abd4e0")
	for slab in r.PLAN.DECKS+r.PLAN.EXTRA+r.PLAN.UPPER+r.gallery.DECKS+r.tower.floors+r.tower.pads:
		r.draw_line(pos(slab.position.x,slab.position.y),pos(slab.end.x,slab.position.y),Color("68bdd3"),3)
	for gate in r.GATES:
		var p := pos(gate.x,262+r.deck(gate.x))
		r.draw_line(p,p+Vector2(7,0),Color(GOLD),2)
	for lift in [1690,3525,5055,6975]:
		r.draw_line(pos(lift,54),pos(lift,262),Color(MINT),2)
	for i in 2:
		var a := pos(12200+r.tower.side(i),r.tower.height(i))
		r.draw_line(a,a+Vector2.UP*65,Color(MINT),3)
	for i in r.PLAN.BEACONS.size():
		var b:Vector2 = r.PLAN.BEACONS[i]
		r.draw_circle(pos(b.x,b.y),3,Color(MINT if i<r.cleared else "516a87"))
	for a in [Vector2(160,262),Vector2(3860,262),Vector2(13280,-418)]:
		var p := pos(a.x,a.y)
		r.box(p.x-4,p.y-4,8,8,GOLD)
	r.centered(20,227,92,"Пульт 01",12,GOLD)
	r.centered(120,227,92,"Пульт 02",12,GOLD)
	r.centered(210,119,70,"Обход",12,"99dcff")
	r.centered(411,95,95,"Шахта",13,MINT)
	r.centered(515,93,76,"Выход",12,GOLD)
	var me := pos(r.bot.position.x,r.bot.position.y)
	r.draw_circle(me,8,Color("051429"))
	r.draw_circle(me,6,Color.WHITE,false,2)
	r.draw_circle(me,3,Color.WHITE)
	r.centered(0,264,600,"●  Вы      ▪  Пульт или выход      |  Лифт",14,"ddffff")
	r.draw_set_transform(Vector2.ZERO)
	r.action("tower",x+39,y+289,217,"Карта башни")
	r.action("resume",x+282,y+289,275,"Вернуться в игру",true)
