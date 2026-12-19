extends SceneTree

var output := ""
var failed := false

func _initialize():
	call_deferred("run")

func capture(scene: Node, name: String):
	# Refresh explicitly so software-rendered captures also cover idle menus.
	scene.request_viewport_frame()
	for i in range(4):
		await process_frame
		await RenderingServer.frame_post_draw
	var image: Image=scene.viewport3d.get_texture().get_image()
	if image==null or image.get_size()!=scene.viewport3d.size:
		push_error("FAIL visual image "+name)
		failed=true
		return
	var colors: Dictionary={}
	var clipped:=0
	var count:=0
	for x in range(0,image.get_width(),18):
		for y in range(0,image.get_height(),18):
			var c:=image.get_pixel(x,y)
			count+=1
			if c.r>0.98 and c.g>0.98 and c.b>0.98:clipped+=1
			colors[Vector3i(int(c.r*15),int(c.g*15),int(c.b*15))]=true
	print("WHITE_CLIPPING "+name+" "+str(float(clipped)/maxi(count,1)))
	if colors.size()<20:
		push_error("FAIL blank or uniform image "+name)
		failed=true
	if image.save_png(output.path_join(name+".png"))!=OK:
		push_error("FAIL write PNG "+name)
		failed=true
	print("VISUAL "+name+" colors="+str(colors.size()))
	print("PERF "+name+" objects="+str(scene.viewport3d.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_OBJECTS_IN_FRAME))+" draws="+str(scene.viewport3d.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))+" primitives="+str(scene.viewport3d.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))+" cached_materials="+str(scene.world3d.material_cache.size()+scene.world3d.finish_cache.size()+scene.world3d.flat_cache.size()))

func check_board(scene: Node):
	var expected:=0
	for b in scene.round.data.bolts:
		if int(b.wave)==scene.round.wave() and not scene.round.removed.has(b.id):expected+=1
	if scene.world3d.screw_by_id.size()!=expected or expected==0:
		push_error("FAIL incomplete 3D board")
		failed=true

func check_bottom(scene: Node):
	var art: Control=scene.hybrid_ui
	var reserve_count:=art.get_node_or_null("Field_reserve_count") as Label
	if reserve_count==null or not reserve_count.text.ends_with(str(scene.round.reserve.size())+"/"+str(scene.round.capacity)):
		push_error("FAIL live reserve count")
		failed=true
	if OS.get_environment("BOLTIVOX_REQUIRE_FIELD_SHELL")=="1":
		for entry in [["Field_level_plate","level"],["Field_life_counter","counter"],["Field_words_count","word_count"],["Field_word_0","word_blue"],["Field_reserve_panel","reserve_panel"],["Field_tool_hint","button_orange"]]:
			var rendered:=art.get_node_or_null(entry[0]) as TextureRect
			if rendered==null or rendered.texture!=scene.world3d.field_shell_art.get(entry[1]):
				push_error("FAIL field not using independent Blender resource "+String(entry[0]))
				failed=true
	var previous:=Rect2()
	for i in range(scene.round.capacity):
		var cell:=art.get_node_or_null("Field_reserve_"+str(i)) as Control
		var expected: Rect2=scene.reserve_cell_rect(scene.round.capacity,i)
		expected.position+=scene.world3d.layout_offset("game",expected.get_center().y)
		if cell==null or not cell.get_rect().is_equal_approx(expected) or (i>0 and previous.intersects(expected)):
			push_error("FAIL reserve geometry "+str(i))
			failed=true
		previous=expected
		if i<scene.round.reserve.size():
			var letter:=art.get_node_or_null("Field_reserve_letter_"+str(i)) as Label
			if letter==null or letter.text!=String(scene.round.reserve[i]):
				push_error("FAIL live reserve letter "+str(i))
				failed=true
	var fifth_accent:=art.get_node_or_null("Field_reserve_fifth_accent") as TextureRect
	if fifth_accent==null:
		push_error("FAIL fifth reserve slot lacks independent accent")
		failed=true
	elif OS.get_environment("BOLTIVOX_REQUIRE_FIELD_SHELL")=="1" and fifth_accent.texture!=scene.world3d.field_shell_art.get("cell_warning"):
		push_error("FAIL fifth reserve slot not using red Blender socket")
		failed=true
	var warning:=art.get_node_or_null("Field_reserve_warning")
	if (warning!=null)!=(scene.round.reserve.size()==scene.round.capacity-1):
		push_error("FAIL reserve warning")
		failed=true
	for i in range(7):
		var key: String=["shop","undo","hint","hammer","magnet","shuffle","extra"][i]
		var tile:=art.get_node_or_null("Field_tool_"+key) as Control
		var hit:=scene.ui.get_node_or_null("Hit_Field_tool_"+key) as Button
		var caption:=art.get_node_or_null("Field_tool_title_"+key) as Label
		var expected: Rect2=scene.field_tool_rect(i)
		expected.position+=scene.world3d.layout_offset("game",expected.get_center().y)
		if tile==null or hit==null or caption==null or not tile.get_rect().is_equal_approx(expected) or not hit.get_rect().is_equal_approx(expected) or not Rect2(Vector2.ZERO,Vector2(scene.display_size)).encloses(expected):
			push_error("FAIL tool artwork / hit target "+key)
			failed=true
		if key!="shop":
			var quantity:=art.get_node_or_null("Field_tool_quantity_"+key) as Label
			if quantity==null or quantity.text!=str(int(scene.player.state[key])):
				push_error("FAIL live tool quantity "+key)
				failed=true
			if key=="extra" and scene.round.capacity>=6 and hit!=null and not hit.disabled:
				push_error("FAIL extra slot is not disabled at capacity")
				failed=true

func check_first_field(scene: Node):
	var world: BoltWorld3D=scene.world3d
	if OS.get_environment("BOLTIVOX_REQUIRE_FIELD_SHELL")=="1":
		for key in BoltWorld3D.FIELD_SHELL_KEYS:
			if not world.field_shell_art.has(key):
				push_error("FAIL missing Blender field asset "+String(key))
				failed=true
		if world.game_model_backdrop.material_override.get_shader_parameter("art")!=world.field_shell_art.get("background"):
			push_error("FAIL gameplay background not independent from home puzzle")
			failed=true
	var cam: Camera3D=world.camera
	var base: MeshInstance3D=world.game_board_base
	var art: Control=scene.hybrid_ui
	var upper:=art.get_node_or_null("Field_words_panel") as Control
	var lower:=art.get_node_or_null("Field_reserve_panel") as Control
	if cam.projection!=Camera3D.PROJECTION_ORTHOGONAL or cam.rotation!=Vector3.ZERO or cam.position!=BoltWorld3D.FIELD_CAMERA_POSITION:
		push_error("FAIL portrait camera transform")
		failed=true
	if not is_instance_valid(base) or not base.is_visible_in_tree() or upper==null or lower==null:
		push_error("FAIL independent board base / HUD")
		failed=true
		return
	var bounds:=base.mesh.get_aabb()
	var p0:=cam.unproject_position(base.to_global(Vector3(bounds.position.x,bounds.end.y,0)))
	var p1:=cam.unproject_position(base.to_global(Vector3(bounds.end.x,bounds.position.y,0)))
	var board_rect:=Rect2(p0,p1-p0)
	if board_rect.position.y<=upper.get_rect().end.y or board_rect.end.y>=lower.position.y or not Rect2(Vector2.ZERO,Vector2(scene.display_size)).encloses(board_rect):
		push_error("FAIL board base clipped or overlapping HUD "+str(board_rect))
		failed=true
	var previous_z:=100.0
	for part in scene.round.data.plates:
		var body: RigidBody3D=world.plate_by_index[str(int(part.id))]
		if previous_z<90.0 and previous_z-body.position.z<.43:
			push_error("FAIL depth pitch "+str(part.id))
			failed=true
		previous_z=body.position.z
		var geo:=BoltShapes.geometry(String(part.shape))
		var scale_factor: float=body.get_meta("geometry_scale",1.0)
		for v in geo.outline:
			var local:=Vector3(v.x*BoltWorld3D.SCALE_PX*scale_factor,-v.y*BoltWorld3D.SCALE_PX*scale_factor,0)
			if not board_rect.grow(2).has_point(cam.unproject_position(body.to_global(local))):
				push_error("FAIL plate extends outside base "+str(part.id))
				failed=true
				break
		var index:=0
		for b in scene.round.data.bolts:
			if int(b.plate)!=int(part.id):continue
			var hole: Vector2=geo.holes[index]
			var head: Node3D=world.screw_by_id[b.id]
			var wanted:=Vector3(hole.x*BoltWorld3D.SCALE_PX*scale_factor,-hole.y*BoltWorld3D.SCALE_PX*scale_factor,BoltWorld3D.PLATE_HALF_DEPTH)
			if head.get_parent()!=body or not head.position.is_equal_approx(wanted):
				push_error("FAIL screw not centered on own hole "+String(b.id))
				failed=true
			index+=1
		if index!=geo.holes.size():
			push_error("FAIL hole count "+str(part.id))
			failed=true
	if world.physically_accessible("b13"):
		push_error("FAIL rear screw not occluded")
		failed=true

func run():
	output=OS.get_environment("BOLTIVOX_VISUAL_DIR")
	if output=="":
		push_error("FAIL no visual directory")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	create_timer(120.0).timeout.connect(func():
		push_error("FAIL visual watchdog")
		quit(1))
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if not is_instance_valid(scene.world3d):
		quit(1)
		return
	scene.player.state.settings.music=0
	scene.player.state.settings.sfx=0
	scene.player.state.settings.reduced=true
	scene.apply_settings()
	scene.nav("home")
	await capture(scene,"01-home")
	scene.set_display_size(Vector2i(540,1200))
	await capture(scene,"27-home-tall-phone")
	scene.set_display_size(Vector2i(540,960))
	scene.player.state.settings.language="uk"
	scene.nav("home")
	await capture(scene,"18-home-uk")
	scene.player.state.settings.language="en"
	scene.nav("shop")
	await capture(scene,"02-shop")
	scene.select_shop(1)
	await capture(scene,"19-shop-lives")
	scene.select_shop(2)
	await capture(scene,"20-shop-upgrades")
	var slots_before: int=scene.player.state.slots
	scene.player.state.slots=4
	scene.render()
	await capture(scene,"23-shop-all-frames-fixture")
	scene.player.state.slots=slots_before
	scene.select_shop(0)
	scene.nav("levels")
	await capture(scene,"03-map")
	scene.nav("profile")
	await capture(scene,"04-profile")
	scene.nav("ranking")
	await capture(scene,"05-ranking-offline")
	# Synthetic fixtures exist only in this screenshot test, never in the shipped ranking.
	for i in range(8):
		scene.ranking_rows.append({"nickname":"TEST_"+str(i+1),"rank":i+1,"level":10-i,"avatar":i})
	scene.ranking_loaded=true
	scene.render()
	await capture(scene,"21-ranking-test-fixture")
	scene.ranking_rows.resize(2)
	scene.render()
	await capture(scene,"24-ranking-two-players-fixture")
	scene.ranking_rows.clear()
	scene.ranking_loaded=false
	scene.nav("daily")
	await capture(scene,"06-daily")
	scene.nav("settings")
	await capture(scene,"10-settings")
	scene.nav("stats")
	await capture(scene,"11-achievements")
	scene.player.state.settings.language="uk"
	scene.nav("shop")
	await capture(scene,"12-shop-uk")
	scene.player.state.settings.language="en"
	scene.start(1)
	check_board(scene)
	check_bottom(scene)
	check_first_field(scene)
	await capture(scene,"07-level-01")
	# Approval preview: same interactive HUD and board, temporarily hide only
	# the physical figure. The playable campaign itself is not changed.
	scene.world3d.board.hide()
	await capture(scene,"32-game-shell-portrait")
	var portrait_round: BoltRound=scene.round
	scene.round=BoltRound.new(portrait_round.data,4)
	scene.render()
	check_bottom(scene)
	await capture(scene,"33-game-shell-all-words-portrait")
	scene.round=portrait_round
	scene.render()
	scene.world3d.board.show()
	scene.set_display_size(Vector2i(540,1200))
	check_bottom(scene)
	check_first_field(scene)
	await capture(scene,"26-game-tall-phone")
	scene.world3d.board.hide()
	await capture(scene,"28-game-shell-tall-phone")
	var original_round: BoltRound=scene.round
	scene.round=BoltRound.new(original_round.data,4)
	scene.render()
	await capture(scene,"29-game-shell-all-words-tall-phone")
	var preview_language: String=scene.player.state.settings.language
	scene.player.state.settings.language="uk"
	scene.round.reserve.assign(["B","K","R","D"])
	scene.render()
	check_bottom(scene)
	await capture(scene,"30-game-shell-uk-tall-phone")
	scene.round.capacity=6
	scene.round.reserve.append("E")
	scene.render()
	check_bottom(scene)
	await capture(scene,"31-reserve-six-uk-tall-phone")
	scene.player.state.settings.language=preview_language
	scene.round=original_round
	scene.render()
	scene.world3d.board.show()
	scene.set_display_size(Vector2i(540,960))
	var screw_id: String=scene.round.data.solution[0]
	scene.world3d.mark_hint(screw_id,true)
	await capture(scene,"16-hint-ring")
	scene.world3d.fly_letter(screw_id,String(scene.round.by_id[screw_id].letter),Vector2(270,180))
	Engine.time_scale=0.12
	await capture(scene,"17-unscrew-effect")
	Engine.time_scale=1.0
	scene.discard_board()
	scene.round=null
	scene.screen="home"
	scene.player.state.level=10
	scene.start(2)
	check_board(scene)
	await capture(scene,"25-level-02-robot")
	scene.discard_board()
	scene.round=null
	scene.screen="home"
	scene.start(10)
	check_board(scene)
	await capture(scene,"08-level-10")
	var draws: int=scene.viewport3d.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	# 0.28 software-render baseline: 1265. Enforce a real improvement.
	if draws<=0 or draws>=1200:
		push_error("FAIL level 10 draw budget: "+str(draws))
		failed=true
	var real_reserve: Array=scene.round.reserve.duplicate()
	scene.round.reserve.assign(["A","B","C","D"])
	scene.render()
	await capture(scene,"22-reserve-warning-fixture")
	scene.round.reserve.assign(real_reserve)
	# Render result dialogs separately; no persistent reward/economy mutations.
	scene.round.status="won"
	scene.credited=false
	scene.render()
	await capture(scene,"13-win-dialog")
	scene.round.status="lost"
	scene.render()
	await capture(scene,"14-loss-dialog")
	scene.discard_board()
	scene.round=null
	scene.screen="home"
	scene.nav("account")
	await capture(scene,"15-account")
	scene.queue_free()
	await process_frame
	quit(1 if failed else 0)
