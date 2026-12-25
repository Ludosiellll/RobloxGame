"""Сборка бойца: build(тело, паспорт) — чужая сетка с текстурой + лицо, руки и ноги набора.
Тело: путь к <имя>.mesh (рядом <имя>.png), читалка — read(путь) -> .points .faces .attributes (gen/dec.py).
Паспорт: {body|object, kind thing|creature, colors[5] main second light dark accent, mood, face, arms, legs, size, feature, pose, own_eyes}.
Посадка — правила src/shared/rig/Fit.luau. Оси Blender: лицо в -Y, вверх Z, пол на 0."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from solid import *; from faces import FACES; from limbs import ARMS, LEGS, LONG
from mathutils import Matrix
from mathutils.bvhtree import BVHTree
SLY = ('sly', 'sneaky', 'proud', 'grumpy', 'crazy', 'brave', 'angry')
KIND = dict(brawler='brawn', brawn='brawn', strong='brawn', claws='claw', claw='claw', boots='boots', paws='paws')
SIZE = dict(small=.86, normal=1, medium=1, big=1.1, huge=1.2)
EYE, MOUTH, BROW = .2, -.33, .24
V3 = lambda v: Vector([float(x) for x in v])

# ---------- тело ----------
class Body:
    def __init__(s, path, read):
        m = read(path); P = np.array(m.points, float); s.F = np.array(m.faces, int); s.png = os.path.splitext(path)[0] + '.png'; s.uv = np.array([a for a in m.attributes if a['attribute_type'] == 3][0]['data'], float)
        x, y, z = P.T; P = np.c_[-x, z, y]   # перёд сетки (-Z) становится -Y
        c = getattr(m, 'core', None); c = np.ones(len(P), bool) if c is None else np.asarray(c, bool); s.all = s.F; s.F = s.F[c[s.F].all(1)]   # крылья и хвост не меряем: они висят на теле
        lo, hi = P[c].min(0), P[c].max(0); w, d, h = hi - lo; P -= (lo + hi) / 2
        if h < min(w, d) * .42 or max(w, d) > h * 2.6:   # плоское и длинное встаёт на торец лицевой (верхней) стороной вперёд
            if w > d * 1.2: P = np.c_[P[:, 1], -P[:, 2], P[:, 0]]
            else: P = np.c_[P[:, 0], -P[:, 2], P[:, 1]]
        if getattr(m, 'head', None) is None:
            Q = P[c]; z = (Q[:, 2] - Q[:, 2].min()) / np.ptp(Q[:, 2]); low, mid = Q[z < .22], Q[(z > .4) & (z < .65)]
            if len(low) > 3 and len(mid) > 3 and low[:, 1].mean() < mid[:, 1].mean() - .2 * np.ptp(Q[:, 1]): P = P * A(-1, -1, 1)
        w, d, h = np.ptp(P[c], 0); slim = min(1, max(0, (h / max(w, d) - 1) / 1.2)); k = min((1.5 + .6 * slim) / h, 1.8 / w, 1.95 / d, 1.5 / math.sqrt(w * d)); K = A(k * min(1.45, max(1, .46 / (w * k))), k * min(1.7, max(1, .3 / (d * k))), k * min(1.35, max(1, .8 / (h * k))))
        s.P = P * K; s.P[:, 2] -= s.P[c][:, 2].min(); s.core = s.P[c]; s.head = None if getattr(m, 'head', None) is None else s.P[np.asarray(m.head, bool)]; s.w, s.d, s.h = np.ptp(s.core, 0); s.tree = BVHTree.FromPolygons(s.P.tolist(), s.F.tolist()); im = bpy.data.images.load(s.png, check_existing=True); s.iw, s.ih = im.size; q = np.empty(s.iw * s.ih * 4, np.float32); im.pixels.foreach_get(q); s.px = q.reshape(s.ih, s.iw, 4)[..., :3]; s.im = im
    def ray(s, o, d):
        p, n, i, _ = s.tree.ray_cast(V3(o), V3(unit(A(*d)))); 
        if p is None: return None
        n = A(*n); return A(*p), n if n @ A(*d) < 0 else -n, i
    def front(s, x, z): return s.ray((x, -s.d, z), (0, 1, 0))
    def color(s, hit):
        p, _, i = hit; a, b, c = s.P[s.F[i]]; v0, v1, v2 = b - a, c - a, p - a; d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1; q = d00 * d11 - d01 * d01 or 1; v, w = (d11 * d20 - d01 * d21) / q, (d00 * d21 - d01 * d20) / q
        t = A(1 - v - w, v, w) @ s.uv[s.F[i]]; return s.px[int((1 - t[1]) % 1 * (s.ih - 1)), int(t[0] % 1 * (s.iw - 1))]
    def show(s, M):
        me = bpy.data.meshes.new('Body'); me.from_pydata(s.P.tolist(), [], s.all.tolist()); u = me.uv_layers.new(name='uv'); w = s.uv[s.all.ravel()].copy(); w[:, 1] = 1 - w[:, 1]; u.data.foreach_set('uv', w.ravel())
        mt = bpy.data.materials.new('Body'); mt.use_nodes = True; n = mt.node_tree; t = n.nodes.new('ShaderNodeTexImage'); t.image = s.im; b = n.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = 1; b.inputs['Specular IOR Level'].default_value = 0; n.links.new(t.outputs[0], b.inputs['Base Color']); me.materials.append(mt)
        o = bpy.data.objects.new('Body', me); bpy.context.scene.collection.objects.link(o); o.matrix_world = M; return o
def hexc(c): return '#%02x%02x%02x' % tuple(int(max(0, min(1, x)) * 255) for x in c)

# ---------- где лицо ----------
def find(b, own=False):
    NX, NY, lo, hi = 33, 37, .30, .95; G = {}; H = b.head; cap, aimz = 9, .73
    if H is not None:   # у существа лицо живёт только на голове
        z0, z1 = np.percentile(H[:, 2], (4, 92)); lo, hi = max(.05, z0 / b.h), min(.98, z1 / b.h); cap = max(.5, (z1 - z0) / .72); aimz = (z0 + (z1 - z0) * .56) / b.h
    for j in range(NY):
        for i in range(NX):
            h = b.front(((i + .5) / NX - .5) * b.w, b.h * (lo + (hi - lo) * j / (NY - 1)))
            if h: G[i, j] = (-h[0][1], -h[1][1], h)
    top = max(g[0] for g in G.values()); get = lambda x, z: G.get((math.floor((x / b.w + .5) * NX), round((z / b.h - lo) / (hi - lo) * (NY - 1)))); best = (1e9,)
    spots = eyes_drawn(b, G, NX) if own and H is None else None
    if spots:
        l, r = spots; x, z = (l[0] + r[0]) / 2, (l[1] + r[1]) / 2; half = (r[0] - l[0]) / 2; s = min(1.35, max(cap, .48), max(.75, half / EYE, l[2] / .13, r[2] / .13)); return dict(x=x, z=z, s=s, pinch=min(1.5, half / (EYE * s)), drawn=True)
    for s in [q for q in (1.45, 1.3, 1.15, 1.0, .88, .76, .66, .56, .48) if q <= max(cap, .48) and (H is not None or q > .6)]:
        for pinch in (1, .85):
            for j in range(16):
                z = b.h * (.5 + j * .027) if H is None else b.h * (lo + (hi - lo) * (.25 + j * .04))
                for i in range(-8, 9):
                    x = i / 8 * b.w * .4; l, r = get(x - EYE * s * pinch, z), get(x + EYE * s * pinch, z)
                    if not l or not r: continue
                    mid = (l[0] + r[0]) / 2; c = abs(l[0] - r[0]) / s * 1.6 + (1 - max(0, l[1])) * .5 + (1 - max(0, r[1])) * .5
                    for px, pz, q in ((0, -.02, 1), (0, MOUTH, 2), (.17, MOUTH, .9), (-.17, MOUTH, .9), (.36, 0, .8), (-.36, 0, .8), (.24, BROW, .6), (-.24, BROW, .6), (0, MOUTH - .14, .6)):
                        h = get(x + px * s * (1 if pz <= MOUTH else pinch), z + pz * s); c += min(1, max(0, abs(h[0] - mid) / s - .06) * 1.3) * q * .8 + (1 - max(0, h[1])) * .12 * q if h else q * .75
                    c += abs(z / b.h - aimz) * (2.2 if H is None else 5) + abs(x) / b.w * 1.1 + max(0, top - mid) * .55 - s * 2.1 + (1 - pinch) * .9
                    if c < best[0]: best = (c, dict(x=x, z=z, s=s, pinch=pinch))
    return best[1] if len(best) > 1 else dict(x=0, z=b.h * .72, s=.7, pinch=.85)
def eyes_drawn(b, G, NX):
    """Свои нарисованные глаза: тёмные пятна по обе стороны середины; наше лицо ляжет поверх них."""
    out = []
    for side in (-1, 1):
        Q = [(g[2][0][0], g[2][0][2]) for (i, j), g in G.items() if (i + .5 - NX / 2) * side > 1 and g[2][0][2] > b.h * .5 and max(b.color(g[2])) < .3]
        if len(Q) < 2: return None
        Q = np.array(Q); c = np.median(Q, 0); Q = Q[np.linalg.norm(Q - c, axis=1) < .2]; c = Q.mean(0); out.append((c[0], c[1], max(.05, np.linalg.norm(Q - c, axis=1).max() + .03)))
    l, r = out; return out if abs(l[1] - r[1]) < .15 * b.h and abs(l[0] + r[0]) < .25 * b.w else None

def spot(b, x, z, rx, rz, near, loose, lift=.5, turn=.5):
    """Место детали: плоскость по лучам под ней, выдвинутая так, чтобы поверхность её не проткнула."""
    Q = []
    for u in (-1, -.5, 0, .5, 1):
        for v in (-1, 0, 1):
            h = b.front(x + u * rx, z + v * rz)
            if h and (near is None or abs(h[0][1] - near) < loose): Q.append(h[0])
    if len(Q) < 4: return A(x, near if near is not None else -b.d / 2, z), rot()
    Q = np.array(Q); m = np.c_[np.ones(len(Q)), Q[:, 0] - x, Q[:, 2] - z]; c, gx, gz = np.linalg.lstsq(m, Q[:, 1], rcond=None)[0]; gx, gz = max(-turn, min(turn, gx)), max(-.3, min(.6, gz)); e = Q[:, 1] - (np.median(Q[:, 1] - gx * m[:, 1] - gz * m[:, 2]) + gx * m[:, 1] + gz * m[:, 2]); y = np.median(Q[:, 1] - gx * m[:, 1] - gz * m[:, 2]) + e.min() * lift
    return A(x, y, z), rot(0, 0, math.degrees(math.atan(gx))) @ rot(-math.degrees(math.atan(gz)))

# ---------- кости ----------
def mat(p, R, k=1.0): M = Matrix((R * k).tolist()).to_4x4(); M.translation = V3(p); return M
def aim(d, front):
    """Кость вдоль d (её -Z), перёд детали (-Y) к front."""
    z = -unit(d); y = -(front - z * (front @ z)); y = unit(y) if np.linalg.norm(y) > 1e-4 else A(0, 1, 0); return np.c_[np.cross(y, z), y, z]
def reach(S, H, l1, l2, pole):
    """Локоть или колено: две кости от S к H, сгиб в сторону pole. Назад сустав и достижимый конец."""
    d = H - S; L = np.linalg.norm(d); u = unit(d); L = max(abs(l1 - l2) + .02, min(L, (l1 + l2) * .995)); a = (l1 * l1 - l2 * l2 + L * L) / (2 * L); h = math.sqrt(max(0, l1 * l1 - a * a)); p = pole - u * (pole @ u); return S + u * a + unit(p) * h, S + u * L

# Повадка: подъём, сдвиг, наклон корпуса, стопы (x в шагах, y, разворот), кисти левая и правая: точка от плеча, локоть, куда кисть, куда тыл
POSES = dict(
    watch=(.52, (0, .03, 0), (6, 0, 0), ((-1.15, .0, -14), (1.15, .0, 14)), ((-.4, -.2, -.36), (-1, .5, 0), (.3, -.25, -.9), (-.8, -.6, 0)), ((.4, -.2, -.36), (1, .5, 0), (-.3, -.25, -.9), (.8, -.6, 0))),   # стоит глыбой, кулаки вниз
    crouch=(.3, (0, -.04, 0), (13, 5, 12), ((-1.5, -.1, -38), (1.45, .06, 38)), ((-.2, -.5, -.52), (-1, .1, .5), (.1, -.5, -.85), (-.2, -.8, .5)), ((.5, -.22, .3), (.6, .3, -1), (.3, -.55, .75), (.1, .9, .4))),   # присел, рука у земли, вторая наготове
    roar=(.48, (0, -.08, 0), (12, -3, 0), ((-1.35, .1, -22), (1.35, -.12, 22)), ((-.55, -.34, .02), (-1, .2, .35), (.35, -.8, .3), (-.3, .3, 1)), ((.55, -.34, .02), (1, .2, .35), (-.35, -.8, .3), (.3, .3, 1))),   # навис, кулаки в стороны
    guard=(.46, (.04, 0, 0), (5, 4, -24), ((-1.25, .2, -30), (1.2, -.26, 6)), ((-.42, -.42, -.12), (-.9, .2, -1), (-.05, -.8, .6), (-.2, .4, 1)), ((.3, -.3, -.3), (1, .3, -.6), (-.5, -.8, .1), (.3, -.2, 1))),   # боевая стойка
    cheer=(.55, (0, 0, 0), (-5, 5, 10), ((-.9, .05, -16), (1.1, -.08, 20)), ((-.3, -.1, .66), (-1, .1, -.4), (-.1, -.1, 1), (.2, 1, 0)), ((.08, -.3, -.42), (1, .4, 0), (-.7, -.4, -.4), (.6, -.7, .2))),   # кулак вверх, рука в бок
)

def build(body, passport, read=None, at=(0, 0, 0), yaw=0.0, mouth='calm'):
    if read is None: from dec import read
    p = passport; b = Body(body, read); new = []; creature = p.get('kind') == 'creature'; mood = p.get('mood', 'cowardly')
    face = p.get('face'); face = face if face in FACES else 'sly' if mood in SLY else 'coward'; pose = p.get('pose') or face; pose = pose if pose in POSES or pose in ('coward', 'sly') else 'coward' if face == 'coward' else 'sly'; po = POSES.get(pose)
    ak = KIND.get(p.get('arms'), 'brawn'); lk = KIND.get(p.get('legs'), 'boots'); q = SIZE.get(p.get('size'), 1) if isinstance(p.get('size', 1), str) else p.get('size', 1)
    f = find(b, p.get('own_eyes')); s = f['s']; col = dict(zip(SLOTS, p['colors']))
    W = lambda M: Matrix.Translation(V3(at)) @ Matrix.Rotation(math.radians(yaw), 4, 'Z') @ Matrix.Scale(q, 4) @ M
    # опора снизу и плечи с боков
    low = b.core[b.core[:, 2] < b.h * .12]; cx, cy = (low[:, :2].min(0) + low[:, :2].max(0)) / 2; ks = 1.12 if lk == 'boots' else 1.15; step = max(.27, min(.46, np.ptp(low[:, 0]) * .33)); cy = max(-b.d * .2, min(b.d * .2, cy))
    sh = []
    for d in (-1, 1):
        best = (-9, None)
        for k in ((.36, .3, .42, .24) if creature else (.5, .44, .56, .38, .62, .32)):
            z = min(b.h * k, f['z'] - .3 * s)
            for y in (-.08, 0, -.18, .18, -.3, .3):
                h = b.ray((d * b.w, y * b.d, z), (-d, 0, 0))
                if h:
                    v = d * h[0][0] / b.w - abs(k - (.36 if creature else .5)) * 1.2 - abs(y) * .35
                    if v > best[0]: best = (v, h[0] - A(d * .05, 0, 0))
        sh.append(best[1] if best[1] is not None else A(d * b.w * .3, 0, b.h * .45))
    ka = max(.92, min(1.2, .72 + b.h * .2 + b.w * .08))
    # поза корпуса
    if pose == 'coward': lift, shift, R, feet = .47, A(0, .06, 0), rot(-7, 4, 0), ((-step * .86, .02, 20), (step * .86, -.05, -20))   # съёжился и отпрянул, носки внутрь
    else: lift, shift, R, feet = .56, A(-.13, 0, 0), rot(3, -7, -20), ((-step * .8, .04, -12), (step * 1.5, -.2, 34))   # вес на левой ноге, правая отставлена
    if po: lift, shift, R, feet = po[0], A(*po[1]), rot(*po[2]), tuple((x * step, y, t) for x, y, t in po[3])
    lift *= ks; hips = []
    for d in (-1, 1): h = b.ray((cx + d * step * .8, cy, -1), (0, 0, 1)); hips.append(min(h[0][2], b.h * .3) if h else b.h * .12)
    lift = max(.22, min(lift, .26 * ks + (LONG[lk][0] + LONG[lk][1]) * ks * .9 - max(hips) - .06)); base = A(cx, cy, 0); B = lambda v: R @ (A(*v) - base) + shift + A(0, 0, lift); MB = mat(B((0, 0, 0)), R); new.append(b.show(W(MB)))
    if not col.get('main') or p.get('match', True):   # кожа рук и ног — цвет самого тела у плеч
        C = [b.color(h) for d in (-1, 1) for z in (.35, .45, .55) for y in (-.15, .1) if (h := b.ray((d * b.w, y * b.d, z * b.h), (-d, 0, 0)))]
        if C: o = [int(col.get('main', hexc(np.median(C, 0)))[k:k + 2], 16) / 255 for k in (1, 3, 5)]; m = np.median(C, 0); col['main'] = hexc(m * .65 + A(*o) * .35 if np.linalg.norm(m - A(*o)) < .6 else m)
    put = lambda part, M, c=col: new.append(show(part, c, W(M)))
    # лицо
    P, S = FACES[face](); near = [b.front(f['x'] + d * EYE * s * f['pinch'], f['z']) for d in (-1, 1)]; near = np.mean([h[0][1] for h in near if h]) if any(near) else -b.d / 2; skin = [b.color(h) for u in (-.4, 0, .4) for v in (.1, -.15) if (h := b.front(f['x'] + u * s, f['z'] + v * s))]
    fc = dict(col, shade=shade(hexc(np.median(skin, 0)), .74)) if skin else col; frame = {}
    if sum(int(fc.get('shade', '#888888')[i:i + 2], 16) for i in (1, 3, 5)) < sum(int(col['dark'][i:i + 2], 16) for i in (1, 3, 5)) + 70: fc['dark'] = OWN['ink']   # тёмная бровь на тёмном теле
    big = 1.18 if f.get('drawn') else 1.0
    for n, part in P.items():
        if n.startswith('shut') or (n.startswith('mouth_') and n != 'mouth_' + mouth): continue
        n = 'mouth' if n.startswith('mouth') else n; x, z, r = S[n]; key = 'eye' + n[-1] if n[:-1] in ('pupil', 'lid', 'eye') else n; ex, ez, _ = S[key]; X, Z = f['x'] + ex * s * (f['pinch'] if key != 'mouth' else 1), f['z'] + ez * s
        if key not in frame:
            frame[key] = spot(b, X, Z, *((.17 * s, .14 * s) if key[:3] == 'eye' else (.17 * s, .1 * s) if key == 'mouth' else (.13 * s, .05 * s)), near, (.42 if key == 'mouth' else .3) * s, turn=.3 if key == 'mouth' else .5)
            if key[:4] == 'brow': c = frame['eye' + key[-1]]; frame[key] = (A(X, min(frame[key][0][1], c[0][1] + .03), Z), c[1])
        c, Q = frame[key]; put(part, MB @ mat(c + Q @ A((x - ex) * s, 0, (z - ez) * s), Q @ rot(0, r, 0), s * (big if key != 'mouth' else 1)), fc)
    # ноги: стопа стоит на полу, колено по характеру
    L, G, T = LEGS[lk](); l1, l2 = LONG[lk][0] * ks, LONG[lk][1] * ks
    for d, (fx, fy, turn) in zip((-1, 1), feet):
        hx = cx + d * step * .8; h = b.ray((hx, cy, -1), (0, 0, 1)); hz = min(h[0][2], b.h * .3) if h else b.h * .12; Hp = B((hx, cy, hz + .06)); F = rot(0, 0, turn); foot = A(fx + shift[0] * (.6 if pose == 'sly' and d < 0 else 0), fy, .16 * ks); a = foot + A(0, 0, .1 * ks)
        D = a - Hp; far = math.sqrt(max(.01, ((l1 + l2) * .97) ** 2 - D[2] ** 2)); g = np.hypot(D[0], D[1])   # не дотянулась — стопа ближе
        if g > far: a[:2] = foot[:2] = Hp[:2] + D[:2] * far / g
        knee, end = reach(Hp, a, l1, l2, F @ A(0, -1, 0) + (A(-d * .7, 0, 0) if pose == 'coward' else A(d * .2, 0, 0))); fr = F @ A(0, -1, 0); m = (lambda t: t) if d > 0 else (lambda t: t.mirror())
        put(m(L), mat(Hp, aim(knee - Hp, fr), ks)); put(m(G), mat(knee, aim(a - knee, fr), ks)); put(m(T), mat(foot, F, ks))
    # руки
    U, E, H = ARMS[ak](); l1, l2 = LONG[ak][0] * ka, LONG[ak][1] * ka
    def surf(x, z): h = b.front(x, z); return h[0][1] if h else near
    for i, d in enumerate((-1, 1)):
        So = B(sh[i]); m = (lambda t: t) if d > 0 else (lambda t: t.mirror())
        if po: at_, pole, hd, fr = (A(*v) for v in po[4 + i]); wrist = So + at_ * ka * (1.0 if ak == 'brawn' else 1.1); wrist[2] = max(wrist[2], .2)
        elif pose == 'coward':   # кулаки у подбородка, локти прижаты
            z = max(b.h * .12, f['z'] - .7 * s); pole = A(d * .7, -.1, -1)
            if ak == 'brawn': x = d * max(.44 * ka, b.w * .42) + f['x'] * .5; z -= .22; wrist = B((x, min(surf(x * u, z + v) for u in (.3, .7, 1, 1.3) for v in (-.15, 0, .15)) - .22 * ka, z + .03 * d)); hd, fr = A(-d, -.08, .22), A(0, -1, .12)   # кулаки костяшками друг к другу под подбородком
            else: x = d * (.4 * s + .13 * ka) + f['x']; z = f['z'] - (.52 + .05 * d) * s; wrist = B((x, min(surf(f['x'] + d * u * s, z + v) for u in (.25, .4, .5) for v in (0, .2, .35)) - .1 * ka, z)); hd, fr = A(-d * .16, .05, 1), A(-d * .25, -1, 0)   # схватился за щёки
        elif d < 0:   # рука в бок
            z = max(.1, sh[i][2] - .42 * ka); h = b.ray((-b.w, sh[i][1] - .05, z), (1, 0, 0)); x = h[0][0] if h else -b.w * .3; wrist = B((min(x, sh[i][0] + .1) - .14 * ka, sh[i][1] - .16, z)); pole, hd, fr = A(-1, .35, .15), A(.55, -.5, -.6), A(-.75, -.6, .1)
        else:   # манит: предплечье вверх, ладонь к зрителю
            wrist = So + A(.36, -.4, .18) * ka; pole, hd, fr = A(.5, .1, -1), A(.12, -.35, .95), A(.15, 1, .3)
        el, wr = reach(So, wrist, l1, l2, pole); put(m(U), mat(So, aim(el - So, A(d * .3, -1, 0)), ka)); put(m(E), mat(el, aim(wr - el, fr), ka)); put(m(H), mat(wr, aim(hd, fr), ka))
    return new

if __name__ == '__main__':   # $P assemble.py выход.png папка_dec тело.mesh:паспорт.json|{...} ...
    import json; from sheet import stage, look
    out, tools = sys.argv[1:3]; sys.path.insert(0, tools); from dec import read
    bpy.ops.wm.read_factory_settings(use_empty=True); L = [a.split('=', 1) for a in sys.argv[3:]]; C = min(5, len(L)); rows = -(-len(L) // C); sc, cam = stage(min(1900, 460 * C), 520 * rows, 16)
    for i, (path, js) in enumerate(L):
        n = build(path, json.loads(js), read, at=((i % C) * 2.6, 0, -(i // C) * 3.1), yaw=0); print(os.path.basename(path), len(n))
    look(cam, ((C - 1) * 1.3, 0, 1.33 - (rows - 1) * 1.55), 8, 8, max(2.6 * C + .3, 3.05 * rows * (min(1900, 460 * C) / (520 * rows)))); sc.render.filepath = out; bpy.ops.render.render(write_still=True)
