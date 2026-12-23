"""Проверки клипа числами: скользят ли ступни, не проваливается ли, не ломаются ли суставы, нет ли рывков."""
import numpy as np

from glb import FPS, euler, qangle

# Пределы суставов относительно покоя, градусы: (x мин, x макс), (y), (z). Знаки для левой стороны, правая — зеркально.
LIMITS = {
    "Spine": ((-35, 55), (-45, 45), (-30, 30)),
    "Chest": ((-35, 50), (-45, 45), (-30, 30)),
    "Neck": ((-40, 40), (-45, 45), (-30, 30)),
    "Head": ((-45, 50), (-60, 60), (-35, 35)),
    "Jaw": ((-6, 40), (-10, 10), (-10, 10)),
    "Shoulder": ((-35, 35), (-35, 35), (-35, 48)),
    "Forearm": ((-150, 12), (-95, 95), (-75, 75)),
    "Hand": ((-75, 75), (-80, 80), (-60, 60)),
    "Shin": ((-17, 140), (-40, 40), (-30, 30)),
    "Foot": ((-55, 55), (-40, 40), (-35, 35)),
    "Toe": ((-60, 40), (-20, 20), (-25, 25)),
}
SLIDE = 0.05       # стадов файла за кадр
SINK = 0.05        # ниже пола
SPIN = 36.0        # градусов за кадр: больше — сустав перещёлкнуло
JERK = 36.0        # перелом скорости за один кадр, градусов за кадр
LIGHT = ("Brow", "Fingers", "Thumb", "Rope", "Hand")  # мелкое может двигаться вдвое резче
STRETCH = 0.55     # на столько стадов может вытянуться ребро сетки


def run(model, mo):
    m, me = model, model.mesh
    bad, num = [], {}
    rot, pos = m.fk(mo.q, mo.t)
    n = mo.frames
    F = lambda i: f"{i / FPS:.2f} с"

    # пол и ступни
    boots = np.nonzero(me.body & np.isin(me.main, [m.index[k] for k in ("Foot.L", "Foot.R", "Toe.L", "Toe.R")]))[0]
    coat = np.nonzero(me.body)[0][::4]
    skins = np.array([me.skin(rot[f], pos[f], boots) for f in range(n + 1)])
    low = np.array([me.skin(rot[f], pos[f], coat)[:, 1].min() for f in range(0, n + 1, 2)])
    deepest = min(skins[..., 1].min(), low.min())
    num["пол"] = f"{deepest:+.3f}"
    if deepest < -SINK:
        f = int(skins[..., 1].min(1).argmin()) if skins[..., 1].min() < low.min() else int(low.argmin()) * 2
        bad.append(f"уходит в пол на {-deepest:.2f} в {F(f)}")
    worst, where = 0.0, None
    for s in "LR":
        mine = np.isin(me.main[boots], [m.index[f"Foot.{s}"], m.index[f"Toe.{s}"]])
        v = skins[:, mine]
        marks = mo.contacts.get(s) if mo.contacts else None
        for f in range(n):
            if marks is not None and len(marks) > f + 1 and not (marks[f] and marks[f + 1]):
                continue
            on = (v[f, :, 1] < 0.05) & (v[f + 1, :, 1] < 0.05)
            if on.sum() < 6:
                continue
            d = v[f + 1, on] - v[f, on]
            slide = float(np.median(np.hypot(d[:, 0], d[:, 2] + mo.speed / FPS)))
            if marks is None and slide > 0.25:  # быстро и низко: это перенос ноги, а не опора
                continue
            if slide > worst:
                worst, where = slide, (s, f)
    num["ступни"] = f"{worst:.3f}/кадр"
    if worst > SLIDE:
        bad.append(f"ступня {where[0]} скользит {worst:.3f} стада за кадр в {F(where[1])}")

    # суставы: пределы шире, если сам автор заходит дальше
    own = [c for c in m.clips.values() if c is not mo]
    for i, name in enumerate(m.names):
        lim = LIMITS.get(name.split(".")[0])
        if not lim:
            continue
        side = -1 if name.endswith(".R") else 1
        e = euler(mo.q[:, i])
        for a in range(3):
            lo, hi = lim[a]
            if a and side < 0:
                lo, hi = -hi, -lo
            for c in own:
                x = euler(c.q[:, i])[:, a]
                lo, hi = min(lo, x.min() - 5), max(hi, x.max() + 5)
            over = np.maximum(lo - e[:, a], e[:, a] - hi)
            if over.max() > 0.5:
                f = int(over.argmax())
                bad.append(f"{name}: {'xyz'[a]} = {e[f, a]:.0f}° при пределе {lo:.0f}…{hi:.0f} в {F(f)}")

    # рывки
    ease = np.array([0.5 if name.startswith(LIGHT) else 1.0 for name in m.names])
    v = qangle(mo.q[:-1], mo.q[1:]) * ease
    f, b = np.unravel_index(v.argmax(), v.shape)
    num["поворот"] = f"{v.max():.0f}°/кадр"
    near_hit = mo.hit is not None and abs((f + 0.5) / FPS - mo.hit) < 0.15  # сам удар бывает резким
    if v.max() > (SPIN * 1.7 if near_hit else SPIN):
        bad.append(f"{m.names[b]} поворачивается на {v.max() / ease[b]:.0f}° за кадр в {F(f)}")
    step = _spin(mo.q) * ease[None, :, None]
    j = np.linalg.norm(np.diff(step, axis=0), axis=-1)
    if len(j):
        f, b = np.unravel_index(j.argmax(), j.shape)
        near_hit = mo.hit is not None and abs((f + 1) / FPS - mo.hit) < 0.15
        num["рывок"] = f"{j.max():.0f}°"
        if j.max() > JERK and not near_hit:
            bad.append(f"{m.names[b]} дёргается на {j.max() / ease[b]:.0f}° в {F(f + 1)}")

    # швы
    for label, a, z in ([("шов", 0, n)] if mo.loop else []) + ([("шов повтора", round(mo.part[0] * FPS), round(mo.part[1] * FPS))] if mo.part else []):
        gap = np.linalg.norm(pos[a] - pos[z], axis=1).max()
        after = step[a] if a < n else step[0]
        before = step[z - 1]
        kick = np.linalg.norm(after - before, axis=1).max()
        num[label] = f"{gap:.3f}/{kick:.1f}°"
        if gap > 0.02:
            bad.append(f"{label}: место костей расходится на {gap:.3f}")
        if kick > max(6.0, j.max() * 1.1 if len(j) else 6):
            bad.append(f"{label}: скорость ломается на {kick:.0f}° за кадр")

    # растяжение сетки
    tri = me.tri[~me.ink]
    edges = np.unique(np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), 1), axis=0)
    rest = np.linalg.norm(me.v[edges[:, 0]] - me.v[edges[:, 1]], axis=1)
    top, spot = 0.0, None
    for f in range(0, n + 1, max(1, n // 24)):
        p = me.skin(rot[f], pos[f])
        d = np.linalg.norm(p[edges[:, 0]] - p[edges[:, 1]], axis=1) - rest
        if d.max() > top:
            top, spot = float(d.max()), (f, edges[int(d.argmax())])
    num["сетка"] = f"+{top:.2f}"
    limit = max(STRETCH, author_stretch(m, edges, rest) * 1.15)
    if top > limit:
        names = sorted({m.names[me.main[k]] for k in spot[1]})
        bad.append(f"сетка вытянулась на {top:.2f} у {' / '.join(names)} в {F(spot[0])}")

    for k, miss in mo.notes.items():
        if isinstance(miss, float) and miss > 0.06:
            bad.append(f"{k} не дотягивается до цели на {miss:.2f} стада")
    if mo.hit is not None and not 0 < mo.hit < mo.seconds:
        bad.append("момент удара вне клипа")
    return num, bad


def _spin(q):
    """Поворот за кадр вектором, градусы."""
    from glb import qinv, qmul
    d = qmul(q[1:], qinv(q[:-1]))
    d = d * np.where(d[..., 3:] < 0, -1, 1)
    return np.degrees(2 * d[..., :3])


_author = {}


def author_stretch(m, edges, rest):
    """Насколько тянет сетку сам автор: хуже него быть не должно."""
    if m.path not in _author:
        top = 0.0
        for c in m.clips.values():
            rot, pos = m.fk(c.q, c.t)
            for f in range(0, c.frames + 1, max(1, c.frames // 12)):
                p = m.mesh.skin(rot[f], pos[f])
                top = max(top, float((np.linalg.norm(p[edges[:, 0]] - p[edges[:, 1]], axis=1) - rest).max()))
        _author[m.path] = top
    return _author[m.path]
