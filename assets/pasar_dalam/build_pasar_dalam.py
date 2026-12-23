"""Build the inside of the Pasar Desa: seven trades, the weighing table, the wet floor, lamps and tarps.

    blender --background --factory-startup --python assets/pasar_dalam/build_pasar_dalam.py

Writes textures/pasar_dalam.png, pasar_dalam.blend, pasar_dalam.glb and boxes.json (colliders, blank boards, places).
1 Blender unit = 1 stud, ground z = 0, front faces -Y, origin = centre of the base. One 1024 px atlas.
The mesh builder and texture painters are reused from assets/village_set2.
"""

import json
import math
import os
import random

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
_src = os.path.join(HERE, "..", "village_set2", "build_village_set2.py")
_code = open(_src, encoding="utf-8").read().rstrip()
assert _code.endswith("\nmain()")
S2 = {"__file__": os.path.abspath(_src), "__name__": "set2"}
exec(compile(_code[: -len("main()")], _src, "exec"), S2)
globals().update({k: v for k, v in S2.items() if not k.startswith("__") and k not in ("HERE", "TEX", "main")})
S2["TEX"] = os.path.join(HERE, "textures")

# ---------------------------------------------------------------------------------------------
# Atlas: 4 x 4 cells. The shared helpers name cells of set 2, so those names are mapped to this atlas.
# ---------------------------------------------------------------------------------------------
class Own(int):
    """A cell of this atlas, kept apart from set 2's numbers."""

    __hash__ = int.__hash__


(WOOD, DARK, ZINC, BLUETARP, REDTARP, SACKC, TILES, WETFLOOR, GOODS, BATIK, GREENS, FISHC, COL_A, COL_B, HEAP, WICKER) = map(Own, range(16))
ALIAS = {OLDW: WOOD, WARMW: WOOD, DARKW: DARK, BURLAP: SACKC}
_A = ["c9372b", "f4efe2", "f0b92e", "3d8a4e", "2f6ea8", "4a4a52", "c4cacf", "f7e9a8",
      "3b3a40", "ee7f24", "9a6a40", "ffe9a0", "6b3a22", "d99a4a", "e58aa0", "49b0a8"]
_B = ["d8281c", "f07a1a", "a8c83c", "5a2a6a", "f2ead0", "b82a30", "e9a79a", "8a1f28",
      "f0c23a", "7a4a24", "e6d6b0", "c2502a", "f4c8b0", "2a5a9a", "d94f8a", "5c3a24"]
(TOMATO, CARROT, CABBAGE, EGGPLANT, GARLIC, SHALLOT, CHICKEN, MEAT, TURMERIC, NUTMEG, GINGER, PAPRIKA, SKIN, DENIM, MAGENTA, SOILC) = [
    ("B", q) for q in range(16)]


def rect(tile):
    q = None
    if isinstance(tile, T):  # set 2's second atlas is only used for sack tops here
        tile, q = COL_B, 4
    elif isinstance(tile, tuple):
        tile, q = tile
        tile = COL_B if tile == "B" else COL_A
    r, c = divmod(tile, 4)
    u0, v0, s = c * 0.25, r * 0.25, 0.25
    if q is not None:
        s = 0.0625
        u0, v0 = u0 + (q % 4) * s, v0 + (q // 4) * s
    pad = 3 / ATLAS
    return 0, u0 + pad, v0 + pad, s - 2 * pad, s - 2 * pad


_raw = Mesh.raw
S2["rect"] = rect
Mesh.raw = lambda self, pts, uvs, tile: _raw(self, pts, uvs, tile if isinstance(tile, (Own, tuple)) else ALIAS[tile])


def tiles():
    """White ceramic squares with grubby grout, as on every fish counter."""
    u, v = grid()
    e = np.minimum(np.abs((u * 6) % 1 - 0.5), 9) * 2, np.abs((v * 6) % 1 - 0.5) * 2
    g = paint("eef1ee", 0.94 + 0.1 * fbm(6, 6, 401))
    g = mix(g, paint("8f9a96"), step(0.88, 0.95, np.maximum(*e)))
    return mix(g, paint("9fb4b8"), step(0.55, 0.8, fbm(5, 5, 402)) * 0.4)


def wet_floor():
    """Trowelled cement with darker wet patches and pale sky in the puddles."""
    u, v = grid()
    g = paint("9d9a92", 0.9 + 0.2 * fbm(20, 20, 411))
    wet = step(0.48, 0.6, fbm(3, 3, 412))
    g = mix(g, paint("7d7b76"), wet * 0.7)
    return mix(g, paint("a9bcc8"), step(0.62, 0.72, fbm(3, 3, 412)) * 0.45)


def goods():
    """A shelf of packets seen from the front: 5 x 5 bright boxes with a label band. No real brand."""
    u, v = grid()
    n = 5
    cu, cv = (u * n).astype(int), (v * n).astype(int)
    pal = np.array([rgb(h) for h in ("d8342a", "f2b92c", "2f7fc0", "3f9a4c", "f3ead6", "e8772a", "7a4fa0", "e25a8c")])
    pick = np.random.default_rng(421).integers(0, len(pal), (n, n))
    g = pal[pick[cv, cu]]
    fu, fv = (u * n) % 1, (v * n) % 1
    g = mix(g, paint("fbf6e6"), ((np.abs(fv - 0.55) < 0.16) & (np.abs(fu - 0.5) < 0.33)) * 1.0)
    g = mix(g, pal[(pick[cv, cu] + 3) % len(pal)], ((np.abs(fv - 0.55) < 0.06) & (np.abs(fu - 0.5) < 0.22)) * 1.0)
    return mix(g, paint("3a2a20"), ((fu < 0.05) | (fv < 0.05)) * 0.8)


def batik():
    """A generic kawung: four petals to a square."""
    u, v = grid()
    a, b = (u * 5) % 1 - 0.5, (v * 5) % 1 - 0.5
    g = paint("6b3a22", 0.9 + 0.2 * fbm(9, 9, 431))
    p, q = a + b, a - b
    petal = np.minimum((p / 0.42) ** 2 + (q / 0.16) ** 2, (p / 0.16) ** 2 + (q / 0.42) ** 2)
    g = mix(g, paint("e8c98a"), 1 - step(0.7, 1.0, petal))
    return mix(g, paint("a8452f"), 1 - step(0.15, 0.3, petal))


def greens():
    u, v = grid()
    g = mix(paint("dfe8b8"), paint("4f9438"), step(0.0, 0.45, v))
    g = g * (0.8 + 0.4 * fbm(10, 5, 441))[..., None]
    return mix(g, paint("a9cf6a"), (1 - step(0.02, 0.08, np.abs(u - 0.5))) * 0.8)


def fish_skin():
    u, v = grid()
    g = mix(paint("c9d6da"), paint("2f5468"), step(0.3, 0.6, v))
    scale = np.sin(u * 30 * TAU / 2) * np.sin(v * 24 * TAU / 2)
    return g * (0.95 + 0.12 * scale)[..., None]


def heap():
    """Grey-white rounded lumps, tinted by nothing: ice, rice, salt."""
    g = paint("e4e9ea", 0.8 + 0.4 * fbm(22, 22, 451, 2))
    return mix(g, paint("a9c4cf"), step(0.55, 0.75, fbm(9, 9, 452)) * 0.5)


def cells():
    return [boards("a9763f", 100, 6), boards("6e4a30", 102, 4), seng("a3a7a2", "9a5a30", 110, 0.38), terpal("2f68a8", 140),
            terpal("cf5a2c", 150), burlap(), tiles(), wet_floor(), goods(), batik(), greens(), fish_skin(),
            swatches(_A), swatches(_B, 207), heap(), anyaman("cfa762", "a97f45", 120)]


# ---------------------------------------------------------------------------------------------
# Shared stall parts. A stall fills 10 x 8 studs; the counter is on the -Y side, its top 3.6 high.
# ---------------------------------------------------------------------------------------------
W, D, TOP = 5.0, 4.0, 3.6


def frame(m, item, roof, front=9.7, back=11.6, lamp=True):
    for x in (-W + 0.3, W - 0.3):
        for y, z in ((-D + 0.4, front), (D - 0.4, back)):
            m.box(x - 0.25, x + 0.25, y - 0.25, y + 0.25, 0, z, DARK, skip="du")
            collide(item, x - 0.25, x + 0.25, y - 0.25, y + 0.25, 0, 9, "tiang")
        m.beam((x, -D + 0.4, front - 0.2), (x, D - 0.4, back - 0.2), 0.35, DARK, skip="fb")
    m.beam((-W, -D + 0.4, front - 0.3), (W, -D + 0.4, front - 0.3), 0.4, DARK)
    # roof sheet, seen from below too; it hangs a little over the aisle
    lo, hi = front - 0.35, back + 0.12
    a, b, c, d = V(-W - 0.5, -D - 1.0, lo), V(W + 0.5, -D - 1.0, lo), V(W + 0.5, D + 0.3, hi), V(-W - 0.5, D + 0.3, hi)
    m.poly([a, b, c, d], roof)
    m.poly([p - UP * 0.12 for p in (d, c, b, a)], roof)
    if roof in (BLUETARP, REDTARP):  # cloth edge, scalloped
        n = 7
        for i in range(n):
            x0, x1 = -W - 0.5 + (2 * W + 1) * i / n, -W - 0.5 + (2 * W + 1) * (i + 1) / n
            m.tri2((x0, a.y, lo), (x1, a.y, lo), ((x0 + x1) / 2, a.y - 0.05, lo - 0.7), roof)
    # the name board is blank; the game writes on it
    m.box(-2.7, 2.7, -D - 1.3, -D - 1.12, 8.25, 9.65, DARK)
    m.box(-2.55, 2.55, -D - 1.36, -D - 1.3, 8.4, 9.5, COL_A_WHITE, skip="b")
    BOARDS.append({"item": item, "centre": [0, 8.95, D + 1.4], "size": [4.9, 1.0], "facing": "+Z"})
    if lamp:
        m.beam((1.8, -1.2, front + 0.4), (1.8, -1.2, 7.9), 0.06, ("A", 8), skip="du")
        m.lathe((1.8, -1.2, 7.2), [(0, 0.12), (0.25, 0.3), (0.6, 0.16)], ("A", 11), 6)
        m.lathe((1.8, -1.2, 7.6), [(0, 0.55), (0.35, 0.12)], ("A", 3), 7, cap=False)


COL_A_WHITE = ("A", 1)
BOARDS = []


def counter(m, item, tile, skirt=None, y0=-3.4, y1=-0.9, top=TOP):
    m.box(-W + 0.6, W - 0.6, y0 + 0.2, y1 - 0.2, 0, top - 0.25, skirt or tile, skip="du", cell=5.0)
    m.box(-W + 0.4, W - 0.4, y0, y1, top - 0.25, top, tile, cell=5.0)
    collide(item, -W + 0.4, W - 0.4, y0, y1, 0, top, "meja")


def pile(m, x, y, z, w, d, h, tile, rng, balls=7, r=0.36):
    """Produce heaped in a box: a mound with a few whole pieces on top."""
    m.lathe((x, y, z), [(0, 0.5), (h * 0.6, 0.38), (h, 0.05)], tile, 7, wobble=0.08, rng=rng, cap=False)
    n = len(m.v)
    for p in m.v[n - 21 :]:
        p.x, p.y = x + (p.x - x) * w, y + (p.y - y) * d
    for i in range(balls):
        a, k = i * 2.4, 0.38 * math.sqrt((i + 0.4) / balls)
        m.blob((x + math.cos(a) * k * w, y + math.sin(a) * k * d, z + h * (1 - k * 1.3) + r * 0.35), r, tile, (1, 1, 0.9), 0.05, rng)


def tray(m, x, y, z, w, d, tile=WOOD, h=0.55):
    """Open box, tilted by nothing: four boards and a floor."""
    m.box(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z, z + 0.1, tile, skip="d")
    for dx in (-1, 1):
        m.box(x + dx * w / 2 - 0.07, x + dx * w / 2 + 0.07, y - d / 2, y + d / 2, z, z + h, tile, skip="d")
        m.box(x - w / 2, x + w / 2, y + dx * d / 2 - 0.07, y + dx * d / 2 + 0.07, z, z + h, tile, skip="dlr")


def bucket(m, x, y, z, r, h, tile, fill=None):
    m.lathe((x, y, z), [(0, r * 0.8), (h, r)], tile, 9, cap=False)
    m.lathe((x, y, z + h - 0.12), [(0, r * 0.97), (0.25 if fill else 0.0, 0.05)], fill or tile, 9, cap=False)


def scales(m, x, y, z):
    """Table scale with a round dial and a steel pan."""
    m.box(x - 0.45, x + 0.45, y - 0.35, y + 0.35, z, z + 0.9, ("A", 3), skip="d", top=0.75)
    m.tube([(x, y - 0.3, z + 0.52), (x, y - 0.42, z + 0.52)], 0.33, ("A", 1), 10)
    m.beam((x, y - 0.44, z + 0.52), (x + 0.15, y - 0.44, z + 0.75), 0.05, ("A", 0))
    m.lathe((x, y, z + 0.95), [(0, 0.35), (0.2, 0.75)], ("A", 6), 9)


# ---------------------------------------------------------------------------------------------
# The seven trades
# ---------------------------------------------------------------------------------------------
def lapak_sayur():
    m, rng, item = Mesh(), random.Random(1), "lapak_sayur"
    frame(m, item, BLUETARP)
    counter(m, item, WOOD)
    # three stepped rows of boxes so the goods face the aisle
    stock = [(TOMATO, 0.36), (CABBAGE, 0.62), (CARROT, 0.3), (EGGPLANT, 0.34)]
    for i, (tile, r) in enumerate(stock):
        x = -3.3 + i * 2.2
        tray(m, x, -2.6, TOP, 2.0, 1.4)
        pile(m, x, -2.6, TOP + 0.15, 1.8, 1.2, 0.75, tile, rng, 5 if r > 0.5 else 7, r)
    m.box(-W + 0.6, W - 0.6, -0.9, 0.9, 0, 4.7, DARK, skip="d", cell=5.0)
    for i in range(6):  # bundles of kangkung and bayam, tied, leaves up
        x = -3.6 + i * 1.45
        for k in range(5):
            a = k * TAU / 5 + i
            m.leaf((x, 0, 4.7), (math.cos(a) * 0.5, math.sin(a) * 0.45 - 0.25, 1), (0, -1, 0.3), 1.45, 0.75, GREENS)
        m.lathe((x, 0, 4.95), [(0, 0.26), (0.22, 0.26)], ("A", 0), 6, cap=False)
    bucket(m, -3.6, 2.6, 0, 1.0, 1.5, WICKER, CABBAGE)
    bucket(m, 3.4, 2.7, 0, 1.0, 1.5, WICKER, TOMATO)
    for i in range(3):  # bananas hanging from the beam
        x = -3.4 + i * 0.55
        m.tube([(x, -3.7, 9.2), (x, -3.75, 8.4), (x + 0.1, -4.05, 7.6)], [0.05, 0.24, 0.05], TURMERIC, 4, cap=False)
    scales(m, 3.4, -1.4, TOP)
    return m


def lapak_bumbu():
    m, rng, item = Mesh(), random.Random(2), "lapak_bumbu"
    frame(m, item, REDTARP)
    counter(m, item, WOOD)
    powders = [TURMERIC, PAPRIKA, NUTMEG, GINGER, CABBAGE]
    for i, tile in enumerate(powders):  # open sacks with cones of spice
        x = -3.6 + i * 1.8
        m.lathe((x, -2.4, TOP), [(0, 0.66), (0.5, 0.82), (0.85, 0.74)], SACKC, 8, wobble=0.05, rng=rng, cap=False)
        m.lathe((x, -2.4, TOP + 0.72), [(0, 0.74), (0.85, 0.03)], tile, 8, cap=False)
    m.box(-W + 0.6, W - 0.6, 2.0, 3.2, 0, 7.4, DARK, skip="d", cell=5.0)
    for j, z in enumerate((3.9, 5.6)):
        m.box(-W + 0.7, W - 0.7, 1.0, 2.0, z - 0.15, z, WOOD, cell=5.0)
        for i in range(7):  # jars with coloured lids
            x = -3.6 + i * 1.2
            m.lathe((x, 1.5, z), [(0, 0.36), (0.8, 0.36), (0.95, 0.26)], (powders + [SHALLOT, GARLIC])[(i + j * 3) % 7], 7, cap=False)
            m.lathe((x, 1.5, z + 0.92), [(0, 0.32), (0.18, 0.32)], ("A", (0, 2, 4)[(i + j) % 3]), 7)
    for x, tile in ((-3.9, SHALLOT), (-3.1, GARLIC), (3.4, SHALLOT), (4.0, GARLIC)):  # plaited strings
        for k in range(5):
            m.blob((x + 0.13 * (-1) ** k, -3.75, 8.9 - k * 0.42), 0.29, tile, (1, 1, 0.95))
    for x, tile in ((-3.4, GINGER), (3.3, SHALLOT)):
        bucket(m, x, 0.2, 0, 1.0, 1.4, WICKER, tile)
    return m


def fish(m, x, y, z, s, a, tile=FISHC, tilt=0.0):
    """Flat fish lying on its side: a lens body, a tail and an eye."""
    ca, sa = math.cos(a), math.sin(a)

    def p(u, v, w):
        return V(x + (u * ca - v * sa) * s, y + (u * sa + v * ca) * s, z + w * s + (u * sa + v * ca) * s * tilt)

    rim = [(-1, 0), (-0.45, -0.34), (0.35, -0.3), (0.85, 0), (0.35, 0.3), (-0.45, 0.34)]
    top = p(-0.1, 0, 0.26)
    for i in range(6):
        b, c = rim[i], rim[(i + 1) % 6]
        m.out([p(*b, 0.02), p(*c, 0.02), top], tile, UP, uvs=[(b[0] / 2 + 0.5, b[1] + 0.5), (c[0] / 2 + 0.5, c[1] + 0.5), (0.45, 0.5)])
    m.out([p(0.75, 0, 0.1), p(1.3, -0.36, 0.06), p(1.3, 0.36, 0.06)], tile, UP, uvs=[(0.1, 0.8), (0.9, 0.7), (0.9, 0.95)])
    m.out([p(-0.78, -0.02, 0.14), p(-0.62, -0.02, 0.2), p(-0.7, 0.12, 0.17)], ("A", 8), UP, uvs=[(0.2, 0.2), (0.8, 0.2), (0.5, 0.8)])


def lapak_ikan():
    m, rng, item = Mesh(), random.Random(3), "lapak_ikan"
    frame(m, item, BLUETARP)
    m.box(-W + 0.5, W - 0.5, -3.4, 0.2, 0, 3.0, TILES, skip="du", cell=5.0)
    # sloping slab of crushed ice facing the buyer
    m.hexa([(-W + 0.4, -3.5, 2.9), (W - 0.4, -3.5, 2.9), (W - 0.4, 0.3, 2.9), (-W + 0.4, 0.3, 2.9),
            (-W + 0.4, -3.5, 3.4), (W - 0.4, -3.5, 3.4), (W - 0.4, 0.3, 4.7), (-W + 0.4, 0.3, 4.7)], HEAP, skip="d", cell=5.0)
    m.box(-W + 0.4, W - 0.4, -3.65, -3.5, 2.8, 3.65, ("A", 6))
    collide(item, -W + 0.4, W - 0.4, -3.6, 0.3, 0, 3.9, "meja")
    slope = 1.3 / 3.8
    for row, (y, s, tile) in enumerate(((-2.75, 0.82, FISHC), (-1.55, 1.0, ("B", 11)), (-0.4, 0.95, FISHC))):
        for i in range(5 if row == 0 else 4):
            x = -3.6 + i * (1.8 if row == 0 else 2.35)
            fish(m, x, y, 3.4 + (y + 3.5) * slope + 0.04, s, rng.uniform(-0.25, 0.25), tile, slope)
    for x, z in ((-3.2, 0), (-3.2, 1.5), (-0.6, 0)):  # styrofoam boxes behind
        m.box(x - 1.2, x + 1.2, 1.7, 3.3, z, z + 1.3, ("A", 1), skip="d")
        m.box(x - 1.28, x + 1.28, 1.62, 3.38, z + 1.1, z + 1.42, ("B", 4), skip="d")
    bucket(m, 2.8, 2.4, 0, 1.1, 1.6, ("A", 4), HEAP)
    for i in range(6):  # dried fish on a string
        x = -4.0 + i * 0.62
        m.leaf((x, -3.72, 9.1), (0, -0.05, -1), (0, -1, 0), 1.5, 0.55, GINGER, droop=0)
    scales(m, 3.7, -0.6, 4.5)
    return m


def lapak_daging():
    m, rng, item = Mesh(), random.Random(4), "lapak_daging"
    frame(m, item, REDTARP)
    counter(m, item, TILES)
    m.tube([(-W + 0.5, -3.5, 8.0), (W - 0.5, -3.5, 8.0)], 0.09, ("A", 6), 5, cap=False)
    for i, (x, kind) in enumerate(((-3.9, 1), (-2.8, 0), (-1.6, 1), (2.8, 0), (3.9, 1))):  # cuts on hooks
        m.beam((x, -3.5, 8.05), (x, -3.5, 7.4), 0.07, ("A", 6), skip="du")
        if kind:
            m.tube([(x, -3.5, 7.5), (x, -3.5, 6.9), (x + 0.06, -3.52, 6.0), (x, -3.5, 5.3)], [0.12, 0.42, 0.5, 0.16], MEAT, 6)
            m.box(x - 0.09, x + 0.09, -3.98, -3.8, 5.6, 7.2, ("B", 12), skip="b")
        else:  # a plucked chicken by its feet
            m.blob((x, -3.5, 6.3), 0.62, ("B", 12), (0.8, 0.8, 1.15), 0.06, rng)
            for dx in (-0.2, 0.2):
                m.tube([(x + dx * 0.4, -3.5, 7.45), (x + dx, -3.5, 6.8)], [0.07, 0.16], TURMERIC, 4, cap=False)
            m.tube([(x, -3.5, 5.7), (x, -3.55, 5.15)], [0.15, 0.1], ("B", 12), 4)
    for i in range(4):  # steaks and mince in trays
        x = -3.4 + i * 1.75
        m.box(x - 0.75, x + 0.75, -3.1, -1.5, TOP, TOP + 0.12, ("A", 6), skip="d")
        for k in range(3):
            m.rbox((x - 0.4 + k * 0.4, -2.3 + 0.1 * k, TOP + 0.24 + 0.08 * k), (0.62, 1.1, 0.2), MEAT if (i + k) % 3 else ("B", 5), 0.15 * k)
    m.lathe((2.6, 1.9, 0), [(0, 1.0), (2.9, 1.0)], NUTMEG, 9)  # chopping block and cleaver
    m.rbox((2.4, 1.7, 3.3), (0.08, 1.0, 0.75), ("A", 6), 0.5)
    m.rbox((2.75, 1.05, 3.45), (0.16, 0.7, 0.2), DARK, 0.5)
    m.box(-4.2, -0.6, 1.6, 3.4, 0, 3.0, ("A", 1), skip="d")  # chest freezer
    m.box(-4.25, -0.55, 1.55, 3.45, 3.0, 3.25, ("A", 4), skip="d")
    scales(m, 3.7, -2.2, TOP)
    return m


def lapak_kelontong():
    m, rng, item = Mesh(), random.Random(5), "lapak_kelontong"
    frame(m, item, ZINC)
    counter(m, item, WOOD, GOODS)
    m.box(-W + 0.5, W - 0.5, 2.9, 3.4, 0, 8.6, DARK, skip="d", cell=5.0)
    for z in (1.0, 3.0, 5.0, 7.0):  # shelves full of packets
        m.box(-W + 0.6, W - 0.6, 1.9, 2.9, z - 0.16, z, WOOD, skip="b", cell=5.0)
        for x0, x1, h, y in ((-4.2, -1.5, 1.35, 2.2), (-1.4, 1.2, 1.55, 2.3), (1.3, 4.2, 1.25, 2.15)):
            m.box(x0, x1, y, 2.9, z, z + h, GOODS, skip="db", cell=2.8)
    for i in range(6):  # strips of sachets hanging over the counter
        x = (-4.1, -3.35, -2.6, 2.7, 3.45, 4.2)[i]
        for k in range(5):
            z = 9.0 - k * 0.62
            c = ("A", (0, 2, 3, 4, 9, 15)[i])
            m.box(x - 0.29, x + 0.29, -3.86, -3.78, z - 0.56, z, c if k % 2 else ("A", 1), skip="lrud")
    for i in range(5):  # biscuit tins and sweet jars on the counter
        x = -3.4 + i * 1.3
        m.lathe((x, -2.5, TOP), [(0, 0.5), (0.95, 0.5)], ("A", (2, 0, 3, 9, 14)[i]), 8, cap=False)
        m.lathe((x, -2.5, TOP + 0.95), [(0, 0.55), (0.2, 0.5)], ("A", 1), 8)
    for x in (3.2, 4.0):  # water gallons
        m.lathe((x, 0.6 + (x - 3.2), 0), [(0, 0.55), (1.4, 0.6), (1.75, 0.2), (1.95, 0.2)], ("A", 15), 8)
    sack(m, -3.6, 0.7, 0, 1.0, rng, True)
    sack(m, -1.6, 0.8, 0, 0.95, rng, True)
    return m


def shirt(m, x, y, z, s, tile, ang=0.0):
    """A shirt on a hanger, flat, seen from both sides."""
    ca, sa = math.cos(ang), math.sin(ang)

    def p(u, w):
        return V(x + u * ca * s, y + u * sa * s, z + w * s)

    body = [p(-0.55, -2.0), p(0.55, -2.0), p(0.55, -0.2), p(0.2, 0), p(-0.2, 0), p(-0.55, -0.2)]
    n = V(-sa, ca, 0) * 0.06
    uv = [((q[0]), (q[1])) for q in ((0.1, 0), (0.9, 0), (0.9, 0.9), (0.65, 1), (0.35, 1), (0.1, 0.9))]
    m.raw([q - n for q in body], uv, tile)
    m.raw([q + n for q in reversed(body)], uv[::-1], tile)
    for k in (-1, 1):
        m.tri2(p(0.5 * k, -0.15), p(1.05 * k, -0.85), p(0.55 * k, -0.95), tile)


def lapak_baju():
    m, rng, item = Mesh(), random.Random(6), "lapak_baju"
    frame(m, item, REDTARP)
    counter(m, item, WOOD, BATIK, y0=-3.2, y1=-1.2, top=3.0)
    looks = [BATIK, DENIM, MAGENTA, ("A", 2), BATIK, ("A", 3), ("A", 1), SHALLOT, BATIK]
    for i in range(6):  # folded piles
        x = -3.7 + i * 1.48
        for k in range(3 + i % 2):
            m.rbox((x, -2.2, 3.12 + k * 0.26), (1.25, 1.5, 0.24), looks[(i * 2 + k) % 9], rng.uniform(-0.05, 0.05), skip="d")
    for y, z, n in ((-3.75, 8.7, 5), (1.8, 7.6, 7)):  # rails of shirts, front and back
        m.tube([(-W + 0.5, y, z + 0.25), (W - 0.5, y, z + 0.25)], 0.08, ("A", 6), 5, cap=False)
        xs = (-3.95, -2.75, 0.0, 2.75, 3.95) if n == 5 else [-3.9 + 1.3 * i for i in range(7)]
        for i, x in enumerate(xs):
            if n == 5 and x == 0:
                continue
            m.beam((x, y, z + 0.25), (x, y, z), 0.06, ("A", 6), skip="du")
            shirt(m, x, y, z, 1.05 if n == 7 else 0.95, looks[(i + n) % 9], 0.0 if n == 5 else rng.uniform(-0.15, 0.15))
    m.box(-W + 0.5, W - 0.5, 3.0, 3.3, 0, 9.4, BATIK, skip="d", cell=4.0)
    for x in (-3.6, 3.6):  # hats on the counter ends
        m.lathe((x, -1.7, 4.2), [(0, 0.95), (0.55, 0.06)], WICKER, 9, cap=False)
    return m


def lapak_bibit():
    m, rng, item = Mesh(), random.Random(7), "lapak_bibit"
    frame(m, item, ZINC)
    counter(m, item, WOOD, y0=-3.4, y1=-1.6, top=2.6)
    m.box(-W + 0.6, W - 0.6, -1.6, 0.2, 0, 3.9, WOOD, skip="d", cell=5.0)
    for y, z in ((-2.5, 2.6), (-0.7, 3.9)):  # seedling trays on two steps
        for i in range(4):
            x = -3.4 + i * 2.25
            tray(m, x, y, z, 2.0, 1.4, ("A", 8), 0.4)
            m.box(x - 0.9, x + 0.9, y - 0.6, y + 0.6, z + 0.1, z + 0.32, SOILC, skip="d")
            for k in range(4):
                px, py = x - 0.6 + 0.4 * k, y + (-0.25 if k % 2 else 0.25)
                for a in (0.3, 0.3 + TAU / 3, 0.3 + 2 * TAU / 3):
                    m.leaf((px, py, z + 0.3), (math.cos(a) * 0.55, math.sin(a) * 0.55, 1), (0, 0, 1), 0.85 + 0.25 * (i % 2), 0.45, GREENS)
    for i, c in enumerate((3, 0, 4)):  # seed and fertiliser sacks, printed
        x = -3.3 + i * 2.1
        m.box(x - 0.9, x + 0.9, 1.7, 2.9, 0, 2.7, ("A", 1), skip="d", top=0.85)
        m.box(x - 0.62, x + 0.62, 1.55, 1.66, 0.7, 1.9, ("A", c), skip="b")
    for i in range(3):  # tools for sale against the back
        x = 2.6 + i * 0.7
        m.beam((x, 3.1, 0), (x, 3.4, 6.2), 0.16, WOOD, skip="d")
        m.box(x - 0.42, x + 0.42, 2.7, 3.05, 5.7, 6.0, ("A", 5))
    for i in range(5):  # seed packets pinned on a string
        x = (-4.1, -3.4, 3.0, 3.7, 4.3)[i]
        m.box(x - 0.3, x + 0.3, -3.85, -3.76, 7.5, 8.5, GOODS, skip="lrud", fit="fb", cell=0.9)
    bucket(m, 3.4, 1.3, 0, 0.8, 1.3, ("A", 3))
    return m


# ---------------------------------------------------------------------------------------------
# Where the player sells, and what fills the aisles
# ---------------------------------------------------------------------------------------------
def meja_timbang():
    """The buyer's table: a big platform scale, a ledger, a cash tin and full sacks. Reads from the door."""
    m, rng, item = Mesh(), random.Random(8), "meja_timbang"
    m.box(-4.5, 4.5, -1.3, 1.3, 3.3, 3.6, WOOD, cell=5.0)
    m.box(-4.2, 4.2, -1.05, -0.85, 0, 3.3, ("A", 0), skip="dulr")
    for x in (-4.2, 4.2):
        m.box(x - 0.2, x + 0.2, -1.1, 1.1, 0, 3.3, DARK, skip="du")
    collide(item, -4.5, 4.5, -1.3, 1.3, 0, 3.6, "meja")
    m.box(-1.6, 1.6, -0.9, 0.9, 3.6, 3.9, ("A", 5), skip="d")  # platform scale with a tall dial
    m.box(-0.2, 0.2, 0.7, 1.1, 3.6, 7.4, ("A", 3), skip="d")
    m.tube([(0, 0.75, 7.9), (0, 0.35, 7.9)], 1.15, ("A", 3), 14)
    m.tube([(0, 0.4, 7.9), (0, 0.28, 7.9)], 0.98, ("A", 1), 14)
    m.beam((0, 0.24, 7.9), (0.42, 0.24, 8.5), 0.1, ("A", 0))
    sack(m, 0, 0, 3.9, 0.85, rng)
    m.rbox((3.0, -0.3, 3.7), (1.6, 1.1, 0.16), ("A", 1), 0.12)
    m.rbox((-3.2, 0, 3.95), (1.3, 0.9, 0.7), ("A", 4), -0.1)
    m.rbox((-3.2, 0, 4.33), (0.5, 0.08, 0.06), ("A", 8), -0.1)
    for x, y, s in ((-6.0, 0.3, 1.15), (-5.8, -2.1, 1.0), (6.0, 0.2, 1.15), (6.1, -2.2, 1.0)):
        sack(m, x, y, 0, s, rng)
        collide(item, x - 1, x + 1, y - 1, y + 1, 0, 2.4, "karung")
    for x in (-4.6, 4.6):  # posts and a long blank board: JUAL DI SINI is written by the game
        m.box(x - 0.2, x + 0.2, 1.3, 1.7, 0, 11.4, DARK, skip="du")
        collide(item, x - 0.2, x + 0.2, 1.3, 1.7, 0, 10, "tiang")
    m.box(-4.9, 4.9, 1.2, 1.5, 9.4, 11.4, ("A", 0))
    m.box(-4.6, 4.6, 1.12, 1.2, 9.65, 11.15, ("A", 1), skip="b")
    BOARDS.append({"item": item, "centre": [0, 10.4, -1.06], "size": [9.0, 1.4], "facing": "+Z"})
    return m


def lantai_semen():
    """16 x 16 tile of wet cement with a covered drain along one side; lay it edge to edge."""
    m = Mesh()
    m.poly([(-8, -8, 0.12), (8, -8, 0.12), (8, 8, 0.12), (-8, 8, 0.12)], WETFLOOR, 16.0)
    m.poly([(-8, -7.6, 0.13), (8, -7.6, 0.13), (8, -6.9, 0.13), (-8, -6.9, 0.13)], DARK, 16.0)
    return m


def terpal_lorong():
    """A patched tarp sagging over an aisle 14 wide, 11 long; the origin is on the floor below it."""
    m = Mesh()
    nx, ny = 6, 3

    def p(i, j):
        u, v = i / nx * 2 - 1, j / ny * 2 - 1
        return V(u * 7.0, v * 5.5, 13.4 - 1.5 * (1 - u * u) - 0.35 * math.cos(v * 4))

    for i in range(nx):
        for j in range(ny):
            q = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]
            uv = [(a / nx, b / ny) for a, b in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            m.raw(q, uv, BLUETARP if (i // 2) % 2 else REDTARP)
            m.raw([a - UP * 0.06 for a in q[::-1]], uv[::-1], BLUETARP if (i // 2) % 2 else REDTARP)
    for x in (-7, 7):
        for y in (-5.5, 5.5):
            m.beam((x, y, p(0, 0).z), (x * 1.12, y * 1.08, 14.4), 0.08, ("A", 1), skip="fb")
    return m


def lampu_gantung():
    """A string of five bulbs over an aisle 14 wide; the origin is on the floor below it."""
    m = Mesh()
    pts = [V(-7 + 14 * i / 10, 0, 12.4 - 1.5 * (1 - (i / 5 - 1) ** 2)) for i in range(11)]
    m.tube(pts, 0.05, ("A", 8), 3, cap=False)
    for i in (1, 3, 5, 7, 9):
        q = pts[i]
        m.lathe(q - V(0, 0, 0.9), [(0, 0.1), (0.25, 0.26), (0.55, 0.12)], ("A", 11), 6)
        m.lathe(q - V(0, 0, 0.55), [(0, 0.5), (0.35, 0.08)], ("A", 3 if i % 4 == 1 else 0), 8, cap=False)
    return m


ITEMS = [(lapak_sayur, 1800), (lapak_bumbu, 1800), (lapak_ikan, 1800), (lapak_daging, 1800), (lapak_kelontong, 1800),
         (lapak_baju, 1800), (lapak_bibit, 1800), (meja_timbang, 900), (lantai_semen, 60), (terpal_lorong, 150), (lampu_gantung, 400)]

# Where each stall goes, in the frame of pasar_diorama.blend: the spots of the old Stall_* models. yaw 0 faces -Y.
PLACES = {
    "L1": ("lapak_sayur", -17, -31, 90), "L2": ("lapak_bumbu", -17, -20, 90), "L3": ("lapak_ikan", -17, -9, 90),
    "R1": ("lapak_kelontong", 10, -28, -90), "R2": ("lapak_baju", 10, -17, -90), "R3": ("lapak_bibit", 10, -6, -90),
    "R4": ("lapak_daging", 26, 4, 0), "R5": ("lapak_sayur", 37, 4, 0), "R6": ("lapak_kelontong", 32, -15, 0),
    "B1": ("lapak_bumbu", -36, 4, 45), "B2": ("lapak_bibit", -28, 15, 45),
}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mats = [make_atlas("pasar_dalam", cells())]
    stats = {}
    for fn, limit in ITEMS:
        name, mesh = fn.__name__, fn()
        make_object(name, mesh, mats, bpy.context.scene.collection)
        size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 2) for i in range(3)]
        stats[name] = {"tris": mesh.tris(), "size_xyz": size}
        print(f"ITEM {name} tris={mesh.tris()} limit={limit} {'OVER' if mesh.tris() > limit else 'ok'} size={size}")
    total = sum(stats[p[0]]["tris"] for p in PLACES.values())
    print("PLACED eleven stalls:", total)
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin", "boards": BOARDS,
                   "colliders": COLLIDERS, "stats": stats, "places_blender_xy_yaw": PLACES}, f, indent=1)
    blend = os.path.join(HERE, "pasar_dalam.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "pasar_dalam.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
