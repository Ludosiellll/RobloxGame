"""Картинки моржа в росте игры (13 стадов).

Fast — быстрый рисователь (raster.c, около 0,1 с кадр): контактные листы и ролики для работы над движением.
Beauty — тот же набор в Blender (Cycles, около 1 с кадр): посмотреть, как выглядит на самом деле.
Набор (Set): пол, вода, кресло, стол, человек, любые коробки. Все размеры набора — в стадах игры, морж стоит в нуле лицом к +z.
"""
import ctypes
import hashlib
import math
import os
import shutil
import subprocess
import tempfile

import numpy as np
from PIL import Image, ImageDraw

from glb import qmat

HEIGHT = 13.0
SCALE = HEIGHT / 7.2  # рост игры / рост файла
INK = np.array([14, 11, 16])


class Set:
    """Простая обстановка. Коробка: центр x, y, z, размеры, цвет, прозрачность."""

    def __init__(self, floor=True, water=None, murk=0.55):
        self.floor, self.water, self.murk, self.boxes = floor, water, murk, []      # murk — насколько вода прячет то, что под ней

    def box(self, at, size, color=(150, 120, 90)):
        self.boxes.append((np.array(at, float), np.array(size, float), np.array(color, float)))
        return self

    def person(self, x=6.0, z=4.0):
        """Человек ростом 5 стадов: по нему видно размер."""
        for y, h, w, d, c in ((1, 2, 1.9, 1, (70, 84, 120)), (3, 2, 2, 1, (196, 92, 70)), (4.5, 1, 1.1, 1.1, (232, 196, 150))):
            self.box((x, y, z), (w, h, d), c)
        for s in (-1, 1):
            self.box((x + 1.5 * s, 3, z), (0.9, 2, 0.9), (232, 196, 150))
        return self

    def armchair(self, z=-2.2, seat=4.0, width=12.0, depth=8.0):
        """Кресло под рост моржа: сиденье на 4, за спиной спинка."""
        c = (120, 66, 58)
        self.box((0, seat / 2, z), (width - 3, seat, depth), c)
        self.box((0, seat + 3.5, z - depth / 2 - 0.75), (width, 7, 1.5), c)
        for s in (-1, 1):
            self.box((s * (width / 2 - 0.75), seat / 2 + 1.2, z), (1.5, seat + 2.4, depth), c)
        return self

    def table(self, z=7.0, top=8.0, width=16.0, depth=8.0):
        """Стол: верх на 8, под ним ходят."""
        c = (134, 98, 62)
        self.box((0, top - 0.4, z), (width, 0.8, depth), c)
        for sx in (-1, 1):
            for sz in (-1, 1):
                self.box((sx * (width / 2 - 1), (top - 0.8) / 2, z + sz * (depth / 2 - 1)), (1, top - 0.8, 1), c)
        return self


class View:
    """Камера: az — угол вокруг моржа (0 — спереди, + в сторону его левой руки), dist, h, look — в стадах игры."""

    def __init__(self, az=-25, dist=30.0, h=8.0, look=(0, 6.2, 0), fov=32.0):
        a = math.radians(az)
        self.az, self.fov = az, fov
        self.look = np.array(look, float)
        self.eye = np.array([self.look[0] + math.sin(a) * dist, h, self.look[2] + math.cos(a) * dist])
        f = self.look - self.eye
        self.f = f / np.linalg.norm(f)
        r = np.cross(self.f, [0, 1, 0])
        self.r = r / np.linalg.norm(r)
        self.u = np.cross(self.r, self.f)

    @staticmethod
    def of(v):
        return v if isinstance(v, View) else View(**v) if isinstance(v, dict) else View(v)


def _library():
    """Собирает raster.c один раз и держит готовый файл во временной папке."""
    src = os.path.join(os.path.dirname(os.path.abspath(__file__)), "raster.c")
    tag = hashlib.md5(open(src, "rb").read()).hexdigest()[:10]
    out = os.path.join(tempfile.gettempdir(), f"walrus_raster_{tag}_{os.getuid()}.so")
    if not os.path.exists(out):
        cc = shutil.which("cc") or shutil.which("gcc") or shutil.which("clang")
        if not cc:
            raise SystemExit("Для быстрых картинок нужен компилятор C. Без него бери stage.Beauty (Blender)")
        subprocess.run([cc, "-O3", "-ffast-math", "-shared", "-fPIC", src, "-o", out + ".tmp", "-lm"], check=True)
        os.replace(out + ".tmp", out)
    lib = ctypes.CDLL(out)
    lib.raster.restype = None
    return lib


class Fast:
    """Рисует треугольники модели с её текстурой. Изнанка не видна — так же, как в игре."""

    LIGHT = np.array([-0.35, 0.8, 0.5])
    SHADOW = np.array([0.5, -1.0, -0.3])

    def __init__(self, model):
        self.model, self.me, self.lib = model, model.mesh, _library()
        me = self.me
        self.uv = me.uv[me.tri].astype(np.float32)
        self.kind = me.ink.astype("u1")
        self.paint = np.tile(INK, (len(me.tri), 1)).astype(np.float32)
        self.tex = np.ascontiguousarray(me.texture)

    def _boxes(self, stage):
        tri, uv, paint, shade, face = [], [], [], [], []
        for at, size, color in stage.boxes:
            for axis in range(3):
                o = [i for i in range(3) if i != axis]
                for side in (-1, 1):
                    c = np.zeros((4, 3))
                    c[:, axis] = side / 2 * size[axis]
                    c[:, o[0]] = np.array([-0.5, 0.5, 0.5, -0.5]) * size[o[0]]
                    c[:, o[1]] = np.array([-0.5, -0.5, 0.5, 0.5]) * size[o[1]]
                    w = np.array([[0, 0], [size[o[0]], 0], [size[o[0]], size[o[1]]], [0, size[o[1]]]])
                    for pick in ([0, 1, 2], [0, 2, 3]):
                        tri.append(c[pick] + at)
                        uv.append(w[pick])
                        paint.append(color)
                        shade.append({0: 0.86, 1: 1.08 if side > 0 else 0.5, 2: 0.97}[axis])
                        face.append(size[o])
        return [np.array(a, np.float32) for a in (tri, uv, paint, shade, face)]

    def _draw(self, tri, uv, kind, paint, shade, face, view, focal, S, z, img):
        d = tri - view.eye
        depth = d @ view.f
        safe = np.where(np.abs(depth) < 1e-3, 1e-3, depth)
        scr = np.stack([S / 2 + d @ view.r / safe * focal, S / 2 - d @ view.u / safe * focal, depth], -1)
        arr = [np.ascontiguousarray(a, np.float32) for a in (scr, uv, paint, shade, face)]
        kind = np.ascontiguousarray(kind, "u1")
        ptr = lambda a: a.ctypes.data_as(ctypes.c_void_p)
        self.lib.raster(len(tri), ptr(arr[0]), ptr(arr[1]), ptr(kind), ptr(arr[2]), ptr(arr[3]), ptr(arr[4]), ptr(self.tex),
                        self.tex.shape[1], self.tex.shape[0], S, ptr(z), ptr(img) if img is not None else None)

    def frame(self, q, t, view, stage=None, size=360, label=None, marks=(), offset=(0, 0, 0)):
        view, stage = View.of(view), stage or Set()
        S = size * 2
        focal = S / 2 / math.tan(math.radians(view.fov) / 2)
        rot, pos = self.model.fk(q, t)
        v = self.me.skin(rot, pos) * SCALE + np.asarray(offset, float)
        tri = v[self.me.tri]
        normal = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        front = np.nonzero(np.sum(normal * (view.eye - tri[:, 0]), 1) > 0)[0]
        n = normal[front] / np.maximum(np.linalg.norm(normal[front], axis=1, keepdims=True), 1e-9)
        shade = np.where(self.kind[front] > 0, 1, 0.92 + 0.14 * np.clip(n @ (self.LIGHT / np.linalg.norm(self.LIGHT)), -0.6, 1))
        boxes = self._boxes(stage) if stage.boxes else None

        gx, gy = np.meshgrid(np.arange(S) + 0.5, np.arange(S) + 0.5)
        ray = view.f + ((gx - S / 2) / focal)[..., None] * view.r - ((gy - S / 2) / focal)[..., None] * view.u
        img = np.empty((S, S, 3), np.float32)
        img[:] = (176, 178, 192)
        z = np.full((S, S), 1e9, np.float32)

        def plane(y):
            with np.errstate(divide="ignore", invalid="ignore"):
                k = (y - view.eye[1]) / ray[..., 1]
            return k, (k > 0) & (k < 120)
        if stage.floor:
            k, hit = plane(0)
            fx, fz = view.eye[0] + ray[..., 0] * k, view.eye[2] + ray[..., 2] * k
            check = (np.floor(np.where(hit, fx, 0) / 5) + np.floor(np.where(hit, fz, 0) / 5)) % 2  # клетка 5 стадов
            img[hit] = np.where(check[hit][:, None] > 0, (138, 126, 132), (128, 117, 124))
            # плоская тень: видно, стоит он или висит
            z2 = np.full((S, S), 1e9, np.float32)
            for solid in [tri[front]] + ([boxes[0]] if boxes else []):
                flat = solid + self.SHADOW * (np.maximum(solid[..., 1:2], 0) / -self.SHADOW[1])
                m = len(flat)
                self._draw(flat, np.zeros((m, 3, 2)), np.ones(m), np.zeros((m, 3)), np.ones(m), np.ones((m, 2)), view, focal, S, z2, None)
            img[(z2 < 1e8) & hit] *= 0.72
            z[hit] = k[hit] + 0.05
        m = len(front)
        self._draw(tri[front], self.uv[front], self.kind[front], self.paint[front], shade, np.ones((m, 2)), view, focal, S, z, img)
        if boxes:
            self._draw(boxes[0], boxes[1], np.full(len(boxes[0]), 2), boxes[2], boxes[3], boxes[4], view, focal, S, z, img)
        if stage.water is not None:
            k, wet = plane(stage.water)
            wet &= k < z
            img[wet] = img[wet] * (1 - stage.murk) + np.array([46, 122, 134]) * stage.murk
            img[wet & (np.abs(k - z) < 0.25)] = (214, 232, 232)
        for m in marks:  # точка в осях файла и цвет: куда тянется рука, где упор
            q3 = np.asarray(m[0], float) * SCALE + np.asarray(offset, float) - view.eye
            mz = q3 @ view.f
            mx, my = int(S / 2 + q3 @ view.r / mz * focal), int(S / 2 - q3 @ view.u / mz * focal)
            img[max(0, my - 4):my + 5, max(0, mx - 4):mx + 5] = m[1]
        out = Image.fromarray(np.clip(img, 0, 255).astype("u1")).resize((size, size), Image.BOX)
        if label:
            write(out, label)
        return out


class Beauty:
    """Тот же кадр через Cycles: настоящие веса и материал Blender."""

    def __init__(self, model, stage=None, size=420, samples=8):
        import bpy
        from mathutils import Matrix
        self.bpy, self.Matrix, self.model, self.size = bpy, Matrix, model, size
        stage = stage or Set()
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.rig = load_rig(bpy, model.path)
        sc = self.sc = bpy.context.scene
        sc.render.engine = "CYCLES"
        sc.cycles.samples, sc.cycles.use_denoising, sc.cycles.max_bounces = samples, False, 2
        sc.render.threads_mode, sc.render.threads = "FIXED", 2
        sc.render.resolution_x = sc.render.resolution_y = size
        sc.view_settings.view_transform = "Standard"
        sc.render.use_persistent_data = True
        for m in bpy.data.materials:
            flat_material(m)
        self.rig.scale = (SCALE,) * 3
        self.rig.rotation_mode = "XYZ"
        w = bpy.data.worlds.new("w")
        sc.world = w
        w.use_nodes = True
        w.node_tree.nodes["Background"].inputs[0].default_value = (0.42, 0.42, 0.5, 1)
        if stage.floor:
            self._box("floor", (0, -0.05, 0), (160, 0.1, 160), (62, 56, 62))
        for i, (at, sz, col) in enumerate(stage.boxes):
            self._box(f"box{i}", at, sz, col)
        if stage.water is not None:
            self._box("water", (0, stage.water, 0), (120, 0.01, 120), (24, 96, 108), 0.55)
        light = bpy.data.lights.new("s", "SUN")
        light.energy, light.angle = 2.5, 0.2
        sun = bpy.data.objects.new("s", light)
        sun.rotation_euler = (0.8, 0.2, 0.6)
        sc.collection.objects.link(sun)
        self.cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
        sc.collection.objects.link(self.cam)
        sc.camera = self.cam
        self.poser = Poser(self.rig, model)

    def _box(self, name, at, size, color, alpha=1.0):
        bpy = self.bpy
        bpy.ops.mesh.primitive_cube_add(size=1, location=(at[0], -at[2], at[1]))
        o = bpy.context.object
        o.scale = (size[0], size[2], size[1])
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = tuple((c / 255) ** 2.2 for c in color) + (1,)
        b.inputs["Roughness"].default_value = 0.9
        b.inputs["Alpha"].default_value = alpha
        o.data.materials.append(m)

    def frame(self, q, t, view, stage=None, size=None, label=None, marks=(), offset=(0, 0, 0)):
        view, Matrix = View.of(view), self.Matrix
        self.rig.location = (offset[0], -offset[2], offset[1])
        self.poser.set(q, t)
        conv = lambda v: (v[0], -v[2], v[1])
        r, u, f = conv(view.r), conv(view.u), conv(-view.f)
        self.cam.matrix_world = Matrix([[r[i], u[i], f[i], conv(view.eye)[i]] for i in range(3)] + [[0, 0, 0, 1]])
        self.cam.data.angle = math.radians(view.fov)
        path = os.path.join(tempfile.gettempdir(), f"walrus_{os.getpid()}.png")
        self.sc.render.filepath = path
        self.bpy.ops.render.render(write_still=True)
        out = Image.open(path).convert("RGB")
        os.remove(path)
        if label:
            write(out, label)
        return out


def load_rig(bpy, path):
    bpy.ops.import_scene.gltf(filepath=path)
    for o in list(bpy.data.objects):
        if o.name.startswith("Icosphere"):
            bpy.data.objects.remove(o)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for track in rig.animation_data.nla_tracks if rig.animation_data else []:
        track.mute = True
    return rig


def flat_material(m):
    """Свет уже нарисован в текстуре: показываем её почти ровно, изнанку не показываем вовсе (контур — вывернутая оболочка)."""
    nt = m.node_tree
    out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
    em, tex = nt.nodes.new("ShaderNodeEmission"), [n for n in nt.nodes if n.type == "TEX_IMAGE"]
    src = em
    if tex:
        nt.links.new(tex[0].outputs[0], em.inputs[0])
        pb = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        pb.inputs["Roughness"].default_value = 1
        src = nt.nodes.new("ShaderNodeMixShader")
        src.inputs[0].default_value = 0.3
        nt.links.new(em.outputs[0], src.inputs[1])
        nt.links.new(pb.outputs[0], src.inputs[2])
    else:
        em.inputs[0].default_value = (0.004, 0.003, 0.006, 1)
    clear, geo, mix = (nt.nodes.new(k) for k in ("ShaderNodeBsdfTransparent", "ShaderNodeNewGeometry", "ShaderNodeMixShader"))
    nt.links.new(geo.outputs["Backfacing"], mix.inputs[0])
    nt.links.new(src.outputs[0], mix.inputs[1])
    nt.links.new(clear.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])


class Poser:
    """Ставит кости Blender в позу файла и читает обратно, где они оказались на самом деле."""

    TURN = np.array([[1.0, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1]])  # y вверх → z вверх

    def __init__(self, rig, model):
        import bpy
        from mathutils import Matrix
        self.bpy, self.Matrix, self.rig, self.model = bpy, Matrix, rig, model
        self.bones = [rig.pose.bones[n] for n in model.names]
        self.rest = np.array([np.array(b.bone.matrix_local) for b in self.bones])
        for b in self.bones:
            b.rotation_mode = "QUATERNION"

    def set(self, q, t):
        m = self.model
        if self.rig.animation_data:
            self.rig.animation_data.action = None
        rot, pos = m.fk(q, t)
        world = np.zeros((len(m.names), 4, 4))
        world[:, :3, :3], world[:, 3, 3] = qmat(rot), 1
        world[:, :3, 3] = pos - np.einsum("bij,bj->bi", world[:, :3, :3], m.restw)
        full = self.TURN @ world @ self.TURN.T @ self.rest
        for i, b in enumerate(self.bones):
            p = m.parent[i]
            local = np.linalg.inv(self.rest[i]) @ (self.rest[p] @ np.linalg.inv(full[p]) if p >= 0 else np.eye(4)) @ full[i]
            b.matrix_basis = self.Matrix(local.tolist())
        self.bpy.context.view_layer.update()

    def play(self, clip, time):
        """Клип автора средствами самого Blender: независимая проверка наших чисел."""
        a = next(a for a in self.bpy.data.actions if a.name.split("|")[-1] == clip)
        self.rig.animation_data.action = a
        if getattr(a, "slots", None):
            self.rig.animation_data.action_slot = a.slots[0]
        sc = self.bpy.context.scene
        f = time * sc.render.fps / sc.render.fps_base
        sc.frame_set(int(f), subframe=f - int(f))

    def read(self):
        """Места костей (оси файла) и повороты относительно покоя."""
        full = np.array([np.array(b.matrix) for b in self.bones])
        back = self.TURN.T @ full @ np.linalg.inv(self.rest) @ self.TURN
        return back[:, :3, :3], (self.TURN.T @ full)[:, :3, 3]


# ------------------------------------------------------------------ листы и ролики

def write(img, text):
    d = ImageDraw.Draw(img)
    for i, line in enumerate(text.split("\n")):
        d.text((7, 7 + 12 * i), line, fill=(20, 18, 24))
        d.text((6, 6 + 12 * i), line, fill=(255, 255, 255))


def sheet(frames, cols, path):
    w, h = frames[0].size
    rows = (len(frames) + cols - 1) // cols
    out = Image.new("RGB", (w * cols, h * rows), (30, 28, 34))
    for i, im in enumerate(frames):
        out.paste(im, (w * (i % cols), h * (i // cols)))
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    out.save(path)
    return path


def movie(frames, path, fps):
    """MP4 через ffmpeg или GIF: что попросили в имени файла."""
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    if path.endswith(".gif") or not shutil.which("ffmpeg"):
        path = os.path.splitext(path)[0] + ".gif"
        pal = [f.quantize(64, method=Image.FASTOCTREE, dither=Image.NONE) for f in frames]
        pal[0].save(path, save_all=True, append_images=pal[1:], duration=round(1000 / fps), loop=0)
        return path
    with tempfile.TemporaryDirectory() as d:
        for i, f in enumerate(frames):
            f.save(f"{d}/{i:04d}.png")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", str(fps), "-i", f"{d}/%04d.png", "-pix_fmt", "yuv420p", "-crf", "20", path], check=True)
    return path
