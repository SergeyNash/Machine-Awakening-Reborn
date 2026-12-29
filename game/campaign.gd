extends "res://main.gd"

const WORLDS = ["Ремцех","Реактор","Литейная","Разгон","Приливы","Призма","Всплеск","Ядро"]
var reactor_status := 0
var core_status := 0
var surge_status := 0
var prism_status := 0
var tides_status := 0
var train_status := 0
var foundry_status := 0
var chapter := 0
var story_time := 0.0
var first_show := false
var film_path := "user://prologue22.cfg"
var film_paused := false
var signal_started := false
const STORY = [
	["Последний на смене", "Из вагона снова стучат. До поезда не дойти без света.", "На пультах задай ритм прессам и поднимись к шахте.", "Если запитать ворота, откроется путь к Реактору."],
	["Ответ из глубины", "Ворота открыты. Верни питание печам Литейной.", "Включи оптику А наверху и насосы Б внизу.", "Соедини их на пульте С и вернись к реактору Р."],
	["Последний поезд", "Печи горят. В приводе поезда сломана шестерня.", "Найди форму Ф и металл М. Отлей шестерню в печи П.", "Доставь её к поезду Т. В шестом вагоне ждут."],
	["Поезд без машиниста", "Поезд тронулся. Уведи его с затопленного пути.", "Включи антенну А на крыше и насос Н под полом.", "Переведи стрелку С и доберись до кабины К."],
	["Окна под водой", "Поезд у площади. Внизу мигают окна укрытия.", "Зажги маяк М и включи дренаж Д, чтобы осушить площадь.", "Открой шлюз Ш и направь луч Л к уцелевшим окнам."],
	["Голос в стекле", "Маяк поймал сигнал из укрытия. Слов не разобрать.", "Зажги рубин Р и сапфир С, чтобы разобрать слова.", "Сведи лучи в фокусе Ф и отправь ответ через линзу Л."],
	["Последний гром", "«Это мы стучали из поезда. Гроза бьёт в укрытие!»", "Включи антенну А и заземление З, чтобы отвести разряд.", "Соедини шину Ш и открой дверь к Ядру (Я)."],
	["Кто стучит в ответ?", "Гроза позади. Семь районов ждут твоего сигнала.", "Верни свет С и воду В. Подай ток Т с правого края башни.", "У Ядра повтори свой ритм, ответ города и оба вместе."]
]
const ROUTES = ["","res://reactor.tscn","res://foundry.tscn","res://train.tscn","res://tides.tscn","res://prism.tscn","res://surge.tscn","res://core.tscn"]
const SAVES = ["","user://reactor12.cfg","user://foundry13.cfg","user://train14.cfg","user://tides15.cfg","user://prism16.cfg","user://surge17.cfg","user://core18.cfg"]

func story_open(i:int):
	chapter = i
	story_time = 0
	show_page("intro")

func enter_chapter():
	if chapter==0:
		play_world()
	else:
		get_tree().change_scene_to_file(ROUTES[chapter])

func start_film(first:bool):
	first_show = first
	story_time = 0
	signal_started = false
	film_paused = false
	show_page("prologue")

func finish_film():
	if screen=="prologue" and first_show:
		var seen := ConfigFile.new()
		seen.set_value("story","seen",true)
		seen.save(film_path)
		show_page("home")
	else:
		show_page("stories")
	music.freeze_audio()
	stopped = false

func _notification(what):
	if screen in ["prologue","credits"]:
		if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
			film_paused = true
			music.freeze_audio()
		elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
			film_paused = false
			if signal_started: music.resume_music()
	else:
		super._notification(what)

func _process(dt):
	if screen=="": super._process(dt)
	else: previous_us = 0
	if screen in ["credits","prologue"]:
		if film_paused: return
		story_time += dt
		if screen=="prologue":
			if story_time>=4.5 and not signal_started:
				signal_started = true
				music.arrange(0,3.0)
				music.change(73)
				music.resume_music()
			if signal_started: music.tick()
			if story_time>=Cinema.LENGTH: finish_film()
		queue_redraw()
	if screen=="intro":
		story_time += dt
		queue_redraw()

func story_art(x,y):
	var lines:Array = STORY[chapter]
	var c:String = [MINT,"c59dff","ffac52","73ceff","63ffea","ff94da","caff59","ffbe55"][chapter]
	plate(Rect2(x+32,y+21,536,315),"041125f4",c,14)
	centered(x,y+53,600,"СИГНАЛ   0%d   /   %s" % [chapter+1,WORLDS[chapter].to_upper()],13,c)
	Cinema.emblem(self,Vector2(x+300,y+84),chapter,c,story_time)
	for j in 35:
		if abs(j-17)<6: continue
		var h := 2+absf(sin(story_time*4+j*0.68))*14*(1-absf(j-17)/18)
		box(x+162+j*8,y+82-h,4,h*2,c)
	centered(x,y+132,600,lines[0],26,"f5ffff")
	for j in 3:
		centered(x+37,y+165+j*26,526,lines[j+1],15,ICE if j==0 else "ffffff")
	centered(x+39,y+249,522,["На пульте выбери доли. В паузах проходи под прессом.","Фрагменты памяти расскажут о городе. Их можно пропустить.","Нажми «Вода», когда кнопка станет зелёной и появится «ЖМИ».","Сцепки и стрелы перепрыгивай. Под балкой беги на зелёный.","Жди у края. На «БЕГИ» беги без остановки. Память по желанию.","Касайся зеркал. Проведи луч к ромбу и научись смешивать свет.","На магните нажми «Полюс» на зелёный. Память по желанию.","Слушай первый круг, затем жми на метках. Память по желанию."][chapter],13,c)
	action("begin",x+304,y+273,227,"В путь  ›",true)
	if chapter==2 and not FileAccess.file_exists(SAVES[2]):
		action("recover_lift",x+69,y+273,215,"Вернуть Ф и М")
	else:
		action("home",x+69,y+273,215,"В меню")

var practice := false
var screen := "home"
var cleared := 0
var saved_mask := 7
var landing := -1
var saved_time := 0.0
var saved_deaths := 0
var saved_falls := 0
var suspended := false
var notice := ""
var progress_path := "user://tower.cfg"
var options_path := "user://display.cfg"
var actions := {}
var switching := false
var listening_saved := false

func _ready():
	section = 1
	record_path = "user://practice110.cfg" if practice else "user://workshop110.cfg"
	super._ready()
	var cfg := ConfigFile.new()
	if cfg.load(options_path)==OK:
		music.offset_ms = clampi(str(cfg.get_value("display","offset",0)).to_int(),-250,250)
		music.mix_level = clampi(str(cfg.get_value("display","mix",80)).to_int(),0,100)
		fx = str(cfg.get_value("display","effects",true))!="false"
		music.diagnostics = str(cfg.get_value("display","beats",false))=="true"
	if screen=="home":
		read_progress()
		var saved := ConfigFile.new()
		if saved.load("user://reactor12.cfg")==OK:
			reactor_status = int(saved.get_value("r","flags",0))
		if saved.load(SAVES[2])==OK:
			foundry_status = int(saved.get_value("r","flags",0))
		if saved.load(SAVES[7])==OK:
			core_status = int(saved.get_value("r","flags",0))
		if saved.load(SAVES[6])==OK:
			surge_status = int(saved.get_value("r","flags",0))
		if saved.load(SAVES[5])==OK:
			prism_status = int(saved.get_value("r","flags",0))
		if saved.load(SAVES[4])==OK:
			tides_status = int(saved.get_value("r","flags",0))
		if saved.load(SAVES[3])==OK:
			train_status = int(saved.get_value("r","flags",0))
	else:
		if cleared>0 and cleared<=marks.size():
			checkpoint = marks[cleared-1]
			works.travelled = checkpoint>=9300
			passed = true
			raised = checkpoint>=1800
			lift_y = 54 if raised else 262
			camera_y = deck(checkpoint)
			recover()
			scroll = clampf(checkpoint-get_viewport_rect().size.x*0.39,0,maxf(0,1900+extra-get_viewport_rect().size.x))
			active = saved_mask
			draft = active
			music.change(active,duo)
			music.arrange(score_stage(),3.0)
			play_time = saved_time
			deaths = saved_deaths
			falls = saved_falls
			if landing>=0:
				tower.arrive(self,landing,tower.side(landing-1),false)
				scroll = tower.X+300-get_viewport_rect().size.x/2
				camera_y = tower.height(landing)-261
		music.resume_music()

	if screen=="home" and get_tree().current_scene==self and not FileAccess.file_exists(film_path):
		start_film(true)

func save_landing():
	cleared = marks.size()
	landing = tower.level
	save_progress()

const WORLD_KEYS = ["play","reactor","foundry","train","tides","prism","surge","core"]

func completed_worlds()->Array:
	var done := [percent()==100]
	for state in [reactor_status,foundry_status,train_status,tides_status,prism_status,surge_status,core_status]:
		done.append(bool(state&8))
	return done

func percent():
	return 100 if cleared>marks.size() else floori(100.0*(cleared+landing+1)/(marks.size()+4))

func read_progress():
	var cfg := ConfigFile.new()
	if not FileAccess.file_exists(progress_path):
		return
	if cfg.load(progress_path)==OK:
		var n = cfg.get_value("tower","cleared",-1)
		var version = cfg.get_value("tower","version",0)
		if typeof(n)==TYPE_INT and n>=0:
			if str(version)=="1" and n<=3:
				cleared = [0,3,8,11][n]
				return
			if str(version) in ["2","3","4","5"] and n<=(17 if str(version)=="2" else marks.size()+1):
				var mask = cfg.get_value("tower","pattern",7)
				if typeof(mask)==TYPE_INT and valid_score(mask):
					var pair = cfg.get_value("tower","pair",0)
					if typeof(pair)==TYPE_INT and valid_score(pair):
						duo = pair
					saved_mask = mask
					cleared = 16 if str(version)=="2" and n==17 else n
					if str(version)=="3" and n==marks.size()+1:
						cleared = marks.size()
						landing = 0
					if str(version) in ["4","5"] and n==marks.size():
						landing = clampi(str(cfg.get_value("tower","landing",-1)).to_int(),-1,6)
						tower.code = 5 if mask&1 else 10
						tower.unlocked = str(cfg.get_value("tower","locks",0)).to_int() & 3
						if str(version)=="4":
							landing = [-1,0,0,0,1,1,1,2][landing+1]
							tower.unlocked = 1 if landing>=1 else 0
						landing = mini(landing,2)
						tower.secret = str(cfg.get_value("tower","hidden",false))=="true"
					saved_time = clampf(str(cfg.get_value("tower","time",0)).to_float(),0,1e7)
					saved_deaths = maxi(0,str(cfg.get_value("tower","deaths",0)).to_int())
					saved_falls = maxi(0,str(cfg.get_value("tower","falls",0)).to_int())
					return
	notice = "Сохранение не читается. Доступна новая игра."

func duo_changed():
	save_progress()

func save_progress():
	if practice: return
	var cfg := ConfigFile.new()
	cfg.set_value("tower","version",5)
	cfg.set_value("tower","landing",landing)
	cfg.set_value("tower","locks",tower.unlocked)
	cfg.set_value("tower","hidden",tower.secret)
	cfg.set_value("tower","pair",duo)
	cfg.set_value("tower","pattern",active if active else 7)
	cfg.set_value("tower","time",play_time)
	cfg.set_value("tower","deaths",deaths)
	cfg.set_value("tower","falls",falls)
	cfg.set_value("tower","cleared",cleared)
	if cfg.save(progress_path)!=OK:
		notice = "Прогресс доступен только до закрытия игры."
	else:
		notice = ""

func save_options():
	var cfg := ConfigFile.new()
	cfg.set_value("display","offset",music.offset_ms)
	cfg.set_value("display","mix",music.mix_level)
	cfg.set_value("display","effects",fx)
	cfg.set_value("display","beats",music.diagnostics)
	if cfg.save(options_path)!=OK:
		notice = "Настройки не сохранены."

func finish():
	saved_mask = active
	super.finish()
	cleared = marks.size()+1
	save_progress()

func _physics_process(dt):
	if screen=="":
		super._physics_process(dt)
		if passed and not won and not stopped:
			var current := marks.find(int(checkpoint))+1
			if current>cleared:
				cleared = current
				save_progress()

func show_page(page):
	screen = page
	actions.clear()
	queue_redraw()

func play_world():
	if switching:
		return
	switching = true
	var next = load("res://campaign.tscn").instantiate()
	next.practice = practice
	next.progress_path = progress_path
	next.options_path = options_path
	next.duo = duo if cleared<=marks.size() else 0
	next.saved_mask = saved_mask
	next.saved_time = saved_time
	next.saved_deaths = saved_deaths
	next.saved_falls = saved_falls
	next.screen = ""
	next.cleared = 0 if cleared>marks.size() else cleared
	if cleared==marks.size() and landing>=0:
		next.landing = landing
		next.tower.unlocked = tower.unlocked
		next.tower.code = 5 if saved_mask&1 else 10
		next.tower.secret = tower.secret
	next.notice = notice
	get_tree().root.add_child(next)
	get_tree().current_scene = next
	queue_free()

func select_action(key):
	if listening_saved and key!="listen":
		music.freeze_audio()
		listening_saved = false
	match key:
		"prologue":
			start_film(false)
		"credits":
			first_show = false
			signal_started = false
			film_paused = false
			story_time = 0
			show_page("credits")
		"end_film":
			finish_film()
		"recover_lift":
			if chapter==2 and not FileAccess.file_exists(SAVES[2]):
				show_page("recover")
		"restore_lift":
			if chapter==2 and not FileAccess.file_exists(SAVES[2]):
				var state := ConfigFile.new()
				state.set_value("r","home",Vector2i(3400,3))
				state.set_value("r","flags",3)
				if state.save(SAVES[2])==OK:
					enter_chapter()
				else:
					notice = "Не удалось записать точку возврата"
					queue_redraw()
		"begin":
			enter_chapter()
		"continue_world":
			var target := completed_worlds().find(false)
			if target>=0: select_action(WORLD_KEYS[target])
		"story":
			show_page("stories")
		"story0","story1","story2","story3","story4","story5","story6","story7":
			story_open(int(key.right(1)))
		"reactor","reactor_tile","foundry","train","tides","prism","surge","core":
			chapter = 7 if key=="core" else 6 if key=="surge" else 5 if key=="prism" else 4 if key=="tides" else 3 if key=="train" else 2 if key=="foundry" else 1
			var state := core_status if chapter==7 else surge_status if chapter==6 else prism_status if chapter==5 else tides_status if chapter==4 else train_status if chapter==3 else foundry_status if chapter==2 else reactor_status
			if not FileAccess.file_exists(SAVES[chapter]) or state&8:
				story_open(chapter)
			else:
				enter_chapter()
		"try":
			practice = true
			cleared = marks.size()
			landing = 0
			tower.unlocked = 0
			tower.secret = false
			saved_mask = 7
			duo = 20
			saved_time = 0
			saved_deaths = 0
			saved_falls = 0
			play_world()
		"leave":
			get_tree().reload_current_scene()
		"listen":
			listening_saved = not listening_saved
			if listening_saved:
				var level := 1
				if cleared>=4: level = 2
				if cleared>=6: level = 3
				if duo: level = 5 if cleared>=11 else 4
				music.arrange(level,3.0)
				music.change(saved_mask,duo)
				music.resume_music()
			else:
				music.freeze_audio()
			queue_redraw()
		"floor","play":
			if suspended:
				select_action("resume")
			elif cleared==0 or percent()==100:
				story_open(0)
			else:
				play_world()
		"new":
			if cleared>0:
				show_page("confirm")
			else:
				select_action("reset")
		"reset":
			cleared = 0
			landing = -1
			saved_time = 0
			saved_deaths = 0
			saved_falls = 0
			play_time = 0
			active = 0
			duo = 0
			deaths = 0
			falls = 0
			save_progress()
			story_open(0)
		"resume":
			suspended = false
			stopped = false
			music.resume_music()
			show_page("")
		"tower","home":
			show_page(key)


func pause_map():
	suspended = true
	show_page("tower")

func restart_world():
	if practice:
		select_action("try")
		return
	if FileAccess.file_exists(progress_path) and DirAccess.remove_absolute(ProjectSettings.globalize_path(progress_path))!=OK:
		confirming_restart = false
		return
	confirming_restart = false
	stopped = false
	chapter = 0
	select_action("reset")
	select_action("begin")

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
		if practice:
			select_action("leave")
			return
		won = false
		stopped = true
		show_page("tower")
		return
	if down and not won and not stopped and not panel and not tower.editing and pos.x<inset+120 and pos.y<44:
		pause_game()
		suspended = true
		show_page("tower")
		return
	var before = [fx,music.diagnostics,music.offset_ms,music.mix_level]
	super.touch(id,pos,down)
	if before!=[fx,music.diagnostics,music.offset_ms,music.mix_level]:
		save_options()

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if screen in ["credits","prologue"]:
			if e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_SPACE]: finish_film()
			return
		if screen!="":
			if e.keycode==KEY_ESCAPE:
				select_action("resume" if suspended else ("leave" if practice else "home"))
			elif e.keycode in [KEY_ENTER,KEY_SPACE] and actions.size():
				select_action(actions.keys()[0])

			return
		if e.keycode==KEY_M and not tower.editing and not stopped and not won and not panel:
			touch(-1,Vector2(inset+20,24),true)
			return
	var old_fx = fx
	super._input(e)
	if old_fx!=fx:
		save_options()

func action(key,x,y,w,title,primary=false):
	var r := Rect2(x,y,w,36 if screen=="stories" else 42)
	actions[key] = r
	plate(r,GOLD if primary else "062133f5","ffe194" if primary else ICE,7)
	centered(x,y+(23 if screen=="stories" else 27),w,title,14,INK if primary else ICE)

func _draw():
	if screen=="":
		super._draw()
		return
	var s := get_viewport_rect().size
	var x := roundf(s.x/2)-300
	var y := roundf(s.y/2)-180
	if screen in ["credits","prologue"]:
		actions.clear()
		draw_set_transform(Vector2.ZERO)
		if screen=="prologue":
			Cinema.city(self,s,story_time)
			draw_string(ThemeDB.fallback_font,Vector2(inset+12,39),"ПРОБУЖДЕНИЕ МАШИНЫ",HORIZONTAL_ALIGNMENT_LEFT,320,18,Color(ICE))
			action("end_film",s.x-inset-146,12,140,"Пропустить")
		else:
			Cinema.credits(self,s,story_time)
			action("end_film",x+200,y+310,200,"К сигналам")
		return
	skyline(s,y)
	draw_set_transform(Vector2.ZERO)
	box(0,0,s.x,s.y,"00101ec4")
	actions.clear()
	match screen:
		"home":
			centered(x,y+20,600,"П Р О Б У Ж Д Е Н И Е",18,MINT)
			centered(x,y+53,600,"МАШИНЫ",34,"ecffff")
			var done := completed_worlds()
			var next := done.find(false)
			for i in WORLDS.size():
				var suffix := "   ✓" if done[i] else "   ·   %d%%" % percent() if i==0 else ""
				action(WORLD_KEYS[i],x+32+(i%2)*278,y+63+floori(i/2.0)*47,258,"0%d   %s" % [i+1,WORLDS[i]]+suffix,i==next)
			action("tower",x+32,y+251,258,"Карта башни")
			action("story",x+310,y+251,258,"Сюжет")
			action("new",x+32,y+298,258,"Заново с Ремцеха")
			if cleared:
				action("listen",x+310,y+298,258,"Остановить" if listening_saved else "Мой ритм")
			else:
				action("try",x+310,y+298,258,"Проба шахты")
		"stories":
			centered(x,y+24,600,"АРХИВ СИГНАЛОВ",21,MINT)
			for i in 8:
				var left := x+29+(i%2)*276
				var top := y+37+floori(i/2.0)*62
				var id := "story"+str(i)
				actions[id] = Rect2(left,top,266,56)
				plate(actions[id],INK,MINT,6)
				centered(left,top+21,266,"0%d   %s" % [i+1,WORLDS[i]],14,MINT)
				centered(left,top+42,266,STORY[i][0],13,ICE)
			action("home",x+217,y+297,166,"В меню")
			action("prologue",x+29,y+297,174,"Пролог",true)
			action("credits",x+397,y+297,174,"Титры")
		"recover":
			centered(x,y+100,600,"Возврат к лифту",24,MINT)
			centered(x,y+142,600,"Робот начнёт на ярусе «Шлаки» с формой и металлом.",16,ICE)
			centered(x,y+174,600,"Время, попытки и фрагменты памяти начнутся с нуля.",14,ICE)
			action("story2",x+70,y+211,220,"Отмена")
			action("restore_lift",x+310,y+211,220,"К лифту",true)
		"confirm":
			centered(x,y+116,600,"Начать заново?",24,ICE)
			centered(x,y+155,600,"Сбросится только маршрут Ремцеха.",15,"ffffff")
			action("home",x+70,y+211,220,"Отмена")
			action("reset",x+310,y+211,220,"Начать заново",true)
		"intro":
			story_art(x,y)
		"tower":
			centered(x,y+78,255,"БАШНЯ",28,ICE)
			var done := completed_worlds()
			var next := done.find(false)
			centered(x,y+109,255,"Пройдено миров   %d / 8" % done.count(true),14,GOLD)
			centered(x,y+149,255,"Ремцех   %d%%" % percent(),16,MINT)
			centered(x,y+173,255,"Город пробуждён" if next<0 else "Дальше • "+WORLDS[next],13,ICE)
			if suspended:
				action("play",x+23,y+211,210,"Вернуться",true)
			elif next>=0:
				action("continue_world",x+23,y+211,210,"Продолжить",true)
			else:
				action("story",x+23,y+211,210,"Архив сигналов",true)
			if practice:
				action("leave",x+23,y+267,210,"Завершить пробу")
			elif not suspended:
				action("home",x+23,y+267,210,"Меню")
			for i in WORLDS.size():
				var top := y+284-i*37
				var left := x+266+i*7
				var w := 300-i*14
				var color:String = GOLD if i==next else MINT if done[i] else ICE
				plate(Rect2(left,top,w,33),"095660" if done[i] else INK,color,6)
				centered(left,top+22,w,"0%d    %s" % [i+1,WORLDS[i]]+("  ✓" if done[i] else ""),15,color)
				if not suspended or i==0:
					actions["floor" if i==0 else "reactor_tile" if i==1 else WORLD_KEYS[i]] = Rect2(left,top,w,33)
	if notice!="":
		centered(x,y+341,600,notice,12,GOLD)
