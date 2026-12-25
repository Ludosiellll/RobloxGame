"""Рендер бойцов из json, который посчитал tools/figure.luau: $P figure.py вход.json выход.png [столбцов] [поворот°] [шаг] [ширина кадра] [проб]"""
from sculpt import *
import sys,json
LOAD={}
def whole(n): # чужая форма: все детали одной сеткой, свои краски, поворот вокруг x и y, как её повернул тест
    _,body,turn,cols=n.split(':'); rx,ry=[math.radians(float(x)) for x in turn.split(',')]; cols=cols.split(','); bm=bmesh.new(); lay=None; R=Matrix.Rotation(ry,4,'Z')@Matrix.Rotation(rx,4,'X')
    for s,c in (('',cols[0]),('_2',cols[1]),('_3',cols[2]),('_own','#ffffff'),('_metal','#c4ccd4'),('_glow','#ffd84a'),('_glass','#bfe3f5')):
        p=f'{HERE}/kit/{body}{s}.glb'
        if not os.path.exists(p): continue
        b=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p); new=[o for o in bpy.data.objects if o not in b]; me=[o for o in new if o.type=='MESH'][0].data; [bpy.data.objects.remove(o) for o in new]
        k=[int(c[i:i+2],16)/255 for i in (1,3,5)]; a=me.color_attributes.active_color
        for d in a.data: d.color_srgb=(*[x*y for x,y in zip(d.color_srgb[:3],k)],1)
        a.name='Color'; bm.from_mesh(me)
    me=bpy.data.meshes.new('whole'); bm.to_mesh(me); bm.free(); me.transform(R); c=np.array([v.co for v in me.vertices]); lo,hi=c.min(0),c.max(0); me.transform(Matrix.Diagonal((*[1/max(x,1e-4) for x in hi-lo],1))@Matrix.Translation(-Vector((lo+hi)/2))); LOAD[n]=me; return me
def limb(n): # часть куклы: сетка образца в единичной коробке, цвет — её текстура
    _,who,part=n.split(':'); z=np.load(f"{os.environ['DOLLS']}/{who}.npz"); P,F,uv=z[part+'_P'],z[part+'_F'],z[part+'_uv']; P=P/np.maximum(np.ptp(P,0),1e-4)
    me=bpy.data.meshes.new(part); me.from_pydata([(x,-c,b) for x,b,c in P.tolist()],[],F.tolist()); u=me.uv_layers.new(name='uv'); w=uv[F.ravel()].copy(); w[:,1]=1-w[:,1]; u.data.foreach_set('uv',w.ravel()); LOAD[n]=me; return me
def skin(n):
    if n in MATS: return MATS[n]
    _,who,part=n.split(':'); m,nd,l,b=newmat('d'); t=nd.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(str(np.load(f"{os.environ['DOLLS']}/{who}.npz")[part+'_png'])); l.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.7; MATS[n]=m; return m
def mesh(n,shape):
    if n in LOAD: return LOAD[n]
    if n.startswith('doll:'): return limb(n)
    if n.startswith('dream:'): return whole(n)
    p=f'{HERE}/kit/{n}.glb'
    if shape=='mesh' and os.path.exists(p):
        b=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p); new=[o for o in bpy.data.objects if o not in b]; me=[o for o in new if o.type=='MESH'][0].data; [bpy.data.objects.remove(o) for o in new]
        c=np.array([v.co for v in me.vertices]); lo,hi=c.min(0),c.max(0); me.transform(Matrix.Diagonal((*[1/max(x,1e-4) for x in hi-lo],1))@Matrix.Translation(-Vector((lo+hi)/2)))
    else:
        o=ball(.5,None,n=20) if shape!='box' else box(1,1,1,None); me=o.data; bpy.data.objects.remove(o)
        a=me.color_attributes.new('Color','BYTE_COLOR','CORNER'); [setattr(d,'color_srgb',(1,1,1,1)) for d in a.data]
    LOAD[n]=me; return me
MAT={'SmoothPlastic':(.38,0),'Plastic':(.42,0),'Metal':(.32,.92,9,.12),'Foil':(.22,1,14,.1),'CorrodedMetal':(.75,.5,6,.45),'DiamondPlate':(.35,.9,20,.2),'Fabric':(.9,0,70,.14),'Carpet':(1,0,45,.4),'Rubber':(.62,0,20,.05),'Wood':(.55,0,'wood',.35),'WoodPlanks':(.6,0,'wood',.4),'Ice':(.12,0,4,.12),'Glass':(.06,0),'Neon':(.5,0),'Slate':(.85,0,5,.3),'Marble':(.25,0,3,.14),'Snow':(.95,0,20,.08),'Leather':(.55,0,30,.15),'CrackedLava':(.8,0,3.5,.75),'Cardboard':(.85,0,12,.08),'ForceField':(.2,0)}
def mat(q):
    if q['n'].startswith('doll:'): return skin(q['n'])
    key=(q.get('tint') and tuple(q['tint']),q['n'][:6]=='dream:',tuple(round(x,3) for x in q['c']),q['mat'],q['refl'],q['trans'])
    if key in MATS: return MATS[key]
    k=MAT.get(q['mat'],(.6,0,6,.15)); m,n,l,b=newmat('f'); MATS[key]=m; c=n.new('ShaderNodeVertexColor'); c.layer_name='Color'; mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1
    own=q['n'][:6]=='dream:'
    if own: q=dict(q,c=[1,1,1]) # цвет даёт сама модель
    lin=tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in q['c']); mx.inputs[7].default_value=(*lin,1); l.new(c.outputs[0],mx.inputs[6]); out=mx.outputs[2]; b.inputs['Roughness'].default_value=max(.05,k[0]-q['refl']); b.inputs['Metallic'].default_value=k[1]
    if len(k)>2:
        tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); l.new(tc.outputs['Object'],mp.inputs[0]); no=n.new('ShaderNodeTexNoise'); no.inputs['Detail'].default_value=8
        if k[2]=='wood': mp.inputs['Scale'].default_value=(9,9,1.2); no.inputs['Scale'].default_value=2; no.inputs['Distortion'].default_value=1
        else: no.inputs['Scale'].default_value=k[2]/2
        l.new(mp.outputs[0],no.inputs[0]); rg=n.new('ShaderNodeMapRange'); rg.inputs[1].default_value=.3; rg.inputs[2].default_value=.7; rg.inputs[3].default_value=1-k[3]*1.4; rg.inputs[4].default_value=1+k[3]*.3; l.new(no.outputs[0],rg.inputs[0]); m2=n.new('ShaderNodeMix'); m2.data_type='RGBA'; m2.blend_type='MULTIPLY'; m2.inputs[0].default_value=1; l.new(out,m2.inputs[6]); l.new(rg.outputs[0],m2.inputs[7]); out=m2.outputs[2]
        bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.3; bp.inputs['Distance'].default_value=.02; l.new(no.outputs[0],bp.inputs['Height']); l.new(bp.outputs[0],b.inputs['Normal'])
    if own and q.get('tint'): # оттенок поверх текстуры (в игре Highlight)
        t=q['tint']; m3=n.new('ShaderNodeMix'); m3.data_type='RGBA'; m3.inputs[0].default_value=t[3]; m3.inputs[7].default_value=(*[x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in t[:3]],1); l.new(out,m3.inputs[6]); out=m3.outputs[2]
    l.new(out,b.inputs['Base Color'])
    if q['mat']=='Neon': l.new(out,b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=2.2
    if q['mat']=='CrackedLava': b.inputs['Emission Color'].default_value=(1,.2,.02,1); b.inputs['Emission Strength'].default_value=.35
    if q['trans']>.8: # невидимка: в игре контур рисует Highlight, здесь — край формы
        w=n.new('ShaderNodeLayerWeight'); w.inputs[0].default_value=.5; pw=n.new('ShaderNodeMapRange'); pw.inputs[1].default_value=.55; pw.inputs[2].default_value=1; pw.inputs[3].default_value=.1; pw.inputs[4].default_value=.75; l.new(w.outputs['Facing'],pw.inputs[0]); l.new(pw.outputs[0],b.inputs['Alpha'])
    elif q['trans']>0: b.inputs['Alpha'].default_value=1-q['trans']*.85
    return m
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
def put_figure(f,at,yaw):
    e=empty(at,(0,0,yaw),None,f['scale'])
    for q in f['parts']:
        o=bpy.data.objects.new('p',mesh(q['n'],q['shape']).copy()); bpy.context.scene.collection.objects.link(o); o.data.materials.clear(); o.data.materials.append(mat(q)); x=q['cf']
        m=Matrix(((x[3],x[4],x[5],x[0]),(x[6],x[7],x[8],x[1]),(x[9],x[10],x[11],x[2]),(0,0,0,1))); s=q['size']; o.parent=e; o.matrix_basis=C@m@C.inverted()@Matrix.Diagonal((s[0],s[2],s[1],1))
def scene(figs,out,cols=6,yaw=20,step=2.6,w=1300,spp=20,row=3.9,label=True,up=8):
    reset(); LOAD.clear(); rows=math.ceil(len(figs)/cols); W=cols*step; hh=rows*row
    for i,f in enumerate(figs):
        c=i%cols; r=i//cols; x=(c-(min(cols,len(figs)-r*cols) if rows==1 else cols)/2+.5)*step; z=(rows-1-r)*row
        put_figure(f,(x,0,z),math.radians(yaw)); box(step*.985,3.4,.12,M('#4a5160',.6,0,.12,3),(x,0,z-.06),bev=.02)
    box(W*3,.2,hh*3,M('#26304a',.95,0,0),(0,5.5,hh/2),bev=0)
    cz=hh/2-.25; world('#8296b8',.75); area((-W*.5,-9,cz+hh*.5+3),(0,0,cz),W*.35+1.5,(W*W+hh*hh)*13+500,'#ffe2bd'); area((W*.65,-6,cz+1),(0,0,cz),W*.4,(W*W+hh*hh)*4+150,'#a9c4ff'); area((W*.15,4.8,cz+hh*.6+1.5),(0,0,cz),W*.5,(W*W+hh*hh)*6+250,'#ffb27a')
    H=int(w*(hh+.1)/W); a=math.radians(up); c=cam((0,-40*math.cos(a),cz+40*math.sin(a)),(0,0,cz),50); c.data.type='ORTHO'; c.data.ortho_scale=max(W,W*H/w); render(out,w,H,spp,.25,'AgX - Medium High Contrast',4)
    if label:
        from PIL import Image,ImageDraw,ImageFont; im=Image.open(out).convert('RGB'); d=ImageDraw.Draw(im); ft=ImageFont.truetype(HERE+'/fonts/mont7.ttf',max(11,int(w/cols*.05)))
        for i,f in enumerate(figs): d.text((i%cols*w/cols+8,i//cols*H/rows+6),f['name'] if f['clip'] in('idle','тихо') else f"{f['clip']} {f['t']:.2f}",fill=(240,240,245),font=ft)
        im.save(out)
if __name__=='__main__':
    a=sys.argv; q=lambda i,d:type(d)(a[i]) if len(a)>i else d; t=time.time(); scene(json.load(open(a[1])),a[2],q(3,6),q(4,20.),q(5,2.6),q(6,1300),q(7,20)); print('кадр',round(time.time()-t,1),'с')
