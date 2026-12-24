from props import *
import kit, sys, time, json
def bake(name,build,size=1024,seg=1,out='glb',ao=True,minbev=.003,scale=3.4,center=True):
    """Собрать предмет, слить в одну сетку, запечь цвет, шероховатость, металл и сохранить glb."""
    reset(); root=empty(); build(root); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.device='CPU'; world('#ffffff',1)
    for o in list(sc.objects):
        if o.type=='LIGHT': bpy.data.objects.remove(o)
        for m in getattr(o,'modifiers',[]) or []:
            if m.type=='BEVEL':
                m.segments=min(m.segments,seg)
                if m.width<minbev: o.modifiers.remove(m); break
        if o.type=='CURVE': o.data.bevel_resolution=1; o.data.resolution_u=5
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); parts=[]
    for o in list(sc.objects):
        if o.type in('MESH','CURVE'):
            me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); 
            if not me.materials: me.materials.append(o.active_material)
            n=bpy.data.objects.new('x',me); n.matrix_world=o.matrix_world.copy(); parts.append(n)
    for o in list(sc.objects): bpy.data.objects.remove(o)
    for n in parts: sc.collection.objects.link(n); n.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    for n in parts:
        while n.data.uv_layers: 
            if n.data.uv_layers[0].name=='keep': break
            n.data.uv_layers[0].name='keep'
    bpy.ops.object.join(); o=bpy.context.object; o.name=name; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    me=o.data; 
    if 'keep' not in me.uv_layers: me.uv_layers.new(name='keep')
    uv=me.uv_layers.new(name='bake'); me.uv_layers.active=uv; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.0015,area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    me.uv_layers['keep'].active_render=True
    ims={}
    def go(kind,cs):
        im=bpy.data.images.new(kind,size,size); im.colorspace_settings.name=cs; ims[kind]=im
        for s in o.material_slots:
            nt=s.material.node_tree; b=nt.nodes['Principled BSDF']; outn=[x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'][0]
            t=nt.nodes.get('BK') or nt.nodes.new('ShaderNodeTexImage'); t.name='BK'; t.image=im; nt.nodes.active=t
            for x in nt.nodes: x.select=(x==t)
            for x in nt.nodes:
                if x.type=='TEX_IMAGE' and x!=t and not x.inputs[0].links: u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='keep'; nt.links.new(u.outputs[0],x.inputs[0])
            e=nt.nodes.get('EM') or nt.nodes.new('ShaderNodeEmission'); e.name='EM'; inp=b.inputs[{'col':'Base Color','rough':'Roughness','metal':'Metallic'}[kind]]; src=inp
            if kind=='col' and b.inputs['Emission Strength'].default_value>0: src=b.inputs['Emission Color']
            for l in list(e.inputs[0].links): nt.links.remove(l)
            if src.links:
                nt.links.new(src.links[0].from_socket,e.inputs[0])
            else: v=src.default_value; e.inputs[0].default_value=tuple(v) if hasattr(v,'__len__') else (v,v,v,1)
            nt.links.new(e.outputs[0],outn.inputs[0])
        bpy.ops.object.bake(type='EMIT',margin=4,use_clear=True)
    go('col','sRGB'); go('rough','Non-Color'); go('metal','Non-Color')
    import numpy as np
    A={k:np.array(v.pixels[:]).reshape(size,size,4) for k,v in ims.items()}
    if ao:
        im=bpy.data.images.new('ao',size,size); im.colorspace_settings.name='Non-Color'
        for s in o.material_slots:
            nt=s.material.node_tree; nt.nodes['BK'].image=im; b=nt.nodes['Principled BSDF']; outn=[x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'][0]; nt.links.new(b.outputs[0],outn.inputs[0])
        sc.cycles.samples=24; bpy.ops.object.bake(type='AO',margin=4,use_clear=True); a=np.array(im.pixels[:]).reshape(size,size,4)[:,:,:3]; A['col'][:,:,:3]*=.38+.62*a
    A['col'][:,:,3]=1
    from PIL import Image
    d=f'{HERE}/{out}'; os.makedirs(d,exist_ok=True); f=lambda x:Image.fromarray((np.clip(x[::-1],0,1)*255).astype('uint8'))
    f(A['col'][:,:,:3]).save(f'{d}/{name}_col.png'); mr=np.zeros((size,size,3)); mr[:,:,0]=1; mr[:,:,1]=A['rough'][:,:,0]; mr[:,:,2]=A['metal'][:,:,0]; f(mr).save(f'{d}/{name}_mr.png')
    m,n,l,b=newmat(name); t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{d}/{name}_col.png'); l.new(t.outputs[0],b.inputs['Base Color']); t2=n.new('ShaderNodeTexImage'); t2.image=bpy.data.images.load(f'{d}/{name}_mr.png'); t2.image.colorspace_settings.name='Non-Color'; sp=n.new('ShaderNodeSeparateColor'); l.new(t2.outputs[0],sp.inputs[0]); l.new(sp.outputs[1],b.inputs['Roughness']); l.new(sp.outputs[2],b.inputs['Metallic'])
    me.transform(Matrix.Scale(scale,4)); me.materials.clear(); me.materials.append(m); me.uv_layers.remove(me.uv_layers['keep']); me.polygons.foreach_set('material_index',[0]*len(me.polygons))
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.export_scene.gltf(filepath=f'{d}/{name}.glb',use_selection=True,export_format='GLB',export_yup=True,export_image_format='AUTO')
    bb=[Vector(c) for c in o.bound_box]; info=dict(name=name,tris=len(me.polygons),min=list(bb[0]),max=list(bb[6]),kb=os.path.getsize(f'{d}/{name}.glb')//1024); print('MODEL',json.dumps(info)); return info
if __name__=='__main__':
    t=time.time(); bake('tower',lambda g:tower(g,(0,0,0))); print(round(time.time()-t,1),'s')
