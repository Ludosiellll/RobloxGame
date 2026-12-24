"""Глина: деталь бойца задаётся полем расстояний, поэтому переходы гладкие, края чистые, а нормали точные.
c=Clay().ball(...).cap(...).box(...,cut=True); finish(имя,[c,...]) → объект; save(o,пометки) → kit/имя.glb + .json.
Оси Blender: вперёд -Y, вверх +Z. Цвет 1 = цвет слова; both=True — зеркально по X; k — мягкость стыка."""
from sculpt import *
class Clay:
    def __init__(s,vox=.02,tris=1200,cut_x=None): s.ops=[]; s.vox=vox; s.tris=tris; s.lo=np.full(3,9e9); s.hi=np.full(3,-9e9); s.warp=None
    def _op(s,f,at,ext,k,t,cut,both,rot,only=False,paint=None):
        at=np.array(at,float); R_=np.array(Euler(rot).to_matrix()) if any(rot) else None; col=np.array(tint(t),float)
        if not cut and paint is None and not only:
            e=np.full(3,np.linalg.norm(ext) if R_ is not None else 0)+(0 if R_ is not None else np.array(ext)); a=at.copy()
            lo,hi=a-e,a+e
            if both: hi[0]=max(abs(lo[0]),abs(hi[0])); lo[0]=-hi[0]
            s.lo=np.minimum(s.lo,lo); s.hi=np.maximum(s.hi,hi)
        def g(P):
            Q=P.copy()
            if both: Q[:,0]=np.abs(Q[:,0])
            Q=Q-at
            if R_ is not None: Q=Q@R_
            return f(Q)
        s.ops.append((g,k,col,'cut' if cut else 'and' if only else 'paint' if paint is not None else 'add',paint)); return s
    def ball(s,at,r,t=1.,k=.06,rot=(0,0,0),cut=False,both=False,only=False,paint=None):
        r=np.array(r if hasattr(r,'__len__') else (r,)*3,float)
        def f(q):
            a=np.linalg.norm(q/r,axis=1); b=np.linalg.norm(q/r**2,axis=1); return np.where(b>1e-9,a*(a-1)/np.maximum(b,1e-9),-r.min())
        return s._op(f,at,r,k,t,cut,both,rot,only,paint)
    def cap(s,a,b,r1,r2=None,t=1.,k=.06,cut=False,both=False,paint=None):
        a,b=np.array(a,float),np.array(b,float); r2=r1 if r2 is None else r2; d=b-a; L2=max(d@d,1e-9)
        m=(a+b)/2; e=np.abs(d)/2+max(r1,r2)
        def f(q): p=q+m-a; u=np.clip(p@d/L2,0,1); return np.linalg.norm(p-u[:,None]*d,axis=1)-(r1+(r2-r1)*u)
        return s._op(f,m,e,k,t,cut,both,(0,0,0),False,paint)
    def path(s,pts,rs,t=1.,k=.05,both=False,cut=False):
        for i in range(len(pts)-1): s.cap(pts[i],pts[i+1],rs[i] if hasattr(rs,'__len__') else rs,rs[i+1] if hasattr(rs,'__len__') else rs,t,k if i==0 else min(k,.03),cut,both)
        return s
    def box(s,at,size,r=.03,t=1.,k=.03,rot=(0,0,0),cut=False,both=False,taper=0,only=False,paint=None):
        h=np.array(size,float)/2; r=min(r,h.min()*.98)
        def f(q):
            if taper: q=q.copy(); g=1-taper*(q[:,2]/h[2]+1)/2; q[:,0]/=g; q[:,1]/=g
            w=np.abs(q)-h+r; return np.linalg.norm(np.maximum(w,0),axis=1)+np.minimum(w.max(1),0)-r
        return s._op(f,at,h,k,t,cut,both,rot,only,paint)
    def cyl(s,at,r,h,rnd=.02,t=1.,k=.03,rot=(0,0,0),cut=False,both=False,r2=None,oval=1,only=False,paint=None):
        """Стоит вдоль Z; r2 — радиус верха; oval — сжатие по Y."""
        r2=r if r2 is None else r2
        def f(q):
            x=np.hypot(q[:,0],q[:,1]/oval); u=np.clip(q[:,2]/h+.5,0,1); a=x-(r+(r2-r)*u)+rnd; b=np.abs(q[:,2])-h/2+rnd
            return np.hypot(np.maximum(a,0),np.maximum(b,0))+np.minimum(np.maximum(a,b),0)-rnd
        m=max(r,r2); return s._op(f,at,(m,m*max(oval,.2),h/2),k,t,cut,both,rot,only,paint)
    def tor(s,at,R_,r,t=1.,k=.02,rot=(0,0,0),cut=False,both=False,oval=1,flat=1):
        def f(q): a=np.hypot(q[:,0],q[:,1]/oval)-R_; return np.hypot(a,q[:,2]/flat)-r
        return s._op(f,at,(R_+r,(R_+r)*max(1,oval) if oval>1 else R_*oval+r,r*max(1,flat)),k,t,cut,both,rot)
    def slab(s,pts,at,depth,r=.01,t=1.,k=.01,rot=(0,0,0),bow=0,cut=False,both=False,only=False,grow=0,axis='y',paint=None):
        """Плоский контур (x,z) толщиной depth вдоль Y; bow — радиус изгиба вокруг лица."""
        V=np.array(pts,float); ext=(np.abs(V[:,0]).max()+grow,depth+(.12 if bow else 0),np.abs(V[:,1]).max()+grow)
        def f(q):
            p=q[:,[0,2]]; d=np.full(len(p),9e9); sg=np.ones(len(p)); n=len(V)
            for i in range(n):
                a,b=V[i],V[i-1]; e=b-a; w=p-a; c=w-e*np.clip(w@e/(e@e),0,1)[:,None]; d=np.minimum(d,(c*c).sum(1))
                c1=p[:,1]>=a[1]; c2=p[:,1]<b[1]; c3=e[0]*w[:,1]>e[1]*w[:,0]; sg=np.where((c1&c2&c3)|(~c1&~c2&~c3),-sg,sg)
            a=sg*np.sqrt(d)-grow+r; y=q[:,1]-(bow-np.sqrt(np.maximum(bow*bow-q[:,0]**2,0)) if bow else 0); b=np.abs(y)-depth/2+r
            return np.hypot(np.maximum(a,0),np.maximum(b,0))+np.minimum(np.maximum(a,b),0)-r
        return s._op(f,at,ext,k,t,cut,both,rot,only,paint)
    def field(s,P,color=False):
        d=None; C=None
        for g,k,col,kind,w in s.ops:
            e=g(P)
            if kind=='paint':
                if color: h=np.clip(.5-e/max(w,1e-4),0,1)[:,None]; C=C*(1-h)+col*h
                continue
            if d is None: d=e; C=np.tile(col,(len(P),1)) if color else None; continue
            if kind=='cut': e=-e; h=np.clip(.5-.5*(d-e)/k,0,1); n=e*h+d*(1-h)+k*h*(1-h); 
            elif kind=='and': h=np.clip(.5-.5*(d-e)/k,0,1); n=e*h+d*(1-h)+k*h*(1-h); 
            else: h=np.clip(.5+.5*(d-e)/k,0,1); n=e*h+d*(1-h)-k*h*(1-h)
            if color and kind!='and': C=C*(1-h[:,None])+col*h[:,None]
            d=n
        return (d,C) if color else d
    def grad(s,P,e=.002):
        G=np.stack([s.field(P+np.eye(3)[i]*e)-s.field(P-np.eye(3)[i]*e) for i in range(3)],1); return G/np.maximum(np.linalg.norm(G,axis=1),1e-9)[:,None]
    def mesh(s):
        v=s.vox; lo=s.lo-v*2.6; n=np.ceil((s.hi+v*2.6-lo)/v).astype(int)+1
        ax=[lo[i]+np.arange(n[i])*v for i in range(3)]; G=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3)
        F=np.concatenate([s.field(G[i:i+200000]) for i in range(0,len(G),200000)]).reshape(n)
        I=F<0; cs=n-1; acc=np.zeros((*cs,3)); cnt=np.zeros(cs)
        for a in range(3):
            b,c=[x for x in range(3) if x!=a]
            for i in(0,1):
                for j in(0,1):
                    sl=[None]*3; sh=[None]*3; sl[a]=slice(0,-1); sh[a]=slice(1,None)
                    for q,o in((b,i),(c,j)): sl[q]=sh[q]=slice(o,n[q]-1+o)
                    A,B=F[tuple(sl)],F[tuple(sh)]; m=(A<0)!=(B<0); u=np.where(m,A/np.where(m,A-B,1),0); p=np.zeros((*cs,3)); p[...,a]=u; p[...,b]=i; p[...,c]=j
                    acc+=p*m[...,None]; cnt+=m
        on=cnt>0; idx=-np.ones(cs,int); idx[on]=np.arange(on.sum()); base=np.stack(np.nonzero(on),1); V=lo+(base+acc[on]/cnt[on][:,None])*v; Q=[]
        for a in range(3):
            b,c=(a+1)%3,(a+2)%3; sl=[slice(1,-1)]*3; sh=[slice(1,-1)]*3; sl[a]=slice(0,-1); sh[a]=slice(1,None)
            A,B=I[tuple(sl)],I[tuple(sh)]; w=np.stack(np.nonzero(A!=B),1); flip=A[A!=B]; w[:,b]+=1; w[:,c]+=1
            def at(i,j): q=w.copy(); q[:,b]-=i; q[:,c]-=j; return idx[q[:,0],q[:,1],q[:,2]]
            q=np.stack([at(1,1),at(0,1),at(0,0),at(1,0)],1); q[~flip]=q[~flip][:,::-1]; Q.append(q)
        for _ in range(3): V=V-s.grad(V)*np.clip(s.field(V),-v,v)[:,None]
        me=bpy.data.meshes.new('c'); me.from_pydata(V.tolist(),[],np.concatenate(Q).tolist()); me.update(); return me
    def object(s):
        me=s.mesh(); o=bpy.data.objects.new('c',me); bpy.context.scene.collection.objects.link(o); n=len(me.polygons)*2
        if n>s.tris:
            d=o.modifiers.new('d','DECIMATE'); d.ratio=s.tris/n; bpy.context.view_layer.update(); m2=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); me=m2; o=bpy.data.objects.new('c',me); bpy.context.scene.collection.objects.link(o)
        V=np.array([v.co for v in me.vertices]); V=V-s.grad(V)*np.clip(s.field(V),-s.vox,s.vox)[:,None]; me.vertices.foreach_set('co',V.ravel()); N=s.grad(V); _,C=s.field(V,True)
        ca=me.color_attributes.new('Col','BYTE_COLOR','CORNER')
        for l in me.loops: ca.data[l.index].color_srgb=(*C[l.vertex_index],1)
        me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.update(); me.normals_split_custom_set_from_vertices(N.tolist()); return o
def hard(o,t=1.):
    """Точёная деталь из kit.py (кубик, цилиндр) со своим цветом."""
    for m in list(o.modifiers):
        if m.type=='BEVEL': m.segments=min(m.segments,2)
    bpy.context.view_layer.update(); me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); me.transform(o.matrix_world); bpy.data.objects.remove(o); return raw(me,t)
def raw(me,t=1.,face=None):
    me.materials.clear(); ca=me.color_attributes.new('Col','BYTE_COLOR','CORNER')
    for p in me.polygons:
        c=tint(face(p) if face else t)
        for i in p.loop_indices: ca.data[i].color_srgb=(*c,1)
    n=bpy.data.objects.new('h',me); bpy.context.scene.collection.objects.link(n); return n
def finish(name,parts,ao=.55,far=.5):
    objs=[p.object() if isinstance(p,Clay) else p for p in parts]
    for o in list(bpy.context.scene.objects):
        if o not in objs: bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    if len(objs)>1: bpy.ops.object.join()
    o=bpy.context.object; o.name=name; me=o.data; t=o.modifiers.new('t','TRIANGULATE'); t.keep_custom_normals=True; bpy.ops.object.modifier_apply(modifier='t')
    if ao: # мягкая тень в складках
        bv=BVHTree.FromPolygons([v.co for v in me.vertices],[tuple(p.vertices) for p in me.polygons]); rr=random.Random(3); dirs=[]
        while len(dirs)<48:
            v=Vector((rr.uniform(-1,1),rr.uniform(-1,1),rr.uniform(-1,1)))
            if .1<v.length<1: dirs.append(v.normalized())
        size=max(o.dimensions); R_=size*far; ca=me.color_attributes['Col']; nr=[Vector((0,0,0)) for _ in me.vertices]; occ=[]
        for l in me.loops: nr[l.vertex_index]+=l.normal
        for v in me.vertices:
            n=nr[v.index].normalized(); h=k=0
            for d in dirs:
                w=d.dot(n)
                if w<=.05: continue
                k+=w; hit=bv.ray_cast(v.co+n*size*.006,d,R_)
                if hit[0] is not None: h+=w*(1-hit[3]/R_)**.7
            occ.append(1-ao*min(1,1.5*h/max(k,.01)))
        for l in me.loops: c=ca.data[l.index].color_srgb; f=occ[l.vertex_index]; ca.data[l.index].color_srgb=(c[0]*f,c[1]*f,c[2]*f,1)
    me.color_attributes.active_color=me.color_attributes['Col']; me.color_attributes.render_color_index=0
    m,n,l,b=newmat(name); q=n.new('ShaderNodeVertexColor'); q.layer_name='Col'; l.new(q.outputs[0],b.inputs['Base Color']); me.materials.clear(); me.materials.append(m); return o
def mirror(src,dst):
    """Зеркальная сетка для левой стороны: X наоборот, обход граней наоборот."""
    import struct
    b=bytearray(open(src,'rb').read()); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); d=20+n+8
    for m in g['meshes']:
        for q in m['primitives']:
            for k in('POSITION','NORMAL'):
                a=g['accessors'][q['attributes'][k]]; v=g['bufferViews'][a['bufferView']]; o=d+v.get('byteOffset',0)+a.get('byteOffset',0); x=np.frombuffer(b,'<f4',a['count']*3,o).copy().reshape(-1,3); x[:,0]*=-1; b[o:o+x.nbytes]=x.tobytes()
                if 'min' in a: a['min'],a['max']=[float(t) for t in x.min(0)],[float(t) for t in x.max(0)]
            a=g['accessors'][q['indices']]; v=g['bufferViews'][a['bufferView']]; o=d+v.get('byteOffset',0)+a.get('byteOffset',0); t='<u2' if a['componentType']==5123 else '<u4'; x=np.frombuffer(b,t,a['count'],o).copy().reshape(-1,3)[:,::-1]; b[o:o+x.nbytes]=np.ascontiguousarray(x).tobytes()
    j=json.dumps(g,separators=(',',':')).encode(); j+=b' '*(-len(j)%4); r=bytes(b[20+n:]); open(dst,'wb').write(b'glTF'+struct.pack('<II',2,20+len(j)+len(r))+struct.pack('<I',len(j))+b'JSON'+j+r)
def save(o,marks=None):
    """marks['pair'] — нужна левая сетка имя_l."""
    export(o); p=f'{HERE}/kit/{o.name}'; m=dict(marks or {})
    if m.pop('pair',None): mirror(p+'.glb',p+'_l.glb')
    if m: json.dump(m,open(p+'.json','w'),ensure_ascii=False)
    elif os.path.exists(p+'.json'): os.remove(p+'.json')
