"""Independent 2.5D gameplay-shell assets; no text, gameplay figures or gears.
blender -b -t 4 --python-exit-code 1 -P blender/build_field_shell.py -- godot/art/hybrid
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector
OUT=Path(sys.argv[sys.argv.index("--")+1]).resolve()
OUT.mkdir(parents=True,exist_ok=True)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def material(name,c,metal=0,rough=.32):
    m=bpy.data.materials.new(name);m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*c,1)
    p.inputs["Metallic"].default_value=metal
    p.inputs["Roughness"].default_value=rough
    if p.inputs.get("Coat Weight"):p.inputs["Coat Weight"].default_value=.24
    return m

def oak(name,dark=False):
    m=material(name,(.38,.15,.045),0,.36)
    n=m.node_tree.nodes;l=m.node_tree.links;p=n.get("Principled BSDF")
    coord=n.new("ShaderNodeTexCoord");stretch=n.new("ShaderNodeVectorMath")
    stretch.operation="MULTIPLY";stretch.inputs[1].default_value=(1.8,29,7)
    noise=n.new("ShaderNodeTexNoise");noise.inputs["Scale"].default_value=3.8
    noise.inputs["Detail"].default_value=3.0
    l.new(coord.outputs["Generated"],stretch.inputs[0]);l.new(stretch.outputs[0],noise.inputs["Vector"])
    ramp=n.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color=(.035,.008,.002,1) if dark else (.12,.026,.004,1)
    ramp.color_ramp.elements[1].color=(.19,.055,.009,1) if dark else (.69,.235,.032,1)
    l.new(noise.outputs["Fac"],ramp.inputs[0]);l.new(ramp.outputs[0],p.inputs["Base Color"])
    bump=n.new("ShaderNodeBump");bump.inputs["Strength"].default_value=.09
    bump.inputs["Distance"].default_value=.025
    l.new(noise.outputs["Fac"],bump.inputs["Height"]);l.new(bump.outputs["Normal"],p.inputs["Normal"])
    return m

def finish(o,name,m,bevel=.04):
    o.name=name;o.data.materials.append(m)
    if bevel:
        mod=o.modifiers.new("Rounded machined edge","BEVEL");mod.width=bevel;mod.segments=4
        o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    return o

def slab(name,loc,dim,m,bevel=.10):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    return finish(o,name,m,bevel)

def cylinder(name,loc,r,depth,m,bevel=.025):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64,radius=r,depth=depth,location=loc)
    o=finish(bpy.context.object,name,m,bevel)
    for p in o.data.polygons:p.use_smooth=True
    return o

def torus(name,loc,r,minor,m):
    bpy.ops.mesh.primitive_torus_add(major_segments=64,minor_segments=10,location=loc,major_radius=r,minor_radius=minor)
    return finish(bpy.context.object,name,m,0)

def solid(name,outline,z,depth,m,bevel=.06):
    n=len(outline);verts=[(x,y,h) for h in (z-depth/2,z+depth/2) for x,y in outline]
    faces=[tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    obj=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(obj)
    return finish(obj,name,m,bevel)

def rounded_outline(points):
    result=[]
    for i,b in enumerate(points):
        a=Vector(points[i-1]);b=Vector(b);c=Vector(points[(i+1)%len(points)])
        u=b.lerp(a,.22);v=b.lerp(c,.22)
        for j in range(7):
            t=j/6;result.append(tuple(u*(1-t)**2+b*(2*t*(1-t))+v*t*t))
    return result

def bore(obj,x,y,r):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64,radius=r,depth=2,location=(x,y,.38))
    cutter=bpy.context.object
    # Cut real recesses in the upper wood only, above the intact lower slab.
    bpy.context.view_layer.objects.active=obj
    mod=obj.modifiers.new("Drilled socket","BOOLEAN");mod.operation="DIFFERENCE";mod.object=cutter
    # Apply after existing bevel/normal modifiers in a deterministic order.
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(cutter,do_unlink=True)

def aim(obj,target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()

def studio(res,scale,tilt=0):
    s=bpy.context.scene;s.render.engine="CYCLES";s.cycles.samples=24;s.cycles.use_denoising=True
    s.render.resolution_x,s.render.resolution_y=res;s.render.resolution_percentage=100
    s.render.film_transparent=True;s.render.image_settings.file_format="PNG";s.render.image_settings.color_mode="RGBA"
    s.world=bpy.data.worlds.new("Workshop");s.world.use_nodes=True
    s.world.node_tree.nodes["Background"].inputs[0].default_value=(.32,.37,.46,1)
    s.world.node_tree.nodes["Background"].inputs[1].default_value=.25
    s.view_settings.view_transform="Standard"
    s.view_settings.exposure=-.60
    bpy.ops.object.camera_add(location=(0,-tilt,10));cam=bpy.context.object;aim(cam,(0,0,.05))
    cam.data.type="ORTHO";cam.data.ortho_scale=scale;s.camera=cam
    for name,loc,power,color,size in [
        ("Warm window",(-3,-4,7),520,(1,.84,.66),4),
        ("Soft reflection",(4,1,6),320,(.82,.93,1),3),
        ("Gold rim",(0,4,5),500,(1,.72,.40),2.5)]:
        bpy.ops.object.light_add(type="AREA",location=loc);o=bpy.context.object;o.name=name
        o.data.energy=power;o.data.color=color;o.data.size=size;aim(o,(0,0,0))
    return s

def render(key):
    bpy.context.scene.render.filepath=str(OUT/("field_"+key+".png"))
    bpy.ops.render.render(write_still=True)

def screw(x,y,z,steel,dark):
    cylinder("Fixed mounting screw",(x,y,z),.13,.065,steel,.025)
    for angle in (0,math.pi/2):
        o=slab("Cross recess",(x,y,z+.037),(.145,.036,.009),dark,.008)
        o.rotation_euler.z=angle

def board():
    reset();wood=oak("Warm oak face");darkwood=oak("Deep oak base",True)
    brass=material("Satin brass",(.68,.32,.055),.72,.28)
    steel=material("Fixed steel",(.63,.72,.79),.72,.27)
    dark=material("Recess",(.055,.019,.007),0,.65)
    # Scalloped rectangular mounting plaque, deliberately not a gear.
    points=[(-1.85,-2.04),(-.65,-2.04),(-.45,-2.22),(.45,-2.22),(.65,-2.04),(1.85,-2.04),(2.25,-1.68),(2.25,-1.15),(2.06,-.95),(2.06,.95),(2.25,1.15),(2.25,1.68),(1.85,2.04),(.65,2.04),(.45,2.22),(-.45,2.22),(-.65,2.04),(-1.85,2.04),(-2.25,1.68),(-2.25,1.15),(-2.06,.95),(-2.06,-.95),(-2.25,-1.15),(-2.25,-1.68)]
    shape=rounded_outline(points)
    solid("Thick carved oak",shape,-.19,.48,darkwood,.10)
    solid("Golden perimeter",[(x*.986,y*.986) for x,y in shape],.075,.10,brass,.045)
    face=solid("Raised polished oak",[(x*.95,y*.95) for x,y in shape],.16,.18,wood,.065)
    for x,y in [(0,1.68),(-1.35,1.05),(1.35,1.05),(-1.61,0),(1.61,0),(-1.35,-1.05),(1.35,-1.05),(0,-1.68)]:
        bore(face,x,y,.145)
        cylinder("Dark socket bottom",(x,y,.137),.141,.025,dark,.006)
        torus("Cut rim",(x,y,.247),.147,.014,brass)
    for x in (-1.91,1.91):
        for y in (-1.49,1.49):screw(x,y,.27,steel,dark)
    studio((640,608),4.80,1.80);render("board")

def panel(key,width,height,dark_face=False):
    reset();wood=oak("Panel oak",dark_face);brass=material("Warm gold",(.76,.38,.06),.65,.29)
    steel=material("Steel",(.68,.76,.83),.62,.30);dark=material("Cross",(.08,.045,.02),0,.55)
    slab("Wooden backing",(0,0,-.08),(width,height,.25),wood,.13)
    slab("Gold bezel",(0,0,.055),(width-.06,height-.045,.10),brass,.12)
    slab("Recessed wooden face",(0,0,.13),(width-.16,height-.15,.11),wood,.09)
    if key=="reserve_panel":
        for x in (-width/2+.20,width/2-.20):
            for y in (-height/2+.19,height/2-.19):screw(x,y,.20,steel,dark)
    studio((int(144*width),int(144*height)),width*1.02);render(key)

def socket(key,kind):
    reset();gold=material("Gold",(.73,.39,.066),.63,.26)
    wood=oak("Socket timber",True)
    dark=material("Dark socket",(.075,.029,.010),0,.58)
    red=material("Red warning rim",(.96,.035,.017),.14,.24)
    if kind=="warning":
        p=red.node_tree.nodes.get("Principled BSDF")
        if p.inputs.get("Emission Color"):
            p.inputs["Emission Color"].default_value=(1,.055,.02,1);p.inputs["Emission Strength"].default_value=.8
    slab("Socket outline",(0,0,0),(.94,.94,.20),red if kind=="warning" else gold,.14)
    if kind=="filled":
        tile=material("Golden letter tile",(.95,.60,.15),.05,.26)
        slab("Blank letter tile",(0,0,.14),(.82,.82,.17),tile,.13)
    elif kind=="warning":
        slab("Warning well",(0,0,.075),(.78,.78,.09),dark,.11)
        cylinder("Threaded warning well",(0,0,.136),.30,.023,dark,.007)
        for j in range(4):torus("Red socket thread",(0,0,.151+j*.010),.27-j*.037,.015,wood)
        rim=material("Lit red accent",(1,.045,.012),.0,.24)
        p=rim.node_tree.nodes.get("Principled BSDF")
        if p.inputs.get("Emission Color"):
            p.inputs["Emission Color"].default_value=(1,.025,.006,1);p.inputs["Emission Strength"].default_value=1.6
        torus("Warning light",(0,0,.216),.345,.018,rim)
    else:
        slab("Wood socket face",(0,0,.08),(.82,.82,.13),wood,.11)
        cylinder("Thread well",(0,0,.15),.30,.025,dark,.008)
        for j in range(4):torus("Recess thread",(0,0,.17+j*.010),.27-j*.037,.016,wood)
    studio((160,160),1.0);render(key)


def dome(name,w,h,r,z,depth,m):
    # Rounded profile across the complete face, not a square cube bevel.
    rings=[(0,.045),(.12,.012),(.38,0),(.68,.015),(.90,.045),(1,.075)]
    verts=[]
    for f,inset in rings:
        k=min(inset,min(w,h)*.16)
        a=w/2-k;c=h/2-k;rr=max(.025,r-k)
        for x,y,start in [(a-rr,c-rr,0),(-a+rr,c-rr,90),(-a+rr,-c+rr,180),(a-rr,-c+rr,270)]:
            for j in range(13):
                t=math.radians(start+j*90/12)
                verts.append((x+rr*math.cos(t),y+rr*math.sin(t),z+depth*f))
    n=len(verts)//len(rings)
    faces=[tuple(reversed(range(n)))]
    for j in range(len(rings)-1):
        faces.extend((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for i in range(n))
    faces.append(tuple(range((len(rings)-1)*n,len(rings)*n)))
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);finish(ob,name,m,0)
    for poly in me.polygons:poly.use_smooth=poly.index not in (0,len(me.polygons)-1)
    return ob

def leaf(name,x,y,z,angle,m):
    # Pointed curved leaf with a central ridge.
    verts=[]
    for i in range(11):
        t=i/10;w=.22*math.sin(math.pi*t)**.85
        for j in range(5):
            u=(j-2)/2;verts.append((w*u,.06*(1-u*u)*math.sin(math.pi*t),.78*(t-.5)))
    faces=[(i*5+j,i*5+j+1,(i+1)*5+j+1,(i+1)*5+j) for i in range(10) for j in range(4)]
    me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.update()
    ob=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(ob);finish(ob,name,m,0)
    ob.location=(x,y,z);ob.rotation_euler.y=angle
    mod=ob.modifiers.new("Leaf thickness","SOLIDIFY");mod.thickness=.012
    for p in me.polygons:p.use_smooth=True

def background():
    reset()
    timber=oak("Warm tabletop");wall=oak("Dark timber",True)
    frame=material("Honey window frame",(.34,.11,.018),0,.36)
    sky=material("Daylight",(.30,.56,.80),0,.70)
    p=sky.node_tree.nodes.get("Principled BSDF")
    if p.inputs.get("Emission Color"):
        p.inputs["Emission Color"].default_value=(.42,.68,.94,1);p.inputs["Emission Strength"].default_value=.35
    greens=[material("Leaf "+str(i),c,0,.42) for i,c in enumerate([(.025,.18,.007),(.075,.34,.012),(.20,.46,.025)])]
    brass=material("Antique brass",(.58,.26,.035),.64,.30)
    dark=material("Dark hardware",(.045,.018,.008),.20,.44)
    steel=material("Steel washer",(.48,.57,.64),.72,.29)
    # A clear physical workbench, with no easel, home hero or puzzle figures.
    for i in range(14):
        slab("Table plank "+str(i),(0,2.8-i*.68,-.20),(9.8,.667,.38),timber,.025)
    slab("Back wall",(0,3.4,3.55),(10,.3,7.1),wall,.02)
    for i in range(12):
        x=(i-5.5)*.84
        if -2.4<x<2.8:continue
        slab("Wall plank",(x,3.18,3.55),(.82,.16,7.0),wall,.025)
    slab("Window opening",(0.28,3.16,3.7),(5.15,.14,4.70),sky,.07)
    for i in range(58):
        x=-2.10+(i%11)*.44+.18*math.sin(i*3.1)
        z=1.55+(i//11)*.64+.20*math.cos(i*2.2)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=1,location=(x,3.01,z))
        ob=bpy.context.object;ob.scale=(.33+.13*math.sin(i),.06,.39+.10*math.cos(i));finish(ob,"Garden foliage",greens[i%3],0)
        for poly in ob.data.polygons:poly.use_smooth=True
    for x in (-2.30,-.58,1.14,2.86):
        slab("Window vertical mullion",(x,2.93,3.7),(.13,.22,4.75),frame,.03)
    for z in (1.36,2.91,4.48,6.03):
        slab("Window horizontal mullion",(.28,2.91,z),(5.30,.23,.14),frame,.03)
    slab("Window sill",(.28,2.76,1.28),(5.55,.60,.19),timber,.055)
    for z in (2.0,3.55,5.10):
        slab("Left shelf",(-3.05,2.74,z),(1.45,.72,.15),timber,.035)
        for i in range(3):
            cylinder("Shelf canister",(-3.52+i*.43,2.72,z+.29),.14,.43,brass if i==0 else dark,.03)
    # Warm hanging lamp pushed to the left, leaving all gameplay space open.
    cylinder("Lamp cap",(-2.45,1.20,3.75),.43,.12,brass,.04)
    bulb=material("Amber glass",(.95,.38,.045),0,.22)
    bp=bulb.node_tree.nodes.get("Principled BSDF")
    if bp.inputs.get("Emission Color"):
        bp.inputs["Emission Color"].default_value=(1,.44,.075,1);bp.inputs["Emission Strength"].default_value=2.4
    cylinder("Glowing lamp",(-2.45,1.20,3.45),.26,.51,bulb,.07)
    cylinder("Lamp bottom",(-2.45,1.20,3.14),.31,.09,brass,.025)
    for j in range(8):
        a=math.tau*j/8;cylinder("Lamp cage",(-2.45+.29*math.cos(a),1.20+.29*math.sin(a),3.45),.019,.63,brass,.005)
    cylinder("Pendant wire",(-2.45,1.20,4.75),.025,1.9,dark,.005)
    for side in (-1,1):
        for j in range(13):
            leaf("Trailing green leaf",side*(2.6+.15*math.sin(j*2)),1.0+.18*math.cos(j),6.5-j*.27,side*(.6+.35*math.sin(j)),greens[j%3])
    for x,y in [(-2.1,-2.5),(2.2,-2.9),(2.35,-.9)]:
        torus("Scattered washer",(x,y,.055),.16,.04,steel if x<0 else brass)
    studio((720,1280),10)
    s=bpy.context.scene
    cam=s.camera;cam.location=(0,-10.6,6.4);aim(cam,(0,.5,2.05));cam.data.type="PERSP";cam.data.sensor_fit="VERTICAL";cam.data.lens=28
    s.render.film_transparent=False
    s.cycles.samples=32
    s.view_settings.view_transform="AgX";s.view_settings.exposure=.0
    try:s.view_settings.look="AgX - Medium High Contrast"
    except (TypeError,ValueError):pass
    for ob in list(s.objects):
        if ob.type=="LIGHT":bpy.data.objects.remove(ob,do_unlink=True)
    for name,loc,power,color,size,target in [
        ("Golden daylight",(1.5,2.2,5.8),1000,(1,.85,.57),3,(0,-2,0)),
        ("Soft front",(-3,-5,6),450,(1,.79,.58),5,(0,0,1)),
        ("Cool sky fill",(4,-1,5),180,(.67,.82,1),4,(0,0,1))]:
        bpy.ops.object.light_add(type="AREA",location=loc);o=bpy.context.object;o.name=name;o.data.energy=power;o.data.color=color;o.data.size=size;aim(o,target)
    render("background")

def buttons():
    reset();gold=material("Rounded gold rim",(.83,.43,.055),.68,.25)
    enamel=material("Polished button",(.018,.26,.78),.12,.22)
    shadow=material("Deep button edge",(.045,.016,.006),0,.40)
    dome("Dark lower rim",.98,.98,.23,-.12,.20,shadow)
    dome("Rounded golden bezel",.96,.96,.23,0,.21,gold)
    dome("Glossy raised enamel",.84,.84,.19,.15,.24,enamel)
    studio((160,160),1.0)
    for key,color in [("button_blue",(.014,.24,.77)),("button_orange",(.96,.36,.012)),("button_pink",(.82,.026,.29)),("button_purple",(.30,.035,.73)),("button_green",(.055,.52,.035))]:
        enamel.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(*color,1)
        render(key)


def badge():
    reset()
    gold=material("Gold rim",(.85,.43,.055),.62,.24)
    dark=material("Dark counter",(.055,.023,.012),.03,.32)
    cylinder("Outer ring",(0,0,0),.46,.18,gold,.055)
    cylinder("Counter face",(0,0,.12),.37,.12,dark,.045)
    studio((144,144),1.0);render("badge")

def header_panels():
    # Independent blank surfaces. Godot owns every letter, count and price.
    reset()
    gold=material("Polished brass",(.84,.39,.043),.68,.23)
    steel=material("Brushed silver",(.66,.73,.79),.72,.28)
    dark=material("Cross slot",(.07,.045,.025),0,.5)
    wood=oak("Dark walnut",True)
    slab("Wooden counter backing",(0,0,0),(3.5,1,.22),gold,.17)
    slab("Dark inset",(0,0,.13),(3.32,.82,.17),wood,.14)
    studio((420,120),3.65);render("counter")
    reset()
    gold=material("Warm metal",(.78,.36,.052),.62,.26)
    steel=material("Satin silver",(.65,.72,.78),.66,.29)
    dark=material("Recess",(.075,.045,.025),0,.54)
    slab("Plaque backing",(0,0,0),(3.9,1,.23),gold,.16)
    slab("Blank steel face",(0,0,.145),(3.75,.86,.16),steel,.14)
    for x in (-1.56,1.56):screw(x,0,.26,steel,dark)
    studio((468,120),4.02);render("level")
    reset()
    gold=material("Golden clipboard rim",(.82,.38,.05),.62,.25)
    cream=material("Warm ivory",(.88,.64,.30),0,.36)
    slab("Clipboard body",(0,0,0),(.90,1.32,.22),gold,.12)
    slab("Blank clipboard paper",(0,0,.13),(.77,1.17,.15),cream,.09)
    slab("Clipboard clamp",(0,.58,.24),(.38,.20,.10),gold,.055)
    studio((144,208),1.49);render("word_count")
    reset()
    gold=material("Beveled brass edge",(.82,.38,.055),.62,.24)
    enamel=material("Word card",(.015,.28,.78),.10,.22)
    dark=material("Fastener recess",(.075,.042,.015),0,.55)
    dome("Gold word card frame",1.48,1.14,.20,0,.24,gold)
    dome("Blank glazed word card",1.36,1.02,.17,.16,.21,enamel)
    for x in (-.56,.56):screw(x,.35,.37,gold,dark)
    studio((192,164),1.54)
    for key,color in [("word_blue",(.018,.25,.85)),("word_purple",(.36,.035,.77)),("word_teal",(.012,.55,.48)),("word_orange",(.94,.26,.009))]:
        enamel.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(*color,1)
        render(key)
    reset()
    gold=material("Tile edge",(.68,.36,.08),.40,.30)
    ivory=material("Ivory tile",(.96,.78,.47),0,.30)
    slab("Tile frame",(0,0,0),(.95,.95,.16),gold,.12)
    slab("Blank letter tile",(0,0,.095),(.86,.86,.15),ivory,.10)
    studio((128,128),1.02);render("cell_cream")
    reset()
    gold=material("Round button rim",(.83,.43,.055),.68,.23)
    enamel=material("Gloss enamel",(.012,.24,.81),.12,.22)
    cylinder("Gold edge",(0,0,0),.47,.22,gold,.06)
    cylinder("Raised blue center",(0,0,.13),.395,.18,enamel,.065)
    studio((160,160),1.02);render("round_blue")
    enamel.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(.045,.57,.022,1)
    # The plus is geometric, not a baked counter value.
    white=material("Ivory plus",(.93,.95,.88),.04,.24)
    slab("Horizontal plus",(0,0,.25),(.44,.115,.065),white,.035)
    slab("Vertical plus",(0,0,.252),(.115,.44,.065),white,.035)
    render("plus")

board()
panel("words_panel",4.6,1.14,True)
panel("reserve_panel",4.59,1.0)
socket("cell_empty","empty")
socket("cell_gold","filled")
socket("cell_warning","warning")
buttons()
header_panels()
badge()
background()
