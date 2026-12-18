extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var output:=OS.get_environment("BOLTIVOX_ICON_PATH")
	if output=="":
		quit(1)
		return
	if ResourceLoader.exists("res://art/hybrid/blender_launcher.png"):
		var texture:=load("res://art/hybrid/blender_launcher.png") as Texture2D
		var rendered:=texture.get_image()
		quit(0 if rendered.get_size()==Vector2i(512,512) and rendered.save_png(output)==OK else 1)
		return
	create_timer(60.0).timeout.connect(func():quit(1))
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(512,512)
	viewport.own_world_3d=true
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var world:=BoltWorld3D.new()
	viewport.add_child(world)
	world.setup()
	world.make_icon([Color("#1878bd"),Color("#8543b9"),Color("#379b38"),Color("#c13878")])
	for i in range(5):
		await process_frame
		await RenderingServer.frame_post_draw
	var image:=viewport.get_texture().get_image()
	if image==null or image.get_width()!=512 or image.get_height()!=512:
		quit(1)
		return
	var unique: Dictionary={}
	for x in range(0,512,16):
		for y in range(0,512,16):
			unique[image.get_pixel(x,y).to_html()]=true
	if unique.size()<50:
		push_error("FAIL icon render too uniform")
		quit(1)
		return
	quit(0 if image.save_png(output)==OK else 1)
