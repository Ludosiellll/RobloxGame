#!/usr/bin/env python3
"""Набор аниматора для моржа: клип — это функция с позами по времени.

    from kit import clip

    @clip("nod", seconds=2.0, base="idle")
    def nod(c):
        c.pose(0.0, {})
        c.pose(0.5, {"Look": (24, 0, 0), "Back": (8, 0, 0)}, hold=0.2)
        c.pose(1.4, {}, ease="over")

Файлы клипов лежат в tools/walrus/clips/*.py. Посмотреть и проверить:
    python -I kit.py list
    python -I kit.py check  [имя ...]
    python -I kit.py sheet  имя [--az -25 60] [--at 0 0.4 0.8] [--beauty]
    python -I kit.py movie  имя [--az -25 60] [--fps 15] [--gif]

Подробности и все помощники — в README.md рядом.
"""
import argparse
import glob
import importlib.util
import os
import sys

import numpy as np

sys.dont_write_bytecode = True  # без __pycache__ в репозитории
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.modules.setdefault("kit", sys.modules[__name__])  # клипы делают from kit import … и попадают сюда же

from glb import (FPS, HERE, LOCAL, Model, Motion, euler, matq, nlerp, qangle, qaxis, qbetween, qeuler, qinv, qmat, qmul, qnorm,  # noqa: E402
                 qrot)
import stage as st  # noqa: E402
from stage import SCALE, Set, View  # noqa: E402

OUT = os.path.join(LOCAL, "shots")
SIDES = {"L": 1.0, "R": -1.0}


def G(*v):
    """Стады игры → стады файла: G(4) или G(x, y, z)."""
    return v[0] / SCALE if len(v) == 1 else tuple(a / SCALE for a in v)


# ------------------------------------------------------------------ переходы

def _over(k):
    c = 1.9
    return 1 + (c + 1) * (k - 1) ** 3 + c * (k - 1) ** 2


EASE = {
    "lin": lambda k: k,
    "in": lambda k: k ** 3,                                   # разгон: падение, удар
    "out": lambda k: 1 - (1 - k) ** 3,                        # быстро пришёл и мягко сел
    "inout": lambda k: np.where(k < 0.5, 4 * k ** 3, 1 - (2 - 2 * k) ** 3 / 2),
    "snap": lambda k: np.where(k < 1, k ** 5, 1),             # почти стоит и в конце срывается
    "over": _over,                                            # перелетел и вернулся
    "spring": lambda k: 1 - np.exp(-5.5 * k) * np.cos(11 * k) * (1 - k ** 4),  # качнулся два раза
    "step": lambda k: np.where(k < 1, 0.0, 1.0),
}


def curve(keys, at, loop=None):
    """keys: [(время, значение, переход к этому ключу)]. auto — гладко через ключи, в крайних точках без перелёта."""
    keys = sorted(keys, key=lambda k: k[0])
    if loop and keys[-1][0] < loop - 1e-6:
        keys = keys + [(keys[0][0] + loop, keys[0][1], keys[0][2])]
    T = np.array([k[0] for k in keys])
    V = np.array([np.atleast_1d(np.asarray(k[1], float)) for k in keys])
    at = np.asarray(at, float)
    if loop:
        at = T[0] + np.mod(at - T[0], loop)
    n = len(T)
    if n == 1:
        return np.repeat(V, len(at), 0)
    h = np.maximum(np.diff(T), 1e-6)
    d = np.diff(V, axis=0) / h[:, None]
    auto = np.array([k[2] == "auto" for k in keys])
    m = np.zeros_like(V)

    def slope(a, b, ha, hb):
        # среднее гармоническое: монотонно и без перелёта
        w1, w2 = 2 * hb + ha, hb + 2 * ha
        with np.errstate(divide="ignore", invalid="ignore"):
            s = (w1 + w2) / (w1 / a + w2 / b)
        return np.where(a * b > 0, s, 0.0)
    for i in range(1, n - 1):
        if auto[i] and auto[i + 1]:
            m[i] = slope(d[i - 1], d[i], h[i - 1], h[i])
    if loop and auto[-1] and auto[1] and np.allclose(V[0], V[-1]) and abs(T[-1] - T[0] - loop) < 1e-6:
        m[0] = m[-1] = slope(d[-1], d[0], h[-1], h[0])
    i = np.clip(np.searchsorted(T, at + 1e-9, "right") - 1, 0, n - 2)
    k = np.clip((at - T[i]) / h[i], 0, 1)[:, None]
    H = h[i][:, None]
    out = (2 * k ** 3 - 3 * k ** 2 + 1) * V[i] + (k ** 3 - 2 * k ** 2 + k) * H * m[i] \
        + (3 * k ** 2 - 2 * k ** 3) * V[i + 1] + (k ** 3 - k ** 2) * H * m[i + 1]
    for name, f in EASE.items():
        pick = np.array([keys[j + 1][2] == name for j in i])
        if pick.any():
            e = f(k[pick])
            out[pick] = V[i][pick] * (1 - e) + V[i + 1][pick] * e
    return out


# ------------------------------------------------------------------ имена костей

# Короткие имена: одно значение на несколько костей с долями.
GROUPS = {
    "Back": [("Spine", 0.5), ("Chest", 0.5)],
    "Look": [("Neck", 0.4), ("Head", 0.6)],
}
CHAINS = {
    # колебаний в секунду, затухание, тяга вниз, предел в градусах, доля встречного ветра
    "coat": dict(bones=[(f"Coat{p}1.{s}", f"Coat{p}2.{s}") for p in ("Front", "Side", "Back") for s in "LR"], freq=2.0, damp=0.34, fall=0.5, limit=42, air=0.35),
    "rope": dict(bones=[("RopeA1", "RopeA2", "RopeA3"), ("RopeB1", "RopeB2", "RopeB3")], freq=2.5, damp=0.2, fall=0.75, limit=60, air=0.25),
    "moustache": dict(bones=[("Moustache.L",), ("Moustache.R",)], freq=4.2, damp=0.24, fall=0.08, limit=14, air=0.3),
    "collar": dict(bones=[("Collar.L",), ("Collar.R",)], freq=4.6, damp=0.3, fall=0.05, limit=12, air=0.3),
}
SOFT = {"Belly": dict(freq=2.3, damp=0.2, limit=0.16), "BellyLow": dict(freq=2.0, damp=0.2, limit=0.12), "Throat": dict(freq=3.2, damp=0.25, limit=0.06)}
LIMBS = {
    "leg": (("Thigh", "Shin", "Foot"), np.array([0.0, 0, 1])),   # колено вперёд
    "arm": (("UpperArm", "Forearm", "Hand"), np.array([0.0, 0, -1])),  # локоть назад
}


def mirror(value, kind="r"):
    """Левое → правое: сдвиг меняет x, поворот меняет y и z."""
    x, y, z = value
    return (x, -y, -z) if kind == "r" else (-x, y, z)


def spread(pose, model):
    """{"UpperArm.*": …, "Back": …, "Hips:t": …} → {(кость, "r"|"t"): (x, y, z)}. Для .* значение даётся для левой стороны."""
    out = {}

    def put(name, kind, v):
        if name not in model.index:
            raise KeyError(f"Нет кости «{name}»")
        v = np.asarray(v, float)
        if v.shape != (3,):
            raise ValueError(f"{name}: нужны три числа (x, y, z), дано {v}")
        out[(name, kind)] = out.get((name, kind), 0) + v
    for key, v in pose.items():
        name, _, kind = key.partition(":")
        kind = kind or "r"
        if name.startswith("Fist"):  # кулак: одно число — сгиб пальцев в градусах
            for s in "LR" if name.endswith("*") else name[-1]:
                k = float(v) * SIDES[s]
                put(f"Fingers1.{s}", "r", (0, 0, -k))
                put(f"Fingers2.{s}", "r", (0, 0, -k))
                put(f"Thumb.{s}", "r", (0, 0, -0.4 * k))
            continue
        for bone, share in GROUPS.get(name, [(name, 1.0)]):
            v2 = np.asarray(v, float) * share
            if bone.endswith(".*"):
                put(bone[:-1] + "L", kind, v2)
                put(bone[:-1] + "R", kind, mirror(v2, kind))
            else:
                put(bone, kind, v2)
    return out


def flip(pose):
    """Та же поза с другой стороны: L ↔ R."""
    out = {}
    for key, v in pose.items():
        name, _, kind = key.partition(":")
        if name.startswith("Fist"):
            out[name[:-1] + {"L": "R", "R": "L"}.get(name[-1], name[-1])] = v
            continue
        if name.endswith(".*"):
            out[key] = v
            continue
        other = name[:-1] + {"L": "R", "R": "L"}[name[-1]] if name[-2:] in (".L", ".R") else name
        out[other + (":" + kind if kind else "")] = mirror(v, kind or "r")
    return out


# ------------------------------------------------------------------ клип

class Layer:
    """Слой ключей. Слои складываются поверх основы, поворот задан в осях родителя (x — наклон вперёд, y — влево, z — вправо набок)."""

    def __init__(self, clip):
        self.c, self.poses, self.keys, self.delays = clip, [], {}, {}
        self.weight = [(0.0, 1.0, "auto")]

    def pose(self, t, pose, hold=0.0, ease="auto", eases=None):
        """Полная поза слоя: всё, что в ней не названо, возвращается к нулю. hold — сколько секунд замереть."""
        self.poses.append((t, spread(pose, self.c.model), ease, spread_names(eases, self.c.model)))
        if hold:
            self.poses.append((t + hold, spread(pose, self.c.model), "auto", {}))
        return self

    def key(self, t, pose, hold=0.0, ease="auto"):
        """Ключи только названным костям, остальных не трогает."""
        for ch, v in spread(pose, self.c.model).items():
            self.keys.setdefault(ch, []).append((t, v, ease))
            if hold:
                self.keys[ch].append((t + hold, v, "auto"))
        return self

    def delay(self, seconds, *names):
        """Кости приходят к своим ключам позже (или раньше, если меньше нуля): кисть за рукой, голова за грудью."""
        for n in names:
            for b in spread_names({n: 0}, self.c.model):
                self.delays[b] = seconds
        return self

    def fade(self, *keys):
        """Сила слоя по времени: fade((0, 0), (0.3, 1), (2, 0))."""
        self.weight = [(t, v, "auto") for t, v in keys]
        return self

    def build(self, q, t, times, loop):
        every = {ch for _, p, _, _ in self.poses for ch in p}
        tracks = {ch: list(ks) for ch, ks in self.keys.items()}
        for at, p, ease, eases in self.poses:
            for ch in every:
                tracks.setdefault(ch, []).append((at, p.get(ch, np.zeros(3)), eases.get(ch[0], ease)))
        w = curve(self.weight, times)[:, 0]
        for (bone, kind), ks in tracks.items():
            b = self.c.model.index[bone]
            v = curve(ks, times - self.delays.get(bone, 0), loop) * w[:, None]
            if kind == "t":
                t[:, b] += v
            else:
                q[:, b] = qmul(qeuler(v), q[:, b])


def spread_names(d, model):
    out = {}
    for key, v in (d or {}).items():
        if key.startswith("Fist"):
            for s in "LR" if key.endswith("*") else key[-1]:
                out.update({f"{n}.{s}": v for n in ("Fingers1", "Fingers2", "Thumb")})
            continue
        for bone, _ in GROUPS.get(key, [(key, 1)]):
            for b in ([bone[:-1] + "L", bone[:-1] + "R"] if bone.endswith(".*") else [bone]):
                if b not in model.index:
                    raise KeyError(f"Нет кости «{b}»")
                out[b] = v
    return out


class Clip:
    def __init__(self, book, name, seconds, loop=False, base="idle", weight=1.0, speed=0.0, hit=None, hold=None, part=None, phases=None, lock=True):
        self.book, self.model, self.name = book, book.model, name
        self.frames = max(1, int(round(seconds * FPS)))
        self.seconds, self.loop, self.speed = self.frames / FPS, loop, speed
        self.hit, self.hold, self.part, self.phases = hit, hold, part, phases or []
        self.times = np.arange(self.frames + 1) / FPS
        self.main = Layer(self)
        self.layers = [self.main]
        self.waves, self.feet, self.hands, self.posts = [], {"L": [], "R": []}, {"L": [], "R": []}, []
        self.free, self.contact = {"L": [], "R": []}, {}
        self.lock = lock
        self.soft = dict(strength=1.0)
        self.set, self.cam, self.offset = Set(), {}, (0, 0, 0)
        self.notes = {}
        self.source(base, weight)

    # -- основа

    def source(self, base, weight=1.0, start=0.0, rate=None, warp=None, groups=None):
        """Клип, поверх которого лежат ключи. weight — сколько от него взять, groups — своя доля отдельным костям.
        rate — скорость; без неё цикл сам подгоняется под целое число повторов. warp — [(время клипа, время основы), …]."""
        self._base = (base, weight, start, rate, warp, groups or {})
        return self

    def _source(self):
        m = self.model
        base, weight, start, rate, warp, groups = self._base
        n = self.frames + 1
        if base is None:
            return np.tile([0.0, 0, 0, 1], (n, len(m.names), 1)), np.zeros((n, len(m.names), 3))
        src = self.book.motion(base)
        if warp:
            at = np.interp(self.times, [a for a, _ in warp], [b for _, b in warp])
        else:
            if rate is None:
                rate = 1.0
                if src.loop and (self.loop or self.part):
                    span = self.seconds if self.loop else self.part[1] - self.part[0]
                    rate = max(1, round(span / src.seconds)) * src.seconds / span
                    if rate > 1.6:  # короткий цикл поверх длинного дыхания: берём неподвижную основу
                        rate = 0.0
            at = start + self.times * rate
        self._at = at
        q, t = src.at(at)
        w = np.full(len(m.names), float(weight))
        for key, v in groups.items():
            for b in spread_names({key: v}, m):
                w[m.index[b]] = v
        if (w != 1).any():
            q = nlerp(np.broadcast_to([0.0, 0, 0, 1], q.shape), q, np.broadcast_to(w, q.shape[:2]))
            t = t * w[None, :, None]
        return q, t

    # -- позы

    def pose(self, *a, **k):
        self.main.pose(*a, **k)
        return self

    def key(self, *a, **k):
        self.main.key(*a, **k)
        return self

    def delay(self, *a):
        self.main.delay(*a)
        return self

    def layer(self):
        """Отдельный слой со своими ключами: дрожь, взгляд, дыхание отдельно от главного действия."""
        self.layers.append(Layer(self))
        return self.layers[-1]

    def wave(self, pose, period, phase=0.0, t0=None, t1=None, fade=0.25):
        """Качание по синусу: pose — размах, phase — доля периода. В цикле период сам подгоняется под целое число раз."""
        span = self.seconds if self.loop else None
        if self.part and not self.loop:
            span = self.part[1] - self.part[0]
        if span:
            period = span / max(1, round(span / period))
        self.waves.append((spread(pose, self.model), period, phase, t0, t1, fade))
        return self

    # -- опоры

    def foot(self, side, t, move=(0, 0, 0), yaw=0.0, pitch=0.0, ease="auto"):
        """Куда поставить ступню относительно основы (стады файла). pitch > 0 — пятка вверх, < 0 — носок вверх."""
        for s in "LR" if side == "*" else side:
            v = move if s == "L" or side != "*" else mirror(move, "t")
            self.feet[s].append((t, np.array([*v, yaw if s == "L" or side != "*" else -yaw, pitch], float), ease))
        return self

    def step(self, side, t0, t1, move, lift=0.35, yaw=0.0):
        """Переставить ногу дугой: от прежнего места к move за t0…t1."""
        last = max(self.feet[side], key=lambda k: k[0], default=(0, np.zeros(5)))[1]
        end = np.array([*move, yaw, 0.0], float)
        mid = (last + end) / 2
        mid[1] = max(last[1], end[1]) + lift
        self.feet[side] += [(t0, last, "auto"), (t0 + (t1 - t0) * 0.45, mid, "out"), (t1, end, "in")]
        self.free[side].append((t0, t1, 0.0))
        return self

    def loose(self, side, t0, t1, fade=0.12):
        """Нога не держится за пол: работает так, как согнута ключами (прыжок, сидит, плывёт)."""
        for s in "LR" if side == "*" else side:
            self.free[s].append((t0, t1, fade))
        return self

    def hand(self, side, t, to, space="world", rot=None, weight=1.0, ease="auto", palm=True, pole=None):
        """Ладонь в точку to. space — кость, к которой точка привязана ("Belly", "Head", "Hand.L"), тогда to — сдвиг
        от неё в осях файла в покое. rot — поворот кисти в мире (x, y, z). palm=False — вести запястье, а не ладонь."""
        for s in "LR" if side == "*" else side:
            v = np.array(to if s == "L" or side != "*" else mirror(to, "t"), float)
            r = None if rot is None else np.array(rot if s == "L" or side != "*" else mirror(rot), float)
            self.hands[s].append(dict(t=t, to=v, space=space, rot=r, weight=weight, ease=ease, palm=palm, pole=pole))
        return self

    def secondary(self, strength=1.0, **chains):
        """Мягкие хвосты: куртка, канат, усы, воротник, живот. strength — общая сила, 0 — выключить.
        Отдельно: coat=dict(freq=1.4, fall=0.2), rope=None — не трогать, wind=(x, y, z) — ветер, стадов/с."""
        self.soft = dict(strength=strength, **chains)
        return self

    def post(self, fn):
        """Своя правка готовых кадров: fn(q, t, times) → меняет массивы на месте. Зовётся до мягких хвостов."""
        self.posts.append(fn)
        return self

    # -- для картинок

    def scene(self, stage=None, offset=(0, 0, 0), **cam):
        """Обстановка и камера для листов: Set, сдвиг моржа и dist, h, look, fov (стады игры)."""
        self.set, self.offset, self.cam = stage or self.set, offset, cam
        return self

    # -- сборка

    def build(self):
        m, T = self.model, self.times
        q, t = self._source()
        q, t = q.copy(), t.copy()
        ground = m.fk(q, t)  # где ступни у основы: это и есть пол
        loop = self.seconds if self.loop else None
        for layer in self.layers:
            layer.build(q, t, T, loop)
        for pose, period, phase, t0, t1, fade in self.waves:
            s = np.sin(2 * np.pi * (T / period - phase))
            if t0 is not None:
                s = s * np.clip((T - t0) / fade, 0, 1)
            if t1 is not None:
                s = s * np.clip((t1 - T) / fade, 0, 1)
            for (bone, kind), v in pose.items():
                b = m.index[bone]
                if kind == "t":
                    t[:, b] += s[:, None] * v
                else:
                    q[:, b] = qmul(qeuler(s[:, None] * v), q[:, b])
        for fn in self.posts:
            fn(q, t, T)
        if self.lock:
            for s in "LR":
                self._foot(s, q, t, ground, loop)
        for s in "LR":
            if self.hands[s]:
                self._hand(s, q, t, loop)
        if self.soft.get("strength", 1) > 0:
            Soft(self).run(q, t)
        q = qnorm(q)
        for f in range(1, len(q)):  # знак кватерниона без скачков
            q[f] *= np.where(np.sum(q[f] * q[f - 1], -1, keepdims=True) < 0, -1, 1)
        if self.loop:
            q, t = close(q, t)
        if self.part:
            close_part(self.model, q, t, *(int(round(x * FPS)) for x in self.part))
        out = Motion(self.name, q, t, self.loop, self.speed, self.hit, self.phases, self.hold, self.part)
        out.contacts = self._contacts()
        out.notes = self.notes
        out.scene = (self.set, self.offset, self.cam)
        return out

    def _contacts(self):
        if not self.lock:
            return {"L": np.zeros(self.frames + 1), "R": np.zeros(self.frames + 1)}
        src = self.book.motion(self._base[0]) if self._base[0] else None
        out = {}
        for s in "LR":
            on = np.ones(self.frames + 1)
            if src is not None and src.speed > 0:  # поверх шага: касания те же, что у основы
                if s not in src.contacts:
                    return {}
                f = np.round((self._at % src.seconds if src.loop else self._at) * FPS).astype(int)
                on = np.asarray(src.contacts[s], float)[np.clip(f, 0, src.frames)]
            for t0, t1, _ in self.free[s]:
                on[(self.times > t0 + 1e-6) & (self.times < t1 - 1e-6)] = 0
            for a, b in zip(sorted(self.feet[s], key=lambda k: k[0]), sorted(self.feet[s], key=lambda k: k[0])[1:]):
                if not np.allclose(a[1], b[1]):
                    on[(self.times > a[0] + 1e-6) & (self.times < b[0] - 1e-6)] = 0
            out[s] = on
        return out

    def _foot(self, s, q, t, ground, loop):
        m, T = self.model, self.times
        foot, toe = m.index[f"Foot.{s}"], m.index[f"Toe.{s}"]
        keys = curve(self.feet[s], T, loop) if self.feet[s] else np.zeros((len(T), 5))
        w = np.ones(len(T))
        for t0, t1, fade in self.free[s]:
            if fade > 0:
                inside = np.clip((T - t0) / fade + 1, 0, 1) * np.clip((t1 - T) / fade + 1, 0, 1)
                w = np.minimum(w, 1 - inside * inside * (3 - 2 * inside))
        if w.max() <= 0:
            return
        grot, gpos = ground[0][:, foot], ground[1][:, foot]
        yaw = qaxis([0, 1, 0], np.radians(keys[:, 3]))
        pitch = keys[:, 4]
        # перекат: пятка поднимается вокруг носка, носок — вокруг пятки
        ball = np.where(pitch[:, None] > 0, m.restw[toe] * [1, 0, 1], m.restw[foot] * [1, 0, 1] + [0, 0, -0.55]) - m.restw[foot]
        tilt = qaxis([1, 0, 0], np.radians(pitch))
        side = qrot(grot * [0, 1, 0, 1] / np.linalg.norm(grot * [0, 1, 0, 1], axis=-1, keepdims=True), [1.0, 0, 0])
        tilt = qaxis(side, np.radians(pitch))
        arm = qrot(grot, ball)
        spot = gpos + keys[:, :3] + qrot(yaw, arm - qrot(tilt, arm))
        turn = qmul(yaw, qmul(tilt, grot))
        limb(m, q, t, "leg", s, spot, w, None, self.notes)
        rot, _ = m.fk(q, t)
        shin = m.parent[foot]
        q[:, foot] = nlerp(q[:, foot], qmul(qinv(rot[:, shin]), turn), w)
        up = np.maximum(pitch, 0)
        q[:, toe] = qmul(q[:, toe], qaxis([1, 0, 0], np.radians(-up) * w))

    def _hand(self, s, q, t, loop):
        m, T = self.model, self.times
        hand, chest = m.index[f"Hand.{s}"], m.index["Chest"]
        keys = sorted(self.hands[s], key=lambda k: k["t"])
        w = np.clip(curve([(k["t"], [k["weight"]], k["ease"]) for k in keys], T, loop)[:, 0], 0, 1)
        palm = m.rest[m.index[f"Fingers1.{s}"]] * 0.75
        for _ in range(3 if any(k["palm"] for k in keys) else 1):
            rot, pos = m.fk(q, t)

            def world(k):
                if k["space"] == "world":
                    return np.broadcast_to(k["to"], (len(T), 3))
                b = m.index[k["space"]]
                return pos[:, b] + qrot(rot[:, b], np.broadcast_to(k["to"], (len(T), 3)))
            # точка между ключами: смесь двух целей, каждая в своих осях
            spot = np.stack([world(k) for k in keys])
            share = curve([(k["t"], np.eye(len(keys))[i], k["ease"]) for i, k in enumerate(keys)], T, loop)
            goal = np.einsum("fk,kfj->fj", share, spot)
            if keys[0]["rot"] is not None:
                turns = curve([(k["t"], k["rot"] if k["rot"] is not None else keys[0]["rot"], k["ease"]) for k in keys], T, loop)
                hrot = qeuler(turns)
            else:
                hrot = None
            now = hrot if hrot is not None else rot[:, hand]
            if any(k["palm"] for k in keys):
                goal = goal - qrot(now, np.broadcast_to(palm, (len(T), 3)))
            pole = next((k["pole"] for k in keys if k["pole"] is not None), None)
            if pole is None:
                pole = np.array([0.55 * SIDES[s], -0.35, -0.75])
            limb(m, q, t, "arm", s, goal, w, qrot(rot[:, chest], np.asarray(pole, float)), self.notes)
            if hrot is not None:
                rot, _ = m.fk(q, t)
                q[:, hand] = nlerp(q[:, hand], qmul(qinv(rot[:, m.parent[hand]]), hrot), w)


def limb(m, q, t, kind, s, goal, w, pole, notes):
    """Две кости к точке. Ничего не меняет, если конечность уже там: сохраняет разворот бедра и плеча из позы."""
    (na, nb, nc), pr = LIMBS[kind]
    a, b, c = (m.index[f"{n}.{s}"] for n in (na, nb, nc))
    rot, pos = m.fk(q, t)
    v1, v2 = m.rest[b] + t[:, b], m.rest[c] + t[:, c]
    L1, L2 = np.linalg.norm(v1, axis=-1), np.linalg.norm(v2, axis=-1)
    if pole is None:
        pole = qrot(rot[:, m.parent[a]], pr) + 0.6 * qrot(rot[:, c], pr)
    unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

    def frame(d, n):
        n = unit(n - np.sum(n * d, -1, keepdims=True) * d)
        return np.stack([n, d, np.cross(n, d)], -1)
    d1r, d2r = unit(v1), unit(v2)
    nr = np.cross(np.broadcast_to(pr, v1.shape), unit(v1 + v2))
    F1r, F2r = frame(d1r, nr), frame(d2r, nr)

    def solve(target):
        D = target - pos[:, a]
        dist = np.linalg.norm(D, axis=-1)
        full = L1 + L2
        soft = 0.01 * full
        edge = full * 0.9995 - soft
        d = np.where(dist > edge, edge + soft * (1 - np.exp(-np.maximum(dist - edge, 0) / soft)), dist)
        d = np.maximum(d, np.abs(L1 - L2) + 0.02)
        u = unit(D)
        p = unit(pole - np.sum(pole * u, -1, keepdims=True) * u)
        ca = np.clip((L1 ** 2 + d ** 2 - L2 ** 2) / (2 * L1 * d), -1, 1)
        knee = u * (L1 * ca)[:, None] + p * (L1 * np.sqrt(1 - ca ** 2))[:, None]
        d1, d2 = unit(knee), unit(u * d[:, None] - knee)
        n = np.cross(p, u)
        return matq(frame(d1, n) @ np.swapaxes(F1r, -1, -2)), matq(frame(d2, n) @ np.swapaxes(F2r, -1, -2)), dist - d
    A0, B0, _ = solve(pos[:, c])
    A1, B1, short = solve(goal)
    RA = qmul(A1, qmul(qinv(A0), rot[:, a]))
    RB = qmul(B1, qmul(qinv(B0), rot[:, b]))
    miss = float((short * (w > 0.5)).max())
    key = f"{na}.{s}"
    notes[key] = miss
    q[:, a] = nlerp(q[:, a], qmul(qinv(rot[:, m.parent[a]]), RA), w)
    q[:, b] = nlerp(q[:, b], qmul(qinv(RA), RB), w)


class Soft:
    """Запаздывание хвостов: каждый конец цепочки — грузик на пружине, который тянется за своим местом."""

    def __init__(self, clip):
        self.c, self.m = clip, clip.model
        me = self.m.mesh
        self.tips = {}
        for chain in CHAINS.values():
            for bones in chain["bones"]:
                for i, n in enumerate(bones):
                    b = self.m.index[n]
                    if i + 1 < len(bones):
                        self.tips[b] = self.m.rest[self.m.index[bones[i + 1]]]
                    else:
                        own = me.v[(me.main == b) & me.body]
                        self.tips[b] = (own.mean(0) - self.m.restw[b]) * 1.7 if len(own) else self.m.rest[b]

    def spring(self, goal, freq, damp, air, wind, dt=1 / FPS, sub=4):
        """Путь грузика за целью. В цикле прокручивается трижды, чтобы шов сошёлся."""
        loop = self.c.loop
        w = 2 * np.pi * freq
        n = len(goal)
        order = list(range(n - 1)) * 3 + [n - 1] if loop else [0] * 30 + list(range(n))
        x, v = goal[order[0]].copy(), np.zeros(3)
        out = np.empty_like(goal)
        h = dt / sub
        prev = goal[order[0]]
        for i in order:
            g = goal[i]
            gv = np.zeros(3) if loop and i == 0 and prev is goal[0] else (g - prev) / dt
            for k in range(sub):
                at = prev + (g - prev) * ((k + 1) / sub)
                drag = (1 - air) * (v - gv) + air * (v - wind)
                v = v + (w * w * (at - x) - 2 * damp * w * drag) * h
                x = x + v * h
            out[i] = x
            prev = g
        if loop:
            out[0] = out[-1]
        return out

    def run(self, q, t):
        o = self.c.soft
        power = o.get("strength", 1.0)
        wind = np.array(o.get("wind", (0, 0, -self.c.speed)), float)
        m = self.m
        rot, pos = m.fk(q, t)
        for name, base in SOFT.items():
            p = o.get("belly", {}) if name != "Throat" else o.get("throat", {})
            if p is None:
                continue
            p = {**base, **p}
            b, up = m.index[name], m.parent[m.index[name]]
            goal = pos[:, b]
            lag = (self.spring(goal, p["freq"], p["damp"], 0.0, wind) - goal) * power
            size = np.linalg.norm(lag, axis=1, keepdims=True)
            lag = lag * p["limit"] * np.tanh(size / p["limit"]) / np.maximum(size, 1e-9)
            t[:, b] += qrot(qinv(rot[:, up]), lag)
            rot, pos = m.fk(q, t)
        for name, base in CHAINS.items():
            p = o.get(name, {})
            if p is None:
                continue
            p = {**base, **p}
            for bones in base["bones"]:
                for n in bones:
                    b = m.index[n]
                    tip = self.tips[b]
                    size = np.linalg.norm(tip)
                    rigid = qrot(rot[:, b], np.broadcast_to(tip, pos[:, b].shape))
                    aim = rigid * (1 - p["fall"]) + tip * p["fall"]
                    aim = aim / np.maximum(np.linalg.norm(aim, axis=1, keepdims=True), 1e-6) * size
                    x = self.spring(pos[:, b] + aim, p["freq"], p["damp"], p["air"], wind) - pos[:, b]
                    if name == "coat":
                        x = self.legs(b, pos[:, b], x, pos, n[-1])
                        x[1:-1] = (x[:-2] + 2 * x[1:-1] + x[2:]) / 4  # касание штанины без щелчка
                    turn = qbetween(rigid, x)
                    angle = 2 * np.arctan2(np.linalg.norm(turn[:, :3], axis=1), turn[:, 3])
                    lim = np.radians(p["limit"])
                    want = lim * np.tanh(angle * power / lim)
                    axis = turn[:, :3] / np.maximum(np.linalg.norm(turn[:, :3], axis=1, keepdims=True), 1e-9)
                    turn = np.concatenate([axis * np.sin(want / 2)[:, None], np.cos(want / 2)[:, None]], 1)
                    up = m.parent[b]
                    q[:, b] = qmul(qmul(qinv(rot[:, up]), qmul(turn, rot[:, up])), q[:, b])
                    rot, pos = m.fk(q, t)

    def legs(self, bone, root, x, pos, side):
        """Пола куртки не проходит сквозь штанину: конец не подходит к ноге ближе, чем в покое."""
        m = self.m

        def away(tip, p0, p1):
            d = p1 - p0
            k = np.clip(np.sum((tip - p0) * d, -1) / np.sum(d * d, -1), 0, 1)[..., None]
            return tip - (p0 + d * k)
        for a, b in (("Thigh", "Shin"), ("Shin", "Foot")):
            a, b = m.index[f"{a}.{side}"], m.index[f"{b}.{side}"]
            r = min(1.0, np.linalg.norm(away(m.restw[bone] + self.tips[bone], m.restw[a], m.restw[b])) * 0.95)
            off = away(root + x, pos[:, a], pos[:, b])
            size = np.linalg.norm(off, axis=1, keepdims=True)
            x = x + off / np.maximum(size, 1e-6) * np.maximum(r - size, 0)
        return x


def close(q, t, span=8):
    """Убирает остаток шва: разница первого и последнего кадра размазана по концу цикла."""
    n = len(q) - 1
    span = min(span, n)
    dq = qmul(q[0], qinv(q[-1]))
    dq = dq * np.where(dq[..., 3:] < 0, -1, 1)
    dt = t[0] - t[-1]
    for i in range(span + 1):
        k = (i / span) ** 2 * (3 - 2 * i / span)
        f = n - span + i
        q[f] = qmul(nlerp(np.broadcast_to([0.0, 0, 0, 1], dq.shape), dq, np.full(dq.shape[:-1], k)), q[f])
        t[f] += dt * k
    q[-1], t[-1] = q[0], t[0]
    return q, t


def close_part(m, q, t, a, b, span=8):
    """То же для повторяемой середины, но только у хвостов: они к началу круга ещё не успокоились."""
    tails = [m.index[n] for c in CHAINS.values() for bones in c["bones"] for n in bones] + [m.index[n] for n in SOFT]
    dq = qmul(q[a, tails], qinv(q[b, tails]))
    dq = dq * np.where(dq[..., 3:] < 0, -1, 1)
    dt = t[a, tails] - t[b, tails]
    still = np.broadcast_to([0.0, 0, 0, 1], dq.shape)
    for f in range(max(a + 1, b - span), min(len(q), b + span)):
        k = 1 - abs(f - b) / span
        k = k * k * (3 - 2 * k)
        q[f, tails] = qmul(nlerp(still, dq, np.full(len(tails), k)), q[f, tails])
        t[f, tails] += dt * k


# ------------------------------------------------------------------ книга клипов

_registry = {}


def clip(name, seconds, **options):
    """Записывает функцию клипа под именем. Параметры: loop, base, weight, speed, hit, hold, part, phases, lock."""
    def wrap(fn):
        if name in _registry and _registry[name][0].__code__.co_filename != fn.__code__.co_filename:
            raise ValueError(f"Клип «{name}» записан дважды: {_registry[name][0].__code__.co_filename} и {fn.__code__.co_filename}")
        _registry[name] = (fn, seconds, options)
        return fn
    return wrap


class Book:
    """Все клипы: пять авторских и всё, что записали файлы clips/*.py."""

    def __init__(self, glb=None, files=None):
        self.model = Model(glb)
        self.cache = dict(self.model.clips)
        paths = files if files is not None else sorted(glob.glob(os.path.join(HERE, "clips", "*.py")))
        for path in paths:
            spec = importlib.util.spec_from_file_location("walrus_" + os.path.splitext(os.path.basename(path))[0], path)
            mod = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(mod)
        for name in _registry:
            if name in self.cache:
                print(f"Внимание: «{name}» из clips заменяет авторский клип")
                self.cache.pop(name)
        self._fast = None

    @property
    def names(self):
        return list(dict.fromkeys([*self.model.clips, *_registry]))

    def motion(self, name):
        if name not in self.cache:
            if name not in _registry:
                raise KeyError(f"Нет клипа «{name}». Есть: {', '.join(self.names)}")
            fn, seconds, options = _registry[name]
            c = Clip(self, name, seconds, **options)
            fn(c)
            self.cache[name] = c.build()
        return self.cache[name]

    # -- картинки

    def _setup(self, name, az, beauty, size, cam):
        mo = self.motion(name)
        stage, offset, own = getattr(mo, "scene", (Set(), (0, 0, 0), {}))
        if beauty:
            draw = st.Beauty(self.model, stage, size)
        else:
            self._fast = draw = self._fast or st.Fast(self.model)
        return mo, stage, offset, [View(a, **{**own, **cam}) for a in az], draw

    def sheet(self, name, at=None, az=(-25, 60), size=360, count=8, beauty=False, path=None, **cam):
        """Лист: строка на каждый ракурс, столбцы — моменты. Без at берутся фазы, удар и равные промежутки."""
        mo, stage, offset, views, draw = self._setup(name, az, beauty, size, cam)
        if at is None:
            at = {round(mo.hit, 3)} if mo.hit else set()
            at |= {round(a, 3) for _, a in mo.phases}
            for x in np.linspace(0, mo.seconds * (1 - 1 / count if mo.loop else 1), count):
                if len(at) < count and all(abs(x - y) > mo.seconds / count / 3 for y in at):
                    at.add(round(float(x), 3))
        at = sorted(at)
        frames = [draw.frame(*mo.at(x, wrap=False), v, stage, size, f"{name} {x:.2f}  az{v.az:g}" + ("  HIT" if mo.hit and abs(x - mo.hit) < 0.01 else ""), offset=offset)
                  for v in views for x in at]
        return st.sheet(frames, len(at), path or os.path.join(OUT, f"{name}.png"))

    def movie(self, name, az=(-25, 60), size=360, fps=15, beauty=False, gif=False, repeat=None, path=None, **cam):
        """Ролик с двух ракурсов рядом. Цикл повторяется, чтобы был виден шов."""
        from PIL import Image
        mo, stage, offset, views, draw = self._setup(name, az, beauty, size, cam)
        n = max(2, round(mo.seconds * fps))
        frames = []
        for i in range(n if mo.loop else n + 1):
            x = i / n * mo.seconds
            q, t = mo.at(x, wrap=False)
            row = [draw.frame(q, t, v, stage, size, f"{name} {x:.2f}", offset=offset) for v in views]
            im = Image.new("RGB", (size * len(row), size))
            for k, r in enumerate(row):
                im.paste(r, (size * k, 0))
            frames.append(im)
        if mo.loop:
            frames = frames * (repeat or max(1, round(4 / mo.seconds)))
        else:
            frames += [frames[-1]] * (fps // 2)
        return st.movie(frames, path or os.path.join(OUT, name + (".gif" if gif else ".mp4")), fps)

    # -- проверки

    def check(self, name, quiet=False):
        """Ступни, пол, суставы, рывки, шов, растяжение сетки. Возвращает (числа, список бед)."""
        import checks
        numbers, bad = checks.run(self.model, self.motion(name))
        if not quiet:
            print(f"{name:12s} " + "  ".join(f"{k} {v}" for k, v in numbers.items()))
            for b in bad:
                print("    ! " + b)
        return numbers, bad


def main():
    ap = argparse.ArgumentParser(description="Клипы моржа: список, проверка, листы, ролики")
    ap.add_argument("what", choices=["list", "check", "sheet", "movie"])
    ap.add_argument("names", nargs="*")
    ap.add_argument("--glb")
    ap.add_argument("--file", action="append", help="файл клипов вместо всей папки clips")
    ap.add_argument("--az", type=float, nargs="+", default=[-25, 60])
    ap.add_argument("--at", type=float, nargs="+")
    ap.add_argument("--count", type=int, default=8)
    ap.add_argument("--size", type=int, default=360)
    ap.add_argument("--fps", type=int, default=15)
    ap.add_argument("--dist", type=float)
    ap.add_argument("--beauty", action="store_true", help="рисовать в Blender")
    ap.add_argument("--gif", action="store_true")
    ap.add_argument("--out")
    a = ap.parse_args()
    book = Book(a.glb, a.file)
    names = a.names or (book.names if a.what in ("check", "list") else [])
    cam = {"dist": a.dist} if a.dist else {}
    fail = 0
    for n in names:
        if a.what == "list":
            m = book.motion(n)
            print(f"{n:12s} {m.seconds:5.2f} c  {'цикл' if m.loop else 'раз '}  скорость {m.speed:g}  удар {m.hit}  замирание {m.hold}  повтор {m.part}")
        elif a.what == "check":
            fail += bool(book.check(n)[1])
        elif a.what == "sheet":
            print(book.sheet(n, a.at, a.az, a.size, a.count, a.beauty, a.out, **cam))
        else:
            print(book.movie(n, a.az, a.size, a.fps, a.beauty, a.gif, path=a.out, **cam))
    sys.exit(1 if fail else 0)


if __name__ == "__main__":
    main()
