extends Node3D
class_name BoltWorld3D

const SCALE_PX = 0.01
var camera: Camera3D
var stage: Node3D
var board: Node3D
var decor: Node3D
var pin_body: StaticBody3D
var plate_by_id: Dictionary = {}
var screw_by_id: Dictionary = {}
var pin_by_id: Dictionary = {}
var remaining: Dictionary = {}
var panel_nodes: Node3D

static func point(p: Vector2, z: float=0.0) -> Vector3:
	return Vector3((p.x-270.0)*SCALE_PX,(480.0-p.y)*SCALE_PX,z)

func mat(color: Color, metal: float=0.0, rough: float=0.32) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metal
	m.roughness=rough
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

func mesh(parent: Node3D, resource: Mesh, color: Color, pos: Vector3, metal: float=0.0, rough: float=0.32) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh=resource
	n.material_override=mat(color,metal,rough)
	parent.add_child(n)
	n.position=pos
	return n

func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, metal: float=0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size=size
	return mesh(parent,m,color,pos,metal)

func cylinder(parent: Node3D,r: float,depth: float,pos: Vector3,color: Color,metal: float=0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius=r
	m.bottom_radius=r
	m.height=depth
	m.radial_segments=32
	var n := mesh(parent,m,color,pos,metal)
	n.rotation.x=PI/2
	return n

func text_mesh(parent: Node3D, value: String, size: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var m := TextMesh.new()
	m.text=value
	m.font_size=64
	m.pixel_size=size/64.0
	m.depth=0.035
	return mesh(parent,m,color,pos,0.15)

func setup():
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
	env.ambient_light_color=Color("#fff0d6")
	env.ambient_light_energy=0.72
	world_env.environment=env
	add_child(world_env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-35,-27,0)
	key.light_color=Color("#ffe3b8")
	key.light_energy=1.55
	key.shadow_enabled=true
	add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-22,33,0)
	fill.light_color=Color("#b6dcff")
	fill.light_energy=0.65
	add_child(fill)
	stage=Node3D.new()
	add_child(stage)
	box(stage,Vector3(5.45,9.65,0.32),Vector3(0,0,-1.1),Color("#754829"))
	for i in range(13):
		box(stage,Vector3(5.4,0.018,0.02),point(Vector2(270,30+i*75),-0.92),Color("#42271c"))
	for x in [-2.55,2.55]:
		box(stage,Vector3(0.13,9.6,0.22),Vector3(x,0,-0.79),Color("#bd894e"),0.35)
	decor=Node3D.new()
	add_child(decor)
	panel_nodes=Node3D.new()
	add_child(panel_nodes)

func clear_node(n: Node3D):
	for child in n.get_children():
		n.remove_child(child)
		child.queue_free()

func clear_board():
	if is_instance_valid(board):
		remove_child(board)
		board.queue_free()
	plate_by_id.clear()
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

func screw(parent: Node3D, offset: Vector3, letter: String, icy: bool) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position=offset
	cylinder(n,0.245,0.075,Vector3(0,0,0),Color("#e6ad39"),0.62)
	cylinder(n,0.202,0.10,Vector3(0,0,0.075),Color("#bcd6ed") if icy else Color("#dde5e8"),0.48)
	cylinder(n,0.169,0.014,Vector3(0,0,0.133),Color("#e0f1ff") if icy else Color("#f4efde"),0.05)
	for i in range(6):
		var angle := float(i)*TAU/6
		var notch := box(n,Vector3(0.027,0.043,0.015),Vector3(cos(angle)*0.206,sin(angle)*0.206,0.117),Color("#75644e"),0.3)
		notch.rotation.z=angle-PI/2
	text_mesh(n,letter,0.245,Vector3(0,-0.077,0.15),Color("#38291e"))
	return n

func make_board(round: BoltRound, level: int, colors: Array, thawed: Dictionary):
	clear_board()
	board=Node3D.new()
	add_child(board)
	pin_body=StaticBody3D.new()
	board.add_child(pin_body)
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
		var geometry := BoltShapes.geometry(round.data.plates[int(key)].shape)
		var row: int=int(key)%3
		var layer: int=int(key)/3
		var p := RigidBody3D.new()
		p.mass=1.5
		p.linear_damp=1.1
		p.angular_damp=1.3
		p.axis_lock_linear_z=true
		p.axis_lock_angular_x=true
		p.axis_lock_angular_y=true
		p.gravity_scale=1.0
		p.collision_layer=0
		p.collision_mask=0
		board.add_child(p)
		var shifts: Array=[[0,0,0],[-22,26,-12],[26,-26,20],[-20,15,24],[0,24,-24]]
		var design := (level-1)%5
		p.position=point(Vector2(270+float(shifts[design][row])+float(layer%2)*17,360+row*135+float(layer%3)*3),1.75-float(layer)*0.46)
		p.rotation.z=deg_to_rad(-float((row+design+layer)%3-1)*3.0)
		var color: Color=colors[(int(key)+level)%colors.size()]
		mesh(p,solid(geometry.outline),color,Vector3.ZERO,0.32,0.24)
		var collision := CollisionShape3D.new()
		var convex := ConvexPolygonShape3D.new()
		var pts := PackedVector3Array()
		for pt in geometry.outline:
			for z in [-0.09,0.09]:
				pts.append(Vector3(pt.x*SCALE_PX,-pt.y*SCALE_PX,z))
		convex.points=pts
		collision.shape=convex
		p.add_child(collision)
		remaining[p]=0
		for i in range(bolts.size()):
			var b: Dictionary=bolts[i]
			var v: Vector2=geometry.holes[i]
			var offset := Vector3(v.x*SCALE_PX,-v.y*SCALE_PX,0.105)
			cylinder(p,0.19,0.012,offset,Color("#38241d"),0.05)
			if round.removed.has(b.id):continue
			var n := screw(p,offset,b.letter,int(b.kind)==1 and not thawed.has(b.id))
			var pin := PinJoint3D.new()
			board.add_child(pin)
			pin.global_position=p.to_global(Vector3(offset.x,offset.y,0))
			pin.node_a=pin_body.get_path()
			pin.node_b=p.get_path()
			pin_by_id[b.id]=pin
			screw_by_id[b.id]=n
			plate_by_id[b.id]=p
			remaining[p]+=1

func pixel(id: String) -> Vector2:
	if not screw_by_id.has(id):return Vector2.ZERO
	var n: Node3D=screw_by_id[id]
	return camera.unproject_position(n.global_position+Vector3(0,0,0.15))

func release(id: String):
	if not screw_by_id.has(id):return
	var n: Node3D=screw_by_id[id]
	var p: RigidBody3D=plate_by_id[id]
	var joint: PinJoint3D=pin_by_id[id]
	joint.node_a=NodePath("")
	joint.node_b=NodePath("")
	joint.queue_free()
	screw_by_id.erase(id)
	pin_by_id.erase(id)
	plate_by_id.erase(id)
	n.queue_free()
	remaining[p]-=1
	if remaining[p]==0:
		p.apply_central_impulse(Vector3(0.12,-0.5,0))
		p.apply_torque_impulse(Vector3(0,0,0.08))
		var timer:=get_tree().create_timer(2.0)
		timer.timeout.connect(func():
			if is_instance_valid(p):p.queue_free())

func thaw(id: String):
	if screw_by_id.has(id):
		var n: Node3D=screw_by_id[id]
		var cap: MeshInstance3D=n.get_child(1)
		cap.material_override=mat(Color("#dde5e8"),0.48)

func show_screen(page: String, colors: Array):
	clear_node(decor)
	if page=="game":
		box(decor,Vector3(5.12,4.37,0.22),point(Vector2(270,514),-0.55),Color("#9a6038"))
		return
	if page=="home":
		box(decor,Vector3(4.85,1.58,0.35),point(Vector2(270,194),0.04),Color("#8a542d"),0.1)
		box(decor,Vector3(4.64,1.37,0.13),point(Vector2(270,194),0.28),Color("#d69e47"),0.6)
		text_mesh(decor,"BOLTIVOX",0.57,point(Vector2(270,185),0.39),Color("#ffde82"))
		text_mesh(decor,"SCREW WORD PUZZLE",0.23,point(Vector2(270,242),0.4),Color("#273d50"))
		for i in range(3):
			var n:=Node3D.new()
			decor.add_child(n)
			n.position=point(Vector2(270,340+i*49),0.4+i*0.17)
			n.rotation.z=deg_to_rad(float([-16,13,-5][i]))
			var geo:=BoltShapes.geometry(["cross","diamond","zigzag"][i])
			mesh(n,solid(geo.outline),colors[i],Vector3.ZERO,0.32)
			for j in range(geo.holes.size()):
				var v: Vector2=geo.holes[j]
				screw(n,Vector3(v.x*SCALE_PX,-v.y*SCALE_PX,0.13),"BOLTIV".substr(j,1),false)
