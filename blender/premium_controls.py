"""Reference-led home control models. Art contains no localized text or state."""
def art_materials():
    return {
        "gold":mat("Polished honey gold",(.78,.32,.018),.68,.24,.38),
        "steel":mat("Brushed nickel",(.53,.62,.72),.80,.27,.30),
        "ivory":mat("Warm ceramic ivory",(.83,.63,.37),.02,.31,.22),
        "paper":mat("Cream paper",(.84,.74,.57),0,.57),
        "red":mat("Ruby lacquer",(.48,.008,.022),.08,.22,.62),
        "blue":mat("Sapphire lacquer",(.008,.15,.48),.08,.21,.65),
        "green":mat("Spring green",(.065,.38,.006),.06,.24,.55),
        "purple":mat("Amethyst",(.16,.014,.34),.07,.23,.55),
        "dark":mat("Deep walnut",(.060,.025,.014),0,.41),
        "oak":wood(),
        "ink":mat("Warm slate ink",(.075,.055,.041),0,.47)
    }

def star_solid(name,x,y,z,r,m,depth=.14):
    pts=[]
    for i in range(10):
        ang=math.pi/2+i*math.pi/5;rad=r if i%2==0 else r*.47
        pts.append((x+rad*math.cos(ang),y+rad*math.sin(ang)))
    return extruded(name,pts,z,depth,m,.032)

def bent_arc(name,start,end,r_outer,r_inner,z,depth,m):
    points=[]
    for i in range(41):
        a=math.radians(start+(end-start)*i/40)
        points.append((r_outer*math.cos(a),r_outer*math.sin(a)))
    for i in range(40,-1,-1):
        a=math.radians(start+(end-start)*i/40)
        points.append((r_inner*math.cos(a),r_inner*math.sin(a)))
    return extruded(name,points,z,depth,m,.045)

def sculpt_icon(key,m):
    gold,steel,ivory,paper,red,blue,green,purple,dark,oak,ink=(m[k] for k in ("gold","steel","ivory","paper","red","blue","green","purple","dark","oak","ink"))
    if key=="levels":
        domed("Walnut clipboard",1.25,1.60,.13,-.10,.24,oak)
        domed("Paper inset",1.02,1.32,.075,.13,.10,paper,(0,-.05))
        domed("Metal clip",.57,.29,.10,.23,.15,gold,(0,.65))
        cyl("Clip rivet",(0,.70,.40),.055,.04,steel,.013)
        for i in range(3):
            y=.28-i*.30
            ob=slab("Checklist short stroke",(-.30,y,.245),(.16,.075,.055),green,.028);ob.rotation_euler.z=-.65
            ob=slab("Checklist long stroke",(-.16,y+.045,.25),(.27,.075,.055),green,.028);ob.rotation_euler.z=.72
            slab("Ink line",(.18,y,.25),(.36,.045,.018),ink,.011)
        ob=slab("Large green check left",(.24,-.47,.35),(.28,.13,.14),green,.045);ob.rotation_euler.z=-.65
        ob=slab("Large green check right",(.48,-.39,.35),(.49,.13,.14),green,.045);ob.rotation_euler.z=.82
    elif key=="shop":
        domed("Carved shop facade",1.42,1.38,.13,-.12,.43,oak,(0,-.14))
        domed("Cobalt window",.46,.48,.065,.29,.10,blue,(-.38,-.15))
        domed("Green wooden door",.42,.74,.075,.27,.13,green,(.34,-.28))
        cyl("Brass door knob",(.46,-.25,.43),.045,.05,gold,.012)
        for i in range(5):
            x=(i-2)*.31
            o=slab("Curved canopy stripe",(x,.52,.43),(.31,.56,.49),red if i%2==0 else ivory,.115)
            o.rotation_euler.x=.28
        domed("Golden threshold",1.62,.17,.06,.26,.18,gold,(0,-.77))
        star_solid("Storefront gold star",-.04,.09,.38,.28,gold)
    elif key=="gift":
        domed("Calendar backing",1.53,1.51,.19,-.12,.31,ivory)
        domed("Calendar red header",1.47,.42,.13,.17,.15,red,(0,.50))
        for x in [-.42,.42]:
            ob=torus("Calendar binding ring",(x,.72,.24),.14,.055,steel);ob.rotation_euler.y=math.pi/2
        domed("Gift box",.79,.69,.11,.20,.24,red,(0,-.24))
        domed("Gift lid",.91,.19,.06,.34,.18,gold,(0,.10))
        slab("Vertical ribbon",(0,-.24,.47),(.14,.69,.07),gold,.025)
        for x in [-.15,.15]:
            ob=torus("Curved ribbon loop",(x,.26,.48),.16,.055,gold);ob.scale.x=1.35;ob.rotation_euler.z=.35 if x<0 else -.35
    elif key=="settings":
        pts=[]
        for i in range(128):
            ang=math.tau*i/128;rr=.82 if i%16 in range(4,12) else .62
            pts.append((rr*math.cos(ang),rr*math.sin(ang)))
        obj=extruded("Solid eight tooth metal gear",pts,-.08,.34,steel,0)
        bore(obj,0,0,.08,.30,1.0)
        mod=obj.modifiers.new("Polished gear bevel","BEVEL");mod.width=.055;mod.segments=5
        obj.modifiers.new("Face normals","WEIGHTED_NORMAL")
        torus("Machined inner lip",(0,0,.26),.33,.045,steel)
    elif key=="magnet":
        bent_arc("Thick ruby horseshoe",180,360,.76,.37,-.05,.40,red)
        for x in [-.565,.565]:
            domed("Magnet upright pole",.39,.45,.15,-.05,.40,red,(x,.12))
            domed("Satin nickel pole cap",.40,.26,.095,-.045,.42,steel,(x,.44))
            slab("Magnet pole seam",(x,.30,.36),(.39,.035,.03),ink,.007)
    elif key=="hammer":
        # Tapered handle, massive forged head, polished striking faces.
        obj=cyl("Lacquered hardwood handle",(-.15,-.31,.08),.15,1.21,oak,.07)
        obj.rotation_euler=(math.pi/2,0,-.30)
        obj=domed("Forged steel hammer head",1.43,.59,.20,-.05,.49,steel,(.13,.42));obj.rotation_euler.z=-.30
        for x in [-.49,.75]:
            obj=domed("Polished hammer face",.18,.63,.10,-.015,.53,steel,(x,.42-(x-.13)*.31));obj.rotation_euler.z=-.30
        obj=domed("Dark steel central collar",.64,.60,.16,.31,.15,blue,(.13,.42));obj.rotation_euler.z=-.30
        star_solid("Hammer gold emblem",.13,.42,.47,.22,gold,.075)
    elif key=="shuffle":
        # Each arrow has its own simple solid silhouette and a broad polished bevel.
        for angle in [0,180]:
            obj=bent_arc("Blue curved arrow body",8,148,.77,.43,-.05,.31,blue)
            obj.rotation_euler.z=math.radians(angle)
            a=math.radians(148+angle);r=Vector((math.cos(a),math.sin(a)));v=Vector((-math.sin(a),math.cos(a)));c=r*.60
            pts=[tuple(c-r*.29-v*.05),tuple(c+r*.29-v*.05),tuple(c+v*.36)]
            extruded("Sculpted arrow head",pts,-.05,.31,blue,.040)
    elif key=="chest":
        domed("Violet treasure chest base",1.50,.96,.18,-.16,.62,purple,(0,-.28))
        domed("Rounded violet chest lid",1.54,.73,.30,-.10,.68,purple,(0,.37))
        for x in [-.54,.54]:
            domed("Gold chest strap",.20,1.55,.08,.47,.13,gold,(x,.06))
            cyl("Strap rivet",(x,-.48,.61),.055,.04,steel,.012)
        domed("Gold chest lip",1.58,.16,.06,.47,.16,gold,(0,.02))
        star_solid("Large gold chest lock",0,-.02,.62,.34,gold)
    elif key=="lives":
        pts=[]
        for i in range(96):
            t=math.tau*i/96
            pts.append((16*math.sin(t)**3/20,(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/20+.12))
        extruded("Ruby heart solid",list(reversed(pts)),-.12,.42,red,.095)

def place_icon(key,m,center=(0,.27,.44),scale=.76,tilt=(.19,-.17,-.12)):
    before=set(bpy.context.scene.objects)
    sculpt_icon(key,m)
    root=bpy.data.objects.new("Sculpted "+key,None);bpy.context.collection.objects.link(root)
    for ob in list(bpy.context.scene.objects):
        if ob not in before and ob!=root and ob.parent is None:ob.parent=root
    root.location=center;root.scale=(scale,)*3;root.rotation_euler=tilt
    return root

def reference_tile(key,pigment):
    reset();m=art_materials()
    booster=key in ("magnet","hammer","shuffle")
    w,h=(2.66,1.65) if booster else (2.06,1.95)
    if booster:
        domed("Dark card shadow",w,h,.30,-.18,.20,m["dark"])
        domed("Brass fine rim",w-.04,h-.04,.28,-.03,.23,m["gold"])
        domed("Cream ceramic booster card",w-.14,h-.14,.24,.13,.26,m["ivory"])
        place_icon(key,m,(0,.29,.38),.69,(.23,-.22,-.20))
    else:
        premium_base(key,w,h,.38,pigment)
        domed("Ivory pill label",1.85,.46,.225,.43,.19,m["ivory"],(0,-.65))
        place_icon(key,m,(0,.29,.43),.70,(.18,-.15,-.10))
    premium_studio((420,round(420*h/w)),(0,-.30,9),(0,0,.20),w*1.07,64)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/("control_"+key+".blend")))
    render("premium_tile_"+key)

def reference_panel(key):
    reset();m=art_materials()
    if key=="progress":
        w,h=5.6,1.08
        domed("Wooden progress frame",w,h,.23,-.08,.31,m["oak"])
        domed("Inset cream plaque",w-.24,h-.23,.15,.19,.15,m["paper"])
        for x in [-2.58,2.58]:
            for y in [-.36,.36]:
                cyl("Metal pin",(x,y,.25),.072,.075,m["steel"],.018)
                slab("Pin slot",(x,y,.295),(.10,.021,.012),m["ink"],.004)
    elif key=="boosters":
        w,h=4.65,1.22
        domed("Dark aubergine shadow",w,h,.34,-.13,.21,m["dark"])
        domed("Soft nickel outer edge",w-.045,h-.045,.32,.025,.16,m["steel"])
        purple=mat("Smoky plum tray",(.075,.037,.10),.04,.36,.25)
        domed("Deep plum booster tray",w-.12,h-.12,.29,.11,.20,purple)
    else:
        w,h=1.03,1.03
        cyl("Gold badge rim",(0,0,0),.49,.19,m["gold"],.08)
        cyl("Green enamel count",(0,0,.15),.425,.18,m["green"],.08)
    premium_studio((max(160,round(200*w/h)),200),(0,0,9),(0,0,.1),max(w,h)*1.045,64)
    render("premium_"+key)

def reference_icon(key):
    reset();m=art_materials();place_icon(key,m,(0,0,0),1.0,(.18,-.18,-.12))
    premium_studio((320,320),(0,-.15,8),(0,0,.1),2.03,64)
    render("hud_"+key)

