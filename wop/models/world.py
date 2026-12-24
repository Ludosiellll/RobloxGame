"""Предметы мира: сборка, запекание, снимки. Сами предметы — world_hw, world_base, world_yard, world_npc.
Запуск: $P world.py bake имя… | bake все | view имя…  (кадры в OUT)"""
from props import *
import kit, sys, time, json
import numpy as np
OUT=os.environ.get('WOP_OUT','/tmp/claude-0/s/824812745451/scratchpad/blender/out')
GLB=os.environ.get('WOP_GLB','/tmp/claude-0/s/824812745451/scratchpad/blender/glb')
S=3.6 # стадов в метре
MODELS={} # имя -> (строитель, сторона картинки, настройки)
def model(size=512,**kw):
    def d(f): MODELS[f.__name__]=(f,size,kw); return f
    return d
def part(name,loc=(0,0,0),par=None,rot=(0,0,0)):
    """Подвижная часть: всё, что внутри, станет отдельной сеткой, loc — её сустав."""
    g=empty(loc,rot,par); g['part']=name; return g
def screen(name,w,h,loc,rot=(0,0,0),par=None):
    """Место под плоский экран (в метрах): игра ставит туда деталь с SurfaceGui. Лицом -Y."""
    g=empty(loc,rot,par); g['screen']=json.dumps([name,w,h]); return g
def light(name,loc,par=None):
    g=empty(loc,(0,0,0),par); g['light']=name; return g
def up_to(o,key):
    while o:
        if key in o: return o
        o=o.parent
def glass(col,a=.35):
    """Стекло: отдельная сетка без картинки, прозрачность ставит игра."""
    m=M(col,.05,0,0,alpha=a); m['glass']=1; return m
def glowcol(m):
    if not m or not m.use_nodes: return None
    if m.get('glass'): return ('glass',)+tuple(m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value)[:3]
    b=m.node_tree.nodes.get('Principled BSDF')
    if not b or b.inputs['Emission Strength'].default_value<=0 or b.inputs['Emission Color'].links: return None
    return ('glow',)+tuple(b.inputs['Emission Color'].default_value)[:3]
def gather(seg=1,minbev=.004,curve=1):
    sc=bpy.context.scene
    for o in list(sc.objects):
        if o.type in('LIGHT','CAMERA'): bpy.data.objects.remove(o); continue
        for m in list(getattr(o,'modifiers',[]) or []):
            if m.type=='BEVEL':
                m.segments=min(m.segments,seg)
                if m.width<minbev: o.modifiers.remove(m)
        if o.type=='CURVE': o.data.bevel_resolution=min(curve,o.data.bevel_resolution); o.data.resolution_u=min(5,o.data.resolution_u)
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); out=[]; joints={}; screens=[]; lights={}
    for o in sc.objects:
        if 'part' in o: joints[o['part']]=o.matrix_world.translation.copy()
        if 'light' in o: lights[o['light']]=o.matrix_world.translation.copy()
        if 'screen' in o:
            n,w,h=json.loads(o['screen']); m=o.matrix_world; q=up_to(o,'part'); screens.append((n,w,h,m.translation.copy(),(m.to_3x3()@Vector((0,-1,0))).normalized(),(m.to_3x3()@Vector((0,0,1))).normalized(),q['part'] if q else 'main'))
    for o in list(sc.objects):
        if o.type not in('MESH','CURVE'): continue
        q=up_to(o,'part'); pn=q['part'] if q else 'main'
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); mat=o.active_material
        if not me.materials: me.materials.append(mat)
        me.transform(o.matrix_world)
        if o.matrix_world.determinant()<0: me.flip_normals()
        out.append((pn,glowcol(mat),me))
    for o in list(sc.objects): bpy.data.objects.remove(o)
    return out,joints,screens,lights
def link(me,name='x'):
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def join(objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    if len(objs)>1: bpy.ops.object.join()
    return bpy.context.view_layer.objects.active
def bake(name):
    build,size,kw=MODELS[name]; scale=kw.get('scale',S); t0=time.time(); reset(); R.seed(7); root=empty(); build(root); sc=bpy.context.scene
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=6; world('#ffffff',1); sc.world.light_settings.distance=kw.get('ao',.6)
    parts,joints,screens,lights=gather(kw.get('seg',1),kw.get('minbev',.004),kw.get('curve',1)); names=[]; objs=[]; glows={}
    for pn,gc,me in parts:
        if gc is not None: glows.setdefault((pn,gc[0]),[]).append((gc[1:],me)); continue
        if pn not in names: names.append(pn)
        while me.uv_layers and me.uv_layers[0].name!='keep': me.uv_layers[0].name='keep'
        a=me.attributes.new('pid','INT','FACE'); a.data.foreach_set('value',[names.index(pn)]*len(me.polygons)); objs.append(link(me))
    final=[]
    if objs:
        o=join(objs); me=o.data
        if 'keep' not in me.uv_layers: me.uv_layers.new(name='keep')
        uv=me.uv_layers.new(name='bake'); me.uv_layers.active=uv; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.0015 if size>512 else .002,area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
        me.uv_layers['keep'].active_render=True; ims={}
        def go(kind,cs):
            im=bpy.data.images.new(kind,size,size); im.colorspace_settings.name=cs; ims[kind]=im
            for s in o.material_slots:
                nt=s.material.node_tree; b=nt.nodes['Principled BSDF']; outn=[x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'][0]
                t=nt.nodes.get('BK') or nt.nodes.new('ShaderNodeTexImage'); t.name='BK'; t.image=im; nt.nodes.active=t
                for x in nt.nodes: x.select=(x==t)
                for x in nt.nodes:
                    if x.type=='TEX_IMAGE' and x!=t and not x.inputs[0].links: u=nt.nodes.new('ShaderNodeUVMap'); u.uv_map='keep'; nt.links.new(u.outputs[0],x.inputs[0])
                if kind=='ao': nt.links.new(b.outputs[0],outn.inputs[0]); continue
                e=nt.nodes.get('EM') or nt.nodes.new('ShaderNodeEmission'); e.name='EM'; inp=b.inputs[{'col':'Base Color','rough':'Roughness','metal':'Metallic'}[kind]]
                src=b.inputs['Emission Color'] if kind=='col' and b.inputs['Emission Strength'].default_value>0 else inp
                for l in list(e.inputs[0].links): nt.links.remove(l)
                if src.links: nt.links.new(src.links[0].from_socket,e.inputs[0])
                else: v=src.default_value; e.inputs[0].default_value=tuple(v) if hasattr(v,'__len__') else (v,v,v,1)
                nt.links.new(e.outputs[0],outn.inputs[0])
            if kind=='ao': sc.cycles.samples=kw.get('aos',20)
            bpy.ops.object.bake(type='AO' if kind=='ao' else 'EMIT',margin=4,use_clear=True); return np.array(im.pixels[:],dtype='f4').reshape(size,size,4)
        A={k:go(k,'sRGB' if k=='col' else 'Non-Color') for k in('col','rough','metal','ao')}
        A['col'][:,:,:3]*=.34+.66*A['ao'][:,:,:3]
        from PIL import Image
        os.makedirs(GLB,exist_ok=True); f=lambda x:Image.fromarray((np.clip(x[::-1],0,1)*255).astype('uint8'))
        f(A['col'][:,:,:3]).save(f'{GLB}/{name}_col.png'); mr=np.zeros((size,size,3)); mr[:,:,0]=1; mr[:,:,1]=A['rough'][:,:,0]; mr[:,:,2]=A['metal'][:,:,0]; f(mr).save(f'{GLB}/{name}_mr.png')
        m,n,l,b=newmat(name); t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f'{GLB}/{name}_col.png'); l.new(t.outputs[0],b.inputs['Base Color']); t2=n.new('ShaderNodeTexImage'); t2.image=bpy.data.images.load(f'{GLB}/{name}_mr.png'); t2.image.colorspace_settings.name='Non-Color'; sp=n.new('ShaderNodeSeparateColor'); l.new(t2.outputs[0],sp.inputs[0]); l.new(sp.outputs[1],b.inputs['Roughness']); l.new(sp.outputs[2],b.inputs['Metallic'])
        pid=np.zeros(len(me.polygons),dtype='i4'); me.attributes['pid'].data.foreach_get('value',pid); me.materials.clear(); me.materials.append(m); me.uv_layers.remove(me.uv_layers['keep']); me.polygons.foreach_set('material_index',[0]*len(me.polygons)); me.attributes.remove(me.attributes['pid'])
        for i,pn in enumerate(names):
            bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[k] for k in range(len(pid)) if pid[k]!=i],context='FACES'); bmesh.ops.triangulate(bm,faces=bm.faces); q=bpy.data.meshes.new(pn); bm.to_mesh(q); bm.free(); q.materials.clear(); q.materials.append(m); final.append((pn,pn,q))
        bpy.data.objects.remove(o)
    for (pn,kind),l_ in glows.items():
        gn=kind if pn=='main' else f'{pn}_{kind}'; os_=[]
        for gc,me in l_:
            while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
            mx=max(max(gc),1e-4); c=tuple(x/mx if mx>1 else x for x in gc)+(1,); at=me.color_attributes.new('Col','BYTE_COLOR','CORNER'); at.data.foreach_set('color',c*len(at.data)); me.materials.clear(); os_.append(link(me))
        o=join(os_); q=o.data; bm=bmesh.new(); bm.from_mesh(q); bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(q); bm.free(); q.materials.clear(); m,n,l,b=newmat(gn); v=n.new('ShaderNodeVertexColor'); v.layer_name='Col'; l.new(v.outputs[0],b.inputs['Base Color']); q.materials.append(m); final.append((gn,pn,q)); bpy.data.objects.remove(o)
    for o in list(sc.objects): bpy.data.objects.remove(o)
    g3=lambda v:[round(v[0]*scale,3),round(v[2]*scale,3),round(-v[1]*scale,3)] # оси игры
    info=dict(name=name,parts={},screens={},lights={k:g3(v) for k,v in lights.items()}); allv=[]
    for gn,pn,q in final:
        j=joints.get(pn,Vector((0,0,0))); q.transform(Matrix.Scale(scale,4)); vs=np.empty(len(q.vertices)*3,dtype='f4'); q.vertices.foreach_get('co',vs); vs=vs.reshape(-1,3); allv.append(vs); lo,hi=vs.min(0),vs.max(0)
        c=(lo+hi)/2; info['parts'][gn]=dict(size=[round(float(x),3) for x in (hi[0]-lo[0],hi[2]-lo[2],hi[1]-lo[1])],at=[round(float(x),3) for x in (c[0],c[2],-c[1])],joint=g3(j),tris=len(q.polygons),of=pn)
        o=link(q,gn); q.name=gn
    v=np.concatenate(allv); lo,hi=v.min(0),v.max(0); info['size']=[round(float(x),3) for x in (hi[0]-lo[0],hi[2]-lo[2],hi[1]-lo[1])]; info['at']=[round(float(x),3) for x in ((hi[0]+lo[0])/2,(hi[2]+lo[2])/2,-(hi[1]+lo[1])/2)]; info['tris']=sum(p['tris'] for p in info['parts'].values())
    for n_,w,h,p,f_,u,of in screens: info['screens'][n_]=dict(at=g3(p),look=[round(f_[0],4),round(f_[2],4),round(-f_[1],4)],up=[round(u[0],4),round(u[2],4),round(-u[1],4)],w=round(w*scale,3),h=round(h*scale,3),of=of)
    bpy.ops.export_scene.gltf(filepath=f'{GLB}/{name}.glb',export_format='GLB',export_yup=True,export_image_format='AUTO',export_vertex_color='MATERIAL')
    info['kb']=os.path.getsize(f'{GLB}/{name}.glb')//1024; json.dump(info,open(f'{GLB}/{name}.json','w')); print('MODEL',name,info['tris'],info['size'],info['kb'],'kb',round(time.time()-t0,1),'s',flush=True); return info
def lamps(cx=0,cy=0,k=1,z=1):
    area((cx-2.2*k,cy-2.6*k,2.8*k),(cx,cy,z),1.6*k,95*k*k,'#ffd9a8'); area((cx+2.6*k,cy-1.6*k,1.7*k),(cx,cy,z),1.4*k,45*k*k,'#8fb0ff'); area((cx+.6*k,cy+2.4*k,2.8*k),(cx,cy,z),1.4*k,60*k*k,'#ffb070')
def view(names,cols=4,gap=2.0,path='view',w=1100,h=620,spp=20,cell=None,at=None,frm=None,lens=35):
    """Кадр с исходными предметами (до запекания) в ряд: быстро проверить форму."""
    reset(); R.seed(7); k=S/S
    for i,n in enumerate(names):
        f,_,kw=MODELS[n]; g=empty((( i%cols-(min(cols,len(names))-1)/2)*gap,(i//cols)*gap,0)); s=kw.get('scale',S)/S; f(g)
    rows=(len(names)-1)//cols+1; box(60,60,.1,M('#4a453f',.7,0,.12,2),(0,0,-.05),bev=0); W_=gap*min(cols,len(names)); lamps(0,(rows-1)*gap/2,max(1,W_/3.2)); world('#26324a',.7)
    asp=w/h; hh=max(W_/asp*.62,1.25+(rows-1)*gap*.5); a=at or (0,(rows-1)*gap/2,hh*.55 if rows==1 else .5); dist=(W_*.5+.25)/(18/lens)+.9; dist=max(dist,(hh*1.15)/(18/lens)*asp*.55)
    c=frm or (W_*.1,a[1]-dist-(rows-1)*gap*.5,a[2]+dist*(.2 if rows==1 else .55)); cam(c,a,lens); render(f'{OUT}/{path}.png',w,h,spp,1.0)
def load_all():
    for m in('world_hw','world_decor','world_base','world_yard','world_npc'):
        if os.path.exists(f'{HERE}/{m}.py'): __import__(m)
if __name__=='__main__':
    sys.modules['world']=sys.modules['__main__']; load_all(); cmd,*a=sys.argv[1:]
    if cmd=='bake':
        for n in (MODELS if a==['all'] else a):
            if a==['all'] and os.path.exists(f'{GLB}/{n}.json'): continue
            try: bake(n)
            except Exception as e: import traceback; print('FAIL',n,e); traceback.print_exc()
    elif cmd=='list': print(len(MODELS),*MODELS)
    elif cmd=='view':
        kw=dict(x.split('=') for x in a if '=' in x); ns=[x for x in a if '=' not in x]
        view(ns,int(kw.get('cols',4)),float(kw.get('gap',2)),kw.get('path','view'),spp=int(kw.get('spp',16)),lens=float(kw.get('lens',35)))
