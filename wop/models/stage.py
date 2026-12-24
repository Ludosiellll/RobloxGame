"""Просмотр бойцов: собирает детали набора по суставам и красит как в игре (цвет слова × вершины, материал слова)."""
from sculpt import *
import json,sys
LOAD={}
def part(n,mat,par,loc=(0,0,0),rot=(0,0,0),s=1):
    if n not in LOAD:
        b=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{HERE}/kit/{n}.glb'); new=[o for o in bpy.data.objects if o not in b]; me=[o for o in new if o.type=='MESH'][0]; 
        LOAD[n]=me.data; [bpy.data.objects.remove(o) for o in new]
    me=LOAD[n].copy(); me.materials.clear(); me.materials.append(mat); o=bpy.data.objects.new(n,me); bpy.context.scene.collection.objects.link(o); o.parent=par; o.location=loc; o.rotation_euler=rot; o.scale=s if hasattr(s,'__len__') else (s,)*3; return o
def mat(col,kind='skin'):
    k={'skin':(.55,0,0,.05,10),'fur':(.9,0,0,.25,40),'metal':(.3,1,0,.12,8),'wood':(.6,0,0,.3,6),'ice':(.12,0,.55,.1,4),'stone':(.92,0,0,.3,5),'gold':(.22,1,0,.05,5),'cloth':(.95,0,0,.12,60),'rubber':(.5,0,0,.05,9),'eye':(.12,0,0,0,1),'glass':(.05,0,.8,0,1),'lava':(.8,0,0,.4,3)}[kind]
    m,n,l,b=newmat(kind); c=n.new('ShaderNodeVertexColor'); c.layer_name='Color' ; mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=hexc(col); l.new(c.outputs[0],mx.inputs[6]); out=mx.outputs[2]
    b.inputs['Roughness'].default_value=k[0]; b.inputs['Metallic'].default_value=k[1]; b.inputs['Transmission Weight'].default_value=k[2]
    if k[3]:
        tc=n.new('ShaderNodeTexCoord'); no=n.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=k[4]; no.inputs['Detail'].default_value=8; l.new(tc.outputs['Object'],no.inputs[0]); rg=n.new('ShaderNodeMapRange'); rg.inputs[1].default_value=.3; rg.inputs[2].default_value=.7; rg.inputs[3].default_value=1-k[3]*1.5; rg.inputs[4].default_value=1+k[3]*.3; l.new(no.outputs[0],rg.inputs[0]); m2=n.new('ShaderNodeMix'); m2.data_type='RGBA'; m2.blend_type='MULTIPLY'; m2.inputs[0].default_value=1; l.new(out,m2.inputs[6]); l.new(rg.outputs[0],m2.inputs[7]); out=m2.outputs[2]; bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.35; bp.inputs['Distance'].default_value=.02; l.new(no.outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal'])
    l.new(out,b.inputs['Base Color'])
    if kind=='lava': b.inputs['Emission Color'].default_value=(1,.18,.02,1); b.inputs['Emission Strength'].default_value=.0
    return m
def face(h,y,z,gap,ey,br,sz=1,ang=.35,grin=None):
    for x in(-1,1): part('eye',ey,h,(x*gap,y,z),(0,0,0),sz); part('lid',br,h,(x*gap,y,z),(-.12+.1,x*ang*.6,0),sz*1.06); part('brow',br,h,(x*gap,y-.05,z+.16*sz),(0,x*ang,0),(1.05*sz,)*3)
def biped(root,c1,c2,c3,k1='skin',k2=None,skin=None,ks='skin',P={}):
    a=mat(c1,k1); b=mat(c2,k2 or k1); d=mat(c3,k2 or k1); sk=mat(skin or c1,ks if skin else k1); ey=mat('#ffffff','eye'); g=lambda n:P.get(n,(0,0,0))
    hip=empty((0,0,.95),g('hip'),root); part('bi_hips',b,hip); tor=empty((0,0,.12),g('torso'),hip); part('bi_torso',a,tor); J={'torso':tor,'hip':hip}
    head=empty((0,-.02,1.42),g('head'),tor); part('bi_head',sk,head); face(head,-.4,.05,.18,ey,mat('#2a1c14','skin')); part('mouth_grin',ey,head,(0,-.44,-.17)); J['head']=head
    for s,x in(('L',-1),('R',1)):
        sh=empty((x*.68,.03,.9),g('arm'+s),tor); part('bi_arm',a,sh); el=empty((0,0,-.4),g('fore'+s),sh); part('bi_fore',sk,el); ha=empty((0,0,-.37),g('hand'+s),el); part('bi_hand',sk,ha,s=(x,1,1)); J['hand'+s]=ha
        th=empty((x*.22,0,-.08),g('leg'+s),hip); part('bi_leg',b,th); kn=empty((0,0,-.42),g('shin'+s),th); part('bi_shin',b,kn); an=empty((0,0,-.36),g('foot'+s),kn); part('bi_foot',d,an)
    return J
def beast(root,c1,c2,k1='fur',P={}):
    a=mat(c1,k1); b=mat(c2,k1); ey=mat('#ffffff','eye'); g=lambda n:P.get(n,(0,0,0)); bo=empty((0,0,.98),g('body'),root); part('be_body',a,bo); ne=empty((0,-.55,.2),g('neck'),bo); part('be_neck',a,ne); h=empty((0,-.34,.42),g('head'),ne); part('be_head',a,h); ja=empty((0,-.12,-.16),g('jaw'),h); part('be_jaw',a,ja); face(h,-.27,.13,.16,ey,b,.8,.4)
    for x in(-1,1): part('be_ear',b,h,(x*.2,.02,.28),(0,x*.25,0))
    for s,x in(('L',-1),('R',1)):
        for f,y in(('F',-.45),('B',.45)):
            t=empty((x*.24,y,-.08),g('leg'+f+s),bo); part('be_thigh',a,t); k=empty((0,.02,-.4),g('shin'+f+s),t); part('be_shin',a,k); p=empty((0,-.02,-.34),g('paw'+f+s),k); part('be_paw',b,p)
    p=bo; q=(0,.74,.12); r=g('tail')
    for i in range(3): e=empty(q,r,p); part('be_tailend' if i==2 else 'be_tail',a if i<2 else b,e); p=e; q=(0,.3,.04)
def floor():
    m=M('#3a3f45',.35,0,.3,3,bump=.15); box(30,30,.2,m,(0,0,-.1),bev=0); [box(.12,30,.012,M('#ffb02e',.5,0,.2,4),(x,0,.0),bev=0) for x in(-3.2,3.2)]
if __name__=='__main__':
    reset(); t=time.time(); 
    P=dict(hip=(0,0,.25),torso=(.18,0,.25),head=(-.12,0,-.35),armR=(-2.5,0,.25),foreR=(-.7,0,0),armL=(-.7,0,-.35),foreL=(-1.2,0,0),legL=(-.55,0,0),shinL=(.35,0,0),legR=(.45,0,0),shinR=(.5,0,0))
    biped(empty((-1.35,0,0),(0,0,1.25)),'#c9422f','#2f3a52','#241c18','cloth',skin='#e0a070',P=P)
    P=dict(body=(.16,0,0),neck=(.25,0,0),head=(-.1,0,0),jaw=(.45,0,0),legFL=(-.8,0,0),shinFL=(.2,0,0),legFR=(-.5,0,0),shinFR=(.4,0,0),legBL=(.4,0,0),shinBL=(-.5,0,0),legBR=(.15,0,0),shinBR=(-.35,0,0),tail=(.35,0,.12))
    beast(empty((1.35,0,.12),(0,0,-1.2)),'#7e8a99','#3b434f','fur',P)
    biped(empty((-3.1,1.6,0),(0,0,.7)),'#9fb2c0','#c9d3da','#6b7680','metal'); beast(empty((3.2,1.7,0),(0,0,-.6)),'#9adcf5','#d7f4ff','ice'); biped(empty((-.1,2.4,0),(0,0,.1)),'#8a5a34','#6b4224','#50301a','wood')
    floor(); area((-3,-4,5),(0,0,1),2.5,420,'#ffd9b0'); area((4,-1.5,4),(0,0,1),2,300,'#8fb8ff'); area((0,5,4),(0,0,1.2),3,420,'#ff8f5a'); world('#22304a',.6); cam((0,-6.6,2.0),(0,0,1.15),42); render(f'{HERE}/out/stage.png',1100,620,20,.5); print(time.time()-t)
