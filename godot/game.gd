extends Node2D
const COLS = [Color("#32a5cf"),Color("#9864ce"),Color("#5eaf70"),Color("#e58f36"),Color("#db6384"),Color("#92b847")]
const GOLD = Color("#ffcc65")
const CREAM = Color("#fff0cf")
const WOOD = Color("#75401f")
const DARK = Color("#36221a")
var player := BoltPlayer.new()
var round: BoltRound
var screen := "home"
var ui: Control
var board: Node2D
var anchor: StaticBody2D
var plate_by_bolt: Dictionary = {}
var anchors: Dictionary = {}
var thawed: Dictionary = {}
var journal: Array = []
var start_slots := 2
var protected_start := false
var credited := false
var level_id := 1
var shown_wave := -1
var busy := false
var notice := ""
var timer_label: Label
var clock_acc := 0.0
var hint_target := ""
var leave_confirm := false
const WORKSHOP = preload("res://art/workshop.svg")
const BOARD_ART = preload("res://art/board.svg")

func _ready():
	player.load_save()
	ui = Control.new()
	add_child(ui)
	ui.size = Vector2(540,960)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	restore_session()
	render()

func _process(delta):
	clock_acc += delta
	if clock_acc >= 1.0:
		clock_acc = 0
		player.refresh(player.now())
		if is_instance_valid(timer_label):
			timer_label.text = life_text()


func life_text() -> String:
	var t := player.now()
	if player.infinite(t):
		return "∞  "+format_time(int(player.state.infinite_until)-t)
	return "♥ %d/5" % int(player.state.lives)+("  "+format_time(int(player.state.next_life)-t) if player.state.lives < 5 else "")

func format_time(s: int) -> String:
	s = maxi(0,s)
	return "%02d:%02d:%02d" % [s/3600,(s/60)%60,s%60] if s>=3600 else "%02d:%02d" % [s/60,s%60]

func load_level(id: int) -> Dictionary:
	var path := "res://levels/level_%03d.json" % id
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func restore_session():
	var state: Dictionary = player.state.session
	if state.is_empty() or int(state.get("revision",0)) != 2:
		return
	var data := load_level(int(state.id))
	if data.is_empty():
		return
	var candidate := BoltRound.new(data,int(state.slots))
	for action in state.moves:
		if not candidate.apply(action):
			player.state.session = {}
			return
	if candidate.status == "won":
		player.state.session = {}
		return
	round = candidate
	level_id = int(state.id)
	start_slots = int(state.slots)
	journal = state.moves.duplicate()
	thawed = state.get("thawed",{}).duplicate()
	protected_start = state.get("protection",false)
	screen = "game"
	spawn_board()

func save_game():
	if round != null and screen == "game" and round.status != "won":
		player.state.session = {"revision":2,"id":level_id,"slots":start_slots,"moves":journal,"thawed":thawed,"protection":protected_start}
	else:
		player.state.session = {}
	player.save()

func start(id: int):
	player.refresh(player.now())
	if player.state.lives <= 0 and not player.infinite(player.now()):
		screen = "shop"
		notice = "No lives. Wait or refill."
		render()
		return
	var data := load_level(id)
	if data.is_empty():
		return
	level_id = id
	start_slots = int(player.state.slots)
	round = BoltRound.new(data,start_slots)
	journal.clear()
	thawed.clear()
	protected_start = player.infinite(player.now())
	credited = false
	leave_confirm = false
	hint_target = ""
	busy = false
	notice = ""
	screen = "game"
	spawn_board()
	save_game()
	render()

func discard_board():
	if is_instance_valid(board):
		remove_child(board)
		board.queue_free()
	plate_by_bolt.clear()
	anchors.clear()
	shown_wave = -1

func spawn_board():
	discard_board()
	shown_wave = round.wave()
	board = Node2D.new()
	add_child(board)
	move_child(board,0)
	anchor = StaticBody2D.new()
	board.add_child(anchor)
	var groups: Dictionary = {}
	for b in round.data.bolts:
		if int(b.wave) == shown_wave:
			if not groups.has(int(b.plate)):
				groups[int(b.plate)] = []
			groups[int(b.plate)].append(b)
	var keys: Array = groups.keys()
	keys.sort()
	keys.reverse()
	for key in keys:
		if groups[key].all(func(b): return round.removed.has(b.id)):
			continue
		var p := BoltPlate.new()
		var row: int = int(key)%3
		var layer: int = int(key)/3
		var design: int = (level_id-1)%5
		var bends: Array = [[-9,5,9],[12,-10,6],[-19,0,18],[8,15,-12],[0,-17,16]]
		var shifts: Array = [[0,0,0],[-22,26,-12],[26,-26,20],[-20,15,24],[0,24,-24]]
		p.tint = COLS[(int(key)+level_id)%COLS.size()]
		p.art_index = (int(key)+level_id)%COLS.size()
		p.position = Vector2(270+float(shifts[design][row])+layer*7,355+row*126+layer*13)
		p.rotation = deg_to_rad(float(bends[design][row])+layer*5.0)
		p.dims = Vector2(342,86)
		p.mass = 1.5
		p.linear_damp = 0.6
		p.angular_damp = 0.8
		p.collision_layer = 1
		p.collision_mask = 1
		board.add_child(p)
		var shape := RectangleShape2D.new()
		shape.size = p.dims
		var collision := CollisionShape2D.new()
		collision.name = "CollisionShape2D"
		collision.shape = shape
		p.add_child(collision)
		collision.disabled = true
		var bolts: Array = groups[key]
		for i in range(bolts.size()):
			var b: Dictionary = bolts[i]
			var off := Vector2((i-(bolts.size()-1)/2.0)*113,0)
			var pos := p.to_global(off)
			p.holes.append(off)
			if round.removed.has(b.id):
				continue
			var joint := PinJoint2D.new()
			board.add_child(joint)
			joint.global_position = pos
			joint.node_a = anchor.get_path()
			joint.node_b = p.get_path()
			joint.disable_collision = true
			p.joints[b.id] = joint
			plate_by_bolt[b.id] = p
			anchors[b.id] = pos
		p.queue_redraw()

func tap(id: String, magnet := false):
	if busy or round.status != "playing":
		return
	if not magnet and not round.available(id):
		return
	if not magnet and int(round.by_id[id].kind)==1 and not thawed.has(id):
		thawed[id] = true
		save_game()
		render()
		return
	if not (round.magnet(id) if magnet else round.tap(id)):
		return
	journal.append("@magnet:"+id if magnet else id)
	hint_target = ""
	animate_letter(id)
	if magnet:
		player.state.magnet -= 1
	if plate_by_bolt.has(id):
		var p: BoltPlate = plate_by_bolt[id]
		p.release_bolt(id)
		if p.released:
			p.get_node("CollisionShape2D").set_deferred("disabled",false)
	after_action()

func after_action():
	if round.status == "won":
		credited = player.win(level_id,int(round.data.reward))
	if round.status == "playing" and round.wave() != shown_wave:
		busy = true
		save_game()
		render()
		await get_tree().create_timer(0.65).timeout
		if screen == "game":
			spawn_board()
		busy = false
	save_game()
	render()

func end_attempt(retry: bool):
	if round.status != "won":
		player.lose(player.now(),protected_start)
	player.state.session = {}
	player.save()
	discard_board()
	round = null
	screen = "home"
	if retry:
		start(level_id)
	else:
		render()

func use_booster(kind: String):
	if busy or round.status != "playing":
		return
	match kind:
		"hint":
			if player.state.hint <= 0: return
			for b in round.data.bolts:
				if round.available(b.id) and round.needed(b.letter):
					player.state.hint -= 1
					hint_target = b.id
					notice = "Highlighted letter"
					save_game()
					render()
					return
		"extra":
			if player.state.extra > 0 and round.expand_reserve():
				player.state.extra -= 1
				journal.append("@slot")
		"clear":
			if player.state.clear > 0 and round.clear_reserve():
				player.state.clear -= 1
				journal.append("@clear")
		"magnet":
			if player.state.magnet <= 0: return
			for b in round.data.bolts:
				if not round.removed.has(b.id) and int(b.wave)==round.wave() and round.needed(b.letter):
					tap(b.id,true)
					return
	after_action()

func buy_word(in_game: bool):
	var count := int(player.state.slots)
	if count >= 4 or not player.spend(2500 if count==2 else 5000):
		return
	player.state.slots += 1
	if in_game and round.expand_words():
		journal.append("@word")
		after_action()
	else:
		player.save()
		render()

func rescue():
	if round.status != "lost": return
	if player.state.rescue > 0:
		player.state.rescue -= 1
	elif not player.spend(250):
		return
	if round.rescue():
		journal.append("@rescue")
		after_action()

func nav(to: String):
	screen = to
	notice = ""
	render()

func style(c: Color, radius: int = 15) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = GOLD if c != DARK else c.lightened(0.2)
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0,0,0,0.4)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0,3)
	return s

func panel(r: Rect2,c: Color,radius: int = 15):
	var p := Panel.new()
	ui.add_child(p)
	p.position = r.position
	p.size = r.size
	p.add_theme_stylebox_override("panel",style(c,radius))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func label(r: Rect2,text: String,fs: int=24,c: Color=CREAM) -> Label:
	var l := Label.new()
	ui.add_child(l)
	l.position = r.position
	l.size = r.size
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",fs)
	l.add_theme_color_override("font_color",c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func button(r: Rect2,text: String,c: Color,callback: Callable,enabled: bool=true,fs: int=22):
	var b := Button.new()
	ui.add_child(b)
	b.position = r.position
	b.size = r.size
	b.text = text
	b.add_theme_font_size_override("font_size",fs)
	b.add_theme_color_override("font_color",CREAM)
	b.add_theme_stylebox_override("normal",style(c))
	b.add_theme_stylebox_override("hover",style(c.lightened(0.12)))
	b.add_theme_stylebox_override("pressed",style(c.darkened(0.2)))
	b.add_theme_stylebox_override("disabled",style(DARK))
	b.disabled = not enabled
	b.pressed.connect(callback)
	return b

func art(path: String, r: Rect2, parent_node: Node = null) -> TextureRect:
	var image := TextureRect.new()
	(parent_node if parent_node != null else ui).add_child(image)
	image.texture = load("res://art/"+path+".svg")
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.position = r.position
	image.size = r.size
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

func icon_button(r: Rect2, title: String, key: String, c: Color, callback: Callable):
	var b = button(r,"",c,callback)
	art(key,Rect2(8,5,70,70),b)
	var l := Label.new()
	b.add_child(l)
	l.position = Vector2(81,0)
	l.size = Vector2(r.size.x-86,r.size.y)
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",19)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func animate_letter(id: String):
	if not anchors.has(id): return
	var origin: Vector2 = anchors[id]
	var layer := Node2D.new()
	add_child(layer)
	layer.z_index = 30
	var sprite := Sprite2D.new()
	sprite.texture = preload("res://art/bolt.svg")
	sprite.scale = Vector2(0.65,0.65)
	layer.add_child(sprite)
	var l := Label.new()
	l.text = round.by_id[id].letter
	l.position = Vector2(-17,-20)
	l.size = Vector2(34,40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",25)
	l.add_theme_color_override("font_color",DARK)
	layer.add_child(l)
	layer.position = origin
	var target := Vector2(270,180) if not round.reserve.has(round.by_id[id].letter) else Vector2(270,775)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(layer,"position",target,0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(layer,"scale",Vector2(0.25,0.25),0.38)
	tween.tween_property(layer,"modulate:a",0.0,0.38)
	tween.chain().tween_callback(layer.queue_free)

func header(title: String):
	panel(Rect2(14,12,512,82),WOOD)
	label(Rect2(20,14,500,42),title,32,GOLD)
	timer_label = label(Rect2(25,56,238,32),life_text(),20)
	label(Rect2(273,56,240,32),"COINS %d" % int(player.state.coins),21,GOLD)

func home():
	header("WORKSHOP")
	art("logo",Rect2(18,108,504,195))
	label(Rect2(30,140,480,70),"BOLTIVOX",54,GOLD)
	label(Rect2(80,228,380,48),"SCREW WORD PUZZLE",19)
	for i in range(3):
		var p := art("plate_"+str(i),Rect2(90,303+i*46,360,90))
		p.rotation = deg_to_rad(float([-17,12,-5][i]))
		for j in range(3):
			art("bolt",Rect2(20+j*112,9,72,72),p)
			var l := Label.new()
			p.add_child(l)
			l.position = Vector2(33+j*112,20)
			l.size = Vector2(46,42)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.text = ["WORD","BOLT","PLAY"][i].substr(j,1)
			l.add_theme_font_size_override("font_size",30)
			l.add_theme_color_override("font_color",DARK)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button(Rect2(70,500,400,96),"PLAY  LEVEL %d" % int(player.state.level) if player.state.level<=10 else "REPLAY LEVELS",COLS[2],func(): start(int(player.state.level)) if player.state.level<=10 else nav("levels"),true,30)
	icon_button(Rect2(28,622,235,82),"LEVELS","levels",COLS[0],func():nav("levels"))
	icon_button(Rect2(277,622,235,82),"SHOP","shop",COLS[1],func():nav("shop"))
	icon_button(Rect2(28,717,235,82),"RANKING","ranking",COLS[3],func():nav("ranking"))
	icon_button(Rect2(277,717,235,82),"SETTINGS","settings",COLS[0],func():nav("settings"))
	panel(Rect2(70,820,400,56),WOOD)
	label(Rect2(70,820,400,56),"WORKSHOP %d/10" % mini(10,int(player.state.level)-1),23,GOLD)
	label(Rect2(20,905,500,35),"Version "+str(ProjectSettings.get_setting("application/config/version")),16)

func levels():
	header("LEVELS")
	for i in range(1,11):
		var id: int = i
		button(Rect2(40+((i-1)%3)*155,130+((i-1)/3)*135,143,110),"LEVEL %d"%i if i<=player.state.level else "LOCKED",COLS[(i-1)%6],func():start(id),i<=player.state.level)
	button(Rect2(30,855,480,70),"HOME",WOOD,func():nav("home"))

func buy(k: String,price: int,hours: int=0):
	if k == "word":
		buy_word(false)
		return
	if k == "infinite":
		player.buy_infinite(hours,player.now())
	elif k == "lives":
		if player.state.lives < 5 and player.spend(price):
			player.state.lives=5
			player.state.next_life=0
	elif player.spend(price):
		player.state[k]+=1
	player.save()
	render()

func shop():
	header("SHOP")
	var items := [["Hint +1","hint",50,0],["Reserve +1","extra",300,0],["Magnet +1","magnet",150,0],["Clear reserve","clear",150,0],["Second chance","rescue",250,0],["Refill lives","lives",300,0],["Extra word","word",2500 if player.state.slots==2 else 5000,0],["Infinite 6h","infinite",5000,6],["Infinite 12h","infinite",9000,12],["Infinite 24h","infinite",16000,24]]
	for i in range(items.size()):
		var item: Array = items[i]
		var y := 108+i*71
		panel(Rect2(25,y,490,64),WOOD)
		art(item[1],Rect2(32,y+3,58,58))
		label(Rect2(92,y,240,64),item[0],20)
		button(Rect2(340,y+3,165,58),str(item[2]),COLS[i%6],func():buy(item[1],item[2],item[3]),player.state.coins>=item[2] and (item[1]!="word" or player.state.slots<4))
	button(Rect2(30,850,480,75),"HOME",WOOD,func():nav("home"))

func frame(i: int,r: Rect2):
	if i < round.active.size():
		var a: Dictionary = round.active[i]
		art("frame_"+str(i),r)
		label(Rect2(r.position+Vector2(23,1),Vector2(r.size.x-46,30)),a.word,23)
		var n: int = a.word.length()
		var cell := minf(40,(r.size.x-12)/n)
		var x := r.get_center().x-cell*n/2.0
		for j in range(n):
			var q := Rect2(x+j*cell+2,r.position.y+33,cell-4,35)
			art("tile",q)
			label(q,a.word.substr(j,1) if a.filled[j] else "_",22,DARK)
	elif i>=round.slots:
		var price := 2500 if round.slots==2 else 5000
		button(r,"+ WORD  "+str(price),WOOD,func():buy_word(true),i==round.slots and player.state.coins>=price and round.status=="playing" and not busy and not leave_confirm,20)
	else:
		panel(r,DARK)
		label(r,"COMPLETE",18,GOLD)

func show_leave():
	leave_confirm = true
	render()

func hide_leave():
	leave_confirm = false
	render()

func confirm_leave():
	leave_confirm = false
	end_attempt(false)

func game_screen():
	header("LEVEL "+str(level_id))
	label(Rect2(20,100,500,30),"WORDS %d / %d  •  RESERVE %d/%d" %[round.completed,round.data.words.size(),round.reserve.size(),round.capacity],19,GOLD)
	for i in range(4):
		frame(i,Rect2(22+(i%2)*250,136+(i/2)*78,245,73))
	if not busy and not leave_confirm and round.status=="playing":
		for b in round.data.bolts:
			if round.available(b.id) and anchors.has(b.id):
				var id: String=b.id
				var pos: Vector2=anchors[id]
				var text: String=b.letter+("•" if int(b.kind)==1 and not thawed.has(id) else "")
				var hit = button(Rect2(pos-Vector2(34,34),Vector2(68,68)),"",Color("#748c9a"),func():tap(id),true,30)
				hit.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
				hit.add_theme_stylebox_override("hover",StyleBoxEmpty.new())
				hit.add_theme_stylebox_override("pressed",StyleBoxEmpty.new())
				hit.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
				var metal := art("bolt",Rect2(0,0,68,68),hit)
				if hint_target == id:
					metal.modulate = Color(1.5,1.4,0.65)
				var face := Label.new()
				hit.add_child(face)
				face.size = Vector2(68,64)
				face.text = text
				face.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				face.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				face.add_theme_font_size_override("font_size",28)
				face.add_theme_color_override("font_color",DARK)
				face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel(Rect2(22,735,496,83),WOOD)
	var cell := minf(80,478.0/round.capacity)
	for i in range(round.capacity):
		var r := Rect2(30+i*cell,743,cell-5,66)
		panel(r,Color("#c83c38") if i==round.capacity-1 and round.reserve.size()>=round.capacity-1 else (GOLD if i<round.reserve.size() else DARK))
		label(r,round.reserve[i] if i<round.reserve.size() else "·",29,DARK if i<round.reserve.size() else CREAM)
	var play := round.status=="playing" and not busy and not leave_confirm
	for i in range(4):
		var k: String=["hint","extra","magnet","clear"][i]
		var boost = button(Rect2(20+i*125,831,120,58),"",COLS[i],func():use_booster(k),play and player.state[k]>0,16)
		art(k,Rect2(4,5,48,48),boost)
		var count := Label.new()
		boost.add_child(count)
		count.position = Vector2(57,12)
		count.text = "×"+str(int(player.state[k]))
		count.add_theme_font_size_override("font_size",22)
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button(Rect2(20,898,500,42),"LEAVE LEVEL",WOOD,show_leave,play,17)
	if leave_confirm and round.status=="playing":
		panel(Rect2(45,325,450,300),WOOD)
		label(Rect2(50,345,440,90),"Leave? One life may be lost.",22)
		button(Rect2(75,435,390,65),"KEEP PLAYING",COLS[2],hide_leave)
		button(Rect2(75,510,390,65),"LEAVE",COLS[3],confirm_leave)
	if round.status=="won":
		panel(Rect2(45,325,450,310),WOOD)
		label(Rect2(45,340,450,70),"LEVEL COMPLETE!",32,GOLD)
		label(Rect2(45,415,450,48),"+"+str(int(round.data.reward))+" COINS" if credited else "REPLAY COMPLETE",24)
		button(Rect2(75,475,390,65),"NEXT LEVEL" if level_id<10 else "HOME",COLS[2],func():start(level_id+1) if level_id<10 and level_id+1<=player.state.level else end_attempt(false))
		button(Rect2(75,550,390,60),"HOME",COLS[0],func():end_attempt(false))
	elif round.status=="lost":
		panel(Rect2(45,290,450,400),WOOD)
		label(Rect2(45,310,450,65),"RESERVE FULL!",34,GOLD)
		button(Rect2(75,400,390,65),"SECOND CHANCE" if player.state.rescue>0 else "RESCUE 250 COINS",COLS[3],rescue,player.state.rescue>0 or player.state.coins>=250)
		button(Rect2(75,480,390,65),"TRY AGAIN",COLS[2],func():end_attempt(true))
		button(Rect2(75,560,390,65),"HOME",COLS[0],func():end_attempt(false))

func render():
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	timer_label = null
	queue_redraw()
	if screen!="game" and screen!="home":
		panel(Rect2(12,100,516,842),DARK)
	match screen:
		"home":home()
		"levels":levels()
		"shop":shop()
		"game":game_screen()
		"ranking":
			header("LEADERBOARD")
			label(Rect2(30,350,480,80),"ONLINE SERVICE NOT CONNECTED",20)
			button(Rect2(30,850,480,70),"HOME",WOOD,func():nav("home"))
		"settings":
			header("SETTINGS")
			label(Rect2(30,300,480,80),"Version "+str(ProjectSettings.get_setting("application/config/version")),25)
			button(Rect2(30,850,480,70),"HOME",WOOD,func():nav("home"))
	if notice!="":
		label(Rect2(25,705,490,30),notice,18,GOLD)

func _draw():
	draw_texture_rect(WORKSHOP,Rect2(0,0,540,960),false)
	if screen=="game":
		draw_texture_rect(BOARD_ART,Rect2(15,296,510,435),false)
