"""Лицо отдельными деталями: глаза, веки, брови, рты. Начало координат: середина глаза; рот — точка на лице."""
from bodies import *
from math import pi
ER=.13
def dome(r,a0,a1,rings,n=22,col=None,sq=1):
    """Часть шара с полюсом вперёд (-Y): кольца по углам дают ровный край зрачка."""
    vs=[];fs=[];cs=[]
    ang=[a0+(a1-a0)*i/rings for i in range(rings+1)] if not hasattr(rings,'__len__') else rings
    for a in ang:
        a=math.radians(a)
        for i in range(n): b=2*pi*i/n; vs.append((r*math.sin(a)*math.cos(b),-r*math.cos(a),r*math.sin(a)*math.sin(b)*sq))
    for q in range(len(ang)-1):
        for i in range(n): j=(i+1)%n; fs.append((q*n+i,q*n+j,(q+1)*n+j,(q+1)*n+i)); cs.append((ang[q]+ang[q+1])/2)
    me=bpy.data.meshes.new('d'); me.from_pydata(vs,[],fs); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); C=Vector((0,0,0))
    def face(p): c=p.center; a=math.degrees(math.acos(max(-1,min(1,-c.y/c.length)))); return col(a) if col else (1,1,1)
    return raw(me,1,face)
from math import pi
def spark(x,z,r=.024,R_=ER): 
    y=-math.sqrt(max(R_*R_-x*x-z*z,0)); return hard(ball(r,None,(x,y,z),s=(1,.5,1),rot=(0,0,x*5),n=10),(1,1,1))
@part
def eye(): return [dome(ER,0,0,[0,13,27,30,42,62,85,120],col=lambda a:INK if a<28 else (.55,.55,.55) if a<30.1 else (1,1,1)),spark(.035,.042)]
@part
def eye_slit(): return [dome(ER,0,0,[0,20,40,44,62,85,120],col=lambda a:(1,1,1) if a<41 else (.25,.18,.1) if a<45 else (.93,.93,.9)),hard(ball(1,None,(0,-.104,0),s=(.026,.032,.082),n=12),INK),spark(.045,.05,.02)]
@part
def eye_dot(): return [dome(.085,0,0,[0,40,80,120],n=16,col=lambda a:INK),spark(.025,.035,.02,.085)] # бусина: мышь, краб, насекомые
@part
def eye_bot(): return [Clay(.012,300).cyl((0,-.02,0),.145,.12,.03,DK,rot=(pi/2,0,0)).cyl((0,-.1,0),.108,.08,.01,cut=True,rot=(pi/2,0,0),k=.012)]
@part
def eye_bot_2(): return [dome(.104,0,0,[0,20,45,70,88],n=18,sq=1)] # светится
@part
def eye_hole(): return [Clay(.014,260).ball((0,.01,0),(.135,.07,.145),(.05,.035,.05)),dome(.05,0,0,[0,40,85,120],n=12)] # череп: уголёк в глазнице
def shell(R_,r,a1,rings,n=22,back=False):
    """Скорлупа-веко: наружный и внутренний купол полюсом вверх и круглая кромка."""
    pr=[(R_*math.sin(a),R_*math.cos(a)) for a in [math.radians(a1)*i/rings for i in range(rings+1)]]; m=(R_+r)/2; h=(R_-r)/2; A=math.radians(a1)
    pr+=[(m*math.sin(A)+h*(math.cos(b)*math.sin(A)+math.sin(b)*math.cos(A)),m*math.cos(A)+h*(math.cos(b)*math.cos(A)-math.sin(b)*math.sin(A))) for b in(pi/4,pi/2,3*pi/4)]
    pr+=[(r*math.sin(a),r*math.cos(a)) for a in [A*i/3 for i in range(3,0,-1)]]
    return lathe(pr,None,n=n,ang=60)
@part
def lid(): return [hard(shell(.15,.133,90,5,17))]
@part
def low(): o=shell(.148,.133,72,4,17); o.rotation_euler=(pi,0,0); return [hard(o)]
@part(pair=1)
def brow(): return Clay(.013,170).path([(-.15,.0,-.015),(-.02,-.03,.02),(.15,.03,.035)],[.052,.045,.02],k=.02)
@part(pair=1)
def brow_bush(): return Clay(.013,340).path([(-.16,.0,-.015),(-.02,-.03,.02),(.16,.03,.03)],[.07,.062,.035],k=.02).cap((.1,0,.05),(.2,.04,.09),.03,.01,k=.02).cap((-.05,-.03,.06),(-.02,-.03,.11),.03,.01,k=.02)
def lips(pts,teeth=(),tongue=None,rim=.022,bow=.42,fill=GUM,down=()):
    """Рот: тёмная чаша с кромкой, зубы вписаны в контур."""
    out=[Clay(.013,300).slab(pts,(0,0,0),.05,.012,INK,grow=rim,bow=bow).slab(pts,(0,-.03,0),.03,.005,cut=True,bow=bow,k=.008).slab(pts,(0,-.004,0),.03,.004,fill,bow=bow,k=.004)]
    if tongue: out.append(Clay(.013,140).ball((tongue[0],-.022,tongue[1]),(tongue[2],.03,tongue[2]*.62),TNG).slab(pts,(0,-.03,0),.2,.01,only=True,bow=bow,k=.008))
    for x,z,w,h in teeth: out.append(Clay(.0105,44).box((x,-.024+x*x*1.15,z),(w,.03,h),.012,BONE,rot=(0,0,x*2)).slab(pts,(0,-.02,0),.3,.004,only=True,bow=bow,k=.008))
    for x,z,w,h in down: out.append(hard(cyl(w/2,h,None,(x,-.028+x*x*1.15,z),r2=.003,n=8,bev=0) if h>0 else cyl(w/2,-h,None,(x,-.028+x*x*1.15,z),(pi,0,0),r2=.003,n=8,bev=0),BONE))
    return out
def row(n,w,z,h,x0=0): return [(x0+(i-(n-1)/2)*w,z,w*.93,h) for i in range(n)]
@part
def mouth_grin(): return lips([(-.2,.03),(-.1,.0),(.05,-.0),(.2,.06),(.235,.1),(.2,-.02),(.1,-.1),(-.05,-.105),(-.16,-.05)],row(6,.072,.02,.075,.0)+[(.19,.055,.05,.07)])
@part
def mouth_open(): return lips([(-.15,.07),(0,.085),(.15,.07),(.17,-.02),(.12,-.14),(0,-.175),(-.12,-.14),(-.17,-.02)],row(5,.066,.065,.06),(0,-.14,.1))
@part
def mouth_grit(): return lips([(-.19,.05),(0,.06),(.19,.05),(.2,-.03),(.12,-.075),(-.12,-.075),(-.2,-.03)],row(6,.066,.035,.058)+row(6,.066,-.035,.058))
@part
def mouth_smile(): return lips([(-.25,.1),(-.13,.035),(0,.015),(.13,.035),(.25,.1),(.21,-.02),(.11,-.11),(0,-.135),(-.11,-.11),(-.21,-.02)],[(x,.02+abs(x)*.3-.02,.064,.085) for x in(-.198,-.132,-.066,0,.066,.132,.198)],(0,-.12,.08))
@part
def mouth_flat(): return Clay(.012,220).path([(-.15,.02,-.02),(-.08,-.005,.02),(0,-.01,-.015),(.08,-.005,.02),(.15,.02,-.02)],.021,INK,k=.01)
@part
def fangs(): return [hard(cyl(.03,.12,None,(x*.1,-.0,-.02),(pi,0,0),r2=.004,n=9,bev=0),BONE) for x in(-1,1)]
