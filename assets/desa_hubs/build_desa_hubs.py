"""Build the five redesigned village hubs (balai desa, rumah Pak RT, warung, musala, polsek).

    blender --background --factory-startup --python assets/desa_hubs/build_desa_hubs.py

From the owner's reference sheets in docs/v2/visual/art/refs/2026-12-24-hubs/. Writes textures/hubs.png,
desa_hubs.blend, desa_hubs.glb and hubs_data.luau (colliders, sign boards and spots per building).
One mesh per building, one shared 1024 px atlas, no baked words. 1 Blender unit = 1 stud, ground z = 0,
front faces -Y (the hub frame's +Z in Studio), origin = centre of the footprint. +X is the viewer's right.
The mesh builder and texture helpers come from assets/village_set.
"""

import math
import os

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_src = os.path.join(HERE, "..", "village_set", "build_village_set.py")
_code = open(_src, encoding="utf-8").read().rstrip()
assert _code.endswith("\nmain()")
S = {"__file__": os.path.abspath(_src), "__name__": "set1"}
exec(compile(_code[: -len("main()")], _src, "exec"), S)
S["TEX"] = os.path.join(HERE, "textures")
Mesh, fbm, mix, step, grid, planks, painted, save_atlas = (
    S[k] for k in ("Mesh", "fbm", "mix", "step", "grid", "planks", "painted", "save_atlas")
)
paint = lambda h, shade=1.0: S["paint"](h, shade)

V = lambda *a: Vector(a)

# --- atlas -------------------------------------------------------------------------------------
(GENTENG, CREAM, WHITE, BLUE, TEAK, WOOD, FLOOR, PAVE, STONE, SENG, GOLD, GLASS, GREEN, YELLOW, SW, BAMBOO) = range(16)
SWATCHES = ["1d1e22", "34465a", "b23a2e", "f1eee4", "2f5f8a", "3f8a4a", "b9bec2", "4a2f1e",
            "e8bd2e", "4f7f32", "7fa844", "a8603f", "e8dcb8", "7c9a2e", "6fa8d8", "8a3b22"]
(BLACK, CARGLASS, RED, PAPER, NAVY, LEAFGREEN, CHROME, DARKWOOD,
 BANANA, LEAF, LEAF2, POT, IVORY, GAS, WATER, ROOFDARK) = [(SW, i) for i in range(16)]


def rect(tile):
    q = None
    if isinstance(tile, tuple):
        tile, q = tile
    r, c = divmod(tile, 4)
    u0, v0, s = c * 0.25, r * 0.25, 0.25
    if q is not None:
        s /= 4
        u0 += (q % 4) * s
        v0 += (q // 4) * s
    pad = 3 / 1024
    return u0 + pad, v0 + pad, s - 2 * pad, s - 2 * pad


S["rect"] = rect

# studs covered by one cell
DENSITY = {GENTENG: 7.0, CREAM: 11.0, WHITE: 11.0, BLUE: 9.0, TEAK: 6.0, WOOD: 6.0, FLOOR: 6.0, PAVE: 6.0,
           STONE: 6.0, SENG: 7.0, GOLD: 4.0, GLASS: 5.0, GREEN: 9.0, YELLOW: 11.0, BAMBOO: 5.0}


def genteng():
    u, v = grid()
    cu, cv = (u * 7) % 1, (v * 5) % 1
    tone = np.random.default_rng(3).random((5, 7))[(v * 5).astype(int), (u * 7).astype(int)]
    shade = 0.68 + 0.42 * np.sin(np.pi * cu) ** 0.6
    shade *= 1 - 0.4 * (1 - step(0.0, 0.28, cv))  # the shadow under the next row
    shade *= 0.9 + 0.22 * tone + 0.14 * (fbm(8, 8, 4) - 0.5)
    g = paint("b45634", shade)
    return mix(g, paint("5a2a1c"), ((cu < 0.07) | (cu > 0.93)) * 0.55)


def tiles(hexv, seed, n=4, stagger=0.0, gap="8a7b66"):
    u, v = grid()
    row = np.floor(v * n)
    x = u * n + stagger * (row % 2)
    tone = np.random.default_rng(seed).random((n, n))[row.astype(int) % n, x.astype(int) % n]
    g = paint(hexv, 0.9 + 0.18 * tone + 0.1 * (fbm(16, 16, seed + 1) - 0.5))
    line = ((x % 1) < 0.045) | (((v * n) % 1) < 0.045)
    return mix(g, paint(gap), line * 0.85)


def seng():
    u, v = grid()
    g = paint("a9aeae", 0.75 + 0.35 * (0.5 + 0.5 * np.sin(u * 2 * np.pi * 10)))
    return mix(g, paint("9a5a36"), step(0.6, 0.78, fbm(10, 3, 61)) * 0.6)


def plaster(hexv, seed, peel=0.5):
    u, v = grid()
    g = paint(hexv, (0.95 + 0.08 * fbm(18, 18, seed)) * (0.95 + 0.09 * fbm(3, 3, seed + 1)))
    return mix(g, paint("b9a27f"), step(0.72, 0.76, fbm(7, 7, seed + 4)) * peel)


def gold():
    u, v = grid()
    g = paint("d4a233", 0.82 + 0.3 * fbm(4, 4, 70) + 0.2 * np.sin(u * 9 + v * 5) ** 4)
    return mix(g, paint("f3d27a"), step(0.62, 0.8, fbm(6, 6, 71)) * 0.6)


def glass():
    u, v = grid()
    g = paint("2e4356", 0.85 + 0.3 * v)
    return mix(g, paint("8fb0c4"), ((np.abs((u + v) % 0.9 - 0.45) < 0.09) * 0.45))


def swatches():
    u, v = grid()
    q = (v * 4).astype(int) * 4 + (u * 4).astype(int)
    g = np.zeros(u.shape + (3,))
    for i, h in enumerate(SWATCHES):
        g[q == i] = np.broadcast_to(paint(h), g.shape)[q == i]
    return g


def cells():
    return [genteng(), plaster("e9dcba", 11, 0.22), plaster("ecebe3", 21, 0.2), painted("2f5f8a", 31, "c9c2ae", 0.12),
            planks("7a4f2e", 41), planks("a87a48", 42), tiles("d8c7a0", 43), tiles("b9a182", 44, 6, 0.5),
            tiles("9b958a", 45, 3, 0.5, "6f685e"), seng(), gold(), glass(), painted("5f7d3a", 51, "c9c2ae", 0.4),
            plaster("e0b44a", 61, 0.7), swatches(), planks("c39a5c", 46, 8)]


# --- geometry ----------------------------------------------------------------------------------
class B:
    """One building: a mesh plus its colliders, sign boards and named spots (all in Blender coords)."""

    def __init__(self):
        self.m, self.boxes, self.signs, self.spots = Mesh(), [], {}, {}

    def fill(self, pts, tile):
        """A convex flat polygon, cut into texture cells so the atlas tiles across it."""
        pts = [Vector(p) for p in pts]
        n = Vector((0, 0, 0))
        for i in range(1, len(pts) - 1):
            n += (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
        if n.length < 1e-6:
            return
        n.normalize()
        a = V(0, 0, 1).cross(n)
        a = V(1, 0, 0) if a.length < 1e-4 else a.normalized()
        b = n.cross(a)
        h = pts[0].dot(n)
        poly = [(p.dot(a), p.dot(b)) for p in pts]
        d = DENSITY.get(tile, 1000.0) if not isinstance(tile, tuple) else 1000.0

        def clip(poly, axis, limit, keep_above):
            out = []
            for k, p in enumerate(poly):
                q = poly[(k + 1) % len(poly)]
                pin = (p[axis] >= limit) == keep_above
                qin = (q[axis] >= limit) == keep_above
                if pin:
                    out.append(p)
                if pin != qin:
                    t = (limit - p[axis]) / (q[axis] - p[axis])
                    out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
            return out

        us, vs = [p[0] for p in poly], [p[1] for p in poly]
        for i in range(math.floor(min(us) / d + 1e-6), math.ceil(max(us) / d - 1e-6)):
            col = clip(clip(poly, 0, i * d, True), 0, (i + 1) * d, False)
            if len(col) < 3:
                continue
            for j in range(math.floor(min(vs) / d + 1e-6), math.ceil(max(vs) / d - 1e-6)):
                c = clip(clip(col, 1, j * d, True), 1, (j + 1) * d, False)
                c = [p for k, p in enumerate(c) if abs(p[0] - c[k - 1][0]) + abs(p[1] - c[k - 1][1]) > 1e-4]
                if len(c) < 3:
                    continue
                if abs(sum(c[k - 1][0] * p[1] - p[0] * c[k - 1][1] for k, p in enumerate(c))) < 2e-3:
                    continue
                self.m.face([a * u + b * v + n * h for u, v in c], [(u / d - i, v / d - j) for u, v in c], tile)

    def prism(self, pts, off, tile, rest=None):
        """Closed slab: the polygon (the visible face) pushed along off."""
        pts, off = [Vector(p) for p in pts], Vector(off)
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if len(pts) > 3:
            n += (pts[2] - pts[0]).cross(pts[3] - pts[0])
        if n.dot(off) > 0:
            pts.reverse()
        rest = tile if rest is None else rest
        self.fill(pts, tile)
        self.fill([p + off for p in reversed(pts)], rest)
        for i, p in enumerate(pts):
            q = pts[(i + 1) % len(pts)]
            self.fill([p, p + off, q + off, q], rest)

    def box(self, x0, x1, y0, y1, z0, z1, tile, solid=False):
        x0, x1, y0, y1, z0, z1 = min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1), min(z0, z1), max(z0, z1)
        self.prism([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, z0 - z1), tile)
        if solid:
            self.boxes.append([x1 - x0, y1 - y0, z1 - z0, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2])

    def block(self, x0, x1, y0, y1, z0, z1):
        """An invisible collider."""
        self.boxes.append([x1 - x0, y1 - y0, z1 - z0, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2])

    def beam(self, p0, p1, w, tile, h=None):
        p0, p1 = Vector(p0), Vector(p1)
        x = (p1 - p0).normalized()
        ref = V(0, 0, 1) if abs(x.z) < 0.99 else V(0, 1, 0)
        y = ref.cross(x).normalized()
        z = x.cross(y)
        y, z = y * w / 2, z * (h or w) / 2
        ring = lambda p: [p - y - z, p + y - z, p + y + z, p - y + z]
        a, b = ring(p0), ring(p1)
        self.fill(list(reversed(a)), tile)
        self.fill(b, tile)
        for i in range(4):
            j = (i + 1) % 4
            self.fill([a[i], a[j], b[j], b[i]], tile)

    def tube(self, path, radii, tile, sides=8):
        self.m.tube(path, radii, tile, sides, vlen=DENSITY.get(tile, 1000.0) if not isinstance(tile, tuple) else 1000.0, smooth=False)

    def cyl(self, x, y, z0, z1, r, tile, r1=None, sides=8):
        self.tube([(x, y, z0), (x, y, z1)], [r, r if r1 is None else r1], tile, sides)

    def sign(self, name, x, y, z, w, h):
        self.signs[name] = [x, y, z, w, h]


# --- shared parts --------------------------------------------------------------------------------
def wall(b, face, u0, u1, z0, z1, tile, holes=(), band=None, thick=0.7):
    """face = (axis, plane, out): a wall whose outer side is at plane, facing out (+1 / -1) along the other axis."""
    axis, plane, out = face
    us = sorted({u0, u1, *[h[0] for h in holes], *[h[1] for h in holes]})
    zs = {z0, z1, *[h[2] for h in holes], *[h[3] for h in holes]}
    if band:
        zs.add(z0 + band[1])
    zs = sorted(z for z in zs if z0 <= z <= z1)
    for i in range(len(us) - 1):
        for j in range(len(zs) - 1):
            a, c, lo, hi = us[i], us[i + 1], zs[j], zs[j + 1]
            if any(h[0] < (a + c) / 2 < h[1] and h[2] < (lo + hi) / 2 < h[3] for h in holes):
                continue
            t = band[0] if band and (lo + hi) / 2 < z0 + band[1] else tile
            on(b, face, t, a, c, -thick, 0, lo, hi, solid=True)


def on(b, face, tile, u0, u1, n0, n1, z0, z1, solid=False):
    """A box placed on a wall face; n is the distance out of the wall."""
    axis, plane, out = face
    a, c = plane + out * n0, plane + out * n1
    if axis == "x":
        b.box(u0, u1, a, c, z0, z1, tile, solid)
    else:
        b.box(a, c, u0, u1, z0, z1, tile, solid)


def front(y):
    return ("x", y, -1)


def back(y):
    return ("x", y, 1)


def left(x):
    return ("y", x, -1)


def right(x):
    return ("y", x, 1)


def window(b, face, u, w, z0, z1, frame=TEAK, shutters=False):
    h = w / 2
    on(b, face, GLASS, u - h, u + h, -0.45, -0.3, z0, z1)
    on(b, face, frame, u - 0.12, u + 0.12, -0.3, -0.05, z0, z1)
    on(b, face, frame, u - h, u + h, -0.3, -0.1, (z0 + z1) / 2 + 0.6, (z0 + z1) / 2 + 0.84)
    for a, c in ((u - h - 0.35, u - h + 0.1), (u + h - 0.1, u + h + 0.35)):
        on(b, face, frame, a, c, -0.35, 0.22, z0 - 0.35, z1 + 0.35)
    on(b, face, frame, u - h + 0.1, u + h - 0.1, -0.35, 0.22, z1 - 0.1, z1 + 0.35)
    on(b, face, frame, u - h - 0.55, u + h + 0.55, -0.35, 0.45, z0 - 0.55, z0 + 0.1)
    if shutters:
        for a, c in ((u - h - w / 2 - 0.4, u - h - 0.4), (u + h + 0.4, u + h + w / 2 + 0.4)):
            on(b, face, frame, a, c, 0.02, 0.28, z0 - 0.2, z1 + 0.2)


def door(b, face, u, w, z0, z1, leaf=TEAK, frame=DARKWOOD):
    h = w / 2
    on(b, face, frame, u - h - 0.45, u - h, -0.7, 0.25, z0, z1 + 0.45)
    on(b, face, frame, u + h, u + h + 0.45, -0.7, 0.25, z0, z1 + 0.45)
    on(b, face, frame, u - h, u + h, -0.7, 0.25, z1, z1 + 0.45)
    for a, c in ((u - h, u - 0.06), (u + 0.06, u + h)):
        on(b, face, leaf, a, c, -0.45, -0.2, z0, z1, solid=True)
        for lo, hi in ((0.08, 0.42), (0.52, 0.92)):
            on(b, face, leaf, a + 0.4, c - 0.4, -0.2, -0.06, z0 + (z1 - z0) * lo, z0 + (z1 - z0) * hi)
    for k in (-0.4, 0.15):
        on(b, face, GOLD, u + k, u + k + 0.25, -0.2, 0.05, z0 + 4.0, z0 + 4.7)


def hip(b, x0, x1, y0, y1, ze, zr, thick=0.45, ridge_len=None, cap=True):
    """Tiled hip roof over the eave rectangle; the ridge runs along the longer side."""
    w, d = x1 - x0, y1 - y0
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    if w >= d:
        half = (ridge_len if ridge_len is not None else w - d) / 2
        r0, r1 = V(cx - half, cy, zr), V(cx + half, cy, zr)
        polys = [[(x0, y0, ze), (x1, y0, ze), r1, r0], [(x1, y1, ze), (x0, y1, ze), r0, r1],
                 [(x1, y0, ze), (x1, y1, ze), r1], [(x0, y1, ze), (x0, y0, ze), r0]]
        ends = [(r0, (x0, y0)), (r0, (x0, y1)), (r1, (x1, y0)), (r1, (x1, y1))]
    else:
        half = (ridge_len if ridge_len is not None else d - w) / 2
        r0, r1 = V(cx, cy - half, zr), V(cx, cy + half, zr)
        polys = [[(x0, y0, ze), (x1, y0, ze), r0], [(x1, y1, ze), (x0, y1, ze), r1],
                 [(x1, y0, ze), (x1, y1, ze), r1, r0], [(x0, y1, ze), (x0, y0, ze), r0, r1]]
        ends = [(r0, (x0, y0)), (r0, (x1, y0)), (r1, (x0, y1)), (r1, (x1, y1))]
    t = (0, 0, -thick)
    for p in polys:
        p = [Vector(q) for q in p]
        if (p[0] - p[-1]).length < 1e-4 or (len(p) == 4 and (p[2] - p[3]).length < 1e-4):
            p = p[:3]
        b.prism(p, t, GENTENG, TEAK)
    if cap:
        lift = V(0, 0, 0.1)
        if (r1 - r0).length > 0.1:
            b.tube([r0 + lift, r1 + lift], [0.42, 0.42], ROOFDARK, 6)
        for r, c in ends:
            b.tube([r + lift, V(c[0], c[1], ze) + lift], [0.34, 0.34], ROOFDARK, 6)
    eaves(b, x0, x1, y0, y1, ze - thick)
    return r0, r1


def eaves(b, x0, x1, y0, y1, z, tile=DARKWOOD):
    c = [V(x0, y0, z), V(x1, y0, z), V(x1, y1, z), V(x0, y1, z)]
    for i in range(4):
        b.beam(c[i], c[(i + 1) % 4], 0.3, tile, 0.55)


def skirt(b, outer, inner, zo, zi, thick=0.45, fascia=DARKWOOD):
    """The lower ring of a two-tier roof: from the outer eave rectangle up to the inner one."""
    def corners(r, z):
        x0, x1, y0, y1 = r
        return [V(x0, y0, z), V(x1, y0, z), V(x1, y1, z), V(x0, y1, z)]

    o, i = corners(outer, zo), corners(inner, zi)
    for k in range(4):
        j = (k + 1) % 4
        b.prism([o[k], o[j], i[j], i[k]], (0, 0, -thick), GENTENG, TEAK)
        b.tube([i[k] + V(0, 0, 0.1), o[k] + V(0, 0, 0.1)], [0.34, 0.34], ROOFDARK, 6)
    eaves(b, *outer, zo - thick, fascia)


def shed(b, x0, x1, y_back, y_front, z_back, z_front, tile=GENTENG, thick=0.35):
    b.prism([(x0, y_front, z_front), (x1, y_front, z_front), (x1, y_back, z_back), (x0, y_back, z_back)],
            (0, 0, -thick), tile, TEAK if tile == GENTENG else tile)
    b.beam((x0, y_front, z_front - thick), (x1, y_front, z_front - thick), 0.3, DARKWOOD, 0.45)


def column(b, x, y, z0, z1, r=0.55, tile=TEAK, base=STONE, base_h=1.4, brace=True, axis="x"):
    b.box(x - r - 0.3, x + r + 0.3, y - r - 0.3, y + r + 0.3, z0, z0 + base_h, base, solid=True)
    b.box(x - r, x + r, y - r, y + r, z0 + base_h, z1, tile, solid=True)
    if brace:
        for s in (-1, 1):
            d = V(s, 0, 0) if axis == "x" else V(0, s, 0)
            b.beam(V(x, y, z1 - 2.4) + d * r, V(x, y, z1 - 0.4) + d * (r + 1.9), 0.35, tile)


def pot(b, x, y, z, s=1.0):
    b.cyl(x, y, z, z + 1.5 * s, 0.6 * s, POT, 0.9 * s)
    for i in range(7):
        a = i * math.tau / 7
        tip = V(x + math.cos(a) * 1.5 * s, y + math.sin(a) * 1.5 * s, z + (2.6 + 0.7 * (i % 2)) * s)
        b.beam((x, y, z + 1.4 * s), tip, 0.5 * s, LEAF if i % 2 else LEAF2, 0.14 * s)
    b.beam((x, y, z + 1.4 * s), (x, y, z + 4.0 * s), 0.35 * s, LEAF2, 0.2 * s)


def flag(b, x, y, h=22.0):
    b.box(x - 1.1, x + 1.1, y - 1.1, y + 1.1, 0, 0.9, STONE, solid=True)
    b.cyl(x, y, 0.9, h, 0.22, CHROME, sides=6)
    b.block(x - 0.25, x + 0.25, y - 0.25, y + 0.25, 0.9, h)
    b.cyl(x, y, h, h + 0.5, 0.35, GOLD, sides=6)
    # two-sided cloth with a small wave
    for tile, z0 in ((RED, h - 1.9), (PAPER, h - 3.8)):
        for i in range(3):
            xa, xb = x + 0.2 + i * 1.8, x + 0.2 + (i + 1) * 1.8
            ya, yb = y + 0.35 * math.sin(i * 2.1), y + 0.35 * math.sin((i + 1) * 2.1)
            q = [(xa, ya, z0), (xb, yb, z0), (xb, yb, z0 + 1.9), (xa, ya, z0 + 1.9)]
            b.fill(q, tile)
            b.fill(list(reversed(q)), tile)


def name_board(b, name, x, y, w, z0, h, tile=WOOD):
    b.box(x - w / 2, x + w / 2, y - 0.25, y + 0.25, z0, z0 + h, tile, solid=True)
    for s in (-1, 1):
        px = x + s * (w / 2 - 0.6)
        b.box(px - 0.3, px + 0.3, y + 0.2, y + 0.75, 0, z0 + h + 0.4, TEAK, solid=True)
    b.sign(name, x, y - 0.3, z0 + h / 2, w - 0.6, h - 0.4)


def low_wall(b, p0, p1, h=3.6, tile=CREAM, every=7.0):
    """A plastered yard wall with capped pillars between two ground points (axis aligned)."""
    p0, p1 = V(p0[0], p0[1], 0), V(p1[0], p1[1], 0)
    n = max(1, round((p1 - p0).length / every))
    along_x = abs(p1.x - p0.x) > abs(p1.y - p0.y)
    for i in range(n + 1):
        p = p0.lerp(p1, i / n)
        b.box(p.x - 0.6, p.x + 0.6, p.y - 0.6, p.y + 0.6, 0, h + 0.8, tile, solid=True)
        b.box(p.x - 0.8, p.x + 0.8, p.y - 0.8, p.y + 0.8, h + 0.8, h + 1.2, STONE)
    if along_x:
        b.box(p0.x, p1.x, p0.y - 0.35, p0.y + 0.35, 0, h, tile, solid=True)
    else:
        b.box(p0.x - 0.35, p0.x + 0.35, p0.y, p1.y, 0, h, tile, solid=True)


def stool(b, x, y, z, tile):
    b.box(x - 0.9, x + 0.9, y - 0.9, y + 0.9, z + 2.0, z + 2.4, tile, solid=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            b.beam((x + sx * 0.9, y + sy * 0.9, z), (x + sx * 0.6, y + sy * 0.6, z + 2.0), 0.3, tile)


def table(b, x, y, z, w, d, h, tile=WOOD):
    b.box(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z + h - 0.35, z + h, tile, solid=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            px, py = x + sx * (w / 2 - 0.35), y + sy * (d / 2 - 0.35)
            b.box(px - 0.18, px + 0.18, py - 0.18, py + 0.18, z, z + h - 0.35, TEAK)


def kentongan(b, x, y, top):
    b.beam((x, y, top), (x, y, top - 0.9), 0.12, BLACK)
    b.cyl(x, y, top - 5.2, top - 0.9, 0.75, WOOD, sides=8)
    b.box(x - 0.14, x + 0.14, y - 0.82, y - 0.6, top - 4.4, top - 1.8, BLACK)


# --- balai desa: joglo pendopo, office wing, paved yard --------------------------------------------
def balai():
    b = B()
    fl = 1.4
    b.box(-23.5, 23.5, -23, 23, 0, 0.25, PAVE)
    # pendopo
    b.box(-3, 21, -3, 21, 0, fl, FLOOR, solid=True)
    b.box(3, 15, -5.0, -3, 0, fl * 0.55, STONE, solid=True)
    for x in (-2, 5, 13, 20):
        column(b, x, -2, fl, 13.0, 0.6)
        column(b, x, 20, fl, 13.0, 0.6, brace=False)
    for x in (-2, 20):
        column(b, x, 9, fl, 13.0, 0.6, axis="y")
    for x in (5, 13):
        column(b, x, 9, fl, 17.6, 0.55, brace=False)
    wall(b, back(21), -3, 21, fl, 11.6, CREAM, holes=[(6, 12, fl, fl + 9.6)])
    door(b, ("x", 21, -1), 9, 6, fl, fl + 9.6)
    for x in (1, 17):
        window(b, ("x", 20.3, -1), x, 3.6, fl + 3.6, fl + 8.4)
    for x in (-3, 21):
        face = left(x) if x < 0 else right(x)
        wall(b, face, 12, 20.3, fl, 11.6, CREAM, holes=[(14.2, 17.8, fl + 3.6, fl + 8.4)])
        window(b, face, 16, 3.6, fl + 3.6, fl + 8.4)
    for y in (-2, 20):
        b.beam((-2, y, 12.7), (20, y, 12.7), 0.6, TEAK, 0.8)
    for x in (-2, 20):
        b.beam((x, -2, 12.7), (x, 20, 12.7), 0.6, TEAK, 0.8)
    for y in (3.5, 14.5):
        b.beam((3.5, y, 17.4), (14.5, y, 17.4), 0.6, TEAK, 0.8)
    skirt(b, (-5.5, 23.2, -6.5, 23.2), (3.0, 15.0, 3.0, 15.0), 12.6, 18.2)
    r0, r1 = hip(b, 2.6, 15.4, 2.6, 15.4, 18.0, 32.0, ridge_len=4.6)
    b.beam(r0 + V(-0.6, 0, 0.45), r1 + V(0.6, 0, 0.45), 0.8, GOLD, 0.7)
    for s, r in ((-1, r0), (1, r1)):
        b.beam(r + V(s * 0.5, 0, 0.5), r + V(s * 1.5, 0, 2.0), 0.55, GOLD)
    b.tube([(9, 9, 32.4), (9, 9, 33.4), (9, 9, 34.8)], [0.9, 0.55, 0.05], GOLD, 6)
    kentongan(b, 20.6, -4.2, 11.4)
    b.beam((20, -2, 11.6), (20.8, -4.4, 11.6), 0.4, TEAK)
    # office wing, its porch towards the yard
    b.box(-23, -5, -6.5, 16, 0, 0.9, FLOOR, solid=True)
    of = 0.9
    wall(b, front(0), -22.4, -5.6, of, of + 10, CREAM, holes=[(-20.4, -17.2, of + 3.2, of + 8), (-16, -11, of, of + 9), (-9.8, -6.8, of + 3.2, of + 8)])
    door(b, front(0), -13.5, 5, of, of + 9)
    for x in (-18.8, -8.3):
        window(b, front(0), x, 3.0, of + 3.2, of + 8, shutters=True)
    wall(b, left(-22.4), 0.7, 14.3, of, of + 10, CREAM, holes=[(5, 9, of + 3.2, of + 8)])
    window(b, left(-22.4), 7, 4, of + 3.2, of + 8)
    wall(b, right(-5.6), 0.7, 14.3, of, of + 10, CREAM)
    wall(b, back(15), -22.4, -5.6, of, of + 10, CREAM)
    for x in (-21.6, -14, -6.4):
        if x != -14:
            column(b, x, -5.4, of, of + 9.6, 0.45, base_h=1.0)
    hip(b, -23.5, -3.5, -7.5, 17, of + 10.2, 18.5, ridge_len=8)
    # yard
    low_wall(b, (22.8, -22), (22.8, -4.5), 3.2)
    flag(b, -5.8, -11.5, 23)
    name_board(b, "name", 11.5, -20.5, 11.0, 3.2, 3.6)
    # the ranking board under its own small roof
    for x in (13.6, 19.0):
        b.box(x - 0.25, x + 0.25, -9.6, -9.1, 0.25, 8.2, TEAK, solid=True)
    b.box(13.8, 18.8, -9.55, -9.15, 2.8, 7.4, WOOD, solid=True)
    shed(b, 13.0, 19.6, -9.0, -10.6, 8.9, 8.1, WOOD, 0.25)
    b.sign("ranking", 16.3, -9.6, 5.1, 4.8, 4.2)
    for x, y in ((1.6, -4.6), (16.4, -4.8)):
        pot(b, x, y, 0.25, 0.9)
    return b


# --- Rumah Pak RT: two storeys, gold columns, the new car ------------------------------------------
def car(b, x, y):
    """A black hatchback facing the gate, centred on (x, y)."""
    def hexa(z0, z1, a, c, tile):
        b.m.hexa([(x - a[0], y + a[1], z0), (x + a[0], y + a[1], z0), (x + a[0], y + a[2], z0), (x - a[0], y + a[2], z0),
                  (x - c[0], y + c[1], z1), (x + c[0], y + c[1], z1), (x + c[0], y + c[2], z1), (x - c[0], y + c[2], z1)], tile, 1000.0)

    hexa(1.0, 2.6, (3.9, -7.8, 7.8), (4.1, -8.0, 8.0), BLACK)
    hexa(2.6, 4.0, (4.1, -8.0, 8.0), (3.9, -7.4, 7.9), BLACK)
    hexa(4.0, 6.5, (3.8, -3.8, 7.7), (3.3, -1.4, 7.0), CARGLASS)
    hexa(6.5, 7.0, (3.4, -1.5, 7.1), (3.0, -0.8, 6.6), BLACK)
    for s in (-1, 1):
        b.beam((x + s * 3.55, y - 2.6, 4.0), (x + s * 3.2, y - 1.2, 6.6), 0.35, BLACK)
        b.box(x + s * 3.62 - 0.2, x + s * 3.62 + 0.2, y + 1.6, y + 2.2, 4.0, 6.5, BLACK)
        for wy in (-5.2, 5.0):
            b.tube([(x + s * 3.2, y + wy, 1.55), (x + s * 4.3, y + wy, 1.55)], [1.55, 1.55], BLACK, 10)
            b.tube([(x + s * 4.3, y + wy, 1.55), (x + s * 4.4, y + wy, 1.55)], [0.75, 0.75], CHROME, 10)
        b.box(x + s * 2.6 - 0.7, x + s * 2.6 + 0.7, y - 8.12, y - 7.9, 2.7, 3.5, PAPER)
    b.box(x - 2.0, x + 2.0, y - 8.1, y - 7.9, 1.7, 2.5, CHROME)
    b.block(x - 4.3, x + 4.3, y - 8, y + 8, 0, 6.8)


def pakrt():
    b = B()
    fl, f2, top = 1.2, 12.4, 22.8
    b.box(-4, 4, -23, -10.6, 0, 0.2, PAVE)
    b.box(-24, -10, -23, 9, 0, 0.15, STONE)
    # the house
    x0, x1, y0, y1 = -9.0, 15.0, -2.0, 18.0
    b.box(x0 - 0.4, x1 + 0.4, y0, y1 + 0.4, 0, fl, BLUE, solid=True)
    up_w = [(x0 + 1.8, x0 + 4.4), (x0 + 5.6, x0 + 8.2), (x1 - 8.2, x1 - 5.6), (x1 - 4.4, x1 - 1.8)]
    wall(b, front(y0), x0, x1, fl, f2, CREAM, holes=[(a, c, fl + 2.6, fl + 8.4) for a, c in up_w] + [(0, 6, fl, fl + 9.6)])
    wall(b, front(y0), x0, x1, f2, top, CREAM, holes=[(a, c, f2 + 2.6, f2 + 7.6) for a, c in up_w] + [(0.5, 5.5, f2, f2 + 8.8)])
    door(b, front(y0), 3, 6, fl, fl + 9.6)
    door(b, front(y0), 3, 5, f2, f2 + 8.8)
    for a, c in up_w:
        window(b, front(y0), (a + c) / 2, c - a, fl + 2.6, fl + 8.4, frame=TEAK)
        window(b, front(y0), (a + c) / 2, c - a, f2 + 2.6, f2 + 7.6, frame=TEAK)
        on(b, front(y0), GOLD, a - 0.8, c + 0.8, 0, 0.9, fl + 9.0, fl + 9.5)
        on(b, front(y0), GOLD, a - 0.8, c + 0.8, 0, 0.9, f2 + 8.2, f2 + 8.7)
    for face in (left(x0), right(x1)):
        wall(b, face, y0 + 0.7, y1 - 0.7, fl, top, CREAM, holes=[(5, 10, fl + 2.6, fl + 8.4), (5, 10, f2 + 2.6, f2 + 7.6)])
        window(b, face, 7.5, 5, fl + 2.6, fl + 8.4)
        window(b, face, 7.5, 5, f2 + 2.6, f2 + 7.6)
    wall(b, back(y1), x0, x1, fl, top, CREAM)
    for z0, z1, tile, out in ((f2 - 1.0, f2, BLUE, 0.3), (f2, f2 + 0.45, GOLD, 0.45), (top - 0.6, top, GOLD, 0.5)):
        b.box(x0 - out, x1 + out, y0 - out, y0, z0, z1, tile)
        b.box(x0 - out, x1 + out, y1, y1 + out, z0, z1, tile)
        b.box(x0 - out, x0, y0, y1, z0, z1, tile)
        b.box(x1, x1 + out, y0, y1, z0, z1, tile)
    r0, r1 = hip(b, x0 - 2.6, x1 + 2.6, y0 - 2.6, y1 + 2.6, top, 32.0, ridge_len=9)
    b.beam(r0 + V(-0.4, 0, 0.45), r1 + V(0.4, 0, 0.45), 0.8, GOLD, 0.7)
    for s, r in ((-1, r0), (1, r1)):
        b.tube([r + V(s * 0.4, 0, 0.6), r + V(s * 1.7, 0, 1.3), r + V(s * 1.6, 0, 2.6)], [0.55, 0.45, 0.15], GOLD, 6)
    b.tube([(3, 8, 32.6), (3, 8, 33.8), (3, 8, 35.4)], [1.3, 0.8, 0.05], GOLD, 6)
    # porch, the two oversized columns and the pediment
    b.box(x0 - 0.4, x1 + 0.4, -10, y0, 0, fl, FLOOR, solid=True)
    b.box(-2, 8, -11.6, -10, 0, fl * 0.5, FLOOR, solid=True)
    for x in (-3.6, 9.6):
        b.box(x - 1.5, x + 1.5, -10, -7, fl, fl + 2.8, CREAM, solid=True)
        b.box(x - 1.7, x + 1.7, -10.2, -6.8, fl + 2.8, fl + 3.4, GOLD)
        b.cyl(x, -8.5, fl + 3.4, top - 1.6, 1.05, IVORY, 0.9, 10)
        b.block(x - 1, x + 1, -9.5, -7.5, fl + 3.4, top)
        b.cyl(x, -8.5, fl + 3.4, fl + 4.2, 1.35, GOLD, sides=10)
        b.cyl(x, -8.5, top - 1.6, top, 0.95, GOLD, 1.7, 10)
        b.box(x - 1.7, x + 1.7, -10.2, -6.8, top, top + 0.5, GOLD)
    b.box(-6, 12, -10.4, -2, top + 0.5, top + 1.8, CREAM)
    b.box(-6.3, 12.3, -10.7, -2, top + 1.8, top + 2.3, GOLD)
    za, zp = top + 2.3, top + 7.4
    b.prism([(-5.2, -10.2, za), (11.2, -10.2, za), (3, -10.2, zp - 0.6)], (0, 0.5, 0), CREAM)
    for s in (-1, 1):
        b.prism([(3, -10.9, zp), (3 + s * 9.6, -10.9, za), (3 + s * 9.6, 2.0, za), (3, 2.0, zp)], (0, 0, -0.45), GENTENG, TEAK)
        b.beam((3 + s * 9.5, -10.9, za - 0.1), (3, -10.9, zp - 0.1), 0.45, GOLD, 0.8)
    b.tube([(3, -10.9, zp + 0.2), (3, 2, zp + 0.2)], [0.45, 0.45], ROOFDARK, 6)
    b.tube([(3, -10.9, zp), (3, -10.9, zp + 1.0), (3, -10.9, zp + 2.4)], [0.8, 0.5, 0.05], GOLD, 6)
    b.tube([(3, -10.25, za + 1.9), (3, -10.55, za + 1.9)], [1.3, 1.3], GOLD, 10)
    for s in (-1, 1):
        b.beam((3 + s * 1.2, -10.4, za + 1.5), (3 + s * 4.6, -10.4, za + 0.7), 0.3, GOLD, 0.8)
    # balcony
    b.box(-2.5, 8.5, -8.8, y0, f2 - 0.8, f2, CREAM, solid=True)
    b.box(-2.7, 8.7, -9.0, y0, f2 - 0.2, f2 + 0.15, GOLD)
    for i in range(10):
        b.cyl(-2.1 + i * 1.13, -8.5, f2 + 0.15, f2 + 2.9, 0.24, IVORY, sides=6)
    b.box(-2.6, 8.6, -8.85, -8.15, f2 + 2.9, f2 + 3.3, IVORY, solid=True)
    # satellite dish
    b.beam((x0 + 1, 5, 26.5), (x0 - 1.0, 4, 30.5), 0.3, CHROME)
    b.tube([(x0 - 1.0, 4, 30.5), (x0 - 1.4, 3.4, 31.1), (x0 - 1.55, 3.2, 31.3)], [0.4, 2.3, 2.6], CHROME, 12)
    b.tube([(x0 - 1.55, 3.2, 31.3), (x0 - 1.5, 3.25, 31.25)], [2.6, 0.05], IVORY, 12)
    # sofa and the money table on the porch
    b.box(11.2, 15, -5.6, -2.8, fl + 0.4, fl + 1.9, RED, solid=True)
    b.box(11.2, 15, -3.4, -2.4, fl + 1.9, fl + 4.0, RED, solid=True)
    for x in (10.7, 15.0):
        b.box(x - 0.1, x + 0.7, -5.8, -2.6, fl + 0.4, fl + 2.8, RED)
    table(b, 11.8, -8.0, fl, 4.6, 2.6, 2.3)
    b.box(10.4, 12.6, -8.5, -7.5, fl + 2.3, fl + 2.55, WOOD)
    b.box(10.7, 12.3, -8.3, -7.7, fl + 2.55, fl + 2.7, LEAF2)
    b.spots["table"] = [11.8, -8.0, fl + 2.3]
    # carport and car
    for x in (-22.6, -10.6):
        for y in (-10, 6):
            b.box(x - 0.35, x + 0.35, y - 0.35, y + 0.35, 0, 10.6, CREAM, solid=True)
    hip(b, -23.8, -9.4, -12, 8, 10.6, 14.0, ridge_len=8, thick=0.35)
    car(b, -16.6, -2.5)
    # lesehan with the chess board
    for x in (13.4, 21.0):
        for y in (-18.2, -12.0):
            b.box(x - 0.25, x + 0.25, y - 0.25, y + 0.25, 0, 1.3, BAMBOO, solid=True)
    b.box(13.0, 21.4, -18.6, -11.6, 1.3, 1.8, BAMBOO, solid=True)
    b.box(15.4, 19.0, -16.8, -13.4, 1.8, 2.15, TEAK)
    for i in range(6):
        for j in range(6):
            b.box(15.7 + i * 0.5, 16.2 + i * 0.5, -16.6 + j * 0.5, -16.1 + j * 0.5, 2.15, 2.2, IVORY if (i + j) % 2 else BLACK)
    for i in range(9):
        x, y = 15.9 + (i % 5) * 0.62, -16.4 + (i * 3 % 6) * 0.5
        b.cyl(x, y, 2.2, 2.9, 0.18, IVORY if i % 2 else BLACK, 0.06, 6)
    flag(b, 20.0, -4.0, 23)
    # yard wall and the open gate
    low_wall(b, (-23.4, 22), (23.4, 22), 3.8)
    for x in (-23.4, 23.4):
        low_wall(b, (x, -22), (x, 22), 3.8, every=7.3)
    for xa, xb in ((-23.4, -5.0), (5.0, 23.4)):
        b.box(xa, xb, -22.4, -21.6, 0, 1.4, CREAM, solid=True)
        for x in (xa, (xa + xb) / 2, xb):
            b.box(x - 0.6, x + 0.6, -22.6, -21.4, 0, 5.0, CREAM, solid=True)
            b.box(x - 0.8, x + 0.8, -22.8, -21.2, 5.0, 5.4, STONE)
        for z in (1.9, 4.0):
            b.box(xa, xb, -22.1, -21.9, z, z + 0.25, BLACK)
        x = xa + 1.3
        while x < xb - 0.9:
            b.box(x - 0.13, x + 0.13, -22.13, -21.87, 1.4, 4.7, BLACK)
            x += 1.15
        b.block(xa, xb, -22.3, -21.7, 1.4, 4.7)
    for s in (-1, 1):  # leaves swung inwards
        hinge, tip = V(s * 4.4, -21.6, 0), V(s * 6.6, -17.6, 0)
        for z in (0.9, 4.2):
            b.beam(hinge + V(0, 0, z), tip + V(0, 0, z), 0.3, BLACK)
        for i in range(6):
            p = hinge.lerp(tip, i / 5)
            b.beam(p + V(0, 0, 0.5), p + V(0, 0, 4.6 + 0.5 * math.sin(math.pi * i / 5)), 0.25, BLACK)
    for x, y in ((-6.2, -9.2), (17.5, -6.5), (20.5, 17), (20.5, 11)):
        pot(b, x, y, 0, 1.1)
    return b


# --- Warung Bu Tini --------------------------------------------------------------------------------
def warung():
    b = B()
    fl, top = 0.8, 12.6
    x0, x1, y0, y1 = -14.0, 13.0, -2.0, 14.0
    b.box(-15.5, 14.5, -12.5, y0, 0, fl, STONE, solid=True)
    b.box(-6, 3, -14.0, -12.5, 0, fl * 0.5, STONE, solid=True)
    b.box(x0, x1, y0, y1, 0, fl, STONE, solid=True)
    wall(b, front(y0), x0, x1, fl, top, YELLOW, holes=[(-12.6, -1.4, fl + 3.4, fl + 9.6), (1.0, 6.4, fl, fl + 9.2), (7.6, 11.6, fl + 3.4, fl + 8.2)])
    door(b, front(y0), 3.7, 5.4, fl, fl + 9.2)
    window(b, front(y0), 9.6, 4.0, fl + 3.4, fl + 8.2, frame=BLUE)
    for x in (x0, -0.6, x1 - 0.45):
        on(b, front(y0), BLUE, x, x + 0.45, 0, 0.25, fl, top)
    for face in (left(x0), right(x1)):
        wall(b, face, y0 + 0.7, y1 - 0.7, fl, top, YELLOW, holes=[(5, 9.4, fl + 3.4, fl + 8.2)])
        window(b, face, 7.2, 4.4, fl + 3.4, fl + 8.2, frame=BLUE)
    wall(b, back(y1), x0, x1, fl, top, YELLOW)
    # the shop behind the counter
    b.box(-12.6, -1.4, 3.0, 3.4, fl, top - 0.5, TEAK)
    for x in (-12.8, -1.4):
        b.box(x, x + 0.2, y0 + 0.7, 3.0, fl, top - 0.5, TEAK)
    goods = [RED, BANANA, NAVY, LEAFGREEN, PAPER, POT, WATER]
    for k, z in enumerate((fl + 4.6, fl + 7.0)):
        b.box(-12.4, -1.6, 1.8, 3.0, z, z + 0.25, WOOD)
        for i in range(11):
            x = -12.1 + i * 0.96
            b.box(x, x + 0.7, 2.1, 2.8, z + 0.25, z + 1.2 + 0.35 * ((i + k) % 3), goods[(i * 3 + k) % 7])
    b.box(-13.0, -1.0, -4.0, -1.6, fl, fl + 3.4, WOOD, solid=True)
    b.box(-13.4, -0.6, -4.3, -1.4, fl + 3.4, fl + 3.8, TEAK, solid=True)
    x = -12.6
    while x < -1.2:
        b.box(x, x + 0.18, -4.14, -4.0, fl + 0.3, fl + 3.1, TEAK)
        x += 1.45
    for x, fill in ((-12.1, BANANA), (-10.6, POT), (-9.1, RED), (-4.4, BANANA), (-2.8, POT)):
        b.cyl(x, -2.9, fl + 3.8, fl + 5.2, 0.65, fill, sides=8)
        b.cyl(x, -2.9, fl + 5.2, fl + 5.6, 0.7, WATER, sides=8)
        b.cyl(x, -2.9, fl + 5.6, fl + 5.9, 0.5, RED, sides=8)
    for i, mat in enumerate((RED, BANANA, NAVY, RED, BANANA, LEAFGREEN, GAS)):
        x = -11.4 + i * 1.25 + (0.9 if i > 2 else 0)
        b.beam((x + 0.4, -3.7, top - 0.9), (x + 0.4, -3.7, top - 1.3), 0.08, BLACK)
        for k in range(4):
            b.box(x, x + 0.85, -3.8, -3.65, top - 2.2 - k * 0.95, top - 1.35 - k * 0.95, mat)
    for i in range(5):  # bananas
        a = -0.8 + i * 0.4
        b.tube([(-13.6, -5.2, 10.0), (-13.6 + math.sin(a) * 1.0, -5.4, 9.0), (-13.6 + math.sin(a) * 0.9, -5.6, 7.9)], [0.2, 0.34, 0.12], BANANA, 6)
    b.beam((-13.6, -5.2, 11.3), (-13.6, -5.2, 10.0), 0.14, DARKWOOD)
    # roof and awning
    hip(b, x0 - 3, x1 + 3, y0 - 3, y1 + 3, top, 23.0)
    shed(b, x0 - 2.2, x1 + 1.4, -4.6, -10.8, 13.0, 11.2, SENG, 0.3)
    for x in (-15.2, -0.8, 12.8):
        b.box(x - 0.35, x + 0.35, -10.6, -9.9, fl, 11.0, TEAK, solid=True)
        for s in (-1, 1):
            b.beam((x, -10.25, 8.8), (x + s * 1.6, -10.25, 10.8), 0.3, TEAK)
    b.box(-7, 5.4, -9.2, -8.7, 12.4, 16.4, SWATCH_SIGN, solid=False)
    b.box(-7.3, 5.7, -9.15, -8.75, 12.1, 12.4, DARKWOOD)
    b.box(-7.3, 5.7, -9.15, -8.75, 16.4, 16.7, DARKWOOD)
    for x in (-5.5, 3.9):
        b.beam((x, -8.7, 14.0), (x, -6.4, 12.4), 0.3, DARKWOOD)
    b.sign("name", -0.8, -9.25, 14.4, 12.0, 3.6)
    # in front of the counter and the porch
    for i, (x, y) in enumerate(((-14.4, -6.0), (-14.4, -8.2), (-12.3, -6.0))):
        b.cyl(x, y, fl, fl + 2.0, 0.95, GAS, sides=10)
        b.cyl(x, y, fl + 2.0, fl + 2.5, 0.95, GAS, 0.5, 10)
        b.cyl(x, y, fl + 2.5, fl + 2.9, 0.4, CHROME, sides=6)
        b.block(x - 0.9, x + 0.9, y - 0.9, y + 0.9, fl, fl + 2.5)
    for x, y in ((-10.6, -9.6), (-8.2, -10.4)):
        b.cyl(x, y, fl, fl + 2.3, 1.0, WATER, sides=10)
        b.cyl(x, y, fl + 2.3, fl + 2.9, 1.0, WATER, 0.35, 10)
        b.cyl(x, y, fl + 2.9, fl + 3.3, 0.35, NAVY, sides=8)
        b.block(x - 1, x + 1, y - 1, y + 1, fl, fl + 2.6)
    # bench with a back, the gossip table and stools
    b.box(6.6, 12.6, -4.4, -2.6, fl + 1.9, fl + 2.3, WOOD, solid=True)
    for x in (6.9, 12.3):
        b.box(x - 0.25, x + 0.25, -4.3, -3.9, fl, fl + 1.9, TEAK)
        b.box(x - 0.25, x + 0.25, -3.0, -2.5, fl, fl + 5.0, TEAK)
    for z in (fl + 3.4, fl + 4.5):
        b.box(6.6, 12.6, -2.9, -2.5, z, z + 0.6, WOOD)
    table(b, 8.4, -7.2, fl, 5.2, 2.8, 2.9)
    b.spots["table"] = [8.4, -7.2, fl + 2.9]
    for x, y, t in ((4.6, -9.4, RED), (7.8, -10.4, NAVY), (11.2, -9.8, LEAFGREEN)):
        stool(b, x, y, fl, t)
    for x, y in ((-16.6, -11.0), (13.6, -11.4)):
        pot(b, x, y, 0, 1.2)
    return b


SWATCH_SIGN = (SW, 15)


# --- musala: two-tier tajug roof, serambi, bedug, wudhu ------------------------------------------
def musala():
    b = B()
    fl, top = 1.4, 12.6
    x0, x1, y0, y1 = -7.0, 12.0, -1.0, 14.0
    b.box(x0 - 0.8, x1 + 0.8, -10.5, y1 + 0.8, 0, fl, FLOOR, solid=True)
    b.box(-3, 8, -12.3, -10.5, 0, fl * 0.5, FLOOR, solid=True)
    wall(b, front(y0), x0, x1, fl, top, CREAM, holes=[(-5.4, -2.2, fl + 3.0, fl + 8.6), (-0.1, 5.1, fl, fl + 9.2), (7.2, 10.4, fl + 3.0, fl + 8.6)], band=(BLUE, 1.0))
    door(b, front(y0), 2.5, 5.2, fl, fl + 9.2)
    for x in (-3.8, 8.8):
        window(b, front(y0), x, 3.2, fl + 3.0, fl + 8.6, frame=GREEN)
    for face in (left(x0), right(x1)):
        wall(b, face, y0 + 0.7, y1 - 0.7, fl, top, CREAM, holes=[(4.6, 8.6, fl + 3.0, fl + 8.6)], band=(BLUE, 1.0))
        window(b, face, 6.6, 4.0, fl + 3.0, fl + 8.6, frame=GREEN)
    wall(b, back(y1), x0, x1, fl, top, CREAM, band=(BLUE, 1.0))
    for x in (x0, x1 - 0.5):
        on(b, front(y0), GREEN, x, x + 0.5, 0, 0.25, fl, top)
    # serambi
    for x in (-6.6, -1.4, 6.4, 11.6):
        column(b, x, -9.4, fl, 11.0, 0.45, base_h=2.0)
    b.beam((-7.4, -9.4, 10.9), (12.4, -9.4, 10.9), 0.5, GREEN, 0.7)
    shed(b, -9.0, 14.0, -3.0, -12.2, 12.9, 11.3, GENTENG, 0.4)
    # the two roofs
    skirt(b, (-9.4, 14.4, -3.4, 16.4), (-1.6, 6.6, 2.4, 10.6), 12.6, 18.4, fascia=GREEN)
    b.box(-1.2, 6.2, 2.8, 10.2, 17.4, 20.8, CREAM)
    for x in (-1.3, 5.9):
        for y in (2.7, 9.9):
            b.box(x, x + 0.4, y, y + 0.4, 17.8, 20.6, GREEN)
    hip(b, -3.8, 8.8, 0.2, 12.8, 20.4, 27.8, ridge_len=0.0)
    eaves(b, -3.8, 8.8, 0.2, 12.8, 19.9, GREEN)
    b.box(1.6, 3.4, 5.6, 7.4, 27.5, 28.2, GOLD)
    b.tube([(2.5, 6.5, 28.2), (2.5, 6.5, 28.9), (2.5, 6.5, 29.9), (2.5, 6.5, 30.6), (2.5, 6.5, 32.2)], [0.6, 1.35, 1.0, 0.3, 0.04], GOLD, 8)
    # bedug and kentongan on the serambi
    b.tube([(7.6, -5.4, fl + 4.6), (8.1, -5.4, fl + 4.6), (9.3, -5.4, fl + 4.6), (10.5, -5.4, fl + 4.6), (11.0, -5.4, fl + 4.6)], [1.9, 2.2, 2.35, 2.2, 1.9], WOOD, 10)
    for x, s in ((7.55, -1), (11.05, 1)):
        b.tube([(x, -5.4, fl + 4.6), (x + s * 0.15, -5.4, fl + 4.6)], [1.8, 1.8], IVORY, 10)
    for x in (8.2, 10.4):
        for s in (-1, 1):
            b.beam((x, -5.4 + s * 2.1, fl), (x, -5.4 - s * 1.2, fl + 3.2), 0.4, TEAK)
    b.block(7.4, 11.2, -7.4, -3.4, fl, fl + 6.8)
    kentongan(b, 12.9, -9.6, 10.6)
    b.beam((11.6, -9.4, 10.6), (13.0, -9.6, 10.6), 0.35, TEAK)
    # wudhu bay on the left
    b.box(-15.0, -7.8, -3.0, 9.0, 0, 0.35, WHITE, solid=True)
    b.box(-15.0, -14.3, -3.0, 9.0, 0.35, 4.4, WHITE, solid=True)
    b.box(-14.3, -7.8, 8.3, 9.0, 0.35, 4.4, WHITE, solid=True)
    b.box(-14.3, -7.8, -3.0, -2.4, 0.35, 1.1, WHITE, solid=True)
    for i in range(4):
        x = -13.3 + i * 1.5
        b.beam((x, 8.3, 3.4), (x, 7.6, 3.4), 0.25, CHROME)
        b.beam((x, 7.6, 3.4), (x, 7.6, 2.9), 0.2, CHROME)
    for y in (-2.6, 8.6):
        b.box(-10.2, -9.7, y - 0.25, y + 0.25, 0.35, 9.2, TEAK, solid=True)
    b.prism([(-7.0, -4.0, 10.9), (-7.0, 10.0, 10.9), (-15.8, 10.0, 8.9), (-15.8, -4.0, 8.9)], (0, 0, -0.35), GENTENG, TEAK)
    for y in (-2.6, 8.6):
        b.box(-14.9, -14.4, y - 0.25, y + 0.25, 4.4, 8.9, TEAK)
    # speaker pole, name board, sandals, plants
    b.cyl(14.8, -2.0, 0, 24, 0.35, STONE, sides=8)
    b.block(14.45, 15.15, -2.35, -1.65, 0, 24)
    for s in (-1, 1):
        b.tube([(14.8, -2.0, 22.6), (14.8 + s * 0.9, -2.2, 22.6), (14.8 + s * 2.4, -2.5, 22.6)], [0.35, 0.5, 1.35], IVORY, 10)
        b.tube([(14.8 + s * 2.4, -2.5, 22.6), (14.8 + s * 2.42, -2.5, 22.6)], [1.1, 0.05], BLACK, 10)
    name_board(b, "name", 11.5, -13.8, 7.4, 3.0, 3.0, GREEN)
    for x, y, t in ((-2.6, -12.9, RED), (-1.0, -13.3, LEAFGREEN), (3.6, -13.4, NAVY), (6.0, -13.0, PAPER)):
        for s in (-0.35, 0.35):
            b.box(x + s - 0.25, x + s + 0.25, y - 0.55, y + 0.55, 0, 0.22, t)
    for x, y in ((-9.0, -8.0), (-6.6, -12.0)):
        pot(b, x, y, 0, 1.1)
    return b


# --- polsek ----------------------------------------------------------------------------------------
def polsek():
    b = B()
    fl, top = 1.2, 13.0
    x0, x1, y0, y1 = -15.0, 13.0, 0.0, 16.0
    b.box(x0 - 0.5, x1 + 0.5, y0, y1 + 0.5, 0, fl, STONE, solid=True)
    b.box(-9, 9, -9.5, y0, 0, fl, FLOOR, solid=True)
    b.box(-4, 8, -11.2, -9.5, 0, fl * 0.5, FLOOR, solid=True)
    holes = [(-13.0, -9.0, fl + 3.4, fl + 8.6), (-6.4, -1.0, fl + 3.4, fl + 8.6), (2.0, 7.4, fl, fl + 9.2), (9.0, 12.0, fl + 3.4, fl + 8.6)]
    wall(b, front(y0), x0, x1, fl, top, WHITE, holes=holes, band=(BLUE, 2.6))
    door(b, front(y0), 4.7, 5.4, fl, fl + 9.2)
    for u, w in ((-11.0, 4.0), (-3.7, 5.4), (10.5, 3.0)):
        window(b, front(y0), u, w, fl + 3.4, fl + 8.6)
    for face in (left(x0), right(x1)):
        wall(b, face, y0 + 0.7, y1 - 0.7, fl, top, WHITE, holes=[(3, 6.6, fl + 3.4, fl + 8.6), (9.4, 13, fl + 3.4, fl + 8.6)], band=(BLUE, 2.6))
        for u in (4.8, 11.2):
            window(b, face, u, 3.6, fl + 3.4, fl + 8.6)
    wall(b, back(y1), x0, x1, fl, top, WHITE, band=(BLUE, 2.6))
    hip(b, x0 - 3, x1 + 3, y0 - 3, y1 + 3, top, 23.0)
    eaves(b, x0 - 3, x1 + 3, y0 - 3, y1 + 3, top - 0.9, BLUE)
    # porch canopy on two blue columns
    b.box(-9.5, 9.5, -10.0, -1.0, 11.4, 12.6, WHITE, solid=True)
    b.box(-9.7, 9.7, -10.2, -1.0, 11.2, 11.5, BLUE)
    b.box(-9.7, 9.7, -10.2, -1.0, 12.6, 12.9, BLUE)
    for x in (-8.0, 8.0):
        b.box(x - 1.0, x + 1.0, -9.6, -7.6, fl, fl + 3.0, BLUE, solid=True)
        b.box(x - 1.15, x + 1.15, -9.75, -7.45, fl + 3.0, fl + 3.5, WHITE)
        b.box(x - 0.7, x + 0.7, -9.3, -7.9, fl + 3.5, 11.2, BLUE, solid=True)
    b.box(-7.0, 6.0, -9.6, -9.0, 13.3, 17.3, NAVY)
    b.box(-7.3, 6.3, -9.55, -9.05, 13.0, 13.3, CHROME)
    b.box(-7.3, 6.3, -9.55, -9.05, 17.3, 17.6, CHROME)
    for x in (-5.5, 4.5):
        b.beam((x, -9.0, 15.4), (x, -6.0, 12.9), 0.3, DARKWOOD)
    b.sign("name", -0.5, -9.65, 15.3, 12.6, 3.6)
    b.cyl(8.2, -8.8, 12.9, 13.5, 1.0, CHROME, sides=10)
    b.tube([(8.2, -8.8, 13.5), (8.2, -8.8, 14.7), (8.2, -8.8, 15.2)], [0.85, 0.75, 0.2], RED, 10)
    # the desk, the very comfortable chair and the coffee
    b.box(-6.0, 0.2, -6.6, -4.2, fl, fl + 3.2, WOOD, solid=True)
    b.box(-6.3, 0.5, -6.9, -3.9, fl + 3.2, fl + 3.55, TEAK, solid=True)
    b.cyl(-1.0, -5.8, fl + 3.55, fl + 4.35, 0.45, PAPER, sides=8)
    b.spots["desk"] = [-3.0, -5.4, fl + 3.55]
    b.cyl(-3.2, -2.2, fl, fl + 2.0, 0.3, BLACK, sides=6)
    for a in range(5):
        t = a * math.tau / 5
        b.beam((-3.2, -2.2, fl + 0.3), (-3.2 + math.cos(t) * 1.4, -2.2 + math.sin(t) * 1.4, fl + 0.15), 0.25, BLACK)
    b.box(-4.9, -1.5, -3.4, -1.0, fl + 2.0, fl + 2.8, DARKWOOD)
    b.box(-4.7, -1.7, -1.5, -0.6, fl + 2.8, fl + 6.4, DARKWOOD)
    for x in (-5.0, -1.4):
        b.box(x - 0.35, x + 0.35, -3.0, -1.2, fl + 3.4, fl + 3.9, BLACK)
    # flag, a blank striped poster, the barrier, plants
    flag(b, 16.6, -2.0, 22)
    for x in (9.8, 17.2):
        b.box(x - 0.25, x + 0.25, -9.45, -8.95, 0, 9.4, TEAK, solid=True)
    b.box(10.0, 17.0, -9.4, -9.0, 3.6, 8.8, NAVY, solid=True)
    for off, t in ((0.0, PAPER), (1.5, BANANA)):
        b.prism([(10.0 + off, -9.45, 3.6), (11.1 + off, -9.45, 3.6), (16.0 + min(off, 1.0), -9.45, 8.8), (14.9 + off * 0.3, -9.45, 8.8)], (0, 0.04, 0), t)
    for x in (-17.0, -9.0):
        b.box(x - 0.45, x + 0.45, -15.45, -14.55, 0, 3.8, BLUE, solid=True)
    for i in range(7):
        b.beam((-16.6 + i * 1.1, -15.6, 3.3), (-15.5 + i * 1.1, -15.6, 3.3), 0.4, RED if i % 2 == 0 else PAPER, 0.65)
    b.block(-17, -9, -15.8, -15.4, 3.0, 3.6)
    b.spots["motor"] = [11.0, -13.5, 0]
    for x, y in ((-17.0, -1.0), (-16.6, 4.0), (-11.0, -3.0), (12.0, -3.0)):
        pot(b, x, y, 0, 1.2)
    return b


BUILDINGS = {"balai": balai, "pakrt": pakrt, "warung": warung, "musala": musala, "polsek": polsek}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    os.makedirs(S["TEX"], exist_ok=True)
    mat = save_atlas("hubs", cells())
    info = {}
    for name, fn in BUILDINGS.items():
        b = fn()
        m = b.m
        me = bpy.data.meshes.new("hub_" + name)
        me.from_pydata(m.v, [], m.f)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", [c for f in m.uv for uv in f for c in uv])
        me.materials.append(mat)
        me.update()
        bpy.context.scene.collection.objects.link(bpy.data.objects.new("hub_" + name, me))
        lo = [min(p[a] for p in m.v) for a in range(3)]
        hi = [max(p[a] for p in m.v) for a in range(3)]
        r = lambda seq: [round(float(v), 3) for v in seq]
        info[name] = {
            "size": r(hi[a] - lo[a] for a in range(3)),
            "centre": r((lo[a] + hi[a]) / 2 for a in range(3)),
            "boxes": [r(x) for x in b.boxes],
            "signs": {k: r(v) for k, v in b.signs.items()},
            "spots": {k: r(v) for k, v in b.spots.items()},
        }
        tris = sum(len(f) - 2 for f in m.f)
        print(f"HUB {name}: tris={tris} {'OVER' if tris > 19500 else 'ok'} x={lo[0]:.1f}..{hi[0]:.1f} y={lo[1]:.1f}..{hi[1]:.1f} z={lo[2]:.1f}..{hi[2]:.1f}")
    def lua(v):
        if isinstance(v, dict):
            return "{" + ",".join(f"{k}={lua(x)}" for k, x in v.items()) + "}"
        if isinstance(v, list):
            return "{" + ",".join(lua(x) for x in v) + "}"
        return repr(v)

    with open(os.path.join(HERE, "hubs_data.luau"), "w", newline="\n") as f:
        f.write("-- Written by build_desa_hubs.py; read by tools/studio/village_install.luau.\nreturn " + lua(info) + "\n")
    blend = os.path.join(HERE, "desa_hubs.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "desa_hubs.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
