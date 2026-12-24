"""База: контейнер-этаж по частям, верстак, терминал, клетка, ядра, дрон, коробка, сундук. Каркас — в стадах (scale=1), вещи — в метрах."""
from world_hw import *
PAINT=dict(teal=('#2b7480','#8a4526'),rust=('#b5491f','#4f3024'),navy=('#2c4c86','#7a4a34'),gold=('#e2ab36','#8a5a1c'))
def paint(k,metal=.15): c,w=PAINT[k]; return rusty(c,w,metal,.62 if k!='gold' else .72)
def rusty(col,rust,metal=.15,edge=.6,scale=.45):
    """Краска с ржавыми пятнами и потёками: единицы — стады."""
    key=('rusty',col,rust,metal,edge)
    if key in kit.MATS: return kit.MATS[key]
    m,n,l,b=newmat('rusty'); kit.MATS[key]=m; tc=n.new('ShaderNodeTexCoord'); geo=n.new('ShaderNodeNewGeometry')
    def noise(sc,st=(1,1,1),d=8,r=.6):
        mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=st; l.new(geo.outputs['Position'],mp.inputs[0]); x=n.new('ShaderNodeTexNoise'); x.inputs['Scale'].default_value=sc; x.inputs['Detail'].default_value=d; x.inputs['Roughness'].default_value=r; l.new(mp.outputs[0],x.inputs['Vector']); return x.outputs[0]
    def ramp(v,a,c,lo,hi):
        r=n.new('ShaderNodeMapRange'); r.inputs[1].default_value=a; r.inputs[2].default_value=c; r.inputs[3].default_value=lo; r.inputs[4].default_value=hi; l.new(v,r.inputs[0]); return r.outputs[0]
    def mix(f,a,c,bl='MIX'):
        x=n.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=bl; l.new(f,x.inputs[0]) if not isinstance(f,float) else setattr(x.inputs[0],'default_value',f)
        for s,v in((6,a),(7,c)): (l.new(v,x.inputs[s]) if not isinstance(v,str) else setattr(x.inputs[s],'default_value',hexc(v)))
        return x.outputs[2]
    big=noise(scale); streak=noise(1.6,(1,1,.09)); fine=noise(6)
    ad=n.new('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; ad.inputs[1].default_value=.45; l.new(streak,ad.inputs[0]); m2=n.new('ShaderNodeMath'); m2.operation='MULTIPLY'; m2.inputs[1].default_value=.6; l.new(big,m2.inputs[0]); l.new(m2.outputs[0],ad.inputs[2])
    ru=ramp(ad.outputs[0],edge-.03,edge+.03,0,1); dirt=ramp(streak,.35,.75,0,.55); base=mix(dirt,col,'#1d1a18'); base=mix(ramp(fine,.62,.7,0,.35),base,'#d8d4c8'); rc=mix(ramp(fine,.3,.7,0,1),rust,'#2e1a12'); l.new(mix(ru,base,rc),b.inputs['Base Color'])
    rr=n.new('ShaderNodeMix'); l.new(ru,rr.inputs[0]); rr.inputs[2].default_value=.42 if metal<.5 else .28; rr.inputs[3].default_value=.88; l.new(rr.outputs[0],b.inputs['Roughness']); b.inputs['Metallic'].default_value=metal; return m
STEEL=lambda:rusty('#24464c','#6b4632',.35,.66)
# ---------- каркас (стады)
def wall(k):
    def f(g):
        W,H=8.667,10.2; m=paint(k); corr(W,H,m,(0,.13,0),(0,0,0),g,p=1.083,d=.26,t=.05); fr=paint(k)
        for z in(.12,H-.12): box(W,.36,.24,fr,(0,0,z),par=g,bev=0)
    f.__name__='b_wall_'+k; model(1024,scale=1,ao=2.2)(f)
def door(k):
    def f(g):
        W,H=6.1,9.9; m=paint(k); p=P(); st=M('#8f9599',.4,.85,.2,2,wear='#d0d4d6',wearw=.02); corr(W-.5,H-.5,m,(0,.06,.25),(0,0,0),g,p=1.4,d=.2,t=.05)
        for x in(-W/2+.18,W/2-.18): box(.36,.42,H,m,(x,0,H/2),par=g,bev=.05)
        for z in(.18,H-.18): box(W-.6,.42,.36,m,(0,0,z),par=g,bev=.05)
        for x in(-1.4,1.5):
            cyl(.1,H-.3,st,(x,-.3,H/2),par=g,n=8,bev=0); [box(.4,.2,.3,st,(x,-.28,z),par=g,bev=0) for z in(.5,3.2,6.8,H-.5)]; box(1.5,.12,.16,st,(x-.6,-.42,3.9),(0,.12,0),g,bev=0); box(.3,.24,.42,p['dark'],(x-1.2,-.4,3.85),par=g,bev=0)
        for z in(1.2,5,8.7): box(.2,.6,.8,st,(W/2+.02,0,z),par=g,bev=0)
        pic(g,'volt',1.1,1.1,(-2.25,-.24,7.4)) if k!='gold' else None
    f.__name__='b_door_'+k; model(1024,scale=1,ao=2)(f)
for _k in PAINT: wall(_k); door(_k)
@model(1024,scale=1,ao=2.4)
def b_frame(g):
    W,D,H=26,16,11; m=STEEL(); x1,y1=W/2,D/2
    for x in(-x1+.3,x1-.3):
        for y in(-y1+.3,y1-.3): box(.7,.7,H,m,(x,y,H/2),par=g,bev=.05); [box(.86,.86,.6,m,(x,y,z),par=g,bev=.05) for z in(.3,H-.3)]
        box(.45,D-1,.6,m,(x,0,H-.3),par=g,bev=.04); box(.45,D-1,.4,m,(x,0,.0),par=g,bev=0)
    for y in(-y1+.3,y1-.3): box(W-1,.5,.7,m,(0,y,H-.35),par=g,bev=.04)
    box(W-1,.5,.42,m,(0,-y1+.3,-.0),par=g,bev=0); box(W-1,.5,.42,m,(0,y1-.3,.0),par=g,bev=0)
    for i in range(5): box(W-1,.32,.42,m,(0,-y1+2.7+i*2.65,H-.78),par=g,bev=0)
    for s in(-1,1): box(.34,.34,2.9,m,(s*(x1-1.3),-y1+.3,H-1.6),(0,s*.785,0),g,bev=0)
@model(1024,scale=1,ao=1.2,minbev=1)
def b_floor(g):
    w=wood('#5a4029','#9c7850',axis=1,rough=.6,scale=.28); n=11; W=13.0
    for i in range(n): u=W/n; box(u-.035,16,.3,w,(-W/2+u*(i+.5),0,-.15),par=g,bev=.02); [cyl(.06,.02,P()['dark'],(-W/2+u*(i+.5)+s*.35,y,0),par=g,n=6,bev=0) for s in(-1,1) for y in(-7.6,-2.5,2.6,7.6)]
@model(1024,scale=1,ao=2)
def b_roof(g):
    m=rusty('#7e8a88','#6b4632',.4,.6); corr(8.667,16,m,(0,8,0),(PI/2,0,0),g,p=1.083,d=.22,t=.05)
@model(1024,scale=1,ao=1.6)
def b_balcony(g):
    """Галерея перед верхним этажом: x −13…17.4, глубина 2,6, перила; y=0 — уровень пола. Собрано лицом −Y, а в игре перёд участка −Z, поэтому зеркалим."""
    g=empty((0,0,0),(0,0,0),g,(1,-1,1))
    m=STEEL(); x0,x1=-13,17.4; W=x1-x0; c=(x0+x1)/2; y0,y1=-10.6,-8
    for y in(y0+.15,y1-.1): box(W,.3,.5,m,(c,y,-.25),par=g,bev=0)
    for i in range(30): box(.7,2.4,.08,M('#4a4f53',.5,.7,.2,2),(x0+.55+i*(W-1.1)/29,(y0+y1)/2,-.06),par=g,bev=0)
    for i in range(8): x=x0+.2+i*(W-.4)/7; box(.18,.18,3.3,m,(x,y0+.15,1.65),par=g,bev=0)
    for z in(3.3,2.2,1.1): cyl(.1 if z>3 else .06,W-.2,m,(c,y0+.15,z),(0,PI/2,0),g,n=8,bev=0)
    for x in(x0+.15,x1-.15): [cyl(.1 if z>3 else .06,2.4,m,(x,(y0+y1)/2,z),(PI/2,0,0),g,n=8,bev=0) for z in(3.3,2.2,1.1)] if x>0 else cyl(.1,2.4,m,(x,(y0+y1)/2,3.3),(PI/2,0,0),g,n=8,bev=0)
    for x in(-9,0,9): box(.26,3.4,.26,m,(x,y1-.3,-1.6),(.72,0,0),g,bev=0)
@model(1024,scale=1,ao=1.6)
def b_stairs(g):
    """Марш у правой стены: x 13,4…17,2, от (z −8, y 0) вверх к (z 3,5, y 11), площадка до z 7,7. Зеркалим, как галерею."""
    g=empty((0,0,0),(0,0,0),g,(1,-1,1))
    m=STEEL(); gr=M('#50565a',.5,.7,.2,2,wear='#9aa0a4',wearw=.03); xa,xb=13.45,17.15; c=(xa+xb)/2; n=13; run,rise=11.5,11.0; L=math.hypot(run,rise); a=math.atan2(rise,run)
    for x in(xa,xb): box(.22,L,.75,m,(x,-8+run/2,rise/2-.15),(a,0,0),g,bev=0)
    for i in range(n): box(xb-xa,.95,.14,gr,(c,-8+run*(i+.5)/n,rise*(i+1)/n-.07),par=g,bev=0); box(xb-xa,.06,.2,M('#d9a51e',.5,0,.2,2),(c,-8+run*(i+.5)/n-.48,rise*(i+1)/n-.1),par=g,bev=0)
    box(xb-xa+.2,4.2,.24,gr,(c,3.5+2.1,rise-.12),par=g,bev=0)
    for x in(xb,):
        for i in range(5): t=i/4; box(.16,.16,3.2,m,(x,-8+run*t,rise*t+1.6),par=g,bev=0)
        for d in(3.2,1.7): tube([(x,-8,d),(x,3.5,rise+d),(x,7.6,rise+d)],.1 if d>3 else .06,m,g,False)
        box(.16,.16,3.2,m,(x,7.6,rise+1.6),par=g,bev=0)
    for d in(3.2,1.7): tube([(xb,7.6,rise+d),(xa,7.6,rise+d)],.08,m,g,False)
    for y in(7.5,): [box(.35,.35,rise,m,(x,y,rise/2),par=g,bev=0) for x in(xa+.1,xb)]; tube([(xb,7.5,.3),(xb,2.5,rise-3.4)],.09,m,g,False)
@model(512,scale=1,ao=1)
def b_lamp(g):
    p=P(); box(6.4,.7,.22,M('#d9d6cc',.45,0,.08,2),(0,0,-.16),par=g,bev=.04,taper=(1,1)); [cyl(.02,.9,p['steel'],(x,0,.4),par=g,n=5,bev=0) for x in(-2.4,2.4)]
    for y in(-.17,.17): cyl(.1,6,M('#ffe2b4',emit=8,var=0),(0,y,-.33),(0,PI/2,0),g,0,8)
@model(512,scale=1,ao=1)
def b_sign(g):
    """Вывеска над входом: рамка с лампочками, внутри экран name."""
    p=P(); m=M('#23262b',.45,.5,.2,2,wear='#7d8388',wearw=.02); box(15,.5,2.9,m,(0,0,1.45),par=g,bev=.08); box(14.2,.1,2.2,p['blk'],(0,-.22,1.45),par=g,bev=0); screen('name',13.6,1.9,(0,-.3,1.45),par=g); b=M('#ffcf7a',emit=6,var=0)
    for i in range(19): x=-7.2+i*.8; [ball(.13,b,(x,-.28,z),g,n=6) for z in(.18,2.72)]
    for x in(-5.5,5.5): box(.2,.2,2.2,m,(x,.5,.5),(.6,0,0),g,bev=0)
# ---------- верстак (метры)
@model(1024,ao=.5,minbev=.011,curve=0)
def desk(g):
    p=P(); q=empty((0,0,0),(0,0,0),g); bench(q,2.42,.74,.86); z=.862; fr=p['dark']
    # полка для ядер
    w=wood('#5a3018','#b8763e',axis=0,rough=.42,coat=.15); box(2.4,.34,.045,w,(0,.24,2.015),par=g,bev=.006); [tube([(x,.4,1.75),(x,.12,1.99)],.014,fr,g,False) for x in(-1.0,0,1.0)]; [cyl(.14,.02,fr,((i-2)*1.65/3.6,.7/3.6,2.045),par=g,n=20,bev=0) for i in range(5)]; glow(g,2.3,.014,(0,.072,2.0),'#ffd9a0')
    # главный экран и боковой
    m=empty((-.12,.16,z),(0,0,0),g); box(1.42,.05,.84,p['blk'],(0,0,.55),par=m,bev=.014); screen('main',1.36,.77,(0,-.0275,.555),par=m); box(1.36,.004,.77,M('#05080a',.1,0,0),(0,-.0255,.555),par=m,bev=0); box(.1,.05,.3,fr,(0,.05,.2),par=m,bev=0); box(.42,.24,.02,fr,(0,.02,.012),par=m,bev=.004); glow(m,.02,.008,(.66,-.026,.145),'#5dff8a')
    [plane(.11,.11,img(t),(x,-.0285,.92),(0,a,0),m) for t,x,a in(('n1.png',-.62,.1),('n3.png',.6,-.1))]
    # системник с гнездом под ядро
    t=empty((.93,.08,z),(0,0,-.3),g); c=M('#3a3c40',.42,.6,.15,14,wear='#a5a7a8',wearw=.004); box(.34,.42,.62,c,(0,0,.31),par=t,bev=.012); box(.28,.02,.56,p['blk'],(0,-.212,.31),par=t,bev=0); cyl(.095,.03,fr,(0,-.225,.42),(PI/2,0,0),t,n=22); torus(.088,.01,M('#ffcf7a',emit=6,var=0),(0,-.243,.42),(PI/2,0,0),t,22,4); light('socket',(0,-.27,.42),t); [fanp(t,.12,(x,-.224,.15),(0,0,0),'#3fe0a0') for x in(-.065,.065)]; tube([(.1,-.0,.62),(.16,.1,.75),(.1,.2,.5)],.01,p['cop'],t); card(t,(0,.0,.66),(0,0,.15),.8)
    pic(g,'kb',.52,.19,(-.2,-.17,z+.026),(-PI/2+.06,0,.03)); box(.54,.205,.022,M('#17181a',.5),(-.2,-.17,z+.012),(.06,0,.03),g,bev=.004); mouse(g,(.2,-.16,z),.1); mug(g,(-.95,-.1,z)); can(g,(-1.07,.02,z)); can(g,(-1.12,-.16,z),'#1f8a6a'); router(g,(.55,.22,z),.1); psu(g,(-1.0,.0,.275),.3); 
    a=M('#1f5a45',.35,.2,.12,10,coat=.3,wear='#b9b6ae',wearw=.003); cyl(.08,.02,a,(-1.02,.22,z+.01),par=g,n=16); tube([(-1.02,.22,z+.02),(-1.1,.22,z+.3),(-.92,.1,z+.52)],.008,a,g,False); h=empty((-.92,.1,z+.52),(.3,-.6,0),g); lathe([(0,.05),(.03,.04),(.085,-.07),(.08,-.07),(.02,.03)],a,par=h,n=16); ball(.035,M('#ffd9a0',emit=8,var=0),(0,0,-.045),h,n=8); light('lamp',(-.88,.05,z+.42),g)
    cable(g,[(.08,.3,z+.02),(.3,.05,z+.01),(.45,-.2,z+.01),(.62,-.3,z+.01),(.72,-.2,z+.02)],'#1f66c8',.008); cable(g,[(.55,.15,z+.02),(.5,-.05,z+.01),(.62,-.12,z+.01),(.8,-.22,z+.02)],'#d98a1e',.007); carton(g,(.55,0,.27),.1,(.42,.34,.3)); toolbox(g,(-.1,0,.275),.05); [cable(g,[(.9+i*.05,.3,z),(1.0+i*.04,.34,.5),(.9-i*.2,.3,.03),(.6-i*.3,.1,.012),(.3-i*.4,-.45,.012)],c_,.009) for i,c_ in enumerate(('#1a1b1e','#c9502a'))]
@model(1024,ao=.5)
def terminal(g):
    p=P(); c=M('#d98a1e',.42,.15,.16,8,wear='#5f5a52',wearw=.006); d=p['dark']; W=.82; box(W+.06,.62,.12,d,(0,.05,.06),par=g,bev=.01); box(W,.5,.9,c,(0,.08,.56),par=g,bev=.02); s=empty((0,-.06,1.0),(-.32,0,0),g); box(W+.02,.2,.86,c,(0,.1,.42),par=s,bev=.02); box(W-.08,.02,.62,p['blk'],(0,-.006,.47),par=s,bev=.006); box(.66,.004,.5,M('#05080a',.1,0,0),(0,-.0175,.48),par=s,bev=0); screen('main',.66,.5,(0,-.021,.48),par=s); glow(s,.66,.012,(0,-.0175,.79),'#ffcf5a')
    k=empty((0,-.2,1.0),(.35,0,0),g); box(W,.26,.05,d,(0,0,0),par=k,bev=.008); pic(k,'kb',.5,.18,(-.1,0,.0265),(-PI/2,0,0)); [cyl(.035,.03,M(q,.4,0,.05,coat=.4),(.25+(i%2)*.09,-.045+(i//2)*.09,.035),par=k,n=12,bev=0) for i,q in enumerate(('#c5301f','#2f8f6a','#e6e2d6','#1f66c8'))]
    box(.3,.02,.14,p['blk'],(0,-.176,.72),par=g,bev=.004); box(.22,.012,.02,p['steel'],(0,-.186,.72),par=g,bev=0); pic(g,'haz',W-.02,.09,(0,-.1735,.2)); pic(g,'mesh',.5,.22,(0,-.1735,.42)); cyl(.018,.5,p['steel'],(.3,.25,1.95),par=g,n=8,bev=0); dd=empty((.3,.24,2.22),(-.9,0,.4),g); lathe([(0,-.03),(.1,-.0),(.19,.07),(.2,.07),(.1,-.02)],M('#e6e2d6',.4,.1,.08),par=dd,n=20); cyl(.006,.16,p['steel'],(0,0,.06),par=dd,n=5,bev=0); ball(.018,p['red'],(0,0,.15),dd,n=8); cyl(.05,.09,M('#ffab40',emit=6,var=0),(-.3,.2,1.82),par=g,n=12,bev=0); cyl(.055,.02,d,(-.3,.2,1.87),par=g,n=12,bev=0); [tube([(.2+i*.08,.3,.5),(.3+i*.08,.42,.3),(.35+i*.1,.45,.02)],.012,M(q,.5),g) for i,q in enumerate(('#1a1b1e','#c9502a'))]
@model(1024,ao=.6)
def cage(g):
    st=M('#3c4147',.42,.8,.2,12,wear='#a9aeb2',wearw=.006); W,H=1.22,1.75; box(W,W,.1,st,(0,0,.05),par=g,bev=.01); box(W,W,.09,st,(0,0,H),par=g,bev=.012); pic(g,'haz',W-.04,.07,(0,-W/2-.002,.05)); pic(g,'mesh',W-.12,W-.12,(0,0,.102),(-PI/2,0,0)); n=6
    for s in(-1,1): [cyl(.02,H-.12,st,(s*(W/2-.05),-W/2+.05+i*(W-.1)/n,H/2),par=g,n=8,bev=0) for i in range(n+1)]
    [cyl(.02,H-.12,st,(-W/2+.05+i*(W-.1)/n,W/2-.05,H/2),par=g,n=8,bev=0) for i in range(1,n)]; [box(W-.06,.03,.05,st,(0,W/2-.05,z),par=g,bev=0) for z in(.6,1.2)]; [box(.03,W-.06,.05,st,(s*(W/2-.05),0,z),par=g,bev=0) for z in(.6,1.2) for s in(-1,1)]
    d=part('door',(-W/2+.08,-W/2+.05,.1),g); [cyl(.02,H-.18,st,(.08+i*(W-.32)/5,0,(H-.18)/2),par=d,n=8,bev=0) for i in range(6)]; [box(W-.18,.035,.05,st,((W-.18)/2,0,z),par=d,bev=0) for z in(.05,.55,1.1,H-.22)]; box(.17,.05,.2,M('#c59a4a',.35,.9,.1,20),(W-.25,-.04,.78),par=d,bev=.012); tube([(W-.31,-.04,.88),(W-.31,-.04,.98),(W-.19,-.04,.98),(W-.19,-.04,.88)],.016,P()['steel'],d); cyl(.02,.02,P()['rub'],(W-.25,-.068,.79),(PI/2,0,0),d,n=8,bev=0)
    [cyl(.045,.07,M('#ff5a40',emit=6,var=0),(s*(W/2-.12),-W/2+.12,H+.08),par=g,n=10,bev=0) for s in(-1,1)]; tube(bend([(-.12,0,H),(-.12,0,H+.18),(.12,0,H+.18),(.12,0,H)],.05,3),.022,st,g,False)
@model(512)
def noteboard(g):
    w=wood('#4a2d1a','#8f5c32',axis=0,rough=.5); box(1.42,.03,.96,w,(0,-.015,0),par=g,bev=.006); pic(g,'board',1.34,.88,(0,-.0305,0),rough=.9)
@model(1024,ao=.4)
def chest(g):
    p=P(); c=M('#3b3270',.4,.3,.15,9,coat=.3,wear='#a79fd8',wearw=.006); go=M('#d8a63c',.28,1,.1,24,wear='#fff0b0',wearw=.004); W,D,H=.92,.6,.42; box(W,D,H,c,(0,0,H/2+.03),par=g,bev=.02); [box(.08,D+.03,H+.02,go,(x,0,H/2+.03),par=g,bev=.008) for x in(-.33,.33)]; box(W+.02,D+.02,.05,go,(0,0,.05),par=g,bev=.006); box(W-.06,D-.06,.02,M('#ffd86a',emit=4,var=0),(0,0,H+.035),par=g,bev=0); glow(g,.5,.012,(0,-D/2-.002,.3),'#ffcf5a'); box(.17,.03,.17,go,(0,-D/2-.01,.36),par=g,bev=.012)
    q=part('lid',(0,D/2,H+.04),g); 
    def arc(x0,x1,r,m): 
        n=10; pr=[(-D/2+r*math.cos(PI*i/n),r*.72*math.sin(PI*i/n)) for i in range(n+1)]; poly(pr,x1-x0,m,((x0+x1)/2,0,0),(PI/2,0,PI/2),q,0)
    arc(-W/2,W/2,D/2,c); [arc(x-.045,x+.045,D/2+.014,go) for x in(-.33,.33)]; box(W+.02,.03,.05,go,(0,-D-.0,.03),par=q,bev=0); s=empty((0,-D-.02,-.03),(0,0,0),q); box(.13,.03,.16,go,(0,0,0),par=s,bev=.01); glow(s,.05,.05,(0,-.017,.0),'#6fe9ff',(0,PI/4,0))
@model(1024,ao=.5)
def box_new(g):
    c=M('#b0854f',.85,0,.16,9,bump=.08); tp=M('#e0b23c',.35,0,.05); W,D,H=.86,.72,.62; t=.018
    [box(a,b,H,c,(x,y,H/2),par=g,bev=0) for x,y,a,b in((0,D/2,W,t),(0,-D/2,W,t),(W/2,0,t,D),(-W/2,0,t,D))]; box(W,D,.02,c,(0,0,.01),par=g,bev=0); box(W-.04,D-.04,.02,M('#d9c9a8',.95,0,.2,40),(0,0,H*.45),par=g,bev=0); box(W*1.004,.1,.01,tp,(0,0,.004),par=g,bev=0); [box(.004,.1,H,tp,(s*(W/2+.0105),0,H/2),par=g,bev=0) for s in(-1,1)]; plane(.3,.18,img('label.png'),(.18,-D/2-.0105,.38),par=g); pic(g,'volt',.13,.13,(-.28,-D/2-.0105,.2)); [poly([(-.05,0),(0,.08),(.05,0)],.003,M('#3a2a1c',.8),(-.3+i*.12,-D/2-.011,.42),(PI/2,0,0),g) for i in(0,1)]
    for i,(s,a) in enumerate(((-1,'y'),(1,'y'),(-1,'x'),(1,'x'))):
        if a=='y': q=part(f'flap{i+1}',(0,s*D/2,H),g); box(W-.01,D/2-.004,.016,c,(0,-s*D/4,.016),par=q,bev=0); box(.1 if 0 else W*.999,.05,.003,tp,(0,-s*(D/2-.027),.0255),par=q,bev=0)
        else: q=part(f'flap{i+1}',(s*W/2,0,H),g); box(W*.36,D-.05,.014,c,(-s*W*.18,0,.0),par=q,bev=0)
# ---------- ядра
def cbase(g,m): cyl(.115,.03,m,(0,0,.015),par=g,n=20,bev=.004); cyl(.06,.02,P()['gold'],(0,0,.005),par=g,n=14,bev=0)
@model(512,ao=.2,minbev=.002)
def core_gpd(g):
    w=M('#2f9f77',.35,.1,.1,14,coat=.4,wear='#c9efe0',wearw=.003); d=M('#123b2d',.4,.3,.1,14); cbase(g,d); [cyl(.088,.05,w,(0,0,.06+i*.062),par=g,n=24,bev=.008) for i in range(4)]; [cyl(.074,.014,M('#7dffce',emit=6,var=0),(0,0,.0915+i*.062),par=g,n=20,bev=0) for i in range(3)]; lathe([(0,.0),(.088,0),(.07,.035),(.03,.05),(0,.05)],w,(0,0,.27),par=g,n=24); ball(.02,M('#7dffce',emit=8,var=0),(0,0,.325),g,n=10); [cyl(.01,.24,d,(math.cos(a)*.093,math.sin(a)*.093,.155),par=g,n=6,bev=0) for a in(.8,2.35,3.93,5.5)]
@model(512,ao=.2,minbev=.002)
def core_claw(g):
    t=M('#c9643a',.6,0,.16,10,bump=.1,wear='#f0c0a0',wearw=.003); c=M('#efe2cc',.6,0,.08,10); d=M('#3a1c10',.5); cbase(g,d); box(.21,.17,.2,t,(0,0,.135),par=g,bev=.028,seg=2); box(.165,.02,.125,c,(0,-.082,.15),par=g,bev=.008); box(.14,.006,.1,M('#1c0f0a',.15),(0,-.0935,.15),par=g,bev=0)
    [box(.018,.003,.03,M('#ffb489',emit=7,var=0),(x,-.098,.158),par=g,bev=0) for x in(-.03,.03)]; box(.045,.003,.009,M('#ffb489',emit=7,var=0),(0,-.098,.125),par=g,bev=0); box(.2,.08,.018,t,(0,-.13,.045),(.18,0,0),g,bev=.005); [box(.022,.018,.008,c,(-.07+i*.028,-.12-j*.024,.058-j*.004),(.18,0,0),g,bev=0) for i in range(6) for j in range(2)]; box(.08,.04,.03,t,(0,.02,.245),par=g,bev=.008); [box(.05,.004,.006,d,(0,.087,.1+i*.02),par=g,bev=0) for i in range(5)]
@model(512,ao=.2,minbev=.002)
def core_deep(g):
    b=M('#2f63c9',.3,.2,.12,10,coat=.5,wear='#b9cdf5',wearw=.003); br=M('#c59a4a',.28,1,.1,20); cbase(g,M('#10254f',.4)); [cyl(.012,.09,br,(math.cos(a)*.07,math.sin(a)*.07,.06),(math.sin(a)*-.3,math.cos(a)*.3,0),g,n=6,bev=0) for a in(.8,2.35,3.93,5.5)]; ball(.108,b,(0,0,.18),g,n=22); torus(.109,.009,br,(0,0,.18),par=g,n=24,m=6); cyl(.062,.03,br,(0,-.1,.185),(PI/2,0,0),g,n=20); ball(.05,M('#7db4ff',emit=5,var=0),(0,-.098,.185),g,(1,.45,1),n=14); [ball(.008,br,(math.cos(a)*.054,-.117,.185+math.sin(a)*.054),g,n=6) for a in[i*PI/3 for i in range(6)]]
    [cyl(.024,.02,br,(s*.1,-.035,.185),(0,PI/2,0),g,n=12,bev=0) for s in(-1,1)]; cyl(.04,.035,b,(0,0,.292),par=g,n=16); cyl(.045,.01,br,(0,0,.312),par=g,n=16,bev=0); tube([(0,.02,.31),(0,.02,.35),(0,-.02,.35)],.008,br,g); [box(.012,.05,.05,b,(s*.05,.1,.18),(0,0,s*.4),g,bev=.004) for s in(-1,1)]
@model(512,ao=.2,minbev=.002)
def core_gem(g):
    te=M('#23a9b3',.25,.2,.12,10,coat=.5,wear='#c9f5f5',wearw=.003); go=M('#e0ad3a',.25,1,.08,24); box(.24,.17,.03,M('#0e3c44',.4),(0,0,.015),par=g,bev=.006); 
    for s,m,o in((-1,te,go),(1,go,te)):
        q=empty((s*.058,0,.03),(0,0,0),g); box(.085,.095,.25,m,(0,0,.125),par=q,bev=.01,taper=(.86,.86)); [box(.092-.004*i,.102-.004*i,.012,o,(0,0,.04+i*.06),par=q,bev=0) for i in range(4)]; poly([(-.036,0),(.036,0),(0,.05)],.07,o,(0,0,.25),(PI/2,0,0),q,0); [box(.012,.003,.022,M('#a8fbff' if s<0 else '#fff0b0',emit=7,var=0),(x,-.0475+.0035*k*.8,.07+k*.06),par=q,bev=0) for x in(-.018,.018) for k in range(3)]
    box(.05,.03,.02,go,(0,0,.2),par=g,bev=0); glow(g,.03,.008,(0,-.0155,.2),'#a8fbff')
@model(512,ao=.2,minbev=.002)
def core_grok(g):
    k=M('#101114',.3,.4,.2,8,coat=.4,wear='#5a5f68',wearw=.003); cbase(g,M('#24262b',.4,.5)); r=empty((0,0,.03),(.0,.06,0),g)
    box(.19,.06,.13,k,(.0,0,.065),(0,.0,0),r,bev=.006); poly([(-.095,0),(.03,0),(-.01,.1),(-.095,.16)],.06,k,(-.008,0,.14),(PI/2,0,0),r,.004); poly([(.045,0),(.095,0),(.095,.13),(.01,.1)],.06,k,(.01,-.004,.142),(PI/2,.05,0),r,.004)
    rd=M('#ff4d5e',emit=8,var=0); box(.17,.05,.012,rd,(0,0,.134),par=r,bev=0); tube([(.03,0,.14),(-.002,0,.24),(.03,0,.265)],.013,rd,r,False); [tube([(a,-.0315,b),(c,-.0315,d)],.0035,rd,r,False) for a,b,c,d in((-.03,.13,-.05,.08),(-.05,.08,-.02,.04),(-.05,.08,-.08,.05),(.06,.13,.05,.09),(.05,.09,.075,.06))]; [box(.022,.03,.025,k,(x,y,.045),(.4*i,.5,i),g,bev=0) for i,(x,y) in enumerate(((.1,-.05),(-.1,.05),(.09,.06)))]
@model(1024,ao=.4)
def drone(g):
    p=P(); o=M('#e6e2d6',.4,.1,.1,10,wear='#8a8779',wearw=.005); a=M('#d9622b',.4,.1,.1,10,coat=.3); d=p['dark']; box(.46,.52,.17,o,(0,0,.32),par=g,bev=.05,seg=2); box(.3,.3,.06,a,(0,.03,.42),par=g,bev=.02); box(.3,.03,.09,p['blk'],(0,-.262,.32),par=g,bev=.01); [glow(g,.05,.05,(s*.07,-.279,.322),'#6fe9ff') for s in(-1,1)]; cyl(.012,.12,d,(0,.1,.5),par=g,n=6,bev=0); ball(.022,M('#ff4a30',emit=7,var=0),(0,.1,.57),g,n=8)
    for i,(sx,sy) in enumerate(((-1,-1),(1,-1),(-1,1),(1,1))):
        x,y=sx*.52,sy*.46; tube([(sx*.18,sy*.18,.33),(x,y,.38)],.026,d,g,False); cyl(.05,.1,a,(x,y,.4),par=g,n=14,bev=0); torus(.25,.014,o,(x,y,.44),par=g,n=26,m=5); [box(.24,.012,.012,d,(x+math.cos(q)*.13,y+math.sin(q)*.13,.44),(0,0,q),g,bev=0) for q in(.5,.5+2*PI/3,.5+4*PI/3)]; r=part(f'rotor{i+1}',(x,y,.465),g); box(.44,.035,.006,p['blk'],(0,0,0),(.12,0,.6),r,bev=0); cyl(.02,.02,p['steel'],par=r,n=8,bev=0); glow(g,.02,.03,(x,y-.0505,.4),'#5dff8a' if sy>0 else '#ff4a30')
    [tube(bend([(s*.14,.0,.26),(s*.3,.0,.18),(s*.3,0,.02)],.05,2),.016,d,g,False) for s in(-1,1)]; [box(.06,.3,.03,a,(s*.3,0,.02),par=g,bev=0) for s in(-1,1)]; cyl(.06,.06,d,(0,0,.22),par=g,n=14,bev=0)
@model(512,ao=.6)
def cloth(g):
    """Силуэт под тканью для ночного обучения."""
    m=M('#8f98ad',.95,0,.12,8,bump=.2); n=36; rs=((0,1.5),(.13,1.47),(.2,1.36),(.21,1.2),(.36,1.06),(.42,.9),(.4,.6),(.44,.3),(.52,.05),(.56,.0)); vs=[];fs=[]
    for j,(r_,z) in enumerate(rs):
        for i in range(n): a=2*PI*i/n; w=1+.0045*j*j*math.sin(a*7+j*.2)+.03*(j>4)*math.sin(a*3); vs.append((r_*w*math.cos(a)*(1.12 if j>3 else 1),r_*w*math.sin(a)*.86,z+(.02*math.sin(a*7) if j>8 else 0)))
    for j in range(len(rs)-1):
        for i in range(n): k=(i+1)%n; fs.append((j*n+i,(j+1)*n+i,(j+1)*n+k,j*n+k))
    me=bpy.data.meshes.new('c'); me.from_pydata(vs,[],fs); put(me,m,par=g,ang=80); [glow(g,.03,.05,(s*.06,-.19,1.32),'#ffcf5a') for s in(-1,1)]
