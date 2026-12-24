"""Build the six shops on the two sides of the Pasar Desa (issue #13), with a real room and a veranda.

    blender --background --factory-startup --python assets/ruko_samping/build_ruko_samping.py

Writes ruko_samping.blend, ruko_samping.glb and boxes.json. They replace the flat pasar_samping (5 studs deep).
1 Blender unit = 1 stud, ground z = 0, front faces -Y. Origin = middle of the back wall's outer face, so a shop fills
x -13.3 .. 13.3 and y -17 .. 0. No new texture: the building uses the atlas of assets/pasar_muka, the goods that of
assets/pasar_dalam, and their mesh kits are reused too. Each shop is two models: ruko_<x> and isi_<x> (its goods).
"""

import json
import math
import os
import random

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))


def kit(folder):
    path = os.path.join(HERE, "..", folder, f"build_{folder}.py")
    code = open(path, encoding="utf-8").read().rstrip()
    assert code.endswith("\nmain()")
    space = {"__file__": os.path.abspath(path), "__name__": folder}
    exec(compile(code[: -len("main()")], path, "exec"), space)
    return space


M, I = kit("pasar_muka"), kit("pasar_dalam")
V, UP, TAU = I["V"], I["UP"], math.tau
L, F0, DEP = 13.3, 0.5, 17.0  # half a shop's width, floor height, depth: a room of 9 and a veranda of 7
CEIL = 10.4
COLLIDERS, BOARDS = {}, []

# building tiles
(GENTENG, WUWUNG, KAYU, PAPAN, LOUVRE, BATU, KERAMIK, DARK, P_CREAM, P_MINT, P_SKY, P_OCHRE, P_PINK, P_WHITE, DOOR_A, DOOR_B, ROSTER,
 SP_YELLOW, SP_GREEN, SP_WHITE, SENG, SENG2, TEGEL, IRON, JERUK, BIRU, CHILI, HIJAU) = [M[k] for k in (
     "GENTENG WUWUNG KAYU PAPAN LOUVRE BATU KERAMIK DARK P_CREAM P_MINT P_SKY P_OCHRE P_PINK P_WHITE DOOR_A DOOR_B ROSTER "
     "SP_YELLOW SP_GREEN SP_WHITE SENG SENG2 TEGEL IRON JERUK BIRU CHILI HIJAU").split()]
# goods tiles
(WOOD, GDARK, ZINC, SACKC, TILES, GOODS, BATIK, GREENS, HEAP, WICKER, TOMATO, CARROT, CABBAGE, EGGPLANT, GARLIC, SHALLOT, MEAT, TURMERIC,
 NUTMEG, GINGER, PAPRIKA, SKIN, DENIM, MAGENTA, SOILC, FISHC) = [I[k] for k in (
     "WOOD DARK ZINC SACKC TILES GOODS BATIK GREENS HEAP WICKER TOMATO CARROT CABBAGE EGGPLANT GARLIC SHALLOT MEAT TURMERIC NUTMEG "
     "GINGER PAPRIKA SKIN DENIM MAGENTA SOILC FISHC").split()]
RED, WHITE, YELLOW, GREEN, BLUE, GREY, STEEL, CREAM, BLACK, ORANGE, BROWN, BULB, TAN, PINK, TEAL = [("A", i) for i in (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14, 15)]
tray, pile, bucket, scales, shirt, sack, fish = (I[k] for k in ("tray", "pile", "bucket", "scales", "shirt", "sack", "fish"))


def collide(item, x0, x1, y0, y1, z0, z1, name):
    COLLIDERS.setdefault(item, []).append({
        "name": name, "centre": [round((x0 + x1) / 2, 2), round((z0 + z1) / 2, 2), round(-(y0 + y1) / 2, 2)],
        "size": [round(x1 - x0, 2), round(z1 - z0, 2), round(y1 - y0, 2)]})


def board(item, name, x, y, z, w, h):
    BOARDS.append({"item": item, "name": name, "centre": [x, round(z, 2), round(-y, 2)], "size": [w, h], "facing": "+Z"})


# ---------------------------------------------------------------------------------------------
# The building: one frame, six looks
# ---------------------------------------------------------------------------------------------
def slope(m, pts, tile, cell):
    """A roof plane with a boarded underside."""
    m.poly(pts, tile, cell)
    m.poly([Vector(p) - UP * 0.35 for p in reversed(pts)], PAPAN, 8)


def veranda(m, item, face, edge, tile, trim):
    """Lean-to roof on four posts, from the wall at y=face to past the posts at y=edge."""
    zw, ze, lip = 13.0, 10.2, edge - 1.1
    a, b = -L + 0.05, L - 0.05
    slope(m, [V(a, lip, ze), V(b, lip, ze), V(b, face, zw), V(a, face, zw)], tile, (8.9, 6.2) if tile != GENTENG else (7.0, 6.2))
    m.box(a, b, lip - 0.12, lip + 0.1, ze - 0.55, ze + 0.06, KAYU, (8, 2))
    for x, s in ((a, -1), (b, 1)):  # closed ends
        tri = [V(x, face, zw), V(x, lip, ze), V(x, lip, ze - 0.35), V(x, face, zw - 0.35)]
        M["quad"](m, tri, KAYU, (s, 0, 0), (8, 2))
        M["quad"](m, tri, KAYU, (-s, 0, 0), (8, 2))
    z = ze + (edge - lip) * (zw - ze) / (face - lip) - 0.45
    m.box(a, b, edge - 0.18, edge + 0.18, z - 0.5, z, KAYU, 8)
    for x in (-L + 0.9, -4.6, 4.6, L - 0.9):
        m.box(x - 0.5, x + 0.5, edge - 0.5, edge + 0.5, F0, 2.3, KERAMIK, 2.6, skip="d")
        m.box(x - 0.33, x + 0.33, edge - 0.33, edge + 0.33, 2.3, z - 0.5, trim, 8, skip="du")
        for s in (-1, 1):  # brackets under the beam
            if abs(x + s * 1.3) < L:
                m.beam((x + s * 0.3, edge, z - 1.9), (x + s * 1.4, edge, z - 0.5), 0.22, KAYU)
        collide(item, x - 0.5, x + 0.5, edge - 0.5, edge + 0.5, 0, 10, "tiang")


def side_window(m, x, s, y, z0, z1, w):
    """Shuttered window on an end wall."""
    q = lambda d, a, b, c, e, t, **k: M["quad"](m, [(x + s * d, a, c), (x + s * d, b, c), (x + s * d, b, e), (x + s * d, a, e)], t, (s, 0, 0), **k)
    x0, x1 = sorted((x, x + s * 0.3))
    m.box(x0, x1, y - w * 0.25 - 0.3, y + w * 0.25 + 0.3, z0 - 0.3, z1 + 0.3, PAPAN)
    q(0.32, y - w * 0.25, y + w * 0.25, z0, z1, DARK)
    for k in (-1, 1):
        a, b = sorted((y + k * (w * 0.25 + 0.3), y + k * w * 0.5))
        m.box(x0, x1, a, b, z0 - 0.1, z1 + 0.1, LOUVRE, fit="lr")
    m.box(*sorted((x, x + s * 0.7)), y - w * 0.32, y + w * 0.32, z0 - 0.65, z0 - 0.3, KAYU)


def building(item, wall, H, roof, face, edge, shed, sign, upper, trim=None, ends=()):
    m = M["Mesh"]()
    for k in ("S", "R", "D"):  # the reused parts write into these
        M[k] = m
    trim = trim or P_WHITE
    # floor
    m.box(-L, L, -DEP, 0, -0.3, F0, BATU, 6, skip="du")
    m.poly([(-L, -DEP, F0), (L, -DEP, F0), (L, 0, F0), (-L, 0, F0)], TEGEL, 6)
    collide(item, -L, L, -DEP, 0, -0.5, F0, "lantai")
    # back and side walls: white inside, painted outside
    M["quad"](m, [(-L, -0.6, F0), (L, -0.6, F0), (L, -0.6, CEIL), (-L, -0.6, CEIL)], P_WHITE, (0, -1, 0), 12)
    M["quad"](m, [(-L, 0, 0), (L, 0, 0), (L, 0, H), (-L, 0, H)], wall, (0, 1, 0), 12)
    M["quad"](m, [(-L, 0.05, 0), (L, 0.05, 0), (L, 0.05, 2.6), (-L, 0.05, 2.6)], KERAMIK, (0, 1, 0), 2.6)
    collide(item, -L, L, -0.8, 0, 0, H, "dinding")
    for s in (-1, 1):
        M["quad"](m, [(s * (L - 0.5), face, F0), (s * (L - 0.5), 0, F0), (s * (L - 0.5), 0, CEIL), (s * (L - 0.5), face, CEIL)], P_WHITE, (-s, 0, 0), 12)
        M["quad"](m, [(s * L, face, 0), (s * L, 0, 0), (s * L, 0, H), (s * L, face, H)], wall, (s, 0, 0), 12)
        collide(item, *sorted((s * (L - 0.5), s * L)), face, 0, 0, H, "dinding")
    m.poly([(-L, 0, CEIL), (L, 0, CEIL), (L, face, CEIL), (-L, face, CEIL)], PAPAN, 6)
    # street face: three piers, a lintel and the upper wall
    for x, h in ((-L + 0.8, 0.8), (0, 0.65), (L - 0.8, 0.8)):
        m.box(x - h, x + h, face - 0.25, face + 0.75, F0, 2.7, KERAMIK, 2.6, skip="du")
        m.box(x - h, x + h, face - 0.1, face + 0.6, 2.7, CEIL, wall, 10, skip="du")
        m.box(x - 0.28, x + 0.28, face - 0.22, face - 0.1, 2.7, H, trim, 8, skip="bdu")
        collide(item, x - h, x + h, face - 0.25, face + 0.75, 0, CEIL, "pilar")
    m.box(-L, L, face, face + 0.6, CEIL - 0.6, H, wall, 10, skip="lru")
    m.box(-L + 1.6, L - 1.6, face - 0.3, face, CEIL - 0.9, CEIL - 0.1, IRON, 8, skip="b")  # shutter housing
    veranda(m, item, face, edge, shed, trim)
    # blank name board, spotlit by two lamps on arms
    w = 12.0
    m.box(-w / 2 - 0.25, w / 2 + 0.25, face - 0.45, face, 13.35, 16.35, KAYU, 8, skip="b")
    m.poly([(-w / 2, face - 0.47, 13.6), (w / 2, face - 0.47, 13.6), (w / 2, face - 0.47, 16.1), (-w / 2, face - 0.47, 16.1)], sign, fit=True)
    board(item, "nama", 0, face - 0.5, 14.85, 11.4, 1.7)
    for x in (-3.6, 3.6):
        m.beam((x, face, 16.7), (x, face - 1.5, 17.0), 0.1, IRON)
        m.prism((x, face - 1.5, 16.6), 0.42, 0.12, 0.4, IRON, 6)
    for x in (-9.6, 9.6):
        if upper == "jendela":
            M["shutters"](m, x, face, H - 4.2, H - 1.5, 5.6)
        else:
            M["vent"](x, face, H - 3.6, 3.2, 2.6)
    if upper == "jendela" and H > 20:
        M["vent"](0, face, H - 2.6, 4.4, 1.6)
    # inside face, seen from the market: vents, a cornice and a shutter
    for x in (-8.5, 0, 8.5):
        M["quad"](m, [(x - 1.7, 0.06, 11.4), (x + 1.7, 0.06, 11.4), (x + 1.7, 0.06, 14.0), (x - 1.7, 0.06, 14.0)], ROSTER, (0, 1, 0), fit=True)
    m.box(-L, L, 0, 0.35, 9.4, 9.9, KAYU, 8, skip="f")
    M["shutters"](m, -4.3, 0, 4.2, 7.4, 5.2, face=1)
    M["shutters"](m, 4.3, 0, 4.2, 7.4, 5.2, face=1)
    for s in ends:
        M["quad"](m, [(s * (L + 0.05), face, 0), (s * (L + 0.05), 0, 0), (s * (L + 0.05), 0, 2.7), (s * (L + 0.05), face, 2.7)], KERAMIK, (s, 0, 0), 2.6)
        side_window(m, s * L, s, face / 2 - 0.3, 12.4, 15.2, 4.6)
    # roof
    fy, by, mid = face - 1.3, 0.7, (face - 0.6) / 2
    if roof == "pelana":  # ridge along the street
        t = H + 4.1
        slope(m, [V(-L, fy, H - 0.3), V(L, fy, H - 0.3), V(L, mid, t), V(-L, mid, t)], GENTENG, (7.0, 6.6))
        slope(m, [V(L, by, H - 0.3), V(-L, by, H - 0.3), V(-L, mid, t), V(L, mid, t)], GENTENG, (7.0, 6.6))
        m.box(-L, L, fy - 0.12, fy + 0.08, H - 0.8, H - 0.2, KAYU, (8, 2))
        m.beam((-L, mid, t + 0.15), (L, mid, t + 0.15), 1.1, WUWUNG, 0.8)
        for s in (-1, 1):
            M["quad"](m, [(s * L, face, H - 0.4), (s * L, 0, H - 0.4), (s * L, mid, t - 0.3), (s * L, mid, t - 0.3)][:3], wall, (s, 0, 0), 12)
            for y in (fy, by):  # barge boards
                m.beam((s * (L - 0.1), y, H - 0.35), (s * (L - 0.1), mid, t), 0.35, WUWUNG, 0.6)
    elif roof == "gevel":  # gable towards the street
        t = H + 5.2
        for s in (-1, 1):
            p = [V(s * (L - 0.05), fy, H - 0.4), V(s * (L - 0.05), by, H - 0.4), V(0, by, t), V(0, fy, t)]
            slope(m, p if s > 0 else p[::-1], GENTENG, (7.0, 7.2))
            m.beam((s * (L - 0.1), fy + 0.1, H - 0.4), (0, fy + 0.1, t), 0.4, KAYU, 0.9)
        for y, n in ((face, -1), (0, 1)):
            M["quad"](m, [(-L + 0.3, y, H - 0.4), (L - 0.3, y, H - 0.4), (0, y, t - 0.35)], wall, (0, n, 0), 10)
        m.beam((0, fy, t + 0.15), (0, by, t + 0.15), 1.1, WUWUNG, 0.8)
        M["vent"](0, face, H + 0.3, 3.4, 2.4)
    else:  # flat, behind a stepped parapet, with a water tank
        for x0, x1, h in ((-L, -5, 1.2), (-5, 5, 2.4), (5, L, 1.2)):
            m.box(x0, x1, face, face + 0.6, H, H + h, wall, 10, skip="d")
            m.box(x0 - 0.02, x1 + 0.02, face - 0.25, face + 0.8, H + h, H + h + 0.55, WUWUNG, (6, 2))
        for x0, x1, y0, y1 in ((-L, L, -0.6, 0), (-L, -L + 0.5, face + 0.6, -0.6), (L - 0.5, L, face + 0.6, -0.6)):
            m.box(x0, x1, y0, y1, H, H + 1.2, wall, 10, skip="d")
            m.box(x0, x1, y0, y1, H + 1.2, H + 1.5, P_WHITE, 8, skip="d")
        m.poly([(-L, face, H + 0.1), (L, face, H + 0.1), (L, 0, H + 0.1), (-L, 0, H + 0.1)], SENG2, 9)
        for dx in (-1.1, 1.1):
            for dy in (-1.1, 1.1):
                m.box(8 + dx - 0.12, 8 + dx + 0.12, -3.6 + dy - 0.12, -3.6 + dy + 0.12, H, H + 2.4, IRON, 6, skip="du")
        m.box(6.6, 9.4, -5.0, -2.2, H + 2.4, H + 2.65, PAPAN, 6)
        m.prism((8, -3.6, H + 2.65), 1.35, 1.45, 2.5, JERUK, 9)
        m.prism((8, -3.6, H + 5.15), 1.45, 0.4, 0.6, JERUK, 9)
    M["meter"](L - 1.2, face - 0.24)
    M["lamp"](-6, (face + edge) / 2, 11.2)
    M["lamp"](6, (face + edge) / 2, 11.2)
    return m


def doors(item, up):
    """Two rolling shutters for a shop that is not open yet: one down with a notice, one (side `up`) stuck half way."""
    m = M["Mesh"]()
    for s in (-1, 1):
        (x0, x1), z, t = sorted((s * 0.65, s * 11.7)), 5.0 if s == up else 0.05, DOOR_B if s == up else DOOR_A
        m.box(x0, x1, 0.1, 0.25, z, CEIL - 0.9 - F0, t, skip="lrdu", fit="fb")
        m.box(x0, x1, 0.0, 0.35, z, z + 0.3, IRON, 8, skip="lr")
        collide(item, x0, x1, 0, 0.4, z, CEIL - 1.4, "pintu")
    x = -6.2 * up  # cardboard notice, blank
    m.box(x - 2.8, x + 2.8, -0.1, 0.1, 4.0, 6.6, PAPAN, 5, skip="b")
    m.poly([(x - 2.6, -0.12, 4.2), (x + 2.6, -0.12, 4.2), (x + 2.6, -0.12, 6.4), (x - 2.6, -0.12, 6.4)], P_CREAM, 12)
    board(item, "kertas", x, -0.15, 5.3, 5.0, 2.0)
    return m


# ---------------------------------------------------------------------------------------------
# Goods. The room is y face+0.6 .. -0.6, the floor F0. Everything stands behind the door line; the veranda is for walking.
# ---------------------------------------------------------------------------------------------
def shelf(m, x0, x1, y0, y1, zs, h, fill=GOODS, back=GDARK):
    m.box(x0, x1, y1 - 0.15, y1, F0, zs[-1] + h + 0.3, back, skip="bd", cell=6)
    for x in (x0, x1):
        m.box(x - 0.12, x + 0.12, y0, y1, F0, zs[-1] + h + 0.3, WOOD, skip="d", cell=5)
    for i, z in enumerate(zs):
        m.box(x0, x1, y0, y1, z - 0.15, z, WOOD, skip="b", cell=5)
        if fill:
            n = max(1, round((x1 - x0) / 2.9))
            for k in range(n):
                a = x0 + 0.2 + (x1 - x0 - 0.4) * k / n
                m.box(a, a + (x1 - x0 - 0.4) / n - 0.15, y0 + 0.2 + 0.12 * ((i + k) % 2), y1 - 0.15, z, z + h * (0.72 + 0.2 * ((i * 2 + k) % 3) / 2), fill, skip="db", cell=2.8)


def bench(m, x, y, w, z=1.9):
    m.box(x - w / 2, x + w / 2, y - 0.5, y + 0.5, z - 0.2, z, WOOD, cell=5)
    for dx in (-w / 2 + 0.4, w / 2 - 0.4):
        m.box(x + dx - 0.12, x + dx + 0.12, y - 0.4, y + 0.4, F0, z - 0.2, GDARK, skip="du")


def stool(m, x, y, tile):
    m.lathe((x, y, F0), [(0, 0.75), (1.45, 0.55), (1.6, 0.5)], tile, 7)


def bag(m, x, y, z, tile, w=1.9, d=1.1, h=2.7, lie=False):
    """Printed 50 kg bag, standing or lying."""
    if lie:
        m.box(x - w * 0.7, x + w * 0.7, y - 0.9, y + 0.9, z, z + 0.8, WHITE, skip="d", top=0.9)
        m.box(x - 0.6, x + 0.6, y - 0.92, y - 0.86, z + 0.12, z + 0.62, tile, skip="b")
    else:
        m.box(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z, z + h, WHITE, skip="d", top=0.86)
        m.box(x - w * 0.34, x + w * 0.34, y - d / 2 - 0.03, y - d / 2 + 0.05, z + h * 0.25, z + h * 0.7, tile, skip="b")


def price(m, x, y, z):
    """Cardboard price card on a stick."""
    m.beam((x, y, z), (x, y, z + 0.9), 0.06, WOOD, skip="du")
    m.box(x - 0.42, x + 0.42, y - 0.05, y, z + 0.8, z + 1.45, YELLOW)


def warteg(m, f, e, rng):
    y0, y1 = f + 2.5, f + 4.25  # the glass case behind the left opening
    m.box(-11.2, -0.9, y0, y1, F0, 3.3, TILES, skip="d", cell=4)
    m.box(-11.3, -0.8, y0 - 0.15, y1 + 0.1, 3.3, 3.5, WOOD, cell=5)
    collide("ruko_warteg", -11.3, -0.8, y0, y1, 0, 5.5, "etalase")
    for x in (-11.1, -7.7, -4.3, -1.0):
        m.box(x - 0.08, x + 0.08, y0 - 0.05, y0 + 0.1, 3.5, 6.7, STEEL, skip="du")
        m.box(x - 0.08, x + 0.08, y1 - 0.1, y1, 3.5, 6.7, STEEL, skip="du")
    m.box(-11.3, -0.8, y0 - 0.15, y1 + 0.1, 6.7, 6.95, WHITE, cell=5)
    m.box(-11.1, -1.0, y0 + 0.15, y1, 5.05, 5.15, WHITE, cell=5)
    food = [TURMERIC, PAPRIKA, CABBAGE, NUTMEG, TOMATO, GINGER, CARROT, MEAT, EGGPLANT, GARLIC]
    for j, z in enumerate((3.5, 5.15)):  # steel trays heaped with dishes
        for i in range(5):
            x = -10.1 + i * 2.05
            m.lathe((x, (y0 + y1) / 2 + 0.1, z), [(0, 0.6), (0.32, 0.88)], STEEL, 8, cap=False)
            m.lathe((x, (y0 + y1) / 2 + 0.1, z + 0.22), [(0, 0.82), (0.42, 0.45), (0.55, 0.05)], food[(i + j * 5) % 10], 7, wobble=0.1, rng=rng, cap=False)
    for k in range(9):  # half curtain in the right opening, as every warteg has
        a = 1.2 + k * 1.18
        for n in ((a, a + 1.12), (a + 1.12, a)):
            m.raw([V(n[0], f + 0.3, 7.1), V(n[1], f + 0.3, 7.1), V(n[1], f + 0.3, 9.3), V(n[0], f + 0.3, 9.3)], [(0, 0), (1, 0), (1, 1), (0, 1)], GREEN if k % 2 else YELLOW)
    m.beam((0.7, f + 0.3, 9.3), (11.8, f + 0.3, 9.3), 0.1, STEEL)
    m.box(2.0, 11.0, -3.6, -1.9, 3.2, 3.45, WOOD, cell=5)  # table and benches inside
    for x in (2.6, 10.4):
        m.box(x - 0.15, x + 0.15, -3.4, -2.1, F0, 3.2, GDARK, skip="du")
    collide("ruko_warteg", 2.0, 11.0, -3.6, -1.9, 0, 3.4, "meja")
    bench(m, 6.5, -4.4, 8.4)
    for x, t in ((3.4, RED), (5.2, YELLOW), (8.4, GREEN)):  # sauce, crackers, tissue
        m.lathe((x, -2.7, 3.45), [(0, 0.28), (0.8, 0.28), (1.0, 0.1)], t, 6)
    m.lathe((9.9, -2.7, 3.45), [(0, 0.55), (1.3, 0.55), (1.5, 0.35)], CREAM, 8)
    shelf(m, -11.6, -2.0, -1.8, -0.75, (3.4, 5.6, 7.6), 1.3)
    m.lathe((-9.4, -2.9, F0), [(0, 1.0), (1.9, 1.15), (2.1, 0.9)], STEEL, 9)  # rice pot
    m.lathe((-9.4, -2.9, F0 + 2.1), [(0, 0.95), (0.5, 0.3)], HEAP, 8, cap=False)
    m.box(1.6, 11.4, -0.85, -0.7, 5.2, 8.6, GDARK, skip="b", cell=6)  # menu, blank
    m.box(1.9, 11.1, -0.9, -0.85, 5.5, 8.3, CREAM, skip="b")
    BOARDS.append({"item": "ruko_warteg", "name": "menu", "centre": [6.5, 6.9, 0.95], "size": [8.8, 2.6], "facing": "+Z"})
    y = f + 1.5  # behind the door line
    bench(m, -6.6, y, 6.2)
    for x, t in ((3.2, RED), (5.4, BLUE), (9.6, RED)):
        stool(m, x, y + 0.8 + rng.uniform(-0.3, 0.3), t)
    for x in (1.6, 11.0):
        m.lathe((x, y, F0), [(0, 0.6), (1.4, 0.6), (1.75, 0.22), (2.0, 0.22)], TEAL, 8)


def buah(m, f0, e, rng):
    f = f0 + 1.7  # the counters stand back, so there is room for goods on the floor behind the door
    crops = [TOMATO, CABBAGE, CARROT, EGGPLANT, TURMERIC, PAPRIKA, SHALLOT, GREEN]
    for side in (-1, 1):
        for j, (y, z) in enumerate(((f + 1.6, 2.4), (f + 3.1, 3.6), (f + 4.6, 4.8))):  # three steps facing the street
            x0, x1 = sorted((side * 1.2, side * 11.4))
            m.box(x0, x1, y - 0.75, y + 0.75, F0, z, WOOD if j % 2 == 0 else GDARK, skip="db", cell=5)
            for i in range(4):
                x = x0 + 1.3 + i * 2.55
                tray(m, x, y, z, 2.3, 1.35)
                pile(m, x, y, z + 0.15, 2.1, 1.15, 0.72, crops[(i + j * 3 + (side > 0) * 4) % 8], rng, 2, 0.4)
        collide("ruko_buah", *sorted((side * 1.2, side * 11.4)), f + 0.85, f + 5.3, 0, 4.2, "rak")
        for i in range(3):
            price(m, side * (2.6 + i * 3.9), f + 0.95, 2.9)
    for i in range(8):  # hands of bananas along the beam
        x = -10.5 + i * 3.0
        for k in range(4):
            a = k * 1.6 + i
            m.tube([(x, f0 + 0.9, 8.9), (x + 0.28 * math.cos(a), f0 + 0.9 + 0.28 * math.sin(a), 8.3), (x + 0.42 * math.cos(a), f0 + 0.9 + 0.42 * math.sin(a), 7.5)], [0.07, 0.2, 0.06], TURMERIC if i % 3 else GREEN, 4, cap=False)
    y = f0 + 1.6
    for x, y1, z in ((-10.6, y, 0.85), (-8.9, y - 0.3, 0.8), (-9.7, y + 0.1, 2.0)):  # watermelons
        m.blob((x, y1, F0 + z), 0.95, GREEN, (1.15, 1, 0.95), 0.03, rng, 1)
    for x, t in ((9.0, CABBAGE), (11.0, GINGER)):
        m.lathe((x, y, F0), [(0, 0.8), (1.0, 1.05)], WICKER, 9, cap=False)
        for k in range(5):
            a = k * TAU / 5
            m.blob((x + 0.5 * math.cos(a), y + 0.5 * math.sin(a), F0 + 1.15), 0.5, t, (0.9, 0.9, 1.1), 0.1, rng)
    scales(m, 0, f + 1.7, 3.6)
    m.box(-0.9, 0.9, f + 1.0, f + 2.5, F0, 3.6, GDARK, skip="d", cell=5)
    shelf(m, -11.6, 11.6, -1.6, -0.75, (6.0, 7.8), 1.3, None)
    for i in range(12):
        m.lathe((-10.6 + i * 1.93, -1.2, 6.0 + 1.8 * (i % 2)), [(0, 0.55), (0.75, 0.75)], WICKER, 7, cap=False)


def eggs(m, x, y, z, rng, layers=1, tile=SKIN):
    """A tray of eggs; under it more trays."""
    for k in range(layers):
        m.box(x - 0.95, x + 0.95, y - 0.95, y + 0.95, z + k * 0.42, z + k * 0.42 + 0.34, STEEL if k % 2 else TAN, skip="d", top=0.94)
    top = z + layers * 0.42 - 0.12
    for i in range(16):
        m.lathe((x - 0.66 + 0.44 * (i % 4), y - 0.66 + 0.44 * (i // 4), top), [(0, 0.17), (0.3, 0.15), (0.42, 0.02)], tile, 5, cap=False)


def daging(m, f0, e, rng):
    f = f0 + 1.7
    # left: eggs and rice
    m.box(-11.3, -1.0, f + 1.0, f + 2.9, F0, 3.2, WOOD, skip="d", cell=5)
    collide("ruko_daging", -11.3, -1.0, f + 1.0, f + 2.9, 0, 3.4, "meja")
    for i in range(5):
        eggs(m, -10.1 + i * 2.05, f + 1.95, 3.2, rng, (3, 1, 2, 1, 2)[i], SKIN if i % 2 == 0 else WHITE)
    for i in range(4):
        x = -10.4 + i * 2.5
        sack(m, x, -2.0, F0, 1.15, rng, i % 2 == 0)
    shelf(m, -11.6, -1.0, -1.35, -0.75, (6.0, 7.8), 1.2, SACKC)
    # right: tiled counter with ice, fish and meat on hooks
    m.box(1.0, 11.3, f + 1.0, f + 3.2, F0, 3.1, TILES, skip="d", cell=4)
    m.hexa([(1.1, f + 1.0, 3.1), (6.6, f + 1.0, 3.1), (6.6, f + 3.2, 3.1), (1.1, f + 3.2, 3.1), (1.1, f + 1.0, 3.35), (6.6, f + 1.0, 3.35), (6.6, f + 3.2, 4.1), (1.1, f + 3.2, 4.1)], HEAP, skip="d", cell=4)
    collide("ruko_daging", 1.0, 11.3, f + 1.0, f + 3.2, 0, 3.6, "meja")
    for r, y in enumerate((f + 1.6, f + 2.6)):
        for i in range(3):
            fish(m, 2.1 + i * 1.8, y, 3.42 + (y - f - 1.0) * 0.34, 0.85, rng.uniform(-0.2, 0.2), FISHC if r else ("B", 11), 0.34)
    m.tube([(6.4, f + 1.2, 8.4), (11.7, f + 1.2, 8.4)], 0.09, STEEL, 5, cap=False)
    for i, x in enumerate((7.0, 8.1, 9.2, 10.3, 11.3)):
        m.beam((x, f + 1.2, 8.45), (x, f + 1.2, 7.8), 0.07, STEEL, skip="du")
        if i % 2 == 0:
            m.tube([(x, f + 1.2, 7.9), (x, f + 1.2, 7.3), (x + 0.06, f + 1.2, 6.4), (x, f + 1.2, 5.7)], [0.12, 0.42, 0.5, 0.16], MEAT, 6)
        else:
            m.blob((x, f + 1.2, 6.8), 0.6, SKIN, (0.8, 0.8, 1.15), 0.06, rng)
            m.tube([(x, f + 1.2, 7.9), (x, f + 1.2, 7.3)], [0.07, 0.2], TURMERIC, 4, cap=False)
    for i in range(3):
        m.rbox((7.7 + i * 1.3, f + 2.0, 3.25), (1.0, 1.3, 0.25), MEAT if i != 1 else ("B", 5), 0.15 * i)
    scales(m, 10.9, f + 2.4, 3.1)
    m.lathe((9.8, -2.6, F0), [(0, 1.0), (2.6, 1.0)], NUTMEG, 9)
    m.rbox((9.6, -2.8, F0 + 3.0), (0.08, 1.0, 0.75), STEEL, 0.5)
    m.box(2.0, 6.4, -2.8, -0.9, F0, 3.2, WHITE, skip="d")
    m.box(1.95, 6.45, -2.85, -0.85, 3.2, 3.45, BLUE, skip="d")
    y = f0 + 1.6
    for x, z in ((3.4, 0), (3.4, 1.35), (6.0, 0)):  # styrofoam boxes
        m.box(x - 1.2, x + 1.2, y - 0.8, y + 0.8, F0 + z, F0 + z + 1.1, WHITE, skip="d")
        m.box(x - 1.28, x + 1.28, y - 0.88, y + 0.88, F0 + z + 1.05, F0 + z + 1.32, ("B", 4), skip="d")
    bucket(m, 10.4, y, F0, 1.0, 1.5, BLUE, HEAP)
    sack(m, -10.6, y, F0, 1.1, rng, True)
    sack(m, -8.2, y + 0.2, F0, 1.0, rng, True)


def tani(m, f0, e, rng):
    f = f0 + 1.7
    # left: seedlings on steps, seed packets behind
    for j, (y, z) in enumerate(((f + 1.5, 2.0), (f + 2.9, 3.3))):
        m.box(-11.3, -1.1, y - 0.7, y + 0.7, F0, z, WOOD if j else GDARK, skip="db", cell=5)
        for i in range(4):
            x = -10.0 + i * 2.55
            tray(m, x, y, z, 2.2, 1.25, BLACK, 0.4)
            m.box(x - 1.0, x + 1.0, y - 0.55, y + 0.55, z + 0.1, z + 0.32, SOILC, skip="d")
            for k in range(5):
                px, py = x - 0.8 + 0.4 * k, y + (-0.22 if k % 2 else 0.22)
                for a in (0.3, 0.3 + TAU / 3, 0.3 + 2 * TAU / 3):
                    m.leaf((px, py, z + 0.3), (math.cos(a) * 0.55, math.sin(a) * 0.55, 1), (0, 0, 1), 0.8 + 0.3 * ((i + j) % 3), 0.45, GREENS)
    collide("ruko_tani", -11.3, -1.1, f + 0.8, f + 3.6, 0, 3.4, "rak")
    shelf(m, -11.6, -1.2, -1.7, -0.75, (4.4, 6.2, 8.0), 1.25)
    # right: feed in bins, bags stacked behind
    for i, t in enumerate((TURMERIC, GINGER, NUTMEG, CARROT)):
        x = 2.4 + i * 2.65
        m.box(x - 1.15, x + 1.15, f + 1.0, f + 3.0, F0, 2.6, WOOD, skip="d", cell=5)
        m.lathe((x, f + 2.0, 2.45), [(0, 1.05), (0.75, 0.05)], t, 8, cap=False)
        price(m, x + 0.6, f + 1.15, 2.6)
    collide("ruko_tani", 1.2, 11.5, f + 1.0, f + 3.0, 0, 3.0, "bak pakan")
    for i in range(4):
        x = 2.5 + i * 2.7
        for k in range(3 + (i % 2)):
            bag(m, x, -1.9, F0 + k * 0.82, (GREEN, BLUE, RED, ORANGE)[i], lie=True)
    for i in range(6):
        x = 1.9 + i * 1.9
        m.lathe((x, -1.2, 7.0), [(0, 0.42), (1.0, 0.42), (1.25, 0.18), (1.5, 0.18)], (GREEN, WHITE, ORANGE)[i % 3], 7)
    m.box(1.0, 11.6, -1.7, -0.75, 6.85, 7.0, WOOD, cell=5)
    y = f0 + 1.6
    for i, t in enumerate((GREEN, RED, BLUE)):
        bag(m, -11.0 + i * 2.1, y + 0.3, F0, t)
    for x, t in ((9.2, BLUE), (11.2, BLUE)):  # feed drums
        m.lathe((x, y, F0), [(0, 0.92), (1.0, 0.98), (1.15, 0.92), (2.6, 0.92)], t, 10)
        m.lathe((x, y, F0 + 2.55), [(0, 0.85), (0.4, 0.05)], GINGER, 8, cap=False)
    tray(m, 3.4, y, F0, 2.4, 1.6)
    for k in range(5):
        for a in (0.2, 1.7, 3.2, 4.7):
            m.leaf((2.6 + 0.4 * k, y + (0.3 if k % 2 else -0.3), F0 + 0.2), (math.cos(a) * 0.5, math.sin(a) * 0.5, 1), (0, 0, 1), 1.5, 0.7, GREENS)


def hoe(m, x, y, z, up, blade=STEEL):
    """A cangkul: handle from (x, y, z) along `up` (unit), blade at the far end."""
    u = Vector(up).normalized()
    p = V(x, y, z)
    q = p + u * 5.0
    m.beam(p, q, 0.2, TAN, skip="d")
    m.box(q.x - 0.6, q.x + 0.6, q.y + 0.05, q.y + 1.25, q.z - 0.28, q.z - 0.12, blade)
    m.box(q.x - 0.22, q.x + 0.22, q.y - 0.2, q.y + 0.25, q.z - 0.35, q.z + 0.12, GREY)


def can(m, x, y, z, tile, s=1.0):
    """Watering can."""
    m.lathe((x, y, z), [(0, 0.62 * s), (1.25 * s, 0.55 * s)], tile, 8)
    m.tube([(x + 0.5 * s, y, z + 0.3 * s), (x + 1.35 * s, y, z + 1.35 * s)], [0.13 * s, 0.09 * s], tile, 5)
    m.lathe((x + 1.35 * s, y, z + 1.25 * s), [(0, 0.12 * s), (0.25 * s, 0.32 * s)], STEEL, 7)
    m.tube([(x - 0.5 * s, y, z + 0.4 * s), (x - 0.95 * s, y, z + 1.0 * s), (x - 0.3 * s, y, z + 1.6 * s), (x + 0.3 * s, y, z + 1.25 * s)], 0.08 * s, tile, 4)


def alat(m, f0, e, rng):
    f = f0 + 1.7
    # the whole back wall is a board of tools
    m.box(-11.7, 11.7, -0.9, -0.7, 2.2, 9.9, WOOD, skip="b", cell=5)
    for i in range(8):  # hoes hung blade up
        x = -11.0 + i * 1.75
        m.beam((x, -1.05, 3.0), (x, -1.05, 7.8), 0.2, TAN)
        m.box(x - 0.6, x + 0.6, -1.2, -1.02, 7.6, 9.1, STEEL if i % 3 else GREY)
        m.box(x - 0.2, x + 0.2, -1.32, -0.95, 7.4, 7.9, GREY)
    for i in range(5):  # sickles
        x = 3.6 + i * 1.75
        m.beam((x, -1.05, 5.0), (x, -1.05, 6.3), 0.24, TAN)
        m.tube([(x, -1.05, 6.3), (x + 0.6, -1.05, 7.0), (x + 0.75, -1.05, 7.9), (x + 0.2, -1.05, 8.7)], [0.14, 0.17, 0.13, 0.03], STEEL, 4)
    # counter with cans and small tools, left; folded sacks and rope, right
    for x0, x1 in ((-11.3, -1.1), (1.1, 8.0)):
        m.box(x0, x1, f + 1.1, f + 2.9, F0, 3.3, GDARK, skip="d", cell=5)
        m.box(x0 - 0.15, x1 + 0.15, f + 0.95, f + 3.05, 3.3, 3.55, WOOD, cell=5)
        collide("ruko_alat", x0 - 0.15, x1 + 0.15, f + 0.95, f + 3.05, 0, 3.6, "meja")
    for i, t in enumerate((GREEN, BLUE, STEEL, RED)):
        can(m, -10.4 + i * 2.6, f + 2.0, 3.55, t)
    for i in range(3):
        for k in range(4):
            m.rbox((2.3 + i * 2.2, f + 2.0, 3.68 + k * 0.26), (1.9, 1.5, 0.24), SACKC if (i + k) % 3 else TAN, rng.uniform(-0.06, 0.06), skip="d")
    for k in range(3):  # coils of rope
        m.torus((10.2, f + 2.1, F0 + 0.3 + k * 0.5), 0.85, 0.26, TAN if k % 2 else ("B", 10), n=10)
    for i, t in enumerate((BLUE, ORANGE)):  # hoses on the beam
        m.torus((4.0 + i * 3.2, f0 + 0.9, 8.2), 0.85, 0.16, t, axis="y", n=12)
    y = f0 + 1.6
    m.lathe((-9.8, y, F0), [(0, 1.0), (2.2, 1.05)], BLUE, 10, cap=False)  # barrel of hoes for sale
    m.lathe((-9.8, y, F0 + 2.0), [(0, 1.0), (0.05, 0.05)], BLACK, 10, cap=False)
    for k in range(5):
        a = k * TAU / 5 + 0.4
        hoe(m, -9.8 + 0.4 * math.cos(a), y + 0.4 * math.sin(a), F0 + 0.6, (0.14 * math.cos(a), 0.1 * math.sin(a), 1), STEEL if k % 2 else GREY)
    can(m, -6.4, y, F0, GREEN, 1.35)
    can(m, 3.0, y, F0, STEEL, 1.35)
    # wheelbarrow
    x = 9.0
    m.hexa([(x - 1.0, y - 0.6, 1.6), (x + 1.1, y - 0.6, 1.6), (x + 1.1, y + 0.6, 1.6), (x - 1.0, y + 0.6, 1.6),
            (x - 1.6, y - 0.95, 2.9), (x + 1.8, y - 0.95, 2.9), (x + 1.8, y + 0.95, 2.9), (x - 1.6, y + 0.95, 2.9)], RED, skip="u")
    m.poly([(x - 1.5, y - 0.85, 2.7), (x + 1.7, y - 0.85, 2.7), (x + 1.7, y + 0.85, 2.7), (x - 1.5, y + 0.85, 2.7)], GREY)
    m.torus((x + 1.9, y, F0 + 0.75), 0.6, 0.2, BLACK, axis="y", n=10)
    for s in (-1, 1):
        m.beam((x + 1.9, y + s * 0.35, 1.25), (x - 3.0, y + s * 0.8, 2.3), 0.16, TAN)
        m.beam((x - 0.7, y + s * 0.6, 1.7), (x - 0.9, y + s * 0.6, F0), 0.14, STEEL)


def caping(m, x, y, z, s=1.0, tile=WICKER):
    m.lathe((x, y, z), [(0, 1.15 * s), (0.75 * s, 0.06)], tile, 10, cap=False)
    m.lathe((x, y, z - 0.02), [(0, 0.06), (0.02, 1.15 * s)], tile, 10, cap=False)


def doll(m, x, y, top, cloth, hat):
    """Shop dummy: torso on a stand."""
    m.lathe((x, y, F0), [(0, 0.8), (0.12, 0.8)], GREY, 9)
    m.beam((x, y, F0), (x, y, F0 + 2.4), 0.16, STEEL, skip="du")
    m.lathe((x, y, F0 + 1.1), [(0, 0.95), (1.7, 0.62)], cloth, 9, cap=False)  # sarong
    m.lathe((x, y, F0 + 2.7), [(0, 0.62), (0.9, 0.78), (1.7, 0.86), (2.05, 0.3)], top, 9)
    m.lathe((x, y, F0 + 4.7), [(0, 0.2), (0.3, 0.42), (0.8, 0.46), (1.15, 0.2)], TAN, 8)
    if hat == "caping":
        caping(m, x, y, F0 + 5.45)
    else:
        m.lathe((x, y, F0 + 5.35), [(0, 0.52), (0.6, 0.46)], BLACK, 9)  # peci


def pakaian(m, f0, e, rng):
    f = f0 + 1.7
    looks = [BATIK, DENIM, MAGENTA, YELLOW, BATIK, GREEN, WHITE, SHALLOT, TEAL]
    for x0, x1, y in ((-11.4, -1.2, -1.6), (1.2, 11.4, -1.6)):  # rails along the back
        m.tube([(x0, y, 7.6), (x1, y, 7.6)], 0.08, STEEL, 5, cap=False)
        n = 8
        for i in range(n):
            x = x0 + 0.7 + (x1 - x0 - 1.4) * i / (n - 1)
            shirt(m, x, y, 7.4, 1.15, looks[(i + (x0 > 0) * 4) % 9], rng.uniform(-0.5, 0.5))
    for i in range(6):  # lengths of batik hung on the wall
        x = -10.0 + i * 4.0
        m.box(x - 1.5, x + 1.5, -0.75, -0.68, 2.6, 9.6, (BATIK, DENIM, BATIK, MAGENTA, BATIK, GREEN)[i], skip="lrdub", cell=3.2)
    for x0, x1 in ((-11.2, -1.2), (4.2, 11.2)):  # tables of folded cloth
        m.box(x0, x1, f + 1.3, f + 3.3, 2.6, 2.85, WOOD, cell=5)
        m.box(x0 + 0.2, x1 - 0.2, f + 1.45, f + 3.15, F0, 2.6, BATIK, skip="du", cell=4)
        collide("ruko_pakaian", x0, x1, f + 1.3, f + 3.3, 0, 2.9, "meja")
        n = round((x1 - x0) / 1.7)
        for i in range(n):
            x = x0 + 0.9 + (x1 - x0 - 1.8) * i / (n - 1)
            for k in range(3 + i % 3):
                m.rbox((x, f + 2.3, 2.98 + k * 0.26), (1.35, 1.6, 0.24), looks[(i * 2 + k) % 9], rng.uniform(-0.05, 0.05), skip="d")
    for i in range(5):  # hats pinned over the openings
        caping(m, -10.4 + i * 2.3, f0 + 1.6, 8.4, 0.85)
    m.tube([(1.2, f0 + 1.2, 9.0), (11.4, f0 + 1.2, 9.0)], 0.08, STEEL, 5, cap=False)
    for i in range(4):
        shirt(m, 4.6 + i * 2.0, f0 + 1.2, 8.8, 1.0, looks[(i * 2 + 1) % 9], 0.0)
    y = f0 + 1.6
    doll(m, -7.4, y, BATIK, SHALLOT, "caping")
    doll(m, 1.9, y, WHITE, BATIK, "peci")
    doll(m, 9.0, y, DENIM, BATIK, "caping")
    m.lathe((-10.8, y, F0), [(0, 0.8), (1.3, 1.05)], WICKER, 9, cap=False)  # basket of rolled sarongs
    for k in range(5):
        a = k * TAU / 5
        m.tube([(-10.8 + 0.4 * math.cos(a), y + 0.4 * math.sin(a), F0 + 0.3), (-10.8 + 0.6 * math.cos(a), y + 0.6 * math.sin(a), F0 + 2.6)], 0.27, looks[k], 6)


def laundry(m, f, H, tiles):
    """Clothes on a line on a flat roof."""
    for x in (-10.5, 3.5):
        m.beam((x, -3.6, H), (x, -3.6, H + 4.0), 0.2, TAN, skip="d")
    m.beam((-10.5, -3.6, H + 3.9), (3.5, -3.6, H + 3.9), 0.06, BLACK, skip="du")
    for i, t in enumerate(tiles):
        shirt(m, -9.2 + i * 2.35, -3.6, H + 3.8, 1.15, t, 0.0)


# name: (goods, building options). `ends`: the end wall without a neighbour (gate or back corner)
SHOPS = {
    "warteg": (warteg, dict(wall=P_OCHRE, H=17.6, roof="pelana", face=-9.4, edge=-16.2, shed=SENG, sign=SP_GREEN, upper="roster", ends=(1,))),
    "buah": (buah, dict(wall=P_MINT, H=20.4, roof="datar", face=-9.0, edge=-16.0, shed=GENTENG, sign=SP_YELLOW, upper="jendela")),
    "daging": (daging, dict(wall=P_PINK, H=17.2, roof="gevel", face=-9.4, edge=-16.3, shed=SENG2, sign=SP_WHITE, upper="roster", ends=(-1,))),
    "tani": (tani, dict(wall=P_MINT, H=17.4, roof="gevel", face=-9.4, edge=-16.2, shed=SENG2, sign=SP_YELLOW, upper="roster", ends=(-1,))),
    "alat": (alat, dict(wall=P_CREAM, H=20.6, roof="pelana", face=-9.0, edge=-16.0, shed=GENTENG, sign=SP_WHITE, upper="jendela")),
    "pakaian": (pakaian, dict(wall=P_SKY, H=18.6, roof="datar", face=-9.4, edge=-16.3, shed=SENG, sign=SP_GREEN, upper="roster", ends=(1,))),
}
# market frame: x right, y back (Blender), yaw of the front. Gate end first; left feeds people, right feeds the farm.
SIDE, ROW = 48.0, (-26.1, 0.5, 27.1)
PLACES = {n: [-SIDE, ROW[i], -90] for i, n in enumerate(("warteg", "buah", "daging"))}
PLACES.update({n: [SIDE, ROW[i], 90] for i, n in enumerate(("tani", "alat", "pakaian"))})
CLOSED = {"warteg": "pintu_kiri", "buah": "pintu_kanan", "daging": "pintu_kanan"}  # which half stands open


def atlas(folder, name):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = True
    b = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = 0.85
    b.inputs["Specular IOR Level"].default_value = 0.2
    t = mat.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(os.path.join(HERE, "..", folder, "textures", name + ".png"))
    mat.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    return mat


ROOF_AT = (0, -0.35)  # middle of the hall roof, in the market's frame
HX, HY = 48.8, 39.85  # half the roof: its eaves pass over every shop, its ends over the front building and the back wall
WX, WALL_Y = 47.2, (-39.2, 38.9)  # the walls that close the hall between the shops' roofs and this one
PX, OX = 25.0, 9.0  # posts, inner struts
ROWS = [y - ROOF_AT[1] for y in (-34.5, -20, -5.5, 9, 23.5, 37.5)]  # clear of the stalls and of the pendopo
GLASS_Y, GLASS_X = [y - ROOF_AT[1] for y in (-27.25, -12.75, 1.75, 16.25, 30.5)], (13.0, 31.0)  # glass tiles, between the trusses
# hanging lamps in the market's frame: x, y, height of the bulb
HALL_STRINGS = json.load(open(os.path.join(HERE, "..", "pasar_dalam", "denah", "tata_letak.json"), encoding="utf-8"))["lampu"]
HALL_LAMPS = [(1, -27, 15.2), (1, -12.7, 15.6), (1, 2, 18.6)] + [(s * 36, y, 13.6) for y in (-27, -12.7, 2, 16.5, 31) for s in (-1, 1)]


def slope_z(x):
    return 23.9 + (HX - abs(x)) * 0.27  # the highest shop ends at 23.2


def patch(m, s, x0, x1, y0, y1, tile, cell, under=None, lift=0.0):
    """A piece of the roof on side s between x0 (low) and x1 (high)."""
    p = [V(s * x0, y0, slope_z(x0) + lift), V(s * x0, y1, slope_z(x0) + lift), V(s * x1, y1, slope_z(x1) + lift), V(s * x1, y0, slope_z(x1) + lift)]
    p = p if s > 0 else p[::-1]
    m.poly(p, tile, cell)
    if under:
        m.poly([q - UP * 0.25 for q in reversed(p)], under[0], under[1])


def atap_los():
    """One tiled roof over the whole market (the owner's photo of a covered pasar, with the shops' own tiles): straight eaves above every
    shop, plastered walls with vents under them so no gap is left, open trusses, hanging lamps and painted scalloped boards."""
    m = M["Mesh"]()
    tiles, planks = (9.6, 10.2), (PAPAN, (16, 14))
    cuts = [-HY] + [v for y in GLASS_Y for v in (y - 1.4, y + 1.4)] + [HY]
    a, b = WALL_Y[0] - ROOF_AT[1], WALL_Y[1] - ROOF_AT[1]
    for s in (-1, 1):
        patch(m, s, HX, GLASS_X[1], -HY, HY, GENTENG, tiles, planks)
        patch(m, s, GLASS_X[0], 0, -HY, HY, GENTENG, tiles, planks)
        for k in range(0, len(cuts), 2):  # between the glass tiles
            patch(m, s, GLASS_X[1], GLASS_X[0], cuts[k], cuts[k + 1], GENTENG, tiles, planks)
        z = slope_z(HX)
        m.box(*sorted((s * (HX - 0.12), s * (HX + 0.1))), -HY, HY, z - 0.6, z + 0.06, KAYU, (16, 2))
        # wall from behind the shops up to the roof
        top = slope_z(WX) - 0.2
        for d, n in ((0, -s), (0.3, s)):
            x = s * (WX + d)
            M["quad"](m, [(x, a, 14.0), (x, b, 14.0), (x, b, top), (x, a, top)], P_CREAM, (n, 0, 0), 12)
        m.box(*sorted((s * (WX - 0.25), s * WX)), a, b, 16.0, 16.6, KAYU, 16, skip="fb")
        for i in range(9):
            y = a + (b - a) * (i + 0.5) / 9
            M["quad"](m, [(s * (WX - 0.05), y - 2.6, 18.2), (s * (WX - 0.05), y + 2.6, 18.2), (s * (WX - 0.05), y + 2.6, 21.6), (s * (WX - 0.05), y - 2.6, 21.6)], ROSTER, (-s, 0, 0), fit=True)
        # beams along the hall
        for x, w, h in ((PX, 0.6, 0.9), (OX, 0.4, 0.7), (17, 0.3, 0.4), (33, 0.3, 0.4), (41, 0.3, 0.4)):
            z = slope_z(x) - 0.3
            m.box(s * x - w / 2, s * x + w / 2, a, b, z - h, z, KAYU, 16, skip="ufb")
        for y in ROWS:
            x, open_row = s * PX, abs(y + ROOF_AT[1] - 23.5) > 1  # the pendopo stands under the other one
            m.box(x - 0.7, x + 0.7, y - 0.7, y + 0.7, 0, 2.7, KERAMIK, 2.7, skip="d")
            m.box(x - 0.45, x + 0.45, y - 0.45, y + 0.45, 2.7, slope_z(PX) - 1.0, P_WHITE, 14, skip="du")
            collide("atap_los", x - 0.7, x + 0.7, y - 0.7, y + 0.7, 0, 28, "tiang")
            m.beam((s * WX, y, slope_z(WX) - 0.7), (0, y, slope_z(0) - 0.7), 0.45, KAYU, 0.8, 16)  # rafter
            m.box(*sorted((x, s * WX)), y - 0.2, y + 0.2, 22.6, 23.2, KAYU, 16, skip="lr")  # tie to the wall
            for x1 in (17.0, 33.0):
                m.beam((x, y, 23.2), (s * x1, y, slope_z(x1) - 0.9), 0.36, KAYU, cell=12)
            m.beam((s * (WX - 0.2), y, 19.6), (s * 42.5, y, 22.7), 0.34, KAYU, cell=12)
            for d in (-1, 1):
                if not a < y + d * 3.8 < b:
                    continue
                m.beam((x, y + d * 0.3, 25.2), (x, y + d * 3.4, slope_z(PX) - 1.1), 0.32, KAYU, cell=12)
            if open_row:
                m.beam((s * OX, y, 23.0), (s * OX, y, slope_z(OX) - 0.9), 0.36, KAYU, cell=12)
                m.beam((s * OX, y, 23.0), (s * 17.0, y, slope_z(17.0) - 0.9), 0.32, KAYU, cell=12)
                m.beam((s * OX, y, 23.0), (0, y, slope_z(0) - 1.0), 0.32, KAYU, cell=12)
                if s > 0:
                    m.box(-PX, PX, y - 0.22, y + 0.22, 22.6, 23.2, KAYU, 16, skip="lr")
        # painted boards above the shops, scalloped along the top
        x, n = s * (WX - 0.35), 9
        for i in range(n):
            y0, y1 = a + (b - a) * i / n + 0.05, a + (b - a) * (i + 1) / n - 0.05
            t = (CHILI, BIRU, JERUK, HIJAU)[(i + (s > 0) * 2) % 4]
            M["quad"](m, [(x, y0, 11.0), (x, y1, 11.0), (x, y1, 14.4), (x, y0, 14.4)], t, (-s, 0, 0), 12)
            m.box(*sorted((x, x + s * 1.2)), y0, y1, 10.75, 11.0, P_WHITE, 10, skip="u")
            w = (y1 - y0) / 6
            for k in range(6):
                c = y0 + k * w
                arc = [(x, c, 14.4), (x, c + w, 14.4), (x, c + w * 0.86, 14.95), (x, c + w * 0.5, 15.2), (x, c + w * 0.14, 14.95)]
                M["quad"](m, arc, t, (-s, 0, 0), 12)
    # gable walls over the front building and the back wall
    for y, n, low in ((a, -1, 17.5), (b, 1, 21.9)):  # the front one goes down behind the roofs of the front shops
        for d in (0, 0.3):
            q = y + n * d
            M["quad"](m, [(-WX - 0.3, q, low), (WX + 0.3, q, low), (WX + 0.3, q, slope_z(WX) - 0.2), (0, q, slope_z(0) - 0.2), (-WX - 0.3, q, slope_z(WX) - 0.2)],
                      P_CREAM, (0, n if d else -n, 0), 14)
        for x in (-30, -20, 20, 30):
            for q, k in ((y - n * 0.05, -n), (y + n * 0.35, n)):
                M["quad"](m, [(x - 2.6, q, 23.6), (x + 2.6, q, 23.6), (x + 2.6, q, 27.0), (x - 2.6, q, 27.0)], ROSTER, (0, k, 0), fit=True)
        for s in (-1, 1):
            e = n * HY
            m.beam((s * HX, e, slope_z(HX) - 0.1), (0, e, slope_z(0) - 0.1), 0.35, KAYU, 0.9, 16)
            m.beam((s * HX, e, slope_z(HX) + 0.35), (0, e, slope_z(0) + 0.35), 0.8, WUWUNG, 0.4, 8)
    m.box(-WX, WX, b, 40.3 - ROOF_AT[1], 21.9, 22.3, KAYU, 16, skip="lr")  # shelf between that wall and the back wall
    m.beam((0, -HY, slope_z(0) + 0.15), (0, HY, slope_z(0) + 0.15), 1.1, WUWUNG, 0.8, 8)
    for x, y, up in HALL_STRINGS:  # the cords that hold the strings of small bulbs
        for dx in (-7, 7):
            q = (x + dx - ROOF_AT[0], y - ROOF_AT[1])
            m.box(q[0] - 0.04, q[0] + 0.04, q[1] - 0.04, q[1] + 0.04, 12.4 + up, slope_z(q[0]) - 0.3, IRON, 24, skip="du")
    for x, y, z in HALL_LAMPS:  # a cable and an enamel shade; the game makes the bulb
        x, y = x - ROOF_AT[0], y - ROOF_AT[1]
        m.box(x - 0.05, x + 0.05, y - 0.05, y + 0.05, z + 0.9, slope_z(x) - 0.3, IRON, 24, skip="du")
        m.prism((x, y, z + 0.1), 1.35, 0.3, 0.8, P_WHITE, 8)
    return m


def atap_terang():
    """The glass tiles of that roof: a mesh of their own, so the game can make them see-through and let the sun in."""
    m = M["Mesh"]()
    for s in (-1, 1):
        for y in GLASS_Y:
            patch(m, s, GLASS_X[1], GLASS_X[0], y - 1.4, y + 1.4, P_CREAM, 24, (P_CREAM, 24), -0.05)
    return m


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    house, stock = atlas("pasar_muka", "pasar_muka_atlas"), atlas("pasar_dalam", "pasar_dalam")
    stats, front = {}, {}

    def keep(name, mesh, limit, mat=None):
        ob = M["make_object"](name, mesh, mat) if mat else I["make_object"](name, mesh, [stock], bpy.context.scene.collection)
        size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 1) for i in range(3)]
        stats[name] = {"tris": mesh.tris(), "size_xyz": size}
        print(f"ITEM {name} tris={mesh.tris()} limit={limit} {'OVER' if mesh.tris() > limit else 'ok'} size={size}")
        return ob

    for i, (name, (goods, look)) in enumerate(SHOPS.items()):
        keep("ruko_" + name, building("ruko_" + name, **look), 1800, house)
        g = I["Mesh"]()
        goods(g, look["face"], look["edge"], random.Random(40 + i))
        if look["roof"] == "datar":
            laundry(g, look["face"], look["H"], (WHITE, BATIK, BLUE, RED, WHITE) if name == "buah" else (BATIK, DENIM, BATIK, PINK, YELLOW))
        front["isi_" + name] = round(-min(p[1] for p in g.v if p[2] < look["H"] - 1), 2)  # how far the goods reach, roof laundry left out
        keep("isi_" + name, g, 4500)
    keep("atap_los", atap_los(), 6000, house)
    keep("atap_terang", atap_terang(), 400, house)
    for name, up in (("pintu_kiri", -1), ("pintu_kanan", 1)):
        keep(name, doors(name, up), 100, house)
    print("TOTAL", sum(s["tris"] for s in stats.values()))
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin", "colliders": COLLIDERS, "boards": BOARDS, "stats": stats,
                   "places_blender_xy_yaw": PLACES, "roof_blender_xy": ROOF_AT, "roof_half": [HX, HY], "lamps_blender_xyz": HALL_LAMPS, "closed": CLOSED, "front": front, "faces": {n: s[1]["face"] for n, s in SHOPS.items()}}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "ruko_samping.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "ruko_samping.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
