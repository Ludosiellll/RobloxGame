from props import *
def planks(W,D,mat,z=0,n=None,axis=1,par=None,w=.16,t=.03):
    n=int((W if axis==1 else D)/w)
    for i in range(n):
        if axis==1: box(w-.004,D,t,mat,(-W/2+w*(i+.5),0,z-t/2),par=par,bev=.003)
        else: box(W,w-.004,t,mat,(0,-D/2+w*(i+.5),z-t/2),par=par,bev=.003)
def stickers(par,y,items):
    for t,x,z,s,r in items: plane(s,s,img(t),(x,y,z),(0,r,0),par)
# ---------- 1. Контейнер на крыше
def container():
    reset(); p=P(); W,D,H=5.0,6.2,2.65; ca=M('#1f6470',.5,.15,.22,4,bump=.05,wear='#3f3a34',wearw=.002); cb=M('#b04a26',.5,.15,.22,4,bump=.05,wear='#4a3026',wearw=.002); fr=M('#1a525c',.45,.3,.2,6,wear='#5b4a3e',wearw=.004)
    corr(W,H,ca,(0,D/2,0),(0,0,0)); corr(D,H,ca,(-W/2,0,0),(0,0,math.pi/2))
    pl=wood('#5a4029','#94704a',axis=1,rough=.62); planks(W+1.4,D,pl,0,w=.24)
    corr(W+1.5,D,M('#8f9a98',.55,.2,.2,4),(0,D/2,H),(math.pi/2,0,0),d=.03)
    for x in(-W/2+.06,W/2-.02): box(.12,.12,H,fr,(x,D/2-.06,H/2),bev=.01)
    for y in(D/2-.05,): box(W,.1,.12,fr,(0,y,H-.06),bev=.01); box(W,.08,.14,fr,(0,y,.07),bev=.01)
    for i in range(4): box(W+1.2,.08,.1,fr,(0,-D/2+.8+i*1.5,H-.07),bev=.008)
    # правый контейнер, открытые створки, за ними крыша и город
    corr(2.9,H,cb,(W/2,-D/2+1.45,0),(0,0,-math.pi/2)); y0=-D/2+2.9; y1=D/2-.12; box(.12,.12,H,fr,(W/2,y0,H/2),bev=.01); box(.12,y1-y0,.14,fr,(W/2,(y0+y1)/2,H-.07),bev=.01)
    for y,a in((y0,-.35),(y1,.5)):
        g=empty((W/2+.06,y,0),(0,0,a)); s=1 if y==y0 else -1; dl=1.45; corr(dl,H-.1,cb,(dl/2,0,.05),par=g,d=.03); 
        for q in(.35,1.1): cyl(.018,H-.15,p['steel'],(q,-.05,H/2),par=g); [box(.05,.05,.06,p['dark'],(q,-.05,z),par=g) for z in(.4,1.3,2.2)]
        for q in(0.02,dl): box(.05,.05,H-.08,fr,(q,0,H/2),par=g,bev=.005)
    box(16,16,.2,M('#4a4c50',.9,0,.25,2,bump=.3),(W/2+8.05,0,-.13)); box(.25,16,.7,M('#6b6a68',.9,0,.2,3,bump=.2),(W/2+7.2,0,.25))
    r=random.Random(5)
    # чужие базы на соседней крыше
    for i,(x,y,z,c) in enumerate([(13,3,0,'#c9a227'),(13,3,2.7,'#7d3a78'),(13,3,5.4,'#c9ccc8'),(14,9.6,0,'#2d6da3'),(14,9.6,2.7,'#b04a26')]):
        cc=M(c,.55,.1,.2,4,wear='#6b4632',wearw=.02); g=empty((W/2+x,y,z-1.0)); corr(6,2.6,cc,(-1.3,0,0),(0,0,math.pi/2),g); corr(2.6,2.6,cc,(0,-3,0),(0,0,0),g); box(2.7,6.1,.12,cc,(0,0,2.6),par=g); box(.02,1.7,1.2,M('#ffc27a' if i%2 else '#7fe8c0',emit=5,var=0),(-1.36,.4,1.3),par=g,bev=0)
    win=[M(c,emit=e,var=0) for c,e in(('#ffc983',4),('#ffe2b0',3),('#a9d4ff',2.5))]; dk=[M(c,.8,0,.1,1) for c in('#3a4763','#46557a','#2f3b55')]
    for i in range(46):
        x=W/2+30+r.uniform(0,45); y=-26+i*1.9+r.uniform(-2,2); h=r.uniform(6,21); w=r.uniform(3,6); box(w,w,h+14,dk[i%3],(x,y,h/2-7-3),bev=.02)
        for k in range(26):
            if r.random()>.45: box(.05,.42,.55,win[r.randrange(3)],(x-w/2-.03,y-w/2+.5+r.randrange(int(w/.8))*.8,h-3.8-r.randrange(int(h))),bev=0)
    g=empty((-.75,D/2-.55,0)); station(g,'scr_g.png','#3fe0a0',2.8); pegboard(None,(-.5,D/2-.09,1.72),W=1.75); chair(None,(-1.0,1.15,0),2.75)
    plane(1.05,.7,img('board.png'),(1.55,D/2-.1,1.72)); f=p['alu']; box(1.1,.02,.75,f,(1.55,D/2-.085,1.72),bev=.004)
    shelf(None,(-W/2+.36,1.1,0),math.pi/2,1.5,.5,1.95); g=empty((-W/2+.36,1.1,0),(0,0,math.pi/2)); carton(g,(-.4,0,.19),.05); carton(g,(.3,0,.19),-.08,(.5,.32,.3)); toolbox(g,(-.35,0,.78),.05); carton(g,(.35,0,.78),.1,(.36,.3,.22)); 
    for i in range(3): gpu(g,(-.5+i*.17,0,1.45),(math.pi/2,math.pi/2,0),['#2b2d31','#c9ccd0','#2b2d31'][i],n=3)
    psu(g,(.25,0,1.38),.2); psu(g,(.5,.02,1.38),-.1)
    rack(None,(1.75,D/2-.6,0),0,H=1.95,seed=3,fill=.6); plane(.52,.73,img('poster.png'),(-W/2+.06,-.55,1.6),(0,0,math.pi/2)); panel(None,(-1.95,D/2-.1,1.55))
    carton(None,(1.75,.7,0),.3,(.55,.42,.36),True); carton(None,(2.0,1.45,0),-.2,(.42,.34,.3)); cable(None,[(1.5,D/2-.5,.03),(1.1,1.9,.012),(.3,1.6,.012),(-.3,2.0,.012),(-.2,2.6,.012),(-.1,2.85,.5)],'#1f66c8',.009); cable(None,[(1.6,D/2-.4,.03),(1.2,2.1,.012),(.5,1.75,.012),(.1,2.3,.012),(.4,2.8,.3)],'#d98a1e',.008)
    tray(None,(-.6,1.5,H-.2),0,1.5); bulb(None,(.75,1.5,H-.1),.32,26); area((-.6,1.5,H-.26),(-.6,1.5,0),1.4,85,'#ffd7a4',.2); area((W/2+3,1.4,2.6),(0,1.4,.8),3,190,'#7fa8ff',2.4); area((0,-2.6,2.4),(0,2,1),2,42,'#ffcf9a')
    world('#2b3f66',1.0,[(.0,'#e08a5a'),(1,'#101a38'),(.09,'#c97a78'),(.25,'#3d4c7e')]); cam((.95,-2.55,1.72),(.12,1.7,1.2),20); return .55
# ---------- 2. Чердак
def attic():
    reset(); p=P(); W,D=6.4,5.6; pl=wood('#4a2d1a','#9a6a3c',axis=1,rough=.48,coat=.1); planks(W,D,pl,0,w=.17); lm=wood('#6b4527','#b58450',axis=0,rough=.62); bm=wood('#3a2415','#74492a',axis=0,rough=.6); bz=wood('#3a2415','#74492a',axis=2,rough=.6)
    kn=.95; top=3.5; hw=W/2; sl=math.hypot(hw,top-kn); a=math.atan2(top-kn,hw)
    # торцевая стена из досок с круглым окном
    y=D/2; wr=.62; wz=1.98
    for i in range(int(top/.15)+1):
        z=.075+i*.15; half=hw if z<kn else hw*(top-z)/(top-kn)
        if half<.1: continue
        dz=abs(z-wz); c=math.sqrt(max(0,(wr+.02)**2-dz**2)) if dz<wr+.02 else 0
        if c>0:
            for s in(-1,1): box(half-c,.04,.146,lm,(s*(c+(half-c)/2),y,z),bev=.004)
        else: box(half*2,.04,.146,lm,(0,y,z),bev=.004)
    torus(wr,.05,bm,(0,y-.03,wz),(math.pi/2,0,0),n=64); box(.035,.05,wr*2,bz,(0,y,wz)); box(wr*2,.05,.035,bm,(0,y,wz)); 
    gl=M('#cfe4ff',.03,0,0,trans=1,alpha=.12); cyl(wr,.006,gl,(0,y+.01,wz),(math.pi/2,0,0),bev=0,n=64)
    for s in(-1,1):
        g=empty((s*hw,0,kn),(0,(a if s>0 else -a),0)); d=-s
        for i in range(int(sl/.16)+1): box(.156,D,.03,wood('#6b4527','#b58450',axis=1,rough=.62),(d*(i+.5)*.16,0,.03),par=g,bev=.004)
        for k in range(5): box(sl,.09,.15,bm,(d*sl/2,-D/2+.35+k*1.22,-.06),par=g,bev=.01)
        for i in range(6): box(.03,D,.156,wood('#6b4527','#b58450',axis=1,rough=.62),(s*hw,0,.08+i*.16),bev=.004)
    for k in range(5): box(3.5,.07,.15,bm,(0,-D/2+.35+k*1.22,2.45),bev=.01)
    dk=M('#1c120b',.9,0); box(W+1.2,.03,top+.6,dk,(0,D/2+.055,wz+wr+.05+(top+.6)/2),bev=0) # тёмная обшивка за досками: щели не светятся
    for s in(-1,1): box((W+1.2)/2-wr-.02,.03,wz+wr+.05,dk,(s*(wr+.02+((W+1.2)/2-wr-.02)/2),D/2+.055,(wz+wr+.05)/2),bev=0); g=empty((s*hw,0,kn),0 or (0,(a if s>0 else -a),0)); box(sl+.1,D,.02,dk,(-s*sl/2,0,.075),par=g,bev=0); box(.02,D,kn+.1,dk,(s*(hw+.035),0,kn/2),bev=0)
    box(wr*2+.04,.03,wz-wr-.02,dk,(0,D/2+.055,(wz-wr-.02)/2),bev=0)
    box(.14,D,.2,wood('#3a2415','#74492a',axis=1),(0,0,top-.16),bev=.012)
    g=empty((0,D/2-.5,0)); station(g,'scr_o.png','#ff8b3d',2.8,seed=2)
    for s in(-1,1): box(.03,D,.13,bm,(s*(hw-.03),0,.065),bev=.006); box(.05,D+.1,1.3,dk,(s*(hw+.05),0,.45),bev=0) # плинтус и обшивка: у пола не светится щель
    # гирлянда ламп
    for i in range(7): x=-1.75+i*.58; z=2.3-.13*math.cos((i%2)*3.14); ball(.022,M('#ffc074',emit=24,var=0),(x,D/2-1.02,z-.03)); cyl(.012,.03,p['blk'],(x,D/2-1.02,z))
    tube([(-1.95+i*.29,D/2-1.02,2.44-.13*(1 if i%2 else 0)+(-.0)) for i in range(14)],.004,p['rub'])
    plane(.95,.64,img('board.png'),(-1.55,D/2-.04,1.42)); box(1.0,.02,.69,bm,(-1.55,D/2-.028,1.42),bev=.004); plane(.4,.56,img('poster.png'),(1.25,D/2-.035,1.5),(0,-.03,0)); stickers(None,D/2-.036,[('n1.png',.86,1.62,.13,.08),('n3.png',.88,1.42,.13,-.06)])
    g=empty((-W/2+.62,.9,0),(0,0,math.pi/2)); shelf(g,(0,0,0),0,1.6,.45,1.12,3,'#6b6f73'); carton(g,(-.45,0,.19),.05,(.45,.32,.26)); carton(g,(.25,0,.19),-.06,(.55,.3,.24)); toolbox(g,(-.45,0,.65),0,'#1f5a7a'); 
    for i in range(3): gpu(g,(.1+i*.17,0,.72),(math.pi/2,math.pi/2,0),['#c9ccd0','#2b2d31','#2b2d31'][i])
    carton(g,(-.4,0,1.1),.1,(.4,.3,.22)); cooler(g,(.15,0,1.1),(0,0,.4),1.3); psu(g,(.5,0,1.1),.3)
    # старое кресло-мешок и ковёр
    rug=M('#7a2f2a',.95,0,.25,30,bump=.4); box(2.4,1.6,.018,rug,(.1,.55,.012),bev=.006); [box(2.42,.05,.02,M('#d9b36a',.95,0,.2,30),(.1,.55+s*.68,.013),bev=.004) for s in(-1,1)]
    chair(None,(-.35,1.3,0),2.8,'#5a3a2a'); rack(None,(W/2-1.05,1.75,0),-math.pi/2+.0,H=1.28,seed=5,glow='#ff8b3d',fill=.85); fan(None,(W/2-.95,1.0,.24),(math.pi/2,0,-1.2),.42); carton(None,(1.75,.35,0),.4,(.5,.4,.34),True); carton(None,(2.25,-.15,0),-.1,(.45,.4,.36)); carton(None,(2.25,-.13,.36),.12,(.38,.32,.26))
    cable(None,[(W/2-1.2,1.75,.1),(1.6,1.5,.012),(1.2,1.9,.012),(1.5,2.3,.012),(1.1,2.35,.6)],'#1f66c8',.009); cable(None,[(W/2-1.2,1.9,.1),(1.7,1.75,.012),(1.35,2.1,.012),(1.35,2.4,.5)],'#d98a1e',.008)
    # ночь за окном: луна, крыши
    ball(.55,M('#fff3d6',emit=7,var=.2,scale=2),(1.7,26,8.6)); r=random.Random(9); rf=[M(c,.9,0,.1,1) for c in('#18233a','#1f2c47','#131c30')]
    for i in range(26): x=-13+i*1.05; h=r.uniform(1.0,3.6); box(1.6,1.4,h+8,rf[i%3],(x,17+r.uniform(0,6),h/2-3.4),bev=.01); [box(.18,.03,.24,M('#ffc983',emit=4,var=0),(x-.4+k*.32,16.2,h-.3-r.random()*1.4),bev=0) for k in range(3) if r.random()>.35]
    bulb(None,(.5,.2,2.4),.35,30,'#ffb765'); bulb(None,(-1.6,.35,2.4),.3,22,'#ffb765'); spot((1.6,D/2+4.2,4.6),(-.2,.6,.4),1500,'#9dbdff',26,.4,.12); area((0,-2.3,2.2),(0,2,1),1.6,46,'#ffc890'); point((0,D/2-1.1,2.1),16,'#ffb765',.3)
    world('#1c3060',1.5,[(0,'#3b5488'),(1,'#0c1530'),(.35,'#1a2b56')]); cam((.55,-2.45,1.62),(-.02,1.8,1.32),20); return .75
# ---------- 3. Подвал
def basement():
    reset(); p=P(); W,D,H=6.0,5.8,2.75; bw=brick('#8d9a93','#7c8a84','#59605b',1,.8,.5,.2,(math.pi/2,0,0),.8); bs=brick('#8d9a93','#7c8a84','#59605b',1,.8,.5,.2,(math.pi/2,0,math.pi/2),.8); wn=.95; wh=.42; wx=1.5
    # задняя стена с окошком под потолком
    zt=2.42; zb=zt-wh; box(wx-wn/2+W/2,.2,H,bw,((-W/2+wx-wn/2)/2,D/2+.1,H/2),bev=0); box(W/2-wx-wn/2,.2,H,bw,((W/2+wx+wn/2)/2,D/2+.1,H/2),bev=0); box(wn,.2,zb,bw,(wx,D/2+.1,zb/2),bev=0); box(wn,.2,H-zt,bw,(wx,D/2+.1,(H+zt)/2),bev=0); fr=p['white']
    box(W+.4,.2,.26,bw,(0,D/2+.1,H+.13),bev=0) # до самых досок потолка
    for z in(zb,zt): box(wn+.04,.08,.05,fr,(wx,D/2+.05,z))
    for x in(wx-wn/2,wx,wx+wn/2): box(.04,.08,wh,fr,(x,D/2+.05,(zb+zt)/2))
    for x in(-1,1): box(.2,D,H,bs,(x*(W/2+.1),0,H/2),bev=0)
    fl=M('#6d6a64',.42,0,.3,2.2,bump=.12); [box(1.98,1.9,.1,fl,(-2+i*2,-1.95+j*1.95,-.05),bev=.012) for i in range(3) for j in range(3)]
    jo=wood('#4a321f','#8a6240',axis=1,rough=.75); [box(.09,D,.2,jo,(-W/2+.25+i*.55,0,H-.0),bev=.006) for i in range(11)]; planks(W,D,wood('#4a321f','#8a6240',axis=0,rough=.75),H+.14,axis=0,w=.2)
    cp=p['cop']; gv=M('#a4a8a8',.38,.85,.2,14); bk=p['blk']
    for y,r_,m in((D/2-.35,.055,gv),(D/2-.52,.022,cp),(D/2-.6,.022,cp)): tube(bend([(-W/2,y,H-.18),(W/2-.35,y,H-.18),(W/2-.35,y,.0)],.12),r_,m,None,False)
    for x in(-2.2,-.6,1.0): cyl(.066,.05,gv,(x,D/2-.35,H-.18),(0,math.pi/2,0))
    tube(bend([(-2.55,D/2-.12,0),(-2.55,D/2-.12,2.2),(-2.55,-1.2,2.2)],.12),.07,M('#8f3a26',.55,.3,.3,6,wear='#5a3a2c'),None,False)
    # котёл
    b=empty((W/2-.62,D/2-.75,0)); lathe([(0,.1),(.34,.1),(.36,.13),(.36,1.42),(.33,1.5),(.12,1.56),(0,1.56)],M('#c9c4b4',.4,.1,.15,5,coat=.2,wear='#8a6a4c',wearw=.01),par=b,n=48); [torus(.362,.012,gv,(0,0,z),par=b) for z in(.35,1.2)]; cyl(.045,1.2,gv,(0,0,2.1),par=b); box(.18,.05,.22,M('#5e6064',.4,.6),(0,-.36,.45),par=b); cyl(.04,.02,p['white'],(0,-.39,.48),(math.pi/2,0,0),b); ball(.012,M('#ff5a30',emit=14,var=0),(.055,-.39,.4),b)
    for a in(.8,2.3,3.9,5.4): cyl(.025,.12,bk,(math.cos(a)*.28,math.sin(a)*.28,.05),par=b)
    g=empty((-.45,D/2-.5,0)); station(g,'scr_b.png','#59a6ff',2.7,seed=3); pegboard(None,(-1.0,D/2-.02,1.7),W=1.45,wall='#a8784a'); plane(.95,.64,img('board.png'),(.42,D/2-.025,1.68)); box(1.0,.02,.69,p['alu'],(.42,D/2-.014,1.68),bev=.004)
    chair(None,(-.8,1.15,0),2.75,'#23364a'); g=empty((-W/2+.33,.75,0),(0,0,math.pi/2)); shelf(g,(0,0,0),0,1.7,.48,1.95,4,'#2f6d8f'); carton(g,(-.5,0,.19),.05,(.5,.34,.32)); carton(g,(.3,0,.19),-.06,(.55,.34,.28)); carton(g,(.45,0,.78),.06,(.42,.32,.3)); toolbox(g,(-.4,0,.78)); 
    for i in range(4): lathe([(0,0),(.045,0),(.045,.12),(.036,.13),(.036,.15),(0,.15)],M(['#b3452a','#d9a520','#7a8f3a','#b3452a'][i],.15,0,.15,20,coat=.6),(-.6+i*.13,.05,1.38),par=g); cyl(.04,.018,p['steel'],(-.6+i*.13,.05,1.54),par=g)
    for i in range(3): gpu(g,(.1+i*.17,0,1.45),(math.pi/2,math.pi/2,0),['#2b2d31','#c9ccd0','#2b2d31'][i])
    rack(None,(1.42,D/2-.5,0),0,H=1.72,seed=8,glow='#59a6ff',fill=.75); bucket=lathe([(0,.0),(.12,0),(.15,.26),(.158,.262),(.158,.27),(.146,.268),(.118,.01),(0,.01)],M('#c9502a',.4,0,.12,8),(1.75,.9,0)); carton(None,(1.75,.1,0),.35,(.55,.42,.36),True); carton(None,(2.2,-.5,0),-.15,(.5,.4,.34)); box(.62,.85,.045,M('#4a4038',.95,0,.3,30,bump=.4),(-.1,.75,.02),bev=.01)
    cable(None,[(1.3,D/2-.8,.06),(1.0,1.75,.012),(.5,1.45,.012),(.15,1.9,.012),(.3,2.4,.5)],'#1f66c8',.009); cable(None,[(1.45,D/2-.85,.06),(1.15,1.55,.012),(.45,1.2,.012),(-.05,1.8,.012),(.15,2.4,.4)],'#d98a1e',.008)
    tray(None,(-.7,1.1,H-.17),0,1.5); area((-.7,1.1,H-.24),(-.7,1.1,0),1.4,110,'#e9f3df',.2); bulb(None,(1.35,.7,H-.05),.32,26,'#ffb765'); area((0,-2.6,2.3),(0,2,1),1.8,46,'#e8dcc0'); spot((wx+.6,D/2+2.2,4.6),(wx-.3,1.2,0),900,'#a9c4ff',30,.3,.1); box(4,.05,2,M('#28406a',emit=1.6,var=.3,scale=2),(wx,D/2+1.4,2.4),bev=0)
    world('#1a2436',.35); cam((.75,-2.6,1.6),(-.08,1.8,1.18),20); return .45
if __name__=='__main__':
    import sys,time; n=sys.argv[1]; q=sys.argv[2] if len(sys.argv)>2 else 'p'; t=time.time(); e=globals()[n]()
    print('build',round(time.time()-t,1)); 
    if q=='p': render(f'{HERE}/out/{n}_p.png',800,450,14,e)
    else: render(f'{HERE}/out/{n}.png',1920,1080,72,e)
    print('render',round(time.time()-t,1))
