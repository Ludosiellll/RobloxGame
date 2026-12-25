"""Облегчённые копии деталей головы: kit/имя.glb → kit/имя_x.glb. Их берёт src/shared/rig/Heads.luau для второй и третьей головы.
Запуск после bodies.py: $P lite.py"""
import sys,os,glob,re,json,struct
from clay import *
KEEP=re.compile(r'^(hd_|jw_|ea_|nk_|horn_|mane_|crest_|hair|longhair|clownhair|beard|bullhorns|horns|antlers|longears|eye|lid$|ossi|tr_|sn_|mouth_(grit|open|stitch|coal|jack))')
def tris(p): b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); return sum(g['accessors'][q['indices']]['count']//3 for m in g['meshes'] for q in m['primitives'])
def goal(n,t): return max(150 if n.startswith(('eye','lid')) else 200,int(t*(.33 if n.startswith('hd_') else .38)))
if __name__=='__main__':
    done=0
    for p in sorted(glob.glob(HERE+'/kit/*.glb')):
        n=os.path.basename(p)[:-4]
        if n.endswith('_x') or not KEEP.match(n): continue
        t=tris(p); q=p[:-4]+'_x.glb'
        if t<300 or os.path.exists(q) and os.path.getmtime(q)>os.path.getmtime(p): continue
        reset(); bpy.ops.import_scene.gltf(filepath=p); o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]
        for x in list(bpy.context.scene.objects):
            if x is not o: x.select_set(False)
        bpy.context.view_layer.objects.active=o; o.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0004); bpy.ops.object.mode_set(mode='OBJECT')
        d=o.modifiers.new('d','DECIMATE'); d.ratio=goal(n,t)/max(1,len(o.data.polygons)); bpy.ops.object.modifier_apply(modifier='d')
        if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
        bpy.ops.object.shade_smooth_by_angle(angle=.9); o.name=n+'_x'
        bpy.ops.export_scene.gltf(filepath=q,export_format='GLB',use_selection=True,export_animations=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False); done+=1
    print('облегчено',done)
