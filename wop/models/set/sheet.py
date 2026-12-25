"""Лист деталей: $P sheet.py выход.png [голова_китсуне.png]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from solid import *; from faces import FACES; from limbs import *
from mathutils import Matrix
COL = {'coward': dict(main='#4fa3dc', second='#e8833a', light='#f0ead8', dark='#2b3f6b', accent='#ffcf3f'), 'sly': dict(main='#e2573a', second='#a83232', light='#ffd9a0', dark='#4a2140', accent='#ffc53d')}
def T(x, y, z, r=(0, 0, 0), k=1.0): return Matrix.Translation((x, y, z)) @ Matrix(rot(*r).tolist()).to_4x4() @ Matrix.Scale(k, 4)
def stage(w, h, spp=16):
    sc = bpy.context.scene
    for e, r, c in ((2.3, (.8, .2, .5), (1, 1, 1)), (.5, (1.2, 0, -1.0), (.75, .85, 1))): s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); s.data.energy = e; s.data.color = c; s.data.angle = .03; s.rotation_euler = r; sc.collection.objects.link(s)
    wd = bpy.data.worlds.new('w'); sc.world = wd; wd.use_nodes = True; wd.node_tree.nodes['Background'].inputs[0].default_value = (.42, .57, .8, 1)
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 2; sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; sc.render.resolution_x = w; sc.render.resolution_y = h; sc.render.resolution_percentage = 100; sc.view_settings.view_transform = 'Standard'
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera = c; return sc, c
def look(c, at, az, el, scale):
    a, e = math.radians(az), math.radians(el); d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))); c.data.type = 'ORTHO'; c.data.ortho_scale = scale; c.location = Vector(at) + d * 30; c.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
def put_face(name, M, col, mouth='calm', shut=False, wall=None):
    P, S = FACES[name]()
    for n, p in P.items():
        if n.startswith('mouth_'): n, on = 'mouth', n == 'mouth_' + mouth
        else: on = n.startswith('shut') if shut and n[:-1] in ('lid', 'shut', 'eye', 'pupil') else not n.startswith('shut')
        if on: x, z, r = S[n]; show(p, col, M @ T(x, 0, z, (0, r, 0)))
if __name__ == '__main__':
    out = sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True); sc, cam = stage(1500, 1000)
    for i, f in enumerate(('coward', 'sly')):
        c = COL[f]; P, _ = FACES[f](); vis = sum(p.tris() for n, p in P.items() if not n.startswith(('shut', 'mouth'))); print(f, 'видно', vis + max(p.tris() for n, p in P.items() if n.startswith('mouth')), 'всего', sum(p.tris() for p in P.values()))
        for j, (m, sh) in enumerate((('calm', 0), ('hit', 1), ('win', 0), ('fear', 0))):
            M = T(-3.1 + j * 1.02, 0, 1.55 - i * 1.1); b = Part('wall'); b.hull('main', [A(x, y, z) for x in (-.47, .47) for z in (-.56, .47) for y in (.02, .3)]); show(b, c, M); put_face(f, M, c, m, sh)
    for i, (k, c) in enumerate((('brawn', 'coward'), ('claw', 'sly'))):
        a, f, h = ARMS[k](); L = LONG[k]; print(k, a.tris(), f.tris(), h.tris(), a.tris() + f.tris() + h.tris())
        for j, yaw in enumerate((-25, 150)):
            z0 = 1.95 - i * 1.32; x = 1.35 + j * .8; M = T(x, 0, z0, (0, 0, yaw), .95); show(a, COL[c], M); show(f, COL[c], M @ T(0, 0, -L[0], (-18, 0, 0))); show(h, COL[c], M @ T(0, 0, -L[0], (-18, 0, 0)) @ T(0, 0, -L[1] + .01))
    for i, (k, c) in enumerate((('boots', 'coward'), ('paws', 'sly'))):
        a, f, h = LEGS[k](); L = LONG[k]; print(k, a.tris(), f.tris(), h.tris(), a.tris() + f.tris() + h.tris())
        for j, yaw in enumerate((35, 150)):
            M = T(-2.95 + i * 2 + j * .95, 0, -.95, (0, 0, yaw)); show(a, COL[c], M); show(f, COL[c], M @ T(0, 0, -L[0])); show(h, COL[c], M @ T(0, 0, -L[0] - L[1] + .06))
    look(cam, (-.35, 0, .25), 0, 8, 7.1); sc.render.filepath = out; bpy.ops.render.render(write_still=True)
    if len(sys.argv) > 2:
        from PIL import Image
        a, b = Image.open(out).convert('RGB'), Image.open(sys.argv[2]).convert('RGB'); b = b.resize((int(b.width * a.height / b.height), a.height)); im = Image.new('RGB', (a.width + b.width, a.height)); im.paste(a, (0, 0)); im.paste(b, (a.width, 0)); im.save(out)
