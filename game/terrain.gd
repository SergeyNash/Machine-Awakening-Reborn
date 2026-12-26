extends RefCounted

# Coarse spatial index. A slab can belong to several cells, but has one body.
const CELL = Vector2(512,256)
var buckets := {}
var live := {}
var cached_window := Rect2i()
var peak := 0

func cell(p:Vector2)->Vector2i:
	return Vector2i((p/CELL).floor())

func index_rect(r:Rect2):
	var a := cell(r.position)
	var b := cell(r.end-Vector2(0.01,0.01))
	for y in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			var key := Vector2i(x,y)
			if not buckets.has(key):
				buckets[key] = []
			buckets[key].append(r)

func update(room,focus:Vector2,viewport:Vector2):
	var margin := viewport+Vector2(160,160)
	var a := cell(focus-margin)
	var b := cell(focus+margin)
	var window := Rect2i(a,b-a+Vector2i.ONE)
	if cached_window==window:
		return
	cached_window = window
	var wanted := {}
	for y in range(a.y,b.y+1):
		for x in range(a.x,b.x+1):
			for r in buckets.get(Vector2i(x,y),[]):
				wanted[r] = true
	for r in live.keys():
		if not wanted.has(r):
			live[r].collision_layer = 0
			live[r].queue_free()
			live.erase(r)
	for r in wanted:
		if live.has(r): continue
		var body := StaticBody2D.new()
		body.position = r.get_center()
		room.shape(body,r.size,not room.solid.has(r))
		room.add_child(body)
		live[r] = body
	peak = maxi(peak,live.size())
