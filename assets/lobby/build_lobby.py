"""Build the lobby behind the market (D32): food stalls, banyan with its deck, open-air cinema, pier, gate, ojek post, buffalo.

    blender --background --factory-startup --python assets/lobby/build_lobby.py

Writes textures/lobby.png, lobby.blend, lobby.glb and boxes.json (colliders, blank boards, lamps, seats).
1 Blender unit = 1 stud, ground z = 0, front faces -Y, origin = centre of the base. One 1024 px atlas, plus plants.png of
village_set for the tree. Mesh builder and painters are reused from assets/village_set2, the leaves from assets/pohon_variasi.
"""

import json
import math
import os
import random
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "pohon_variasi"))
sys.dont_write_bytecode = True
import daun  # noqa: E402


def load(folder, script):
    path = os.path.join(HERE, "..", folder, script)
    code = open(path, encoding="utf-8").read().rstrip()
    assert code.endswith("\nmain()")
    space = {"__file__": os.path.abspath(path), "__name__": folder}
    exec(compile(code[: -len("main()")], path, "exec"), space)
    return space


S2 = load("village_set2", "build_village_set2.py")
S1 = load("village_set", "build_village_set.py")
daun.apply(S1)
globals().update({k: v for k, v in S2.items() if not k.startswith("__") and k not in ("HERE", "TEX", "main")})
S2["TEX"] = os.path.join(HERE, "textures")


# Atlas ------------------------------------------------------------------------------------------
class Own(int):
    """A cell of this atlas, kept apart from set 2's numbers."""

    __hash__ = int.__hash__


(C_OLD, C_WARM, C_DARK, C_SENG, C_SENG2, C_THATCH, C_BAMBOO, C_BILIK, SACHET, C_TARP, ORTARP, C_STONE, C_LEAF, HIDE, C_A, C_B) = map(
    Own, range(16))
ALIAS = {OLDW: C_OLD, WARMW: C_WARM, DARKW: C_DARK, SENG: C_SENG, SENG2: C_SENG2, THATCH: C_THATCH, BAMBOO: C_BAMBOO,
         BILIK: C_BILIK, BURLAP: C_BILIK, BATU: C_STONE, TERPAL: C_TARP, SIGN: C_WARM}
_B2 = ["3f9a4c", "e8772a", "7a4fa0", "f0b92e", "d8a23a", "8c5a1e", "7a9a34", "d9b684",
       "f2e6c8", "f7c9a0", "c9a012", "2b2826", "f7f4ec", "d94f8a", "49b0a8", "5a4a3c"]
(B_GREEN, B_ORANGE, B_PURPLE, B_GOLD, BRASS, BROWNGLASS, COCO, B_BUFF, B_CREAM, B_PEACH, B_OCHRE, B_COAL, B_WHITE, B_PINK, B_MINT, B_MUD) = [
    ("B", q) for q in range(16)]


def rect(tile):
    q = None
    if isinstance(tile, T):
        if len(tile) > 1:
            q, tile = {8: 8, 15: 6, 11: 11, 12: 12}.get(tile[1], 7), C_B
        else:
            tile = C_LEAF
    elif isinstance(tile, tuple):
        tile, q = tile
        tile = C_B if tile == "B" else C_A
    elif not isinstance(tile, Own):
        tile = ALIAS[tile]
    r, c = divmod(int(tile), 4)
    u0, v0, s = c * 0.25, r * 0.25, 0.25
    if q is not None:
        s = 0.0625
        u0, v0 = u0 + (q % 4) * s, v0 + (q // 4) * s
    pad = 3 / ATLAS
    return 0, u0 + pad, v0 + pad, s - 2 * pad, s - 2 * pad


S2["rect"] = rect


def sachets():
    """Strips of instant coffee and shampoo as they hang in every warung: 5 columns, 6 packets each. No real brand."""
    u, v = grid()
    nx, ny = 5, 6
    cu, cv = (u * nx).astype(int), (v * ny).astype(int)
    pal = np.array([rgb(h) for h in ("c8322a", "e8b02c", "2f6fb0", "3f8f4a", "7a4a28")])
    g = pal[cu]
    fu, fv = (u * nx) % 1, (v * ny) % 1
    g = mix(g, paint("fbf3dc"), ((np.abs(fv - 0.56) < 0.17) & (np.abs(fu - 0.5) < 0.36)) * 1.0)
    g = mix(g, pal[(cu + 2) % 5], (np.hypot((fu - 0.5) * 1.0, (fv - 0.3) * 1.1) < 0.13) * 1.0)
    g = mix(g, pal[(cu + 3) % 5], ((np.abs(fv - 0.56) < 0.06) & (np.abs(fu - 0.5) < 0.26)) * 1.0)
    g = mix(g, paint("d9d4c6"), ((fv < 0.07) | (fv > 0.94)) * 0.8)
    g = mix(g, paint("3a2a20"), ((fu < 0.05) | (fu > 0.95)) * 0.9)
    return g * (0.9 + 0.2 * fbm(20, 20, 611))[..., None]


def hide():
    u, v = grid()
    g = paint("6b6460", 0.8 + 0.3 * fbm(6, 6, 621) + 0.12 * (fbm(48, 16, 622) - 0.5))
    g = mix(g, paint("8a7a6c"), step(0.55, 0.8, fbm(4, 4, 623)) * 0.5)
    return mix(g, paint("7a5a40"), (1 - step(0.0, 0.32, v)) * 0.55)


def tone(cell, r, g, b):
    return cell * np.array([r, g, b])


def cells():
    return [boards("836a4e", 101, 6, weather=0.55), boards("986b42", 100, 6), boards("6a4730", 102, 4), seng("9a9d98", "87492c", 110, 0.48),
            seng("7f959c", "8f5232", 130, 0.32), tone(thatch(), 0.95, 0.91, 0.88), tone(bamboo(), 0.92, 0.84, 0.8), anyaman("cfa762", "a97f45", 120), sachets(), terpal("2f68a8", 140),
            terpal("cf6a30", 150), stones(), bleaf("3f7a28", "8ab040", 5), hide(), swatches(_P), swatches(_B2, 202)]


# Records for the builder in Studio: Roblox axes, x right, y up, z to the front ------------------------------------------------
LAMPS, SEATS = {}, {}


def solid(item, x0, x1, y0, y1, z0, z1, turn=0.0, about=(0, 0)):
    """A collider; `turn` (radians) swings it round the point `about`."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    ca, sa = math.cos(turn), math.sin(turn)
    rx, ry = about[0] + cx * ca - cy * sa, about[1] + cx * sa + cy * ca
    COLLIDERS.setdefault(item, []).append({"size": [round(x1 - x0, 2), round(z1 - z0, 2), round(y1 - y0, 2)],
                                           "centre": [round(rx, 2), round((z0 + z1) / 2, 2), round(-ry, 2)], "yaw": round(math.degrees(turn), 2)})


def lamp(item, x, y, z, kind="bohlam"):
    LAMPS.setdefault(item, []).append({"at": [round(x, 2), round(z, 2), round(-y, 2)], "kind": kind})


def seat(item, x, y, z, yaw, floor=False):
    """`yaw`: 0 looks to the front, 90 to +x."""
    SEATS.setdefault(item, []).append({"at": [round(x, 2), round(z, 2), round(-y, 2)], "yaw": round(yaw, 1), "floor": floor})


# Shared pieces -----------------------------------------------------------------------------------
def pole(m, a, b, r=0.32, sides=7, tile=BAMBOO, cap=True):
    m.tube([a, b], [r, r * 0.92], tile, sides, vlen=5.0, cap=cap)


def lash(m, x, y, z, r=0.42):
    m.lathe((x, y, z - 0.18), [(0, r), (0.36, r)], DARKW, 7)


def tin(m, x0, x1, y0, z0, y1, z1, n, seed, tiles=(SENG, SENG, SENG2)):
    """A slope of loose zinc sheets from (y0, z0), the low edge, up to (y1, z1)."""
    rng = random.Random(seed)
    w = (x1 - x0) / n
    for i in range(n):
        a, b = x0 + w * i - 0.12, x0 + w * (i + 1) + 0.12
        lift, slip = 0.09 * (i % 2) + rng.uniform(0, 0.06), rng.uniform(-0.35, 0.25)
        k = slip / math.hypot(y1 - y0, z1 - z0)
        ya, za = y0 + (y1 - y0) * k, z0 + (z1 - z0) * k
        c = [V(a, ya, za + lift), V(b, ya, za + lift), V(b, y1, z1 + lift), V(a, y1, z1 + lift)]
        if y1 < y0:
            c = [c[1], c[0], c[3], c[2]]
        t = tiles[rng.randrange(len(tiles))]
        m.hexa(c + [p + V(0, 0, 0.14) for p in c], t, (w + 0.24, 9.0), fit="ud")


def rumbia(m, hx, hy, ze, rise, ridge, seed, courses=3, cx=0.0, cy=0.0):
    """Hipped thatch: eaves hx by hy at height ze, ridge of half length `ridge` along x."""
    rng = random.Random(seed)

    def level(t, out):
        x, y, z = ridge + (hx - ridge) * (1 - t) + out, max(0.1, hy * (1 - t)) + out, ze + rise * t + out * 0.9
        return [V(cx - x, cy - y, z), V(cx + x, cy - y, z), V(cx + x, cy + y, z), V(cx - x, cy + y, z)]

    for k in range(courses):
        e, t = level(k / courses, 0.16 * k), level(min(1.0, (k + 1.35) / courses), 0.16 * k if k < courses - 1 else 0.1 * k)
        for i in range(4):
            j = (i + 1) % 4
            out = V(*((0, -1, 1), (1, 0, 1), (0, 1, 1), (-1, 0, 1))[i])
            nseg = max(3, round((e[j] - e[i]).length / 1.9))
            prev = 0.0
            for s in range(nseg):
                a, b = s / nseg, (s + 1) / nseg
                nxt = rng.uniform(-0.14, 0.14) if s < nseg - 1 else 0.0
                pa, pb = e[i].lerp(e[j], a) + V(0, 0, prev), e[i].lerp(e[j], b) + V(0, 0, nxt)
                prev = nxt
                q = [pa, pb, t[i].lerp(t[j], b), t[i].lerp(t[j], a)]
                u = (s % 4) / 4
                uvs = [(u, 0), (u + 0.25, 0), (u + 0.25, 1), (u, 1)]
                m.out(q, THATCH, out, uvs=uvs)
                if k == 0:
                    m.out([p - V(0, 0, 0.25) for p in q], THATCH, -out, uvs=uvs)
                tip = (pa + pb) / 2 + V(out.x * 0.12, out.y * 0.12, -rng.uniform(0.4, 0.85))
                m.tri2(pa, tip, pb, THATCH, uv=((u, 0.3), (u + 0.12, 0), (u + 0.25, 0.3)))
    top = ze + rise + 0.32
    m.tube([(cx - ridge - 0.7, cy, top), (cx + ridge + 0.7, cy, top)], 0.36, BAMBOO, 6, vlen=4)
    for i in range(max(2, round(ridge))):  # sticks across the ridge
        x = cx - ridge + (i + 0.5) * 2 * ridge / max(2, round(ridge))
        for s in (-1, 1):
            m.beam((x - 0.5 * s, cy - 0.9, top - 0.75), (x + 0.5 * s, cy + 0.0, top + 0.5), 0.16, DARKW)


def culms(m, x0, x1, y, z0, z1, seed=1, r=0.27):
    """A front of upright split bamboo, facing -Y."""
    n = max(1, round((x1 - x0) / (2 * r)))
    w = (x1 - x0) / n
    rng = random.Random(seed)
    for i in range(n):
        x = x0 + w * i
        q = rng.uniform(0, 0.12)
        m.out([(x, y, z0), (x + w / 2, y - r * 0.7, z0), (x + w / 2, y - r * 0.7, z1 - q), (x, y, z1 - q)], BAMBOO, (-1, -2, 0),
              uvs=[(0.1, 0), (0.45, 0), (0.45, 0.8), (0.1, 0.8)])
        m.out([(x + w / 2, y - r * 0.7, z0), (x + w, y, z0), (x + w, y, z1 - q), (x + w / 2, y - r * 0.7, z1 - q)], BAMBOO, (1, -2, 0),
              uvs=[(0.45, 0), (0.85, 0), (0.85, 0.8), (0.45, 0.8)])


def jar(m, x, y, z, tile, lid=RED, s=1.0):
    m.lathe((x, y, z), [(0, 0.46 * s), (0.1 * s, 0.52 * s), (0.85 * s, 0.52 * s), (1.0 * s, 0.4 * s)], tile, 8)
    m.lathe((x, y, z + 0.98 * s), [(0, 0.45 * s), (0.24 * s, 0.45 * s), (0.3 * s, 0.3 * s)], lid, 8)


def kettle(m, x, y, z, s=1.0, tile=BRASS):
    m.lathe((x, y, z), [(0, 0.5 * s), (0.2 * s, 0.75 * s), (0.75 * s, 0.7 * s), (1.0 * s, 0.4 * s), (1.12 * s, 0.42 * s), (1.32 * s, 0.1 * s)], tile, 9)
    m.tube([(x + 0.6 * s, y, z + 0.45 * s), (x + 1.0 * s, y, z + 0.75 * s), (x + 1.2 * s, y, z + 1.05 * s)], [0.17 * s, 0.12 * s, 0.08 * s], tile, 5)
    m.tube([(x - 0.5 * s, y, z + 1.0 * s), (x - 0.35 * s, y, z + 1.6 * s), (x + 0.35 * s, y, z + 1.6 * s), (x + 0.5 * s, y, z + 1.0 * s)], 0.07 * s, DARKW, 4, cap=False)


def plate(m, x, y, z, r=0.7, food=FRIED, n=6, seed=1):
    rng = random.Random(seed)
    m.lathe((x, y, z), [(0, r * 0.7), (0.13, r)], WHITE, 9)
    for k in range(n):
        a = TAU * k / max(1, n - 1)
        q = 0.0 if k == n - 1 else r * 0.5
        m.blob((x + q * math.cos(a), y + q * math.sin(a), z + (0.42 if k == n - 1 else 0.25)), r * 0.33, food, (1.3, 0.95, 0.7), 0.2, rng)


def strips(m, x0, x1, y, z, n, seed, long=2.7):
    """Hanging sachets."""
    rng = random.Random(seed)
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        c, h = rng.randrange(5), long * rng.uniform(0.75, 1.05)
        w, d = 0.42, rng.uniform(-0.1, 0.1)
        for s in (-1, 1):
            m.out([(x - w, y + d + 0.02 * s, z - h), (x + w, y + d + 0.02 * s, z - h), (x + w, y + 0.02 * s, z), (x - w, y + 0.02 * s, z)], SACHET,
                  (0, s, 0), uvs=[(c / 5, 0), ((c + 1) / 5, 0), ((c + 1) / 5, 1), (c / 5, 1)])


def goods(m, x0, x1, y, z, n, seed):
    rng = random.Random(seed)
    for i in range(n):
        x = x0 + (x1 - x0) * (i + 0.5) / n
        if rng.random() < 0.5:
            t = (RED, YELLOW, GREEN, BLUE, B_ORANGE, B_CREAM)[rng.randrange(6)]
            m.box(x - 0.36, x + 0.36, y - 0.3, y + 0.3, z, z + rng.uniform(0.8, 1.25), t, skip="db")
        else:
            m.lathe((x, y, z), [(0, 0.26), (0.7, 0.26), (0.9, 0.1), (1.2, 0.12)], (BROWNGLASS, B_GREEN, RED, B_CREAM)[rng.randrange(4)], 6)


def bulb(m, item, x, y, z, drop=1.1):
    """A bare bulb on its flex; the glowing part is added in Studio."""
    m.tube([(x, y, z), (x, y, z - drop)], 0.05, IRON, 3, cap=False)
    m.lathe((x, y, z - drop - 0.3), [(0, 0.16), (0.32, 0.13)], IRON, 6)
    lamp(item, x, y, z - drop - 0.55)


def board(m, item, x, y, z, w, h, tilt=0.0):
    m.box(x - w / 2, x + w / 2, y, y + 0.28, z - h / 2, z + h / 2, DARKW, (w, 4.0))
    for s in (-1, 1):
        m.box(x - w / 2 - 0.12, x + w / 2 + 0.12, y - 0.1, y + 0.34, z + s * h / 2 - 0.13, z + s * h / 2 + 0.13, BAMBOO, (4, 0.4))
    sign(item, x, y - 0.03, z, w - 0.4, h - 0.45)


# 1. Food stalls ----------------------------------------------------------------------------------
def warkop():
    """The biggest stall: old bamboo, patched zinc roof, sachets, jars and two brass kettles."""
    m, item = Mesh(), "warkop"
    m.box(-8.2, 8.2, -4.4, 4.6, 0, 0.45, OLDW, 5.0, skip="d")
    solid(item, -8.2, 8.2, -4.4, 4.6, 0, 0.45)
    for x in (-7.8, 0.0, 7.8):
        pole(m, (x, -4.1, 0.2), (x, -4.1, 10.2), 0.36)
        pole(m, (x, 4.3, 0.2), (x, 4.3, 9.4), 0.34)
        lash(m, x, -4.1, 9.7, 0.46)
        m.beam((x, -4.1, 9.9), (x, 0.4, 12.5), 0.3, DARKW)
        m.beam((x, 4.3, 9.3), (x, 0.4, 12.5), 0.3, DARKW)
    for y, z in ((-4.1, 9.8), (4.3, 9.2), (0.4, 12.5)):
        pole(m, (-8.9, y, z), (8.9, y, z), 0.27)
    m.box(-7.8, 7.8, 4.2, 4.4, 0.45, 9.0, BILIK, 5.2, skip="du")
    for s in (-1, 1):
        x = s * 7.8
        m.box(x - 0.1, x + 0.1, -4.0, 4.2, 0.45, 4.6, BILIK, 5.2, skip="d")
        m.box(x - 0.1, x + 0.1, 0.8, 4.2, 4.6, 9.2, BILIK, 5.2, skip="d")
        pole(m, (x, -4.1, 4.7), (x, 1.0, 4.7), 0.2)
        solid(item, x - 0.3, x + 0.3, -4.3, 4.4, 0.45, 5)
    solid(item, -7.8, 7.8, 4.0, 4.6, 0.45, 9)
    tin(m, -9.4, 9.4, -7.2, 8.35, 0.7, 12.95, 8, 4)
    tin(m, -9.4, 9.4, 6.4, 8.1, 0.1, 12.9, 8, 9)
    m.beam((-9.5, 0.4, 13.12), (9.5, 0.4, 13.12), 0.9, SENG, 0.16)
    # counter
    culms(m, -7.6, 7.6, -3.6, 0.45, 3.75, 3)
    m.box(-7.6, 7.6, -3.55, -1.9, 0.45, 3.75, DARKW, 5.0, skip="fdu")
    m.box(-8.0, 8.0, -4.3, -1.6, 3.75, 4.1, WARMW, (8.0, 2.7))
    solid(item, -8, 8, -4.3, -1.6, 0.45, 4.1)
    z = 4.1
    for i, (t, lid) in enumerate(((FRIED, RED), (B_CREAM, RED), (B_PEACH, BLUE), (B_OCHRE, RED), (TERRA, GREEN))):
        jar(m, 1.2 + i * 1.22, -3.1, z, t, lid, 1.15)
    kettle(m, -1.4, -2.7, z, 1.15)
    kettle(m, -3.6, -2.6, z, 1.0)
    m.box(-7.6, -5.0, -4.0, -2.1, z, z + 0.22, BAMBOO, 2.0, skip="d")
    rng = random.Random(3)
    for k in range(11):
        m.blob((-7.25 + 0.52 * (k % 5) + rng.uniform(-0.05, 0.05), -3.6 + 0.65 * (k // 5), z + 0.45), 0.34, FRIED, (1.3, 0.9, 0.7), 0.25, rng)
    for x in (-0.2, 0.35):
        glass_kopi(m, x, -3.7, z, 1.5)
    # shelves at the back, sachets in front
    for zs in (4.6, 6.6):
        m.box(-7.4, 7.4, 3.0, 4.2, zs, zs + 0.2, WARMW, 5.0)
        goods(m, -7.2, 7.2, 3.6, zs + 0.2, 16, int(zs * 10))
    pole(m, (-7.8, -3.9, 9.1), (7.8, -3.9, 9.1), 0.1, 5)
    strips(m, -7.3, -3.2, -3.9, 9.05, 5, 21)
    strips(m, 2.4, 7.3, -3.9, 9.05, 6, 22, 2.4)
    for k in range(7):  # bananas
        a = TAU * k / 7
        m.tube([(-0.9 + 0.12 * math.cos(a), -3.8 + 0.12 * math.sin(a), 8.6), (-0.9 + 0.42 * math.cos(a), -3.8 + 0.42 * math.sin(a), 8.1),
                (-0.9 + 0.36 * math.cos(a), -3.8 + 0.36 * math.sin(a), 7.4)], [0.08, 0.16, 0.05], B_GOLD, 4)
    bulb(m, item, -4.6, -1.0, 11.6, 2.4)
    bulb(m, item, 4.6, -1.0, 11.6, 2.4)
    board(m, item, 0, -7.0, 10.2, 11.0, 2.3)
    for x in (-4.6, 4.6):
        m.beam((x, -6.8, 9.6), (x, -4.2, 11.2), 0.22, DARKW)
    # outside: gas bottle, basket of cassava, water jar
    m.lathe((-9.3, -2.4, 0), [(0, 0.75), (0.2, 0.9), (1.9, 0.9), (2.3, 0.45), (2.7, 0.45)], B_GREEN, 10)
    m.lathe((9.4, -2.6, 0), [(0, 0.8), (0.3, 1.0), (1.2, 1.25)], BILIK, 10, cap=False)
    for k in range(9):
        a = k * 2.4
        m.blob((9.4 + 0.5 * math.cos(a), -2.6 + 0.5 * math.sin(a), 1.1 + 0.12 * (k % 3)), 0.42, TERRA if k % 2 else FRIED, (1.4, 0.8, 0.8), 0.2, rng)
    return [(item, m)]


def lapak_rumbia():
    """Thatched stall with a clay stove and a big steaming pot."""
    m, item = Mesh(), "lapak_rumbia"
    m.box(-6.4, 6.4, -3.9, 3.9, 0, 0.4, OLDW, 5.0, skip="d")
    solid(item, -6.4, 6.4, -3.9, 3.9, 0, 0.4)
    for x in (-6.0, 6.0):
        for y in (-3.6, 3.6):
            pole(m, (x, y, 0.1), (x, y, 9.0), 0.36)
            lash(m, x, y, 8.5, 0.48)
            solid(item, x - 0.4, x + 0.4, y - 0.4, y + 0.4, 0, 9)
    for y in (-3.6, 3.6):
        pole(m, (-6.8, y, 8.8), (6.8, y, 8.8), 0.26)
    rumbia(m, 8.0, 5.6, 8.35, 4.6, 3.6, 31)
    m.box(-6.0, 6.0, 3.5, 3.65, 0.4, 5.4, BILIK, 5.0, skip="d")
    solid(item, -6, 6, 3.4, 3.8, 0.4, 5.4)
    for x0, x1, y0, y1 in ((-6.2, 6.2, -3.9, -2.3), (-6.2, -4.7, -2.3, 2.2)):
        m.box(x0 + 0.2, x1 - 0.2, y0 + 0.25, y1 - 0.1, 0.4, 3.6, DARKW, 4.0, skip="du" + ("f" if y0 < -3 else ""))
        m.box(x0, x1, y0, y1, 3.6, 3.95, WARMW, (6.2, 1.6))
        solid(item, x0, x1, y0, y1, 0.4, 3.95)
    culms(m, -6.0, 6.0, -3.6, 0.4, 3.6, 8)
    z = 3.95
    m.lathe((-3.9, -3.0, z), [(0, 0.95), (0.7, 1.05), (0.75, 0.8)], TERRA, 10)
    m.lathe((-3.9, -3.0, z + 0.7), [(0, 0.8), (1.1, 1.1), (1.25, 1.2)], CHROME, 11)
    m.lathe((-3.9, -3.0, z + 1.75), [(0, 1.1), (0.01, 0.0)], B_OCHRE, 11, cap=False)
    plate(m, -1.7, -3.1, z, 0.85, FRIED, 7, 5)
    plate(m, 0.2, -3.0, z, 0.8, B_CREAM, 6, 6)
    plate(m, 2.0, -3.1, z, 0.85, B_GREEN, 6, 7)
    for i in range(6):  # rice in banana leaf
        m.blob((3.5 + 0.7 * (i % 3), -3.45 + 0.75 * (i // 3), z + 0.32), 0.42, (12, ) and C_LEAF, (1, 1, 0.8), 0.12, random.Random(i))
    kettle(m, 5.5, -2.8, z, 0.9, CHROME)
    pole(m, (-5.8, -3.5, 7.9), (5.8, -3.5, 7.9), 0.1, 5)
    for i in range(7):  # clay mugs on hooks
        x = -5 + i * 0.85
        m.lathe((x, -3.5, 7.0), [(0, 0.2), (0.45, 0.28)], TERRA if i % 2 else B_BUFF, 7)
        m.beam((x, -3.5, 7.4), (x, -3.5, 7.9), 0.05, IRON)
    strips(m, 1.6, 5.6, -3.5, 7.85, 5, 41, 2.3)
    bulb(m, item, 0, -0.8, 10.2, 2.0)
    board(m, item, 0, -6.35, 8.6, 7.8, 1.9)
    for x in (-3.2, 3.2):
        m.beam((x, -6.1, 9.2), (x, -4.6, 9.9), 0.18, DARKW)
    return [(item, m)]


def lapak_terpal():
    """Satay under a sagging blue tarp with an orange patch."""
    m, item = Mesh(), "lapak_terpal"
    tops = {(-6, -4): 8.6, (6, -4): 9.4, (6, 4): 11.0, (-6, 4): 10.2}
    for (x, y), h in tops.items():
        pole(m, (x, y, 0), (x * 0.99, y, h + 0.6), 0.32)
        lash(m, x, y, h, 0.42)
        solid(item, x - 0.4, x + 0.4, y - 0.4, y + 0.4, 0, h)
    nx, ny = 10, 7

    def cloth(i, j):
        u, v = i / nx, j / ny
        z = (tops[-6, -4] * (1 - u) + tops[6, -4] * u) * (1 - v) + (tops[-6, 4] * (1 - u) + tops[6, 4] * u) * v
        sag = 1.35 * math.sin(math.pi * u) * math.sin(math.pi * v) + 0.45 * (math.sin(math.pi * u) * abs(1 - 2 * v) ** 3 + math.sin(math.pi * v) * abs(1 - 2 * u) ** 3)
        return V(-7.2 + 14.4 * u, -5.4 + 10.6 * v, z - sag + 0.12 * math.sin(u * 17 + v * 6))

    for i in range(nx):
        for j in range(ny):
            t = ORTARP if i >= 7 and j < 4 else TERPAL
            q = [cloth(i, j), cloth(i + 1, j), cloth(i + 1, j + 1), cloth(i, j + 1)]
            uvs = [(i / nx, j / ny), ((i + 1) / nx, j / ny), ((i + 1) / nx, (j + 1) / ny), (i / nx, (j + 1) / ny)]
            m.out(q, t, (0, 0, 1), uvs=uvs)
            m.out([p - V(0, 0, 0.06) for p in q], t, (0, 0, -1), uvs=uvs)
    for i in range(nx):  # ragged front hem
        a, b = cloth(i, 0), cloth(i + 1, 0)
        m.tri2(a, (a + b) / 2 - V(0, 0.05, 0.55 + 0.2 * (i % 2)), b, ORTARP if i >= 7 else TERPAL)
    for x, y in ((-8.6, -7.0), (8.6, -7.0)):  # guy ropes
        s = -1 if x < 0 else 1
        m.beam((s * 7.1, -5.3, cloth(0 if s < 0 else nx, 0).z), (x, y, 0.1), 0.09, B_CREAM)
        m.beam((x, y, 0), (x + 0.1 * s, y - 0.2, 0.7), 0.2, DARKW)
    m.box(-5.4, 5.4, -3.2, -1.4, 3.35, 3.7, WARMW, (5.4, 1.8))
    m.box(-5.2, 5.2, -3.25, -3.1, 1.0, 3.35, ORTARP, (5.2, 3.0), skip="d")
    for x in (-5.0, 0, 5.0):
        for y in (-3.0, -1.6):
            m.box(x - 0.17, x + 0.17, y - 0.17, y + 0.17, 0, 3.35, DARKW, 4, skip="du")
    solid(item, -5.4, 5.4, -3.3, -1.4, 0, 3.7)
    z = 3.7
    crate(m, -4.2, -2.3, z, 1.9, 1.4, 0.8, FRIED)
    plate(m, -2.2, -2.4, z, 0.8, B_GOLD, 6, 9)
    m.lathe((0.0, -2.3, z), [(0, 0.6), (0.9, 0.7), (1.0, 0.75)], CHROME, 10)
    m.lathe((1.5, -2.3, z), [(0, 0.55), (0.75, 0.6), (0.85, 0.66)], CHROME, 10)
    for k, t in enumerate((RED, BROWNGLASS, B_GREEN)):
        m.lathe((2.7 + 0.45 * k, -2.8, z), [(0, 0.19), (0.7, 0.19), (0.85, 0.07), (1.05, 0.09)], t, 6)
    jar(m, 4.5, -2.2, z, B_PEACH, BLUE)
    # a cupboard at the back and a sack of charcoal
    m.box(-4.8, -0.6, 2.2, 3.9, 0, 5.4, WARMW, 4.2, skip="d")
    solid(item, -4.8, -0.6, 2.2, 3.9, 0, 5.4)
    for zs in (0.6, 2.2, 3.8):
        m.box(-4.5, -0.9, 2.1, 2.2, zs, zs + 1.3, DARKW, 3.6, skip="b")
        goods(m, -4.4, -1.0, 2.0, zs, 5, int(zs * 7))
    S2["sack"](m, 2.2, 2.6, 0, 1.1)
    bulb(m, item, -2.0, -2.0, cloth(4, 2).z, 1.0)
    bulb(m, item, 3.2, -2.0, cloth(7, 2).z, 1.0)
    return [(item, m)]


def lapak_seng():
    """Fritter shop: a zinc lean-to with an orange awning over a wok."""
    m, item = Mesh(), "lapak_seng"
    m.box(-6.2, 6.2, -3.4, 4.0, 0, 0.4, BATU, 5.0, skip="d")
    solid(item, -6.2, 6.2, -3.4, 4.0, 0, 0.4)
    for x in (-5.9, 5.9):
        for y, h in ((-3.1, 9.9), (3.7, 8.4)):
            m.box(x - 0.28, x + 0.28, y - 0.28, y + 0.28, 0.3, h, DARKW, 5, skip="d")
            solid(item, x - 0.3, x + 0.3, y - 0.3, y + 0.3, 0, h)
    m.box(-5.9, 5.9, 3.6, 3.8, 0.4, 8.2, OLDW, 5.0, skip="d")
    solid(item, -5.9, 5.9, 3.5, 3.9, 0.4, 8)
    for s in (-1, 1):
        m.box(s * 5.9 - 0.1, s * 5.9 + 0.1, -3.0, 3.7, 0.4, 5.2, OLDW, 5.0, skip="d")
        solid(item, s * 5.9 - 0.2, s * 5.9 + 0.2, -3, 3.7, 0.4, 5.2)
    tin(m, -7.0, 7.0, 4.8, 8.2, -4.2, 10.4, 6, 14, (SENG, SENG2, SENG))
    n = 8
    for i in range(n):  # awning
        a, b = -6.4 + 12.8 * i / n, -6.4 + 12.8 * (i + 1) / n
        q = [V(a, -6.6, 7.4), V(b, -6.6, 7.4), V(b, -3.3, 9.0), V(a, -3.3, 9.0)]
        uvs = [(i / n, 0), ((i + 1) / n, 0), ((i + 1) / n, 0.7), (i / n, 0.7)]
        m.out(q, ORTARP, (0, -1, 1), uvs=uvs)
        m.out([p - V(0, 0, 0.06) for p in q], ORTARP, (0, 1, -1), uvs=uvs)
        m.tri2(q[0], (q[0] + q[1]) / 2 - V(0, 0, 0.8), q[1], ORTARP)
    for x in (-6.2, 6.2):
        pole(m, (x, -6.5, 7.35), (x, -3.2, 5.4), 0.13, 5)
    m.box(-5.6, 5.6, -3.2, -1.5, 0.4, 3.8, WARMW, 4.0, skip="du")
    m.box(-6.0, 6.0, -3.7, -1.3, 3.8, 4.1, DARKW, (6, 2.4))
    m.box(-5.0, 5.0, -3.3, -3.2, 1.0, 3.3, SACHET, (3.4, 2.3), skip="b")
    solid(item, -6, 6, -3.7, -1.3, 0.4, 4.1)
    z = 4.1
    m.lathe((-3.6, -2.5, z), [(0, 0.8), (0.55, 0.85)], B_COAL, 9)
    m.lathe((-3.6, -2.5, z + 0.5), [(0, 0.5), (0.35, 1.15), (0.6, 1.4)], B_COAL, 12, cap=False)
    m.lathe((-3.6, -2.5, z + 0.95), [(0, 1.2), (0.01, 0.0)], B_GOLD, 12, cap=False)
    rng = random.Random(6)
    for k in range(6):
        a = k * 2.4
        m.blob((-3.6 + 0.65 * math.cos(a), -2.5 + 0.65 * math.sin(a), z + 1.05), 0.3, FRIED, (1.3, 1, 0.6), 0.2, rng)
    m.box(-1.6, 2.2, -3.4, -1.7, z, z + 0.2, CHROME, skip="d")
    for k in range(18):
        m.blob((-1.35 + 0.55 * (k % 7), -3.1 + 0.5 * (k // 7), z + 0.42 + 0.05 * (k % 2)), 0.3, (FRIED, B_OCHRE, FRIED)[k % 3], (1.25, 0.9, 0.75), 0.25, rng)
    jar(m, 3.4, -2.6, z, B_CREAM, RED)
    jar(m, 4.6, -2.6, z, TERRA, GREEN)
    m.box(-5.4, 5.4, 2.6, 3.6, 5.2, 5.4, WARMW, 5.0)
    goods(m, -5.2, 5.2, 3.1, 5.4, 11, 77)
    strips(m, 1.2, 5.4, -3.2, 9.0, 5, 52, 2.6)
    bulb(m, item, -2.0, -2.2, 9.7, 1.5)
    board(m, item, -1.8, -4.35, 10.4, 7.0, 1.6)
    return [(item, m)]


def lapak_kelapa():
    """Young coconuts and iced tea under a small thatched gable."""
    m, item = Mesh(), "lapak_kelapa"
    for x in (-4.8, 4.8):
        for y in (-2.8, 2.8):
            pole(m, (x, y, 0), (x, y, 8.4), 0.32)
            solid(item, x - 0.35, x + 0.35, y - 0.35, y + 0.35, 0, 8)
    for y in (-2.8, 2.8):
        pole(m, (-5.5, y, 8.1), (5.5, y, 8.1), 0.24)
    rumbia(m, 6.6, 4.6, 7.8, 3.9, 2.8, 61)
    m.box(-5.0, 5.0, -3.0, -1.2, 3.3, 3.65, WARMW, (5, 1.8))
    culms(m, -4.8, 4.8, -2.7, 0.0, 3.3, 9)
    m.box(-4.8, 4.8, -2.65, -1.4, 0.2, 3.3, BILIK, 4.0, skip="fdu")
    solid(item, -5, 5, -3, -1.2, 0, 3.65)
    rng = random.Random(12)

    def nut(x, y, z, cut=False):
        m.blob((x, y, z), 0.72, COCO, (1, 1, 1.08), 0.06, rng, sub=1)
        if cut:
            m.lathe((x, y, z + 0.6), [(0, 0.42), (0.22, 0.3)], B_WHITE, 7)

    for x, y, z in ((-4.0, -2.1, 4.35), (-2.6, -2.1, 4.35), (-3.3, -2.1, 5.45)):
        nut(x, y, z, z > 5)
    m.box(-0.9, 1.7, -2.8, -1.5, 3.65, 5.2, GLASS, skip="d")
    m.box(-0.95, 1.75, -2.85, -1.45, 5.2, 5.4, RED)
    for k in range(3):
        glass_kopi(m, 2.5 + 0.55 * k, -2.5, 3.65, 1.7)
    jar(m, 4.3, -2.0, 3.65, B_ORANGE, BLUE, 1.1)
    for i, (x, y, z) in enumerate(((6.4, -2.2, 0.72), (7.8, -2.4, 0.72), (7.1, -1.2, 0.72), (6.2, -0.8, 0.72), (7.1, -1.9, 1.85), (8.3, -1.2, 0.72))):
        nut(x, y, z)
    bulb(m, item, 0, -1.0, 8.9, 1.4)
    board(m, item, 0, -5.3, 8.1, 6.2, 1.6)
    for x in (-2.4, 2.4):
        m.beam((x, -5.1, 8.6), (x, -3.8, 9.1), 0.16, DARKW)
    return [(item, m)]


def angkringan():
    """Javanese supper cart: dark wood, spoked wheels, curved zinc roof, rice packets, satay and an oil lamp."""
    m, item = Mesh(), "angkringan"
    m.box(-3.6, 3.6, -1.5, 1.5, 1.7, 3.6, DARKW, 4.0)
    m.box(-3.3, 3.3, -1.6, -1.5, 2.0, 3.3, WARMW, (1.65, 1.3), skip="b")
    m.box(-3.95, 3.95, -1.95, 1.95, 3.6, 3.9, WARMW, (4, 2))
    solid(item, -3.9, 3.9, -1.9, 1.9, 0, 3.9)
    for x in (-3.5, 3.5):
        for y in (-1.5, 1.5):
            m.box(x - 0.14, x + 0.14, y - 0.14, y + 0.14, 3.9, 8.1, DARKW, 4, skip="du")
    n = 7
    pts = [V(0, -2.9 + 5.8 * i / n, 8.0 + 1.5 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for i in range(n):  # barrel roof
        a, b = pts[i], pts[i + 1]
        for k in range(3):
            x0, x1 = -4.6 + k * 9.2 / 3, -4.6 + (k + 1) * 9.2 / 3
            q = [a + V(x0, 0, 0), a + V(x1, 0, 0), b + V(x1, 0, 0), b + V(x0, 0, 0)]
            t = SENG2 if k == 1 else SENG
            uvs = [(0, i / n), (1, i / n), (1, (i + 1) / n), (0, (i + 1) / n)]
            m.out(q, t, V(0, (i + 0.5) / n - 0.5, 0.6), uvs=uvs)
            m.out([p - V(0, 0, 0.12) for p in q], WARMW, V(0, 0.5 - (i + 0.5) / n, -0.6), uvs=uvs)
    for s in (-1, 1):
        for i in range(1, n):
            m.tri2(pts[0] + V(s * 4.4, 0, 0), pts[i] + V(s * 4.4, 0, 0), pts[i + 1] + V(s * 4.4, 0, 0), WARMW, uv=((0, 0), (0.5, 0.5), (0.7, 0.5)))
    rng = random.Random(8)
    for k in range(13):  # rice packets in banana leaf
        m.blob((-3.3 + 0.62 * (k % 5), -1.35 + 0.62 * (k // 5), 4.22), 0.38, C_LEAF, (1, 1, 0.75), 0.12, rng)
    for k in range(9):  # satay on a tray
        x = 0.0 + 0.22 * k
        m.beam((x, -1.6, 4.1), (x, 0.0, 4.15), 0.07, B_BUFF)
        m.beam((x, -1.55, 4.13), (x, -0.8, 4.15), 0.2, (TERRA, BROWN, FRIED)[k % 3])
    kettle(m, 3.0, -0.9, 3.9, 0.95)
    kettle(m, 2.8, 0.7, 3.9, 0.85, CHROME)
    plate(m, -1.2, 0.9, 3.9, 0.7, B_CREAM, 6, 3)
    m.lathe((0.6, 0.9, 3.9), [(0, 0.55), (0.5, 0.65)], TERRA, 9)
    for s in (-1, 1):
        y = s * 1.85
        m.torus((-1.7, y, 1.75), 1.55, 0.2, DARKW, "y", 18, 4)
        for k in range(4):
            a = math.pi * k / 4 + 0.2
            m.beam((-1.7 - 1.45 * math.cos(a), y, 1.75 - 1.45 * math.sin(a)), (-1.7 + 1.45 * math.cos(a), y, 1.75 + 1.45 * math.sin(a)), 0.15, WARMW)
        m.blob((-1.7, y, 1.75), 0.34, IRON)
        m.box(2.9, 3.2, s * 1.3 - 0.15, s * 1.3 + 0.15, 0, 1.7, DARKW, 4, skip="du")
        pole(m, (3.5, s * 1.2, 3.1), (5.4, s * 1.2, 3.6), 0.16, 5, WARMW)
    m.tube([(-1.7, -1.85, 1.75), (-1.7, 1.85, 1.75)], 0.16, IRON, 5)
    # bench along the front
    m.box(-3.6, 3.6, -4.3, -3.1, 1.95, 2.2, WARMW, (3.6, 1.2))
    for x in (-3.0, 3.0):
        m.box(x - 0.18, x + 0.18, -4.1, -3.3, 0, 1.95, DARKW, 4, skip="du")
    solid(item, -3.6, 3.6, -4.3, -3.1, 0, 2.2)
    for x in (-2.3, 0, 2.3):
        seat(item, x, -3.7, 2.2, 180)
    bulb(m, item, 0.4, -0.6, 9.2, 1.7)
    return [(item, m)]


# 2. Tables ----------------------------------------------------------------------------------------
def meja_panjang():
    m, item = Mesh(), "meja_panjang"
    for i in range(4):
        y = -1.65 + 1.1 * i
        m.box(-5.2 + 0.1 * (i % 2), 5.2, y - 0.52, y + 0.52 - 0.03, 3.05, 3.35, WARMW if i % 2 else OLDW, (10.4 / 2, 1.1))
    for x in (-4.3, 4.3):
        m.beam((x, -1.6, 0), (x, 0.9, 3.05), 0.36, DARKW)
        m.beam((x, 1.6, 0), (x, -0.9, 3.05), 0.36, DARKW)
    m.beam((-4.3, 0, 1.6), (4.3, 0, 1.6), 0.26, DARKW)
    solid(item, -5.2, 5.2, -2.2, 2.2, 0, 3.35)
    z = 3.35
    kettle(m, 0.3, 0.1, z, 0.95, TEAL)
    plate(m, -2.0, 0.1, z, 0.95, FRIED, 8, 2)
    plate(m, 2.4, -0.1, z, 0.8, B_GREEN, 6, 4)
    for i, (x, y) in enumerate(((-3.8, -1.2), (-1.0, -1.3), (1.9, -1.4), (4.1, -1.0), (-3.4, 1.3), (-0.4, 1.4), (3.2, 1.3))):
        if i % 3 == 1:
            m.lathe((x, y, z), [(0, 0.35), (0.4, 0.62)], WHITE, 9, cap=False)
            m.lathe((x, y, z + 0.3), [(0, 0.55), (0.01, 0.0)], B_GOLD, 9, cap=False)
        else:
            glass_kopi(m, x, y, z, 1.5)
    m.lathe((-4.4, 0.3, z), [(0, 0.28), (0.75, 0.3), (0.95, 0.1)], RED, 7)
    m.lathe((1.3, 0.9, z), [(0, 0.3), (0.55, 0.3)], B_MINT, 7)
    return [(item, m)]


def bangku_plastik(name, tile):
    def make():
        m = Mesh()
        m.lathe((0, 0, 1.95), [(0, 0.78), (0.1, 0.86), (0.28, 0.82)], tile, 10)
        for i in range(4):
            a = math.pi / 4 + i * math.pi / 2
            m.beam((0.88 * math.cos(a), 0.88 * math.sin(a), 0), (0.6 * math.cos(a), 0.6 * math.sin(a), 2.0), 0.3, tile, 0.36)
            b = a + math.pi / 2
            m.beam((0.78 * math.cos(a), 0.78 * math.sin(a), 0.75), (0.78 * math.cos(b), 0.78 * math.sin(b), 0.75), 0.13, tile, 0.2)
        solid(name, -0.8, 0.8, -0.8, 0.8, 0, 2.2)
        seat(name, 0, 0, 2.23, 0)
        return [(name, m)]

    return make


def panggangan():
    m, item = Mesh(), "panggangan"
    m.box(-2.4, 2.4, -0.8, 0.8, 2.5, 3.2, B_COAL)
    m.box(-2.2, 2.2, -0.6, 0.6, 3.18, 3.24, B_ORANGE, skip="d")
    for x in (-2.1, 2.1):
        for y in (-0.6, 0.6):
            m.beam((x * 1.05, y * 1.2, 0), (x, y, 2.5), 0.17, IRON)
    for k in range(12):
        x = -2.0 + 0.36 * k
        m.beam((x, -1.5, 3.42), (x, 0.7, 3.42), 0.07, B_BUFF)
        m.beam((x, -0.6, 3.44), (x, 0.65, 3.44), 0.24, (BROWN, TERRA)[k % 2])
    solid(item, -2.4, 2.4, -0.9, 0.9, 0, 3.4)
    return [(item, m)]


# 3. The banyan and its deck -------------------------------------------------------------------------
TREE = 1.32


def beringin_lobby():
    """The village's banyan, larger and with a much fuller crown."""
    soft = S1["clump"]

    def fuller(m, rng, c, rad, flat_z, leaves, ll, lw, core=True, tiles=None):
        soft(m, rng, c, rad * 1.08, flat_z * 1.12, round(leaves * 1.42), ll * 0.86, lw * 0.86, core, tiles)

    S1["clump"] = fuller
    wood, leaves = S1["banyan"](True)
    S1["clump"] = soft
    for part in (wood, leaves):
        for p in part.v:
            p *= TREE
    feet = sorted({round(math.degrees(math.atan2(p.y, p.x)) / 6) * 6 % 360 for p in wood.v if p.z < 0.5 and 13 < math.hypot(p.x, p.y) < 22})
    print("aerial roots at degrees", feet)
    solid("beringin_lobby", -5.2, 5.2, -5.2, 5.2, 0, 18)
    return [("beringin_lobby", wood), ("beringin_lobby_daun", leaves)]


def dek_beringin():
    """Two rings of planks round the trunk to sit and lie on, bamboo skirts, steps to the front."""
    m, item = Mesh(), "dek_beringin"
    n = 20
    rng = random.Random(17)
    rings = ((11.6, 17.4, 1.5), (7.0, 11.6, 3.1))

    def at(r, k, z):
        a = TAU * k / n
        return V(r * math.cos(a), r * math.sin(a), z)

    for r0, r1, z in rings:
        rows = 4 if z < 2 else 3
        for k in range(n):
            for j in range(rows):
                ra, rb = r0 + (r1 - r0) * j / rows + 0.05, r0 + (r1 - r0) * (j + 1) / rows - 0.05
                dz = rng.uniform(-0.03, 0.03)
                q = [at(ra, k, z + dz), at(rb, k, z + dz), at(rb, k + 1, z + dz), at(ra, k + 1, z + dz)]
                u = (j % 3) / 6 + rng.randrange(3) / 6
                m.out(q, (OLDW, WARMW, OLDW)[(k + j) % 3], (0, 0, 1), uvs=[(u, 0), (u + 1 / 6, 0), (u + 1 / 6, 0.7), (u, 0.7)])
            m.out([at(r1, k, z - 0.4), at(r1, k + 1, z - 0.4), at(r1, k + 1, z), at(r1, k, z)], DARKW, at(1, k + 0.5, 0), uvs=[(0, 0), (1, 0), (1, 0.1), (0, 0.1)])
            low = 0 if z < 2 else 1.5
            for s in range(5):  # skirt of bamboo
                a, b, c = k + s / 5, k + (s + 0.5) / 5, k + (s + 1) / 5
                for p, q2, side in ((a, b, -1), (b, c, 1)):
                    rp, rq = r1 - 0.25 + (0.2 if side > 0 else 0), r1 - 0.25 + (0.2 if side < 0 else 0)
                    m.out([at(rp, p, low), at(rq, q2, low), at(rq, q2, z - 0.4), at(rp, p, z - 0.4)], BAMBOO, at(1, (p + q2) / 2, 0),
                          uvs=[(0.1 if side < 0 else 0.5, 0), (0.5 if side < 0 else 0.9, 0), (0.5 if side < 0 else 0.9, 0.3), (0.1 if side < 0 else 0.5, 0.3)])
            mid, half = (r0 + r1) / 2, r1 * math.sin(math.pi / n) + 0.05
            solid(item, mid - (r1 - r0) / 2, r1 * math.cos(math.pi / n), -half, half, 0, z, TAU * (k + 0.5) / n)
        for k in range(0, n, 2):
            p = at(r1 - 0.1, k, 0)
            m.tube([p, p + V(0, 0, z + 0.05)], 0.3, BAMBOO, 6, vlen=4)
    # steps at the front
    for i, (y, z) in enumerate(((-19.4, 0.75), (-18.1, 1.35))):
        m.box(-3.2, 3.2, y - 0.75, y + 0.75, z - 0.25, z, WARMW, (3.2, 1.5))
        for x in (-2.8, 2.8):
            m.box(x - 0.2, x + 0.2, y - 0.5, y + 0.5, 0, z - 0.25, DARKW, 4, skip="du")
        solid(item, -3.2, 3.2, y - 0.75, y + 0.75, 0, z)
    # things people left: mats, tea, cushions, sandals
    for k, tile in ((2.5, BILIK), (6.0, BILIK), (12.5, BILIK), (17.0, BILIK)):
        c, a = at(14.4, k, 1.56), TAU * k / n
        m.rbox(c, (4.4, 5.4, 0.1), tile, a, cell=3.0, skip="d")
        kettle(m, c.x, c.y, 1.6, 0.75, TEAL)
        for s in (-1, 1):
            glass_kopi(m, c.x + 1.1 * s, c.y + 0.6, 1.6, 1.3)
    for k in range(n):  # seats on the edges, looking out
        a = TAU * (k + 0.5) / n
        yaw = math.degrees(math.atan2(math.cos(a), -math.sin(a)))
        front = abs(((k + 0.5) / n * 360 - 270 + 180) % 360 - 180) < 14
        if k % 2 == 0 and not front:
            seat(item, 16.9 * math.cos(a), 16.9 * math.sin(a), 1.55, yaw)
        elif k % 2 == 1:
            seat(item, 11.1 * math.cos(a), 11.1 * math.sin(a), 3.15, yaw)
    return [(item, m)]


def lampion():
    """Woven lantern on a rope; the glowing core is added in Studio. Origin: the top of the rope."""
    m, item = Mesh(), "lampion"
    m.tube([(0, 0, 0), (0, 0, -2.6)], 0.06, DARKW, 3, cap=False)
    for z, r in ((-2.6, 0.5), (-4.5, 0.55)):
        m.lathe((0, 0, z - 0.12), [(0, r), (0.24, r)], DARKW, 9)
    for k in range(9):
        a = TAU * k / 9
        path = [V(r * math.cos(a), r * math.sin(a), z) for z, r in ((-2.65, 0.48), (-3.1, 0.82), (-4.0, 0.84), (-4.45, 0.52))]
        m.tube(path, 0.07, BAMBOO, 3, cap=False)
    m.torus((0, 0, -3.55), 0.86, 0.06, BAMBOO, "z", 9, 3)
    lamp(item, 0, 0, -3.55, "lampion")
    return [(item, m)]


# 4. Cinema ----------------------------------------------------------------------------------------
def layar():
    """Cloth screen, 32 x 17, tied into a bamboo frame. The picture itself is a part added in Studio, just before the cloth."""
    m, item = Mesh(), "layar_tancap"
    w, z0, z1 = 18.6, 6.0, 25.0
    for s in (-1, 1):
        for dx in (0, 0.85):
            pole(m, (s * (w + dx), 0, 0), (s * (w + dx), 0.1, z1 + 2.6 - dx), 0.48)
        pole(m, (s * (w - 1.0), 9.5, 0), (s * w, 0.3, z1 - 1.5), 0.4)
        pole(m, (s * (w + 7.0), 1.2, 0), (s * w, 0.2, z1 - 5.0), 0.38)
        for z in (z0 - 0.6, z1 + 0.8, 14):
            lash(m, s * (w + 0.4), 0, z, 0.95)
        solid(item, s * w - 0.8, s * w + 1.4, -0.6, 0.6, 0, z1)
        m.lathe((s * (w + 0.4), 0, 0), [(0, 1.7), (0.7, 1.4), (1.0, 0.9)], BATU, 9, wobble=0.12, rng=random.Random(3 + s))
        # horn loudspeaker
        c = V(s * (w - 0.2), -0.7, z1 + 1.6)
        d = V(s * 0.25, -1, -0.28).normalized()
        m.tube([c, c + d * 0.9, c + d * 1.5, c + d * 2.7, c + d * 3.0], [0.55, 0.5, 0.45, 1.35, 1.5], CHROME, 12, cap=False)
        m.tube([c + d * 2.98, c + d * 2.0], [1.42, 0.4], B_COAL, 12, cap=False)
        m.blob(c, 0.62, IRON)
    for z in (z0 - 0.6, z1 + 0.8):
        pole(m, (-w - 2, -0.15, z), (w + 2, -0.15, z), 0.4)
    nx, nz = 18, 9

    def cloth(i, j):
        u, v = i / nx, j / nz
        pull = 0.5 * math.sin(math.pi * u * 6) ** 2
        x = -16.9 + 33.8 * u
        z = z0 + 0.7 + (z1 - z0 - 1.2) * v + (0.35 * pull * (1 if v < 0.01 else -1 if v > 0.99 else 0))
        return V(x, 0.35 * math.sin(math.pi * u) * math.sin(math.pi * v) + 0.1 * math.sin(u * 22 + v * 3) * (1 - v) + 0.12, z)

    for i in range(nx):
        for j in range(nz):
            q = [cloth(i, j), cloth(i + 1, j), cloth(i + 1, j + 1), cloth(i, j + 1)]
            edge = i in (0, nx - 1) or j in (0, nz - 1)
            m.out(q, B_CREAM if edge else B_WHITE, (0, -1, 0), uvs=UVQ)
            m.out([p + V(0, 0.05, 0) for p in q], B_CREAM, (0, 1, 0), uvs=UVQ)
    for i in range(0, nx + 1, 3):
        for j, z in ((0, z0 - 0.6), (nz, z1 + 0.8)):
            p = cloth(i, j)
            m.beam(p, (p.x + 0.2, -0.1, z), 0.1, DARKW)
    for j in range(0, nz + 1, 2):
        for i, x in ((0, -w), (nx, w)):
            p = cloth(i, j)
            m.beam(p, (x, 0, p.z + 0.3), 0.1, DARKW)
    return [(item, m)]


def bangku_tribun():
    """A length of the stands: a low bamboo platform to sit on, with a mat."""
    m, item = Mesh(), "bangku_tribun"
    n = 6
    for i in range(n):
        y = -1.75 + 3.5 * (i + 0.5) / n
        pole(m, (-5.4 + 0.15 * (i % 2), y, 1.35), (5.4 - 0.2 * (i % 3), y, 1.35), 0.29, 6)
    for x in (-4.6, 0, 4.6):
        pole(m, (x, -1.9, 0.86), (x, 1.9, 0.86), 0.24, 6)
        for y in (-1.5, 1.5):
            pole(m, (x, y, -1.2), (x, y, 1.0), 0.3, 6)
    m.box(-4.6, 4.4, -1.4, 1.3, 1.62, 1.72, BILIK, 2.7, skip="d")
    solid(item, -5.4, 5.4, -1.8, 1.8, 0, 1.65)
    for x in (-3.6, -1.2, 1.2, 3.6):
        seat(item, x, 1.35, 1.72, 180)
    return [(item, m)]


def proyektor():
    m, item = Mesh(), "proyektor"
    m.box(-2.2, 2.2, -1.3, 1.3, 3.2, 3.5, WARMW, 2.6)
    for x in (-1.9, 1.9):
        for y in (-1.0, 1.0):
            m.box(x - 0.17, x + 0.17, y - 0.17, y + 0.17, 0, 3.2, DARKW, 4, skip="du")
    solid(item, -2.2, 2.2, -1.3, 1.3, 0, 3.5)
    m.box(-0.75, 0.75, -0.9, 1.0, 3.5, 5.0, B_COAL, skip="d")
    m.lathe((0, 0, 5.0), [(0, 0.3), (0.35, 0.3)], IRON, 8)
    m.tube([(0, 0.9, 4.4), (0, 2.0, 4.5)], [0.36, 0.42], CHROME, 10)
    for y, z in ((-0.7, 6.2), (0.9, 6.0)):
        m.torus((0.2, y, z), 0.95, 0.14, CHROME, "x", 14, 4)
        for k in range(3):
            a = math.pi * k / 3
            m.beam((0.2, y - 0.9 * math.cos(a), z - 0.9 * math.sin(a)), (0.2, y + 0.9 * math.cos(a), z + 0.9 * math.sin(a)), 0.13, IRON)
        m.beam((0.2, y, z), (0.2, 0.05, 5.1), 0.2, IRON)
    m.torus((-1.6, 0.2, 3.62), 0.7, 0.13, CHROME, "z", 12, 4)
    glass_kopi(m, 1.6, 0.4, 3.5, 1.5)
    return [(item, m)]


def tikar():
    """A big mat with snacks and a few crates."""
    m, item = Mesh(), "tikar_besar"
    m.box(-7, 7, -4.5, 4.5, 0.02, 0.14, BILIK, 4.5, skip="d")
    for y in (-4.1, 4.1):
        m.box(-7, 7, y - 0.22, y + 0.22, 0.14, 0.17, RED, skip="d")
    kettle(m, 0.5, 0.2, 0.14, 0.9, TEAL)
    plate(m, -1.6, 0.4, 0.14, 0.9, FRIED, 7, 8)
    plate(m, 3.2, -0.6, 0.14, 0.75, B_GOLD, 6, 5)
    for x, y in ((-3.6, 1.4), (-0.4, -1.2), (2.0, 1.4), (4.8, 1.0)):
        glass_kopi(m, x, y, 0.14, 1.4)
    for x, y, a, strap in ((-6.0, -5.6, 0.1, BLUE), (-5.2, -5.45, -0.05, BLUE), (5.3, -5.6, 0.4, RED), (6.0, -5.2, 0.2, RED)):
        m.rbox((x, y, 0.1), (0.6, 1.35, 0.2), WHITE, a, skip="d")
        m.beam((x - 0.22, y + 0.05, 0.22), (x, y + 0.35, 0.36), 0.13, strap)
        m.beam((x + 0.22, y + 0.05, 0.22), (x, y + 0.35, 0.36), 0.13, strap)
    for x, y in ((-5, -2.2), (-2.2, -2.6), (1.4, -2.7), (4.6, -2.5), (-4.6, 2.8), (3.6, 3.0)):
        seat(item, x, y, 0.16, 180, True)
    return [(item, m)]


def peti():
    m, item = Mesh(), "peti_duduk"
    crate(m, 0, 0, 0, 2.7, 2.7, 2.1)
    m.box(-1.35, 1.35, -1.35, 1.35, 2.0, 2.15, OLDW, 2.7)
    solid(item, -1.35, 1.35, -1.35, 1.35, 0, 2.15)
    seat(item, 0, 0, 2.17, 180)
    return [(item, m)]


# 5. Pond ------------------------------------------------------------------------------------------
def dermaga():
    """Pier, 12 long, deck 1.8 over its base, which stands under water."""
    m, item = Mesh(), "dermaga"
    n = 14
    for i in range(n):
        x = -6 + 12 * (i + 0.5) / n
        m.box(x - 0.4, x + 0.4, -2.5 + 0.12 * (i % 3), 2.5 - 0.1 * (i % 2), 1.55, 1.8 - 0.04 * (i % 2), OLDW if i % 3 else WARMW, (0.86 * 5, 5.0))
    for y in (-2.0, 2.0):
        pole(m, (-6.1, y, 1.3), (6.1, y, 1.3), 0.28, 6)
        for x in (-5.2, 0, 5.2):
            pole(m, (x, y * 1.08, -5), (x, y * 1.08, 2.4), 0.3, 6)
    solid(item, -6, 6, -2.5, 2.5, 1.2, 1.8)
    return [(item, m)]


def pagar_dermaga():
    """Railing for one length of pier; stands on its deck."""
    m, item = Mesh(), "pagar_dermaga"
    for x in (-5.2, 0, 5.2):
        pole(m, (x, 0, -0.6), (x, 0, 2.7), 0.27, 6)
    for z in (1.3, 2.3):
        pole(m, (-6, 0, z), (6, 0, z), 0.18, 5)
    solid(item, -6, 6, -0.2, 0.2, 0, 2.6)
    return [(item, m)]


def rakit():
    m, item = Mesh(), "rakit"
    for i in range(7):
        y = -2.4 + 0.8 * i
        pole(m, (-4.4 + 0.3 * (i % 3), y, 0.45), (4.4 - 0.25 * (i % 2), y, 0.45), 0.42, 7)
    for x in (-3.2, 0, 3.2):
        pole(m, (x, -2.9, 0.98), (x, 2.9, 0.98), 0.2, 5)
    m.box(-1.6, 1.8, -1.5, 1.5, 1.14, 1.24, BILIK, 3, skip="d")
    solid(item, -4.4, 4.4, -2.8, 2.8, 0.1, 1.1)
    m.tube([(2.6, 0.8, 1.2), (4.6, -1.5, 4.6), (6.4, -3.4, 5.6)], [0.13, 0.09, 0.04], BAMBOO, 4)
    m.beam((6.4, -3.4, 5.6), (6.6, -3.6, 0.2), 0.03, B_WHITE)
    seat(item, 0, 0, 1.28, 0, True)
    return [(item, m)]


def teratai():
    m = Mesh()
    rng = random.Random(23)
    for k in range(8):
        a, r = k * 2.4, 0.6 + 0.42 * k
        x, y, s = r * math.cos(a), r * math.sin(a), rng.uniform(0.75, 1.25)
        m.lathe((x, y, 0.0), [(0, s * 0.96), (0.05, s)], C_LEAF, 9)
        if k in (1, 4, 6):
            for j in range(7):
                b = TAU * j / 7
                m.leaf((x, y, 0.1), (math.cos(b), math.sin(b), 0.9), (-math.cos(b), -math.sin(b), 1), 0.75, 0.4, B_PINK if k != 4 else B_WHITE)
            m.blob((x, y, 0.3), 0.18, B_GOLD)
    return [("teratai", m)]


def koi():
    """Koi seen from above. Three in one mesh, just under the surface."""
    m = Mesh()
    for x, y, a, t, s in ((0, 0, 0.4, B_ORANGE, 1.0), (2.6, 1.8, 2.2, B_WHITE, 1.15), (-1.8, 2.4, 4.0, RED, 0.9)):
        d, side = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0)
        c = V(x, y, 0)
        m.tube([c - d * 1.0 * s, c - d * 0.5 * s, c + d * 0.25 * s, c + d * 0.8 * s, c + d * 1.05 * s], [0.06, 0.24 * s, 0.34 * s, 0.24 * s, 0.06], t, 7)
        m.blob(c + d * 0.1 * s + V(0, 0, 0.17 * s), 0.24 * s, B_WHITE if t != B_WHITE else B_ORANGE, (1.2, 1, 0.8))
        for q in (-1, 1):
            m.tri2(c - d * 0.95 * s, c - d * 1.6 * s + side * 0.4 * q * s, c - d * 1.35 * s, t)
            m.tri2(c + d * 0.4 * s + side * 0.25 * q * s, c + side * 0.75 * q * s, c + d * 0.1 * s + side * 0.25 * q * s, t)
    return [("koi", m)]


# 6. Gate and ojek -----------------------------------------------------------------------------------
def gapura():
    m, item = Mesh(), "gapura_lobby"
    for s in (-1, 1):
        for ix in range(3):
            for iy in range(3):
                if ix == 1 and iy == 1:
                    continue
                pole(m, (s * (8.6 + ix * 0.95), -0.95 + iy * 0.95, 0), (s * (8.6 + ix * 0.95), -0.95 + iy * 0.95, 13.2 + 0.25 * ((ix + iy) % 2)), 0.5, 7)
        for z in (2.6, 7.0, 11.4):
            m.box(min(s * 8.0, s * 11.1), max(s * 8.0, s * 11.1), -1.55, 1.55, z, z + 0.5, DARKW, 4.0)
        m.box(min(s * 7.7, s * 11.4), max(s * 7.7, s * 11.4), -1.85, 1.85, 0, 1.1, BATU, 4.0, skip="d", top=0.94)
        solid(item, min(s * 7.8, s * 11.3), max(s * 7.8, s * 11.3), -1.8, 1.8, 0, 13)
    for y in (-0.95, 0.95):
        for z in (12.0, 13.4):
            pole(m, (-12.4, y, z), (12.4, y, z), 0.42, 7)
    for i in range(9):
        x = -7 + i * 1.75
        for y in (-0.95, 0.95):
            m.beam((x, y, 12.0), (x + 0.9, y, 13.4), 0.24, BAMBOO)
    rumbia(m, 14.2, 4.2, 13.7, 3.9, 11.2, 71)
    board(m, item, 0, -1.65, 10.2, 13.0, 2.6)
    sign(item, 0, -1.65 + 0.28 + 0.03, 10.2, 12.6, 2.15, "-Z")
    for x in (-5.4, 5.4):
        m.beam((x, -1.5, 11.4), (x, -0.95, 12.1), 0.2, DARKW)
    for x in (-7.2, 7.2):
        lamp(item, x, -1.4, 8.6, "lampion")
        m.beam((x, -1.4, 9.4), (x, -0.95, 12.0), 0.08, DARKW)
        m.lathe((x, -1.4, 9.2), [(0, 0.55), (0.25, 0.35)], DARKW, 8)
        m.lathe((x, -1.4, 7.75), [(0, 0.35), (0.2, 0.55)], DARKW, 8)
    return [(item, m)]


def pos_ojek():
    """Small on purpose, with a zinc lean-to: the gate beside it is the only thatched way in."""
    m, item = Mesh(), "pos_ojek"
    for x in (-4.7, 4.7):
        for y, h in ((-2.6, 9.4), (2.6, 8.0)):
            pole(m, (x, y, 0), (x, y, h), 0.34)
            solid(item, x - 0.4, x + 0.4, y - 0.4, y + 0.4, 0, h)
    tin(m, -5.7, 5.7, 3.7, 7.9, -4.1, 9.9, 5, 12, (SENG2, SENG, SENG2))
    m.box(-4.4, 4.4, 0.7, 2.4, 1.85, 2.15, OLDW, (7, 1.7))
    for x in (-3.8, 0, 3.8):
        m.box(x - 0.2, x + 0.2, 0.9, 2.2, 0, 1.85, DARKW, 4, skip="du")
    solid(item, -4.4, 4.4, 0.7, 2.4, 0, 2.15)
    for x in (0, 3.0):  # the driver sits at -3
        seat(item, x, 1.5, 2.17, 0)
    for z in (3.4, 4.6):
        pole(m, (-4.7, 2.6, z), (4.7, 2.6, z), 0.18, 5)
    m.box(-4.6, 0.4, 2.45, 2.6, 4.9, 7.9, OLDW, 5.0)  # route board
    m.box(-4.3, 0.1, 2.38, 2.45, 5.15, 7.65, B_COAL, skip="b")
    sign(item, -2.1, 2.36, 6.4, 4.2, 2.3)
    for i, t in enumerate((RED, B_GOLD)):  # helmets on pegs
        x = 1.7 + 1.7 * i
        m.beam((x, 2.6, 6.6), (x, 1.9, 6.7), 0.14, DARKW)
        m.lathe((x, 1.8, 5.75), [(0, 0.62), (0.4, 0.68), (0.8, 0.5), (1.02, 0.14)], t, 9)
        m.box(x - 0.42, x + 0.42, 1.05, 1.3, 5.85, 6.2, B_COAL)
    board(m, item, 0, -3.3, 8.2, 8.0, 1.9)
    bulb(m, item, 0, 0, 8.8, 1.2)
    return [(item, m)]


# 7. Games -----------------------------------------------------------------------------------------
def panjat_pinang():
    m, item = Mesh(), "panjat_pinang"
    m.tube([(0, 0, 0), (0, 0, 10), (0.1, 0, 20), (0, 0, 31)], [1.0, 0.85, 0.75, 0.62], COCO, 10, vlen=6)
    for z in range(3, 31, 4):
        m.lathe((0, 0, z), [(0, 1.0 - z * 0.012), (0.22, 1.0 - z * 0.012)], B_GREEN, 10)
    m.lathe((0, 0, 0), [(0, 3.2), (0.5, 2.6), (0.9, 1.2)], B_MUD, 11, wobble=0.12, rng=random.Random(2))
    solid(item, -0.9, 0.9, -0.9, 0.9, 0, 31)
    R, z = 5.6, 28.4
    m.torus((0, 0, z), R, 0.3, BAMBOO, "z", 20, 5)
    m.torus((0, 0, z), R * 0.55, 0.2, BAMBOO, "z", 14, 4)
    for k in range(4):
        a = math.pi * k / 4
        d = V(math.cos(a), math.sin(a), 0) * R
        pole(m, V(0, 0, z) - d, V(0, 0, z) + d, 0.2, 5)
    rng = random.Random(5)
    for k in range(8):
        a = TAU * k / 8
        p = V(R * math.cos(a), R * math.sin(a), z)
        m.beam(p, p - V(0, 0, 2.0), 0.08, B_CREAM)
        m.beam(p, (0, 0, z + 2.6), 0.08, B_CREAM)
        q = p - V(0, 0, 3.4)
        if k % 4 == 0:
            t = (RED, BLUE)[k // 4 % 2]
            m.lathe(q, [(0, 0.75), (1.3, 1.05), (1.45, 1.1)], t, 10, cap=False)
            m.lathe(q + V(0, 0, 1.1), [(0, 0.95), (0.01, 0)], B_COAL, 10, cap=False)
        elif k % 4 == 1:
            m.lathe(q, [(0, 0.8), (1.0, 1.1)], BILIK, 10, cap=False)
            for j in range(5):
                m.blob(q + V(0.5 * math.cos(j * 1.3), 0.5 * math.sin(j * 1.3), 1.0), 0.42, (RED, B_GOLD, B_GREEN, B_ORANGE, B_GOLD)[j], jitter=0.1, rng=rng)
        elif k % 4 == 2:
            m.lathe(q, [(0, 0.85), (0.9, 0.95), (1.1, 0.8), (1.3, 0.2)], B_WHITE, 10)
            m.lathe(q + V(0, 0, 0.3), [(0, 0.95), (0.25, 0.97)], B_PINK, 10, cap=False)
        else:
            m.box(q.x - 0.8, q.x + 0.8, q.y - 0.6, q.y + 0.6, q.z, q.z + 1.4, SACHET, (1.6, 1.4))
    pole(m, (0, 0, 30.6), (0, 0, 35), 0.13, 5, BROWN)
    for i in range(3):
        x0, x1 = 0.1 + 1.4 * i, 0.1 + 1.4 * (i + 1)
        w0, w1 = 0.25 * math.sin(i * 1.4), 0.25 * math.sin((i + 1) * 1.4)
        for lo, hi, t in ((32.4, 33.6, B_WHITE), (33.6, 34.8, RED)):
            q = [(x0, w0, lo), (x1, w1, lo), (x1, w1, hi), (x0, w0, hi)]
            m.out(q, t, (0, -1, 0), uvs=UVQ)
            m.out([(a, b + 0.03, c) for a, b, c in q], t, (0, 1, 0), uvs=UVQ)
    return [(item, m)]


def karung_lomba():
    m = Mesh()
    rng = random.Random(31)
    m.lathe((0, 0, 0), [(0, 1.0), (0.4, 1.2), (1.8, 1.1), (2.6, 1.15)], B_BUFF, 9, wobble=0.09, rng=rng, cap=False)
    m.lathe((0, 0, 0.5), [(0, 1.0), (0.02, 0.0)], B_MUD, 9, cap=False)
    m.lathe((2.6, 0.5, 0), [(0, 1.3), (0.3, 1.35), (0.45, 0.6)], B_BUFF, 8, wobble=0.15, rng=rng)
    return [("karung_lomba", m)]


def gasing():
    m = Mesh()
    for x, y, t, tilt in ((0, 0, TERRA, 0), (1.5, 0.7, B_PURPLE, 0.3), (0.4, 1.6, B_GOLD, 0)):
        m.lathe((x, y, 0), [(0, 0.06), (0.3, 0.2), (0.62, 0.58), (0.85, 0.55), (0.95, 0.2), (1.35, 0.14)], t, 10)
        m.lathe((x, y, 0.66), [(0, 0.585), (0.1, 0.59)], B_CREAM, 10, cap=False)
    return [("gasing", m)]


# 8. Fire --------------------------------------------------------------------------------------------
def api_unggun():
    m, item = Mesh(), "api_unggun"
    rng = random.Random(9)
    for k in range(11):
        a = TAU * k / 11
        m.blob((3.0 * math.cos(a), 3.0 * math.sin(a), 0.5), 0.92, BATU, (1.05, 1.05, 0.85), 0.16, rng)
    m.lathe((0, 0, 0.05), [(0, 2.7), (0.25, 2.2), (0.35, 0.4)], B_COAL, 11)
    for k in range(6):
        a = TAU * k / 6 + 0.3
        m.tube([(2.1 * math.cos(a), 2.1 * math.sin(a), 0.3), (-0.35 * math.cos(a), -0.35 * math.sin(a), 3.2)], [0.42, 0.34], DARKW, 7)
    for k in range(5):
        a = TAU * k / 5
        m.blob((0.8 * math.cos(a), 0.8 * math.sin(a), 0.6), 0.4, B_ORANGE if k % 2 else RED, jitter=0.2, rng=rng)
    solid(item, -2.9, 2.9, -2.9, 2.9, 0, 1.2)
    lamp(item, 0, 0, 1.4, "unggun")
    return [(item, m)]


def batang_duduk():
    m, item = Mesh(), "batang_duduk"
    m.tube([(-3.3, 0, 1.05), (-1, 0.05, 1.08), (1.2, -0.05, 1.05), (3.3, 0, 1.07)], [1.08, 1.0, 1.05, 0.98], DARKW, 10, vlen=6.6, cap=False, urep=2)
    for x, s in ((-3.3, -1), (3.3, 1)):
        ring = [V(x, 1.03 * math.cos(TAU * k / 10), 1.06 + 1.03 * math.sin(TAU * k / 10)) for k in range(10)]
        m.out(ring, B_BUFF, (s, 0, 0), uvs=[(0.5 + 0.4 * math.cos(TAU * k / 10), 0.5 + 0.4 * math.sin(TAU * k / 10)) for k in range(10)])
        ring = [V(x + 0.02 * s, 0.6 * math.cos(TAU * k / 8), 1.06 + 0.6 * math.sin(TAU * k / 8)) for k in range(8)]
        m.out(ring, FRIED, (s, 0, 0), uvs=[(0.5, 0.5)] * 8)
    m.tube([(1.4, 0.6, 1.7), (1.8, 1.3, 2.3)], [0.3, 0.2], DARKW, 6)
    solid(item, -3.3, 3.3, -0.95, 0.95, 0, 2.05)
    for x in (-1.7, 1.2):
        seat(item, x, 0, 2.12, 0)
    return [(item, m)]


# 9. Buffalo -----------------------------------------------------------------------------------------
def body(m, rings, sides=14):
    """A smooth barrel along Y: rings of (y, z, rx, rz). The hide runs once round it."""
    def at(j, i):
        y, z, rx, rz = rings[j]
        a = TAU * i / sides
        return V(rx * math.cos(a), y, z + rz * math.sin(a)), V(math.cos(a) / rx, 0, math.sin(a) / rz).normalized()

    n = len(rings) - 1
    for j in range(n):
        for i in range(sides):
            q = [at(j, i), at(j, i + 1), at(j + 1, i + 1), at(j + 1, i)]
            uv = [(0.5 + 0.48 * math.cos(TAU * k / sides) * 0.9, 0.5 + 0.45 * math.sin(TAU * k / sides)) for k in (i, i + 1, i + 1, i)]
            if (q[1][0] - q[0][0]).cross(q[2][0] - q[0][0]).dot(q[0][1] + q[2][1]) < 0:
                q, uv = q[::-1], uv[::-1]
            m.raw([p for p, _ in q], uv, HIDE)
            m.__dict__.setdefault("nrm", {})[len(m.f) - 1] = [tuple(k) for _, k in q]
    for j, s in ((0, -1), (n, 1)):
        ring = [at(j, i)[0] for i in range(sides)]
        m.out(ring, HIDE, (0, s, 0), uvs=[(0.5, 0.5)] * sides)


def buffalo(name, lying):
    def make():
        m = Mesh()
        up = -1.9 if lying else 0.0
        body(m, [(-3.0, 4.05 + up, 0.5, 0.75), (-2.5, 3.95 + up, 1.05, 1.3), (-1.4, 3.75 + up, 1.35, 1.6), (0.2, 3.55 + up, 1.6, 1.62),
                 (1.7, 3.65 + up, 1.5, 1.5), (2.8, 3.8 + up, 1.15, 1.2), (3.3, 3.8 + up, 0.5, 0.6)])
        # neck, head held low, muzzle
        m.tube([(0, -2.6, 4.3 + up), (0, -3.5, 4.35 + up), (0, -4.2, 4.15 + up)], [1.05, 0.85, 0.72], HIDE, 9, vlen=9)
        m.tube([(0, -3.95, 4.55 + up), (0, -4.7, 4.1 + up), (0, -5.55, 3.35 + up), (0, -5.95, 3.05 + up)], [0.62, 0.74, 0.5, 0.46], HIDE, 9, vlen=9)
        m.blob((0, -5.95, 3.05 + up), 0.47, B_COAL, (1.05, 0.7, 0.9), sub=1)
        for s in (-1, 1):
            m.blob((s * 0.62, -4.75, 4.45 + up), 0.15, B_COAL)
            m.blob((s * 0.2, -6.25, 3.15 + up), 0.1, B_MUD)
            m.leaf((s * 0.6, -4.2, 4.45 + up), (s, 0.15, -0.25), (0, -0.4, 1), 1.15, 0.62, HIDE)
            horn = [V(s * 0.4, -4.25, 4.85 + up), V(s * 1.25, -4.1, 5.0 + up), V(s * 2.0, -3.6, 5.3 + up), V(s * 2.2, -2.9, 5.75 + up), V(s * 1.9, -2.4, 6.1 + up)]
            m.tube(horn, [0.32, 0.3, 0.24, 0.16, 0.04], B_MUD, 7)
            if lying:
                m.tube([(s * 1.2, -1.7, 1.2), (s * 1.75, -2.7, 0.55), (s * 1.3, -3.3, 0.25)], [0.62, 0.42, 0.3], HIDE, 7, vlen=8)
                m.tube([(s * 1.2, 2.0, 1.3), (s * 2.1, 1.0, 0.6), (s * 1.9, 2.4, 0.3)], [0.8, 0.5, 0.3], HIDE, 7, vlen=8)
            else:
                for y, k in ((-1.9, 0.0), (2.3, 0.25)):
                    step_y = 0.35 * s * (1 if y < 0 else -1)
                    m.tube([(s * 0.85, y, 3.3), (s * 0.92, y + step_y * 0.4 + k * 0.4, 1.9), (s * 0.9, y + step_y - k * 0.3, 0.75), (s * 0.9, y + step_y, 0.35)],
                           [0.72, 0.46, 0.32, 0.36], HIDE, 7, vlen=8)
                    m.lathe((s * 0.9, y + step_y, 0), [(0, 0.44), (0.4, 0.36)], B_COAL, 7)
        m.tube([(0, 3.2, 4.3 + up), (0.1, 3.65, 3.4 + up), (0.15, 3.6, 2.3 + max(up, -1.2))], [0.16, 0.1, 0.08], HIDE, 5)
        m.blob((0.15, 3.6, 2.1 + max(up, -1.2)), 0.24, B_COAL, (0.8, 0.8, 1.6))
        for p in m.v:
            p.z = max(0.0, p.z)
        solid(name, -1.5, 1.5, -5.2, 3.2, 0, 5.2 + up)
        return [(name, m)]

    return make


def pagar_kerbau():
    """One length of the pen: two posts, three crooked rails, 8 long."""
    m, item = Mesh(), "pagar_kerbau"
    rng = random.Random(41)
    for x in (-4, 0):
        m.tube([(x, 0, 0), (x + rng.uniform(-0.12, 0.12), 0, 4.9)], [0.38, 0.33], DARKW if x else OLDW, 6, vlen=5)
    for z in (1.3, 2.8, 4.2):
        pole(m, (-4.5, -0.32, z + rng.uniform(-0.12, 0.12)), (4.5, -0.32, z + rng.uniform(-0.15, 0.15)), 0.24, 6)
    solid(item, -4.2, 4.2, -0.5, 0.4, 0, 4.9)
    return [(item, m)]


def palung():
    """Feeding trough with cut grass."""
    m, item = Mesh(), "palung"
    m.box(-2.8, 2.8, -0.9, 0.9, 0.5, 1.7, OLDW, 5.6)
    for x in (-2.2, 2.2):
        m.box(x - 0.25, x + 0.25, -1.1, 1.1, 0, 0.5, DARKW, 3, skip="d")
    rng = random.Random(3)
    for k in range(34):
        a = rng.uniform(0, TAU)
        m.leaf((rng.uniform(-2.4, 2.4), rng.uniform(-0.6, 0.6), 1.65), (math.cos(a), math.sin(a), rng.uniform(0.5, 1.6)), (0, 0, 1), rng.uniform(1.0, 1.7), 0.32, C_LEAF)
    solid(item, -2.8, 2.8, -0.9, 0.9, 0, 1.7)
    return [(item, m)]


# 10. Strings over the square: 30 long between their ends at height 0, hanging 2.6 -------------------------------
def sagging(t, deep=2.6):
    return V(-15 + 30 * t, 0, -4 * deep * t * (1 - t))


def umbul():
    m = Mesh()
    n = 24
    m.tube([sagging(i / 10) for i in range(11)], 0.06, B_CREAM, 3, cap=False)
    for i in range(n):
        a, b = sagging((i + 0.12) / n), sagging((i + 0.88) / n)
        sway = 0.25 * math.sin(i * 1.7)
        m.tri2(a, (a + b) / 2 + V(0, sway, -1.35), b, (RED, B_WHITE, B_GOLD, B_GREEN, RED, BLUE)[i % 6])
    return [("umbul", m)]


def kabel_lampu():
    m, item = Mesh(), "kabel_lampu"
    m.tube([sagging(i / 10) for i in range(11)], 0.07, B_COAL, 3, cap=False)
    for i in range(9):
        p = sagging((i + 0.5) / 9)
        m.lathe((p.x, p.y, p.z - 0.55), [(0, 0.17), (0.5, 0.12)], B_COAL, 6)
        lamp(item, p.x, p.y, p.z - 0.8, "hias")
    return [(item, m)]


def tiang_bambu():
    m, item = Mesh(), "tiang_bambu"
    pole(m, (0, 0, -1), (0, 0, 17), 0.42, 7)
    m.lathe((0, 0, 0), [(0, 1.1), (0.6, 0.9), (0.8, 0.5)], BATU, 8, wobble=0.1, rng=random.Random(1))
    solid(item, -0.4, 0.4, -0.4, 0.4, 0, 17)
    return [(item, m)]


# 10. Hangout spots of the lively night (picture 3 of 2026-12-26, assets/lobby/refs/rame_3.webp) ---------------------------------
def flat_lamp(m, item, x, y, z, drop):
    """A wide enamel shade on a flex over a table; lights the whole spot."""
    m.tube([(x, y, z), (x, y, z - drop)], 0.06, IRON, 3, cap=False)
    m.lathe((x, y, z - drop - 0.95), [(0, 1.45), (0.12, 1.45), (0.75, 0.45), (1.0, 0.28)], B_GREEN, 12)
    lamp(item, x, y, z - drop - 1.05, "sorot")


def cloth_roof(m, x0, x1, y0, y1, corner, sag, tile, seed=0.0, nx=9, ny=6):
    """A tarp hung from four corners (heights front-left, front-right, back-right, back-left)."""
    def at(i, j):
        u, v = i / nx, j / ny
        z = (corner[0] * (1 - u) + corner[1] * u) * (1 - v) + (corner[3] * (1 - u) + corner[2] * u) * v
        z -= sag * math.sin(math.pi * u) * math.sin(math.pi * v)
        return V(x0 + (x1 - x0) * u, y0 + (y1 - y0) * v, z + 0.08 * math.sin(u * 15 + v * 7 + seed))

    for i in range(nx):
        for j in range(ny):
            q = [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)]
            uvs = [(i / nx, j / ny), ((i + 1) / nx, j / ny), ((i + 1) / nx, (j + 1) / ny), (i / nx, (j + 1) / ny)]
            m.out(q, tile, (0, 0, 1), uvs=uvs)
            m.out([p - V(0, 0, 0.1) for p in q], tile, (0, 0, -1), uvs=uvs)
    rims = [[at(i, 0) for i in range(nx + 1)], [at(i, ny) for i in range(nx + 1)], [at(0, j) for j in range(ny + 1)], [at(nx, j) for j in range(ny + 1)]]
    for rim, out in zip(rims, ((0, -1, 0), (0, 1, 0), (-1, 0, 0), (1, 0, 0))):  # a short valance all round
        for a, b in zip(rim, rim[1:]):
            q = [a - V(0, 0, 0.9), b - V(0, 0, 0.9), b, a]
            m.out(q, tile, out, uvs=[(0, 0), (0.2, 0), (0.2, 0.2), (0, 0.2)])
            m.out(q, tile, tuple(-c for c in out), uvs=[(0, 0), (0.2, 0), (0.2, 0.2), (0, 0.2)])
    return at


def gerobak_sate():
    """Satay cart: big spoked wheels, a glass case, a blue tarp on four poles."""
    m, item = Mesh(), "gerobak_sate"
    m.box(-4.4, 4.4, -1.8, 1.8, 1.9, 3.5, DARKW, 4.4)
    for k in range(4):
        m.box(-4.2 + 2.12 * k, -2.24 + 2.12 * k, -1.92, -1.8, 2.05, 3.35, WARMW, (2.0, 1.3), skip="b")
    m.box(-4.9, 4.9, -2.3, 2.3, 3.5, 3.85, WARMW, (4.9, 2.3))
    solid(item, -4.8, 4.8, -2.2, 2.2, 0, 3.85)
    for x in (-4.7, 4.7):
        for y, h in ((-2.1, 9.0), (2.1, 10.2)):
            pole(m, (x, y, 1.9), (x, y, h), 0.2, 6)
            lash(m, x, y, h - 0.35, 0.3)
    roof = cloth_roof(m, -6.4, 6.4, -4.4, 3.6, (9.0, 9.0, 10.6, 10.6), 0.7, TERPAL)
    for s in (-1, 1):  # the tarp's front edge rests on two poles in the ground
        pole(m, (s * 6.0, -4.2, 0), (s * 6.0, -4.2, 9.3), 0.24, 6)
        solid(item, s * 6.0 - 0.3, s * 6.0 + 0.3, -4.5, -3.9, 0, 9)
        m.torus((s * 2.5, -2.25, 1.75), 1.6, 0.2, DARKW, "y", 18, 4)
        m.torus((s * 2.5, 2.25, 1.75), 1.6, 0.2, DARKW, "y", 18, 4)
        for y in (-2.25, 2.25):
            for k in range(4):
                a = math.pi * k / 4 + 0.2
                dx, dz = 1.5 * math.cos(a), 1.5 * math.sin(a)
                m.beam((s * 2.5 - dx, y, 1.75 - dz), (s * 2.5 + dx, y, 1.75 + dz), 0.15, WARMW)
            m.blob((s * 2.5, y, 1.75), 0.36, IRON)
    m.tube([(-2.5, -2.2, 1.75), (-2.5, 2.2, 1.75)], 0.16, IRON, 5)
    m.tube([(2.5, -2.2, 1.75), (2.5, 2.2, 1.75)], 0.16, IRON, 5)
    # glass case with raw satay
    for x in (-4.3, -0.6):
        for y in (-1.6, 0.9):
            m.box(x - 0.12, x + 0.12, y - 0.12, y + 0.12, 3.85, 6.2, WARMW, 4, skip="d")
    m.box(-4.5, -0.4, -1.8, 1.1, 6.2, 6.45, WARMW, 4)
    m.box(-4.4, -0.5, -1.7, 1.0, 4.9, 5.0, GLASS)
    for z in (3.9, 5.05):
        for k in range(12):
            x = -4.05 + 0.29 * k
            m.beam((x, -1.5, z + 0.1), (x, 0.7, z + 0.14), 0.07, B_BUFF)
            m.beam((x, -1.45, z + 0.12), (x, -0.4, z + 0.15), 0.23, (TERRA, FRIED, BROWN)[k % 3])
    plate(m, 0.7, -1.1, 3.85, 0.85, B_CREAM, 7, 5)
    plate(m, 2.4, -1.2, 3.85, 0.75, B_GREEN, 6, 8)
    m.lathe((1.5, 0.6, 3.85), [(0, 0.7), (1.0, 0.85), (1.1, 0.9)], CHROME, 10)
    jar(m, 3.9, -1.2, 3.85, FRIED, RED, 1.1)
    jar(m, 3.9, 0.1, 3.85, B_COAL, YELLOW, 1.0)
    for k in range(6):  # rice cakes hanging in a row
        m.tube([(0.4 + 0.7 * k, -2.0, 8.6), (0.4 + 0.7 * k, -2.0, 7.9)], 0.04, B_CREAM, 3, cap=False)
        m.box(0.12 + 0.7 * k, 0.68 + 0.7 * k, -2.25, -1.75, 7.35, 7.9, C_LEAF, 1.0)
    m.beam((-4.7, -2.0, 8.6), (4.7, -2.0, 8.6), 0.16, BAMBOO)
    bulb(m, item, -3.0, -3.0, roof(3, 1).z, 1.0)
    flat_lamp(m, item, 1.6, -3.4, roof(6, 1).z, 0.6)
    return [(item, m)]


def tikar_makan():
    """Eating on the floor: a mat, a low table full of food, four places."""
    m, item = Mesh(), "tikar_makan"
    m.box(-5.4, 5.4, -4.4, 4.4, 0.02, 0.16, BILIK, 4.4, skip="d")
    for y in (-4.05, 4.05):
        m.box(-5.4, 5.4, y - 0.2, y + 0.2, 0.16, 0.19, RED, skip="d")
    m.box(-2.7, 2.7, -1.35, 1.35, 1.05, 1.3, WARMW, (2.7, 1.35))
    for x in (-2.3, 2.3):
        m.box(x - 0.18, x + 0.18, -1.1, 1.1, 0.16, 1.05, DARKW, 3, skip="du")
    solid(item, -2.7, 2.7, -1.35, 1.35, 0, 1.3)
    plate(m, -1.7, -0.3, 1.3, 0.85, FRIED, 8, 3)
    plate(m, 1.7, 0.3, 1.3, 0.8, B_GREEN, 6, 6)
    m.lathe((0.1, 0.35, 1.3), [(0, 0.45), (0.55, 0.75)], TERRA, 10)
    m.lathe((0.1, 0.35, 1.75), [(0, 0.66), (0.03, 0.0)], B_GOLD, 10, cap=False)
    for k in range(6):
        m.beam((-0.4 + 0.2 * k, -1.2, 1.36), (-0.4 + 0.2 * k, -0.3, 1.4), 0.17, (BROWN, TERRA)[k % 2])
    for x, y in ((-2.3, 0.9), (2.2, -0.9), (1.0, -0.95), (-1.0, 1.0)):
        glass_kopi(m, x, y, 1.3, 1.25)
    kettle(m, 4.3, 2.9, 0.16, 0.9, TEAL)
    for x, y, yaw in ((-1.5, -2.9, 180), (1.5, -2.9, 180), (-1.5, 2.9, 0), (1.5, 2.9, 0)):
        seat(item, x, y, 0.18, yaw, True)
    return [(item, m)]


def bangku_bambu():
    """Bamboo bench with a back; faces the front."""
    m, item = Mesh(), "bangku_bambu"
    for i in range(6):
        pole(m, (-3.7, -1.15 + 0.42 * i, 2.0), (3.7, -1.15 + 0.42 * i, 2.0), 0.22, 6)
    for x in (-3.2, 3.2):
        pole(m, (x, -1.0, 0), (x, -1.0, 2.0), 0.26, 6)
        pole(m, (x, 1.05, 0), (x, 1.6, 4.6), 0.26, 6)
        pole(m, (x, -1.2, 1.65), (x, 1.3, 1.65), 0.2, 6)
        lash(m, x, -1.0, 1.7, 0.33)
        lash(m, x, 1.3, 2.0, 0.33)
    for y, z in ((1.38, 3.1), (1.48, 3.75), (1.58, 4.4)):
        pole(m, (-3.7, y, z), (3.7, y, z), 0.2, 6)
    solid(item, -3.7, 3.7, -1.3, 1.6, 0, 2.2)
    solid(item, -3.7, 3.7, 1.3, 1.75, 2.2, 4.6)
    for x in (-2.3, 0, 2.3):
        seat(item, x, 0, 2.23, 0)
    return [(item, m)]


def meja_karambol():
    """Carrom table under a big enamel lamp on a bamboo arm; a bench on every side."""
    m, item = Mesh(), "meja_karambol"
    m.box(-2.75, 2.75, -2.75, 2.75, 2.75, 3.1, DARKW, 2.75)
    for x in (-2.2, 2.2):
        for y in (-2.2, 2.2):
            m.box(x - 0.25, x + 0.25, y - 0.25, y + 0.25, 0, 2.75, DARKW, 4, skip="du")
    m.box(-2.4, 2.4, -2.4, 2.4, 3.1, 3.16, B_BUFF, skip="d")
    for s in (-1, 1):  # raised frame
        m.box(-2.75, 2.75, s * 2.58 - 0.17, s * 2.58 + 0.17, 3.1, 3.42, WARMW, (5.5, 0.4), skip="d")
        m.box(s * 2.58 - 0.17, s * 2.58 + 0.17, -2.4, 2.4, 3.1, 3.42, WARMW, (0.4, 4.8), skip="d")
        for t in (-1, 1):
            m.lathe((s * 2.12, t * 2.12, 3.155), [(0, 0.27), (0.02, 0.0)], B_COAL, 9, cap=False)
        m.box(-1.55, 1.55, s * 1.65 - 0.04, s * 1.65 + 0.04, 3.16, 3.175, RED, skip="d")
        m.box(s * 1.65 - 0.04, s * 1.65 + 0.04, -1.55, 1.55, 3.16, 3.175, RED, skip="d")
    m.torus((0, 0, 3.165), 0.8, 0.05, RED, "z", 16, 3)
    rng = random.Random(12)
    for k in range(13):
        r, a = (0.0, 0.0) if k == 0 else (rng.uniform(0.35, 1.9), rng.uniform(0, TAU))
        m.lathe((r * math.cos(a), r * math.sin(a), 3.165), [(0, 0.19), (0.1, 0.19)], RED if k == 0 else (B_COAL, B_WHITE)[k % 2], 8)
    m.lathe((0.6, -1.95, 3.165), [(0, 0.25), (0.12, 0.25)], BLUE, 9)
    solid(item, -2.75, 2.75, -2.75, 2.75, 0, 3.4)
    for q in range(4):
        a = q * math.pi / 2
        ca, sa = math.cos(a), math.sin(a)

        def at(x, y, z):
            return (x * ca - y * sa, x * sa + y * ca, z)

        m.rbox(at(0, -4.5, 2.05), (4.4, 1.2, 0.26), WARMW, a)
        for x in (-1.7, 1.7):
            m.rbox(at(x, -4.5, 0.96), (0.3, 1.0, 1.92), DARKW, a, skip="du")
        solid(item, -2.2, 2.2, -5.1, -3.9, 0, 2.18, a)
        for x in (-1.1, 1.1):
            p = at(x, -4.5, 2.2)
            seat(item, p[0], p[1], p[2], 180 + math.degrees(a))
    pole(m, (5.4, 5.4, -1), (5.4, 5.4, 11.6), 0.36, 7)
    m.lathe((5.4, 5.4, 0), [(0, 1.0), (0.5, 0.85), (0.7, 0.45)], BATU, 8, wobble=0.1, rng=random.Random(4))
    m.tube([(5.4, 5.4, 11.0), (3.0, 3.0, 11.9), (0, 0, 11.5)], [0.3, 0.25, 0.18], BAMBOO, 6)
    pole(m, (5.4, 5.4, 8.6), (3.2, 3.2, 11.6), 0.18, 5)
    lash(m, 5.4, 5.4, 10.9, 0.5)
    solid(item, 5.0, 5.8, 5.0, 5.8, 0, 11)
    flat_lamp(m, item, 0, 0, 11.5, 1.6)
    return [(item, m)]


def gendang(m, x, y, z, L=1.5, r=0.6, a=0.0, tile=BROWN):
    """A two-headed drum lying on its stand."""
    d = V(math.cos(a), math.sin(a), 0)
    c = V(x, y, z + r + 0.35)
    m.tube([c - d * L, c - d * L * 0.4, c + d * L * 0.3, c + d * L], [r * 0.72, r, r * 0.95, r * 0.6], tile, 10)
    for s, q in ((-1, 0.74), (1, 0.62)):
        m.tube([c + d * (s * L), c + d * (s * (L + 0.1))], r * q, B_CREAM, 10)
        m.tube([c + d * (s * L * 0.78), c + d * (s * L * 0.9)], r * (q + 0.13), DARKW, 10)
    n = V(-d.y, d.x, 0)
    for s in (-0.6, 0.6):
        m.beam(c + d * (s * L) - n * 0.6 - V(0, 0, r + 0.35), c + d * (s * L) + n * 0.45 - V(0, 0, r * 0.4), 0.16, DARKW)
        m.beam(c + d * (s * L) + n * 0.6 - V(0, 0, r + 0.35), c + d * (s * L) - n * 0.45 - V(0, 0, r * 0.4), 0.16, DARKW)


def panggung_musik():
    """The band's pavilion: a raised deck under thatch, drums, a gong and a xylophone; open to the front."""
    m, item = Mesh(), "panggung_musik"
    H = 1.8
    n = 13
    for i in range(n):
        x = -9.0 + 18.0 * i / n
        m.box(x, x + 18.0 / n - 0.06, -6, 6, H - 0.3, H, WARMW if i % 3 else OLDW, (1.4, 6))
    m.box(-9, 9, -6.1, -5.85, 0.1, H - 0.05, DARKW, (4.5, 1.7))
    culms(m, -9, 9, -6.1, 0.1, H - 0.25, 7)
    for s in (-1, 1):
        m.box(s * 8.95 - 0.12, s * 8.95 + 0.12, -6, 6, 0.1, H - 0.1, DARKW, (6, 1.7))
    m.box(-9, 9, 5.85, 6.1, 0.1, H - 0.05, DARKW, (4.5, 1.7))
    solid(item, -9, 9, -6.1, 6.1, 0, H)
    for k, d in ((0, 1.0), (1, 2.0)):  # steps
        m.box(-2.4, 2.4, -6.1 - d, -5.1 - d, 0, 1.2 - 0.6 * k, WARMW, (4.8, 1.0), skip="d")
        solid(item, -2.4, 2.4, -6.1 - d, -5.1 - d, 0, 1.2 - 0.6 * k)
    for x in (-8.3, 8.3):
        for y in (-5.3, 5.3):
            pole(m, (x, y, 0), (x, y, 11.0), 0.42, 8)
            lash(m, x, y, 10.2, 0.55)
            lash(m, x, y, H + 0.3, 0.55)
            solid(item, x - 0.45, x + 0.45, y - 0.45, y + 0.45, 0, 11)
    for y in (-5.3, 5.3):
        pole(m, (-9.4, y, 10.6), (9.4, y, 10.6), 0.3, 6)
    for x in (-8.3, 8.3):
        pole(m, (x, -6.2, 10.9), (x, 6.2, 10.9), 0.3, 6)
        for z in (3.3, 4.4):  # side rails
            pole(m, (x, -5.3, z), (x, 5.3, z), 0.2, 6)
    pole(m, (-8.3, 5.3, 3.3), (8.3, 5.3, 3.3), 0.2, 6)
    pole(m, (-8.3, 5.3, 4.4), (8.3, 5.3, 4.4), 0.2, 6)
    for i in range(9):
        x = -7.2 + 1.8 * i
        m.beam((x - 0.6, 5.3, H), (x + 0.6, 5.3, 4.4), 0.2, BAMBOO)
        m.beam((x + 0.6, 5.35, H), (x - 0.6, 5.35, 4.4), 0.2, BAMBOO)
    rumbia(m, 11.2, 8.0, 10.4, 5.4, 4.0, 77, 3)
    # gong on its frame
    for x in (4.0, 7.2):
        m.beam((x, 3.7, H), (x, 3.7, H + 4.9), 0.32, DARKW)
        m.beam((x, 2.9, H + 0.12), (x, 4.5, H + 0.12), 0.3, DARKW)
    m.beam((3.4, 3.7, H + 4.9), (7.8, 3.7, H + 4.9), 0.36, WARMW)
    m.tube([(5.6, 3.35, H + 2.7), (5.6, 3.75, H + 2.7)], [1.45, 1.55], BRASS, 16)
    m.blob((5.6, 3.32, H + 2.7), 0.42, B_GOLD, (1, 0.7, 1))
    for x in (4.9, 6.3):
        m.beam((x, 3.6, H + 3.9), (x, 3.7, H + 4.8), 0.08, B_CREAM)
    # drums
    gendang(m, -5.2, 1.7, H, 1.5, 0.68, 0.15)
    gendang(m, -5.5, 3.6, H, 1.0, 0.5, -0.1, TERRA)
    # xylophone
    m.box(0.2, 3.6, 0.6, 1.9, H, H + 0.75, DARKW, 3.4, skip="d", top=0.92)
    for k in range(7):
        m.box(0.42 + 0.44 * k, 0.78 + 0.44 * k, 0.55 + 0.03 * k, 1.95 - 0.03 * k, H + 0.8, H + 0.92, BRASS)
    m.box(-7, 7, -2.4, 4.8, H, H + 0.05, C_BILIK, 3.6, skip="d")
    # loudspeaker, because the band is never quite loud enough
    for s in (-1, 1):
        m.box(s * 7.0 - 0.95, s * 7.0 + 0.95, -4.9, -3.5, H, H + 3.0, B_COAL, 2)
        for z, r in ((H + 0.95, 0.72), (H + 2.2, 0.45)):
            m.tube([(s * 7.0, -4.93, z), (s * 7.0, -4.99, z)], [r, r * 0.9], IRON, 12)
            m.tube([(s * 7.0, -5.0, z), (s * 7.0, -5.03, z)], [r * 0.45, r * 0.3], CHROME, 10)
        solid(item, s * 7.0 - 0.95, s * 7.0 + 0.95, -4.9, -3.5, 0, H + 3.0)
    solid(item, 3.6, 7.8, 3.2, 4.4, 0, H + 5)
    flat_lamp(m, item, 0, -1.0, 11.4, 1.0)
    for x in (-5.6, 5.6):
        bulb(m, item, x, -5.3, 10.6, 0.7)
    return [(item, m)]


SWING_TOP = 10.6
SWINGS = (-2.9, 2.9)


def ayunan():
    """Frame of a double bamboo swing with a lantern at each end; the seats hang from it as models of their own."""
    m, item = Mesh(), "ayunan"
    for s in (-1, 1):
        for t in (-1, 1):
            pole(m, (s * 7.4, t * 3.6, 0), (s * 6.4, t * 0.25, SWING_TOP + 0.9), 0.42, 8)
            solid(item, s * 7.3 - 0.5, s * 7.3 + 0.5, t * 3.3 - 0.6, t * 3.3 + 0.6, 0, 3.5)
        pole(m, (s * 7.05, -2.4, 3.9), (s * 7.05, 2.4, 3.9), 0.26, 6)
        lash(m, s * 6.45, 0, SWING_TOP, 0.75)
        m.tube([(s * 6.4, 0, SWING_TOP + 0.3), (s * 8.7, 0, SWING_TOP + 0.5)], 0.24, BAMBOO, 6)
        x = s * 8.5
        m.tube([(x, 0, SWING_TOP + 0.4), (x, 0, SWING_TOP - 0.7)], 0.05, DARKW, 3, cap=False)
        for z, r in ((SWING_TOP - 0.8, 0.5), (SWING_TOP - 2.9, 0.55)):
            m.lathe((x, 0, z), [(0, r), (0.22, r)], DARKW, 9)
        for k in range(8):
            a = TAU * k / 8
            m.tube([V(x + r * math.cos(a), r * math.sin(a), z) for z, r in
                    ((SWING_TOP - 0.75, 0.48), (SWING_TOP - 1.3, 0.9), (SWING_TOP - 2.2, 0.92), (SWING_TOP - 2.75, 0.52))], 0.06, BAMBOO, 3, cap=False)
        lamp(item, x, 0, SWING_TOP - 1.75, "sorot" if s > 0 else "lentera")
    pole(m, (-7.6, 0, SWING_TOP), (7.6, 0, SWING_TOP), 0.46, 8)
    for x0 in SWINGS:
        for s in (-1, 1):
            m.torus((x0 + s * 1.35, 0, SWING_TOP), 0.52, 0.09, B_CREAM, "x", 9, 3)
    return [(item, m)]


def ayunan_papan():
    """One seat on its two ropes. Origin: on the frame's beam, so turning the model swings it."""
    m, item = Mesh(), "ayunan_papan"
    drop = SWING_TOP - 2.3
    for s in (-1, 1):
        m.tube([(s * 1.35, 0, -0.3), (s * 1.35, 0, -drop)], 0.1, B_CREAM, 5, cap=False)
        m.blob((s * 1.35, 0, -drop - 0.22), 0.2, B_CREAM)
    m.box(-1.75, 1.75, -0.65, 0.65, -drop - 0.1, -drop + 0.14, WARMW, (3.5, 1.3))
    seat(item, 0, 0, -drop + 0.16, 0)
    return [(item, m)]


def umbul_tinggi():
    """The tall curved banner that stands along a village road on a feast day."""
    m, item = Mesh(), "umbul_tinggi"
    H, n = 14.0, 16

    def stem(t):
        return V(2.6 * max(0.0, t - 0.45) ** 1.6 * 2.2, 0, H * (t - 0.12 * max(0.0, t - 0.6) ** 2 * 6))

    m.tube([stem(t / 10) for t in range(11)], [0.24 - 0.018 * t for t in range(11)], BAMBOO, 6)
    cols = (RED, B_WHITE, B_GOLD, B_GREEN, BLUE)
    for i in range(n):
        a, b = 0.14 + 0.84 * i / n, 0.14 + 0.84 * (i + 1) / n

        def far(t):
            w = 2.7 * (1 - t) ** 0.75 + 0.15
            return stem(t) + V(w, 0.32 * math.sin(t * 13), -0.55 * w * (1 - 0.4 * t))

        q = [stem(a) + V(0.1, 0, 0), far(a), far(b), stem(b) + V(0.1, 0, 0)]
        for s in (-1, 1):
            m.out([p + V(0, 0.02 * s, 0) for p in q], cols[(i // 2) % 5], (0, s, 0), uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    solid(item, -0.3, 0.3, -0.3, 0.3, 0, 8)
    return [(item, m)]


def lampu_taman():
    """Bamboo post with a hanging lantern beside a path: it lights the way, more calmly than a torch."""
    m, item = Mesh(), "lampu_taman"
    pole(m, (0, 0, -1), (0, 0, 8.2), 0.34, 7)
    m.lathe((0, 0, 0), [(0, 0.85), (0.4, 0.7), (0.6, 0.4)], BATU, 8, wobble=0.1, rng=random.Random(2))
    pole(m, (-0.5, 0, 7.5), (2.3, 0, 7.8), 0.2, 6)
    pole(m, (0, 0, 6.2), (1.4, 0, 7.6), 0.14, 5)
    lash(m, 0, 0, 7.5, 0.46)
    m.tube([(2.0, 0, 7.7), (2.0, 0, 7.0)], 0.05, DARKW, 3, cap=False)
    for z, r in ((6.9, 0.55), (5.0, 0.58)):
        m.lathe((2.0, 0, z), [(0, r), (0.2, r * 0.92)], DARKW, 6)
    for k in range(6):
        a = TAU * k / 6
        m.beam((2.0 + 0.55 * math.cos(a), 0.55 * math.sin(a), 5.1), (2.0 + 0.55 * math.cos(a), 0.55 * math.sin(a), 6.95), 0.1, DARKW)
    lamp(item, 2.0, 0, 6.0, "lentera")
    solid(item, -0.35, 0.35, -0.35, 0.35, 0, 8)
    return [(item, m)]


ITEMS = [(warkop, 6000), (lapak_rumbia, 5000), (lapak_terpal, 5000), (lapak_seng, 5000), (lapak_kelapa, 4500), (angkringan, 3000),
         (meja_panjang, 1500), (bangku_plastik("bangku_merah", RED), 400), (bangku_plastik("bangku_biru", BLUE), 400), (panggangan, 700),
         (beringin_lobby, 24000), (dek_beringin, 4500), (lampion, 500), (layar, 2600), (bangku_tribun, 900), (proyektor, 900), (tikar, 1500),
         (peti, 300), (dermaga, 900), (pagar_dermaga, 200), (rakit, 700), (teratai, 700), (koi, 400), (gapura, 3500), (pos_ojek, 3000), (panjat_pinang, 2600),
         (karung_lomba, 200), (gasing, 400), (api_unggun, 800), (batang_duduk, 250), (buffalo("kerbau", False), 1200),
         (buffalo("kerbau_rebah", True), 1200), (pagar_kerbau, 200), (palung, 500), (umbul, 250), (kabel_lampu, 300), (tiang_bambu, 100),
         (gerobak_sate, 4000), (tikar_makan, 1200), (bangku_bambu, 700), (meja_karambol, 1800), (panggung_musik, 5000), (ayunan, 1100),
         (ayunan_papan, 200), (umbul_tinggi, 250), (lampu_taman, 400)]


def plants_material():
    mat = bpy.data.materials.new("plants")
    mat.use_nodes = True
    mat.use_backface_culling = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.85
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(HERE, "..", "village_set", "textures", "plants.png"))
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    atlas, plants = S2["make_atlas"]("lobby", cells()), plants_material()
    stats = {}
    for fn, limit in ITEMS:
        total = 0
        for name, mesh in fn():
            me = bpy.data.meshes.new(name)
            me.from_pydata(mesh.v, [], mesh.f)
            me.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for f in mesh.uv for uv in f for c in uv])
            if hasattr(mesh, "smooth"):
                me.polygons.foreach_set("use_smooth", mesh.smooth)
            me.materials.append(plants if name.startswith("beringin") else atlas)
            me.update()
            daun.set_normals(me, getattr(mesh, "nrm", None))
            bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, me))
            tris = sum(len(f) - 2 for f in mesh.f)
            total += tris
            size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 1) for i in range(3)]
            stats[name] = {"tris": tris, "size_xyz": size}
            print(f"ITEM {name} tris={tris} size={size}{' OVER 20000' if tris > 20000 else ''}")
        if total > limit:
            print(f"  over its budget: {total} > {limit}")
    with open(os.path.join(HERE, "boxes.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin", "signs": SIGNS, "colliders": COLLIDERS,
                   "lamps": LAMPS, "seats": SEATS, "stats": stats}, f, indent=1)
    blend = os.path.join(HERE, "lobby.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_mainfile(compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "lobby.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
