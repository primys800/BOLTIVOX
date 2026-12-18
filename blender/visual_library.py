"""Shared premium art direction. Color values are authored in linear RGB."""
def cinematic_studio(res,eye,at,scale,samples=64):
    studio(res,eye,at,scale)
    scene=bpy.context.scene
    scene.cycles.samples=max(64,samples)
    scene.cycles.use_denoising=True
    scene.cycles.adaptive_threshold=.025
    scene.cycles.max_bounces=8
    scene.cycles.glossy_bounces=4
    scene.view_settings.view_transform="AgX"
    try:scene.view_settings.look="AgX - Medium High Contrast"
    except (TypeError,ValueError):pass
    scene.view_settings.exposure=-.20
    scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.16,.19,.26,1)
    scene.world.node_tree.nodes["Background"].inputs[1].default_value=.14
    for ob in list(scene.objects):
        if ob.type=="LIGHT":bpy.data.objects.remove(ob,do_unlink=True)
    def strip(name,loc,power,color,width,height):
        light(name,loc,power,color,width,at)
        ob=bpy.context.object
        ob.data.shape="RECTANGLE";ob.data.size=width;ob.data.size_y=height
    strip("Warm rectangular key",(-3,-3.5,6),360,(1,.90,.79),3.6,2.0)
    strip("Long softbox edge",(4,1,5),440,(.82,.92,1),.8,3.5)
    strip("Gold rim",(-.4,4,3.8),370,(1,.64,.27),2.4,.85)
    strip("Small reflected highlight",(0,-5,5),75,(1,1,1),3.5,2.5)
    # All meshes retain native physical geometry; no highlights baked in source images.

def curved_leaf(name,center,length,width,angle,material):
    verts=[]
    for i in range(13):
        v=i/12
        extent=max(.002,width*math.sin(math.pi*v)**.85)
        for j in range(5):
            u=j/2-1
            verts.append((extent*u,-.035*math.sin(math.pi*v)*u*u,length*(v-.5)))
    faces=[]
    for i in range(12):
        for j in range(4):
            n=i*5+j;faces.append((n,n+1,n+6,n+5))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    ob=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(ob)
    ob.location=center;ob.rotation_euler.y=angle;finish(ob,name,material)
    solid=ob.modifiers.new("Leaf thickness","SOLIDIFY");solid.thickness=.008
    for poly in mesh.polygons:poly.use_smooth=True
    return ob
