"""Обложки и значок игры: настоящие бойцы (tools/figure.luau) в настоящем мире (scene.json).
<bpy-python> cover.py кадр.json выход.png ширина высота проб
кадр: {"cam":[x,y,z],"to":[x,y,z],"fov":50,"night":0,"exposure":.8,"figs":[{"f":номер,"file":"a.json","at":[x,y,z],"yaw":градусы,"tilt":[rx,ry],"k":1}],"lights":[{"at":[],"rgb":[],"e":1000,"s":2}],"hide":["имя"],"dof":0,"mute":true — без вывесок,
 "tubes":[{"a":[],"b":[],"w":.2,"rgb":[],"e":0}] — канаты и столбы,"rings":[{"at":[],"r":2,"w":.1,"rgb":[],"e":3}] — круги на полу}
Оси как в игре: x вправо, y вверх, z к зрителю."""
import sys,json,os,math
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H); sys.argv,A=[sys.argv[0]],sys.argv
src=open(H+'/scene.py').read(); hook="    cam=bpy.data.cameras.new('c')"; assert hook in src
src=src.replace(hook,"    HOOK(sc)\n"+hook,1).replace("sc.view_settings.exposure=.9 if night else .6; sc.render.filepath=f'{OUT}/world_{n}.png'","AFTER(sc,cam); sc.render.filepath=OUTFILE",1)
lab="cu.body=d[10][0] or ' '"; assert lab in src
src=src.replace(lab,"cu.body=LABEL(nm,d[10][0]) or ' '")
Q=json.load(open(A[1])); D=os.path.dirname(os.path.abspath(A[1]))
BRANDS=('deepsik','chatgpd','clawde','grokk','gemeni') # выдуманных имён ИИ на картинках магазина быть не должно
def LABEL(nm,t): return '' if Q.get('mute') or t.lower() in BRANDS else ('' if nm.startswith('screen_main') else Q.get('sign','YOUR BASE')) if t=='Label' else t
def HOOK(sc):
    import figure as F, bpy
    from mathutils import Matrix,Vector
    F.LOAD.clear(); F.MATS.clear()
    for g in Q['figs']:
        f=json.load(open(f"{D}/{g.get('file','a.json')}"))[g['f']]; x,y,z=g['at']; f['scale']*=g.get('k',1); n=set(bpy.data.objects); F.put_figure(f,(x,-z,y),math.radians(g.get('yaw',0)))
        rx,ry=g.get('tilt',(0,0)); e=[o for o in bpy.data.objects if o not in n and o.parent is None][0]; e.rotation_euler=(math.radians(rx),math.radians(ry),e.rotation_euler[2])
    def paint(q):
        m=bpy.data.materials.new('q'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; c=(*q['rgb'],1); b.inputs['Base Color'].default_value=c; b.inputs['Roughness'].default_value=.5; b.inputs['Emission Color'].default_value=c; b.inputs['Emission Strength'].default_value=q.get('e',0); return m
    for q in Q.get('tubes',[]):
        a,b=[Vector((p[0],-p[2],p[1])) for p in(q['a'],q['b'])]; bpy.ops.mesh.primitive_cylinder_add(vertices=20,radius=q['w']/2,depth=(b-a).length,location=(a+b)/2,rotation=(b-a).to_track_quat('Z','Y').to_euler()); bpy.ops.object.shade_smooth(); bpy.context.object.data.materials.append(paint(q))
    for q in Q.get('rings',[]): x,y,z=q['at']; bpy.ops.mesh.primitive_torus_add(location=(x,-z,y),major_radius=q['r'],minor_radius=q['w'],major_segments=64); bpy.context.object.scale=(1,1,.35); bpy.context.object.data.materials.append(paint(q))
    for l in Q.get('lights',[]):
        L=bpy.data.lights.new('x','AREA'); L.energy=l['e']; L.color=l['rgb']; L.size=l.get('s',2); o=bpy.data.objects.new('x',L); x,y,z=l['at']; o.location=(x,-z,y); t=l.get('to',Q['to']); o.rotation_euler=(Vector((t[0],-t[2],t[1]))-o.location).to_track_quat('-Z','Y').to_euler(); sc.collection.objects.link(o)
    for t in Q.get('texts',[]): # надпись, которой нет среди деталей: экран монитора
        cu=bpy.data.curves.new('x','FONT'); cu.body=t['s']; cu.size=t['h']; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.font=bpy.data.fonts.load(H+'/fonts/'+t.get('font','mono.ttf')) if os.path.exists(H+'/fonts/'+t.get('font','mono.ttf')) else cu.font
        m=bpy.data.materials.new('x'); m.use_nodes=True; n=m.node_tree; e=n.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value=(*t['rgb'],1); e.inputs[1].default_value=t.get('e',4); n.links.new(e.outputs[0],[o for o in n.nodes if o.type=='OUTPUT_MATERIAL'][0].inputs[0]); cu.materials.append(m)
        o=bpy.data.objects.new('x',cu); x,y,z=t['at']; o.location=(x,-z,y); o.rotation_euler=(math.pi/2,0,math.radians(t.get('yaw',0))); sc.collection.objects.link(o)
    for fn in Q.get('hide',[]):
        for o in bpy.data.objects:
            if o.name.startswith(fn): o.hide_render=True
def AFTER(sc,cam):
    sc.view_settings.exposure=Q.get('exposure',.8); sc.view_settings.look=Q.get('look','AgX - Medium High Contrast')
    if Q.get('dof'): cam.dof.use_dof=True; cam.dof.focus_distance=Q['dof']; cam.dof.aperture_fstop=Q.get('f',.25)
G={'__name__':'s','__file__':H+'/scene.py','HOOK':HOOK,'LABEL':LABEL,'AFTER':AFTER,'OUTFILE':A[2]}; exec(compile(src,'scene.py','exec'),G)
G['VIEWS']['cover']=(tuple(Q['cam']),tuple(Q['to']),Q.get('fov',50),Q.get('night',0)); G['render'](['cover'],int(A[3]),int(A[4]),int(A[5]))
