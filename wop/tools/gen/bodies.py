import sys,os,math; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np, bpy
from dec import read
from mathutils import Vector
def body(f,name):
    m=read(f); at={a['attribute_type']:np.array(a['data']) for a in m.attributes if not(a['attribute_type']==4)}
    p=np.array(m.points); uv=np.array([a for a in m.attributes if a['attribute_type']==3][0]['data']); F=np.array(m.faces)
    me=bpy.data.meshes.new(name); me.from_pydata([(x,-z,y) for x,y,z in p.tolist()],[],F.tolist())
    u=me.uv_layers.new(name='uv'); idx=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',idx); w=uv[idx].copy(); w[:,1]=1-w[:,1]; u.data.foreach_set('uv',w.ravel())
    mt=bpy.data.materials.new(name); mt.use_nodes=True; n=mt.node_tree; t=n.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(f[:-5]+'.png'); b=n.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.7; n.links.new(t.outputs[0],b.inputs['Base Color']); me.materials.append(mt)
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def parts(d,n,recs):
    """Существо из частей: каждая на своём месте относительно модели."""
    from mathutils import Matrix
    e=bpy.data.objects.new(n,None); bpy.context.scene.collection.objects.link(e); out={}
    C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
    P=[p['cf'][:3] for p in recs]; mid=[sum(p[i] for p in P)/len(P) for i in range(3)]
    for k,p in enumerate(recs):
        f=f'{d}/{n}_{k}.mesh'
        if not os.path.exists(f): continue
        o=body(f,f'{n}_{p["up"]}'); c=p['cf']; M=Matrix(((c[3],c[4],c[5],c[0]-mid[0]),(c[6],c[7],c[8],c[1]-mid[1]),(c[9],c[10],c[11],c[2]-mid[2]),(0,0,0,1)))
        o.matrix_world=C@M@C.inverted(); o.parent=e; out[p['up']]=o
    return e,out
def stage(w,h,samples=24,threads=2):
    sc=bpy.context.scene; s=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); s.data.energy=3; s.data.angle=.1; s.rotation_euler=(.8,.15,.5); sc.collection.objects.link(s)
    wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; wd.node_tree.nodes['Background'].inputs[0].default_value=(.42,.57,.8,1)
    sc.render.engine='CYCLES'; sc.cycles.samples=samples; sc.cycles.device='CPU'; sc.cycles.use_denoising=True; sc.render.threads_mode='FIXED'; sc.render.threads=threads; sc.render.resolution_x=w; sc.render.resolution_y=h; sc.render.resolution_percentage=100; sc.view_settings.view_transform='Standard'
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; return sc,c
if __name__=='__main__':
    d,out=sys.argv[1:3]; bpy.ops.wm.read_factory_settings(use_empty=True); sc,c=stage(1500,1240)
    N=sys.argv[3].split(",")
    for i,n in enumerate(N):
        for v,ry in enumerate((25,205)):
            if os.path.exists(f'{d}/{n}_0.mesh'):
                import json; o,_=parts(d,n,[x for x in json.load(open(d+'/r.json')) if x['id']==n][0]['parts'])
            elif os.path.exists(f'{d}/{n}.mesh'): o=body(f'{d}/{n}.mesh',n)
            else: continue
            o.rotation_euler=(math.radians(12),0,math.radians(ry)); o.location=((i%5)*2.3,0,-((i//5)*2+v)*2.2)
    c.data.type='ORTHO'; c.data.ortho_scale=11.4; c.location=(4.6,-30,-3.3); c.rotation_euler=(math.pi/2,0,0); sc.render.filepath=out; bpy.ops.render.render(write_still=True)
