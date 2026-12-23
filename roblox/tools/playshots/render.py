"""Кадры игры по записи record.luau: дом — из тех деталей, что видел клиент, морж — настоящая модель в позе из записи.

    python roblox/tools/playshots/render.py <папка записи> [имя …]

Нужен roblox/local (burun.glb и пасть); без него рисуются только детали. Экран игрока накладывается, если рядом есть hud/<имя>.png.
На выходе <папка>/<имя>.png. Ничего из модели в репозиторий не пишет.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(HERE, "..", "walrus"))
import stage as st  # noqa: E402

SCALE = 1.5  # крупнее экрана во столько раз
SKY_UP, SKY_DOWN = np.array([122, 142, 176.0]), np.array([188, 190, 202.0])


# ------------------------------------------------------------------ формы деталей

def ball(n=14, m=9):
    v, t = [], []
    for i in range(m + 1):
        for j in range(n):
            a, c = math.pi * i / m, 2 * math.pi * j / n
            v.append((math.sin(a) * math.cos(c) / 2, math.cos(a) / 2, math.sin(a) * math.sin(c) / 2))
    for i in range(m):
        for j in range(n):
            p, q, r, s = i * n + j, i * n + (j + 1) % n, (i + 1) * n + j, (i + 1) * n + (j + 1) % n
            t += [(p, r, q), (q, r, s)]
    return np.array(v), np.array(t)


def cylinder(n=16):
    ring = np.linspace(0, 2 * math.pi, n, endpoint=False)
    v = [(x, math.cos(a) / 2, math.sin(a) / 2) for x in (-.5, .5) for a in ring] + [(-.5, 0, 0), (.5, 0, 0)]
    t = []
    for j in range(n):
        k = (j + 1) % n
        t += [(j, k, n + j), (k, n + k, n + j), (2 * n, j, k), (2 * n + 1, n + j, n + k)]
    return np.array(v), np.array(t)


def block():
    v = np.array([(x, y, z) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)])
    return v, np.array([(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)])


def wedge():
    v = np.array([(-.5, -.5, -.5), (.5, -.5, -.5), (-.5, -.5, .5), (.5, -.5, .5), (-.5, .5, .5), (.5, .5, .5)])
    return v, np.array([(0, 1, 3), (0, 3, 2), (2, 3, 5), (2, 5, 4), (0, 4, 5), (0, 5, 1), (0, 2, 4), (1, 5, 3)])


SHAPES = {"Ball": ball(), "Cylinder": cylinder(), "WedgePart": wedge(), "Wedge": wedge(), "Block": block()}


class View:
    """Камера клиента: CFrame и вертикальный угол."""

    def __init__(self, numbers, fov, size):
        c = np.array(numbers, float)
        turn = c[3:].reshape(3, 3)
        self.eye, self.r, self.u, self.f = c[:3], turn[:, 0], turn[:, 1], -turn[:, 2]
        self.w, self.h = size
        self.focal = self.h / 2 / math.tan(math.radians(fov) / 2)


class Painter:
    def __init__(self):
        self.model = None
        try:
            from kit import Book
            import maw
            self.model = Book().model
            self.maw = maw.built(self.model)
        except (SystemExit, FileNotFoundError, ImportError) as err:
            print("без модели:", err)
        self.fast = st.Fast(self.model) if self.model else None
        if self.fast is None:
            self.fast = st.Fast.__new__(st.Fast)
            self.fast.lib, self.fast.tex = st._library(), np.zeros((1, 1, 3), "u1")

    def draw(self, tri, paint, shade, view, z, img, uv=None, tex=None, kind=1):
        m = len(tri)
        if m == 0:
            return
        keep = self.fast.tex
        if tex is not None:
            self.fast.tex = np.ascontiguousarray(tex)
        kinds = np.full(m, kind) if np.isscalar(kind) else kind
        self.fast._draw(tri, np.zeros((m, 3, 2)) if uv is None else uv, kinds, paint, shade, np.ones((m, 2)), view, view.focal, self.S, z, img)
        self.fast.tex = keep

    def tris(self, parts, view):
        """Треугольники деталей в мире, обрезанные ближней плоскостью: (точки, цвета, свет)."""
        T, C, L = [], [], []
        for p in parts:
            v, t = SHAPES.get(p["k"], SHAPES["Block"])
            c = np.array(p["c"])
            w = (v * np.array(p["s"])) @ c[3:].reshape(3, 3).T + c[:3]
            q = w[t]
            n = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
            n[np.sum(n * (q.mean(1) - w.mean(0)), 1) < 0] *= -1
            n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
            T.append(q)
            L.append(np.full(len(q), 1.05) if p.get("neon") else 0.84 + 0.2 * np.clip(n[:, 1], -.8, 1) + 0.06 * n[:, 0])
            C.append(np.tile(np.array(p["rgb"]) * 255, (len(q), 1)))
        if not T:
            return np.zeros((0, 3, 3)), np.zeros((0, 3)), np.zeros(0)
        T, C, L = np.concatenate(T), np.concatenate(C), np.concatenate(L)
        near = (T - view.eye) @ view.f - 0.55
        whole, cut = near.min(1) > 0, (near.min(1) <= 0) & (near.max(1) > 0)
        more, of = [], []
        for i in np.nonzero(cut)[0]:
            poly = []
            for j in range(3):
                a, b, da, db = T[i][j], T[i][(j + 1) % 3], near[i][j], near[i][(j + 1) % 3]
                if da > 0:
                    poly.append(a)
                if (da > 0) != (db > 0):
                    poly.append(a + (b - a) * da / (da - db))
            for j in range(1, len(poly) - 1):
                more.append((poly[0], poly[j], poly[j + 1]))
                of.append(i)
        if more:
            return np.concatenate([T[whole], np.array(more)]), np.concatenate([C[whole], C[of]]), np.concatenate([L[whole], L[of]])
        return T[whole], C[whole], L[whole]

    def walrus(self, rig, view, z, img):
        """Кожа в позе из записи."""
        m = self.model
        assert rig["bones"] == list(m.names), "порядок костей в клипах другой, чем в модели"
        frame = np.array(rig["frame"])
        org, turn = frame[:3], frame[3:].reshape(3, 3)
        rot, pos = m.fk(np.array(rig["q"]).reshape(-1, 4), np.array(rig["t"]).reshape(-1, 3))
        v = m.mesh.skin(rot, pos) * rig["scale"] @ turn.T + org
        tri = v[m.mesh.tri]
        n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        front = np.nonzero(np.sum(n * (view.eye - tri[:, 0]), 1) > 0)[0]
        n = n[front] / np.maximum(np.linalg.norm(n[front], axis=1, keepdims=True), 1e-9)
        light = np.array([-.35, .8, .5]) / np.linalg.norm([-.35, .8, .5])
        shade = np.where(self.fast.kind[front] > 0, 1, 0.92 + 0.14 * np.clip(n @ light, -.6, 1))
        self.draw(tri[front], self.fast.paint[front], shade, view, z, img, self.fast.uv[front], kind=self.fast.kind[front])

    def mouth(self, parts, view, z, img):
        """Пасть, веки, пуговицы — там, куда их поставила игра: сетка вписана в размер детали, как в Roblox."""
        for p in parts:
            name = p["n"].rstrip("LR0123456789").lower()
            if name not in self.maw:
                continue
            v, uv, tri = self.maw[name][:3]
            lo, hi = v.min(0), v.max(0)
            c = np.array(p["c"])
            v = ((v - (lo + hi) / 2) / np.maximum(hi - lo, 1e-9) * np.array(p["s"])) @ c[3:].reshape(3, 3).T + c[:3]
            q = v[tri]
            n = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
            on = np.sum(n * (view.eye - q[:, 0]), 1) > 0
            m = int(on.sum())
            self.draw(q[on], np.zeros((m, 3)), np.ones(m), view, z, img, uv[tri][on], self.maw["paint"], 0)

    @staticmethod
    def guests(parts):
        """Поддельные люди серые: красим, чтобы их было видно и можно было отличить."""
        looks = ((196, 92, 70), (70, 84, 120)), ((74, 128, 104), (88, 70, 60))
        for p in parts:
            who = p["tag"].split("/")[1] if p["tag"].count("/") == 1 else ""
            if p["k"] == "MeshPart" and who.startswith("P") and who[1:].isdigit():
                shirt, trousers = looks[(int(who[1:]) - 1) % 2]
                n = p["n"]
                skin = "Head" in n or "Hand" in n or "Arm" in n
                p["rgb"] = [v / 255 for v in ((232, 196, 150) if skin else trousers if "Leg" in n or "Foot" in n else shirt)]

    def shot(self, s):
        w, h = (round(v * SCALE) for v in s["view"])
        side = self.S = max(w, h) * 2  # квадрат вдвое крупнее, лишнее сверху и снизу срезаем
        view = View(s["camera"], s["fov"], (w * 2, h * 2))
        img, z = np.empty((side, side, 3), np.float32), np.full((side, side), 1e9, np.float32)
        slope = view.f[1] - (np.arange(side) - side / 2)[:, None] / view.focal * view.u[1]
        img[:] = (SKY_DOWN + (SKY_UP - SKY_DOWN) * np.clip(slope * 1.6 + .1, 0, 1))[:, None]
        # модель и пасть рисуются сеткой, а тела людей — блоками: сеток аватара у поддельного движка нет
        parts = [p for p in s["parts"] if p["k"] != "MeshPart" or not ("/Host" in p["tag"] or p["tag"].endswith("/Maw"))]
        self.guests(parts)
        self.draw(*self.tris([p for p in parts if p["a"] < 0.06], view), view, z, img)
        if self.model and s.get("rig"):
            self.walrus(s["rig"], view, z, img)
            self.mouth([p for p in s["parts"] if p["k"] == "MeshPart" and p["tag"].endswith("/Maw")], view, z, img)
        # прозрачное — от дальнего к ближнему
        veil = [p for p in parts if p["a"] >= 0.06]
        veil.sort(key=lambda p: -np.dot(np.array(p["c"][:3]) - view.eye, view.f))
        for p in veil:
            tri, paint, shade = self.tris([p], view)
            if len(tri) == 0:
                continue
            d = (tri - view.eye)
            x = side / 2 + d @ view.r / (d @ view.f) * view.focal
            y = side / 2 - d @ view.u / (d @ view.f) * view.focal
            if x.max() < 0 or x.min() > side or y.max() < 0 or y.min() > side:
                continue
            depth, layer = z.copy(), np.full_like(img, -1)
            self.draw(tri, paint, shade, view, depth, layer)
            on = layer[..., 0] >= 0
            img[on] = img[on] * p["a"] + layer[on] * (1 - p["a"])
        top = side // 2 - h
        out = Image.fromarray(np.clip(img[top:top + 2 * h, side // 2 - w:side // 2 + w], 0, 255).astype("u1")).resize((w, h), Image.BOX)
        return out


def main():
    folder, names = sys.argv[1], sys.argv[2:]
    painter = Painter()
    files = sorted(f[:-5] for f in os.listdir(os.path.join(folder, "shots")) if f.endswith(".json"))
    for name in files:
        if names and not any(name.startswith(n) for n in names):
            continue
        s = json.load(open(os.path.join(folder, "shots", name + ".json")))
        img = painter.shot(s)
        hud = os.path.join(folder, "hud", name + ".png")
        if os.path.exists(hud):
            top = Image.open(hud).convert("RGBA")
            img = Image.alpha_composite(img.convert("RGBA"), top.resize(img.size)).convert("RGB")
        img.save(os.path.join(folder, name + ".png"))
        print(name, s["act"], s.get("clip"), round(s.get("clipTime") or 0, 2))


if __name__ == "__main__":
    main()
