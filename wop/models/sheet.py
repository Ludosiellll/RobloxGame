"""Лист деталей без сборки: $P sheet.py выход.png имя имя* …  (спереди и сбоку)"""
from sculpt import *
import sys,glob,fnmatch
def lay(names,out,cols=8,w=1200,spp=14):
    reset(); m,n,l,b=newmat('v'); c=n.new('ShaderNodeVertexColor'); c.layer_name='Color'; mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=hexc('#d8743a'); l.new(c.outputs[0],mx.inputs[6]); l.new(mx.outputs[2],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.45
    rows=(len(names)*2+cols-1)//cols; i=0
    for q in names:
        s=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{HERE}/kit/{q}.glb'); o=[x for x in bpy.data.objects if x not in s and x.type=='MESH'][0]; o.data.materials.clear(); o.data.materials.append(m); k=1/max(max(o.dimensions),.01); mid=sum((Vector(v) for v in o.bound_box),Vector())/8
        for r in(.5,2.2):
            e=empty((i%cols*1.25,0,-(i//cols)*1.3),(.12,0,-r),None,k); p=o if r==.5 else o.copy(); 
            if p!=o: bpy.context.scene.collection.objects.link(p)
            p.parent=e; p.location=-mid; p.rotation_mode='XYZ'; p.rotation_euler=(0,0,0); i+=1
    W,H=cols*1.25,rows*1.3; cx,cz=(cols-1)*.625,-(rows-1)*.65; world('#8a93a5',.8); area((cx-6,-9,cz+8),(cx,0,cz),6,1500,'#fff0dc'); area((cx+8,-5,cz-1),(cx,0,cz),4,500,'#9fc0ff')
    c=cam((cx,-20,cz),(cx,0,cz),50); c.data.type='ORTHO'; c.data.ortho_scale=max(W,H*w/(w*H/W)); render(out,w,int(w*H/W),spp,.3)
if __name__=='__main__':
    al=[os.path.basename(x)[:-4] for x in sorted(glob.glob(HERE+'/kit/*.glb'))]; lay([a for q in sys.argv[2:] for a in al if fnmatch.fnmatch(a,q)],sys.argv[1])
