"""Железо и украшения базы. Метры, лицо -Y, низ в z=0. Место вычислителя 1,05 × 0,83 м, до 1,9 м; охлаждения и питания 0,83 × 0,83."""
from world import *
PI=math.pi
def pic(par,n,w,h,loc,rot=(0,0,0),rough=.5): return plane(w,h,img('w_'+n+'.png',0,rough),loc,rot,par)
def glow(par,w,h,loc,col='#3fe0a0',rot=(0,0,0),e=6): return plane(w,h,M(col,emit=e,var=0),loc,rot,par)
def ring(par,r,t,loc,rot,col,n=20): return torus(r,t,M(col,emit=6,var=0),loc,rot,par,n,4)
def code(par,w,h,loc,rot=(0,0,0),col='#3fe0a0',n=8,seed=1):
    """Экран со строками: тёмное стекло и светящиеся отрезки."""
    g=empty(loc,rot,par); box(w,.004,h,M('#05080a',.08,0,0),(0,0,0),par=g,bev=0); r=random.Random(seed); s=h/(n+1)
    for i in range(n):
        x=-w/2+w*.07; z=h/2-s*(i+.95)
        for k in range(r.choice([1,2,2,3])):
            q=w*r.uniform(.08,.3)
            if x+q>w*.45: break
            glow(g,q,s*.42,(x+q/2,-.0035,z),col if k or i%3 else '#e8fff4'); x+=q+w*.03
    return g
def fanp(par,s,loc,rot=(0,0,0),col=None,white=False):
    g=empty(loc,rot,par); box(s,.025,s,M('#d9d6cc' if white else '#1a1c20',.45,0,.1,20),(0,.013,0),par=g,bev=0); pic(g,'fanw' if white else 'fan',s*.98,s*.98,(0,-.001,0))
    if col: ring(g,s*.46,s*.022,(0,-.004,0),(PI/2,0,0),col)
    return g
def card(par,loc,rot=(0,0,0),s=1,white=False,col='#e0662f'):
    """Видеокарта, лёгкая: лицо -Y."""
    g=empty(loc,rot,par,s); c=M('#c9ccd0' if white else '#2b2d31',.4,.35,.15,14,wear='#8b8d90',wearw=.003); box(.32,.05,.118,c,par=g,bev=.008); pic(g,'gpuw' if white else 'gpu',.31,.11,(0,-.0262,0)); box(.33,.005,.11,M('#16181b',.4,.6,.1),(0,.03,0),par=g,bev=0); box(.004,.055,.13,P()['steel'],(-.165,.004,0),par=g,bev=0)
    for i in range(3): box(.022,.02,.02,P()['rub'],(.05+i*.03,.0,.064),par=g,bev=0)
    glow(g,.2,.008,(0,-.004,.0605),col,(-PI/2,0,0)); return g
def pipe(par,pts,r,mat,rad=.05,n=1): return tube(bend(pts,rad,3),r,mat,par,False)
def unit(par,z,k,W,seed,col,y=0):
    """Сервер в стойке: лицо-картинка на выступающей коробке, огоньки."""
    r=random.Random(seed); h=.0445*k; g=empty((0,y,z+h/2),(0,0,0),par); box(W,.06,h-.004,M('#23262a',.45,.5,.15,16),(0,.03,0),par=g,bev=0); pic(g,{1:'u1',2:'u2',3:'u3'}[k],W,h-.004,(0,-.001,0),rough=.4)
    for i in range({1:4,2:8,3:3}[k]):
        c=col if r.random()>.22 else '#ffab40'
        if k==2: glow(g,.012,.009,(-W/2+.075+i*W*.1088,-.003,h*(.30 if r.random()>.5 else -.16)),c)
        else: glow(g,.012,.008,(W/2-.10+i*.017,-.003,-h*.12 if k==3 else h*.1),c)
    if k==3: glow(g,W*.55,.008,(-.03,-.003,-h*.40),col)
    return g
def cage19(par,W,D,H,c,door=False):
    for x in(-W/2+.025,W/2-.025): box(.05,.05,H-.06,c,(x,-D/2+.025,H/2+.03),par=par,bev=.006); box(.03,D-.05,H-.1,c,(x+(-.01 if x<0 else .01),.025,H/2+.03),par=par,bev=0)
    box(W,D,.05,c,(0,0,H-.025),par=par,bev=.008); box(W,D,.06,c,(0,0,.06),par=par,bev=.008); box(W-.06,.02,H-.1,c,(0,D/2-.01,H/2),par=par,bev=0)
    for x in(-W/2+.07,W/2-.07):
        for y in(-D/2+.07,D/2-.07): cyl(.025,.035,P()['rub'],(x,y,.018),par=par,n=8,bev=0)
def fill19(par,W,D,z0,z1,plan,col,seed=1):
    z=z0; i=0
    while True:
        k=plan[i%len(plan)]
        if z+.0445*abs(k)>z1: break
        if k>0: unit(par,z,k,W-.1,seed*31+i,col,-D/2+.03)
        else: box(W-.1,.01,.0445*-k-.004,M('#121316',.6,0,.1),(0,-D/2+.06,z+.022*-k),par=par,bev=0)
        z+=.0445*abs(k); i+=1
# ---------- вычислители
@model()
def c_laptop(g):
    p=P(); w=wood('#6b4b2c','#b98a55',axis=0,rough=.7); w2=wood('#6b4b2c','#b98a55',axis=2,rough=.7)
    for y in(-.24,.24):
        for i in range(3): box(.72,.018,.125,w,(0,y,.085+i*.15),par=g,bev=.004)
        for x in(-.33,.33): box(.05,.022,.47,w2,(x,y*1.08,.235),par=g,bev=.004)
    for x in(-.345,.345):
        for i in range(3): box(.018,.47,.125,wood('#6b4b2c','#b98a55',axis=1,rough=.7),(x,0,.085+i*.15),par=g,bev=.004)
    for i in range(4): box(.74,.12,.02,w,(0,-.19+i*.127,.48),par=g,bev=.004)
    pic(g,'warn',.17,.17,(.17,-.262,.25),(0,.08,0)); q=empty((-.02,-.02,.492),(0,0,.16),g); c=M('#3a3f47',.42,.4,.2,14,wear='#a5a7a8',wearw=.004); box(.47,.33,.034,c,(0,0,.018),par=q,bev=.008); pic(q,'kb',.42,.16,(0,.05,.0358),(-PI/2,0,0)); box(.12,.07,.003,p['dark'],(0,-.1,.036),par=q,bev=0)
    s=empty((0,.165,.03),(-.28,0,0),q); box(.47,.018,.32,c,(0,.004,.165),par=s,bev=.006); code(s,.43,.27,(0,-.0065,.168),n=8,seed=3)
    for i in range(3): box(.05,.012,.03,P()['alu'],(.08+i*.06,.172,.018),par=q,bev=0)
    mug(g,(.29,-.15,.492),'#b3271d'); box(.2,.2,.03,M('#c9a06a',.9,0,.15,8),(-.27,.13,.507),(0,0,.4),g,bev=0); tube([(.2,.15,.5),(.33,.2,.5),(.37,.26,.3),(.3,.32,.012),(.1,.34,.012)],.008,p['rub'],g)
@model()
def c_tower(g):
    p=P(); r=M('#a83224',.5,0,.18,9,wear='#d08a78',wearw=.004)
    for z in(.03,.15,.27): box(.86,.5,.035,r,(0,0,z),par=g,bev=.006)
    for x in(-.41,-.2,0,.2,.41):
        for y in(-.235,.235): box(.035,.03,.28,r,(x,y,.15),par=g,bev=0)
    for x in(-.415,.415):
        for y in(-.1,.1): box(.03,.035,.28,r,(x,y,.15),par=g,bev=0)
    b=M('#cdbf98',.5,0,.12,5,wear='#efe6cc',wearw=.006); d=M('#9d9071',.55,0,.1,6); q=empty((-.25,0,.29),(0,0,-.06),g); box(.21,.44,.5,b,(0,0,.25),par=q,bev=.01); box(.2,.02,.48,b,(0,-.225,.25),par=q,bev=.012)
    for z in(.43,.375): box(.165,.012,.045,d,(0,-.236,z),par=q,bev=.004); box(.13,.006,.006,p['rub'],(0,-.243,z+.004),par=q,bev=0); box(.02,.008,.01,b,(.06,-.243,z-.014),par=q,bev=0)
    box(.115,.012,.03,d,(-.02,-.236,.32),par=q,bev=0); cyl(.016,.012,d,(.06,-.24,.24),(PI/2,0,0),q,n=14); glow(q,.012,.008,(.06,-.237,.205),'#5dff8a'); glow(q,.012,.008,(.04,-.237,.205),'#ffab40')
    for i in range(7): box(.14,.006,.007,p['rub'],(0,-.236,.05+i*.017),par=q,bev=0)
    plane(.09,.055,img('n1.png'),(-.03,-.2405,.275),(0,.1,0),q)
    m=empty((.17,.02,.29),(0,0,.1),g); box(.3,.26,.03,b,(0,0,.015),par=m,bev=.008); cyl(.08,.03,d,(0,0,.04),par=m,n=16); box(.44,.1,.38,b,(0,-.13,.25),par=m,bev=.016); box(.36,.3,.3,b,(0,.06,.25),par=m,bev=.02,taper=(1,1)); code(m,.33,.25,(0,-.1815,.265),n=6,seed=5,col='#8dff9a')
    for i in range(3): cyl(.008,.01,d,(.08+i*.03,-.183,.085),(PI/2,0,0),m,n=8,bev=0)
    glow(m,.01,.01,(-.16,-.182,.085),'#5dff8a'); pic(m,'kbw',.4,.15,(0,-.2,.012),(-1.35,0,0)); box(.41,.15,.02,b,(0,-.2,.001),(.22,0,0),m,bev=.004)
@model()
def c_gaming(g):
    p=P(); bl=p['blk']; box(.86,.52,.05,bl,(0,0,.34),par=g,bev=.01); glow(g,.8,.014,(0,-.262,.33),'#7a5cff')
    for x in(-.38,.38): box(.06,.46,.32,bl,(x,0,.16),par=g,bev=.008)
    box(.7,.02,.2,M('#2a2c30',.5,.3),(0,.18,.2),par=g,bev=0); q=empty((-.14,0,.365),(0,0,.12),g); W,D,H=.5,.26,.56; c=M('#e6e7ea',.3,.1,.05,12,wear='#b9bbc0',wearw=.003)
    box(W,D,.03,c,(0,0,.03),par=q,bev=.008); box(W,D,.03,c,(0,0,H),par=q,bev=.008); box(W,.012,H,c,(0,D/2,H/2+.01),par=q,bev=0); box(.03,.03,H,c,(W/2-.015,-D/2+.015,H/2+.01),par=q,bev=.006); box(.012,D,H,c,(-W/2+.006,0,H/2),par=q,bev=0)
    box(W-.03,.006,H-.05,M('#15171b',.5,.2),(0,D/2-.012,H/2+.01),par=q,bev=0); box(.2,.01,.24,p['pcb'],(-.06,D/2-.02,.34),par=q,bev=0)
    for i,cl in enumerate(('#ff4fa0','#7a5cff','#35d3ff')): fanp(q,.155,(W/2-.03,0,.12+i*.165),(0,0,PI/2),cl); fanp(q,.15,(-.14+i*.0,D/2-.045,.44) if i==0 else (-.17+i*.15,-.0,H-.03),(0,0,0) if i==0 else (PI/2,0,0),cl)
    card(q,(-.05,-.02,.2),(-.0,0,0),1.05,True,'#35d3ff'); cyl(.045,.03,bl,(-.02,D/2-.04,.41),(PI/2,0,0),q,n=16); ring(q,.036,.006,(-.02,D/2-.058,.41),(PI/2,0,0),'#ff4fa0',16)
    for i in range(4): glow(q,.012,.15,(.07+i*.024,D/2-.04,.38),('#ff4fa0','#7a5cff','#35d3ff','#7a5cff')[i])
    gl=box(W-.03,.004,H-.06,glass('#bfd6ff',.2),(0,-D/2+.004,H/2+.01),par=q,bev=0); s=empty((.29,-.08,.365),(0,0,-.35),g); box(.22,.012,.38,bl,(0,0,.26),par=s,bev=.004); code(s,.2,.35,(0,-.007,.26),n=11,seed=8,col='#b38bff'); cyl(.07,.01,bl,(0,.03,.006),par=s,n=14); box(.03,.02,.2,bl,(0,.03,.1),par=s,bev=0)
@model()
def c_mine(g):
    p=P(); a=M('#b9bec2',.35,.85,.12,20,wear='#eef0f1',wearw=.003); W,D=.96,.56
    for x in(-W/2,W/2):
        for y in(-D/2,D/2): box(.03,.03,.98,a,(x,y,.52),par=g,bev=0); cyl(.03,.03,p['rub'],(x,y,.015),par=g,n=10,bev=0)
    for z in(.1,.42,.98):
        for y in(-D/2,D/2): box(W,.03,.03,a,(0,y,z),par=g,bev=0)
        for x in(-W/2,W/2): box(.03,D,.03,a,(x,0,z),par=g,bev=0)
    box(W-.03,D-.03,.012,wood('#6b4b2c','#a87c4c',axis=0,rough=.7),(0,0,.12),par=g,bev=0); box(.3,.24,.012,p['pcb'],(-.2,0,.14),par=g,bev=0); box(.09,.09,.07,p['alu'],(-.22,0,.18),par=g,bev=.004); fanp(g,.09,(-.22,-.046,.18),(0,0,0))
    for x in(.13,.32): box(.16,.17,.09,p['dark'],(x,.0,.175),par=g,bev=.006); fanp(g,.085,(x,-.087,.175))
    box(W-.03,.03,.03,a,(0,0,.45),par=g,bev=0); cs=['#ff8b3d','#ff8b3d','#ff8b3d']
    for i in range(6):
        x=-.385+i*.154; card(g,(x,.0,.64),(0,PI/2,.0) if 0 else (PI/2-PI/2,PI/2,0),1.05,i in(1,4),'#ff8b3d'); box(.05,.05,.02,p['pcb'],(x,0,.475),par=g,bev=0); tube([(x,.02,.46),(x+.01,.09,.34),(-.2+i*.02,.06,.16)],.007,M('#1a1b1e' if i%2 else '#c9502a',.5),g)
    for i in range(4): fanp(g,.21,(-.35+i*.233,D/2-.02,.88),(0,0,0),'#ff8b3d' if i%2 else None)
    for i in range(3): tube([(.13+i*.05,.09,.18),(.25+i*.04,.22,.3),(-.1+i*.15,.16,.72)],.006,p['rub'],g)
@model(1024)
def c_consoles(g):
    p=P(); W,D,H=1.0,.5,1.45; c=M('#2d3034',.45,.6,.2,14,wear='#a5a7a8',wearw=.004); o=M('#2f7d86',.4,.2,.14,10,wear='#9db4b4',wearw=.004); w=wood('#8a6136','#cda06a',axis=0,rough=.65); r=random.Random(3)
    for x in(-W/2,W/2):
        for y in(-D/2,D/2): box(.035,.035,H,c,(x,y,H/2),par=g,bev=0)
    zs=[.1,.55,1.0]
    for z in zs+[H-.04]:
        for y in(-D/2,D/2): box(W,.025,.05,o,(0,y,z),par=g,bev=.004)
        box(W-.02,D-.02,.016,w,(0,0,z+.03),par=g,bev=0)
    def con(x,z,w_,d,h,col,kind,rz=0,gl='#3fe0a0'):
        q=empty((x,-.02,z+.04),(0,0,rz),g); m=M(col,.45,0,.1,10,wear='#d9d6cc',wearw=.004); box(w_,d,h,m,(0,0,h/2),par=q,bev=.012)
        if kind=='cart': box(w_*.5,d*.35,.02,p['blk'],(0,.02,h),par=q,bev=0); box(w_*.4,.03,.09,M('#d9a520',.5),(0,.02,h+.045),par=q,bev=.004); box(w_*.32,.004,.05,M('#e9e4d8',.5),(0,.003,h+.055),par=q,bev=0)
        if kind=='disc': cyl(min(w_,d)*.4,.012,p['dark'],(0,0,h+.004),par=q,n=24,bev=0); cyl(min(w_,d)*.1,.014,p['steel'],(0,0,h+.006),par=q,n=12,bev=0)
        if kind=='rib': [box(w_*.96,.006,.006,p['rub'],(0,-d/2-.001,.02+i*.018),par=q,bev=0) for i in range(int(h/.022))]
        for i in(-1,1): box(.055,.014,.022,p['rub'],(i*w_*.18,-d/2-.001,h*.35),par=q,bev=0)
        glow(q,.022,.008,(-w_*.4,-d/2-.009,h*.4),gl); return q
    con(-.31,zs[0],.3,.32,.09,'#8f8d92','cart',.05,'#ff5a40'); con(.05,zs[0],.3,.28,.075,'#cfcac0','disc',-.04,'#5dff8a'); con(.34,zs[0],.17,.36,.32,'#23262a','rib',.0,'#59a6ff')
    con(-.33,zs[1],.27,.27,.12,'#5a4a8a','cart',-.05,'#ffab40'); con(-.0,zs[1],.33,.34,.1,'#1b1d20','rib',.03,'#59a6ff'); con(.0,zs[1]+.1,.28,.27,.07,'#dedad0','disc',-.06,'#5dff8a'); con(.35,zs[1],.24,.28,.22,'#b5332a','cart',.05,'#ffab40')
    con(-.3,zs[2],.34,.33,.09,'#e6e4de','rib',.04,'#59a6ff'); con(.12,zs[2],.2,.3,.27,'#2b2e33','rib',-.05,'#5dff8a'); q=empty((.36,-.05,zs[2]+.04),(0,0,.1),g); box(.17,.1,.13,p['dark'],(0,0,.065),par=q,bev=.01); code(q,.14,.1,(0,-.053,.068),n=5,seed=2)
    for i in range(7): x=-.4+i*.13; tube([(x,.2,zs[2]+.1),(x+.05,.27,.8),(x-.06,.26,.4),(.1,.27,.1)],.007,M(['#1f66c8','#d98a1e','#1a1b1e'][i%3],.45,0,.08),g)
    con(-.2,H-.05,.3,.22,.06,'#c9502a','disc',.12,'#5dff8a'); tube([(.05,0,H),(.2,-.1,H),(.33,.05,H),(.2,.12,H),(.12,.02,H)],.008,p['rub'],g)
    [ball(.03,p['dark'],(.2+i*.14,-.05+i*.03,H+.0),g,(1,1.2,.7),n=10) for i in range(2)]
@model()
def c_half(g):
    c=M('#c9cbc8',.45,.3,.1,12,wear='#7a7d7f',wearw=.005); W,D,H=.68,.7,1.12; cage19(g,W,D,H,c); fill19(g,W,D,.11,H-.06,[2,1,-1,3,1,2,-1,1,2],'#3fe0a0',2); q=empty((-.05,-.05,H),(0,0,.2),g); box(.3,.2,.045,P()['blk'],(0,0,.03),par=q,bev=.006)
    for i in range(5): glow(q,.012,.008,(-.08+i*.035,-.101,.03),'#4fffb0' if i%2 else '#ffb040')
    for x in(-.1,.0,.1): box(.014,.008,.2,P()['blk'],(x,.09,.12),(.1,x*2,0),q,bev=0)
    mug(g,(.22,-.12,H),'#24486b')
    for i in range(3): tube([(.02+i*.05,.05,H+.03),(.25,.12+i*.03,H+.02),(.37,.15+i*.04,H-.1),(.365,.12+i*.05,.3),(.36,.1+i*.05,.06)],.008,M(['#1f66c8','#d98a1e','#2a8a4a'][i],.45,0,.08),g)
@model(1024)
def c_rack(g):
    c=M('#202226',.42,.6,.16,14,wear='#84878a',wearw=.004); W,D,H=.8,.78,1.9; cage19(g,W,D,H,c); fill19(g,W,D,.11,H-.08,[2,1,1,3,2,1,-1,2,3,1,1,2,2],'#3fe0a0',5)
    glow(g,.3,.02,(0,-D/2-.002,H-.03),'#3fe0a0')
    for s in(-1,1):
        for i in range(4): x=s*(W/2-.055+i*.006); y0=.3+i*.35; tube([(s*(W/2-.12),-D/2+.02,y0+.35),(x,-D/2-.03,y0+.3),(x,-D/2-.02,y0),(s*(W/2-.13),-D/2+.02,y0-.06)],.006,M(['#1f66c8','#d98a1e','#c9c4b8','#1f66c8'][i],.45,0,.08),g)
    for i in range(3): box(.16,.3,.012,P()['rub'],(-.24+i*.24,.05,H),par=g,bev=0)
@model(1024)
def c_blade(g):
    p=P(); c=M('#e2e0d8',.4,.15,.08,10,wear='#8a8c8d',wearw=.006); W,D,H=1.02,.8,1.92; box(W,D,H-.06,c,(0,.02,H/2+.03),par=g,bev=.016); box(W-.1,.02,H-.24,M('#101214',.6,0,.1),(0,-D/2+.02,H/2-.01),par=g,bev=0)
    for j in range(3):
        z=.4+j*.53; box(W-.09,.03,.05,p['dark'],(0,-D/2+.005,z-.245),par=g,bev=0)
        for i in range(10):
            x=-.405+i*.09; box(.08,.05,.44,p['dark'],(x,-D/2+.02-(.03 if (i*7+j*3)%11==0 else 0),z+.01),par=g,bev=0); y=-D/2-.0065-(.03 if (i*7+j*3)%11==0 else 0); pic(g,'blade',.078,.436,(x,y,z+.01)); glow(g,.03,.012,(x,y-.002,z+.125),'#59a6ff' if (i*5+j)%7 else '#ffab40'); glow(g,.008,.09,(x+.03,y-.002,z-.12),'#59a6ff')
    glow(g,W-.1,.018,(0,-D/2+.0,H-.1),'#59a6ff'); pic(g,'mesh',W-.1,.11,(0,-D/2+.004,.095)); 
    for x in(-.3,.3): fanp(g,.3,(x,.05,H+.002),(-PI/2,0,0))
    for x in(-W/2-.004,W/2+.004): [box(.01,.4,.03,p['dark'],(x,.05,.5+i*.09),par=g,bev=0) for i in range(5)]
@model(1024)
def c_liquid(g):
    p=P(); c=M('#1c2430',.4,.6,.14,14,wear='#7d8ea0',wearw=.004); W,D,H=.78,.76,1.9; q=empty((-.1,0,0),(0,0,0),g); cage19(q,W,D,H,c); fill19(q,W,D,.11,H-.08,[3,2,2,1,3,2,2,1,3],'#35c8ff',9); a=P()['alu']
    for s,cl in((-1,'#35c8ff'),(1,'#ff5a3c')):
        x=s*(W/2-.035); cyl(.022,H-.3,M(cl,emit=5,var=0),(x,-D/2-.045,H/2),par=q,n=10,bev=0)
        for z in(.2,H-.2): cyl(.032,.06,a,(x,-D/2-.045,z),par=q,n=12,bev=0)
        for i in range(6): z=.33+i*.25; tube([(x,-D/2-.045,z),(x-s*.06,-D/2-.075,z+.01),(x-s*.13,-D/2-.01,z+.02)],.011,M(cl,emit=5,var=0),q)
    t=empty((.42,-.05,0),(0,0,0),g); box(.2,.55,.16,c,(0,.0,.1),par=t,bev=.012); lathe([(0,.0),(.085,0),(.085,.05),(.075,.06)],a,(0,-.1,.18),par=t,n=20); lathe([(.075,0),(.075,1.05)],glass('#bfeaff',.25),(0,-.1,.24),par=t,n=20); cyl(.062,.78,M('#35c8ff',emit=4,var=0),(0,-.1,.64),par=t,n=16,bev=0); lathe([(.078,0),(.085,.01),(.085,.07),(.03,.1),(0,.1)],a,(0,-.1,1.29),par=t,n=20)
    pipe(t,[(0,-.1,1.38),(0,-.1,1.62),(-.16,-.1,1.62),(-.16,.1,1.62)],.024,a,.05); pipe(t,[(0,.18,.18),(0,.18,1.75),(-.18,.18,1.75)],.03,p['cop'],.07); cyl(.05,.03,p['white'],(0,.13,1.1),(PI/2,0,0),t,n=20,bev=0); box(.004,.004,.035,p['red'],(.008,.113,1.11),(0,.5,0),t,bev=0); [box(.16,.02,.012,p['rub'],(0,-.276,.05+i*.025),par=t,bev=0) for i in range(4)]
@model(1024)
def c_oil(g):
    p=P(); fr=M('#3a3d42',.42,.7,.16,14,wear='#a5a7a8',wearw=.005); W,D,z0,H=1.02,.62,.3,.72; box(W,D,.1,fr,(0,0,z0-.05),par=g,bev=.012); box(W,D,.05,fr,(0,0,z0+H),par=g,bev=.01)
    for x in(-W/2+.025,W/2-.025):
        for y in(-D/2+.025,D/2-.025): box(.05,.05,H,fr,(x,y,z0+H/2),par=g,bev=.006); box(.06,.06,.25,fr,(x*.95,y*.9,.125),par=g,bev=0)
    box(W-.1,.01,H-.02,M('#c9780f',emit=2.2,var=0),(0,D/2-.03,z0+H/2),par=g,bev=0); box(W-.06,D-.06,.01,M('#ffb02e',emit=3,var=0),(0,0,z0+.006),par=g,bev=0)
    for i in range(5): card(g,(-.36+i*.18,.02,z0+.37),(0,PI/2,0.0),1.35,i%2==1,'#fff0c0'); box(.06,.1,.03,p['pcb'],(-.36+i*.18,.02,z0+.14),par=g,bev=0)
    r=random.Random(4); [ball(r.uniform(.008,.018),M('#ffe9b0',emit=5,var=0),(r.uniform(-.44,.44),-.2-r.random()*.05,z0+r.uniform(.05,.66)),g,n=8) for i in range(26)]
    gl=glass('#ffb545',.42); box(W-.05,.012,H-.03,gl,(0,-D/2+.02,z0+H/2),par=g,bev=0); [box(.012,D-.05,H-.03,gl,(x,0,z0+H/2),par=g,bev=0) for x in(-W/2+.02,W/2-.02)]
    zt=z0+H+.025; box(.34,.3,.16,fr,(-.25,.05,zt+.08),par=g,bev=.012); fanp(g,.15,(-.33,-.102,zt+.08)); fanp(g,.15,(-.17,-.102,zt+.08)); cyl(.09,.22,M('#b3452a',.4,.3,.15,9,wear='#d9a08a',wearw=.004),(.25,.05,zt+.11),par=g,n=20); cyl(.05,.05,p['steel'],(.25,.05,zt+.24),par=g,n=14); ring(g,.095,.007,(.25,.05,zt+.13),(0,0,0),'#ffb02e')
    pipe(g,[(.25,-.04,zt+.08),(.25,-.22,zt+.08),(.4,-.22,zt+.08),(.4,-.22,zt-.03)],.022,p['cop'],.04); pipe(g,[(-.08,.05,zt+.1),(.17,.05,zt+.1)],.022,p['cop']); pipe(g,[(-.25,.12,zt+.16),(-.25,.12,zt+.3),(.25,.12,zt+.3),(.25,.05,zt+.26)],.018,p['cop'],.05); pic(g,'volt',.09,.09,(-.42,-D/2-.002,z0-.05)); pic(g,'haz',.6,.055,(.05,-D/2-.002,z0-.05))
@model(1024)
def c_cryo(g):
    p=P(); w=M('#dfe5ea',.35,.2,.08,10,wear='#8d969d',wearw=.005); dk=M('#22282f',.4,.5,.15,12); lathe([(0,.0),(.42,0),(.42,.1),(.37,.16),(.37,.3),(.34,.33),(0,.33)],w,par=g,n=32); lathe([(.421,.03),(.421,.075)],dk,par=g,n=32); ring(g,.375,.012,(0,0,.23),(0,0,0),'#6fe9ff',32); ring(g,.33,.012,(0,0,.34),(0,0,0),'#6fe9ff',32)
    lathe([(.335,0),(.335,1.12)],glass('#bff4ff',.22),(0,0,.33),par=g,n=28); lathe([(0,.0),(.34,0),(.37,.03),(.37,.16),(.25,.28),(.1,.34),(0,.34)],w,(0,0,1.45),par=g,n=32); ring(g,.374,.012,(0,0,1.55),(0,0,0),'#6fe9ff',32)
    au=M('#d8a63c',.25,1,.08,30); cu=p['cop']; rs=[.25,.215,.18,.145,.11]; z=1.43
    for i,r_ in enumerate(rs):
        cyl(r_,.018,au,(0,0,z),par=g,n=24,bev=0); nz=z-.2 if i<4 else z
        if i<4:
            for k in range(6): a=k*PI/3+i*.3; cyl(.008,.2,au,(math.cos(a)*rs[i+1]*.85,math.sin(a)*rs[i+1]*.85,z-.1),par=g,n=6,bev=0)
            for k in range(3): a=k*2*PI/3+i*.5+.4; tube([(math.cos(a)*r_*.7,math.sin(a)*r_*.7,z),(math.cos(a+.5)*r_*.95,math.sin(a+.5)*r_*.95,z-.07),(math.cos(a+.9)*r_*.5,math.sin(a+.9)*r_*.5,z-.13),(math.cos(a+1.3)*r_*.6,math.sin(a+1.3)*r_*.6,z-.2)],.006,cu,g)
        z=nz
    box(.13,.13,.13,dk,(0,0,z-.09),par=g,bev=.01); [glow(g,.1,.1,(math.sin(a)*.068,-math.cos(a)*.068,z-.09),'#8ff4ff',(0,0,a)) for a in(0,PI/2,PI,3*PI/2)]
    for a in(.9,2.3,-.9): x,y=math.sin(a)*.38,math.cos(a)*.3; pipe(g,[(x,y,.1),(x*1.1,y*1.1,.1),(x*1.1,y*1.1,1.6),(x*.7,y*.7,1.6)],.022,p['alu'],.06)
    b=empty((0,-.4,.2),(-.35,0,0),g); box(.22,.03,.12,dk,(0,0,0),par=b,bev=.006); code(b,.19,.095,(0,-.017,0),n=4,seed=4,col='#8ff4ff'); r=random.Random(2)
    ice=M('#eefaff',.3,0,.1,8); [ball(r.uniform(.03,.06),ice,(math.cos(a)*.36,math.sin(a)*.36,.34),g,(1,1,.5),n=8) for a in [r.uniform(0,6.28) for _ in range(12)]]
@model(1024)
def c_monolith(g):
    p=P(); ob=M('#0c0d12',.12,.5,.3,3,coat=.8,wear='#4a5266',wearw=.006); au=M('#d8a63c',.25,1,.08,30); st=M('#2b2f38',.4,.5,.2,8,wear='#7c8290',wearw=.006); cy='#ffcf5a'
    lathe([(0,0),(.46,0),(.46,.07),(.4,.1),(.4,.16),(.31,.2),(0,.2)],st,par=g,n=8,ang=20); ring(g,.41,.012,(0,0,.105),(0,0,0),cy,32); ring(g,.3,.014,(0,0,.205),(0,0,0),cy,32)
    q=part('slab',(0,0,.36),g); H=1.42; box(.56,.2,H,ob,(0,0,H/2),par=q,bev=.02)
    def tr(y,s,seed):
        r=random.Random(seed)
        for i in range(9):
            x=-.24+i*.06; z=.1+r.random()*.3; pts=[(x,z)]
            for k in range(3): z+=r.uniform(.12,.34); pts.append((pts[-1][0],min(z,H-.08))); dx=r.choice([-.06,0,.06]); pts.append((max(-.25,min(.25,pts[-1][0]+dx)),pts[-1][1]+abs(dx)))
            for (a,b),(c,d) in zip(pts,pts[1:]):
                L=math.hypot(c-a,d-b)
                if L>.005: glow(q,.007,L+.004,((a+c)/2*s,y,(b+d)/2),cy,(0,math.atan2(c-a,d-b)*s,0 if s>0 else PI),4)
            glow(q,.02,.02,(pts[-1][0]*s,y,pts[-1][1]),'#fff2c4',(0,PI/4,0 if s>0 else PI),8)
    tr(-.1025,1,3); tr(.1025,-1,8); box(.24,.012,.24,au,(0,-.1,H*.55),(0,PI/4,0),q,bev=.003); box(.17,.014,.17,ob,(0,-.104,H*.55),(0,PI/4,0),q,bev=0); glow(q,.07,.07,(0,-.1125,H*.55),'#fff2c4',(0,PI/4,0),9)
    for i in range(5): a=i*2*PI/5; box(.06,.05,.14+.05*(i%2),ob,(math.cos(a)*.41,math.sin(a)*.34,.75+.28*(i%3)),(.3*i,.4,a),part(f'chip{i+1}',(math.cos(a)*.41,math.sin(a)*.34,.75+.28*(i%3)),g) if 0 else g,bev=.008)
# ---------- охлаждение
@model()
def k_fan(g):
    p=P(); w=M('#e6e0cf',.4,0,.1,8,coat=.3,wear='#a89f8c',wearw=.005); lathe([(0,0),(.24,0),(.24,.03),(.08,.06),(.03,.08),(0,.08)],w,par=g,n=24); cyl(.022,.75,p['steel'],(0,0,.45),par=g,n=12,bev=0); box(.09,.06,.12,w,(0,-.02,.72),par=g,bev=.01); [cyl(.012,.02,p['red' if i==1 else 'dark'],(-.025+i*.025,-.055,.73),(PI/2,0,0),g,n=8,bev=0) for i in range(3)]
    h=empty((0,0,1.12),(.12,0,.12),g); lathe([(0,.0),(.07,0),(.09,.05),(.08,.16),(.04,.2),(0,.2)],w,(0,.03,0),(-PI/2,0,0),h,n=18); wr=p['steel']
    for r_,y in((.4,-.04),(.4,.02),(.3,-.09),(.18,-.115)): torus(r_,.007,wr,(0,y,0),(PI/2,0,0),h,28,4)
    for i in range(16): a=i*PI/8; c,s=math.cos(a),math.sin(a); tube([(c*.05,-.12,s*.05),(c*.2,-.115,s*.2),(c*.33,-.085,s*.33),(c*.4,-.03,s*.4)],.0035,wr,h,False)
    cyl(.055,.01,p['red'],(0,-.125,0),(PI/2,0,0),h,n=16,bev=0); b=part('spin',(0,-.03,0),h); cyl(.045,.05,p['dark'],(0,0,0),(PI/2,0,0),b,n=14,bev=0); bl=M('#4f9fb8',.3,0,.08)
    for i in range(4): a=i*PI/2; box(.26,.006,.17,bl,(math.cos(a)*.2,0,math.sin(a)*.2),(.0,-a,0),empty((0,0,0),(0,0,0),b),bev=0)
    [tube([(math.cos(a)*.37,-.09,math.sin(a)*.37),(math.cos(a)*.4,-.25,math.sin(a)*.37+.02),(math.cos(a)*.42,-.38,math.sin(a)*.37-.03)],.008,M(c,.7,0,.05),h) for a,c in((.6,'#d8432f'),(1.2,'#e0a51c'),(2.2,'#3a6fd0'))]
@model()
def k_ac(g):
    p=P(); w=M('#d9d8d0',.45,.1,.1,7,wear='#8d8a80',wearw=.006); fr=M('#4a4d50',.5,.6,.2,12,wear='#a5a7a8',wearw=.004)
    for x in(-.33,.33): box(.05,.5,.05,fr,(x,0,.1),par=g,bev=0); [box(.05,.05,.12,fr,(x,y,.05),par=g,bev=0) for y in(-.2,.2)]
    for k,z in enumerate((.125,.74)):
        q=empty((0,0,z),(0,0,0),g); box(.8,.36,.58,w,(0,0,.29),par=q,bev=.016); pic(q,'louver',.17,.5,(.29,-.182,.29)); b=part(f'spin{k+1}',(-.12,-.186,.29),q); f=pic(b,'fanw',.48,.48,(0,0,0)); torus(.24,.012,w,(-.12,-.19,.29),(PI/2,0,0),q,24,5)
        for i in range(6): a=i*PI/6; box(.48,.004,.006,p['dark'],(-.12,-.196,.29),(0,a,0),q,bev=0)
        for i in range(8): box(.012,.3,.4,fr,(.402,0,.29) if i==0 else (-.402,-.13+i*.04,.29),par=q,bev=0) if i in(0,) else box(.004,.02,.4,p['dark'],(-.402,-.16+i*.045,.29),par=q,bev=0)
    pipe(g,[(.4,.05,.3),(.46,.05,.3),(.46,.05,1.0),(.4,.05,1.0)],.018,p['cop'],.04); pipe(g,[(.4,.12,.35),(.48,.12,.35),(.48,.12,1.42),(.2,.12,1.42),(.2,.12,1.33)],.024,M('#e9e6da',.8),.05); ic=M('#dff4ff',.12,0,.05,coat=.6); r=random.Random(2)
    for i in range(9): h=r.uniform(.05,.16); cyl(.014,h,ic,(-.36+i*.09,-.17,.74-h/2+.01),(PI,0,0),g,n=6,r2=.001,bev=0)
    glow(g,.03,.012,(.33,-.184,1.27),'#5dff8a'); pic(g,'volt',.07,.07,(.3,-.184,.18))
@model(1024)
def k_radiator(g):
    p=P(); fr=M('#2a2d33',.42,.6,.16,14,wear='#8f9499',wearw=.004); W,H=.78,1.12; box(.82,.5,.06,fr,(0,0,.05),par=g,bev=.01); r=empty((0,.1,.1),(0,0,0),g)
    for x in(-W/2+.03,W/2-.03): box(.06,.12,H,fr,(x,0,H/2),par=r,bev=.008)
    for z in(.04,H-.04): box(W,.12,.08,fr,(0,0,z),par=r,bev=.008)
    box(W-.1,.06,H-.12,p['dark'],(0,.03,H/2),par=r,bev=0); pic(r,'mesh',W-.1,H-.12,(0,.061,H/2),(0,0,PI))
    for i in range(2):
        for j in range(3): fanp(r,.33,(-.17+i*.34,-.045,.22+j*.34),(0,0,0),'#35c8ff')
    t=empty((-.22,-.17,.08),(0,0,0),g); lathe([(0,0),(.085,0),(.085,.05),(0,.05)],p['alu'],par=t,n=18); lathe([(.075,.05),(.075,.4)],glass('#bfeaff',.25),par=t,n=18); cyl(.062,.26,M('#35c8ff',emit=4,var=0),(0,0,.19),par=t,n=14,bev=0); lathe([(.08,.4),(.085,.4),(.085,.45),(.02,.47),(0,.47)],p['alu'],par=t,n=18)
    b=empty((.2,-.17,.08),(0,0,0),g); cyl(.09,.2,M('#2f6fae',.4,.3,.15,9,wear='#a9c0d6',wearw=.004),(0,0,.12),(0,PI/2,0),b,n=20); cyl(.1,.03,p['steel'],(-.1,0,.12),(0,PI/2,0),b,n=20,bev=0); box(.16,.12,.03,fr,(0,0,.015),par=b,bev=0); [box(.15,.006,.012,p['dark'],(.02,-.088,.09+i*.02),par=b,bev=0) for i in range(4)]
    bl,rd=M('#2f8fe0',.3,0,.06,coat=.4),M('#d8432f',.3,0,.06,coat=.4); pipe(g,[(-.14,-.17,.14),(.08,-.17,.2)],.024,bl); pipe(g,[(.32,-.17,.2),(.43,-.17,.2),(.43,.02,.2),(.43,.02,1.16),(.33,.05,1.16)],.026,rd,.06); pipe(g,[(-.22,-.17,.55),(-.22,-.17,.66),(-.43,-.17,.66),(-.43,.05,.66),(-.36,.08,.66)],.024,bl,.05)
@model(1024)
def k_chiller(g):
    p=P(); w=M('#5f8f9a',.45,.25,.12,6,wear='#c6cfd0',wearw=.006); fr=M('#2a2d33',.42,.6,.16,14,wear='#8f9499',wearw=.004); W,D,H=.82,.74,1.35; box(W,D,.1,fr,(0,0,.05),par=g,bev=.01); box(W,D,H-.1,w,(0,0,H/2+.05),par=g,bev=.018); box(W-.08,.02,.5,p['dark'],(0,-D/2,.42),par=g,bev=0); pic(g,'louver',W-.12,.44,(0,-D/2-.012,.42)); pic(g,'mesh',D-.1,.8,(-W/2-.002,0,.65),(0,0,-PI/2)); pic(g,'mesh',D-.1,.8,(W/2+.002,0,.65),(0,0,PI/2))
    box(.34,.02,.24,p['dark'],(-.2,-D/2-.006,1.03),par=g,bev=.006); code(g,.29,.19,(-.2,-D/2-.018,1.03),n=5,seed=6,col='#6fe9ff'); [(cyl(.05,.02,p['white'],(.1+i*.15,-D/2-.01,1.07),(PI/2,0,0),g,n=18,bev=0),torus(.05,.008,p['steel'],(.1+i*.15,-D/2-.02,1.07),(PI/2,0,0),g,18,4),box(.005,.004,.036,p['red'],(.1+i*.15,-D/2-.022,1.08),(0,.6-i*1.1,0),g,bev=0)) for i in range(2)]; [glow(g,.025,.025,(.08+i*.06,-D/2-.003,.93),c) for i,c in enumerate(('#5dff8a','#5dff8a','#ffab40'))]
    for i,x in enumerate((-.2,.2)): lathe([(.2,0),(.2,.1),(.185,.1),(.185,0)],fr,(x,.05,H+.05),par=g,n=24); b=part(f'spin{i+1}',(x,.05,H+.12),g); pic(b,'fan',.35,.35,(0,0,0),(-PI/2,0,0)); [box(.38,.008,.008,p['steel'],(x,.05,H+.15),(0,0,a),g,bev=0) for a in(0,PI/2)]
    ins=M('#1b1c1e',.8,0,.15,20); 
    for i,c in enumerate(('#35a8ff','#ff5a3c')): y=-.12+i*.24; pipe(g,[(W/2-.02,y-.1,.3+i*.2),(W/2+.06,y-.1,.3+i*.2)],.045,ins); torus(.047,.012,M(c,.4,0,.05),(W/2+.02,y-.1,.3+i*.2),(0,PI/2,0),g,16,4)
    pic(g,'haz',W-.06,.05,(0,-D/2-.003,.13)); r=random.Random(3); fz=M('#eefaff',.35,0,.1,8); [ball(r.uniform(.02,.05),fz,(W/2-.03,-.3+i*.06,.13),g,(1,1,.4),n=8) for i in range(6)]
@model(1024)
def k_cryo(g):
    p=P(); w=M('#dfe5ea',.32,.3,.08,10,wear='#8d969d',wearw=.005); dk=M('#1d232a',.4,.5,.15,12,wear='#6f7a86',wearw=.004); lathe([(0,0),(.4,0),(.4,.08),(.34,.14),(0,.14)],dk,par=g,n=28); ring(g,.37,.01,(0,0,.115),(0,0,0),'#6fe9ff',28)
    cyl(.1,1.5,M('#7feaff',emit=5,var=0),(0,0,.88),par=g,n=16,bev=0)
    for i in range(9): z=.24+i*.155; r_=.33-.1*abs(math.sin(i*.7)); lathe([(.12,z),(r_,z),(r_,z+.018),(.12,z+.02)],w if i%3 else dk,par=g,n=24,ang=20)
    for k in range(3): a=k*2*PI/3+.5; box(.05,.05,1.55,dk,(math.cos(a)*.3,math.sin(a)*.3,.88),(0,0,a),g,bev=0)
    lathe([(0,.0),(.2,0),(.24,.03),(.24,.12),(.12,.2),(0,.2)],w,(0,0,1.62),par=g,n=24); ring(g,.243,.01,(0,0,1.7),(0,0,0),'#6fe9ff',24); cyl(.03,.12,p['alu'],(0,0,1.86),par=g,n=10,bev=0)
    d=empty((.29,-.27,0),(0,0,0),g); lathe([(0,.03),(.1,.03),(.12,.06),(.12,.42),(.08,.5),(.035,.52),(.035,.58),(0,.58)],w,par=d,n=20); [torus(.121,.008,dk,(0,0,z),par=d,n=20,m=4) for z in(.12,.38)]; pipe(d,[(0,0,.56),(0,0,.72),(-.12,.1,.72),(-.18,.2,.72)],.015,p['cop'],.05); r=random.Random(6); fz=M('#eefaff',.35,0,.1,8)
    for i in range(16): a=r.uniform(0,6.28); q=r.uniform(.3,.4); ball(r.uniform(.03,.06),fz,(math.cos(a)*q,math.sin(a)*q,.13+r.choice([0,0,.1,.32])),g,(1.2,1.2,.5),n=8)
    for i in range(8): a=i*PI/4+.2; h=r.uniform(.08,.2); cyl(.014,h,M('#dff4ff',.12,0,.05,coat=.6),(math.cos(a)*.3,math.sin(a)*.3,1.05-h/2),(PI,0,0),g,n=5,r2=.001,bev=0)
# ---------- питание
@model()
def w_strip(g):
    p=P(); w=M('#e6e2d6',.45,0,.08,8,wear='#a89f8c',wearw=.004); bd=wood('#6b4b2c','#b98a55',axis=2,rough=.7); 
    for i in range(4): box(.17,.03,1.05,bd,(-.265+i*.177,.1,.62),(-.12,0,0),g,bev=.004)
    for z in(.35,.9): box(.7,.03,.09,wood('#5a3f26','#9a7044',axis=0,rough=.7),(0,.09-(z-.62)*-.12,z),(-.12,0,0),g,bev=.004)
    for x in(-.28,.28): box(.05,.04,.95,bd,(x,.27,.46),(.28,0,0),g,bev=0)
    r=random.Random(4); cols=['#1a1b1e','#e6e2d6','#c9502a','#1f66c8','#1a1b1e']
    for k,(x,z,a) in enumerate(((-.05,1.0,.06),(.08,.8,-.1),(-.06,.6,.12),(.06,.4,-.05))):
        q=empty((x,.045+(z-.62)*.12,z),(-.12,a,0),g); box(.52,.035,.075,w,(0,0,0),par=q,bev=.01); glow(q,.03,.03,(.22,-.0185,0),'#ff4a30'); 
        for i in range(5):
            xx=-.19+i*.08; cyl(.026,.004,M('#cfcabd',.5),(xx,-.018,0),(PI/2,0,0),q,n=12,bev=0)
            if (i+k)%4!=1: c=M(cols[(i+k)%5],.55,0,.1); box(.045,.05,.045,c,(xx,-.045,0),par=q,bev=.006); e=(xx+r.uniform(-.1,.1),-.1,-.25-r.random()*.25); tube([(xx,-.07,0),(xx+.02,-.13,-.06),e,(r.uniform(-.3,.3),-.16+r.random()*.1,-(z-.03))],.008,c,q)
    pic(g,'volt',.13,.13,(.25,.1,1.07),(-.12,.08,0)); tube([(-.3,.05,1.0),(-.42,.0,.8),(-.36,-.1,.3),(-.3,-.2,.02),(.0,-.28,.012),(.3,-.2,.012),(.38,.1,.012)],.013,M('#d98a1e',.5,0,.1),g)
@model(scale=3.1)
def w_panel(g):
    p=P(); c=M('#7d8285',.45,.5,.15,9,wear='#b9bcbd',wearw=.005); W,H=.74,1.05; z=.42
    for x in(-.28,.28): box(.05,.05,1.5,c,(x,.16,.75),par=g,bev=0); box(.05,.4,.05,c,(x,.05,.025),par=g,bev=0)
    box(W,.2,H,c,(0,.02,z+H/2),par=g,bev=.014); box(W-.08,.01,H-.08,p['dark'],(0,-.08,z+H/2),par=g,bev=0)
    for j in range(5):
        for s in(-1,1): q=empty((s*.12,-.09,z+.2+j*.125),(0,0,0),g); box(.19,.03,.09,p['blk'],par=q,bev=.006); box(.05,.035,.03,p['red'] if (j,s)==(2,1) else p['white'],(s*(.05 if (j+s)%3 else .0),-.02,0),par=q,bev=0); glow(q,.012,.012,(-s*.07,-.0165,.025),'#5dff8a' if (j,s)!=(2,1) else '#ff4a30')
    cyl(.09,.07,p['steel'],(-.18,-.11,z+.9),(PI/2,0,0),g,n=22); cyl(.075,.01,p['white'],(-.18,-.147,z+.9),(PI/2,0,0),g,n=22,bev=0); box(.005,.004,.06,p['red'],(-.17,-.154,z+.915),(0,.5,0),g,bev=0); pic(g,'volt',.15,.15,(.18,-.087,z+.9))
    h=empty((W/2+.02,-.02,z+.55),(0,0,0),g); box(.05,.12,.3,p['dark'],(0,0,0),par=h,bev=.008); tube([(.03,0,-.05),(.07,-.09,.16)],.012,p['steel'],h,False); ball(.032,p['red'],(.075,-.1,.18),h,n=12); d=empty((-W/2,-.085,z+H/2),(0,0,-2.0),g); box(W,.014,H,c,(-W/2+W,0,0) if 0 else (W/2,0,0),par=d,bev=.006)
    for i,x in enumerate((-.2,-.05,.1,.22)): pipe(g,[(x,.04,z+H),(x,.04,z+H+.18+.05*(i%2)),(x,.2,z+H+.18+.05*(i%2))],.022,p['steel'],.05)
    for i in range(4): tube([(-.2+i*.13,0,z),(-.22+i*.14,-.03,.25),(-.3+i*.2,-.06+i*.03,.02),(-.35+i*.25,-.22,.014)],.014,M(['#1a1b1e','#c9502a','#1f66c8','#1a1b1e'][i],.5,0,.1),g)
@model(1024)
def w_gen(g):
    p=P(); r=M('#c23b22',.38,.2,.14,7,coat=.3,wear='#7a6a62',wearw=.007); fr=p['blk']; W,D=.8,.56
    for y in(-D/2,D/2): pipe(g,[(-W/2,y,.1),(-W/2,y,.78),(W/2,y,.78),(W/2,y,.1),(-W/2+.05,y,.1)],.02,fr,.07)
    for x in(-W/2,W/2):
        for z in(.1,.7): cyl(.018,D,fr,(x,0,z),(PI/2,0,0),g,n=8,bev=0)
    box(.62,.42,.2,r,(-.02,0,.68),par=g,bev=.045,taper=(.9,.86)); cyl(.045,.03,fr,(-.1,0,.8),par=g,n=16); cyl(.17,.26,p['alu'],(.2,.0,.36),(0,PI/2,0),g,n=24); [cyl(.176,.008,p['dark'],(.1+i*.035,0,.36),(0,PI/2,0),g,n=20,bev=0) for i in range(7)]
    box(.3,.32,.3,M('#8f9499',.45,.8,.2,14,wear='#c9cccf',wearw=.004),(-.16,0,.32),par=g,bev=.02); [box(.31,.34,.008,p['dark'],(-.16,0,.24+i*.028),par=g,bev=0) for i in range(7)]; cyl(.09,.05,r,(-.16,-.19,.32),(PI/2,0,0),g,n=20); cyl(.03,.03,fr,(-.16,-.22,.32),(PI/2,0,0),g,n=10,bev=0)
    box(.3,.03,.26,p['dark'],(.2,-.25,.36),par=g,bev=.008); [cyl(.035,.012,p['white'],(.12+i*.085,-.27,.3),(PI/2,0,0),g,n=14,bev=0) for i in range(3)]; glow(g,.03,.02,(.1,-.267,.44),'#5dff8a'); glow(g,.09,.03,(.25,-.267,.44),'#ffab40'); pic(g,'volt',.07,.07,(.17,-.267,.44))
    pipe(g,[(-.3,.1,.4),(-.46,.1,.4),(-.46,.1,1.0),(-.4,.1,1.06)],.035,M('#5a4a40',.6,.7,.3,8),.07); [cyl(.09,.12,p['rub'],(x,-D/2+.04,.09),(PI/2,0,0),g,n=18) for x in(-.28,.28)]; q=empty((.32,.18,0),(0,0,.4),g); box(.2,.12,.26,M('#b3271d',.45,0,.12,9,wear='#e0a090',wearw=.004),(0,0,.13),par=q,bev=.02) if 0 else None
    tube([(.2,-.27,.3),(.25,-.36,.2),(.1,-.4,.015),(-.2,-.36,.015),(-.38,-.4,.015)],.013,M('#d98a1e',.5,0,.1),g)
@model(1024)
def w_solar(g):
    p=P(); a=p['alu']; cell=M('#152a5e',.12,.4,.25,3,coat=.8)
    for k,(z,y,t) in enumerate(((.62,-.02,.62),(1.35,.12,.45))):
        q=empty((0,y,z),(-t,0,0),g); box(.98,.03,.62,a,(0,.02,0),par=q,bev=.008); box(.93,.012,.57,cell,(0,.002,0),par=q,bev=0)
        for i in range(1,6): box(.004,.004,.57,a,(-.465+i*.155,-.005,0),par=q,bev=0)
        for i in range(1,4): box(.93,.004,.004,a,(0,-.005,-.285+i*.1425),par=q,bev=0)
        glow(q,.93,.006,(0,-.0062,-.296),'#59a6ff')
    for x in(-.32,.32): box(.04,.04,1.45,a,(x,.24,.74),par=g,bev=0); box(.04,.7,.04,a,(x,0,.03),par=g,bev=0); box(.03,.03,.6,a,(x,.05,.3),(-.75,0,0),g,bev=0)
    b=empty((0,-.2,.05),(0,0,0),g); box(.56,.22,.26,p['white'],(0,0,.13),par=b,bev=.016); box(.5,.01,.06,p['dark'],(0,-.111,.19),par=b,bev=0); [glow(b,.06,.035,(-.19+i*.078,-.118,.19),'#5dff8a' if i<4 else '#ffab40') for i in range(6)]; pic(b,'volt',.08,.08,(.2,-.1115,.085)); [cyl(.02,.03,p[c],(x,.02,.27),par=b,n=10,bev=0) for x,c in((-.2,'red'),(.2,'blk'))]; tube([(-.2,.02,.28),(-.25,.1,.4),(-.1,.14,.5)],.01,p['red'],b); tube([(.2,.02,.28),(.25,.1,.4),(.1,.14,.5)],.01,p['rub'],b)
@model(1024)
def w_reactor(g):
    p=P(); w=M('#d9d6cc',.4,.2,.1,8,wear='#8a8779',wearw=.006); dk=M('#24282e',.42,.6,.16,12,wear='#7d848c',wearw=.005); gr='#a8ff4a'; lathe([(0,0),(.41,0),(.41,.16),(.36,.2),(0,.2)],dk,par=g,n=8,ang=20); [pic(g,'haz',.3,.07,(math.sin(a)*.383,-math.cos(a)*.383,.08),(0,0,a)) for a in [PI/8+i*PI/4 for i in range(8)]]
    c=empty((0,0,.72),(0,0,0),g); ball(.17,M('#d8ff8a',emit=8,var=0),(0,0,0),c,n=16); q=part('spin',(0,0,.72),g); [torus(.27,.022,M('#c98a2e',.28,1,.1,20),(0,0,0),r_,q,28,6) for r_ in((0,0,0),(PI/2,0,.5),(PI/2,0,.5+PI/2))]
    for i in range(4): a=PI/4+i*PI/2; x,y=math.cos(a)*.34,math.sin(a)*.34; pipe(g,[(x*.8,y*.8,.18),(x,y,.3),(x,y,1.12),(x*.6,y*.6,1.26)],.03,w,.08); box(.09,.09,.16,dk,(x,y,.72),(0,0,a),g,bev=.01); glow(g,.03,.1,(x*1.14,y*1.14,.72),gr,(0,0,a+PI/2))
    lathe([(0,.0),(.24,0),(.28,.04),(.28,.13),(.16,.22),(0,.22)],w,(0,0,1.22),par=g,n=24); ring(g,.283,.01,(0,0,1.31),(0,0,0),gr,24); cyl(.1,.05,dk,(0,0,.23),par=g,n=18,bev=0); ring(g,.14,.012,(0,0,.215),(0,0,0),gr,20); cyl(.05,.16,dk,(0,0,1.5),par=g,n=14,bev=0); s=empty((0,0,1.62),(0,0,0),g); [cyl(.075,.02,dk,(0,0,-.02+.03*i),par=s,n=14,bev=0) for i in range(3)]
    b=empty((0,-.43,.26),(-.5,0,0),g); box(.26,.03,.15,dk,par=b,bev=.008); code(b,.22,.11,(0,-.017,0),n=4,seed=9,col=gr); tr=[(0,.085),(.08,-.06),(-.08,-.06)]
