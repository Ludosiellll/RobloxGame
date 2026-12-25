import sys,json,os; sys.path[:0]=['/home/user/robloxgame/wop/models/set',__import__('os').environ['GEN']+'/']
import bpy; from assemble import *; from sheet import stage,look; from final import read; from whole import whole
d,out=sys.argv[1:3]; only=sys.argv[3].split(',') if len(sys.argv)>3 else None
A=[p for p in json.load(open(d+'/passports.json')) if not only or p['id'] in only]
bpy.ops.wm.read_factory_settings(use_empty=True); C=len(A); W=440
sc,cam=stage(W*C,560,16)
for i,p in enumerate(A): (whole if p.get('whole') else build)(f'{d}/{p["id"]}.mesh',p,read,at=(i*(2.3 if p.get('whole') else 2.7),0,0))
wh=all(p.get('whole') for p in A); look(cam,((C-1)*(1.15 if wh else 1.35),0,1.0 if wh else 1.38),8,7,(2.3 if wh else 2.7)*C); sc.render.filepath=out; bpy.ops.render.render(write_still=True)
