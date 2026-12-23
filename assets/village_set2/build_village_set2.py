"""Build the Juragan Desa village set 2 (markas_jago, saung, signpost, garden tiles, plants, ...).

    blender --background --factory-startup --python assets/village_set2/build_village_set2.py

Writes textures/bangunan.png, textures/alam.png, village_set2.blend, village_set2.glb and boxes.json.
1 Blender unit = 1 stud, ground z = 0, front faces -Y, origin = centre of the base.
"""

import json
import math
import os
import random

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "textures")
ATLAS, CELL, TAU = 1024, 256, math.tau


def V(*a):
    return Vector(a)


UP = V(0, 0, 1)

# ---------------------------------------------------------------------------------------------
# Painting. Two 4 x 4 atlases of 256 px cells; row 0 = v bottom. Same method as pasar_muka.
# ---------------------------------------------------------------------------------------------


def noise(cx, cy, seed):
    r = np.random.default_rng(seed).random((cy + 1, cx + 1))
    r[-1, :] = r[0, :]
    r[:, -1] = r[:, 0]
    tx, ty = np.arange(CELL) * cx / CELL, np.arange(CELL) * cy / CELL
    ix, iy = tx.astype(int), ty.astype(int)
    fx, fy = tx - ix, ty - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = r[iy][:, ix], r[iy][:, ix + 1]
    c, d = r[iy + 1][:, ix], r[iy + 1][:, ix + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy[:, None]) + (c * (1 - fx) + d * fx) * fy[:, None]


def fbm(cx, cy, seed, octaves=4):
    t, a, n = 0.0, 1.0, 0.0
    for o in range(octaves):
        t = t + a * noise(min(cx * 2**o, 128), min(cy * 2**o, 128), seed + o)
        n += a
        a *= 0.55
    return t / n


def rgb(h):
    return np.array([int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)])


def paint(h, shade=1.0):
    return np.clip(rgb(h)[None, None, :] * (np.ones((CELL, CELL)) * shade)[..., None], 0, 1)


def mix(a, b, t):
    t = np.clip(np.ones((CELL, CELL)) * t, 0, 1)[..., None]
    return a * (1 - t) + b * t


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grid():
    v, u = np.mgrid[0:CELL, 0:CELL].astype(float)
    return (u + 0.5) / CELL, (v + 0.5) / CELL


def boards(h, seed, n, vertical=True, weather=0.0, gapcol="3a2d20"):
    """Planks with grain, per-board tone, dark gaps, nail heads and grey weathering."""
    u, v = grid()
    a, b = (u, v) if vertical else (v, u)
    grain = fbm(24, 4, seed) if vertical else fbm(4, 24, seed)
    lines = 0.5 + 0.5 * np.sin(a * 110 + grain * 18)
    idx = np.floor(a * n).astype(int)
    tone = np.random.default_rng(seed).random(n + 1)[idx]
    g = paint(h, 0.82 + 0.14 * lines + 0.28 * tone + 0.2 * (fbm(6, 6, seed + 2) - 0.5))
    if weather:
        g = mix(g, paint("a39a8c", 0.85 + 0.3 * lines), step(0.45, 0.75, fbm(7, 3, seed + 3)) * weather)
        g = mix(g, paint("5d5142"), (1 - step(0.0, 0.3, v)) * fbm(10, 6, seed + 4) * weather)
    pa = (a * n) % 1
    g = mix(g, paint(gapcol), step(0.43, 0.49, np.abs(pa - 0.5)) * 0.85)
    nail = (np.abs(pa - 0.5) < 0.09) & ((np.abs(b - 0.08) < 0.014) | (np.abs(b - 0.92) < 0.014))
    return mix(g, paint("4a4038"), nail * 0.9)


def seng(base, rust, seed, amount):
    """Corrugated zinc: ridges run along v, rust blooms and streaks, lap seam, screws."""
    u, v = grid()
    wave = np.sin(u * 14 * TAU)
    g = paint(base, 0.9 + 0.2 * wave + 0.16 * (fbm(5, 5, seed) - 0.5))
    g = mix(g, paint("c9ccc8"), step(0.85, 1.0, wave) * 0.3)
    blot = step(1.0 - amount, 1.12 - amount, fbm(5, 4, seed + 1) + 0.25 * (fbm(24, 24, seed + 5) - 0.5))
    streak = step(0.55, 0.75, fbm(30, 2, seed + 2)) * step(0.2, 1.0, fbm(3, 3, seed + 7) + 0.3 * (1 - v))
    g = mix(g, paint(rust, 0.8 + 0.4 * fbm(20, 20, seed + 3) + 0.14 * wave), np.clip(blot + streak * amount, 0, 1))
    g = mix(g, paint("5e4a3a"), (np.abs(v - 0.035) < 0.012) * 0.8)
    screw = (np.abs((u * 7) % 1 - 0.5) < 0.07) & (np.abs(v - 0.09) < 0.014)
    return mix(g, paint("d8d8d2"), screw * 0.9)


def genteng():
    u, v = grid()
    tv = (v * 6) % 1
    row = np.floor(v * 6)
    tu = (u * 5 + 0.5 * (row % 2)) % 1
    crown = 0.55 + 0.55 * np.sin(np.pi * tu) ** 0.6
    var = np.random.default_rng(3).random((8, 8))[row.astype(int), (u * 5).astype(int)]
    g = paint("bd4c30", crown * (0.82 + 0.3 * var) * (1 - 0.5 * step(0.74, 0.98, tv)))
    g = mix(g, paint("e8825a"), (tv < 0.09) * 0.55)
    return mix(g, paint("5b4a38"), step(0.68, 0.84, fbm(9, 9, 4)) * 0.35)


def thatch():
    """Rumbia: hanging strands in three courses, each course ending in a shadowed fringe."""
    u, v = grid()
    strand = fbm(96, 3, 71, 2)
    fine = fbm(128, 8, 72, 2)
    g = paint("b4904e", 0.55 + 0.75 * strand + 0.3 * (fine - 0.5))
    g = mix(g, paint("d8bd74"), step(0.62, 0.78, fbm(64, 2, 73, 2)) * 0.7)
    g = mix(g, paint("7d6238"), step(0.6, 0.8, fbm(6, 6, 74)) * 0.45)
    course = (v * 3 + 0.12 * (fbm(40, 1, 75, 1) - 0.5)) % 1
    g = g * (1 - 0.42 * (1 - step(0.0, 0.3, course)))[..., None]
    return g


def bamboo():
    """One culm: u wraps around, v along; two nodes per cell."""
    u, v = grid()
    g = paint("c9a852", 0.8 + 0.26 * fbm(20, 2, 50) + 0.14 * np.sin(u * TAU))
    g = mix(g, paint("8f9a48"), step(0.52, 0.75, fbm(3, 3, 51)) * 0.55)
    nd = np.abs((v * 2) % 1 - 0.5)
    g = mix(g, paint("eadc9c"), 1 - step(0.03, 0.06, nd))
    return mix(g, paint("6a5528"), 1 - step(0.012, 0.028, nd))


def anyaman(a, b, seed, n=8):
    """Woven bamboo / mat: alternating over-under strips."""
    u, v = grid()
    cu, cv = np.floor(u * n), np.floor(v * n)
    over = (cu + cv) % 2 == 0
    fu, fv = (u * n) % 1, (v * n) % 1
    shade = np.where(over, 0.75 + 0.4 * np.sin(np.pi * fv), 0.75 + 0.4 * np.sin(np.pi * fu))
    g = np.where(over[..., None], paint(a, shade), paint(b, shade))
    g = g * (0.88 + 0.24 * fbm(10, 10, seed))[..., None]
    return g


def burlap():
    u, v = grid()
    weave = 0.5 + 0.25 * np.sin(u * 52 * TAU) + 0.25 * np.sin(v * 52 * TAU)
    g = paint("c6a672", 0.78 + 0.3 * weave + 0.22 * (fbm(5, 5, 81) - 0.5))
    g = mix(g, paint("9a7a4c"), step(0.55, 0.8, fbm(4, 4, 82)) * 0.5)
    return mix(g, paint("a0462e"), (np.abs(v - 0.45) < 0.06) * 0.75)


def plaster():
    u, v = grid()
    g = paint("efe6cf", (0.91 + 0.12 * fbm(24, 24, 61)) * (0.92 + 0.11 * fbm(4, 4, 62)))
    g = mix(g, paint("a89474"), step(0.64, 0.8, fbm(6, 6, 63)) * 0.35)
    return g


def stones():
    u, v = grid()
    rng = np.random.default_rng(9)
    n = 5
    jit, tone = rng.random((n, n, 2)) * 0.8 + 0.1, rng.random((n, n))
    d1, d2, t = np.full(u.shape, 9.0), np.full(u.shape, 9.0), np.zeros(u.shape)
    cx, cy = (u * n).astype(int), (v * n).astype(int)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            gx, gy = (cx + ox) % n, (cy + oy) % n
            d = np.hypot(cx + ox + jit[gy, gx, 0] - u * n, (cy + oy + jit[gy, gx, 1] - v * n) * 1.2)
            near = d < d1
            d2 = np.where(near, d1, np.minimum(d2, d))
            t = np.where(near, tone[gy, gx], t)
            d1 = np.minimum(d1, d)
    g = paint("9a9080", 0.65 + 0.6 * t + 0.25 * (fbm(14, 14, 10) - 0.5) - 0.3 * d1 + 0.15)
    return mix(g, paint("d8ceb6"), 1 - step(0.05, 0.16, d2 - d1))


def terpal(h, seed):
    u, v = grid()
    crease = np.sin(u * 23 + fbm(3, 3, seed) * 9) * np.sin(v * 7 + fbm(4, 4, seed + 1) * 7)
    g = paint(h, 0.92 + 0.18 * crease + 0.14 * (fbm(8, 8, seed + 2) - 0.5))
    g = mix(g, paint("b7a98c"), step(0.62, 0.8, fbm(6, 6, seed + 3)) * 0.45)
    patch = (np.abs(u - 0.68) < 0.11) & (np.abs(v - 0.55) < 0.14)
    return mix(g, paint("c9782f", 0.9 + 0.2 * fbm(9, 9, seed + 4)), patch * 1.0)


def green_board():
    u, v = grid()
    g = paint("2f7049", 0.9 + 0.2 * (fbm(3, 16, 91) - 0.5) + 0.06 * np.sin(v * 60 + fbm(3, 20, 92) * 9))
    edge = np.minimum(np.minimum(u, 1 - u) * 3.5, np.minimum(v, 1 - v))
    g = mix(g, paint("efe4c4"), (np.abs(edge - 0.1) < 0.033) * 1.0)
    return mix(g, paint("8a6a45"), step(0.74, 0.82, fbm(14, 14, 93)) * 0.5)


def red_board():
    """Weathered maroon signboard planks with a chipped cream border."""
    u, v = grid()
    g = paint("8e3226", 0.86 + 0.14 * np.sin(v * 60 + fbm(3, 20, 95) * 12) + 0.2 * (fbm(6, 6, 96) - 0.5))
    g = mix(g, paint("551c16"), (np.abs((v * 3) % 1 - 0.5) > 0.48) * 0.8)
    edge = np.minimum(np.minimum(u, 1 - u) * 5, np.minimum(v, 1 - v))
    g = mix(g, paint("e6d3a0"), (np.abs(edge - 0.1) < 0.028) * 0.9)
    return mix(g, paint("a58a68"), step(0.68, 0.76, fbm(14, 10, 97)) * 0.65)


def louvre():
    u, v = grid()
    sl = (v * 11) % 1
    g = paint("3f7356", 0.55 + 0.65 * step(0.1, 0.8, sl) - 0.35 * step(0.86, 0.98, sl))
    frame = (u < 0.13) | (u > 0.87) | (v < 0.07) | (v > 0.93) | (np.abs(v - 0.5) < 0.035)
    g = mix(g, paint("356449", 1.05), frame * 1.0)
    g = mix(g, paint("8a5a38"), step(0.72, 0.8, fbm(13, 13, 83)) * 0.6)
    return g * (0.9 + 0.18 * fbm(8, 8, 84))[..., None]


def swatches(cols, seed=200, amp=0.22):
    """16 flat-ish colours (4 x 4) with a little surface mottling."""
    out = np.zeros((CELL, CELL, 3))
    h = CELL // 4
    m = fbm(24, 24, seed)
    for i, c in enumerate(cols):
        r, k = divmod(i, 4)
        out[r * h : (r + 1) * h, k * h : (k + 1) * h] = paint(c, 1 - amp / 2 + amp * m)[::4, ::4]
    return out


def signwood():
    u, v = grid()
    g = paint("e4cf9c", 0.9 + 0.1 * np.sin(v * 70 + fbm(3, 20, 5) * 14) + 0.14 * (fbm(6, 6, 6) - 0.5))
    g = mix(g, paint("b89a68"), (np.abs((v * 3) % 1 - 0.5) > 0.485) * 0.7)
    return mix(g, paint("9a7a52"), step(0.6, 0.85, fbm(7, 7, 7)) * 0.3)


def soil():
    """v = height on the furrow: dark damp trough at 0, dry crumbly crest at 1."""
    u, v = grid()
    g = mix(paint("5c3b24"), paint("8d5f38"), step(0.15, 0.95, v))
    g = g * (0.68 + 0.64 * fbm(36, 10, 11, 2))[..., None]
    g = mix(g, paint("b88a58"), step(0.66, 0.74, fbm(48, 12, 12, 2)) * (0.3 + 0.7 * v))
    return mix(g, paint("4a2f1e"), step(0.64, 0.74, fbm(56, 8, 13, 2)) * 0.6)


def weeds():
    u, v = grid()
    g = paint("8a6c48", 0.75 + 0.5 * fbm(20, 20, 21))
    g = mix(g, paint("6f8a35", 0.75 + 0.6 * fbm(48, 48, 22, 2)), step(0.4, 0.56, fbm(6, 6, 23) + 0.3 * (fbm(32, 32, 24) - 0.5)))
    g = mix(g, paint("a5b552"), step(0.72, 0.8, fbm(48, 48, 25, 2)) * 0.8)
    return g


def bleaf(h, light, seed, veins=13, edge=None):
    """Big leaf: u across (midrib 0.5), v stalk to tip."""
    u, v = grid()
    d = np.abs(u - 0.5) * 2
    base = paint(h, 0.84 + 0.3 * fbm(6, 6, seed))
    base = mix(base, paint(light), step(0.2, 1.0, v) * 0.35)
    side = np.abs(((v - d * 0.25) * veins) % 1 - 0.5)
    base = mix(base, paint(light, 1.1), (1 - step(0.03, 0.13, side)) * 0.35 * (1 - d * 0.5))
    base = mix(base, paint(light, 1.2), (1 - step(0.025, 0.08, d)) * 0.85)
    if edge:
        base = mix(base, paint(edge), step(0.62, 0.86, d + 0.15 * (fbm(10, 10, seed + 3) - 0.5)) * 0.9)
    return base


def puring():
    u, v = grid()
    d = np.abs(u - 0.5) * 2
    g = paint("4c7a2a", 0.85 + 0.3 * fbm(7, 7, 31))
    g = mix(g, paint("e8b62c"), step(0.46, 0.56, fbm(6, 8, 32)))
    g = mix(g, paint("c43d24"), step(0.56, 0.66, fbm(4, 6, 33)))
    g = mix(g, paint("f0cf4a"), (1 - step(0.03, 0.1, d)) * 0.9)
    return g


def stem():
    u, v = grid()
    g = paint("7c9038", 0.78 + 0.4 * fbm(20, 2, 41) + 0.12 * np.sin(u * TAU))
    g = mix(g, paint("8a6a3a"), step(0.55, 0.75, fbm(7, 4, 42)) * 0.85)
    ring = (v * 4 + 0.3 * fbm(8, 2, 43)) % 1
    return mix(g, paint("5a4a2a"), (1 - step(0.02, 0.1, ring)) * 0.7)


def hedge_fill():
    u, v = grid()
    g = paint("3f6428", 0.7 + 0.8 * fbm(20, 20, 51, 2))
    g = mix(g, paint("7da032"), step(0.55, 0.68, fbm(24, 24, 52, 2)))
    return mix(g, paint("b9a836"), step(0.72, 0.78, fbm(18, 18, 53, 2)))


def make_atlas(name, cells):
    assert len(cells) <= 16
    img = np.ones((ATLAS, ATLAS, 4))
    for i, cell in enumerate(cells):
        r, c = divmod(i, 4)
        img[r * CELL : (r + 1) * CELL, c * CELL : (c + 1) * CELL, :3] = np.clip(cell, 46 / 255, 1)
    os.makedirs(TEX, exist_ok=True)
    bim = bpy.data.images.new(name, ATLAS, ATLAS, alpha=False)
    bim.pixels.foreach_set(img.astype(np.float32).ravel())
    bim.filepath_raw = os.path.join(TEX, name + ".png")
    bim.file_format = "PNG"
    bim.save()
    bim.pack()
    mat = bpy.data.materials.new("VS2_" + name)
    mat.use_nodes = True
    mat.use_backface_culling = True  # like Roblox, so previews show missing faces
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.85
    bsdf.inputs["Specular IOR Level"].default_value = 0.2
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bim
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


# Atlas 0 ("bangunan")
(OLDW, WARMW, DARKW, SENG, SENG2, GENTENG, THATCH, BAMBOO, BILIK, BURLAP, PLASTER, BATU, TERPAL,
 LOUVRE, SIGN, PAINT) = range(16)
_P = ["c9372b", "efe8d4", "e8b32c", "2f7049", "2f6ea8", "4a4a52", "b9bfc4", "8fc0d4",
      "3b3a40", "e07a24", "8a5a34", "f7e08a", "6b3a22", "d99a4a", "c65a3a", "5aa8a0"]
(RED, WHITE, YELLOW, GREEN, BLUE, IRON, CHROME, GLASS, RUBBER, ORANGE, BROWN, LAMP, KOPI, FRIED, TERRA, TEAL) = [
    (PAINT, q) for q in range(16)]
# Atlas 1 ("alam")
_F = ["b5542a", "e0922f", "7a3b1e", "2e4a44", "d32c22", "f2b830", "9a6a3c", "d9b684",
      "f2e6c8", "ffd94a", "c9a012", "33302e", "f7f4ec", "d94f8a", "8a6cc4", "e8c02c"]


def atlas_bangunan():
    return [
        boards("836a4e", 101, 6, weather=0.65), boards("b07c48", 100, 6), boards("6e4a30", 102, 4),
        seng("8d918d", "874522", 110, 0.46), seng("6f8a94", "8f4a22", 130, 0.36), genteng(), thatch(), bamboo(),
        anyaman("cfa762", "a97f45", 120), burlap(), plaster(), stones(), terpal("2f68a8", 140), louvre(), signwood(),
        swatches(_P),
    ]


def atlas_alam():
    return [
        soil(), weeds(), bleaf("3c6e24", "7ea032", 1), bleaf("8a6a30", "c8a456", 8, 11), stem(), puring(),
        bleaf("4f8a2a", "8ab83a", 2, 6), bleaf("7a9a2a", "d0c84a", 3, 6), bleaf("4a7a2a", "b6c85a", 4, 3),
        bleaf("2f6a30", "79a050", 5, 9, edge="d8c84a"), bleaf("357230", "a8c870", 6, 7), hedge_fill(),
        swatches(_F, 201, 0.3), green_board(), red_board(),
    ]


# ---------------------------------------------------------------------------------------------
# Mesh builder. A tile is a cell index in atlas 0, A1(cell) in atlas 1, or (cell, swatch).
# ---------------------------------------------------------------------------------------------
class T(tuple):
    """Marker: tile in atlas 1. Holds (cell,) or (cell, swatch)."""


(SOIL, WEEDS, BANANA, DEADLEAF, STEM, PURING, SMALL, SMALL2, GRASS, SANSEV, TALAS, HEDGE) = [T((i,)) for i in range(12)]
GREENSIGN = T((13,))
REDSIGN = T((14,))
(F_RUST, F_ORANGE, F_DARKRED, F_TAIL, F_COMB, F_BEAK, F_HEN, F_BUFF, F_CREAM, F_CHICK, F_BUNCH, F_EYE,
 F_WHITE, F_PINK, F_PURPLE, F_FRUIT) = [T((12, q)) for q in range(16)]
PEBBLE = F_BUFF


def rect(tile):
    atlas, q = 0, None
    if isinstance(tile, T):
        atlas = 1
        q = tile[1] if len(tile) > 1 else None
        tile = tile[0]
    elif isinstance(tile, tuple):
        tile, q = tile
    r, c = divmod(tile, 4)
    u0, v0, s = c * 0.25, r * 0.25, 0.25
    if q is not None:
        s = 0.0625
        u0 += (q % 4) * s
        v0 += (q // 4) * s
    pad = 3 / ATLAS
    return atlas, u0 + pad, v0 + pad, s - 2 * pad, s - 2 * pad


def is_swatch(tile):
    return isinstance(tile, tuple) and len(tile) > 1


def clip(poly, axis, lim, keep_above):
    out = []
    for i, a in enumerate(poly):
        b = poly[(i + 1) % len(poly)]
        ina = (a[axis] >= lim) == keep_above
        inb = (b[axis] >= lim) == keep_above
        if ina:
            out.append(a)
        if ina != inb:
            t = (lim - a[axis]) / (b[axis] - a[axis])
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


class Mesh:
    def __init__(self):
        self.v, self.f, self.uv, self.mat = [], [], [], []

    def raw(self, pts, uvs, tile):
        atlas, u0, v0, du, dv = rect(tile)
        n = len(self.v)
        self.v.extend(Vector(p) for p in pts)
        self.f.append(list(range(n, n + len(pts))))
        self.uv.append([(u0 + min(1, max(0, a)) * du, v0 + min(1, max(0, b)) * dv) for a, b in uvs])
        self.mat.append(atlas)

    def append(self, other, fn):
        off = len(self.v)
        self.v += [fn(p) for p in other.v]
        self.f += [[i + off for i in f] for f in other.f]
        self.uv += other.uv
        self.mat += other.mat

    def poly(self, pts, tile, cell=8.0, fit=False):
        """Convex planar polygon (ccw from its front), tiled at `cell` studs per atlas cell."""
        pts = [Vector(p) for p in pts]
        n = Vector((0, 0, 0))
        for i in range(1, len(pts) - 1):
            n += (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
        if n.length < 1e-7:
            return
        n.normalize()
        a = UP.cross(n)
        a = V(1, 0, 0) if a.length < 1e-4 else a.normalized()
        b = n.cross(a)
        flat = [(p.dot(a), p.dot(b)) for p in pts]
        lo_u, lo_v = min(f[0] for f in flat), min(f[1] for f in flat)
        hi_u, hi_v = max(f[0] for f in flat) - lo_u, max(f[1] for f in flat) - lo_v
        su, sv = cell if isinstance(cell, tuple) else (cell, cell)
        if fit or is_swatch(tile):
            su, sv = max(hi_u, 1e-6), max(hi_v, 1e-6)
        if hi_u <= su + 1e-6 and hi_v <= sv + 1e-6:
            self.raw(pts, [((u - lo_u) / su, (v - lo_v) / sv) for u, v in flat], tile)
            return
        local = [(u - lo_u, v - lo_v) for u, v in flat]
        depth = pts[0].dot(n)
        for i in range(math.ceil(hi_u / su - 1e-4)):
            col = clip(clip(local, 0, i * su, True), 0, (i + 1) * su, False)
            for j in range(math.ceil(hi_v / sv - 1e-4)):
                piece = clip(clip(col, 1, j * sv, True), 1, (j + 1) * sv, False) if col else []
                clean = []
                for p in piece:
                    if not clean or math.dist(p, clean[-1]) > 1e-4:
                        clean.append(p)
                if len(clean) > 2 and math.dist(clean[0], clean[-1]) <= 1e-4:
                    clean.pop()
                if len(clean) < 3:
                    continue
                self.raw([a * (u + lo_u) + b * (v + lo_v) + n * depth for u, v in clean],
                         [((u - i * su) / su, (v - j * sv) / sv) for u, v in clean], tile)

    def out(self, pts, tile, hint, uvs=None, cell=8.0):
        """Face wound so that its normal agrees with `hint`."""
        pts = [Vector(p) for p in pts]
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if len(pts) > 3:
            n += (pts[2] - pts[0]).cross(pts[3] - pts[0])
        if n.dot(Vector(hint)) < 0:
            pts = pts[::-1]
            uvs = uvs[::-1] if uvs else None
        if uvs:
            self.raw(pts, uvs, tile)
        else:
            self.poly(pts, tile, cell)

    def hexa(self, c, tile, cell=8.0, skip="", fit=""):
        """8 corners: bottom 0-3 ccw from above starting front-left, top 4-7."""
        c = [Vector(p) for p in c]
        sides = {"d": (0, 3, 2, 1), "u": (4, 5, 6, 7), "f": (0, 1, 5, 4), "r": (1, 2, 6, 5),
                 "b": (2, 3, 7, 6), "l": (3, 0, 4, 7)}
        for k, ids in sides.items():
            if k not in skip:
                self.poly([c[i] for i in ids], tile, cell, fit=k in fit)

    def box(self, x0, x1, y0, y1, z0, z1, tile, cell=8.0, skip="", fit="", top=1.0):
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        pts = []
        for z, k in ((z0, 1.0), (z1, top)):
            for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
                pts.append(V(cx + (x - cx) * k, cy + (y - cy) * k, z))
        self.hexa(pts, tile, cell, skip, fit)

    def rbox(self, centre, size, tile, angle=0.0, **kw):
        """Box rotated about Z."""
        c = Vector(centre)
        hx, hy, hz = (s / 2 for s in size)
        ca, sa = math.cos(angle), math.sin(angle)
        pts = [c + V(x * ca - y * sa, x * sa + y * ca, z) for z in (-hz, hz)
               for x, y in ((-hx, -hy), (hx, -hy), (hx, hy), (-hx, hy))]
        self.hexa(pts, tile, **kw)

    def beam(self, p0, p1, w, tile, h=None, cell=8.0, skip=""):
        p0, p1 = Vector(p0), Vector(p1)
        d = (p1 - p0).normalized()
        s = d.cross(UP)
        s = V(1, 0, 0) if s.length < 1e-4 else s.normalized()
        t = s.cross(d)
        s *= w / 2
        t *= (h or w) / 2
        self.hexa([p0 - s - t, p0 + s - t, p1 + s - t, p1 - s - t,
                   p0 - s + t, p0 + s + t, p1 + s + t, p1 - s + t], tile, cell, skip)

    def tube(self, path, radii, tile, sides=6, vlen=5.0, cap=True, urep=1):
        path = [Vector(p) for p in path]
        if not isinstance(radii, (list, tuple)):
            radii = [radii] * len(path)
        rings, side = [], None
        for i, p in enumerate(path):
            d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            if side is None:
                side = d.orthogonal().normalized()
            side = (side - d * side.dot(d)).normalized()
            other = d.cross(side)
            rings.append([p + (side * math.cos(TAU * s / sides) + other * math.sin(TAU * s / sides)) * radii[i]
                          for s in range(sides)])
        sw = is_swatch(tile)
        acc = 0.0
        for i in range(len(path) - 1):
            frac = min(1.0, (path[i + 1] - path[i]).length / vlen)
            if acc + frac > 1.0001:
                acc = 0.0
            a, b = acc, acc + frac
            acc = b
            for s in range(sides):
                t = (s + 1) % sides
                u0 = (s * urep / sides) % 1
                u1 = u0 + urep / sides
                uvs = [(0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8)] if sw else [(u0, a), (u1, a), (u1, b), (u0, b)]
                self.raw([rings[i][s], rings[i][t], rings[i + 1][t], rings[i + 1][s]], uvs, tile)
        if cap:
            for ring, rev in ((rings[0], True), (rings[-1], False)):
                uvs = [(0.5 + 0.4 * math.cos(TAU * k / sides), 0.5 + 0.4 * math.sin(TAU * k / sides)) for k in range(sides)]
                self.raw(list(reversed(ring)) if rev else ring, uvs, tile)

    def lathe(self, centre, profile, tile, sides=10, cap=True, wobble=0.0, rng=None, urep=1):
        """Surface of revolution: profile = [(z, r), ...] bottom to top."""
        c = Vector(centre)
        rings = []
        for z, r in profile:
            rings.append([c + V(math.cos(TAU * i / sides), math.sin(TAU * i / sides), 0) *
                          (r * (1 + (rng.uniform(-wobble, wobble) if rng else 0))) + V(0, 0, z) for i in range(sides)])
        z0, z1 = profile[0][0], profile[-1][0]
        sw = is_swatch(tile)
        for j in range(len(rings) - 1):
            va = (profile[j][0] - z0) / max(z1 - z0, 1e-6)
            vb = (profile[j + 1][0] - z0) / max(z1 - z0, 1e-6)
            for i in range(sides):
                k = (i + 1) % sides
                u0 = (i * urep / sides) % 1
                u1 = u0 + urep / sides
                uvs = [(0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8)] if sw else [(u0, va), (u1, va), (u1, vb), (u0, vb)]
                self.raw([rings[j][i], rings[j][k], rings[j + 1][k], rings[j + 1][i]], uvs, tile)
        if cap:
            uvs = [(0.5 + 0.4 * math.cos(TAU * k / sides), 0.5 + 0.4 * math.sin(TAU * k / sides)) for k in range(sides)]
            if profile[-1][1] > 1e-3:
                self.raw(rings[-1], uvs, tile)
            if profile[0][0] > 0.05 and profile[0][1] > 1e-3:
                self.raw(rings[0][::-1], uvs, tile)

    def blob(self, centre, radius, tile, squash=(1, 1, 1), jitter=0.0, rng=None, sub=0):
        t = (1 + 5**0.5) / 2
        vs = [V(*p).normalized() for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t),
                                           (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
        fs = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2),
              (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11),
              (6, 2, 10), (8, 6, 7), (9, 8, 1)]
        for _ in range(sub):
            new, mid = [], {}

            def m(a, b):
                k = (min(a, b), max(a, b))
                if k not in mid:
                    mid[k] = len(vs)
                    vs.append(((vs[a] + vs[b]) / 2).normalized())
                return mid[k]

            for a, b, c in fs:
                ab, bc, ca = m(a, b), m(b, c), m(c, a)
                new += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
            fs = new
        r = [1 + (rng.uniform(-jitter, jitter) if rng else 0) for _ in vs]
        pts = [Vector(centre) + V(p.x * squash[0], p.y * squash[1], p.z * squash[2]) * radius * k for p, k in zip(vs, r)]
        for f in fs:
            self.raw([pts[i] for i in f], [(0.5 + 0.43 * vs[i].x + 0.04 * vs[i].y, 0.5 + 0.48 * vs[i].z) for i in f], tile)

    def torus(self, centre, R, r, tile, axis="z", n=14, m=4, tilt=0.0):
        c = Vector(centre)

        def turn(v):
            x, y, z = v
            if axis == "x":  # wheel standing in the YZ plane
                x, y, z = z, x, y
            elif axis == "y":
                x, y, z = x, z, y
            if tilt:
                y, z = y * math.cos(tilt) - z * math.sin(tilt), y * math.sin(tilt) + z * math.cos(tilt)
            return V(x, y, z)

        def p(i, j):
            a, b = TAU * i / n, TAU * j / m
            rr = R + r * math.cos(b)
            return c + turn((rr * math.cos(a), rr * math.sin(a), r * math.sin(b)))

        for i in range(n):
            a = TAU * (i + 0.5) / n
            core = c + turn((R * math.cos(a), R * math.sin(a), 0))
            for j in range(m):
                q = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]
                mid = sum(q, V(0, 0, 0)) / 4
                self.out(q, tile, mid - core, uvs=[(0.1, 0.1), (0.9, 0.1), (0.9, 0.9), (0.1, 0.9)])

    def leaf(self, base, direction, normal, length, width, tile, fold=0.14, droop=0.12):
        """Pointed leaf, 2 triangles a side, visible from both sides (4 tris)."""
        d = Vector(direction).normalized()
        n = Vector(normal)
        n = n - d * n.dot(d)
        n = d.orthogonal().normalized() if n.length < 1e-4 else n.normalized()
        s = d.cross(n)
        base = Vector(base)
        mid = base + d * length * 0.45
        tip = base + d * length - n * length * droop
        left = mid + s * width / 2 + n * width * fold
        right = mid - s * width / 2 + n * width * fold
        for tri, uv in (((base, left, tip), ((0.5, 0), (1, 0.5), (0.5, 1))),
                        ((base, tip, right), ((0.5, 0), (0.5, 1), (0, 0.5)))):
            a, b, c = tri
            if (b - a).cross(c - a).dot(n) < 0:
                tri, uv = (a, c, b), (uv[0], uv[2], uv[1])
            self.raw(tri, uv, tile)
            self.raw([p - n * 0.02 for p in (tri[0], tri[2], tri[1])], (uv[0], uv[2], uv[1]), tile)

    def tri2(self, a, b, c, tile, uv=((0, 0), (1, 0), (0.5, 1))):
        a, b, c = Vector(a), Vector(b), Vector(c)
        n = (b - a).cross(c - a)
        n = n.normalized() * 0.01 if n.length > 1e-9 else V(0, 0, 0)
        self.raw([a, b, c], uv, tile)
        self.raw([a - n, c - n, b - n], (uv[0], uv[2], uv[1]), tile)

    def tris(self):
        return sum(len(f) - 2 for f in self.f)


def rvec(rng):
    while True:
        p = V(rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))
        if 0.1 < p.length <= 1:
            return p.normalized()


def fit_box(meshes, width=None, height=None):
    pts = [p for m in meshes for p in m.v]
    lo = min(p.x for p in pts)
    hi = max(p.x for p in pts)
    top = max(p.z for p in pts)
    for m in meshes:
        for p in m.v:
            if width:
                p.x = (p.x - (lo + hi) / 2) * width / (hi - lo)
            if height:
                p.z *= height / top


COLLIDERS = {}
SIGNS = {}


def collide(item, x0, x1, y0, y1, z0, z1, name="box"):
    """Blender extents in, stored as x right / y up / z toward the front."""
    COLLIDERS.setdefault(item, []).append({
        "name": name,
        "centre": [round((x0 + x1) / 2, 2), round((z0 + z1) / 2, 2), round(-(y0 + y1) / 2, 2)],
        "size": [round(x1 - x0, 2), round(z1 - z0, 2), round(y1 - y0, 2)],
    })


def sign(item, x, y, z, w, h, facing="+Z"):
    SIGNS.setdefault(item, []).append({"centre": [round(x, 2), round(z, 2), round(-y, 2)], "size": [w, h], "facing": facing})


# ---------------------------------------------------------------------------------------------
# Shared small props
# ---------------------------------------------------------------------------------------------
def sack(m, x, y, z, s=1.0, rng=None, open_top=False):
    rng = rng or random.Random(int(x * 7 + y * 13 + z * 3) & 0xFFFF)
    prof = [(0, 0.85), (0.25, 1.05), (1.0, 1.12), (1.65, 0.88), (1.95, 0.42)]
    if not open_top:
        prof += [(2.15, 0.22), (2.45, 0.42)]
    m.lathe((x, y, z), [(a * s, b * s) for a, b in prof], BURLAP, 7, wobble=0.07, rng=rng)
    if open_top:
        m.lathe((x, y, z + 1.85 * s), [(0, 0.6 * s), (0.35 * s, 0.25 * s), (0.45 * s, 0.02)], F_CREAM, 8)


def crate(m, x, y, z, w=2.6, d=2.0, h=1.6, fill=None, angle=0.0):
    ca, sa = math.cos(angle), math.sin(angle)

    def at(dx, dy, dz):
        return (x + dx * ca - dy * sa, y + dx * sa + dy * ca, z + dz)

    m.rbox(at(0, 0, h / 2), (w - 0.2, d - 0.2, h - 0.15), WARMW, angle, cell=4.0, skip="d" if z < 0.6 else "")
    for dx in (-w / 2 + 0.12, w / 2 - 0.12):
        for dy in (-d / 2 + 0.12, d / 2 - 0.12):
            m.rbox(at(dx, dy, h / 2), (0.24, 0.24, h), DARKW, angle, skip="du")
    for dz in (0.14, h - 0.14):
        for dy in (-d / 2 + 0.08, d / 2 - 0.08):
            m.rbox(at(0, dy, dz), (w - 0.4, 0.14, 0.24), OLDW, angle, skip="lrd" if dz < h / 2 else "lr")
    if fill:
        rng = random.Random(int(x * 31 + y * 17) & 0xFFFF)
        for dx, dy in ((-0.25, -0.2), (0.22, -0.12), (-0.08, 0.2), (0.28, 0.22)):
            m.blob(at(dx * w, dy * d, h - 0.02), 0.45, fill, (1, 1, 0.85), 0.1, rng)


def jerrycan(m, x, y, z, tile):
    m.box(x - 0.55, x + 0.55, y - 0.35, y + 0.35, z, z + 1.45, tile, skip="d" if z < 0.6 else "")
    m.box(x - 0.55, x + 0.55, y - 0.35, y + 0.35, z + 1.45, z + 1.65, tile, top=0.75, skip="d")
    m.beam((x - 0.4, y, z + 1.85), (x + 0.15, y, z + 1.85), 0.18, tile)
    m.box(x + 0.22, x + 0.45, y - 0.12, y + 0.12, z + 1.6, z + 1.95, IRON, skip="d")


def glass_kopi(m, x, y, z, s=1.0):
    m.lathe((x, y, z), [(0, 0.2 * s), (0.4 * s, 0.25 * s)], KOPI, 7)
    m.lathe((x, y, z + 0.4 * s), [(0, 0.25 * s), (0.09 * s, 0.265 * s)], WHITE, 7, cap=False)


# ---------------------------------------------------------------------------------------------
# 1. markas_jago
# ---------------------------------------------------------------------------------------------
def markas():
    m, d = Mesh(), Mesh()
    rng = random.Random(7)
    item = "markas_jago"
    XL, XR, YF, YB = -16.0, 16.0, -9.6, 14.4
    ridge_y, ridge_z, fz, bz = 3.0, 20.6, 13.3, 12.8

    def roof_z(x, y):
        if y < ridge_y:
            t = (y - (YF - 1.6)) / (ridge_y - (YF - 1.6))
            base = fz + (ridge_z - fz) * t
        else:
            t = (YB + 0.6 - y) / (YB + 0.6 - ridge_y)
            base = bz + (ridge_z - bz) * t
        sag = 0.9 * math.sin(math.pi * min(1, max(0, t)) * 0.85) * (0.35 + 0.65 * math.cos(x / 17 * math.pi / 2) ** 2)
        return base - sag * (0.4 + 0.6 * math.cos((x + 3) * 0.19) ** 2)

    # floor: low plank deck (0.45 high) with a dirt apron
    m.box(XL, XR, YF - 0.4, YB, 0, 0.45, OLDW, 6.0, skip="d")
    m.box(-11, 11, -13.4, YF - 0.4, 0, 0.2, SOIL, 5.0, skip="d", top=0.93)
    collide(item, XL, XR, YF - 0.4, YB, 0, 0.45, "floor")

    # walls: plank dado, patched seng above, open front between x = -10.5 .. 10.5
    def wall_x(y, x0, x1, ztop, tile, thick=0.5, z0=0.45):
        m.box(x0, x1, y - thick / 2, y + thick / 2, z0, ztop, tile, 7.0, skip="d")

    def wall_y(x, y0, y1, ztop, tile, thick=0.5, z0=0.45):
        m.box(x - thick / 2, x + thick / 2, y0, y1, z0, ztop, tile, 7.0, skip="d")

    wall_x(14.0, XL, XR, 7.0, OLDW)
    wall_x(14.0, XL, -5, 13.4, SENG2, z0=7.0)
    wall_x(14.0, -5, 4, 13.4, SENG, z0=7.0)
    wall_x(14.0, 4, XR, 13.4, OLDW, z0=7.0)
    for sx in (-1, 1):
        x = sx * 15.6
        wall_y(x, YF, YB - 0.4, 6.2, OLDW)
        y = YF
        for k, (w, tile) in enumerate(((6.5, SENG), (5.0, OLDW), (7.0, SENG2), (5.5, SENG))):
            top = min(roof_z(x, y + 0.3), roof_z(x, y + w - 0.3)) + 0.2
            top = min(top, 13.6)
            wall_y(x + sx * 0.06 * (k % 2), y, y + w, top, tile, 0.46, 6.2)
            y += w
        # gable triangle
        pts = [V(x, YF, 13.0), V(x, YB - 0.4, 12.6), V(x, ridge_y, roof_z(x, ridge_y) - 0.15)]
        m.out(pts, OLDW, (sx, 0, 0), cell=7.0)
        m.out([p - V(sx * 0.3, 0, 0) for p in pts], OLDW, (-sx, 0, 0), cell=7.0)
        collide(item, x - 0.4, x + 0.4, YF, YB, 0, 13.0, "side_wall")
    collide(item, XL, XR, 13.6, 14.4, 0, 13.0, "back_wall")
    # front wall pieces beside the opening
    for sx, tile_up in ((-1, SENG), (1, SENG2)):
        x0, x1 = sorted((sx * 10.5, sx * 15.4))
        wall_x(YF + 0.1, x0, x1, 5.4, OLDW)
        wall_x(YF, x0, x1, 13.3, tile_up, z0=5.4)
        m.box(x0, x1, YF - 0.45, YF - 0.2, 5.15, 5.65, DARKW, skip="b")
        collide(item, x0, x1, YF - 0.25, YF + 0.35, 0, 13.3, "front_wall")
    # patches, each a little proud
    for x, z, w, h, tile in ((-13.4, 11.2, 3.2, 2.4, SENG2), (12.6, 3.0, 2.8, 3.0, SENG), (13.4, 9.6, 2.6, 3.4, SENG)):
        m.box(x - w / 2, x + w / 2, YF - 0.34, YF - 0.22, z - h / 2, z + h / 2, tile, 5.0, skip="b")
    # barred window on the left front wall
    m.box(-14.9, -11.5, YF - 0.5, YF - 0.22, 6.3, 9.3, DARKW, skip="b")
    m.box(-14.6, -11.8, YF - 0.56, YF - 0.5, 6.6, 9.0, GLASS, skip="b", fit="f")
    for x in (-13.9, -13.2, -12.5):
        m.box(x - 0.08, x + 0.08, YF - 0.68, YF - 0.56, 6.5, 9.1, IRON, skip="b")
    # posts and lintel
    for x in (-15.6, -10.5, 10.5, 15.6):
        m.box(x - 0.45, x + 0.45, YF - 0.5, YF + 0.4, 0, 13.4, DARKW, (3.0, 9.0), skip="d")
    m.box(-16.2, 16.2, YF - 0.45, YF + 0.45, 10.6, 11.2, DARKW, 6.0)
    m.box(-16.2, 16.2, YF - 0.3, YF + 0.3, 13.0, 13.6, DARKW, 6.0)
    for x in (-10.0, 10.0):  # knee braces
        s = -1 if x < 0 else 1
        m.beam((x, YF, 8.4), (x - s * 2.0, YF, 10.7), 0.4, DARKW)
    for x in (-5.2, 5.2):
        m.box(x - 0.2, x + 0.2, YF - 0.25, YF + 0.25, 11.2, 13.0, DARKW, skip="du")
    # blank sign board over the front, slightly crooked
    a = 0.012

    def quad(y, hw, hh):
        return [V(x, y, 12.45 + z + x * a) for x, z in ((-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh))]

    f, b = quad(YF - 1.05, 7.6, 1.55), quad(YF - 0.6, 7.6, 1.55)
    m.hexa([f[0], f[1], b[1], b[0], f[3], f[2], b[2], b[3]], DARKW, 6.0)
    m.poly(quad(YF - 1.09, 7.2, 1.25), REDSIGN, fit=True)
    sign(item, 0, YF - 1.12, 12.45, 13.6, 2.2)

    # corrugated seng roof: columns alternate in height, rows follow the sag; genteng front right corner
    step_x = 1.0
    xs = [XL - 1.0 + step_x * i for i in range(int((XR - XL + 2.0) / step_x) + 1)]
    ys = [YF - 1.6, -6.4, -1.6, ridge_y, 8.8, YB + 0.6]
    for i in range(len(xs) - 1):
        xa, xb = xs[i], xs[i + 1]
        ha, hb = 0.28 * (i % 2), 0.28 * ((i + 1) % 2)
        for j in range(len(ys) - 1):
            ya, yb = ys[j], ys[j + 1]
            if xa >= 6.0 and yb <= ridge_y:
                continue
            tile = SENG2 if (xb <= -6 and ya >= -6.4 and yb <= ridge_y) or (-2 <= xa < 7 and ya >= ridge_y) else SENG
            u0 = (i % 8) / 8
            q = [V(xa, ya, roof_z(xa, ya) + ha), V(xb, ya, roof_z(xb, ya) + hb),
                 V(xb, yb, roof_z(xb, yb) + hb), V(xa, yb, roof_z(xa, yb) + ha)]
            uvs = [(u0, 0), (u0 + 0.125, 0), (u0 + 0.125, 1), (u0, 1)]
            m.out(q, tile, UP, uvs=uvs)
            if i % 4 == 0:  # flat underside, four columns at a time
                xc = xs[min(i + 4, len(xs) - 1)]
                under = [V(x, y, roof_z(x, y) - 0.14) for x, y in ((xa, ya), (xc, ya), (xc, yb), (xa, yb))]
                m.out(under, OLDW, -UP, uvs=uvs)
    # ridge cap and rafters
    for i in range(0, len(xs) - 1, 6):
        x0, x1 = xs[i], xs[min(i + 6, len(xs) - 1)]
        m.beam((x0, ridge_y, roof_z(x0, ridge_y) + 0.3), (x1, ridge_y, roof_z(x1, ridge_y) + 0.3), 1.0, SENG2, 0.35)
    for x in (-10.5, 0.0, 10.5):
        for ya, yb in ((YF - 1.4, -3.0), (-3.0, ridge_y), (ridge_y, YB + 0.2)):
            m.beam((x, ya, roof_z(x, ya) - 0.45), (x, yb, roof_z(x, yb) - 0.45), 0.35, DARKW)
    # genteng corner: one tiled patch lying over the seng, thick edges in terracotta
    gx = [6.0, 9.7, 13.3, XR + 1.2]
    gy = [YF - 1.9, -6.4, -1.6, ridge_y + 0.1]

    def gp(i, j, dz=0.0):
        return V(gx[i], gy[j], roof_z(gx[i], gy[j]) + 0.55 + dz)

    for i in range(3):
        for j in range(3):
            m.out([gp(i, j), gp(i + 1, j), gp(i + 1, j + 1), gp(i, j + 1)], GENTENG, UP, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
        m.out([gp(i, 0, -0.45), gp(i + 1, 0, -0.45), gp(i + 1, 0), gp(i, 0)], TERRA, (0, -1, 0))
    for j in range(3):
        m.out([gp(0, j, -0.45), gp(0, j + 1, -0.45), gp(0, j + 1), gp(0, j)], TERRA, (-1, 0, 0))
        m.out([gp(0, j, -0.45), gp(3, j, -0.45), gp(3, j + 1, -0.45), gp(0, j + 1, -0.45)], DARKW, -UP)
    m.beam((6.0, ridge_y, roof_z(6, ridge_y) + 0.8), (XR + 1.2, ridge_y, roof_z(XR + 1.2, ridge_y) + 0.8), 0.9, TERRA, 0.5)
    # tyres and stones holding the seng down
    for x, y, r in ((-11.5, -5.0, 1.25), (-3.0, -3.0, 1.15), (-8.0, 7.5, 1.2)):
        slope = math.atan2(roof_z(x, y + 1) - roof_z(x, y - 1), 2)
        m.torus((x, y, roof_z(x, y) + 0.75), r, 0.42, RUBBER, "z", 10, 4, tilt=slope)
    for x, y in ((-14, 0.5), (-6.5, -7.2), (1.5, -6.0), (3.5, 6.0), (11, 8.5), (-1, 1.0)):
        m.blob((x, y, roof_z(x, y) + 0.55), rng.uniform(0.55, 0.85), BATU, (1.2, 1, 0.65), 0.25, rng)
    # satellite dish on the genteng corner
    base = V(11.5, 1.0, roof_z(11.5, 1.0) + 0.3)
    hub = base + V(0, -0.3, 2.2)
    m.beam(base, hub, 0.25, IRON)
    face = V(-0.35, -0.75, 0.55).normalized()
    s1 = face.orthogonal().normalized()
    s2 = face.cross(s1)
    rim = [hub + face * 0.55 + (s1 * math.cos(TAU * i / 10) + s2 * math.sin(TAU * i / 10)) * 2.0 for i in range(10)]
    for i in range(10):
        j = (i + 1) % 10
        m.out([hub, rim[i], rim[j]], WHITE, face, uvs=[(0.5, 0), (0, 1), (1, 1)])
        m.out([hub, rim[i], rim[j]], CHROME, -face, uvs=[(0.5, 0), (0, 1), (1, 1)])
    m.beam(rim[7], hub + face * 2.1, 0.1, IRON)
    m.blob(hub + face * 2.1, 0.28, IRON)

    # torn blue tarpaulin awning on the left, with ragged lower edge
    xs_t = [-17.0 + 1.15 * i for i in range(8)]
    for i in range(7):
        xa, xb = xs_t[i], xs_t[i + 1]
        za = 8.55 + 0.35 * math.sin(i * 1.7)
        zb = 8.55 + 0.35 * math.sin((i + 1) * 1.7)
        q = [V(xa, -14.2, za), V(xb, -14.2, zb), V(xb, YF - 0.4, 10.9), V(xa, YF - 0.4, 10.9)]
        uvs = [(i / 7, 0), ((i + 1) / 7, 0), ((i + 1) / 7, 1), (i / 7, 1)]
        d.out(q, TERPAL, UP, uvs=uvs)
        d.out([p - V(0, 0, 0.05) for p in q], TERPAL, -UP, uvs=uvs)
        drop = (1.5, 0.5, 1.1, 0.25, 1.7, 0.8, 0.4)[i]
        d.tri2(V(xa, -14.2, za), V(xa + 0.3 + 0.4 * (i % 2), -14.35, za - drop), V(xb, -14.2, zb), TERPAL)
    for x in (-16.8, -9.2):
        d.tube([(x, -14.0, 0), (x, -14.1, 8.7)], 0.2, BAMBOO, 6, vlen=4)
    # counter on the right, NPC stands behind it (built 4.0 high, then dropped to 3.6 so the NPC reads)
    counter_from = len(d.v)
    for x0, x1, tile in ((1.0, 4.0, WARMW), (4.0, 7.0, OLDW), (7.0, 10.2, WARMW)):
        d.box(x0, x1, -8.6, -6.8, 0.45, 3.6, tile, 4.0, skip="d")
    d.box(0.7, 10.5, -9.0, -6.5, 3.6, 4.0, DARKW, 5.0)
    d.box(1.0, 10.2, -8.75, -8.6, 1.0, 1.35, DARKW, 5.0, skip="b")
    collide(item, 0.7, 10.5, -9.0, -6.5, 0.45, 3.6, "counter")
    # on the counter: beam scale with two pans, money tin, ledger
    d.box(2.2, 3.8, -8.3, -7.1, 4.0, 4.45, GREEN, skip="d")
    d.beam((3.0, -7.7, 4.4), (3.0, -7.7, 5.9), 0.3, IRON)
    d.beam((1.4, -7.7, 5.8), (4.6, -7.7, 5.95), 0.18, YELLOW)
    for x, z in ((1.6, 4.85), (4.4, 5.0)):
        d.lathe((x, -7.7, z), [(0, 0.45), (0.2, 0.8)], CHROME, 10)
        d.beam((x, -7.7, z + 0.2), (x, -7.7, 5.85), 0.07, IRON)
    d.box(7.8, 9.2, -8.4, -7.3, 4.0, 4.7, RED, skip="d")
    d.box(5.6, 6.8, -8.3, -7.4, 4.0, 4.15, WHITE, skip="d")
    for p in d.v[counter_from:]:
        if p.z > 1.5:
            p.z -= 0.4
    # platform scale (timbangan duduk) with a sack on it
    d.box(-6.8, -3.8, -7.4, -4.8, 0.45, 1.15, IRON, skip="d")
    d.box(-6.6, -4.0, -7.2, -5.0, 1.15, 1.35, CHROME, skip="d")
    sack(d, -5.3, -6.1, 1.35, 1.0, rng)
    d.beam((-3.6, -4.9, 0.45), (-3.6, -4.9, 4.4), 0.35, GREEN)
    d.lathe((-3.6, -4.9, 4.4), [(0, 0.7), (0.35, 0.7)], WHITE, 10)
    # sack stack left, open sacks of rice in the doorway
    for x, y, z, s in ((-13.4, -4.0, 0.45, 1.35), (-10.8, -3.4, 0.45, 1.3), (-13.0, -0.8, 0.45, 1.4),
                       (-12.2, -3.6, 3.2, 1.15), (-10.4, -0.2, 0.45, 1.25)):
        sack(d, x, y, z, s, rng)
    sack(d, -9.2, -7.6, 0.45, 1.15, rng, open_top=True)
    sack(d, -13.0, -7.6, 0.45, 1.25, rng, open_top=True)
    collide(item, -15.2, -8.0, -9.0, 1.0, 0.45, 5.5, "sacks")
    # crates against the back, shelves with goods
    for x, z, f in ((-13.2, 0.45, None), (-10.2, 0.45, None), (-12.6, 2.05, F_FRUIT)):
        crate(d, x, 11.6, z, 2.8, 2.6, 1.6, f, angle=rng.uniform(-0.06, 0.06))
    for z in (3.2, 6.0, 8.8):
        d.box(-7.0, 7.0, 12.4, 13.75, z, z + 0.3, WARMW, 5.0, skip="b")
        x = -6.4
        while x < 6.0:
            k = rng.randrange(5)
            if k == 0:
                jerrycan(d, x + 0.55, 13.0, z + 0.3, (RED, IRON, GREEN)[rng.randrange(3)])
                x += 1.7
            elif k == 1:
                d.box(x, x + 1.8, 12.6, 13.6, z + 0.3, z + 1.5, (WARMW, OLDW)[rng.randrange(2)], 3.0, skip="db")
                x += 2.2
            elif k == 2:
                sack(d, x + 0.7, 13.0, z + 0.3, 0.65, rng)
                x += 1.7
            else:
                d.lathe((x + 0.4, 13.0, z + 0.3), [(0, 0.38), (1.0, 0.4), (1.25, 0.15), (1.5, 0.15)], (GREEN, KOPI, GREEN)[rng.randrange(3)], 7)
                x += 1.0
    for x in (-7.0, 7.0):
        d.box(x - 0.2, x + 0.2, 12.4, 13.75, 0.45, 9.1, DARKW, skip="db")
    # right side: crate tower, jerry cans, drum
    for x, y, z, f in ((13.4, 9.0, 0.45, None), (13.4, 6.0, 0.45, None), (13.5, 8.6, 2.05, None), (13.2, 6.2, 2.05, F_BUNCH), (13.5, 8.8, 3.65, RED)):
        crate(d, x, y, z, 2.8, 2.6, 1.6, f, angle=math.pi / 2 + rng.uniform(-0.1, 0.1))
    for x, y, t in ((12.0, -4.6, BLUE), (13.3, -4.2, RED), (14.4, -5.2, YELLOW), (12.6, -2.8, BLUE)):
        jerrycan(d, x, y, 0.45, t)
    d.lathe((13.2, 1.0, 0.45), [(0, 1.3), (0.3, 1.4), (1.6, 1.45), (1.75, 1.55), (1.9, 1.45), (3.4, 1.3)], BLUE, 10)
    # something bulky hidden under a roped tarp at the back right
    heap = [V(8.4, 8.8, 0.45), V(12.0, 8.8, 0.45), V(12.0, 12.8, 0.45), V(8.4, 12.8, 0.45)]
    crown = [V(9.2, 9.6, 3.9), V(11.0, 9.9, 3.3), V(11.3, 12.0, 4.6), V(9.0, 12.1, 4.2)]
    for i in range(4):
        j = (i + 1) % 4
        d.out([heap[i], heap[j], crown[j], crown[i]], TERPAL, (heap[i] + heap[j]) / 2 - V(10.2, 10.8, 0), uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    d.out(crown, TERPAL, UP, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    d.beam((8.6, 9.0, 1.8), (11.8, 9.0, 1.8), 0.16, WARMW)
    # table with glasses and cards at the back right
    d.box(4.0, 8.4, 5.0, 8.4, 3.0, 3.35, WARMW, 4.0)
    for x in (4.3, 8.1):
        for y in (5.3, 8.1):
            d.box(x - 0.18, x + 0.18, y - 0.18, y + 0.18, 0.45, 3.0, DARKW, skip="du")
    for x, y in ((5.0, 6.0), (7.2, 6.4)):
        glass_kopi(d, x, y, 3.35, 1.3)
    d.box(5.7, 6.5, 6.0, 6.5, 3.35, 3.42, WHITE, skip="d")
    # hanging lamp in the middle of the opening
    d.beam((-1.6, -6.0, roof_z(-1.6, -6.0) - 0.3), (-1.6, -6.0, 9.3), 0.1, IRON)
    d.lathe((-1.6, -6.0, 8.4), [(0, 1.2), (0.25, 1.05), (0.85, 0.3), (1.0, 0.15)], GREEN, 10, cap=False)
    d.lathe((-1.6, -6.0, 8.39), [(0, 1.15), (0.02, 0.0)], LAMP, 10, cap=False)
    d.blob((-1.6, -6.0, 8.1), 0.5, LAMP)
    # hung goods under the front lintel: banana bunches
    for x in (-8.6, 8.8):
        d.beam((x, YF + 0.1, 10.6), (x, YF + 0.1, 8.8), 0.1, IRON)
        for k in range(8):
            a = k * 2.4
            zz = 9.0 - 0.34 * k
            d.tube([(x + 0.2 * math.cos(a), YF + 0.1 + 0.2 * math.sin(a), zz),
                    (x + 0.75 * math.cos(a), YF + 0.1 + 0.75 * math.sin(a), zz - 0.15),
                    (x + 0.95 * math.cos(a), YF + 0.1 + 0.95 * math.sin(a), zz + 0.45)], [0.24, 0.3, 0.1], F_BUNCH, 4, cap=False)
    # outside: a drum and a crate beside the right front wall
    d.lathe((13.4, -11.6, 0), [(0, 1.25), (1.2, 1.35), (1.35, 1.45), (1.5, 1.35), (3.0, 1.25)], RED, 10)
    crate(d, 10.9, -11.2, 0.0, 2.4, 2.0, 1.5, angle=0.25)
    collide(item, 9.6, 14.8, -13.0, -10.0, 0, 3.0, "props_outside")
    return [(item, m), (item + "_isi", d)]


# ---------------------------------------------------------------------------------------------
# 2. saung
# ---------------------------------------------------------------------------------------------
def saung():
    m = Mesh()
    item = "saung"
    hx, hy, fz = 4.8, 3.8, 1.8
    for x in (-hx, hx):
        for y in (-hy, hy):
            m.blob((x, y, 0.15), 0.75, BATU, (1, 1, 0.55))
            m.tube([(x, y, 0.2), (x, y, 8.2)], 0.36, BAMBOO, 6, vlen=4.0, cap=False)
            for z in (fz - 0.35, 7.6):
                m.tube([(x, y, z), (x, y, z + 0.3)], 0.44, DARKW, 6, cap=False)
    # floor frame and slats (top at 1.8)
    for y in (-hy, hy):
        m.tube([(-hx - 0.6, y, fz - 0.4), (hx + 0.6, y, fz - 0.4)], 0.3, BAMBOO, 5, vlen=4)
    n = 12
    w = 10.4 / n
    for i in range(n):
        x = -5.2 + w * (i + 0.5)
        m.box(x - w / 2 + 0.06, x + w / 2 - 0.06, -4.45, 4.45, fz - 0.28, fz - (0.0 if i % 2 else 0.05), BAMBOO, (w, 4.2), skip="d")
    collide(item, -5.3, 5.3, -4.45, 4.45, 0, fz, "floor")
    # back and side rails
    for z in (3.0, 4.0):
        m.tube([(-hx, hy, z), (hx, hy, z)], 0.18, BAMBOO, 4, vlen=4, cap=False)
        for x in (-hx, hx):
            m.tube([(x, -0.2, z), (x, hy, z)], 0.18, BAMBOO, 4, vlen=4)
    for x in (-hx, hx):
        m.tube([(x, -0.2, fz), (x, -0.2, 4.1)], 0.18, BAMBOO, 4, vlen=4, cap=False)
    for i in range(1, 5):
        x = -hx + i * 2 * hx / 5
        m.tube([(x, hy, fz), (x, hy, 4.0)], 0.13, BAMBOO, 4, cap=False)
    collide(item, -hx - 0.3, hx + 0.3, hy - 0.3, hy + 0.3, fz, 4.1, "back_rail")
    for x in (-hx, hx):
        collide(item, x - 0.3, x + 0.3, -0.2, hy, fz, 4.1, "side_rail")
        for y in (-hy, hy):
            collide(item, x - 0.36, x + 0.36, y - 0.36, y + 0.36, 0, 8.2, "post")
    # roof frame
    for y in (-hy, hy):
        m.tube([(-hx - 0.8, y, 8.1), (hx + 0.8, y, 8.1)], 0.26, BAMBOO, 5, vlen=4)
    for x in (-hx, hx):
        m.tube([(x, -hy - 0.8, 7.85), (x, hy + 0.8, 7.85)], 0.26, BAMBOO, 5, vlen=4)
    # thatch: three overlapping courses with a ragged lower edge
    rng = random.Random(5)
    levels = [(6.7, 5.7, 7.55, 5.0, 4.0, 8.9), (5.4, 4.4, 8.45, 3.6, 2.6, 9.9), (4.0, 3.0, 9.45, 2.1, 0.12, 11.0)]
    for ex, ey, ez, tx, ty, tz in levels:
        e = [V(-ex, -ey, ez), V(ex, -ey, ez), V(ex, ey, ez), V(-ex, ey, ez)]
        t = [V(-tx, -ty, tz), V(tx, -ty, tz), V(tx, ty, tz), V(-tx, ty, tz)]
        for i in range(4):
            j = (i + 1) % 4
            out = V(*((0, -1, 1), (1, 0, 1), (0, 1, 1), (-1, 0, 1))[i])
            nseg = 7 if i % 2 == 0 else 5
            prev = 0.0
            for s in range(nseg):
                a, b = s / nseg, (s + 1) / nseg
                nxt = rng.uniform(-0.12, 0.12) if s < nseg - 1 else 0.0
                pa = e[i].lerp(e[j], a) + V(0, 0, prev)
                pb = e[i].lerp(e[j], b) + V(0, 0, nxt)
                prev = nxt
                ta, tb = t[i].lerp(t[j], a), t[i].lerp(t[j], b)
                q = [pa, pb, tb, ta]
                u = (s % 4) / 4
                uvs = [(u, 0), (u + 0.25, 0), (u + 0.25, 1), (u, 1)]
                m.out(q, THATCH, out, uvs=uvs)
                m.out([p - V(0, 0, 0.22) for p in q], THATCH, -out, uvs=uvs)
                tip = (pa + pb) / 2 + V(out.x * 0.12, out.y * 0.12, -rng.uniform(0.35, 0.75))
                m.tri2(pa, tip, pb, THATCH, uv=((u, 0.3), (u + 0.12, 0), (u + 0.25, 0.3)))
    m.tube([(-2.5, 0, 11.0), (2.5, 0, 11.0)], 0.32, BAMBOO, 6, vlen=4)
    # woven mat, teapot, glasses, cushion, plate of fritters
    m.box(-3.6, 2.8, -2.9, 2.4, fz + 0.01, fz + 0.12, BILIK, 3.2, skip="d")
    z = fz + 0.12
    start = len(m.v)
    m.lathe((-0.6, 0.2, z), [(0, 0.45), (0.25, 0.75), (0.85, 0.72), (1.1, 0.35), (1.2, 0.38), (1.4, 0.1)], TEAL, 8)
    m.tube([(0.05, 0.2, z + 0.4), (0.55, 0.2, z + 0.75), (0.85, 0.2, z + 1.15)], [0.18, 0.13, 0.09], TEAL, 4)
    m.tube([(-1.25, 0.2, z + 1.0), (-1.65, 0.2, z + 0.85), (-1.6, 0.2, z + 0.45), (-1.2, 0.2, z + 0.35)], 0.09, TEAL, 4, cap=False)
    pivot = V(-0.6, 0.2, z)
    for k in range(start, len(m.v)):
        m.v[k] = pivot + (m.v[k] - pivot) * 0.75
    for x, y in ((0.9, -0.7), (1.6, 0.3)):
        glass_kopi(m, x, y, z, 1.25)
    m.lathe((-2.3, -0.8, z), [(0, 0.85), (0.1, 0.95)], WHITE, 8)
    for k in range(4):
        a = TAU * k / 4
        m.blob((-2.3 + 0.38 * math.cos(a), -0.8 + 0.38 * math.sin(a), z + 0.34), 0.3, FRIED, (1.3, 1, 0.7), 0.2, random.Random(k))
    m.box(2.6, 4.2, 1.2, 3.2, fz, fz + 0.65, RED, top=0.75, skip="d")
    # sandals on the ground in front
    for x, y, a, strap in ((-1.6, -5.6, 0.1, BLUE), (-0.85, -5.45, -0.05, BLUE), (1.5, -5.9, 0.5, RED), (2.2, -5.5, 0.2, RED)):
        m.rbox((x, y, 0.1), (0.55, 1.25, 0.2), WHITE, a, skip="d")
        m.beam((x - 0.22, y + 0.05, 0.22), (x, y + 0.35, 0.36), 0.12, strap)
        m.beam((x + 0.22, y + 0.05, 0.22), (x, y + 0.35, 0.36), 0.12, strap)
    return [(item, m)]


# ---------------------------------------------------------------------------------------------
# 3. penunjuk
# ---------------------------------------------------------------------------------------------
def penunjuk():
    m = Mesh()
    rng = random.Random(3)
    m.lathe((0, 0, 0), [(0, 1.35), (0.8, 1.1), (1.0, 0.8)], BATU, 9, wobble=0.08, rng=rng, urep=3)
    for i in range(5):
        a = TAU * i / 5 + 0.4
        m.blob((1.35 * math.cos(a), 1.35 * math.sin(a), 0.22), 0.45, BATU, (1, 1, 0.7), 0.25, rng)
    m.box(-0.45, 0.45, -0.45, 0.45, 0.9, 10.0, DARKW, (3, 8), skip="d")
    for z in (2.6, 5.05, 7.4, 9.75):
        m.box(-0.55, 0.55, -0.55, 0.55, z - 0.12, z + 0.12, IRON)
    # little genteng cap (ridge along x)
    hx, hy, z0, z1 = 1.5, 1.2, 9.95, 10.9
    for s in (-1, 1):
        q = [V(-hx, s * hy, z0), V(hx, s * hy, z0), V(0.75, 0, z1), V(-0.75, 0, z1)]
        m.out(q, GENTENG, (0, s, 1), uvs=[(0, 0), (0.6, 0), (0.45, 0.35), (0.15, 0.35)])
        t = [V(s * hx, -hy, z0), V(s * hx, hy, z0), V(s * 0.75, 0, z1)]
        m.out(t, GENTENG, (s, 0, 1), uvs=[(0, 0), (0.45, 0), (0.22, 0.35)])
    m.out([V(-hx, -hy, z0), V(hx, -hy, z0), V(hx, hy, z0), V(-hx, hy, z0)], DARKW, -UP)
    m.beam((-0.95, 0, z1), (0.95, 0, z1), 0.34, TERRA)

    b = Mesh()  # one arrow board, centred on z = 0, pointing +X from the post axis
    outline = [(-0.85, -1.0), (6.2, -1.0), (7.5, 0.0), (6.2, 1.0), (-0.85, 1.0)]
    for s in (-1, 1):
        y = s * 0.68
        b.out([V(x, y, z) for x, z in outline], WARMW, (0, s, 0), cell=8.0)
        face = [V(x, y + s * 0.03, z) for x, z in ((-0.6, -0.82), (6.05, -0.82), (7.1, 0.0), (6.05, 0.82), (-0.6, 0.82))]
        uvs = [((p.x + 0.6) / 7.7 if s < 0 else (7.1 - p.x) / 7.7, (p.z + 0.82) / 1.64) for p in face]
        b.out(face, GREENSIGN, (0, s, 0), uvs=uvs)
    for i in range(5):
        (x0, za), (x1, zb) = outline[i], outline[(i + 1) % 5]
        q = [V(x0, -0.68, za), V(x1, -0.68, zb), V(x1, 0.68, zb), V(x0, 0.68, za)]
        b.out(q, DARKW, V((x0 + x1) / 2 - 3, 0, (za + zb) / 2))
    for s in (-1, 1):
        for z in (-0.6, 0.6):
            b.box(0.15, 0.35, s * 0.72 - 0.06, s * 0.72 + 0.06, z - 0.1, z + 0.1, CHROME)
    for z in (8.6, 6.2, 3.9):
        for s, f in ((-1, "+Z"), (1, "-Z")):
            sign("penunjuk", 3.35, s * 0.72, z, 6.4, 1.5, f)
    return [("penunjuk", m), ("penunjuk_papan", b)]


# ---------------------------------------------------------------------------------------------
# 4/5. garden tiles and the price stake
# ---------------------------------------------------------------------------------------------
def petak():
    m = Mesh()
    rng = random.Random(41)
    nx = 5
    xs = [-2.85 + 5.7 * i / nx for i in range(nx + 1)]
    for r in range(5):
        y0 = -3.0 + 1.2 * r
        pts = []
        for x in xs:
            jx = x if abs(x) > 2.8 else x + rng.uniform(-0.25, 0.25)
            pts.append([V(jx, y0, 0.1),
                        V(jx, y0 + 0.38 + rng.uniform(-0.14, 0.14), 0.4 - rng.uniform(0, 0.13)),
                        V(jx, y0 + 0.74 + rng.uniform(-0.14, 0.14), 0.45 - rng.uniform(0, 0.13)),
                        V(jx, y0 + 1.2, 0.1)])
        for i in range(nx):
            u0 = ((i * 3 + r) % 4) / 4
            for j in range(3):
                q = [pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]]
                vv = [(p.z - 0.1) / 0.34 for p in q]
                m.raw(q, [(u0, vv[0]), (u0 + 0.25, vv[1]), (u0 + 0.25, vv[2]), (u0, vv[3])], SOIL)
        for i, sx in ((0, -1), (nx, 1)):  # bevelled ends down to the edge
            end = pts[i]
            low = [V(sx * 3.0, p.y, 0.0) for p in end]
            for j in range(3):
                m.out([end[j], end[j + 1], low[j + 1], low[j]], SOIL, (sx, 0, 1),
                      uvs=[(0.1, 0.4), (0.3, 0.4), (0.3, 0.1), (0.1, 0.1)])
    for s in (-1, 1):
        m.out([V(-3, s * 3.0, 0.0), V(3, s * 3.0, 0.0), V(2.85, s * 3.0, 0.1), V(-2.85, s * 3.0, 0.1)], SOIL, (0, s, 0.3),
              uvs=[(0, 0), (1, 0), (0.95, 0.2), (0.05, 0.2)])
    for k in range(31):  # loose clods on the crests and in the troughs
        r = k % 5
        x = -2.6 + 5.2 * ((k * 0.618) % 1)
        high = k % 4 != 0
        y = -3.0 + 1.2 * r + (0.56 + rng.uniform(-0.3, 0.3) if high else 1.15)
        y = min(2.85, y)
        s = rng.uniform(0.13, 0.27)
        z = 0.28 if high else 0.08
        a = [V(x + s * math.cos(t), y + s * math.sin(t), z) for t in (0.3 + k, 2.4 + k, 4.5 + k)]
        top = V(x + 0.05, y, min(0.55, z + s * 0.9))
        v0 = 0.75 if high else 0.25
        for i in range(3):
            m.raw([a[i], a[(i + 1) % 3], top], [(0.2, v0 - 0.2), (0.3, v0 - 0.2), (0.25, v0 + 0.25)], SOIL)
    return [("petak", m)]


def tuft(m, rng, x, y, z, h, spread, blades, tile=GRASS, width=0.22):
    for i in range(blades):
        a = TAU * i / blades + rng.uniform(-0.4, 0.4)
        out = V(math.cos(a), math.sin(a), 0)
        side = V(-out.y, out.x, 0) * width * rng.uniform(0.8, 1.2)
        base = V(x, y, z) + out * spread * rng.uniform(0.1, 0.45)
        tip = base + out * spread * rng.uniform(0.4, 1.0) + V(0, 0, h * rng.uniform(0.6, 1.0))
        m.tri2(base - side, base + side, tip, tile)


def petak_liar():
    m = Mesh()
    rng = random.Random(9)
    n = 5
    pts = [[V(-3 + 6 * i / n, -3 + 6 * j / n, 0.04 if i in (0, n) or j in (0, n) else rng.uniform(0.1, 0.24))
            for j in range(n + 1)] for i in range(n + 1)]
    for i in range(n):
        for j in range(n):
            q = [pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]]
            m.raw(q, [(p.x / 6 + 0.5, p.y / 6 + 0.5) for p in q], WEEDS)
    for x, y, h in ((-1.9, -1.4, 1.0), (1.7, 1.6, 1.15), (-1.6, 1.8, 0.8), (2.0, -1.7, 0.7), (0.2, -0.3, 0.55), (0.9, 0.9, 0.6)):
        tuft(m, rng, x, y, 0.12, h, 0.75, 7, width=0.17)
    for x, y, r in ((-0.6, -2.0, 0.42), (-0.1, -2.3, 0.22), (1.1, 0.4, 0.3), (-2.2, 0.3, 0.26)):
        m.blob((x, y, 0.2), r, BATU, (1.25, 1, 0.65), 0.25, rng)
    return [("petak_liar", m)]


def patok():
    m = Mesh()
    m.box(-0.14, 0.14, -0.1, 0.18, 0, 2.3, DARKW, (1.0, 3.0), skip="d", top=0.85)
    m.box(-0.8, 0.8, -0.26, -0.1, 1.5, 2.4, WARMW, 3.0)
    m.box(-0.69, 0.69, -0.3, -0.26, 1.61, 2.29, SIGN, fit="f", skip="b")
    for x in (-0.5, 0.5):
        m.blob((x, -0.31, 1.95), 0.05, IRON)
    for x, y, r in ((-0.3, -0.05, 0.22), (0.28, 0.2, 0.2), (0.15, -0.28, 0.16)):
        m.blob((x, y, 0.08), r, BATU, (1.2, 1, 0.6))
    sign("patok", 0.0, -0.32, 1.95, 1.38, 0.68)
    return [("patok", m)]


# ---------------------------------------------------------------------------------------------
# 6. pisang2
# ---------------------------------------------------------------------------------------------
def banana_leaf(m, rng, root, az, elev, length, width, tile, droop=1.0, segs=5):
    """Arching leaf: a midrib polyline with two torn halves hanging from it."""
    out = V(math.cos(az), math.sin(az), 0)
    s = V(-out.y, out.x, 0)
    pts, p, e = [], V(*root), elev
    seg = length / (segs + 1)
    pts.append(p.copy())
    for i in range(segs + 1):
        p = p + (out * math.cos(e) + UP * math.sin(e)) * seg
        pts.append(p.copy())
        e -= droop * (0.22 + 0.09 * i)
    m.tube([pts[0] - UP * 0.2, pts[1], pts[2]], [0.24, 0.15, 0.1], STEM, 3, cap=False)
    rib = pts[1:]
    wd = [0.3, 0.85, 1.0, 0.9, 0.62, 0.06][: segs + 1]
    for side in (-1, 1):
        hang = [rng.uniform(0.12, 0.45) for _ in wd]
        edge = [rib[i] + s * side * width / 2 * wd[i] - UP * width * hang[i] * wd[i] for i in range(len(wd))]
        for i in range(len(rib) - 1):
            tear = rng.random() < 0.6 and 0 < i < segs - 1
            e1 = edge[i + 1].lerp(edge[i], 0.28) - UP * 0.3 if tear else edge[i + 1]
            a, b = i / segs, (i + 1) / segs
            u = 0.5 + side * 0.5
            q = [rib[i], edge[i], e1, rib[i + 1]]
            uv = [(0.5, a), (u, a), (u, b), (0.5, b)]
            n = (q[1] - q[0]).cross(q[2] - q[0])
            if n.z < 0:
                q, uv = q[::-1], uv[::-1]
            for tri in ((0, 1, 2), (0, 2, 3)):
                m.raw([q[k] for k in tri], [uv[k] for k in tri], tile)
                m.raw([q[k] - UP * 0.03 for k in tri[::-1]], [uv[k] for k in tri[::-1]], tile)


def pisang2():
    m = Mesh()
    rng = random.Random(44)
    stems = [((0, 0), 9.6, 0.85, (0.3, 0.2)), ((1.9, 0.9), 7.4, 0.68, (1.1, 0.5)), ((-1.7, 0.7), 5.4, 0.58, (-1.0, 0.3))]
    for i, ((x, y), h, r, (lx, ly)) in enumerate(stems):
        top = V(x + lx, y + ly, h)
        m.tube([(x, y, 0), (x + lx * 0.3, y + ly * 0.3, h * 0.5), top], [r * 1.15, r * 0.82, r * 0.55], STEM, 8, vlen=5, cap=False)
        nl = [7, 5, 4][i]
        for j in range(nl):
            az = TAU * j / nl + i * 1.9 + rng.uniform(-0.25, 0.25)
            young = j % 4 == 0 or (i == 0 and math.sin(az) < -0.6)
            elev = 1.25 if young else rng.uniform(0.55, 1.0)
            ln = rng.uniform(7.0, 8.6) * (1 - 0.1 * i)
            banana_leaf(m, rng, top - V(0, 0, 0.5 + 0.2 * (j % 3)), az, elev, ln, rng.uniform(3.7, 4.4) * (1 - 0.08 * i), BANANA, 0.55 if young else 1.0)
        banana_leaf(m, rng, top - V(0, 0, 1.6), 2.0 + i * 2.4, -0.55, 4.4 - 0.4 * i, 1.15, DEADLEAF, 0.55)
    # one bunch with its purple heart, hanging at the front of the tallest stem
    m.tube([(0.2, -0.1, 9.0), (0.25, -1.9, 9.5), (0.3, -2.9, 8.5), (0.3, -3.05, 5.4)], [0.3, 0.25, 0.2, 0.12], STEM, 5, cap=False)
    for tier in range(4):
        z = 7.9 - tier * 0.62
        for j in range(5 if tier < 3 else 3):
            a = TAU * j / 5 + tier * 0.55
            dv = V(math.cos(a), math.sin(a), 0)
            base = V(0.3, -3.0, z) + dv * 0.15
            m.tube([base, base + dv * 0.62 - UP * 0.18, base + dv * 0.82 + UP * 0.48], [0.3, 0.32, 0.09], F_BUNCH, 4, cap=False)
    m.lathe((0.3, -3.05, 4.3), [(0, 0.03), (0.35, 0.34), (0.85, 0.42), (1.3, 0.16)], F_DARKRED, 7, cap=False)
    for j in range(3):  # shoots at the foot
        a = 0.6 + j * 2.1
        x, y = 1.6 * math.cos(a), 1.6 * math.sin(a)
        for k in range(3):
            b = a + k * 1.5
            m.leaf((x, y, 0), (0.3 * math.cos(b), 0.3 * math.sin(b), 1), (math.cos(b), math.sin(b), 0), 2.0 - 0.35 * k, 0.8, BANANA if k else DEADLEAF)
    top = max(p.z for p in m.v)
    for p in m.v:
        p.z = max(0, p.z * 14.0 / top)
    return [("pisang2", m)]


# ---------------------------------------------------------------------------------------------
# 7. chickens
# ---------------------------------------------------------------------------------------------
UVQ = [(0.1, 0.1), (0.9, 0.1), (0.9, 0.9), (0.1, 0.9)]
UVT = [(0.1, 0.1), (0.9, 0.1), (0.5, 0.9)]


def loft(m, rings, tile_fn, sides=8, caps=True):
    """rings: [(y, z, rx, rz)] front to back; elliptical cross sections in XZ."""
    pts = [[V(rx * math.cos(TAU * i / sides), y, z + rz * math.sin(TAU * i / sides)) for i in range(sides)]
           for y, z, rx, rz in rings]
    for j in range(len(rings) - 1):
        c = V(0, (rings[j][0] + rings[j + 1][0]) / 2, (rings[j][1] + rings[j + 1][1]) / 2)
        for i in range(sides):
            k = (i + 1) % sides
            q = [pts[j][i], pts[j][k], pts[j + 1][k], pts[j + 1][i]]
            m.out(q, tile_fn(j, i), sum(q, V(0, 0, 0)) / 4 - c, uvs=UVQ)
    if caps:
        for j, s in ((0, -1), (len(rings) - 1, 1)):
            m.out(pts[j], tile_fn(min(j, len(rings) - 2), 0), (0, s, 0), uvs=[(0.5, 0.5)] * sides)


def legs(m, x, y, top):
    for s in (-1, 1):
        m.beam((s * x, y + 0.05, top), (s * x * 1.05, y - 0.05, 0.08), 0.09, F_BEAK)
        for a in (-0.6, 0.0, 0.6):
            m.beam((s * x * 1.05, y - 0.05, 0.06), (s * x * 1.05 + 0.25 * math.sin(a), y - 0.05 - 0.28 * math.cos(a), 0.05), 0.07, F_BEAK)
        m.beam((s * x * 1.05, y - 0.05, 0.06), (s * x * 1.05, y + 0.14, 0.05), 0.07, F_BEAK)


def head(m, y, z, r, tile, comb):
    m.blob((0, y, z), r, tile, (0.9, 1.0, 1.0), sub=1)
    tip = V(0, y - r * 1.85, z - r * 0.2)
    base = [V(-r * 0.42, y - r * 0.8, z + r * 0.05), V(0, y - r * 0.85, z + r * 0.35), V(r * 0.42, y - r * 0.8, z + r * 0.05), V(0, y - r * 0.8, z - r * 0.4)]
    for i in range(4):
        q = [base[i], base[(i + 1) % 4], tip]
        m.out(q, F_BEAK, sum(q, V(0, 0, 0)) / 3 - V(0, y - r * 0.5, z - r * 0.1), uvs=UVT)
    for s in (-1, 1):
        m.blob((s * r * 0.82, y - r * 0.4, z + r * 0.22), r * 0.2, F_EYE)
    for dy, h in ((-0.55, 0.75), (-0.1, 0.95), (0.35, 0.75)):
        a = V(0, y + (dy - 0.28) * r, z + r * 0.75)
        b = V(0, y + (dy + 0.28) * r, z + r * 0.75)
        t = V(0, y + (dy + 0.05) * r, z + r * (0.75 + h * comb))
        for s in (-1, 1):
            off = V(s * r * 0.14, 0, 0)
            m.out([a + off, b + off, t], F_COMB, (s, 0, 0), uvs=UVT)
        m.out([a - V(r * 0.14, 0, 0), a + V(r * 0.14, 0, 0), t], F_COMB, (0, -1, 0), uvs=UVT)
        m.out([b - V(r * 0.14, 0, 0), b + V(r * 0.14, 0, 0), t], F_COMB, (0, 1, 0), uvs=UVT)
    for s in (-1, 1):
        m.blob((s * r * 0.22, y - r * 0.75, z - r * 0.85), r * 0.3 * comb + r * 0.08, F_COMB, (0.6, 0.8, 1.5))


def ayam_jago():
    m = Mesh()
    loft(m, [(-0.55, 1.0, 0.16, 0.2), (-0.35, 0.93, 0.36, 0.42), (0.05, 0.92, 0.42, 0.43), (0.42, 1.0, 0.3, 0.3), (0.62, 1.12, 0.1, 0.13)],
         lambda j, i: F_DARKRED if j in (1, 2) else F_RUST)
    m.lathe((0, -0.45, 1.05), [(0, 0.36), (0.35, 0.22), (0.62, 0.17)], F_ORANGE, 8, cap=False)
    for i in range(9):  # hackle feathers
        a = math.pi * (i / 8) * 1.6 - 0.3
        dv = V(math.cos(a) * 0.55, math.sin(a) * 0.45, -0.75)
        m.leaf((math.cos(a) * 0.16, -0.45 + math.sin(a) * 0.16, 1.55), dv, (math.cos(a), math.sin(a), 0.4), 0.62, 0.26, F_ORANGE)
    head(m, -0.55, 1.73, 0.22, F_RUST, 1.0)
    for s in (-1, 1):  # wings
        m.leaf((s * 0.41, -0.35, 1.12), (s * 0.12, 1, -0.28), (s, 0, 0.25), 0.95, 0.52, F_RUST, fold=0.06)
        m.leaf((s * 0.43, -0.1, 0.98), (s * 0.05, 1, -0.2), (s, 0, 0.15), 0.8, 0.28, F_TAIL, fold=0.05)
    for i, (x, h, back) in enumerate(((0, 2.1, 1.1), (0.14, 1.85, 1.3), (-0.14, 1.9, 1.25), (0.07, 1.65, 1.42), (-0.07, 1.55, 1.48))):
        path = [V(x * 0.4, 0.45, 1.05), V(x, 0.7, h - 0.3), V(x * 1.3, (0.7 + back) / 2 + 0.1, h), V(x * 1.6, back, h - 0.55 - 0.06 * i)]
        widths = [0.16, 0.3, 0.3, 0.02]
        for k in range(3):
            a, b = path[k], path[k + 1]
            dv = (b - a).normalized()
            w = dv.cross(V(1, 0, 0)).normalized()
            q = [a - w * widths[k], a + w * widths[k], b + w * widths[k + 1], b - w * widths[k + 1]]
            tile = F_TAIL if i < 4 else F_ORANGE
            for s in (-1, 1):
                m.out([p + V(s * 0.015, 0, 0) for p in q], tile, (s, 0, 0), uvs=UVQ)
    for s in (-1, 1):
        m.blob((s * 0.22, -0.02, 0.62), 0.19, F_DARKRED, (1, 1, 1.3))
    legs(m, 0.23, -0.02, 0.6)
    top = max(p.z for p in m.v)
    for p in m.v:
        p *= 2.1 / top
    return [("ayam_jago", m)]


def hen_mesh():
    m = Mesh()
    loft(m, [(-0.52, 0.82, 0.18, 0.2), (-0.3, 0.72, 0.42, 0.42), (0.1, 0.7, 0.48, 0.44), (0.45, 0.82, 0.34, 0.32), (0.68, 1.05, 0.1, 0.1)],
         lambda j, i: F_BUFF if 4 <= i <= 7 else F_HEN)
    m.lathe((0, -0.42, 0.85), [(0, 0.3), (0.34, 0.17)], F_HEN, 8, cap=False)
    head(m, -0.5, 1.27, 0.2, F_HEN, 0.55)
    for s in (-1, 1):
        m.leaf((s * 0.47, -0.3, 0.9), (s * 0.08, 1, -0.2), (s, 0, 0.25), 0.9, 0.5, F_RUST, fold=0.06)
    for i, x in enumerate((-0.14, 0.0, 0.14)):
        m.leaf((x * 0.5, 0.5, 0.92), (x, 0.55, 0.75 + 0.1 * (i == 1)), (1, 0, 0), 0.72, 0.32, F_DARKRED, fold=0.02, droop=0.0)
    legs(m, 0.2, 0.0, 0.34)
    top = max(p.z for p in m.v)
    for p in m.v:
        p *= 1.6 / top
    return m


def ayam_betina():
    m = hen_mesh()
    c = Mesh()
    for cx, cy, a in ((-0.5, 0.12, -0.4), (0.45, -0.18, 0.55)):
        t = Mesh()
        t.blob((0, 0.02, 0.33), 0.25, F_CHICK, (0.95, 1.15, 0.92), sub=1)
        t.blob((0, -0.18, 0.62), 0.18, F_CHICK, sub=1)
        for s in (-1, 1):
            t.blob((s * 0.14, -0.27, 0.66), 0.035, F_EYE)
            t.leaf((s * 0.22, -0.08, 0.38), (s * 0.2, 1, -0.1), (s, 0, 0.2), 0.32, 0.2, F_BUNCH)
            t.beam((s * 0.09, 0, 0.14), (s * 0.09, -0.02, 0.02), 0.05, F_BEAK)
            t.beam((s * 0.09, -0.02, 0.025), (s * 0.09, -0.16, 0.025), 0.05, F_BEAK)
        tip = V(0, -0.45, 0.58)
        base = [V(-0.06, -0.34, 0.61), V(0, -0.34, 0.67), V(0.06, -0.34, 0.61), V(0, -0.34, 0.55)]
        for i in range(4):
            q = [base[i], base[(i + 1) % 4], tip]
            t.out(q, F_BEAK, sum(q, V(0, 0, 0)) / 3 - V(0, -0.36, 0.61), uvs=UVT)
        ca, sa = math.cos(a), math.sin(a)
        c.append(t, lambda p: V(p.x * ca - p.y * sa + cx, p.x * sa + p.y * ca + cy, p.z))
    lo = min(p.z for p in c.v)
    for p in c.v:
        p.z -= lo
    return [("ayam_betina", m), ("anak_ayam", c)]


# ---------------------------------------------------------------------------------------------
# 8. pot_bunga
# ---------------------------------------------------------------------------------------------
def pot_bunga():
    m = Mesh()
    rng = random.Random(14)

    def pot(x, r, h, tile, band):
        m.lathe((x, 0, 0), [(0, r * 0.68), (h * 0.82, r * 0.94), (h * 0.86, r * 1.06), (h, r * 1.04)], tile, 10, cap=False)
        m.lathe((x, 0, h * 0.42), [(0, r * 0.84), (h * 0.16, r * 0.89)], band, 10, cap=False)
        m.lathe((x, 0, h - 0.16), [(0, r * 0.98), (0.04, 0.0)], SOIL, 10, cap=False)
        m.lathe((x, 0, h - 0.12), [(0, r * 1.04), (0.001, r * 0.96)], tile, 10, cap=False)

    pot(-1.75, 0.68, 1.05, WHITE, BLUE)
    pot(0.0, 0.78, 1.2, TERRA, WHITE)
    pot(1.75, 0.7, 1.0, TEAL, YELLOW)
    # lidah mertua: stiff upright blades with yellow margins
    for i in range(11):
        a = i * 2.4
        rr = 0.12 + 0.03 * i
        base = (-1.75 + rr * math.cos(a), rr * math.sin(a), 0.9)
        m.leaf(base, (0.16 * math.cos(a) * (i / 6), 0.16 * math.sin(a) * (i / 6), 1), (math.sin(a * 1.7), -1, 0),
               2.1 - 0.09 * i, 0.46, SANSEV, fold=0.2, droop=0.02)
    # puring: many small multicolour leaves
    m.tube([(0, 0, 1.0), (0, 0, 2.5)], 0.09, STEM, 4, cap=False)
    for i in range(52):
        t = i / 52
        a = i * 2.39996
        z = 1.3 + 1.35 * t
        dv = V(math.cos(a), math.sin(a), rng.uniform(0.0, 0.7) + t * 0.6).normalized()
        base = V(0, 0, z) + V(math.cos(a), math.sin(a), 0) * rng.uniform(0.0, 0.2)
        m.leaf(base, dv, UP, rng.uniform(0.6, 0.95) * (1.1 - 0.4 * t), 0.42, PURING, droop=0.18)
    # kuping gajah: big heart leaves on stalks
    for i, (a, h, s) in enumerate(((-1.6, 1.5, 1.35), (0.3, 1.9, 1.15), (-3.0, 1.2, 1.1), (1.9, 1.5, 1.0), (-0.6, 1.0, 0.95))):
        out = V(math.cos(a), math.sin(a), 0)
        side = V(-out.y, out.x, 0)
        top = V(1.75, 0, 0.9) + out * 0.3 + UP * h
        m.tube([(1.75, 0, 0.9), (V(1.75, 0, 0.9) + top) / 2 + out * 0.05, top], [0.08, 0.06, 0.05], STEM, 3, cap=False)
        d = (out * 0.75 - UP * 0.45).normalized()
        n = (UP * 0.75 + out * 0.6).normalized()
        o = [top - d * 0.22 * s, top - d * 0.42 * s + side * 0.42 * s, top + d * 0.15 * s + side * 0.66 * s,
             top + d * 0.75 * s + side * 0.35 * s, top + d * 1.15 * s - UP * 0.15, top + d * 0.75 * s - side * 0.35 * s,
             top + d * 0.15 * s - side * 0.66 * s, top - d * 0.42 * s - side * 0.42 * s]
        uv = [(0.5, 0.2), (0.85, 0.02), (1.0, 0.4), (0.8, 0.8), (0.5, 1.0), (0.2, 0.8), (0.0, 0.4), (0.15, 0.02)]
        centre = top + d * 0.2 * s + n * 0.08
        for k in range(8):
            j = (k + 1) % 8
            for sgn in (1, -1):
                m.out([centre - n * (0.02 if sgn < 0 else 0), o[k], o[j]], TALAS, n * sgn, uvs=[(0.5, 0.45), uv[k], uv[j]])
    fit_box([m], 5.0, 3.0)
    return [("pot_bunga", m)]


# ---------------------------------------------------------------------------------------------
# 9/10. hedge and grass
# ---------------------------------------------------------------------------------------------
def pagar_hidup():
    m = Mesh()
    rng = random.Random(23)
    # lumpy core so it is never see-through
    xs = [-3.7, -2.5, -1.25, 0, 1.25, 2.5, 3.7]
    rings = []
    for x in xs:
        k = rng.uniform(0.88, 1.08)
        rings.append([V(x, y * k + rng.uniform(-0.08, 0.08), z * k) for y, z in ((-0.62, 0.05), (-0.7, 1.15), (-0.35, 1.9), (0.35, 1.9), (0.7, 1.15), (0.62, 0.05))])
    for i in range(len(xs) - 1):
        c = V((xs[i] + xs[i + 1]) / 2, 0, 0.9)
        for j in range(5):
            q = [rings[i][j], rings[i + 1][j], rings[i + 1][j + 1], rings[i][j + 1]]
            m.out(q, HEDGE, sum(q, V(0, 0, 0)) / 4 - c, uvs=UVQ)
    for i, s in ((0, -1), (len(xs) - 1, 1)):
        m.out(rings[i], HEDGE, (s, 0, 0), uvs=[(0.2, 0), (0.1, 0.5), (0.3, 0.9), (0.7, 0.9), (0.9, 0.5), (0.8, 0)])
    for i in range(390):
        x = rng.uniform(-3.7, 3.7)
        t = rng.uniform(-0.15, math.pi + 0.15)
        n = V(0, -math.cos(t), math.sin(t))
        p = V(x, n.y * 0.72, 0.95 + n.z * 1.15 + rng.uniform(-0.15, 0.2))
        p.z = max(0.15, p.z - (0.6 if rng.random() < 0.3 else 0))
        d = (n * 0.5 + rvec(rng) * 0.9 + UP * 0.35).normalized()
        patch = rng.random() + 0.12 * math.sin(x * 0.9 + p.z * 2.3)
        tile = PURING if patch > 0.86 else SMALL2 if patch < 0.22 else SMALL
        m.leaf(p - d * 0.2, d, n + UP * 0.4, rng.uniform(0.55, 0.85), rng.uniform(0.4, 0.55), tile)
    top = max(p.z for p in m.v)
    lx = max(abs(p.x) for p in m.v)
    for p in m.v:
        p.z = max(0, p.z * 2.6 / top)
        p.x *= 4.0 / lx
    return [("pagar_hidup", m)]


def rumput(which):
    m = Mesh()
    rng = random.Random(61 if which == "a" else 62)
    for x, y, h, n in ((0, 0, 1.4, 12), (-0.85, 0.35, 1.0, 8), (0.8, -0.3, 1.1, 8), (0.2, 0.8, 0.8, 5)):
        tuft(m, rng, x, y, 0, h if which == "a" else h * 0.92, 0.75, n, width=0.15)
    spots = ((-0.6, -0.5, 1.0, F_WHITE), (0.55, 0.35, 1.2, F_FRUIT), (0.95, -0.55, 0.75, F_WHITE), (-0.1, 0.1, 1.35, F_FRUIT)) if which == "a" else \
        ((-0.7, -0.4, 1.05, F_PINK), (0.45, -0.55, 0.9, F_PURPLE), (0.7, 0.45, 1.25, F_PINK), (-0.2, 0.3, 1.3, F_PURPLE))
    for x, y, z, tile in spots:
        m.tri2((x - 0.04, y, 0), (x + 0.04, y, 0), (x, y, z), GRASS)
        for k in range(3):
            a = TAU * k / 3 + x
            m.tri2((x, y, z - 0.04), (x + 0.24 * math.cos(a - 0.6), y + 0.24 * math.sin(a - 0.6), z + 0.09),
                   (x + 0.24 * math.cos(a + 0.6), y + 0.24 * math.sin(a + 0.6), z + 0.09), tile)
    fit_box([m], 3.0, 1.4)
    return [("rumput_" + which, m)]


# ---------------------------------------------------------------------------------------------
# 11. gawang_bambu
# ---------------------------------------------------------------------------------------------
def gawang():
    m = Mesh()
    for s in (-1, 1):
        x = s * 6.2
        m.tube([(x, 0, 0), (x + s * 0.05, 0, 3.5), (x, 0, 7.0)], 0.3, BAMBOO, 6, vlen=3.6)
        m.tube([(x, 3.0, 0), (x, 2.9, 4.9)], 0.22, BAMBOO, 5, vlen=3.6)
        m.tube([(x, -0.1, 6.6), (x, 3.2, 4.65)], 0.18, BAMBOO, 4, vlen=3.6)
        m.tube([(x, 0.0, 0.25), (x, 3.1, 0.25)], 0.18, BAMBOO, 4, vlen=3.6)
        for z in (6.55, 6.75):
            m.torus((x, 0, z), 0.36, 0.09, WARMW, "z", 6, 3)
    m.tube([(-6.6, 0, 6.75), (0, 0, 6.62), (6.6, 0, 6.75)], 0.27, BAMBOO, 6, vlen=3.6)
    m.tube([(-6.4, 2.95, 4.75), (0, 3.1, 4.35), (6.4, 2.95, 4.75)], 0.1, WHITE, 3, cap=False)

    def strand(pts, w=0.08):
        for a, b in zip(pts, pts[1:]):
            d = (b - a).normalized()
            side = d.cross(V(0, 1, 0.01))
            if side.length < 0.3:
                side = d.cross(V(1, 0, 0.01))
            side = side.normalized() * w / 2
            m.tri2(a - side, a + side, b + side, WHITE)
            m.tri2(a - side, b + side, b - side, WHITE)

    nx, nz = 10, 4

    def net(i, k):  # back net from the back bar down to the ground, sagging
        u, v = i / nx, k / nz
        x = -6.2 + 12.4 * u
        sag = math.sin(math.pi * u) * math.sin(math.pi * v)
        z = 4.7 * (1 - v) + 0.1 * v - 0.4 * math.sin(math.pi * u) * (1 - v)
        return V(x, 3.0 + 0.55 * sag + 0.25 * v, max(0.08, z))

    for i in range(nx + 1):
        strand([net(i, k) for k in range(nz + 1)])
        strand([V(-6.2 + 12.4 * i / nx, 0.0, 6.68), net(i, 0)])
    for k in range(1, nz + 1):
        strand([net(i, k) for i in range(0, nx + 1, 2)])
    strand([V(-6.2 + 12.4 * i / 4, 1.5, 5.55 - 0.45 * math.sin(math.pi * i / 4)) for i in range(5)])
    for s in (-1, 1):  # side nets
        x = s * 6.2
        for z in (1.4, 2.8, 4.1):
            strand([V(x, 0, z + 0.9 * z / 4), V(x, 2.95, z)])
        for y in (1.0, 2.0):
            strand([V(x, y, 6.7 - y * 0.65), V(x, y, 0.2)])
    return [("gawang_bambu", m)]


# ---------------------------------------------------------------------------------------------
# 12. pasar_samping (outward face +X, 80 long along Y)
# ---------------------------------------------------------------------------------------------
def pasar_samping():
    w, d = Mesh(), Mesh()
    X = -1.0  # wall face
    w.box(-2.0, X, -40, 40, 0, 21.0, PLASTER, 10.0, skip="dl")
    w.box(X, -0.55, -40, 40, 0, 2.2, BATU, 5.0, skip="dl")
    for y in (-39.1, -27.0, -15.5, -4.0, 8.0, 20.0, 31.0, 39.1):
        w.box(X, -0.1, y - 0.9, y + 0.9, 0, 2.6, BATU, 5.0, skip="dl", top=0.92)
        w.box(X, -0.35, y - 0.65, y + 0.65, 2.6, 21.0, DARKW, (3.0, 9.0), skip="dlu")
    for z0, z1 in ((12.0, 12.9), (20.2, 21.0)):
        w.box(X, -0.3, -40, 40, z0, z1, DARKW, 8.0, skip="l")
    # genteng coping
    q = [V(2.0, -40, 19.9), V(2.0, 40, 19.9), V(-2.0, 40, 22.0), V(-2.0, -40, 22.0)]
    w.out(q, GENTENG, (1, 0, 1), cell=7.0)
    w.out([p - V(0, 0, 0.45) for p in q], DARKW, (-1, 0, -1), cell=8.0)
    w.out([V(2.0, -40, 19.45), V(2.0, 40, 19.45), V(2.0, 40, 19.9), V(2.0, -40, 19.9)], WARMW, (1, 0, 0), cell=8.0)
    for s in (-1, 1):
        w.out([V(2.0, s * 40, 19.45), V(2.0, s * 40, 19.9), V(-2.0, s * 40, 22.0), V(-2.0, s * 40, 21.0)], DARKW, (0, s, 0))
    w.beam((-1.75, -40, 21.75), (-1.75, 40, 21.75), 0.5, TERRA)

    def window(y, z0, z1, wide):
        half = wide * 0.23
        d.box(X, X + 0.3, y - half - 0.3, y + half + 0.3, z0 - 0.3, z1 + 0.3, WARMW, 6.0, skip="l")
        d.box(X + 0.3, X + 0.36, y - half, y + half, z0, z1, RUBBER, skip="l")
        d.box(X + 0.36, X + 0.48, y - 0.12, y + 0.12, z0, z1, WARMW, skip="ldu")
        zz = (z0 + z1) / 2
        d.box(X + 0.36, X + 0.46, y - half, y + half, zz - 0.1, zz + 0.1, WARMW, skip="l")
        for s in (-1, 1):
            a, b = sorted((y + s * (half + 0.3), y + s * wide / 2))
            d.box(X, X + 0.34, a, b, z0 - 0.1, z1 + 0.1, LOUVRE, skip="l", fit="r")
        d.box(X, X + 0.75, y - half - 0.6, y + half + 0.6, z0 - 0.65, z0 - 0.3, DARKW, skip="l")
        d.box(X, X + 0.6, y - half - 0.5, y + half + 0.5, z1 + 0.3, z1 + 0.65, DARKW, skip="l")

    for y in (-33.1, -21.2, -9.7, 2.0, 14.0, 25.5):
        window(y, 15.0, 18.3, 8.6)
    for y in (-33.1, -21.2, 14.0, 25.5):
        window(y, 5.2, 9.4, 8.6)
    # side door with a small genteng awning
    y = 2.0
    d.box(X, X + 0.35, y - 3.3, y + 3.3, 0, 10.4, DARKW, 5.0, skip="ld")
    for s in (-1, 1):
        a, b = sorted((y + s * 0.08, y + s * 2.8))
        d.box(X + 0.35, X + 0.55, a, b, 0.45, 9.8, GREEN, skip="l")
        for z0, z1 in ((1.3, 4.6), (5.6, 9.0)):
            d.box(X + 0.55, X + 0.68, a + 0.45, b - 0.45, z0, z1, LOUVRE, skip="l", fit="r")
        d.box(X + 0.68, X + 0.85, y + s * 0.5 - 0.14, y + s * 0.5 + 0.14, 4.95, 5.25, CHROME, skip="l")
    d.box(X, 0.6, y - 3.6, y + 3.6, 0, 0.45, BATU, 4.0, skip="ld")
    q = [V(1.9, y - 4.4, 10.6), V(1.9, y + 4.4, 10.6), V(X, y + 4.4, 12.3), V(X, y - 4.4, 12.3)]
    d.out(q, GENTENG, (1, 0, 1), cell=7.0)
    d.out([p - V(0, 0, 0.35) for p in q], DARKW, (-1, 0, -1))
    d.out([V(1.9, y - 4.4, 10.25), V(1.9, y + 4.4, 10.25), V(1.9, y + 4.4, 10.6), V(1.9, y - 4.4, 10.6)], WARMW, (1, 0, 0))
    for s in (-1, 1):
        d.beam((X, y + s * 4.0, 9.0), (1.5, y + s * 4.0, 10.45), 0.35, DARKW)
    # crates, sacks, drum
    for yy, z, f in ((-37.0, 0, None), (-34.3, 0, None), (-35.8, 1.9, F_FRUIT), (-12.4, 0, F_BUNCH), (27.0, 0, None), (29.8, 0, RED), (28.3, 1.9, ORANGE)):
        crate(d, 0.55, yy, z, 2.6, 2.3, 1.9, f, angle=math.pi / 2)
    for yy in (-9.6, -7.6, 35.0, 37.2):
        sack(d, 0.45, yy, 0, 1.05)
    d.lathe((0.5, 8.6, 0), [(0, 1.15), (1.6, 1.3), (1.8, 1.42), (2.0, 1.3), (3.4, 1.15)], BLUE, 10)
    d.lathe((0.5, 8.6, 3.4), [(0, 1.0), (0.18, 0.9)], DARKW, 10)
    # bicycle leaning on the wall, length along Y
    cy, x = -22.0, 0.7
    for s in (-1, 1):
        yy = cy + s * 2.75
        d.torus((x, yy, 1.9), 1.72, 0.17, RUBBER, "x", 16, 4)
        d.torus((x, yy, 1.9), 1.5, 0.07, CHROME, "x", 14, 3)
        for k in range(4):
            a = math.pi * k / 4 + 0.2
            d.beam((x, yy - 1.5 * math.cos(a), 1.9 - 1.5 * math.sin(a)), (x, yy + 1.5 * math.cos(a), 1.9 + 1.5 * math.sin(a)), 0.05, CHROME)
    rear, front, bb = V(x, cy + 2.75, 1.9), V(x, cy - 2.75, 1.9), V(x, cy + 0.3, 1.7)
    seat, neck = V(x, cy + 1.0, 4.2), V(x, cy - 1.9, 4.0)
    for a, b in ((rear, bb), (bb, seat), (seat, rear), (bb, neck), (seat - V(0, 0.1, 0.4), neck), (neck, front)):
        d.beam(a, b, 0.2, RED)
    d.beam(neck, neck + V(0, -0.15, 0.9), 0.16, CHROME)
    d.beam(neck + V(-0.7, -0.15, 0.9), neck + V(0.7, -0.15, 0.9), 0.16, CHROME)
    d.box(x - 0.3, x + 0.3, cy + 0.6, cy + 1.6, 4.2, 4.5, RUBBER, top=0.8)
    d.torus((x + 0.2, bb.y, bb.z), 0.45, 0.07, CHROME, "x", 8, 3)
    d.box(x - 0.6, x + 0.6, cy + 2.2, cy + 3.8, 3.75, 3.95, IRON)
    crate(d, x, cy + 3.0, 3.95, 1.5, 1.2, 0.9, None, angle=math.pi / 2)
    # hanging lanterns and two faded banners
    for yy in (-15.5, 20.0):
        d.beam((X, yy, 11.6), (0.7, yy, 11.6), 0.2, DARKW)
        d.beam((0.6, yy, 11.6), (0.6, yy, 10.9), 0.08, IRON)
        d.lathe((0.6, yy, 9.6), [(0, 0.4), (0.2, 0.65), (0.9, 0.7), (1.1, 0.35), (1.3, 0.2)], RED, 8)
    for yy, tile in ((-7.0, RED), (11.0, YELLOW)):
        d.box(X + 0.1, X + 0.2, yy - 0.9, yy + 0.9, 3.4, 10.8, tile, skip="l")
        d.box(X, X + 0.35, yy - 1.15, yy + 1.15, 10.75, 11.05, DARKW, skip="l")
        for z in (4.0, 9.9):
            d.box(X + 0.2, X + 0.24, yy - 0.7, yy + 0.7, z, z + 0.22, WHITE, skip="l")
    return [("pasar_samping", w), ("pasar_samping_isi", d)]


# ---------------------------------------------------------------------------------------------
# 13. meja_warung
# ---------------------------------------------------------------------------------------------
def meja():
    m = Mesh()
    item = "meja_warung"
    top = 3.15
    m.lathe((0, 0, top), [(0, 1.95), (0.08, 2.1), (0.34, 2.1)], WARMW, 12, urep=4)
    m.lathe((0, 0, top + 0.341), [(0, 2.1), (0.001, 0.0)], WARMW, 12, cap=False)
    m.torus((0, 0, top + 0.17), 2.08, 0.14, DARKW, "z", 12, 4)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        m.beam((1.55 * math.cos(a), 1.55 * math.sin(a), 0), (0.95 * math.cos(a), 0.95 * math.sin(a), top + 0.05), 0.34, DARKW)
    for i in range(2):
        a = math.pi / 4 + i * math.pi / 2
        m.beam((1.33 * math.cos(a), 1.33 * math.sin(a), 1.0), (-1.33 * math.cos(a), -1.33 * math.sin(a), 1.0), 0.18, DARKW)
    z = top + 0.34
    for x, y in ((-1.1, -0.4), (1.0, 0.7)):
        m.lathe((x, y, z), [(0, 0.45), (0.06, 0.5)], WHITE, 9)
        glass_kopi(m, x, y, z + 0.06, 1.45)
    m.lathe((0.2, -0.55, z), [(0, 0.65), (0.14, 0.92), (0.18, 0.84)], WHITE, 12)
    m.lathe((0.2, -0.55, z + 0.141), [(0, 0.85), (0.002, 0.0)], GREEN, 12, cap=False)
    rng = random.Random(2)
    for k in range(8):
        a = TAU * k / 6
        r = 0.45 if k < 6 else 0.1
        m.blob((0.2 + r * math.cos(a), -0.55 + r * math.sin(a), z + 0.36 + (0.25 if k >= 6 else 0)), 0.29, FRIED,
               (1.35, 0.95, 0.7), 0.25, rng)
    m.lathe((-0.35, 0.95, z), [(0, 0.3), (0.75, 0.32), (0.9, 0.12), (1.05, 0.16)], RED, 8)
    for sx, tile in ((-1, RED), (1, BLUE)):
        x = sx * 2.3
        y = -0.95 if sx < 0 else 0.75
        seat = 1.85
        m.lathe((x, y, seat), [(0, 0.62), (0.08, 0.68), (0.24, 0.66)], tile, 10)
        m.lathe((x, y, seat + 0.241), [(0, 0.66), (0.002, 0.42)], tile, 10, cap=False)
        m.lathe((x, y, seat + 0.242), [(0, 0.42), (0.001, 0.0)], tile, 10, cap=False)
        for i in range(4):
            a = math.pi / 4 + i * math.pi / 2
            m.beam((x + 0.68 * math.cos(a), y + 0.68 * math.sin(a), 0), (x + 0.45 * math.cos(a), y + 0.45 * math.sin(a), seat + 0.05), 0.24, tile, 0.3)
        for i in range(2):
            a = math.pi / 4 + i * math.pi / 2
            m.beam((x + 0.6 * math.cos(a), y + 0.6 * math.sin(a), 0.7), (x - 0.6 * math.cos(a), y - 0.6 * math.sin(a), 0.7), 0.14, tile)
        collide(item, x - 0.68, x + 0.68, y - 0.68, y + 0.68, 0, 2.09, "stool")
    collide(item, -1.7, 1.7, -1.7, 1.7, 0, top + 0.34, "table")
    return [(item, m)]


# ---------------------------------------------------------------------------------------------
# 14. kandang
# ---------------------------------------------------------------------------------------------
def kandang():
    m = Mesh()
    item = "kandang"
    hx, hy = 2.65, 2.0
    for x in (-hx, hx):
        for y in (-hy, hy):
            m.tube([(x, y, 0), (x, y, 3.9)], 0.24, BAMBOO, 6, vlen=3)
    for z in (1.0, 3.5):
        for y in (-hy, hy):
            m.tube([(-hx - 0.3, y, z), (hx + 0.3, y, z)], 0.18, BAMBOO, 5, vlen=3)
        for x in (-hx, hx):
            m.tube([(x, -hy - 0.3, z), (x, hy + 0.3, z)], 0.18, BAMBOO, 5, vlen=3)
    m.box(-hx, hx, -hy, hy, 0.95, 1.2, WARMW, 3.0)
    m.box(-hx, hx, -hy + 0.05, hy - 0.05, 1.2, 1.32, THATCH, 3.0, skip="d")

    def slats(fixed, lo, hi, along_x, n, skip_range=None):
        for i in range(1, n):
            t = lo + (hi - lo) * i / n
            if skip_range and skip_range[0] < t < skip_range[1]:
                continue
            a = (t, fixed, 1.1) if along_x else (fixed, t, 1.1)
            b = (t, fixed, 3.5) if along_x else (fixed, t, 3.5)
            m.tube([a, b], 0.11, BAMBOO, 4, vlen=3, cap=False)

    slats(-hy, -hx, hx, True, 12, (0.3, 2.3))
    m.box(-hx, hx, hy - 0.1, hy, 1.2, 3.5, BILIK, 2.6)
    for x in (-hx, hx):
        slats(x, -hy, hy, False, 8)
    for x in (0.4, 2.2):
        m.box(x - 0.14, x + 0.14, -hy - 0.25, -hy - 0.05, 1.05, 3.4, WARMW)
    # open door hinged down as a ramp
    for k in range(5):
        t = k / 4
        m.beam((0.45, -hy - 0.25 - 1.1 * t, 1.1 - 1.0 * t), (2.15, -hy - 0.25 - 1.1 * t, 1.1 - 1.0 * t), 0.22, WARMW, 0.12)
    for x in (0.55, 2.05):
        m.beam((x, -hy - 0.2, 1.08), (x, -hy - 1.45, 0.06), 0.16, DARKW)
    # thatch gable roof
    for s in (-1, 1):
        q = [V(-3.0, s * 2.5, 3.6), V(3.0, s * 2.5, 3.6), V(3.0, 0, 5.0), V(-3.0, 0, 5.0)]
        m.out(q, THATCH, (0, s, 1), cell=3.2)
        m.out([p - V(0, 0, 0.2) for p in q], THATCH, (0, -s, -1), cell=3.2)
        for i in range(12):
            x0, x1 = -3.0 + i * 0.5, -2.5 + i * 0.5
            m.tri2((x0, s * 2.5, 3.6), ((x0 + x1) / 2, s * 2.56, 3.18 + 0.12 * (i % 3)), (x1, s * 2.5, 3.6), THATCH,
                   uv=((0.1, 0.3), (0.2, 0), (0.3, 0.3)))
    for s in (-1, 1):
        m.out([V(s * hx, -hy, 3.55), V(s * hx, hy, 3.55), V(s * hx, 0, 4.7)], BILIK, (s, 0, 0))
        m.out([V(s * (hx - 0.05), -hy, 3.55), V(s * (hx - 0.05), hy, 3.55), V(s * (hx - 0.05), 0, 4.7)], BILIK, (-s, 0, 0))
    m.tube([(-3.05, 0, 5.0), (3.05, 0, 5.0)], 0.18, BAMBOO, 6, vlen=3)
    # a hen inside, feed trough and two eggs
    ca, sa = math.cos(0.35), math.sin(0.35)
    m.append(hen_mesh(), lambda p: V((p.x * ca - p.y * sa) * 0.9 - 1.1, (p.x * sa + p.y * ca) * 0.9 - 1.0, p.z * 0.9 + 1.28))
    m.box(-2.0, -0.2, -3.0, -2.45, 0.0, 0.28, OLDW, skip="d")
    m.box(-1.85, -0.35, -2.9, -2.55, 0.28, 0.32, YELLOW, skip="d")
    for x in (1.0, 1.45):
        m.blob((x, -1.6, 1.5), 0.2, F_CREAM, (1, 1, 1.25))
    collide(item, -3.0, 3.0, -2.5, 2.5, 0, 5.0, "coop")
    return [(item, m)]


# ---------------------------------------------------------------------------------------------
# 15. gerobak_bakso (serving face -Y, 7 long along X)
# ---------------------------------------------------------------------------------------------
def gerobak():
    m = Mesh()
    item = "gerobak_bakso"
    x0, x1, yf, yb = -2.9, 2.9, -1.3, 1.3
    m.box(x0, x1, yf, yb, 1.5, 3.4, GREEN)
    m.box(x0 - 0.12, x1 + 0.12, yf - 0.12, yb + 0.12, 3.4, 3.65, WARMW, 5.0)
    m.box(x0 - 0.05, x1 + 0.05, yf - 0.05, yb + 0.05, 1.45, 1.7, WARMW, 5.0)
    # painted panel with the blank name board
    m.box(-2.2, 2.2, yf - 0.08, yf, 1.9, 3.2, YELLOW, skip="b")
    m.box(-1.9, 1.9, yf - 0.13, yf - 0.08, 2.05, 3.05, SIGN, fit="f", skip="b")
    sign(item, 0, yf - 0.15, 2.55, 3.6, 0.9)
    # glass case on the left two thirds: timber frame, low glass band, open above so the food reads
    cx0, cx1 = -2.85, 0.9
    for x in (cx0, cx1):
        for y in (yf + 0.1, yb - 0.1):
            m.box(x - 0.11, x + 0.11, y - 0.11, y + 0.11, 3.65, 5.5, WARMW, skip="du")
    m.box(cx0, cx1, yf + 0.04, yf + 0.14, 3.65, 3.92, GLASS, fit="f")
    m.box(cx0, cx0 + 0.08, yf + 0.1, yb - 0.1, 3.65, 4.1, GLASS)
    m.box(cx0, cx1, yb - 0.14, yb - 0.04, 3.65, 5.5, GLASS, fit="fb")
    for y in (yf + 0.1, yb - 0.1):
        m.box(cx0 - 0.1, cx1 + 0.1, y - 0.09, y + 0.09, 5.38, 5.55, WARMW)
        m.box(cx0, cx1, y - 0.07, y + 0.07, 4.1, 4.22, WARMW)
    rng = random.Random(4)
    for k in range(12):  # bakso balls stacked right behind the low glass
        i, row = (k, 0) if k < 6 else (k - 6, 1) if k < 11 else (2, 2)
        m.blob((-2.45 + 0.44 * i + 0.22 * row, -0.75, 3.92 + 0.36 * row), 0.3, F_CREAM)
    for x, z in ((0.15, 3.9), (0.55, 3.95), (0.34, 4.35)):
        m.blob((x, -0.7, z), 0.36, F_FRUIT, (1.2, 1, 0.75), 0.3, rng)
    for i in range(5):  # noodle bundles and greens hanging from the top rail
        x = -2.35 + i * 0.7
        m.beam((x, yf + 0.3, 5.4), (x, yf + 0.3, 5.15), 0.05, IRON)
        m.blob((x, yf + 0.3, 4.98), 0.18, (F_CREAM if i % 2 else GREEN), (1.1, 0.8, 1.5), 0.2, rng)
    # pot with lid, bottles and bowls on the right
    m.lathe((1.95, 0.0, 3.65), [(0, 0.8), (0.95, 0.85), (1.05, 0.92)], CHROME, 11)
    m.lathe((1.95, 0.0, 4.7), [(0, 0.9), (0.3, 0.5), (0.38, 0.12), (0.55, 0.16)], CHROME, 11)
    for k, t in enumerate((RED, GREEN, KOPI)):
        m.lathe((1.3 + 0.45 * k, -1.02, 3.65), [(0, 0.17), (0.6, 0.17), (0.72, 0.07), (0.9, 0.09)], t, 6)
    for x in (1.3, 1.75):
        m.lathe((x, 1.0, 3.65), [(0, 0.22), (0.3, 0.4)], WHITE, 8)
    # roof posts, striped gable roof, scalloped edge, board
    for x in (-2.85, 2.85):
        for y in (yf + 0.1, yb - 0.1):
            m.box(x - 0.09, x + 0.09, y - 0.09, y + 0.09, 3.65, 6.2, IRON, skip="du")
    n = 10
    for i in range(n):
        a, b = -3.45 + 6.9 * i / n, -3.45 + 6.9 * (i + 1) / n
        tile = RED if i % 2 == 0 else WHITE
        for s in (-1, 1):
            q = [V(a, s * 1.9, 6.05), V(b, s * 1.9, 6.05), V(b, 0, 7.0), V(a, 0, 7.0)]
            m.out(q, tile, (0, s, 1))
            m.out([p - V(0, 0, 0.08) for p in q], tile, (0, -s, -1))
            m.tri2((a, s * 1.9, 6.05), ((a + b) / 2, s * 1.93, 5.65), (b, s * 1.9, 6.05), tile)
    for s in (-1, 1):
        m.out([V(s * 3.45, -1.9, 6.05), V(s * 3.45, 1.9, 6.05), V(s * 3.45, 0, 7.0)], GREEN, (s, 0, 0))
        m.out([V(s * 3.4, -1.9, 6.05), V(s * 3.4, 1.9, 6.05), V(s * 3.4, 0, 7.0)], GREEN, (-s, 0, 0))
    m.beam((-3.5, 0, 7.02), (3.5, 0, 7.02), 0.18, WARMW)
    m.box(-2.3, 2.3, -2.12, -1.95, 5.42, 6.32, DARKW, 4.0)
    m.box(-2.12, 2.12, -2.17, -2.12, 5.54, 6.2, SIGN, fit="f", skip="b")
    for x in (-1.9, 1.9):
        m.beam((x, -1.2, 5.5), (x, -2.0, 6.0), 0.12, IRON)
    sign(item, 0, -2.19, 5.87, 4.1, 0.64)
    # wheels, axle, front leg and push handle
    for s in (-1, 1):
        y = s * 1.55
        m.torus((-0.9, y, 1.31), 1.14, 0.17, RUBBER, "y", 16, 4)
        m.torus((-0.9, y, 1.31), 0.92, 0.08, CHROME, "y", 14, 3)
        for k in range(4):
            a = math.pi * k / 4
            m.beam((-0.9 - 0.94 * math.cos(a), y, 1.31 - 0.94 * math.sin(a)), (-0.9 + 0.94 * math.cos(a), y, 1.31 + 0.94 * math.sin(a)), 0.08, CHROME)
        m.blob((-0.9, y, 1.31), 0.22, RED)
        m.box(2.2, 2.45, s * 0.95 - 0.12, s * 0.95 + 0.12, 0, 1.5, WARMW, skip="d")
        m.beam((2.6, s * 1.05, 3.0), (3.55, s * 1.05, 3.35), 0.18, WARMW)
    m.beam((-0.9, -1.55, 1.31), (-0.9, 1.55, 1.31), 0.16, IRON)
    m.tube([(3.55, -1.2, 3.35), (3.55, 1.2, 3.35)], 0.13, DARKW, 6)
    collide(item, x0 - 0.1, x1 + 0.1, -1.75, 1.75, 0, 3.65, "cart")
    collide(item, x0, x1, yf, yb, 3.65, 5.55, "case")
    return [(item, m)]


# ---------------------------------------------------------------------------------------------
def make_object(name, mesh, mats, coll):
    me = bpy.data.meshes.new(name)
    me.from_pydata(mesh.v, [], mesh.f)
    layer = me.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", [c for f in mesh.uv for uv in f for c in uv])
    used = sorted(set(mesh.mat))
    for i in used:
        me.materials.append(mats[i])
    me.polygons.foreach_set("material_index", [used.index(i) for i in mesh.mat])
    me.update()
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


ITEMS = [
    (markas, 6000), (saung, 2000), (penunjuk, 2000), (petak, 350), (petak_liar, 350), (patok, 2000),
    (pisang2, 1500), (ayam_jago, 2000), (ayam_betina, 2000), (pot_bunga, 2000), (pagar_hidup, 2000),
    (lambda: rumput("a"), 160), (lambda: rumput("b"), 160), (gawang, 900), (pasar_samping, 6000), (meja, 2000),
    (kandang, 2000), (gerobak, 2000),
]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mats = [make_atlas("bangunan", atlas_bangunan()), make_atlas("alam", atlas_alam())]
    for fn, limit in ITEMS:
        parts = fn()
        # one mesh per item where sensible: fold the dressing halves into their shell
        if len(parts) == 2 and parts[1][0] == parts[0][0] + "_isi":
            parts[0][1].append(parts[1][1], lambda p: p)
            parts = parts[:1]
        coll = bpy.data.collections.new(parts[0][0])
        bpy.context.scene.collection.children.link(coll)
        total = 0
        for name, mesh in parts:
            total += mesh.tris()
            ob = make_object(name, mesh, mats, coll)
            lo = [round(min(p[i] for p in mesh.v), 2) for i in range(3)]
            hi = [round(max(p[i] for p in mesh.v), 2) for i in range(3)]
            print(f"ITEM {name} tris={mesh.tris()} min={lo} max={hi} mats={len(set(mesh.mat))}")
            if name == "penunjuk_papan":
                ob.location = (0, 0, 8.6)
                for n, z in ((2, 6.2), (3, 3.9)):
                    o2 = bpy.data.objects.new(f"penunjuk_papan_{n}", ob.data)
                    o2.location = (0, 0, z)
                    coll.objects.link(o2)
                    total += mesh.tris()
        print(f"TOTAL {parts[0][0]} {total} limit={limit} {'OVER' if total > limit else 'ok'}")
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin",
                   "signs": SIGNS, "colliders": COLLIDERS}, f, indent=1)
    blend = os.path.join(HERE, "village_set2.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "village_set2.glb"), export_format="GLB",
                              export_cameras=False, export_lights=False)


main()
