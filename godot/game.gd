extends Node2D
const COLS = [Color("#238bc9"),Color("#9155c5"),Color("#51a936"),Color("#e49125"),Color("#d84f87"),Color("#7bb53a")]
const GOLD = Color("#ffcc65")
const CREAM = Color("#fff0cf")
const WOOD = Color("#8b5129")
const DARK = Color("#443021")
var player := BoltPlayer.new()
var round: BoltRound
var screen := "home"
var ui: Control
var world3d: BoltWorld3D
var viewport3d: SubViewport
var display_rect: TextureRect
var display_size:=Vector2i(540,960)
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
var hybrid_ui: Control
var hybrid_timer: Label
var hybrid_atlas: Texture2D
var full_menu_atlas: Texture2D
var nav_panel_atlas: Texture2D
const FULL_MENU_PATH="res://art/hybrid/approved_full_051.webp"
const FULL_MENU_REGIONS={
	"background":Rect2i(0,0,540,960),
	"logo":Rect2i(544,0,480,112),
	"puzzle":Rect2i(544,112,480,228),
	"boosters":Rect2i(544,344,480,181)
}
var lower_menu_atlas: Texture2D
var lower_daily_plain: Texture2D
const LOWER_MENU_PATH="res://art/hybrid/approved_lower_050.webp"
const LOWER_MENU_REGIONS={
	"wood":Rect2i(0,0,540,650),
	"boosters_blank":Rect2i(0,654,711,234),
	"tile_levels":Rect2i(715,654,180,180),
	"tile_shop":Rect2i(0,892,180,180),
	"tile_daily":Rect2i(184,892,180,180),
	"tile_settings":Rect2i(368,892,180,180),
	"booster_card":Rect2i(552,892,213,159),
	"progress":Rect2i(0,1076,765,149),
	"play":Rect2i(0,1229,429,143),
	"chapter":Rect2i(433,1229,131,137),
	"chest":Rect2i(568,1229,137,119),
	"levels":Rect2i(709,1229,102,111),
	"shop":Rect2i(815,1229,113,111),
	"settings":Rect2i(0,1376,109,111),
	"daily":Rect2i(113,1376,114,110),
	"magnet":Rect2i(231,1376,103,98),
	"hammer":Rect2i(338,1376,88,98),
	"shuffle":Rect2i(430,1376,97,98),
	"play_arrow":Rect2i(531,1376,63,74),
	"nav":Rect2i(598,1376,249,54),
	"badge":Rect2i(851,1376,39,39),
	"star_gold":Rect2i(894,1376,39,38),
	"star_silver":Rect2i(937,1376,39,37),
	"track":Rect2i(0,1491,435,36),
	"fill":Rect2i(439,1491,330,24)
}
var approved_menu_atlas: Texture2D
var approved_daily_plain: Texture2D
var blender_controls: Texture2D
var blender_hero: Texture2D
var blender_workshop: Texture2D
const BLENDER_HERO_PATH="res://art/hybrid/home_blender_hero.webp"
const BLENDER_WORKSHOP_PATH="res://art/hybrid/home_workshop_clean.webp"
const BLENDER_CONTROLS_PATH="res://art/hybrid/home_controls.webp"
const BLENDER_CONTROL_REGIONS={"play":Rect2(0,0,324,100),"coin":Rect2(328,0,72,72)}
const HYBRID_ATLAS_PATH="res://art/hybrid/home_atlas.webp"
const APPROVED_MENU_PATH="res://art/hybrid/approved_menu.webp"
const APPROVED_MENU_REGIONS={
	"background":Rect2i(0,0,270,260),"boosters":Rect2i(0,263,452,119),"levels":Rect2i(455,263,120,103),"shop":Rect2i(0,385,120,103),"daily":Rect2i(123,385,120,103),"settings":Rect2i(246,385,120,103),"play":Rect2i(0,491,285,96),"progress":Rect2i(0,590,509,94),"magnet":Rect2i(0,687,134,85),"hammer":Rect2i(137,687,134,85),"shuffle":Rect2i(274,687,134,85),"counter_l":Rect2i(411,687,159,41),"counter_r":Rect2i(0,775,156,41),"ranking":Rect2i(159,775,162,32),"stats":Rect2i(324,775,162,32),"profile":Rect2i(0,819,162,32),"booster_title":Rect2i(165,819,178,24),"badge":Rect2i(346,819,21,21),"track":Rect2i(0,854,288,19),"fill":Rect2i(291,854,56,13)
}
const HYBRID_REGIONS={
	"hero":Rect2(0,0,940,770),"play":Rect2(0,776,500,160),
	"levels":Rect2(506,776,198,186),"shop":Rect2(710,776,200,186),
	"daily":Rect2(0,968,202,186),"settings":Rect2(208,968,200,186),
	"magnet":Rect2(414,968,140,106),"hammer":Rect2(560,968,142,106),
	"shuffle":Rect2(708,968,146,106),"chest":Rect2(414,1080,166,144),
	"coin":Rect2(586,1080,84,82),"progress_art":Rect2(676,1080,198,182),
	"backdrop":Rect2(0,1268,540,520)
}
var clock_acc := 0.0
var hint_target := ""
var leave_confirm := false
var more_boosters := false
var game_settings_open:=false
var game_store_open:=false
var physical_access_clock:=0.0
var hammer_mode := false
var undo_state: Dictionary = {}
var shop_page := 0
var account: BoltAccount
var account_busy := false
var online_message := ""
var cloud_revision := -1
var cloud_snapshot: Dictionary = {}
var cloud_pending := ""
var ranking_rows: Array = []
var ranking_page := 0
var ranking_loaded := false
var verified_level := 0
var own_rank := 0
var edit_name := false
var name_draft := ""
var name_error := ""
var keyboard_uk := false
var audio: BoltAudio
var daily_date := -1
var ranked_attempt := false
var retry_variant := 0
var attempt_boosts := 0
var result_recorded := false
var stats_page := 0
var save_clock := 0.0
var play_clock := 0.0
var attempt_generation := 0

func _ready():
	player.load_save()
	account=BoltAccount.new()
	add_child(account)
	account.configure()
	audio=BoltAudio.new()
	add_child(audio)
	audio.setup()
	audio.configure(player.state.settings)
	viewport3d=SubViewport.new()
	viewport3d.size=Vector2i(540,960)
	viewport3d.own_world_3d=true
	viewport3d.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(viewport3d)
	world3d=BoltWorld3D.new()
	viewport3d.add_child(world3d)
	world3d.setup()
	# Render the art layer in the SAME SubViewport as the 3D world, so CI
	# previews capture the real composite that Android displays.
	hybrid_ui=Control.new()
	hybrid_ui.name="HybridHomeArt"
	viewport3d.add_child(hybrid_ui)
	hybrid_ui.size=Vector2(540,960)
	hybrid_ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hybrid_ui.hide()
	if ResourceLoader.exists(HYBRID_ATLAS_PATH):
		hybrid_atlas=load(HYBRID_ATLAS_PATH) as Texture2D
	load_approved_menu()
	if ResourceLoader.exists(BLENDER_CONTROLS_PATH):
		blender_controls=load(BLENDER_CONTROLS_PATH) as Texture2D
	if ResourceLoader.exists(BLENDER_HERO_PATH) and ResourceLoader.exists(BLENDER_WORKSHOP_PATH):
		blender_hero=load(BLENDER_HERO_PATH) as Texture2D
		blender_workshop=load(BLENDER_WORKSHOP_PATH) as Texture2D
	apply_settings()
	display_rect=TextureRect.new()
	display_rect.texture=viewport3d.get_texture()
	display_rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	display_rect.size=Vector2(540,960)
	display_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(display_rect)
	ui = Control.new()
	add_child(ui)
	ui.size = Vector2(540,960)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if OS.has_feature("mobile"):
		get_viewport().size_changed.connect(sync_display_size)
		sync_display_size(false)
	restore_session()
	render()
	if account.signed_in():call_deferred("restore_online_account")

# Expand the visible portrait canvas without stretching any playable piece.
func sync_display_size(redraw: bool=true):
	var visible:=get_viewport().get_visible_rect().size
	var target:=Vector2i(maxi(540,roundi(visible.x)),maxi(960,roundi(visible.y)))
	if target==display_size:return
	set_display_size(target,redraw)

func set_display_size(target: Vector2i,redraw: bool=true):
	display_size=Vector2i(maxi(540,target.x),maxi(960,target.y))
	viewport3d.size=display_size
	display_rect.size=Vector2(display_size)
	ui.size=Vector2(display_size)
	hybrid_ui.size=Vector2(display_size)
	world3d.configure_display(display_size)
	if redraw:render()

func layout_content():
	if screen=="home" and (approved_menu_atlas!=null or has_premium_home()):return
	var extra:=Vector2(display_size-Vector2i(540,960))
	if extra==Vector2.ZERO:return
	for child in ui.get_children():
		if child is Control:
			child.position+=world3d.layout_offset(screen,child.position.y+child.size.y*.5,bool(child.get_meta("layout_modal",false)))
	for child in hybrid_ui.get_children():
		if child is Control:
			if child.position.is_equal_approx(Vector2.ZERO) and child.size.is_equal_approx(Vector2(540,960)):
				child.size=Vector2(display_size)
			else:
				child.position+=world3d.layout_offset(screen,child.position.y+child.size.y*.5)
	world3d.layout_hud(screen)

func _process(delta):
	# Picking uses the current world-space projection only on a real input event.
	# anchors are membership/snapshot data, not an every-frame projection cache.
	# A hanging sheet can uncover a lower letter without a new input event.
	if screen=="game" and round!=null and is_instance_valid(world3d):
		world3d.keep_screw_letters_upright()
	physical_access_clock+=delta
	if physical_access_clock>=.12:
		physical_access_clock=0.0
		if screen=="game" and round!=null and round.status=="playing":
			world3d.refresh_specials(round,not ranked_attempt)
	if screen=="game" and round!=null and round.status=="playing" and not leave_confirm and not more_boosters and not game_settings_open and not game_store_open:
		play_clock+=minf(delta,0.25)
		if play_clock>=1.0:
			player.state.play_seconds+=int(play_clock)
			play_clock-=int(play_clock)
	save_clock+=minf(delta,0.25)
	if save_clock>=20.0:
		save_clock=0.0
		save_game()
	clock_acc += delta
	if clock_acc >= 1.0:
		clock_acc = 0
		player.refresh(player.now())
		if is_instance_valid(hybrid_timer) and hybrid_timer.text!=home_life_text():
			hybrid_timer.text=home_life_text()
			request_viewport_frame()
		if is_instance_valid(timer_label):
			var value:=life_text().trim_prefix("♥ ") if screen=="game" else life_text()
			if timer_label.mesh is TextMesh and timer_label.mesh.text!=value:
				world3d.set_ui_text(timer_label,value)
				request_viewport_frame()


func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(world3d) and is_instance_valid(audio):
			save_game()
			audio.music.stream_paused=true
			if is_instance_valid(world3d.board):
				world3d.board.process_mode=Node.PROCESS_MODE_DISABLED
			viewport3d.render_target_update_mode=SubViewport.UPDATE_DISABLED
	elif what==NOTIFICATION_APPLICATION_RESUMED:
		if is_instance_valid(audio):
			audio.configure(player.state.settings)
			if is_instance_valid(world3d.board):
				world3d.board.process_mode=Node.PROCESS_MODE_INHERIT
			request_viewport_frame()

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
	var raw=player.state.get("session",{})
	if not raw is Dictionary:
		player.state.session={}
		return
	var state: Dictionary=raw
	if state.is_empty():return
	if int(state.get("revision",0))!=3 or not state.get("moves") is Array or not state.get("thawed",{}) is Dictionary or not state.get("poses",{}) is Dictionary or not state.get("undo",{}) is Dictionary:
		player.state.session={}
		return
	if int(state.get("id",0)) not in range(1,11) or int(state.get("slots",0)) not in range(2,5) or state.moves.size()>512:
		player.state.session={}
		return
	daily_date=int(state.get("daily_date",-1))
	ranked_attempt=bool(state.get("ranked_attempt",false))
	attempt_boosts=int(state.get("attempt_boosts",0))
	if ranked_attempt and (daily_date>=0 or int(state.slots)!=2 or attempt_boosts!=0):
		player.state.session={}
		ranked_attempt=false
		return
	result_recorded=false
	retry_variant=int(state.get("retry_variant",0))
	if retry_variant<0 or retry_variant>=BoltVariants.COUNT or ((ranked_attempt or daily_date>=0) and retry_variant!=0):
		player.state.session={}
		return
	var data := BoltVariants.build(load_level(int(state.id)),retry_variant)
	if data.is_empty() or int(state.get("layout_revision",1))!=int(data.get("layout_revision",1)):
		player.state.session={}
		return
	var candidate := BoltRound.new(data,int(state.slots))
	for action in state.moves:
		if not action is String or (ranked_attempt and String(action).begins_with("@")) or not candidate.apply(action):
			player.state.session = {}
			return
	if not candidate.letter_balance_ok() or candidate.status == "won" or candidate.slots!=(2 if ranked_attempt else int(player.state.slots)):
		player.state.session = {}
		return
	attempt_generation+=1
	round = candidate
	level_id = int(state.id)
	start_slots = int(state.slots)
	journal = state.moves.duplicate()
	thawed = state.get("thawed",{}).duplicate()
	protected_start = state.get("protection",false)
	screen = "game"
	busy=false
	leave_confirm=false
	more_boosters=false
	game_settings_open=false
	game_store_open=false
	hammer_mode=false
	hint_target=""
	credited=false
	undo_state=state.get("undo",{}).duplicate(true)
	spawn_board(state.get("poses",{}))

func save_game():
	if round != null and screen == "game" and round.status != "won":
		player.state.session = {"revision":3,"layout_revision":int(round.data.get("layout_revision",1)),"id":level_id,"slots":start_slots,"moves":journal.duplicate(),"thawed":thawed.duplicate(),"protection":protected_start,"undo":undo_state.duplicate(true),"poses":world3d.capture_poses(),"daily_date":daily_date,"ranked_attempt":ranked_attempt,"attempt_boosts":attempt_boosts,"retry_variant":retry_variant}
	else:
		player.state.session = {}
	player.save()

func start(id: int, challenge_day: int=-1, ranked: bool=false):
	# No silent restart or replacement of an unfinished attempt.
	if screen=="game" and round!=null and (busy or round.status!="won" or not result_recorded):return
	if id<1 or id>10 or (ranked and challenge_day>=0):return
	if challenge_day<0 and id>int(player.state.level):return
	if challenge_day>=0 and (challenge_day<=int(player.state.daily_won_day) or challenge_day>player.day(player.now()) or id!=player.daily_level(challenge_day)):return
	player.refresh(player.now())
	if player.state.lives <= 0 and not player.infinite(player.now()):
		screen = "shop"
		notice = "No lives. Wait or refill."
		render()
		return
	retry_variant=0 if ranked or challenge_day>=0 else player.level_variant(id)
	var data := BoltVariants.build(load_level(id),retry_variant)
	if data.is_empty():
		return
	attempt_generation+=1
	daily_date=challenge_day
	ranked_attempt=ranked
	attempt_boosts=0
	result_recorded=false
	level_id = id
	start_slots = 2 if ranked_attempt else int(player.state.slots)
	round = BoltRound.new(data,start_slots)
	journal.clear()
	thawed.clear()
	protected_start = player.infinite(player.now())
	credited = false
	leave_confirm = false
	more_boosters = false
	game_settings_open=false
	game_store_open=false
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
	world3d.make_board(round,level_id if daily_date<0 else 1+posmod(daily_date+level_id*2,5),COLS,thawed,poses)
	world3d.refresh_specials(round,not ranked_attempt)
	for id in world3d.screw_by_id:
		anchors[id]=world3d.pixel(id)

func tap(id: String, magnet := false):
	if round==null or screen!="game" or busy or leave_confirm or more_boosters or game_settings_open or game_store_open:return
	if magnet and (ranked_attempt or player.state.magnet<=0):return
	if hammer_mode and not magnet:
		use_hammer(id)
		return
	if busy or round.status != "playing":
		return
	if not magnet and not world3d.can_pick(id,round,not ranked_attempt):
		return
	var swing_move: bool=not magnet and not round.available(id)
	if not magnet and int(round.by_id[id].get("kind",BoltRound.NORMAL))==BoltRound.ICE and not thawed.has(id):
		thawed[id] = true
		world3d.thaw(id)
		world3d.refresh_specials(round,not ranked_attempt)
		audio.effect("ice")
		audio.haptic()
		save_game()
		render()
		return
	var completed_before:=round.completed
	var frames_before: Array=round.active.duplicate(true)
	var reserve_before: Array=round.reserve.duplicate()
	var before:=snapshot_undo()
	var collected: bool=round.magnet(id) if magnet else (round.tap_swing(id) if swing_move else round.tap(id))
	if not collected:return
	undo_state=before
	journal.append("@magnet:"+id if magnet else ("@swing:"+id if swing_move else id))
	hint_target = ""
	notice=""
	animate_letter(id,frames_before,reserve_before)
	if magnet:
		player.state.magnet -= 1
		boost_used()
	audio.effect("word" if round.completed>completed_before else ("metal" if int(round.by_id[id].plate)%2==0 else "wood"))
	audio.haptic(round.reserve.size()>=round.capacity-1)
	world3d.release(id)
	anchors.erase(id)
	after_action()

func after_action():
	if round==null or screen!="game":return
	var generation:=attempt_generation
	world3d.refresh_specials(round,not ranked_attempt)
	if round.status == "won" and not result_recorded:
		credited=player.daily_win(daily_date) if daily_date>=0 else player.win(level_id,int(round.data.reward))
		if credited and daily_date<0 and not round.ever_reserved:player.grant_coins(25)
		player.record_result(true,round.completed,round.removed.size(),not round.ever_reserved,int(round.data.reward)>=150 and attempt_boosts==0)
		result_recorded=true
		world3d.celebration(Vector2(270,350),bool(player.state.settings.reduced))
		if daily_date<0 and retry_variant==0 and start_slots==2 and attempt_boosts==0 and round.slots==2:
			player.record_proof(level_id,journal)
		audio.effect("win")
	elif round.status=="lost":audio.effect("lose")
	if round.status == "playing" and round.wave() != shown_wave:
		busy = true
		save_game()
		render()
		await get_tree().create_timer(0.65).timeout
		if generation!=attempt_generation or screen!="game" or round==null:return
		spawn_board()
		busy = false
	save_game()
	render()

func end_attempt(retry: bool):
	if round==null or screen!="game" or busy:return
	attempt_generation+=1
	if round.status != "won" and not result_recorded:
		player.lose(player.now(),protected_start)
		player.record_result(false,round.completed,round.removed.size(),false,false)
		if daily_date<0 and not ranked_attempt:player.advance_variant(level_id,retry_variant)
		result_recorded=true
	player.state.session = {}
	player.save()
	discard_board()
	round = null
	screen = "home"
	if retry:
		start(level_id,daily_date,ranked_attempt)
	else:
		ranked_attempt=false
		render()

func use_booster(kind: String):
	if ranked_attempt:return
	if kind=="undo":
		use_undo()
		return
	if busy or round==null or screen!="game" or round.status != "playing" or leave_confirm:
		return
	match kind:
		"hint":
			if player.state.hint<=0 or (hint_target!="" and round.available(hint_target)):return
			var path:=round.continuation()
			if path.is_empty() or not world3d.physically_accessible(String(path[0])):
				notice="No verified hint found"
				render()
				return
			player.state.hint-=1
			boost_used()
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
			boost_used()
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
				player.state.extra-=1
				boost_used()
				undo_state.clear()
				journal.append("@slot")
		"clear":
			if player.state.clear > 0 and round.clear_reserve():
				player.state.clear-=1
				boost_used()
				undo_state.clear()
				journal.append("@clear")
		"magnet":
			if player.state.magnet <= 0: return
			for b in round.data.bolts:
				if not round.removed.has(b.id) and int(b.wave)==round.wave() and round.helps(b.id) and round.safe_magnet(b.id):
					tap(b.id,true)
					return
	after_action()

func boost_used():
	attempt_boosts+=1
	player.state.boosters_used+=1
	audio.effect("booster")

func snapshot_undo() -> Dictionary:
	return {"length":journal.size(),"thawed":thawed.duplicate(),"poses":world3d.capture_poses()}

func use_undo():
	if ranked_attempt:return
	if screen!="game" or busy or round==null or round.status=="won" or player.state.undo<=0 or undo_state.is_empty():return
	var length:=int(undo_state.get("length",-1))
	if length<0 or length!=journal.size()-1:return
	var initial:=BoltVariants.build(load_level(level_id),retry_variant)
	if initial.is_empty():return
	var restored:=BoltRound.new(initial,start_slots)
	for i in range(length):
		if not restored.apply(journal[i]):return
	if restored.status!="playing":return
	var poses: Dictionary=undo_state.get("poses",{}).duplicate(true)
	thawed=undo_state.get("thawed",{}).duplicate()
	journal.resize(length)
	round=restored
	player.state.undo-=1
	boost_used()
	undo_state.clear()
	hint_target=""
	hammer_mode=false
	more_boosters=false
	notice="Move restored"
	spawn_board(poses)
	save_game()
	render()

func use_hammer(id: String):
	if ranked_attempt:return
	if screen!="game" or round==null or leave_confirm or more_boosters or not hammer_mode or busy or not round.available(id) or player.state.hammer<=0:return
	if not world3d.physically_accessible(id):return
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
	boost_used()
	hammer_mode=false
	hint_target=""
	notice=""
	for bolt_id in ids:
		world3d.release(bolt_id)
		anchors.erase(bolt_id)
	after_action()

func buy_word(in_game: bool):
	if in_game and ranked_attempt:return
	var count:=int(player.state.slots)
	var price:=player.word_price()
	if count>=4 or count<2 or int(player.state.coins)<price:return
	if in_game:
		if round==null or screen!="game" or busy or leave_confirm or more_boosters or round.status!="playing" or round.slots!=count:return
		if not round.expand_words():return
	elif screen!="shop":return
	if not player.purchase_word():return
	if in_game:
		boost_used()
		undo_state.clear()
		journal.append("@word")
		after_action()
	else:
		player.save()
		render()

func rescue():
	if ranked_attempt:return
	if busy or round==null or screen!="game" or round.status!="lost":return
	var use_item: bool=player.state.rescue>0
	if not use_item and player.state.coins<250:return
	if not round.rescue():return
	if use_item:player.state.rescue-=1
	else:player.spend(250)
	boost_used()
	undo_state.clear()
	journal.append("@rescue")
	after_action()

func nav(to: String):
	if screen=="game" and round!=null and to!="game":
		if round.status=="won":end_attempt(false)
		elif busy:return
		else:
			if round.status=="lost":end_attempt(false)
			else:
				show_leave()
				return
	edit_name=false
	name_error=""
	screen = to
	notice = ""
	render()

func loc(value: String) -> String:
	return BoltLocale.ui(value,String(player.state.settings.get("language","en")))

func panel(r: Rect2,c: Color,radius: int = 15):
	return world3d.ui_surface(r,c,float(radius))

# Shallow, dark-rimmed wells are distinct from raised navigation buttons.
func socket(r: Rect2, filled: bool, danger: bool=false):
	if screen=="game":
		var tint:=Color("#9a3020") if danger else (Color("#ffd77f") if filled else Color("#4b2618"))
		world3d.workshop_hud(r,tint,minf(r.size.x,r.size.y)*0.25,0.20,2 if filled and not danger else 1)
		return
	var root:=Node3D.new()
	world3d.panel_nodes.add_child(root)
	root.position=BoltWorld3D.point(r.get_center(),world3d.hud_depth+0.20)
	var width:=r.size.x
	var height:=r.size.y
	var radius:=minf(width,height)*0.26
	var rim_color:=Color("#bd7c38") if danger else Color("#e5bc74")
	var rim:=world3d.mesh(root,world3d.rounded_mesh(width,height,radius,0.09),rim_color,Vector3.ZERO)
	world3d.polish(rim,rim_color,0.24,0.65)
	var inner_color:=Color("#a9382c") if danger else (Color("#fff2cf") if filled else Color("#66472f"))
	var well:=world3d.mesh(root,world3d.rounded_mesh(width-5,height-5,maxf(1.0,radius-2.5),0.065),inner_color,Vector3(0,0,0.055))
	world3d.polish(well,inner_color,0.12 if filled else 0.0,0.0)
	if filled:
		var tile:=world3d.mesh(root,world3d.rounded_mesh(width-5,height-5,maxf(1.0,radius-2.5),0.06),inner_color,Vector3(0,0,0.103))
		tile.material_override=world3d.flat_material(inner_color,true)

# A common machined plaque for the in-game modal family.
func dialog_shell(r: Rect2, accent: Color):
	panel(r,Color("#68442e"),24)
	world3d.ui_surface(Rect2(r.position+Vector2(12,12),Vector2(r.size.x-24,54)),accent,17,0.025)

func label(r: Rect2,text: String,fs: int=24,c: Color=CREAM) -> MeshInstance3D:
	return world3d.ui_text(r,loc(text),fs,c)

# Controls are invisible touch targets. All visible controls live in the 3D scene.
func touch_target(r: Rect2, callback: Callable, enabled: bool=true) -> Button:
	var b:=Button.new()
	ui.add_child(b)
	b.position=r.position
	b.size=r.size
	b.set_meta("layout_modal",world3d.hud_depth>=4.2)
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	for key in ["normal","hover","pressed","disabled","focus"]:
		b.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	b.disabled=not enabled
	b.pressed.connect(callback)
	return b

func button(r: Rect2,text: String,c: Color,callback: Callable,enabled: bool=true,fs: int=22):
	var b:=touch_target(r,callback,enabled)
	var face:=world3d.ui_button_face(r,c if enabled else DARK,0.10)
	var title_mesh: MeshInstance3D
	if text!="":title_mesh=world3d.ui_text(r,loc(text),fs,CREAM if enabled else Color("#b4a69a"),0.40)
	var resting:=face.position
	var title_rest:=title_mesh.position if is_instance_valid(title_mesh) else Vector3.ZERO
	b.button_down.connect(func():
		audio.effect("tap")
		if is_instance_valid(face):
			face.position=resting+world3d.hud_shift(screen,resting)-Vector3(0,0.025,0.060)
		if is_instance_valid(title_mesh):
			title_mesh.position=title_rest+world3d.hud_shift(screen,title_rest)-Vector3(0,0.025,0.060)
		request_viewport_frame())
	b.button_up.connect(func():
		if is_instance_valid(face):face.position=resting+world3d.hud_shift(screen,resting)
		if is_instance_valid(title_mesh):title_mesh.position=title_rest+world3d.hud_shift(screen,title_rest)
		request_viewport_frame())
	return b

func icon_button(r: Rect2, title: String, key: String, c: Color, callback: Callable):
	var b=button(r,"",c,callback)
	world3d.ui_icon(key,Rect2(r.position+Vector2(8,6),Vector2(68,68)),0.43)
	world3d.ui_text(Rect2(r.position+Vector2(78,0),Vector2(r.size.x-85,r.size.y)),loc(title),19,CREAM,0.40)
	return b

func word_frame_rect(i: int) -> Rect2:
	return Rect2(94+i*107,133,105,96)

func word_cell_rect(r: Rect2,n: int,j: int) -> Rect2:
	var cell:=minf(27.0,(r.size.x-10)/maxi(1,n))
	var x:=r.get_center().x-cell*n/2.0
	return Rect2(x+j*cell+1,r.position.y+44,cell-2,32)

func reserve_cell_rect(capacity: int,i: int) -> Rect2:
	var spacing:=61.0
	return Rect2(270.0-float(capacity)*spacing/2.0+i*spacing+4.0,762,53,46)

func flight_target(letter: String,frames_before: Array,reserve_before: Array) -> Vector2:
	# The first collected character follows the same first-empty-slot order as put().
	# Completed/replaced frames can change immediately; aim at the original receiver.
	var c:=letter.substr(0,1)
	for i in range(frames_before.size()):
		var a: Dictionary=frames_before[i]
		for j in range(a.word.length()):
			if not a.filled[j] and a.word.substr(j,1)==c:
				return word_cell_rect(word_frame_rect(i),a.word.length(),j).get_center()
	return reserve_cell_rect(round.capacity,clampi(reserve_before.size(),0,round.capacity-1)).get_center()

func animate_letter(id: String,frames_before: Array,reserve_before: Array):
	if bool(player.state.settings.reduced):return
	var letter: String=round.by_id[id].letter
	world3d.fly_letter(id,letter,flight_target(letter,frames_before,reserve_before))

func header(title: String):
	panel(Rect2(14,12,512,82),WOOD,24)
	world3d.ui_surface(Rect2(104,16,332,37),Color("#d4aa65"),12,0.10)
	world3d.ui_text(Rect2(108,15,324,40),loc(title),27,Color("#392a20"),0.43)
	world3d.ui_surface(Rect2(25,55,225,32),Color("#552a28"),11,0.17)
	world3d.ui_surface(Rect2(285,55,230,32),Color("#302c22"),11,0.17)
	timer_label=world3d.ui_text(Rect2(28,55,220,32),life_text(),20,CREAM,0.45)
	world3d.ui_icon("coin",Rect2(290,57,28,28),0.48)
	world3d.ui_text(Rect2(320,55,190,32),str(int(player.state.coins)),22,GOLD,0.45)

func home_tile(r: Rect2,title: String,key: String,color: Color,callback: Callable):
	button(r,"",color,callback)
	world3d.ui_icon(key,Rect2(r.get_center().x-28,r.position.y+5,56,56),0.43)
	var nameplate:=Rect2(r.position.x+7,r.end.y-33,r.size.x-14,26)
	world3d.ui_surface(nameplate,Color("#f1d8a5"),10,0.30)
	world3d.ui_text(nameplate,loc(title),17,DARK,0.62)

# Compact navigation keeps a large touch target and an individually sculpted icon.
func compact_nav(r: Rect2,title: String,key: String,tint: Color,callback: Callable):
	button(r,"",tint,callback)
	world3d.ui_icon(key,Rect2(r.position+Vector2(6,6),Vector2(33,33)),0.43)
	world3d.ui_text(Rect2(r.position+Vector2(42,0),Vector2(r.size.x-47,r.size.y)),loc(title),17,CREAM,0.42)

# New art-driven menu. The atlas consists of individual pre-rendered
# assets, NOT a screenshot with baked values or interactive labels.
func hybrid_sprite(key: String,r: Rect2) -> TextureRect:
	var sprite:=TextureRect.new()
	hybrid_ui.add_child(sprite)
	var texture:=AtlasTexture.new()
	if blender_controls!=null and BLENDER_CONTROL_REGIONS.has(key):
		texture.atlas=blender_controls
		texture.region=BLENDER_CONTROL_REGIONS[key]
		sprite.name="Blender_"+key
	else:
		texture.atlas=hybrid_atlas
		texture.region=HYBRID_REGIONS[key]
	texture.filter_clip=true
	sprite.texture=texture
	sprite.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	sprite.stretch_mode=TextureRect.STRETCH_SCALE
	sprite.position=r.position
	sprite.size=r.size
	sprite.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return sprite

func hybrid_plate(r: Rect2,fill: Color,edge: Color,radius: int=15) -> Panel:
	var p:=Panel.new()
	hybrid_ui.add_child(p)
	p.position=r.position
	p.size=r.size
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var style:=StyleBoxFlat.new()
	style.bg_color=fill
	style.border_color=edge
	style.set_border_width_all(3)
	style.set_corner_radius_all(radius)
	style.shadow_color=Color(0.07,0.025,0.01,0.65)
	style.shadow_size=5
	style.shadow_offset=Vector2(0,3)
	p.add_theme_stylebox_override("panel",style)
	return p

func hybrid_text(r: Rect2,value: String,fs: int,color: Color=CREAM,outlined: bool=true) -> Label:
	var t:=Label.new()
	hybrid_ui.add_child(t)
	t.position=r.position
	t.size=r.size
	t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	t.text=value
	var style:=LabelSettings.new()
	var bold_font:=FontVariation.new()
	bold_font.base_font=ThemeDB.fallback_font
	bold_font.variation_embolden=0.65
	style.font=bold_font
	style.font_size=fs
	style.font_color=color
	style.outline_size=3 if outlined else 0
	style.outline_color=Color("#432a1c")
	t.label_settings=style
	# Fit real translated glyph widths instead of spilling into adjacent buttons.
	while style.font_size>10 and bold_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,style.font_size).x>r.size.x-8:
		style.font_size-=1
	return t

func hybrid_click(r: Rect2,callback: Callable,art: Control=null):
	var b:=touch_target(r,callback)
	b.button_down.connect(func():
		audio.effect("tap")
		if is_instance_valid(art):art.modulate=Color(0.81,0.81,0.81)
		request_viewport_frame())
	b.button_up.connect(func():
		if is_instance_valid(art):art.modulate=Color.WHITE
		request_viewport_frame())

func hybrid_rendered_asset(texture: Texture2D,r: Rect2,node_name: String) -> TextureRect:
	var art:=TextureRect.new()
	art.name=node_name
	hybrid_ui.add_child(art)
	art.texture=texture
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_SCALE
	art.position=r.position
	art.size=r.size
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return art

func home_skin(key: String,r: Rect2,fill: Color=WOOD) -> Control:
	var path: String="res://art/hybrid/home_skin_"+key+".webp"
	if ResourceLoader.exists(path):
		return hybrid_rendered_asset(load(path) as Texture2D,r,"Blender_skin_"+key)
	return hybrid_plate(r,fill,GOLD,14)

func home_blender_icon(key: String,r: Rect2) -> Control:
	if world3d.blender_hud_icons!=null and BoltWorld3D.BLENDER_ICON_KEYS.has(key):
		var i: int=BoltWorld3D.BLENDER_ICON_KEYS.find(key)
		var tex:=AtlasTexture.new()
		tex.atlas=world3d.blender_hud_icons
		tex.region=Rect2((i%6)*128,(i/6)*128,128,128)
		tex.filter_clip=true
		return hybrid_rendered_asset(tex,r,"Blender_icon_"+key)
	return hybrid_sprite(key,r)

func home_color_tile(index: int,r: Rect2) -> Control:
	if world3d.toolbar_art!=null:
		var tex:=AtlasTexture.new()
		tex.atlas=world3d.toolbar_art
		tex.region=Rect2((index%4)*256,(index/4)*256,256,256)
		tex.filter_clip=true
		return hybrid_rendered_asset(tex,r,"Blender_nav_tile_"+str(index))
	return hybrid_plate(r,COLS[index],GOLD,20)

func has_premium_home() -> bool:
	return ResourceLoader.exists("res://art/hybrid/premium_workshop.webp")

func premium_art(key: String,r: Rect2,node_name: String="") -> TextureRect:
	var texture:=load("res://art/hybrid/premium_"+key+".webp") as Texture2D
	return hybrid_rendered_asset(texture,r,node_name if node_name!="" else "Premium_"+key)

func premium_home():
	var extra:=maxf(0.0,float(display_size.y)-960.0)
	var x:=maxf(0.0,(float(display_size.x)-540.0)*.5)
	var room_key: String="workshop_16" if float(display_size.y)/float(display_size.x)<1.93 and ResourceLoader.exists("res://art/hybrid/premium_workshop_16.webp") else "workshop"
	var bg:=premium_art(room_key,Rect2(Vector2.ZERO,Vector2(display_size)),"Premium_workshop")
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# Keep the approved brand artwork unchanged. The room and object are separate.
	var logo:=hybrid_rendered_asset(world3d.logo_art,Rect2(x+59,40+extra*.035,422,189),"Approved_logo")
	logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# The puzzle is physically modeled and lit together with the room.
	# Only interactive artwork and state are drawn above the scene.
	premium_art("counter",Rect2(x+10,10,200,47))
	premium_art("lives",Rect2(x+15,12,41,41))
	hybrid_timer=hybrid_text(Rect2(x+54,10,112,47),life_text(),17)
	var plus_life:=premium_art("plus",Rect2(x+166,11,41,41))
	hybrid_text(Rect2(x+166,11,41,41),"+",26)
	hybrid_click(Rect2(x+162,8,49,49),func():nav("shop"),plus_life)
	premium_art("counter",Rect2(x+338,10,192,47))
	hybrid_sprite("coin",Rect2(x+340,10,47,47))
	hybrid_text(Rect2(x+387,10,95,47),str(int(player.state.coins)),23)
	var plus_coin:=premium_art("plus",Rect2(x+483,11,41,41))
	hybrid_text(Rect2(x+483,11,41,41),"+",26)
	hybrid_click(Rect2(x+479,8,49,49),func():nav("shop"),plus_coin)
	var play_rect:=Rect2(x+99,442+extra,342,88)
	var play_art:=premium_art("play",play_rect,"Premium_play")
	hybrid_text(Rect2(x+119,450+extra,67,70),"▶",36)
	hybrid_text(Rect2(x+187,450+extra,235,70),loc("PLAY")+" "+str(int(player.state.level)) if player.state.level<=10 else loc("REPLAY LEVELS"),36)
	hybrid_click(play_rect,func():start(int(player.state.level)) if player.state.level<=10 else nav("levels"),play_art)
	var names: Array=["LEVELS","SHOP","DAILY BONUS","SETTINGS"]
	var pages: Array=["levels","shop","daily","settings"]
	for i in range(4):
		var page: String=pages[i]
		var r:=Rect2(x+14+i*130,535+extra,122,106)
		var tile:=premium_art(["tile_levels","tile_shop","tile_gift","tile_settings"][i],r)
		hybrid_text(Rect2(r.position+Vector2(5,74),Vector2(112,26)),loc(names[i]),14,DARK,false)
		hybrid_click(r,func():nav(page),tile)
	premium_art("progress",Rect2(x+16,647+extra,508,86))
	hybrid_sprite("progress_art",Rect2(x+22,649+extra,83,78))
	premium_art("chest",Rect2(x+442,651+extra,70,70))
	var done:=clampi(int(player.state.level)-1,0,10)
	hybrid_text(Rect2(x+95,653+extra,348,35),str(done)+" / 10",24,DARK,false)
	premium_art("track",Rect2(x+100,695+extra,338,24))
	if done>0:premium_art("fill",Rect2(x+104,698+extra,330*float(done)/10.0,18))
	for i in range(3):
		var page: String=["ranking","stats","profile"][i]
		var r:=Rect2(x+16+i*171,739+extra,166,42)
		var tile:=premium_art("nav",r)
		hybrid_text(r,loc(["RANKING","ACHIEVEMENTS","PROFILE"][i]),15)
		hybrid_click(r,func():nav(page),tile)
	var nickname: String="Google" if account.signed_in() and player.state.profile.nickname=="Guest" else str(player.state.profile.nickname)
	hybrid_text(Rect2(x+20,784+extra,500,23),loc(nickname),15)
	premium_art("boosters",Rect2(x+26,805+extra,488,129))
	premium_art("nav",Rect2(x+171,799+extra,198,27))
	hybrid_text(Rect2(x+171,799+extra,198,27),loc("BOOSTERS"),17)
	for i in range(3):
		var key: String=["magnet","hammer","shuffle"][i]
		var r:=Rect2(x+41+i*156,830+extra,146,88)
		var tile:=premium_art("tile_"+key,r)
		hybrid_text(Rect2(r.position+Vector2(4,55),Vector2(138,22)),loc(key.to_upper()),14,DARK,false)
		premium_art("badge",Rect2(r.get_center().x-13,r.end.y-10,26,26))
		hybrid_text(Rect2(r.get_center().x-13,r.end.y-10,26,26),str(int(player.state[key])),15)
		hybrid_click(r,func():
			shop_page=0
			nav("shop"),tile)
	hybrid_text(Rect2(x+20,938+extra,500,20),loc("Version "+str(ProjectSettings.get_setting("application/config/version"))),15)

# Approved artwork is a sprite atlas, not a screenshot with fixed game data.
# The reference scene contains only the decorative workshop, logo and puzzle.
# Each control is individually drawn and wired to the existing game callbacks.
func load_approved_menu():
	if not ResourceLoader.exists(APPROVED_MENU_PATH):return
	var source:=load(APPROVED_MENU_PATH) as Texture2D
	var pixels:=source.get_image()
	if pixels.is_compressed() and pixels.decompress()!=OK:return
	pixels.convert(Image.FORMAT_RGBA8)
	# Remove the small remnants of the preview's static count discs and title.
	# The dynamic discs and title are placed over the clean surfaces below.
	for y in range(263,275):
		for x in range(130,325):pixels.set_pixel(x,y,pixels.get_pixel(110,y))
	for y in range(373,382):
		for x in range(24,428):pixels.set_pixel(x,y,pixels.get_pixel(32,y))
	for origin in [0,137,274]:
		for y in range(760,772):
			for x in range(origin+51,origin+83):pixels.set_pixel(x,y,pixels.get_pixel(origin+38,y))
	for y in range(854,873):
		for x in range(0,69):pixels.set_pixel(x,y,pixels.get_pixel(287-x,y))
	# Clear the notification artwork on an alternate tile for a claimed reward.
	var daily:=pixels.get_region(APPROVED_MENU_REGIONS["daily"])
	for y in range(3,30):
		for x in range(82,112):
			daily.set_pixel(x,y,daily.get_pixel(116,y))
	approved_daily_plain=ImageTexture.create_from_image(daily)
	approved_menu_atlas=ImageTexture.create_from_image(pixels)
	load_lower_menu()

func home_life_text() -> String:
	return life_text().trim_prefix("♥ ") if screen=="game" or (screen=="home" and approved_menu_atlas!=null) else life_text()

func approved_label(key: String) -> String:
	var value:=loc(key)
	return value.substr(0,1).to_upper()+value.substr(1).to_lower()

func approved_art(key: String,r: Rect2,node_name: String="") -> TextureRect:
	var tex:=AtlasTexture.new()
	tex.atlas=approved_menu_atlas
	tex.region=Rect2(APPROVED_MENU_REGIONS[key])
	tex.filter_clip=true
	return hybrid_rendered_asset(tex,r,node_name if node_name!="" else "Approved_"+key)

func load_lower_menu():
	if not ResourceLoader.exists(LOWER_MENU_PATH):return
	var source:=load(LOWER_MENU_PATH) as Texture2D
	var pixels:=source.get_image()
	if pixels.is_compressed() and pixels.decompress()!=OK:return
	pixels.convert(Image.FORMAT_RGBA8)
	lower_menu_atlas=ImageTexture.create_from_image(pixels)
	var daily:=pixels.get_region(LOWER_MENU_REGIONS["daily"])
	# Remove the notification badge once the daily reward has been claimed.
	for y in range(0,30):
		for x in range(85,114):
			daily.set_pixel(x,y,daily.get_pixel(104-x,y) if x<=104 else Color(0,0,0,0))
	lower_daily_plain=ImageTexture.create_from_image(daily)
	if ResourceLoader.exists(FULL_MENU_PATH):
		full_menu_atlas=load(FULL_MENU_PATH) as Texture2D
	if ResourceLoader.exists("res://art/hybrid/nav_panel_052.webp"):
		nav_panel_atlas=load("res://art/hybrid/nav_panel_052.webp") as Texture2D

func lower_art(key: String,r: Rect2,node_name: String="",fit: bool=false) -> TextureRect:
	var tex:=AtlasTexture.new()
	tex.atlas=lower_menu_atlas
	tex.region=Rect2(LOWER_MENU_REGIONS[key])
	tex.filter_clip=true
	var art:=hybrid_rendered_asset(tex,r,node_name if node_name!="" else "Lower_"+key)
	if fit:art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return art

func full_menu_art(key: String,r: Rect2,node_name: String) -> TextureRect:
	var tex:=AtlasTexture.new()
	tex.atlas=full_menu_atlas
	tex.region=Rect2(FULL_MENU_REGIONS[key])
	tex.filter_clip=true
	return hybrid_rendered_asset(tex,r,node_name)

func approved_full_home():
	var extra:=maxf(0.0,float(display_size.y)-960.0)
	var x:=maxf(0.0,(float(display_size.x)-540.0)*.5)
	# The entire workshop is one uninterrupted background. The logo, puzzle,
	# counters and each functional control remain separate layers.
	full_menu_art("background",Rect2(0,0,display_size.x,display_size.y),"Approved_background")
	full_menu_art("logo",Rect2(x,71+extra*.13,540,126),"Approved_workshop")
	full_menu_art("puzzle",Rect2(x,197+extra*.42,540,257),"Approved_puzzle")
	var left:=approved_art("counter_l",Rect2(x+12,10,159,41))
	hybrid_timer=hybrid_text(Rect2(x+40,10,97,41),home_life_text(),15,Color("#fff2da"),false)
	hybrid_click(Rect2(x+137,7,44,46),func():nav("shop"),left)
	var right:=approved_art("counter_r",Rect2(x+371,10,156,41))
	hybrid_text(Rect2(x+413,10,78,41),str(int(player.state.coins)),21,Color("#fff2da"),false)
	hybrid_click(Rect2(x+487,7,44,46),func():nav("shop"),right)
	var play_y:=425+extra*.44
	var play_rect:=Rect2(x+136,play_y,268,76)
	var play_art:=lower_art("play",play_rect,"Approved_play")
	lower_art("play_arrow",Rect2(x+171,play_y+16,42,43),"Lower_play_arrow",true)
	hybrid_text(Rect2(x+222,play_y+9,166,55),loc("PLAY") if int(player.state.level)<=10 else loc("REPLAY LEVELS"),32,Color("#fff8dd"),true)
	hybrid_click(play_rect,func():start(int(player.state.level)) if player.state.level<=10 else nav("levels"),play_art)
	var tile_y:=509+extra*.53
	var pages: Array=["levels","shop","daily","settings"]
	var names: Array=["LEVELS","SHOP","DAILY BONUS","SETTINGS"]
	for i in range(4):
		var page: String=pages[i]
		var r:=Rect2(x+39+i*119,tile_y,106,100)
		var tile:=lower_art("tile_"+page,r,"Approved_"+page)
		var ico:=lower_art(page,Rect2(r.position+Vector2(24,3),Vector2(58,63)),"Lower_icon_"+page,true)
		if page=="daily" and not player.daily_available(player.now()) and lower_daily_plain!=null:ico.texture=lower_daily_plain
		hybrid_text(Rect2(r.position+Vector2(6,66),Vector2(94,21)),approved_label(names[i]),13,DARK,false)
		hybrid_click(r,func():nav(page),tile)
	var progress_y:=618+extra*.64
	lower_art("progress",Rect2(x+37,progress_y,466,72),"Approved_progress")
	lower_art("chapter",Rect2(x+42,progress_y-4,74,76),"Lower_chapter",true)
	lower_art("chest",Rect2(x+414,progress_y+5,77,63),"Lower_chest",true)
	var done:=clampi(int(player.state.level)-1,0,10)
	hybrid_text(Rect2(x+131,progress_y+4,190,22),approved_label("GAME PROGRESS"),16,Color("#38251a"),false)
	hybrid_text(Rect2(x+337,progress_y+4,66,22),str(done)+" / 10",17,Color("#38251a"),false)
	lower_art("track",Rect2(x+132,progress_y+35,270,20))
	if done>0:lower_art("fill",Rect2(x+137,progress_y+38,260*float(done)/10.0,14))
	for i in range(3):
		var threshold: int=[2,6,10][i]
		var sx: float=[183,278,378][i]
		lower_art("star_gold" if done>=threshold else "star_silver",Rect2(x+sx-12,progress_y+32,24,24),"Lower_star_"+str(i),true)
	var nav_y:=693+extra*.73
	if nav_panel_atlas!=null:
		var is_uk:=String(player.state.settings.get("language","en"))=="uk"
		var nav_tex:=AtlasTexture.new()
		nav_tex.atlas=nav_panel_atlas
		nav_tex.region=Rect2(0,0 if is_uk else 185,1050,185)
		nav_tex.filter_clip=true
		hybrid_rendered_asset(nav_tex,Rect2(x+30,nav_y,480,84.57),"Approved_navigation_panel")
		for i in range(3):
			var page: String=["ranking","stats","profile"][i]
			var r:=Rect2(x+62+i*143,nav_y+26,133,43)
			if not is_uk:
				hybrid_text(r,approved_label(["RANKING","ACHIEVEMENTS","PROFILE"][i]),14,Color("#fff0d5"),false)
			hybrid_click(r,func():nav(page))
	else:
		for i in range(3):
			var page: String=["ranking","stats","profile"][i]
			var r:=Rect2(x+43+i*159,nav_y+14,148,40)
			var tile:=lower_art("nav",r,"Lower_"+page)
			hybrid_text(r,approved_label(["RANKING","ACHIEVEMENTS","PROFILE"][i]),14,Color("#fff0d5"),false)
			hybrid_click(r,func():nav(page),tile)
	# Account identity remains available inside Profile, not on the home menu.
	var booster_y:=785+extra*.81
	full_menu_art("boosters",Rect2(x+59,booster_y,422,143),"Lower_boosters")
	hybrid_text(Rect2(x+150,booster_y-1,240,33),approved_label("BOOSTERS"),22,Color("#fff0d5"),true)
	for i in range(3):
		var key: String=["magnet","hammer","shuffle"][i]
		var r:=Rect2(x+72+i*133,booster_y+34,126,97)
		var tile:=lower_art("booster_card",r,"Approved_"+key)
		lower_art(key,Rect2(r.position+Vector2(34,4),Vector2(58,57)),"Lower_icon_"+key,true)
		hybrid_text(Rect2(r.position+Vector2(3,61),Vector2(120,17)),approved_label(key.to_upper()),14,Color("#38251a"),false)
		var badge_rect:=Rect2(r.get_center().x-12,r.end.y-14,24,24)
		lower_art("badge",badge_rect,"Lower_count_"+key)
		hybrid_text(badge_rect,str(int(player.state[key])),13,Color("#fffbe9"),true)
		hybrid_click(r,func():
			shop_page=0
			nav("shop"),tile)
	hybrid_text(Rect2(x+20,float(display_size.y)-30,500,20),loc("Version "+str(ProjectSettings.get_setting("application/config/version"))),12,Color("#e1c9b7"),false)

func approved_lower_home():
	if full_menu_atlas!=null:
		approved_full_home()
		return
	var extra:=maxf(0.0,float(display_size.y)-960.0)
	var x:=maxf(0.0,(float(display_size.x)-540.0)*.5)
	var top_y:=440+extra*.46
	lower_art("wood",Rect2(0,top_y-1,display_size.x,display_size.y-top_y+1),"Approved_background")
	# The approved 0.49 hero and live top counters are intentionally unchanged.
	var top:=hybrid_sprite("hero",Rect2(0,0,display_size.x,top_y))
	top.name="Approved_workshop"
	top.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var left:=approved_art("counter_l",Rect2(x+12,10,159,41))
	hybrid_timer=hybrid_text(Rect2(x+40,10,97,41),home_life_text(),15,Color("#fff2da"),false)
	hybrid_click(Rect2(x+137,7,44,46),func():nav("shop"),left)
	var right:=approved_art("counter_r",Rect2(x+371,10,156,41))
	hybrid_text(Rect2(x+413,10,78,41),str(int(player.state.coins)),21,Color("#fff2da"),false)
	hybrid_click(Rect2(x+487,7,44,46),func():nav("shop"),right)
	var play_y:=440+extra*.47
	var play_rect:=Rect2(x+127,play_y,286,95)
	var play_art:=lower_art("play",play_rect,"Approved_play")
	lower_art("play_arrow",Rect2(x+163,play_y+23,53,49),"Lower_play_arrow",true)
	hybrid_text(Rect2(x+220,play_y+16,174,66),loc("PLAY") if int(player.state.level)<=10 else loc("REPLAY LEVELS"),36,Color("#fff8dd"),true)
	hybrid_click(play_rect,func():start(int(player.state.level)) if player.state.level<=10 else nav("levels"),play_art)
	var tile_y:=540+extra*(130.0/240.0)
	var tile_h:=106+extra*(14.0/240.0)
	var pages: Array=["levels","shop","daily","settings"]
	var names: Array=["LEVELS","SHOP","DAILY BONUS","SETTINGS"]
	for i in range(4):
		var page: String=pages[i]
		var r:=Rect2(x+15+i*130,tile_y,120,tile_h)
		var tile:=lower_art("tile_"+page,r,"Approved_"+page)
		var ico:=lower_art(page,Rect2(r.position+Vector2(22,4),Vector2(76,tile_h*.62)),"Lower_icon_"+page,true)
		if page=="daily" and not player.daily_available(player.now()) and lower_daily_plain!=null:ico.texture=lower_daily_plain
		hybrid_text(Rect2(r.position+Vector2(17,tile_h*.65),Vector2(86,tile_h*.23)),approved_label(names[i]),14,DARK,false)
		hybrid_click(r,func():nav(page),tile)
	var progress_y:=654+extra*(160.0/240.0)
	var progress_h:=94+extra*(5.0/240.0)
	lower_art("progress",Rect2(x+15,progress_y,510,progress_h),"Approved_progress")
	lower_art("chapter",Rect2(x+25,progress_y-6,87,progress_h+6),"Lower_chapter",true)
	lower_art("chest",Rect2(x+420,progress_y+9,91,80),"Lower_chest",true)
	var done:=clampi(int(player.state.level)-1,0,10)
	hybrid_text(Rect2(x+155,progress_y+7,190,29),approved_label("GAME PROGRESS"),16,Color("#38251a"),false)
	hybrid_text(Rect2(x+340,progress_y+6,54,30),str(done)+" / 10",20,Color("#38251a"),false)
	lower_art("track",Rect2(x+119,progress_y+44,290,24))
	if done>0:lower_art("fill",Rect2(x+124,progress_y+48,280*float(done)/10.0,16))
	for i in range(3):
		var threshold: int=[2,6,10][i]
		var sx: float=[178,292,395][i]
		lower_art("star_gold" if done>=threshold else "star_silver",Rect2(x+sx-13,progress_y+40,26,30),"Lower_star_"+str(i),true)
	var nav_y:=756+extra*(178.0/240.0)
	for i in range(3):
		var page: String=["ranking","stats","profile"][i]
		var r:=Rect2(x+16+i*171,nav_y,166,36)
		var tile:=lower_art("nav",r,"Lower_"+page)
		hybrid_text(r,approved_label(["RANKING","ACHIEVEMENTS","PROFILE"][i]),15,Color("#fff0d5"),false)
		hybrid_click(Rect2(r.position-Vector2(0,4),r.size+Vector2(0,8)),func():nav(page),tile)
	var nickname: String="Google" if account.signed_in() and player.state.profile.nickname=="Guest" else str(player.state.profile.nickname)
	hybrid_text(Rect2(x+20,792+extra*(183.0/240.0),500,28),loc(nickname),14,Color("#f5dfc5"),false)
	var booster_y:=819+extra*(184.0/240.0)
	var booster_h:=119+extra*(37.0/240.0)
	lower_art("boosters_blank",Rect2(x+33,booster_y,474,booster_h),"Lower_boosters")
	hybrid_text(Rect2(x+143,booster_y,254,booster_h*.22),approved_label("BOOSTERS"),22,Color("#fff0d5"),true)
	var card_y:=booster_y+booster_h*.23
	var card_h:=booster_h*.68
	for i in range(3):
		var key: String=["magnet","hammer","shuffle"][i]
		var r:=Rect2(x+49+i*150,card_y,142,card_h)
		var tile:=lower_art("booster_card",r,"Approved_"+key)
		lower_art(key,Rect2(r.position+Vector2(30,4),Vector2(82,card_h*.61)),"Lower_icon_"+key,true)
		hybrid_text(Rect2(r.position+Vector2(5,card_h*.63),Vector2(132,card_h*.27)),approved_label(key.to_upper()),16,Color("#38251a"),false)
		var badge_rect:=Rect2(r.get_center().x-13,r.end.y-12,26,26)
		lower_art("badge",badge_rect,"Lower_count_"+key)
		hybrid_text(badge_rect,str(int(player.state[key])),14,Color("#fffbe9"),true)
		hybrid_click(r,func():
			shop_page=0
			nav("shop"),tile)
	hybrid_text(Rect2(x+20,float(display_size.y)-28,500,20),loc("Version "+str(ProjectSettings.get_setting("application/config/version"))),12,Color("#e1c9b7"),false)

func approved_home():
	if lower_menu_atlas!=null:
		approved_lower_home()
		return
	var extra:=maxf(0.0,float(display_size.y)-960.0)
	var x:=maxf(0.0,(float(display_size.x)-540.0)*.5)
	var bg:=approved_art("background",Rect2(0,0,display_size.x,display_size.y),"Approved_background")
	var top:=hybrid_sprite("hero",Rect2(0,0,display_size.x,440+extra*.46))
	top.name="Approved_workshop"
	top.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var grad:=Gradient.new()
	grad.colors=PackedColorArray([Color(0.20,0.15,0.19,0),Color("#524653")])
	var fade_tex:=GradientTexture2D.new()
	fade_tex.gradient=grad
	fade_tex.fill_from=Vector2.ZERO;fade_tex.fill_to=Vector2(0,1)
	hybrid_rendered_asset(fade_tex,Rect2(0,430+extra*.46,display_size.x,15),"Approved_transition")
	var left:=approved_art("counter_l",Rect2(x+12,10,159,41))
	hybrid_timer=hybrid_text(Rect2(x+40,10,97,41),home_life_text(),15,Color("#fff2da"),false)
	hybrid_click(Rect2(x+137,7,44,46),func():nav("shop"),left)
	var right:=approved_art("counter_r",Rect2(x+371,10,156,41))
	hybrid_text(Rect2(x+413,10,78,41),str(int(player.state.coins)),21,Color("#fff2da"),false)
	hybrid_click(Rect2(x+487,7,44,46),func():nav("shop"),right)
	var play_y:=440+extra*.46
	var play_rect:=Rect2(x+128,play_y,285,96)
	var play_art:=approved_art("play",play_rect)
	hybrid_text(Rect2(x+212,play_y+15,183,65),loc("PLAY") if int(player.state.level)<=10 else loc("REPLAY LEVELS"),34,Color("#f7ffd8"),true)
	hybrid_click(play_rect,func():start(int(player.state.level)) if player.state.level<=10 else nav("levels"),play_art)
	var pages: Array=["levels","shop","daily","settings"]
	var names: Array=["LEVELS","SHOP","DAILY BONUS","SETTINGS"]
	for i in range(4):
		var page: String=pages[i]
		var r:=Rect2(x+16+i*129.4,540+extra*.56,120,103)
		var tile:=approved_art(page,r)
		if page=="daily" and not player.daily_available(player.now()) and approved_daily_plain!=null:tile.texture=approved_daily_plain
		hybrid_text(Rect2(r.position+Vector2(3,71),Vector2(114,28)),approved_label(names[i]),14,DARK,false)
		hybrid_click(r,func():nav(page),tile)
	var progress_y:=654+extra*.66
	approved_art("progress",Rect2(x+16,progress_y,508,94))
	var done:=clampi(int(player.state.level)-1,0,10)
	hybrid_text(Rect2(x+116,progress_y+10,172,25),approved_label("GAME PROGRESS"),15,Color("#52311d"),false)
	hybrid_text(Rect2(x+292,progress_y+9,118,28),str(done)+" / 10",19,Color("#52311d"),false)
	approved_art("track",Rect2(x+119,progress_y+46,288,19))
	if done>0:approved_art("fill",Rect2(x+123,progress_y+49,280*float(done)/10.0,13))
	for i in range(3):
		var page: String=["ranking","stats","profile"][i]
		var r:=Rect2(x+16+i*171,756+extra*.75,162,33)
		var tile:=approved_art(page,r)
		hybrid_text(r,approved_label(["RANKING","ACHIEVEMENTS","PROFILE"][i]),15,Color("#fff2da"),false)
		hybrid_click(Rect2(r.position-Vector2(0,5),r.size+Vector2(0,10)),func():nav(page),tile)
	var nickname: String="Google" if account.signed_in() and player.state.profile.nickname=="Guest" else str(player.state.profile.nickname)
	hybrid_text(Rect2(x+20,792+extra*.81,500,22),loc(nickname),14,Color("#fff2da"),false)
	var booster_y:=819+extra*.86
	approved_art("boosters",Rect2(x+44,booster_y,452,119))
	approved_art("booster_title",Rect2(x+181,booster_y-8,178,24))
	hybrid_text(Rect2(x+181,booster_y-8,178,24),approved_label("BOOSTERS"),16,Color("#fff2da"),false)
	for i in range(3):
		var key: String=["magnet","hammer","shuffle"][i]
		var r:=Rect2(x+56+i*144.5,booster_y+21,134,85)
		var tile:=approved_art(key,r)
		hybrid_text(Rect2(r.position+Vector2(3,56),Vector2(128,21)),approved_label("SHUFFLE" if key=="shuffle" else key.to_upper()),14,Color("#543522"),false)
		var badge_rect:=Rect2(r.get_center().x-10.5,r.end.y-11,21,21)
		approved_art("badge",badge_rect)
		hybrid_text(badge_rect,str(int(player.state[key])),14,Color("#fffbdc"),false)
		hybrid_click(r,func():
			shop_page=0
			nav("shop"),tile)
	hybrid_text(Rect2(x+20,float(display_size.y)-20,500,20),loc("Version "+str(ProjectSettings.get_setting("application/config/version"))),12,Color("#e8d3bf"),false)

func hybrid_home():
	if approved_menu_atlas!=null:
		approved_home()
		return
	if has_premium_home():
		premium_home()
		return
	hybrid_sprite("backdrop",Rect2(0,0,540,960))
	if blender_hero!=null and blender_workshop!=null:
		hybrid_rendered_asset(blender_workshop,Rect2(0,0,540,452),"Blender_workshop")
		hybrid_rendered_asset(blender_hero,Rect2(120,190,300,259),"Blender_hero")
	else:
		hybrid_sprite("hero",Rect2(0,0,540,452))
	# Feather the bottom of the hero into the warm wood backdrop; no hard seam.
	var fade_image:=GradientTexture2D.new()
	var fade_gradient:=Gradient.new()
	fade_gradient.colors=PackedColorArray([Color(0.29,0.14,0.07,0.0),Color(0.29,0.14,0.07,0.9)])
	fade_image.gradient=fade_gradient
	fade_image.fill_from=Vector2(0,0)
	fade_image.fill_to=Vector2(0,1)
	var fade:=TextureRect.new()
	hybrid_ui.add_child(fade)
	fade.texture=fade_image
	fade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	fade.position=Vector2(0,422)
	fade.size=Vector2(540,30)
	fade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# These live counters replace the mockup values entirely.
	home_skin("counter",Rect2(12,10,168,44))
	hybrid_timer=hybrid_text(Rect2(17,10,128,44),life_text(),17)
	var plus_life:=home_skin("green",Rect2(141,13,35,37))
	hybrid_text(Rect2(141,13,35,37),"+",25)
	hybrid_click(Rect2(137,8,44,48),func():nav("shop"),plus_life)
	home_skin("counter",Rect2(362,10,166,44))
	hybrid_sprite("coin",Rect2(360,9,46,46))
	hybrid_text(Rect2(405,10,84,44),str(int(player.state.coins)),23)
	var plus_coin:=home_skin("green",Rect2(490,13,35,37))
	hybrid_text(Rect2(490,13,35,37),"+",25)
	hybrid_click(Rect2(486,8,44,48),func():nav("shop"),plus_coin)
	var play_rect:=Rect2(119,441,302,92)
	var play_art:=hybrid_sprite("play",play_rect)
	if blender_controls!=null:
		hybrid_text(Rect2(145,453,65,66),"▶",34)
	hybrid_text(Rect2(213,453,186,66),loc("PLAY")+" "+str(int(player.state.level)) if player.state.level<=10 else loc("REPLAY LEVELS"),31)
	hybrid_click(play_rect,func():start(int(player.state.level)) if player.state.level<=10 else nav("levels"),play_art)
	var names: Array=["LEVELS","SHOP","DAILY BONUS","SETTINGS"]
	var pages: Array=["levels","shop","daily","settings"]
	for i in range(4):
		var page: String=pages[i]
		var r:=Rect2(17+i*129,537,119,105)
		var tile:=home_color_tile([0,1,3,0][i],r)
		home_blender_icon(["levels","shop","chest","settings"][i],Rect2(r.position+Vector2(24,1),Vector2(71,70)))
		home_skin("cream",Rect2(r.position+Vector2(5,66),Vector2(109,33)),Color("#e3b779"))
		hybrid_text(Rect2(r.position.x+4,r.position.y+63,r.size.x-8,34),loc(names[i]),15,DARK,false)
		hybrid_click(r,func():nav(page),tile)
	home_skin("cream",Rect2(20,650,500,90),Color("#e3b779"))
	hybrid_sprite("progress_art",Rect2(24,646,104,95))
	hybrid_sprite("chest",Rect2(428,650,87,84))
	var done:=clampi(int(player.state.level)-1,0,10)
	hybrid_text(Rect2(130,654,286,40),str(done)+" / 10",26,DARK,false)
	home_skin("well",Rect2(139,701,276,20))
	if done>0:home_skin("fill",Rect2(141,703,272*float(done)/10.0,16),Color("#7cd323"))
	for i in range(3):
		var key: String=["ranking","stats","profile"][i]
		var r:=Rect2(20+i*170,750,160,43)
		var p:=home_skin("nav",r)
		hybrid_text(r,loc(["RANKING","ACHIEVEMENTS","PROFILE"][i]),15)
		hybrid_click(r,func():nav(key),p)
	var nickname: String="Google" if account.signed_in() and player.state.profile.nickname=="Guest" else str(player.state.profile.nickname)
	hybrid_text(Rect2(20,794,500,22),loc(nickname),15)
	home_skin("booster_panel",Rect2(48,819,444,112))
	hybrid_text(Rect2(48,816,444,25),loc("BOOSTERS"),19)
	for i in range(3):
		var key: String=["magnet","hammer","shuffle"][i]
		var r:=Rect2(59+i*143,843,136,80)
		var p:=home_skin("booster_tile",r,Color("#edc68d"))
		home_blender_icon(key,Rect2(r.position.x+43,r.position.y,50,49))
		hybrid_text(Rect2(r.position.x+3,r.position.y+48,r.size.x-6,22),loc(key.to_upper()),14,DARK,false)
		home_skin("green",Rect2(r.end.x-29,r.position.y+2,27,25))
		hybrid_text(Rect2(r.end.x-29,r.position.y+2,27,25),str(int(player.state[key])),15)
		hybrid_click(r,func():
			shop_page=0
			nav("shop"),p)
	hybrid_text(Rect2(20,936,500,20),loc("Version "+str(ProjectSettings.get_setting("application/config/version"))),15)

func home():
	if hybrid_atlas!=null:
		hybrid_ui.show()
		hybrid_home()
		return
	# Open workshop scene instead of a redundant heading over the logo.
	world3d.ui_surface(Rect2(18,18,219,58),Color("#6b3526"),25)
	world3d.ui_icon("lives",Rect2(23,23,45,45),0.45)
	timer_label=world3d.ui_text(Rect2(68,19,125,56),life_text(),22,CREAM,0.45)
	button(Rect2(195,27,34,36),"+",COLS[2],func():nav("shop"),true,25)
	world3d.ui_surface(Rect2(285,18,237,58),Color("#69431f"),25)
	world3d.ui_icon("coin",Rect2(292,24,44,44),0.45)
	world3d.ui_text(Rect2(336,19,138,56),str(int(player.state.coins)),26,GOLD,0.45)
	button(Rect2(480,27,34,36),"+",COLS[2],func():nav("shop"),true,25)
	button(Rect2(65,465,410,83),"▶  "+loc("PLAY")+"  "+str(int(player.state.level)) if player.state.level<=10 else "REPLAY LEVELS",Color("#56b900"),func():start(int(player.state.level)) if player.state.level<=10 else nav("levels"),true,35)
	home_tile(Rect2(18,562,119,94),"LEVELS","levels",COLS[0],func():nav("levels"))
	home_tile(Rect2(146,562,119,94),"SHOP","shop",COLS[1],func():nav("shop"))
	home_tile(Rect2(274,562,119,94),"DAILY","chest",COLS[3],func():nav("daily"))
	home_tile(Rect2(402,562,119,94),"SETTINGS","settings",COLS[0],func():nav("settings"))
	panel(Rect2(22,667,496,70),Color("#e2bd83"),17)
	world3d.ui_icon("levels",Rect2(29,676,48,48),0.43)
	world3d.ui_text(Rect2(82,672,320,28),str(maxi(0,int(player.state.level)-1))+" / 10",23,DARK,0.46)
	world3d.workshop_progress(Rect2(83,706,327,17),maxi(0,int(player.state.level)-1),10)
	world3d.ui_icon("chest",Rect2(445,676,53,53),0.43)
	compact_nav(Rect2(22,750,153,45),"RANKING","ranking",Color("#805630"),func():nav("ranking"))
	compact_nav(Rect2(193,750,153,45),"ACHIEVEMENTS","chest",Color("#805630"),func():nav("stats"))
	compact_nav(Rect2(364,750,154,45),"PROFILE","profile",Color("#805630"),func():nav("profile"))
	var nickname: String="Google" if account.signed_in() and player.state.profile.nickname=="Guest" else str(player.state.profile.nickname)
	label(Rect2(22,798,496,24),nickname,17,CREAM)
	panel(Rect2(22,827,496,99),Color("#564254"),19)
	label(Rect2(28,828,484,25),"BOOSTERS",18,GOLD)
	for i in range(3):
		var key: String=["magnet","hammer","shuffle"][i]
		var rect:=Rect2(36+i*161,856,146,59)
		touch_target(rect,func():
			shop_page=0
			nav("shop"))
		world3d.ui_surface(rect,Color("#e7c28a"),16,0.10)
		world3d.ui_icon(key,Rect2(rect.position.x+5,rect.position.y+6,48,48),0.43)
		world3d.ui_text(Rect2(rect.position.x+58,rect.position.y+2,83,34),loc(key.to_upper()),15,DARK,0.48)
		world3d.ui_text(Rect2(rect.position.x+58,rect.position.y+29,83,26),"×"+str(int(player.state[key])),19,DARK,0.48)
	label(Rect2(20,934,500,20),"Version "+str(ProjectSettings.get_setting("application/config/version")),16)

func levels():
	header("WORKSHOP MAP")
	# A recessed physical board and serpentine brass route, not floating buttons.
	var backing:=world3d.mesh(world3d.panel_nodes,world3d.rounded_mesh(494,718,27,0.24),Color("#80512c"),BoltWorld3D.point(Vector2(270,459),2.55))
	world3d.wood_finish(backing,Color("#80512c"))
	var rim:=world3d.mesh(world3d.panel_nodes,world3d.rounded_mesh(480,704,24,0.10),Color("#bc914f"),BoltWorld3D.point(Vector2(270,459),2.70))
	world3d.polish(rim,Color("#bc914f"),0.25,0.75)
	var inset:=world3d.mesh(world3d.panel_nodes,world3d.rounded_mesh(465,689,22,0.12),Color("#6c452c"),BoltWorld3D.point(Vector2(270,459),2.80))
	world3d.wood_finish(inset,Color("#755031"))
	var route: Array=[]
	for i in range(10):
		var row:=i/2
		var left: bool=(i%2==0)==(row%2==0)
		route.append(Vector2(141 if left else 399,166+row*146))
	var current:=int(player.state.level)
	for i in range(9):
		var from: Vector2=route[i]
		var to: Vector2=route[i+1]
		var length:=from.distance_to(to)
		var reached:=i+2<=current
		var tint:=Color("#efc46e") if reached else Color("#a88a61")
		var rail:=world3d.mesh(world3d.panel_nodes,world3d.rounded_mesh(length,15,7,0.09),Color("#432d20"),BoltWorld3D.point((from+to)/2,2.98))
		world3d.polish(rail,Color("#432d20"),0.12)
		rail.rotation.z=-from.angle_to_point(to)
		var beam:=world3d.mesh(world3d.panel_nodes,world3d.rounded_mesh(length-4,7,3,0.06),tint,BoltWorld3D.point((from+to)/2,3.06))
		world3d.polish(beam,tint,0.32,0.7 if reached else 0.0)
		beam.rotation.z=rail.rotation.z
	for i in range(10):
		var id:=i+1
		var c: Vector2=route[i]
		var unlocked: bool=id<=current
		var complete: bool=id<current
		var r:=Rect2(c-Vector2(88,39),Vector2(176,78))
		var tint:=Color("#4e883a") if complete else (COLS[0] if unlocked else Color("#634c3c"))
		touch_target(r,func():start(id),unlocked)
		world3d.ui_button_face(r,tint,0.10)
		var medallion:=Rect2(r.position+Vector2(10,10),Vector2(58,58))
		world3d.ui_surface(medallion,Color("#f0cf8c") if unlocked else Color("#9a8467"),29,0.29)
		world3d.ui_text(medallion,str(id),29,DARK,0.60)
		world3d.ui_text(Rect2(r.position+Vector2(70,0),Vector2(98,78)),loc("PLAY" if unlocked else "LOCK") if not complete else "✓",23,CREAM if unlocked else Color("#e2c9a5"),0.44)
	world3d.workshop_progress(Rect2(70,834,400,12),maxi(0,current-1),10)
	button(Rect2(30,855,480,70),"HOME",WOOD,func():nav("home"))

func buy(k: String,price: int,hours: int=0):
	var in_game_store:=screen=="game" and game_store_open and not ranked_attempt and round!=null and round.status=="playing"
	if screen!="shop" and not in_game_store:return
	if in_game_store and not BoltPlayer.ITEM_PRICES.has(k):return
	if k=="word":
		if price!=player.word_price():return
		buy_word(false)
		return
	if k=="infinite":
		if not BoltPlayer.TIME_PRICES.has(hours) or int(BoltPlayer.TIME_PRICES[hours])!=price:return
		if not player.buy_infinite(hours,player.now()):return
	else:
		if not BoltPlayer.ITEM_PRICES.has(k) or int(BoltPlayer.ITEM_PRICES[k])!=price:return
		if not player.purchase_item(k):return
	player.save()
	audio.effect("coin")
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
		2:items=[["Extra word "+str(mini(4,int(player.state.slots)+1)),"word",2500 if player.state.slots==2 else 5000,0]]
	for i in range(items.size()):
		var item: Array=items[i]
		var key: String=item[1]
		var x:=25+(i%2)*250
		var y:=164+(i/2)*164
		if shop_page==1:y+=110
		if shop_page==2:
			x=150
			y=475
		panel(Rect2(x,y,240,155),Color("#e9cfa0"),20)
		world3d.ui_surface(Rect2(x+12,y+7,216,70),Color("#65442e"),15,0.025)
		world3d.ui_icon(key,Rect2(x+82,y+3,76,76),0.43)
		var title: String=item[0]
		if shop_page==0:title+="  ×"+str(int(player.state[key]))
		label(Rect2(x+5,y+76,230,28),title,22,Color("#302018"))
		var enabled: bool=player.state.coins>=item[2] and (key!="word" or player.state.slots<4) and (key!="lives" or player.state.lives<5)
		button(Rect2(x+17,y+106,206,41),"OWNED" if key=="word" and player.state.slots>=4 else ("FULL" if key=="lives" and player.state.lives>=5 else str(item[2])),COLS[2],func():buy(item[1],item[2],item[3]),enabled,20)
		world3d.ui_icon("coin",Rect2(x+24,y+112,29,29),0.46)
	if shop_page==1:
		panel(Rect2(25,164,490,96),WOOD,16)
		for i in range(5):
			world3d.ui_icon("lives",Rect2(50+i*50,180,42,42),0.38)
		label(Rect2(310,171,195,38),life_text(),22,GOLD)
		label(Rect2(310,213,195,30),"LIVES",18,CREAM)
		panel(Rect2(25,610,490,196),WOOD,18)
		world3d.ui_icon("infinite",Rect2(227,621,86,86),0.38)
		label(Rect2(35,712,470,34),"UNLIMITED LIVES",23,GOLD)
		label(Rect2(35,754,470,34),"6 / 12 / 24 h",22,CREAM)
	elif shop_page==2:
		panel(Rect2(25,164,490,292),WOOD,18)
		label(Rect2(35,174,470,40),"PERMANENT WORD FRAMES",25,GOLD)
		for i in range(4):
			var r:=Rect2(45+(i%2)*232,225+(i/2)*86,218,73)
			var unlocked: bool=i<int(player.state.slots)
			world3d.ui_surface(r,COLS[i] if unlocked else DARK,12,0.12)
			world3d.ui_text(Rect2(r.position+Vector2(4,3),Vector2(r.size.x-8,28)),"WORD "+str(i+1),18,CREAM,0.46)
			for j in range(4):
				var tile:=Rect2(r.position+Vector2(31+j*40,35),Vector2(35,29))
				world3d.ui_surface(tile,CREAM if unlocked else Color("#75563d"),5,0.25)
				world3d.ui_text(tile,"·" if unlocked else "—",18,DARK if unlocked else CREAM,0.54)
		label(Rect2(35,410,470,36),str(int(player.state.slots))+" / 4",23,GOLD)
		panel(Rect2(40,651,460,148),WOOD,18)
		label(Rect2(50,667,440,40),"PERMANENT UPGRADE",22,GOLD)
		label(Rect2(50,715,440,35),"KEEP YOUR EXTRA FRAME",20,CREAM)
		label(Rect2(50,753,440,30),"2 → 3 → 4",21,GOLD)
	button(Rect2(30,850,480,75),"HOME",WOOD,func():nav("home"))

func frame(i: int,r: Rect2):
	if i < round.active.size():
		var a: Dictionary = round.active[i]
		if world3d.game_model_atlas!=null:
			world3d.game_skin(["word_blue","word_purple","word_teal","word_orange"][i],r)
		else:
			world3d.ui_button_face(r,[COLS[0],COLS[1],Color("#12aaac"),COLS[3]][i],0.0)
		world3d.ui_text(Rect2(r.position+Vector2(11,8),Vector2(r.size.x-22,36)),a.word,20,CREAM,0.42)
		var n: int = a.word.length()
		for j in range(n):
			var q:=word_cell_rect(r,n,j)
			if world3d.game_model_atlas!=null:
				world3d.game_skin("cell_cream",q,Color.WHITE,0.20)
			else:socket(q,true)
			world3d.ui_text(q,a.word.substr(j,1) if a.filled[j] else "–",23,Color("#342315") if a.filled[j] else Color("#62523d"),0.67)
	elif i>=round.slots and ranked_attempt:
		panel(r,DARK)
		label(r,"RANKED LOCKED",18,GOLD)
	elif i>=round.slots:
		var price := 2500 if i==2 else 5000
		var enabled: bool=i==round.slots and player.state.coins>=price and round.status=="playing" and not busy and not leave_confirm and not more_boosters and not game_settings_open and not game_store_open
		touch_target(r,func():buy_word(true),enabled)
		world3d.ui_button_face(r,WOOD if enabled else Color("#695343"))
		world3d.ui_text(Rect2(r.position+Vector2(0,8),Vector2(r.size.x,35)),"+",32,GOLD,0.42)
		world3d.ui_text(Rect2(r.position+Vector2(0,45),Vector2(r.size.x,23)),loc("WORDS"),14,CREAM,0.42)
		world3d.ui_icon("coin",Rect2(r.position+Vector2(15,73),Vector2(21,21)),0.44)
		world3d.ui_text(Rect2(r.position+Vector2(38,70),Vector2(r.size.x-41,26)),str(price),17,GOLD,0.45)
	else:
		panel(r,DARK)
		label(r,"COMPLETE",18,GOLD)

func show_more():
	if ranked_attempt:return
	if busy or round==null or round.status!="playing" or leave_confirm:return
	more_boosters=true
	render()

func hide_more():
	more_boosters=false
	render()

func choose_tool(key: String):
	if not more_boosters or busy or round==null or round.status!="playing":return
	more_boosters=false
	use_booster(key)
	if not busy:render()

func cancel_hammer():
	hammer_mode=false
	notice=""
	render()

func show_leave():
	if busy or round==null or round.status!="playing":return
	leave_confirm = true
	render()

func hide_leave():
	leave_confirm = false
	render()

func confirm_leave():
	leave_confirm = false
	end_attempt(false)

# Real pointer input is resolved against current projected 3D screw centers,
# rather than overlapping rectangular buttons with arbitrary draw-order priority.
func _unhandled_input(event: InputEvent):
	if screen!="game" or round==null or busy or leave_confirm or more_boosters or game_settings_open or game_store_open or round.status!="playing":return
	var pos:=Vector2.ZERO
	if event is InputEventScreenTouch:
		if not event.pressed:return
		# Godot also emulates mouse from touch; consume the native event once.
		pos=event.position
	elif event is InputEventMouseButton:
		if not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT:return
		if event.device==InputEvent.DEVICE_ID_EMULATION:return
		pos=event.position
	else:return
	var logical: Vector2=get_global_transform_with_canvas().affine_inverse()*pos
	var id:=world3d.pick_screw(world3d.board_position(logical),round,not ranked_attempt)
	if id!="":
		get_viewport().set_input_as_handled()
		tap(id)

# The same scene chrome is used for every level; only round state and board differ.
func game_hud_art(key: String,r: Rect2,fit: bool=false) -> TextureRect:
	var tex:=AtlasTexture.new()
	tex.atlas=world3d.game_model_atlas
	tex.region=BoltWorld3D.GAME_MODEL_REGIONS[key]
	tex.filter_clip=true
	var art:=hybrid_rendered_asset(tex,r,"GameHUD_"+key)
	if fit:art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return art

func game_hud_text(r: Rect2,value: String,fs: int,color: Color=CREAM,outlined: bool=false) -> Label:
	var t:=hybrid_text(r,value,fs,color,outlined)
	t.clip_text=true
	t.label_settings.outline_size=2 if outlined else 0
	t.position=r.position
	t.size=r.size
	return t

func game_hud_button(r: Rect2,callback: Callable,art: Control,enabled: bool=true):
	var b:=touch_target(r,callback,enabled)
	art.modulate=Color.WHITE if enabled else Color(0.72,0.72,0.72)
	b.button_down.connect(func():
		audio.effect("tap")
		if is_instance_valid(art):art.modulate=Color(0.82,0.82,0.82)
		request_viewport_frame())
	b.button_up.connect(func():
		if is_instance_valid(art):art.modulate=Color.WHITE
		request_viewport_frame())

func open_game_shop():
	game_store_open=true
	render()

func game_hud_word(i: int,r: Rect2):
	var colors: Array=["word_blue","word_purple","word_teal","word_orange"]
	var art:=game_hud_art(colors[i],r)
	if i<round.active.size():
		var a: Dictionary=round.active[i]
		game_hud_text(Rect2(r.position+Vector2(5,5),Vector2(r.size.x-10,32)),a.word,19,CREAM,true)
		for j in range(a.word.length()):
			var q:=word_cell_rect(r,a.word.length(),j)
			# The original cream tile has a transparent centre after extraction.
			# Restore only the centre under its existing beveled artwork.
			hybrid_plate(q.grow(-2),Color("#fff1ce"),Color("#f1d7a5"),4)
			game_hud_art("cell_cream",q)
			game_hud_text(q,a.word.substr(j,1) if a.filled[j] else "_",20,Color("#37271e"))
	elif i>=round.slots:
		var price:=2500 if i==2 else 5000
		var enabled: bool=not ranked_attempt and i==round.slots and player.state.coins>=price and round.status=="playing" and not busy and not leave_confirm and not more_boosters and not game_settings_open and not game_store_open
		if ranked_attempt:
			game_hud_text(r,loc("RANKED LOCKED"),14,CREAM,true)
		else:
			game_hud_text(Rect2(r.position+Vector2(0,3),Vector2(r.size.x,33)),"+",30,GOLD,true)
			game_hud_text(Rect2(r.position+Vector2(0,34),Vector2(r.size.x,22)),loc("WORDS"),13,CREAM,true)
			game_hud_text(Rect2(r.position+Vector2(0,55),Vector2(r.size.x,26)),str(price),19,GOLD,true)
		game_hud_button(r,func():buy_word(true),art,enabled)
	else:
		game_hud_text(r,loc("COMPLETE"),15,CREAM,true)

func shared_game_hud(play: bool):
	# Use the supplied artwork directly on the canvas instead of tessellating
	# letters into 3D meshes. Controls are independent of the physical puzzle.
	hybrid_ui.show()
	var pause_r:=Rect2(8,14,48,48)
	var pause_art:=game_hud_art("round_blue",pause_r)
	game_hud_art("pause",Rect2(21,25,22,26),true)
	game_hud_button(pause_r,show_leave,pause_art,play)
	var settings_r:=Rect2(484,14,48,48)
	var settings_art:=game_hud_art("round_blue",settings_r)
	game_hud_art("settings",Rect2(495,25,26,26),true)
	game_hud_button(settings_r,func():
		game_settings_open=true
		render(),settings_art,play)
	if world3d.logo_art!=null:
		var logo:=hybrid_rendered_asset(world3d.logo_art,Rect2(174,0,192,78),"GameHUD_logo")
		logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	elif full_menu_atlas!=null:
		full_menu_art("logo",Rect2(174,6,192,70),"GameHUD_logo")
	if approved_menu_atlas!=null:
		approved_art("counter_l",Rect2(57,19,116,40),"GameHUD_lives")
		approved_art("counter_r",Rect2(367,19,116,40),"GameHUD_coins")
	else:
		game_hud_art("counter",Rect2(57,21,116,37))
		game_hud_art("heart",Rect2(59,24,29,29),true)
		game_hud_art("counter",Rect2(367,21,116,37))
		game_hud_art("energy",Rect2(370,24,28,28),true)
	hybrid_timer=game_hud_text(Rect2(83,19,67,40),life_text().trim_prefix("♥ "),15,CREAM)
	game_hud_text(Rect2(392,19,68,40),str(int(player.state.coins)),20,CREAM)
	touch_target(Rect2(144,14,31,48),open_game_shop,play and not ranked_attempt)
	touch_target(Rect2(454,14,31,48),open_game_shop,play and not ranked_attempt)
	game_hud_art("level",Rect2(160,82,220,39))
	game_hud_text(Rect2(180,82,180,39),loc("RANKED LEVEL "+str(level_id) if ranked_attempt else ("DAILY PUZZLE" if daily_date>=0 else "LEVEL "+str(level_id))),24,Color("#34271d"))
	game_hud_art("words_panel",Rect2(10,124,520,127))
	game_hud_art("word_count",Rect2(18,132,72,99))
	game_hud_text(Rect2(21,171,66,20),loc("WORDS"),13,DARK)
	game_hud_text(Rect2(20,190,68,30),str(round.completed)+"/"+str(round.data.words.size()),23,DARK)
	for i in range(4):
		game_hud_word(i,word_frame_rect(i))
	for i in range(round.data.words.size()):
		var px:=270.0+(float(i)-(float(round.data.words.size())-1.0)/2.0)*13.0
		game_hud_art("dot_gold" if i<round.completed else "dot_gray",Rect2(px-5,234,10,10),true)
	game_hud_art("reserve_panel",Rect2(45,737,450,80))
	game_hud_text(Rect2(62,740,416,18),loc("RESERVE")+"  "+str(round.reserve.size())+"/"+str(round.capacity),13,CREAM,true)
	for i in range(round.capacity):
		var r:=reserve_cell_rect(round.capacity,i)
		var filled: bool=i<round.reserve.size()
		var danger: bool=i==round.capacity-1
		game_hud_art("cell_gold" if filled else "cell_empty",r)
		game_hud_text(r,round.reserve[i] if filled else ("!" if danger else ""),26,DARK if filled else CREAM)
	for i in range(7):
		var key: String=["shop","undo","hint","hammer","magnet","shuffle","extra"][i]
		var r:=Rect2(12+i*74,839,68,72)
		var tile:=game_hud_art(["button_blue","button_blue","button_orange","button_pink","button_purple","button_green","button_blue"][i],r)
		if key=="shop":
			game_hud_art("shop",Rect2(r.position+Vector2(10,5),Vector2(48,47)),true)
			game_hud_text(Rect2(r.position+Vector2(3,49),Vector2(62,18)),loc("SHOP"),12,CREAM,true)
			game_hud_button(r,open_game_shop,tile,play and not ranked_attempt)
			continue
		var usable: bool=play and not ranked_attempt and int(player.state[key])>0
		if key=="extra":usable=usable and round.capacity<6
		if key=="hint":usable=usable and (hint_target=="" or not round.available(hint_target))
		if key=="undo":usable=usable and not undo_state.is_empty()
		game_hud_art(key,Rect2(r.position+Vector2(8,5),Vector2(52,52)),true)
		var badge:=Rect2(r.end-Vector2(26,23),Vector2(26,23))
		game_hud_art("badge",badge,true)
		game_hud_text(badge,str(int(player.state[key])),16,DARK)
		game_hud_button(r,func():use_booster(key),tile,usable)
	# Modal dialogs are still 3D; hide this canvas while they are open so
	# the dialog and its controls are never covered by the shared HUD.
	hybrid_ui.visible=round.status=="playing" and not leave_confirm and not more_boosters and not game_settings_open and not game_store_open

func legacy_game_hud(play: bool):
	world3d.rendered_game_logo(Rect2(173,1,194,77))
	touch_target(Rect2(8,15,46,48),show_leave,play)
	world3d.game_skin("round_blue",Rect2(8,15,46,48))
	world3d.ui_icon("pause",Rect2(14,21,34,36),0.43)
	world3d.game_skin("counter",Rect2(57,22,113,39))
	world3d.ui_icon("lives",Rect2(59,26,30,30),0.45)
	timer_label=world3d.ui_text(Rect2(88,22,81,39),life_text().trim_prefix("♥ "),19,CREAM,0.45)
	world3d.game_skin("counter",Rect2(370,22,115,39))
	world3d.ui_icon("coin",Rect2(371,26,30,30),0.45)
	world3d.ui_text(Rect2(400,22,85,39),str(int(player.state.coins)),19,GOLD,0.45)
	touch_target(Rect2(486,15,46,48),func():
		game_settings_open=true
		render(),play)
	world3d.game_skin("round_blue",Rect2(486,15,46,48))
	world3d.ui_icon("settings",Rect2(491,21,36,36),0.43)
	world3d.game_skin("level",Rect2(160,78,220,39))
	world3d.ui_text(Rect2(163,78,214,39),loc("RANKED LEVEL "+str(level_id) if ranked_attempt else ("DAILY PUZZLE" if daily_date>=0 else "LEVEL "+str(level_id))),25,DARK,0.42)
	world3d.game_skin("words_panel",Rect2(10,119,520,158),Color.WHITE,-0.30)
	world3d.game_skin("word_count",Rect2(18,137,70,105))
	world3d.ui_text(Rect2(20,178,66,22),loc("WORDS"),13,DARK,0.42)
	world3d.ui_text(Rect2(20,201,66,32),str(round.completed)+"/"+str(round.data.words.size()),22,DARK,0.42)
	for i in range(4):
		frame(i,word_frame_rect(i))
	for i in range(round.data.words.size()):
		var px:=270.0+(float(i)-(float(round.data.words.size())-1.0)/2.0)*13.0
		world3d.game_skin("dot_gold" if i<round.completed else "dot_gray",Rect2(px-5,251,10,10),Color.WHITE,.35,true)


	world3d.game_skin("reserve_panel",Rect2(45,737,450,80))
	world3d.ui_text(Rect2(62,738,416,18),loc("RESERVE")+"  "+str(round.reserve.size())+"/"+str(round.capacity),13,CREAM,0.42)
	for i in range(round.capacity):
		var r:=reserve_cell_rect(round.capacity,i)
		var filled: bool=i<round.reserve.size()
		var danger: bool=i==round.capacity-1
		world3d.game_skin("cell_gold" if filled else "cell_empty",r,Color.WHITE,0.20)
		world3d.ui_text(r,round.reserve[i] if filled else ("!" if danger else ""),27,DARK if filled else CREAM,0.57)
	# Shop and the five direct tools plus reserve expansion.
	for i in range(7):
		var k: String=["shop","undo","hint","hammer","magnet","shuffle","extra"][i]
		if k=="shop":
			var shop_rect:=Rect2(12,839,68,72)
			touch_target(shop_rect,func():
				game_store_open=true
				render(),play and not ranked_attempt)
			world3d.game_skin("button_blue",shop_rect,Color.WHITE if play and not ranked_attempt else Color(0.65,0.65,0.65))
			world3d.ui_icon("shop",Rect2(22,843,48,43),0.43)
			world3d.ui_text(Rect2(12,889,68,18),loc("SHOP"),12,CREAM,0.48)
			continue
		var usable: bool=play and not ranked_attempt and player.state[k]>0
		if k=="extra":usable=usable and round.capacity<6
		if k=="clear":usable=usable and not round.reserve.is_empty()
		if k=="hint":usable=usable and (hint_target=="" or not round.available(hint_target))
		if k=="undo":usable=usable and not undo_state.is_empty()
		var r:=Rect2(12+i*74,839,68,72)
		var tint: Color=[COLS[0],COLS[0],COLS[3],COLS[4],COLS[1],COLS[2],COLS[0]][i]
		touch_target(r,func():use_booster(k),usable)
		world3d.game_skin(["button_blue","button_blue","button_orange","button_pink","button_purple","button_green","button_blue"][i],r,Color.WHITE if usable else Color(0.65,0.65,0.65),0.10)
		world3d.ui_icon(k,Rect2(r.position+Vector2(8,6),Vector2(52,52)),0.43)
		var counter:=Rect2(r.end-Vector2(28,24),Vector2(28,24))
		world3d.game_skin("badge",counter,Color.WHITE,0.48,true)
		world3d.ui_text(counter,str(int(player.state[k])),17,DARK,0.73)


func game_screen():
	var play:=round.status=="playing" and not busy and not leave_confirm and not more_boosters and not game_settings_open and not game_store_open
	if world3d.game_model_atlas!=null:
		shared_game_hud(play)
	else:
		legacy_game_hud(play)
	world3d.mark_hint(hint_target if round.status=="playing" else "",bool(player.state.settings.reduced))
	if hammer_mode:
		button(Rect2(150,898,240,42),"CANCEL HAMMER",WOOD,cancel_hammer,play,17)
	if more_boosters and round.status=="playing":
		world3d.hud_depth=4.4
		dialog_shell(Rect2(45,318,450,350),Color("#385e79"))
		label(Rect2(60,331,420,48),"WORKSHOP TOOLS",27,CREAM)
		for i in range(4):
			var key: String=["undo","shuffle","hammer","clear"][i]
			button(Rect2(72,380+i*50,396,44),key.to_upper()+"  ×"+str(int(player.state[key])),COLS[i],func():choose_tool(key),player.state[key]>0 and (key!="undo" or not undo_state.is_empty()) and (key!="clear" or not round.reserve.is_empty()),18)
		button(Rect2(72,589,396,55),"BACK",WOOD,hide_more)
	if game_settings_open and round.status=="playing":
		world3d.hud_depth=4.4
		dialog_shell(Rect2(35,270,470,420),Color("#385e79"))
		label(Rect2(48,282,444,45),"SETTINGS",25)
		var keys: Array=["music","sfx","vibration","quality","language"]
		for i in range(keys.size()):
			var key: String=keys[i]
			var value=player.state.settings[key]
			var title: String=loc(["MUSIC","SOUND EFFECTS","VIBRATION","GRAPHICS","LANGUAGE"][i])
			var shown: String=loc("ON" if value else "OFF") if value is bool else str(int(value))+"%" if value is float or value is int else loc(str(value))
			if key=="language":shown="УКРАЇНСЬКА" if value=="uk" else "ENGLISH"
			label(Rect2(50,340+i*50,222,43),title,18)
			button(Rect2(278,340+i*50,210,43),shown,COLS[i],func():cycle_setting(key),true,17)
		button(Rect2(65,615,410,55),"KEEP PLAYING",COLS[2],func():
			game_settings_open=false
			render())
	if game_store_open and round.status=="playing":
		world3d.hud_depth=4.4
		dialog_shell(Rect2(25,260,490,450),Color("#385e79"))
		label(Rect2(40,273,460,44),"SHOP",25)
		var keys: Array=["hint","undo","hammer","magnet","shuffle","clear","extra","rescue"]
		for i in range(keys.size()):
			var key: String=keys[i]
			var price: int=BoltPlayer.ITEM_PRICES[key]
			var r:=Rect2(40+(i%2)*232,329+(i/2)*76,224,69)
			panel(r,Color("#e5bf83"),12)
			world3d.ui_icon(key,Rect2(r.position+Vector2(7,9),Vector2(48,48)),0.43)
			label(Rect2(r.position+Vector2(56,2),Vector2(164,26)),key.to_upper()+" ×"+str(int(player.state[key])),14,DARK)
			button(Rect2(r.position+Vector2(61,32),Vector2(153,33)),str(price),COLS[2],func():buy(key,price),player.state.coins>=price,16)
		button(Rect2(65,645,410,50),"KEEP PLAYING",COLS[2],func():
			game_store_open=false
			render())
	if leave_confirm and round.status=="playing":
		world3d.hud_depth=4.4
		dialog_shell(Rect2(45,325,450,300),Color("#96543a"))
		world3d.ui_icon("lives",Rect2(246,340,48,48),0.43)
		label(Rect2(50,392,440,40),"Leave? One life may be lost.",22)
		button(Rect2(75,435,390,65),"KEEP PLAYING",COLS[2],hide_leave)
		button(Rect2(75,510,390,65),"LEAVE",COLS[3],confirm_leave)
		button(Rect2(75,580,390,36),"MORE TOOLS",WOOD,func():
			leave_confirm=false
			show_more(),not ranked_attempt,17)
	if round.status=="won":
		world3d.hud_depth=4.4
		dialog_shell(Rect2(45,306,450,329),Color("#468044"))
		world3d.ui_trophy(Rect2(224,315,92,70))
		label(Rect2(45,390,450,40),"LEVEL COMPLETE!",28,GOLD)
		label(Rect2(45,433,450,39),("DAILY REWARD +" +str(100+posmod(daily_date,5)*50) if daily_date>=0 else "+"+str(int(round.data.reward)+(0 if round.ever_reserved else 25))+" COINS") if credited else "REPLAY COMPLETE",24)
		button(Rect2(75,475,390,65),"NEXT LEVEL" if daily_date<0 and level_id<10 else "HOME",COLS[2],func():start(level_id+1,-1,ranked_attempt) if daily_date<0 and level_id<10 and level_id+1<=player.state.level else end_attempt(false))
		if daily_date<0 and level_id<10:
			button(Rect2(75,550,390,60),"HOME",COLS[0],func():end_attempt(false))
	elif round.status=="lost":
		world3d.hud_depth=4.4
		dialog_shell(Rect2(45,290,450,400),Color("#9c4438"))
		world3d.ui_icon("rescue",Rect2(240,301,60,60),0.45)
		label(Rect2(45,362,450,36),"RESERVE FULL!",29,GOLD)
		button(Rect2(75,400,390,65),"SECOND CHANCE" if player.state.rescue>0 else "RESCUE 250 COINS",COLS[3],rescue,not ranked_attempt and (player.state.rescue>0 or player.state.coins>=250))
		button(Rect2(75,480,390,65),"TRY AGAIN",COLS[2],func():end_attempt(true))
		button(Rect2(75,560,390,54),"UNDO" if not ranked_attempt and player.state.undo>0 and not undo_state.is_empty() else "HOME",COLS[0],use_undo if not ranked_attempt and player.state.undo>0 and not undo_state.is_empty() else func():end_attempt(false))

func claim_bonus():
	if player.claim_daily(player.now()):
		audio.effect("chest")
		player.save()
		notice="Reward collected"
		render()

func daily():
	header("DAILY WORKSHOP")
	var rewards: Array=["50 COINS","100 COINS","HINT","150 COINS","2 TOOLS","250 COINS","CHEST"]
	for i in range(7):
		var pos:=Vector2(30+(i%3)*165,120+(i/3)*115)
		var claimed:=i<int(player.state.daily_index)%7
		panel(Rect2(pos,Vector2(155,102)),COLS[2] if claimed else WOOD)
		label(Rect2(pos,Vector2(155,35)),"DAY "+str(i+1),19,GOLD)
		world3d.ui_icon("chest" if i==6 else ("hint" if i==2 or i==4 else "coin"),Rect2(pos+Vector2(51,34),Vector2(50,50)))
		label(Rect2(pos+Vector2(0,78),Vector2(155,22)),("CLAIMED" if claimed else rewards[i]),15)
	button(Rect2(30,477,480,68),"CLAIM REWARD" if player.daily_available(player.now()) else "REWARD CLAIMED",COLS[2],claim_bonus,player.daily_available(player.now()))
	var today:=player.day(player.now())
	panel(Rect2(30,570,480,205),WOOD)
	label(Rect2(35,580,470,48),"DAILY PUZZLE",27,GOLD)
	label(Rect2(35,630,470,42),"STREAK "+str(int(player.state.daily_streak))+"  •  REWARD "+str(100+posmod(today,5)*50),19)
	button(Rect2(55,690,430,65),"PLAY DAILY" if today>int(player.state.daily_won_day) else "COMPLETED TODAY",COLS[0],func():start(player.daily_level(today),today),today>int(player.state.daily_won_day))
	button(Rect2(30,850,480,75),"HOME",WOOD,func():nav("home"))

func stats():
	header("ACHIEVEMENTS")
	button(Rect2(22,108,245,50),"ACHIEVEMENTS",COLS[2] if stats_page==0 else WOOD,func():switch_stats(0),true,19)
	button(Rect2(273,108,245,50),"STATISTICS",COLS[2] if stats_page==1 else WOOD,func():switch_stats(1),true,19)
	if stats_page==0:
		var goals: Array=[["first","FIRST LEVEL"],["ten","10 LEVELS"],["fifty","50 LEVELS"],["hundred","100 LEVELS"],["fivehundred","500 LEVELS"],["words","100 WORDS"],["bolts","1000 SCREWS"],["streak","10 WIN STREAK"],["hard","HARD / NO TOOLS"],["clean","NO RESERVE"],["four","4 WORD FRAMES"],["daily","7 DAILY PUZZLES"]]
		for i in range(goals.size()):
			var row: Array=goals[i]
			var pos:=Vector2(25+(i%2)*250,172+(i/2)*108)
			var unlocked: bool=player.state.achievements.has(row[0])
			panel(Rect2(pos,Vector2(240,98)),COLS[2] if unlocked else WOOD)
			world3d.ui_icon("ranking",Rect2(pos+Vector2(90,8),Vector2(56,56)))
			label(Rect2(pos+Vector2(0,62),Vector2(240,34)),row[1]+(" ✓" if unlocked else " •"),17,GOLD if unlocked else CREAM)
	else:
		var vals: Array=[["LEVELS",int(player.state.level)-1],["WINS",int(player.state.wins)],["LOSSES",int(player.state.losses)],["SUCCESS",str(player.success_rate())+"%"],["WORDS",int(player.state.words_total)],["SCREWS",int(player.state.bolts_total)],["COINS EARNED",int(player.state.earned)],["TOOLS USED",int(player.state.boosters_used)],["BEST STREAK",int(player.state.best_streak)],["PLAY TIME",str(int(player.state.play_seconds)/60)+" MIN"]]
		for i in range(vals.size()):
			var y:=175+i*62
			panel(Rect2(30,y,480,55),WOOD)
			label(Rect2(35,y,270,55),str(vals[i][0]),19)
			label(Rect2(310,y,185,55),str(vals[i][1]),23,GOLD)
	button(Rect2(30,850,480,75),"HOME",WOOD,func():nav("home"))

func switch_stats(index: int):
	stats_page=index
	render()

func apply_settings():
	var high: bool=player.state.settings.quality=="HIGH"
	viewport3d.msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	# Preserve the 540x960 coordinate space and 60 Hz physics on both modes.
	Engine.max_fps=60 if high else 30
	for child in world3d.get_children():
		if child is DirectionalLight3D:child.shadow_enabled=high and child.light_energy>0.7
	audio.configure(player.state.settings)

func cycle_setting(key: String):
	var value=player.state.settings[key]
	match key:
		"language":value="uk" if value=="en" else "en"
		"music","sfx":value=posmod(int(value)+20,120)
		"quality":value="LOW" if value=="HIGH" else "HIGH"
		"vibration","reduced":value=not bool(value)
	player.set_setting(key,value)
	player.save()
	apply_settings()
	render()

func settings_screen():
	header("SETTINGS")
	var items: Array=[["MUSIC","music"],["SOUND EFFECTS","sfx"],["VIBRATION","vibration"],["GRAPHICS","quality"],["REDUCED MOTION","reduced"],["LANGUAGE","language"]]
	for i in range(items.size()):
		var item: Array=items[i]
		var key: String=item[1]
		var value=player.state.settings[key]
		var display: String=("ON" if value else "OFF") if value is bool else str(value)+("%" if value is int or value is float else "")
		if key=="language":display="УКРАЇНСЬКА" if value=="uk" else "ENGLISH"
		var y:=135+i*94
		panel(Rect2(30,y,480,82),Color("#6e4b33"))
		world3d.ui_icon(key,Rect2(42,y+17,48,48),0.42)
		label(Rect2(96,y,213,82),item[0],22)
		var tint: Color=COLS[i]
		if value is bool:tint=Color("#4a963c") if value else Color("#794c3a")
		button(Rect2(320,y+7,180,68),display,tint,func():cycle_setting(key))
		if key=="music" or key=="sfx":
			var fraction:=clampf(float(value)/100.0,0.0,1.0)
			for j in range(5):
				var lit:=float(j+1)<=fraction*5.0+0.01
				var dot_color:=Color("#f5d474") if lit else Color("#473122")
				var meter:=world3d.cylinder(world3d.panel_nodes,0.033,0.024,BoltWorld3D.point(Vector2(378+j*16,y+62),world3d.hud_depth+0.44),dot_color,0.20)
				world3d.polish(meter,dot_color,0.15,0.2 if lit else 0.0)
	label(Rect2(30,711,480,45),"Version "+str(ProjectSettings.get_setting("application/config/version")),25,GOLD)
	button(Rect2(30,768,480,60),"PROFILE",COLS[1],func():nav("profile"))
	world3d.ui_icon("profile",Rect2(45,775,46,46),0.43)
	button(Rect2(30,850,480,75),"HOME",WOOD,func():nav("home"))

func begin_name():
	name_draft=String(player.state.profile.nickname)
	if name_draft=="Guest":name_draft=""
	edit_name=true
	name_error=""
	keyboard_uk=player.state.settings.get("language","en")=="uk"
	render()

func name_key(c: String):
	if name_draft.length()<16:
		name_draft+=c
		name_error=""
		render()

func name_delete():
	if not name_draft.is_empty():name_draft=name_draft.substr(0,name_draft.length()-1)
	render()

func name_language():
	keyboard_uk=not keyboard_uk
	render()

func save_name():
	if not player.set_profile(name_draft,int(player.state.profile.avatar)):
		name_error="NAME MUST BE 3–16 CHARACTERS"
		render()
		return
	player.save()
	edit_name=false
	name_error=""
	render()

func choose_avatar(id: int):
	if player.set_profile(String(player.state.profile.nickname),id):
		player.save()
		render()

func profile_screen():
	header("PROFILE")
	var id:=int(player.state.profile.avatar)
	world3d.avatar(id,Rect2(205,113,130,130),COLS)
	label(Rect2(30,250,480,36),"NICKNAME",19,GOLD)
	panel(Rect2(40,290,460,68),WOOD)
	world3d.ui_text(Rect2(40,290,460,68),name_draft+"|" if edit_name else loc(String(player.state.profile.nickname)),28,CREAM)
	if edit_name:
		var chars: String="АБВГҐДЕЄЖЗИІЇЙКЛМНОПРСТУФХЦЧШЩЬЮЯ0123456789" if keyboard_uk else "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
		for j in range(chars.length()):
			var c:=chars.substr(j,1)
			button(Rect2(26+(j%8)*61,377+(j/8)*56,56,51),c,COLS[j%6],func():name_key(c),true,23)
		button(Rect2(26,717,155,52),"EN / UA",WOOD,name_language,true,17)
		button(Rect2(190,717,155,52),"SPACE",WOOD,func():name_key(" "),true,17)
		button(Rect2(354,717,160,52),"DELETE",WOOD,name_delete,true,17)
		if name_error!="":label(Rect2(25,780,490,32),name_error,17,GOLD)
		button(Rect2(26,835,235,75),"SAVE",COLS[2],save_name)
		button(Rect2(279,835,235,75),"CANCEL",COLS[3],func():nav("profile"))
		return
	button(Rect2(40,368,460,58),"EDIT NAME",COLS[0],begin_name)
	world3d.ui_surface(Rect2(36,436,468,40),Color("#b08449"),12,0.04)
	world3d.ui_text(Rect2(40,438,460,36),loc("CHOOSE AVATAR"),21,DARK,0.40)
	for j in range(8):
		var pos:=Vector2(42+(j%4)*117,482+(j/4)*115)
		var choice:=j
		button(Rect2(pos,Vector2(105,105)),"",COLS[2] if id==j else WOOD,func():choose_avatar(choice))
		world3d.avatar(j,Rect2(pos+Vector2(8,8),Vector2(89,89)),COLS,0.51)
	button(Rect2(30,725,480,75),"ACCOUNT & CLOUD",COLS[1],func():nav("account"))
	button(Rect2(30,850,480,75),"HOME",WOOD,func():nav("home"))

func restore_online_account():
	if account_busy or not account.signed_in():return
	account_busy=true
	await refresh_account_data()
	account_busy=false
	online_message=account.status
	if screen in ["home","profile","account","ranking"]:render()

func reset_online_view():
	cloud_revision=-1
	cloud_snapshot={}
	cloud_pending=""
	verified_level=0
	own_rank=0
	ranking_rows=[]
	ranking_loaded=false

func open_pair():
	if account_busy:return
	account_busy=true
	render()
	var ok: bool
	if account.spark_mode:
		ok=await account.native_google_sign_in()
		if ok:
			reset_online_view()
			online_message=account.status
			await refresh_account_data()
	else:
		ok=await account.begin_pair()
		if ok:OS.shell_open(account.browser_link())
	account_busy=false
	if screen=="account":render()

func check_pair():
	if account_busy:return
	account_busy=true
	render()
	var ok:=await account.poll_pair()
	if ok:
		reset_online_view()
		online_message="CONNECTED"
		await refresh_account_data()
	account_busy=false
	if screen=="account":render()

func cancel_pair():
	account.cancel_pair()
	online_message=""
	render()

func reopen_pair():
	var url:=account.browser_link()
	if url!="":OS.shell_open(url)

func disconnect_account():
	account.sign_out()
	reset_online_view()
	online_message=""
	render()

func refresh_account_data():
	var result:=await account.api("/api/profile")
	if result.ok:verified_level=int(result.data.get("verifiedLevel",0))
	if not account.signed_in():
		reset_online_view()
		return
	var backup:=await account.api("/api/backup")
	cloud_revision=-1
	cloud_snapshot={}
	if backup.ok:
		cloud_revision=int(backup.data.get("revision",0))
		var remote=backup.data.get("state")
		cloud_snapshot=remote.duplicate(true) if remote is Dictionary else {}

func publish_profile():
	if account_busy or not account.signed_in():return
	account_busy=true
	render()
	var profile: Dictionary=player.state.profile.duplicate()
	if account.spark_mode:profile.level=clampi(int(player.state.level)-1,0,10)
	var result:=await account.api("/api/profile",HTTPClient.METHOD_POST,profile)
	online_message="PROFILE PUBLISHED" if result.ok else "CONNECTION FAILED"
	account_busy=false
	if screen=="account":render()

func refresh_cloud():
	if account_busy or not account.signed_in():return
	account_busy=true
	render()
	await refresh_account_data()
	online_message="CLOUD READY" if cloud_revision>=0 else "CONNECTION FAILED"
	account_busy=false
	if screen=="account":render()

func confirm_cloud(action: String):
	cloud_pending=action
	render()

func cancel_cloud():
	cloud_pending=""
	render()

func do_cloud():
	if account_busy or not account.signed_in() or cloud_pending=="":return
	var action:=cloud_pending
	cloud_pending=""
	account_busy=true
	render()
	if action=="download":
		# Fresh fetch avoids restoring stale data. A local recovery copy is written first.
		var response:=await account.api("/api/backup")
		if response.ok and response.data.get("state") is Dictionary and int(response.data.get("revision",-1))==cloud_revision:
			var ok:=player.import_backup(response.data.state)
			if ok:
				apply_settings()
				online_message="CLOUD RESTORED"
			else:online_message="INVALID BACKUP"
		else:online_message="BACKUP CONFLICT"
	elif action=="upload" and cloud_revision>=0:
		var snapshot:=player.state.duplicate(true)
		snapshot.erase("rank_proofs")
		snapshot.erase("economy_history")
		snapshot.session={}
		var result:=await account.api("/api/backup",HTTPClient.METHOD_POST,{"expectedRevision":cloud_revision,"state":snapshot})
		if result.ok:
			cloud_revision=int(result.data.get("revision",0))
			cloud_snapshot=snapshot
			online_message="CLOUD SAVED"
		else:
			cloud_revision=-1
			cloud_snapshot={}
			online_message="BACKUP CONFLICT" if result.code==409 else "CONNECTION FAILED"
	account_busy=false
	if screen=="account":render()

# Ranked replay gives upgraded players access to the same two-frame rules.
# Existing local proof evidence can still be submitted in sequence.
func next_ranked_level() -> int:
	for id in range(verified_level+1,11):
		if not player.state.rank_proofs.get(str(id)) is Array:return id if id<=int(player.state.level) else 0
	return 0

func start_ranked():
	if screen!="account" or account_busy or not account.signed_in() or account.spark_mode:return
	var target:=next_ranked_level()
	if target>0:start(target,-1,true)

func submit_proofs():
	if account_busy or not account.signed_in() or account.spark_mode:return
	account_busy=true
	render()
	await refresh_account_data()
	var previous:=verified_level
	for i in range(verified_level+1,11):
		var moves=player.state.rank_proofs.get(str(i))
		if not moves is Array:break
		var result:=await account.api("/api/clear",HTTPClient.METHOD_POST,{"level":i,"campaignRevision":3,"moves":moves})
		if not result.ok:
			# A rejected obsolete replay can be earned again. Network failures retain it.
			if result.code==400:
				player.state.rank_proofs.erase(str(i))
				player.save()
			break
		verified_level=int(result.data.get("verifiedLevel",verified_level))
		if verified_level<i:break
	online_message="RESULTS VERIFIED" if verified_level>previous else "NO NEW VERIFIED RESULTS"
	account_busy=false
	if screen=="account":render()

func account_screen():
	header("ACCOUNT & CLOUD")
	if not account.configured():
		world3d.avatar(int(player.state.profile.avatar),Rect2(200,155,140,140),COLS,0.44)
		panel(Rect2(38,325,464,178),WOOD,20)
		label(Rect2(48,337,444,65),account.status if account.spark_mode else "ONLINE SERVICE NOT CONNECTED",22,GOLD)
		label(Rect2(48,407,444,55),"GUEST MODE AVAILABLE",20)
	elif account.signed_in():
		label(Rect2(30,118,480,38),account.status,24,GOLD)
		label(Rect2(30,162,480,36),"UNVERIFIED RANKING" if account.spark_mode else "VERIFIED LEVEL "+str(verified_level),19)
		button(Rect2(35,211,470,60),"PUBLISH LOCAL SCORE" if account.spark_mode else "PUBLISH PROFILE",COLS[0],publish_profile,not account_busy)
		button(Rect2(35,287,470,60),"VERIFICATION UNAVAILABLE" if account.spark_mode else "SUBMIT VERIFIED RESULTS",COLS[2],submit_proofs,not account_busy and not account.spark_mode,19)
		button(Rect2(35,363,470,60),"REFRESH CLOUD",COLS[1],refresh_cloud,not account_busy)
		label(Rect2(25,436,490,36),"CLOUD VERSION "+str(cloud_revision) if cloud_revision>=0 else "CLOUD NOT CHECKED",19,GOLD)
		if not cloud_snapshot.is_empty():
			label(Rect2(25,478,490,34),"CLOUD LEVEL "+str(int(cloud_snapshot.get("level",1))-1),18)
		button(Rect2(35,525,470,60),"UPLOAD LOCAL SAVE",COLS[3],func():confirm_cloud("upload"),cloud_revision>=0 and not account_busy and cloud_pending=="",19)
		button(Rect2(35,601,470,60),"RESTORE CLOUD SAVE",COLS[0],func():confirm_cloud("download"),not cloud_snapshot.is_empty() and not account_busy and cloud_pending=="",19)
		var rank_target:=0 if account.spark_mode else next_ranked_level()
		button(Rect2(35,665,470,48),"RANKED LEVEL "+str(rank_target) if rank_target>0 else "NO RANKED LEVEL",COLS[2],start_ranked,rank_target>0 and not account_busy,19)
		button(Rect2(35,758,470,60),"SIGN OUT",WOOD,disconnect_account,not account_busy)
		if cloud_pending!="":
			world3d.hud_depth=4.7
			panel(Rect2(24,300,492,300),DARK)
			label(Rect2(30,322,480,55),"REPLACE CLOUD SAVE?" if cloud_pending=="upload" else "REPLACE LOCAL SAVE?",24,GOLD)
			label(Rect2(30,390,480,45),"CONFIRM OVERWRITE",19)
			button(Rect2(47,465,215,64),"CONFIRM",COLS[2],do_cloud,true,19)
			button(Rect2(277,465,215,64),"CANCEL",WOOD,cancel_cloud,true,19)
	elif account.pair_id!="":
		label(Rect2(30,205,480,52),"ENTER CODE IN BROWSER",24,GOLD)
		label(Rect2(30,280,480,90),account.code,54)
		button(Rect2(35,420,470,65),"OPEN BROWSER",COLS[0],reopen_pair,not account_busy)
		button(Rect2(35,505,470,65),"CHECK SIGN-IN",COLS[2],check_pair,not account_busy)
		button(Rect2(35,590,470,65),"CANCEL",WOOD,cancel_pair,not account_busy)
	else:
		label(Rect2(30,245,480,55),"GUEST MODE AVAILABLE",24,GOLD)
		button(Rect2(35,375,470,85),"SIGN IN WITH GOOGLE",COLS[0],open_pair,not account_busy)
	if cloud_pending=="":
		if account.configured():label(Rect2(25,717 if account.signed_in() else 685,490,36 if account.signed_in() else 55),"CONNECTING..." if account_busy else (online_message if online_message!="" else account.status),19,GOLD)
		button(Rect2(30,850,480,75),"BACK",WOOD,func():nav("profile"),not account_busy)

func load_ranking():
	if account_busy or not account.configured():return
	account_busy=true
	render()
	var result:=await account.api("/api/ranking",HTTPClient.METHOD_GET,{},account.signed_in())
	if result.ok and result.data.get("rows") is Array:
		ranking_rows=[]
		for row in result.data.rows:
			if row is Dictionary and player.valid_nickname(String(row.get("nickname",""))) and int(row.get("level",0)) in range(1,11):
				ranking_rows.append(row)
		own_rank=int(result.data.get("ownRank",0))
		if not account.spark_mode:verified_level=int(result.data.get("ownLevel",verified_level))
		ranking_loaded=true
		ranking_page=0
	else:
		ranking_loaded=false
		ranking_rows=[]
	account_busy=false
	if screen=="ranking":render()

func turn_ranking(delta: int):
	ranking_page=clampi(ranking_page+delta,0,maxi(0,int(ceil(float(maxi(0,ranking_rows.size()-3))/5.0))-1))
	render()

func ranking_screen():
	header("UNVERIFIED RANKING" if account.spark_mode else "LEADERBOARD")
	for j in range(3):
		var index: int=[1,0,2][j]
		var height: float=[91,139,68][j]
		var x: float=35+j*160
		var top:=350.0-height
		var medal: Color=[Color("#a8b1bc"),Color("#b98b39"),Color("#9a633e")][j]
		world3d.ui_surface(Rect2(x,top,145,height),medal,16)
		world3d.ui_surface(Rect2(x+46,top+9,53,32),Color("#4a3526"),8,0.18)
		world3d.ui_text(Rect2(x+46,top+9,53,32),str(index+1),23,CREAM,0.48)
		if index<ranking_rows.size():
			var row: Dictionary=ranking_rows[index]
			world3d.avatar(clampi(int(row.get("avatar",0)),0,7),Rect2(x+35,top-75,75,75),COLS,0.46)
			world3d.ui_text(Rect2(x+3,top+43,139,23),String(row.nickname),17,DARK,0.49)
			label(Rect2(x,352,145,30),"LEVEL "+str(int(row.level)),16)
		else:
			world3d.ui_text(Rect2(x,top+43,145,23),"—",19,DARK,0.48)
			if index==0:world3d.ui_trophy(Rect2(x+37,top-82,71,71))
			else:world3d.ui_icon("ranking",Rect2(x+44,top-61,57,57),0.38)
	if ranking_rows.size()>3:
		for j in range(5):
			var index:=3+ranking_page*5+j
			if index>=ranking_rows.size():break
			var row: Dictionary=ranking_rows[index]
			var y:=390+j*58
			panel(Rect2(25,y,490,52),Color("#dec391") if j%2==0 else Color("#efd6a9"))
			label(Rect2(29,y,52,52),str(int(row.rank)),20,DARK)
			world3d.avatar(clampi(int(row.get("avatar",0)),0,7),Rect2(85,y+4,44,44),COLS,0.40)
			world3d.ui_text(Rect2(134,y,260,52),String(row.nickname),20,DARK,0.40)
			label(Rect2(400,y,100,52),str(int(row.level)),23,DARK)
	elif ranking_rows.is_empty():
		panel(Rect2(30,410,480,180),WOOD,18)
		world3d.ui_icon("ranking",Rect2(235,418,70,70),0.36)
		label(Rect2(35,491,470,42),"NO ONLINE DATA" if not ranking_loaded else ("NO PLAYERS" if account.spark_mode else "NO VERIFIED PLAYERS"),22,GOLD)
		label(Rect2(35,538,470,38),"ONLINE SERVICE NOT CONNECTED" if not account.configured() else "REFRESH RANKING",18)
	button(Rect2(30,688,100,47),"<",WOOD,func():turn_ranking(-1),ranking_page>0 and not account_busy)
	button(Rect2(140,688,260,47),"REFRESH RANKING",COLS[0],load_ranking,account.configured() and not account_busy,17)
	button(Rect2(410,688,100,47),">",WOOD,func():turn_ranking(1),3+(ranking_page+1)*5<ranking_rows.size() and not account_busy)
	world3d.ui_surface(Rect2(28,748,484,92),Color("#93622c"),17)
	world3d.avatar(int(player.state.profile.avatar),Rect2(38,757,74,74),COLS,0.40)
	world3d.ui_text(Rect2(118,752,365,42),String(player.state.profile.nickname),24,GOLD,0.40)
	label(Rect2(118,794,365,37),("UNVERIFIED RANK "+str(own_rank)) if account.spark_mode and own_rank>0 else (("RANK "+str(own_rank)+" • LEVEL "+str(verified_level)) if own_rank>0 else ("VERIFIED LEVEL "+str(verified_level) if account.signed_in() else "LOCAL PROGRESS "+str(maxi(0,int(player.state.level)-1)))),17)
	button(Rect2(30,850,480,70),"HOME",WOOD,func():nav("home"),not account_busy)

func request_viewport_frame():
	if not is_instance_valid(viewport3d):return
	# Physical gameplay and effects render continuously; static screens redraw
	# only on navigation, input feedback, or a changed countdown.
	viewport3d.render_target_update_mode=SubViewport.UPDATE_ALWAYS if screen=="game" else SubViewport.UPDATE_ONCE

func render():
	hit_targets.clear()
	world3d.show_screen(screen,COLS)
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	timer_label = null
	hybrid_timer=null
	hybrid_ui.hide()
	for child in hybrid_ui.get_children():
		hybrid_ui.remove_child(child)
		child.queue_free()
	queue_redraw()
	if screen!="game" and screen!="home":
		world3d.ui_surface(Rect2(12,100,516,842),Color("#744723"),28,-0.35)
	match screen:
		"home":home()
		"levels":levels()
		"shop":shop()
		"game":game_screen()
		"daily":daily()
		"stats":stats()
		"ranking":ranking_screen()
		"profile":profile_screen()
		"account":account_screen()
		"settings":settings_screen()
	if notice!="" and screen!="profile":
		label(Rect2(25,705,490,30),notice,18,GOLD)
	layout_content()
	request_viewport_frame()

