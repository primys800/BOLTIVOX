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
hero();play();coin()
(OUT/"manifest.json").write_text(json.dumps({"assets":["home_hero.blend","home_hero.glb","home_hero.png","home_play_blank.png","home_coin.png"],"source":"build_home.py","scope":"home only","approval":"pending visual review"},indent=2))
