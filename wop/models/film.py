"""Плёнка боя в Blender: $P film.py плёнка.json выход from to шаг ширина проб [ui|bare] [video]
Плёнку пишет tools/film.luau, бойцы — сетки kit/, мир — запечённые модели из папки GLB. ui кладёт сверху экран игры (tools/film.mjs)."""
import json,subprocess
from figure import *
from PIL import Image,ImageEnhance,ImageChops
GL=os.environ.get('GLB',''); WORLD={}
def unit(me): # сетка → куб со стороной 1 вокруг нуля
    c=np.array([v.co for v in me.vertices]); lo,hi=c.min(0),c.max(0); me.transform(Matrix.Diagonal((*[1/max(x,1e-4) for x in hi-lo],1))@Matrix.Translation(-Vector((lo+hi)/2))); return me
def white(me):
    a=me.color_attributes.new('Color','BYTE_COLOR','CORNER'); [setattr(d,'color_srgb',(1,1,1,1)) for d in a.data]; return me
def shape(k):
    key='#'+k
    if key in LOAD: return LOAD[key]
    if k=='Ball': o=ball(.5,None,n=24)
    elif k=='Cylinder': o=cyl(.5,1,None,bev=.02,n=28); o.data.transform(Matrix.Rotation(math.pi/2,4,'Y'))
    elif k=='Ring':
        bpy.ops.mesh.primitive_torus_add(major_radius=.46,minor_radius=.035,major_segments=64); o=bpy.context.object; o.data.transform(Matrix.Rotation(math.pi/2,4,'X')); [setattr(p,'use_smooth',True) for p in o.data.polygons]
    elif k=='Wedge':
        v=[(-.5,-.5,-.5),(.5,-.5,-.5),(-.5,-.5,.5),(.5,-.5,.5),(-.5,.5,.5),(.5,.5,.5)]; me=bpy.data.meshes.new('w'); me.from_pydata([(x,-z,y) for x,y,z in v],[],[(0,1,3,2),(2,3,5,4),(0,4,5,1),(0,2,4),(1,5,3)]); o=bpy.data.objects.new('w',me)
    else: o=box(1,1,1,None,bev=.02)
    LOAD[key]=white(o.data); bpy.data.objects.remove(o); return LOAD[key]
def glb(ref):
    f,part=ref.split('/')
    if f not in WORLD:
        WORLD[f]={}; p=f'{GL}/{f}.glb'
        if os.path.exists(p):
            b=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p)
            for o in [o for o in bpy.data.objects if o not in b]:
                if o.type=='MESH': WORLD[f][o.name.split('.')[0]]=unit(o.data)
                bpy.data.objects.remove(o)
    w=WORLD[f]; return w.get(part) or next(iter(w.values()),None)
def place(q): x=q['c']; s=q['s']; return C@Matrix(((x[3],x[4],x[5],x[0]),(x[6],x[7],x[8],x[1]),(x[9],x[10],x[11],x[2]),(0,0,0,1)))@C.inverted()@Matrix.Diagonal((s[0],s[2],s[1],1))
def look(q):
    if q.get('glb'):
        me=glb(q['glb'])
        if me: return me,None
    m=q.get('mesh') or ''
    me=mesh(m[4:],'mesh') if m.startswith('kit:') else shape(q['k'])
    return me,mat(dict(c=q['rgb'],mat=q['m'],refl=round(q.get('r') or 0,1),trans=round(1-q['a'],1)))
POOL={}
def frame(f):
    used={}
    for q in f['parts']:
        me,m=look(q); key=(me.name,m.name if m else ''); n=used.get(key,0); used[key]=n+1; row=POOL.setdefault(key,[])
        if n>=len(row):
            d=me
            if m: d=me.copy(); d.materials.clear(); d.materials.append(m)
            o=bpy.data.objects.new('d',d if not row else row[0].data); bpy.context.scene.collection.objects.link(o); row.append(o)
        o=row[n]; o.matrix_world=place(q); o.hide_render=False; o.hide_viewport=False
    for key,row in POOL.items():
        for o in row[used.get(key,0):]: o.hide_render=True; o.hide_viewport=True
    for o in [o for o in bpy.data.objects if o.name.startswith('trail')]: bpy.data.objects.remove(o)
    for t in f['strips'] or []:
        v=[];fc=[]; P=t['points']
        for p in P: v+=[C@Vector(p['a']),C@Vector(p['b'])]
        for i in range(len(P)-1): fc.append((2*i,2*i+1,2*i+3,2*i+2))
        me=bpy.data.meshes.new('trail'); me.from_pydata(v,[],fc); a=me.color_attributes.new('Color','FLOAT_COLOR','POINT')
        for i in range(len(v)): a.data[i].color=(1,1,1,(i//2)/len(P))
        m,n,l,b=newmat('trail'); e=n.new('ShaderNodeEmission'); e.inputs[0].default_value=(*[x**2.2 for x in t['rgb']],1); e.inputs[1].default_value=1.6; tr=n.new('ShaderNodeBsdfTransparent'); mx=n.new('ShaderNodeMixShader'); at=n.new('ShaderNodeVertexColor'); at.layer_name='Color'; mu=n.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=.8; l.new(at.outputs[1],mu.inputs[0]); l.new(mu.outputs[0],mx.inputs[0]); l.new(tr.outputs[0],mx.inputs[1]); l.new(e.outputs[0],mx.inputs[2]); l.new(mx.outputs[0],n['Material Output'].inputs[0])
        me.materials.append(m); o=bpy.data.objects.new('trail',me); bpy.context.scene.collection.objects.link(o)
    for i in range(6): # лампы сцены
        n=f'lamp{i}'; o=bpy.data.objects.get(n); L=(f.get('lamps') or [])
        if not o: o=bpy.data.objects.new(n,bpy.data.lights.new(n,'POINT')); bpy.context.scene.collection.objects.link(o); o.data.shadow_soft_size=.8
        o.hide_render=i>=len(L)
        if i<len(L): q=L[i]; o.location=C@Vector(q['p']); o.data.color=q['rgb']; o.data.energy=q['k']*q['r']*28
    x=f['cam']; cam_.matrix_world=C@Matrix(((x[3],x[4],x[5],x[0]),(x[6],x[7],x[8],x[1]),(x[9],x[10],x[11],x[2]),(0,0,0,1))); cam_.data.angle=math.radians(f['fov'])
    k=[Vector(q['c'][:3]) for q in f['parts'] if (q.get('mesh') or '').startswith('kit:')]; e=Vector(x[:3])
    cam_.data.dof.focus_distance=(sum(k,Vector())/len(k)-e).length if k else 25
def seen(f): # надписи на деталях: какие не закрыты бойцами
    dg=bpy.context.evaluated_depsgraph_get(); eye=C@Vector(f['cam'][:3])
    for q in f['faces'] or []:
        p=C@Vector(q['c'][:3]); d=p-eye; hit,at,*_=bpy.context.scene.ray_cast(dg,eye,d.normalized()); q['hide']=bool(hit and (at-eye).length<d.length-.6)
def grade(im,g):
    if g[0] or min(g[3:])<1: im=ImageChops.multiply(im,Image.new('RGB',im.size,tuple(int(255*min(1,max(0,(1+min(0,g[0]))*c))) for c in g[3:])))
    if g[0]>0: im=ImageEnhance.Brightness(im).enhance(1+g[0])
    if g[1]: im=ImageEnhance.Contrast(im).enhance(1+g[1])
    return ImageEnhance.Color(im).enhance(1+g[2]) if g[2] else im
def main(src,out,a,b,every,w,spp,*mode):
    global cam_
    t0=time.time(); d=json.load(open(src)); fr=[f for f in d['frames'] if float(a)<=f['t']<=float(b)][::int(every)]; w=int(w); h=round(w*d['view'][1]/d['view'][0]/2)*2; w=w//2*2
    reset(); LOAD.clear(); os.makedirs(out,exist_ok=True); [os.remove(f'{out}/{x}') for x in os.listdir(out)]
    for q in d['still'] or []:
        me,m=look(q)
        if m: me=me.copy(); me.materials.clear(); me.materials.append(m)
        o=bpy.data.objects.new('s',me); bpy.context.scene.collection.objects.link(o); o.matrix_world=place(q)
    if not d['still']: box(300,300,.2,M('#4a4650',.8,0,.1,3),(0,0,-.1),bev=0)
    world('#5d5678',.75)
    def sun(rot,e,c,ang):
        s=bpy.data.lights.new('s','SUN'); s.energy=e; s.color=hexc(c)[:3]; s.angle=ang; o=bpy.data.objects.new('s',s); o.rotation_euler=rot; bpy.context.scene.collection.objects.link(o); return o
    aim=lambda v:Vector(v).to_track_quat('-Z','Y').to_euler()
    x=fr[0]['cam']; back=C.to_3x3()@Vector((x[5],0,x[11])) # от бойцов к камере
    sun(aim((.7,-.8,-.6)),2.4,'#ffb27a',.05); sun(aim(-back+Vector((.5,.2,-.9))),2.6,'#fff0dc',.2); sun(aim(back*.8+Vector((0,0,-.7))),2.2,'#9db8ff',.1)
    bpy.ops.object.camera_add(); cam_=bpy.context.object; bpy.context.scene.camera=cam_; cam_.data.sensor_fit='VERTICAL'; cam_.data.clip_end=900; cam_.data.dof.use_dof=True; cam_.data.dof.aperture_fstop=.16
    s=bpy.context.scene; s.render.threads_mode='FIXED'; s.render.threads=1; s.render.engine='CYCLES'; s.cycles.samples=int(spp); s.cycles.use_denoising=True; s.cycles.max_bounces=4; s.cycles.use_adaptive_sampling=True; s.cycles.adaptive_threshold=.06; s.render.use_persistent_data=True; s.render.resolution_x=w; s.render.resolution_y=h; s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Medium High Contrast'; s.view_settings.exposure=.35
    for i,f in enumerate(fr):
        frame(f); bpy.context.view_layer.update(); seen(f); s.render.filepath=f'{out}/r{i:04d}.png'; bpy.ops.render.render(write_still=True)
        if i%10==0: print(i,'/',len(fr),round(time.time()-t0),'с',flush=True)
    if 'ui' in mode: # экран игры — тем же листом, что и быстрый просмотр
        for f in fr: f['faces']=[q for q in f['faces'] or [] if not q.get('hide')]
        json.dump(dict(view=d['view'],fps=d['fps'],still=[],frames=fr),open(f'{out}/ui.json','w')); subprocess.run(['node',f'{HERE}/../tools/film.mjs',f'{out}/ui.json','0','9999','1','ui'],check=True)
    for i,f in enumerate(fr):
        im=grade(Image.open(f'{out}/r{i:04d}.png').convert('RGB'),f['grade']); p=f'{out}/ui/{i:04d}.png'
        if 'ui' in mode and os.path.exists(p): u=Image.open(p).convert('RGBA').resize(im.size,Image.LANCZOS); im.paste(u,(0,0),u)
        im.save(f'{out}/{i:04d}.jpg',quality=93); os.remove(f'{out}/r{i:04d}.png')
    if 'video' in mode: subprocess.run(['ffmpeg','-y','-loglevel','error','-framerate',str(d['fps']/int(every)),'-i',f'{out}/%04d.jpg','-c:v','libx264','-pix_fmt','yuv420p','-crf','18',out.rstrip('/')+'.mp4'],check=True)
    print('кадров',len(fr),round(time.time()-t0),'с')
if __name__=='__main__': main(*sys.argv[1:])
