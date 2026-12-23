"""Build the Juragan Desa village set 3 (garden soil, cassava, pos ronda, gapura, pasar side, ...).

    blender --background --factory-startup --python assets/village_set3/build_village_set3.py

Writes textures/desa3.png, village_set3.blend, village_set3.glb and boxes.json.
Every object is one mesh with one material; all share one 2048 px atlas (8 x 8 cells of 256 px).
1 Blender unit = 1 stud, ground z = 0, front faces -Y, origin = centre of the base.
The mesh builder and most texture painters are reused from assets/village_set2.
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
globals().update({k: v for k, v in S2.items() if not k.startswith("__") and k not in ("HERE", "TEX", "ATLAS", "main")})

TEX = os.path.join(HERE, "textures")
ATLAS = 2048


def rect(tile):
    """int = atlas cell 0-63; T = set 2 'alam' cells (16 + i); (cell, q) = one of 16 swatches."""
    base, q = 0, None
    if isinstance(tile, T):
        base = 16
        q = tile[1] if len(tile) > 1 else None
        tile = tile[0]
    elif isinstance(tile, tuple):
        tile, q = tile
    r, c = divmod(tile + base, 8)
    u0, v0, s = c / 8, r / 8, 1 / 8
    if q is not None:
        s /= 4
        u0 += (q % 4) * s
        v0 += (q // 4) * s
    pad = 3 / ATLAS
    return 0, u0 + pad, v0 + pad, s - 2 * pad, s - 2 * pad


S2["rect"] = rect

# ---------------------------------------------------------------------------------------------
# New cells
# ---------------------------------------------------------------------------------------------
(PETAK, P_CREAM, P_MINT, P_SKY, P_OCHRE, DOOR_A, DOOR_B, ROSTER, SP_YELLOW, SP_GREEN, SP_WHITE, BRICK, PAINTED,
 CLEAF, MAP, RBOARD, TUBER, KBARK, KLEAF, CLOD, SHOP, P_WHITE, P_RED, TVSCR, MAT, P_PINK, GEDEK, CSTEM) = range(32, 60)


def petak_top():
    """Top-down 6 x 6 studs of hoed earth: five wavy rows, moist furrows, rounded clods, no lines."""
    u, v = grid()
    warp = 0.42 * (fbm(5, 7, 301) - 0.5) + 0.2 * (fbm(18, 18, 302, 2) - 0.5)
    crest = 0.5 - 0.5 * np.cos((v + warp * 0.4) * 5 * TAU)
    g = mix(paint("5a3926"), paint("82573a"), step(0.0, 1.0, crest))
    g = mix(g, paint("4c3224"), step(0.55, 0.75, fbm(7, 7, 308)) * 0.45)
    g = g * (0.8 + 0.4 * fbm(14, 14, 303))[..., None]
    rng = np.random.default_rng(304)
    n = 22
    jit, tone = rng.random((n, n, 2)) * 0.8 + 0.1, rng.random((n, n))
    cx, cy = (u * n).astype(int), (v * n).astype(int)
    d1, t = np.full(u.shape, 9.0), np.zeros(u.shape)
    lx, ly = np.zeros(u.shape), np.zeros(u.shape)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            gx, gy = (cx + ox) % n, (cy + oy) % n
            dx = u * n - (cx + ox + jit[gy, gx, 0])
            dy = v * n - (cy + oy + jit[gy, gx, 1])
            d = np.hypot(dx, dy) + 0.5 * tone[gy, gx]
            near = d < d1
            t, lx, ly = np.where(near, tone[gy, gx], t), np.where(near, dx, lx), np.where(near, dy, ly)
            d1 = np.where(near, d, d1)
    clod = (1 - step(0.55, 0.95, d1)) * (0.35 + 0.65 * step(0.3, 0.8, t))
    light = np.clip(0.5 + (ly * 0.9 - lx * 0.5), 0, 1)
    g = mix(g, mix(paint("5a3a27"), paint("a77a50"), light), clod * (0.35 + 0.55 * crest))
    return mix(g, paint("b9925f"), step(0.72, 0.8, fbm(96, 96, 305, 2)) * 0.45 * crest)


def clod_tex():
    return paint("7d5236", (0.78 + 0.45 * fbm(12, 12, 306)) * (0.9 + 0.2 * fbm(48, 48, 307, 2)))


def wall_paint(h, seed, peel=0.5):
    """Sun-faded painted plaster: chalky blotches, rain streaks, peeled patches."""
    u, v = grid()
    g = paint(h, (0.94 + 0.1 * fbm(20, 20, seed)) * (0.93 + 0.12 * fbm(3, 3, seed + 1)))
    g = mix(g, paint("efe9da"), step(0.55, 0.8, fbm(5, 4, seed + 2)) * 0.35)
    g = mix(g, paint("8c7a62"), step(0.55, 0.8, fbm(24, 2, seed + 3)) * step(0.3, 1.0, v) * 0.22)
    g = mix(g, paint("bfae92"), step(0.7, 0.74, fbm(9, 9, seed + 4)) * peel)
    return g


def rolling(h, seed):
    u, v = grid()
    sl = (v * 18) % 1
    g = paint(h, 0.78 + 0.34 * np.sin(np.pi * sl) + 0.12 * (fbm(3, 8, seed) - 0.5))
    g = mix(g, paint("4a4644"), (sl < 0.08) * 0.55)
    g = mix(g, paint("96603a"), step(0.62, 0.8, fbm(20, 4, seed + 1) + 0.25 * (0.3 - v)) * 0.6)
    g = mix(g, paint("d8d4c8"), ((np.abs(u - 0.5) < 0.05) & (np.abs(v - 0.1) < 0.025)) * 1.0)
    return g


def roster():
    """2 x 2 ventilation blocks with a four-petal cut-out."""
    u, v = grid()
    a, b = (u * 2) % 1 - 0.5, (v * 2) % 1 - 0.5
    g = paint("e9e0c8", 0.92 + 0.14 * fbm(20, 20, 320))
    r = np.hypot(a, b)
    petal = np.zeros(u.shape, bool)
    for px, py in ((0.2, 0.2), (-0.2, 0.2), (0.2, -0.2), (-0.2, -0.2)):
        petal |= np.hypot(a - px, b - py) < 0.165
    petal |= r < 0.09
    g = mix(g, paint("5a4c40"), petal * 1.0)
    edge = np.maximum(np.abs(a), np.abs(b))
    return mix(g, paint("a8987c"), step(0.44, 0.48, edge) * 0.9)


def spanduk(bg, stripe, seed):
    u, v = grid()
    g = paint(bg, 0.94 + 0.1 * np.sin(u * 19 + fbm(3, 3, seed) * 6) * (0.3 + 0.7 * (1 - v)) + 0.1 * (fbm(8, 8, seed + 1) - 0.5))
    g = mix(g, paint(stripe), ((np.abs(v - 0.1) < 0.045) | (np.abs(v - 0.9) < 0.045)) * 1.0)
    eye = (np.minimum(u, 1 - u) - 0.04) ** 2 + (np.minimum(v, 1 - v) - 0.14) ** 2 < 0.02**2
    return mix(g, paint("8a8a86"), eye * 1.0)


def brick():
    u, v = grid()
    row = np.floor(v * 8)
    tu = (u * 4 + 0.5 * (row % 2)) % 1
    tone = np.random.default_rng(330).random((9, 5))[row.astype(int), (u * 4).astype(int)]
    g = paint("b4563a", 0.82 + 0.34 * tone + 0.22 * (fbm(24, 24, 331) - 0.5))
    mortar = (((v * 8) % 1) < 0.12) | (tu < 0.045)
    return mix(g, paint("d9cbb0"), mortar * 0.9)


def painted():
    """Becak side art: sunset over sawah, a volcano, scalloped frame."""
    u, v = grid()
    g = mix(paint("f0a93a"), paint("4f9ccf"), step(0.4, 0.95, v))
    g = mix(g, paint("f7df6a"), (np.hypot(u - 0.7, v - 0.62) < 0.14) * 1.0)
    peak = 0.72 - np.abs(u - 0.36) * 1.1
    g = mix(g, paint("3f6f86"), (v < peak) * 1.0)
    g = mix(g, paint("eef0e6"), ((v < peak) & (v > 0.62)) * 1.0)
    hill = 0.36 + 0.05 * np.sin(u * 9)
    g = mix(g, paint("5c9a3c"), (v < hill) * 1.0)
    g = mix(g, paint("b9c84a"), ((v < hill - 0.08) & (((v + 0.03 * np.sin(u * 7)) * 16) % 1 < 0.4)) * 1.0)
    edge = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    g = mix(g, paint("c9372b"), (edge < 0.09) * 1.0)
    dot = np.hypot((u * 10) % 1 - 0.5, (v * 10) % 1 - 0.5) < 0.22
    return mix(g, paint("f4e7c0"), (dot & (edge < 0.08)) * 1.0)


def village_map():
    u, v = grid()
    g = paint("eadfbe", 0.95 + 0.1 * fbm(8, 8, 340))
    g = mix(g, paint("a9c06a"), step(0.5, 0.56, fbm(4, 4, 341)) * 0.85)
    river = np.abs(v - 0.3 - 0.18 * np.sin(u * 5)) < 0.035
    g = mix(g, paint("5f9cc0"), river * 1.0)
    road = (np.abs(u - 0.45 - 0.08 * np.sin(v * 6)) < 0.02) | (np.abs(v - 0.62 - 0.05 * np.sin(u * 7)) < 0.02)
    g = mix(g, paint("8a7a68"), road * 1.0)
    for x, y in ((0.2, 0.75), (0.34, 0.7), (0.62, 0.76), (0.7, 0.5), (0.25, 0.5), (0.8, 0.68)):
        g = mix(g, paint("c14a32"), ((np.abs(u - x) < 0.035) & (np.abs(v - y) < 0.028)) * 1.0)
    edge = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    return mix(g, paint("7a5232"), (edge < 0.05) * 1.0)


def duty_board():
    u, v = grid()
    g = paint("f3f0e4", 0.96 + 0.07 * fbm(6, 6, 350))
    lines = (((v * 8) % 1 < 0.07) | (((u * 4) % 1 < 0.035))) & (v < 0.82)
    g = mix(g, paint("8894a0"), lines * 0.9)
    g = mix(g, paint("2f7049"), (v > 0.84) * 1.0)
    edge = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v))
    return mix(g, paint("7a5232"), (edge < 0.045) * 1.0)


def tuber():
    u, v = grid()
    g = paint("85502f", 0.8 + 0.36 * fbm(10, 10, 360) + 0.14 * np.sin(u * TAU))
    ring = (v * 9 + 0.6 * fbm(10, 4, 361)) % 1
    g = mix(g, paint("6e4426"), (1 - step(0.05, 0.2, ring)) * 0.7)
    return mix(g, paint("c89a68"), step(0.66, 0.76, fbm(20, 20, 362, 2)) * 0.6)


def kbark():
    u, v = grid()
    g = paint("b3a48c", 0.85 + 0.2 * fbm(16, 3, 370) + 0.14 * np.sin(u * TAU))
    ring = (v * 7 + 0.5 * fbm(8, 3, 371)) % 1
    g = mix(g, paint("84745e"), (1 - step(0.02, 0.08, ring)) * 0.25)
    return mix(g, paint("d6ccb4"), step(0.55, 0.8, fbm(3, 5, 372)) * 0.4)


def shop_back():
    """Inside of a kiosk: shaded wall, shelves of jars and packets, strings of sachets."""
    u, v = grid()
    g = paint("8a7058", 0.85 + 0.25 * fbm(5, 5, 380))
    rng = np.random.default_rng(381)
    cols = ["d4503a", "e8b83a", "4f9a5c", "4a88c0", "e9e2d0", "d9783a"]
    for row in range(2):
        base = 0.14 + row * 0.27
        x = 0.07
        while x < 0.93:
            c = cols[rng.integers(len(cols))]
            r = rng.uniform(0.045, 0.065)
            jar = (np.abs(u - x) < r) & (v > base) & (v < base + 0.12)
            jar |= ((u - x) / r) ** 2 + ((v - base - 0.12) / 0.035) ** 2 < 1
            g = mix(g, paint(c, 0.85 + 0.3 * fbm(20, 20, 382)), jar * 1.0)
            g = mix(g, paint("f1ead6"), ((np.abs(u - x) < r * 0.7) & (np.abs(v - base - 0.06) < 0.022)) * 1.0)
            g = mix(g, paint("c9372b"), ((np.abs(u - x) < r * 0.6) & (np.abs(v - base - 0.17) < 0.016)) * 1.0)
            x += 2 * r + rng.uniform(0.02, 0.06)
        g = mix(g, paint("b98a5a"), ((v > base - 0.035) & (v <= base)) * 1.0)
    for i in range(9):
        x = 0.06 + i * 0.11 + rng.uniform(-0.02, 0.02)
        c = cols[i % len(cols)]
        for k in range(int(rng.integers(3, 6))):
            y = 0.94 - k * 0.062
            g = mix(g, paint(c), ((np.abs(u - x - 0.006 * (k % 2)) < 0.034) & (np.abs(v - y) < 0.026)) * 1.0)
    return g


def tv_screen():
    u, v = grid()
    g = mix(paint("5f8fb4"), paint("bfe0e8"), step(0.3, 0.9, v))
    g = mix(g, paint("4f9a4a"), (v < 0.34 + 0.04 * np.sin(u * 11)) * 1.0)
    for x, c in ((0.3, "d4503a"), (0.55, "f4f0e0"), (0.72, "e8b83a")):
        g = mix(g, paint(c), (((u - x) / 0.06) ** 2 + ((v - 0.38) / 0.14) ** 2 < 1) * 1.0)
        g = mix(g, paint("d9a57a"), (np.hypot(u - x, v - 0.56) < 0.05) * 1.0)
    return mix(g, paint("eef6f8"), ((u + v > 1.45) & (u + v < 1.6)) * 0.35)


def mat_tex():
    u, v = grid()
    g = anyaman("d9b878", "c29a58", 390, 14)
    stripe = (np.abs(v - 0.22) < 0.045) | (np.abs(v - 0.78) < 0.045)
    g = mix(g, paint("b2402e"), stripe * 0.85)
    return mix(g, paint("3f7356"), ((np.abs(v - 0.32) < 0.025) | (np.abs(v - 0.68) < 0.025)) * 0.85)


def cleaf():
    """One cassava lobe: u across (midrib 0.5), v base to tip."""
    g = bleaf("3f7d2a", "9cc044", 395, 7)
    return g


def cstem():
    u, v = grid()
    g = paint("a48a62", 0.82 + 0.25 * fbm(14, 3, 396) + 0.14 * np.sin(u * TAU))
    ring = (v * 9 + 0.3 * fbm(8, 2, 397)) % 1
    return mix(g, paint("725c3c"), (1 - step(0.04, 0.18, ring)) * 0.8)


def plain_burlap():
    u, v = grid()
    weave = 0.5 + 0.25 * np.sin(u * 30 * TAU) + 0.25 * np.sin(v * 30 * TAU)
    g = paint("d2b47e", 0.86 + 0.2 * weave + 0.22 * (fbm(5, 5, 81) - 0.5))
    return mix(g, paint("a88a5c"), step(0.55, 0.8, fbm(4, 4, 82)) * 0.5)


def make_atlas3():
    cells = atlas_bangunan() + atlas_alam()
    cells[BURLAP] = plain_burlap()
    cells += [np.ones((CELL, CELL, 3))] * (32 - len(cells))
    cells += [
        petak_top(), wall_paint("eeddb0", 410), wall_paint("a9d6bd", 420), wall_paint("a5cbdc", 430),
        wall_paint("e0a94e", 440), rolling("9aa6a4", 450), rolling("5b8aa8", 460), roster(),
        spanduk("eabf3a", "b23a28", 470), spanduk("3f8a58", "f0e4b8", 480), spanduk("eee9da", "2f6ea8", 490), brick(),
        painted(), cleaf(), village_map(), duty_board(), tuber(), kbark(), bleaf("3a6e2a", "8fb44a", 498, 16),
        clod_tex(), shop_back(), wall_paint("f1ece0", 500, 0.25), wall_paint("c03a2c", 510, 0.3), tv_screen(),
        mat_tex(), wall_paint("e3a9a0", 520), anyaman("d0ab6c", "b89258", 530, 12), cstem(),
    ]
    assert len(cells) <= 64
    img = np.ones((ATLAS, ATLAS, 4))
    for i, cell in enumerate(cells):
        r, c = divmod(i, 8)
        img[r * CELL : (r + 1) * CELL, c * CELL : (c + 1) * CELL, :3] = np.clip(cell, 46 / 255, 1)
    os.makedirs(TEX, exist_ok=True)
    bim = bpy.data.images.new("desa3", ATLAS, ATLAS, alpha=False)
    bim.pixels.foreach_set(img.astype(np.float32).ravel())
    bim.filepath_raw = os.path.join(TEX, "desa3.png")
    bim.file_format = "PNG"
    bim.save()
    bim.pack()
    mat = bpy.data.materials.new("VS3_desa")
    mat.use_nodes = True
    mat.use_backface_culling = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.85
    bsdf.inputs["Specular IOR Level"].default_value = 0.2
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bim
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


BOARDS = []  # extra blank boards (not the main sign)
UNIT = [(0, 0), (1, 0), (1, 1), (0, 1)]


def card(m, pts, tile, normal, uvs=UNIT):
    """One textured quad facing `normal`, the whole cell stretched over it (pts ccw: bl br tr tl)."""
    pts = [V(*p) for p in pts]
    if (pts[1] - pts[0]).cross(pts[2] - pts[0]).dot(V(*normal)) < 0:
        pts = [pts[1], pts[0], pts[3], pts[2]]
    m.raw(pts, uvs, tile)


def front_card(m, x0, x1, y, z0, z1, tile):
    card(m, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], tile, (0, -1, 0))


def side_card(m, x, y0, y1, z0, z1, tile, s=1):
    a, b = (y0, y1) if s > 0 else (y1, y0)
    card(m, [(x, a, z0), (x, b, z0), (x, b, z1), (x, a, z1)], tile, (s, 0, 0))


def both(m, pts, tile, uvs):
    pts = [V(*p) for p in pts]
    n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
    if n.length < 1e-9:
        return
    n = n.normalized() * 0.012
    m.raw(pts, uvs, tile)
    m.raw([p - n for p in pts[::-1]], uvs[::-1], tile)


# ---------------------------------------------------------------------------------------------
# 1. petak
# ---------------------------------------------------------------------------------------------
def petak():
    m = Mesh()
    rng = random.Random(8)
    nx, ny = 8, 15
    P = []
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            x, y = -2.82 + 5.64 * i / nx, -2.82 + 5.64 * j / ny
            edge_x, edge_y = i in (0, nx), j in (0, ny)
            if not edge_x:
                x += rng.uniform(-0.22, 0.22)
            if not edge_y:
                y += rng.uniform(-0.09, 0.09) + 0.07 * math.sin(i * 1.9 + j // 3 * 2.6)
            crest = (0.0, 0.8, 1.0)[j % 3]
            z = 0.13 + 0.24 * crest * rng.uniform(0.55, 1.05) + rng.uniform(-0.025, 0.035)
            if edge_x or edge_y:
                z = 0.1 + 0.07 * crest * rng.random()
            row.append(V(x, y, z))
        P.append(row)

    def uv(p):
        return ((p.x + 3) / 6, (p.y + 3) / 6)

    for j in range(ny):
        for i in range(nx):
            q = [P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]]
            tris = ((0, 1, 2), (0, 2, 3)) if (i + j) % 2 else ((0, 1, 3), (1, 2, 3))
            for t in tris:
                m.raw([q[k] for k in t], [uv(q[k]) for k in t], PETAK)
    ring = [P[0][i] for i in range(nx)] + [P[j][nx] for j in range(ny)] + [P[ny][i] for i in range(nx, 0, -1)] + [P[j][0] for j in range(ny, 0, -1)]

    def low(p):
        return V(max(-3, min(3, p.x * 1.064)), max(-3, min(3, p.y * 1.064)), 0.0)

    for k, a in enumerate(ring):
        b = ring[(k + 1) % len(ring)]
        m.out([a, b, low(b), low(a)], PETAK, (a.x + b.x, a.y + b.y, 1.0), uvs=[uv(a), uv(b), uv(low(b)), uv(low(a))])
    for k in range(16):  # rounded clods sitting on the crests
        r = k % 5
        x = -2.4 + 4.8 * ((k * 0.618 + 0.1) % 1)
        y = -2.82 + 5.64 * (r + 0.55) / 5 + rng.uniform(-0.28, 0.28)
        s = rng.uniform(0.15, 0.25)
        a = [V(x + s * math.cos(t), y + s * math.sin(t), 0.27) for t in (k, k + 2.1, k + 4.2)]
        top = V(x + 0.03, y, 0.3 + s * 0.7)
        for i in range(3):
            m.raw([a[i], a[(i + 1) % 3], top], [(0.1, 0.1), (0.5, 0.1), (0.3, 0.6)], CLOD)
    return m


# ---------------------------------------------------------------------------------------------
# 2. singkong
# ---------------------------------------------------------------------------------------------
def lobes(m, rng, c, facing, radius, n=6, tile=CLEAF):
    """Palmate leaf: n broad lobes fanned round the petiole tip, tilted to `facing`."""
    up = V(*facing).normalized()
    a = up.orthogonal().normalized()
    b = up.cross(a)
    c = V(*c)
    start = rng.uniform(0, TAU)
    for i in range(n):
        t = start + TAU * i / n + rng.uniform(-0.12, 0.12)
        d = a * math.cos(t) + b * math.sin(t)
        s = up.cross(d)
        ln = radius * rng.uniform(0.82, 1.12)
        mid = c + d * ln * 0.58 + up * 0.04
        tip = c + d * ln - up * ln * 0.28
        w = ln * 0.22
        both(m, [c, mid - s * w, tip, mid + s * w], tile, [(0.5, 0), (1, 0.55), (0.5, 1), (0, 0.55)])


def cassava(m, rng, x, y, height, leaves, leaf_r, tubers):
    fork = V(x + rng.uniform(-0.1, 0.1), y + rng.uniform(-0.1, 0.1), height * 0.34)
    m.tube([(x, y, 0.1), fork], [0.2, 0.15], CSTEM, 5, vlen=2.5, cap=False)
    tops = []
    for k in range(3):
        a = TAU * k / 3 + x * 1.7 + y
        top = V(x + 0.5 * math.cos(a), y + 0.5 * math.sin(a), height * rng.uniform(0.8, 0.9))
        m.tube([fork, top], [0.12, 0.06], CSTEM, 3, vlen=2.5, cap=False)
        tops.append(top)
    for i in range(leaves):
        a = i * 2.39996 + x
        t = i / max(1, leaves - 1)  # 0 = low and wide, 1 = crown
        top = tops[i % 3]
        z = height * (0.4 + 0.58 * t) + rng.uniform(-0.15, 0.15)
        reach = leaf_r * (0.95 - 0.7 * t * t) * rng.uniform(0.8, 1.15)
        root = fork.lerp(top, max(0.05, min(1, (z - fork.z) / (top.z - fork.z))))
        end = V(top.x + math.cos(a) * reach, top.y + math.sin(a) * reach, z)
        side = V(-math.sin(a), math.cos(a), 0) * 0.075
        both(m, [root - side, end, root + side], F_COMB, [(0.2, 0.2), (0.8, 0.5), (0.2, 0.8)])
        lobes(m, rng, end, (math.cos(a) * (0.6 - 0.5 * t), math.sin(a) * (0.6 - 0.5 * t) - 0.15, 1), leaf_r * (1.05 - 0.25 * t), 6)
    if tubers:
        for a, ln, rad in ((-math.pi / 2 - 1.0, 1.45, 0.27), (-math.pi / 2 + 0.05, 1.7, 0.33), (-math.pi / 2 + 1.05, 1.4, 0.26)):
            d = V(math.cos(a), math.sin(a), 0)
            base = V(x, y, 0.48) + d * 0.12
            base = base - V(0, 0, 0.08)
            path = [base, base + d * ln * 0.34 + V(0, 0, 0.1), base + d * ln * 0.66, base + d * ln - V(0, 0, 0.18),
                    base + d * ln * 1.18 - V(0, 0, 0.26)]
            m.tube(path, [rad * 0.3, rad * 1.12, rad * 0.86, rad * 0.34, 0.025], TUBER, 7, vlen=3.0, cap=False)


def fit_plot(m, half, height):
    mx = max(max(abs(p.x), abs(p.y)) for p in m.v)
    k = min(1.0, half / mx)
    top = max(p.z for p in m.v)
    for p in m.v:
        p.x *= k
        p.y *= k
        p.z *= height / top


SPOTS = ((-1.45, -1.25), (1.45, -1.25), (0.0, 0.15), (-1.45, 1.5), (1.45, 1.5))


def singkong():
    m = Mesh()
    rng = random.Random(12)
    for i, (x, y) in enumerate(SPOTS):
        cassava(m, rng, x, y, (4.6, 4.8, 5.4, 5.2, 5.0)[i], (15, 15, 17, 15, 15)[i], 1.08, True)
    fit_plot(m, 2.8, 5.2)
    return m


def singkong_tumbuh():
    m = Mesh()
    rng = random.Random(19)
    for i, (x, y) in enumerate(SPOTS):
        cassava(m, rng, x, y, 2.8 + 0.2 * (i % 2), 7, 0.82, False)
    fit_plot(m, 2.7, 3.0)
    return m


# ---------------------------------------------------------------------------------------------
# 3. obor
# ---------------------------------------------------------------------------------------------
def obor():
    m = Mesh()
    rng = random.Random(2)
    m.lathe((0, 0, 0), [(0, 0.75), (0.45, 0.66), (0.62, 0.42)], BATU, 8, wobble=0.1, rng=rng, urep=2)
    m.tube([(0, 0, 0.5), (0, 0, 5.2)], [0.27, 0.23], BAMBOO, 7, vlen=2.4, cap=False)
    for z in (1.0, 4.95):
        m.lathe((0, 0, z), [(0, 0.3), (0.22, 0.3)], P_RED, 7, cap=False)
    m.lathe((0, 0, 5.15), [(0, 0.26), (0.35, 0.5), (0.95, 0.72), (1.2, 0.66)], GEDEK, 8, cap=False, urep=2)
    for i in range(4):
        a = TAU * i / 4 + 0.4
        m.beam((0.3 * math.cos(a), 0.3 * math.sin(a), 5.2), (0.74 * math.cos(a), 0.74 * math.sin(a), 6.4), 0.12, DARKW, skip="")
    m.torus((0, 0, 6.38), 0.68, 0.09, BAMBOO, n=8, m=4)
    m.lathe((0, 0, 6.15), [(0, 0.46), (0.02, 0.0)], KOPI, 8, cap=False)
    m.lathe((0, 0, 6.18), [(0, 0.24), (0.3, 0.42), (0.75, 0.24), (1.2, 0.02)], F_ORANGE, 6, cap=False)
    m.lathe((0, -0.06, 6.3), [(0, 0.2), (0.28, 0.32), (0.85, 0.02)], F_CHICK, 5, cap=False)
    return m


# ---------------------------------------------------------------------------------------------
# 4. pos_ronda
# ---------------------------------------------------------------------------------------------
def hip_roof(m, ex, ey, ez, rx, rz, cell=5.0, thick=0.45):
    e = [V(-ex, -ey, ez), V(ex, -ey, ez), V(ex, ey, ez), V(-ex, ey, ez)]
    a, b = V(-rx, 0, rz), V(rx, 0, rz)
    for face, n in (([e[0], e[1], b, a], (0, -1, 1)), ([e[1], e[2], b], (1, 0, 1)), ([e[2], e[3], a, b], (0, 1, 1)), ([e[3], e[0], a], (-1, 0, 1))):
        m.out(face, GENTENG, n, cell=cell)
    for i in range(4):
        p, q = e[i], e[(i + 1) % 4]
        d = V(0, 0, thick)
        mid = (p + q) / 2
        m.out([p - d, q - d, q, p], P_WHITE, (mid.x, mid.y, 0), cell=8)
        m.out([p - d * 1.02, q - d * 1.02, q - d * 1.8, p - d * 1.8], GREEN, (mid.x, mid.y, 0), uvs=UNIT)
    m.out([v - V(0, 0, thick) for v in e], OLDW, (0, 0, -1), cell=9.0)
    lift = V(0, 0, 0.2)
    for p, q in ((a, b), (e[0], a), (e[3], a), (e[1], b), (e[2], b)):
        m.tube([p + lift, q + lift], 0.42, TERRA, 5, vlen=4)
    for p, s in ((a, -1), (b, 1)):
        m.lathe((p.x, 0, p.z + 0.3), [(0, 0.55), (0.45, 0.4), (1.0, 0.05)], TERRA, 6, cap=False)


def bars(m, x0, x1, y0, y1, z0, z1, gap=0.95, r=0.14):
    n = max(1, round(math.hypot(x1 - x0, y1 - y0) / gap))
    for i in range(n + 1):
        x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
        m.tube([(x, y, z0), (x, y, z1)], r, IRON, 4, vlen=9, cap=False)
    for z in (z0 + 0.15, z0 + (z1 - z0) * 0.62, z1 - 0.15):
        m.beam((x0, y0, z), (x1, y1, z), 0.36, DARKW)


def bench(m, x, y, z, length, back=True):
    for k in (-0.55, 0.05, 0.65):
        m.box(x + k - 0.27, x + k + 0.27, y - length / 2, y + length / 2, z + 1.45, z + 1.7, WARMW, 5.0)
    for yy in (y - length / 2 + 0.4, y + length / 2 - 0.4):
        for xx in (x - 0.65, x + 0.65):
            m.box(xx - 0.14, xx + 0.14, yy - 0.14, yy + 0.14, z, z + 1.45, DARKW, skip="du")
        if back:
            m.box(x - 0.95, x - 0.75, yy - 0.12, yy + 0.12, z, z + 3.2, DARKW, skip="d")
    if back:
        m.box(x - 0.92, x - 0.72, y - length / 2, y + length / 2, z + 2.5, z + 3.1, WARMW, 5.0)


def pos_ronda():
    m = Mesh()
    item = "pos_ronda"
    rng = random.Random(31)
    PX, YF, YB, FZ = 15.6, -8.4, 9.8, 1.2
    # platform: plastered plinth with merah-putih band, plank floor with a timber lip
    m.box(-PX, PX, YF, YB, 0, 0.45, BATU, 4.0, skip="du")
    m.box(-PX + 0.1, PX - 0.1, YF + 0.1, YB - 0.1, 0.45, 0.95, P_WHITE, 8.0, skip="du")
    m.box(-PX - 0.15, PX + 0.15, YF - 0.15, YB + 0.15, 0.93, FZ, DARKW, 8.0, skip="du")
    for k in range(10):
        y0, y1 = YF - 0.15 + k * (YB - YF + 0.3) / 10, YF - 0.15 + (k + 1) * (YB - YF + 0.3) / 10
        m.poly([(-PX - 0.15, y0, FZ), (PX + 0.15, y0, FZ), (PX + 0.15, y1, FZ), (-PX - 0.15, y1, FZ)], WARMW, 9.0 + 0.7 * (k % 3))
    front_card(m, -PX + 0.1, PX - 0.1, YF + 0.06, 0.62, 0.86, P_RED)
    collide(item, -PX - 0.15, PX + 0.15, YF - 0.15, YB + 0.15, 0, FZ, "platform")
    for y0, y1, z, name in ((-10.7, -9.55, 0.4, "step_1"), (-9.55, YF - 0.1, 0.8, "step_2")):
        m.box(-8.0, 1.0, y0, y1, 0, z, BATU, 4.0, skip="db")
        m.box(-8.1, 1.1, y0 - 0.08, y1, z, z + 0.04, P_WHITE, 9.0, skip="d")
        collide(item, -8.1, 1.1, y0, y1, 0, z, name)
    # posts and frame
    top = 12.3
    for x in (-15.0, -9.6, 5.6, 15.0):
        for y in (YF + 0.5, YB - 0.5):
            m.box(x - 0.38, x + 0.38, y - 0.38, y + 0.38, FZ + 0.7, top, DARKW, (3, 9), skip="du")
            m.box(x - 0.58, x + 0.58, y - 0.58, y + 0.58, FZ, FZ + 0.7, BATU, 3.0, skip="d", top=0.8)
            collide(item, x - 0.4, x + 0.4, y - 0.4, y + 0.4, FZ, top, "post")
    for y in (YF + 0.5, YB - 0.5):
        m.box(-15.8, 15.8, y - 0.3, y + 0.3, top - 0.7, top, WARMW, 8.0)
    for x in (-15.0, 15.0):
        m.box(x - 0.3, x + 0.3, YF + 0.5, YB - 0.5, top - 0.7, top, WARMW, 8.0, skip="fb")
    for x, s in ((-15.0, 1), (-9.6, -1), (-9.6, 1), (5.6, -1), (5.6, 1), (15.0, -1)):
        m.beam((x, YF + 0.5, top - 2.1), (x + s * 1.4, YF + 0.5, top - 0.6), 0.28, WARMW)
    hip_roof(m, 17.0, 11.0, 13.0, 7.5, 18.3)
    for x in (-15.0, -9.6, 5.6, 15.0):  # short struts so the roof sits on the frame
        for y in (YF + 0.5, YB - 0.5):
            m.box(x - 0.22, x + 0.22, y - 0.22, y + 0.22, top, 12.62, DARKW, skip="du")

    def gedek(x0, x1, y0, y1, z1):
        m.box(x0, x1, y0, y1, FZ, z1, GEDEK, 4.5, skip="d")
        m.box(x0 - 0.1, x1 + 0.1, y0 - 0.1, y1 + 0.1, z1, z1 + 0.3, DARKW, 8.0, skip="d")
        collide(item, x0, x1, y0, y1, FZ, z1 + 0.3, "wall")

    # half walls; the back bay behind the TV and boards goes higher
    gedek(-15.0, -9.6, YB - 0.7, YB - 0.35, 5.6)
    gedek(-9.6, 5.6, YB - 0.7, YB - 0.35, 10.2)
    gedek(-15.25, -14.9, -2.0, YB - 0.7, 5.6)
    gedek(14.9, 15.25, -2.0, YB - 0.7, 5.6)
    # wall map and duty roster on the back wall
    for x0, x1, z0, z1, tile, name in ((-8.6, -3.4, 5.4, 9.4, MAP, "map"), (0.6, 4.8, 5.0, 9.4, RBOARD, "roster")):
        m.box(x0 - 0.2, x1 + 0.2, YB - 0.95, YB - 0.7, z0 - 0.2, z1 + 0.2, DARKW, 6.0, skip="b")
        front_card(m, x0, x1, YB - 0.99, z0, z1, tile)
        BOARDS.append({"item": item, "name": name, "centre": [round((x0 + x1) / 2, 2), round((z0 + z1) / 2, 2), round(-(YB - 1.0), 2)], "size": [x1 - x0, z1 - z0], "facing": "+Z"})
    # TV on a shelf
    m.box(-3.0, 0.4, YB - 2.0, YB - 0.7, 4.3, 4.6, WARMW, 4.0)
    for x in (-2.6, 0.0):
        m.beam((x, YB - 0.75, 3.2), (x, YB - 1.8, 4.35), 0.2, DARKW)
    m.box(-2.6, 0.0, YB - 1.9, YB - 0.9, 4.6, 6.8, RUBBER, skip="d")
    front_card(m, -2.38, -0.5, YB - 1.93, 4.9, 6.55, TVSCR)
    for z in (5.1, 5.55):
        m.box(-0.32, -0.12, YB - 2.0, YB - 1.9, z, z + 0.22, CHROME, skip="b")
    for s in (-1, 1):
        m.beam((-1.3, YB - 1.4, 6.8), (-1.3 + s * 1.0, YB - 1.4, 8.0), 0.09, CHROME)
    # mat with cards, coffee, snacks
    m.box(-7.6, 1.6, -5.0, 1.6, FZ, FZ + 0.1, RED, skip="du")
    card(m, [(-7.35, -4.75, FZ + 0.11), (1.35, -4.75, FZ + 0.11), (1.35, 1.35, FZ + 0.11), (-7.35, 1.35, FZ + 0.11)], MAT, (0, 0, 1))
    collide(item, -7.6, 1.6, -5.0, 1.6, FZ, FZ + 0.1, "mat")
    z = FZ + 0.12
    for k in range(9):
        x, y, a = rng.uniform(-4.6, -1.6), rng.uniform(-3.0, -0.4), rng.uniform(0, TAU)
        m.rbox((x, y, z + 0.04 + k * 0.004), (0.55, 0.85, 0.05), WHITE, a, skip="d")
        m.rbox((x, y, z + 0.075 + k * 0.004), (0.2, 0.2, 0.02), RED if k % 2 else RUBBER, a, skip="d")
    for x, y in ((-5.6, -3.2), (-0.6, -3.0), (-0.9, 0.2), (-5.4, 0.1)):
        glass_kopi(m, x, y, z, 1.7)
    m.lathe((0.4, -1.4, z), [(0, 0.8), (0.14, 1.0)], P_CREAM, 9)
    for k in range(5):
        a = TAU * k / 5
        m.blob((0.4 + 0.45 * math.cos(a), -1.4 + 0.45 * math.sin(a), z + 0.38), 0.32, FRIED, (1.3, 1, 0.7), 0.2, rng)
    for x, y, tile in ((-6.6, -1.4, GREEN), (-3.2, 0.7, RED), (-3.0, -4.2, BLUE)):  # cushions
        m.box(x - 0.8, x + 0.8, y - 0.55, y + 0.55, z, z + 0.45, tile, skip="d", top=0.8)
    bench(m, -13.6, 3.2, FZ, 7.5)
    collide(item, -14.6, -12.8, -0.6, 7.0, FZ, FZ + 1.7, "bench")
    # big kentongan on its own beam, front left
    kx, ky = -12.3, YF + 0.2
    for dx in (-0.45, 0.45):
        m.beam((kx + dx, ky, top - 0.7), (kx + dx * 0.6, ky, 9.0), 0.14, BURLAP)
    m.lathe((kx, ky, 3.4), [(0, 0.4), (0.3, 0.68), (1.0, 0.78), (4.6, 0.76), (5.2, 0.62), (5.6, 0.3)], WARMW, 9, urep=1)
    for zz in (4.3, 8.0):
        m.lathe((kx, ky, zz), [(0, 0.83), (0.35, 0.83)], P_RED, 9, cap=False)
    m.box(kx - 0.22, kx + 0.22, ky - 0.84, ky - 0.68, 5.0, 7.8, KOPI, skip="b")
    for zz in (5.0, 7.8):
        m.blob((kx, ky - 0.76, zz), 0.28, KOPI, (1.0, 0.45, 1.0))
    m.tube([(kx + 1.6, ky - 0.2, FZ), (kx + 1.25, ky - 0.1, 4.6)], 0.2, DARKW, 5, vlen=4)
    collide(item, kx - 1.2, kx + 1.2, ky - 1.2, ky + 1.2, 3.6, 9.0, "kentongan")
    # lantern
    lx, ly = -6.8, YF + 0.3
    m.beam((lx, ly, top - 0.7), (lx, ly, 11.4), 0.1, IRON)
    m.lathe((lx, ly, 9.3 + 1.6), [(0, 0.75), (0.6, 0.12)], GREEN, 8)
    m.lathe((lx, ly, 8.0 + 1.6), [(0, 0.35), (0.35, 0.6), (1.0, 0.55), (1.3, 0.3)], LAMP, 8, cap=False)
    m.lathe((lx, ly, 7.75 + 1.6), [(0, 0.5), (0.3, 0.5)], GREEN, 8)
    # potted plants by the steps
    for x in (-9.0, 2.3):
        m.lathe((x, -9.4, 0), [(0, 0.55), (1.0, 0.8), (1.15, 0.9)], TERRA, 8)
        for k in range(14):
            a = k * 2.4
            m.leaf((x, -9.4, 1.0), (math.cos(a) * 0.7, math.sin(a) * 0.7, 0.5 + (k % 3) * 0.45), UP, 1.5, 0.7, PURING if k % 3 == 0 else SMALL2)
    # lock-up: inner clear 7 x 7 x 8, centre (10.5, 4.9)
    cx, cy = 10.45, 4.9
    x0, x1, y0, y1, z1 = cx - 3.75, cx + 3.75, cy - 3.75, cy + 3.8, FZ + 8.2
    front_card(m, x0, x1, y1 - 0.02, FZ, z1, BILIK)
    m.box(x0, x1, y1, y1 + 0.2, FZ, z1, GEDEK, 3.4, skip="df")
    bars(m, x0, x1, y0, y0, FZ, z1)
    bars(m, x0, x0, y0, y1, FZ, z1)
    bars(m, x1, x1, y0, y1, FZ, z1)
    bars(m, x0, x1, y1 - 0.2, y1 - 0.2, FZ, z1, gap=1.9, r=0.1)
    for x in (x0, x1):
        for y in (y0, y1):
            m.box(x - 0.3, x + 0.3, y - 0.3, y + 0.3, FZ, z1 + 0.25, DARKW, (3, 9), skip="d")
    for k in range(5):
        x = x0 + 0.75 + k * 1.47
        m.box(x - 0.2, x + 0.2, y0, y1, z1, z1 + 0.22, DARKW, 8.0)
    # door frame and padlock on the front bars
    for x in (cx - 1.7, cx + 1.7):
        m.box(x - 0.2, x + 0.2, y0 - 0.28, y0 - 0.02, FZ, FZ + 7.4, RED, skip="d")
    m.box(cx - 1.9, cx + 1.9, y0 - 0.3, y0 - 0.02, FZ + 7.4, FZ + 7.75, RED)
    m.box(cx - 1.9, cx + 1.9, y0 - 0.26, y0 - 0.02, FZ + 3.5, FZ + 3.8, RED)
    m.box(cx + 1.05, cx + 1.75, y0 - 0.55, y0 - 0.28, FZ + 3.0, FZ + 3.75, YELLOW)
    m.torus((cx + 1.4, y0 - 0.42, FZ + 3.82), 0.24, 0.07, CHROME, "y", 8, 3)
    m.box(cx - 2.4, cx + 2.4, y1 - 1.6, y1 - 0.3, FZ, FZ + 1.3, OLDW, 4.0, skip="d")
    collide(item, x0, x1, y0 - 0.2, y0 + 0.2, FZ, z1, "cell_front")
    collide(item, x0 - 0.2, x0 + 0.2, y0, y1, FZ, z1, "cell_left")
    collide(item, x1 - 0.2, x1 + 0.2, y0, y1, FZ, z1, "cell_right")
    collide(item, x0, x1, y1 - 0.2, y1 + 0.2, FZ, z1, "cell_back")
    # blank sign over the front
    ys = -11.25
    m.box(-7.85, 7.85, ys, ys + 0.45, 11.05, 14.35, DARKW, 8.0)
    front_card(m, -7.5, 7.5, ys - 0.03, 11.3, 14.1, REDSIGN)
    for x in (-6.0, 6.0):
        m.beam((x, ys + 0.3, 14.2), (x, YF + 0.5, 12.4), 0.25, DARKW)
    sign(item, 0, ys - 0.06, 12.7, 15.0, 2.8)
    return m


# ---------------------------------------------------------------------------------------------
# 5. gapura
# ---------------------------------------------------------------------------------------------
def gapura():
    m = Mesh()
    item = "gapura"
    for s in (-1, 1):

        def blk(inner, outer, hy, z0, z1, tile, cell=6.0, skip="d", top=1.0):
            a, b = sorted((s * inner, s * outer))
            m.box(a, b, -hy, hy, z0, z1, tile, cell, skip=skip, top=top)

        def coping(inner, outer, hy, z, h=0.55):
            blk(inner - 0.0, outer + 0.3, hy + 0.3, z, z + 0.28, P_WHITE, 8.0, skip="")
            blk(inner + 0.05, outer + 0.15, hy + 0.15, z + 0.28, z + h, GENTENG, 5.0, top=0.9)

        blk(9.0, 15.0, 2.9, 0, 1.2, BATU, 4.0)
        blk(9.1, 14.7, 2.6, 1.2, 2.6, BRICK, 4.0)
        coping(9.05, 14.7, 2.6, 2.6, 0.5)
        blk(9.3, 14.3, 2.2, 3.1, 8.0, P_CREAM, 7.0)
        for y in (-2.26, 2.26):  # recessed brick panel front and back
            a, b = sorted((s * 10.3, s * 13.3))
            m.poly([(a, y, 4.0), (b, y, 4.0), (b, y, 7.2), (a, y, 7.2)] if y < 0 else
                   [(b, y, 4.0), (a, y, 4.0), (a, y, 7.2), (b, y, 7.2)], BRICK, 3.0)
        blk(9.15, 14.45, 2.35, 8.0, 9.3, P_WHITE, 8.0, skip="")
        blk(9.15, 14.45, 2.35, 9.3, 10.6, P_RED, 8.0, skip="")
        blk(9.3, 14.3, 2.2, 10.6, 15.0, P_CREAM, 7.0)
        for y in (-2.3, 2.3):
            m.lathe((s * 11.8, y * 0.97, 12.8), [(0, 0.01), (0.001, 0.01)], BRICK, 4, cap=False)
            d = 1.25
            pts = [(s * 11.8 - d, y, 12.8), (s * 11.8, y, 12.8 - d), (s * 11.8 + d, y, 12.8), (s * 11.8, y, 12.8 + d)]
            m.out(pts, BRICK, (0, y, 0), cell=3.0)
        coping(9.0, 14.6, 2.5, 15.0, 0.7)
        # stepped split-gate crown, climbing toward the road side
        blk(9.0, 13.9, 2.2, 15.7, 19.8, BRICK, 4.0)
        coping(9.0, 13.9, 2.2, 19.8, 0.6)
        blk(9.0, 12.7, 1.8, 20.4, 22.0, P_CREAM, 6.0)
        coping(9.0, 12.7, 1.8, 22.0, 0.55)
        blk(9.0, 11.5, 1.4, 22.55, 23.5, BRICK, 4.0)
        coping(9.0, 11.5, 1.4, 23.5, 0.5)
        a, b = sorted((s * 9.2, s * 10.6))
        m.box(a, b, -0.7, 0.7, 24.0, 25.0, TERRA, skip="d", top=0.25)
        for z, o in ((15.7, 14.6), (20.4, 13.3), (22.55, 12.1)):  # wing tips
            x = s * o
            m.tri2((x - s * 0.7, 0, z), (x + s * 0.5, 0, z), (x + s * 0.35, 0, z + 1.5), TERRA)
        collide(item, min(s * 9.0, s * 15.0), max(s * 9.0, s * 15.0), -2.9, 2.9, 0, 15.0, "pillar")
    # crossbeam with one blank board on both faces and a genteng cap
    m.box(-10.4, 10.4, -2.55, 2.55, 15.02, 15.45, DARKW, 8.0)
    m.box(-10.4, 10.4, -2.45, 2.45, 15.45, 19.85, WARMW, 8.0, skip="du")
    m.box(-10.4, 10.4, -2.55, 2.55, 19.85, 20.25, DARKW, 8.0)
    for y, f in ((-2.62, "+Z"), (2.62, "-Z")):
        x = 10.0 if y < 0 else -10.0
        card(m, [(-x, y, 15.45), (x, y, 15.45), (x, y, 19.85), (-x, y, 19.85)], REDSIGN, (0, y, 0))
        sign(item, 0, y * 1.02, 17.65, 20.0, 4.4, f)
    for s in (-1, 1):
        m.out([(-9.2, s * 3.6, 20.25), (9.2, s * 3.6, 20.25), (8.4, 0, 22.6), (-8.4, 0, 22.6)], GENTENG, (0, s, 1), cell=4.5)
        m.out([(s * 9.2, -3.6, 20.25), (s * 9.2, 3.6, 20.25), (s * 8.4, 0, 22.6)], GENTENG, (s, 0, 1), cell=4.5)
    m.out([(-9.2, -3.6, 20.25), (9.2, -3.6, 20.25), (9.2, 3.6, 20.25), (-9.2, 3.6, 20.25)], OLDW, (0, 0, -1), cell=8.0)
    m.tube([(-8.6, 0, 22.75), (8.6, 0, 22.75)], 0.38, TERRA, 6, vlen=4)
    m.lathe((0, 0, 22.9), [(0, 0.6), (0.6, 0.35), (1.3, 0.04)], TERRA, 6, cap=False)
    collide(item, -10.4, 10.4, -2.55, 2.55, 15.0, 22.6, "beam")
    return m


# ---------------------------------------------------------------------------------------------
# 11. becak
# ---------------------------------------------------------------------------------------------
def wheel(m, c, R, n=14, spokes=8, tyre=0.2, axis="x"):
    m.torus(c, R, tyre, RUBBER, axis, n, 4)
    cx, cy, cz = c
    for i in range(spokes):
        a = math.pi * i / spokes
        d = V(0, math.cos(a), math.sin(a)) * (R - 0.1)
        for dx in (-0.01, 0.01):
            p = [V(cx + dx, cy, cz) - d, V(cx + dx, cy, cz) + d]
            side = V(0, -math.sin(a), math.cos(a)) * 0.05
            m.out([p[0] - side, p[1] - side, p[1] + side, p[0] + side], CHROME, (dx, 0, 0), uvs=UNIT)
    m.lathe((cx, cy, cz - 0.22), [(0, 0.22), (0.44, 0.22)], P_RED, 6)


def becak_mesh(lo=False):
    m = Mesh()
    n, sp = (10, 4) if lo else (14, 8)
    for s in (-1, 1):
        wheel(m, (s * 1.62, -2.05, 1.35), 1.15, n, sp)
        for k in range(6):  # mudguard arch
            a, b = math.pi * (0.1 + 0.8 * k / 6), math.pi * (0.1 + 0.8 * (k + 1) / 6)
            p = lambda t, x: V(x, -2.05 + 1.55 * math.cos(t), 1.35 + 1.55 * math.sin(t))
            both(m, [p(a, s * 1.35), p(b, s * 1.35), p(b, s * 1.9), p(a, s * 1.9)], P_RED, UNIT)
    wheel(m, (0, 2.85, 1.2), 1.0, n, sp)
    # passenger tub in front
    m.box(-1.35, 1.35, -3.3, -0.9, 1.25, 1.6, DARKW, 4.0)
    m.box(-1.25, 1.25, -1.6, -0.8, 1.6, 2.35, P_RED, 4.0, skip="d")
    m.box(-1.25, 1.25, -2.4, -1.6, 2.1, 2.45, YELLOW)
    m.box(-1.25, 1.25, -1.0, -0.65, 2.35, 4.2, P_RED, 4.0, skip="d")
    front_card(m, -1.05, 1.05, -1.02, 2.55, 4.0, SP_WHITE)
    for s in (-1, 1):
        prof = [(-3.5, 1.4), (-0.7, 1.4), (-0.7, 4.0), (-1.7, 3.7), (-2.5, 2.85), (-3.5, 2.65)]
        for dx, ns in ((0.09, s), (-0.09, -s)):
            pts = [V(s * 1.36 + s * dx, y, z) for y, z in prof]
            uvs = [((y + 3.5) / 2.8, (z - 1.4) / 2.6) for y, z in prof]
            if ns < 0:
                pts, uvs = pts[::-1], uvs[::-1]
            m.raw(pts, uvs, PAINTED)
        for i in range(len(prof)):
            (ya, za), (yb, zb) = prof[i], prof[(i + 1) % len(prof)]
            m.beam((s * 1.36, ya, za), (s * 1.36, yb, zb), 0.2, YELLOW)
    front_card(m, -1.3, 1.3, -3.45, 1.45, 2.6, PAINTED)
    m.box(-1.3, 1.3, -3.44, -3.3, 1.4, 2.65, P_RED, skip="f")
    m.box(-1.0, 1.0, -3.95, -3.3, 1.2, 1.4, CHROME)
    # canopy
    ys = [-3.2, -2.4, -1.4, -0.55]
    zs = [5.2, 5.75, 6.0, 5.55]
    for i in range(3):
        tile = SP_YELLOW if i == 1 else SP_GREEN
        both(m, [(-1.6, ys[i], zs[i]), (1.6, ys[i], zs[i]), (1.6, ys[i + 1], zs[i + 1]), (-1.6, ys[i + 1], zs[i + 1])], tile, UNIT)
        for s in (-1, 1):
            both(m, [(s * 1.6, ys[i], zs[i] - 0.45), (s * 1.6, ys[i + 1], zs[i + 1] - 0.45), (s * 1.6, ys[i + 1], zs[i + 1]), (s * 1.6, ys[i], zs[i])], P_RED, UNIT)
    both(m, [(-1.6, -0.55, 5.55), (1.6, -0.55, 5.55), (1.45, -0.6, 3.9), (-1.45, -0.6, 3.9)], SP_GREEN, UNIT)
    for s in (-1, 1):
        m.tube([(s * 1.38, -0.8, 2.6), (s * 1.55, -0.6, 5.45)], 0.1, CHROME, 4, cap=False)
        m.tube([(s * 1.38, -2.4, 2.75), (s * 1.55, -3.1, 5.15)], 0.08, CHROME, 4, cap=False)
    # frame, saddle, handlebar, pedals
    frame = [((0, -1.0, 1.4), (0, 1.0, 1.45)), ((0, 1.0, 1.45), (0, 2.85, 1.2)), ((0, 1.0, 1.45), (0, 1.6, 3.45)),
             ((0, 1.6, 3.3), (0, 2.85, 1.2)), ((0, -0.7, 2.6), (0, 0.55, 3.75)), ((0, 0.55, 3.75), (0, 1.55, 3.2)),
             ((-1.5, -2.05, 1.35), (1.5, -2.05, 1.35))]
    for a, b in frame:
        m.tube([a, b], 0.14, GREEN, 4, cap=False)
    m.box(-0.45, 0.45, 1.2, 2.3, 3.5, 3.85, RUBBER, top=0.75)
    m.tube([(-1.1, 0.45, 4.15), (-0.5, 0.55, 4.0), (0.5, 0.55, 4.0), (1.1, 0.45, 4.15)], 0.11, CHROME, 4)
    m.tube([(0, 0.55, 3.7), (0, 0.55, 4.0)], 0.1, CHROME, 4, cap=False)
    wheel(m, (0.35, 1.05, 1.3), 0.45, 8, 3, 0.08)
    for s, dz in ((-1, -0.55), (1, 0.55)):
        m.beam((s * 0.45, 1.05, 1.3), (s * 0.45, 1.05, 1.3 + dz), 0.1, CHROME)
        m.box(s * 0.75 - 0.3, s * 0.75 + 0.3, 0.85, 1.25, 1.22 + dz, 1.4 + dz, RUBBER)
    top = max(p.z for p in m.v)
    for p in m.v:
        p.z = max(0.0, p.z * 6.0 / top)
    return m


def becak():
    collide("becak", -1.9, 1.9, -3.95, 4.0, 0, 4.2, "body")
    return becak_mesh()


# ---------------------------------------------------------------------------------------------
# 6. pasar_samping: 80 long along Y, outward +X, x in -2.5 .. 2.5
# ---------------------------------------------------------------------------------------------
def pasar_samping():
    m = Mesh()
    item = "pasar_samping"
    rng = random.Random(77)
    WX = -1.3  # street face of the wall
    colours = [P_CREAM, P_MINT, P_OCHRE, P_SKY, P_PINK, P_MINT, P_CREAM, P_SKY]
    opened = {0: 1.0, 2: 0.45, 3: 0.0, 5: 1.0, 6: 0.55}  # share of the opening showing goods
    spand = {0: SP_YELLOW, 2: SP_GREEN, 4: SP_WHITE, 5: SP_YELLOW, 7: SP_GREEN}
    for k in range(8):
        y0, y1 = -40 + 10 * k, -30 + 10 * k
        yc, tile = y0 + 5, colours[k]
        high = 21.0 + (0.55 if k % 2 else 0.0)

        def wall(a, b, z0, z1, t=tile, x=WX):
            side_card(m, x, a, b, z0, z1, t)

        a, b = y0 + 1.0, y1 - 1.0
        wall(y0, a, 1.0, 9.6)
        wall(b, y1, 1.0, 9.6)
        wall(y0, y1, 9.6, high)
        side_card(m, WX + 0.04, y0, y1, 0.0, 1.0, BATU)
        side_card(m, WX + 0.03, y0, a, 1.0, 1.6, P_RED)
        side_card(m, WX + 0.03, b, y1, 1.0, 1.6, P_RED)
        share = opened.get(k, 0.0 if k != 3 else 1.0)
        if k == 3:
            share = 1.0
        zd = 0.3 + (9.3 * share if share < 1 else 7.9)
        if share > 0:
            side_card(m, -2.3, a, b, 0.3, 9.6, SHOP)
            m.box(-2.3, WX, a, b, 0, 0.3, BATU, 4.0, skip="dlr")
            for yy, s in ((a, 1), (b, -1)):
                card(m, [(-2.3, yy, 0.3), (WX, yy, 0.3), (WX, yy, 9.6), (-2.3, yy, 9.6)], SHOP, (0, s, 0))
            m.box(-2.3, -1.6, a + 0.4, b - 0.4, 0.3, 2.3, WARMW, 4.0, skip="dl")
            y = a + 1.0
            while y < b - 1.0:
                j = rng.randrange(3)
                if j == 0:
                    m.lathe((-1.85, y, 2.3), [(0, 0.55), (0.6, 0.62), (1.1, 0.3), (1.35, 0.42)], BURLAP, 6)
                elif j == 1:
                    for q in range(5):
                        m.blob((-1.8 + rng.uniform(-0.2, 0.2), y + rng.uniform(-0.45, 0.45), 2.55 + rng.random() * 0.5), 0.36,
                               (F_ORANGE, F_COMB, F_BUNCH)[k % 3])
                else:
                    m.box(-2.15, -1.55, y - 0.55, y + 0.55, 2.3, 3.4, (RED, YELLOW, TEAL)[rng.randrange(3)])
                y += 1.6
        if share == 1.0:
            for yy in (a + 0.7, b - 0.7):
                m.tube([(WX + 0.45, yy, 9.6), (WX + 0.45, yy, 8.2)], 0.05, IRON, 3, cap=False)
                for q in range(7):
                    ang = q * 2.4
                    z = 8.2 - q * 0.22
                    p = V(WX + 0.45 + 0.18 * math.cos(ang), yy + 0.18 * math.sin(ang), z)
                    o = V(0.45 * math.cos(ang), 0.45 * math.sin(ang), -0.1)
                    m.tube([p, p + o, p + o * 1.25 + V(0, 0, 0.45)], [0.22, 0.27, 0.08], F_BUNCH, 4, cap=False)
        if share < 1:  # rolling shutter, closed or half down
            z_from = 0.3 if share == 0 else zd
            side_card(m, WX + 0.1, a, b, z_from, 9.6, DOOR_A if k % 3 else DOOR_B)
            m.box(WX, WX + 0.25, a, b, z_from, z_from + 0.3, IRON, skip="l")
        for yy in (a - 0.12, b + 0.12):
            m.box(WX, WX + 0.2, yy - 0.14, yy + 0.14, 0.3, 9.6, P_WHITE, 8.0, skip="ld")
        m.box(WX, WX + 0.45, a - 0.3, b + 0.3, 9.6, 10.4, IRON, 8.0, skip="l")
        # lean-to awning, alternately genteng and seng
        roof = (GENTENG, SENG, GENTENG, SENG2)[k % 4]
        zw, ze = 12.9 + 0.35 * (k % 2), 10.5 + 0.35 * (k % 2) + (0.2 if k % 3 == 0 else 0)
        q = [(2.45, y0 + 0.05, ze), (2.45, y1 - 0.05, ze), (WX, y1 - 0.05, zw), (WX, y0 + 0.05, zw)]
        card(m, q, roof, (1, 0, 1))
        card(m, [(x, y, z - 0.18) for x, y, z in q], OLDW, (-1, 0, -1))
        side_card(m, 2.45, y0 + 0.05, y1 - 0.05, ze - 0.45, ze, DARKW)
        card(m, [(x - 0.02, y, z) for x, y, z in ((2.45, y0 + 0.05, ze - 0.45), (2.45, y1 - 0.05, ze - 0.45), (2.45, y1 - 0.05, ze), (2.45, y0 + 0.05, ze))], DARKW, (-1, 0, 0))
        for yy in (y0 + 0.4, y1 - 0.4):
            m.beam((WX, yy, 9.0), (2.0, yy, ze - 0.25), 0.22, DARKW)
            for s in (-1, 1):
                m.tri2((WX, yy, zw - 0.02), (2.45, yy, ze - 0.02), (WX, yy, ze - 0.1), OLDW)
        # upper floor: roster vents, sometimes a window of glass louvres, a spanduk
        for j, dy in enumerate((-2.7, 2.7)):
            side_card(m, WX + 0.06, yc + dy - 1.5, yc + dy + 1.5, 17.0, 19.6, ROSTER)
            m.box(WX, WX + 0.35, yc + dy - 1.75, yc + dy + 1.75, 16.65, 17.0, P_WHITE, 8.0, skip="l")
            m.box(WX, WX + 0.3, yc + dy - 1.65, yc + dy + 1.65, 19.6, 19.85, P_WHITE, 8.0, skip="l")
        if k in spand:
            w = 3.9
            side_card(m, WX + 0.22, yc - w, yc + w, 13.6, 16.1, spand[k])
            for s in (-1, 1):
                m.tube([(WX + 0.2, yc + s * w, 16.0), (WX + 0.05, yc + s * (w + 0.5), 16.6)], 0.05, IRON, 3, cap=False)
            BOARDS.append({"item": item, "name": "spanduk_%d" % len([1 for q in BOARDS if q["item"] == item]), "centre": [round(WX + 0.25, 2), 14.85, round(-yc, 2)], "size": [w * 2, 2.5], "facing": "+X"})
        else:
            side_card(m, WX + 0.06, yc - 1.8, yc + 1.8, 13.7, 16.0, ROSTER)
        # coping and pilaster
        m.box(-2.5, -0.85, y0, y1, high, high + 0.45, P_WHITE, 8.0, skip="d")
        m.box(-2.5, -0.75, y0, y1, high + 0.45, high + 1.0 if k % 2 == 0 else high + 0.45 + 0.55, TERRA, skip="d")
        m.box(WX, WX + 0.3, y0 - 0.3, y0 + 0.3, 12.9, high, P_WHITE, 8.0, skip="ld")
    # ends and plain inside face
    for y, s in ((-40, -1), (40, 1)):
        card(m, [(-2.5, y, 0), (WX, y, 0), (WX, y, 21.0), (-2.5, y, 21.0)], P_CREAM, (0, s, 0))
    for k in range(8):
        side_card(m, -2.5, -40 + 10 * k, -30 + 10 * k, 0, 11.0, P_WHITE, -1)
        side_card(m, -2.5, -40 + 10 * k, -30 + 10 * k, 11.0, 21.0 + (0.55 if k % 2 else 0), P_WHITE, -1)
    # electric meters and sagging cables
    for y in (-29.5, 10.5, 30.5):
        m.box(WX, WX + 0.5, y - 0.55, y + 0.55, 6.0, 7.6, CHROME, skip="l")
        side_card(m, WX + 0.52, y - 0.3, y + 0.3, 6.8, 7.3, TVSCR)
        m.tube([(WX + 0.2, y, 7.6), (WX + 0.15, y + 0.2, 12.4)], 0.07, RUBBER, 3, cap=False)
    pts = [(-40 + 5 * i, 20.3 - 0.9 * math.sin(math.pi * ((i % 4) / 4))) for i in range(17)]
    for off in (0.0, -0.7):
        m.tube([(WX + 0.45, y, z + off) for y, z in pts], 0.06, RUBBER, 3, vlen=8, cap=False)
    # pavement goods
    for y, x, levels in ((-31.0, -0.2, 3), (-29.0, 0.5, 2), (-9.0, 0.1, 2), (9.2, 0.0, 3), (31.0, 0.2, 2), (38.5, 0.0, 2)):
        for j in range(levels):
            tile = (RED, BLUE, GREEN, YELLOW)[rng.randrange(4)]
            m.box(x - 0.8, x + 0.8, y - 0.85, y + 0.85, j * 0.95, j * 0.95 + 0.85, tile, skip="d" if j == 0 else "")
            for q in (-0.48, 0.0, 0.48):
                side_card(m, x + 0.81, y + q - 0.14, y + q + 0.14, j * 0.95 + 0.14, j * 0.95 + 0.6, KOPI)
    for y in (19.2, 20.5, 21.8):
        m.lathe((0.0, y, 0), [(0, 0.55), (0.15, 0.62), (1.35, 0.62), (1.7, 0.3), (2.05, 0.22)], (P_SKY), 8, cap=False)
        m.lathe((0.0, y, 2.0), [(0, 0.27), (0.22, 0.27)], BLUE, 6)
    for y, s in ((-19.6, 1.0), (-17.8, 0.85), (-2.0, 1.0)):
        sack(m, 0.0, y, 0, s, rng)
    # the parked becak, along the pavement
    bk = becak_mesh(lo=True)
    m.append(bk, lambda p: V(0.55 - p.x * 0.95, p.y * 0.98 - 24.6 + 0.0, p.z))
    collide(item, -2.5, WX + 0.2, -40, 40, 0, 22.0, "wall")
    collide(item, WX, 2.4, -28.6, -20.6, 0, 4.5, "becak")
    for y0, y1 in ((-32.0, -28.6), (-20.5, -17.0), (8.3, 10.1), (18.5, 22.5)):
        collide(item, WX, 1.3, y0, y1, 0, 2.6, "goods")
    return m


# ---------------------------------------------------------------------------------------------
# 7. drum, jar, sacks
# ---------------------------------------------------------------------------------------------
def drum_biru():
    m = Mesh()
    m.lathe((0, 0, 0), [(0, 0.98), (0.12, 1.08), (0.85, 1.12), (0.95, 1.22), (1.1, 1.12), (2.0, 1.12), (2.15, 1.22), (2.3, 1.12),
                        (2.8, 1.06), (2.95, 0.9)], BLUE, 14, cap=False)
    m.lathe((0, 0, 2.93), [(0, 0.99), (0.14, 0.99), (0.141, 0.82), (0.2, 0.8)], RUBBER, 14)
    for x, y in ((-0.35, -0.1), (0.4, 0.2)):
        m.lathe((x, y, 3.12), [(0, 0.16), (0.1, 0.16)], CHROME, 6)
    front_card(m, -0.4, 0.4, -1.16, 1.25, 1.85, SP_WHITE)
    collide("drum_biru", -1.2, 1.2, -1.2, 1.2, 0, 3.2, "drum")
    return m


def gentong():
    m = Mesh()
    m.lathe((0, 0, 0), [(0, 0.62), (0.3, 0.95), (1.0, 1.35), (1.6, 1.38), (2.15, 1.1), (2.45, 0.72), (2.65, 0.7), (2.78, 0.9)], TERRA, 14, cap=False)
    m.lathe((0, 0, 1.55), [(0, 1.41), (0.18, 1.39)], P_CREAM, 14, cap=False)
    m.lathe((0, 0, 2.7), [(0, 0.95), (0.14, 0.9)], WARMW, 14)
    # coconut shell dipper resting on the wooden lid
    m.lathe((0.15, -0.1, 2.85), [(0, 0.12), (0.12, 0.36), (0.35, 0.45)], KOPI, 9, cap=False)
    m.lathe((0.15, -0.1, 3.19), [(0, 0.44), (0.01, 0.0)], BROWN, 9, cap=False)
    m.tube([(0.5, -0.2, 3.15), (1.45, -0.55, 3.0)], 0.09, BAMBOO, 5, vlen=2)
    top = max(p.z for p in m.v)
    for p in m.v:
        p.z *= 3.0 / top
    collide("gentong", -1.38, 1.38, -1.38, 1.38, 0, 2.8, "jar")
    return m


def lying_sack(m, rng, c, yaw, length=2.7, w=1.7, h=1.0):
    t = Mesh()
    rings = [(-0.5, 0.55, 0.3), (-0.42, 0.92, 0.82), (-0.15, 1.0, 1.0), (0.2, 0.98, 0.96), (0.4, 0.86, 0.75), (0.46, 0.7, 0.45), (0.5, 0.78, 0.12)]
    sides = 10
    pts = []
    for x, sw, sh in rings:
        ring = []
        for i in range(sides):
            a = TAU * i / sides
            cy, sz = math.cos(a), math.sin(a)
            y = math.copysign(abs(cy) ** 0.65, cy) * w / 2 * sw * rng.uniform(0.95, 1.05)
            z = h / 2 + math.copysign(abs(sz) ** 0.75, sz) * h / 2 * sh * rng.uniform(0.95, 1.05)
            ring.append(V(x * length, y, max(0.0, z)))
        pts.append(ring)
    for j in range(len(rings) - 1):
        for i in range(sides):
            k = (i + 1) % sides
            q = [pts[j][i], pts[j][k], pts[j + 1][k], pts[j + 1][i]]
            mid = sum(q, V(0, 0, 0)) / 4
            t.out(q, BURLAP, mid - V(mid.x, 0, h / 2), uvs=[(i / sides, j / 6), ((i + 1) / sides, j / 6), ((i + 1) / sides, (j + 1) / 6), (i / sides, (j + 1) / 6)])
    for j, s in ((0, -1), (len(rings) - 1, 1)):
        t.out(pts[j], BURLAP, (s, 0, 0), uvs=[(0.5, 0.5)] * sides)
    for s in (-1, 1):  # tied corners of the mouth
        y = s * w * 0.36
        both(t, [(0.48 * length, y - 0.16, h * 0.52), (0.56 * length, y + s * 0.2, h * 0.68), (0.48 * length, y + 0.16, h * 0.52)], BURLAP, [(0.1, 0.7), (0.5, 0.9), (0.9, 0.7)])
    label = (GREEN, RED, BLUE)[rng.randrange(3)]
    t.box(-0.5, 0.45, -0.34, 0.34, h * 0.93, h * 1.02, label, skip="d")
    ca, sa = math.cos(yaw), math.sin(yaw)
    m.append(t, lambda p: V(c[0] + p.x * ca - p.y * sa, c[1] + p.x * sa + p.y * ca, c[2] + p.z))


def tumpuk_karung():
    m = Mesh()
    rng = random.Random(6)
    lying_sack(m, rng, (-0.05, -0.85, 0), 0.06)
    lying_sack(m, rng, (0.1, 0.9, 0), -0.08)
    lying_sack(m, rng, (0.0, 0.05, 0.93), 0.5 * math.pi + 0.12, 2.7, 1.8, 1.05)
    lying_sack(m, rng, (-0.1, 0.05, 1.85), 0.08, 2.4, 1.6, 0.85)
    top = max(p.z for p in m.v)
    for p in m.v:
        p.z *= 2.6 / top
    collide("tumpuk_karung", -1.6, 1.6, -1.7, 1.8, 0, 2.6, "sacks")
    return m


# ---------------------------------------------------------------------------------------------
# 8. lapak_bunga
# ---------------------------------------------------------------------------------------------
def flower(m, rng, c, r, tile, petals=5):
    c = V(*c)
    tilt = V(rng.uniform(-0.3, 0.3), rng.uniform(-0.8, -0.1), 1).normalized()
    a = tilt.orthogonal().normalized()
    b = tilt.cross(a)
    for i in range(petals):
        t = TAU * i / petals
        p = c + (a * math.cos(t - 0.55) + b * math.sin(t - 0.55)) * r + tilt * 0.05
        q = c + (a * math.cos(t + 0.55) + b * math.sin(t + 0.55)) * r + tilt * 0.05
        if (p - c).cross(q - c).dot(tilt) < 0:
            p, q = q, p
        m.raw([c, p, q], [(0.5, 0.5), (0.2, 0.8), (0.8, 0.8)], tile)


def lapak_bunga():
    m = Mesh()
    rng = random.Random(52)

    def half_tyre(cx, cy, axis, tile):
        R, r, n = 0.54, 0.23, 5
        for i in range(n):
            a, b = math.pi * i / n, math.pi * (i + 1) / n

            def p(t, j):
                u = TAU * j / 4 + math.pi / 4
                rr = R + r * math.cos(u)
                along, z, across = rr * math.cos(t), rr * math.sin(t), r * math.sin(u)
                return V(cx + along, cy + across, z) if axis == "x" else V(cx + across, cy + along, z)

            core_t = (a + b) / 2
            core = V(cx + R * math.cos(core_t), cy, R * math.sin(core_t)) if axis == "x" else V(cx, cy + R * math.cos(core_t), R * math.sin(core_t))
            for j in range(4):
                q = [p(a, j), p(b, j), p(b, j + 1), p(a, j + 1)]
                m.out(q, tile, sum(q, V(0, 0, 0)) / 4 - core, uvs=UNIT)

    tiles = [WHITE, RED, YELLOW, BLUE]
    for i in range(5):
        for s in (-1, 1):
            half_tyre(-3.2 + 1.6 * i, s * 0.93, "x", tiles[(i + (s > 0)) % 4])
    for s in (-1, 1):
        half_tyre(s * 3.9, 0, "y", RED if s < 0 else YELLOW)
    m.box(-3.85, 3.85, -0.85, 0.85, 0, 0.35, CLOD, 3.0, skip="d", top=0.95)
    for i, x in enumerate((-2.9, -1.0, 0.95, 2.85)):
        if i % 2 == 0:  # bougainvillea: a mound of magenta bracts
            for k in range(30):
                a = k * 2.4
                rr = 0.75 * math.sqrt((k + 0.5) / 30)
                p = (x + rr * math.cos(a) * 1.15, rr * math.sin(a) * 0.9, 1.45 - rr * 0.65 + rng.uniform(-0.1, 0.15))
                if k % 3 == 0:
                    m.leaf(p, (math.cos(a), math.sin(a), 0.3), UP, 0.55, 0.35, SMALL)
                else:
                    flower(m, rng, p, 0.29, F_PINK, 3)
        else:  # tapak dara: white and pink five-petal flowers over small leaves
            for k in range(14):
                a = k * 2.4
                rr = 0.7 * math.sqrt((k + 0.5) / 14)
                m.leaf((x + rr * 0.4 * math.cos(a), rr * 0.4 * math.sin(a), 0.4), (math.cos(a), math.sin(a), 0.8), UP, 0.75, 0.45, SMALL2)
            for k in range(9):
                a = k * 2.4 + 1
                rr = 0.7 * math.sqrt((k + 0.5) / 9)
                p = (x + rr * math.cos(a), rr * math.sin(a) * 0.8, 1.25 - rr * 0.35 + rng.uniform(-0.1, 0.1))
                flower(m, rng, p, 0.27, F_WHITE if i == 1 else F_COMB)
                m.tri2((p[0] - 0.05, p[1] + 0.02, p[2] - 0.02), (p[0], p[1] + 0.02, 0.4), (p[0] + 0.05, p[1] + 0.02, p[2] - 0.02), SMALL)
    collide("lapak_bunga", -4.1, 4.1, -1.1, 1.1, 0, 0.75, "bed")
    top = max(p.z for p in m.v)
    for p in m.v:
        p.z *= 1.6 / top
    return m


# ---------------------------------------------------------------------------------------------
# 9. rumpun_semak
# ---------------------------------------------------------------------------------------------
def rumpun_semak():
    m = Mesh()
    rng = random.Random(83)
    for x, y, rx, h, tile, n in ((-1.8, 0.3, 1.45, 2.2, SMALL, 46), (0.5, 0.55, 1.35, 1.7, SMALL2, 36), (1.9, -0.2, 1.3, 1.35, PURING, 26)):
        for i in range(n):
            a = i * 2.39996
            t = (i + 0.5) / n
            r = rx * math.sqrt(t) * 0.75
            base = V(x + r * math.cos(a), y + r * math.sin(a) * 0.8, max(0.1, h * 0.75 * (1 - t * 0.8) + rng.uniform(-0.1, 0.15)))
            d = V(math.cos(a) * (0.35 + t), math.sin(a) * (0.35 + t), rng.uniform(0.25, 0.9) * (1.2 - t)).normalized()
            m.leaf(base - d * 0.25, d, UP, rng.uniform(0.8, 1.15), rng.uniform(0.55, 0.72), tile, droop=0.2)
    for x, y, n, ln in ((-0.6, -0.95, 7, 1.7), (2.7, 0.6, 5, 1.3), (-2.8, -0.7, 5, 1.35)):  # ferns
        for i in range(n):
            a = TAU * i / n + x
            out, side = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0)
            p0 = V(x, y, 0.1)
            p1 = p0 + out * ln * 0.5 + UP * ln * 0.75
            p2 = p0 + out * ln * 1.05 + UP * ln * 0.35
            both(m, [p0, p1 - side * 0.07, p2, p1 + side * 0.07], SMALL, [(0.5, 0), (1, 0.5), (0.5, 1), (0, 0.5)])
            for t, w in ((0.35, 0.55), (0.6, 0.48), (0.82, 0.35)):
                c = p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
                for sg in (-1, 1):
                    tip = c + side * sg * w + out * 0.22 - UP * 0.1
                    both(m, [c - out * 0.12, tip, c + out * 0.16], SMALL2 if i % 2 else SMALL, [(0.5, 0), (1, 0.6), (0.4, 0.9)])
    for x, y, z, tile in ((-2.2, -0.4, 1.85, F_FRUIT), (-1.2, 0.0, 2.15, F_FRUIT), (0.3, -0.2, 1.65, F_WHITE), (-1.9, 0.6, 2.25, F_FRUIT)):
        flower(m, rng, (x, y, z), 0.22, tile)
    mx, my = max(abs(p.x) for p in m.v), max(abs(p.y) for p in m.v)
    top = max(p.z for p in m.v)
    for p in m.v:
        p.x *= 3.5 / mx
        p.y *= 2.0 / my
        p.z = max(0.0, p.z * 2.4 / top)
    return m


# ---------------------------------------------------------------------------------------------
# 10. pagar_bambu
# ---------------------------------------------------------------------------------------------
def pagar_bambu():
    m = Mesh()
    rng = random.Random(4)
    for x in (-3.8, 0.0, 3.8):
        m.tube([(x, 0.05, 0), (x, 0.05, 3.0)], 0.2, BAMBOO, 6, vlen=3)
    for z in (0.65, 2.05):
        m.tube([(-4.0, 0.05, z), (4.0, 0.05, z)], 0.14, BAMBOO, 4, vlen=4)
    n = 16
    for i in range(n):
        x = -3.75 + 7.5 * i / (n - 1)
        y = -0.14 if i % 2 else 0.2
        h = 2.55 + rng.uniform(-0.12, 0.15) + (0.15 if i % 2 else 0)
        lean = rng.uniform(-0.06, 0.06)
        m.box(x - 0.16, x + 0.16, y - 0.07, y + 0.07, 0.05, h, BAMBOO, (1.3, 2.6), skip="du")
        a, b, c, d = V(x - 0.16, y - 0.07, h), V(x + 0.16, y - 0.07, h), V(x + 0.16, y + 0.07, h), V(x - 0.16, y + 0.07, h)
        tip = V(x + lean, y, h + 0.3)
        for p, q in ((a, b), (b, c), (c, d), (d, a)):
            m.raw([p, q, tip], [(0.3, 0.6), (0.6, 0.6), (0.45, 0.72)], BAMBOO)
    collide("pagar_bambu", -4.0, 4.0, -0.25, 0.3, 0, 3.0, "fence")
    return m


# ---------------------------------------------------------------------------------------------
# 12. pohon_kamboja
# ---------------------------------------------------------------------------------------------
def pohon_kamboja():
    m = Mesh()
    rng = random.Random(27)
    tips = []

    def grow(p, d, ln, r, depth):
        mid = p + d * ln * 0.55 + V(rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), 0)
        end = p + d * ln + V(0, 0, ln * 0.18)
        m.tube([p, mid, end], [r, r * 0.86, r * 0.72], KBARK, 7 if depth > 1 else 5, vlen=3, cap=depth == 0)
        if depth == 0:
            tips.append((end, (end - mid).normalized()))
            return
        spin = rng.uniform(0, TAU)
        n = 3 if depth == 3 else 2
        for i in range(n):
            a = spin + TAU * i / n
            nd = (d * 0.55 + V(math.cos(a), math.sin(a), 0.45) * 0.75).normalized()
            grow(end - d * 0.1, nd, ln * 0.82, r * 0.68, depth - 1)

    grow(V(0, 0, 0), V(0.05, 0, 1).normalized(), 3.6, 0.75, 3)
    m.lathe((0, 0, 0), [(0, 1.15), (0.5, 0.8)], KBARK, 7, cap=False)
    for p, d in tips:
        spin = rng.uniform(0, TAU)
        for i in range(11):
            a = spin + TAU * i / 11
            out = V(math.cos(a), math.sin(a), (-0.35, 0.3, 0.95)[i % 3] + rng.uniform(-0.1, 0.1))
            m.leaf(p - d * 0.15, out, UP, rng.uniform(1.7, 2.25), rng.uniform(0.7, 0.9), KLEAF, droop=0.2)
        for i in range(4):
            a = spin + TAU * i / 4
            c = p + V(math.cos(a) * 0.6, math.sin(a) * 0.6, 0.85 + 0.35 * (i % 2))
            flower(m, rng, c, 0.55, F_WHITE)
            flower(m, rng, c + V(0, -0.03, 0.08), 0.26, F_CHICK, 4)
    top = max(p.z for p in m.v)
    for p in m.v:
        p.z = max(0.0, p.z * 12.0 / top)
    return m


# ---------------------------------------------------------------------------------------------
ITEMS = [
    (petak, 400), (singkong, 3000), (singkong_tumbuh, 1200), (obor, 400), (pos_ronda, 7000), (gapura, 3000),
    (pasar_samping, 7000), (drum_biru, 1200), (gentong, 1200), (tumpuk_karung, 1200), (lapak_bunga, 1200),
    (rumpun_semak, 900), (pagar_bambu, 500), (becak, 2500), (pohon_kamboja, 2500),
]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mat = make_atlas3()
    stats = {}
    for fn, limit in ITEMS:
        name = fn.__name__
        mesh = fn()
        coll = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(coll)
        make_object(name, mesh, [mat], coll)
        size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 2) for i in range(3)]
        stats[name] = {"tris": mesh.tris(), "size_xyz": size}
        print(f"ITEM {name} tris={mesh.tris()} limit={limit} {'OVER' if mesh.tris() >= limit else 'ok'} size={size} zmin={min(p.z for p in mesh.v):.2f}")
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin",
                   "signs": S2["SIGNS"], "colliders": S2["COLLIDERS"],
                   "cell": {"pos_ronda": {"centre": [10.45, 5.2, -4.9], "size": [7.0, 8.0, 7.0], "floor_y": 1.2}},
                   "boards": BOARDS, "stats": stats}, f, indent=1)
    blend = os.path.join(HERE, "village_set3.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "village_set3.glb"), export_format="GLB",
                              export_cameras=False, export_lights=False)


main()
