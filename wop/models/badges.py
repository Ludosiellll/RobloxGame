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
ALL=dict(win=(win,'#f2c230',1.35,3.5),floor2=(floor2,'#5fb7d8',1.45,3.7),gen5=(gen5,'#7a5bb8',1.35,3.9),boss=(boss,'#c23b32',1.5,3.9),cage=(cage,'#ee8a3c',1.4,3.7),floor4=(floor4,'#3b6fc0',1.75,4.1),star5=(star5,'#2f7350',1.4,3.8),rooms=(rooms,'#d8688c',1.45,3.8),season=(season,'#35a89c',1.45,3.7),ladder=(ladder,'#e0a826',1.6,3.9))
for k,(fn,bg,z,size) in ALL.items():
    if ONE and k!=ONE: continue
    reset(); LOAD.clear(); MATS.clear(); fn(); box(30,.2,30,M(bg,.95,0,.02),(0,4.5,z),bev=0); world('#a9b8cc',.8)
    area((-4,-8,z+5),(0,0,z),3,900,'#ffe6c8'); area((5,-5,z+1),(0,0,z),3,320,'#b8ccff'); area((1,3.6,z+4),(0,0,z),3,420,'#ffc490')
    a=math.radians(7); c=cam((0,-30*math.cos(a),z+30*math.sin(a)),(0,0,z),50); c.data.type='ORTHO'; c.data.ortho_scale=size; render(f'{OUT}/badge_{k}.png',N,N,SPP,.25,'AgX - Medium High Contrast',4)
