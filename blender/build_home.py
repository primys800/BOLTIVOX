"""Blender asset studio: home menu hero and standalone controls.
Run: blender -b -t 4 -P blender/build_home.py -- <output-directory>
The hero is decorative. No currency, localized labels, or state is baked into UI art.
"""
import bpy, math, sys, os, json
from mathutils import Vector
from pathlib import Path
OUT=Path(sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "BlenderPreviews").resolve()
OUT.mkdir(parents=True,exist_ok=True)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name, color, metal=0, rough=.28, coat=.0):
    m=bpy.data.materials.new(name);m.diffuse_color=(*color,1);m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*color,1);p.inputs["Metallic"].default_value=metal;p.inputs["Roughness"].default_value=rough
    if p.inputs.get("Coat Weight"):p.inputs["Coat Weight"].default_value=coat
    return m
def wood():
    m=mat("Honey oak",(.47,.19,.045),0,.31,.23)
    n=m.node_tree.nodes;l=m.node_tree.links;p=n.get("Principled BSDF")
    tex=n.new("ShaderNodeTexNoise");tex.inputs["Scale"].default_value=7;tex.inputs["Detail"].default_value=3
    coord=n.new("ShaderNodeTexCoord");scale=n.new("ShaderNodeVectorMath");scale.operation="MULTIPLY";scale.inputs[1].default_value=(.9,25,6)
    l.new(coord.outputs["Generated"],scale.inputs[0]);l.new(scale.outputs[0],tex.inputs["Vector"])
    ramp=n.new("ShaderNodeValToRGB");ramp.color_ramp.elements[0].position=.12;ramp.color_ramp.elements[0].color=(.19,.055,.013,1);ramp.color_ramp.elements[1].position=.9;ramp.color_ramp.elements[1].color=(.85,.39,.085,1)
    l.new(tex.outputs["Fac"],ramp.inputs[0]);l.new(ramp.outputs[0],p.inputs["Base Color"])
    bump=n.new("ShaderNodeBump");bump.inputs["Strength"].default_value=.12;bump.inputs["Distance"].default_value=.035;l.new(tex.outputs["Fac"],bump.inputs["Height"]);l.new(bump.outputs[0],p.inputs["Normal"])
    return m
def finish(o,name,m,bevel=0):
    o.name=name;o.data.materials.append(m)
    if bevel:
        mod=o.modifiers.new("Machined radius","BEVEL");mod.width=bevel;mod.segments=5
        norm=o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return o
def slab(name,loc,dim,m,r=.12):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.dimensions=dim;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,name,m,r)
def cyl(name,loc,r,depth,m,bevel=.035):
    bpy.ops.mesh.primitive_cylinder_add(vertices=96,radius=r,depth=depth,location=loc)
    o=finish(bpy.context.object,name,m,bevel)
    for p in o.data.polygons:p.use_smooth=True
    return o
def torus(name,loc,r,minor,m):
    bpy.ops.mesh.primitive_torus_add(major_segments=96,minor_segments=12,location=loc,major_radius=r,minor_radius=minor)
    o=finish(bpy.context.object,name,m)
    for p in o.data.polygons:p.use_smooth=True
    return o
def glyph(text,loc,size,m):
    bpy.ops.object.text_add(location=loc);o=bpy.context.object;o.data.body=text;o.data.align_x="CENTER";o.data.align_y="CENTER";o.data.size=size;o.data.extrude=.018;o.data.bevel_depth=.008
    return finish(o,"Letter "+text,m)
def aim(o,at):o.rotation_euler=(Vector(at)-o.location).to_track_quat("-Z","Y").to_euler()
def light(name,loc,power,color,size,at=(0,0,0)):
    bpy.ops.object.light_add(type="AREA",location=loc);o=bpy.context.object;o.name=name;o.data.energy=power;o.data.color=color;o.data.shape="DISK";o.data.size=size;aim(o,at)
def studio(res,eye,at,scale):
    scene=bpy.context.scene;scene.render.engine="CYCLES";scene.cycles.samples=32;scene.cycles.use_denoising=True;scene.cycles.device="CPU"
    scene.world=bpy.data.worlds.new("Studio");scene.world.use_nodes=True;scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.25,.32,.46,1);scene.world.node_tree.nodes["Background"].inputs[1].default_value=.45
    scene.render.resolution_x=res[0];scene.render.resolution_y=res[1];scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.render.image_settings.file_format="PNG";scene.render.image_settings.color_mode="RGBA"
    scene.view_settings.view_transform="AgX"
    bpy.ops.object.camera_add(location=eye);cam=bpy.context.object;aim(cam,at);cam.data.type="ORTHO";cam.data.ortho_scale=scale;scene.camera=cam
    light("Warm window",(-4,-3,7),1150,(1,.76,.48),4,at);light("Cool softbox",(4,1,6),950,(.48,.76,1),4,at);light("Gold rim",(0,5,4),1400,(1,.64,.25),2.5,at);light("Front reflection",(0,-5,4),350,(1,1,1),3,at)
def render(name):
    bpy.context.scene.render.filepath=str(OUT/(name+".png"));bpy.ops.render.render(write_still=True)
def export(name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in bpy.context.scene.objects:
        if o.type in {"MESH","FONT"}:o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",use_selection=True)
def screw(x,y,z,c,letter,steel,ink):
    cyl("Threaded stem",(x,y,z+.21),.17,.44,steel,.025)
    for j in range(5):torus("Thread",(x,y,z+.05+j*.079),.164,.025,steel)
    cyl("Rounded enamel cap",(x,y,z+.48),.36,.20,c,.07)
    torus("Polished cap rim",(x,y,z+.552),.304,.021,c)
    glyph(letter,(x,y,z+.585),.36,ink)
def hero():
    reset();oak=wood();silver=mat("Brushed silver",(.72,.8,.87),.86,.24,.23);gold=mat("Brass",(.94,.49,.08),.75,.23,.35);ink=mat("Engraved ink",(.014,.025,.045),.15,.24)
    colors=[mat(n,c,.13,.19,.6) for n,c in [("Magenta",(.88,.016,.36)),("Gold",(.99,.55,.012)),("Blue",(.008,.40,.96)),("Lime",(.28,.78,.012))]]
    purple=mat("Violet lacquer",(.25,.018,.66),.18,.20,.6)
    slab("Oak foundation",(0,0,0),(4.8,3.35,.32),oak,.21)
    slab("Violet layer",(0,0,.26),(4.5,3.04,.29),purple,.21)
    slab("Upper oak board",(0,0,.52),(4.2,2.85,.32),oak,.19)
    # One watertight machined plate: no overlapping coplanar faces.
    # Rounded outline wraps around four screw locations and a scalloped waist.
    outline=[(-1.58,-.68),(-1.52,-1.02),(-1.24,-1.19),(-.87,-1.19),(-.57,-.96),(-.36,-.86),(.36,-.86),(.57,-.96),(.87,-1.19),(1.24,-1.19),(1.52,-1.02),(1.58,-.68),(1.43,-.27),(1.30,0),(1.43,.27),(1.58,.68),(1.52,1.02),(1.24,1.19),(.87,1.19),(.57,.96),(.36,.86),(-.36,.86),(-.57,.96),(-.87,1.19),(-1.24,1.19),(-1.52,1.02),(-1.58,.68),(-1.43,.27),(-1.30,0),(-1.43,-.27)]
    rounded=[]
    for i,p in enumerate(outline):
        a=Vector(outline[i-1]);b=Vector(p);c=Vector(outline[(i+1)%len(outline)])
        u=b.lerp(a,.30);v=b.lerp(c,.30)
        for j in range(6):
            t=j/5; q=(1-t)**2*u+2*t*(1-t)*b+t*t*v
            rounded.append(tuple(q))
    n=len(rounded);verts=[(x,y,z) for z in (.69,1.01) for x,y in rounded]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    mesh=bpy.data.meshes.new("Single continuous plate");mesh.from_pydata(verts,[],faces);mesh.update()
    plate=bpy.data.objects.new("Machined silver plate",mesh);bpy.context.collection.objects.link(plate);finish(plate,"Machined silver plate",silver,.055)
    for i,(x,y) in enumerate([(-1.08,.67),(1.08,.67),(-1.08,-.67),(1.08,-.67)]):screw(x,y,1.02,colors[i],"WORD"[i],silver,ink)
    for x in [-1.82,1.82]:
        for y in [-1.14,1.14]:
            cyl("Corner screw",(x,y,.73),.13,.08,gold,.025)
            slab("Cross slot A",(x,y,.78),(.17,.032,.012),ink,.006)
            slab("Cross slot B",(x,y,.78),(.032,.17,.012),ink,.006)
    studio((960,720),(4,-7,8),(0,0,.65),6.45)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"home_hero.blend"));export("home_hero");render("home_hero")
def play():
    reset();gold=mat("Gold trim",(.93,.52,.065),.78,.22,.35);green=mat("Lime enamel",(.18,.72,.006),.08,.18,.75)
    slab("Gold bezel",(0,0,0),(4.6,1.38,.34),gold,.37);slab("Green cap",(0,0,.22),(4.35,1.13,.32),green,.31)
    studio((800,280),(0,-.8,8),(0,0,.2),4.95);render("home_play_blank")
def coin():
    reset();gold=mat("Gold",(.96,.54,.055),.73,.19,.35);lightgold=mat("Gold highlight",(1,.72,.18),.55,.25,.35)
    cyl("Coin",(0,0,0),.96,.19,gold,.055);torus("Coin rim",(0,0,.115),.83,.055,lightgold)
    verts=[]
    for i in range(10):
        a=math.pi/2+i*math.pi/5;r=.53 if i%2==0 else .24;verts.append((r*math.cos(a),r*math.sin(a),.14))
    mesh=bpy.data.meshes.new("Star");mesh.from_pydata(verts,[],[list(range(10))]);mesh.update();o=bpy.data.objects.new("Embossed star",mesh);bpy.context.collection.objects.link(o);o.data.materials.append(lightgold);mod=o.modifiers.new("Relief","SOLIDIFY");mod.thickness=.08;mod=o.modifiers.new("Soft star","BEVEL");mod.width=.035;mod.segments=4
    studio((256,256),(0,-1.7,7),(0,0,0),2.3);render("home_coin")
# Separate 3D icons, no counters or labels baked into the art.
ICON_KEYS=["hint","undo","clear","extra","lives","ranking","profile","music","sfx","vibration","quality","language","reduced","rescue","shop","settings","levels","magnet","hammer","shuffle","pause"]
def extruded(name,points,z,depth,material,r=.045):
    n=len(points)
    verts=[(x,y,h) for h in (z,z+depth) for x,y in points]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj)
    return finish(obj,name,material,r)
def sphere(name,loc,scale,m):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,location=loc)
    o=bpy.context.object;o.scale=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    finish(o,name,m)
    for p in o.data.polygons:p.use_smooth=True
    return o
def arc_arrow(material,reverse=False):
    pts=[]
    start=-115;end=90
    for i in range(33):
        a=math.radians(start+(end-start)*i/32)
        pts.append((.77*math.cos(a),.77*math.sin(a)))
    pts.extend([(0,.94),(-.70,.61),(0,.27)])
    for i in range(32,-1,-1):
        a=math.radians(start+(end-start)*i/32)
        pts.append((.43*math.cos(a),.43*math.sin(a)))
    o=extruded("Continuous arrow",pts,0,.25,material,.05)
    if reverse:o.rotation_euler.z=math.pi

def icon(key,render_icon=True):
    reset()
    gold=mat("Honey gold",(.95,.47,.025),.56,.25,.38)
    cream=mat("Ivory",(.96,.80,.52),0,.25,.3)
    blue=mat("Blue lacquer",(.015,.34,.88),.12,.20,.7)
    navy=mat("Dark blue",(.025,.065,.14),.12,.25,.4)
    red=mat("Cherry",(.83,.018,.055),.1,.23,.7)
    steel=mat("Chrome",(.73,.83,.93),.78,.22,.25)
    green=mat("Green",(.22,.65,.02),.1,.23,.6)
    if key in ("lives","rescue"):
        pts=[]
        for i in range(96):
            t=2*math.pi*i/96
            pts.append((16*math.sin(t)**3/20,(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/20+.12))
        extruded("Rounded heart",list(reversed(pts)),0,.35,red,.07)
        if key=="rescue":
            slab("White cross horizontal",(0,0,.42),(.62,.20,.12),cream,.055)
            slab("White cross vertical",(0,0,.43),(.20,.62,.12),cream,.055)
    elif key=="hint":
        sphere("Golden glass bulb",(0,.24,.12),(.53,.59,.33),gold)
        slab("Socket",(0,-.44,.11),(.48,.40,.31),steel,.08)
        for y in [-.58,-.44,-.30]:slab("Socket thread",(0,y,.27),(.53,.07,.06),navy,.025)
    elif key=="undo":arc_arrow(cream)
    elif key=="gift":
        slab("Gift box",(0,-.13,0),(1.36,1.12,.46),red,.14)
        slab("Golden lid",(0,.44,.08),(1.53,.31,.48),gold,.11)
        slab("Gold ribbon",(0,-.03,.30),(.23,1.43,.10),gold,.045)
        for x in [-.23,.23]:
            ob=torus("Gift bow",(x,.70,.31),.21,.07,gold);ob.scale.x=1.25
    elif key=="chest":
        slab("Violet chest body",(0,-.27,0),(1.51,.84,.43),mat("Royal violet",(.30,.008,.62),.04,.23,.5),.15)
        slab("Golden lid",(0,.32,.04),(1.55,.58,.47),gold,.24)
        for x in [-.48,.48]:slab("Gold strap",(x,-.06,.31),(.17,1.19,.12),gold,.05)
        slab("Lock",(0,0,.38),(.32,.35,.16),gold,.08)
    elif key=="pause":
        for x in [-.25,.25]:slab("Pause bar",(x,0,.1),(.27,1.23,.31),cream,.12)
    elif key=="shop":
        slab("Golden storefront",(0,-.22,.03),(1.39,1.07,.33),gold,.11)
        slab("Blue window",(-.35,-.27,.25),(.53,.46,.12),blue,.06)
        slab("Door",(.29,-.36,.25),(.37,.67,.12),green,.05)
        for i in range(5):
            x=(i-2)*.30
            o=slab("Awning stripe",(x,.36,.25),(.30,.50,.35),red if i%2==0 else cream,.10)
            o.rotation_euler.x=.26
        slab("Awning cornice",(0,.69,.11),(1.53,.13,.32),gold,.05)
    elif key=="settings":
        pts=[]
        for i in range(80):
            a=2*math.pi*i/80;r=.78 if i%10 in (3,4,5,6) else .60
            pts.append((r*math.cos(a),r*math.sin(a)))
        extruded("Steel gear",pts,0,.30,steel,.035)
        cyl("Blue inset",(0,0,.16),.30,.21,navy,.04)
        torus("Polished inner ring",(0,0,.30),.30,.046,steel)
    elif key=="levels":
        slab("Clipboard", (0,-.05,0), (1.15,1.45,.27),gold,.12)
        slab("Ivory sheet",(0,-.07,.19),(1.01,1.24,.12),cream,.08)
        slab("Metal clip",(0,.64,.29),(.52,.22,.19),steel,.07)
        for y in [.25,-.05,-.35]:
            a=slab("Checklist tick short",(-.28,y,.27),(.17,.075,.08),green,.025);a.rotation_euler.z=-.72
            a=slab("Checklist tick long",(-.14,y+.04,.27),(.29,.075,.08),green,.025);a.rotation_euler.z=.75
            slab("Text rule",(.21,y,.27),(.34,.052,.05),navy,.018)
    elif key=="magnet":
        pts=[]
        for i in range(49):
            a=math.pi+i*math.pi/48;pts.append((.73*math.cos(a),.73*math.sin(a)+.25))
        for i in range(48,-1,-1):
            a=math.pi+i*math.pi/48;pts.append((.37*math.cos(a),.37*math.sin(a)+.25))
        extruded("Red horseshoe",pts,0,.35,red,.075)
        for x in [-.55,.55]:
            slab("Red magnet arm",(x,.43,.17),(.36,.46,.35),red,.07)
            slab("Nickel pole",(x,.68,.17),(.36,.26,.35),steel,.065)
    elif key=="hammer":
        handle=slab("Oak hammer handle",(-.15,-.22,.12),(.30,1.34,.31),gold,.11)
        handle.rotation_euler.z=-.42
        head=slab("Forged hammer head",(.17,.40,.18),(1.22,.51,.53),steel,.14)
        head.rotation_euler.z=-.42
        cap=slab("Dark steel central head",(.17,.40,.46),(.55,.49,.08),navy,.055)
        cap.rotation_euler.z=-.42
    elif key=="shuffle":
        # Two thick circular arrows, each a simple non-self-intersecting solid.
        for rotation in [0,math.pi]:
            pts=[]
            for i in range(33):
                a=math.radians(-5+145*i/32);pts.append((.72*math.cos(a),.72*math.sin(a)))
            a=math.radians(140);center=Vector((.55*math.cos(a),.55*math.sin(a)))
            radial=Vector((math.cos(a),math.sin(a)));tangent=Vector((-math.sin(a),math.cos(a)))
            pts.extend([tuple(center+radial*.29),tuple(center+tangent*.31),tuple(center-radial*.29)])
            for i in range(32,-1,-1):
                a=math.radians(-5+145*i/32);pts.append((.38*math.cos(a),.38*math.sin(a)))
            ob=extruded("Raised blue circular arrow",pts,.02,.28,blue,.038);ob.rotation_euler.z=rotation
    elif key=="clear":
        a=slab("Pink eraser",(-.22,0,.12),(.89,.83,.38),red,.12);a.rotation_euler.z=.55
        b=slab("Blue eraser",(.37,.36,.12),(.55,.83,.38),blue,.12);b.rotation_euler.z=.55
    elif key=="extra":
        slab("Word frame",(0,0,0),(1.80,1.26,.25),blue,.16)
        for x in [-.53,0,.53]:slab("Ivory letter cell",(x,0,.19),(.44,.55,.15),cream,.07)
        slab("Plus H",(.59,.64,.29),(.49,.14,.10),gold,.04);slab("Plus V",(.59,.64,.30),(.14,.49,.10),gold,.04)
    elif key=="ranking":
        slab("Pedestal",(0,-.70,0),(.85,.22,.26),gold,.08)
        slab("Stem",(0,-.39,0),(.24,.45,.23),gold,.05)
        extruded("Cup",[(-.56,.65),(.56,.65),(.43,.10),(.23,-.21),(-.23,-.21),(-.43,.10)],0,.34,gold,.09)
        for x in [-.57,.57]:torus("Handle",(x,.34,.12),.26,.065,gold)
    elif key=="profile":
        sphere("Avatar head",(0,.38,.16),(.39,.40,.32),cream)
        sphere("Avatar shoulders",(0,-.35,.09),(.73,.43,.29),blue)
    elif key=="music":
        for x,y in [(-.47,-.49),(.32,-.31)]:
            sphere("Note head",(x,y,.10),(.29,.22,.15),blue);slab("Note stem",(x+.22,y+.48,.11),(.14,.98,.24),blue,.045)
        a=slab("Note beam",(0,.53,.12),(1.05,.22,.24),blue,.06);a.rotation_euler.z=.23
    elif key=="sfx":
        extruded("Speaker horn",[(-.64,-.23),(-.30,-.23),(.19,-.61),(.19,.61),(-.30,.23),(-.64,.23)],0,.34,blue,.07)
        for r in [.38,.63]:
            pts=[(r*math.cos(math.radians(-65+i*130/24))+.12,r*math.sin(math.radians(-65+i*130/24))) for i in range(25)]
            pts+= [((r-.10)*math.cos(math.radians(-65+i*130/24))+.12,(r-.10)*math.sin(math.radians(-65+i*130/24))) for i in range(24,-1,-1)]
            extruded("Sound wave",pts,.05,.15,gold,.025)
    elif key=="vibration":
        slab("Phone",(0,0,0),(.78,1.52,.28),navy,.13);slab("Display",(0,.09,.19),(.62,1.10,.10),blue,.08)
        for x in [-.68,.68]:
            for y in [-.25,.25]:
                o=slab("Vibration pulse",(x,y,.07),(.12,.34,.18),gold,.045);o.rotation_euler.z=.24 if x*y>0 else -.24
    elif key=="quality":
        slab("Monitor",(0,.16,0),(1.61,1.06,.28),navy,.13);slab("Screen",(0,.16,.19),(1.36,.81,.10),blue,.09)
        slab("Stand",(0,-.52,.05),(.26,.35,.24),steel,.06);slab("Foot",(0,-.74,.05),(.87,.17,.24),steel,.06)
    elif key=="language":
        sphere("Globe",(0,0,0),(.73,.73,.36),blue)
        torus("Equator",(0,0,.18),.59,.045,cream)
        for x in [-.24,.24]:slab("Meridian",(x,0,.34),(.065,1.03,.025),cream,.018)
        slab("Latitude",(0,0,.40),(1.25,.065,.025),cream,.018)
    elif key=="reduced":
        for i in range(3):slab("Motion trail",(-.23-i*.09,.43-i*.36,0),(1.02-i*.18,.15,.20),blue,.04)
        cyl("Stop disc",(.50,-.29,.11),.37,.24,red,.055);slab("Stop bar",(.50,-.29,.28),(.38,.13,.09),cream,.04)
    if not render_icon:return
    studio((160,160),(0,-1.9,8),(0,0,.10),2.08)
    bpy.context.scene.view_settings.exposure=-0.7
    bpy.context.scene.cycles.samples=16
    render("hud_"+key)

def gear_backplate():
    reset()
    oak=wood()
    ramp=next(n for n in oak.node_tree.nodes if n.type=="VALTORGB")
    ramp.color_ramp.elements[0].color=(.07,.018,.004,1)
    ramp.color_ramp.elements[1].color=(.42,.15,.024,1)
    dark=mat("Recessed walnut",(.065,.022,.007),0,.36,.16)
    brass=mat("Polished brass",(.92,.49,.09),.73,.24,.25)
    steel=mat("Steel",(.75,.82,.90),.82,.23,.28)
    slot=mat("Dark slots",(.075,.075,.07),.25,.32)
    pts=[]
    for i in range(144):
        a=2*math.pi*i/144
        phase=i%12
        r=2.11 if phase in (3,4,5,6,7,8) else 1.89
        pts.append((r*math.cos(a),r*math.sin(a)))
    extruded("Rounded oak gear",pts,-.19,.38,oak,.055)
    cyl("Inset walnut well",(0,0,.213),1.65,.08,dark,.035)
    torus("Beveled polished inner lip",(0,0,.255),1.68,.065,brass)
    for i in range(6):
        a=math.pi/6+i*math.pi/3
        x,y=1.83*math.cos(a),1.83*math.sin(a)
        cyl("Steel fastening cap",(x,y,.26),.105,.12,steel,.025)
        slab("Cross slot A",(x,y,.323),(.13,.023,.012),slot,.007)
        slab("Cross slot B",(x,y,.325),(.023,.13,.012),slot,.007)
    studio((800,800),(0,-.45,9),(0,0,0),4.55)
    bpy.context.scene.view_settings.exposure=-0.65
    render("game_gear")

def gameplay_surfaces():
    reset()
    silver=mat("Bright satin nickel",(.89,.92,.96),.66,.27,.32)
    gold=mat("Warm beveled steel",(.96,.69,.33),.77,.24,.28)
    cyl("Beveled warm metal outer rim",(0,0,0),.98,.32,gold,.105)
    cyl("Silver letter face",(0,0,.19),.87,.22,silver,.12)
    torus("Fine machined highlight",(0,0,.292),.78,.025,silver)
    studio((256,256),(0,0,8),(0,0,.15),2.02)
    render("game_screw_blank")
    # Render each lacquer colour rather than tinting a washed-out gold image.
    palettes=[(.006,.20,.75),(.25,.013,.68),(.035,.43,.008),(.85,.27,.005),(.70,.009,.19),(.015,.46,.44),(.095,.056,.032)]
    for i,palette in enumerate(palettes):
        reset()
        brass=mat("Warm gold trim",(.62,.25,.013),.72,.25,.32)
        lacquer=mat("Glossy color face",palette,.04,.18,.70)
        shadow=mat("Dark bevel",(.045,.017,.005),.10,.35)
        slab("Dark base",(0,0,-.08),(1.95,1.95,.23),shadow,.23)
        slab("Thin brass bezel",(0,0,.04),(1.91,1.91,.24),brass,.20)
        slab("Raised lacquer tile",(0,0,.18),(1.76,1.76,.22),lacquer,.17)
        studio((256,256),(0,0,8),(0,0,.15),2.03)
        bpy.context.scene.view_settings.exposure=-.90
        bpy.context.scene.cycles.samples=20
        render("game_toolbar_"+str(i))

def puzzle_showpiece(icon_mode=False):
    reset()
    oak=wood()
    dark=mat("Walnut",(.085,.026,.009),0,.33)
    brass=mat("Honey brass",(.72,.30,.025),.65,.24,.35)
    nickel=mat("Satin nickel",(.73,.82,.90),.63,.25,.30)
    ink=mat("Engraved ink",(.009,.015,.026),0,.38)
    colors=[mat("Jewel "+str(i),c,.05,.18,.8) for i,c in enumerate([(.012,.28,.83),(.34,.015,.77),(.27,.58,.014),(.94,.29,.008),(.72,.015,.19)])]
    pts=[]
    for i in range(144):
        a=math.tau*i/144
        r=2.16 if i%12 in (3,4,5,6,7,8) else 1.91
        pts.append((r*math.cos(a),r*math.sin(a)))
    extruded("Oak gear",pts,-.32,.37,oak,.065)
    cyl("Dark inset",(0,0,.065),1.69,.11,dark,.045)
    torus("Polished inset lip",(0,0,.14),1.72,.067,brass)
    for i,(angle,letters) in enumerate([(-.61,"WO"),(.68,"RD"),(1.57,"VX"),(.10,"IT"),(-.83,"BL")]):
        z=.16+i*.23
        r=.29;h=1.18
        local=[]
        for j in range(25):
            a=-math.pi/2+math.pi*j/24
            local.append((h+r*math.cos(a),r*math.sin(a)))
        for j in range(25):
            a=math.pi/2+math.pi*j/24
            local.append((-h+r*math.cos(a),r*math.sin(a)))
        ob=extruded("Beveled jewel plate "+str(i),local,z,.19,colors[i],.055)
        ob.rotation_euler.z=angle
        for j,x in enumerate([-h,h]):
            px=x*math.cos(angle);py=x*math.sin(angle)
            cyl("Golden collar",(px,py,z+.21),.245,.12,brass,.036)
            cyl("Silver letter cap",(px,py,z+.29),.217,.13,nickel,.042)
            glyph(letters[j],(px,py,z+.367),.29,ink)
    if icon_mode:
        bg=mat("Midnight teal",(.012,.066,.095),.06,.27,.45)
        slab("App tile",(0,0,-.57),(4.9,4.9,.38),bg,.48)
        studio((512,512),(0,-2,10),(0,0,.1),5.25)
        bpy.context.scene.render.film_transparent=False
        bpy.context.scene.view_settings.exposure=-.45
        bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"launcher.blend"))
        render("launcher")
    else:
        studio((800,680),(0,-3.7,10),(0,0,.15),4.95)
        bpy.context.scene.view_settings.exposure=-.40
        bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"home_puzzle.blend"))
        export("home_puzzle")
        render("home_puzzle")

def home_surfaces():
    specs=[("counter",3.9,(.13,.040,.016)),("green",1.0,(.18,.54,.008)),("nav",3.8,(.15,.065,.023)),("cream",5.6,(.88,.59,.25)),("well",13.,(.065,.022,.012)),("fill",13.,(.20,.61,.012)),("booster_panel",4.1,(.10,.036,.021)),("booster_tile",1.7,(.90,.59,.25))]
    for name,width,pigment in specs:
        reset()
        gold=mat("Warm metal bezel",(.72,.33,.032),.65,.25,.35)
        lacquer=mat("Glazed enamel",pigment,.04,.23,.65)
        slab("Gold edge",(0,0,.06),(width,1,.24),gold,.18)
        slab("Raised lacquer",(0,0,.21),(width-.11,.87,.19),lacquer,.15)
        studio((max(96,int(96*width)),96),(0,0,9),(0,0,.10),max(width,1)*1.06)
        bpy.context.scene.cycles.samples=16
        bpy.context.scene.view_settings.exposure=-.45
        render("home_skin_"+name)

exec(compile(Path(__file__).with_name("redesign_home.py").read_text(), "redesign_home.py", "exec"))
hero();play();coin();gear_backplate();gameplay_surfaces();puzzle_showpiece();puzzle_showpiece(True);home_surfaces();render_premium_home()
for key in ICON_KEYS:
    if key!="lives":icon(key)
premium_files=["premium_badge.png","premium_workshop_16.png","premium_workshop.png","premium_workshop.blend","premium_hero.png","premium_hero.blend","premium_hero.glb","hud_chest.png","hud_gift.png"]+["premium_"+k+".png" for k in ["play","counter","plus","progress","track","fill","nav","boosters"]]+["premium_tile_"+k+".png" for k in ["levels","shop","gift","settings","magnet","hammer","shuffle"]]+["control_"+k+".blend" for k in ["levels","shop","gift","settings","magnet","hammer","shuffle"]]
(OUT/"manifest.json").write_text(json.dumps({"assets":premium_files+["home_hero.blend","home_hero.glb","home_hero.png","home_play_blank.png","home_coin.png","game_gear.png","game_screw_blank.png"]+["game_toolbar_"+str(i)+".png" for i in range(7)]+["hud_"+key+".png" for key in ICON_KEYS]+["home_puzzle.png","home_puzzle.blend","home_puzzle.glb","launcher.png","launcher.blend"]+["home_skin_"+key+".png" for key in ["counter","green","nav","cream","well","fill","booster_panel","booster_tile"]],"source":"build_home.py","scope":"home only","approval":"pending visual review"},indent=2))
