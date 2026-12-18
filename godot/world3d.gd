extends Node3D
class_name BoltWorld3D

const SCALE_PX = 0.01
const GEAR_DISPLAY_SCALE:=1.20
const GEAR_CENTER:=Vector2(270,515)
const POLISHED=preload("res://art/polished.gdshader")
const WOOD_SHADER=preload("res://art/wood.gdshader")
const ENAMEL_SHADER=preload("res://art/enamel.gdshader")
const ACRYLIC_SHADER=preload("res://art/acrylic_plate.gdshader")
const CHROME_SHADER=preload("res://art/chrome.gdshader")
const RENDERED_HUD=preload("res://art/rendered_hud.gdshader")
const HOME_ART=preload("res://art/hybrid/home_atlas.webp")
const HOME_CONTROLS=preload("res://art/hybrid/home_controls.webp")
# Regions from the reference-derived atlas. Nav tiles exclude their label plates.
const HUD_ICONS={
	"levels":Rect2(506,776,198,116),"shop":Rect2(710,776,200,116),
	"chest":Rect2(414,1080,166,144),"settings":Rect2(208,968,200,116),
	"magnet":Rect2(414,968,140,106),"hammer":Rect2(560,968,142,106),
	"shuffle":Rect2(708,968,146,106)
}
var rendered_hud_materials: Dictionary={}
var blender_hud_icons: Texture2D
const BLENDER_ICON_KEYS=["hint","undo","clear","extra","lives","ranking","profile","music","sfx","vibration","quality","language","reduced","rescue","shop","settings","levels","magnet","hammer","shuffle","pause"]
const TILE_COLORS=[Color("#238bc9"),Color("#9155c5"),Color("#51a936"),Color("#e49125"),Color("#d84f87"),Color("#12aaac"),Color("#645344")]
var game_model_atlas: Texture2D
var game_model_backdrop: MeshInstance3D
const GAME_MODEL_PATH="res://art/hybrid/boltivox_game_053.webp"
const GAME_MODEL_REGIONS={
	"background":Rect2(0,0,540,960),
	"gear":Rect2(544,0,431,361),
	"word_count":Rect2(544,365,151,158),
	"round_blue":Rect2(699,365,153,154),
	"words_panel":Rect2(544,527,432,149),
	"magnet":Rect2(544,680,149,143),
	"shop":Rect2(697,680,148,141),
	"hint":Rect2(849,680,99,140),
	"plate_orange":Rect2(0,964,115,285),
	"plate_blue":Rect2(119,964,115,285),
	"plate_purple":Rect2(238,964,116,285),
	"plate_green":Rect2(358,964,115,285),
	"plate_pink":Rect2(477,964,116,285),
	"screw":Rect2(597,964,134,146),
	"bolt_face":Rect2(735,964,144,145),
	"settings":Rect2(883,964,136,139),
	"word_blue":Rect2(0,1253,151,138),
	"word_purple":Rect2(155,1253,150,138),
	"word_teal":Rect2(309,1253,149,138),
	"word_orange":Rect2(462,1253,153,138),
	"button_blue":Rect2(619,1253,139,138),
	"button_orange":Rect2(762,1253,138,138),
	"button_pink":Rect2(0,1395,139,138),
	"button_purple":Rect2(143,1395,139,138),
	"button_green":Rect2(286,1395,139,138),
	"plus":Rect2(429,1395,136,136),
	"energy":Rect2(569,1395,135,135),
	"hammer":Rect2(708,1395,137,133),
	"heart":Rect2(849,1395,139,132),
	"badge":Rect2(0,1537,131,128),
	"cell_empty":Rect2(135,1537,126,124),
	"undo":Rect2(265,1537,127,122),
	"warning":Rect2(396,1537,122,122),
	"extra":Rect2(522,1537,144,121),
	"shuffle":Rect2(670,1537,134,120),
	"cell_gold":Rect2(808,1537,120,119),
	"pause":Rect2(0,1669,103,118),
	"cell_cream":Rect2(107,1669,114,115),
	"reserve_panel":Rect2(225,1669,433,115),
	"level":Rect2(662,1669,273,96),
	"counter":Rect2(0,1791,234,87),
	"dot_gold":Rect2(238,1791,47,48),
	"dot_gray":Rect2(289,1791,38,42)
}
var workshop_art: Texture2D
var logo_art: Texture2D
var workshop_backdrop: MeshInstance3D
var gear_art: Texture2D
var screw_art: Texture2D
var toolbar_art: Texture2D
const WORKSHOP_HUD=preload("res://art/workshop_hud.gdshader")
var workshop_hud_cache: Dictionary={}
const WORKSHOP_ART_PATH="res://art/hybrid/game_workshop.webp"
const LOGO_ART_PATH="res://art/hybrid/game_logo.webp"
var camera: Camera3D
var stage: Node3D
var board: Node3D
var decor: Node3D
var pin_body: StaticBody3D
var plate_by_id: Dictionary = {}
var plate_by_index: Dictionary = {}
var plate_modes: Dictionary = {}
var screw_meta: Dictionary = {}
var screw_by_id: Dictionary = {}
var pin_by_id: Dictionary = {}
var remaining: Dictionary = {}
var panel_nodes: Node3D
var effects: Node3D
var hud_depth: float = 3.1
var display_extra:=Vector2.ZERO
var hinted: Node3D
var decor_page := ""
var hud_mesh_cache: Dictionary = {}
var plate_mesh_cache: Dictionary = {}
var access_cache: Dictionary = {}
var material_cache: Dictionary = {}
var finish_cache: Dictionary = {}
var flat_cache: Dictionary = {}
var thread_mesh: ArrayMesh
var primitive_cache: Dictionary = {}
var logo_meshes: Dictionary = {}
var ornament_meshes: Dictionary = {}
var text_mesh_cache: Dictionary = {}
var collision_cache: Dictionary = {}

static func point(p: Vector2, z: float=0.0) -> Vector3:
	return Vector3((p.x-270.0)*SCALE_PX,(480.0-p.y)*SCALE_PX,z)

# Scale authored positions and all their geometry together. Saved poses remain
# in the original level coordinate system, so old sessions and undo remain valid.
static func gear_pose_position(pos: Vector3, factor: float) -> Vector3:
	var origin:=point(GEAR_CENTER)
	return Vector3(origin.x+(pos.x-origin.x)*factor,origin.y+(pos.y-origin.y)*factor,pos.z)

func mat(color: Color, metal: float=0.0, rough: float=0.32) -> StandardMaterial3D:
	var cache_key: String=str(color)+":"+str(metal)+":"+str(rough)
	if material_cache.has(cache_key):return material_cache[cache_key]
	var m := StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metal
	m.roughness=maxf(rough,0.48)
	m.metallic_specular=0.24
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if material_cache.size()>=512:material_cache.clear()
	material_cache[cache_key]=m
	return m

func mesh(parent: Node3D, resource: Mesh, color: Color, pos: Vector3, metal: float=0.0, rough: float=0.32) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh=resource
	n.material_override=mat(color,metal,rough)
	n.set_meta("original_color",color)
	parent.add_child(n)
	n.position=pos
	return n

func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, metal: float=0.0) -> MeshInstance3D:
	var key: String="box:"+str(size)
	if not primitive_cache.has(key):
		var m:=BoxMesh.new()
		m.size=size
		if primitive_cache.size()>=384:primitive_cache.clear()
		primitive_cache[key]=m
	return mesh(parent,primitive_cache[key],color,pos,metal)

func cylinder(parent: Node3D,r: float,depth: float,pos: Vector3,color: Color,metal: float=0.0) -> MeshInstance3D:
	var key: String="cyl:%.4f:%.4f"%[r,depth]
	if not primitive_cache.has(key):
		var m:=CylinderMesh.new()
		m.top_radius=r
		m.bottom_radius=r
		m.height=depth
		m.radial_segments=24
		if primitive_cache.size()>=384:primitive_cache.clear()
		primitive_cache[key]=m
	var n:=mesh(parent,primitive_cache[key],color,pos,metal)
	n.rotation.x=PI/2
	return n

# Meshes are immutable after caching. A changing label swaps resources rather
# than modifying shared glyph geometry, including joker donor exchanges.
func glyph_mesh(value: String, size: float, bold_face: bool=false) -> TextMesh:
	var key: String=JSON.stringify([value,size,bold_face])
	if not text_mesh_cache.has(key):
		var m:=TextMesh.new()
		m.text=value
		m.font_size=64
		if bold_face:
			var bold_font:=FontVariation.new()
			bold_font.base_font=ThemeDB.fallback_font
			bold_font.variation_embolden=0.65
			m.font=bold_font
		m.pixel_size=size/64.0
		m.depth=0.035
		if text_mesh_cache.size()>=256:text_mesh_cache.clear()
		text_mesh_cache[key]=m
	return text_mesh_cache[key]

func text_mesh(parent: Node3D, value: String, size: float, pos: Vector3, color: Color) -> MeshInstance3D:
	return mesh(parent,glyph_mesh(value,size),color,pos,0.15)

func replace_glyph(n: MeshInstance3D, value: String):
	if not is_instance_valid(n) or not n.mesh is TextMesh:return
	var old: TextMesh=n.mesh
	if old.text==value:return
	n.mesh=glyph_mesh(value,old.pixel_size*64.0,bool(n.get_meta("bold_face",false)))
	if n.has_meta("game_text_center"):
		var anchor: Vector3=n.get_meta("game_text_center")
		var bounds:=n.mesh.get_aabb()
		n.position=anchor-Vector3(bounds.get_center().x,bounds.get_center().y,0)
	if n.name=="Letter":
		var center:=Basis(Vector3.BACK,n.rotation.z)*n.mesh.get_aabb().get_center()
		n.position.x=-center.x
		n.position.y=-center.y
	if n.has_meta("fit_width"):
		var width: float=n.mesh.get_aabb().size.x
		var fit: float=n.get_meta("fit_width")
		n.scale.x=minf(1.0,fit/maxf(width,0.001))
		if n.has_meta("game_text_center"):
			var anchor: Vector3=n.get_meta("game_text_center")
			n.position.x=anchor.x-n.mesh.get_aabb().get_center().x*n.scale.x

func setup():
	if ResourceLoader.exists("res://art/hybrid/blender_hud_icons.webp"):
		blender_hud_icons=load("res://art/hybrid/blender_hud_icons.webp") as Texture2D
	if ResourceLoader.exists("res://art/hybrid/blender_gear.webp"):
		gear_art=load("res://art/hybrid/blender_gear.webp") as Texture2D
	if ResourceLoader.exists("res://art/hybrid/blender_screw.webp"):
		screw_art=load("res://art/hybrid/blender_screw.webp") as Texture2D
	if ResourceLoader.exists("res://art/hybrid/blender_toolbar.webp"):
		toolbar_art=load("res://art/hybrid/blender_toolbar.webp") as Texture2D
	thread_mesh=BoltMetalwork.thread()
	camera=Camera3D.new()
	add_child(camera)
	camera.position=Vector3(0,0,18)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=9.6
	camera.current=true
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#38241d")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#f1e8da")
	env.ambient_light_energy=0.49
	world_env.environment=env
	add_child(world_env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-35,-27,0)
	key.light_color=Color("#ffedda")
	key.light_energy=0.86
	key.shadow_enabled=true
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-22,33,0)
	fill.light_color=Color("#b6dcff")
	fill.light_energy=0.32
	add_child(fill)
	stage=Node3D.new()
	add_child(stage)
	build_workshop_room()
	if ResourceLoader.exists(WORKSHOP_ART_PATH):
		workshop_art=load(WORKSHOP_ART_PATH) as Texture2D
		# Scene art behind all 3D pieces, physics bodies, and HUD. Never a screen screenshot.
		workshop_backdrop=rendered_hud_quad(stage,Rect2(0,0,540,960),workshop_art,Rect2(Vector2.ZERO,Vector2(workshop_art.get_size())),Color.WHITE,false,-1.60)
		workshop_backdrop.name="RenderedWorkshopBackdrop"
		# Hide the previous decorative room only, not the physical board or effects.
		for item in stage.get_children():
			if item!=workshop_backdrop and item is Node3D:item.hide()
	if ResourceLoader.exists(GAME_MODEL_PATH):
		game_model_atlas=load(GAME_MODEL_PATH) as Texture2D
		game_model_backdrop=rendered_hud_quad(stage,Rect2(0,0,540,960),game_model_atlas,GAME_MODEL_REGIONS["background"],Color.WHITE,false,-1.54)
		game_model_backdrop.name="UserWorkshopBackdrop"
		game_model_backdrop.hide()
	if ResourceLoader.exists(LOGO_ART_PATH):
		logo_art=load(LOGO_ART_PATH) as Texture2D

	decor=Node3D.new()
	add_child(decor)
	panel_nodes=Node3D.new()
	add_child(panel_nodes)
	effects=Node3D.new()
	add_child(effects)

# Persistent real 3D workshop. All gameplay and touch targets remain independent.
func build_workshop_room():
	var wall:=box(stage,Vector3(5.65,9.9,0.18),Vector3(0,0,-1.85),Color("#493129"))
	wood_finish(wall,Color("#654639"))
	# Deep blue daylight window with modeled mullions and a softly layered garden.
	var window:=Node3D.new()
	stage.add_child(window)
	window.position=point(Vector2(270,248),-1.53)
	var surround:=mesh(window,rounded_mesh(508,478,22,0.18),Color("#754524"),Vector3.ZERO)
	wood_finish(surround,Color("#885632"))
	var sky:=mesh(window,rounded_mesh(482,452,12,0.10),Color("#3d9ad2"),Vector3(0,0,0.13))
	polish(sky,Color("#55b3e2"),0.15,0.0)
	for i in range(18):
		var tree:=SphereMesh.new()
		tree.radius=0.31+0.08*float(i%3)
		tree.height=tree.radius*2.0
		tree.radial_segments=12
		tree.rings=6
		var x: float=-2.1+float(i%9)*0.51
		var y: float=-1.65+float((i*7)%5)*0.34
		var foliage:=mesh(window,tree,Color(["#5f9a45","#8db453","#316b55"][i%3]),Vector3(x,y,0.22+float(i/9)*0.045))
		foliage.scale=Vector3(1.05,1.5,0.12)
		foliage.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-2.43,-0.82,0.82,2.43]:
		var mullion:=box(window,Vector3(0.12,4.66,0.20),Vector3(x,0,0.31),Color("#9c653c"))
		wood_finish(mullion,Color("#98613b"))
	for y in [-2.27,-0.75,0.75,2.27]:
		var crossbar:=box(window,Vector3(4.98,0.12,0.20),Vector3(0,y,0.33),Color("#ab7344"))
		wood_finish(crossbar,Color("#a26b40"))
	# Warm wooden workbench instead of wall-to-wall identical planks.
	for i in range(7):
		var plank:=box(stage,Vector3(5.62,0.80,0.16),point(Vector2(270,490+i*77),-1.05),Color("#a66835"))
		wood_finish(plank,Color("#a76b38").lightened(float(i%3)*0.045))
	var lip:=box(stage,Vector3(5.55,0.15,0.38),point(Vector2(270,735),-0.86),Color("#a76b38"))
	wood_finish(lip,Color("#ad6d38"))
	# Pendulum lamp: conical metal shade, brass rim and luminous warm bulb.
	var lamp:=Node3D.new()
	stage.add_child(lamp)
	lamp.position=point(Vector2(64,158),-0.62)
	var cord:=box(lamp,Vector3(0.035,1.12,0.035),Vector3(0,0.79,0),Color("#402a23"))
	cord.material_override=flat_material(Color("#402a23"),false)
	var shade:=CylinderMesh.new()
	shade.top_radius=0.10
	shade.bottom_radius=0.53
	shade.height=0.36
	shade.radial_segments=32
	var dome:=mesh(lamp,shade,Color("#354452"),Vector3(0,0.17,0),0.55)
	polish(dome,Color("#46556a"),0.54)
	var collar:=CylinderMesh.new()
	collar.top_radius=0.54
	collar.bottom_radius=0.54
	collar.height=0.045
	var rim:=mesh(lamp,collar,Color("#e9a94a"),Vector3(0,-0.015,0),0.4)
	polish(rim,Color("#e9a94a"),0.4,0.75)
	var bulb:=SphereMesh.new()
	bulb.radius=0.16
	bulb.height=0.25
	var glowing:=mesh(lamp,bulb,Color("#fff1b0"),Vector3(0,-0.085,0.03))
	var luminous:=StandardMaterial3D.new()
	luminous.albedo_color=Color("#fff1b0")
	luminous.emission_enabled=true
	luminous.emission=Color("#ffc456")
	luminous.emission_energy_multiplier=1.15
	glowing.material_override=luminous
	# Sculpted leaf clusters at the frame corners, outside the screw hit area.
	for side in [-1,1]:
		for i in range(10):
			var leaf:=SphereMesh.new()
			leaf.radius=0.22
			leaf.height=0.44
			leaf.radial_segments=16
			leaf.rings=8
			var px: float=270.0+side*(236.0-float(i%3)*17.0)
			var py: float=34.0+float(i)*13.0
			var color:=Color(["#7fbd2d","#4f9827","#a6c83b"][i%3])
			var blade:=mesh(stage,leaf,color,point(Vector2(px,py),-0.32+float(i%3)*0.035))
			blade.scale=Vector3(0.63,1.35,0.24)
			blade.rotation.z=float(side)*(-0.7+float(i%4)*0.31)
			polish(blade,color,0.3)
			blade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func clear_node(n: Node3D):
	for child in n.get_children():
		n.remove_child(child)
		child.queue_free()

func clear_board():
	clear_node(effects)
	if is_instance_valid(board):
		if board.get_parent()==self:remove_child(board)
		board.queue_free()
	board=null
	plate_by_id.clear()
	plate_by_index.clear()
	plate_modes.clear()
	screw_meta.clear()
	access_cache.clear()
	screw_by_id.clear()
	pin_by_id.clear()
	remaining.clear()

func tri(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3):
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

# Closed solid extrusion, including back and edge faces, generated from the level outline.
func solid(outline: Array, depth: float=0.18) -> ArrayMesh:
	var poly := PackedVector2Array(outline)
	var indices := Geometry2D.triangulate_polygon(poly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,indices.size(),3):
		var a := poly[indices[i]]*SCALE_PX
		var b := poly[indices[i+1]]*SCALE_PX
		var c := poly[indices[i+2]]*SCALE_PX
		tri(st,Vector3(a.x,-a.y,depth/2),Vector3(b.x,-b.y,depth/2),Vector3(c.x,-c.y,depth/2))
		tri(st,Vector3(c.x,-c.y,-depth/2),Vector3(b.x,-b.y,-depth/2),Vector3(a.x,-a.y,-depth/2))
	for i in range(poly.size()):
		var a := poly[i]*SCALE_PX
		var b := poly[(i+1)%poly.size()]*SCALE_PX
		var p := Vector3(a.x,-a.y,depth/2)
		var q := Vector3(b.x,-b.y,depth/2)
		var r := Vector3(b.x,-b.y,-depth/2)
		var s := Vector3(a.x,-a.y,-depth/2)
		tri(st,p,q,r)
		tri(st,p,r,s)
	st.generate_normals()
	return st.commit()

func plate_geometry(key: String) -> ArrayMesh:
	if not plate_mesh_cache.has(key):
		var geo:=BoltShapes.geometry(key)
		plate_mesh_cache[key]=BoltMetalwork.plate(geo.outline,geo.holes)
	return plate_mesh_cache[key]

func screw(parent: Node3D, offset: Vector3, letter: String, icy: bool, kind: int=0) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position=offset
	var collar:=cylinder(n,0.235,0.075,Vector3(0,0,0),Color("#77512d"),0.62)
	polish(collar,Color("#997042"),0.22,0.60)
	cylinder(n,0.202,0.10,Vector3(0,0,0.075),Color("#bcd6ed") if icy else Color("#dde5e8"),0.48)
	var cap_color:=Color("#ffe18b") if kind==BoltRound.JOKER else (Color("#e0f1ff") if icy else Color("#e5e7e9"))
	if not ornament_meshes.has("screw_crown"):ornament_meshes["screw_crown"]=BoltMetalwork.screw_crown()
	var cap:=mesh(n,ornament_meshes["screw_crown"],cap_color,Vector3(0,0,0.11),0.35)
	cap.name="ChromeCrown"
	chrome(cap,cap_color)
	# Same six machined notches and transforms, one surface instead of six draws.
	if not ornament_meshes.has("screw_notches"):
		var source:=BoxMesh.new()
		source.size=Vector3(0.027,0.043,0.015)
		var builder:=SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(6):
			var angle:=float(i)*TAU/6
			builder.append_from(source,0,Transform3D(Basis(Vector3.BACK,angle-PI/2),Vector3(cos(angle)*0.206,sin(angle)*0.206,0.117)))
		ornament_meshes["screw_notches"]=builder.commit()
	var notches:=mesh(n,ornament_meshes["screw_notches"],Color("#75644e"),Vector3.ZERO,0.3)
	notches.name="MachinedNotches"
	var shaft:=Node3D.new()
	n.add_child(shaft)
	shaft.name="ThreadedShaft"
	cylinder(shaft,0.095,0.27,Vector3(0,0,-0.12),Color("#a9b5bd"),0.76)
	mesh(shaft,thread_mesh,Color("#dbe2e5"),Vector3.ZERO,0.68,0.25)
	shaft.visible=false
	var glyph: String="★" if kind==BoltRound.JOKER else letter
	var size:=0.18 if glyph.length()>1 else 0.30
	var face:=text_mesh(n,glyph,size,Vector3(0,0,0.183),Color("#142839"))
	face.mesh=glyph_mesh(glyph,size,true)
	face.set_meta("bold_face",true)
	# Center the actual glyph bounds on the chrome crown rather than the font baseline.
	var glyph_center:=face.mesh.get_aabb().get_center()
	face.position.x=-glyph_center.x
	face.position.y=-glyph_center.y
	face.name="Letter"
	face.material_override=flat_material(Color("#142839"),false)
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not ornament_meshes.has("screw_bevel"):
		var bevel_ring:=TorusMesh.new()
		bevel_ring.inner_radius=0.167
		bevel_ring.outer_radius=0.205
		bevel_ring.rings=24
		bevel_ring.ring_segments=10
		ornament_meshes["screw_bevel"]=bevel_ring
	var lip:=mesh(n,ornament_meshes["screw_bevel"],Color("#aab9c5"),Vector3(0,0,0.132),0.55,0.36)
	lip.rotation.x=PI/2
	polish(lip,Color("#7a8b9a"),0.48,0.0)
	if kind in [BoltRound.LOCK,BoltRound.COLOR_LOCK]:
		var badge:=box(n,Vector3(0.15,0.11,0.05),Vector3(0,-0.20,0.17),Color("#cc7832") if kind==BoltRound.LOCK else Color("#6d69d2"),0.4)
		badge.name="LockBadge"
		var torus:=TorusMesh.new()
		torus.inner_radius=0.035
		torus.outer_radius=0.063
		var arch:=mesh(badge,torus,Color("#f8d77b"),Vector3(0,0.08,0.04),0.5)
		arch.rotation.x=PI/2
	if kind==BoltRound.SPRING or kind==BoltRound.CHAIN:
		var badge:=text_mesh(n,"S" if kind==BoltRound.SPRING else "C",0.11,Vector3(0,-0.28,0.17),Color("#ffed9c"))
		badge.name="MechanismBadge"
	if kind==BoltRound.DOUBLE:
		box(n,Vector3(0.011,0.12,0.015),Vector3(0,-0.12,0.164),Color("#b78039"))
	return n

func acrylic_finish(node: MeshInstance3D,color: Color):
	var size:=node.mesh.get_aabb().size
	var half:=Vector2(maxf(.01,size.x*.5),maxf(.01,size.y*.5))
	var key: String="acrylic:"+str(color)+":"+str(half)
	if not finish_cache.has(key):
		var material:=ShaderMaterial.new()
		material.shader=ACRYLIC_SHADER
		material.set_shader_parameter("base_color",color)
		material.set_shader_parameter("half_size",half)
		if game_model_atlas!=null:
			var hue:=color.h
			var art_key: String="plate_orange"
			if hue>=0.13 and hue<0.45:art_key="plate_green"
			elif hue>=0.45 and hue<0.70:art_key="plate_blue"
			elif hue>=0.70 and hue<0.85:art_key="plate_purple"
			elif hue>=0.85:art_key="plate_pink"
			var region: Rect2=GAME_MODEL_REGIONS[art_key]
			var atlas_size:=Vector2(game_model_atlas.get_size())
			material.set_shader_parameter("plate_art",game_model_atlas)
			material.set_shader_parameter("plate_region",Vector4(region.position.x/atlas_size.x,region.position.y/atlas_size.y,region.size.x/atlas_size.x,region.size.y/atlas_size.y))
			material.set_shader_parameter("has_plate_art",true)
		if finish_cache.size()>=512:finish_cache.clear()
		finish_cache[key]=material
	node.material_override=finish_cache[key]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func make_board(round: BoltRound, level: int, colors: Array, thawed: Dictionary, poses: Dictionary={}):
	clear_board()
	board=Node3D.new()
	add_child(board)
	pin_body=StaticBody3D.new()
	board.add_child(pin_body)
	# A dark shaped recess remains in the wooden board after parts are removed.
	for part in round.data.plates:
		if part.has("pose") and round.data.get("figure","")!="gear":figure_recess(part)
	var groups: Dictionary={}
	for b in round.data.bolts:
		if int(b.wave)==round.wave():
			var k := int(b.plate)
			if not groups.has(k): groups[k]=[]
			groups[k].append(b)
	var keys := groups.keys()
	keys.sort()
	keys.reverse()
	for key in keys:
		var bolts: Array=groups[key]
		if bolts.all(func(b):return round.removed.has(b.id)): continue
		var descriptor: Dictionary=round.data.plates[int(key)]
		var geometry := BoltShapes.geometry(descriptor.shape)
		var mode: String=descriptor.get("mechanism","normal")
		var factor: float=GEAR_DISPLAY_SCALE if String(descriptor.shape).begins_with("gear_bar_") else 1.0
		var row: int=int(key)%3
		var layer: int=int(key)/3
		var p := RigidBody3D.new()
		p.mass=1.5
		p.linear_damp=0.45
		p.angular_damp=0.28
		p.can_sleep=false
		p.axis_lock_linear_z=true
		p.axis_lock_angular_x=true
		p.axis_lock_angular_y=true
		p.gravity_scale=1.0
		p.collision_layer=0
		p.collision_mask=0
		p.set_meta("plate_shape",String(descriptor.shape))
		board.add_child(p)
		var shifts: Array=[[0,0,0],[-22,26,-12],[26,-26,20],[-20,15,24],[0,24,-24]]
		var design := (level-1)%5
		p.position=point(Vector2(270+float(shifts[design][row])+float(layer%2)*17,360+row*135+float(layer%3)*3),1.75-float(layer)*0.46)
		p.rotation.z=deg_to_rad(-float((row+design+layer)%3-1)*3.0)
		# Authored silhouette pieces override the legacy test/level layout.
		if descriptor.has("pose"):
			var authored: Array=descriptor.pose
			p.position=point(Vector2(float(authored[0]),float(authored[1])),float(authored[2]))
			p.rotation.z=deg_to_rad(float(authored[3]))
		if poses.has(str(key)):
			var pose=poses[str(key)]
			if valid_plate_pose(pose):
				p.position=Vector3(float(pose[0]),float(pose[1]),float(pose[2]))
				p.rotation.z=float(pose[3])
		p.position=gear_pose_position(p.position,factor)
		p.set_meta("geometry_scale",factor)
		plate_by_index[str(key)]=p
		plate_modes[p]=mode
		var color: Color=Color(String(descriptor.color)) if descriptor.has("color") else colors[(int(key)+level)%colors.size()]
		var surface:=mesh(p,plate_geometry(descriptor.shape),color,Vector3.ZERO,0.30,0.23)
		surface.name="MachinedPlate"
		surface.scale=Vector3(factor,factor,1.0)
		if String(descriptor.shape).begins_with("gear_bar_"):
			acrylic_finish(surface,color)
		elif mode!="glass":
			enamel(surface,color,String(descriptor.shape))
		if descriptor.shape=="robot_head":robot_face(p)
		if mode=="glass":
			var glass: StandardMaterial3D=surface.material_override.duplicate()
			surface.material_override=glass
			glass.albedo_color=Color(color.r,color.g,color.b,0.36)
			glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.metallic=0.05
			glass.roughness=0.12
			surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if descriptor.has("pose") and mode!="glass" and not String(descriptor.shape).begins_with("gear_bar_") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mode=="rail":
			for y in [-0.45,0.45]:
				box(board,Vector3(3.9,0.065,0.12),p.position+Vector3(0,y,-0.15),Color("#b5c2c9"),0.65)
		if mode=="hinge":
			cylinder(p,0.31,0.06,Vector3.ZERO,Color("#b98b4c"),0.55)
		var collision := CollisionShape3D.new()
		var shape_key: String=descriptor.shape
		if not collision_cache.has(shape_key):
			var convex:=ConvexPolygonShape3D.new()
			var pts:=PackedVector3Array()
			for pt in geometry.outline:
				for z in [-0.09,0.09]:
					pts.append(Vector3(pt.x*SCALE_PX*factor,-pt.y*SCALE_PX*factor,z))
			convex.points=pts
			collision_cache[shape_key]=convex
		collision.shape=collision_cache[shape_key]
		p.add_child(collision)
		remaining[p]=0
		for i in range(bolts.size()):
			var b: Dictionary=bolts[i]
			var v: Vector2=geometry.holes[i]
			var offset := Vector3(v.x*SCALE_PX*factor,-v.y*SCALE_PX*factor,0.105)
			if round.removed.has(b.id):continue
			var kind:=int(b.get("kind",0))
			var n := screw(p,offset,b.letter,kind==BoltRound.ICE and not thawed.has(b.id),kind)
			n.scale=Vector3(factor,factor,1.0)
			if String(descriptor.shape).begins_with("gear_bar_"):
				var letter_mesh: MeshInstance3D=n.get_node("Letter")
				letter_mesh.rotation.z=-p.rotation.z
				var center: Vector3=letter_mesh.mesh.get_aabb().get_center()
				var rotated:=Basis(Vector3.BACK,letter_mesh.rotation.z)*center
				letter_mesh.position.x=-rotated.x
				letter_mesh.position.y=-rotated.y
			screw_meta[b.id]=b.duplicate(true)

			if kind==BoltRound.HIDDEN:n.visible=round.exposed(b.id)
			var pin := PinJoint3D.new()
			board.add_child(pin)
			pin.global_position=p.to_global(Vector3(offset.x,offset.y,0))
			pin.node_a=pin_body.get_path()
			pin.node_b=p.get_path()
			pin_by_id[b.id]=pin
			screw_by_id[b.id]=n
			plate_by_id[b.id]=p
			remaining[p]+=1

func configure_display(size: Vector2i):
	display_extra=Vector2(size-Vector2i(540,960))
	camera.keep_aspect=Camera3D.KEEP_HEIGHT
	camera.size=float(size.y)*SCALE_PX
	if is_instance_valid(workshop_backdrop):
		var cover:=maxf(float(size.x)/540.0,float(size.y)/960.0)
		workshop_backdrop.scale=Vector3(cover,cover,1.0)
	if is_instance_valid(game_model_backdrop):
		var model_cover:=maxf(float(size.x)/540.0,float(size.y)/960.0)
		game_model_backdrop.scale=Vector3(model_cover,model_cover,1.0)

func layout_offset(page: String,y: float,modal: bool=false) -> Vector2:
	var fraction:=.5
	if page=="game" and not modal:
		fraction=0.0 if y<120.0 else (.25 if y<290.0 else (.76 if y>=736.0 and y<826.0 else (.88 if y>=826.0 else .5)))
	elif page=="home":
		if y<455.0:fraction=0.0
		elif y<535.0:fraction=.25
		elif y<645.0:fraction=.43
		elif y<745.0:fraction=.61
		elif y<817.0:fraction=.79
		elif y<935.0:fraction=.95
		else:fraction=1.0
	return Vector2(display_extra.x*.5,display_extra.y*fraction)

func hud_shift(page: String,original: Vector3) -> Vector3:
	var offset:=layout_offset(page,480.0-original.y/SCALE_PX,original.z>=4.2)-display_extra*.5
	return Vector3(offset.x*SCALE_PX,-offset.y*SCALE_PX,0)

func layout_hud(page: String):
	for child in panel_nodes.get_children():
		if child is Node3D:
			var shift:=hud_shift(page,child.position)
			child.position+=shift
			if child.has_meta("game_text_center"):
				child.set_meta("game_text_center",Vector3(child.get_meta("game_text_center"))+shift)

func board_position(display_point: Vector2) -> Vector2:
	return display_point-display_extra*.5

func pixel(id: String) -> Vector2:
	if not screw_by_id.has(id):return Vector2.ZERO
	var n: Node3D=screw_by_id[id]
	return board_position(camera.unproject_position(n.global_position+Vector3(0,0,0.15)))

func release(id: String):
	if not screw_by_id.has(id):return
	var n: Node3D=screw_by_id[id]
	var p: RigidBody3D=plate_by_id[id]
	var meta: Dictionary=screw_meta.get(id,{})
	var kind:=int(meta.get("kind",0))
	if kind in [BoltRound.SPRING,BoltRound.CHAIN]:
		for target in meta.get("linked_plates",[]):
			var other=plate_by_index.get(str(target))
			if is_instance_valid(other) and other!=p and int(remaining.get(other,0))>0:
				other.sleeping=false
				other.apply_central_impulse(Vector3(0.15,-0.12,0))
				other.apply_torque_impulse(Vector3(0,0,0.07))
	screw_meta.erase(id)
	access_cache.erase(id)
	var joint: PinJoint3D=pin_by_id[id]
	joint.node_a=NodePath("")
	joint.node_b=NodePath("")
	joint.queue_free()
	screw_by_id.erase(id)
	pin_by_id.erase(id)
	plate_by_id.erase(id)
	# Hide the extracted head immediately, even before deferred deletion.
	n.visible=false
	n.queue_free()
	remaining[p]-=1
	p.sleeping=false
	if remaining[p]==1:
		# One remaining pin: a small physical impulse starts pendulum motion.
		# Gravity and the off-center pin then determine the swing, not a tween.
		p.apply_torque_impulse(Vector3(0,0,0.12))
	if remaining[p]==0:
		# Fade only the detached acrylic's own material. Other plates share an
		# immutable material and must not disappear with it.
		var surface:=p.get_node_or_null("MachinedPlate") as MeshInstance3D
		if is_instance_valid(surface) and surface.material_override is ShaderMaterial and surface.material_override.shader==ACRYLIC_SHADER:
			var local_material: ShaderMaterial=surface.material_override.duplicate()
			surface.material_override=local_material
			var disappear:=p.create_tween()
			disappear.tween_interval(.35)
			disappear.tween_method(func(a: float):local_material.set_shader_parameter("fade",a),1.0,0.0,.50)
		# Once unpinned, the falling plate cannot cover another selectable screw.
		p.axis_lock_linear_z=false
		p.linear_velocity.z=-0.35 if String(p.get_meta("plate_shape","")).begins_with("gear_bar_") else -4.5
		if plate_modes.get(p,"normal")=="rail":
			p.axis_lock_linear_y=true
			p.axis_lock_angular_z=true
			p.gravity_scale=0.0
			p.linear_velocity=Vector3(2.2,0,-4.5)
			get_tree().create_timer(0.40).timeout.connect(func():
				if is_instance_valid(p):
					p.axis_lock_linear_y=false
					p.axis_lock_angular_z=false
					p.gravity_scale=1.0)
		else:
			p.apply_central_impulse(Vector3(0.12,-0.5,0))
			p.apply_torque_impulse(Vector3(0,0,0.08))
		var timer:=get_tree().create_timer(2.0)
		timer.timeout.connect(func():
			if is_instance_valid(p):
				remaining.erase(p)
				plate_modes.erase(p)
				for key in plate_by_index.keys():
					if plate_by_index[key]==p:plate_by_index.erase(key)
				p.queue_free())

func thaw(id: String):
	if screw_by_id.has(id):
		var n: Node3D=screw_by_id[id]
		for i in [1,2]:
			var part: MeshInstance3D=n.get_child(i)
			var tint:=Color("#dde5e8") if i==1 else Color("#f4efde")
			if i==2:chrome(part,Color("#e5e7e9"))
			else:part.material_override=mat(tint,0.48)
			part.set_meta("original_color",Color("#e5e7e9") if i==2 else tint)
			part.set_meta("base_material",part.material_override)
		access_cache.erase(id)

func show_screen(page: String, colors: Array):
	clear_node(panel_nodes)
	hud_depth=3.1
	if is_instance_valid(game_model_backdrop):
		game_model_backdrop.visible=page=="game"
		if is_instance_valid(workshop_backdrop):workshop_backdrop.visible=page!="game"
	if decor_page==page:return
	decor_page=page
	clear_node(decor)
	if page=="game":
		# Gear-shaped wooden fixture behind the actual removable plates.
		var teeth: Array=[]
		for i in range(80):
			var angle:=float(i)*TAU/80.0
			var radius:=205.0 if i%5 in [1,2,3] else 186.0
			teeth.append(Vector2(cos(angle)*radius,sin(angle)*radius))
		if not ornament_meshes.has("workshop_gear"):
			ornament_meshes["workshop_gear"]=BoltMetalwork.beveled(teeth,[],0.22,3.0)
		var gear:=mesh(decor,ornament_meshes["workshop_gear"],Color("#b87839"),point(Vector2(270,515),-0.91))
		gear.name="WoodenGearBackplate"
		wood_finish(gear,Color("#c6843c"))
		var ring_back:=cylinder(decor,1.73,0.11,point(Vector2(270,515),-0.745),Color("#69401e"),0.10)
		wood_finish(ring_back,Color("#67401e"))
		var ring_edge:=TorusMesh.new()
		ring_edge.inner_radius=1.72
		ring_edge.outer_radius=1.81
		ring_edge.rings=72
		ring_edge.ring_segments=12
		var border_ring:=mesh(decor,ring_edge,Color("#e3a652"),point(Vector2(270,515),-0.69),0.42)
		border_ring.rotation.x=PI/2
		polish(border_ring,Color("#e3a652"),0.40,0.65)
		for a in [0.0,PI/2,PI,PI*1.5]:
			var center:=Vector2(270,515)+Vector2(cos(a),sin(a))*191.0
			var head:=cylinder(decor,0.115,0.07,point(center,-0.68),Color("#d5dce5"),0.55)
			polish(head,Color("#c7d3df"),0.60)
			for turn in [0.0,PI/2]:
				var slot:=box(decor,Vector3(0.12,0.026,0.018),point(center,-0.633),Color("#4c4542"))
				slot.rotation.z=turn
		if game_model_atlas!=null:
			for item in decor.get_children():
				if item is Node3D:item.hide()
			var model_gear:=rendered_hud_quad(decor,Rect2(36,282,468,466),game_model_atlas,GAME_MODEL_REGIONS["gear"],Color.WHITE,false,-0.64)
			model_gear.name="BlenderGearBackplate"
		elif gear_art!=null:
			for item in decor.get_children():
				if item is Node3D:item.hide()
			var rendered_gear:=rendered_hud_quad(decor,Rect2(45,290,450,450),gear_art,Rect2(Vector2.ZERO,Vector2(gear_art.get_size())),Color.WHITE,false,-0.64)
			rendered_gear.name="BlenderGearBackplate"
		var tray:=mesh(decor,rounded_mesh(514,439,30,0.32),Color("#59301b"),point(Vector2(270,514),-0.55))
		wood_finish(tray,Color("#754527"))
		tray.visible=false
		var felt:=mesh(decor,rounded_mesh(485,413,24,0.10),Color("#b17537"),point(Vector2(270,514),-0.35))
		wood_finish(felt,Color("#8b5029"))
		felt.visible=false
		for x in [22,518]:
			var rail:=box(decor,Vector3(0.15,4.22,0.20),point(Vector2(x,514),-0.30),Color("#b97935"),0.22)
			polish(rail,Color("#b97935"),0.1,0.72)
			rail.visible=false
		for y in [299,728]:
			var rail:=box(decor,Vector3(5.0,0.14,0.20),point(Vector2(270,y),-0.30),Color("#b97935"),0.22)
			polish(rail,Color("#b97935"),0.1,0.72)
			rail.visible=false
		for x in [34,506]:
			for y in [311,716]:
				var bolt:=cylinder(decor,0.075,0.035,point(Vector2(x,y),-0.16),Color("#d6a757"),0.45)
				polish(bolt,Color("#d6a757"),0.2,0.75)
				bolt.visible=false
		# 120 identical peg holes are one instanced mesh instead of 120 nodes.
		var peg_mesh:=CylinderMesh.new()
		peg_mesh.top_radius=0.022
		peg_mesh.bottom_radius=0.022
		peg_mesh.height=0.012
		peg_mesh.radial_segments=24
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=peg_mesh
		batch.instance_count=range(55,500,40).size()*range(320,720,40).size()
		var instance:=0
		for x in range(55,500,40):
			for y in range(320,720,40):
				batch.set_instance_transform(instance,Transform3D(Basis(Vector3.RIGHT,PI/2),point(Vector2(x,y),-0.29)))
				instance+=1
		var pegs:=MultiMeshInstance3D.new()
		pegs.name="PegHoleBatch"
		pegs.multimesh=batch
		pegs.material_override=flat_material(Color("#603b25"),false)
		decor.add_child(pegs)
		pegs.visible=false
		for y in range(330,710,20):
			for x in [42,498]:
				var tick:=box(decor,Vector3(0.09 if y%60==30 else 0.045,0.013,0.012),point(Vector2(x,y),-0.22),Color("#a38a63"))
				tick.visible=false
		return
	if page=="home":
		workshop_props()
		workshop_detail()
		# A raised demonstration jig in the center of the workshop.
		var jig:=Node3D.new()
		decor.add_child(jig)
		jig.position=point(Vector2(270,343),0.10)
		jig.rotation=Vector3(-0.13,0.12,-0.075)
		var foundation:=mesh(jig,rounded_mesh(397,244,38,0.27),Color("#4d2917"),Vector3.ZERO)
		wood_finish(foundation,Color("#80502a"))
		var edge:=mesh(jig,rounded_mesh(383,230,35,0.12),Color("#cf9c4c"),Vector3(0,0,0.17))
		polish(edge,Color("#cf9c4c"),0.2,0.9)
		var table:=mesh(jig,rounded_mesh(365,216,30,0.14),Color("#926533"),Vector3(0,0,0.25))
		wood_finish(table,Color("#a57442"))
		for x in [-1.6,1.6]:
			for y in [-0.77,0.77]:
				var cap:=cylinder(jig,0.085,0.08,Vector3(x,y,0.36),Color("#d9ae5d"),0.55)
				polish(cap,Color("#d9ae5d"),0.2,0.85)
		# The approved home sketch has a layered word-puzzle jig with raised W O R D
		# screws, not a screenshot of a playable robot.
		var demo:=Node3D.new()
		jig.add_child(demo)
		demo.position=Vector3(0,0,0.47)
		demo.rotation=Vector3(-0.24,0.12,0.10)
		var bottom:=mesh(demo,rounded_mesh(307,198,28,0.20),Color("#8d39d2"),Vector3.ZERO)
		enamel(bottom,Color("#a33ce9"))
		var outline:=rounded_outline(278,180,24)
		var cutouts: Array=[BoltMetalwork.ring(Vector2(-105,55),17),BoltMetalwork.ring(Vector2(105,-55),17)]
		if not ornament_meshes.has("home_wood_plate"):
			ornament_meshes["home_wood_plate"]=BoltMetalwork.beveled(outline,cutouts,0.23,3.2)
		var upper:=mesh(demo,ornament_meshes["home_wood_plate"],Color("#d79742"),Vector3(0,0,0.24))
		wood_finish(upper,Color("#d79543"))
		var top_outline:=BoltMetalwork.polygon([[-110,-57],[-85,-76],[-43,-76],[-25,-52],[25,-52],[43,-76],[85,-76],[110,-57],[110,57],[85,76],[43,76],[25,52],[-25,52],[-43,76],[-85,76],[-110,57]])
		if not ornament_meshes.has("home_chrome_plate"):
			ornament_meshes["home_chrome_plate"]=BoltMetalwork.beveled(top_outline,[],0.20,4.0)
		var top:=mesh(demo,ornament_meshes["home_chrome_plate"],Color("#dce7ee"),Vector3(0,0,0.52),0.65,0.23)
		polish(top,Color("#c8d9e4"),0.76)
		for i in range(4):
			var x: float=-0.72 if i%2==0 else 0.72
			var y: float=0.48 if i<2 else -0.48
			var pin:=Node3D.new()
			demo.add_child(pin)
			pin.position=Vector3(x,y,0.70)
			var stem:=cylinder(pin,0.115,0.30,Vector3(0,0,0.09),Color("#a6b4c1"),0.72)
			polish(stem,Color("#b6c3ce"),0.55)
			mesh(pin,thread_mesh,Color("#dae2e8"),Vector3(0,0,0.08),0.65)
			var tint:=Color(["#e923aa","#ffbc18","#08a9e8","#65c91b"][i])
			var cap:=cylinder(pin,0.255,0.15,Vector3(0,0,0.30),tint)
			polish(cap,tint,0.85,0.0,0.9)
			var letter:=text_mesh(pin,"WORD".substr(i,1),0.28,Vector3(0,0,0.40),Color("#15202e"))
			var center:=letter.mesh.get_aabb().get_center()
			letter.position.x=-center.x
			letter.position.y=-center.y
			letter.material_override=flat_material(Color("#15202e"),false)

		build_logo(decor,point(Vector2(270,143),1.8),0.86)

# Rounded rectangles are actual polygonal solids with separate brass rims and caps.
func rounded_outline(width: float, height: float, radius: float) -> Array:
	var pts: Array=[]
	var r:=clampf(radius,1.0,minf(width,height)/2.0-0.5)
	var centers: Array=[Vector2(width/2-r,-height/2+r),Vector2(width/2-r,height/2-r),Vector2(-width/2+r,height/2-r),Vector2(-width/2+r,-height/2+r)]
	for i in range(4):
		var center: Vector2=centers[i]
		for j in range(5):
			var angle:=deg_to_rad(-90.0+float(i)*90.0+float(j)*22.5)
			pts.append(center+Vector2(cos(angle),sin(angle))*r)
	return pts

func rounded_mesh(width: float,height: float,radius: float,depth: float) -> ArrayMesh:
	var key: String="%.3f:%.3f:%.3f:%.3f"%[width,height,radius,depth]
	if not hud_mesh_cache.has(key):
		if hud_mesh_cache.size()>=384:hud_mesh_cache.clear()
		hud_mesh_cache[key]=BoltMetalwork.beveled(rounded_outline(width,height,radius),[],depth,minf(4.0,minf(width,height)*0.08))
	return hud_mesh_cache[key]

# Rendered art is drawn as depth-tested quads, so it follows the existing
# 3D HUD layering and never replaces the physical puzzle or touch hitboxes.
func rendered_hud_quad(parent: Node3D,rect: Rect2,tex: Texture2D,region: Rect2,tint: Color,button_skin: bool,depth: float) -> MeshInstance3D:
	var q:=QuadMesh.new()
	q.size=rect.size*SCALE_PX
	var n:=MeshInstance3D.new()
	n.mesh=q
	var key:=str(tex.resource_path)+str(region)+str(rect.size if button_skin else Vector2.ZERO)+str(tint)+str(button_skin)
	if not rendered_hud_materials.has(key):
		var m:=ShaderMaterial.new()
		m.shader=RENDERED_HUD
		m.set_shader_parameter("art",tex)
		var sz:=Vector2(tex.get_size())
		m.set_shader_parameter("region",Vector4(region.position.x/sz.x,region.position.y/sz.y,region.size.x/sz.x,region.size.y/sz.y))
		m.set_shader_parameter("target_size",rect.size)
		m.set_shader_parameter("source_size",region.size)
		m.set_shader_parameter("tint",tint)
		m.set_shader_parameter("button_skin",button_skin)
		m.set_shader_parameter("restore_cream",game_model_atlas!=null and tex==game_model_atlas and region==Rect2(GAME_MODEL_REGIONS["cell_cream"]))
		if rendered_hud_materials.size()>=256:rendered_hud_materials.clear()
		rendered_hud_materials[key]=m
	n.material_override=rendered_hud_materials[key]
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	n.position=point(rect.get_center(),depth)
	return n

func rendered_game_logo(rect: Rect2):
	if logo_art!=null:
		var n:=rendered_hud_quad(panel_nodes,rect,logo_art,Rect2(Vector2.ZERO,Vector2(logo_art.get_size())),Color.WHITE,false,hud_depth+0.22)
		n.name="RenderedGameLogo"
		return n
	return build_logo(panel_nodes,point(rect.get_center(),hud_depth-0.05),0.40)

# Independent rounded HUD surfaces. Only gameplay uses this skin; existing home
# and secondary menus retain their previous rendering until their own redesign.
func workshop_hud(rect: Rect2,tint: Color,radius: float,offset: float=0.0,style: int=0) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=rect.size*SCALE_PX
	n.mesh=q
	var key:=str(rect.size)+str(tint)+str(radius)+str(style)
	if not workshop_hud_cache.has(key):
		var material:=ShaderMaterial.new()
		material.shader=WORKSHOP_HUD
		material.set_shader_parameter("size_px",rect.size)
		material.set_shader_parameter("radius_px",radius)
		material.set_shader_parameter("base_color",tint)
		material.set_shader_parameter("style",style)
		if workshop_hud_cache.size()>=192:workshop_hud_cache.clear()
		workshop_hud_cache[key]=material
	n.material_override=workshop_hud_cache[key]
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel_nodes.add_child(n)
	n.position=point(rect.get_center(),hud_depth+offset+0.20)
	return n

func ui_button_face(rect: Rect2,tint: Color,offset: float=0.10) -> Node3D:
	if decor_page=="game":
		var n:=workshop_hud(rect,tint,minf(20.0,minf(rect.size.x,rect.size.y)*0.29),offset,0)
		n.name="RenderedButtonFace"
		n.set_meta("rendered_button",true)
		return n
	# Leave tiny +/- and narrow utility buttons on their existing rounded geometry.
	if rect.size.x<40 or rect.size.y<28:
		return ui_surface(rect,tint,17,offset)
	var node:=Node3D.new()
	node.name="RenderedButtonFace"
	panel_nodes.add_child(node)
	node.position=point(rect.get_center(),hud_depth+offset)
	var tex: Texture2D=toolbar_art if toolbar_art!=null and rect.size.x<=110 and rect.size.y>=rect.size.x*0.72 else HOME_CONTROLS
	var region:=Rect2(0,0,324,100)
	var recolor:=true
	if tex==toolbar_art:
		var best:=INF
		var tile:=6
		for i in range(TILE_COLORS.size()):
			var c: Color=TILE_COLORS[i]
			var dist:=Vector3(c.r-tint.r,c.g-tint.g,c.b-tint.b).length_squared()
			if dist<best:
				best=dist
				tile=i
		region=Rect2((tile%4)*256,(tile/4)*256,256,256)
		recolor=false
	var art:=rendered_hud_quad(node,rect,tex,region,tint,recolor,0.0)
	art.position=Vector3(0,0,0.205)
	node.set_meta("rendered_button",true)
	return node

func game_skin(key: String,rect: Rect2,tint: Color=Color.WHITE,offset: float=0.0,fit: bool=false) -> MeshInstance3D:
	if game_model_atlas==null or not GAME_MODEL_REGIONS.has(key):
		return workshop_hud(rect,Color("#8c4c26"),12,offset,1)
	var region: Rect2=GAME_MODEL_REGIONS[key]
	var r:=rect
	if fit:
		var scale_factor:=minf(rect.size.x/region.size.x,rect.size.y/region.size.y)
		var size:=region.size*scale_factor
		r=Rect2(rect.get_center()-size/2,size)
	var node:=rendered_hud_quad(panel_nodes,r,game_model_atlas,region,tint,false,hud_depth+offset+0.12)
	node.name="GameModel_"+key
	return node

func rendered_hud_icon(key: String,rect: Rect2,offset: float) -> Node3D:
	if decor_page=="game" and game_model_atlas!=null and hud_depth<4.2:
		var mapped: String={"lives":"heart"}.get(key,key)
		if GAME_MODEL_REGIONS.has(mapped):
			var model_node:=game_skin(mapped,rect,Color.WHITE,offset+0.24,true)
			model_node.name="RenderedIcon_"+key
			model_node.set_meta("rendered_icon",key)
			return model_node
	var tex: Texture2D=HOME_ART
	var region: Rect2=HUD_ICONS.get(key,Rect2())
	if blender_hud_icons!=null and BLENDER_ICON_KEYS.has(key):
		var i: int=BLENDER_ICON_KEYS.find(key)
		tex=blender_hud_icons
		region=Rect2((i%6)*128,(i/6)*128,128,128)
	if key=="coin":
		tex=HOME_CONTROLS
		region=Rect2(328,0,72,72)
	if region.size==Vector2.ZERO:return null
	var aspect:=region.size.x/region.size.y
	var size:=rect.size
	if size.x/size.y>aspect:size.x=size.y*aspect
	else:size.y=size.x/aspect
	var fitted:=Rect2(rect.get_center()-size/2,size)
	var node:=rendered_hud_quad(panel_nodes,fitted,tex,region,Color.WHITE,false,hud_depth+offset+0.24)
	node.name="RenderedIcon_"+key
	node.set_meta("rendered_icon",key)
	return node

func ui_surface(rect: Rect2, color: Color, radius: float=15.0, depth_offset: float=0.0) -> Node3D:
	if decor_page=="game":
		var style:=0
		if color.r>color.b*1.35 and color.r<0.75:style=1
		if color.r>0.78 and color.g>0.65 and color.b<0.7:style=2
		if color.r>0.65 and absf(color.r-color.b)<0.16 and color.b>0.70:style=3
		return workshop_hud(rect,color,radius,depth_offset,style)
	var n:=Node3D.new()
	panel_nodes.add_child(n)
	n.position=point(rect.get_center(),hud_depth+depth_offset)
	var width:=rect.size.x
	var height:=rect.size.y
	var backing:=mesh(n,rounded_mesh(width,height,radius,0.23),color.darkened(0.46),Vector3(0,-0.035,-0.065))
	polish(backing,color.darkened(0.46),0.12,0.0)
	var rim:=mesh(n,rounded_mesh(width,height,radius,0.16),Color("#d9a34d"),Vector3(0,0,0.03),0.55)
	polish(rim,Color("#e9b557"),0.55,0.95)
	var cap:=mesh(n,rounded_mesh(maxf(2,width-10),maxf(2,height-10),maxf(1,radius-5),0.15),color,Vector3(0,0,0.12))
	if width>280 and height>90 and color.s>0.35 and color.v<0.70:
		wood_finish(cap,color.lightened(0.09))
	else:
		polish(cap,color,0.95 if color.v>0.25 else 0.20,0.0,0.86 if color.s>0.36 else 0.0)
	return n

func ui_text(rect: Rect2, value: String, fs: int, color: Color, offset: float=0.29) -> MeshInstance3D:
	var n:=text_mesh(panel_nodes,value,float(fs)*SCALE_PX,point(rect.get_center()+Vector2(0,float(fs)*0.20),hud_depth+offset),color)
	n.material_override=flat_material(color,true)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if decor_page=="game":
		n.mesh=glyph_mesh(value,float(fs)*SCALE_PX,true)
		n.set_meta("bold_face",true)
		var anchor:=point(rect.get_center(),hud_depth+offset)
		n.set_meta("game_text_center",anchor)
		var center:=n.mesh.get_aabb().get_center()
		n.position=anchor-Vector3(center.x,center.y,0)
	# Fit very long labels without clipping narrow buttons.
	var width:=n.mesh.get_aabb().size.x
	var max_width:=maxf(0.1,(rect.size.x-8)*SCALE_PX)
	n.set_meta("fit_width",max_width)
	if width>max_width:
		n.scale.x=max_width/width
		if n.has_meta("game_text_center"):
			var anchor: Vector3=n.get_meta("game_text_center")
			n.position.x=anchor.x-n.mesh.get_aabb().get_center().x*n.scale.x
	return n

func set_ui_text(n: MeshInstance3D, value: String):
	replace_glyph(n,value)

func ui_icon(key: String, rect: Rect2, offset: float=0.31):
	var rendered:=rendered_hud_icon(key,rect,offset)
	if rendered!=null:return rendered
	var n:=Node3D.new()
	panel_nodes.add_child(n)
	n.position=point(rect.get_center(),hud_depth+offset)
	var unit:=minf(rect.size.x,rect.size.y)*SCALE_PX
	n.scale=Vector3.ONE*unit/0.60
	var brass:=Color("#edc064")
	var steel:=Color("#d8e3e8")
	var navy:=Color("#274356")
	cylinder(n,0.27,0.075,Vector3.ZERO,Color("#5f422c"),0.3)
	var coin_base:=cylinder(n,0.235,0.055,Vector3(0,0,0.065),brass,0.5)
	polish(coin_base,brass,0.35,0.75)
	match key:
		"levels":
			for i in range(3):
				var height:=0.11+float(i)*0.08
				box(n,Vector3(0.087,height,0.06),Vector3(-0.13+float(i)*0.13,-0.15+height/2,0.12),navy,0.4)
		"shop":
			box(n,Vector3(0.30,0.22,0.12),Vector3(0,-0.055,0.14),Color("#784a26"),0.25)
			for i in range(5):
				var stripe:=box(n,Vector3(0.064,0.13,0.15),Vector3(-0.128+float(i)*0.064,0.105,0.15),Color("#d64135") if i%2==0 else Color("#fff0c2"))
				stripe.rotation.x=0.18
			box(n,Vector3(0.12,0.14,0.025),Vector3(0.015,-0.07,0.212),Color("#63b0d4"),0.15)
		"coin":
			cylinder(n,0.16,0.065,Vector3(0,0,0.13),brass,0.65)
			text_mesh(n,"★",0.24,Vector3(0,-0.08,0.18),navy)
		"chest":
			box(n,Vector3(0.34,0.23,0.13),Vector3(0,-0.045,0.12),Color("#87502a"),0.1)
			box(n,Vector3(0.36,0.08,0.14),Vector3(0,0.105,0.13),brass,0.5)
			for x in [-0.10,0.10]:
				box(n,Vector3(0.05,0.23,0.025),Vector3(x,-0.04,0.20),brass,0.55)
		"ranking":
			trophy(n,Vector3(0,0.015,0.16),0.43)
		"settings":
			cylinder(n,0.12,0.09,Vector3(0,0,0.12),navy,0.3)
			for i in range(8):
				var angle:=float(i)*TAU/8
				var tooth:=box(n,Vector3(0.075,0.075,0.065),Vector3(cos(angle)*0.15,sin(angle)*0.15,0.12),navy,0.3)
				tooth.rotation.z=angle
			cylinder(n,0.052,0.025,Vector3(0,0,0.18),brass,0.4)
		"music":
			var note_color:=Color("#316c9d")
			for x in [-0.115,0.105]:
				var head:=cylinder(n,0.079,0.06,Vector3(x-0.035,-0.125,0.15),note_color,0.35)
				polish(head,note_color,0.46,0.0,0.75)
				box(n,Vector3(0.035,0.25,0.06),Vector3(x,0.005,0.15),note_color,0.25)
			var beam:=box(n,Vector3(0.255,0.052,0.065),Vector3(-0.005,0.13,0.15),note_color,0.25)
			beam.rotation.z=0.13
		"sfx":
			box(n,Vector3(0.10,0.16,0.085),Vector3(-0.115,0,0.14),navy,0.4)
			var cone:=mesh(n,BoltMetalwork.beveled([Vector2(-6,-7),Vector2(5,-15),Vector2(5,15),Vector2(-6,7)],[],0.075,1.0),navy,Vector3(0,0,0.16),0.35)
			polish(cone,navy,0.25,0.0)
			for i in range(2):
				for j in range(5):
					var angle:=deg_to_rad(-45.0+float(j)*22.5)
					var r:=0.10+float(i)*0.062
					var dot:=cylinder(n,0.018,0.025,Vector3(0.045+cos(angle)*r,sin(angle)*r,0.19),Color("#427cb0"),0.3)
					polish(dot,Color("#427cb0"),0.25,0.0)
		"vibration":
			var device:=mesh(n,rounded_mesh(19,33,4,0.09),navy,Vector3(0,0,0.14))
			polish(device,navy,0.5,0.0)
			var display:=mesh(n,rounded_mesh(14,23,2,0.025),Color("#71bac9"),Vector3(0,0.025,0.20))
			polish(display,Color("#71bac9"),0.3,0.0,0.6)
			for x in [-0.17,0.17]:
				for y in [-0.08,0.08]:
					var tick:=box(n,Vector3(0.032,0.085,0.035),Vector3(x,y,0.16),navy,0.3)
					tick.rotation.z=0.28 if x*y>0 else -0.28
		"quality":
			var monitor:=mesh(n,rounded_mesh(34,24,4,0.075),navy,Vector3(0,0.025,0.14))
			polish(monitor,navy,0.28,0.0)
			var screen_face:=mesh(n,rounded_mesh(28,18,2,0.035),Color("#65aac9"),Vector3(0,0.025,0.19))
			polish(screen_face,Color("#65aac9"),0.45,0.0,0.75)
			box(n,Vector3(0.055,0.075,0.06),Vector3(0,-0.13,0.13),navy,0.35)
			box(n,Vector3(0.20,0.035,0.065),Vector3(0,-0.17,0.13),navy,0.35)
			text_mesh(n,"★",0.14,Vector3(0,-0.02,0.22),Color("#fff4cf"))
		"reduced":
			for i in range(3):
				var line:=mesh(n,rounded_mesh(27-float(i)*5.0,3.5,1.4,0.04),navy,Vector3(-0.025-float(i)*0.025,-0.105+float(i)*0.10,0.13))
				polish(line,navy,0.15,0.0)
			var stop:=cylinder(n,0.078,0.055,Vector3(0.10,0.095,0.18),Color("#b34438"),0.25)
			polish(stop,Color("#b34438"),0.4,0.0,0.7)
		"language":
			var globe:=cylinder(n,0.17,0.07,Vector3(0,0,0.14),Color("#427dac"),0.25)
			polish(globe,Color("#427dac"),0.3,0.0,0.65)
			text_mesh(n,"A",0.21,Vector3(-0.055,-0.05,0.19),Color("#fff4cf"))
			text_mesh(n,"Я",0.15,Vector3(0.075,-0.13,0.21),Color("#fff4cf"))
		"profile":
			var head:=cylinder(n,0.085,0.065,Vector3(0,0.09,0.15),navy,0.3)
			polish(head,navy,0.35,0.0)
			var torso:=mesh(n,rounded_mesh(27,15,6,0.07),navy,Vector3(0,-0.10,0.14))
			polish(torso,navy,0.3,0.0)
		"magnet":
			var tool:=Node3D.new()
			n.add_child(tool)
			tool.position=Vector3(0,-0.035,0.16)
			tool.rotation.z=-0.40
			var outline: Array=[]
			# Horseshoe with open end, two metal pole shoes.
			for i in range(17):
				var angle:=PI+float(i)*PI/16
				outline.append(Vector2(cos(angle)*19,sin(angle)*19))
			outline.append_array([Vector2(19,12),Vector2(9,12)])
			for i in range(16,-1,-1):
				var angle:=PI+float(i)*PI/16
				outline.append(Vector2(cos(angle)*9,sin(angle)*9))
			outline.append_array([Vector2(-9,12),Vector2(-19,12)])
			if not ornament_meshes.has("magnet"):ornament_meshes["magnet"]=BoltMetalwork.beveled(outline,[],0.095,1.0)
			var body:=mesh(tool,ornament_meshes["magnet"],Color("#d63632"),Vector3.ZERO)
			polish(body,Color("#d63632"),0.45,0.0)
			for x in [-0.14,0.14]:
				var tip:=box(tool,Vector3(0.10,0.09,0.10),Vector3(x,-0.105,0.004),steel,0.55)
				polish(tip,steel,0.45,0.0)
		"clear":
			var eraser:=Node3D.new()
			n.add_child(eraser)
			eraser.position=Vector3(0,0,0.16)
			eraser.rotation.z=0.58
			var left:=mesh(eraser,rounded_mesh(20,18,3,0.10),Color("#e78eab"),Vector3(-0.065,0,0))
			polish(left,Color("#e78eab"),0.32,0.0)
			var right:=mesh(eraser,rounded_mesh(13,18,3,0.10),Color("#58acd7"),Vector3(0.095,0,0.003))
			polish(right,Color("#58acd7"),0.35,0.0)
		"hint":
			var bulb:=SphereMesh.new()
			bulb.radius=0.125
			bulb.height=0.27
			var lamp:=mesh(n,bulb,Color("#ffd85a"),Vector3(0,0.045,0.15),0.05)
			polish(lamp,Color("#ffd85a"),0.35,0.25)
			for i in range(3):
				var stripe:=box(n,Vector3(0.105,0.023,0.085),Vector3(0,-0.11-float(i)*0.026,0.15),steel,0.55)
				polish(stripe,steel,0.12,0.0)
			for angle in [0.25,1.0,2.15,2.9]:
				var ray:=box(n,Vector3(0.035,0.012,0.02),Vector3(cos(angle)*0.185,sin(angle)*0.185+0.025,0.24),Color("#fff6b0"))
				ray.rotation.z=angle
		"hammer":
			var tool:=Node3D.new()
			n.add_child(tool)
			tool.position=Vector3(0,0,0.15)
			tool.rotation.z=-0.45
			var grip:=mesh(tool,rounded_mesh(8,34,3,0.10),Color("#96562d"),Vector3(0,-0.05,0))
			wood_finish(grip,Color("#ac6931"))
			var hammer_head:=mesh(tool,rounded_mesh(30,13,3,0.16),steel,Vector3(0,0.12,0),0.65)
			polish(hammer_head,steel,0.45,0.0)
			for x in [-0.12,0.12]:
				var band:=box(tool,Vector3(0.026,0.14,0.17),Vector3(x,0.12,0),Color("#536877"),0.5)
				polish(band,Color("#8193a1"),0.22,0.0)
		"undo":
			text_mesh(n,"↶",0.36,Vector3(0,-0.10,0.14),navy)
		"shuffle":
			for i in range(2):
				var tile:=box(n,Vector3(0.17,0.22,0.065),Vector3(-0.075+float(i)*0.15,0,0.14+float(i)*0.045),Color("#49a4d4") if i==0 else Color("#a16cce"),0.25)
				tile.rotation.z=float(i*2-1)*0.30
				text_mesh(tile,"A" if i==0 else "B",0.12,Vector3(0,-0.04,0.045),Color("#fff4c9"))
		"extra","word":
			box(n,Vector3(0.33,0.24,0.055),Vector3(0,0,0.12),navy,0.25)
			for i in range(2):
				box(n,Vector3(0.12,0.16,0.035),Vector3(-0.075+0.15*i,0,0.17),Color("#fff1cb"),0.1)
			text_mesh(n,"+" if key=="extra" else "A",0.14,Vector3(0.075,-0.045,0.20),navy)
		"lives","rescue":
			heart_model(n,Vector3(0,0.02,0.13),Color("#e94f4b"))
		"infinite":
			text_mesh(n,"∞",0.36,Vector3(0,-0.09,0.14),navy)
		_:
			text_mesh(n,"+",0.32,Vector3(0,-0.10,0.13),navy)
	return n

func mark_hint(id: String, reduced: bool=false):
	if is_instance_valid(hinted):hinted.queue_free()
	hinted=null
	if not screw_by_id.has(id):return
	var n: Node3D=screw_by_id[id]
	if not ornament_meshes.has("hint_ring"):
		var ring:=TorusMesh.new()
		ring.inner_radius=0.24
		ring.outer_radius=0.28
		ornament_meshes["hint_ring"]=ring
	hinted=mesh(n,ornament_meshes["hint_ring"],Color("#fff36d"),Vector3(0,0,0.20),0.1)
	hinted.rotation.x=PI/2
	hinted.material_override=flat_material(Color("#fff36d"),false,0.1)
	hinted.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not reduced:
		var pulse:=hinted.create_tween().set_loops()
		pulse.tween_property(hinted,"scale",Vector3.ONE*1.13,0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		pulse.tween_property(hinted,"scale",Vector3.ONE,0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func fly_letter(id: String, letter: String, to: Vector2):
	if not screw_by_id.has(id):return
	var original: Node3D=screw_by_id[id]
	var copy:=screw(effects,original.global_position,letter,false)
	copy.name="FlyingScrew"
	copy.get_node("ThreadedShaft").visible=true
	var start_pos:=copy.position
	var lifted:=start_pos+Vector3(0,0,0.58)
	var destination:=to+layout_offset("game",to.y)-display_extra*.5
	var landing:=point(destination,4.85)
	# Lift and rotate out of the machined hole first, then arc into the word tray.
	var tween:=copy.create_tween().set_parallel(true)
	tween.tween_property(copy,"position",lifted,0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(copy,"rotation",Vector3(-0.16,0.3,TAU*0.70),0.15)
	var midway:=lifted.lerp(landing,0.52)+Vector3(0,0.38,0.18)
	tween.chain().tween_property(copy,"position",midway,0.16).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(copy,"rotation",Vector3(-0.25,0.55,TAU*1.15),0.16)
	tween.chain().tween_property(copy,"position",landing,0.21).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(copy,"rotation",Vector3(0,0,TAU*2),0.21)
	tween.parallel().tween_property(copy,"scale",Vector3.ONE*0.46,0.21)
	tween.chain().tween_callback(copy.queue_free)

func capture_poses() -> Dictionary:
	var poses: Dictionary={}
	for key in plate_by_index:
		var p=plate_by_index[key]
		if is_instance_valid(p) and int(remaining.get(p,0))>0:
			var canonical:=gear_pose_position(p.position,1.0/float(p.get_meta("geometry_scale",1.0)))
			poses[key]=[canonical.x,canonical.y,canonical.z,p.rotation.z]
	return poses

# Screen-facing world-space test against the CURRENT transformed perforated
# plates. A center covered by material cannot be selected, even from its edge.
# Hole bores stay open; the remaining screw heads are tested separately.
func plate_covers_point(p: RigidBody3D, target: Vector3) -> bool:
	if not is_instance_valid(p) or int(remaining.get(p,0))<=0:return false
	if p.global_position.z+0.105<=target.z+0.001:return false
	var local:=p.to_local(Vector3(target.x,target.y,p.global_position.z))
	var sample:=Vector2(local.x,-local.y)/(SCALE_PX*float(p.get_meta("geometry_scale",1.0)))
	var geometry:=BoltShapes.geometry(String(p.get_meta("plate_shape","capsule")))
	if not Geometry2D.is_point_in_polygon(sample,PackedVector2Array(geometry.outline)):return false
	for hole in geometry.holes:
		# Narrow through-bore is 15 pixels. Its bevel is not a full opening.
		if sample.distance_squared_to(hole)<225.0:return false
	return true

func physically_accessible(id: String) -> bool:
	if not screw_by_id.has(id) or not plate_by_id.has(id):return false
	var head: Node3D=screw_by_id[id]
	if not is_instance_valid(head) or not head.visible:return false
	var center:=head.global_position+Vector3(0,0,0.15)
	var own: RigidBody3D=plate_by_id[id]
	for body in plate_by_index.values():
		if body!=own and plate_covers_point(body,center):return false
	for other_id in screw_by_id:
		if other_id==id:continue
		var other: Node3D=screw_by_id[other_id]
		if not is_instance_valid(other) or not other.visible:continue
		var other_center:=other.global_position+Vector3(0,0,0.15)
		if other_center.z<=center.z+0.01:continue
		var radius:=0.245*float(plate_by_id[other_id].get_meta("geometry_scale",1.0))
		if Vector2(center.x-other_center.x,center.y-other_center.y).length_squared()<radius*radius:return false
	return true

func can_pick(id: String,round: BoltRound,allow_swing: bool=false) -> bool:
	return (round.available(id) or (allow_swing and round.swing_available(id))) and physically_accessible(id)

func pick_screw(pos: Vector2,round: BoltRound,allow_swing: bool=false) -> String:
	if pos.y<294.0 or pos.y>732.0 or pos.x<12.0 or pos.x>528.0:return ""
	var chosen: String=""
	var best: float=1000000.0
	var best_depth: float=-10000.0
	for id in screw_by_id:
		if not can_pick(id,round,allow_swing):continue
		var n: Node3D=screw_by_id[id]
		if not n.visible:continue
		var d: float=pos.distance_to(pixel(id))
		if d>25.0*float(plate_by_id[id].get_meta("geometry_scale",1.0)):continue
		var z: float=n.global_position.z
		if d<best-0.5 or (absf(d-best)<=0.5 and z>best_depth):
			chosen=id
			best=d
			best_depth=z
	return chosen

# The surviving bolt belongs to the fixed peg, not the rotating sheet.
# Keep its readable face upright during pendulum motion and after restoring a pose.
func keep_screw_letters_upright():
	for id in screw_by_id:
		var n: Node3D=screw_by_id[id]
		var p: RigidBody3D=plate_by_id[id]
		if not is_instance_valid(n) or not is_instance_valid(p) or not String(p.get_meta("plate_shape","")).begins_with("gear_bar_"):continue
		var face:=n.get_node_or_null("Letter") as MeshInstance3D
		if not is_instance_valid(face):continue
		var angle: float=-n.global_rotation.z
		if is_equal_approx(face.rotation.z,angle):continue
		face.rotation.z=angle
		var center:=Basis(Vector3.BACK,angle)*face.mesh.get_aabb().get_center()
		face.position.x=-center.x
		face.position.y=-center.y

func refresh_specials(round: BoltRound,allow_swing: bool=false):
	for id in screw_by_id:
		var n: Node3D=screw_by_id[id]
		var b: Dictionary=round.by_id[id]
		var kind:=int(b.get("kind",0))
		if kind==BoltRound.HIDDEN:n.visible=round.exposed(id)
		var accessible: bool=round.available(id)
		if round.data.get("figure","")=="gear":
			accessible=can_pick(id,round,allow_swing)
		if not access_cache.has(id) or access_cache[id]!=accessible:
			access_cache[id]=accessible
			for part in n.get_children():
				if part is MeshInstance3D and part.has_meta("original_color"):
					var c: Color=part.get_meta("original_color")
					var shade:=0.18 if round.data.get("figure","")=="gear" else 0.52
					var tint: Color=c if accessible or part.name=="Letter" else c.lerp(Color("#514b43"),shade)
					# Cached base materials are immutable; only this screw gets a tinted copy.
					if not part.has_meta("base_material"):
						part.set_meta("base_material",part.material_override)
					var base: Material=part.get_meta("base_material")
					if accessible:part.material_override=base
					else:
						var material: Material=base.duplicate()
						if material is StandardMaterial3D:material.albedo_color=tint
						elif material is ShaderMaterial:material.set_shader_parameter("base_color",tint)
						part.material_override=material
		var face:=n.get_node_or_null("Letter") as MeshInstance3D
		if is_instance_valid(face) and face.mesh is TextMesh and kind!=BoltRound.JOKER:
			replace_glyph(face,b.letter)
		var lock_badge:=n.get_node_or_null("LockBadge") as Node3D
		if is_instance_valid(lock_badge):lock_badge.visible=not round.lock_met(b)

# Eight sculpted, local workshop avatars. No downloaded or invented profile photos.
func avatar(index: int, rect: Rect2, colors: Array, offset: float=0.36) -> Node3D:
	var n:=Node3D.new()
	panel_nodes.add_child(n)
	n.position=point(rect.get_center(),hud_depth+offset)
	n.scale=Vector3.ONE*minf(rect.size.x,rect.size.y)/100.0
	var c: Color=colors[posmod(index,colors.size())]
	var gold:=Color("#e3b556")
	var iron:=Color("#d8e4ea")
	cylinder(n,0.47,0.09,Vector3.ZERO,gold,0.55)
	cylinder(n,0.41,0.06,Vector3(0,0,0.07),c.darkened(0.30),0.24)
	var head:=SphereMesh.new()
	head.radius=0.23
	head.height=0.46
	var face:=mesh(n,head,iron,Vector3(0,0.015,0.14),0.42)
	face.scale=Vector3(1.0,0.94,0.65)
	for x in [-0.083,0.083]:
		cylinder(n,0.037,0.025,Vector3(x,0.04,0.29),Color("#244253"),0.18)
	box(n,Vector3(0.13,0.027,0.024),Vector3(0,-0.072,0.28),Color("#614325"))
	if index%2==0:
		var hat:=CylinderMesh.new()
		hat.top_radius=0.18
		hat.bottom_radius=0.25
		hat.height=0.17
		mesh(n,hat,c,Vector3(0,0.235,0.18),0.24)
		box(n,Vector3(0.51,0.06,0.20),Vector3(0,0.166,0.23),gold,0.5)
	else:
		box(n,Vector3(0.45,0.13,0.10),Vector3(0,0.042,0.28),Color("#724d32"),0.35)
		for x in [-0.09,0.09]:
			cylinder(n,0.068,0.032,Vector3(x,0.042,0.345),c.lightened(0.25),0.4)
	if index>=4:
		box(n,Vector3(0.28,0.08,0.065),Vector3(0,-0.25,0.20),c,0.2)
		text_mesh(n,str(index+1),0.09,Vector3(0,-0.28,0.25),gold)
	return n

func heart_model(parent: Node3D,pos: Vector3,color: Color):
	var heart: Array=[Vector2(0,14),Vector2(-15,0),Vector2(-17,-7),Vector2(-13,-13),Vector2(-6,-15),Vector2(0,-10),Vector2(6,-15),Vector2(13,-13),Vector2(17,-7),Vector2(15,0)]
	mesh(parent,solid(heart,0.08),color,pos,0.16,0.25)

func workshop_props():
	# Real meshes behind the interactive home screen: vise, shelves, jars and hand tools.
	for x in [52,488]:
		var rail:=box(decor,Vector3(0.16,3.05,0.17),point(Vector2(x,315),-0.44),Color("#a76c3e"))
		for y in [173,451]:
			cylinder(rail,0.046,0.035,Vector3(0,(315-y)*0.01,0.11),Color("#d4b078"),0.5)
	for y in [286,456]:
		box(decor,Vector3(5.02,0.15,0.45),point(Vector2(270,y),-0.33),Color("#8c542c"))
	for i in range(4):
		var x:=float([38,92,448,502][i])
		var jar:=Node3D.new()
		decor.add_child(jar)
		jar.position=point(Vector2(x,419),-0.07)
		var body:=CylinderMesh.new()
		body.top_radius=0.19
		body.bottom_radius=0.18
		body.height=0.45
		body.radial_segments=16
		mesh(jar,body,Color(["#477b84","#af8542","#729357","#946a9b"][i]),Vector3.ZERO,0.15)
		box(jar,Vector3(0.30,0.22,0.02),Vector3(0,0,0.18),Color("#e4c794"))
		var lid:=CylinderMesh.new()
		lid.top_radius=0.21
		lid.bottom_radius=0.21
		lid.height=0.075
		mesh(jar,lid,Color("#c6b19a"),Vector3(0,0.25,0),0.58)
	var wrench:=Node3D.new()
	decor.add_child(wrench)
	wrench.position=point(Vector2(55,337),0.04)
	wrench.rotation.z=-0.35
	box(wrench,Vector3(0.10,0.58,0.10),Vector3.ZERO,Color("#b2c5cb"),0.72)
	var ring:=TorusMesh.new()
	ring.inner_radius=0.08
	ring.outer_radius=0.16
	var end:=mesh(wrench,ring,Color("#dce4e8"),Vector3(0,0.32,0),0.7)
	end.rotation.x=PI/2
	var driver:=Node3D.new()
	decor.add_child(driver)
	driver.position=point(Vector2(485,337),0.04)
	driver.rotation.z=0.35
	box(driver,Vector3(0.05,0.46,0.055),Vector3(0,0.14,0),Color("#dbe1e2"),0.72)
	box(driver,Vector3(0.16,0.31,0.16),Vector3(0,-0.23,0),Color("#d9923a"),0.13)

func celebration(center: Vector2, reduced: bool):
	if reduced:return
	for i in range(24):
		var n:=Node3D.new()
		effects.add_child(n)
		n.position=point(center,5.15)
		var color:=Color("#f2bf45") if i%3!=0 else Color("#fff0a0")
		if i%3==0:
			var star: Array=[]
			for j in range(10):
				var angle:=float(j)*TAU/10.0-PI/2
				star.append(Vector2(cos(angle),sin(angle))*(8.0 if j%2==0 else 3.6))
			var sparkle:=mesh(n,solid(star,0.025),color,Vector3.ZERO,0.2)
			polish(sparkle,color,0.6,0.4)
		else:
			var coin:=cylinder(n,0.061,0.035,Vector3.ZERO,color,0.52)
			polish(coin,color,0.3,0.8)
		var angle:=TAU*float(i)/24
		var distance:=1.15+float(i%4)*0.34
		var target:=n.position+Vector3(cos(angle)*distance,sin(angle)*distance*0.76,0)
		var tween:=n.create_tween().set_parallel(true)
		tween.tween_property(n,"position",target,0.67).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(n,"rotation",Vector3(0.3,TAU*float(i%2),TAU),0.67)
		tween.tween_property(n,"scale",Vector3.ZERO,0.38).set_delay(0.29)
		tween.chain().tween_callback(n.queue_free)

# Shared, immutable materials. Mutable glass and screw highlights use private copies.
func flat_material(color: Color, hud: bool, metal: float=0.15) -> StandardMaterial3D:
	var key:=str(color)+":"+str(hud)+":"+str(metal)
	if not flat_cache.has(key):
		var m: StandardMaterial3D=mat(color,metal).duplicate()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		if hud:
			m.emission_enabled=false
			m.metallic=0.0
			m.metallic_specular=0.0
			m.roughness=1.0
		if flat_cache.size()>=128:flat_cache.clear()
		flat_cache[key]=m
	return flat_cache[key]

func polish(node: MeshInstance3D,color: Color,gleam: float=0.25,gold: float=0.0,acrylic: float=0.0):
	var size:=node.mesh.get_aabb().size
	var half:=Vector2(maxf(0.01,size.x/2),maxf(0.01,size.y/2))
	var key: String="polish:"+str(color)+":"+str(half)+":"+str(gleam)+":"+str(gold)+":"+str(acrylic)
	if not finish_cache.has(key):
		var material:=ShaderMaterial.new()
		material.shader=POLISHED
		material.set_shader_parameter("half_size",half)
		material.set_shader_parameter("base_color",color)
		material.set_shader_parameter("gleam",gleam)
		material.set_shader_parameter("gold",gold)
		material.set_shader_parameter("enamel",acrylic)
		if finish_cache.size()>=512:finish_cache.clear()
		finish_cache[key]=material
	node.material_override=finish_cache[key]
	node.set_meta("original_color",color)

func wood_finish(node: MeshInstance3D,color: Color):
	var key: String="wood:"+str(color)
	if not finish_cache.has(key):
		var material:=ShaderMaterial.new()
		material.shader=WOOD_SHADER
		material.set_shader_parameter("wood_color",color)
		if finish_cache.size()>=512:finish_cache.clear()
		finish_cache[key]=material
	node.material_override=finish_cache[key]

func build_logo(parent: Node3D,pos: Vector3,factor: float=1.0) -> Node3D:
	var sign:=Node3D.new()
	parent.add_child(sign)
	sign.name="BoltivoxLogo"
	sign.position=pos
	sign.scale=Vector3.ONE*factor
	# A sculpted gear behind the title, like the original logo concept.
	var gear:=Node3D.new()
	sign.add_child(gear)
	gear.position=Vector3(0,0.54,-0.18)
	var gear_outline: Array=[]
	for i in range(48):
		var angle:=float(i)*TAU/48.0
		var radius:=77.0 if i%4 in [0,1] else 65.0
		gear_outline.append(Vector2(cos(angle),sin(angle))*radius)
	if not ornament_meshes.has("logo_gear"):
		ornament_meshes["logo_gear"]=BoltMetalwork.beveled(gear_outline,[],0.22,2.0)
	var cog:=mesh(gear,ornament_meshes["logo_gear"],Color("#b4c2c8"),Vector3.ZERO,0.65)
	polish(cog,Color("#b4c2c8"),0.50,0.0)
	var back:=mesh(sign,rounded_mesh(486,144,27,0.28),Color("#44271b"),Vector3.ZERO)
	polish(back,Color("#44271b"),0.15,0.0)
	var rim:=mesh(sign,rounded_mesh(478,139,24,0.16),Color("#dba848"),Vector3(0,0,0.13))
	polish(rim,Color("#dba848"),0.4,0.95)
	var face:=mesh(sign,rounded_mesh(458,119,18,0.16),Color("#8a4b24"),Vector3(0,0,0.22))
	wood_finish(face,Color("#81451c"))
	for x in [-2.09,2.09]:
		for y in [-0.45,0.45]:
			var cap:=cylinder(sign,0.076,0.07,Vector3(x,y,0.35),Color("#eac167"),0.5)
			polish(cap,Color("#eac167"),0.15,0.87)
			box(sign,Vector3(0.087,0.018,0.016),Vector3(x,y,0.397),Color("#79501c"))
	var chars: String="BOLTIVOX"
	for i in range(chars.length()):
		var x: float=(float(i)-3.5)*0.52
		var c: String=chars.substr(i,1)
		if c=="O":
			var washer:=cylinder(sign,0.258,0.18,Vector3(x,0.08,0.40),Color("#a66016"),0.45)
			polish(washer,Color("#c08025"),0.4,0.92)
			var head:=cylinder(sign,0.213,0.10,Vector3(x,0.08,0.53),Color("#efcb66"),0.55)
			polish(head,Color("#e6eef5"),0.58,0.0)
			for angle in [0.0,PI/2]:
				var slot:=box(sign,Vector3(0.27,0.051,0.024),Vector3(x,0.08,0.594),Color("#48515a"))
				slot.rotation.z=angle
		else:
			if not logo_meshes.has(c):logo_meshes[c]=BoltMetalwork.logo_letter(c)
			var outline_letter:=mesh(sign,logo_meshes[c],Color("#371c0d"),Vector3(x,0.06,0.39))
			outline_letter.scale=Vector3(1.09,1.07,1.0)
			polish(outline_letter,Color("#371c0d"),0.0,0.0)
			var letter:=mesh(sign,logo_meshes[c],Color("#ffcf42"),Vector3(x,0.08,0.46))
			polish(letter,Color("#ffcf42"),0.45,1.0)

	var blue_rim:=mesh(sign,rounded_mesh(396,42,11,0.12),Color("#dba848"),Vector3(0,-0.59,0.34))
	polish(blue_rim,Color("#dba848"),0.22,0.85)
	var blue:=mesh(sign,rounded_mesh(381,32,9,0.10),Color("#124d8b"),Vector3(0,-0.59,0.43))
	polish(blue,Color("#124d8b"),0.32,0.0)
	var caption:=text_mesh(sign,"SCREW WORD PUZZLE",0.24,Vector3(0,-0.62,0.51),Color("#fff3c8"))
	caption.material_override=flat_material(Color("#fff3c8"),false)
	return sign

func make_icon(colors: Array):
	clear_node(decor)
	clear_node(panel_nodes)
	stage.visible=false
	camera.size=5.12
	var backing:=mesh(decor,rounded_mesh(502,502,52,0.22),Color("#9a5b26"),Vector3(0,0,0))
	polish(backing,Color("#9a5b26"),0.35,0.95)
	var inset:=mesh(decor,rounded_mesh(478,478,44,0.18),Color("#243f50"),Vector3(0,0,0.16))
	polish(inset,Color("#243f50"),0.20,0.0)
	for i in range(4):
		var piece:=Node3D.new()
		decor.add_child(piece)
		piece.position=Vector3(0,1.30 if i<2 else -1.31,0.33+float(i)*0.16)
		piece.rotation.z=deg_to_rad(float([-24,24,23,-23][i]))
		var shape: String="capsule"
		var surface:=mesh(piece,plate_geometry(shape),colors[i],Vector3.ZERO)
		surface.scale=Vector3(1.62,1.42,1.0)
		enamel(surface,colors[i])
		for k in range(2):
			screw(piece,Vector3(float(2*k-1)*0.78,0,0.14),"WORD".substr((i+k)%4,1),false)
	build_logo(decor,Vector3(0,0.0,2.0),0.94)

# Sculpted cup and handles for the ranking and victory screens.
func trophy(parent: Node3D, pos: Vector3, size: float=1.0) -> Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=pos
	n.scale=Vector3.ONE*size
	var cup:=CylinderMesh.new()
	cup.top_radius=0.32
	cup.bottom_radius=0.16
	cup.height=0.39
	cup.radial_segments=32
	var bowl:=mesh(n,cup,Color("#ffd76e"),Vector3(0,0.16,0),0.55)
	polish(bowl,Color("#ffd76e"),0.25,0.92)
	for side in [-1.0,1.0]:
		var ring:=TorusMesh.new()
		ring.inner_radius=0.105
		ring.outer_radius=0.18
		var handle:=mesh(n,ring,Color("#e2a33b"),Vector3(side*0.30,0.17,0),0.45)
		handle.rotation.x=PI/2
		polish(handle,Color("#e2a33b"),0.2,0.92)
	box(n,Vector3(0.13,0.26,0.13),Vector3(0,-0.12,0),Color("#d79a2a"),0.6)
	var base:=box(n,Vector3(0.55,0.13,0.38),Vector3(0,-0.28,0),Color("#70501e"),0.25)
	polish(base,Color("#bd7933"),0.15,0.65)
	return n

func ui_trophy(rect: Rect2):
	var center:=point(rect.get_center(),hud_depth+0.50)
	return trophy(panel_nodes,center,minf(rect.size.x,rect.size.y)*0.012)

func workshop_progress(rect: Rect2,done: int,total: int):
	var c:=rect.get_center()
	ui_surface(rect,Color("#30251d"),8,0.10)
	var fraction:=clampf(float(done)/maxf(1.0,float(total)),0.0,1.0)
	if fraction>0.0:
		ui_surface(Rect2(rect.position+Vector2(4,4),Vector2(maxf(8,(rect.size.x-8)*fraction),rect.size.y-8)),Color("#4ba93e"),5,0.22)

# Mesh-only environment ornaments kept outside all board touch targets.
func workshop_detail():
	# Warm window panels visible beside the demonstration stand.
	for x in [58,482]:
		var window:=Node3D.new()
		decor.add_child(window)
		window.position=point(Vector2(x,230),-0.23)
		var frame:=mesh(window,rounded_mesh(76,116,9,0.15),Color("#4f2d19"),Vector3.ZERO)
		wood_finish(frame,Color("#825128"))
		var glass:=mesh(window,rounded_mesh(60,100,5,0.05),Color("#64a9cb"),Vector3(0,0,0.09))
		polish(glass,Color("#76b8d1"),0.30,0.0)
		for dx in [-0.16,0.16]:
			box(window,Vector3(0.026,0.96,0.05),Vector3(dx,0,0.13),Color("#b9884d"))
		box(window,Vector3(0.60,0.045,0.06),Vector3(0,0,0.14),Color("#b9884d"))
	# Small brass lanterns and tool jars at the sides.
	for x in [29,511]:
		var lantern:=Node3D.new()
		decor.add_child(lantern)
		lantern.position=point(Vector2(x,309),0.23)
		var case:=mesh(lantern,rounded_mesh(30,50,5,0.16),Color("#a7722b"),Vector3.ZERO)
		polish(case,Color("#a7722b"),0.25,0.75)
		var glow:=mesh(lantern,rounded_mesh(21,35,4,0.05),Color("#ffcc64"),Vector3(0,0,0.10))
		polish(glow,Color("#ffcc64"),0.30,0.0)
		for dx in [-0.08,0.08]:
			box(lantern,Vector3(0.018,0.39,0.03),Vector3(dx,0,0.135),Color("#754516"),0.4)
	# Sculpted plant leaves at the workbench corners.
	for x in [42,498]:
		var plant:=Node3D.new()
		decor.add_child(plant)
		plant.position=point(Vector2(x,463),0.36)
		var pot:=CylinderMesh.new()
		pot.top_radius=0.14
		pot.bottom_radius=0.10
		pot.height=0.23
		var pot_mesh:=mesh(plant,pot,Color("#a65c32"),Vector3.ZERO)
		polish(pot_mesh,Color("#b96e40"),0.2,0.0)
		for i in range(5):
			var leaf:=SphereMesh.new()
			leaf.radius=0.10
			leaf.height=0.20
			leaf.radial_segments=12
			leaf.rings=6
			var blade:=mesh(plant,leaf,Color("#64a544") if i%2==0 else Color("#35793a"),Vector3(float(i-2)*0.06,0.17+float(i%2)*0.08,0.04))
			blade.scale=Vector3(0.65,1.30,0.40)
			blade.rotation.z=float(2-i)*0.50

# Local curved acrylic finish on the existing physical plate mesh.
func enamel(node: MeshInstance3D,color: Color,shape: String=""):
	# Colored machined parts now receive actual directional lighting/shadows;
	# the highlight bands add lacquer depth without an environment texture.
	var size:=node.mesh.get_aabb().size
	var half:=Vector2(maxf(0.01,size.x*0.5),maxf(0.01,size.y*0.5))
	var key: String="enamel:"+str(color)+":"+str(half)+":"+shape
	if not finish_cache.has(key):
		var material:=ShaderMaterial.new()
		material.shader=ENAMEL_SHADER
		material.set_shader_parameter("base_color",color)
		if shape=="robot_arms":
			material.set_shader_parameter("accent_mode",1.0)
			material.set_shader_parameter("accent_color",Color("#6450be"))
		elif shape=="robot_legs":
			material.set_shader_parameter("accent_mode",2.0)
			material.set_shader_parameter("accent_color",Color("#1ca9c4"))
		material.set_shader_parameter("half_size",half)
		var figure_shapes: Array=["rocket_nose","rocket_body","rocket_fins","robot_head","robot_arms","robot_legs","robot_antenna","robot_chest","robot_hip"]
		var shape_id: int=figure_shapes.find(shape)
		if shape.begins_with("gear_bar_"):shape_id=9
		material.set_shader_parameter("figure_style",shape_id+1)
		var holes:=PackedVector2Array()
		if shape_id>=0:
			for hole in BoltShapes.geometry(shape).holes:
				holes.append(Vector2(hole.x,-hole.y)*SCALE_PX)
		material.set_shader_parameter("hole_count",holes.size())
		while holes.size()<6:holes.append(Vector2(99,99))
		material.set_shader_parameter("hole_centers",holes)
		if finish_cache.size()>=512:finish_cache.clear()
		finish_cache[key]=material
	node.material_override=finish_cache[key]
	node.set_meta("original_color",color)

# Reject malformed/non-finite local save transforms before feeding the physics engine.
func valid_plate_pose(pose) -> bool:
	if not pose is Array or pose.size()!=4:return false
	for value in pose:
		if not (value is int or value is float) or not is_finite(float(value)):return false
	return absf(float(pose[0]))<=8.0 and absf(float(pose[1]))<=8.0 and absf(float(pose[2]))<=8.0 and absf(float(pose[3]))<=TAU*8.0

func chrome(node: MeshInstance3D,color: Color):
	var key: String="chrome:"+str(color)
	if not finish_cache.has(key):
		var material:=ShaderMaterial.new()
		material.shader=CHROME_SHADER
		material.set_shader_parameter("base_color",color)
		if game_model_atlas!=null:
			var region: Rect2=GAME_MODEL_REGIONS["bolt_face"]
			var atlas_size:=Vector2(game_model_atlas.get_size())
			material.set_shader_parameter("crown_art",game_model_atlas)
			material.set_shader_parameter("crown_region",Vector4(region.position.x/atlas_size.x,region.position.y/atlas_size.y,region.size.x/atlas_size.x,region.size.y/atlas_size.y))
			material.set_shader_parameter("has_crown_art",true)
		elif screw_art!=null:
			material.set_shader_parameter("crown_art",screw_art)
			material.set_shader_parameter("has_crown_art",true)
		finish_cache[key]=material
	node.material_override=finish_cache[key]
	node.set_meta("original_color",color)

# Decoration belongs to the physical head, so it rotates/falls with the plate.
# The small face lies entirely in the gap between the existing three screws.
func robot_face(parent: Node3D):
	var screen_rim:=mesh(parent,rounded_mesh(48,33,13,0.045),Color("#b0c5d4"),Vector3(0,-0.24,0.12),0.55)
	polish(screen_rim,Color("#a7c2d4"),0.35)
	var display:=mesh(parent,rounded_mesh(41,26,10,0.040),Color("#102b40"),Vector3(0,-0.24,0.155))
	polish(display,Color("#102b40"),0.16)
	for x in [-0.10,0.10]:
		var eye:=mesh(parent,rounded_mesh(6,9,3,0.010),Color("#7fe7ff"),Vector3(x,-0.21,0.185))
		eye.material_override=flat_material(Color("#7fe7ff"),false)
	for i in range(5):
		var x: float=float(i-2)*0.033
		var y: float=-0.285+absf(x)*0.35
		var smile:=mesh(parent,rounded_mesh(4,4,2,0.008),Color("#7fe7ff"),Vector3(x,y,0.185))
		smile.material_override=flat_material(Color("#7fe7ff"),false)

func figure_recess(part: Dictionary):
	var shape: String=part.shape
	var key: String="recess:"+shape
	if not ornament_meshes.has(key):
		var geo:=BoltShapes.geometry(shape)
		ornament_meshes[key]=BoltMetalwork.beveled(geo.outline,[],0.045,2.0)
	var pose: Array=part.pose
	var recess:=mesh(board,ornament_meshes[key],Color("#4c2b1b"),point(Vector2(pose[0],pose[1]),-0.18))
	recess.name="FigureRecess"
	recess.scale=Vector3(1.06,1.06,1.0)
	recess.rotation.z=deg_to_rad(float(pose[3]))
	recess.material_override=flat_material(Color("#4c2b1b"),false)
	recess.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
