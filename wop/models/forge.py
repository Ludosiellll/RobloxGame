"""Кузница снаряжения и предметов-тел: простые кирпичи → сетки по цветовым слотам с тенью в вершинах.
Цвет: 'A','B','C' — краска слова или набора (вершины белые), ('A',.7) — темнее, '#hex' — свой цвет, 'm#hex' — свой металл, 'g#hex' — светится, 't#hex' — стекло.
Углы в градусах. Вперёд -Y, вверх +Z, вправо +X."""
import bpy, bmesh, math, json, os, random, time
import numpy as np
from mathutils import Vector as V, Matrix, Euler
from mathutils.bvhtree import BVHTree
HERE=os.path.dirname(os.path.abspath(__file__))
SUF={'A':'','B':'_2','C':'_3','#':'_own','m':'_metal','g':'_glow','t':'_glass'}
def rad(r): return Euler([math.radians(a) for a in r])
def rgb(c): c=c.lstrip('#'); return tuple(int(c[i:i+2],16)/255 for i in (0,2,4))
def circ(n,r=1,ry=None,a0=0): return [(r*math.cos(a0+2*math.pi*i/n),(ry or r)*math.sin(a0+2*math.pi*i/n)) for i in range(n)]
def arc(cx,cy,r,a,b,n=6): return [(cx+r*math.cos(math.radians(a+(b-a)*i/n)),cy+r*math.sin(math.radians(a+(b-a)*i/n))) for i in range(n+1)]
def rrect(w,h,r,n=3): w/=2;h/=2; return arc(w-r,h-r,r,0,90,n)+arc(-w+r,h-r,r,90,180,n)+arc(-w+r,-h+r,r,180,270,n)+arc(w-r,-h+r,r,270,360,n)
def star(n,r,q,a=90): return [((r if i%2==0 else q)*math.cos(math.radians(a+180*i/n)),(r if i%2==0 else q)*math.sin(math.radians(a+180*i/n))) for i in range(2*n)]
def crom(p,k=5,cyc=False):
    p=[V(x) for x in p]; n=len(p); out=[]; e=[p[-1]]+p+[p[0],p[1]] if cyc else [p[0]*2-p[1]]+p+[p[-1]*2-p[-2]]
    for i in range(n if cyc else n-1):
        a,b,c,d=e[i:i+4]
        for j in range(k): t=j/k; out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    if not cyc: out.append(p[-1])
    return out
class G:
    def __init__(s,name): s.name=name; s.v=[]; s.f=[]; s.fc=[]; s.fs=[]; s.fa=[]; s.M=[Matrix.Identity(4)]; s.paint={}; s.meta={}; s.on=None; s.fp=[]; s.pn=0
    # ---- положение: with g.at((x,y,z),(градусы),масштаб)
    def at(s,loc=(0,0,0),rot=(0,0,0),k=1): return _At(s,Matrix.Translation(loc)@rad(rot).to_matrix().to_4x4()@Matrix.Diagonal((*(k if hasattr(k,'__len__') else (k,)*3),1)))
    def mesh(s,c,vs,fs,at=(0,0,0),rot=(0,0,0),ang=38):
        m=s.M[-1]@Matrix.Translation(at)@rad(rot).to_matrix().to_4x4(); flip=m.determinant()<0; b=len(s.v); s.v+=[m@V(x) for x in vs]
        t=1
        if isinstance(c,tuple) and isinstance(c[0],str): c,t=c
        k=c[0]; col=(t,)*3 if k in 'ABC' else tuple(min(1,x*t) for x in rgb(c.lstrip('mgt')))
        s.pn+=1
        for f in fs: s.fp.append(s.pn); s.f.append([b+i for i in (reversed(f) if flip else f)]); s.fc.append(col); s.fs.append(k); s.fa.append(ang)
        return s
    def bm(s,c,bm,at,rot,ang=38):
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.verts.index_update(); s.mesh(c,[v.co.copy() for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces],at,rot,ang); bm.free(); return s
    # ---- кирпичи
    def B(s,c,x,y,z,at=(0,0,0),rot=(0,0,0),bev=None,seg=2,tap=1,shy=0):
        """коробка с фаской; tap — сужение верха"""
        tx,ty=tap if isinstance(tap,tuple) else (tap,tap); b=bmesh.new(); bmesh.ops.create_cube(b,size=1)
        for v in b.verts: u=v.co.z>0; v.co=V((v.co.x*x*(tx if u else 1),v.co.y*y*(ty if u else 1)+(shy if u else 0),v.co.z*z))
        bev=min(x,y,z)*.16 if bev is None else bev
        if bev: bmesh.ops.bevel(b,geom=b.edges[:],offset=bev,segments=seg,profile=.5,affect='EDGES',clamp_overlap=True)
        return s.bm(c,b,at,rot,50)
    def L(s,c,prof,at=(0,0,0),rot=(0,0,0),n=20,ang=38,ry=1,a=360):
        """точёное тело: профиль (радиус, высота) снизу вверх"""
        full=a==360; k=n if full else n+1; vs=[]; ring=[]
        for r,z in prof:
            if r<1e-6: ring.append([len(vs)]*k); vs.append((0,0,z))
            else:
                ring.append(list(range(len(vs),len(vs)+k))); vs+=[(r*math.cos(math.radians(a)*i/n),r*ry*math.sin(math.radians(a)*i/n),z) for i in range(k)]
        fs=[]
        for p,q in zip(ring,ring[1:]):
            for i in range(n):
                j=(i+1)%k; f=[]; [f.append(x) for x in (p[i],p[j],q[j],q[i]) if x not in f]
                if len(f)>2: fs.append(f)
        return s.mesh(c,vs,fs,at,rot,ang)
    def C(s,c,r,h,at=(0,0,0),rot=(0,0,0),r2=None,n=18,bev=None,seg=2,ry=1):
        """цилиндр с фаской, середина в at"""
        q=r if r2 is None else r2; b=min(r,q if q>.02 else r,h)*.18 if bev is None else bev; e=[(1-math.cos(math.pi/2*i/seg),math.sin(math.pi/2*i/seg)) for i in range(seg+1)] if b else [(0,1)]
        lo=[(r-b+b*y,-h/2+b*x) for x,y in e]; hi=[(max(0,q-b+b*y),h/2-b*x) for x,y in reversed(e)] if q>.02 else [(max(q,0),h/2)]
        return s.L(c,[(0,-h/2)]+lo+hi+([(0,h/2)] if q>1e-6 else []),at,rot,n,42,ry)
    def O(s,c,r,at=(0,0,0),rot=(0,0,0),n=16,m=None,e=1,e2=1,z0=-1,z1=1):
        """эллипсоид; e<1 — ближе к коробке (e по высоте, e2 по кругу); z0,z1 — обрезать снизу и сверху"""
        r=r if hasattr(r,'__len__') else (r,)*3; m=m or max(5,n//2); w=lambda x,p:math.copysign(abs(x)**p,x); a0=math.asin(max(-1,z0)); a1=math.asin(min(1,z1)); vs=[]; ring=[]; k=n
        for j in range(m+1):
            t=a0+(a1-a0)*j/m; ct,st=w(math.cos(t),e),w(math.sin(t),e)
            if ct<1e-5: ring.append([len(vs)]*k); vs.append((0,0,r[2]*st))
            else: ring.append(list(range(len(vs),len(vs)+k))); vs+=[(r[0]*ct*w(math.cos(2*math.pi*(i+.5)/n),e2),r[1]*ct*w(math.sin(2*math.pi*(i+.5)/n),e2),r[2]*st) for i in range(n)]
        fs=[]
        for p,q in zip(ring,ring[1:]):
            for i in range(n):
                j=(i+1)%k; f=[]; [f.append(x) for x in (p[i],p[j],q[j],q[i]) if x not in f]
                if len(f)>2: fs.append(f)
        if z0>-1: fs.append(list(reversed(ring[0])))
        if z1<1: fs.append(ring[-1])
        return s.mesh(c,vs,fs,at,rot,60)
    def T(s,c,R,r,at=(0,0,0),rot=(0,0,0),n=20,m=8,a=360,ry=1,rz=None):
        """кольцо (ось Z), a — неполная дуга"""
        full=a==360; k=n if full else n+1; vs=[]; rz=rz or r
        for i in range(k):
            t=math.radians(a)*i/n
            for j in range(m): q=2*math.pi*j/m; w=R+r*math.cos(q); vs.append((w*math.cos(t),w*ry*math.sin(t),rz*math.sin(q)))
        fs=[[i*m+j,((i+1)%k)*m+j,((i+1)%k)*m+(j+1)%m,i*m+(j+1)%m] for i in range(n) for j in range(m)]
        if not full: fs+=[list(range(m)),[(k-1)*m+j for j in reversed(range(m))]]
        return s.mesh(c,vs,fs,at,rot,60)
    def P(s,c,pts,h,at=(0,0,0),rot=(90,0,0),bev=0,seg=1,ang=38):
        """выдавленный контур. Без поворота лежит в XY; по умолчанию стоит лицом вперёд (x, z)"""
        b=bmesh.new(); vs=[b.verts.new((x,y,-h/2)) for x,y in pts]; f=b.faces.new(vs); r=bmesh.ops.extrude_face_region(b,geom=[f]); bmesh.ops.translate(b,verts=[v for v in r['geom'] if isinstance(v,bmesh.types.BMVert)],vec=(0,0,h))
        if bev:
            es=[e for e in b.edges if abs(e.verts[0].co.z-e.verts[1].co.z)<1e-6]; bmesh.ops.bevel(b,geom=es,offset=bev,segments=seg,profile=.5,affect='EDGES',clamp_overlap=True)
        return s.bm(c,b,at,rot,ang)
    def K(s,c,pts,h,w,at=(0,0,0),rot=(90,0,0),edge=.12):
        """клинок: контур с заточкой шириной w"""
        n=len(pts); p=[V(q) for q in pts]; area=sum(p[i].x*p[(i+1)%n].y-p[(i+1)%n].x*p[i].y for i in range(n)); sg=1 if area>0 else -1; ins=[]
        for i in range(n):
            a,b,d=p[i-1],p[i],p[(i+1)%n]; u=(b-a).normalized(); v=(d-b).normalized(); nn=V((-(u.y+v.y),u.x+v.x)); nn=nn.normalized()*sg if nn.length>1e-6 else V((-u.y,u.x))*sg; q=max(.45,nn.dot(V((-u.y,u.x))*sg)); ins.append(b+nn*w/q)
        e=h*edge/2; vs=[(q.x,q.y,-e) for q in p]+[(q.x,q.y,e) for q in p]+[(q.x,q.y,-h/2) for q in ins]+[(q.x,q.y,h/2) for q in ins]
        b=bmesh.new(); v=[b.verts.new(x) for x in vs]
        for i in range(n): j=(i+1)%n; b.faces.new((v[i],v[j],v[n+j],v[n+i])); b.faces.new((v[n+i],v[n+j],v[3*n+j],v[3*n+i])); b.faces.new((v[j],v[i],v[2*n+i],v[2*n+j]))
        b.faces.new(v[2*n:3*n]); b.faces.new(v[3*n:]); return s.bm(c,b,at,rot,20)
    def U(s,c,pts,r,at=(0,0,0),rot=(0,0,0),n=8,k=4,cyc=False,flat=1,caps=True,sm=True,up=None):
        """труба вдоль кривой; r — число или радиусы в точках; flat — сплющить"""
        P=crom(pts,k,cyc) if sm else [V(p) for p in pts]; N=len(P); rs=r if hasattr(r,'__len__') else [r]*len(pts); m=len(rs)
        R=[rs[min(m-1,int(q))]*(1-(q%1))+rs[min(m-1,int(q)+1)]*(q%1) for q in [i*(m if cyc else m-1)/(N if cyc else N-1) for i in range(N)]] if not cyc else [rs[0]]*N
        up=V(up or (0,0,1)); vs=[]; ref=None
        for i in range(N):
            d=((P[(i+1)%N]-P[i-1]) if cyc else (P[min(N-1,i+1)]-P[max(0,i-1)])).normalized()
            if ref is None: ref=up if abs(d.dot(up))<.95 else V((1,0,0)) if abs(d.x)<.9 else V((0,1,0))
            x=(ref-d*ref.dot(d)).normalized(); y=d.cross(x); ref=x
            for j in range(n): a=2*math.pi*(j+.5)/n; vs.append(P[i]+(x*math.sin(a)*flat+y*math.cos(a))*R[i])
        fs=[[i*n+j,i*n+(j+1)%n,((i+1)%N)*n+(j+1)%n,((i+1)%N)*n+j] for i in range(N if cyc else N-1) for j in range(n)]
        if caps and not cyc:
            for e,o in((0,-1),(N-1,1)):
                d=(P[e]-P[e-o]).normalized()
                if R[e]>.012: b=len(vs); vs+=[P[e]+(vv-P[e])*.7+d*R[e]*.5 for vv in vs[e*n:e*n+n]]; q=len(vs); vs.append(P[e]+d*R[e]*.72); fs+=[[e*n+j,e*n+(j+1)%n,b+(j+1)%n,b+j] if o>0 else [e*n+(j+1)%n,e*n+j,b+j,b+(j+1)%n] for j in range(n)]+[[b+j,b+(j+1)%n,q] if o>0 else [b+(j+1)%n,b+j,q] for j in range(n)]
                else: q=len(vs); vs.append(P[e]+d*R[e]); fs+=[[e*n+j,e*n+(j+1)%n,q] if o>0 else [e*n+(j+1)%n,e*n+j,q] for j in range(n)]
        b=bmesh.new(); vv=[b.verts.new(x) for x in vs]; [b.faces.new([vv[i] for i in f]) for f in fs]; return s.bm(c,b,at,rot,60)
    def S(s,c,items,tris=500,vox=.03,sm=6,at=(0,0,0),rot=(0,0,0),flat=None):
        """лепка: items = (x,y,z, r|(rx,ry,rz)) шар или (a,b,r1,r2) капсула, всё слито в одну гладкую форму"""
        VS=[]; FS=[]
        def ball(k,m): v,f=_ball(*k); n=len(VS); VS.extend((m@q) for q in v); FS.extend([[i+n for i in q] for q in f])
        for p in items:
            if hasattr(p[0],'__len__'):
                a,q,r1=V(p[0]),V(p[1]),p[2]; r2=p[3] if len(p)>3 else r1; n=max(2,int((q-a).length/min(r1,r2)*2.5))
                for i in range(n+1): u=i/n; ball((14,9),Matrix.Translation(a.lerp(q,u))@Matrix.Scale(r1+(r2-r1)*u,4))
            else:
                r=p[3] if hasattr(p[3],'__len__') else (p[3],)*3; e=rad(p[4]).to_matrix().to_4x4() if len(p)>4 else Matrix.Identity(4); ball((20,12),Matrix.Translation(p[:3])@e@Matrix.Diagonal((*r,1)))
        me=bpy.data.meshes.new('s'); me.from_pydata([tuple(v) for v in VS],[],FS); o=bpy.data.objects.new('s',me); bpy.context.scene.collection.objects.link(o); r=o.modifiers.new('r','REMESH'); r.mode='VOXEL'; r.voxel_size=vox; m=o.modifiers.new('m','SMOOTH'); m.iterations=sm
        bpy.context.view_layer.update(); q=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); n=sum(len(p.vertices)-2 for p in q.polygons)
        if n>tris: d=o.modifiers.new('d','DECIMATE'); d.ratio=tris/n; bpy.context.view_layer.update(); q=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        s.mesh(c,[v.co.copy() for v in q.vertices],[list(p.vertices) for p in q.polygons],at,rot,75); bpy.data.objects.remove(o); return s
    def N(s,c,f,nu,nv,t=.03,at=(0,0,0),rot=(0,0,0),ang=60,wrap=False):
        """лист с толщиной: f(u,v) → точка, u и v от 0 до 1"""
        g=[[V(f(i/nu,j/nv)) for j in range(nv+1)] for i in range(nu if wrap else nu+1)]; n=len(g); vs=[]
        for sg in(1,-1):
            for i in range(n):
                for j in range(nv+1):
                    a=g[(i+1)%n if wrap else min(n-1,i+1)][j]-g[i-1 if wrap else max(0,i-1)][j]; b=g[i][min(nv,j+1)]-g[i][max(0,j-1)]; m=a.cross(b); m=m.normalized() if m.length>1e-9 else V((0,1,0)); vs.append(g[i][j]+m*t/2*sg)
        q=n*(nv+1); I=lambda i,j,k:(i%n)*(nv+1)+j+k*q; fs=[]
        for i in range(n if wrap else n-1):
            for j in range(nv): fs+=[[I(i,j,0),I(i+1,j,0),I(i+1,j+1,0),I(i,j+1,0)],[I(i,j,1),I(i,j+1,1),I(i+1,j+1,1),I(i+1,j,1)]]
            fs+=[[I(i,0,0),I(i,0,1),I(i+1,0,1),I(i+1,0,0)],[I(i,nv,0),I(i+1,nv,0),I(i+1,nv,1),I(i,nv,1)]]
        if not wrap:
            for j in range(nv): fs+=[[I(0,j,0),I(0,j+1,0),I(0,j+1,1),I(0,j,1)],[I(n-1,j,0),I(n-1,j,1),I(n-1,j+1,1),I(n-1,j+1,0)]]
        return s.mesh(c,vs,fs,at,rot,ang)
    def copy(s,k,ms):
        """повторить грани с номера k ещё раз под матрицами ms"""
        f0,v0=k; fs=s.f[f0:]; vs=s.v[v0:]; c,sl,an=s.fc[f0:],s.fs[f0:],s.fa[f0:]; pp=s.fp[f0:]
        for m in ms: b=len(s.v)-v0; s.v+=[m@x for x in vs]; fl=m.determinant()<0; s.f+=[[i+b for i in (reversed(f) if fl else f)] for f in fs]; s.fc+=c; s.fs+=sl; s.fa+=an; s.pn+=1000; s.fp+=[x+s.pn for x in pp]; s.pn+=1000
        return s
    def mark(s): return len(s.f),len(s.v)
    def mir(s,k): return s.copy(k,[Matrix.Diagonal((-1,1,1,1))])
    def spin(s,k,n,at=(0,0,0),ax='Z',a=None):
        a=a or 360/n; return s.copy(k,[Matrix.Translation(at)@Matrix.Rotation(math.radians(a*i),4,ax)@Matrix.Translation(-V(at)) for i in range(1,n)])
    def face(s,z,gap,arm,leg,y=None): s.meta['want']=(z,gap,arm,leg,y); return s # лицо: высота и полширины глаз; arm — высота плеча или (y,z); leg — x или (x,y) бедра
    # ---- готово: тень, нормали, разрез по слотам
    def done(s,ao=.6):
        vs=np.array([tuple(v) for v in s.v],dtype=float); tri=[];tc=[];ts=[];ta=[];tp=[]
        for f,c,k,a,pi in zip(s.f,s.fc,s.fs,s.fa,s.fp):
            if len(f)<=4: T=[(f[0],f[i],f[i+1]) for i in range(1,len(f)-1)]
            else:
                from mathutils.geometry import tessellate_polygon
                T=[tuple(f[i] for i in t) for t in tessellate_polygon([[V(vs[i]) for i in f]])]; n0=sum((V(vs[f[i]]).cross(V(vs[f[(i+1)%len(f)]])) for i in range(len(f))),V((0,0,0))); T=[t if (V(vs[t[1]])-V(vs[t[0]])).cross(V(vs[t[2]])-V(vs[t[0]])).dot(n0)>0 else t[::-1] for t in T]
            for t in T:
                if len(set(t))==3: tri.append(t);tc.append(c);ts.append(k);ta.append(a);tp.append(pi)
        tri=np.array(tri); fn=np.cross(vs[tri[:,1]]-vs[tri[:,0]],vs[tri[:,2]]-vs[tri[:,0]]); ar=np.linalg.norm(fn,axis=1); ok=ar>1e-9; tri=tri[ok]; fn=fn[ok]; ar=ar[ok]; tc=np.array(tc)[ok]; ts=np.array(ts)[ok]; ta=np.array(ta)[ok]; tp=np.array(tp)[ok]; un=fn/ar[:,None]
        for pi in np.unique(tp): # вывернутый кирпич: замкнутый — по объёму, открытый — наружу там, где свободно
            q=tp==pi; T=tri[q]; ed={}
            for x in T:
                for i in range(3): e=tuple(sorted((tuple(np.round(vs[x[i]],5)),tuple(np.round(vs[x[(i+1)%3]],5))))); ed[e]=ed.get(e,0)+1
            if all(n%2==0 for n in ed.values()): c0=vs[T].mean((0,1)); bad=np.einsum('ij,ij->i',np.cross(vs[T[:,0]]-c0,vs[T[:,1]]-c0),vs[T[:,2]]-c0).sum()<0
            else:
                bv0=BVHTree.FromPolygons([V(v) for v in vs],[tuple(int(i) for i in t) for t in tri]); sc=0; ix=np.where(q)[0]
                for t_ in ix[::max(1,len(ix)//60)]:
                    m=V(vs[tri[t_]].mean(0)); n=V(un[t_]); a=bv0.ray_cast(m+n*1e-3,n,3)[3]; b=bv0.ray_cast(m-n*1e-3,-n,3)[3]; sc+=((9 if a is None else a)-(9 if b is None else b))*ar[t_]
                bad=sc<0
            if bad: tri[q]=tri[q][:,::-1]; fn[q]*=-1; un[q]*=-1; s.flip=getattr(s,'flip',0)+1
        # сваренные вершины: соседи по положению
        key={}; idx=np.zeros(len(vs),int)
        for i,v in enumerate(np.round(vs,5)): idx[i]=key.setdefault(tuple(v),len(key))
        near=[[] for _ in key]
        for t,(a,b,c) in enumerate(tri): near[idx[a]].append(t); near[idx[b]].append(t); near[idx[c]].append(t)
        cn=np.zeros((len(tri),3,3)); ca=np.cos(np.radians(ta))
        for t in range(len(tri)):
            for j in range(3): q=np.array(near[idx[tri[t,j]]]); w=un[q]@un[t]>=ca[t]-1e-6; n=(un[q]*ar[q,None]*w[:,None]).sum(0); cn[t,j]=n/max(np.linalg.norm(n),1e-12)
        bv=BVHTree.FromPolygons([V(v) for v in vs],[tuple(int(i) for i in t) for t in tri]); rr=random.Random(3); dirs=[]
        while len(dirs)<48:
            v=V([rr.uniform(-1,1) for _ in range(3)])
            if .1<v.length<1: dirs.append(v.normalized())
        size=float((vs.max(0)-vs.min(0)).max()); cache={}; F=np.ones((len(tri),3)); D=size*.4
        for t in range(len(tri)):
            for j in range(3):
                n=V(cn[t,j]); kk=(int(idx[tri[t,j]]),round(n.x,1),round(n.y,1),round(n.z,1))
                if kk not in cache:
                    p=V(vs[tri[t,j]])+n*size*.004; h=k=0; bk=0
                    for d in dirs:
                        if d.dot(n)<=.1: continue
                        k+=1; q=bv.ray_cast(p,d,D)
                        if q[0] is not None:
                            h+=1-q[3]/D*.75
                            if q[1].dot(d)>0: bk+=1
                    cache[kk]=None if bk>k*.6 else 1-ao*h/max(k,1) # внутри другой детали — не считаем
                F[t,j]=np.nan if cache[kk] is None else cache[kk]
        for t in range(len(tri)):
            bad=np.isnan(F[t])
            if bad.any(): F[t][bad]=(F[t][~bad].mean()*.8 if (~bad).any() else .6)
        s.tris=len(tri); s.lo=vs[np.unique(tri)].min(0); s.hi=vs[np.unique(tri)].max(0); objs=[]; out=[]
        if 'want' in s.meta:
            z,gap,arm,leg,y,*fx=s.meta.pop('want'); fx=fx[0] if fx else 0; C=bv.ray_cast; hit=lambda o,d,e:(lambda q:q if q is not None else V(e))(C(V(o),V(d))[0]); ay,az=arm if hasattr(arm,'__len__') else (0,arm); lx,ly=leg if hasattr(leg,'__len__') else (leg,0)
            fy=y if y is not None else sum(hit((fx+x*gap,-9,z),(0,1,0),(0,-.4,0)).y for x in(-1,1))/2; k=min(max(gap/.21,.55),1.25); mz=z-.32*k; my=min([min(hit((fx+d*k,-9,mz),(0,1,0),(0,fy,0)).y,fy+.1) for d in(-.08,0,.08)]); my=max(my,fy-.32); s.meta=dict(face=[fx,round(fy,3),z],mouth=[fx,round(my,3),round(mz,3)],mouthat=[round(my-.012,3),round(mz,3),round(k,3)],facew=round(gap*2,3),arm=[round(hit((9,ay,az),(-1,0,0),(.6,0,0)).x,3),ay,az],leg=[lx,ly])
        for k in 'ABC#mgt':
            q=ts==k
            if not q.any(): continue
            nm=s.name+SUF[k]; T=tri[q]; u,inv=np.unique(T,return_inverse=True); inv=inv.reshape(-1,3); me=bpy.data.meshes.new(nm); me.from_pydata([tuple(v) for v in vs[u]],[],[tuple(int(i) for i in t) for t in inv]); ca_=me.color_attributes.new('Col','BYTE_COLOR','CORNER')
            sh=F[q]**(.35 if k=='g' else 1); col=np.clip(tc[q][:,None,:]*sh[:,:,None],0,1); lin=np.concatenate([np.repeat(tc[q][:,None,:],3,1)*0+col,np.ones((q.sum(),3,1))],2); ca_.data.foreach_set('color_srgb',lin.reshape(-1).astype('f')); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.normals_split_custom_set([tuple(n) for n in cn[q].reshape(-1,3)])
            me.color_attributes.active_color=ca_; me.color_attributes.render_color_index=0; o=bpy.data.objects.new(nm,me); bpy.context.scene.collection.objects.link(o); objs.append(o); p=vs[u]; out.append(dict(n=nm,k=k,lo=[round(float(x),4) for x in p.min(0)],hi=[round(float(x),4) for x in p.max(0)],tris=int(q.sum())))
        s.objs=objs; s.out=out; return s
    def export(s,d='kit'):
        p=f'{HERE}/{d}'; os.makedirs(p,exist_ok=True)
        for o,j in zip(s.objs,s.out):
            m=bpy.data.materials.get('v') or bpy.data.materials.new('v'); m.use_nodes=True
            if not m.node_tree.nodes.get('vc'): n=m.node_tree.nodes.new('ShaderNodeVertexColor'); n.name='vc'; n.layer_name='Col'; m.node_tree.links.new(n.outputs[0],m.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
            o.data.materials.clear(); o.data.materials.append(m); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
            with _quiet(): bpy.ops.export_scene.gltf(filepath=f'{p}/{j["n"]}.glb',use_selection=True,export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
            json.dump(dict(name=j['n'],lo=j['lo'],hi=j['hi'],tris=j['tris'],meta=s.meta if j is s.out[0] else {}),open(f'{p}/{j["n"]}.json','w'))
_B={}
def _ball(n,m): # заготовка шара: готовая копируется быстро
    if (n,m) not in _B:
        b=bmesh.new(); bmesh.ops.create_uvsphere(b,u_segments=n,v_segments=m,radius=1); b.verts.index_update(); _B[n,m]=([v.co.copy() for v in b.verts],[[v.index for v in f.verts] for f in b.faces]); b.free()
    return _B[n,m]
class _At:
    def __init__(s,g,m): s.g=g; s.m=m
    def __enter__(s): s.g.M.append(s.g.M[-1]@s.m); return s.g
    def __exit__(s,*a): s.g.M.pop()
class _quiet:
    def __enter__(s): s.d=os.dup(1); n=os.open(os.devnull,os.O_WRONLY); os.dup2(n,1); os.close(n)
    def __exit__(s,*a): os.dup2(s.d,1); os.close(s.d)
# ---- лист для просмотра; серые болванки — голова, кулак, торс, на которых сидит вещь
H_=((.475,.45,.45),); GHOST=dict(top=((H_[0],(0,0,-.42)),),face=((H_[0],(0,.45,0)),),hand=(((.19,.2,.16),(0,0,0)),),hands=(((.19,.2,.16),(0,0,0)),),hand2=(((.19,.2,.16),(0,0,0)),),back=(((.55,.38,.5),(0,.0-.36,-.1)),),chest=(((.55,.38,.5),(0,.36,-.05)),),waist=(((.425,.32,.3),(0,0,0)),),body=(((.5,.5,.5),(0,0,0)),),shoulder=(((.23,.23,.23),(0,0,0)),),feet=(((.16,.3,.12),(0,-.06,.12)),),neck=(((.17,.17,.17),(0,0,.05)),((.56,.36,.4),(0,0,-.4))),tail=(((.42,.35,.3),(0,-.33,0)),),roof=(((.8,1.1,.45),(0,0,-.45)),),rear=(((.8,1.1,.45),(0,-1.1,-.2)),),front=(((.8,1.1,.45),(0,1.1,.2)),))
def _mat(k,col):
    import kit; m,n,l,b=kit.newmat(k); c=n.new('ShaderNodeVertexColor'); c.layer_name='Col'; mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=kit.hexc(col); l.new(c.outputs[0],mx.inputs[6]); l.new(mx.outputs[2],b.inputs['Base Color']); b.inputs['Roughness'].default_value={'m':.3,'t':.08}.get(k,.42); b.inputs['Metallic'].default_value=1 if k=='m' else 0
    if k=='g': l.new(mx.outputs[2],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=1.4
    if k=='t': b.inputs['Alpha'].default_value=.45
    return m
def sheet(gs,path,cols=6,w=1100,h=620,spp=16,yaw=-28,back=False,faces=False,bg='#6f7c8c'):
    import kit; rows=math.ceil(len(gs)/cols); cw=2.0; ch=cw*cols*h/w/rows; q=min(cw,ch)
    for i,g in enumerate(gs):
        cx=(i%cols-(cols-1)/2)*cw; cz=((rows-1)/2-i//cols)*ch; lo,hi=np.array(g.lo),np.array(g.hi); [(lo.__setitem__(slice(None),np.minimum(lo,np.array(c)-r)),hi.__setitem__(slice(None),np.maximum(hi,np.array(c)+r))) for r,c in GHOST.get(g.on,())]; d=hi-lo; a=math.radians(yaw+(180 if g.on=='back' else 0)); wx=abs(d[0]*math.cos(a))+abs(d[1]*math.sin(a)); k=min(cw*.9/wx,ch*.86/(d[2]+.25*(d[1]+d[0]*.4)*.6)); mid=V((lo+hi)/2)
        e=bpy.data.objects.new('e',None); bpy.context.scene.collection.objects.link(e); e.matrix_world=Matrix.Translation((cx,0,cz))@Matrix.Rotation(math.radians(14),4,'X')@Matrix.Rotation(a,4,'Z')@Matrix.Scale(k,4)@Matrix.Translation(-mid)
        import kit as K0; gm=K0.M('#c99a7c',.6,0,0)
        for r,at in GHOST.get(g.on,()): K0.ball(1,gm,at,e,r,n=28)
        for o,j in zip(g.objs,g.out): o.parent=e; o.data.materials.clear(); o.data.materials.append(_mat(j['k'],g.paint.get(j['k'],'#ffffff') if j['k'] in 'ABC' else '#ffffff'))
        if faces and g.meta.get('face'):
            import kit as K; f=g.meta['face']; u=g.meta['facew']/2; W=K.M('#ffffff',.15,0,0); D=K.M('#0c0c10',.15,0,0)
            for x in(-1,1): K.ball(u*.62,W,(f[0]+x*u,f[1],f[2]),e,(1,.6,1.1),n=16); K.ball(u*.34,D,(f[0]+x*u*.95,f[1]-u*.3,f[2]),e,(1,.5,1.1),n=12); K.ball(.09,D,tuple(V(g.meta['arm'])*1) if x>0 else (-g.meta['arm'][0],*g.meta['arm'][1:]),e,n=10); K.ball(.09,D,(x*g.meta['leg'][0],g.meta['leg'][1],0),e,n=10)
            q=g.meta['mouth']; K.tube([(q[0]-.13,q[1]-.01,q[2]+.03),(q[0],q[1]-.03,q[2]-.02),(q[0]+.13,q[1]-.01,q[2]+.03)],.024,D,e)
    W=cw*cols; b=kit.plane(W*3,W*3,kit.M(bg,.9,0,0),(0,2.2,0)); kit.area((-W*.4,-W*.6,W*.7),(0,0,0),W*.5,W*W*9,'#fff2e2'); kit.area((W*.6,-W*.5,W*.15),(0,0,0),W*.5,W*W*3.2,'#cfe0ff'); kit.world('#dfe6ee',.55)
    c=kit.cam((0,-60,0),(0,0,0),50); c.data.type='ORTHO'; c.data.ortho_scale=W; kit.render(path,w,h,spp,.1,'AgX - Medium High Contrast',4)
    try:
        from PIL import Image,ImageDraw; im=Image.open(path).convert('RGB'); d=ImageDraw.Draw(im)
        for i,g in enumerate(gs): d.text((i%cols*w/cols+6,(i//cols+1)*h/rows-14),f'{g.name} {g.tris}',fill=(20,20,30))
        im.save(path)
    except ImportError: print(*[f'{i+1}:{g.name}/{g.tris}' for i,g in enumerate(gs)])
def run(K,names,limit,pre,faces=False,argv=None):
    """python things.py [-x экспорт] [-n без кадра] группа|имена…"""
    import sys,kit; a=argv or sys.argv[1:]; x='-x' in a; nr='-n' in a; tag=[q[2:] for q in a if q.startswith('-o')]; a=[q for q in a if q[0]!='-']; L=[]
    for q in a:
        if q.isdigit(): L+=names[int(q)*15:int(q)*15+15]
        else: L.append(q)
    kit.reset(); t=time.time(); gs=[]
    for n in L:
        g=G(n); K[n](g); g.done(); gs.append(g)
        if g.tris>limit: print('МНОГО',n,g.tris)
        if x: g.export()
    print('собрано',len(gs),round(time.time()-t,1))
    if not nr: sheet(gs,f'{SHEETS}/{pre}_{tag[0] if tag else a[0]}.png',cols=5 if len(gs)>9 else min(len(gs),4),faces=faces); print(round(time.time()-t,1))
SHEETS=os.environ.get('SHEETS',HERE+'/out')
