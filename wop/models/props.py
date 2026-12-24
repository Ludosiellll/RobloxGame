from kit import *
import kit
def P(): # материалы под рукой (создаются заново после reset)
    return dict(blk=M('#1b1c1f',.42,0,.2,20,wear='#5d5f63',wearw=.003),dark=M('#2a2c30',.45,.3,.2,12,wear='#8b8d90',wearw=.003),steel=M('#9a9da0',.32,.95,.18,30,bump=.03),alu=M('#c4c7ca',.28,.95,.1,40),brass=M('#c59a4a',.3,1,.1,20),cop=M('#b86a3c',.28,1,.12,20),rub=M('#121214',.75,0,.2,20),white=M('#e3e0d8',.45,0,.08,8,wear='#a89f8c',wearw=.004),red=M('#b3271d',.35,0,.15,9,coat=.4,wear='#6d6a66',wearw=.005),pcb=M('#12543a',.4,0,.12,40),gold=M('#d8a63c',.3,1,.05,30))
def bench(par,L=2.6,D=.75,H=.86,c=('#5a3018','#b8763e')):
    p=P(); g=empty(par=par); n=4; w=wood(*c,axis=0,rough=.42,coat=.15)
    for i in range(n): box(L,D/n-.004,.06,w,(0,-D/2+D/n*(i+.5),H-.03),par=g,bev=.006)
    fr=M('#33363a',.45,.6,.2,14,wear='#a5a7a8',wearw=.004)
    for x in(-L/2+.08,0,L/2-.08):
        for y in(-D/2+.06,D/2-.06): box(.06,.06,H-.06,fr,(x,y,(H-.06)/2),par=g,bev=.006); cyl(.035,.03,p['rub'],(x,y,.015),par=g)
        box(.05,D-.12,.05,fr,(x,0,.22),par=g,bev=.005)
    for y in(-D/2+.06,D/2-.06): box(L-.1,.04,.06,fr,(0,y,H-.1),par=g,bev=.005)
    w2=wood('#8a6136','#d0a26a',axis=0,rough=.6)
    for i in range(3): box(L-.12,D/3-.02,.025,w2,(0,-D/3+i*D/3,.26),par=g,bev=.004)
    for x in(-L/2+.08,L/2-.08):
        for y in(-D/2-.001,): cyl(.012,.012,p['steel'],(x,y+.028,H-.1),(math.pi/2,0,0),g)
    return g
def monitor(par,loc,rz=0,tex='scr_g.png',w=.62,emit=1.6):
    p=P(); g=empty(loc,(0,0,rz),par); h=w*.594; box(w+.03,.035,h+.04,p['blk'],(0,0,.13+h/2),par=g,bev=.008); box(w*.6,.05,h*.5,p['blk'],(0,.03,.13+h/2),par=g,bev=.015); plane(w,h,img(tex,emit),(0,-.0182,.135+h/2),par=g); box(.05,.03,.2,p['dark'],(0,.05,.1),par=g); lathe([(0,.0),(.125,0),(.125,.008),(.11,.016),(.03,.02),(0,.02)],p['blk'],(0,.05,0),par=g); cyl(.004,.004,M('#3fe0a0',emit=6,var=0),(w/2-.03,-.019,.122),(math.pi/2,0,0),g); return g
def keyboard(par,loc,rz=0,col='#2a2b2f',acc='#e0662f'):
    p=P(); g=empty(loc,(0,0,rz),par); box(.44,.15,.018,M('#17181a',.5),(0,0,.012),par=g,bev=.005); r=random.Random(4)
    for j,row in enumerate([15,14,13,12,9]):
        x=-.205; wds=[1]*row if j<4 else [1.3,1.2,1.2,6,1.2,1.2,1,1,1]; tot=sum(wds); u=.41/tot
        for i,q in enumerate(wds):
            c=acc if (j,i) in((0,0),(2,12)) else (col if (0<i<len(wds)-1) else '#3b3d42'); box(q*u-.0025,.0235,.012,M(c,.55),(x+q*u/2,.056-j*.0272,.026),par=g,bev=.003,seg=2,taper=(.88,.82)); x+=q*u
    return g
def mouse(par,loc,rz=0): p=P(); g=empty(loc,(0,0,rz),par); ball(.03,p['blk'],(0,0,.012),g,(1,1.75,.62)); box(.004,.02,.008,p['steel'],(0,-.022,.03),par=g); return g
def lamp(par,loc,rz=0,col='#1f5a45',power=14):
    p=P(); g=empty(loc,(0,0,rz),par); c=M(col,.35,.2,.12,10,coat=.3,wear='#b9b6ae',wearw=.003); lathe([(0,0),(.085,0),(.085,.012),(.07,.024),(.02,.03),(0,.03)],c,par=g); a=Vector((0,0,.03)); b=Vector((-.12,0,.28)); d=Vector((.1,0,.47))
    for o in(-.012,.012): tube([a+Vector((0,o,0)),b+Vector((0,o,0))],.005,c,g,False); tube([b+Vector((0,o,0)),d+Vector((0,o,0))],.005,c,g,False)
    for q in(a,b,d): cyl(.014,.04,p['steel'],q,(math.pi/2,0,0),g)
    h=empty(d,(0,-.65,0),g); lathe([(.0,.05),(.025,.05),(.03,.03),(.035,0),(.085,-.09),(.088,-.09),(.04,.0),(.03,.02),(0,.035)],c,par=h,n=36); ball(.026,M('#ffd9a0',emit=30,var=0),(0,0,-.045),h); o=spot((0,0,0),(0,0,-1),power,'#ffc27a',120,.7,.03); o.parent=h; o.location=(0,0,-.05); o.rotation_euler=(0,0,0); return g
def fan(par,loc,rot=(0,0,0),s=.12,glow=None):
    p=P(); g=empty(loc,rot,par); h=s/2
    for x,y,sx,sy in((0,h-.004,s,.008),(0,-h+.004,s,.008),(h-.004,0,.008,s),(-h+.004,0,.008,s)): box(sx,sy,.025,p['blk'],(x,y,0),par=g,bev=.002)
    torus(h-.008,.005,p['blk'],par=g); 
    if glow: torus(h-.012,.0035,M(glow,emit=9,var=0),(0,0,.011),par=g)
    cyl(.018,.022,p['dark'],par=g)
    for i in range(9):
        a=i*2*math.pi/9; b=box(h*.68,.026,.0025,p['dark'],(math.cos(a)*h*.52,math.sin(a)*h*.52,0),(.6,0,a),g,bev=.001)
    return g
def gpu(par,loc,rot=(0,0,0),col='#2b2d31',acc='#e0662f',n=3,s=1):
    p=P(); g=empty(loc,rot,par,s); L=.105*n; c=M(col,.4,.3,.15,14,wear='#8b8d90',wearw=.003); box(L,.045,.115,c,(0,0,0),par=g,bev=.008); box(L-.01,.004,.108,p['pcb'],(0,.027,0),par=g,bev=.001); box(L*.96,.003,.1,p['dark'],(0,.031,0),par=g)
    for i in range(int(L/.0085)): box(.0018,.03,.106,p['alu'],(-L/2+.012+i*.0085,.004,.003),par=g,bev=0)
    for i in range(n): x=-L/2+.0525+i*.105; cyl(.049,.006,p['rub'],(x,-.0225,0),(math.pi/2,0,0),g); fan(g,(x,-.026,0),(math.pi/2,0,0),.098); 
    for i in range(n-1): poly([(0,-.05),(.012,0),(0,.05),(-.012,0)],.006,M(acc,.35,.2,.1),(-L/2+.105*(i+1),-.026,0),(math.pi/2,0,0),g,.001)
    box(.004,.05,.12,p['steel'],(-L/2-.004,.004,0),par=g); box(.09,.006,.012,p['gold'],(-.03,.027,-.062),par=g,bev=.001); return g
def cooler(par,loc,rot=(0,0,0),s=1):
    p=P(); g=empty(loc,rot,par,s)
    for i in range(22): box(.12,.05,.0011,p['alu'],(0,0,.045+i*.0045),par=g,bev=0)
    for x in(-.04,-.015,.015,.04): tube([(x,0,.145),(x,0,.03),(x*.5,0,.012),(-x*.4,0,.012)],.0033,p['cop'],g)
    box(.045,.045,.014,p['cop'],(0,0,.007),par=g); fan(g,(0,-.038,.093),(math.pi/2,0,0),.12); return g
def psu(par,loc,rz=0):
    p=P(); g=empty(loc,(0,0,rz),par); box(.15,.16,.086,M('#5e6064',.4,.7,.15,16,wear='#b8babc'),(0,0,.043),par=g,bev=.004)
    for i in range(7): box(.09-abs(i-3)*.012,.002,.004,p['rub'],(-.02,-.0805,.018+i*.0085),par=g,bev=0)
    box(.022,.004,.022,p['rub'],(.055,-.081,.055),par=g); tube([(.05,.08,.04),(.1,.14,.012),(.17,.1,.01),(.22,.15,.01),(.3,.12,.012)],.006,p['rub'],g); return g
def router(par,loc,rz=0):
    p=P(); g=empty(loc,(0,0,rz),par); box(.27,.15,.034,p['blk'],(0,0,.02),par=g,bev=.008)
    for i in range(6): x=-.09+i*.03; box(.02,.004,.016,p['steel'],(x,-.0745,.018),par=g,bev=.001); box(.015,.005,.011,p['rub'],(x,-.0755,.018),par=g,bev=0); box(.005,.002,.003,M('#4fffb0' if i%3 else '#ffb040',emit=8,var=0),(x,-.0755,.031),par=g,bev=0)
    for x in(-.11,-.04,.04,.11): cyl(.007,.02,p['blk'],(x,.07,.04),par=g); box(.012,.007,.17,p['blk'],(x,.075,.125),(.12,x*1.2,0),g,bev=.003)
    return g
def mobo(par,loc,rot):
    p=P(); g=empty(loc,rot,par); box(.244,.004,.244,p['pcb'],par=g,bev=.001); s=M('#d9d4c4',.5); box(.05,.008,.05,s,(-.02,-.005,.05),par=g); box(.036,.006,.036,p['gold'],(-.02,-.01,.05),par=g,bev=.001)
    for i in range(4): box(.007,.012,.125,p['blk'] if i%2 else M('#2e6fb0',.5),(.045+i*.012,-.007,.045),par=g,bev=.001)
    for i in range(2): box(.007+0,.028,.125,p['dark'],(.045+i*.024,-.022,.045),par=g,bev=.002); box(.004,.004,.12,M('#3fe0a0',emit=5,var=0),(.045+i*.024,-.037,.045),par=g,bev=.001)
    for i in range(3): box(.14,.01,.009,p['blk'],(-.03,-.007,-.04-i*.028),par=g,bev=.001)
    for i in range(8): box(.012,.013,.012,p['dark'],(-.085,-.008,.1-i*.013),par=g,bev=.002)
    box(.03,.024,.09,p['steel'],(-.105,-.013,.07),par=g,bev=.002); r=random.Random(2)
    for i in range(16): cyl(.004,.011,p['alu'],(r.uniform(-.1,.1),-.007,r.uniform(-.115,-.02)),(math.pi/2,0,0),g,n=12)
    for i in range(12): box(.008,.004,.006,p['rub'],(r.uniform(-.1,.1),-.004,r.uniform(-.11,.0)),par=g,bev=0)
    box(.035,.012,.035,p['dark'],(.05,-.007,-.075),par=g,bev=.003); return g
def tower(par,loc,rz=0,full=True,glow='#3fe0a0'):
    p=P(); g=empty(loc,(0,0,rz),par); W,D,H=.42,.22,.46; c=M('#3a3c40',.42,.6,.15,14,wear='#a5a7a8',wearw=.003); t=.004
    box(W,t,H,c,(0,D/2,H/2+.012),par=g,bev=.001); box(W,D,t*1.5,c,(0,0,.014),par=g,bev=.002); box(W,D,t*1.5,c,(0,0,H+.01),par=g,bev=.002); box(t,D,H,c,(-W/2,0,H/2+.012),par=g,bev=.001); box(.035,D+.01,H+.02,p['blk'],(W/2+.012,0,H/2+.012),par=g,bev=.01); box(.005,.004,H*.8,M(glow,emit=7,var=0),(W/2+.01,-D/2-.006,H/2+.012),par=g,bev=.001)
    box(W-.01,D-.02,.1,c,(0,0,.065),par=g,bev=.003)
    for i in range(10): box(.05,.002,.004,p['rub'],(-.12,-D/2+.0085,.035+i*.007),par=g,bev=0)
    for x in(-W/2+.03,W/2-.03): box(.05,.03,.012,p['rub'],(x,0,.005),par=g)
    mobo(g,(-.05,D/2-.015,.29),(0,0,0)); fan(g,(-W/2+.02,.02,.38),(0,math.pi/2,0),.12,glow)
    for z in(.2,.34): fan(g,(W/2-.03,0,z+.02),(0,math.pi/2,0),.12,glow)
    if full: cooler(g,(-.07,D/2-.03,.34),(math.pi/2,0,0),.85); gpu(g,(-.05,-.0,.2),(-math.pi/2,0,0),n=3,s=.9); tube([(.09,-.03,.2),(.14,-.05,.17),(.13,-.02,.12)],.004,p['rub'],g); tube([(.1,-.03,.2),(.155,-.05,.18),(.14,-.0,.12)],.004,p['rub'],g)
    return g
def cable(par,pts,col='#1f66c8',r=.006): return tube(pts,r,M(col,.45,0,.08),par)
def carton(par,loc,rz=0,s=(.4,.3,.28),open_=False,lab=True):
    g=empty(loc,(0,0,rz),par); c=M('#a9804f',.85,0,.16,9,bump=.08); sx,sy,sz=s; tp=M('#cfae7a',.35,0,.05)
    if not open_: box(sx,sy,sz,c,(0,0,sz/2),par=g,bev=.006); box(sx+.002,.05,.002,tp,(0,0,sz),par=g,bev=0); box(.002,.05,.08,tp,(sx/2+.001,0,sz-.04),par=g,bev=0); box(.002,.05,.08,tp,(-sx/2-.001,0,sz-.04),par=g,bev=0)
    else:
        for x,y,a,b in((0,sy/2,sx,.006),(0,-sy/2,sx,.006),(sx/2,0,.006,sy),(-sx/2,0,.006,sy)): box(a,b,sz,c,(x,y,sz/2),par=g,bev=.001)
        box(sx,sy,.006,c,(0,0,.004),par=g); box(sx,sy*.48,.005,c,(0,-sy/2-sy*.2,sz-.04),(.45,0,0),g,bev=.001); box(sx,sy*.48,.005,c,(0,sy/2+sy*.2,sz-.04),(-.5,0,0),g,bev=.001); box(sx*.4,sy,.005,c,(-sx/2-sx*.17,0,sz-.05),(0,-.55,0),g,bev=.001)
    if lab: plane(.17,.1,img('label.png'),(sx*.15,-sy/2-.004,sz*.5),par=g)
    return g
def rack(par,loc,rz=0,H=1.95,W=.6,D=.7,glow='#3fe0a0',seed=1,fill=1):
    p=P(); g=empty(loc,(0,0,rz),par); r=random.Random(seed); c=M('#202226',.42,.6,.16,14,wear='#84878a',wearw=.004)
    for x in(-W/2+.025,W/2-.025):
        for y in(-D/2+.025,D/2-.025): box(.05,.05,H,c,(x,y,H/2),par=g,bev=.004)
    box(W,D,.04,c,(0,0,H-.02),par=g,bev=.006); box(W,D,.06,c,(0,0,.05),par=g,bev=.006)
    for x in(-W/2+.004,W/2-.004): box(.005,D-.06,H-.1,c,(x,0,H/2),par=g,bev=.001)
    box(W-.06,.005,H-.1,c,(0,D/2-.004,H/2),par=g,bev=.001); z=.11; e=M(glow,emit=11,var=0); a=M('#ffab40',emit=9,var=0); sv=[M('#33363b',.4,.5,.15,16,wear='#97999b',wearw=.003),M('#24262a',.45,.5,.15,16)]
    while z<H-.12:
        k=r.choice([1,1,2,2,3]); h=.0445*k*1.05
        if z+h>H-.06: break
        if r.random()<fill:
            u=empty((0,-D/2+.02,z+h/2),(0,0,0),g); box(W-.1,.5,h-.005,sv[r.random()<.4],(0,.25,0),par=u,bev=.003)
            for x in(-W/2+.066,W/2-.066): box(.022,.012,h-.012,p['steel'],(x,-.004,0),par=u,bev=.003)
            if k==1:
                for i in range(18): box(.012,.003,.022,p['rub'],(-.15+i*.0165,-.001,0),par=u,bev=0)
            elif k==2:
                for i in range(6): box(.056,.006,h*.72,p['dark'],(-.165+i*.062,-.002,0),par=u,bev=.003); box(.026,.004,.004,p['steel'],(-.165+i*.062,-.007,-h*.2),par=u,bev=.001); box(.006,.003,.006,e if r.random()>.2 else a,(-.145+i*.062,-.006,h*.22),par=u,bev=0)
            else:
                for i in range(3): fan(u,(-.13+i*.13,-.004,0),(math.pi/2,0,0),.115,glow)
            for i in range(r.choice([2,3,4])): box(.007,.003,.005,e if r.random()>.25 else a,(W/2-.115+i*.012,-.003,h*.26),par=u,bev=0)
        z+=h
    return g
def shelf(par,loc,rz=0,W=1.3,D=.45,H=1.9,n=4,col='#c4511d'):
    p=P(); g=empty(loc,(0,0,rz),par); c=M('#2d3034',.45,.6,.2,14,wear='#a5a7a8',wearw=.004); o=M(col,.4,.2,.14,10,wear='#8d8a86',wearw=.004); w=wood('#8a6136','#cda06a',axis=0,rough=.65)
    for x in(-W/2,W/2):
        for y in(-D/2,D/2):
            box(.045,.035,H,c,(x,y,H/2),par=g,bev=.003)
            for i in range(int(H/.09)): cyl(.007,.038,p['rub'],(x,y,.06+i*.09),(math.pi/2,0,0),g,0,10)
    for i in range(n):
        z=.14+i*(H-.2)/(n-1)
        for y in(-D/2,D/2): box(W,.03,.07,o,(0,y,z),par=g,bev=.004)
        box(W-.02,D-.03,.018,w,(0,0,z+.04),par=g,bev=.002)
    g['z']=[.14+i*(H-.2)/(n-1)+.05 for i in range(n)]; return g
def pegboard(par,loc,rot=(0,0,0),W=1.5,H=.72,wall='#c08a4a'):
    p=P(); g=empty(loc,rot,par); m,n,l,b=newmat('peg'); tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeVectorMath'); mp.operation='SCALE'; mp.inputs['Scale'].default_value=1/.025; l.new(tc.outputs['Object'],mp.inputs[0]); fr=n.new('ShaderNodeVectorMath'); fr.operation='FRACTION'; l.new(mp.outputs[0],fr.inputs[0]); sb=n.new('ShaderNodeVectorMath'); sb.operation='SUBTRACT'; sb.inputs[1].default_value=(.5,.5,.5); l.new(fr.outputs[0],sb.inputs[0]); ml=n.new('ShaderNodeVectorMath'); ml.operation='MULTIPLY'; ml.inputs[1].default_value=(1,0,1); l.new(sb.outputs[0],ml.inputs[0]); ln=n.new('ShaderNodeVectorMath'); ln.operation='LENGTH'; l.new(ml.outputs[0],ln.inputs[0]); lt=n.new('ShaderNodeMath'); lt.operation='LESS_THAN'; lt.inputs[1].default_value=.14; l.new(ln.outputs['Value'],lt.inputs[0]); mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.inputs[6].default_value=hexc(wall); mx.inputs[7].default_value=(.01,.007,.004,1); l.new(lt.outputs[0],mx.inputs[0]); l.new(mx.outputs[2],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.6
    box(W,.012,H,m,par=g,bev=.002); f=M('#2c2a28',.45,.4,.2,12,wear='#83807a')
    for x,z,a,bb in((0,H/2,W+.05,.035),(0,-H/2,W+.05,.035),(W/2,0,.035,H),(-W/2,0,.035,H)): box(a,.03,bb,f,(x,-.004,z),par=g,bev=.004)
    def hook(x,z): cyl(.003,.03,p['steel'],(x,-.02,z),(math.pi/2,0,0),g,0,8)
    x=-W/2+.12
    for i in range(5): # ключи
        L=.2-i*.022; q=empty((x+i*.045,-.022,H/2-.1),(0,0,0),g); hook(x+i*.045,H/2-.09); box(.011,.005,L,p['steel'],(0,0,-L/2-.01),par=q,bev=.002); torus(.012,.0045,p['steel'],(0,0,0),(math.pi/2,0,0),q,24,8); torus(.013,.005,p['steel'],(0,0,-L-.018),(math.pi/2,0,0),q,24,8,)
    for i,c in enumerate(['#b3271d','#e0a020','#1f66c8','#2a8a4a']): # отвертки
        q=empty((x+.32+i*.05,-.03,H/2-.07),(0,0,0),g); lathe([(0,0),(.011,0),(.014,-.02),(.011,-.05),(.014,-.085),(.008,-.1),(0,-.1)],M(c,.35,0,.1,coat=.3),par=q,n=16); cyl(.0032,.12,p['steel'],(0,0,-.15),par=q,n=10); hook(x+.32+i*.05,H/2-.1)
    q=empty((W/2-.38,-.03,H/2-.1),(0,0,0),g); tube([(0,0,0),(0,0,-.3)],.012,wood('#7a4a22','#c08a50',axis=2),q,False); cyl(.017,.075,p['dark'],(-.028,0,0),(0,math.pi/2,0),q); box(.06,.022,.026,p['dark'],(.03,0,0),par=q,taper=1)
    for k,c in enumerate(['#b3271d','#1f66c8']): # плоскогубцы
        q=empty((W/2-.24+k*.11,-.028,H/2-.13),(0,0,0),g)
        for s in(-1,1): tube([(s*.005,0,.0),(s*.022,0,-.05),(s*.02,0,-.13)],.0075,M(c,.45,0,.1),q); poly([(0,-.01),(s*.013,0),(s*.004,.055),(0,.055)],.012,p['steel'],(0,0,0),(math.pi/2,0,0),q,.001)
        cyl(.011,.016,p['steel'],(0,0,0),(math.pi/2,0,0),q)
    q=empty((-W/2+.18,-.035,-.13),(0,0,0),g) # моток кабеля
    for i in range(5): torus(.07+.004*(i%3),.0055,M('#1f66c8',.45,0,.08),(0,-.004*i,0),(math.pi/2,.05*i,0),q)
    q=empty((-W/2+.42,-.02,-.14),(0,0,0),g); box(.09,.035,.16,M('#d9a520',.45,0,.1,wear='#7b6a3a'),(0,0,0),par=q,bev=.01); box(.06,.004,.04,M('#9fb89a',.2),(0,-.018,.045),par=q,bev=.002); cyl(.02,.01,p['blk'],(0,-.02,-.015),(math.pi/2,0,0),q); tube([(-.02,-.01,-.08),(-.03,-.02,-.13),(.02,-.01,-.17)],.003,p['rub'],q); tube([(.02,-.01,-.08),(.035,-.02,-.12),(.0,-.02,-.18)],.003,M('#b3271d',.5),q)
    q=empty((0.02,-.05,-.15),(0,0,0),g); 
    for i in range(4):
        for j in range(4): box(.055,.07,.036,M('#dfe3e2',.3,0,.05) if (i+j)%5 else M('#e0a020',.4),(-.09+i*.06,0,-.06+j*.041),par=q,bev=.004); box(.02,.006,.005,p['dark'],(-.09+i*.06,-.037,-.06+j*.041),par=q,bev=.001)
    box(.25,.06,.175,p['dark'],(0,.008,0),par=q,bev=.004); q=empty((.36,-.05,-.1),(0,0,0),g) # шуруповёрт
    t=M('#1f6a57',.4,0,.1,wear='#8d8a80'); cyl(.028,.13,t,(0,0,0),(0,math.pi/2,0),q,.006); cyl(.02,.05,p['blk'],(.085,0,0),(0,math.pi/2,0),q,.004,24,.012); box(.036,.034,.11,t,(-.03,0,-.07),(0,.15,0),q,bev=.012); box(.07,.05,.04,p['blk'],(-.04,0,-.135),par=q,bev=.006)
    return g
def toolbox(par,loc,rz=0,col='#b3271d'):
    p=P(); g=empty(loc,(0,0,rz),par); c=M(col,.32,.1,.12,9,coat=.5,wear='#6d6a66',wearw=.006); box(.5,.24,.2,c,(0,0,.1),par=g,bev=.01); box(.5,.24,.05,c,(0,0,.23),par=g,bev=.014,taper=(.97,.8))
    for i in range(3): box(.46,.006,.052,c,(0,-.122,.035+i*.06),par=g,bev=.004); box(.16,.012,.01,p['steel'],(0,-.13,.043+i*.06),par=g,bev=.003)
    tube(bend([(-.1,0,.25),(-.1,0,.29),(.1,0,.29),(.1,0,.25)],.02),.007,p['blk'],g,False); return g
def chair(par,loc,rz=0,col='#26272b'):
    p=P(); g=empty(loc,(0,0,rz),par); f=M(col,.85,0,.2,40,bump=.15); box(.46,.45,.075,f,(0,0,.48),par=g,bev=.03,seg=4); box(.42,.06,.5,f,(0,.24,.83),(-.13,0,0),g,bev=.028,seg=4); box(.05,.02,.3,p['blk'],(0,.27,.58),(-.13,0,0),g); cyl(.025,.3,p['steel'],(0,0,.3),par=g); cyl(.035,.16,p['blk'],(0,0,.22),par=g)
    for i in range(5): a=i*2*math.pi/5+.3; box(.28,.04,.03,p['blk'],(math.cos(a)*.15,math.sin(a)*.15,.11),(0,.12,a),g,bev=.008); cyl(.03,.03,p['rub'],(math.cos(a)*.29,math.sin(a)*.29,.03),(math.pi/2,0,a),g,.008)
    for s in(-1,1): tube(bend([(s*.23,.05,.48),(s*.29,.05,.48),(s*.29,.05,.68)],.03),.012,p['blk'],g,False); box(.06,.26,.028,p['blk'],(s*.29,.02,.69),par=g,bev=.01)
    return g
def mug(par,loc,col='#24486b'): p=P(); g=empty(loc,(0,0,R.uniform(0,6)),par); lathe([(0,.006),(.034,.0),(.037,.004),(.038,.09),(.036,.092),(.034,.09),(.033,.02),(0,.018)],M(col,.25,0,.08,coat=.5),par=g); lathe([(0,.075),(.034,.075)],M('#2a1408',.1),par=g); tube([(.037,0,.07),(.062,0,.065),(.062,0,.035),(.037,0,.025)],.005,M(col,.25,0,.08,coat=.5),g); return g
def can(par,loc,col='#d8432f'): g=empty(loc,(0,0,R.uniform(0,6)),par); a=P()['alu']; lathe([(0,.004),(.022,0),(.031,.01),(.031,.105),(.026,.117),(.024,.117),(.023,.113),(0,.113)],a,par=g); cyl(.0315,.075,M(col,.3,.4,.05),(0,0,.057),par=g,bev=0); return g
def tray(par,loc,rz=0,L=1.2): # лампа дневного света
    p=P(); g=empty(loc,(0,0,rz),par); box(L,.16,.05,p['white'],(0,0,.03),par=g,bev=.01,taper=(1,.5))
    for y in(-.04,.04): cyl(.013,L-.06,M('#fff4e2',emit=14,var=0),(0,y,-.012),(0,math.pi/2,0),g,0)
    return g
def bulb(par,loc,L=.5,power=30,col='#ffbe72'):
    p=P(); g=empty(loc,(0,0,0),par); tube([(0,0,0),(0,0,-L)],.004,p['rub'],g,False); cyl(.022,.07,p['blk'],(0,0,-L-.02),par=g); lathe([(0,-.13),(.018,-.127),(.032,-.105),(.034,-.085),(.026,-.055),(.015,-.03),(.014,0)],M('#ffd39a',emit=26,var=0),(0,0,-L-.05),par=g,n=28); point((0,0,-L-.22),power,col,.05,g); return g
def panel(par,loc,rot=(0,0,0)):
    p=P(); g=empty(loc,rot,par); c=M('#6f7276',.45,.5,.15,12,wear='#b0b2b3',wearw=.004); box(.4,.1,.56,c,par=g,bev=.006); box(.34,.01,.5,p['dark'],(0,-.048,0),par=g)
    for i in range(5):
        for s in(-1,1): box(.09,.03,.05,p['blk'],(s*.075,-.06,.17-i*.075),par=g,bev=.003); box(.025,.03,.016,M('#d8432f',.4) if i==1 and s==1 else p['white'],(s*.06,-.08,.17-i*.075),(0,0,s*.3),g,bev=.003)
    box(.4,.012,.56,c,(.4,-.05+.0,0),(0,0,.12),g,bev=.004); plane(.2,.2,img('n2.png'),(.42,-.068,.06),(0,.04,.12),g)
    for x in(-.12,.0,.12): tube([(x,0,.27),(x,0,1.4)],.014,p['steel'],g,False)
    return g
def outlet(par,loc,rot=(0,0,0)): p=P(); g=empty(loc,rot,par); box(.09,.014,.16,p['white'],par=g,bev=.005); [cyl(.024,.004,M('#cfcabd',.5),(0,-.008,z),(math.pi/2,0,0),g) for z in(-.037,.037)]; [box(.004,.004,.012,p['rub'],(x,-.0105,z),par=g,bev=0) for z in(-.037,.037) for x in(-.009,.009)]; return g
def station(par,tex='scr_g.png',glow='#3fe0a0',L=2.6,seed=1,full=True):
    """Верстак вайбкодера: одинаковые вещи во всех базах."""
    p=P(); g=empty(par=par); bench(g,L); z=.862
    monitor(g,(-.55,.16,z),.12,tex); keyboard(g,(-.5,-.14,z),.06); mouse(g,(-.2,-.13,z),.1); lamp(g,(-1.12,.18,z),.35)
    tower(g,(.72,.12,z),-.12,full,glow); router(g,(.17,.24,z),.05); cooler(g,(.1,-.08,z),(0,0,.5),1.0); gpu(g,(.36,-.2,z+.028),(math.pi/2,0,.35),'#c9ccd0','#e0662f',2,.95); psu(g,(1.13,.14,z),-.25)
    cable(g,[(.08,.17,z+.02),(.02,.02,z+.01),(.1,-.24,z+.01),(.26,-.3,z+.01),(.2,-.2,z+.012),(.05,-.28,z+.01)],'#1f66c8'); cable(g,[(.2,.18,z+.02),(.26,.05,z+.01),(.44,.0,z+.008),(.52,.12,z+.02)],'#d98a1e',.005)
    mug(g,(-.92,-.08,z)); can(g,(-1.03,.0,z)); can(g,(-1.15,-.12,z),'#1f8a6a')
    box(.09,.09,.012,M('#f6d95b',.8),(-.83,-.24,z+.006),(0,0,.3),g,bev=.002); return g
