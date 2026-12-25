"""Build UBENGKEL, the village motorbike workshop, and what a vehicle carries.

    blender --background --factory-startup --python assets/bengkel/build_bengkel.py

Writes textures/bengkel.png, bengkel.blend, bengkel.glb and boxes.json (colliders, boards for text, lamps, the lift).
1 Blender unit = 1 stud, ground z = 0, front faces -Y, origin = centre of the base (28 wide, 22 deep: Shared/Bengkel).
Mesh builder and painters are reused from assets/lobby, which has them from assets/village_set2.
"""

import json
import math
import os
import random
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(HERE, "..", "pohon_variasi"))


def load(folder, script):
    path = os.path.join(HERE, "..", folder, script)
    code = open(path, encoding="utf-8").read().rstrip()
    assert code.endswith("\nmain()")
    space = {"__file__": os.path.abspath(path), "__name__": folder}
    exec(compile(code[: -len("main()")], path, "exec"), space)
    return space


L = load("lobby", "build_lobby.py")
S2 = L["S2"]
globals().update({k: v for k, v in L.items() if not k.startswith("__") and k not in ("HERE", "main", "load", "cells", "rect")})
S2["TEX"] = os.path.join(HERE, "textures")
for table in (COLLIDERS, SIGNS, LAMPS, SEATS):
    table.clear()


# Atlas ------------------------------------------------------------------------------------------
(K_WALL, K_RED, K_FLOOR, K_TILE, K_SENG, K_SENG2, K_DARK, K_WARM, K_DOOR, K_PEG, K_POSTER, K_TYRE, K_WICKER, K_SACK, K_A, K_B) = map(Own, range(16))
_K = ["8d9299", "f2c230", "2b2826", "c3342a", "2f5f9a", "f4efe2", "2f8a4c", "e8772a",
      "6b6f76", "b98a4a", "9ccf3f", "8fc4dc", "4a4d54", "d8dcdf", "6a2f22", "ffe9b8"]
(STEEL, GOLD, INK, ROSE, NAVY, PALE, LEAFY, AMBER, GREY, TAN, PETROL, WATER, SLATE, SHINE, OXIDE, GLOW) = [("K", q) for q in range(16)]
ALIASES = {OLDW: K_WARM, WARMW: K_WARM, DARKW: K_DARK, SENG: K_SENG, SENG2: K_SENG2, GENTENG: K_TILE, BILIK: K_WICKER, BURLAP: K_SACK,
           PLASTER: K_WALL, BATU: K_FLOOR, BAMBOO: K_WARM}


def rect(tile):
    q = None
    if isinstance(tile, tuple) and not isinstance(tile, Own):
        tile, q = tile
        tile = K_B if tile == "K" else K_A
    elif not isinstance(tile, Own):
        tile = ALIASES[tile]
    r, c = divmod(int(tile), 4)
    u0, v0, s = c * 0.25, r * 0.25, 0.25
    if q is not None:
        s = 0.0625
        u0, v0 = u0 + (q % 4) * s, v0 + (q // 4) * s
    pad = 3 / ATLAS
    return 0, u0 + pad, v0 + pad, s - 2 * pad, s - 2 * pad


S2["rect"] = rect
S2["is_swatch"] = lambda tile: isinstance(tile, tuple)


def wall(h, seed, worn):
    """Limewashed plaster: hand strokes, a few stains that run down, hairline cracks."""
    u, v = grid()
    g = paint(h, (0.9 + 0.14 * fbm(20, 26, seed)) * (0.93 + 0.12 * fbm(3, 4, seed + 1)))
    streak = step(0.6, 0.8, fbm(26, 2, seed + 2)) * step(0.25, 0.9, fbm(4, 3, seed + 3))
    g = mix(g, paint("8d7a5e"), streak * worn)
    g = mix(g, paint("b9b0a0"), step(0.72, 0.78, fbm(7, 7, seed + 4)) * worn * 1.1)
    return mix(g, paint("6b5d4b"), (np.abs(fbm(5, 5, seed + 5) - 0.5) < 0.0035) * worn * 0.5)


def concrete():
    u, v = grid()
    g = paint("9c988f", 0.86 + 0.24 * fbm(30, 30, 701) + 0.12 * (fbm(4, 4, 702) - 0.5))
    g = mix(g, paint("37342f"), step(0.66, 0.76, fbm(4, 4, 703)) * 0.62)  # oil
    joint = (np.abs(u - 0.5) < 0.006) | (np.abs(v - 0.5) < 0.006)
    return mix(g, paint("5f5b54"), joint * 0.7)


def door():
    """A rolling door: narrow steel slats."""
    u, v = grid()
    s = (v * 16) % 1
    g = paint("8f979e", 0.68 + 0.42 * step(0.05, 0.6, s) - 0.34 * step(0.84, 0.98, s))
    g = mix(g, paint("7b4a30"), step(0.7, 0.82, fbm(18, 9, 711)) * 0.4)
    return g * (0.93 + 0.12 * fbm(5, 5, 712))[..., None]


def pegboard():
    """The tool board: every tool has its painted outline, and two outlines are empty."""
    u, v = grid()
    g = paint("d8a452", 0.9 + 0.16 * fbm(16, 16, 721))
    hole = np.hypot((u * 22) % 1 - 0.5, (v * 22) % 1 - 0.5) < 0.13
    return mix(g, paint("7d5a28"), hole * 0.7)


def posters():
    """Four faded oil adverts, no real brand."""
    u, v = grid()
    cu, cv = (u * 2).astype(int), (v * 2).astype(int)
    fu, fv = (u * 2) % 1, (v * 2) % 1
    back = np.array([rgb(h) for h in ("c3342a", "2f5f9a", "2f8a4c", "e9b52c")])[cu + 2 * cv]
    ink = np.array([rgb(h) for h in ("f2c230", "f4efe2", "f2c230", "c3342a")])[cu + 2 * cv]
    g = back * (0.8 + 0.35 * fv)[..., None]
    ray = (np.sin(np.arctan2(fv - 0.45, fu - 0.5) * 14) > 0.2) * 0.16
    g = mix(g, ink, ray)
    can = (np.abs(fu - 0.5) < 0.16) & (fv > 0.2) & (fv < 0.62) | (np.abs(fu - 0.56) < 0.06) & (fv >= 0.6) & (fv < 0.72)
    g = mix(g, paint("2b2826"), can * 1.0)
    g = mix(g, ink, ((np.abs(fu - 0.5) < 0.12) & (np.abs(fv - 0.4) < 0.1)) * 1.0)
    g = mix(g, ink, ((np.abs(fv - 0.86) < 0.045) & (np.abs(fu - 0.5) < 0.36)) * 1.0)
    g = mix(g, ink, ((np.abs(fv - 0.1) < 0.025) & (np.abs(fu - 0.5) < 0.26)) * 1.0)
    g = mix(g, paint("e9dfc6"), ((fu < 0.04) | (fu > 0.96) | (fv < 0.04) | (fv > 0.96)) * 1.0)
    return mix(g, paint("d9cba4"), 0.16 + 0.12 * fbm(8, 8, 731))


def tyre_tread():
    u, v = grid()
    zig = np.abs(((v * 10 + 0.35 * np.abs(((u * 2) % 1) - 0.5) * 2) % 1) - 0.5)
    g = paint("2c2c31", 0.86 + 0.24 * fbm(20, 20, 741))
    g = mix(g, paint("121215"), (zig < 0.13) * 0.9)
    return mix(g, paint("8f7758"), step(0.55, 0.85, fbm(6, 6, 742)) * 0.22)


def cells():
    return [wall("efe3c6", 751, 0.32), wall("b8392d", 761, 0.42), concrete(), genteng(), seng("9a9d98", "87492c", 110, 0.4), seng("7f959c", "8f5232", 130, 0.3),
            boards("5c4030", 102, 4), boards("a87848", 100, 6), door(), pegboard(), posters(), tyre_tread(), anyaman("cfa762", "8f6a38", 120), burlap(), swatches(S2["_P"]),
            swatches(_K, 204, 0.18)]


# Pieces -----------------------------------------------------------------------------------------
def facing(axis, at):
    """Takes a thing built round the upright axis and lays its axis along x or y."""
    c = V(*at)
    if axis == "z":
        return lambda p: V(p.x, p.y, p.z) + c
    if axis == "x":
        return lambda p: V(p.z, p.x, p.y) + c
    return lambda p: V(p.x, -p.z, p.y) + c


def tyre(m, at, r=1.25, w=0.8, axis="z", rim=True, sides=14):
    """Tread, shoulders and sidewall, open in the middle or with a pressed steel rim."""
    t, h = Mesh(), w / 2
    t.lathe((0, 0, 0), [(-h * 0.72, r), (h * 0.72, r)], K_TYRE, sides, cap=False, urep=1)
    for s in (1, -1):
        ring = [(h * 0.72, r), (h, r * 0.9), (h, r * 0.66), (h * 0.7, r * 0.58)]
        t.lathe((0, 0, 0), ring if s > 0 else [(-z, q) for z, q in ring][::-1], INK, sides, cap=False)
    inner = [(-h * 0.7, r * 0.58), (h * 0.7, r * 0.58)]
    n = len(t.f)
    t.lathe((0, 0, 0), inner, INK, sides, cap=False)
    if rim:
        t.lathe((0, 0, 0), [(-h * 0.3, r * 0.58), (h * 0.35, r * 0.56), (h * 0.35, 0.01)], SHINE, sides, cap=False)
        t.lathe((0, 0, 0), [(-h * 0.35, 0.01), (-h * 0.35, r * 0.56), (h * 0.3, r * 0.58)], STEEL, sides, cap=False)
        t.lathe((0, 0, 0), [(-h * 0.6, r * 0.16), (h * 0.62, r * 0.16)], GREY, 8)
    else:
        for f in range(n, len(t.f)):
            t.f[f] = t.f[f][::-1]
            t.uv[f] = t.uv[f][::-1]
    m.append(t, facing(axis, at))


def tiles_roof(m, x0, x1, y0, z0, y1, z1, courses=5):
    """Clay tiles in courses that lap, from the eave (y0, z0) up to the ridge (y1, z1)."""
    for k in range(courses):
        a, b = k / courses, min(1.0, (k + 1.12) / courses)
        ya, za, yb, zb = y0 + (y1 - y0) * a, z0 + (z1 - z0) * a, y0 + (y1 - y0) * b, z0 + (z1 - z0) * b
        lift = 0.26
        c = [V(x0, ya, za), V(x1, ya, za), V(x1, yb, zb - 0.12), V(x0, yb, zb - 0.12)]
        top = [V(x0, ya, za + lift), V(x1, ya, za + lift), V(x1, yb, zb), V(x0, yb, zb)]
        if y1 < y0:
            c, top = [c[1], c[0], c[3], c[2]], [top[1], top[0], top[3], top[2]]
        m.hexa(c + top, K_TILE, 3.4, skip="d")
    if y1 < y0:  # boards under the tiles
        x0, x1 = x1, x0
    under = [V(x0, y0, z0 - 0.02), V(x1, y0, z0 - 0.02), V(x1, y1, z1 - 0.14), V(x0, y1, z1 - 0.14)]
    m.out(under, K_DARK, (0, 0, -1), cell=4.0)


def spanner(m, x, y, z, length, tile=SHINE):
    m.box(x - 0.11, x + 0.11, y - 0.07, y, z - length, z, tile, skip="b")
    for q in (z, z - length):
        t = Mesh()
        t.lathe((0, 0, 0), [(-0.05, 0.3), (0.05, 0.3)], tile, 8)
        m.append(t, facing("y", (x, y - 0.05, q)))


def bottle(m, x, y, z, tile, s=1.0):
    m.lathe((x, y, z), [(0, 0.36 * s), (0.95 * s, 0.36 * s), (1.2 * s, 0.15 * s), (1.5 * s, 0.15 * s)], tile, 7)
    m.lathe((x, y, z + 1.5 * s), [(0, 0.19 * s), (0.18 * s, 0.19 * s)], ROSE, 6)


def oilcan(m, x, y, z, tile, lid=INK):
    m.box(x - 0.42, x + 0.42, y - 0.26, y + 0.26, z, z + 1.15, tile, skip="d", top=0.92)
    m.box(x - 0.26, x + 0.26, y - 0.28, y - 0.26, z + 0.25, z + 0.8, PALE, skip="bdlru")
    m.lathe((x + 0.2, y, z + 1.15), [(0, 0.13), (0.22, 0.13)], lid, 6)


FLOOR, TOP = 0.6, 12.0
RIDGE_Y, RIDGE_Z, EAVE_F, EAVE_B = 3.6, 17.4, -4.4, 11.6


def ubengkel():
    """Limewashed walls with an oxblood foot, tiled gable, an old zinc canopy over the bays, a truck tyre on the ridge."""
    m, item = Mesh(), "ubengkel"
    # floor and ramp
    m.box(-14, 14, -11, 11, -2.6, FLOOR, K_FLOOR, 9.0, skip="d")
    solid(item, -14, 14, -11, 11, -2.4, FLOOR)
    m.hexa([V(-12.6, -13.6, -0.4), V(2.4, -13.6, -0.4), V(2.4, -11, -0.4), V(-12.6, -11, -0.4),
            V(-12.6, -13.6, 0.02), V(2.4, -13.6, 0.02), V(2.4, -11, FLOOR), V(-12.6, -11, FLOOR)], K_FLOOR, 9.0, skip="db")
    # walls: y -3 is the open front, 11 the back
    foot = 4.0

    def panel(x0, x1, y0, y1, z1=TOP, skip="d"):
        m.box(x0, x1, y0, y1, FLOOR, foot, K_RED, 6.0, skip=skip + "u")
        m.box(x0, x1, y0, y1, foot, z1, K_WALL, 7.0, skip="d")
        m.box(x0 - 0.12, x1 + 0.12, y0 - 0.12, y1 + 0.12, foot - 0.16, foot + 0.16, PALE)
        solid(item, x0, x1, y0, y1, FLOOR, z1)

    panel(-13.8, 13.8, 10.2, 10.9)
    for s in (-1, 1):
        x = s * 13.45
        panel(x - 0.35, x + 0.35, -3.3, 10.2)
        # gable wall
        for (ya, yb) in ((-3.3, RIDGE_Y), (RIDGE_Y, 10.9)):
            za, zb = (TOP, RIDGE_Z - 0.55) if ya < 0 else (RIDGE_Z - 0.55, TOP)
            for off, hint in ((0.35, 1), (-0.35, -1)):
                m.out([(x + off, ya, TOP), (x + off, yb, TOP), (x + off, yb, zb if zb > TOP else TOP + 0.01), (x + off, ya, za if za > TOP else TOP + 0.01)], K_WALL, (hint, 0, 0), cell=7.0)
        for i in range(3):  # breathing slits
            m.box(x - 0.42, x + 0.42, RIDGE_Y - 1.7 + i * 1.35, RIDGE_Y - 1.0 + i * 1.35, 12.7, 14.2, INK, skip="ud")
        # a window with bars
        m.box(x - 0.45, x + 0.45, 1.6, 5.8, 5.6, 9.4, K_DARK, 4.0)
        m.box(x - 0.5, x + 0.5, 1.95, 5.45, 5.95, 9.05, INK)
        for k in range(5):
            m.box(x - 0.6, x + 0.6, 2.25 + k * 0.7, 2.4 + k * 0.7, 5.95, 9.05, STEEL, skip="ud")
    # front posts, lintel and the rolled-up doors
    for x in (-13.45, 2.9, 13.45):
        m.box(x - 0.55, x + 0.55, -3.9, -2.8, FLOOR, TOP, K_WALL if x != 2.9 else K_RED, 6.0, skip="d")
        solid(item, x - 0.55, x + 0.55, -3.9, -2.8, FLOOR, TOP)
    m.box(-13.8, 13.8, -3.75, -2.95, 10.6, TOP, K_WALL, 7.0)
    for x0, x1 in ((-12.9, 2.35), (3.45, 12.9)):
        m.box(x0, x1, -2.95, -2.7, 9.3, 10.7, K_DOOR, 6.0)
        m.box(x0, x1, -3.0, -2.6, 9.12, 9.34, GREY)
        t = Mesh()
        t.lathe((0, 0, 0), [(0, 0.75), (x1 - x0, 0.75)], K_DOOR, 9)
        m.append(t, facing("x", (x0, -2.05, 10.55)))
        for x in (x0 + 0.1, x1 - 0.1):
            m.box(x - 0.14, x + 0.14, -3.0, -2.62, FLOOR, 9.3, GREY, skip="ud")
    # roof
    tiles_roof(m, -15.2, 15.2, EAVE_F, TOP + 0.1, RIDGE_Y, RIDGE_Z)
    tiles_roof(m, -15.2, 15.2, EAVE_B, TOP + 0.1, RIDGE_Y, RIDGE_Z)
    for i in range(16):
        x = -15.2 + i * 1.9
        t = Mesh()
        t.lathe((0, 0, 0), [(0, 0.62), (2.0, 0.52)], TERRA, 7)
        m.append(t, facing("x", (x, RIDGE_Y, RIDGE_Z + 0.1)))
    for s in (-1, 1):
        for (ya, yb) in ((EAVE_F, RIDGE_Y), (EAVE_B, RIDGE_Y)):
            m.beam((s * 15.1, ya, TOP - 0.05), (s * 15.1, yb, RIDGE_Z - 0.2), 0.3, K_DARK, 0.8, 4.0)
    m.box(-15.1, 15.1, EAVE_F - 0.12, EAVE_F + 0.1, TOP - 0.35, TOP + 0.22, K_DARK, 4.0)
    solid(item, -15, 15, -4, 11.4, TOP, TOP + 1.2)
    # canopy: loose zinc over a steel frame
    tin(m, -14.6, 14.6, -11.8, 9.35, -3.6, 11.5, 10, 6, (SENG, SENG2, SENG))
    for x in (-13.4, -4.5, 4.5, 13.4):
        m.beam((x, -11.4, 9.25), (x, -3.6, 11.3), 0.22, NAVY)
    m.beam((-13.8, -11.2, 9.15), (13.8, -11.2, 9.15), 0.36, NAVY)
    for x in (-13.3, 13.3):
        m.tube([(x, -11.2, FLOOR), (x, -11.2, 9.2)], 0.28, NAVY, 8)
        for k in range(5):
            m.lathe((x, -11.2, FLOOR + k * 0.6), [(0, 0.44), (0.6, 0.44)], INK if k % 2 else GOLD, 8, cap=k in (0, 4))
        solid(item, x - 0.45, x + 0.45, -11.65, -10.75, FLOOR, 9)
    # the name on a board above the canopy, held by two struts
    m.box(-9.6, 9.6, -6.5, -6.15, 12.1, 16.0, K_DARK, 6.0)
    m.box(-9.25, 9.25, -6.6, -6.5, 12.95, 15.7, INK, skip="b")
    for i in range(20):  # chequered foot
        for r in range(2):
            m.box(-9.25 + i * 0.925, -9.25 + (i + 1) * 0.925, -6.6, -6.5, 12.3 + r * 0.32, 12.62 + r * 0.32, PALE if (i + r) % 2 else INK, skip="blrud")
    for a, b in (((-9.85, 11.95), (9.85, 12.25)), ((-9.85, 15.85), (9.85, 16.15))):
        m.box(a[0], b[0], -6.72, -6.05, a[1], b[1], GOLD)
    for s in (-1, 1):
        m.box(s * 9.7 - 0.15, s * 9.7 + 0.15, -6.72, -6.05, 12.0, 16.1, GOLD)
        m.beam((s * 6.5, -6.2, 10.9), (s * 6.5, -6.2, 12.2), 0.3, GREY)
        m.beam((s * 6.5, -6.1, 15.2), (s * 6.5, -2.4, 13.6), 0.22, GREY)
    sign(item, 0, -6.63, 14.32, 17.6, 2.5)
    # a truck tyre stands on the ridge, visible from the road
    tyre(m, (10.2, RIDGE_Y, RIDGE_Z + 3.0), 2.9, 1.7, "y", True, 18)
    m.box(8.6, 11.8, RIDGE_Y - 0.7, RIDGE_Y + 0.7, RIDGE_Z - 0.3, RIDGE_Z + 0.55, K_DARK, 3.0)

    # bay on the left: tool board, bench, compressor, posters
    m.box(-12.6, -2.6, 9.95, 10.2, 5.6, 9.9, K_PEG, 5.0, skip="b")
    for a, b, c, d in ((-12.8, -2.4, 5.4, 5.65), (-12.8, -2.4, 9.85, 10.1)):
        m.box(a, b, 9.85, 10.2, c, d, K_DARK, 4.0, skip="b")
    for i in range(7):
        spanner(m, -12.0 + i * 0.85, 9.93, 9.4, 1.1 + i * 0.3)
    for i, t in enumerate((ROSE, GOLD, LEAFY, NAVY)):
        x = -5.6 + i * 0.75
        m.lathe((x, 9.75, 8.5), [(0, 0.16), (0.8, 0.2), (0.95, 0.12)], t, 6)
        m.box(x - 0.05, x + 0.05, 9.7, 9.8, 7.3, 8.5, SHINE, skip="ud")
    m.box(-12.7, -2.4, 8.2, 10.1, 3.55, 3.85, K_WARM, (10.4, 2.0))
    m.box(-12.4, -2.7, 8.5, 10.1, FLOOR, 3.55, K_DARK, 5.0, skip="ud")
    solid(item, -12.7, -2.4, 8.2, 10.1, FLOOR, 3.85)
    for i in range(3):  # drawers of the tool chest, let into the bench
        m.box(-12.2, -8.6, 8.36, 8.5, 0.8 + i * 0.92, 1.62 + i * 0.92, ROSE, skip="b")
        m.box(-11.0, -9.8, 8.26, 8.36, 1.2 + i * 0.92, 1.34 + i * 0.92, SHINE, skip="b")
    m.box(-7.2, -5.9, 8.7, 9.7, 3.85, 4.35, GREY)  # vice
    m.box(-7.0, -6.1, 8.35, 8.7, 4.1, 4.7, SLATE)
    m.tube([(-6.55, 8.35, 4.35), (-6.55, 7.6, 4.35)], 0.08, SHINE, 5)
    for i, t in enumerate((GOLD, ROSE, LEAFY)):
        oilcan(m, -4.9 + i * 0.95, 9.3, 3.85, t)
    t = Mesh()
    t.lathe((0, 0, 0), [(-2.1, 0.55), (-1.8, 1.05), (1.8, 1.05), (2.1, 0.55)], AMBER, 12)
    m.append(t, facing("x", (-0.1, 9.0, 2.3)))
    for x in (-1.4, 1.2):
        m.box(x - 0.18, x + 0.18, 8.2, 9.8, FLOOR, 1.6, INK, skip="d")
    m.box(-1.3, 0.3, 8.4, 9.6, 3.3, 4.5, SLATE)
    tyre(m, (0.95, 9.0, 4.0), 0.8, 0.3, "x", True, 12)
    m.tube([(1.6, 8.3, 2.4), (1.9, 7.6, 1.2), (0.9, 6.9, 0.72), (-0.6, 7.1, 0.7), (-1.6, 6.7, 0.7)], 0.1, ROSE, 5)
    solid(item, -2.3, 2.1, 8.0, 10.0, FLOOR, 4.6)
    m.out([(-1.9, 10.15, 6.0), (1.9, 10.15, 6.0), (1.9, 10.15, 9.8), (-1.9, 10.15, 9.8)], K_POSTER, (0, -1, 0), uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    # the lift: two plates on a scissor
    for z0, z1, w, t in ((FLOOR, FLOOR + 0.3, 1.5, INK), (1.36, 1.62, 1.6, NAVY)):
        m.box(-7.6 - w, -7.6 + w, -1.6, 6.4, z0, z1, t)
    for s in (-1, 1):
        m.beam((-7.6 + s * 1.0, -1.0, FLOOR + 0.3), (-7.6 + s * 1.0, 5.6, 1.4), 0.24, SHINE)
        m.beam((-7.6 + s * 0.7, 5.6, FLOOR + 0.3), (-7.6 + s * 0.7, -1.0, 1.4), 0.24, SHINE)
        m.box(-7.6 + s * 1.5, -7.6 + s * 1.62, -1.6, 6.4, 1.36, 1.66, GOLD)
    solid(item, -9.2, -6.0, -1.6, 6.4, FLOOR, 1.62)

    # shop on the right: counter, shelves, tyres on a pipe
    m.box(4.2, 12.4, -1.9, 0.0, FLOOR, 3.7, K_WARM, 4.0, skip="ud")
    m.box(3.9, 12.7, -2.2, 0.3, 3.7, 4.0, K_DARK, (8.8, 2.5))
    m.box(5.2, 11.4, -1.98, -1.9, 1.3, 3.1, PALE, skip="b")
    solid(item, 3.9, 12.7, -2.2, 0.3, FLOOR, 4.0)
    sign(item, 8.3, -2.01, 2.2, 5.9, 1.55)
    m.box(10.6, 12.2, -1.4, -0.2, 4.0, 4.9, LEAFY, skip="d")  # cash box
    m.box(10.9, 11.9, -1.45, -1.4, 4.3, 4.6, INK, skip="b")
    glass_kopi(m, 5.0, -1.0, 4.0, 1.5)
    for z in (2.6, 5.0, 7.4):
        m.box(3.9, 12.9, 8.5, 10.2, z, z + 0.22, K_WARM, 5.0)
    for x in (3.8, 8.4, 13.0):
        m.box(x - 0.14, x + 0.14, 8.5, 10.2, FLOOR, 9.4, K_DARK, 4.0, skip="d")
    solid(item, 3.7, 13.1, 8.5, 10.2, FLOOR, 9)
    rng = random.Random(8)
    for row, z in enumerate((2.82, 5.22, 7.62)):
        for i in range(8):
            x = 4.5 + i * 1.1 + (0.35 if i > 3 else 0)
            if (i // 2 + row) % 2:
                m.box(x - 0.46, x + 0.46, 8.9, 9.8, z, z + 0.85, (TAN, ROSE, NAVY, AMBER)[(i // 2) % 4], skip="d")
            else:
                oilcan(m, x, 9.2, z, (ROSE, GOLD, LEAFY, NAVY)[(i // 2 + row) % 4])
    m.tube([(3.4, 4.4, 10.3), (13.1, 4.4, 10.3)], 0.13, STEEL, 6)
    for i in range(4):
        tyre(m, (5.0 + i * 2.15, 4.4, 9.1), 1.15, 0.62, "y", False, 14)
    # outside: petrol by the bottle, a pile of tyres, the puncture tub and a bench
    for z in (1.5, 3.5):
        m.box(8.6, 13.0, -9.7, -8.1, z, z + 0.24, K_WARM, 4.0)
    for x in (8.6, 13.0):
        m.box(x - 0.16, x + 0.16, -9.7, -8.1, FLOOR, 6.9, K_DARK, 4.0, skip="d")
    m.box(8.3, 13.3, -9.95, -9.65, 5.7, 7.1, ROSE)
    sign(item, 10.8, -9.98, 6.4, 4.7, 1.15)
    for i in range(4):
        bottle(m, 9.35 + i * 0.98, -8.9, 3.74, PETROL)
        if i % 3 < 2:
            m.box(9.0 + i * 0.98, 9.8 + i * 0.98, -9.3, -8.4, 1.74, 2.6, (TAN, NAVY, TAN, ROSE)[i], skip="d")
    solid(item, 8.4, 13.2, -9.8, -8.0, FLOOR, 7)
    for i in range(4):
        tyre(m, (-11.6 + 0.16 * (i % 2), -8.0, FLOOR + 0.42 + i * 0.84), 1.45, 0.84, "z", False, 14)
    solid(item, -13.0, -10.2, -9.4, -6.6, FLOOR, 3.9)
    m.lathe((-8.2, -8.6, FLOOR), [(0, 0.95), (0.9, 1.35), (0.98, 1.42)], NAVY, 12, cap=False)
    m.lathe((-8.2, -8.6, FLOOR + 0.6), [(0, 0.2), (0.02, 1.18)], WATER, 12)
    m.box(3.6, 7.6, -7.4, -5.9, 2.2, 2.5, K_WARM, (4.0, 1.5))
    for x in (4.0, 7.2):
        m.box(x - 0.2, x + 0.2, -7.2, -6.1, FLOOR, 2.2, K_DARK, 3.0, skip="ud")
    solid(item, 3.6, 7.6, -7.4, -5.9, FLOOR, 2.5)
    # the roadside board on its own post, outside the slab
    m.box(-13.95, -13.45, -12.4, -11.9, -1.5, 8.2, K_DARK, 4.0, skip="d")
    m.box(-16.2, -11.2, -12.75, -12.4, 5.6, 7.9, GOLD)
    m.box(-16.2, -11.2, -12.75, -12.4, 4.4, 5.4, PALE)
    sign(item, -13.7, -12.78, 6.75, 4.7, 2.0)
    sign(item, -13.7, -12.78, 4.9, 4.8, 0.86)
    solid(item, -14.0, -13.4, -12.4, -11.9, 0, 8)
    for x, y in ((-7.6, 2.4), (8.3, 3.0)):
        m.box(x - 2.4, x + 2.4, y - 0.22, y + 0.22, 11.2, 11.45, PALE)
        m.box(x - 2.2, x + 2.2, y - 0.12, y + 0.12, 11.04, 11.2, GLOW, skip="u")
        for s in (-1, 1):
            m.tube([(x + s * 1.8, y, 11.4), (x + s * 1.8, y, 13.6)], 0.04, INK, 3, cap=False)
        lamp(item, x, y, 10.9, "neon")
    return [(item, m)]


# What a vehicle carries; the origin is the middle of the vehicle's own base, or of the thing ---------------------------
def bronjong():
    """The pair of baskets every vegetable seller hangs over the back of a motorbike."""
    m = Mesh()
    for s in (-1, 1):
        x = s * 1.35
        lo, hi = [(x - 0.62, 1.3, 1.25), (x + 0.62, 1.3, 1.25), (x + 0.62, 3.3, 1.25), (x - 0.62, 3.3, 1.25)], []
        hi = [(x - 0.8, 1.05, 3.25), (x + 0.8, 1.05, 3.25), (x + 0.8, 3.55, 3.25), (x - 0.8, 3.55, 3.25)]
        m.hexa(lo + hi, K_WICKER, 2.6, skip="u")
        inside = [(px + (x - px) * 0.12, py + (2.3 - py) * 0.08, pz) for px, py, pz in hi]
        deep = [(px, py, 2.75) for px, py, _ in inside]
        for i in range(4):
            j = (i + 1) % 4
            m.out([deep[i], deep[j], inside[j], inside[i]], K_WICKER, (x - (deep[i][0] + deep[j][0]) / 2, 2.3 - (deep[i][1] + deep[j][1]) / 2, 0), cell=2.6)
        m.out(deep, K_DARK, (0, 0, 1), cell=3.0)
        for i in range(4):
            j = (i + 1) % 4
            m.tube([hi[i], hi[j]], 0.13, K_WARM, 5, vlen=3)
    for y in (1.5, 3.0):
        m.tube([(-1.3, y, 3.32), (1.3, y, 3.32)], 0.12, K_WARM, 5)
    return [("bronjong", m)]


def karung_muat():
    """One full sack, tied, lying on nothing: 1.6 wide, 1.9 high."""
    m = Mesh()
    sack(m, 0, 0, 0, 0.78, random.Random(4))
    return [("karung_muat", m)]


def bak_kayu():
    """Stake sides that raise the pickup's bed; the origin is the middle of the vehicle, the foot sits on the rim (z 5)."""
    m = Mesh()
    y0, y1 = -1.45, 8.2
    for s in (-1, 1):
        for z in (0.2, 0.95, 1.7):
            m.box(s * 3.5 - 0.09, s * 3.5 + 0.09, y0, y1, z, z + 0.55, K_WARM, (5.0, 1.6))
        for y in (y0 + 0.2, 1.6, 4.9, y1 - 0.2):
            m.box(s * 3.5 - 0.2, s * 3.5 + 0.2, y - 0.17, y + 0.17, -1.6, 2.4, K_DARK, 4.0)
    for z in (0.2, 0.95, 1.7):
        m.box(-3.4, 3.4, y1 - 0.09, y1 + 0.09, z, z + 0.55, K_WARM, (5.0, 1.6))
    return [("bak_kayu", m)]


def knalpot():
    """A big chrome pipe that is legal nowhere; the mouth points back and up."""
    m = Mesh()
    m.tube([(0, 0, 0), (0, 0.9, 0.1), (0, 2.1, 0.55)], [0.16, 0.3, 0.42], SHINE, 9)
    m.tube([(0, 2.1, 0.55), (0, 2.3, 0.63)], [0.46, 0.46], ROSE, 9)
    m.tube([(0, 2.29, 0.625), (0, 2.33, 0.64)], [0.3, 0.3], INK, 9)
    return [("knalpot_brong", m)]


ITEMS = [(ubengkel, 12000), (bronjong, 700), (karung_muat, 300), (bak_kayu, 700), (knalpot, 200)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    atlas = S2["make_atlas"]("bengkel", cells())
    stats = {}
    for fn, limit in ITEMS:
        for name, mesh in fn():
            me = bpy.data.meshes.new(name)
            me.from_pydata(mesh.v, [], mesh.f)
            me.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for f in mesh.uv for uv in f for c in uv])
            me.materials.append(atlas)
            me.update()
            bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me))
            tris = sum(len(f) - 2 for f in mesh.f)
            size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 1) for i in range(3)]
            stats[name] = {"tris": tris, "size_xyz": size}
            print(f"ITEM {name} tris={tris} size={size}{' OVER' if tris > limit else ''}")
    with open(os.path.join(HERE, "boxes.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin", "signs": SIGNS, "colliders": COLLIDERS, "lamps": LAMPS, "stats": stats}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "bengkel.blend"), compress=True)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile(compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "bengkel.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
