"""Things for yards and roadsides (issue #30, PR 4): a washing line, plants in old paint tins, a small vegetable bed, weeds.

    blender --background --factory-startup --python assets/halaman/build_halaman.py

Writes halaman.blend, halaman.glb and boxes.json. No new texture: plants.png and built.png of village_set.
1 Blender unit = 1 stud, ground z = 0, front = -y, origin = centre of the base.
"""

import json
import math
import os
import random

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
_src = os.path.join(HERE, "..", "pohon_variasi", "build_pohon_variasi.py")
_code = open(_src, encoding="utf-8").read().rstrip()
assert _code.endswith("\nmain()")
P = {"__file__": os.path.abspath(_src), "__name__": "pohon"}
exec(compile(_code[: -len("main()")], _src, "exec"), P)
SOIL = (80, 888, 28)  # pixels of plants.png: bark without a crack in it
RIPE = (430, 150, 30)  # the bright half of the red tile
A, V, UP, TAU, material = P["A"], P["V"], P["UP"], P["TAU"], P["material"]


def cloth(m, x, w, top, drop, tile, rng, sleeves=False):
    """A garment pegged to the line, its hem blown a little forward. Seen from both sides."""
    sway = rng.uniform(-0.5, 0.2)
    pts = [V(x - w / 2, 0, top), V(x - w / 2, sway, top - drop), V(x + w / 2, sway * 0.7, top - drop), V(x + w / 2, 0, top)]
    m.poly(pts, tile, 6, both=True)
    if sleeves:
        for s in (-1, 1):
            a = x + s * w / 2
            q = [V(a, 0, top), V(a, sway * 0.3, top - 0.9), V(a + s * 0.8, sway * 0.5, top - 1.3), V(a + s * 0.9, 0, top - 0.6)]
            m.poly(q if s < 0 else q[::-1], tile, 6, both=True)


def jemuran_baju():
    """Two crossed bamboo stands, one pole, and the week's washing."""
    m, rng = A.Mesh(), random.Random(101)
    for s in (-1, 1):
        for k in (-1, 1):
            m.tube([(s * 4.6, k * 1.2, 0), (s * 4.6, -k * 0.25, 6.5)], 0.14, A.PLANK, 5, cap=False)
    m.tube([(-5.4, 0, 5.95), (5.4, 0, 5.95)], 0.13, A.PLANK, 5)
    for x, w, drop, tile, sleeves in ((-3.4, 1.7, 2.3, A.RED, True), (-1.0, 1.5, 2.9, A.BLUE, False), (1.0, 1.6, 2.2, A.CREAM, True), (3.2, 2.0, 3.3, A.ORANGE, False)):
        cloth(m, x, w, 5.95, drop, tile, rng, sleeves)
    return [(m, "built")]


def tin(m, x, y, r, h, tile):
    m.tube([(x, y, 0), (x, y, h)], [r * 0.94, r], tile, 9, cap=False, smooth=False)
    m.tube([(x, y, h - 0.12), (x, y, h)], [r * 1.06, r * 1.06], A.CHROME, 9, cap=False, smooth=False)
    m.poly([V(x + r * math.cos(TAU * i / 9), y + r * math.sin(TAU * i / 9), h - 0.1) for i in range(9)], A.INK)


def pot_kaleng():
    """Three paint tins in a row: a croton, lidah mertua and a small chilli."""
    cans, green, rng = A.Mesh(), A.Mesh(), random.Random(102)
    tins = ((-1.9, 0, 0.75, 1.5, A.BLUE), (0.1, 0.25, 0.65, 1.2, A.RED), (1.9, -0.1, 0.7, 1.4, A.GREEN))
    for t in tins:
        tin(cans, *t)
    for i in range(12):
        a = i * 2.39996
        d = V(math.cos(a), math.sin(a), 0.5 + 0.11 * i)
        green.leaf(V(-1.9, 0, 1.4), d, UP, 1.5, 0.62, A.LLIGHT if i % 3 else A.LMID)
    for i in range(7):
        a = TAU * i / 7
        green.leaf(V(0.1 + 0.25 * math.cos(a), 0.25 + 0.25 * math.sin(a), 1.1), V(0.22 * math.cos(a), 0.22 * math.sin(a), 1), V(math.cos(a), math.sin(a), 0),
                   rng.uniform(1.7, 2.3), 0.42, A.LMANGO)
    chilli(green, rng, 1.9, -0.1, 1.3, 1.7)
    return [(cans, "built"), (green, "plants")]


def plain(m, first, patch):
    """Paint the faces from `first` on with a small even piece of a tile instead of the whole tile."""
    x0, y0, w = patch
    for f in range(first, len(m.f)):
        us, vs = [q[0] for q in m.uv[f]], [q[1] for q in m.uv[f]]
        su, sv = max(us) - min(us) or 1, max(vs) - min(vs) or 1
        m.uv[f] = [((x0 + (u - min(us)) / su * w) / 1024, 1 - (y0 + (v - min(vs)) / sv * w) / 1024) for u, v in m.uv[f]]


def chilli(m, rng, x, y, z, h):
    """Three twigs that arch away from one foot, leaves by turns left and right, bent red fruit hanging below them."""
    foot = V(x, y, z - 0.05)
    turn = rng.uniform(-0.3, 0.3)
    for k in range(3):
        a = turn + (0, math.pi, -math.pi / 2)[k]
        out = V(math.cos(a), math.sin(a), 0)
        wide, high = ((0.62, 0.8), (0.58, 0.74), (0.2, 1.0))[k]
        # quadratic arch: up first, then outward and level
        bend, end = foot + out * h * wide * 0.25 + UP * h * high * 0.85, foot + out * h * wide + UP * h * high

        def at(t):
            return foot.lerp(bend, t).lerp(bend.lerp(end, t), t)

        m.tube([at(0), at(0.45), at(0.75), at(1)], [0.055, 0.045, 0.035, 0.02], A.LMID, 3, cap=False)
        side = V(-out.y, out.x, 0)
        for q, t in enumerate((0.42, 0.62, 0.82, 1.0)):
            s = 1 if q % 2 else -1
            d = (at(t) - at(t - 0.1)).normalized() if t == 1 else side * s + out * 0.35 + UP * 0.45
            m.leaf(at(t), d, UP * 0.7 - V(0, 1, 0) * (0.9 if q % 2 else 0.5), h * 0.36, h * 0.22, A.LMID if (q + k) % 2 else A.LMANGO)
        for q, t in enumerate((0.6, 0.9)):
            p = at(t) + side * (0.09 if q else -0.09)
            n = h * rng.uniform(0.27, 0.34)
            r = h * 0.043
            first = len(m.f)
            m.tube([p, p + out * n * 0.09 - UP * n * 0.36, p + out * n * 0.06 - UP * n * 0.7, p - out * n * 0.1 - UP * n], [r * 0.8, r * 1.1, r * 0.8, 0.01], A.HIBIS, 3, cap=False)
            plain(m, first, RIPE)


def cassava(m, rng, x, y, z, h):
    """A thin ringed stem that forks at the top, red-brown leaf stalks, and hands of hanging fingers."""
    lean = V(rng.uniform(-0.25, 0.25), rng.uniform(-0.2, 0.2), 0)
    foot, top = V(x, y, z - 0.1), V(x, y, z + h) + lean
    fork = foot.lerp(top, 0.62)
    m.tube([foot, fork, top], [0.13, 0.1, 0.06], A.PALM, 5, cap=False)
    side = fork + V(0.55 * math.cos(x), 0.55 * math.sin(x), h * 0.3)
    m.tube([fork, side], [0.085, 0.05], A.PALM, 4, cap=False)
    for i in range(9):
        a = i * 2.39996 + x
        start = side if i % 3 == 2 else fork.lerp(top, 0.35 + 0.65 * i / 8)
        reach = 1.25 - 0.07 * i
        tip = start + V(math.cos(a) * reach, math.sin(a) * reach, 0.28 + 0.03 * i)
        stalk = tip - start
        m.leaf(start, stalk, UP, stalk.length * 1.05, 0.11, (A.FRUIT, 3), fold=0, droop=0)
        for k in range(5):
            b = a + (k - 2) * 0.62
            m.leaf(tip, V(math.cos(b), math.sin(b), -0.35), UP, 1.25 - 0.14 * abs(k - 2), 0.38, (A.LMANGO, A.LMID, A.LDARK)[i % 3])


def bed(m, rng, y, length, width, h):
    """A hoed ridge of soil: rounded, uneven, in a plain brown piece of the bark tile."""
    first, n = len(m.f), 8
    section = ((-0.5, 0), (-0.34, 0.72), (0, 1), (0.34, 0.72), (0.5, 0))
    rows = []
    for i in range(n + 1):
        end = 0.55 if i in (0, n) else 1
        lift = h * end * rng.uniform(0.85, 1.12)
        shift = rng.uniform(-0.08, 0.08)
        rows.append([V((i / n - 0.5) * length, y + shift + s * width * (0.8 if end < 1 else 1), max(0, t * lift)) for s, t in section])
    for a, b in zip(rows, rows[1:]):
        for k in range(4):
            m.poly([a[k], b[k], b[k + 1], a[k + 1]], A.BARK)
    m.poly(rows[0], A.BARK)
    m.poly(rows[-1][::-1], A.BARK)
    plain(m, first, SOIL)


def kebun_kecil():
    """A 10 x 6 bed: chillies in front, cassava behind, a low bamboo rail."""
    m, rng = A.Mesh(), random.Random(103)
    bed(m, rng, -1.5, 9.2, 1.9, 0.5)
    bed(m, rng, 1.4, 9.2, 2.1, 0.6)
    for i in range(3):
        chilli(m, rng, -3.0 + 3.0 * i, -1.5, 0.45, rng.uniform(1.8, 2.1))
    for i in range(3):
        cassava(m, rng, -3.0 + 3.0 * i, 1.4, 0.55, rng.uniform(3.3, 4.2))
    for x in (-5, 0, 5):
        m.tube([(x, -2.9, 0), (x, -2.9, 1.5)], 0.13, A.CULM, 5)
    m.tube([(-5.2, -2.9, 1.15), (5.2, -2.9, 1.2)], 0.1, A.CULM, 4)
    return [(m, "plants")]


def rumput_liar():
    """Knee-high weeds in three tufts, with a few yellow flowers."""
    m, rng = A.Mesh(), random.Random(104)
    for x, y, n, h in ((-1.6, 0.1, 13, 1.9), (0.5, -0.4, 15, 2.4), (2.1, 0.4, 10, 1.5)):
        for i in range(n):
            a = i * 2.39996
            d = V(math.cos(a), math.sin(a), rng.uniform(1.2, 2.6))
            m.leaf(V(x + 0.25 * math.cos(a), y + 0.25 * math.sin(a), 0), d, V(math.cos(a), math.sin(a), 0.2), h * rng.uniform(0.75, 1.1), 0.34,
                   (A.LLIGHT, A.LMID, A.BLEAF)[i % 3], droop=0.25)
        m.tube([(x, y, 0), (x + 0.2, y, h * 0.95)], 0.04, A.BSTEM, 3, cap=False)
        m.blob((x + 0.2, y, h), 0.22, A.YELLOW, (1, 1, 0.6))
    return [(m, "plants")]


ITEMS = [(jemuran_baju, 250), (pot_kaleng, 640), (kebun_kecil, 2200), (rumput_liar, 340)]
COLLIDERS = {"jemuran_baju": [{"name": "stand", "centre": [s * 4.6, 3.2, 0], "size": [0.5, 6.4, 1.6]} for s in (-1, 1)]}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mats = {k: material(k, os.path.join(HERE, "..", "village_set", "textures", k + ".png")) for k in ("plants", "built")}
    stats = {}
    for fn, limit in ITEMS:
        name, parts = fn.__name__, fn()
        me = bpy.data.meshes.new(name)
        vs, fs, uv, smooth, index = [], [], [], [], []
        for i, (m, atlas) in enumerate(parts):
            fs += [[k + len(vs) for k in f] for f in m.f]
            vs += [V(p.x, p.y, max(0.0, p.z)) for p in m.v]
            uv += m.uv
            smooth += m.smooth
            index += [i] * len(m.f)
            me.materials.append(mats[atlas])
        me.from_pydata(vs, [], fs)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for f in uv for p in f for c in p])
        me.polygons.foreach_set("use_smooth", smooth)
        me.polygons.foreach_set("material_index", index)
        me.update()
        first, faces = 0, {}
        for m, _ in parts:
            faces.update({k + first: v for k, v in getattr(m, "nrm", {}).items()})
            first += len(m.f)
        P["daun"].set_normals(me, faces)
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me))
        size = [round(max(p[i] for p in vs) - min(p[i] for p in vs), 1) for i in range(3)]
        tris = sum(len(f) - 2 for f in fs)
        stats[name] = {"tris": tris, "size_xyz": size}
        print(f"ITEM {name} tris={tris} limit={limit} {'OVER' if tris > limit else 'ok'} size={size}")
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin", "colliders": COLLIDERS, "stats": stats}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "halaman.blend"), compress=True)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile(compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "halaman.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
