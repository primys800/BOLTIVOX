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
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.player.state.level = 1
	scene.player.state.lives = 5
	scene.player.state.slots = 2
	scene.player.state.session = {}
	# Exercise actual scene controls, pose restoration and inventory transactions.
	scene.start(1)
	await process_frame
	var first: String=scene.round.data.solution[0]
	var initial_size: int=scene.round.removed.size()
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
	var pose_after: Dictionary=scene.world3d.capture_poses()
	for key in pose_before:
		if pose_after.has(key):
			check(Vector3(pose_before[key][0],pose_before[key][1],pose_before[key][2]).distance_to(Vector3(pose_after[key][0],pose_after[key][1],pose_after[key][2]))<0.05,"undo restores 3D position")
	scene.discard_board()
	scene.round=null
	scene.screen="home"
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
	scene.nav("home")
	for i in range(1,11):
		scene.start(i)
		await process_frame
		check(scene.round != null and scene.round.status=="playing","scene opens level %d"%i)
		if scene.round == null:
			break
		check(scene.world3d.camera is Camera3D,"3D camera")
		check(scene.world3d.board is Node3D,"3D board")
		for body in scene.world3d.plate_by_id.values():
			check(body is RigidBody3D,"3D rigid plate")
		var counts: Dictionary = {}
		for b in scene.round.data.bolts:
			counts[int(b.plate)] = int(counts.get(int(b.plate),0))+1
		for descriptor in scene.round.data.plates:
			var geometry := BoltShapes.geometry(descriptor.shape)
			check(geometry.holes.size()==int(counts[int(descriptor.id)]),"shape hole count "+str(i)+":"+str(descriptor.id))
		for id in scene.round.data.solution:
			check(scene.anchors.has(id) and scene.round.available(id),"accessible anchored bolt "+str(i)+":"+id)
			if int(scene.round.by_id[id].kind)==1:
				scene.tap(id)
			scene.tap(id)
			var guard := 0
			while scene.busy and guard<120:
				await create_timer(0.02).timeout
				guard+=1
			await process_frame
		check(scene.round.status=="won","physical scene completes level %d"%i)
		scene.end_attempt(false)
		await process_frame
	check(scene.player.state.level==11,"ten levels unlock sequentially")
	for page in ["levels","shop","ranking","settings","daily","stats","home"]:
		scene.nav(page)
		await process_frame
		check(scene.ui.get_child_count()>0,"screen "+page)
		check(scene.world3d.panel_nodes.get_child_count()>0,"3D HUD "+page)
		for control in scene.ui.get_children():
			check(control is Button,"invisible input-only control")
	scene.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
