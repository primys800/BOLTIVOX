extends RefCounted
class_name BoltMetalwork

# Polygonal cross sections in screen coordinates; horizontal scan strips cut
# true holes out of the front and back without relying on transparent decals.
static func ring(center: Vector2,radius: float,segments: int=24) -> Array:
	var result: Array=[]
	for i in range(segments):
		var angle:=TAU*float(i)/segments
		result.append(center+Vector2(cos(angle),sin(angle))*radius)
	return result

static func vertex(p: Vector2,z: float) -> Vector3:
	return Vector3(p.x*0.01,-p.y*0.01,z)

static func face(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,n: Vector3):
	if (b-a).cross(c-a).length_squared()<0.0000000001:return
	# Godot uses clockwise front faces.
	if (b-a).cross(c-a).dot(n)>0.0:
		var swap:=b
		b=c
		c=swap
	for p in [a,b,c]:
		st.set_normal(n)
		st.add_vertex(p)

static func flat(st: SurfaceTool,contours: Array,z: float,normal: Vector3):
	var ys: Array=[]
	var edges: Array=[]
	for contour in contours:
		for i in range(contour.size()):
			var a: Vector2=contour[i]
			var b: Vector2=contour[(i+1)%contour.size()]
			ys.append(a.y)
			if absf(a.y-b.y)>0.00001:edges.append([a,b])
	ys.sort()
	for i in range(ys.size()-1):
		var low: float=ys[i]
		var high: float=ys[i+1]
		if high-low<0.00001:continue
		var middle: float=(low+high)*0.5
		var crossings: Array=[]
		for edge in edges:
			var a: Vector2=edge[0]
			var b: Vector2=edge[1]
			if middle>minf(a.y,b.y) and middle<maxf(a.y,b.y):
				var slope: float=(b.x-a.x)/(b.y-a.y)
				crossings.append([a.x+(middle-a.y)*slope,a.x+(low-a.y)*slope,a.x+(high-a.y)*slope])
		crossings.sort_custom(func(a,b):return a[0]<b[0])
		for j in range(0,crossings.size()-1,2):
			var l: Array=crossings[j]
			var r: Array=crossings[j+1]
			var a:=vertex(Vector2(l[1],low),z)
			var b:=vertex(Vector2(r[1],low),z)
			var c:=vertex(Vector2(r[2],high),z)
			var d:=vertex(Vector2(l[2],high),z)
			face(st,a,b,c,normal)
			face(st,a,c,d,normal)

static func wall(st: SurfaceTool,lower: Array,upper: Array,z0: float,z1: float,inward: bool):
	for i in range(lower.size()):
		var j: int=(i+1)%lower.size()
		var a:=vertex(lower[i],z0)
		var b:=vertex(lower[j],z0)
		var c:=vertex(upper[j],z1)
		var d:=vertex(upper[i],z1)
		# Screen-space contours run clockwise; the Y flip reverses winding.
		# Outer walls point away from the solid and bore walls toward the hole.
		var n: Vector3=(d-a).cross(b-a).normalized()
		if inward:n=-n
		face(st,a,b,c,n)
		face(st,a,c,d,n)

static func plate(outline: Array,holes: Array) -> ArrayMesh:
	# Existing shapes have a consistent clockwise screen-space outline.
	var front: Array=[]
	for v in outline:front.append(v*0.97)
	var cut_front: Array=[front]
	var cut_back: Array=[front]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	wall(st,front,outline,-0.105,-0.067,false)
	wall(st,outline,outline,-0.067,0.067,false)
	wall(st,outline,front,0.067,0.105,false)
	for center in holes:
		var outer:=ring(center,18.0)
		var inner:=ring(center,15.0)
		cut_front.append(outer)
		cut_back.append(outer)
		wall(st,outer,inner,-0.105,-0.065,true)
		wall(st,inner,inner,-0.065,0.065,true)
		wall(st,inner,outer,0.065,0.105,true)
	flat(st,cut_front,0.105,Vector3(0,0,1))
	flat(st,cut_back,-0.105,Vector3(0,0,-1))
	return st.commit()

# One indexed helical solid strip around a screw shaft; rendered on extraction.
static func thread(radius: float=0.10,pitch: float=0.048,turns: int=5) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:=turns*20
	for i in range(count):
		var a:=TAU*float(i)/20.0
		var b:=TAU*float(i+1)/20.0
		var z: float=-0.24+pitch*float(i)/20.0
		var next_z: float=-0.24+pitch*float(i+1)/20.0
		var p:=Vector3(cos(a)*radius,sin(a)*radius,z)
		var q:=Vector3(cos(b)*radius,sin(b)*radius,next_z)
		var r:=Vector3(cos(b)*(radius+0.035),sin(b)*(radius+0.035),next_z+0.016)
		var s:=Vector3(cos(a)*(radius+0.035),sin(a)*(radius+0.035),z+0.016)
		var n:=Vector3(cos((a+b)*0.5),sin((a+b)*0.5),0.3).normalized()
		face(st,p,q,r,n)
		face(st,p,r,s,n)
	return st.commit()

# Closed beveled solid, usable for UI caps and custom letter silhouettes.
static func beveled(outline: Array,holes: Array,depth: float,bevel: float) -> ArrayMesh:
	var outer: Array=[]
	var center:=Vector2.ZERO
	for p in outline:center+=p
	center/=float(outline.size())
	for p in outline:
		var delta: Vector2=p-center
		outer.append(p-delta.normalized()*minf(bevel,delta.length()*0.18))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z:=depth*0.5
	var dz:=minf(depth*0.42,bevel*0.01)
	wall(st,outer,outline,-z,-z+dz,false)
	wall(st,outline,outline,-z+dz,z-dz,false)
	wall(st,outline,outer,z-dz,z,false)
	var contours: Array=[outer]
	for hole in holes:
		contours.append(hole)
		wall(st,hole,hole,-z,z,true)
	flat(st,contours,z,Vector3(0,0,1))
	flat(st,contours,-z,Vector3(0,0,-1))
	return st.commit()

static func polygon(coords: Array) -> Array:
	var points: Array=[]
	for p in coords:points.append(Vector2(p[0],p[1]))
	return points

# Original block lettering meshes rather than a font-dependent logo.
static func logo_letter(c: String) -> ArrayMesh:
	var coords: Array=[]
	var holes: Array=[]
	match c:
		"B":
			coords=[[-24,-36],[8,-36],[20,-30],[24,-20],[24,-8],[15,0],[24,8],[24,23],[17,33],[8,36],[-24,36]]
			holes=[polygon([[-9,-24],[6,-24],[11,-20],[11,-10],[-9,-10]]),polygon([[-9,9],[7,9],[11,13],[11,23],[-9,23]])]
		"L":coords=[[-24,-36],[-8,-36],[-8,21],[24,21],[24,36],[-24,36]]
		"T":coords=[[-25,-36],[25,-36],[25,-21],[8,-21],[8,36],[-8,36],[-8,-21],[-25,-21]]
		"I":coords=[[-21,-36],[21,-36],[21,-22],[8,-22],[8,22],[21,22],[21,36],[-21,36],[-21,22],[-8,22],[-8,-22],[-21,-22]]
		"V":coords=[[-25,-36],[-8,-36],[0,13],[8,-36],[25,-36],[10,36],[-10,36]]
		"X":coords=[[-25,-36],[-7,-36],[0,-15],[7,-36],[25,-36],[10,0],[25,36],[7,36],[0,15],[-7,36],[-25,36],[-10,0]]
		_:coords=[[-24,-36],[24,-36],[24,36],[-24,36]]
	return beveled(polygon(coords),holes,0.15,1.2)

# A domed, machined screw crown, with a broad flat central lettering face.
# The outer edge radius remains within the old 24.5 px selection envelope.
static func screw_crown() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile: Array=[[19.8,-0.030],[20.0,-0.006],[19.6,0.018],[18.6,0.034],[17.2,0.045],[15.8,0.050]]
	for i in range(profile.size()-1):
		var a: Array=profile[i]
		var b: Array=profile[i+1]
		wall(st,ring(Vector2.ZERO,float(a[0]),48),ring(Vector2.ZERO,float(b[0]),48),float(a[1]),float(b[1]),false)
	flat(st,[ring(Vector2.ZERO,15.8,48)],0.050,Vector3.BACK)
	flat(st,[ring(Vector2.ZERO,19.8,48)],-0.030,Vector3.FORWARD)
	return st.commit()
