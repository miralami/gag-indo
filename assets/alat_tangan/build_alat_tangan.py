"""Build the tools a player holds: two hoes, a sickle, a watering can, a carried sack and a two-wheel tractor.

    blender --background --factory-startup --python assets/alat_tangan/build_alat_tangan.py

Writes textures/alat_tangan.png, alat_tangan.blend, alat_tangan.glb and boxes.json.
1 Blender unit = 1 stud. Hand tools: the origin is the middle of the right-hand grip, Z runs along the grip and +Y (Roblox -Z) points
away from the player. A MeshPart is centred on its own box, so Tool.Grip must lead from the mesh middle to this origin. `karung_pikul` has its origin on the shoulder.
`traktor_tangan` stands on z = 0 with its origin between the handle grips; its wheels are a second mesh around their own axle.
"""

import json
import math
import os
import random

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_src = os.path.join(HERE, "..", "village_set2", "build_village_set2.py")
_code = open(_src, encoding="utf-8").read().rstrip()
assert _code.endswith("\nmain()")
S2 = {"__file__": os.path.abspath(_src), "__name__": "set2"}
exec(compile(_code[: -len("main()")], _src, "exec"), S2)
globals().update({k: v for k, v in S2.items() if not k.startswith("__") and k not in ("HERE", "TEX", "main")})
S2["TEX"] = os.path.join(HERE, "textures")

(HAFT, CANE, STEEL, SACK, FLAT) = range(5)
(RED, GREEN, BLACK, CHROME, YELLOW, ROPE, BLUE, RUBBER, EDGE) = [(FLAT, q) for q in range(9)]


def rect(tile):
    q = None
    if isinstance(tile, tuple):
        tile, q = tile
    r, c = divmod(tile, 4)
    u0, v0, s = c * 0.25, r * 0.25, 0.25
    if q is not None:
        s = 0.0625
        u0, v0 = u0 + (q % 4) * s, v0 + (q // 4) * s
    pad = 3 / ATLAS
    return 0, u0 + pad, v0 + pad, s - 2 * pad, s - 2 * pad


S2["rect"] = rect


def steel():
    g = paint("8b9196", 0.85 + 0.3 * fbm(4, 18, 701))
    return mix(g, paint("7a4a2c"), step(0.58, 0.72, fbm(6, 6, 702)) * 0.55)


def cells():
    return [boards("b98246", 700, 2), bamboo(), steel(), burlap(),
            swatches(["c9302a", "3c8a46", "26282b", "c9d0d4", "e9b52e", "c8a064", "2f6db0", "1d1c1c", "e6ebee"] + ["ffffff"] * 7, 720, 0.12)]


def plate(m, pts, thick, normal, tile, edge=None):
    """A flat piece of metal: two faces and a rim."""
    n = Vector(normal).normalized() * thick / 2
    pts = [Vector(p) for p in pts]
    uv = [(i, j) for i, j in ((0, 0), (1, 0), (1, 1), (0, 1))] if len(pts) == 4 else None
    m.out([p + n for p in pts], tile, n, uvs=uv)
    m.out([p - n for p in pts], tile, -n, uvs=uv)
    mid = sum(pts, Vector()) / len(pts)
    for i, p in enumerate(pts):
        q = pts[(i + 1) % len(pts)]
        m.out([p + n, q + n, q - n, p - n], edge or tile, (p + q) / 2 - mid, uvs=[(0.1, 0.1), (0.9, 0.1), (0.9, 0.9), (0.1, 0.9)])


def hoe(shaft, head, band):
    m = Mesh()
    m.tube([(0, 0, -1.5), (0, 0.03, 0.6), (0, 0, 2.95)], [0.15, 0.14, 0.17], shaft, 6, vlen=2.5)
    if shaft == CANE:
        for z in (-0.9, 0.55, 1.7):
            m.lathe((0, 0.02, z), [(-0.05, 0.16), (0, 0.19), (0.05, 0.16)], shaft, 6, cap=False)
    m.box(-0.24, 0.24, -0.26, 0.3, 2.42, 2.82, band)
    # a broad blade leaning back toward the hands, sharp at the end
    plate(m, [(-0.42, 0.25, 2.72), (0.42, 0.25, 2.72), (0.62, 1.32, 2.3), (-0.62, 1.32, 2.3)], 0.09, (0, 0.37, 0.93), head)
    plate(m, [(-0.62, 1.32, 2.3), (0.62, 1.32, 2.3), (0.64, 1.56, 2.18), (-0.64, 1.56, 2.18)], 0.05, (0, 0.45, 0.9), EDGE)
    return m


def cangkul_bambu():
    return hoe(CANE, STEEL, ROPE)


def cangkul_baja():
    return hoe(HAFT, CHROME, RED)


def sabit():
    m = Mesh()
    m.tube([(0, 0, -0.55), (0, 0, 0.1), (0, 0, 0.6)], [0.17, 0.13, 0.15], HAFT, 6, vlen=1.5)
    m.lathe((0, 0, 0.55), [(0, 0.17), (0.16, 0.14)], CHROME, 6)
    path = []
    for i in range(8):  # crescent: spine and cutting edge on two arcs that meet at the tip
        t = i / 7
        a = math.radians(200 - 215 * t)
        c = V(0, 0.95, 1.35)
        w = 0.34 * math.sin(math.pi * min(1, 0.25 + 0.75 * (1 - t))) if i < 7 else 0.0
        out = V(0, math.cos(a), math.sin(a))
        path.append((c + out * 1.0, c + out * (1.0 - w - 0.02)))
    m.tube([(0, 0, 0.65), path[0][0].lerp(path[0][1], 0.5)], [0.09, 0.09], STEEL, 4)
    for (a0, b0), (a1, b1) in zip(path, path[1:]):
        for s in (-1, 1):
            o = V(s * 0.045, 0, 0)
            e0, e1 = a0.lerp(b0, 0.65), a1.lerp(b1, 0.65)
            m.out([a0 + o, a1 + o, e1 + o, e0 + o], STEEL, (s, 0, 0), uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
            m.out([e0 + o, e1 + o, b1, b0], EDGE, (s, 0, 0), uvs=[(0.1, 0.1), (0.9, 0.1), (0.9, 0.9), (0.1, 0.9)])
        mid = (a0 + a1) / 2 - V(0, 0.95, 1.35)
        m.out([a0 + V(0.045, 0, 0), a1 + V(0.045, 0, 0), a1 - V(0.045, 0, 0), a0 - V(0.045, 0, 0)], STEEL, mid, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    return m


def gembor():
    m = Mesh()
    c = V(0, 1.15, -0.75)
    m.lathe(c, [(0, 0.72), (0.12, 0.76), (1.25, 0.68), (1.4, 0.6)], GREEN, 10)
    for z in (0.2, 1.12):
        m.lathe(c + V(0, 0, z), [(0, 0.775 - z * 0.05), (0.1, 0.77 - z * 0.05)], YELLOW, 10, cap=False)
    m.lathe(c + V(0, 0, 1.4), [(0, 0.5), (0.02, 0.0)], BLACK, 8, cap=False)
    # vertical back handle in the fist, joined to the body above and below
    m.tube([(0, 0.55, 0.42), (0, 0.06, 0.48), (0, 0, 0.3), (0, 0, -0.3), (0, 0.08, -0.48), (0, 0.45, -0.5)], [0.1] * 6, YELLOW, 5)
    # carrying hoop on top, spout with a wide rose
    m.tube([(0, 0.6, 0.6), (0, 0.85, 1.1), (0, 1.45, 1.1), (0, 1.7, 0.6)], [0.08] * 4, YELLOW, 5)
    m.tube([(0, 1.75, -0.45), (0, 2.45, 0.1), (0, 3.0, 0.65)], [0.2, 0.15, 0.13], GREEN, 6)
    d = V(0, 0.7, 0.72).normalized()
    m.tube([V(0, 2.95, 0.6), V(0, 2.95, 0.6) + d * 0.32, V(0, 2.95, 0.6) + d * 0.4], [0.13, 0.4, 0.4], YELLOW, 8)
    return m


def karung_pikul():
    """A full sack lying across the right shoulder; it sags at both ends."""
    m, rng = Mesh(), random.Random(9)
    m.tube([(0, -1.75, 0.35), (0, -1.45, 0.5), (0, -0.7, 0.78), (0, 0.15, 0.85), (0, 1.0, 0.68), (0, 1.4, 0.5)],
           [0.3, 0.68, 0.82, 0.8, 0.72, 0.28], SACK, 9, vlen=3.0)
    m.tube([(0, 1.38, 0.5), (0, 1.5, 0.45)], [0.33, 0.33], ROPE, 7)
    m.tube([(0, 1.45, 0.47), (0, 1.85, 0.3)], [0.2, 0.42], SACK, 7, cap=True)
    for p in m.v:
        p.x *= 0.95
        p.z = max(0.0, p.z + rng.uniform(-0.02, 0.02))
    return m


AXLE = V(0, 3.6, 1.25)


def traktor_tangan():
    m = Mesh()
    m.box(-0.35, 0.35, 2.2, 6.0, 1.45, 1.8, RED)                                   # frame
    m.box(-0.5, 0.5, 3.1, 4.1, 0.85, 1.6, BLACK)                                   # gearbox on the axle
    m.tube([(-1.05, 3.6, 1.25), (1.05, 3.6, 1.25)], [0.14, 0.14], CHROME, 6)
    m.box(-0.75, 0.75, 4.2, 5.9, 1.8, 2.75, RED, top=0.92)                         # engine
    m.box(-0.6, 0.6, 4.35, 5.4, 2.75, 3.2, YELLOW, top=0.85)                       # tank
    m.lathe((0.25, 4.8, 3.2), [(0, 0.16), (0.14, 0.16)], BLACK, 6)
    m.box(-0.55, 0.55, 5.9, 6.1, 1.95, 2.65, CHROME)                               # radiator grille
    for i in range(4):
        m.box(-0.5, 0.5, 6.1, 6.14, 2.02 + i * 0.16, 2.1 + i * 0.16, BLACK, skip="b")
    m.tube([(-0.55, 5.1, 2.7), (-0.55, 5.1, 3.7), (-0.55, 4.75, 3.95)], [0.12, 0.12, 0.1], BLACK, 6)
    m.tube([(0.78, 4.9, 2.2), (0.95, 4.9, 2.2)], [0.55, 0.55], BLACK, 10)          # flywheel and belt cover
    m.box(0.76, 0.98, 3.5, 5.0, 1.35, 2.2, RED)
    m.lathe((0, 6.15, 2.3), [(0, 0.0)], CHROME, 6, cap=False)
    for s in (-1, 1):  # long handles, bent up to the hands, rubber grips
        m.tube([(s * 0.3, 3.4, 1.7), (s * 0.55, 2.0, 2.3), (s * 0.95, 0.5, 2.85), (s * 0.95, -0.1, 2.9)], [0.1] * 4, CHROME, 5)
        m.tube([(s * 0.95, 0.35, 2.87), (s * 0.95, -0.35, 2.91)], [0.15, 0.15], RUBBER, 6)
        m.tube([(s * 0.95, 0.75, 2.72), (s * 0.95, 0.15, 2.62)], [0.04, 0.04], RED, 4)
    m.beam((-0.72, 1.3, 2.55), (0.72, 1.3, 2.55), 0.13, CHROME)
    # plough behind the axle
    m.beam((0, 2.5, 1.5), (0, 1.9, 0.4), 0.2, BLACK)
    plate(m, [(-0.35, 2.2, 0.75), (0.35, 2.0, 0.75), (0.5, 1.75, 0.08), (0, 2.45, 0.02)], 0.08, (0, -1, 0.4), STEEL)
    for y in (6.3,):
        m.tube([(-0.7, y, 1.6), (0.7, y, 1.6)], [0.09, 0.09], CHROME, 5)
        for s in (-1, 1):
            m.beam((s * 0.3, 6.0, 1.6), (s * 0.3, y, 1.6), 0.12, CHROME)
    return m


def traktor_roda():
    """Both iron paddy wheels, centred on the axle; spin the part around X."""
    m = Mesh()
    for s in (-1, 1):
        x0, x1 = s * 1.0, s * 1.6
        for x in (x0, x1):
            m.torus((x, 0, 0), 1.08, 0.06, STEEL, axis="x", n=12, m=3)
        for i in range(12):
            a = TAU * i / 12
            d = V(0, math.cos(a), math.sin(a))
            m.beam(V(x0, 0, 0) + d * 1.14, V(x1, 0, 0) + d * 1.14, 0.06, STEEL, h=0.3)
        for i in range(6):
            a = TAU * i / 6
            d = V(0, math.cos(a), math.sin(a))
            m.beam(V((x0 + x1) / 2, 0, 0), V(x1 if i % 2 else x0, 0, 0) + d * 1.05, 0.08, STEEL, skip="du")
        m.tube([(x0 - s * 0.05, 0, 0), (x1 + s * 0.08, 0, 0)], [0.24, 0.24], RED, 7)
    return m


ITEMS = [(cangkul_bambu, 300), (cangkul_baja, 250), (sabit, 250), (gembor, 450), (karung_pikul, 250), (traktor_tangan, 700), (traktor_roda, 900)]
GRIPS = {
    "cangkul_bambu": {"right": [0, 0, 0], "left": [0, 1.3, 0]}, "cangkul_baja": {"right": [0, 0, 0], "left": [0, 1.3, 0]},
    "sabit": {"right": [0, 0, 0]}, "gembor": {"right": [0, 0, 0], "left": [0, 1.1, -1.15]},
    "karung_pikul": {"shoulder": [0, 0, 0], "right": [0, 0.75, -1.3]},
    "traktor_tangan": {"right": [0.95, 2.9, 0], "left": [-0.95, 2.9, 0], "axle": [0, AXLE.z, -AXLE.y]},
}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mats, stats = [make_atlas("alat_tangan", cells())], {}
    for fn, limit in ITEMS:
        name, mesh = fn.__name__, fn()
        make_object(name, mesh, mats, bpy.context.scene.collection)
        size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 2) for i in range(3)]
        stats[name] = {"tris": mesh.tris(), "size_xyz": size}
        print(f"ITEM {name} tris={mesh.tris()} limit={limit} {'OVER' if mesh.tris() > limit else 'ok'} size={size}")
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the player (Roblox); studs from each origin", "grips": GRIPS, "stats": stats}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "alat_tangan.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "alat_tangan.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
