"""Боец целиком от генератора: голова, тело, руки и ноги его, наши — лицо и движение. Перс = список частей с метками.
Локоть и колено гнутся по самой сетке: дальняя половина конечности поворачивается с плавным переходом."""
from assemble import *
def turn(P, c, R, w=1.0): Q = (P - c) @ R.T + c; w = np.asarray(w)[..., None] if np.ndim(w) else w; return P * (1 - w) + Q * w
def limb(P, side, leg, up, bend):
    """up — поворот всей конечности от плеча (бедра), bend — дальней половины от локтя (колена). Назад точки."""
    if leg: hi = P[P[:, 2] > np.percentile(P[:, 2], 85)]; a = hi.mean(0); b = A(P[:, 0].mean(), P[:, 1].mean(), P[:, 2].min())
    else:
        i = P[:, 0] * side; near = P[i < np.percentile(i, 12)]; a = near[near[:, 2] > np.median(near[:, 2])].mean(0); d = np.linalg.norm(P - a, axis=1); b = P[d > np.percentile(d, 93)].mean(0)
    u = b - a; t = (P - a) @ u / (u @ u); e = a + u * .5; w = np.clip((t - .38) / .24, 0, 1); w = w * w * (3 - 2 * w); return turn(turn(P, e, bend, w), a, up)
# Повадки: подъём, наклон корпуса, голова, руки (плечо, локоть), ноги (бедро, колено); правая сторона — зеркало со своими числами
def litter(P, F):
    """Мусор генератора под ногами: отдельные плоские куски у пола (кольца, пятна). Назад нужные грани."""
    k = np.unique(np.round(P, 4), axis=0, return_inverse=True)[1].ravel(); r = np.arange(k.max() + 1); E = k[F]
    while True:
        o = r.copy(); m = r[E].min(1)
        for c in range(3): np.minimum.at(r, E[:, c], m)
        r = r[r]
        if (r == o).all(): break
    g = r[E[:, 0]]; ok = np.ones(len(F), bool); H = np.ptp(P[:, 2])
    for c in np.unique(g):
        z = P[F[g == c].ravel(), 2]
        if np.ptp(z) < H * .035 and z.max() < P[:, 2].min() + H * .06: ok[g == c] = False
    return ok
STAND = dict(
    watch=((0, 0, 0), (0, 0, 0), (((0, -8, 0), (-20, 0, 0)), ((0, 8, 0), (-20, 0, 0))), (((0, 6, 0), (0, 0, 0)), ((0, -6, 0), (0, 0, 0)))),
    crouch=((26, 0, 8), (-22, 0, -8), (((-35, 0, 0), (-15, 0, 0)), ((-20, -35, 0), (-75, 0, 0))), (((-62, 26, 0), (88, 0, 0)), ((-50, -30, 0), (78, 0, 0)))),
    roar=((8, 0, 0), (0, 0, 0), (((-15, 38, 0), (-65, 0, 0)), ((-15, -38, 0), (-65, 0, 0))), (((-14, 14, 0), (20, 0, 0)), ((-14, -14, 0), (20, 0, 0)))),
    guard=((6, 0, -22), (0, 0, 14), (((-50, 0, 0), (-60, 0, 0)), ((-25, 0, 0), (-95, 0, 0))), (((-30, 14, 0), (40, 0, 0)), ((14, -12, 0), (22, 0, 0)))),
    cheer=((-4, 0, 6), (0, 6, 0), (((0, 12, 0), (-30, 0, 0)), ((0, -140, 0), (0, -15, 0))), (((0, 6, 0), (0, 0, 0)), ((-6, -12, 0), (12, 0, 0)))),
)
def whole(path, p, read, at=(0, 0, 0), yaw=0.0, mouth='calm'):
    b = Body(path, read); L = read(path).part; I = [np.asarray(L) == k for k in range(6)]; H, T = b.P[I[0]], b.P[I[1]]   # голова, тело, руки, ноги, прочее
    q = SIZE.get(p.get('size'), 1); po, head, arms, legs = STAND[p.get('pose', 'watch')]; hipz = np.concatenate([b.P[I[4]], b.P[I[5]]])[:, 2].max(); neck = A(0, H[:, 1].mean(), H[:, 2].min() + .04); hip = A(0, T[:, 1].mean(), hipz)
    ok = litter(b.P, b.all); b.all = b.all[ok]
    # лицо ищем на голове в исходной стойке, потом везём вместе с ней
    b.head = H; keep = b.F; f = find(b); s = f['s'] * p.get('face_size', 1.0); near = np.median([h[0][1] for d in (-1, 1) if (h := b.front(f['x'] + d * EYE * s, f['z']))] or [-b.d / 2]); col = dict(zip(SLOTS, p['colors'])); P, F = FACES[p['face']](); seat = {}
    P = {n: v for n, v in P.items() if not n.startswith('shut') and (not n.startswith('mouth_') or n == 'mouth_' + mouth)}; X0 = 0 if p.get('center', True) else f['x']
    for n in P:
        k = 'mouth' if n.startswith('mouth') else n; e = 'eye' + k[-1] if k[:-1] in ('pupil', 'lid', 'brow', 'eye') else k; ex, ez, _ = F[e]
        if e not in seat: seat[e] = spot(b, X0 + ex * s, f['z'] + ez * s, .12 * s, .08 * s, near, .35 * s, turn=.6)
    N = b.P.copy(); B1 = rot(*po); HR = rot(*head)
    for k, side in ((2, -1), (3, 1)):
        if I[k].any(): sd = np.sign(b.P[I[k]][:, 0].mean()) or side; N[I[k]] = limb(b.P[I[k]], sd, False, *(rot(*v) for v in arms[0 if sd < 0 else 1]))
    for k, side in ((4, -1), (5, 1)):
        if I[k].any(): sd = np.sign(b.P[I[k]][:, 0].mean()) or side; N[I[k]] = limb(b.P[I[k]], sd, True, *(rot(*v) for v in legs[0 if sd < 0 else 1]))
    N[I[0]] = turn(N[I[0]], neck, HR); up = ~(I[4] | I[5]); N[up] = turn(N[up], hip, B1); drop = -N[np.unique(b.all)][:, 2].min(); N[:, 2] += drop; b.P = N
    W = lambda M: Matrix.Translation(V3(at)) @ Matrix.Rotation(math.radians(yaw), 4, 'Z') @ Matrix.Scale(q, 4) @ M; out = [b.show(W(Matrix.Identity(4)))]; RH = B1 @ HR; go = lambda v: turn(turn(A(*v)[None], neck, HR), hip, B1)[0] + A(0, 0, drop)
    for n, part in P.items():
        k = 'mouth' if n.startswith('mouth') else n; x, z, r = F[k]; e = 'eye' + k[-1] if k[:-1] in ('pupil', 'lid', 'brow', 'eye') else k; c, Q = seat[e]; ex, ez, _ = F[e]; out.append(show(part, dict(col, **p.get('face_colors', {})), W(mat(go(c + Q @ A((x - ex) * s, 0, (z - ez) * s)), RH @ Q @ rot(0, r, 0), s))))
    return out
