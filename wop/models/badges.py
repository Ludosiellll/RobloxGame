"""Картинки десяти значков Roblox (store/badges.json): бойцы игры на цветном фоне. Roblox обрезает их по кругу.
<bpy-python> badges.py бойцы.json папка [сторона] [проб] [ключ]. Готовые — store/scenes/badges.json, пересчёт: tools/figure.luau бойцы.json 'тостер|jab|.3|' 'робот|win|.5|' 'холодильник|roar|.45|' 'утк|tell_hit|.3|' 'тостер|idle|.2|sad' 'книг|roar|.45|' 'кот+crown|taunt|.4|||heads3'
Оси Блендера: x вправо, -y к зрителю, z вверх."""
from figure import *
F=json.load(open(sys.argv[1])); OUT=sys.argv[2]; N=int(sys.argv[3]) if len(sys.argv)>3 else 512; SPP=int(sys.argv[4]) if len(sys.argv)>4 else 48; ONE=sys.argv[5] if len(sys.argv)>5 else None
def fig(i,at=(0,0,0),yaw=18,k=1):
    f=dict(F[i]); f['scale']*=k; put_figure(f,at,math.radians(yaw))
def star(at,k,col='#ffc72e',yaw=0):
    pts=[(math.cos(math.pi/2+i*math.pi/5)*(k if i%2==0 else k*.46),math.sin(math.pi/2+i*math.pi/5)*(k if i%2==0 else k*.46)) for i in range(10)]
    me=bpy.data.meshes.new('s'); me.from_pydata([(x,-k*.16,z) for x,z in pts]+[(x,k*.16,z) for x,z in pts],[],[list(range(10)),list(range(19,9,-1))]+[[i,i+10,(i+1)%10+10,(i+1)%10] for i in range(10)]); me.update()
    o=bpy.data.objects.new('s',me); bpy.context.scene.collection.objects.link(o); o.location=at; o.rotation_euler=(0,0,yaw); me.materials.append(M(col,.3,0,.05)); b=o.modifiers.new('b','BEVEL'); b.width=k*.07; b.segments=3
def block(z,col,w=2.5,h=.95,lit=True,x=0): # этаж: контейнер с рёбрами, светлым окном и лампой
    m=M(col,.55,.1,.15); box(w,1.5,h,m,(x,0,z+h/2),bev=.05)
    for i in range(int(w/.2)): box(.07,.05,h*.8,m,(x-w/2+.15+i*.2,-.77,z+h/2),bev=.015)
    box(w*.62,.06,h*.6,M('#232b2f',.6,0,.05),(x-w*.1,-.8,z+h*.48),bev=.03); box(w*.54,.05,h*.46,M('#ffd98a',.5,0,0,emit=3.2 if lit else 0),(x-w*.1,-.83,z+h*.48),bev=.02)
    for i in range(3): box(w*.13,.05,h*.34,M('#20282c',.5,0,0),(x-w*.1-w*.17+i*w*.17,-.87,z+h*.42),bev=.02)
def bulbs(a,b,n=7):
    for i in range(n):
        t=i/(n-1); ball(.075,M('#fff0c0',.4,0,0,emit=5),(a[0]+(b[0]-a[0])*t,-.95,a[1]+(b[1]-a[1])*t-math.sin(t*math.pi)*.22))
def win(): fig(0,(0,0,.05),16,1.0); [star((x,-.2,z),k,'#ffffff',yaw=y) for x,z,k,y in((-.95,2.3,.22,.2),(.95,2.45,.18,-.3))]
def floor2(): block(.35,'#c4532f'); block(1.35,'#2c8a86'); box(2.7,1.7,.12,M('#39444a',.6),(0,0,.29),bev=.04); bulbs((-1.3,2.62),(1.3,2.62))
def gen5():
    fig(1,(0,0,-.2),14,.92)
    for i in range(5): a=math.radians(162-i*36); ball(.17,M('#ffb060',.4,0,0,emit=4),(math.cos(a)*1.32,-.3,1.4+math.sin(a)*1.36))
def boss(): fig(2,(.35,.7,-.1),-14,1.3); fig(3,(-1.0,-1.3,.0),52,.52)
def cage():
    fig(4,(0,.1,.12),10,.92); m=M('#4a565c',.35,.8,.1); box(2.5,1.9,.16,m,(0,0,.08),bev=.05); box(2.5,1.9,.16,m,(0,0,2.72),bev=.05)
    for i in range(6): cyl(.06,2.6,m,(-1.12+i*.448,-.86,1.4)); 
    box(.52,.24,.44,M('#ffc72e',.3,.5,.08),(0,-1.02,.62),bev=.07); bpy.ops.mesh.primitive_torus_add(location=(0,-1.02,.88),rotation=(math.pi/2,0,0),major_radius=.17,minor_radius=.045); bpy.context.object.data.materials.append(m)
def floor4():
    for i,c in enumerate(('#c4532f','#2c8a86','#d9a02c','#7a4a78')): block(.05+i*.66,c,1.75,.63)
    cyl(.035,.75,M('#e8e4da',.4),(.55,0,3.02)); box(.62,.05,.36,M('#f0864a',.6),(.22,0,3.2),bev=.03)
def star5():
    fig(5,(0,0,-.1),14,.98)
    for i in range(5): a=math.radians(150-i*30); star((math.cos(a)*1.42,-.4,1.25+math.sin(a)*1.42),.27 if i==2 else .23)
def rooms():
    block(.35,'#c4532f',1.7,.95,x=-.5); block(1.35,'#2c8a86',1.7,.95,x=-.5); block(.35,'#d9a02c',1.15,.85,x=.95); box(1.25,1.5,.08,M('#a8703f',.7),(.95,0,1.26),bev=.03)
    cyl(.03,.85,M('#e8e4da',.4),(1.0,-.1,1.7)); cyl(.62,.34,M('#f0864a',.7),(1.0,-.1,2.15),r2=.03); bulbs((-1.35,2.62),(.35,2.62),6)
def season():
    g=M('#ffbf2a',.25,.55,.06); cyl(.52,.95,g,(0,0,1.75),r2=.86,bev=.04); cyl(.78,.05,M('#a86a10',.5),(0,0,2.21)); cyl(.12,.6,g,(0,0,1.0)); cyl(.55,.16,g,(0,0,.72),r2=.3,bev=.03); box(1.25,1.0,.42,M('#3a2a22',.5),(0,0,.42),bev=.06); star((0,-.86,1.78),.3,'#fff3cf')
    for s in(-1,1): bpy.ops.mesh.primitive_torus_add(location=(s*.86,0,1.82),rotation=(math.pi/2,0,0),major_radius=.3,minor_radius=.075); bpy.context.object.data.materials.append(g)
    for i in range(26): a=i*2.4; r=1.25+(i%4)*.12; box(.13,.03,.09,M(('#f0864a','#ffffff','#ffd84a','#e4492b')[i%4],.6),(math.cos(a)*r,.3,1.45+math.sin(a)*r),(i,i*2,i*3),bev=.01)
def ladder():
    for i,(w,c) in enumerate(((2.7,'#c4532f'),(1.95,'#d9a02c'),(1.25,'#2c8a86'))): box(w,1.4-.1*i,.36,M(c,.5),(0,0,.2+i*.36),bev=.05)
    fig(6,(0,-.1,1.08),14,.98)
# Картинки пропусков с эффектами (store/goods.json): store/img/<ключ>.png; поза для retry — store/scenes/retry.json: 'тостер|getup|0.57|stern'
def glow(c,e=5): return M(c,.4,0,0,emit=e)
def bolt(pts,k,m,y=.6):
    for (x,z),(u,w) in zip(pts,pts[1:]):
        L=math.hypot(u-x,w-z); o=box(k,k*.6,L+k*.5,m,((x+u)/2,y,(z+w)/2),bev=k*.15); (o or bpy.context.object).rotation_euler=(0,math.atan2(u-x,w-z),0)
def birthbolt():
    fig(2,(0,-.4,.12),12,.9); m=glow('#ffc81e',1.3)
    bolt([(1.75,4.6),(.75,3.45),(1.45,3.2),(.5,1.9)],.34,m,1.2); bolt([(-1.2,4.4),(-1.6,3.5),(-1.15,3.35),(-1.5,2.5)],.17,m,1.2); cyl(1.35,.05,glow('#ffc81e',.9),(0,0,.02)); [bolt([(s*.9,.1),(s*1.3,.55),(s*1.2,.7),(s*1.6,1.25)],.1,m,.2) for s in(-1,1)]
def birthdrone():
    d=M('#30393e',.4,.3,.05); w=M('#e8e4da',.5); fig(0,(0,-.5,.2),14,.92)
    c=M('#c99a5e',.8,0,.1); box(1.9,1.4,.1,c,(0,0,.08),bev=.02)
    for s in(-1,1): o=box(.09,1.4,1.35,c,(s*1.45,.1,.55),bev=.02); (o or bpy.context.object).rotation_euler=(0,s*.75,0); box(.05,.05,.5,d,(s*.45,.2,3.3),bev=.01)
    box(1.1,.8,.36,w,(0,.2,3.65),bev=.12); ball(.13,glow('#6fe0ff',4),(0,-.26,3.62))
    for s in(-1,1):
        box(.8,.12,.1,d,(s*.85,.2,3.75),bev=.03); cyl(.07,.25,d,(s*1.22,.2,3.88)); cyl(.62,.03,M('#9fb0b8',.4),(s*1.22,.2,4.02))
def birthcake():
    fig(3,(0,-.1,1.55),16,.8); a=M('#f6e3c8',.8,0,.05); b=M('#f08aa8',.5,0,.05)
    cyl(1.45,.75,a,(0,0,.4),bev=.08); cyl(1.5,.2,b,(0,0,.82),bev=.09); cyl(1.0,.55,a,(0,0,1.15),bev=.06); cyl(1.05,.17,b,(0,0,1.5),bev=.08)
    for i in range(9): t=i*math.tau/9; cyl(.05,.36,M(('#4bb0d8','#ffd84a','#ffffff')[i%3],.5),(math.cos(t)*1.25,math.sin(t)*1.25,1.08)); ball(.07,glow('#ffb84a',7),(math.cos(t)*1.25,math.sin(t)*1.25,1.33))
    for i in range(9): t=i*2.4; box(.24,.2,.16,a if i%2 else b,(math.cos(t)*1.5,-.4,2.2+math.sin(t)*1.1),bev=.05)
def birthglitch():
    fig(1,(0,-.2,.02),14,.95); cyl(1.6,.06,glow('#a028d8',.8),(0,0,.0)); cyl(1.15,.07,glow('#18d8b0',.8),(.12,-.1,.02))
    for i in range(26): t=i*2.4; r=1.15+(i%5)*.12; k=.1+(i%3)*.07; box(k*1.6,k,k,glow(('#18d8b0','#ff2f8a','#a028d8','#ffffff')[i%4],.8),(math.copysign(max(abs(math.cos(t)*r),.85),math.cos(t)),.4,.25+(i*.37)%2.7),bev=.01)
def winstatue():
    g=[1,.62,.12]; f=dict(F[0]); f['scale']*=1.45; f['parts']=[dict(q,c=g,mat='Metal',refl=.4,trans=0) for q in f['parts']]
    put_figure(f,(.35,1.5,.55),math.radians(-10)); box(2.9,1.6,.75,M('#8a9299',.6,0,.1),(.35,1.5,.18),bev=.06); fig(0,(-1.15,-1.2,-.1),24,.66)
def windisco():
    fig(6,(0,-.2,.12),14,1.15); C=('#ff4fa0','#38c8f0','#ffd84a','#7a5bf0')
    for i in range(5):
        for j in range(4): box(.8,.66,.08,glow(C[(i+j*2)%4],.55),(-1.68+i*.84,-1.1+j*.7,j*.13-.2),bev=.02)
    cyl(.03,1.2,M('#30393e',.4),(0,.5,4.4)); r=.62
    for a in range(9):
        h=math.pi*(a+.5)/9; n=max(4,int(18*math.sin(h)))
        for b in range(n): t=b*math.tau/n; o=box(.2,.2,.04,M(('#e8f2f8','#bcd0dc','#ffffff')[(a+b)%3],.08,.9,0),(r*math.sin(h)*math.cos(t),.5+r*math.sin(h)*math.sin(t),3.4+r*math.cos(h)),bev=.01); (o or bpy.context.object).rotation_euler=(0,h,t)
    ball(.57,M('#8fa4b0',.15,.9,0),(0,.5,3.4))
def winufo():
    fig(3,(0,-.1,.55),14,1.15); m=M('#aab6bc',.25,.7,.05); cyl(1.6,.3,m,(0,0,3.75),r2=.8,bev=.05); cyl(.9,.22,m,(0,0,3.5),r2=1.6,bev=.03); ball(.72,M('#7fe8c8',.15,0,0,emit=.8),(0,0,3.95))
    for i in range(10): t=i*math.tau/10; ball(.11,glow(('#ffd84a','#ff6a5a')[i%2]),(math.cos(t)*1.42,math.sin(t)*1.42,3.62))
    cyl(1.55,3.4,M('#4fd8a8',.9,0,0,emit=.35),(0,2.6,1.75),r2=.75); cyl(1.5,.05,glow('#7fffc8',.7),(0,0,.02))
def theme():
    cards=(('#e4492b',-1.05,.28),('#2c8a86',1.05,-.28),('#f2c230',0,0))
    for i,(c,x,r) in enumerate(cards):
        y=.4-.5*i; z=1.75-abs(x)*.16; o=box(1.5,.1,2.1,M('#fbf6ea',.6,0,.02),(x,y,z),bev=.05); (o or bpy.context.object).rotation_euler=(0,-r,0); o=box(1.26,.06,1.84,M(c,.6,0,.02),(x,y-.05,z),bev=.04); (o or bpy.context.object).rotation_euler=(0,-r,0)
    fig(2,(-.02,-1.15,.9),10,.66); fig(3,(-1.25,-.6,.95),10,.55); fig(6,(1.25,-.6,.95),10,.52)
def rope(R,r,at,a0,a1,m): # канат по дуге: три пряди вокруг общей оси; углы в градусах, по часовой
    n=90
    for k in range(3):
        P=[]
        for i in range(n+1):
            a=math.radians(a0+(a1-a0)*i/n); h=i*.42+k*math.tau/3; q=R+math.cos(h)*r*.55; P.append((math.cos(a)*q,math.sin(h)*r*.55,math.sin(a)*q))
        tube(P,r*.62,m,loc=at)
def plaster(f,part,at,k,yaw,scale): # пластырь крестом на детали бойца; at — место на ней в осях игры
    x=[q for q in f['parts'] if q['n']==part][0]['cf']; m=Matrix(((x[3],x[4],x[5],x[0]),(x[6],x[7],x[8],x[1]),(x[9],x[10],x[11],x[2]),(0,0,0,1)))
    W=Matrix.Translation(scale[1])@Matrix.Rotation(math.radians(yaw),4,'Z')@Matrix.Scale(scale[0],4)@C@m@Matrix.Translation(at)@C.inverted(); T=M('#f3cfa4',.7,0,.03); P=M('#fff4e2',.8,0,.02)
    for i,a in enumerate((.75,-.75)): o=box(k,.05,k*.34,T,bev=.022); o=o or bpy.context.object; o.matrix_world=W@Matrix.Translation((0,-.02*i,0))@Matrix.Rotation(a,4,'Y')
    o=box(k*.3,.05,k*.3,P,bev=.015); o=o or bpy.context.object; o.matrix_world=W@Matrix.Translation((0,-.045,0))@Matrix.Rotation(.75,4,'Y')
def retry(): # побитый тостер встаёт, вокруг — круговая стрелка из каната
    f=dict(json.load(open(HERE+'/../store/scenes/retry.json'))[0]); k=1.12; at=(0,-.5,.42); f['scale']*=k; put_figure(f,at,math.radians(12)); plaster(f,'th_toaster',(.47,-.2,.47),.5,12,(k,at))
    box(3.3,2.3,.24,M('#3b6fc0',.7,0,.06),(0,.1,.28),bev=.05); box(3.36,2.36,.1,M('#fff4e2',.6),(0,.1,.17),bev=.03) # помост и угловые столбы с канатами
    for x in(-1,1): cyl(.1,1.15,M('#e4362b' if x<0 else '#fff4e2',.45,0,.04),(x*1.45,1.0,.95),bev=.03)
    for z in(.85,1.3): cyl(.045,2.9,M('#fff4e2',.6),(0,1.0,z),rot=(0,math.pi/2,0))
    m=M('#f6e2b0',.75,0,.06); c=(0,1.25,1.95); R=1.72; rope(R,.2,c,-152,-352,m); a=math.radians(-358)
    o=cyl(.52,.8,M('#ffc72e',.4,0,.05),(c[0]+math.cos(a)*R,c[1],c[2]+math.sin(a)*R),r2=.03,bev=.05); (o or bpy.context.object).rotation_euler=(0,math.atan2(math.sin(a),-math.cos(a)),0)
def fan(n,col,at,yaw,k): # зритель из kit/, сглаженный для крупного плана
    e=empty(at,(0,0,math.radians(yaw)),None,k)
    for q,c in((n,col),(n+'_own',(1,1,1))):
        j=json.load(open(f'{HERE}/kit/{q}.json')); lo,hi=Vector(j['lo']),Vector(j['hi']); me=mesh(q,'mesh').copy(); me.transform(Matrix.Translation((lo+hi)/2)@Matrix.Diagonal((*(hi-lo),1))); b=bmesh.new(); b.from_mesh(me); bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-4); b.to_mesh(me); b.free()
        o=bpy.data.objects.new('p',me); bpy.context.scene.collection.objects.link(o); o.parent=e; me.materials.clear(); me.materials.append(mat(dict(c=c,mat='SmoothPlastic',refl=0,trans=0))); [setattr(p,'use_smooth',True) for p in me.polygons]; d=o.modifiers.new('s','SUBSURF'); d.levels=d.render_levels=2
def poster(): # зритель держит над головой большой плакат с восклицательным знаком
    fan('fan_cap_up',(.2,.45,.95),(0,-.3,0),6,1.27); z=4.22; w=M('#fffaf0',.7,0,.02); r=M('#e4362b',.45,0,.03)
    box(3.3,.12,2.2,M('#a8703f',.7,0,.08),(0,.02,z),bev=.05); box(3.06,.1,1.96,w,(0,-.04,z),bev=.03)
    o=cyl(.2,1.0,r,(0,-.13,z+.36),r2=.42,bev=.06); o=o or bpy.context.object; o.scale=(1,.35,1); o=ball(.27,r,(0,-.13,z-.46)); o.scale=(1,.4,1)
SALE=dict(birthbolt=(birthbolt,'#2f4f8f',1.75,4.3),birthdrone=(birthdrone,'#5fb7d8',2.0,4.5),birthcake=(birthcake,'#35a89c',1.8,4.4),birthglitch=(birthglitch,'#33235c',1.35,3.8),winstatue=(winstatue,'#7f2f3c',2.0,4.9),windisco=(windisco,'#2a2350',1.9,4.7),winufo=(winufo,'#24506a',2.2,5.2),theme=(theme,'#ee8a3c',1.65,4.2),retry=(retry,'#2c8a86',1.95,4.75),poster=(poster,'#f2c230',3.4,5.1))
ALL=dict(win=(win,'#f2c230',1.35,3.5),floor2=(floor2,'#5fb7d8',1.45,3.7),gen5=(gen5,'#7a5bb8',1.35,3.9),boss=(boss,'#c23b32',1.5,3.9),cage=(cage,'#ee8a3c',1.4,3.7),floor4=(floor4,'#3b6fc0',1.75,4.1),star5=(star5,'#2f7350',1.4,3.8),rooms=(rooms,'#d8688c',1.45,3.8),season=(season,'#35a89c',1.45,3.7),ladder=(ladder,'#e0a826',1.6,3.9))
for k,(fn,bg,z,size) in {**ALL,**SALE}.items():
    if ONE and k not in ONE.split(','): continue
    reset(); LOAD.clear(); MATS.clear(); fn(); box(30,.2,30,M(bg,.95,0,.02),(0,4.5,z),bev=0); world('#a9b8cc',.8)
    area((-4,-8,z+5),(0,0,z),3,900,'#ffe6c8'); area((5,-5,z+1),(0,0,z),3,320,'#b8ccff'); area((1,3.6,z+4),(0,0,z),3,420,'#ffc490')
    a=math.radians(7); c=cam((0,-30*math.cos(a),z+30*math.sin(a)),(0,0,z),50); c.data.type='ORTHO'; c.data.ortho_scale=size; render(f'{OUT}/{"badge_" if k in ALL else ""}{k}.png',N,N,SPP,.25,'AgX - Medium High Contrast',4)
