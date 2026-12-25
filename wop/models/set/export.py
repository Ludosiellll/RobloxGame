"""Лица, руки, ноги и украшения набора → kit/*.glb с пометками для Kit.luau. Запуск: $P export.py [часть имени]; потом publish_kit.py s_ и publish_kit.py f_
f_<лицо>_<деталь> — свои цвета, светящееся отдельно в _glow; s_<вид>_arm/fore/hand и s_<вид>_leg/shin/foot — основа красится первым цветом бойца, _2 вторым, _own свои цвета, _l — левая сторона; s_<украшение> — так же."""
import sys, os, json, io, contextlib
from more import *; from masks import MASKS
KIT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'kit')
LIGHT = {'glow': '#74ecff', 'ghost': '#8dffb0'}; FIX = dict(light='#f3e6c8', dark='#2b2730', accent='#ffc53d')
def lin(h): return [(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in (int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))]
def save(name, tris, colors, marks=None, soft=False):
    """tris: [(слот, 3×3)], colors: слот -> '#rrggbb'. soft: грани, что смотрят вниз, чуть темнее."""
    if not tris: return
    V = np.concatenate([t for _, t in tris]); me = bpy.data.meshes.new(name); me.from_pydata(V.tolist(), [], [(i, i + 1, i + 2) for i in range(0, len(V), 3)]); ca = me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
    for i, (c, t) in enumerate(tris):
        n = unit(np.cross(t[1] - t[0], t[2] - t[0])); k = (.93 + .07 * n[2]) if soft else 1.0
        for j in range(3): ca.data[i * 3 + j].color = (*[x * k * k for x in lin(colors[c])], 1)
    me.color_attributes.active_color = ca; me.color_attributes.render_color_index = 0; o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    m = bpy.data.materials.get('v') or bpy.data.materials.new('v'); m.use_nodes = True
    if not m.node_tree.nodes.get('vc'): n = m.node_tree.nodes.new('ShaderNodeVertexColor'); n.name = 'vc'; n.layer_name = 'Col'; m.node_tree.links.new(n.outputs[0], m.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
    me.materials.append(m); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; p = f'{KIT}/{name}'
    with contextlib.redirect_stdout(io.StringIO()): bpy.ops.export_scene.gltf(filepath=p + '.glb', use_selection=True, export_format='GLB', export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=True)
    bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
    if marks: json.dump(marks, open(p + '.json', 'w'), ensure_ascii=False)
    elif os.path.exists(p + '.json'): os.remove(p + '.json')
def split(name, part, left=False, marks=None):
    sides = [('', part)] + ([('_l', part.mirror())] if left else [])
    for tail, p in sides:
        for suf, slots in (('', ('main',)), ('_2', ('second',)), ('_own', ('light', 'dark', 'accent'))): save(name + suf + tail, [x for x in p.t if x[0] in slots], {'main': '#ffffff', 'second': '#ffffff', **FIX}, marks if suf == '' and tail == '' else None, soft=True)
if __name__ == '__main__':
    logging = __import__('logging'); logging.disable(logging.CRITICAL); want = sys.argv[1] if len(sys.argv) > 1 else ''; bpy.ops.wm.read_factory_settings(use_empty=True)
    for n, f in MASKS.items():
        P, S = f(); own = {**OWN, 'main': '#888888'}
        for k, p in P.items():
            q = f'f_{n}_{k}'
            if want not in q: continue
            save(q, [x for x in p.t if x[0] not in LIGHT], own, dict(seat={a: [round(float(x), 4) for x in b] for a, b in S.items()}) if k == 'eyeR' else None)
            for g, c in LIGHT.items(): save(q + '_glow', [x for x in p.t if x[0] == g], {g: '#ffffff'}, dict(c=c, mat='neon')) if any(x[0] == g for x in p.t) else None
    for table, names in ((ARMS, ('arm', 'fore', 'hand')), (LEGS, ('leg', 'shin', 'foot'))):
        for n, f in table.items():
            if want in f's_{n}_': [split(f's_{n}_{k}', p, True, dict(long=list(LONG[n])) if k == names[0] else None) for k, p in zip(names, f())]
    for n, (f, on) in DECOR.items():
        if want in f's_{n}': split(f's_{n}', f(), False, dict(seat=on))
