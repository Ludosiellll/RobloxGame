#!/usr/bin/env python3
"""Все клипы моржа → roblox/local/WalrusClips.luau (и WalrusClips2, 3… если не поместились в один скрипт).

    python -I export.py [--glb файл] [--no-blender]

Берёт клипы из GLB и из clips/*.py, выкидывает лишние ключи (не больше 0,3° и 0,005 стада ошибки), упаковывает в base64,
сверяет распакованное с Blender и пишет эталон walrus_reference.json для tests/ClipMath.spec.luau.
Всё это лежит в roblox/local: папка не попадает в открытый репозиторий.
"""
import argparse
import base64
import json
import os
import struct
import subprocess
import sys

import numpy as np

sys.dont_write_bytecode = True  # без __pycache__ в репозитории
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import FPS, LOCAL, nlerp, qangle, qmat, qnorm  # noqa: E402
import kit  # noqa: E402

ANGLE, SHIFT = 0.3, 0.005  # градусы, стады файла: предел ошибки одной кости
PLACE = 0.012              # стады файла: предел ошибки места любой кости с учётом всех, на которых она висит
SCRIPT_LIMIT = 190_000     # Script.Source держит меньше 200 000 знаков
MAX = 32767


def pack_q(q):
    """Кватернион в 6 байт: номер самой большой части и три остальные по 15 бит."""
    q = qnorm(q)
    big = np.abs(q).argmax(-1)
    q = q * np.where(np.take_along_axis(q, big[:, None], 1) < 0, -1, 1)
    out = np.zeros((len(q), 3), "<u2")
    for i in range(len(q)):
        rest = [q[i, k] for k in range(4) if k != big[i]]
        v = [int(round((c * np.sqrt(2) + 1) / 2 * MAX)) for c in rest]
        out[i] = [v[0] | ((big[i] >> 1) << 15), v[1] | ((big[i] & 1) << 15), v[2]]
    return out


def unpack_q(d):
    d = d.astype(int)
    big = (d[:, 0] >> 15) * 2 + (d[:, 1] >> 15)
    v = ((d & MAX) / MAX * 2 - 1) / np.sqrt(2)
    q = np.zeros((len(d), 4))
    for i in range(len(d)):
        q[i, [k for k in range(4) if k != big[i]]] = v[i]
        q[i, big[i]] = np.sqrt(max(0.0, 1 - np.sum(v[i] ** 2)))
    return q


def nlerp_run(a, b, k):
    b = b * (-1 if a @ b < 0 else 1)
    return qnorm(a * (1 - k)[:, None] + b * k[:, None])


class Track:
    """Одна дорожка кости. Ошибка отрезка i…j между прямой и настоящими кадрами считается один раз для всех пределов."""

    def __init__(self, v, kind, top):
        self.v, self.r = v, kind == "r"
        still = np.array([0.0, 0, 0, 1]) if self.r else np.zeros(3)
        self.away, self.moved = self.far(still, v), self.far(v[0], v)
        self.err = []
        if self.away >= top / 250 and self.moved >= top / 250:
            for i in range(len(v) - 1):
                row, late = [0.0], 0
                for j in range(i + 2, min(len(v), i + 90)):
                    k = np.arange(1, j - i) / (j - i)
                    row.append(self.far(nlerp_run(v[i], v[j], k) if self.r else v[i] + (v[j] - v[i]) * k[:, None], v[i + 1:j]))
                    late = late + 1 if row[-1] > top else 0
                    if late > 6:
                        break
                self.err.append(row)

    def far(self, a, b):
        if self.r:
            return float(np.degrees(2 * np.arccos(np.clip(np.abs(np.sum(a * b, -1)).min(), 0, 1))))
        return float(np.sqrt(np.max(np.sum((a - b) ** 2, -1))))

    def keys(self, limit):
        """Самые длинные отрезки, на которых прямая между ключами держит предел ошибки."""
        if self.away < limit / 4 or not self.err and self.moved == 0 and self.away == 0:
            return []
        if self.moved < limit / 2:
            return [0]
        keys, i = [0], 0
        while i < len(self.v) - 1:
            i += 1 + max(k for k, e in enumerate(self.err[i]) if e <= limit)
            keys.append(i)
        return keys


class Packed:
    def __init__(self, model, mo):
        self.m, self.mo = model, mo
        reach = []
        for b in range(len(model.names)):
            far = max(np.linalg.norm(model.restw[c] - model.restw[b]) for c in model.under(b))
            reach.append(max(far, 0.5))
        self.tracks = [[Track(mo.q[:, b], "r", ANGLE), Track(mo.t[:, b], "t", SHIFT)] for b in range(len(model.names))]
        k = PLACE
        while True:
            self.encode(np.minimum(ANGLE * 0.97, np.degrees(k / np.array(reach))), min(SHIFT, k) * 0.97)
            self.measure()
            if self.place <= PLACE or k < 0.002:
                break
            k *= 0.8

    def encode(self, angles, shift):
        m, mo = self.m, self.mo
        n = len(mo.q)
        wide = n > 256
        size = max(np.abs(mo.t).max(), 1e-3)
        head, body = [], b""
        q2, t2 = np.tile([0.0, 0, 0, 1], (n, len(m.names), 1)), np.zeros_like(mo.t)
        frames = np.arange(n)
        self.keys = 0
        for b in range(len(m.names)):
            for kind in "rt":
                v = mo.q[:, b] if kind == "r" else mo.t[:, b]
                ks = self.tracks[b][kind == "t"].keys(angles[b] if kind == "r" else shift)
                head.append(len(ks))
                self.keys += len(ks)
                if not ks:
                    continue
                body += np.array(ks, "<u2" if wide else "u1").tobytes()
                if kind == "r":
                    d = pack_q(v[ks])
                    val = unpack_q(d)
                    if len(ks) == 1:
                        q2[:, b] = val
                    else:
                        for a, z, i, j in zip(ks, ks[1:], range(len(ks)), range(1, len(ks))):
                            q2[a:z + 1, b] = nlerp_run(val[i], val[j], (frames[a:z + 1] - a) / (z - a))
                else:
                    d = np.round(v[ks] / size * MAX).astype("<i2")
                    val = d / MAX * size
                    for c in range(3):
                        t2[:, b, c] = np.interp(frames, ks, val[:, c])
                body += d.tobytes()
        self.data = struct.pack("<HBf", n - 1, wide, size) + np.array(head, "<u2").tobytes() + body
        self.q, self.t = q2, t2

    def measure(self):
        m, mo = self.m, self.mo
        self.angle = float(qangle(self.q, mo.q).max())
        self.shift = float(np.linalg.norm(self.t - mo.t, axis=-1).max())
        rot, pos = m.fk(self.q, self.t)
        self.place = float(np.linalg.norm(pos - m.fk(mo.q, mo.t)[1], axis=-1).max())


def points(m):
    """Точки крепления берём с самой сетки: новая модель — новые точки."""
    me, R, I = m.mesh, m.restw, m.index
    body = me.v[me.body]
    main = me.main[me.body]
    out = {}

    def add(name, bone, at):
        out[name] = (bone, [float(v) for v in np.asarray(at) - R[I[bone]]])
    jaw = body[main == I["Jaw"]]
    add("Mouth", "Head", (R[I["Head"], 0], np.percentile(jaw[:, 1], 80), np.percentile(jaw[:, 2], 98)))
    x0 = R[I["Hips"], 0]

    def ray(y, front, half=0.35):
        near = body[(np.abs(body[:, 0] - x0) < half) & (np.abs(body[:, 1] - y) < half)]
        return near[:, 2].max() if front else near[:, 2].min()
    y = R[I["Belly"], 1] - 0.05
    add("Belly", "Belly", (x0, y, ray(y, True)))
    y = R[I["Chest"], 1] * 0.45 + R[I["Neck"], 1] * 0.55
    add("Back", "Chest", (x0, y, ray(y, False)))
    head = body[main == I["Head"]]
    add("Crown", "Head", (R[I["Head"], 0], head[:, 1].max(), R[I["Head"], 2]))
    add("Eyes", "Head", (R[I["Head"], 0], R[I["Brow"], 1] - 0.08, R[I["Brow"], 2] + 0.35))
    for s in "LR":
        add(f"Hand.{s}", f"Hand.{s}", R[I[f"Hand.{s}"]] + m.rest[I[f"Fingers1.{s}"]] * 0.75)
        add(f"Cuff.{s}", f"Forearm.{s}", R[I[f"Hand.{s}"]] * 0.8 + R[I[f"Forearm.{s}"]] * 0.2)
        toe = R[I[f"Toe.{s}"]]
        add(f"Sole.{s}", f"Toe.{s}", (toe[0], 0.0, toe[2]))
    return out


def lua(v):
    if v is None:
        return "nil"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, (list, tuple)):
        return "{" + ", ".join(lua(x) for x in v) + "}"
    return f"{float(v):.5f}".rstrip("0").rstrip(".") if float(v) else "0"


HEAD = "-- Собрано tools/walrus/export.py. Не править и не выкладывать: это движения модели автора.\n"


def write_modules(book, packed, out):
    m = book.model
    lines = [f"\tfps = {FPS},", f"\theight = {lua(float(m.mesh.v[m.mesh.body][:, 1].max()))},",
             f"\tbones = {lua(m.names)},", f"\tparents = {lua([int(p) + 1 for p in m.parent])},", f"\trest = {lua(m.rest.ravel().tolist())},"]
    pts = ", ".join(f"[{lua(n)}] = {{ bone = {lua(b)}, at = {lua(at)} }}" for n, (b, at) in points(m).items())
    lines.append(f"\tpoints = {{ {pts} }},")
    texts = {n: base64.b64encode(p.data).decode() for n, p in packed.items()}
    for n, s in texts.items():
        if len(s) > SCRIPT_LIMIT:
            raise SystemExit(f"Клип {n} не помещается в один скрипт: {len(s)} знаков")
    files, own = [], {}
    room = SCRIPT_LIMIT - sum(map(len, lines)) - 250 * len(texts) - 500
    for n, s in texts.items():  # кто не влез в главный файл, едет в соседние
        if room >= len(s):
            room -= len(s)
            continue
        for i, f in enumerate(files):
            if sum(len(x) + 40 for x in f.values()) + len(s) < SCRIPT_LIMIT:
                f[n], own[n] = s, i
                break
        else:
            files.append({n: s})
            own[n] = len(files) - 1
    body = HEAD + "".join(f'local part{i + 2} = require("./WalrusClips{i + 2}")\n' for i in range(len(files))) + "return {\n" + "\n".join(lines) + "\n\tclips = {\n"
    for n, p in packed.items():
        mo = p.mo
        phases = "{ " + ", ".join(f"{{ name = {lua(a)}, at = {lua(b)} }}" for a, b in mo.phases) + " }" if mo.phases else "{}"
        data = f"part{own[n] + 2}[{lua(n)}]" if n in own else f'"{texts[n]}"'
        body += f"\t\t[{lua(n)}] = {{ seconds = {lua(mo.seconds)}, loop = {lua(bool(mo.loop))}, speed = {lua(mo.speed)}, hit = {lua(mo.hit)}, hold = {lua(mo.hold)}, " \
                f"part = {lua(mo.part)}, phases = {phases}, data = {data} }},\n"
    body += "\t},\n}\n"
    paths = [os.path.join(out, "WalrusClips.luau")]
    sizes = [len(body)]
    open(paths[0], "w").write(body)
    for i, f in enumerate(files):
        text = HEAD + "return {\n" + "".join(f'\t[{lua(n)}] = "{s}",\n' for n, s in f.items()) + "}\n"
        paths.append(os.path.join(out, f"WalrusClips{i + 2}.luau"))
        sizes.append(len(text))
        open(paths[-1], "w").write(text)
    i = len(files) + 2
    while os.path.exists(os.path.join(out, f"WalrusClips{i}.luau")):  # остатки прошлой сборки
        os.remove(os.path.join(out, f"WalrusClips{i}.luau"))
        i += 1
    if max(sizes) >= 200_000:
        raise SystemExit(f"Скрипт длиннее 200 000 знаков: {max(sizes)}")
    return paths, sizes


def against_blender(book, packed, out):
    """Клипы в Blender: авторские — его проигрывателем, свои — позой. Сверяем каждый кадр и пишем эталон для Lune."""
    import bpy
    from stage import Poser, load_rig
    bpy.ops.wm.read_factory_settings(use_empty=True)
    m = book.model
    rig = load_rig(bpy, m.path)
    for o in list(bpy.data.objects):
        if o.type == "MESH":
            bpy.data.objects.remove(o)
    poser = Poser(rig, m)
    ref, worst = {}, {}
    for n, p in packed.items():
        mo = p.mo
        moments = sorted({0.0, *(mo.seconds * x for x in (0.13, 0.31, 0.4877, 0.66, 0.83)), mo.hit or mo.seconds * 0.95, mo.seconds * 0.999})
        ref[n] = []
        place = angle = 0.0
        for x in [i / FPS for i in range(mo.frames + 1)] + moments:
            if mo.author:
                poser.play(n, x)
            else:
                poser.set(*mo.at(x, wrap=False))
            R, P = poser.read()
            f = min(x * FPS, mo.frames)
            i = min(int(f), mo.frames - 1)
            q = nlerp(p.q[i], p.q[i + 1], np.full(len(m.names), f - i))
            rot, pos = m.fk(q, p.t[i] * (1 - f + i) + p.t[i + 1] * (f - i))
            place = max(place, float(np.linalg.norm(pos - P, axis=1).max()))
            s = np.linalg.norm(qmat(rot) - R, axis=(1, 2)) / np.sqrt(8)
            angle = max(angle, float(np.degrees(2 * np.arcsin(np.clip(s, 0, 1))).max()))
            if x in moments:
                ref[n].append({"t": x, "p": [round(float(v), 5) for v in P.ravel()], "r": [round(float(v), 5) for v in R.reshape(len(P), 9).ravel()]})
        worst[n] = (place, angle)
    json.dump({"clips": ref}, open(os.path.join(out, "walrus_reference.json"), "w"))
    return worst


def main():
    ap = argparse.ArgumentParser(description="Сборка клипов моржа для игры")
    ap.add_argument("--glb")
    ap.add_argument("--file", action="append")
    ap.add_argument("--out", default=LOCAL)
    ap.add_argument("--no-blender", action="store_true", help="без сверки и эталона, быстрее")
    a = ap.parse_args()
    book = kit.Book(a.glb, a.file)
    os.makedirs(a.out, exist_ok=True)
    packed = {n: Packed(book.model, book.motion(n)) for n in book.names}
    paths, sizes = write_modules(book, packed, a.out)
    seen = {} if a.no_blender else against_blender(book, packed, a.out)
    print(f"{'клип':14s}   с    ключей   КБ   ошибка кости      ошибка места  против Blender")
    for n, p in packed.items():
        b = f"{seen[n][0]:.4f} ст. {seen[n][1]:.2f}°" if n in seen else "-"
        print(f"{n:14s} {p.mo.seconds:5.2f} {p.keys:6d} {len(p.data) / 1024:6.1f}   {p.angle:.2f}° {p.shift:.4f}   {p.place:.4f}        {b}")
    print("Итого " + ", ".join(f"{os.path.basename(x)} {s:,} знаков".replace(",", " ") for x, s in zip(paths, sizes))
          + f"; всего {sum(sizes) / 1024:.0f} КБ, клипов {len(packed)}")
    if seen:
        print(f"Худшее против Blender: {max(v[0] for v in seen.values()):.4f} стада файла, {max(v[1] for v in seen.values()):.2f}°")
    if a.out == LOCAL and not a.file and not a.glb:      # пасть, веки и пуговицы подгоняются к той же модели
        sys.stdout.flush()
        subprocess.run([sys.executable, "-I", os.path.join(kit.HERE, "maw.py"), "export"], check=True)


if __name__ == "__main__":
    main()
