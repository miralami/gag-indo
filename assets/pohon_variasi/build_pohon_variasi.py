"""All village trees with soft round leaves (daun.py), their second shapes, and light versions for the hills (issue #30).

    blender --background --factory-startup --python assets/pohon_variasi/build_pohon_variasi.py

Writes pohon_variasi.blend, pohon_variasi.glb and boxes.json. No new texture: the trees use plants.png of
village_set and the bananas alam.png of village_set2, so in Studio they share the textures already there.
The plain names replace the first trees of village_set, 2 and 3; `*_b`, `*_c` stand next to them; `*_jauh` replace them outside the village, far from every player.
The big banyan was judged good on 2026-12-23: same trunk and crown, only its leaves are new.
1 Blender unit = 1 stud, ground z = 0, origin = centre of the base.
"""

import json
import math
import os
import random
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import daun


def load(folder, script):
    """The functions of an earlier generator, without running it."""
    path = os.path.join(HERE, "..", folder, script)
    code = open(path, encoding="utf-8").read().rstrip()
    assert code.endswith("\nmain()")
    space = {"__file__": os.path.abspath(path), "__name__": folder}
    exec(compile(code[: -len("main()")], path, "exec"), space)
    daun.apply(space.get("S2", space))
    daun.apply(space)
    return type("Set", (), {k: staticmethod(v) if callable(v) else v for k, v in space.items() if not k.startswith("__")})


A = load("village_set", "build_village_set.py")
B = load("village_set2", "build_village_set2.py")
C = load("village_set3", "build_village_set3.py")
V, UP, TAU = A.V, A.UP, math.tau


def ground(m, height):
    """Exactly `height` tall, same scale on every axis, nothing under the ground."""
    k = height / max(p.z for p in m.v)
    for p in m.v:
        p *= k
        p.z = max(0.0, p.z)
    return m


# Coconut --------------------------------------------------------------------------------------
def palm(m, rng, foot, bend, tall, fronds, leaflets, reach, nut, thick=1.0):
    n = 12
    path = [foot + bend(i / n) + UP * tall * i / n for i in range(n + 1)]
    rad = [thick * (1.22 - 0.6 * min(1, i / n * 1.3) + (0.5 if i == 0 else 0)) * (1.1 if i % 2 else 0.94) for i in range(n + 1)]
    m.tube(path, rad, A.PALM, 6, vlen=9, smooth=False, cap=False)
    top = path[-1]
    m.blob(top + V(0, 0, 0.4), 1.1 * thick, A.BSTEM, (1, 1, 1.5))
    for i in range(4):
        a = TAU * i / 4 + 0.4
        m.blob(top + V(math.cos(a), math.sin(a), -0.55 - 0.3 * (i % 2)) * 1.1 * thick, 0.92 * thick, nut, (1, 1, 1.15), 0.04, rng, smooth=True)
    for i in range(fronds):
        a = TAU * i / fronds + rng.uniform(-0.2, 0.2)
        d = V(math.cos(a), math.sin(a), 0)
        s = V(-d.y, d.x, 0)
        high = i % 2 == 0
        far = reach * rng.uniform(0.9, 1.08) * (0.8 if high else 1.0)
        rise = far * (0.66 if high else 0.3)
        sag = rise * 0.7 if high else rise + far * rng.uniform(0.28, 0.42)

        def at(q):
            return top + UP * 0.8 + d * far * q + UP * (rise * 2.4 * q * (1 - q) + (rise - sag) * q * q)

        pts = [at(q / 3) for q in range(4)]
        for j in range(3):
            w0, w1 = 0.28 * (1 - j / 4), 0.28 * (1 - (j + 1) / 4)
            m.poly([pts[j] + s * w0, pts[j] - s * w0, pts[j + 1] - s * w1, pts[j + 1] + s * w1], A.BSTEM, 12, both=True)
        tile = A.FROND if i % 3 else A.LLIGHT if high else A.LMID
        for j in range(leaflets):
            q = 0.12 + 0.84 * j / leaflets
            fwd = (at(min(1, q + 0.03)) - at(q - 0.03)).normalized()
            ln = far * 0.37 * math.sin(math.pi * (0.15 + 0.75 * q)) + 0.4
            for side in (-1, 1):
                ld = (s * side * 0.85 + fwd * 0.55 - UP * rng.uniform(0.2, 0.5)).normalized()
                m.leaf(at(q), ld, UP, ln, far * 0.145, tile, fold=0.1, droop=0.16)


def kelapa():
    """The tall one of the village, with the bend of the first model."""
    m, rng = A.Mesh(), random.Random(33)
    palm(m, rng, V(0, 0, 0), lambda q: V(4.2 * q**1.8, 0, 0), 26.5, 11, 9, 11.0, A.COCO)
    return [ground(m, 32)]


def kelapa_b():
    """Leans far out and lifts its head again, the way palms do by the river."""
    m, rng = A.Mesh(), random.Random(71)
    palm(m, rng, V(-3.5, 0, 0), lambda q: V(9.5 * q**0.8 - 2.2 * q**3, 1.2 * math.sin(math.pi * q), 0), 21, 11, 8, 10.4, A.COCO)
    return [ground(m, 27)]


def kelapa_c():
    """Kelapa gading: short and straight, a young upright crown, yellow nuts."""
    m, rng = A.Mesh(), random.Random(72)
    palm(m, rng, V(0, 0, 0), lambda q: V(0.7 * q * q, 0, 0), 11.5, 10, 8, 9.2, A.BANANA, 1.05)
    return [ground(m, 18)]


# Banana ---------------------------------------------------------------------------------------
def banana_plant(m, rng, x, y, h, r, leaves, length, spin):
    top = V(x + rng.uniform(-0.4, 0.4), y + rng.uniform(-0.3, 0.3), h)
    m.tube([(x, y, 0), ((x + top.x) / 2, (y + top.y) / 2, h * 0.5), top], [r * 1.15, r * 0.82, r * 0.55], B.STEM, 7, vlen=5, cap=False)
    for j in range(leaves):
        young = j % 4 == 0
        B.banana_leaf(m, rng, top - V(0, 0, 0.5 + 0.2 * (j % 3)), spin + TAU * j / leaves + rng.uniform(-0.25, 0.25), 1.25 if young else rng.uniform(0.5, 0.95),
                      length * rng.uniform(0.92, 1.1), length * 0.5, B.BANANA, 0.55 if young else 1.0, segs=4)


def pisang_b():
    """One tall plant with a sucker beside it, no bunch."""
    m, rng = B.Mesh(), random.Random(73)
    banana_plant(m, rng, 0, 0, 9.4, 0.85, 8, 7.6, 0.3)
    banana_plant(m, rng, 1.9, -0.9, 4.0, 0.5, 5, 4.8, 1.1)
    B.banana_leaf(m, rng, V(0, 0, 7.6), 2.6, -0.55, 4.4, 1.15, B.DEADLEAF, 0.55, segs=4)
    return [ground(m, 13)]


def pisang_c():
    """A low young clump."""
    m, rng = B.Mesh(), random.Random(74)
    for x, y, h, r, n, ln in ((0, 0, 4.6, 0.6, 6, 5.6), (1.8, 0.7, 3.3, 0.5, 5, 4.6), (-1.6, 0.9, 2.6, 0.42, 4, 4.0)):
        banana_plant(m, rng, x, y, h, r, n, ln, x + 0.8)
    return [ground(m, 8.5)]


# Bamboo, mango, kapok ---------------------------------------------------------------------------
def one(parts):
    """Trunk and crown of a first model as one mesh: they share a texture."""
    m = parts[0]
    for other in parts[1:]:
        at, first = len(m.v), len(m.f)
        m.v += other.v
        m.f += [[i + at for i in f] for f in other.f]
        m.uv += other.uv
        m.smooth += other.smooth
        m.__dict__.setdefault("nrm", {}).update({k + first: v for k, v in getattr(other, "nrm", {}).items()})
    return [m]


def beringin():
    return one(A.banyan(True))


def beringin_kecil():
    return one(A.banyan(False))


def mangga():
    return one(A.mango())


def randu():
    return one(A.kapok())


def pisang2():
    return [B.pisang2()[0][1]]


def pagar_hidup():
    return [B.pagar_hidup()[0][1]]


def pot_bunga():
    return [B.pot_bunga()[0][1]]


def lapak_bunga():
    return [C.lapak_bunga()]


def bambu():
    return culms(random.Random(55), 12, V(0, 0, 0), 19.5, 6.5, (3.0, 5.2), 7, 20)


def bambu_b():
    """A thinner clump bowing to one side."""
    return culms(random.Random(75), 9, V(0.8, 0.2, 0), 16.5, 5, (2.5, 5), 7, 16)


def culms(rng, n, bow, tall, fall, leans, sprays, height):
    m = A.Mesh()
    for i in range(n):
        a = i * 2.39996
        r0 = 0.4 + 1.6 * math.sqrt((i + 0.5) / n)
        out = (V(math.cos(a), math.sin(a), 0) + bow).normalized()
        base, h, lean = V(math.cos(a) * r0, math.sin(a) * r0, 0), tall - fall * i / n + rng.uniform(-1, 1), rng.uniform(*leans)
        path = [base + out * lean * (j / 5) ** 2 + UP * h * (j / 5 - 0.07 * (j / 5) ** 3) for j in range(6)]
        r = rng.uniform(0.27, 0.38)
        m.tube(path, [r, r, r * 0.95, r * 0.85, r * 0.65, r * 0.25], A.CULM, 5, vlen=4.4, cap=False)
        for c in range(sprays):
            q = 1.0 if c == 0 else rng.uniform(0.42, 1.0)
            j = min(4, int(q * 5))
            az = rng.uniform(0, TAU)
            tip = path[j].lerp(path[j + 1], q * 5 - j) + V(math.cos(az), math.sin(az), 0) * rng.uniform(0.3, 1.5)
            for _ in range(6):
                ld = (V(math.cos(az), math.sin(az), 0) * 0.5 + A.rvec(rng) * 0.9 - UP * 0.45).normalized()
                tile = A.LDARK if q < 0.6 else A.LMID if rng.random() < 0.6 else A.LLIGHT
                m.leaf(tip + A.rvec(rng) * 0.4, ld, UP + A.rvec(rng) * 0.6, rng.uniform(1.8, 2.5), 0.62, tile, droop=0.22)
    return [ground(m, height)]


def mangga_b():
    """Forked low, wide and a little lopsided."""
    m, rng = A.Mesh(), random.Random(76)
    m.tube([(0, 0, 0), (0, 0, 0.8), (0, 0.1, 3.4)], [1.7, 1.15, 0.95], A.BARK, 8, flute=0.08, lobes=5, cap=False)
    spec = [(-4.6, 0.6, 9.4, 3.5), (-1.6, 3.9, 10.2, 3.3), (-1.4, -3.6, 9.6, 3.4), (-2.0, 0, 12.6, 3.5), (3.0, 2.4, 8.6, 3.1), (3.6, -2.0, 9.2, 3.3), (6.0, 0.6, 7.4, 2.6), (2.0, 0.2, 11.2, 3.2)]
    fork = [A.limb(m, (0, 0.1, 3), (side * 1.8, 0, 6.6), 0.8, 0.5, A.BARK, rng, 2, 6, 0.3)[-1] for side in (-1, 1)]
    for x, y, z, r in spec:
        A.limb(m, fork[x > 0], (x, y, z - 0.6), 0.42, 0.14, A.BARK, rng, 2, 4, 0.4)
        A.clump(m, rng, (x, y, z), r, 0.76, 46, 2.4, 1.15, tiles=(A.LDARK, A.LMANGO, A.LMID))
    return [ground(m, 15)]


def randu_b():
    """A younger kapok: two storeys and a pointed top."""
    m, rng = A.Mesh(), random.Random(77)
    m.tube([(0, 0, 0), (0, 0, 1), (0, 0, 3), (0.1, 0, 12), (0, 0, 25)], [2.0, 1.25, 0.95, 0.8, 0.25], A.PALE, 8, vlen=8, urep=2, cap=False)
    for z, reach, n, off in ((12.5, 7.4, 4, 0.3), (18.5, 5.6, 3, 1.0)):
        for i in range(n):
            a = TAU * i / n + off + rng.uniform(-0.15, 0.15)
            d = V(math.cos(a), math.sin(a), 0)
            end = d * reach + UP * (z + 0.9)
            m.tube([(0, 0, z), d * reach * 0.5 + UP * (z + 0.15), end], [0.42, 0.28, 0.1], A.PALE, 4, cap=False)
            A.clump(m, rng, end + UP * 0.3, 2.9, 0.44, 34, 2.1, 1.2)
            A.clump(m, rng, d * reach * 0.5 + UP * (z + 1.0), 1.9, 0.45, 10, 2.0, 1.1, core=False)
    A.clump(m, rng, (0, 0, 25), 2.6, 0.65, 34, 2.1, 1.2)
    return [ground(m, 26)]


# Far versions -----------------------------------------------------------------------------------
def kelapa_jauh():
    m, rng = A.Mesh(), random.Random(81)
    path = [V(4.2 * q**1.8, 0, 26 * q) for q in (0, 0.33, 0.66, 1)]
    m.tube(path, [1.35, 0.95, 0.8, 0.65], A.PALM, 4, vlen=9, smooth=False, cap=False)
    top = path[-1]
    m.blob(top, 1.6, A.COCO, (1, 1, 0.9))
    for i in range(10):
        a, high = TAU * i / 10, i % 2 == 0
        d = V(math.cos(a), math.sin(a), 0)
        s = V(-d.y, d.x, 0)
        far, rise = (8.6, 3.4) if high else (10.4, 0.8)
        spine = [top + UP * 0.8, top + d * far * 0.5 + UP * (rise + 1.4), top + d * far + UP * (rise - (1.6 if high else 4.6))]
        a0, a1, a2 = spine
        # an arch through the same three points, with a round end
        spine = [a0 * (1 - t) * (1 - 2 * t) + a1 * 4 * t * (1 - t) + a2 * t * (2 * t - 1) for t in (0, 0.36, 0.74, 1)]
        wide = [0.35, 1.7, 1.55, 0.5]
        tile = A.FROND if i % 3 else A.LMID
        for side in (-1, 1):  # two halves hanging from the midrib
            edge = [p + s * side * w - UP * w * 0.55 for p, w in zip(spine, wide)]
            for j in range(3):
                q, u = [spine[j], edge[j], edge[j + 1], spine[j + 1]], 0.5 + 0.5 * side
                uv = [(0.5, j / 3), (u, j / 3), (u, (j + 1) / 3), (0.5, (j + 1) / 3)]
                if (q[1] - q[0]).cross(q[2] - q[0]).z < 0:
                    q, uv = q[::-1], uv[::-1]
                m.face(q, uv, tile)
                m.face([p - UP * 0.05 for p in q[::-1]], uv[::-1], tile)
    return [ground(m, 30)]


def beringin_kecil_jauh():
    m, rng = A.Mesh(), random.Random(82)
    m.tube([(0, 0, 0), (0, 0, 9)], [2.6, 1.6], A.BARK, 5, cap=False)
    for i in range(5):
        a = TAU * i / 5
        A.clump(m, rng, (6.2 * math.cos(a), 6.2 * math.sin(a), 11.5 + (i % 2) * 1.4), 4.4, 0.72, 17, 4.4, 2.7)
    A.clump(m, rng, (0, 0, 16.4), 5.2, 0.72, 20, 4.8, 3.0)
    return [ground(m, 22)]


def mangga_jauh():
    m, rng = A.Mesh(), random.Random(83)
    m.tube([(0, 0, 0), (0, 0, 8)], [1.4, 0.8], A.BARK, 5, cap=False)
    for i in range(4):
        a = TAU * i / 4 + 0.4
        A.clump(m, rng, (4.2 * math.cos(a), 4.2 * math.sin(a), 9.6 + (i % 2)), 3.8, 0.78, 16, 3.9, 2.3, tiles=(A.LDARK, A.LMANGO, A.LMID))
    A.clump(m, rng, (0, 0, 13.4), 4.4, 0.8, 18, 4.0, 2.4, tiles=(A.LDARK, A.LMANGO, A.LMID))
    return [ground(m, 18)]


def bambu_jauh():
    m, rng = A.Mesh(), random.Random(84)
    for i in range(7):
        a = i * 2.39996
        out = V(math.cos(a), math.sin(a), 0)
        base, h = out * (0.5 + 0.25 * i), 18.5 - i
        tip = base + out * 3.4 + UP * h
        m.tube([base, base + out * 0.9 + UP * h * 0.6, tip], [0.42, 0.36, 0.15], A.CULM, 3, cap=False)
        for k, tile in ((0.55, A.LDARK), (0.78, A.LMID), (0.97, A.LLIGHT if i % 2 else A.LMID)):
            c = base.lerp(tip, k) + UP * 0.4
            for j in range(5):
                b = TAU * j / 5 + i + k * 9
                m.leaf(c + A.rvec(rng) * 0.9, V(math.cos(b), math.sin(b), rng.uniform(-0.9, 0.3)), UP + A.rvec(rng) * 0.6, 2.9, 1.15, tile)
    return [ground(m, 20)]


ITEMS = [(kelapa, 2100), (kelapa_b, 1900), (kelapa_c, 1800), (pisang2, 1900), (pisang_b, 1100), (pisang_c, 1200), (bambu, 3900), (bambu_b, 2800),
         (beringin, 10500), (beringin_kecil, 5100), (mangga, 6000), (mangga_b, 2700), (randu, 5800), (randu_b, 2500),
         (pagar_hidup, 4000), (pot_bunga, 1200), (lapak_bunga, 1300),
         (kelapa_jauh, 320), (beringin_kecil_jauh, 800), (mangga_jauh, 680), (bambu_jauh, 780)]
ALAM = ("pisang2", "pisang_b", "pisang_c", "pagar_hidup", "pot_bunga")  # these wear alam.png
# trunk: x, z (toward the front), width, height
TRUNKS = {"kelapa_b": (-2.6, 0, 1.8, 6), "kelapa_c": (0, 0, 1.8, 11), "pisang_b": (0, 0, 1.6, 6), "pisang_c": (0, 0, 1.4, 4), "bambu_b": (0, 0, 3.6, 9),
          "mangga_b": (0, 0, 2.2, 6), "randu_b": (0, 0, 2.2, 18), "kelapa_jauh": (0.3, 0, 1.8, 10), "beringin_kecil_jauh": (0, 0, 3.6, 9),
          "mangga_jauh": (0, 0, 2.2, 7), "bambu_jauh": (0, 0, 3.6, 9),
          # the first trees keep the trunks they always had (COLLIDERS in village_install.luau)
          "kelapa": (0, 0, 1.8, 14), "bambu": (0, 0, 4, 10), "beringin": (0, 0, 9, 14), "beringin_kecil": (0, 0, 4.5, 9),
          "mangga": (0, 0, 2.4, 7), "randu": (0, 0, 2.8, 20)}


def material(name, path):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = mat.use_backface_culling = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.85
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.abspath(path))
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    plants = material("plants", os.path.join(HERE, "..", "village_set", "textures", "plants.png"))
    alam = material("alam", os.path.join(HERE, "..", "village_set2", "textures", "alam.png"))
    bangunan = material("bangunan", os.path.join(HERE, "..", "village_set2", "textures", "bangunan.png"))
    desa = material("desa3", os.path.join(HERE, "..", "village_set3", "textures", "desa3.png"))
    stats = {}
    for fn, limit in ITEMS:
        name, m = fn.__name__, fn()[0]
        me = bpy.data.meshes.new(name)
        me.from_pydata(m.v, [], m.f)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for f in m.uv for uv in f for c in uv])
        if hasattr(m, "smooth"):
            me.polygons.foreach_set("use_smooth", m.smooth)
        if name == "pot_bunga":  # pots and plants, in the order of the first model
            used = sorted(set(m.mat))
            for i in used:
                me.materials.append((bangunan, alam)[B.rect(B.TALAS)[0] == i])
            me.polygons.foreach_set("material_index", [used.index(i) for i in m.mat])
        else:
            me.materials.append(desa if name == "lapak_bunga" else alam if name in ALAM else plants)
        me.update()
        daun.set_normals(me, getattr(m, "nrm", None))
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me))
        size = [round(max(p[i] for p in m.v) - min(p[i] for p in m.v), 1) for i in range(3)]
        tris = sum(len(f) - 2 for f in m.f)
        stats[name] = {"tris": tris, "size_xyz": size}
        print(f"ITEM {name} tris={tris} limit={limit} {'OVER' if tris > limit else 'ok'} size={size}")
    boxes = {k: [{"name": "trunk", "centre": [x, h / 2, z], "size": [w, h, w]}] for k, (x, z, w, h) in TRUNKS.items()}
    boxes["lapak_bunga"] = [{"name": "bed", "centre": [0, 0.38, 0], "size": [8.2, 0.75, 2.2]}]
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin", "colliders": boxes, "stats": stats}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "pohon_variasi.blend"), compress=True)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile(compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "pohon_variasi.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
