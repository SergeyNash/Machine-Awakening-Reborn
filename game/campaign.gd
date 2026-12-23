extends "res://main.gd"

const WORLDS = ["Ремцех","Реактор","Литейная","Разгон","Приливы","Призма","Всплеск","Ядро"]
var screen := "home"
var cleared := 0
var suspended := false
var notice := ""
var progress_path := "user://tower.cfg"
var options_path := "user://display.cfg"
var actions := {}
var switching := false

func _ready():
	if section:
		record_path = "user://room%d.cfg" % section
	super._ready()
	var cfg := ConfigFile.new()
	if cfg.load(options_path)==OK:
		fx = str(cfg.get_value("display","effects",true))!="false"
		music.diagnostics = str(cfg.get_value("display","beats",false))=="true"
	if screen=="home":
		read_progress()
	else:
		music.resume_music()

func read_progress():
	var cfg := ConfigFile.new()
	if not FileAccess.file_exists(progress_path):
		return
	if cfg.load(progress_path)==OK and str(cfg.get_value("tower","version",0))=="1":
		var n = cfg.get_value("tower","cleared",-1)
		if typeof(n)==TYPE_INT and n>=0 and n<=ROOMS.size():
			cleared = n
			return
	notice = "Сохранение не читается. Доступна новая игра."

func save_progress():
	var cfg := ConfigFile.new()
	cfg.set_value("tower","version",1)
	cfg.set_value("tower","cleared",cleared)
	if cfg.save(progress_path)!=OK:
		notice = "Прогресс доступен только до закрытия игры."
	else:
		notice = ""

func save_options():
	var cfg := ConfigFile.new()
	cfg.set_value("display","effects",fx)
	cfg.set_value("display","beats",music.diagnostics)
	if cfg.save(options_path)!=OK:
		notice = "Настройки не сохранены."

func finish():
	super.finish()
	cleared = maxi(cleared,section+1)
	save_progress()

func _physics_process(dt):
	if screen=="":
		super._physics_process(dt)

func show_page(page):
	screen = page
	actions.clear()
	queue_redraw()

func play_room(i):
	if switching or i>cleared or i<0 or i>=ROOMS.size():
		return
	switching = true
	var next = load("res://campaign.tscn").instantiate()
	next.section = i
	next.screen = ""
	next.cleared = cleared
	next.notice = notice
	get_tree().root.add_child(next)
	get_tree().current_scene = next
	queue_free()

func select_action(key):
	match key:
		"floor": show_page("local")
		"new":
			if cleared>0:
				show_page("confirm")
			else:
				select_action("reset")
		"reset":
			cleared = 0
			save_progress()
			show_page("intro")
		"resume":
			suspended = false
			stopped = false
			music.resume_music()
			show_page("")
		"local","tower","home":
			show_page(key)
		_:
			if key is int:
				play_room(key)

func touch(id,pos,down):
	if switching:
		return
	if screen!="":
		if down:
			for key in actions:
				if actions[key].has_point(pos):
					select_action(key)
					return
		return
	if down and won and Time.get_ticks_msec()-finished_at>450:
		show_page("local")
		return
	if down and not won and not stopped and not panel and pos.x<inset+120 and pos.y<44:
		pause_game()
		suspended = true
		show_page("local")
		return
	var before = [fx,music.diagnostics]
	super.touch(id,pos,down)
	if before!=[fx,music.diagnostics]:
		save_options()

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if screen!="":
			if e.keycode==KEY_ESCAPE:
				select_action("resume" if suspended else "home")
			elif e.keycode in [KEY_ENTER,KEY_SPACE] and actions.size():
				select_action(actions.keys()[0])
			elif e.keycode in [KEY_1,KEY_2,KEY_3] and screen=="local":
				play_room(e.keycode-KEY_1)
			return
		if e.keycode==KEY_M and not stopped and not won and not panel:
			touch(-1,Vector2(inset+20,24),true)
			return
	var old_fx = fx
	super._input(e)
	if old_fx!=fx:
		save_options()

func action(key,x,y,w,title,primary=false):
	var r := Rect2(x,y,w,42)
	actions[key] = r
	plate(r,GOLD if primary else "062133f5","ffe194" if primary else ICE,7)
	centered(x,y+27,w,title,14,INK if primary else ICE)

func _draw():
	if screen=="":
		super._draw()
		return
	var s := get_viewport_rect().size
	var x := roundf(s.x/2)-300
	var y := roundf(s.y/2)-180
	skyline(s,y)
	draw_set_transform(Vector2.ZERO)
	box(0,0,s.x,s.y,"00101ec4")
	actions.clear()
	match screen:
		"home":
			centered(x,y+68,600,"П Р О Б У Ж Д Е Н И Е",19,MINT)
			centered(x,y+119,600,"МАШИНЫ",48,"ecffff")
			centered(x,y+145,600,"Р Е М Ц Е Х     /     %d ИЗ %d" % [cleared,ROOMS.size()],12,GOLD)
			if cleared:
				action("local",x+170,y+167,260,"Продолжить",true)
			action("new",x+170,y+(219 if cleared else 167),260,"Новая игра",not cleared)
			action("tower",x+170,y+(271 if cleared else 219),260,"Карта башни")
		"confirm":
			centered(x,y+116,600,"Начать заново?",24,ICE)
			centered(x,y+155,600,"Секции закроются. Рекорды и настройки останутся.",15,"ffffff")
			action("home",x+70,y+211,220,"Отмена")
			action("reset",x+310,y+211,220,"Начать заново",true)
		"intro":
			centered(x,y+68,600,"С И Г Н А Л    /    0 1",13,GOLD)
			centered(x,y+118,600,"Башня замолчала.",27,ICE)
			centered(x,y+159,600,"Внизу, в Ремцехе, проснулся последний ремонтный робот.",15,"ffffff")
			centered(x,y+190,600,"Верни машинам ритм. Поднимись к Ядру и зажги город.",15,"ffffff")
			action("tower",x+180,y+252,240,"К башне   ›",true)
		"tower":
			centered(x,y+78,255,"БАШНЯ",28,ICE)
			centered(x,y+109,255,"М И Р    0 1   /   0 8",12,GOLD)
			centered(x,y+149,255,"Открыт Ремцех",16,MINT)
			centered(x,y+173,255,"Остальные миры в разработке",12,ICE)
			action("local",x+23,y+211,210,"В Ремцех",true)
			action("resume" if suspended else "home",x+23,y+267,210,"Вернуться" if suspended else "Меню")
			for i in WORLDS.size():
				var top := y+284-i*37
				var left := x+266+i*7
				var w := 300-i*14
				plate(Rect2(left,top,w,33),"095660" if i==0 else "071e32","46ffe1" if i==0 else "39607a",6)
				centered(left,top+22,w,"0%d    %s" % [i+1,WORLDS[i]],15,MINT if i==0 else "91aabd")
				if i==0:
					actions["floor"] = Rect2(left,top,w,33)
		"local":
			centered(x,y+49,600,"Р Е М Ц Е Х    /    %d ИЗ %d" % [cleared,ROOMS.size()],19,ICE)
			centered(x,y+76,600,"Питание восстановлено • Реактор в разработке" if cleared==ROOMS.size() else "Выбери секцию",13,GOLD)
			if suspended:
				action("resume",x+185,y+255,230,"Вернуться в игру",true)
			else:
				actions[mini(cleared,ROOMS.size()-1)] = Rect2()
			box(x+95,y+161,410,4,"428797")
			for i in ROOMS.size():
				var left := x+18+i*192
				var edge := MINT if i<cleared else GOLD if i==cleared else "537084"
				var r := Rect2(left,y+106,178,117)
				plate(r,"031d30",edge,12)
				centered(left,y+134,178,"0"+str(i+1),14,edge)
				centered(left,y+167,178,ROOMS[i],18,ICE)
				centered(left,y+201,178,"Пройдено" if i<cleared else "Начать" if i==cleared else "Закрыто",13,edge)
				if i<=cleared:
					actions[i] = r
			action("tower",x+18,y+255,150,"Башня")
			if not suspended:
				action("home",x+432,y+255,150,"Меню")
	if notice!="":
		centered(x,y+341,600,notice,12,GOLD)
