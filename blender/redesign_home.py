# Independent Blender scene artwork; no baked localized UI or live state.
exec(compile(Path(__file__).with_name("visual_library.py").read_text(),"visual_library.py","exec"))
def premium_studio(res,eye,at,scale,samples=64):
    cinematic_studio(res,eye,at,scale,samples)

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
    lacquer=mat("Saturated lacquer "+name,pigment,.08,.16,.9)
    shader=lacquer.node_tree.nodes.get("Principled BSDF")
    if shader.inputs.get("Coat Roughness"):shader.inputs["Coat Roughness"].default_value=.09
    domed("Deep rounded shadow",w,h,r,-.13,.19,shadow)
    domed("Solid brass bezel",w*.985,h*.985,r,.015,.36,brass)
    margin=min(.16,h*.25)
    domed("Raised enamel cap",w-margin,h-margin,max(.07,r-.06),.29,.28,lacquer)
    return brass,ivory

def premium_skin(name,w,h,r,pigment):
    reset()
    premium_base(name,w,h,r,pigment)
    premium_studio((max(128,round(180*w/h)),180),(0,0,9),(0,0,.1),max(w,h)*1.045,20)
    render("premium_"+name)

def bore(ob,x,y,z,r,depth):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64,radius=r,depth=depth,location=(x,y,z))
    cutter=bpy.context.object
    bpy.context.view_layer.objects.active=ob
    mod=ob.modifiers.new("Drilled through hole","BOOLEAN");mod.operation="DIFFERENCE";mod.solver="EXACT";mod.object=cutter
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(cutter,do_unlink=True)

def cut_board(name,w,h,r,z,depth,material,holes):
    ob=extruded(name,rounded_points(w,h,r),z,depth,material,0)
    for x,y,rad in holes:bore(ob,x,y,z+depth*.5,rad,depth+1)
    mod=ob.modifiers.new("Machined edge","BEVEL");mod.width=.045;mod.segments=5
    ob.modifiers.new("Weighted highlights","WEIGHTED_NORMAL")
    return ob

def premium_hero(build_only=False):
    if not build_only:reset()
    original=set(bpy.context.scene.objects)
    oak=wood()
    ramp=next(n for n in oak.node_tree.nodes if n.type=="VALTORGB")
    ramp.color_ramp.elements[0].color=(.075,.019,.003,1)
    ramp.color_ramp.elements[1].color=(.58,.20,.025,1)
    honey=wood()
    ramp=next(n for n in honey.node_tree.nodes if n.type=="VALTORGB")
    ramp.color_ramp.elements[0].color=(.22,.058,.005,1)
    ramp.color_ramp.elements[1].color=(.90,.40,.055,1)
    purple=mat("Deep amethyst",(.23,.003,.57),.13,.15,.85)
    gold=mat("Metallic gold",(.95,.37,.012),.56,.19,.55)
    steel=mat("Brushed stainless",(.57,.65,.75),.87,.24,.28)
    ink=mat("Engraved dark letters",(.006,.009,.018),.04,.31)
    brushed=steel.node_tree.nodes;links=steel.node_tree.links
    noise=brushed.new("ShaderNodeTexNoise");noise.inputs["Scale"].default_value=160
    coord=brushed.new("ShaderNodeTexCoord");mapping=brushed.new("ShaderNodeVectorMath");mapping.operation="MULTIPLY";mapping.inputs[1].default_value=(.15,8,1)
    links.new(coord.outputs["Generated"],mapping.inputs[0]);links.new(mapping.outputs[0],noise.inputs["Vector"])
    bump=brushed.new("ShaderNodeBump");bump.inputs["Strength"].default_value=.045;bump.inputs["Distance"].default_value=.004
    links.new(noise.outputs["Fac"],bump.inputs["Height"]);links.new(bump.outputs[0],brushed.get("Principled BSDF").inputs["Normal"])
    colors=[mat(n,c,.10,.16,.85) for n,c in [("Ruby pink",(.72,.003,.13)),("Golden yellow",(.95,.38,.003)),("Ocean blue",(.003,.20,.86)),("Lime green",(.16,.61,.003))]]
    holes=[(-1.56,-1.03,.22),(1.49,-.92,.22),(-1.48,1.02,.18),(1.47,1.02,.18)]
    cut_board("Solid wooden foundation",4.55,3.20,.30,-.24,.32,oak,holes)
    lower=cut_board("Purple interlocking layer",4.13,2.88,.32,.10,.24,purple,[(-1.30,-.83,.23),(.27,-.63,.40),(1.33,-.86,.20)])
    middle=cut_board("Golden wood layer",3.89,2.63,.28,.38,.25,honey,[(-1.31,-.84,.23),(.25,-.64,.47),(1.27,-.86,.21)])
    for x,y in [(-1.65,-1.0),(1.65,1.0)]:
        cyl("Recessed screw",(x,y,.67),.13,.075,steel,.025)
        slab("Cross recess",(x,y,.714),(.17,.026,.012),ink,.005);slab("Cross recess",(x,y,.715),(.026,.17,.012),ink,.005)
    # A separate upper assembly is lifted and tilted above visible cavities.
    existing=set(bpy.context.scene.objects)
    upper=cut_board("Raised golden wooden plate",3.74,2.54,.28,.83,.27,honey,[(-1.16,-.86,.23),(1.21,-.82,.24),(.0,-.91,.19)])
    shape=[(-1.46,-.74),(-1.26,-1.02),(-.83,-1.03),(-.50,-.73),(0,-.68),(.47,-.76),(.84,-1.02),(1.28,-1.02),(1.49,-.73),(1.31,-.28),(1.22,0),(1.31,.28),(1.49,.73),(1.26,1.02),(.83,1.03),(.50,.74),(0,.68),(-.47,.76),(-.84,1.02),(-1.28,1.02),(-1.49,.73),(-1.31,.28),(-1.22,0),(-1.31,-.28)]
    rounded=[]
    for i,p in enumerate(shape):
        a=Vector(shape[i-1]);c=Vector(shape[(i+1)%len(shape)]);v=Vector(p)
        u=v.lerp(a,.30);w=v.lerp(c,.30)
        for j in range(7):
            t=j/6;rounded.append(tuple((1-t)**2*u+2*t*(1-t)*v+t*t*w))
    plate=extruded("Silver puzzle plate",rounded,1.14,.25,steel,0)
    for x,y in [(-1.05,.64),(1.05,.64),(-1.05,-.64),(1.05,-.64)]:bore(plate,x,y,1.26,.185,1.2)
    mod=plate.modifiers.new("Rounded machined edge","BEVEL");mod.width=.055;mod.segments=6
    plate.modifiers.new("Weighted highlights","WEIGHTED_NORMAL")
    for i,(x,y) in enumerate([(-1.05,.64),(1.05,.64),(-1.05,-.64),(1.05,-.64)]):
        screw(x,y,1.38,colors[i],"WORD"[i],steel,ink)
    ob=bpy.data.objects.new("Lifted upper assembly",None);bpy.context.collection.objects.link(ob)
    for item in list(bpy.context.scene.objects):
        if item not in existing and item!=ob:item.parent=ob
    ob.rotation_euler=(.29,-.10,-.13);ob.location=(-.08,.21,.44)
    if build_only:
        root=bpy.data.objects.new("Complete decorative puzzle",None);bpy.context.collection.objects.link(root)
        for item in list(bpy.context.scene.objects):
            if item not in original and item!=root and item.parent is None:item.parent=root
        return root
    # Real under-light reflected inside the cutout, not a flat glow drawn over it.
    bpy.ops.object.light_add(type="POINT",location=(.23,-.50,.78));lamp=bpy.context.object;lamp.data.energy=24;lamp.data.color=(1,.43,.06);lamp.data.shadow_soft_size=.16
    premium_studio((880,720),(2.1,-6.0,7.8),(0,0,.81),5.48,56)
    # Studio resets the lighting; place the warm internal reflection afterwards.
    bpy.ops.object.light_add(type="POINT",location=(.23,-.50,.78));lamp=bpy.context.object;lamp.data.energy=22;lamp.data.color=(1,.43,.06);lamp.data.shadow_soft_size=.16
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"premium_hero.blend"))
    export("premium_hero");render("premium_hero")

def premium_room():
    reset()
    oak=wood()
    ramp=next(n for n in oak.node_tree.nodes if n.type=="VALTORGB")
    ramp.color_ramp.elements[0].color=(.052,.012,.002,1)
    ramp.color_ramp.elements[1].color=(.36,.11,.019,1)
    dark=mat("Old walnut",(.045,.018,.008),0,.46)
    warm=mat("Golden timber",(.38,.13,.022),0,.36,.22)
    blue=mat("Sky outside",(.08,.34,.68),0,.8)
    green=mat("Deep olive leaves",(.021,.13,.007),0,.38,.25)
    green2=mat("Sunlit leaves",(.11,.29,.014),0,.42,.18)
    brass=mat("Antique brass",(.52,.26,.035),.72,.30,.2)
    slate=mat("Graphite chalkboard",(.018,.030,.045),0,.66)
    chalk=mat("Chalk",(.69,.74,.75),0,.8)
    steel=mat("Brushed steel",(.56,.64,.73),.80,.25)
    red=mat("Lacquered red",(.68,.012,.02),.04,.20,.6)
    # True horizontal workbench, vertical wall and a perspective camera.
    for i in range(14):
        slab("Oak desk board "+str(i),(0,2.55-i*.69,-.25),(10,.677,.44),oak,.018)
    slab("Rear workshop wall",(0,3.45,3.6),(10,.30,7.2),dark,.03)
    for i in range(12):
        x=(i-5.5)*.84
        if -3.2<x<.6:continue
        slab("Vertical timber",(x,3.22,3.6),(.81,.12,7.0),oak,.02)
    slab("Blue daylight window",(-1.38,3.22,3.65),(3.62,.10,4.6),blue,.04)
    sky_shader=blue.node_tree.nodes.get("Principled BSDF")
    if sky_shader.inputs.get("Emission Color"):
        sky_shader.inputs["Emission Color"].default_value=(.11,.38,.82,1);sky_shader.inputs["Emission Strength"].default_value=.55
    # Soft foliage behind the window, with overlapping irregular clusters.
    for i in range(150):
        x=-3.15+(i%12)*.31+.14*math.sin(i*3.17);z=1.27+(i//12)*.34
        curved_leaf("Distant garden leaf",(x,3.13-.03*(i%4),z),.30+.14*math.sin(i*2.3),.11+.035*math.cos(i),.9*math.sin(i*2.7),green if i%3 else green2)
    for x in [-3.23,-1.40,.45]:slab("Window mullion",(x,2.99,3.65),(.16,.25,4.78),warm,.04)
    for z in [1.25,3.55,6.05]:slab("Window crossbeam",(-1.39,2.99,z),(3.82,.25,.18),warm,.035)
    # Chalkboard leans on an actual easel, rather than lying in the UI plane.
    frame=slab("Easel frame",(2.15,1.91,2.16),(2.25,.24,2.95),warm,.11);frame.rotation_euler.x=.10
    board=slab("Slate panel",(2.15,1.75,2.18),(1.98,.13,2.65),slate,.055);board.rotation_euler.x=.10
    for x in [1.34,2.94]:
        leg=slab("Easel legs",(x,1.82,1.22),(.14,.16,2.45),warm,.035);leg.rotation_euler.x=-.12
    slab("Easel ledge",(2.15,1.58,.83),(2.42,.36,.16),warm,.04)
    for i in range(4):
        x=1.65+(i%2)*.82;z=2.85-(i//2)*.76
        mark=torus("Chalk circle",(x,1.60,z),.15,.013,chalk);mark.rotation_euler.x=math.pi/2
        label=glyph("WORD"[i],(x,1.58,z),.19,chalk);label.rotation_euler.x=math.pi/2
    # Lathed metal lamp shade and an emitting bulb.
    shade=mat("Dark blue painted metal",(.027,.047,.073),.60,.25,.28)
    pts=[]
    profile=[(.14,.68),(.15,.58),(.30,.47),(.48,.22),(.67,.02),(.68,-.03),(.64,-.06),(.61,.03),(.44,.23),(.26,.49),(.12,.56)]
    for r,z in profile:
        for i in range(64):
            a=math.tau*i/64;pts.append((-2.06+r*math.cos(a),.65+r*math.sin(a),4.85+z))
    faces=[]
    for j in range(len(profile)):
        for i in range(64):faces.append((j*64+i,j*64+(i+1)%64,((j+1)%len(profile))*64+(i+1)%64,((j+1)%len(profile))*64+i))
    me=bpy.data.meshes.new("Spun lamp shade");me.from_pydata(pts,[],faces);me.update();ob=bpy.data.objects.new("Spun metal lamp",me);bpy.context.collection.objects.link(ob);finish(ob,ob.name,shade)
    for poly in me.polygons:poly.use_smooth=True
    bulb=mat("Warm filament",(.95,.54,.10),0,.24)
    ps=bulb.node_tree.nodes.get("Principled BSDF")
    ps.inputs["Emission Color"].default_value=(1,.50,.10,1);ps.inputs["Emission Strength"].default_value=3
    sphere("Warm bulb",(-2.06,.65,4.89),(.27,.27,.16),bulb)
    cyl("Hanging cord",(-2.06,.65,5.88),.035,1.10,dark,.005)
    # Open tool holder with wood slats, threaded shafts and distinct handles.
    cup=(-2.37,-.05,.55)
    for i in range(22):
        a=math.tau*i/22
        ob=slab("Tool cup wood stave",(cup[0]+.37*math.cos(a),cup[1]+.37*math.sin(a),cup[2]),(.115,.075,1.10),warm,.022);ob.rotation_euler.z=a+math.pi/2
    for z in [.10,.96]:torus("Cup brass band",(cup[0],cup[1],z),.385,.038,brass)
    for i in range(4):
        x=-2.61+i*.16;y=-.04+.06*math.sin(i)
        shaft=cyl("Tool steel shaft",(x,y,1.37),.039,1.32,steel,.012);shaft.rotation_euler.y=(i-1.5)*.11
        handle=cyl("Tool enamel handle",(x+(i-1.5)*.07,y,2.04),.10,.51,red if i%2 else brass,.055);handle.rotation_euler.y=(i-1.5)*.11
    for i in range(12):
        x=(-2.7 if i%2 else 2.7)+.17*math.sin(i*2);z=5.97-(i//2)*.38
        curved_leaf("Foreground foliage",(x,1.0+.15*math.cos(i),z),.67,.20,(.7 if i%2 else -.7)+.21*math.sin(i),green if i%3 else green2)
    for x,y in [(-2.04,-1.46),(2.25,-1.04),(2.1,-3.20)]:
        torus("Steel washer",(x,y,.06),.19,.055,steel)
    # More natural perspective and selective focus in the physical workshop.
    premium_studio((720,1600),(0,-10.6,6.2),(0,.1,1.38),11.3,40)
    scene=bpy.context.scene
    scene.camera.data.type="PERSP";scene.camera.data.sensor_fit="VERTICAL";scene.camera.data.lens=32
    scene.camera.data.dof.use_dof=True;scene.camera.data.dof.focus_distance=10.5;scene.camera.data.dof.aperture_fstop=3.8
    for ob in list(scene.objects):
        if ob.type=="LIGHT":bpy.data.objects.remove(ob,do_unlink=True)
    light("Sunlit window",(-2.1,2.1,5.2),760,(.76,.87,1),2.3,(0,-1,.5))
    light("Warm studio bounce",(-3,-4,6),440,(1,.83,.62),3.4,(0,0,1))
    light("Subtle cool fill",(4,-2,4),90,(.65,.79,1),4,(0,0,1))
    bpy.ops.object.light_add(type="POINT",location=(-2.06,.65,4.65));ob=bpy.context.object;ob.data.energy=70;ob.data.color=(1,.47,.10);ob.data.shadow_soft_size=.35
    scene.render.film_transparent=False
    # The decorative puzzle now belongs to the same physical room, receiving
    # contact shadows and reflected window light. No UI is baked into the scene.
    from bpy_extras.object_utils import world_to_camera_view
    root=premium_hero(build_only=True)
    root.location=(0,-.25,.22)
    root.rotation_euler.z=-.21
    root.scale=(.85,.85,.85)
    cam=scene.camera
    def bounds():
        bpy.context.view_layer.update()
        corners=[]
        for item in root.children_recursive:
            if item.type=="MESH" or item.type=="FONT":
                corners.extend(world_to_camera_view(scene,cam,item.matrix_world@Vector(c)) for c in item.bound_box)
        return min(c.x for c in corners),max(c.x for c in corners),min(c.y for c in corners),max(c.y for c in corners)
    # Frame separate aspect ratios so that the artwork cannot drift under UI.
    for name,rx,ry,bottom in [("premium_workshop_16",720,1280,.535),("premium_workshop",720,1600,.435)]:
        scene.render.resolution_x=rx;scene.render.resolution_y=ry
        cam.data.shift_y=0
        root.scale=(.85,.85,.85)
        for k in range(4):
            x0,x1,y0,y1=bounds();factor=.82/max(.01,x1-x0)
            root.scale*=factor
        for k in range(3):
            x0,x1,y0,y1=bounds()
            cam.data.shift_y+=(y0-bottom)
        # Base rests exactly on the bench (bottom of foundation is -.24).
        root.location.z=.24*root.scale.z
        bpy.context.view_layer.update()
        scene.camera.data.dof.focus_distance=(cam.location-root.location).length
        if name=="premium_workshop":bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"premium_workshop.blend"))
        render(name)

def premium_tile(key,pigment):
    icon(key,False)
    for ob in list(bpy.context.scene.objects):
        if ob.type=="MESH":
            ob.location=ob.location*.73+Vector((0,.30,.56))
            ob.scale*=.73
    brass,ivory=premium_base(key,2.06,1.95,.40,pigment)
    domed("Blank ivory nameplate",1.87,.48,.23,.57,.19,ivory,(0,-.62))
    premium_studio((360,340),(0,-.95,9),(0,0,.27),2.17,64)
    render("premium_tile_"+key)

def signature_launcher():
    reset()
    midnight=mat("Deep petrol blue",(.006,.039,.085),.10,.24,.7)
    brass=mat("Gold rim",(.90,.41,.018),.75,.20,.42)
    blue=mat("Cobalt acrylic",(.004,.16,.77),.08,.16,.9)
    amber=mat("Amber plate",(.91,.29,.006),.10,.17,.75)
    steel=mat("Polished nickel",(.69,.78,.90),.83,.22,.33)
    ink=mat("Black letter",(.006,.011,.025),.05,.28)
    domed("Full bleed midnight background",5.7,5.7,.85,-.58,.39,midnight)
    # Large B screw in the centre, readable at 48 pixels and inside the adaptive mask.
    for angle,c in [(-.63,amber),(.63,blue)]:
        ob=domed("Crossed puzzle strip",3.43,1.14,.55,-.12,.31,c);ob.rotation_euler.z=angle
    cyl("Metal collar",(0,0,.31),1.15,.25,brass,.095)
    for j in range(3):torus("Visible screw thread",(0,0,.39+j*.09),.89,.08,steel)
    cyl("Oversized cobalt screw cap",(0,0,.72),1.02,.36,blue,.115)
    torus("Bright steel edge",(0,0,.90),.92,.061,steel)
    ivory=mat("Ivory B",(.98,.94,.82),.12,.24,.3)
    letter=glyph("B",(0,0,.945),1.36,ivory)
    font=Path("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf")
    if font.exists():letter.data.font=bpy.data.fonts.load(str(font))
    letter.data.extrude=.045;letter.data.bevel_depth=.014
    premium_studio((512,512),(0,-.55,9),(0,0,.2),4.85,48)
    bpy.context.scene.render.film_transparent=False
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"launcher.blend"));render("launcher")

def render_premium_home():
    signature_launcher()
    premium_room()
    premium_hero()
    for name,w,h,r,pigment in [
        ("play",4.8,1.35,.64,(.025,.33,.001)),
        ("counter",4.1,1.10,.49,(.15,.045,.012)),
        ("plus",1.05,1.05,.48,(.13,.57,.005)),
        ("progress",5.6,1.04,.27,(.72,.42,.16)),
        ("track",5.4,.42,.19,(.095,.026,.007)),
        ("fill",5.4,.42,.19,(.14,.60,.006)),
        ("nav",3.8,1.02,.27,(.20,.065,.018)),
        ("boosters",4.6,1.18,.38,(.038,.019,.055))]:
        premium_skin(name,w,h,r,pigment)
    for key,color in [("levels",(.004,.20,.72)),("shop",(.29,.007,.58)),("gift",(.88,.30,.004)),("settings",(.004,.23,.74)),("magnet",(.88,.46,.10)),("hammer",(.88,.46,.10)),("shuffle",(.88,.46,.10))]:
        premium_tile(key,color)
    icon("chest")
    icon("gift")
