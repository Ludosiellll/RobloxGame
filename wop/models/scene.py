"""Вся крыша целиком. python3 scene.py dump — собрать мир на сервере Roblox (tools/scene.luau) и сохранить список деталей;
<bpy-python> scene.py render [вид…] — снять его в Blender теми же glb. Виды: base, yard, arena, over, inside, night, dealer, lift."""
import json,math,os,re,sys
H=os.path.dirname(os.path.abspath(__file__)); W=H+'/..'; OUT=os.environ.get('WOP_OUT','/tmp/claude-0/s/824812745451/scratchpad/blender/out'); DUMP=OUT+'/scene.json'
def bundle():
    src={'Places':'shared/Places','Props':'shared/data/Props','Factions':'shared/data/Factions','Hardware':'shared/data/Hardware','Stock':'server/Stock','Config':'shared/Config','Annex':'server/Annex','Roof':'server/Roof','World':'server/World'}
    L=['local mods,done={},{}','local function need(n) if done[n]==nil then done[n]=mods[n]() end return done[n] end','mods.Seat=function() local S={sent={}} S.at=function(i) local v=S.sent[i] return v and {sent=v} end return S end']
    for n,f in src.items():
        s=open(f'{W}/src/{f}.luau').read(); s=re.sub(r'require\("[^"]*?([A-Za-z]+)"\)',r'need("\1")',s); L.append(f'mods.{n}=function()\n{s}\nend')
    return '\n'.join(L)+'\n'+open(W+'/tools/scene.luau').read()
def dump():
    sys.path.insert(0,W+'/tools'); import cloud,time
    t=cloud.call('POST',f'universes/{cloud.U}/places/{cloud.P}/luau-execution-session-tasks',{'script':bundle(),'timeout':'150s'})
    if 'path' not in t: return print(t)
    for _ in range(100):
        s=cloud.call('GET',t['path'])
        if s.get('state') not in('QUEUED','PROCESSING',None): break
        time.sleep(2)
    l=cloud.call('GET',t['path']+'/logs?view=STRUCTURED&maxPageSize=100')
    for g in l.get('luauExecutionSessionTaskLogs',[]): [print(m.get('messageType',''),m.get('message','')[:300]) for m in g.get('structuredMessages',[])]
    r=(s.get('output') or {}).get('results')
    if not r: return print(s.get('state'),str(s.get('error'))[:800])
    d=json.loads(r[0]); json.dump(d,open(DUMP,'w')); print(s['state'],'деталей',len(d),'КБ',len(r[0])//1024)
# ---------- снимок: оси игры (x,y,z) -> Blender (x,-z,y)
VIEWS={ # откуда, куда, угол, ночь
 'over':((-10,95,150),(0,0,0),62,0),'base':((-20,5.4,31),(-20,4.4,62),70,0),'yard':((62,6,50),(-12,5,-6),70,0),'arena':((-6,4.6,24.5),(4,5,-30),72,0),
 'inside':((-14.5,6.0,53.5),(-27,3.4,64),72,0),'lift':((-73,5.6,5),(20,9,-4),70,0),'gate':((-63,6,11),(-86,5.5,-3),70,0),'night':((-30,7,40),(20,9,-30),70,1),'dealer':((57,5,33),(72,4.4,31),62,1),'vista':((20,6,40),(-60,20,-60),70,0),'tall':((16,5,-34),(66,24,-66),72,0),'towers':((30,7.5,26),(-200,78,-158),62,0),'clerk':((-56,5,-5),(-72,4,-14),60,0)}
def render(names,w=960,h=540,spp=28):
    sys.path.insert(0,H); import bpy,numpy as np; from mathutils import Matrix,Vector
    import publish_props as pp
    G=pp.GLB; bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; D=json.load(open(DUMP)); back={v:k for k,v in pp.AS.items()}; ids=pp.load()
    C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1))); Ci=C.inverted()
    lin=lambda c:tuple((x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4) for x in (int(c[i:i+2],16)/255 for i in(0,2,4)))
    fogs=[]
    def fog(nt,sh,out): # дымка: дальше — ближе к цвету неба
        n,l=nt.nodes,nt.links; cd=n.new('ShaderNodeCameraData'); m1=n.new('ShaderNodeMath'); m1.operation='MULTIPLY'; m1.inputs[1].default_value=-1/900; l.new(cd.outputs['View Distance'],m1.inputs[0]); m2=n.new('ShaderNodeMath'); m2.operation='EXPONENT'; l.new(m1.outputs[0],m2.inputs[0]); m3=n.new('ShaderNodeMath'); m3.operation='SUBTRACT'; m3.inputs[0].default_value=1; l.new(m2.outputs[0],m3.inputs[1])
        e=n.new('ShaderNodeEmission'); fogs.append(e); mx=n.new('ShaderNodeMixShader'); l.new(m3.outputs[0],mx.inputs[0]); l.new(sh,mx.inputs[1]); l.new(e.outputs[0],mx.inputs[2]); l.new(mx.outputs[0],out.inputs[0])
    mats={}
    def flat(col,mat,tr,refl):
        k=(col,mat,tr,refl)
        if k in mats: return mats[k]
        m=bpy.data.materials.new('f'); m.use_nodes=True; nt=m.node_tree; n,l=nt.nodes,nt.links; b=n['Principled BSDF']; out=[x for x in n if x.type=='OUTPUT_MATERIAL'][0]; c=lin(col)
        if mat=='Neon': e=n.new('ShaderNodeEmission'); e.inputs[0].default_value=c+(1,); e.inputs[1].default_value=3; fog(nt,e.outputs[0],out)
        else:
            b.inputs['Base Color'].default_value=c+(1,); b.inputs['Roughness'].default_value={'SmoothPlastic':.35,'Glass':.1,'DiamondPlate':.4}.get(mat,.85)
            if refl: b.inputs['Roughness'].default_value=.06
            if mat in('Concrete','Asphalt','WoodPlanks','Brick'):
                t=n.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value={'Concrete':.35,'Asphalt':1.4,'WoodPlanks':.7,'Brick':.6}[mat]; t.inputs['Detail'].default_value=8; g=n.new('ShaderNodeNewGeometry'); l.new(g.outputs['Position'],t.inputs[0]); r=n.new('ShaderNodeMapRange'); r.inputs[3].default_value=.62; r.inputs[4].default_value=1.3; l.new(t.outputs[0],r.inputs[0]); q=n.new('ShaderNodeMix'); q.data_type='RGBA'; q.blend_type='MULTIPLY'; q.inputs[0].default_value=1; q.inputs[6].default_value=c+(1,); l.new(r.outputs[0],q.inputs[7]); l.new(q.outputs[2],b.inputs['Base Color'])
            if tr: b.inputs['Alpha'].default_value=1-tr
            fog(nt,b.outputs[0],out)
        mats[k]=m; return m
    lib={}
    def prop(name):
        if name in lib: return lib[name]
        before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{G}/{back.get(name,name)}.glb'); got={}
        for o in set(bpy.data.objects)-before:
            if o.type=='MESH':
                me=o.data; pn=o.name.split('.')[0]; me.transform(o.matrix_world); v=np.empty(len(me.vertices)*3,dtype='f4'); me.vertices.foreach_get('co',v); v=v.reshape(-1,3); lo,hi=v.min(0),v.max(0); c=(lo+hi)/2; me.transform(Matrix.Translation(Vector([-float(x) for x in c]))); s=hi-lo; m=me.materials[0]; nt=m.node_tree; b=nt.nodes.get('Principled BSDF'); out=[x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'][0]
                if pn.endswith('glow'): e=nt.nodes.new('ShaderNodeEmission'); src=b.inputs['Base Color']; (nt.links.new(src.links[0].from_socket,e.inputs[0]) if src.links else None); e.inputs[1].default_value=2.6; fog(nt,e.outputs[0],out)
                else:
                    if pn.endswith('glass'): b.inputs['Alpha'].default_value=.4; b.inputs['Roughness'].default_value=.08
                    fog(nt,b.outputs[0],out)
                got[pn]=(me,(float(s[0]),float(s[2]),float(s[1])))
            bpy.data.objects.remove(o)
        lib[name]=got; return got
    cube={}
    def prim(shape):
        if shape not in cube:
            if shape=='Cylinder': bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=.5,depth=1,rotation=(0,math.pi/2,0)); bpy.ops.object.transform_apply(rotation=True)
            else: bpy.ops.mesh.primitive_cube_add(size=1)
            o=bpy.context.object; cube[shape]=o.data; bpy.data.objects.remove(o)
        return cube[shape]
    FL=Matrix.Rotation(math.pi,4,'Y'); lights=[]; miss=set()
    for d in D:
        nm,pr,sh,cf,sz,col,mat,tr,refl=d[:9]; M=Matrix(((cf[3],cf[4],cf[5],cf[0]),(cf[6],cf[7],cf[8],cf[1]),(cf[9],cf[10],cf[11],cf[2]),(0,0,0,1)))
        if tr<1:
            if pr:
                q=prop(pr.replace('_open','')).get(nm)
                if not q: miss.add((pr,nm)); continue
                me,os_=q; o=bpy.data.objects.new(nm,me); o.matrix_world=C@M@FL@Matrix.Diagonal([sz[i]/max(os_[i],1e-3) for i in range(3)]+[1])@Ci
            else:
                me=prim(sh).copy(); me.materials.clear(); me.materials.append(flat(col,mat,tr,refl)); o=bpy.data.objects.new(nm,me); o.matrix_world=C@M@Matrix.Diagonal(sz+[1])@Ci
            sc.collection.objects.link(o)
        if len(d)>9 and d[9]: lights.append((d[9],M))
        if len(d)>10 and d[10]:
            cu=bpy.data.curves.new('t','FONT'); cu.body=d[10][0] or ' '; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.size=min(sz[1]*.62,sz[0]*1.45/max(1,len(cu.body))); cu.materials.append(flat(d[10][1],'Neon',0,0)); o=bpy.data.objects.new('t',cu); o.matrix_world=C@M@Matrix.Translation((0,0,-.06-sz[2]/2))@Matrix.Rotation(math.pi,4,'Y'); sc.collection.objects.link(o)
    if miss: print('нет частей',sorted(miss)[:12])
    sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.max_bounces=4; sc.cycles.diffuse_bounces=2; sc.cycles.transparent_max_bounces=8; sc.render.resolution_x,sc.render.resolution_y=w,h; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.render.use_persistent_data=True; sc.cycles.use_light_tree=True
    wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; nt=wd.node_tree; bg=nt.nodes['Background']; tc=nt.nodes.new('ShaderNodeTexCoord'); sx=nt.nodes.new('ShaderNodeSeparateXYZ'); rp=nt.nodes.new('ShaderNodeValToRGB'); mr=nt.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value=-.15; mr.inputs[2].default_value=1; nt.links.new(tc.outputs['Generated'],sx.inputs[0]); nt.links.new(sx.outputs[2],mr.inputs[0]); nt.links.new(mr.outputs[0],rp.inputs[0]); nt.links.new(rp.outputs[0],bg.inputs[0]); e=rp.color_ramp.elements
    e[0].position=.1; e.new(.2); e.new(.36); e[-1].position=.8
    sun=bpy.data.lights.new('sun','SUN'); so=bpy.data.objects.new('sun',sun); sc.collection.objects.link(so); sun.angle=.03; ls=[]
    for (k,c,b,r,a),M in lights:
        L=bpy.data.lights.new('l','SPOT' if k=='SpotLight' else 'POINT'); L.color=lin(c); L.energy=b*r*r*(.44 if k=='SpotLight' else .55); L.shadow_soft_size=.6
        if k=='SpotLight': L.spot_size=math.radians(a); L.spot_blend=.6
        o=bpy.data.objects.new('l',L); o.matrix_world=C@M; o.scale=(1,1,1); sc.collection.objects.link(o); ls.append((L,L.energy))
    cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co; cam.clip_end=3000
    P=lambda p:Vector((p[0],-p[2],p[1]))
    for n in names:
        a,b,fov,night=VIEWS[n]; co.location=P(a); co.rotation_euler=(P(b)-P(a)).to_track_quat('-Z','Y').to_euler(); cam.angle=math.radians(fov)
        cs=[('#121833',.1),('#1c2750',.2),('#0f1734',.36),('#060a1c',.8)] if night else [('#6a4a52',.1),('#e08a5c',.2),('#8a6f98',.36),('#2c4a86',.8)]
        for i,(c,p) in enumerate(cs): e[i].color=lin(c[1:])+(1,); e[i].position=p
        bg.inputs[1].default_value=1.5 if night else .9; fc=lin('2a3462' if night else 'a5747c')
        for q in fogs: q.inputs[0].default_value=fc+(1,); q.inputs[1].default_value=.35 if night else .75
        sun.energy=.35 if night else 2.2; sun.color=lin('9db4ff' if night else 'ffb27a'); so.rotation_euler=(math.radians(74),0,math.radians(-62)) if not night else (math.radians(40),0,math.radians(30))
        for L,en in ls: L.energy=en*(1.25 if night else .9)
        sc.view_settings.exposure=.9 if night else .6; sc.render.filepath=f'{OUT}/world_{n}.png'; bpy.ops.render.render(write_still=True); print('кадр',n,flush=True)
if __name__=='__main__':
    if sys.argv[1:2]==['dump']: dump()
    elif sys.argv[1:2]==['render']: render(sys.argv[2:] or list(VIEWS))
