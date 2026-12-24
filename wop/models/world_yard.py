"""Двор и город. Крупное — в стадах (scale=1), мелкие вещи — в метрах."""
from world_base import *
asph=lambda:M('#3d4045',.88,0,.3,.5,bump=.0)
def sector(g,kind):
    """Клин площадки в 45°, серединой к −Y (к зрителю)."""
    R0,R1=8.9,26; a0,a1=-PI/2-PI/8,-PI/2+PI/8; n=8
    def ring_(r0,r1,z0,z1,m,x0=a0,x1=a1,k=n): 
        vs=[];fs=[]
        for i in range(k+1): a=x0+(x1-x0)*i/k; c,s=math.cos(a),math.sin(a); vs+=[(r0*c,r0*s,z1),(r1*c,r1*s,z1),(r1*c,r1*s,z0)]
        for i in range(k): j=i*3; fs+=[(j,j+1,j+4,j+3),(j+1,j+2,j+5,j+4)]
        me=bpy.data.meshes.new('s'); me.from_pydata(vs,[],fs); return put(me,m,par=g,ang=30)
    ring_(R0,17,1.0,1.2,asph()); ring_(17,24.6,1.0,1.2,M('#45484d',.86,0,.3,.6)); ring_(24.6,R1,0,1.2,M('#8d8a83',.85,0,.25,.7))
    y=M('#d9a51e',.7,0,.3,1.2); w=M('#d6d3c8',.75,0,.3,1.2); ring_(22.7,23.5,1.19,1.215,y); ring_(16.4,16.9,1.19,1.212,w); [ring_(12,12.35,1.19,1.212,w,a0+PI/4*i/4+.02,a0+PI/4*(i+.5)/4+.02,2) for i in range(4)]
    [box(.12,4.6,.03,M('#2c2e31',.9),((i-1.5)*2.5,-20+(i%2),1.2),(0,0,(i-1.5)*.1),g,bev=0) for i in range(4)]
    lt=M('#59c8ff',emit=6,var=0); [cyl(.22,.12,lt,(math.cos(a)*25.3,math.sin(a)*25.3,1.24),par=g,n=8,bev=0) for a in(a0+PI/16,-PI/2+ .0001,a1-PI/16)] if kind else None
    [cyl(.32,.1,M('#2a2d31',.5,.6),(math.cos(a)*25.3,math.sin(a)*25.3,1.2),par=g,n=8,bev=0) for a in(a0+PI/16,-PI/2,a1-PI/16)] if kind else None
    if kind==0: # проход: ступени
        for i in range(2): box(9,1.1,.4*(2-i),M('#8d8a83',.85,0,.25,.7),(0,-26.2-i*1.0,.2*(2-i)),par=g,bev=.03)
        [box(9,.12,.06,y,(0,-26.72-i*1.0,.4*(2-i)),par=g,bev=0) for i in range(2)]
    if kind==1: # борт с канатами
        st=M('#c9ccce',.35,.8,.12,2,wear='#eef0f1',wearw=.02); rd=M('#c5301f',.5,0,.12,2)
        for a in(a0+.03,-PI/2,a1-.03): x,y_=math.cos(a)*25.6,math.sin(a)*25.6; cyl(.2,3.2,st,(x,y_,2.7),par=g,n=10,bev=0); box(.75,.75,1.5,rd,(x,y_,3.1),(0,0,a),g,bev=.12)
        for z,m in((2.3,rd),(3.0,M('#e9e4d8',.6)),(3.7,rd)): tube([(math.cos(a0+(a1-a0)*i/8)*25.6,math.sin(a0+(a1-a0)*i/8)*25.6,z) for i in range(9)],.09,m,g,False)
@model(1024,scale=1,ao=2,curve=0)
def pad_step(g): sector(g,0)
@model(1024,scale=1,ao=2,curve=0)
def pad_rope(g): sector(g,1)
@model(1024,scale=1,ao=2)
def pad_mid(g):
    lathe([(0,1.2),(9,1.2),(9,1.0)],asph(),par=g,n=40,ang=30); y=M('#d9a51e',.7,0,.3,1.2); w=M('#dedbd0',.72,0,.3,1.2); lathe([(8.0,1.2),(8.0,1.215),(8.7,1.215),(8.7,1.2)],y,par=g,n=40)
    [box(1.3,9,.03,w,(x,0,1.205),par=g,bev=0) for x in(-2.5,2.5)]; box(4,1.3,.03,w,(0,0,1.205),par=g,bev=0); box(2.6,.7,.03,y,(5.2,-4,1.205),par=g,bev=0)
@model(1024,scale=1,ao=1.4)
def ring(g):
    """Малое кольцо 24×14: настил на стойках, канаты с трёх сторон, вход от базы (−Y в Blender — к зрителю у базы)."""
    W,D=24,14; h=.0; mt=M('#2b5f6b',.8,0,.2,1.2,bump=.1); ed=M('#1f2226',.5,.4,.2,2,wear='#7d8388',wearw=.02); box(W+1,D+1,.55,ed,(0,0,-.29),par=g,bev=.08); box(W-.6,D-.6,.1,mt,(0,0,-.05),par=g,bev=0); w=M('#d9d3c0',.8,0,.2,2); [box(W-2,.18,.02,w,(0,s*(D/2-1),.005),par=g,bev=0) for s in(-1,1)]; [box(.18,D-2,.02,w,(s*(W/2-1),0,.005),par=g,bev=0) for s in(-1,0,1)]; torus(2.2,.1,w,(0,0,.0),par=g,n=28,m=4)
    st=M('#c9ccce',.35,.8,.12,2); rd=M('#d9622b',.5,0,.12,2); bl=M('#2f8f97',.5,0,.12,2)
    for x,y in((-1,-1),(1,-1),(-1,1),(1,1)): cyl(.2,3.2,st,(x*W/2,y*D/2,1.5),par=g,n=10,bev=0); box(.8,.8,1.7,rd if x<0 else bl,(x*W/2,y*D/2,2.0),(0,0,PI/4),g,bev=.12)
    for z,m in((1.1,rd),(1.9,w),(2.7,rd)):
        tube([(-W/2,D/2,z),(W/2,D/2,z)],.08,m,g,False); [tube([(s*W/2,-D/2,z),(s*W/2,D/2,z)],.08,m,g,False) for s in(-1,1)]
    [glow(g,W-1,.12,(0,s*(D/2+.505),-.2),'#ff8b3d' if s<0 else '#59c8ff',(0,0,0 if s<0 else PI)) for s in(-1,1)]
@model(1024,scale=1,ao=2)
def stand(g):
    """Трибуна: дуга 54° серединой к −Y, внутренний радиус 29,4; сиденья на 1,5 и 3."""
    w=wood('#5a3f26','#a87c4c',axis=0,rough=.6,scale=.3); m=M('#4a4f55',.45,.7,.2,2,wear='#b0b5b9',wearw=.02); n=6; A=math.radians(54)
    for i in range(n):
        a=-PI/2+A*((i+.5)/n-.5)+0; q=empty((0,0,0),(0,0,a+PI/2),g)
        for r,z in((31,1.5),(34,3.0)):
            L=2*r*math.tan(A/n/2)*1.02+.1; [box(L,.72,.16,w,(0,-(r-.4+k*.8),z-.08),par=q,bev=.02) for k in(0,1)]
            box(L,.5,.1,w,(0,-(r-1.5),z-.95 if z>2 else .3),par=q,bev=0) if z>2 else None
        L=2*29.6*math.tan(A/n/2)+.1; 
    for i in range(n+1):
        a=-PI/2+A*(i/n-.5); q=empty((0,0,0),(0,0,a+PI/2),g); box(.18,5.8,.18,m,(0,-32.6,1.15),(-.46,0,0),q,bev=0); [box(.18,.18,z,m,(0,-r,z/2),par=q,bev=0) for r,z in((30.4,1.3),(33.4,2.8),(35.2,5.0))]; box(.16,5,.16,m,(0,-32.8,.12),par=q,bev=0)
    for z in(3.9,5.0): tube([(math.cos(-PI/2+A*(i/n-.5))*35.2,math.sin(-PI/2+A*(i/n-.5))*35.2,z) for i in range(n+1)],.09,m,g,False)
@model(512,scale=1,ao=1.4)
def mast(g):
    m=M('#4a4f55',.45,.7,.2,2,wear='#b0b5b9',wearw=.02); H=17; box(2.4,2.4,.5,M('#8d8a83',.85,0,.2,1),(0,0,.25),par=g,bev=.05)
    for x in(-.5,.5):
        for y in(-.5,.5): box(.18,.18,H,m,(x,y,H/2),par=g,bev=0)
    for i in range(9): z=.9+i*1.85; [box(1.2,.1,.1,m,(0,s*.5,z),(0,0,0),g,bev=0) for s in(-1,1)]; [box(.1,1.2,.1,m,(s*.5,0,z),par=g,bev=0) for s in(-1,1)]; box(.1,.1,2.1,m,(0,-.5,z+.9),(0,.5*(-1)**i,0),g,bev=0)
    q=empty((0,-.4,H),(-.42,0,0),g); box(5.4,.25,3.4,m,(0,.3,0),par=q,bev=0) if 0 else None; [box(5.2,.16,.16,m,(0,.2,z),par=q,bev=0) for z in(-.9,.9)]
    for x in(-1.8,0,1.8):
        for z in(-.9,.9): box(1.5,.7,1.4,P()['dark'],(x,-.1,z),par=q,bev=.05); glow(q,1.25,1.15,(x,-.455,z),'#fff1cf')
    light('beam',(0,-1.2,H-.4),g)
@model(1024,scale=1,ao=2)
def bigscreen(g):
    """Большой экран 28×14 на фермах, низ экрана на 9; лицом −Y."""
    m=M('#3a3f45',.45,.7,.2,2,wear='#a5aaae',wearw=.02); d=P()['blk']; W,H,z=28,14,16; box(W+1,1.2,H+1,d,(0,.6,z),par=g,bev=.12); screen('main',W,H,(0,-.06,z),par=g)
    for x in(-11,11):
        for dx in(-.8,.8): [box(.28,.28,24,m,(x+dx,1.6+y,12),par=g,bev=0) for y in(0,1.6)]
        for i in range(8): box(.16,.16,3.5,m,(x,1.6,1.8+i*3),(0,.52*(-1)**i,0),g,bev=0); box(.16,1.6,.16,m,(x-.8,2.4,1+i*3),par=g,bev=0)
        box(3.4,5,.6,M('#8d8a83',.85,0,.2,1),(x,2.4,.3),par=g,bev=.05); box(.24,.24,16,m,(x,6,7),(.52,0,0),g,bev=0)
    [box(W+1,.3,.3,m,(0,2.4,zz),par=g,bev=0) for zz in(9.5,16,22.8)]; box(W+3,1.8,.2,m,(0,-.4,8.2),par=g,bev=0) ; [glow(g,W+1,.14,(0,-.02,zz),'#ff8b3d') for zz in(z-H/2-.35,z+H/2+.35)]
    for i in range(5): x=-10+i*5; box(.14,2.2,.14,m,(x,-.9,24),(.25,0,0),g,bev=0); box(1.6,.6,.7,d,(x,-2,23.7),(-.7,0,0),g,bev=.04); glow(g,1.4,.5,(x,-1.99,23.3),'#fff1cf',(.9,0,0))
    [box(2.2,1.4,3.6,d,(s*(W/2+2.0),.6,13+k*3.7),par=g,bev=.08) for s in(-1,1) for k in range(2)]; [cyl(.8,.1,M('#4a4f55',.6),(s*(W/2+2.0),-.12,12.3+k*3.7),(PI/2,0,0),g,n=16,bev=0) for s in(-1,1) for k in range(2)]
@model(1024,ao=.6)
def stall(g):
    """Лавка торговца: тележка с занавесом, старый монитор мигает зелёным."""
    p=P(); w=wood('#33241a','#6f4c30',axis=0,rough=.75); w2=wood('#33241a','#6f4c30',axis=2,rough=.75); W=2.1; [box(W,.05,.13,w,(0,-.36,.4+i*.145),par=g,bev=.006) for i in range(4)]; [box(.05,.7,.55,w2,(s*(W/2-.02),0,.62),par=g,bev=0) for s in(-1,1)]; box(W+.1,.86,.05,wood('#4a3322','#8f6440',axis=0,rough=.6),(0,-.03,.96),par=g,bev=.008); [cyl(.2,.07,p['rub'],(s*.75,-.44,.2),(PI/2,0,0),g,n=18) for s in(-1,1)]; [cyl(.09,.08,p['steel'],(s*.75,-.445,.2),(PI/2,0,0),g,n=12,bev=0) for s in(-1,1)]
    [box(.05,.05,2.3,w2,(s*(W/2),y,1.2),par=g,bev=0) for s in(-1,1) for y in(-.4,.42)]; cl=M('#4a2f6b',.9,0,.2,14,bump=.2); cd=M('#2b1c42',.9,0,.2,14,bump=.2); n=14
    for i in range(n): x=-W/2-.05+(W+.1)*(i+.5)/n; box((W+.1)/n+.004,1.15,.02,cl if i%2 else cd,(x,-.1,2.36),(.22,0,0),g,bev=0); box((W+.1)/n-.01,.012,.2,cl if i%2 else cd,(x,-.665,2.15),par=g,bev=0,taper=1)
    for i in range(10): x=-W/2+.1+i*.21; box(.2,.05,1.35,cd,(x,.42+.02*(i%2),1.62),(0,0,.25*(-1)**i),g,bev=0)
    m=empty((-.62,.0,.985),(0,0,.15),g); b=M('#8f8a78',.55,0,.14,6,wear='#d9d2b8',wearw=.006); box(.5,.42,.42,b,(0,.05,.23),par=m,bev=.03); box(.4,.02,.32,p['blk'],(0,-.165,.25),par=m,bev=.02); screen('main',.36,.27,(0,-.179,.25),par=m); glow(m,.34,.25,(0,-.1765,.25),'#1fbf5c'); [tube([(s*.05,.05,.44),(s*.22,.05,.8)],.005,p['steel'],m,False) for s in(-1,1)]
    r=random.Random(8)
    for i in range(5): x=-.15+i*.19; h=.17+.05*(i%2); lathe([(.055,0),(.06,.02),(.06,h-.03),(.04,h)],glass(['#9affc8','#ffb0e0','#a8d8ff','#ffe39a','#c9a8ff'][i],.3),(x,.1,.985),par=g,n=12); cyl(.045,.03,p['dark'],(x,.1,1.0+h),par=g,n=10,bev=0); ball(.035,M(['#3fff9a','#ff4fa0','#59a6ff','#ffcf5a','#a06bff'][i],emit=6,var=0),(x,.1,1.06),g,n=8)
    [box(.13,.09,.012,M(q,.4,.1,.1),(.0+i*.2,-.22,.995),(0,0,r.uniform(-.4,.4)),g,bev=0) for i,q in enumerate(('#1a1b1e','#c5301f','#1f66c8','#1a1b1e','#2f8f6a'))]; tube([(-.9,-.6,2.1),(-.9,-.6,1.8)],.006,p['rub'],g,False); q=empty((-.9,-.6,1.7),(0,0,0),g); cyl(.05,.14,glass('#ffe0a0',.3),par=q,n=8,bev=0); ball(.035,M('#ffb04a',emit=8,var=0),(0,0,0),q,n=8); cyl(.055,.02,p['blk'],(0,0,.08),par=q,n=8,bev=0); light('lamp',(-.9,-.7,1.7),g); pic(g,'warn',.24,.24,(.55,-.389,.62),(0,-.1,0))
@model(1024,scale=1,ao=2)
def vent(g):
    """Большая вентиляция: корпус 9×7×7 с двумя вытяжками и коробом."""
    m=rusty('#a3aaa8','#6b4632',.35,.64); d=P()['dark']; box(9,7,5.6,m,(0,0,3.2),par=g,bev=.12); [box(1,7.2,.5,d,(x,0,.25),par=g,bev=0) for x in(-3.4,3.4)]; pic(g,'louver',6,3.6,(-.6,-3.52,3.2)); box(1.5,.1,3.2,m,(3.5,-3.52,3.1),par=g,bev=.02); box(.14,.2,.6,d,(3.0,-3.62,3.1),par=g,bev=0); [box(9.04,.06,.16,d,(0,-3.5,z),par=g,bev=0) for z in(.9,5.6)]
    for i,x in enumerate((-2.2,2.2)): lathe([(1.7,0),(1.7,1.0),(1.55,1.0),(1.55,.1)],m,(x,.2,6),par=g,n=20); b=part(f'spin{i+1}',(x,.2,6.7),g); pic(b,'fan',3.1,3.1,(0,0,0),(-PI/2,0,0)); [box(3.2,.08,.08,d,(x,.2,7.0),(0,0,a),g,bev=0) for a in(0,PI/3,2*PI/3)]
    box(4,2.4,2.4,m,(6.4,1.4,3.6),par=g,bev=.08); [box(.2,2.7,2.7,m,(x,1.4,3.6),par=g,bev=0) for x in(5,7,8.3)]; pic(g,'volt',1,1,(3.5,-3.59,4.0))
@model(512,scale=1,ao=1.2)
def duct(g):
    m=rusty('#a3aaa8','#6b4632',.35,.64); box(12,2.2,2.2,m,(0,0,2.4),par=g,bev=.08); [box(.2,2.5,2.5,m,(x,0,2.4),par=g,bev=0) for x in(-6,-3,0,3,6)]; [box(.3,2.4,1.3,P()['dark'],(x,0,.65),par=g,bev=0) for x in(-4.4,4.4)]; pic(g,'louver',1.8,1.8,(-1.5,-1.115,2.4))
@model(1024,scale=1,ao=2)
def tank(g):
    """Водонапорная бочка: 9 в ширину, 21 в высоту."""
    w=wood('#4a3322','#94683f',axis=2,rough=.7,scale=.25); m=rusty('#4a4f55','#6b4632',.4,.6); n=20
    for i in range(n): a=2*PI*i/n; box(2*4.2*math.tan(PI/n)*.98,.24,8.4,w,(math.cos(a)*4.2,math.sin(a)*4.2,13),(0,0,a+PI/2),g,bev=0)
    [torus(4.36,.1,m,(0,0,z),par=g,n=24,m=4) for z in(9.6,11.2,13,14.9,16.4)]; lathe([(4.7,0),(4.75,.2),(.3,3.6),(0,3.7)],m,(0,0,17.1),par=g,n=20,ang=10); cyl(4.3,.5,m,(0,0,8.7),par=g,n=20,bev=0)
    for sx in(-1,1):
        for sy in(-1,1): box(.45,.45,8.6,m,(sx*3,sy*3,4.3),(sy*.03,-sx*.03,0),g,bev=0)
    for s in(-1,1): [box(.16,.16,8.6,m,(0,s*3,4.4),(0,q*.76,0),g,bev=0) for q in(-1,1)]; [box(.16,.16,8.6,m,(s*3,0,4.4),(q*.76,0,0),g,bev=0) for q in(-1,1)]
    cyl(.35,8.6,m,(0,0,4.3),par=g,n=10,bev=0); [box(.1,.1,17,m,(4.7,s*.5,8.6),par=g,bev=0) for s in(-1,1)]; [box(.08,1,.08,m,(4.7,0,.8+i*1.2),par=g,bev=0) for i in range(14)]
    q=empty((0,0,13),(0,0,0),g); d=M('#e9e2cf',.8,0,.2,1); [box(1.7,.05,.42,d,(x,-4.42,z),(0,a,0),q,bev=0) for x,z,a in((-.75,.6,.7),(-.75,-.6,-.7),(1.1,-1.15,0))]
@model(512,scale=1,ao=1)
def antenna(g):
    m=M('#8f9599',.4,.8,.2,2); H=16; box(1.8,1.8,.3,M('#8d8a83',.85),(0,0,.15),par=g,bev=0); cyl(.14,H,m,(0,0,H/2),par=g,n=8,bev=0); [box(.1,.1,3.4,m,(math.cos(a)*.7,math.sin(a)*.7,1.5),(math.sin(a)*.42,-math.cos(a)*.42,0),g,bev=0) for a in(.5,2.6,4.7)]
    for z,n,L in((14.6,7,3.6),(11.2,5,2.8)): box(L*1.5,.1,.1,m,(0,0,z),(0,0,.4),g,bev=0); [box(.06,L*(1-.1*i),.06,m,(math.cos(.4)*(-L*.7+i*L*1.4/(n-1)),math.sin(.4)*(-L*.7+i*L*1.4/(n-1)),z),(0,0,.4),g,bev=0) for i in range(n)]
    q=empty((0,-.3,8.4),(-1.1,0,-.5),g); lathe([(0,-.1),(.9,.18),(1.5,.6),(1.52,.6),(.9,.14)],M('#d9d6cc',.45,.1,.12,2),par=q,n=18); cyl(.05,1.3,m,(0,0,.6),par=q,n=5,bev=0); ball(.16,P()['dark'],(0,0,1.25),q,n=8); ball(.22,M('#ff4030',emit=8,var=0),(0,0,H+.1),g,n=8)
@model(1024,ao=.6)
def laundry(g):
    p=P(); st=p['steel']; W=4.2; [cyl(.03,2.0,st,(s*W/2,0,1.0),par=g,n=8,bev=0) for s in(-1,1)]; [box(.6,.6,.08,M('#8d8a83',.85),(s*W/2,0,.04),par=g,bev=0) for s in(-1,1)]; tube([(-W/2,0,1.95),(0,0,1.86),(W/2,0,1.95)],.007,p['rub'],g); f=lambda c:M(c,.95,0,.14,14,bump=.2); z=1.88
    def cloth_(x,w,h,c,sl=0):
        n=6; vs=[];fs=[]
        for j in(0,1,2):
            for i in range(n+1): vs.append((x-w/2+w*i/n,.03*math.sin(i*1.9+j)*(j+.4),z-h*j/2))
        for j in(0,1):
            for i in range(n): a=j*(n+1)+i; fs.append((a,a+n+1,a+n+2,a+1))
        me=bpy.data.meshes.new('c'); me.from_pydata(vs,[],fs); o=put(me,f(c),par=g,ang=80); s=o.modifiers.new('s','SOLIDIFY'); s.thickness=.012
        if sl: [box(.17,.02,.24,f(c),(x+s_*(w/2+.06),0,z-.16),(0,s_*-.5,0),g,bev=0) for s_ in(-1,1)]
    cloth_(-1.6,.5,.66,'#e9e4d8',1); cloth_(-.8,.52,.7,'#2f7d86',1); [cloth_(.0+i*.2,.13,.34,c) for i,c in enumerate(('#d8432f','#e0a51c'))]; cloth_(.85,.8,.95,'#c9742f'); cloth_(1.62,.48,.62,'#3a4a78',1); [box(.02,.03,.07,M('#d9b878',.7),(x,0,z+.01),par=g,bev=0) for x in(-1.8,-1.4,-1.0,-.6,0,.2,.5,1.2,1.45,1.8)]; q=empty((-.8,-.045,1.52),(0,0,0),g); [box(.16,.008,.03,f('#f0ece2'),(x,0,z_),(0,a,0),q,bev=0) for x,z_,a in((-.04,.05,.7),(-.04,-.05,-.7),(.1,-.1,0))]
@model(512,ao=.4)
def pallet(g):
    w=wood('#5f4730','#a37c50',axis=0,rough=.8); [box(1.1,.12,.025,w,(0,-.4+i*.2,.13),par=g,bev=0) for i in range(5)]; [box(1.1,.1,.025,w,(0,y,.012),par=g,bev=0) for y in(-.4,0,.4)]; [box(.1,.9,.09,wood('#5f4730','#a37c50',axis=1,rough=.8),(x,0,.07),par=g,bev=0) for x in(-.45,0,.45)]
@model(512,ao=.4)
def barrel(g): m=rusty('#2f6fae','#7a4426',.3,.55,.9); lathe([(0,.02),(.28,.0),(.29,.02),(.285,.28),(.3,.3),(.285,.32),(.285,.58),(.3,.6),(.285,.62),(.29,.88),(.27,.9),(.265,.87),(0,.87)],m,par=g,n=20); cyl(.04,.03,P()['steel'],(.15,.05,.885),par=g,n=8,bev=0); pic(g,'volt',.2,.2,(0,-.289,.45))
@model(512,ao=.4)
def crates(g): carton(g,(-.3,0,0),.1,(.6,.5,.45)); carton(g,(.35,.05,0),-.15,(.5,.45,.4)); carton(g,(-.18,.02,.45),-.2,(.45,.38,.34)); toolbox(g,(.36,-.0,.4),.2,'#1f5a7a')
@model(512,scale=1,ao=1)
def hatch(g):
    m=rusty('#8a9190','#6b4632',.4,.6); box(5,5,1.2,M('#8d8a83',.85,0,.2,1),(0,0,.6),par=g,bev=.05); box(4.2,4.2,.24,m,(0,.0,1.3),par=g,bev=.04); box(1.6,.3,.3,P()['dark'],(0,-1.5,1.6),par=g,bev=.04); [box(.4,.6,.3,P()['dark'],(x,2.2,1.4),par=g,bev=0) for x in(-1.3,1.3)]; pic(g,'haz',4.8,.5,(0,-2.505,.75))
@model(1024,scale=1,ao=2)
def lift(g):
    """Лифт-вход 13×11×13: проём спереди 7×9, внутри пусто."""
    c=M('#7a766e',.88,0,.25,.5,bump=0); m=rusty('#7e8a88','#6b4632',.45,.66); W,D,H=13,11,13; [box(3,D,H,c,(s*5,0,H/2),par=g,bev=.08) for s in(-1,1)]; box(7,D,3.7,c,(0,0,H-1.85),par=g,bev=.05); box(7,1,H,c,(0,D/2-.5,H/2),par=g,bev=0); box(W+.8,D+.8,.6,M('#4a4c50',.9),(0,0,H+.3),par=g,bev=.08); box(7,D-1,.3,M('#50565a',.5,.7,.2,2),(0,-.5,.15),par=g,bev=0); [box(.35,.3,9.3,m,(s*3.5,-D/2,4.65),par=g,bev=.04) for s in(-1,1)]; box(7.4,.3,.5,m,(0,-D/2,9.5),par=g,bev=.04)
    [box(1.4,.2,8.9,m,(s*2.9,-D/2+.5,4.6),par=g,bev=.03) for s in(-1,1)]; [box(.1,6,1,m,(s*3.45,0,3.4),par=g,bev=0) for s in(-1,1)]; box(6.8,.1,1,m,(0,D/2-1.05,3.4),par=g,bev=0); glow(g,4,1.0,(0,-.5,9.12),'#fff1cf',(PI/2,0,0)) ; box(1,.2,1.8,P()['dark'],(5.0,-D/2-.08,4.6),par=g,bev=.04); [cyl(.22,.1,M(q,emit=5,var=0),(5.0,-D/2-.2,4.95-i*.7),(PI/2,0,0),g,n=10,bev=0) for i,q in enumerate(('#ffcf5a','#5dff8a'))]; box(3.4,.2,1.3,P()['blk'],(0,-D/2-.12,10.7),par=g,bev=.04); poly([(-.5,-.35),(.5,-.35),(0,.45)],.06,M('#ffab40',emit=6,var=0),(.8,-D/2-.26,10.7),(PI/2,0,0),g); [box(.16,.06,.7,M('#ffab40',emit=6,var=0),(-.9+i*.3,-D/2-.25,10.7),par=g,bev=0) for i in range(2)]; pic(g,'one',3,4.2,(-5,-D/2-.03,4.6)); [box(2,2,2.4,m,(s*3,1,H+1.8),par=g,bev=.06) for s in(-1,1)]; light('lamp',(0,-1,8.4),g)
@model(512,scale=1,ao=1)
def parapet(g):
    c=M('#8a857b',.88,0,.25,.4); box(16,1.4,3.0,c,(0,0,1.5),par=g,bev=.06); box(16,2.0,.35,M('#6b6a68',.8,0,.25,.5),(0,0,3.17),par=g,bev=.05); [box(.5,.2,2.4,c,(x,-.75,1.3),par=g,bev=0) for x in(-7.6,-2.6,2.6,7.6)]
@model(1024,scale=1,ao=2)
def yardsign(g):
    """Вывеска двора: ферма и неоновый кулак-курсор, экран для слов name; лицом −Y, 34 в ширину."""
    m=M('#3a3f45',.45,.7,.2,2,wear='#a5aaae',wearw=.02); W=32; [box(.4,.4,25,m,(x,0,12.5),par=g,bev=0) for x in(-14,-5,5,14)]; [box(W,.3,.35,m,(0,.0,z),par=g,bev=0) for z in(6,11,17.5,24.5)]; [box(.25,.25,13,m,(x,3.2,6),(.5,0,0),g,bev=0) for x in(-14,-5,5,14)]; [box(.2,.2,10.2,m,(s*9.5,0,8.6),(0,q*1.05,0),g,bev=0) for s in(-1,1) for q in(-1,1)]; box(W-4,2.4,.2,m,(0,-1.2,10.6),par=g,bev=0)
    box(25,.5,6,M('#16181d',.4,.4,.1,1),(3.0,-.35,14.3),par=g,bev=.1); screen('name',24,5.2,(3.0,-.65,14.3),par=g); pk,cy,ye=M('#ff3f8e',emit=7,var=0),M('#38e0ff',emit=7,var=0),M('#ffd23c',emit=7,var=0)
    pipe(g,[(-9.6,-.8,11),(15.7,-.8,11),(15.7,-.8,17.6),(-9.6,-.8,17.6),(-9.6,-.8,10.9)],.13,pk,.6); q=empty((-13.2,-.7,14.6),(0,0,0),g); tube([(-1.6,0,2.4),(1.1,0,0),(-1.6,0,-2.4)],.26,cy,q,False); tube([(1.3,0,-2.5),(3.0,0,-2.5)],.26,cy,q,False); tube([(1.6,0,3.4),(.4,0,1.5),(1.7,0,1.5),(.7,0,-.3)],.16,ye,q,False)
    [ball(.3,M('#ffcf7a',emit=6,var=0),(-14+i*2,-.4,24.5),g,n=6) for i in range(15)]; tube([(-11,-.6,19.4),(-6,-.6,21.6),(0,-.6,22.4),(6,-.6,21.6),(11,-.6,19.4)],.16,ye,g); [tube([(x,-.6,18.6),(x+.5,-.6,20.4)],.1,ye,g,False) for x in(-3,0,3)]
@model(512,scale=1,ao=.5)
def garland(g):
    """Гирлянда: пролёт 24, провис 2,6, 11 ламп; концы в (±12, 0, 0)."""
    p=P(); f=lambda t:(-12+24*t,0,-2.6*4*t*(1-t)); tube([f(i/14) for i in range(15)],.05,p['rub'],g,False)
    for i in range(11): x,_,z=f((i+.5)/11); cyl(.1,.3,p['blk'],(x,0,z-.18),par=g,n=6,bev=0); ball(.24,M('#ffc46b',emit=8,var=0),(x,0,z-.5),g,(1,1,1.25),n=8)
@model(512,scale=1,ao=1)
def pole(g): m=M('#4a4f55',.45,.7,.2,2); cyl(.2,13,m,(0,0,6.5),par=g,n=8,bev=0); box(1.6,1.6,.5,M('#8d8a83',.85),(0,0,.25),par=g,bev=.04); [box(.12,.12,1.3,m,(x,0,12.6),par=g,bev=0) for x in(0,)]
# ---------- город
WINC=['#ffc983','#ffe2b0','#a9d4ff','#ff9d5a']
def tower_(g,W,D,H,seed,col,style,sw=3.2,sh=4.2,p_=.42,top=True):
    r=random.Random(seed); m=M(col,.85,0,.2,.12); m2=M(col,.8,0,.1,.12); box(W,D,H,m,(0,0,H/2),par=g,bev=0); [box(W+.8,D+.8,1.2,m2,(0,0,z),par=g,bev=0) for z in((H,) if style else (H,H*.5))]
    if style==1: [box(.7,.7,H,m2,(-W/2+W*i/5,-D/2,H/2),par=g,bev=0) for i in range(6)]
    if style==2: box(W*.62,D*.62,H*.16,m,(0,0,H*1.08),par=g,bev=0); cyl(.4,H*.18,P()['dark'],(0,0,H*1.24),par=g,n=6,bev=0); ball(.9,M('#ff4030',emit=7,var=0),(0,0,H*1.33),g,n=6)
    if style==3: [box(W*.3,D*.3,5,m2,(s*W*.25,0,H+2.5),par=g,bev=0) for s in(-1,1)]; cyl(2.4,5,M('#6b4a30',.8),(0,0,H+6),par=g,n=10,bev=0); lathe([(2.8,0),(0,2.4)],M('#4a4f55'),(0,0,H+8.4),par=g,n=10)
    for face in(0,1,3):
        L=W if face in(0,2) else D; n=int((L-2)/sw)
        for j in range(int((H-5)/sh)):
            z=H-3.4-j*sh; row=r.random()
            if z<H*.32: break
            for i in range(n):
                if r.random()<p_*(1.7 if row>.8 else .8):
                    x=-L/2+(L-(n-1)*sw)/2+i*sw; c=WINC[r.choice([0,0,0,1,1,2,3])]
                    pos=((x,-D/2-.45,z),(0,0,0)) if face==0 else ((W/2+.45,x,z),(0,0,PI/2)) if face==1 else ((-W/2-.45,x,z),(0,0,-PI/2)); glow(g,sw*.55,sh*.55,pos[0],c,pos[1])
@model(512,scale=1,ao=12)
def city_a(g): tower_(g,34,30,120,1,'#3b4a68',1)
@model(512,scale=1,ao=12)
def city_b(g): tower_(g,44,30,92,2,'#5a4a52',3,3.6,4.6)
@model(512,scale=1,ao=12)
def city_c(g): tower_(g,28,28,165,3,'#2f3f60',2,3,4)
@model(512,scale=1,ao=12)
def city_d(g): tower_(g,58,34,74,4,'#4d4458',0,3.8,4.8,.36); [box(5,5,3,M('#6b6a68',.8),(-18+i*12,4,76),par=g,bev=0) for i in range(3)]
@model(512,scale=1,ao=12)
def city_far(g):
    """Дальний ряд: семь силуэтов одной сеткой, 230 в ширину."""
    r=random.Random(5); x=-100
    for i in range(7): w=r.uniform(24,38); h=r.uniform(70,190); tower_(empty((x+w/2,r.uniform(-14,14),0),(0,0,0),g),w,24,h,20+i,('#33435f','#3d4463','#2c3a56')[i%3],(0,2,1)[i%3],4.6,6.4,.3); x+=w+r.uniform(-2,8)
@model(512,scale=1,ao=6)
def crane(g):
    m=M('#d9a01e',.6,.2,.2,.3); H=150; 
    def truss(a,b,w,n): 
        a,b=Vector(a),Vector(b); d=(b-a); u=d.normalized(); s=Vector((0,1,0)) if abs(u.y)<.9 else Vector((1,0,0)); v=u.cross(s).normalized(); s=v.cross(u)
        cs=[(s*i+v*j)*w/2 for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]; [tube([a+c,b+c],w*.07,m,g,False) for c in cs]
        for i in range(n): p0=a+d*i/n; p1=a+d*(i+1)/n; [tube([p0+cs[k],p1+cs[(k+1)%4]],w*.045,m,g,False) for k in range(4)]
    truss((0,0,0),(0,0,H),5,16); truss((-34,0,H+2),(78,0,H+2),4.4,16); truss((0,0,H+4),(0,0,H+22),3,3); [tube([(0,0,H+22),(x,0,H+4)],.25,P()['dark'],g,False) for x in(-32,38,70)]; box(10,6,8,M('#6b6a68',.8),(-30,0,H-3),par=g,bev=0); box(5,5,6,m,(3.5,-3.5,H-3),par=g,bev=.2); glow(g,4,3,(3.5,-6.1,H-2),'#ffe2b0'); tube([(56,0,H),(56,0,H-46)],.2,P()['dark'],g,False); box(6,6,3,P()['dark'],(56,0,H-47),par=g,bev=0); [ball(1,M('#ff4030',emit=7,var=0),q,g,n=6) for q in((78,0,H+5),(-34,0,H+5),(0,0,H+23))]
@model(1024,scale=1,ao=14)
def tower_one(g):
    """Башня корпорации: 300 в высоту, красный глаз-прожектор."""
    m=M('#1b1f2b',.35,.5,.15,.1); m2=M('#2a3040',.4,.5,.15,.1); lathe([(30,0),(26,60),(19,150),(15,215),(24,240),(27,262),(20,285),(8,296),(0,297)],m,par=g,n=8,ang=20,a0=PI/8,a1=PI/8+2*PI)
    for i in range(8): a=PI/8+i*PI/4+PI/8; [box(2.4,3,66,m2,(math.cos(a)*r_,math.sin(a)*r_,z),(0,-.06,a),g,bev=0) for r_,z in((27,34),(22.5,100),(17.5,165))]
    q=empty((0,-24.5,250),(0,0,0),g); torus(13.4,2,m2,(0,0,0),(PI/2,0,0),q,32,8); ball(12.4,M('#e9e4e0',.3,0,.05),(0,3,0),q,(1,.42,1),n=24); 
    e=part('eye',(0,-26,250),g); torus(6.6,1.0,M('#ff2a1c',emit=7,var=0),(0,-2.9,0),(PI/2,0,0),e,28,6); cyl(5.9,2.2,M('#7d120c',.3,0,.1),(0,-2.2,0),(PI/2,0,0),e,n=28,bev=0); cyl(2.6,1,M('#ffd0c0',emit=8,var=0),(0,-3.4,0),(PI/2,0,0),e,n=18,bev=0); light('eye',(0,-30,250),g)
    for z,r_ in((70,25.2),(130,20.6),(190,16.6),(226,18.8)): lathe([(r_,0),(r_+.6,.8),(r_,1.6)],M('#ff3a28',emit=6,var=0),(0,0,z),par=g,n=8,ang=5,a0=PI/8,a1=PI/8+2*PI)
    cyl(1.1,60,m2,(0,0,325),par=g,n=6,bev=0); [cyl(3-i*.7,1.2,m2,(0,0,305+i*13),par=g,n=8,bev=0) for i in range(3)]; ball(2.2,M('#ff3a28',emit=8,var=0),(0,0,356),g,n=8); r=random.Random(3); [glow(g,1.5,2.4,(math.cos(a)*rr_*.955,math.sin(a)*rr_*.955,z),'#a9c4ff',(-.07,0,a+PI/2)) for a,z,rr_ in [(-PI/2+k*PI/4+r.uniform(-.25,.25),z,30-z*.069) for k in(-1,0,1) for z in range(24,205,9)] if r.random()<.5]
