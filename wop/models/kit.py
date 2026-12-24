import bpy, bmesh, math, random, os
from mathutils import Vector, Matrix, Euler
import addon_utils
HERE=os.path.dirname(os.path.abspath(__file__))
R=random.Random(7)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    addon_utils.enable('cycles'); MATS.clear(); global ROOT; ROOT=None
MATS={}
def hexc(h,a=1):
    if not isinstance(h,str): return tuple(h)+(a,)
    h=h.lstrip('#'); c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c)+(a,)
def newmat(name):
    m=bpy.data.materials.new(name); m.use_nodes=True; return m,m.node_tree.nodes,m.node_tree.links,m.node_tree.nodes['Principled BSDF']
def M(col,rough=.5,metal=0,var=.25,scale=6,bump=.0,wear=None,wearw=.006,coat=0,emit=0,trans=0,alpha=1,sub=0,stretch=(1,1,1)):
    key=(str(col),rough,metal,var,scale,bump,wear,wearw,coat,emit,trans,alpha,sub,stretch)
    if key in MATS: return MATS[key]
    m,n,l,b=newmat('m%d'%len(MATS)); MATS[key]=m; c=hexc(col)
    b.inputs['Metallic'].default_value=metal; b.inputs['Coat Weight'].default_value=coat; b.inputs['Transmission Weight'].default_value=trans; b.inputs['Alpha'].default_value=alpha
    if sub: b.inputs['Subsurface Weight'].default_value=sub; b.inputs['Subsurface Radius'].default_value=(.1,.04,.02)
    if emit: b.inputs['Emission Color'].default_value=c; b.inputs['Emission Strength'].default_value=emit
    b.inputs['Base Color'].default_value=c; b.inputs['Roughness'].default_value=rough
    if var or bump:
        tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=stretch; l.new(tc.outputs['Object'],mp.inputs[0])
        no=n.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=scale; no.inputs['Detail'].default_value=8; no.inputs['Roughness'].default_value=.62; l.new(mp.outputs[0],no.inputs['Vector'])
        mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.inputs[6].default_value=tuple(x*(1-var*1.3) for x in c[:3])+(1,); mx.inputs[7].default_value=tuple(min(1,x*(1+var)) for x in c[:3])+(1,)
        rp=n.new('ShaderNodeMapRange'); rp.inputs[1].default_value=.3; rp.inputs[2].default_value=.7; l.new(no.outputs[0],rp.inputs[0]); l.new(rp.outputs[0],mx.inputs[0]); colout=mx.outputs[2]
        rr=n.new('ShaderNodeMapRange'); rr.inputs[3].default_value=max(.03,rough-.14); rr.inputs[4].default_value=min(1,rough+.14); l.new(no.outputs[0],rr.inputs[0]); l.new(rr.outputs[0],b.inputs['Roughness'])
        if wear:
            bv=n.new('ShaderNodeBevel'); bv.samples=4; bv.inputs[0].default_value=wearw; g=n.new('ShaderNodeNewGeometry'); d=n.new('ShaderNodeVectorMath'); d.operation='DOT_PRODUCT'; l.new(bv.outputs[0],d.inputs[0]); l.new(g.outputs['Normal'],d.inputs[1])
            s=n.new('ShaderNodeMath'); s.operation='SUBTRACT'; s.inputs[0].default_value=1; l.new(d.outputs['Value'],s.inputs[1])
            k=n.new('ShaderNodeMath'); k.operation='MULTIPLY'; l.new(s.outputs[0],k.inputs[0]); k2=n.new('ShaderNodeMapRange'); k2.inputs[1].default_value=.42; k2.inputs[2].default_value=.62; k2.inputs[4].default_value=22; l.new(no.outputs[0],k2.inputs[0]); l.new(k2.outputs[0],k.inputs[1]); k.use_clamp=True
            w=n.new('ShaderNodeMix'); w.data_type='RGBA'; w.inputs[7].default_value=hexc(wear); l.new(colout,w.inputs[6]); l.new(k.outputs[0],w.inputs[0]); colout=w.outputs[2]
        l.new(colout,b.inputs['Base Color'])
        if bump:
            bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.01; l.new(no.outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal'])
    return m
def wood(c1,c2,axis=0,rough=.5,scale=1.0,coat=.0):
    key=('wood',c1,c2,axis,rough,scale)
    if key in MATS: return MATS[key]
    m,n,l,b=newmat('wood'); MATS[key]=m; tc=n.new('ShaderNodeTexCoord'); oi=n.new('ShaderNodeObjectInfo'); ad=n.new('ShaderNodeVectorMath'); l.new(tc.outputs['Object'],ad.inputs[0]); mu=n.new('ShaderNodeVectorMath'); mu.operation='SCALE'; mu.inputs[0].default_value=(9,7,5); l.new(oi.outputs['Random'],mu.inputs['Scale']); l.new(mu.outputs[0],ad.inputs[1])
    mp=n.new('ShaderNodeMapping'); s=[14*scale]*3; s[axis]=1.1*scale; mp.inputs['Scale'].default_value=s; l.new(ad.outputs[0],mp.inputs[0])
    a=n.new('ShaderNodeTexNoise'); a.inputs['Scale'].default_value=1.4; a.inputs['Detail'].default_value=10; a.inputs['Roughness'].default_value=.68; a.inputs['Distortion'].default_value=1.2; l.new(mp.outputs[0],a.inputs['Vector'])
    r=n.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=.33; e[0].color=hexc(c1); e[1].position=.68; e[1].color=hexc(c2); l.new(a.outputs[0],r.inputs[0])
    hv=n.new('ShaderNodeHueSaturation'); rg=n.new('ShaderNodeMapRange'); rg.inputs[3].default_value=.72; rg.inputs[4].default_value=1.15; l.new(oi.outputs['Random'],rg.inputs[0]); l.new(rg.outputs[0],hv.inputs['Value']); l.new(r.outputs[0],hv.inputs['Color']); l.new(hv.outputs[0],b.inputs['Base Color'])
    b.inputs['Roughness'].default_value=rough; b.inputs['Coat Weight'].default_value=coat; bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.25; bp.inputs['Distance'].default_value=.004; l.new(a.outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal']); return m
def brick(c1,c2,mortar,scale=1,rough=.85,bw=.5,rh=.25,rot=(0,0,0),bump=.6,ms=.018):
    m,n,l,b=newmat('brick'); tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value=rot; l.new(tc.outputs['Object'],mp.inputs[0]); t=n.new('ShaderNodeTexBrick'); l.new(mp.outputs[0],t.inputs['Vector'])
    t.inputs['Color1'].default_value=hexc(c1); t.inputs['Color2'].default_value=hexc(c2); t.inputs['Mortar'].default_value=hexc(mortar); t.inputs['Scale'].default_value=scale; t.inputs['Mortar Size'].default_value=ms; t.inputs['Mortar Smooth'].default_value=.2; t.inputs['Brick Width'].default_value=bw; t.inputs['Row Height'].default_value=rh
    no=n.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=3; no.inputs['Detail'].default_value=9; l.new(tc.outputs['Object'],no.inputs['Vector']); mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=.75; r=n.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.3; r.color_ramp.elements[0].color=(.35,.33,.3,1); r.color_ramp.elements[1].position=.65; l.new(no.outputs[0],r.inputs[0]); l.new(t.outputs[0],mx.inputs[6]); l.new(r.outputs[0],mx.inputs[7]); l.new(mx.outputs[2],b.inputs['Base Color'])
    b.inputs['Roughness'].default_value=rough; ma=n.new('ShaderNodeMath'); ma.operation='MULTIPLY_ADD'; ma.inputs[1].default_value=-1; l.new(t.outputs['Fac'],ma.inputs[0]); nn=n.new('ShaderNodeTexNoise'); nn.inputs['Scale'].default_value=30; nn.inputs['Detail'].default_value=6; l.new(tc.outputs['Object'],nn.inputs['Vector']); l.new(nn.outputs[0],ma.inputs[2]); bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.012; l.new(ma.outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal']); return m
def img(path,emit=0,rough=.5,col=1):
    key=('img',path,emit,rough); 
    if key in MATS: return MATS[key]
    m,n,l,b=newmat('img'); MATS[key]=m; t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.join(HERE,'tex',path)); 
    if emit: b.inputs['Base Color'].default_value=(0.01,.01,.01,1); l.new(t.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=emit; b.inputs['Roughness'].default_value=.12
    else: l.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough
    return m
# ---- геометрия
def empty(loc=(0,0,0),rot=(0,0,0),par=None,s=1):
    e=bpy.data.objects.new('g',None); bpy.context.scene.collection.objects.link(e); e.location=loc; e.rotation_euler=rot; e.scale=(s,s,s) if not isinstance(s,tuple) else s; e.parent=par; return e
def put(me,mat,loc=(0,0,0),rot=(0,0,0),par=None,bev=0,seg=3,ang=32):
    o=bpy.data.objects.new('o',me); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=rot; o.parent=par
    if mat: me.materials.append(mat)
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(ang))
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=seg; b.limit_method='ANGLE'; b.angle_limit=math.radians(ang); b.harden_normals=True
    return o
def _bm(f):
    bm=bmesh.new(); f(bm); me=bpy.data.meshes.new('m'); bm.to_mesh(me); bm.free(); return me
def box(sx,sy,sz,mat,loc=(0,0,0),rot=(0,0,0),par=None,bev=None,seg=3,taper=None):
    def f(bm):
        bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            t=1 if not taper or v.co.z<0 else taper
            tx,ty=(t if isinstance(t,tuple) else (t,t)); v.co=Vector((v.co.x*sx*tx,v.co.y*sy*ty,v.co.z*sz))
    if bev is None: bev=min(sx,sy,sz)*.12
    return put(_bm(f),mat,loc,rot,par,bev,seg)
def cyl(r,h,mat,loc=(0,0,0),rot=(0,0,0),par=None,bev=None,n=32,r2=None):
    if bev is None: bev=min(r,h)*.12
    return put(_bm(lambda bm:bmesh.ops.create_cone(bm,cap_ends=True,segments=n,radius1=r,radius2=r if r2 is None else r2,depth=h)),mat,loc,rot,par,bev,3,40)
def ball(r,mat,loc=(0,0,0),par=None,s=(1,1,1),rot=(0,0,0),n=32):
    o=put(_bm(lambda bm:bmesh.ops.create_uvsphere(bm,u_segments=n,v_segments=n//2,radius=r)),mat,loc,rot,par,0); o.scale=s; return o
def lathe(prof,mat,loc=(0,0,0),rot=(0,0,0),par=None,n=40,ang=35,a0=0,a1=2*math.pi):
    full=abs(a1-a0-2*math.pi)<1e-6; vs=[];fs=[];k=n if full else n+1
    for i in range(k):
        a=a0+(a1-a0)*i/n
        for r,z in prof: vs.append((r*math.cos(a),r*math.sin(a),z))
    p=len(prof)
    for i in range(n):
        j=(i+1)%k
        for q in range(p-1): fs.append((i*p+q,j*p+q,j*p+q+1,i*p+q+1))
    me=bpy.data.meshes.new('l'); me.from_pydata(vs,[],fs); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); return put(me,mat,loc,rot,par,0,3,ang)
def torus(R_,r,mat,loc=(0,0,0),rot=(0,0,0),par=None,n=48,m=14):
    return lathe([(R_+r*math.cos(2*math.pi*i/m),r*math.sin(2*math.pi*i/m)) for i in range(m+1)],mat,loc,rot,par,n,80)
def poly(pts,h,mat,loc=(0,0,0),rot=(0,0,0),par=None,bev=.0,seg=3):
    def f(bm):
        vs=[bm.verts.new((x,y,-h/2)) for x,y in pts]; fc=bm.faces.new(vs); r=bmesh.ops.extrude_face_region(bm,geom=[fc]); bmesh.ops.translate(bm,verts=[v for v in r['geom'] if isinstance(v,bmesh.types.BMVert)],vec=(0,0,h)); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return put(_bm(f),mat,loc,rot,par,bev,seg)
def tube(pts,r,mat,par=None,smooth=True,loc=(0,0,0),rot=(0,0,0),cyc=False):
    cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=5; cu.resolution_u=14; cu.use_fill_caps=True
    if smooth:
        s=cu.splines.new('BEZIER'); s.bezier_points.add(len(pts)-1)
        for p,q in zip(s.bezier_points,pts): p.co=q; p.handle_left_type=p.handle_right_type='AUTO'
        s.use_cyclic_u=cyc
    else:
        s=cu.splines.new('POLY'); s.points.add(len(pts)-1)
        for p,q in zip(s.points,pts): p.co=tuple(q)+(1,)
    o=bpy.data.objects.new('t',cu); bpy.context.scene.collection.objects.link(o); cu.materials.append(mat); o.parent=par; o.location=loc; o.rotation_euler=rot; return o
def bend(pts,rad,k=6):
    out=[Vector(pts[0])]
    for a,b,c in zip(pts,pts[1:],pts[2:]):
        a,b,c=Vector(a),Vector(b),Vector(c); u=(a-b).normalized()*rad; w=(c-b).normalized()*rad
        for i in range(k+1): t=i/k; out.append((b+u)*(1-t)**2+b*2*t*(1-t)+(b+w)*t*t)
    out.append(Vector(pts[-1])); return out
def plane(w,h,mat,loc=(0,0,0),rot=(0,0,0),par=None):
    me=bpy.data.meshes.new('p'); me.from_pydata([(-w/2,0,-h/2),(w/2,0,-h/2),(w/2,0,h/2),(-w/2,0,h/2)],[],[(0,1,2,3)]); uv=me.uv_layers.new()
    for i,c in enumerate([(0,0),(1,0),(1,1),(0,1)]): uv.data[i].uv=c
    return put(me,mat,loc,rot,par)
def corr(L,H,mat,loc=(0,0,0),rot=(0,0,0),par=None,p=.28,d=.036,t=.004):
    pr=[];x=0
    while x<L: pr+=[(x,0),(x+p*.3,0),(x+p*.5,d),(x+p*.8,d)]; x+=p
    pr=[(min(a,L),b) for a,b in pr]+[(L,0)]
    vs=[];fs=[]
    for a,b in pr: vs+=[(a-L/2,b,0),(a-L/2,b,H)]
    for i in range(len(pr)-1): fs.append((2*i,2*i+2,2*i+3,2*i+1))
    me=bpy.data.meshes.new('co'); me.from_pydata(vs,[],fs); o=put(me,mat,loc,rot,par,0,3,20); s=o.modifiers.new('s','SOLIDIFY'); s.thickness=t; return o
# ---- свет, камера, кадр
def area(loc,at,size,power,col='#ffffff',sy=None,spread=180):
    d=bpy.data.lights.new('a','AREA'); d.energy=power; d.color=hexc(col)[:3]; d.size=size; d.spread=math.radians(spread)
    if sy: d.shape='RECTANGLE'; d.size_y=sy
    o=bpy.data.objects.new('a',d); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(at)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); return o
def point(loc,power,col='#ffffff',r=.05,par=None):
    d=bpy.data.lights.new('p','POINT'); d.energy=power; d.color=hexc(col)[:3]; d.shadow_soft_size=r; o=bpy.data.objects.new('p',d); bpy.context.scene.collection.objects.link(o); o.location=loc; o.parent=par; return o
def spot(loc,at,power,col='#ffffff',ang=60,blend=.6,r=.05):
    d=bpy.data.lights.new('s','SPOT'); d.energy=power; d.color=hexc(col)[:3]; d.spot_size=math.radians(ang); d.spot_blend=blend; d.shadow_soft_size=r; o=bpy.data.objects.new('s',d); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(at)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); return o
def cam(loc,at,lens=24,dof=None,f=4,roll=0):
    c=bpy.data.cameras.new('c'); c.lens=lens; o=bpy.data.objects.new('c',c); bpy.context.scene.collection.objects.link(o); o.location=loc; q=(Vector(at)-Vector(loc)).to_track_quat('-Z','Y'); o.rotation_euler=(q@Euler((0,0,roll)).to_quaternion()).to_euler(); bpy.context.scene.camera=o
    if dof: c.dof.use_dof=True; c.dof.focus_distance=dof; c.dof.aperture_fstop=f
    return o
def world(col,k=1,top=None):
    w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; w.use_nodes=True; n=w.node_tree.nodes; l=w.node_tree.links; b=n['Background']; b.inputs[0].default_value=hexc(col); b.inputs[1].default_value=k
    if top:
        tc=n.new('ShaderNodeTexCoord'); s=n.new('ShaderNodeSeparateXYZ'); l.new(tc.outputs['Generated'],s.inputs[0]); r=n.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.0; r.color_ramp.elements[1].position=1
        for i,(p,c) in enumerate(top): 
            e=r.color_ramp.elements[i] if i<2 else r.color_ramp.elements.new(p); e.position=p; e.color=hexc(c)
        l.new(s.outputs[2],r.inputs[0]); l.new(r.outputs[0],b.inputs[0])
def render(path,w=1920,h=1080,spp=64,exp=0,look='AgX - Medium High Contrast',bounces=6):
    s=bpy.context.scene; s.render.engine='CYCLES'; c=s.cycles; c.device='CPU'; c.samples=spp; c.use_adaptive_sampling=True; c.adaptive_threshold=.03; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.max_bounces=bounces; c.diffuse_bounces=min(4,bounces); c.glossy_bounces=3; c.transmission_bounces=4; c.sample_clamp_indirect=6; c.caustics_reflective=c.caustics_refractive=False
    s.render.resolution_x=w; s.render.resolution_y=h; s.view_settings.view_transform='AgX'; s.view_settings.look=look; s.view_settings.exposure=exp; s.render.filepath=path; s.render.image_settings.file_format='PNG'; s.render.threads_mode='AUTO'; bpy.ops.render.render(write_still=True)
