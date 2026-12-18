extends SceneTree
var failures := 0
func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error("FAIL "+message)
	else:
		print("PASS "+message)
func _initialize():
	call_deferred("run")
func run():
	create_timer(150.0).timeout.connect(func():
		push_error("FAIL scene test watchdog")
		quit(1))
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if scene.get_script()==null or not is_instance_valid(scene.world3d):
		push_error("FAIL main scene initialization")
		quit(1)
		return
	for key in BoltShapes.DATA:
		var model:=scene.world3d.plate_geometry(key) as ArrayMesh
		check(model.get_surface_count()==1 and model.get_aabb().size.z>0.20,"solid perforated plate "+key)
		check(model==scene.world3d.plate_geometry(key),"cached plate "+key)
		var vertices: PackedVector3Array=model.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=model.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var geo:=BoltShapes.geometry(key)
		# No triangle on a flat face may cover the center of a through-hole.
		var covered:=false
		for k in range(0,vertices.size()-2,3):
			if absf(normals[k].z)<0.99:continue
			if absf(absf(vertices[k].z)-0.105)>0.0001:continue
			var triangle:=PackedVector2Array()
			for j in range(3):triangle.append(Vector2(vertices[k+j].x,-vertices[k+j].y)*100.0)
			for hole in geo.holes:
				if Geometry2D.is_point_in_polygon(hole,triangle):covered=true
		check(not covered,"open screw holes "+key)
	# Shared immutable resources: tinting one screw must not affect others.
	check(scene.world3d.mat(Color.RED)==scene.world3d.mat(Color.RED),"identical static material shared")
	var base_material: Material=scene.world3d.mat(Color.RED)
	var private_material: StandardMaterial3D=base_material.duplicate()
	private_material.albedo_color=Color.BLUE
	check(base_material.albedo_color==Color.RED,"private material edit isolated")
	scene.player.state.settings.quality="LOW"
	scene.apply_settings()
	check(Engine.max_fps==30 and scene.viewport3d.msaa_3d==Viewport.MSAA_DISABLED,"low quality frame cap and MSAA")
	scene.player.state.settings.quality="HIGH"
	scene.apply_settings()
	check(Engine.max_fps==60 and scene.viewport3d.msaa_3d==Viewport.MSAA_2X,"high quality frame cap and MSAA")
	scene.player.state.level = 1
	scene.player.state.lives = 5
	scene.player.state.slots = 2
	scene.player.state.session = {}
	scene.player.state.retry_variants = {}
	# Exercise actual scene controls, pose restoration and inventory transactions.
	scene.start(1)
	await process_frame
	# The approved game background replaced the old universal pegboard fixture.
	# Require the actual backdrop and independent board, not a removed decor node.
	var gameplay_backdrop: MeshInstance3D=scene.world3d.game_model_backdrop
	check(is_instance_valid(gameplay_backdrop),"approved gameplay backdrop exists")
	if is_instance_valid(gameplay_backdrop):
		check(gameplay_backdrop.is_visible_in_tree() and gameplay_backdrop.mesh!=null and gameplay_backdrop.material_override!=null,"approved gameplay backdrop is rendered")
		check(gameplay_backdrop.get_parent()==scene.world3d.stage,"backdrop is independent of the level board")
	check(scene.world3d.decor.get_child_count()==0,"no universal decorative fixture over gameplay")
	check(is_instance_valid(scene.world3d.board) and scene.world3d.screw_by_id.size()>0,"authored physical board exists independently of backdrop")
	check(scene.viewport3d.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"physical game continuously renders")
	var test_id: String=scene.round.data.solution[0]
	var original_pixel: Vector2=scene.world3d.pixel(test_id)
	scene.set_display_size(Vector2i(540,1200))
	check(scene.viewport3d.size==Vector2i(540,1200) and scene.display_rect.size==Vector2(540,1200),"expanded phone canvas fills the portrait screen")
	check(absf(scene.world3d.camera.size-12.0)<.001,"camera preserves world scale")
	if is_instance_valid(gameplay_backdrop):
		check(gameplay_backdrop.scale.is_equal_approx(Vector3(1.25,1.25,1.0)),"gameplay backdrop covers tall viewport without deformation")
	check(scene.world3d.pixel(test_id).distance_to(original_pixel)<.1,"physical coordinates unchanged on tall screen")
	check(scene.world3d.board_position(original_pixel+Vector2(0,120)).distance_to(original_pixel)<.1,"tall-screen input maps to same screw")
	check(scene.world3d.layout_offset("game",850.0).distance_to(Vector2(0,211.2))<0.01 and scene.world3d.layout_offset("game",780.0)==scene.world3d.layout_offset("game",850.0),"reserve and toolbar share one bottom anchor")
	check(scene.world3d.layout_offset("game",180.0)==Vector2.ZERO,"word tray aligned with reference composition")
	scene.set_display_size(Vector2i(540,960))
	check(scene.round.data.figure=="gear" and int(scene.round.data.layout_revision)==3,"authored gear level revision")
	for part in scene.round.data.plates:
		var body: RigidBody3D=scene.world3d.plate_by_index[str(int(part.id))]
		var expected:=BoltWorld3D.gear_pose_position(BoltWorld3D.point(Vector2(part.pose[0],part.pose[1]),part.pose[2]),BoltWorld3D.GEAR_DISPLAY_SCALE)
		check(body.position.distance_to(expected)<0.05,"authored pose "+str(part.id))
		check(String(body.get_meta("plate_shape"))==String(part.shape),"authored figure mesh "+str(part.id))
		check(is_equal_approx(float(body.get_meta("geometry_scale",1.0)),BoltWorld3D.GEAR_DISPLAY_SCALE),"physical plate scale "+str(part.id))
	check(not scene.world3d.physically_accessible("b13"),"rocket has real rear layer occlusion")
	var first_head: Node3D=scene.world3d.screw_by_id.values()[0]
	var crown: MeshInstance3D=first_head.get_node("ChromeCrown")
	check(crown.mesh is ArrayMesh and crown.mesh.get_aabb().size.z>0.07 and crown.material_override is ShaderMaterial,"domed chrome screw crown geometry")
	var notches: MeshInstance3D=first_head.get_node("MachinedNotches")
	check(notches.mesh is ArrayMesh and notches.mesh.get_surface_count()==1,"six notches merged into one surface")
	var test_a: MeshInstance3D=scene.world3d.text_mesh(scene.world3d.effects,"A",0.245,Vector3.ZERO,Color.WHITE)
	var test_b: MeshInstance3D=scene.world3d.text_mesh(scene.world3d.effects,"A",0.245,Vector3.ZERO,Color.WHITE)
	check(test_a.mesh==test_b.mesh,"identical glyph geometry shared")
	scene.world3d.set_ui_text(test_a,"B")
	check(test_a.mesh.text=="B" and test_b.mesh.text=="A","changing glyph does not mutate other labels")
	test_a.queue_free()
	test_b.queue_free()
	var first: String=scene.round.data.solution[0]
	var initial_size: int=scene.round.removed.size()
	var slot_a: Rect2=scene.reserve_cell_rect(5,0)
	var slot_b: Rect2=scene.reserve_cell_rect(5,4)
	check(absf(slot_a.position.x+slot_b.end.x-540.0)<5.1,"reserve spans center of board")
	var target: Vector2=scene.flight_target("A",[{"word":"CAT","filled":[false,false,false]}],[])
	check(target.distance_to(scene.word_cell_rect(scene.word_frame_rect(0),3,1).get_center())<0.01,"letter animation aims at matching word cell")
	check(scene.flight_target("Z",[],["X"]).distance_to(scene.reserve_cell_rect(5,1).get_center())<0.01,"letter animation aims at next reserve cell")
	scene.player.state.magnet=0
	scene.tap(first,true)
	check(scene.round.removed.size()==initial_size,"empty magnet cannot collect")
	scene.nav("home")
	check(scene.screen=="game" and scene.leave_confirm,"active attempt cannot bypass leave confirmation")
	scene.hide_leave()
	scene.start(1)
	check(scene.round.removed.size()==initial_size and scene.start_slots==2,"unfinished attempt cannot be silently restarted")
	scene.player.state.undo=1
	var pose_before: Dictionary=scene.world3d.capture_poses()
	if int(scene.round.by_id[first].kind)==1:scene.tap(first)
	scene.tap(first)
	await process_frame
	check(scene.round.removed.size()==initial_size+1,"scene removes screw")
	scene.use_undo()
	check(scene.round.removed.size()==initial_size,"undo restores removed screw")
	check(scene.round.available(first),"undo restores availability")
	check(scene.player.state.undo==0,"undo debits exactly one booster")
	var original_coins: int=scene.player.state.coins
	scene.busy=true
	scene.buy_word(true)
	scene.busy=false
	check(scene.player.state.coins==original_coins and scene.player.state.slots==2,"invalid in-game upgrade is not charged")
	var pose_after: Dictionary=scene.world3d.capture_poses()
	for key in pose_before:
		if pose_after.has(key):
			check(Vector3(pose_before[key][0],pose_before[key][1],pose_before[key][2]).distance_to(Vector3(pose_after[key][0],pose_after[key][1],pose_after[key][2]))<0.05,"undo restores 3D position")
	# Exercise serialized session recovery with a real move and paid reserve expansion.
	scene.player.state.extra=2
	scene.use_booster("extra")
	check(scene.round.capacity==6 and scene.player.state.extra==1,"temporary extra slot charged once")
	scene.use_booster("extra")
	check(scene.round.capacity==6 and scene.player.state.extra==1,"extra slot cap prevents duplicate charge")
	scene.player.state.hint=2
	scene.use_booster("hint")
	var hints_left: int=scene.player.state.hint
	scene.use_booster("hint")
	check(hints_left==1 and scene.player.state.hint==1,"same active hint not charged twice")
	var move: String=scene.hint_target
	if int(scene.round.by_id[move].kind)==1:scene.tap(move)
	scene.tap(move)
	await process_frame
	scene.save_game()
	var saved: Dictionary=JSON.parse_string(JSON.stringify(scene.player.state.session))
	var removed_before: int=scene.round.removed.size()
	scene.discard_board()
	scene.round=null
	scene.screen="home"
	scene.player.state.session=saved
	scene.restore_session()
	check(scene.round!=null and scene.round.removed.size()==removed_before and scene.round.capacity==6,"serialized move and slot restored")
	check(scene.round.letter_balance_ok() and scene.player.state.extra==1,"restore does not consume booster again")
	check(not scene.world3d.valid_plate_pose([0,"bad",0,0]),"malformed physics pose rejected")
	scene.end_attempt(false)
	check(scene.player.state.lives==4,"finalized unfinished attempt costs one life")
	scene.end_attempt(false)
	check(scene.player.state.lives==4,"duplicate finalization cannot charge another life")
	scene.player.state.lives=5
	scene.player.state.session={}
	# A finalized failed attempt must rotate the words, including after a restart.
	check(scene.player.level_variant(1)==1,"failure advances retry variant")
	scene.start(1)
	check(scene.retry_variant==1 and scene.round.data.words!=scene.load_level(1).words,"new attempt changes actual words")
	var retry_words: Array=scene.round.data.words.duplicate()
	scene.save_game()
	var retry_saved: Dictionary=JSON.parse_string(JSON.stringify(scene.player.state.session))
	scene.discard_board()
	scene.round=null
	scene.screen="home"
	scene.player.state.session=retry_saved
	scene.restore_session()
	check(scene.round!=null and scene.retry_variant==1 and scene.round.data.words==retry_words,"retry words survive serialized restore")
	scene.end_attempt(false)
	scene.player.state.lives=5
	scene.player.state.retry_variants={}
	scene.player.state.session={}
	scene.render()
	var money: int=scene.player.state.coins
	scene.nav("shop")
	scene.buy("undo",75)
	check(scene.player.state.coins==money-75 and scene.player.state.undo==1,"shop purchase atomically debits coins and gives booster")
	scene.player.state.coins=0
	scene.buy("hammer",200)
	check(scene.player.state.coins==0 and scene.player.state.hammer==0,"insufficient coins cannot grant item")
	scene.player.state.coins=300
	scene.buy("hint",0)
	check(scene.player.state.coins==300,"wrong shop price rejected")
	scene.nav("home")
	for i in range(1,11):
		scene.start(i)
		await process_frame
		check(scene.round != null and scene.round.status=="playing","scene opens level %d"%i)
		if scene.round == null:
			break
		check(scene.world3d.camera is Camera3D,"3D camera")
		check(scene.world3d.board is Node3D,"3D board")
		if i==2:
			check(scene.round.data.figure=="gear" and int(scene.round.data.layout_revision)==3,"authored second gear level revision")
			for part in scene.round.data.plates:
				var robot_body: RigidBody3D=scene.world3d.plate_by_index[str(int(part.id))]
				var expected_pose:=BoltWorld3D.gear_pose_position(BoltWorld3D.point(Vector2(part.pose[0],part.pose[1]),part.pose[2]),BoltWorld3D.GEAR_DISPLAY_SCALE)
				check(robot_body.position.distance_to(expected_pose)<0.06,"robot component pose "+str(part.id))
			check(not scene.world3d.physically_accessible("b13"),"robot rear screw is covered")
		var live_count:=0
		for b in scene.round.data.bolts:
			if int(b.wave)==scene.round.wave() and not scene.round.removed.has(b.id):live_count+=1
		check(scene.world3d.screw_by_id.size()==live_count,"all wave screw meshes registered")
		for screw_node in scene.world3d.screw_by_id.values():
			for part in screw_node.get_children():
				if part is MeshInstance3D:
					check(part.has_meta("original_color"),"material-independent screw color metadata")
		for body in scene.world3d.plate_by_id.values():
			check(body is RigidBody3D,"3D rigid plate")
		var counts: Dictionary = {}
		for b in scene.round.data.bolts:
			counts[int(b.plate)] = int(counts.get(int(b.plate),0))+1
		if i==1:
			var id: String=scene.round.data.solution[0]
			var body: RigidBody3D=scene.world3d.plate_by_id[id]
			var screw_node: Node3D=scene.world3d.screw_by_id[id]
			var original_angle: float=body.rotation.z
			body.rotation.z+=0.45
			scene.world3d.keep_screw_letters_upright()
			var letter: MeshInstance3D=screw_node.get_node("Letter")
			check(absf(wrapf(letter.global_rotation.z,-PI,PI))<0.001,"gear screw letter stays upright while plate turns")
			body.rotation.z=original_angle
			scene.world3d.keep_screw_letters_upright()
		for descriptor in scene.round.data.plates:
			var geometry := BoltShapes.geometry(descriptor.shape)
			check(geometry.holes.size()==int(counts[int(descriptor.id)]),"shape hole count "+str(i)+":"+str(descriptor.id))
		for id in scene.round.data.solution:
			check(scene.anchors.has(id) and scene.round.available(id),"accessible anchored bolt "+str(i)+":"+id)
			var center: Vector2=scene.world3d.pixel(id)
			check(scene.world3d.pick_screw(center,scene.round)==id,"pointer resolves screw "+str(i)+":"+id)
			check(scene.world3d.pick_screw(Vector2(270,100),scene.round)=="","HUD is not board input")
			if int(scene.round.by_id[id].kind)==1:
				var count_before: int=scene.round.removed.size()
				var moves_before: int=scene.journal.size()
				scene.tap(id)
				check(scene.thawed.has(id) and scene.round.removed.size()==count_before and scene.journal.size()==moves_before,"ice first touch thaws without collecting")
				check(scene.world3d.screw_by_id.has(id),"thawed screw retains physical pin")
			var event:=InputEventMouseButton.new()
			event.position=scene.world3d.pixel(id)
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=true
			scene._unhandled_input(event)
			var guard := 0
			while scene.busy and guard<120:
				await create_timer(0.02).timeout
				guard+=1
			await process_frame
		check(scene.round.status=="won","physical scene completes level %d"%i)
		scene.end_attempt(false)
		await process_frame
	check(scene.player.state.level==11,"ten levels unlock sequentially")
	for page in ["levels","shop","ranking","settings","daily","stats","profile","account","home"]:
		scene.nav(page)
		await process_frame
		check(scene.ui.get_child_count()>0,"screen "+page)
		if page=="home" and scene.hybrid_atlas!=null:
			check(scene.hybrid_ui.visible and scene.hybrid_ui.get_child_count()>20,"hybrid home renders independent atlas sprites and live labels")
			check(is_instance_valid(scene.hybrid_timer) and scene.hybrid_timer.text==scene.home_life_text(),"hybrid home live life counter")
			check(scene.hybrid_atlas.get_width()==944 and scene.hybrid_atlas.get_height()==1788,"hybrid atlas dimensions")
			if scene.approved_menu_atlas!=null:
				for key in ["Approved_workshop","Approved_play","Approved_levels","Approved_shop","Approved_daily","Approved_settings","Approved_progress","Approved_magnet","Approved_hammer","Approved_shuffle"]:
					check(scene.hybrid_ui.get_node_or_null(key) is TextureRect,"approved independent asset "+key)
				check(scene.ui.get_child_count()>=13,"approved home has real touch targets")
				if ResourceLoader.exists(scene.FULL_MENU_PATH):
					check(scene.full_menu_atlas!=null,"full workshop atlas loaded")
					var backdrop=scene.hybrid_ui.get_node_or_null("Approved_background")
					check(backdrop is TextureRect and backdrop.position==Vector2.ZERO and backdrop.size==Vector2(scene.display_size),"single full-screen workshop background")
					check(scene.hybrid_ui.get_node_or_null("Approved_puzzle") is TextureRect,"separate decorative puzzle")
			elif OS.get_environment("BOLTIVOX_REQUIRE_BLENDER_HERO")=="1":
				check(scene.has_premium_home(),"new Blender home asset pack imported")
				for key in ["Premium_workshop","Premium_play","Approved_logo","Premium_tile_levels","Premium_tile_shop","Premium_tile_gift","Premium_tile_settings","Premium_tile_magnet","Premium_tile_hammer","Premium_tile_shuffle"]:
					check(scene.hybrid_ui.get_node_or_null(key) is TextureRect,"independent visible asset "+key)
				check(scene.ui.get_child_count()>=13,"all new home controls have touch targets")
			else:
				check(scene.blender_controls!=null,"fallback home controls imported")

		else:
			check(scene.world3d.panel_nodes.get_child_count()>0,"3D HUD "+page)
			check(not scene.hybrid_ui.visible,"hybrid art hidden outside home or when atlas unavailable")
		for control in scene.ui.get_children():
			check(control is Button,"invisible input-only control")
	scene.nav("shop")
	await process_frame
	var rendered_faces:=0
	var rendered_icons:=0
	for n in scene.world3d.panel_nodes.get_children():
		if n.has_meta("rendered_button"):rendered_faces+=1
		if n.has_meta("rendered_icon"):rendered_icons+=1
	check(rendered_faces>=3,"shop uses Blender rendered button faces")
	check(rendered_icons>=4,"shop uses reference-derived rendered icons")
	if OS.get_environment("BOLTIVOX_REQUIRE_BLENDER_HERO")=="1":
		check(scene.world3d.blender_hud_icons!=null,"Blender icon atlas imported")
		var icon=scene.world3d.panel_nodes.get_node_or_null("RenderedIcon_hint")
		check(icon is MeshInstance3D,"Blender hint icon present in shop")
	if OS.get_environment("BOLTIVOX_REQUIRE_BLENDER_HERO")=="1":
		check(is_instance_valid(scene.world3d.workshop_backdrop),"shared rendered workshop present")
		check(scene.world3d.logo_art!=null,"separate gameplay logo imported")
	scene.nav("profile")
	scene.begin_name()
	scene.name_key("A")
	scene.name_key("B")
	scene.name_key("C")
	scene.save_name()
	check(scene.player.state.profile.nickname.length()>=3,"3D keyboard profile saves")
	scene.choose_avatar(7)
	check(scene.player.state.profile.avatar==7,"avatar selection")
	scene.player.state.settings.language="uk"
	scene.nav("shop")
	check(scene.world3d.panel_nodes.get_child_count()>0,"Ukrainian 3D UI")
	scene.player.state.settings.language="en"
	# Engine-only fixture; not an additional campaign level.
	var fixture: Dictionary={"words":["AB","CD"],"plates":[{"id":0,"shape":"ring","mechanism":"glass"},{"id":1,"shape":"ring","mechanism":"rail"},{"id":2,"shape":"ring","mechanism":"hinge"},{"id":3,"shape":"ring"}],"bolts":[{"id":"a","letter":"A","kind":7,"linked_plates":[1],"plate":0,"wave":0,"blockedBy":[]},{"id":"b","letter":"B","kind":8,"linked_plates":[2],"plate":1,"wave":0,"blockedBy":[]},{"id":"c","letter":"C","kind":4,"unlock_after":["a"],"plate":2,"wave":0,"blockedBy":[]},{"id":"d","letter":"D","kind":6,"plate":3,"wave":0,"blockedBy":["a"]}]}
	var special:=BoltRound.new(fixture)
	scene.world3d.make_board(special,1,scene.COLS,{})
	scene.world3d.refresh_specials(special)
	check(not scene.world3d.screw_by_id["d"].visible,"hidden 3D screw not rendered")
	var hidden_cap: MeshInstance3D=scene.world3d.screw_by_id["d"].get_child(1)
	var normal_cap: MeshInstance3D=scene.world3d.screw_by_id["a"].get_child(1)
	check(hidden_cap.material_override!=normal_cap.material_override,"blocked tint not shared with active screw")
	check(normal_cap.material_override.albedo_color==Color("#dde5e8"),"active screw retains original color")
	check(scene.world3d.plate_modes[scene.world3d.plate_by_id["a"]]=="glass","3D glass plate")
	var rail=scene.world3d.plate_by_id["b"]
	check(special.tap("a"),"spring fixture")
	scene.world3d.release("a")
	scene.world3d.refresh_specials(special)
	check(scene.world3d.screw_by_id["d"].visible,"hidden 3D screw revealed")
	check(not scene.world3d.screw_by_id["c"].get_node("LockBadge").visible,"3D lock marker opens")
	check(special.tap("b"),"chain fixture")
	scene.world3d.release("b")
	check(rail.axis_lock_linear_y,"rail constrains freed plate")
	check(rail.linear_velocity.z<0.0,"rail slides behind active pieces")
	# Two physical fasteners: only the last removal releases the rigid body.
	var pivot_data: Dictionary={"words":["AB","C"],"plates":[{"id":0,"shape":"capsule"},{"id":1,"shape":"ring"}],"bolts":[{"id":"x","letter":"A","plate":0,"wave":0,"blockedBy":[]},{"id":"y","letter":"B","plate":0,"wave":0,"blockedBy":[]},{"id":"z","letter":"C","plate":1,"wave":0,"blockedBy":[]}]}
	var pivot:=BoltRound.new(pivot_data)
	scene.world3d.make_board(pivot,1,scene.COLS,{})
	var moving: RigidBody3D=scene.world3d.plate_by_id["x"]
	var last_pin: PinJoint3D=scene.world3d.pin_by_id["y"]
	pivot.tap("x")
	scene.world3d.release("x")
	check(scene.world3d.remaining[moving]==1 and scene.world3d.pin_by_id.has("y") and moving.axis_lock_linear_z,"plate remains attached to final physical pin")
	check(is_instance_valid(last_pin) and last_pin.node_b!=NodePath(""),"last joint stays connected")
	# Put the rear head under an actual solid part of the hanging capsule.
	# Moving the capsule alone must change access without changing logical state.
	var rear: Node3D=scene.world3d.screw_by_id["z"]
	var rear_plate: RigidBody3D=scene.world3d.plate_by_id["z"]
	var old_rear:=rear_plate.global_position
	rear_plate.global_position=moving.to_global(Vector3(0,0,0))
	rear_plate.global_position.z=moving.global_position.z-0.46
	check(pivot.available("z"),"logical rear screw is available")
	check(not scene.world3d.physically_accessible("z"),"foreground material blocks rear screw")
	check(scene.world3d.pick_screw(scene.world3d.pixel("z"),pivot)!="z","covered screw cannot be picked")
	# Turn the capsule around its actual surviving pin: the formerly covered
	# position is now outside the solid. No screw or logical dependency changes.
	var old_pose:=moving.global_transform
	var anchor: Vector3=last_pin.global_position
	var rotation:=Basis(Vector3.BACK,PI*0.5)
	moving.global_transform=Transform3D(rotation*old_pose.basis,anchor+rotation*(old_pose.origin-anchor))
	check(scene.world3d.physically_accessible("z"),"swing uncovers rear screw")
	# Ordinary campaign uses the actual opening, even while a static parent
	# dependency remains. Ranked replay still rejects the same early move.
	var swing_data: Dictionary=pivot_data.duplicate(true)
	swing_data["figure"]="gear"
	swing_data.bolts[2].blockedBy=["y"]
	var swing_round:=BoltRound.new(swing_data)
	check(swing_round.tap("x"),"swing fixture removes first pin")
	check(not swing_round.available("z") and swing_round.swing_available("z"),"static dependency retained for ranked replay")
	check(scene.world3d.pick_screw(scene.world3d.pixel("z"),swing_round,false)!="z","ranked picker retains deterministic restriction")
	check(scene.world3d.pick_screw(scene.world3d.pixel("z"),swing_round,true)=="z","ordinary picker accepts physically uncovered letter")
	check(swing_round.apply("@swing:z") and swing_round.letter_balance_ok(),"local swing move replays without losing a letter")
	check(swing_round.tap("y") and swing_round.status=="won","swing route completes both words")
	moving.global_transform=old_pose
	rear_plate.global_position=old_rear
	pivot.tap("y")
	scene.world3d.release("y")
	check(scene.world3d.remaining[moving]==0 and not moving.axis_lock_linear_z and not scene.world3d.pin_by_id.has("y"),"last removal detaches plate")
	check(moving.linear_velocity.z<0.0,"released plate retreats behind active ones")
	var before_fx: int=scene.world3d.effects.get_child_count()
	scene.world3d.celebration(Vector2(270,350),true)
	check(scene.world3d.effects.get_child_count()==before_fx,"reduced motion skips celebration")
	scene.world3d.celebration(Vector2(270,350),false)
	check(scene.world3d.effects.get_child_count()==before_fx+24,"3D celebration particle models")
	scene.world3d.clear_board()
	scene.round=null
	scene.screen="home"
	scene.render()
	await process_frame
	await process_frame
	var baseline_nodes:=get_node_count()
	var baseline_orphans:=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var peak_resources:=0
	# Ranked replay with a permanent four-frame upgrade must remain two-frame,
	# reject every booster and restore consistently after reopening the game.
	scene.player.state.slots=4
	scene.player.state.level=10
	scene.player.state.lives=5
	scene.player.state.coins=10000
	scene.start(1,-1,true)
	check(scene.ranked_attempt and scene.round.slots==2 and scene.player.state.slots==4,"ranked mode independent of permanent upgrades")
	var rank_moves: int=scene.journal.size()
	var rank_money: int=scene.player.state.coins
	var rank_hint: int=scene.player.state.hint
	scene.use_booster("hint")
	scene.use_booster("extra")
	scene.use_booster("magnet")
	scene.buy_word(true)
	scene.tap(String(scene.round.data.solution[0]),true)
	check(scene.journal.size()==rank_moves and scene.player.state.coins==rank_money and scene.player.state.hint==rank_hint and scene.round.slots==2 and scene.round.capacity==5,"ranked mode blocks assisted moves and purchases")
	scene.save_game()
	var rank_saved: Dictionary=scene.player.state.session.duplicate(true)
	scene.discard_board()
	scene.round=null
	scene.screen="home"
	scene.player.state.session=rank_saved
	scene.restore_session()
	check(scene.ranked_attempt and scene.round!=null and scene.round.slots==2,"ranked save restored with four permanent frames")
	scene.end_attempt(false)
	check(not scene.ranked_attempt and scene.player.state.slots==4,"ranked exit preserves paid upgrades")
	scene.screen="home"
	scene.render()
	await process_frame
	await process_frame
	baseline_nodes=get_node_count()
	baseline_orphans=int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var stress_data: Dictionary=scene.load_level(10)
	for i in range(12):
		scene.screen="shop"
		scene.render()
		var stress_round:=BoltRound.new(stress_data)
		scene.world3d.make_board(stress_round,10,scene.COLS,{})
		scene.world3d.refresh_specials(stress_round)
		check(scene.world3d.screw_by_id.size()==stress_data.bolts.size(),"stress board complete "+str(i))
		await process_frame
		peak_resources=maxi(peak_resources,int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)))
		scene.world3d.clear_board()
		scene.screen="home"
		scene.render()
		await process_frame
		await process_frame
		check(get_node_count()<=baseline_nodes+2,"repeated screen/board cleanup "+str(i))
	check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))<=baseline_orphans+2,"stress has no accumulating orphan nodes")
	check(scene.world3d.text_mesh_cache.size()<=256 and scene.world3d.primitive_cache.size()<=384 and scene.world3d.hud_mesh_cache.size()<=384,"bounded geometry caches")
	print("STRESS nodes="+str(get_node_count())+" baseline="+str(baseline_nodes)+" resources_peak="+str(peak_resources)+" memory_static="+str(OS.get_static_memory_usage()))
	scene.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
