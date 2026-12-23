"""Build Warung Bu Tini: a small painted shophouse with a wide counter, a canopy and a bench to gossip on.

    blender --background --factory-startup --python assets/warung_tini/build_warung_tini.py

Writes textures/warung_tini.png, warung_tini.blend, warung_tini.glb and boxes.json.
1 Blender unit = 1 stud, ground z = 0, front faces -Y, origin = centre of the 32 x 32 footprint. One 1024 px atlas.
Stall helpers come from assets/pasar_dalam, the mesh builder from assets/village_set2.
"""

import json
import math
import os
import random

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
_src = os.path.join(HERE, "..", "pasar_dalam", "build_pasar_dalam.py")
_code = open(_src, encoding="utf-8").read().rstrip()
assert _code.endswith("\nmain()")
S = {"__file__": os.path.abspath(_src), "__name__": "dalam"}
exec(compile(_code[: -len("main()")], _src, "exec"), S)
globals().update({k: v for k, v in S.items() if not k.startswith("__") and k not in ("HERE", "main", "cells")})
S["S2"]["TEX"] = os.path.join(HERE, "textures")

# Cells of the market atlas that a warung does not need hold its own walls instead.
ROOF, WALL, GEDEKW, SHUTTER, BOARDW, FLOORT = REDTARP, SACKC, WETFLOOR, FISHC, BATIK, HEAP


def wall_paint():
    """Faded turquoise above, a darker dado below, rain streaks between."""
    u, v = grid()
    g = paint("7cc4b4", 0.94 + 0.12 * fbm(6, 6, 601))
    g = mix(g, paint("2f7a70"), (v < 0.27) * 1.0)
    g = mix(g, paint("f1e7cd"), ((v > 0.27) & (v < 0.295)) * 1.0)
    g = mix(g, paint("e9e2cf"), step(0.62, 0.72, fbm(7, 6, 602)) * 0.7)
    return mix(g, paint("5f6d60"), step(0.55, 0.8, fbm(24, 2, 603)) * step(0.4, 1.0, v) * 0.3)


def shutter():
    u, v = grid()
    n = np.abs((u * 6) % 1 - 0.5)
    g = paint("d98f3a", 0.88 + 0.2 * fbm(12, 3, 611))
    return mix(g, paint("6a4120"), step(0.44, 0.49, n) * 0.9)


def cells():
    return [boards("a9763f", 100, 6), boards("6e4a30", 102, 4), seng("a3a7a2", "9a5a30", 110, 0.38), terpal("2f68a8", 140),
            genteng(), wall_paint(), tiles(), anyaman("cfa762", "a97f45", 120), goods(), signwood(), greens(), shutter(),
            swatches(S["_A"]), swatches(S["_B"], 207), paint("b4583c", 0.9 + 0.2 * fbm(8, 8, 621)), anyaman("d8b878", "b58c50", 121)]


ITEM = "warung_tini"
WX, Y0, Y1, WH, FL = 11.5, -2.0, 11.0, 11.0, 0.5  # body half width, front and back wall, wall height, floor


def body(m):
    m.box(-WX - 0.6, WX + 0.6, -10.5, Y1 + 0.5, 0, FL, FLOORT, skip="d", cell=4.0)
    collide(ITEM, -WX - 0.6, WX + 0.6, -10.5, Y1 + 0.5, 0, FL, "lantai")
    t = 0.5
    # back and side walls; the wall cell is one wall high
    fit = (8.0, WH - FL)
    for x0, x1, y0, y1 in ((-WX, WX, Y1 - t, Y1), (-WX, -WX + t, Y0, Y1 - t), (WX - t, WX, Y0, Y1 - t)):
        m.box(x0, x1, y0, y1, FL, WH, WALL, cell=fit, skip="d")
        collide(ITEM, x0, x1, y0, y1, 0, WH, "dinding")
    # front: serving hatch x -9.5..3.0, door x 5.4..10.4 (5 x 9.5)
    for x0, x1, z0, z1 in ((-WX, -9.5, FL, WH), (3.0, 5.4, FL, WH), (10.4, WX, FL, WH), ):
        m.box(x0, x1, Y0, Y0 + t, z0, z1, WALL, cell=fit, skip="d" if z0 < 1 else "")
        collide(ITEM, x0, x1, Y0, Y0 + t, z0, z1, "dinding")
    for x0, x1, z0 in ((-9.5, 3.0, 9.4), (5.4, 10.4, FL + 9.5)):  # plain plank lintels
        m.box(x0, x1, Y0, Y0 + t, z0, WH, WOOD, cell=5.0)
        collide(ITEM, x0, x1, Y0, Y0 + t, z0, WH, "dinding")
    for x in (5.25, 10.55):
        m.box(x - 0.2, x + 0.2, Y0 - 0.15, Y0 + 0.7, FL, FL + 9.6, DARK, skip="d")
    m.box(5.05, 10.75, Y0 - 0.15, Y0 + 0.7, FL + 9.5, FL + 9.9, DARK)
    m.box(10.5, 10.75, Y0 + 0.6, Y0 + 5.2, FL, FL + 9.4, SHUTTER, fit="rl")  # door standing open, inward
    # hatch: frame, and the shutter boards stacked aside
    m.box(-9.8, -9.4, Y0 - 0.15, Y0 + 0.7, 3.9, 9.6, DARK)
    m.box(2.9, 3.3, Y0 - 0.15, Y0 + 0.7, 3.9, 9.6, DARK)
    for i in range(4):
        m.box(3.45 + i * 0.3, 3.68 + i * 0.3, Y0 - 1.0 + i * 0.12, Y0 - 0.1, FL, 8.4, SHUTTER, fit="f", skip="d")
    # gable roof, ridge along X, tiles both sides and a woven ceiling under it
    ez, rz, ye0, ye1, ym = WH - 0.2, 18.6, Y0 - 1.8, Y1 + 1.8, (Y0 + Y1) / 2
    xe = WX + 1.6
    for ya in (ye0, ye1):
        q = [V(-xe, ya, ez), V(xe, ya, ez), V(xe, ym, rz), V(-xe, ym, rz)]
        m.out(q, ROOF, (0, ya - ym, 8), cell=7.0)
        m.out([p - UP * 0.35 for p in q], DARK, (0, ym - ya, -8), cell=7.0)
        m.beam((-xe, ya, ez - 0.15), (xe, ya, ez - 0.15), 0.4, DARK)
    for s in (-1, 1):
        m.out([(s * WX, Y0, WH), (s * WX, Y1, WH), (s * WX, ym, rz - 1.0)], GEDEKW, (s, 0, 0), cell=5.0)
        for ya in (ye0, ye1):
            m.beam((s * xe, ya, ez), (s * xe, ym, rz), 0.35, DARK, h=0.6)
    m.beam((-xe - 0.2, ym, rz + 0.1), (xe + 0.2, ym, rz + 0.1), 0.9, FLOORT, h=0.55)
    m.poly([(-WX, Y1, WH - 0.05), (WX, Y1, WH - 0.05), (WX, Y0, WH - 0.05), (-WX, Y0, WH - 0.05)], GEDEKW, 5.0)


def canopy(m):
    """Zinc sheets on bamboo-coloured posts over the bench; the edge is 9.6 high."""
    a, b, c, d = V(-12.6, -11.2, 9.6), V(12.6, -11.2, 9.6), V(12.6, Y0 - 0.1, 11.3), V(-12.6, Y0 - 0.1, 11.3)
    m.poly([a, b, c, d], ZINC, 6.0)
    m.poly([p - UP * 0.1 for p in (d, c, b, a)], ZINC, 6.0)
    for x in (-12, 3.9, 12):
        m.beam((x, -11.0, 9.45), (x, Y0, 11.1), 0.3, DARK, skip="fb")
        m.box(x - 0.25, x + 0.25, -10.9, -10.4, 0, 9.5, WOOD, skip="d")
        collide(ITEM, x - 0.25, x + 0.25, -10.9, -10.4, 0, 9.5, "tiang")
    m.beam((-12.4, -10.65, 9.4), (12.4, -10.65, 9.4), 0.35, DARK)
    # half of the front is shaded by a tarp tied to the edge
    m.out([(4.6, -11.2, 9.4), (12.2, -11.2, 9.4), (12.4, -12.6, 6.9), (4.4, -12.6, 6.9)], BLUETARP, (0, -1, 0.5), uvs=[(0, 1), (1, 1), (1, 0), (0, 0)])
    m.out([(4.6, -11.15, 9.35), (12.2, -11.15, 9.35), (12.4, -12.55, 6.85), (4.4, -12.55, 6.85)], BLUETARP, (0, 1, -0.5), uvs=[(0, 1), (1, 1), (1, 0), (0, 0)])
    # the blank name board stands on the canopy edge
    m.box(-9.2, 9.2, -11.35, -11.0, 10.3, 13.1, ("A", 0))
    m.box(-8.9, 8.9, -11.42, -11.35, 10.55, 12.85, BOARDW, skip="b", fit="f")
    for x in (-8, 8):
        m.beam((x, -11.0, 12.6), (x, -7.5, 10.4), 0.2, DARK, skip="fb")
    BOARDS.append({"item": ITEM, "centre": [0, 11.7, 11.5], "size": [17.4, 2.1], "facing": "+Z"})


def shop(m, rng):
    # counter in the hatch with a glass case of snacks
    m.box(-9.4, 2.9, Y0 - 1.5, Y0 + 0.9, FL, 3.7, GOODS, skip="d", cell=4.0)
    m.box(-9.6, 3.1, Y0 - 1.8, Y0 + 1.1, 3.7, 4.0, WOOD, cell=5.0)
    collide(ITEM, -9.6, 3.1, Y0 - 1.8, Y0 + 1.1, 0, 4.0, "meja")
    top = 4.0
    x0, x1, ya, yb = -9.0, -4.6, Y0 - 1.5, Y0 + 0.3
    for x in (x0, x1):
        for y in (ya, yb):
            m.box(x - 0.08, x + 0.08, y - 0.08, y + 0.08, top, top + 2.5, ("A", 6), skip="ud")
    for z in (top + 0.02, top + 1.2, top + 2.45):
        m.box(x0 - 0.1, x1 + 0.1, ya - 0.1, yb + 0.1, z, z + 0.1, ("A", 6) if z < 6 else WOOD)
    for j, z in enumerate((top + 0.12, top + 1.3)):  # trays of gorengan, kue and buns
        for i in range(3):
            x = x0 + 0.75 + i * 1.45
            m.box(x - 0.62, x + 0.62, ya + 0.1, yb - 0.1, z, z + 0.08, ("A", 1), skip="d")
            for k in range(6):
                q = (x - 0.38 + 0.38 * (k % 3), ya + 0.5 + 0.75 * (k // 3), z + 0.22)
                m.rbox(q, (0.34, 0.5, 0.26), [("A", 13), ("A", 14), ("B", 2), ("A", 10), ("B", 8), ("A", 1)][(i + j * 3) % 6], k * 0.4, skip="d")
    # tin of kerupuk, sweet jars, kettle and glasses
    m.box(-3.9, -2.5, Y0 - 1.3, Y0 + 0.1, top, top + 2.0, ("A", 0), skip="d")
    m.tube([(-3.2, Y0 - 1.29, top + 1.0), (-3.2, Y0 - 1.36, top + 1.0)], 0.52, ("A", 7), 10)
    m.box(-3.95, -2.45, Y0 - 1.35, Y0 + 0.15, top + 2.0, top + 2.2, ("A", 6), skip="d")
    for i in range(3):
        m.lathe((-1.7 + i * 1.05, Y0 - 1.0, top), [(0, 0.42), (0.9, 0.42)], ("A", (2, 14, 3)[i]), 8, cap=False)
        m.lathe((-1.7 + i * 1.05, Y0 - 1.0, top + 0.9), [(0, 0.46), (0.18, 0.42)], ("A", 0), 8)
    m.lathe((2.1, Y0 - 0.8, top), [(0, 0.55), (0.5, 0.6), (0.95, 0.25), (1.1, 0.08)], ("A", 6), 9)
    m.beam((1.6, Y0 - 0.8, top + 0.35), (1.2, Y0 - 0.8, top + 0.95), 0.14, ("A", 6))
    # sachet strips and snacks hanging over the counter
    for i in range(13):
        x = -9.2 + i * 0.98
        n = 5 if i % 3 else 4
        c = ("A", (0, 10, 2, 3, 9, 4, 14, 15)[i % 8])
        for k in range(n):
            z = 9.35 - k * 0.52
            m.box(x - 0.33, x + 0.33, Y0 - 0.6, Y0 - 0.53, z - 0.48, z, c if k % 2 else ("A", 1), skip="lrud")
    # shelves behind, seen through the hatch
    for z in (2.6, 4.6, 6.6, 8.6):
        m.box(-10.8, 4.6, Y0 + 5.0, Y0 + 6.4, z - 0.15, z, WOOD, skip="b", cell=5.0)
        for a, b, h in ((-10.6, -6.0, 1.45), (-5.8, -1.0, 1.25), (-0.8, 4.4, 1.5)):
            m.box(a, b, Y0 + 5.2 + 0.1 * (a % 2), Y0 + 6.4, z, z + h, GOODS, skip="db", cell=2.9)
    m.box(-10.9, 4.7, Y0 + 6.4, Y0 + 6.7, FL, 10.2, DARK, skip="d", cell=5.0)
    # drinks fridge beside the door, on the terrace
    fx, fy = 4.25, Y0 - 1.45
    m.box(fx - 1.3 + 0.35, fx + 1.3 - 0.35 + 0.0, fy - 1.0, fy + 0.4, FL, FL + 7.2, ("A", 0), skip="d")
    m.box(fx - 0.78, fx + 0.78, fy - 1.06, fy - 1.0, FL + 0.9, FL + 6.0, ("A", 8), skip="b")
    for j in range(4):
        z = FL + 1.0 + j * 1.25
        m.box(fx - 0.78, fx + 0.78, fy - 1.12, fy - 1.05, z - 0.08, z, ("A", 6), skip="b")
        for i in range(5):
            x = fx - 0.6 + i * 0.3
            m.box(x - 0.11, x + 0.11, fy - 1.13, fy - 1.07, z, z + 0.75, ("A", (9, 3, 0, 15, 2)[(i + j) % 5]), skip="bd")
    collide(ITEM, fx - 1, fx + 1, fy - 1, fy + 0.4, 0, 7.7, "kulkas")


def terrace(m, rng):
    # the gossip corner: a long table, two benches, coffee glasses and a plate of gorengan
    cx, cy = -6.2, -7.4
    m.box(cx - 3.6, cx + 3.6, cy - 1.0, cy + 1.0, FL + 2.9, FL + 3.15, WOOD, cell=5.0)
    for x in (cx - 3.2, cx + 3.2):
        m.box(x - 0.15, x + 0.15, cy - 0.8, cy + 0.8, FL, FL + 2.9, DARK, skip="du")
    collide(ITEM, cx - 3.6, cx + 3.6, cy - 1, cy + 1, 0, FL + 3.15, "meja")
    for y in (cy - 2.1, cy + 2.1):
        m.box(cx - 3.5, cx + 3.5, y - 0.55, y + 0.55, FL + 1.65, FL + 1.85, WOOD, cell=5.0)
        for x in (cx - 3.0, cx + 3.0):
            m.box(x - 0.13, x + 0.13, y - 0.4, y + 0.4, FL, FL + 1.65, DARK, skip="du")
        collide(ITEM, cx - 3.5, cx + 3.5, y - 0.55, y + 0.55, 0, FL + 1.85, "bangku")
    tz = FL + 3.15
    for x, y in ((cx - 2.3, cy - 0.4), (cx - 0.4, cy + 0.45), (cx + 2.5, cy - 0.3)):
        m.lathe((x, y, tz), [(0, 0.3), (0.05, 0.36)], ("A", 1), 8)
        m.lathe((x, y, tz + 0.05), [(0, 0.17), (0.42, 0.21)], ("A", 12), 7)
    m.lathe((cx + 1.0, cy + 0.1, tz), [(0, 0.45), (0.12, 0.7)], ("A", 4), 9)
    for k in range(6):
        m.rbox((cx + 1.0 + 0.32 * math.cos(k * 1.05), cy + 0.1 + 0.32 * math.sin(k * 1.05), tz + 0.25), (0.28, 0.5, 0.24), ("A", 13), k, skip="d")
    # stools by the tarp, gas cylinders, water gallons, a crate of bottles, a broom
    for x, y, c in ((7.6, -8.2, 0), (10.4, -7.2, 4), (8.9, -5.6, 3)):
        m.lathe((x, y, FL), [(0, 0.8), (1.7, 0.6)], ("A", c), 8)
        collide(ITEM, x - 0.7, x + 0.7, y - 0.7, y + 0.7, 0, FL + 1.7, "kursi")
    for i in range(3):
        m.lathe((-11.4 + (i % 2) * 0.1, -3.4 - i * 1.25, FL), [(0, 0.45), (0.15, 0.55), (0.9, 0.55), (1.15, 0.3), (1.5, 0.32)], ("A", 3), 8)
    for i in range(2):
        m.lathe((11.6, -3.4 - i * 1.4, FL), [(0, 0.58), (1.4, 0.62), (1.75, 0.2), (1.95, 0.2)], ("A", 15), 8)
    m.beam((WX + 0.35, -1.2, FL), (WX + 0.1, -0.9, FL + 5.5), 0.13, WOOD)
    m.lathe((WX + 0.36, -1.2, FL), [(0, 0.55), (1.3, 0.12)], WICKER, 6)
    for i in range(3):  # a bunch of bananas and two bulbs from the canopy
        m.tube([(-10.9 + 0.35 * i, -9.6, 9.3), (-10.9 + 0.35 * i, -9.7, 8.5), (-10.8 + 0.35 * i, -9.95, 7.7)], [0.05, 0.24, 0.05], TURMERIC, 4, cap=False)
    for x in (-6.2, 8.4):
        m.beam((x, -7.4, 10.1), (x, -7.4, 8.9), 0.06, ("A", 8), skip="du")
        m.lathe((x, -7.4, 8.2), [(0, 0.12), (0.25, 0.3), (0.6, 0.16)], ("A", 11), 6)
        m.lathe((x, -7.4, 8.6), [(0, 0.6), (0.35, 0.12)], ("A", 3), 8, cap=False)
    # sandals at the door
    for x, y, a in ((7.0, Y0 - 1.1, 0.1), (7.5, Y0 - 1.0, 0.3), (8.8, Y0 - 1.4, -0.2), (9.25, Y0 - 1.3, 0.0)):
        m.rbox((x, y, FL + 0.08), (0.32, 0.8, 0.14), ("A", 4) if x < 8 else ("A", 14), a, skip="d")


def warung_tini():
    m, rng = Mesh(), random.Random(16)
    body(m)
    canopy(m)
    shop(m, rng)
    terrace(m, rng)
    return m


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mats = [make_atlas("warung_tini", cells())]
    mesh = warung_tini()
    make_object(ITEM, mesh, mats, bpy.context.scene.collection)
    size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 2) for i in range(3)]
    print(f"ITEM {ITEM} tris={mesh.tris()} limit=5000 {'OVER' if mesh.tris() > 5000 else 'ok'} size={size}")
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from the model origin", "boards": BOARDS, "colliders": COLLIDERS,
                   "spots": {"seller": [-3, FL, -1], "prompt": [-3, 3.5, 4.6], "gossip": [-6.2, FL, 9.5]},
                   "stats": {"tris": mesh.tris(), "size_xyz": size}}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, ITEM + ".blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, ITEM + ".glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
