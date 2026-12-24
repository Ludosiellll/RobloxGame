"""Лепка деталей бойца: из шаров, капсул и коробок одна гладкая сетка, цвет и тень в вершинах."""
from props import *
import numpy as np, json, time
from mathutils.bvhtree import BVHTree
class S:
    """Собирает фигуру. t — яркость окраски: 1 = цвет слова, меньше = темнее; rgb = свой цвет."""
    def __init__(s): s.soft=[]; s.hard=[]
    def ball(s,at,r,t=1.0,rot=(0,0,0),k=1): s.soft.append(('b',Vector(at),Vector(r if hasattr(r,'__len__') else (r,)*3),Euler(rot).to_matrix(),t)); return s
    def cap(s,a,b,r1,r2=None,t=1.0): s.soft.append(('c',Vector(a),Vector(b),(r1,r1 if r2 is None else r2),t)); return s
    def add(s,o,t=1.0): s.hard.append((o,t)); return s
def tint(t): return (t,t,t) if not hasattr(t,'__len__') else tuple(t)
def make(name,s,vox=.03,smooth=6,tris=3000,ao=True,scale=1.0,crease=40):
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); objs=[]
    if s.soft:
        bm=bmesh.new()
        for p in s.soft:
            if p[0]=='b':
                m=Matrix.Translation(p[1])@p[3].to_4x4()@Matrix.Diagonal((*p[2],1)); bmesh.ops.create_uvsphere(bm,u_segments=28,v_segments=18,radius=1,matrix=m)
            else:
                a,b,(r1,r2)=p[1],p[2],p[3]; d=b-a; L=max(d.length,1e-4); q=d.to_track_quat('Z','Y').to_matrix().to_4x4(); n=max(3,int(L/min(r1,r2)*3))
                for i in range(n+1): u=i/n; r=r1+(r2-r1)*u; bmesh.ops.create_uvsphere(bm,u_segments=20,v_segments=12,radius=r,matrix=Matrix.Translation(a+d*u)@q)
        me=bpy.data.meshes.new('s'); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new('s',me); bpy.context.scene.collection.objects.link(o)
        r=o.modifiers.new('r','REMESH'); r.mode='VOXEL'; r.voxel_size=vox; m=o.modifiers.new('m','SMOOTH'); m.factor=.5; m.iterations=smooth
        bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); me2=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o2=bpy.data.objects.new('s2',me2); bpy.context.scene.collection.objects.link(o2); bpy.data.objects.remove(o)
        n=sum(len(p.vertices)-2 for p in me2.polygons)
        if n>tris: d=o2.modifiers.new('d','DECIMATE'); d.ratio=tris/n; bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); me3=bpy.data.meshes.new_from_object(o2.evaluated_get(dg)); o3=bpy.data.objects.new('s3',me3); bpy.context.scene.collection.objects.link(o3); bpy.data.objects.remove(o2); o2=o3; me2=me3
        ca=me2.color_attributes.new('Col','BYTE_COLOR','CORNER'); vc=[]
        for v in me2.vertices:
            best,bt=9e9,1; w=0; acc=Vector((0,0,0))
            for p in s.soft:
                if p[0]=='b': q=p[3].transposed()@(v.co-p[1]); k=Vector((q.x/p[2].x,q.y/p[2].y,q.z/p[2].z)).length; e=abs(k-1)*min(p[2]) if k>=1 else (1-k)*min(p[2])*.6
                else:
                    d=p[2]-p[1]; u=max(0,min(1,(v.co-p[1]).dot(d)/max(d.length_squared,1e-9))); e=abs((v.co-p[1]-d*u).length-(p[3][0]+(p[3][1]-p[3][0])*u))
                g=math.exp(-(e/(vox*.9))**2)+1e-9; w+=g; acc+=Vector(tint(p[4]))*g
            vc.append(acc/w)
        for l in me2.loops: c=vc[l.vertex_index]; ca.data[l.index].color_srgb=(c[0],c[1],c[2],1)
        me2.polygons.foreach_set('use_smooth',[True]*len(me2.polygons)); objs.append(o2)
    for o,t in s.hard:
        for m in list(o.modifiers):
            if m.type=='BEVEL': m.segments=min(m.segments,2)
        bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); 
        n=bpy.data.objects.new('h',me); n.matrix_world=o.matrix_world.copy(); bpy.context.scene.collection.objects.link(n)
        while me.color_attributes: me.color_attributes.remove(me.color_attributes[0])
        ca=me.color_attributes.new('Col','BYTE_COLOR','CORNER'); c=tint(t)
        for d in ca.data: d.color_srgb=(*c,1)
        objs.append(n)
    for o in list(bpy.context.scene.objects):
        if o not in objs: bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True); o.data.materials.clear()
    bpy.context.view_layer.objects.active=objs[0]
    if len(objs)>1: bpy.ops.object.join()
    o=bpy.context.object; o.name=name; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); me=o.data
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
    if ao: # тень: лучи из вершины
        me.calc_loop_triangles(); bv=BVHTree.FromPolygons([v.co for v in me.vertices],[tuple(p.vertices) for p in me.polygons]); rr=random.Random(3); dirs=[]
        while len(dirs)<40:
            v=Vector((rr.uniform(-1,1),rr.uniform(-1,1),rr.uniform(-1,1)))
            if .1<v.length<1: dirs.append(v.normalized())
        size=max(o.dimensions); occ=[]
        for v in me.vertices:
            n=v.normal; h=0;k=0
            for d in dirs:
                if d.dot(n)<=.08: continue
                k+=1; hit=bv.ray_cast(v.co+n*size*.004,d,size*.45)
                if hit[0] is not None: h+=1-hit[3]/(size*.45)*.7
            occ.append(1-.62*h/max(k,1))
        ca=me.color_attributes['Col']
        for l in me.loops:
            c=ca.data[l.index].color_srgb; f=occ[l.vertex_index]; ca.data[l.index].color_srgb=(c[0]*f,c[1]*f,c[2]*f,1)
    me.color_attributes.active_color=me.color_attributes['Col']; me.color_attributes.render_color_index=0
    m,n,l,b=newmat(name); vcn=n.new('ShaderNodeVertexColor'); vcn.layer_name='Col'; l.new(vcn.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.45; me.materials.append(m)
    if scale!=1: me.transform(Matrix.Scale(scale,4))
    return o
def export(o,d='kit'):
    p=f'{HERE}/{d}'; os.makedirs(p,exist_ok=True); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.export_scene.gltf(filepath=f'{p}/{o.name}.glb',use_selection=True,export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
    c=[Vector(x) for x in o.bound_box]; lo=[min(v[i] for v in c) for i in range(3)]; hi=[max(v[i] for v in c) for i in range(3)]; print('KIT',json.dumps(dict(name=o.name,tris=len(o.data.polygons),lo=[round(x,4) for x in lo],hi=[round(x,4) for x in hi])))
if __name__=='__main__':
    t=time.time(); reset(); s=S(); s.ball((0,0,0),(.5,.45,.5)); s.ball((0,-.42,-.12),(.26,.24,.2),1); s.ball((0,-.64,-.05),(.09,.06,.06),(.12,.1,.1))
    for x in(-1,1):
        s.cap((x*.28,.02,.32),(x*.36,.03,.68),.17,.04); s.cap((x*.28,-.05,.36),(x*.34,-.04,.58),.1,.03,(1,.7,.7)); s.ball((x*.2,-.38,.12),(.11,.09,.13),(1,1,.95)); s.ball((x*.2,-.46,.12),(.05,.03,.08),(.05,.05,.06))
    o=make('t_head',s,tris=4000); print(round(time.time()-t,1)); export(o)
