extends RefCounted

const STOPS = [3525,5055,6975]
var index := -1
var direction := 1
var progress := 0.0
var moving := false
var beat := 0.0
var floor_y := 0.0

func reset():
	index = -1
	moving = false

func origin(i:int,d:int)->float:
	return 262 if (i==1)==(d>0) else 54

func update(r,dt:float)->bool:
	beat = fposmod(r.music.cursor+r.music.phase,8)
	var b:CharacterBody2D = r.bot
	if index<0:
		for i in 3:
			var dx:float = b.position.x-STOPS[i]
			if absf(dx)>5 or b.velocity.x==0: continue
			var d := signi(roundi(b.velocity.x))
			if b.position.y+15>origin(i,d)+4: continue
			index = i
			direction = d
			progress = 0
			floor_y = origin(i,d)
			moving = i==0
			r.jump = 0
			break
	if index<0: return false
	var x:int = STOPS[index]
	b.velocity = Vector2.ZERO
	if not moving:
		if r.horizontal_input()==-direction:
			b.position.x = x-8*direction
			reset()
			return false
		moving = r.jump>0
	r.jump = 0
	r.grace = 0
	if moving: progress = minf(1,progress+dt/(4*r.music.STEP))
	floor_y = lerpf(origin(index,direction),origin(index,-direction),smoothstep(0,1,progress))
	b.position = Vector2(x,floor_y-15)
	if index>0 and beat>=5 and absf(b.position.y-143)<18:
		r.failure(false)
		r.deaths += 1
		r.held.clear()
		r.recover()
	elif progress>=1:
		b.position.x += direction*9
		reset()
	return true

func paint(r):
	for i in 3:
		var x:int = STOPS[i]
		if not r.onscreen(x-130,x+130): continue
		var d := direction if i==index else (1 if r.bot.position.x<x else -1)
		var y := floor_y if i==index else origin(i,d)
		for k in [-1,1]:
			r.chrome(x+k*76-5,-76,10,360)
			for j in 10: r.lamp(x+k*76-4,-53+j*33,8,"52ddff")
		r.alloy(x-68,y,136,18)
		r.lamp(x-60,y,120,"44ffe1")
		if i==0:
			r.tower.cabin(r,x,y,d<0,true)
			continue
		var hot := beat>=5
		var safe := beat<2.6
		var c := "ff5642" if hot else "ffbc48" if beat>4 else "58ffe2"
		for k in [-1,1]:
			var w := 17 if i==1 else 77 if hot else 24
			var left:int = x-80 if k<0 else x+80-w
			r.alloy(left,125,w,36)
			r.lamp(left,141,w,c)
		if hot and i==1:
			r.box(x-65,137,130,12,"ff332868")
			r.box(x-65,141,130,4,"fff5bd")
			r.glow(x,143,78,"ff352980")
		if index==i and not moving:
			var msg := ("↓  Спуск" if y==54 else "↑  Подъём") if safe else "Жди зелёного"
			r.works.signboard(r,x,y-83,msg,"49ffd4" if safe else "ffb944",180)
