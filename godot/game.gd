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
var world3d: BoltWorld3D
var viewport3d: SubViewport
var anchors: Dictionary = {}
var hit_targets: Dictionary = {}
var thawed: Dictionary = {}
var journal: Array = []
var start_slots := 2
var protected_start := false
var credited := false
var level_id := 1
var shown_wave := -1
var busy := false
var notice := ""
var timer_label: MeshInstance3D
var clock_acc := 0.0
var hint_target := ""
var leave_confirm := false
var more_boosters := false
var hammer_mode := false
var undo_state: Dictionary = {}
var shop_page := 0

func _ready():
	player.load_save()
	viewport3d=SubViewport.new()
	viewport3d.size=Vector2i(540,960)
	viewport3d.own_world_3d=true
	viewport3d.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(viewport3d)
	world3d=BoltWorld3D.new()
	viewport3d.add_child(world3d)
	world3d.setup()
	var display:=TextureRect.new()
	display.texture=viewport3d.get_texture()
	display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	display.size=Vector2(540,960)
	display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(display)
	ui = Control.new()
	add_child(ui)
	ui.size = Vector2(540,960)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	restore_session()
	render()

func _process(delta):
	if screen=="game" and is_instance_valid(world3d):
		for id in world3d.screw_by_id:
			anchors[id]=world3d.pixel(id)
			if hit_targets.has(id) and is_instance_valid(hit_targets[id]):
				hit_targets[id].position=anchors[id]-Vector2(25,25)
	clock_acc += delta
	if clock_acc >= 1.0:
		clock_acc = 0
		player.refresh(player.now())
		if is_instance_valid(timer_label):
			world3d.set_ui_text(timer_label,life_text())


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
	if state.is_empty() or int(state.get("revision",0)) != 3:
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
	undo_state=state.get("undo",{}).duplicate(true)
	spawn_board(state.get("poses",{}))

func save_game():
	if round != null and screen == "game" and round.status != "won":
		player.state.session = {"revision":3,"id":level_id,"slots":start_slots,"moves":journal,"thawed":thawed,"protection":protected_start,"undo":undo_state,"poses":world3d.capture_poses()}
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
	more_boosters = false
	hammer_mode = false
	undo_state.clear()
	hint_target = ""
	busy = false
	notice = ""
	screen = "game"
	spawn_board()
	save_game()
	render()

func discard_board():
	world3d.clear_board()
	anchors.clear()
	shown_wave=-1

func spawn_board(poses: Dictionary={}):
	discard_board()
	shown_wave=round.wave()
	world3d.make_board(round,level_id,COLS,thawed,poses)
	for id in world3d.screw_by_id:
		anchors[id]=world3d.pixel(id)

func tap(id: String, magnet := false):
	if hammer_mode and not magnet:
		use_hammer(id)
		return
	if busy or round.status != "playing":
		return
	if not magnet and not round.available(id):
		return
	if not magnet and int(round.by_id[id].kind)==1 and not thawed.has(id):
		thawed[id] = true
		world3d.thaw(id)
		save_game()
		render()
		return
	var before:=snapshot_undo()
	if not (round.magnet(id) if magnet else round.tap(id)):
		return
	undo_state=before
	journal.append("@magnet:"+id if magnet else id)
	hint_target = ""
	animate_letter(id)
	if magnet:
		player.state.magnet -= 1
	world3d.release(id)
	anchors.erase(id)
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
	if kind=="undo":
		use_undo()
		return
	if busy or round.status != "playing":
		return
	match kind:
		"hint":
			if player.state.hint<=0:return
			var path:=round.continuation()
			if path.is_empty():
				notice="No verified hint found"
				render()
				return
			player.state.hint-=1
			hint_target=path[0]
			notice="Highlighted move"
			save_game()
			render()
			return
		"shuffle":
			if player.state.shuffle<=0:return
			var plan:=round.shuffle_plan()
			if plan.is_empty():
				notice="No safe shuffle found"
				render()
				return
			var poses:=world3d.capture_poses()
			var before:=snapshot_undo()
			if not round.apply_shuffle(plan):return
			undo_state=before
			journal.append("@shuffle:"+JSON.stringify(plan))
			player.state.shuffle-=1
			hint_target=""
			spawn_board(poses)
		"hammer":
			if player.state.hammer<=0:return
			hammer_mode=true
			more_boosters=false
			notice="Tap a plate screw to use hammer"
			render()
			return
		"extra":
			if player.state.extra > 0 and round.expand_reserve():
				player.state.extra -= 1
				undo_state.clear()
				journal.append("@slot")
		"clear":
			if player.state.clear > 0 and round.clear_reserve():
				player.state.clear -= 1
				undo_state.clear()
				journal.append("@clear")
		"magnet":
			if player.state.magnet <= 0: return
			for b in round.data.bolts:
				if not round.removed.has(b.id) and int(b.wave)==round.wave() and round.needed(b.letter):
					tap(b.id,true)
					return
	after_action()

func snapshot_undo() -> Dictionary:
	return {"length":journal.size(),"thawed":thawed.duplicate(),"poses":world3d.capture_poses()}

func use_undo():
	if busy or round==null or round.status=="won" or player.state.undo<=0 or undo_state.is_empty():return
	var length:=int(undo_state.get("length",-1))
	if length<0 or length!=journal.size()-1:return
	var restored:=BoltRound.new(load_level(level_id),start_slots)
	for i in range(length):
		if not restored.apply(journal[i]):return
	if restored.status!="playing":return
	var poses: Dictionary=undo_state.get("poses",{}).duplicate(true)
	thawed=undo_state.get("thawed",{}).duplicate()
	journal.resize(length)
	round=restored
	player.state.undo-=1
	undo_state.clear()
	hint_target=""
	hammer_mode=false
	more_boosters=false
	notice="Move restored"
	spawn_board(poses)
	save_game()
	render()

func use_hammer(id: String):
	if not hammer_mode or busy or not round.available(id) or player.state.hammer<=0:return
	var plate:=int(round.by_id[id].plate)
	if not round.safe_hammer(plate):
		notice="Choose another plate"
		render()
		return
	var before:=snapshot_undo()
	var ids: Array=[]
	for b in round.data.bolts:
		if int(b.plate)==plate and round.available(b.id):ids.append(b.id)
	if not round.hammer(plate):return
	undo_state=before
	journal.append("@hammer:"+str(plate))
	player.state.hammer-=1
	hammer_mode=false
	hint_target=""
	notice=""
	for bolt_id in ids:
		world3d.release(bolt_id)
		anchors.erase(bolt_id)
	after_action()

func buy_word(in_game: bool):
	var count := int(player.state.slots)
	if count >= 4 or not player.spend(2500 if count==2 else 5000):
		return
	player.state.slots += 1
	if in_game and round.expand_words():
		undo_state.clear()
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
		undo_state.clear()
		journal.append("@rescue")
		after_action()

func nav(to: String):
	screen = to
	notice = ""
	render()

func panel(r: Rect2,c: Color,radius: int = 15):
	return world3d.ui_surface(r,c,float(radius))

func label(r: Rect2,text: String,fs: int=24,c: Color=CREAM) -> MeshInstance3D:
	return world3d.ui_text(r,text,fs,c)

# Controls are invisible touch targets. All visible controls live in the 3D scene.
func touch_target(r: Rect2, callback: Callable, enabled: bool=true) -> Button:
	var b:=Button.new()
	ui.add_child(b)
	b.position=r.position
	b.size=r.size
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for key in ["normal","hover","pressed","disabled","focus"]:
		b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	b.disabled=not enabled
	b.pressed.connect(callback)
	return b

func button(r: Rect2,text: String,c: Color,callback: Callable,enabled: bool=true,fs: int=22):
	var b:=touch_target(r,callback,enabled)
	var face:=world3d.ui_surface(r,c if enabled else DARK,17,0.10)
	if text!="":world3d.ui_text(r,text,fs,CREAM if enabled else Color("#b4a69a"),0.40)
	b.button_down.connect(func():
		if is_instance_valid(face):face.position.z-=0.055)
	b.button_up.connect(func():
		if is_instance_valid(face):face.position.z+=0.055)
	return b

func icon_button(r: Rect2, title: String, key: String, c: Color, callback: Callable):
	var b=button(r,"",c,callback)
	world3d.ui_icon(key,Rect2(r.position+Vector2(8,6),Vector2(68,68)),0.43)
	world3d.ui_text(Rect2(r.position+Vector2(78,0),Vector2(r.size.x-85,r.size.y)),title,19,CREAM,0.40)
	return b

func animate_letter(id: String):
	var target:=Vector2(270,180) if not round.reserve.has(round.by_id[id].letter) else Vector2(270,775)
	world3d.fly_letter(id,round.by_id[id].letter,target)

func header(title: String):
	panel(Rect2(14,12,512,82),WOOD)
	label(Rect2(20,14,500,42),title,32,GOLD)
	timer_label = label(Rect2(25,56,238,32),life_text(),20)
	label(Rect2(273,56,240,32),"COINS %d" % int(player.state.coins),21,GOLD)

func home():
	header("WORKSHOP")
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

func select_shop(index: int):
	shop_page=index
	render()

func shop():
	header("SHOP")
	for i in range(3):
		var page: int=i
		button(Rect2(20+i*168,104,160,48),["BOOSTERS","LIVES","UPGRADES"][i],COLS[2] if i==shop_page else WOOD,func():select_shop(page),true,17)
	var items: Array=[]
	match shop_page:
		0:items=[["Hint","hint",50,0],["Undo","undo",75,0],["Shuffle","shuffle",120,0],["Magnet","magnet",150,0],["Clear reserve","clear",150,0],["Hammer","hammer",200,0],["Extra slot","extra",300,0],["Second chance","rescue",250,0]]
		1:items=[["Refill lives","lives",300,0],["Infinite 6h","infinite",5000,6],["Infinite 12h","infinite",9000,12],["Infinite 24h","infinite",16000,24]]
		2:items=[["Extra word "+str(int(player.state.slots)+1),"word",2500 if player.state.slots==2 else 5000,0]]
	for i in range(items.size()):
		var item: Array=items[i]
		var key: String=item[1]
		var y:=164+i*78
		panel(Rect2(25,y,490,70),WOOD)
		world3d.ui_icon(key,Rect2(30,y+5,60,60))
		var title: String=item[0]
		if shop_page==0:title+="  ×"+str(int(player.state[key]))
		label(Rect2(92,y,240,70),title,20)
		var enabled: bool=player.state.coins>=item[2] and (key!="word" or player.state.slots<4) and (key!="lives" or player.state.lives<5)
		button(Rect2(340,y+4,165,62),"OWNED" if key=="word" and player.state.slots>=4 else ("FULL" if key=="lives" and player.state.lives>=5 else str(item[2])),COLS[i%6],func():buy(item[1],item[2],item[3]),enabled,20)
	button(Rect2(30,850,480,75),"HOME",WOOD,func():nav("home"))

func frame(i: int,r: Rect2):
	if i < round.active.size():
		var a: Dictionary = round.active[i]
		panel(r,COLS[i],14)
		for x in [r.position.x+13,r.end.x-13]:
			world3d.cylinder(world3d.panel_nodes,0.062,0.045,BoltWorld3D.point(Vector2(x,r.position.y+13),world3d.hud_depth+0.24),GOLD,0.6)
		label(Rect2(r.position+Vector2(23,1),Vector2(r.size.x-46,30)),a.word,23)
		var n: int = a.word.length()
		var cell := minf(40,(r.size.x-12)/n)
		var x := r.get_center().x-cell*n/2.0
		for j in range(n):
			var q := Rect2(x+j*cell+2,r.position.y+33,cell-4,35)
			world3d.ui_surface(q,CREAM if a.filled[j] else Color("#c5a67a"),5,0.20)
			world3d.ui_text(q,a.word.substr(j,1) if a.filled[j] else "_",22,DARK,0.49)
	elif i>=round.slots:
		var price := 2500 if round.slots==2 else 5000
		button(r,"+ WORD  "+str(price),WOOD,func():buy_word(true),i==round.slots and player.state.coins>=price and round.status=="playing" and not busy and not leave_confirm and not more_boosters,20)
	else:
		panel(r,DARK)
		label(r,"COMPLETE",18,GOLD)

func show_more():
	more_boosters=true
	render()

func hide_more():
	more_boosters=false
	render()

func choose_tool(key: String):
	more_boosters=false
	use_booster(key)
	if key=="undo" and undo_state.is_empty():render()

func cancel_hammer():
	hammer_mode=false
	notice=""
	render()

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
	if not busy and not leave_confirm and not more_boosters and round.status=="playing":
		for b in round.data.bolts:
			if round.available(b.id) and anchors.has(b.id):
				var id: String=b.id
				var pos: Vector2=anchors[id]
				var hit:=touch_target(Rect2(pos-Vector2(25,25),Vector2(50,50)),func():tap(id))
				hit_targets[id]=hit
	world3d.mark_hint(hint_target if round.status=="playing" else "")

	panel(Rect2(22,735,496,83),WOOD)
	var cell := minf(80,478.0/round.capacity)
	for i in range(round.capacity):
		var r := Rect2(30+i*cell,743,cell-5,66)
		world3d.ui_surface(r,Color("#c83c38") if i==round.capacity-1 and round.reserve.size()>=round.capacity-1 else (GOLD if i<round.reserve.size() else DARK),12,0.20)
		world3d.ui_text(r,round.reserve[i] if i<round.reserve.size() else "·",29,DARK if i<round.reserve.size() else CREAM,0.49)
	var play := round.status=="playing" and not busy and not leave_confirm and not more_boosters
	for i in range(4):
		var k: String=["hint","extra","magnet","clear"][i]
		button(Rect2(20+i*125,831,120,58),"",COLS[i],func():use_booster(k),play and player.state[k]>0,16)
		world3d.ui_icon(k,Rect2(24+i*125,836,48,48),0.43)
		world3d.ui_text(Rect2(75+i*125,831,60,58),"×"+str(int(player.state[k])),22,CREAM,0.40)

	button(Rect2(20,898,235,42),"MORE TOOLS",WOOD,show_more,play,17)
	button(Rect2(265,898,255,42),"CANCEL HAMMER" if hammer_mode else "LEAVE LEVEL",WOOD,cancel_hammer if hammer_mode else show_leave,play,17)
	if more_boosters and round.status=="playing":
		world3d.hud_depth=4.4
		panel(Rect2(45,318,450,350),WOOD)
		label(Rect2(45,325,450,52),"WORKSHOP TOOLS",27,GOLD)
		for i in range(3):
			var key: String=["undo","shuffle","hammer"][i]
			button(Rect2(72,385+i*64,396,56),key.to_upper()+"  ×"+str(int(player.state[key])),COLS[i],func():choose_tool(key),player.state[key]>0 and (key!="undo" or not undo_state.is_empty()),20)
		button(Rect2(72,589,396,55),"BACK",WOOD,hide_more)
	if leave_confirm and round.status=="playing":
		world3d.hud_depth=4.4
		panel(Rect2(45,325,450,300),WOOD)
		label(Rect2(50,345,440,90),"Leave? One life may be lost.",22)
		button(Rect2(75,435,390,65),"KEEP PLAYING",COLS[2],hide_leave)
		button(Rect2(75,510,390,65),"LEAVE",COLS[3],confirm_leave)
	if round.status=="won":
		world3d.hud_depth=4.4
		panel(Rect2(45,325,450,310),WOOD)
		label(Rect2(45,340,450,70),"LEVEL COMPLETE!",32,GOLD)
		label(Rect2(45,415,450,48),"+"+str(int(round.data.reward))+" COINS" if credited else "REPLAY COMPLETE",24)
		button(Rect2(75,475,390,65),"NEXT LEVEL" if level_id<10 else "HOME",COLS[2],func():start(level_id+1) if level_id<10 and level_id+1<=player.state.level else end_attempt(false))
		button(Rect2(75,550,390,60),"HOME",COLS[0],func():end_attempt(false))
	elif round.status=="lost":
		world3d.hud_depth=4.4
		panel(Rect2(45,290,450,400),WOOD)
		label(Rect2(45,310,450,65),"RESERVE FULL!",34,GOLD)
		button(Rect2(75,400,390,65),"SECOND CHANCE" if player.state.rescue>0 else "RESCUE 250 COINS",COLS[3],rescue,player.state.rescue>0 or player.state.coins>=250)
		button(Rect2(75,480,390,65),"TRY AGAIN",COLS[2],func():end_attempt(true))
		button(Rect2(75,560,390,54),"UNDO" if player.state.undo>0 and not undo_state.is_empty() else "HOME",COLS[0],use_undo if player.state.undo>0 and not undo_state.is_empty() else func():end_attempt(false))

func render():
	hit_targets.clear()
	world3d.show_screen(screen,COLS)
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	timer_label = null
	queue_redraw()
	if screen!="game" and screen!="home":
		world3d.ui_surface(Rect2(12,100,516,842),DARK,24,-0.35)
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

