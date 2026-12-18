# Independent Blender scene artwork; no baked localized UI or live state.
def premium_studio(res,eye,at,scale,samples=24):
    studio(res,eye,at,scale)
    scene=bpy.context.scene
    scene.cycles.samples=samples
    scene.view_settings.exposure=-.22
    try:scene.view_settings.look="AgX - Medium High Contrast"
    except (TypeError,ValueError):pass
    scene.world.node_tree.nodes["Background"].inputs[1].default_value=.23
    for ob in scene.objects:
        if ob.type=="LIGHT":ob.data.energy*=.67

def rounded_points(w,h,r):
    r=min(r,w*.49,h*.49)
    pts=[]
    for cx,cy,start in [(w/2-r,h/2-r,0),(-w/2+r,h/2-r,90),(-w/2+r,-h/2+r,180),(w/2-r,-h/2+r,270)]:
        for j in range(13):
            a=math.radians(start+j*90/12)
            pts.append((cx+r*math.cos(a),cy+r*math.sin(a)))
    return pts

def domed(name,w,h,r,z,depth,material,xy=(0,0)):
    rings=[(0,.055),(.12,0),(.50,0),(.78,.025),(1,.085)]
    verts=[]
    for fraction,inset in rings:
        k=min(inset,min(w,h)*.15)
        verts.extend((x+xy[0],y+xy[1],z+fraction*depth) for x,y in rounded_points(w-2*k,h-2*k,max(.025,r-k)))
    n=len(verts)//len(rings)
    faces=[tuple(reversed(range(n)))]
    for j in range(len(rings)-1):
        for i in range(n):faces.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    faces.append(tuple(range((len(rings)-1)*n,len(rings)*n)))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob)
    finish(ob,name,material)
    for poly in mesh.polygons:poly.use_smooth=poly.index not in (0,len(mesh.polygons)-1)
    return ob

def premium_base(name,w,h,r,pigment):
    brass=mat("Polished golden brass",(.83,.38,.025),.69,.21,.45)
    ivory=mat("Ivory enamel",(.96,.72,.35),.02,.24,.4)
    shadow=mat("Dark walnut",(.075,.023,.006),0,.34,.18)
    lacquer=mat("Saturated lacquer "+name,pigment,.025,.19,.7)
    domed("Deep rounded shadow",w,h,r,-.13,.19,shadow)
    domed("Solid brass bezel",w*.985,h*.985,r,.015,.30,brass)
    margin=min(.16,h*.25)
    domed("Raised enamel cap",w-margin,h-margin,max(.07,r-.06),.23,.22,lacquer)
    return brass,ivory

def premium_skin(name,w,h,r,pigment):
    reset()
    premium_base(name,w,h,r,pigment)
    premium_studio((max(128,round(180*w/h)),180),(0,0,9),(0,0,.1),max(w,h)*1.045,20)
    render("premium_"+name)

def premium_hero():
    reset()
    oak=wood()
    ramp=next(n for n in oak.node_tree.nodes if n.type=="VALTORGB")
    ramp.color_ramp.elements[0].color=(.12,.032,.005,1)
    ramp.color_ramp.elements[1].color=(.70,.26,.025,1)
    gold=mat("Golden acrylic",(.91,.31,.005),.19,.17,.75)
    purple=mat("Amethyst lacquer",(.26,.006,.66),.18,.17,.75)
    steel=mat("Satin steel",(.70,.80,.91),.79,.19,.35)
    ink=mat("Engraved ink",(.008,.018,.031),0,.30)
    colors=[mat("Pink",(.85,.006,.18),.12,.18,.65),mat("Amber",(.95,.41,.004),.12,.18,.65),mat("Blue",(.003,.31,.94),.12,.18,.65),mat("Lime",(.19,.66,.003),.12,.18,.65)]
    domed("Carved oak foundation",4.60,3.24,.30,-.28,.34,oak)
    domed("Violet interlocking layer",4.19,2.92,.33,.04,.35,purple)
    domed("Golden puzzle layer",3.90,2.72,.34,.33,.36,gold,(-.06,.09))
    shape=[(-1.46,-.74),(-1.26,-1.02),(-.83,-1.03),(-.50,-.73),(0,-.68),(.47,-.76),(.84,-1.02),(1.28,-1.02),(1.49,-.73),(1.31,-.28),(1.22,0),(1.31,.28),(1.49,.73),(1.26,1.02),(.83,1.03),(.50,.74),(0,.68),(-.47,.76),(-.84,1.02),(-1.28,1.02),(-1.49,.73),(-1.31,.28),(-1.22,0),(-1.31,-.28)]
    rounded=[]
    for i,p in enumerate(shape):
        a=Vector(shape[i-1]);c=Vector(shape[(i+1)%len(shape)]);v=Vector(p)
        u=v.lerp(a,.30);w=v.lerp(c,.30)
        for j in range(7):
            t=j/6;rounded.append(tuple((1-t)**2*u+2*t*(1-t)*v+t*t*w))
    extruded("Polished silver puzzle top",rounded,.66,.30,steel,.072)
    for i,(x,y) in enumerate([(-1.05,.64),(1.05,.64),(-1.05,-.64),(1.05,-.64)]):
        screw(x,y,.96,colors[i],"WORD"[i],steel,ink)
    for x in [-1.72,1.72]:
        for y in [-1.15,1.15]:
            cyl("Inset fixing screw",(x,y,.70),.13,.07,steel,.025)
            slab("Screw recess",(x,y,.743),(.17,.028,.012),ink,.005)
            slab("Screw recess",(x,y,.744),(.028,.17,.012),ink,.005)
    for x,y in [(-.38,-1.0),(.42,-1.0)]:
        cyl("Dark open socket",(x,y,.714),.16,.018,ink,.006)
        torus("Machined socket lip",(x,y,.727),.16,.028,gold)
    premium_studio((800,590),(3,-6.8,9),(0,0,.56),5.32,40)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"premium_hero.blend"))
    export("premium_hero")
    render("premium_hero")

def premium_room():
    reset()
    oak=wood()
    ramp=next(n for n in oak.node_tree.nodes if n.type=="VALTORGB")
    ramp.color_ramp.elements[0].color=(.055,.015,.004,1)
    ramp.color_ramp.elements[1].color=(.40,.13,.022,1)
    dark=mat("Dark timber",(.075,.024,.008),0,.42)
    warm=mat("Polished honey trim",(.43,.16,.025),0,.31,.28)
    blue=mat("Blue daylight",(.032,.33,.62),0,.5)
    green=mat("Foliage",(.065,.32,.012),0,.52)
    green2=mat("Leaf highlights",(.23,.50,.018),0,.48)
    brass=mat("Warm brass",(.68,.32,.03),.61,.25)
    black=mat("Slate chalkboard",(.022,.049,.057),0,.54)
    chalk=mat("Chalk line",(.62,.73,.73),0,.8)
    steel=mat("Steel",(.55,.66,.72),.74,.26)
    red=mat("Red enamel",(.69,.018,.028),.08,.25)
    amber=mat("Lantern light",(.95,.45,.055),0,.25)
    ps=amber.node_tree.nodes.get("Principled BSDF")
    if ps.inputs.get("Emission Color"):
        ps.inputs["Emission Color"].default_value=(1,.36,.035,1);ps.inputs["Emission Strength"].default_value=2.0
    slab("Workshop timber wall",(0,3.4,-1.7),(7,7.3,.30),dark,.025)
    for i in range(9):slab("Vertical wall board",(i*.78-3.12,3.4,-1.48),(.755,7.2,.12),oak,.025)
    slab("Daylight window",(-1.30,3.86,-1.21),(2.86,3.9,.09),blue,.08)
    for i in range(9):
        x=-2.45+(i%3)*.95;y=2.35+(i//3)*1.15
        sphere("Garden beyond glass",(x,y,-1.11),(.55,.47,.075),green if i%2 else green2)
    for x in [-2.76,-1.30,.16]:slab("Window mullion",(x,3.86,-.86),(.14,4.12,.24),warm,.04)
    for y in [1.91,3.86,5.81]:slab("Window rail",(-1.3,y,-.85),(3.0,.16,.25),warm,.04)
    for i in range(13):
        y=1.25-i*.59
        slab("Workbench plank "+str(i),(0,y,-.56),(7,.575,.29),oak,.018)
    slab("Easel back",(2.20,3.05,-.26),(1.88,2.94,.19),warm,.14)
    slab("Slate surface",(2.20,3.05,-.12),(1.64,2.67,.12),black,.06)
    for j in range(3):
        y=3.67-j*.45
        torus("Chalk screw sketch",(2.10,y,0),.11,.012,chalk)
        slab("Chalk dimension",(2.42,y,0),(.31,.018,.009),chalk,.002)
    for x in [1.64,2.76]:slab("Easel leg",(x,1.72,-.07),(.13,.8,.17),warm,.03)
    slab("Lantern cord",(-2.04,5.49,-.10),(.075,1.0,.08),dark,.02)
    cyl("Lantern metal cap",(-2.04,4.98,.08),.43,.14,brass,.045)
    sphere("Golden hanging lamp",(-2.04,4.67,.04),(.45,.38,.14),amber)
    for x in [-2.39,-1.69]:slab("Lamp cage",(x,4.67,.20),(.055,.65,.07),brass,.02)
    cyl("Tool cup",(-2.27,1.72,.10),.42,.38,warm,.06)
    for i in range(4):
        x=-2.58+i*.20
        a=slab("Screwdriver shaft",(x,2.14,.35),(.08,.76,.09),steel,.018);a.rotation_euler.z=(i-1.5)*.14
        a=slab("Colored handle",(x,2.59,.36),(.15,.38,.14),red if i%2 else brass,.07);a.rotation_euler.z=(i-1.5)*.14
    for i in range(12):
        x=(-2.61 if i%2 else 2.61)+.13*math.sin(i*2)
        y=5.9-(i//2)*.32
        ob=sphere("Glossy leaf",(x,y,.25),(.17,.36,.075),green if i%3 else green2)
        ob.rotation_euler.z=(.8 if i%2 else -.8)+.17*math.sin(i)
    for x,y in [(-2.43,-4.7),(2.5,-5.2),(2.48,.8)]:
        torus("Loose metal washer",(x,y,-.08),.21,.07,steel)
    premium_studio((720,1600),(0,0,18),(0,0,-.4),12.0,24)
    bpy.context.scene.render.film_transparent=False
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"premium_workshop.blend"))
    render("premium_workshop")

def premium_tile(key,pigment):
    icon(key,False)
    for ob in list(bpy.context.scene.objects):
        if ob.type=="MESH":
            ob.location=ob.location*.73+Vector((0,.30,.56))
            ob.scale*=.73
    brass,ivory=premium_base(key,2.06,1.95,.40,pigment)
    domed("Blank ivory nameplate",1.87,.48,.19,.52,.14,ivory,(0,-.62))
    premium_studio((300,284),(0,-.14,9),(0,0,.27),2.17,28)
    render("premium_tile_"+key)

def render_premium_home():
    premium_room()
    premium_hero()
    for name,w,h,r,pigment in [
        ("play",4.8,1.35,.65,(.10,.58,.002)),
        ("counter",4.1,1.10,.49,(.15,.045,.012)),
        ("plus",1.05,1.05,.48,(.13,.57,.005)),
        ("progress",5.6,1.04,.25,(.78,.40,.12)),
        ("track",5.4,.42,.19,(.095,.026,.007)),
        ("fill",5.4,.42,.19,(.14,.60,.006)),
        ("nav",3.8,1.02,.27,(.20,.065,.018)),
        ("boosters",4.6,1.18,.33,(.14,.065,.17))]:
        premium_skin(name,w,h,r,pigment)
    for key,color in [("levels",(.004,.20,.72)),("shop",(.29,.007,.58)),("gift",(.88,.30,.004)),("settings",(.004,.23,.74)),("magnet",(.88,.46,.10)),("hammer",(.88,.46,.10)),("shuffle",(.88,.46,.10))]:
        premium_tile(key,color)
    icon("chest")
    icon("gift")
