extends SceneTree

# Focused actual game-viewport capture for incremental design approval.
# No gameplay state, level geometry or UI is destroyed in the shipped game.
func _initialize():
	call_deferred("run")

func capture_background(scene: Node, size: Vector2i, name: String) -> bool:
	scene.set_display_size(size,false)
	scene.screen="game"
	scene.world3d.show_screen("game",scene.COLS)
	scene.hybrid_ui.hide()
	scene.world3d.effects.hide()
	if is_instance_valid(scene.world3d.board):scene.world3d.board.hide()
	scene.world3d.clear_node(scene.world3d.panel_nodes)
	if not is_instance_valid(scene.world3d.game_model_backdrop) or not scene.world3d.game_model_backdrop.visible:
		push_error("FAIL supplied gameplay background not visible")
		return false
	scene.request_viewport_frame()
	for i in range(4):
		await process_frame
		await RenderingServer.frame_post_draw
	var img: Image=scene.viewport3d.get_texture().get_image()
	if img==null or img.get_size()!=size:
		push_error("FAIL invalid background capture")
		return false
	var out:=OS.get_environment("BOLTIVOX_VISUAL_DIR")
	if img.save_png(out.path_join(name+".png"))!=OK:
		push_error("FAIL cannot save "+name)
		return false
	print("FIELD_STAGE "+name+" "+str(size))
	return true

func run():
	var out:=OS.get_environment("BOLTIVOX_VISUAL_DIR")
	if out.is_empty():
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var scene=load("res://main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.player.state.settings.music=0
	scene.player.state.settings.sfx=0
	scene.apply_settings()
	var a: bool=await capture_background(scene,Vector2i(540,1200),"field-stage-01-background-tall-phone")
	var b: bool=await capture_background(scene,Vector2i(540,960),"field-stage-01-background")
	scene.queue_free()
	await process_frame
	quit(0 if a and b else 1)
