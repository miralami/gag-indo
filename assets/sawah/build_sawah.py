"""Young and green rice, sluice gate, river stones, scarecrow with tin cans, and the waterfall (issue #30, PR 3).

    blender --background --factory-startup --python assets/sawah/build_sawah.py

Writes sawah.blend, sawah.glb and boxes.json. No new texture: plants.png and built.png of village_set.
1 Blender unit = 1 stud, ground z = 0, front = -y, origin = centre of the base. The ripe rice is `padi_petak` of village_set.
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
A, V, UP, TAU, material = P["A"], P["V"], P["UP"], P["TAU"], P["material"]
STREAK = A.CHROME  # grey-white streaks: falling water once the bands run downward
FALL = 28  # plan.water.waterfall.height


def blades(rows, per_row, low, high, wide, lean, v0, v1, seed):
    """12 x 12 rice patch like padi_petak: the texture runs green to gold, so a lower slice of it is younger rice."""
    rng, m = random.Random(seed), A.Mesh()
    m.poly([(-6, -6, 0.05), (6, -6, 0.05), (6, 6, 0.05), (-6, 6, 0.05)], A.BARK if rows < 5 else A.LDARK, 12)
    for r in range(rows):
        y = -6 + 12 * (r + 0.5) / rows
        for side in (-1, 1):
            for k in range(per_row):
                cx = -6 + 12 * (k + 0.5) / per_row + rng.uniform(-0.2, 0.2) + (0.25 if side > 0 else -0.25)
                x0, x1 = max(-6.0, cx - wide / 2), min(6.0, cx + wide / 2)
                h = rng.uniform(low, high)
                tip = V(max(-6, min(6, cx + rng.uniform(-0.4, 0.4))), y + side * rng.uniform(lean * 0.4, lean), h)
                p0, p1 = V(x0, y + side * 0.1, 0.05), V(x1, y + side * 0.1, 0.05)
                u = rng.uniform(0, 0.6)
                uv = [(u, v0), (u + 0.4, v0), (u + 0.2, v1)]
                m.face([p0, p1, tip], uv, A.RICE)
                m.face([p - V(0, 0.03, 0) for p in (p1, p0, tip)], [uv[1], uv[0], uv[2]], A.RICE)
    return m


def padi_muda():
    """Seedlings in rows, mud showing between them."""
    return blades(4, 9, 0.8, 1.15, 0.8, 0.6, 0.2, 0.36, 91)


def padi_hijau():
    return blades(5, 11, 1.6, 2.0, 1.4, 1.0, 0.02, 0.37, 92)


def pintu_air():
    """Sluice across a 10-stud channel: two stone piers, a wooden gate half raised, a wheel to lift it."""
    m = A.Mesh()
    for s in (-1, 1):
        m.box((s * 5.2, 0, -1.2), (1.6, 2.4, 9.4), A.CONC)
        m.box((s * 5.2, 0, 3.65), (2.0, 2.8, 0.4), A.CONC)
        m.box((s * 3.9, 0, 3.2), (0.5, 0.7, 7.0), A.DWOOD)
    m.box((0, 0, 6.5), (9.2, 0.9, 0.7), A.DWOOD)
    m.box((0, 0, 0.4), (7.4, 0.35, 4.6), A.BLUE)
    for z in (-1.0, 1.8):
        m.box((0, -0.25, z), (7.4, 0.2, 0.5), A.DWOOD)
    m.tube([(0, 0, 2.6), (0, 0, 7.6)], 0.16, A.CHROME, 6)
    for i in range(8):
        a, b = TAU * i / 8, TAU * (i + 1) / 8
        m.tube([(1.1 * math.cos(a), 1.1 * math.sin(a), 7.3), (1.1 * math.cos(b), 1.1 * math.sin(b), 7.3)], 0.14, A.RED, 4, cap=False)
    m.box((0, 0, 7.3), (2.2, 0.2, 0.15), A.RED)
    m.box((0, 0, 7.3), (0.2, 2.2, 0.15), A.RED)
    m.box((0, 2.0, 3.75), (12.0, 1.8, 0.25), A.PLANK)  # a plank to stand on while turning it
    return m


def stone(m, rng, x, y, z, r, flat):
    m.blob((x, y, z), r, A.CONC, (1.15, 0.95, flat), 0.2, rng, 1 if r > 1.6 else 0)


def batu_besar():
    m, rng = A.Mesh(), random.Random(93)
    stone(m, rng, 0, 0, 0.6, 2.4, 0.72)
    stone(m, rng, 2.9, 0.8, 0.3, 1.3, 0.7)
    stone(m, rng, -2.4, 1.2, 0.2, 1.1, 0.75)
    stone(m, rng, 0.8, -2.2, 0.1, 0.9, 0.7)
    return m


def batu_kecil():
    m, rng = A.Mesh(), random.Random(94)
    for x, y, r in ((0, 0, 1.35), (1.9, 0.5, 0.95), (-1.6, 0.7, 0.85), (0.5, -1.5, 0.7)):
        stone(m, rng, x, y, 0.35, r, 0.72)
    return m


def orang_orangan():
    """Scarecrow in a checked shirt and a straw hat, with a line of tin cans to rattle on either side."""
    m = A.Mesh()
    m.box((0, 0, 3.0), (0.35, 0.35, 6.0), A.DWOOD)
    m.box((0, 0, 4.7), (5.4, 0.3, 0.3), A.DWOOD)
    m.box((0, 0, 4.0), (1.9, 0.9, 2.4), A.RED, taper=1.1)
    for s in (-1, 1):
        m.box((s * 1.7, 0, 4.7), (1.7, 0.75, 0.75), A.RED)
        m.box((s * 0.5, 0, 2.3), (0.8, 0.7, 1.3), A.BLUE)
        m.box((s * 2.75, 0, 4.7), (0.5, 0.5, 0.5), A.RATTAN)
    m.box((0, 0, 5.9), (1.1, 1.0, 1.2), A.CREAM, taper=0.9)
    for x in (-0.25, 0.25):
        m.box((x, -0.5, 6.0), (0.16, 0.06, 0.2), A.INK)
    m.box((0, -0.5, 5.65), (0.5, 0.06, 0.1), A.INK)
    m.tube([(0, 0, 6.35), (0, 0, 6.5), (0, 0, 7.4)], [1.7, 1.6, 0.05], A.RATTAN, 10, cap=False, smooth=False)
    m.tube([(0, 0, 6.34), (0, 0, 6.33)], [0.02, 1.7], A.RATTAN, 10, cap=False, smooth=False)
    for s in (-1, 1):
        m.box((s * 10, 0, 2.3), (0.3, 0.3, 4.6), A.PLANK)
        line = [V(s * (2.7 + 7.3 * t), 0, 4.6 - 1.4 * math.sin(math.pi * t) * 0.6) for t in (0, 0.25, 0.5, 0.75, 1)]
        m.tube(line, 0.05, A.INK, 3, cap=False)
        for p, c in zip(line[1:4], (A.CHROME, A.RED, A.CHROME)):
            m.tube([p - UP * 0.95, p - UP * 0.15], 0.28, c, 6)
    return m


def air_terjun():
    """The sheet of water over the rock face, the foam at its foot and the rocks that frame it."""
    m, rng = A.Mesh(), random.Random(95)
    # back is +y: the stream reaches the lip at y = 9, the pool lies in front
    path = [(12, FALL - 0.5), (7, FALL - 0.3), (3.2, FALL - 1.6), (0.2, FALL - 6), (-1.4, FALL * 0.5), (-2.4, 4), (-3.0, -1.6)]
    for part, (cx, wide, push) in enumerate(((0, 7.6, 0), (-1.9, 2.6, -0.5), (2.1, 2.0, -0.7))):
        cols = 4 if part == 0 else 1
        for j in range(len(path) - 1):
            (y0, z0), (y1, z1) = path[j], path[j + 1]
            k0, k1 = 1 + 0.05 * j, 1 + 0.05 * (j + 1)
            for i in range(cols):
                a, b = cx - wide / 2 + wide * i / cols, cx - wide / 2 + wide * (i + 1) / cols
                bulge = lambda x: push - 0.5 * math.cos(x * 1.9 + part)
                q = [V(a * k0, y0 + bulge(a), z0), V(a * k1, y1 + bulge(a), z1), V(b * k1, y1 + bulge(b), z1), V(b * k0, y0 + bulge(b), z0)]
                # u of the picture runs down the fall, v across it: streaks
                va, vb = 0.55 + 0.42 * i / cols, 0.55 + 0.42 * (i + 1) / cols
                ua, ub = (j % 2) * 0.5, (j % 2) * 0.5 + 0.5
                if part:
                    va, vb = 0.62, 0.78
                m.face(q, [(ua, va), (ub, va), (ub, vb), (ua, vb)], STREAK, True)
    for i in range(7):  # foam
        a = math.pi * i / 6
        m.blob((4.6 * math.cos(a), -3.4 - 1.6 * math.sin(a), -0.9), rng.uniform(1.0, 1.5), A.CREAM, (1.2, 1, 0.5), 0.15, rng)
    for s in (-1, 1):
        # slabs sunk in the rock face, uneven on the two sides, and a heap at the foot
        slabs = ((8.5, FALL - 1.2, 3.4, 0.7), (4.8, FALL * 0.62, 4.4, 1.5), (2.4, FALL * 0.2, 4.2, 1.2)) if s < 0 else ((8.0, FALL - 2.4, 3.8, 1.0), (3.6, FALL * 0.4, 4.8, 1.7))
        for y, z, r, tall in slabs:
            m.blob((s * (4.6 + r * 0.72), y, z), r, A.CONC, (0.95, 0.8, tall), 0.18, rng, 1)
        for x, y, r in ((6.4, -3.2, 2.1), (8.8, -1.2, 1.6), (6.0, -6.2, 1.2)):
            m.blob((s * x + rng.uniform(-0.5, 0.5), y, -0.3), r, A.CONC, (1.15, 1, 0.75), 0.2, rng, 0)
    m.blob((0.8, -0.2, FALL * 0.33), 1.5, A.CONC, (1.2, 0.9, 0.7), 0.2, rng)
    return m


ITEMS = [(padi_muda, 160, "plants"), (padi_hijau, 240, "plants"), (pintu_air, 400, "built"), (batu_besar, 200, "built"), (batu_kecil, 100, "built"),
         (orang_orangan, 500, "built"), (air_terjun, 1300, "built")]
COLLIDERS = {
    "pintu_air": [{"name": "pier", "centre": [s * 5.2, -0.6, 0], "size": [1.6, 8.6, 2.4]} for s in (-1, 1)]
    + [{"name": "gate", "centre": [0, 1.5, 0], "size": [7.8, 7, 0.9]}, {"name": "plank", "centre": [0, 3.75, -2], "size": [12, 0.25, 1.8]}],
    "batu_besar": [{"name": "stone", "centre": [0, 0.7, 0], "size": [4.2, 2.8, 3.6]}],
    "orang_orangan": [{"name": "body", "centre": [0, 3, 0], "size": [1.6, 6, 0.9]}],
}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mats = {k: material(k, os.path.join(HERE, "..", "village_set", "textures", k + ".png")) for k in ("plants", "built")}
    stats = {}
    for fn, limit, atlas in ITEMS:
        name, m = fn.__name__, fn()
        me = bpy.data.meshes.new(name)
        me.from_pydata(m.v, [], m.f)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for f in m.uv for uv in f for c in uv])
        me.polygons.foreach_set("use_smooth", m.smooth)
        me.materials.append(mats[atlas])
        me.update()
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me))
        size = [round(max(p[i] for p in m.v) - min(p[i] for p in m.v), 1) for i in range(3)]
        tris = sum(len(f) - 2 for f in m.f)
        stats[name] = {"tris": tris, "size_xyz": size}
        print(f"ITEM {name} tris={tris} limit={limit} {'OVER' if tris > limit else 'ok'} size={size}")
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin", "colliders": COLLIDERS, "stats": stats}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "sawah.blend"), compress=True)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile(compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "sawah.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
