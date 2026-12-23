"""Чтение модели моржа без Blender: кости, веса, клипы, поза по времени.

Оси файла: x — влево от моржа, y — вверх, z — вперёд. У всех костей нулевой поворот покоя,
поэтому поворот любой кости считается в одних и тех же осях. Кватернионы — x, y, z, w.
"""
import io
import json
import os
import struct

import numpy as np

FPS = 30
HERE = os.path.dirname(os.path.abspath(__file__))
LOCAL = os.path.normpath(os.path.join(HERE, "..", "..", "local"))


def default_glb():
    path = os.environ.get("WALRUS_GLB") or os.path.join(LOCAL, "burun.glb")
    if not os.path.exists(path):
        raise SystemExit(f"Нет модели: {path}. Положи файл в roblox/local/burun.glb или укажи WALRUS_GLB")
    return path


# ------------------------------------------------------------------ повороты

def qmul(a, b):
    ax, ay, az, aw = np.moveaxis(np.asarray(a, float), -1, 0)
    bx, by, bz, bw = np.moveaxis(np.asarray(b, float), -1, 0)
    return np.stack([
        aw * bx + ax * bw + ay * bz - az * by,
        aw * by - ax * bz + ay * bw + az * bx,
        aw * bz + ax * by - ay * bx + az * bw,
        aw * bw - ax * bx - ay * by - az * bz], -1)


def qinv(q):
    return np.asarray(q, float) * np.array([-1.0, -1, -1, 1])


def qnorm(q):
    return q / np.linalg.norm(q, axis=-1, keepdims=True)


def qrot(q, v):
    q, v = np.asarray(q, float), np.asarray(v, float)
    u, w = q[..., :3], q[..., 3:]
    t = 2 * np.cross(u, v)
    return v + w * t + np.cross(u, t)


def qaxis(axis, angle):
    axis = np.asarray(axis, float)
    half = np.asarray(angle, float)[..., None] / 2
    return np.concatenate([axis * np.sin(half), np.cos(half)], -1)


def qeuler(deg):
    """Градусы (x, y, z) → кватернион. Порядок: сначала z, потом x, потом y (как CFrame.fromOrientation)."""
    r = np.radians(np.asarray(deg, float))
    return qmul(qmul(qaxis([0, 1, 0], r[..., 1]), qaxis([1, 0, 0], r[..., 0])), qaxis([0, 0, 1], r[..., 2]))


def euler(q):
    """Обратно: градусы (x, y, z) в том же порядке."""
    m = qmat(q)
    x = np.arcsin(np.clip(-m[..., 1, 2], -1, 1))
    return np.degrees(np.stack([x, np.arctan2(m[..., 0, 2], m[..., 2, 2]), np.arctan2(m[..., 1, 0], m[..., 1, 1])], -1))


def qmat(q):
    x, y, z, w = np.moveaxis(np.asarray(q, float), -1, 0)
    return np.stack([
        np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], -1),
        np.stack([2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], -1),
        np.stack([2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)], -1)], -2)


def matq(m):
    """Матрица 3×3 → кватернион, через собственный вектор: годится для любого поворота."""
    m = np.asarray(m, float)
    xx, xy, xz = m[..., 0, 0], m[..., 0, 1], m[..., 0, 2]
    yx, yy, yz = m[..., 1, 0], m[..., 1, 1], m[..., 1, 2]
    zx, zy, zz = m[..., 2, 0], m[..., 2, 1], m[..., 2, 2]
    k = np.zeros(m.shape[:-2] + (4, 4))
    k[..., 0, 0], k[..., 1, 1], k[..., 2, 2], k[..., 3, 3] = xx - yy - zz, yy - xx - zz, zz - xx - yy, xx + yy + zz
    k[..., 1, 0], k[..., 2, 0], k[..., 2, 1] = xy + yx, xz + zx, yz + zy
    k[..., 3, 0], k[..., 3, 1], k[..., 3, 2] = zy - yz, xz - zx, yx - xy
    q = np.linalg.eigh(k)[1][..., :, 3]
    return q * np.where(q[..., 3:] < 0, -1, 1)


def nlerp(a, b, k):
    k = np.asarray(k, float)[..., None]
    s = np.where(np.sum(a * b, -1, keepdims=True) < 0, -1.0, 1.0)
    return qnorm(a * (1 - k) + b * s * k)


def qbetween(a, b):
    """Кратчайший поворот из направления a в направление b."""
    a = a / np.linalg.norm(a, axis=-1, keepdims=True)
    b = b / np.linalg.norm(b, axis=-1, keepdims=True)
    q = np.concatenate([np.cross(a, b), 1 + np.sum(a * b, -1, keepdims=True)], -1)
    bad = np.linalg.norm(q, axis=-1) < 1e-6
    if np.any(bad):
        q[bad] = [1, 0, 0, 0]
    return qnorm(q)


def qangle(a, b):
    """Угол между поворотами, градусы. Через синус: у малых углов нет потери точности."""
    d = qmul(qinv(a), b)
    return np.degrees(2 * np.arctan2(np.linalg.norm(d[..., :3], axis=-1), np.abs(d[..., 3])))


# ------------------------------------------------------------------ движение

class Motion:
    """Кадры по 1/30 с: q[кадр, кость, 4] — местный поворот, t[кадр, кость, 3] — сдвиг от покоя (стады файла)."""

    def __init__(self, name, q, t, loop=False, speed=0.0, hit=None, phases=None, hold=None, part=None, contacts=None, author=False):
        self.name, self.q, self.t = name, np.asarray(q, float), np.asarray(t, float)
        self.loop, self.speed, self.hit = loop, float(speed), hit
        self.phases = [(n, float(a)) for n, a in (phases or [])]
        self.hold = hold  # промежуток, который можно растянуть, пока ждём удара
        self.part = part  # (начало, конец) повторяемой середины: вход, круг, выход
        self.contacts = contacts or {}
        self.author = author
        self.notes = {}

    @property
    def frames(self):
        return len(self.q) - 1

    @property
    def seconds(self):
        return self.frames / FPS

    def at(self, time, wrap=None):
        """Местная поза в любой момент (или массив моментов)."""
        wrap = self.loop if wrap is None else wrap
        f = np.asarray(time, float) * FPS
        f = np.mod(f, self.frames) if wrap else np.clip(f, 0, self.frames)
        i = np.minimum(np.floor(f).astype(int), self.frames - 1)
        k = f - i
        return nlerp(self.q[i], self.q[i + 1], np.broadcast_to(k[..., None], k.shape + (self.q.shape[1],))), \
            self.t[i] * (1 - k[..., None, None]) + self.t[i + 1] * k[..., None, None]


class Model:
    def __init__(self, path=None):
        self.path = path or default_glb()
        data = open(self.path, "rb").read()
        size = struct.unpack("<I", data[12:16])[0]
        self.j = json.loads(data[20:20 + size])
        self.bin = data[20 + size + 8:]
        j = self.j
        nodes = j["nodes"]
        up = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
        joints = j["skins"][0]["joints"]
        order = []

        def visit(i):
            if i in joints:
                order.append(i)
            for c in nodes[i].get("children", []):
                visit(c)
        for root in [i for i in range(len(nodes)) if i not in up]:
            visit(root)
        self.nodes = order
        self.names = [nodes[i]["name"] for i in order]
        self.index = {n: i for i, n in enumerate(self.names)}
        self.parent = np.array([order.index(up[i]) if up.get(i) in order else -1 for i in order])
        for i in order:
            r = nodes[i].get("rotation", [0, 0, 0, 1])
            s = nodes[i].get("scale", [1, 1, 1])
            if abs(abs(r[3]) - 1) > 1e-5 or max(abs(v - 1) for v in s) > 1e-5:
                raise SystemExit(f"Кость {nodes[i]['name']} повёрнута или растянута в покое: набор рассчитан на нулевой покой")
        self.rest = np.array([nodes[i].get("translation", [0, 0, 0]) for i in order], float)
        self.restw = self.rest.copy()
        for i, p in enumerate(self.parent):
            if p >= 0:
                self.restw[i] += self.restw[p]
        self.children = [[c for c in range(len(order)) if self.parent[c] == i] for i in range(len(order))]
        self.skin_order = [order.index(i) for i in joints]
        self.meta = self._meta()
        self.clips = {a["name"].split("|")[-1]: self._clip(a) for a in j["animations"]}
        self._mesh = None

    def _meta(self):
        for name in (os.path.splitext(self.path)[0] + "_clips.json", os.path.join(os.path.dirname(self.path), "burun_clips.json")):
            if os.path.exists(name):
                return json.load(open(name, encoding="utf-8"))["clips"]
        print("Внимание: рядом с моделью нет burun_clips.json, скорости и момент удара неизвестны")
        return {}

    def accessor(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        kind = np.dtype({5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1", 5122: "<i2", 5120: "i1"}[a["componentType"]])
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = v.get("byteStride") or n * kind.itemsize
        raw = np.frombuffer(self.bin, "u1", stride * (a["count"] - 1) + n * kind.itemsize, start)
        out = np.lib.stride_tricks.as_strided(raw, (a["count"], n * kind.itemsize), (stride, 1)).copy().view(kind)
        if a.get("normalized") and kind.kind == "u":
            out = out / np.iinfo(kind).max
        return out

    def _clip(self, a):
        name = a["name"].split("|")[-1]
        end = max(self.accessor(s["input"]).max() for s in a["samplers"])
        n = int(round(end * FPS))
        grid = np.arange(n + 1) / FPS
        q = np.tile([0.0, 0, 0, 1], (n + 1, len(self.names), 1))
        t = np.zeros((n + 1, len(self.names), 3))
        spot = {node: i for i, node in enumerate(self.nodes)}
        for c in a["channels"]:
            b = spot.get(c["target"].get("node"))
            if b is None:
                continue
            s = a["samplers"][c["sampler"]]
            times, v = self.accessor(s["input"])[:, 0].astype(float), self.accessor(s["output"]).astype(float)
            if s.get("interpolation") == "CUBICSPLINE":
                v = v[1::3]
            i = np.clip(np.searchsorted(times, grid + 1e-6) - 1, 0, max(0, len(times) - 2))
            k = np.clip((grid - times[i]) / np.maximum(times[np.minimum(i + 1, len(times) - 1)] - times[i], 1e-9), 0, 1)
            nxt = np.minimum(i + 1, len(times) - 1)
            if c["target"]["path"] == "rotation":
                q[:, b] = nlerp(v[i], v[nxt], k)
            elif c["target"]["path"] == "translation":
                t[:, b] = v[i] * (1 - k[:, None]) + v[nxt] * k[:, None] - self.rest[b]
        m = self.meta.get(name, {})
        phases = [(p[0], p[2]) for p in m.get("phases", [])]
        hit = next((s for n2, s in phases if n2 == "impact hold"), None)
        # самое длинное замирание до удара: его можно растянуть, пока удар ждёт своего времени
        holds = [(s, phases[i + 1][1]) for i, (label, s) in enumerate(phases[:-1]) if "hold" in label and hit and s < hit - 1e-3]
        hold = max(holds, key=lambda h: h[1] - h[0], default=None)
        return Motion(name, q, t, bool(m.get("loop", name in ("idle", "walk", "run"))), m.get("ground_speed_units_per_s", 0.0),
                      hit, phases, hold, None, m.get("contacts"), author=True)

    # -------------------------------------------------------------- поза

    def fk(self, q, t):
        """Местная поза → повороты и места костей в осях файла. Первые измерения любые."""
        rot, pos = np.empty_like(q), np.empty_like(t)
        for i, p in enumerate(self.parent):
            if p < 0:
                rot[..., i, :], pos[..., i, :] = q[..., i, :], self.rest[i] + t[..., i, :]
            else:
                rot[..., i, :] = qmul(rot[..., p, :], q[..., i, :])
                pos[..., i, :] = pos[..., p, :] + qrot(rot[..., p, :], self.rest[i] + t[..., i, :])
        return rot, pos

    def under(self, b):
        """Кость и всё, что на ней висит."""
        out = [b]
        for i in out:
            out.extend(self.children[i])
        return out

    # -------------------------------------------------------------- сетка

    @property
    def mesh(self):
        if self._mesh is None:
            self._mesh = Mesh(self)
        return self._mesh


class Mesh:
    """Все четыре сетки подряд: точки, веса, треугольники, цвет. ink — чёрная оболочка контура."""

    def __init__(self, model):
        from PIL import Image
        j = model.j
        v, w, jn, uv, tri, ink = [], [], [], [], [], []
        base, self.texture = 0, None
        for node in j["nodes"]:
            if "mesh" not in node:
                continue
            for prim in j["meshes"][node["mesh"]]["primitives"]:
                a = prim["attributes"]
                p = model.accessor(a["POSITION"]).astype(float)
                v.append(p)
                w.append(model.accessor(a["WEIGHTS_0"]).astype(float))
                jn.append(np.array(model.skin_order)[model.accessor(a["JOINTS_0"]).astype(int)])
                uv.append(model.accessor(a["TEXCOORD_0"]).astype(float) if "TEXCOORD_0" in a else np.zeros((len(p), 2)))
                t = model.accessor(prim["indices"]).astype(int).reshape(-1, 3) + base
                tri.append(t)
                mat = j["materials"][prim["material"]] if "material" in prim else {}
                tex = mat.get("pbrMetallicRoughness", {}).get("baseColorTexture")
                ink.append(np.full(len(t), tex is None or "outline" in node.get("name", "").lower()))
                if tex is not None and self.texture is None:
                    img = j["images"][j["textures"][tex["index"]]["source"]]
                    view = j["bufferViews"][img["bufferView"]]
                    s = view.get("byteOffset", 0)
                    self.texture = np.asarray(Image.open(io.BytesIO(model.bin[s:s + view["byteLength"]])).convert("RGB"))
                base += len(p)
        self.v, self.w, self.jn = np.concatenate(v), np.concatenate(w), np.concatenate(jn)
        self.w /= self.w.sum(1, keepdims=True)
        self.uv, self.tri, self.ink = np.concatenate(uv), np.concatenate(tri), np.concatenate(ink)
        self.main = self.jn[np.arange(len(self.v)), self.w.argmax(1)]
        self.model = model
        body = np.zeros(len(self.v), bool)
        body[self.tri[~self.ink].ravel()] = True
        self.body = body

    def skin(self, rot, pos, pick=None):
        """Точки сетки в позе: то же линейное смешивание, что у Roblox."""
        v = self.v if pick is None else self.v[pick]
        w = self.w if pick is None else self.w[pick]
        jn = self.jn if pick is None else self.jn[pick]
        m = qmat(rot)
        shift = pos - np.einsum("bij,bj->bi", m, self.model.restw)
        out = np.zeros_like(v)
        for k in range(4):
            out += w[:, k, None] * (np.einsum("nij,nj->ni", m[jn[:, k]], v) + shift[jn[:, k]])
        return out
