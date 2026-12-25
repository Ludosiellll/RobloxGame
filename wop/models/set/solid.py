"""Гранёная лепка для набора: каждая деталь — список треугольников с именем слота. Плоские грани, острые клинья, зубчатые границы цвета.
Оси Blender: Z вверх, перёд -Y, правая для зрителя сторона +X. Сустав детали в нуле. Единица — как у бойцов игры (тело около 1,5)."""
import math, numpy as np, bpy, bmesh
from mathutils.geometry import tessellate_polygon
from mathutils import Vector
A = lambda *v: np.array(v, float)
unit = lambda v: v / (np.linalg.norm(v) or 1)
OWN = dict(ink='#16131b', white='#fbf6ea', teeth='#fff4d8', mouth='#5b1428', tongue='#e0566a', amber='#ffc62e', drop='#7fd8ff', glint='#ffffff')  # свои цвета глаз, рта и капли
SLOTS = ('main', 'second', 'light', 'dark', 'accent')  # эти задаёт паспорт

def rot(rx=0, ry=0, rz=0):
    a, b, c = (math.radians(t) for t in (rx, ry, rz))
    X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]); Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]]); Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Z @ Y @ X

class Part:
    def __init__(s, name): s.name, s.t = name, []
    def add(s, slot, T, out=None):
        """T: список троек точек замкнутой фигуры; наружу разворачиваем по объёму."""
        T = [np.array(t, float) for t in T]; c = np.mean([t.mean(0) for t in T], 0); v = sum((t[0] - c) @ np.cross(t[1] - c, t[2] - c) for t in T)
        for i, t in enumerate(T): s.t.append((slot[i] if isinstance(slot, list) else slot, t if v > 0 else t[[0, 2, 1]]))
        return s
    def hull(s, slot, pts, pick=None):
        """Выпуклая глыба по точкам. pick(центр грани, нормаль) -> слот для отдельных граней."""
        bm = bmesh.new(); [bm.verts.new(p) for p in pts]; bmesh.ops.convex_hull(bm, input=bm.verts[:]); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        bmesh.ops.dissolve_limit(bm, angle_limit=.12, verts=bm.verts[:], edges=bm.edges[:]); bmesh.ops.triangulate(bm, faces=bm.faces[:])
        T = [np.array([v.co[:] for v in f.verts]) for f in bm.faces]; bm.free(); c = np.mean([t.mean(0) for t in T], 0); S = []
        for t in T:
            n = np.cross(t[1] - t[0], t[2] - t[0]); n = unit(n if n @ (t.mean(0) - c) > 0 else -n); S.append((pick(t.mean(0), n) if pick else None) or slot)
        return s.add(S, T)
    def loft(s, rings, slots, cap=(True, True)):
        """Кольца одинаковой длины (или одна точка); slots[i] — цвет пояса i."""
        T, S = [], []
        for i, (a, b) in enumerate(zip(rings, rings[1:])):
            n = max(len(a), len(b)); c = slots[min(i, len(slots) - 1)]
            for j in range(n):
                k = (j + 1) % n
                if len(b) == 1: q = [(a[j], a[k], b[0])]
                elif len(a) == 1: q = [(a[0], b[k], b[j])]
                elif np.linalg.norm(a[j] - b[k]) < np.linalg.norm(a[k] - b[j]) - 1e-9: q = [(a[j], a[k], b[k]), (a[j], b[k], b[j])]
                else: q = [(a[j], a[k], b[j]), (a[k], b[k], b[j])]
                T += q; S += [c] * len(q)
        for q, on, c, f in ((rings[0], cap[0], slots[0], 1), (rings[-1], cap[1], slots[-1], 0)):
            if on and len(q) > 2:
                for j in range(1, len(q) - 1): T.append((q[0], q[j + 1], q[j]) if f else (q[0], q[j], q[j + 1])); S.append(c)
        return s.add(S, T)
    def limb(s, rows, slots, n=6, zig=None, turn=0.0, mid=None):
        """Труба вниз по Z: rows [(z, rx, ry[, cx, cy])]; zig {номер кольца: размах} — зубцы на границе цвета."""
        R = []
        for i, r in enumerate(rows):
            z, rx, ry, cx, cy = (*r, 0, 0)[:5]; q = (zig or {}).get(i, 0)
            R.append([A(cx + rx * math.cos(2 * math.pi * (j + turn) / n), cy + ry * math.sin(2 * math.pi * (j + turn) / n), z + q * (1 if j % 2 else -1)) for j in range(n)])
        return s.loft(R, slots)
    def lock(s, slot, path, w, t, up, n=4, w0=.6, peak=.35, tip=None, at=.6):
        """Клин, коготь, прядь: path 3 точки, w полуширина, t полутолщина, up — куда смотрит плоская сторона; tip — цвет острия после доли at."""
        P = [A(*p) for p in path]; up = unit(A(*up)); bez = lambda u: P[0] * (1 - u) ** 2 + P[1] * 2 * u * (1 - u) + P[2] * u * u; R, C = [], []
        T = [i / n for i in range(n + 1)]
        for i, u in enumerate(T):
            d = unit(bez(min(1, u + .02)) - bez(max(0, u - .02))); x = unit(np.cross(d, up)); y = np.cross(x, d); f = w0 + (1 - w0) * u / peak if u < peak else (1 - (u - peak) / (1 - peak)) ** .8
            R.append([bez(u)] if i == n else [bez(u) + x * w * f, bez(u) + y * t * f, bez(u) - x * w * f, bez(u) - y * t * f]); C.append(tip if tip and u >= at else slot)
        return s.loft(R, C[:-1])
    def bone(s, slot, a, b, wa, wb, up, cut=.32, pick=None):
        """Брусок со снятыми рёбрами от a к b: wa, wb — (ширина, толщина) на концах; up — куда смотрит спинка."""
        a, b = A(*a), A(*b); d = unit(b - a); x = unit(np.cross(d, A(*up))); y = np.cross(x, d); P = []
        for o, (w, h) in ((a, wa), (b, wb)):
            for u, v in ((-.5, -.5 + cut), (-.5, .5 - cut), (-.5 + cut, .5), (.5 - cut, .5), (.5, .5 - cut), (.5, -.5 + cut), (.5 - cut, -.5), (-.5 + cut, -.5)): P.append(o + x * w * u + y * h * v)
        return s.hull(slot, P, pick)
    def plate(s, slot, poly, front, back=.0, bevel=.0, y=0.0, tilt=0.0, dome=0.0, face=None):
        """Пластина в плоскости лица: контур (x, z), передняя грань на y - front, бока уходят на back назад, bevel — фаска. dome поднимает середину гранями."""
        Q = ccw(poly); O = [A(x, y + back, z) for x, z in (inset(Q, back * .25) if back > 0 else Q)]; M = [A(x, y - front + bevel * .8 + tilt * x, z) for x, z in Q]; F = [A(x, y - front + tilt * x, z) for x, z in (inset(Q, bevel) if bevel else Q)]
        n = len(Q); T, S = [], []
        for a, b in ((O, M), (M, F)):
            for j in range(n): k = (j + 1) % n; T += [(a[j], a[k], b[k]), (a[j], b[k], b[j])]; S += [slot] * 2
        if dome: c = sum(F) / n - A(0, dome, 0); T += [(F[j], F[(j + 1) % n], c) for j in range(n)]; S += [face or slot] * n
        else:
            for t in tessellate_polygon([[Vector((p[0], p[2], 0)) for p in F]]): T.append(orient([F[i] for i in t])); S.append(face or slot)
        for t in T: pass
        # бока смотрят наружу: контур против часовой стрелки, если глядеть спереди (вправо X, вверх Z)
        for c, t in zip(S, T): s.t.append((c, np.array(t)))
        return s
    def move(s, at=(0, 0, 0), r=(0, 0, 0), k=1.0, only=None):
        R = rot(*r); s.t = [(c, (t * k) @ R.T + A(*at)) for c, t in s.t]; return s
    def join(s, o): s.t += o.t; return s
    def mirror(s, name=None): q = Part(name or s.name); q.t = [(c, (t * A(-1, 1, 1))[[0, 2, 1]]) for c, t in s.t]; return q
    def tris(s): return len(s.t)

def orient(t):
    n = np.cross(t[1] - t[0], t[2] - t[0]); return t if n[1] < 0 else [t[0], t[2], t[1]]
def ccw(P):
    P = [np.array(p, float) for p in P]; a = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(P, P[1:] + P[:1])); return P if a > 0 else P[::-1]
def inset(P, d):
    """Сужает контур против часовой стрелки на d (меньше нуля — расширяет)."""
    P, out = ccw(P), []; n = len(P)
    for i in range(n):
        a, b, c = P[i - 1], P[i], P[(i + 1) % n]; e, f = unit(b - a), unit(c - b); m, k = A(-e[1], e[0]), A(-f[1], f[0]); h = unit(m + k); out.append(b + h * d / max(.45, h @ m))
    return out
def strip(line, w):
    """Полоса толщины w вдоль ломаной [(x, z)…]; w — число или список по точкам."""
    L = [np.array(p, float) for p in line]; W = w if hasattr(w, '__len__') else [w] * len(L); up, dn = [], []
    for i, p in enumerate(L):
        d = unit(L[min(i + 1, len(L) - 1)] - L[max(i - 1, 0)]); n = A(-d[1], d[0]); up.append(p + n * W[i] / 2); dn.append(p - n * W[i] / 2)
    return dn + up[::-1]
def gon(n, rx, rz, cx=0, cz=0, turn=0.0, wob=0.0): return [(cx + rx * (1 + wob * (1 if i % 2 else -1)) * math.cos(2 * math.pi * (i + turn) / n), cz + rz * (1 + wob * (1 if i % 2 else -1)) * math.sin(2 * math.pi * (i + turn) / n)) for i in range(n)]

def shade(h, k): return '#%02x%02x%02x' % tuple(int(max(0, min(255, int(h[i:i + 2], 16) * k))) for i in (1, 3, 5))
# ---------- в сцену ----------
MATS = {}
def material(hexc):
    if hexc not in MATS or MATS[hexc].name not in bpy.data.materials:
        m = bpy.data.materials.new(hexc); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; c = [int(hexc[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        b.inputs['Base Color'].default_value = (*[x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c], 1); b.inputs['Roughness'].default_value = 1; b.inputs['Specular IOR Level'].default_value = 0; MATS[hexc] = m
    return MATS[hexc]
def show(part, colors, M=None):
    """Деталь в сцену. colors: слот -> '#rrggbb', M: матрица 4×4."""
    V = np.concatenate([t for _, t in part.t]); me = bpy.data.meshes.new(part.name); me.from_pydata(V.tolist(), [], [(i, i + 1, i + 2) for i in range(0, len(V), 3)])
    colors = {'shade': shade(colors['main'], .74), **colors}   # веки: тот же цвет, темнее
    names = sorted({c for c, _ in part.t}); [me.materials.append(material({**OWN, **colors}.get(c, c))) for c in names]
    for f, (c, _) in zip(me.polygons, part.t): f.material_index = names.index(c)
    ob = bpy.data.objects.new(part.name, me); bpy.context.scene.collection.objects.link(ob)
    if M is not None: ob.matrix_world = M
    return ob
