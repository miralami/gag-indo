"""Build the Pasar Desa front hall (pasar_muka) and back-wall dressing (pasar_belakang).

    blender --background --factory-startup --python assets/pasar_muka/build_pasar_muka.py

Writes textures/pasar_muka_atlas.png, pasar_muka.blend, pasar_muka.glb and boxes.json.
1 Blender unit = 1 stud, ground z = 0, front (alun-alun side) faces -Y. The origin is the market's own
origin (centre of its 100 x 87 footprint), so the pieces drop onto the existing diorama as they are.
The front shares its paint, shutters, vent blocks and zinc with pasar_samping: those painters come from
assets/village_set3 (which itself reuses village_set2).
"""

import json
import math
import os

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "textures")
CELL = 256
ATLAS_W, ATLAS_H = 1024, 2048  # 4 x 8 cells

_src = os.path.join(HERE, "..", "village_set3", "build_village_set3.py")
_code = open(_src, encoding="utf-8").read().rstrip()
assert _code.endswith("\nmain()")
S3 = {"__file__": os.path.abspath(_src), "__name__": "set3"}
exec(compile(_code[: -len("main()")], _src, "exec"), S3)


def V(*a):
    return Vector(a)


UP = V(0, 0, 1)

# ---------------------------------------------------------------------------------------------
# Atlas: 4 x 8 cells of 256 px, same painting style as rumah_desa / village_set. Row 0 = v bottom.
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
        t = t + a * noise(cx * 2**o, cy * 2**o, seed + o)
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


def wuwung():
    u, v = grid()
    seg = (u * 5) % 1
    shade = np.where(seg < 0.06, 0.6, 1.0) * (0.85 + 0.3 * fbm(8, 8, 41))
    return paint("8f3524", shade)


def plaster(seed, dirty):
    u, v = grid()
    g = paint("f1e8d2", (0.91 + 0.12 * fbm(24, 24, seed)) * (0.92 + 0.11 * fbm(4, 4, seed + 1)))
    if dirty:
        g = mix(g, paint("8a7356"), (1 - step(0.0, 0.55, v)) * (0.3 + 0.55 * fbm(14, 5, seed + 2)))
    return g


def timber(h, seed, n):
    u, v = grid()
    grain = fbm(24, 4, seed)
    lines = 0.5 + 0.5 * np.sin(u * 90 + grain * 16)
    tone = np.random.default_rng(seed).random(n + 1)[np.floor(u * n).astype(int)]
    g = paint(h, 0.78 + 0.15 * lines + 0.22 * tone + 0.2 * (fbm(6, 6, seed + 2) - 0.5))
    gap = np.abs((u * n) % 1 - 0.5)
    return mix(g, paint("2b2118"), step(0.44, 0.49, gap) * 0.75)


def louvre():
    """One shutter leaf: painted frame around slanted green slats."""
    u, v = grid()
    sl = (v * 11) % 1
    g = paint("3f7356", 0.55 + 0.65 * step(0.1, 0.8, sl) - 0.35 * step(0.86, 0.98, sl))
    frame = (u < 0.13) | (u > 0.87) | (v < 0.07) | (v > 0.93) | (np.abs(v - 0.5) < 0.035)
    g = mix(g, paint("356449", 1.05), frame * 1.0)
    g = mix(g, paint("8a5a38"), step(0.72, 0.8, fbm(13, 13, 83)) * 0.6)
    return g * (0.9 + 0.18 * fbm(8, 8, 84))[..., None]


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


def signboard():
    u, v = grid()
    g = paint("9e2f24", 0.88 + 0.14 * np.sin(v * 70 + fbm(3, 20, 5) * 14) * 0.5 + 0.16 * (fbm(6, 6, 6) - 0.5))
    gap = np.abs((v * 4) % 1 - 0.5)
    return mix(g, paint("5a1a14"), step(0.45, 0.49, gap) * 0.55)


def banner(h, seed):
    """Faded cloth banner: white border, two washed-out bands, no lettering."""
    u, v = grid()
    g = paint(h, 0.92 + 0.3 * (fbm(5, 2, seed) - 0.5) + 0.1 * np.sin(u * 14 + fbm(3, 3, seed) * 5))
    g = mix(g, paint("e6d6ae"), ((u < 0.08) | (u > 0.92) | (v > 0.94)) * 0.85)
    ring = np.hypot(u - 0.5, (v - 0.66) * 2.6)
    g = mix(g, paint("e6d6ae"), (np.abs(ring - 0.27) < 0.05) * 0.8)
    return mix(g, paint("d9ccb0"), step(0.4, 0.85, fbm(6, 6, seed + 2)) * 0.55)


def rattan():
    u, v = grid()
    g = paint("c2955a", 0.65 + 0.3 * np.abs(np.sin(u * 10 * np.pi)) + 0.2 * (np.floor(v * 14) % 2))
    return mix(g, paint("4a3420"), (np.abs((v * 14) % 1 - 0.5) > 0.4) * 0.7)


def swatches(cols):
    out = np.zeros((CELL, CELL, 3))
    h = CELL // 2
    for i, c in enumerate(cols):
        r, k = divmod(i, 2)
        img = paint(c, 0.86 + 0.28 * fbm(12, 12, 200 + i))
        out[r * h : (r + 1) * h, k * h : (k + 1) * h] = img[::2, ::2]
    return out


def dark():
    u, v = grid()
    g = paint("2c2a2a", 0.85 + 0.3 * fbm(8, 8, 16))
    return mix(g, paint("8a6a45"), (np.abs((v * 7) % 1 - 0.5) < 0.16) * 0.75)


def keramik():
    """Glazed 1970s wall tiles, 4 x 4 per cell, a few of them chipped."""
    u, v = grid()
    tone = np.random.default_rng(120).random((4, 4))[(v * 4).astype(int), (u * 4).astype(int)]
    g = paint("3f7f78", (0.86 + 0.22 * tone) * (0.92 + 0.14 * fbm(10, 10, 121)))
    fu, fv = (u * 4) % 1, (v * 4) % 1
    g = mix(g, paint("d7efe6"), ((fu > 0.12) & (fu < 0.3) & (fv > 0.7) & (fv < 0.86)) * 0.35)
    g = mix(g, paint("cfc5ae"), step(0.74, 0.77, fbm(9, 9, 122)) * 0.8)
    return mix(g, paint("d9cfb8"), ((fu < 0.05) | (fv < 0.05)) * 1.0)


def tegel():
    u, v = grid()
    check = (np.floor(u * 4) + np.floor(v * 4)) % 2
    g = mix(paint("a83226"), paint("93402d"), check) * (0.88 + 0.2 * fbm(12, 12, 102))[..., None]
    fu, fv = (u * 4) % 1, (v * 4) % 1
    return mix(g, paint("5b4a38"), ((fu < 0.03) | (fv < 0.03)) * 1.0)


(GENTENG, WUWUNG, PLASTER, BURLAP, KAYU, PAPAN, LOUVRE, BATU, SIGN, KERAMIK, SWATCH2, BANNER_R,
 BANNER_Y, RATAN, SWATCH, DARK, P_CREAM, P_MINT, P_SKY, P_OCHRE, P_PINK, P_WHITE, P_RED, DOOR_A,
 DOOR_B, ROSTER, SP_YELLOW, SP_GREEN, SP_WHITE, SENG, SENG2, TEGEL) = range(32)
CHILI, JERUK, SAYUR, PUTIH = [(SWATCH, q) for q in range(4)]
BIRU, HIJAU, IRON, AIR = [(SWATCH2, q) for q in range(4)]
KUNING = BANNER_Y


def make_atlas():
    wall, door, cloth, seng = S3["wall_paint"], S3["rolling"], S3["spanduk"], S3["seng"]
    cells = [
        genteng(), wuwung(), plaster(51, False), S3["plain_burlap"](), timber("7a5236", 101, 4),
        timber("b98a5a", 100, 6), louvre(), stones(), signboard(), keramik(),
        swatches(["2f68a8", "3a8a4e", "33363b", "a9d3e6"]), banner("b23a2c", 21), banner("cf9a2e", 31), rattan(),
        swatches(["c8301f", "e88a1e", "5f9a33", "f2ecd8"]), dark(),
        # same colours and seeds as pasar_samping, so front and side match
        wall("eeddb0", 410), wall("a9d6bd", 420), wall("a5cbdc", 430), wall("e0a94e", 440), wall("e3a9a0", 520),
        wall("f1ece0", 500, 0.25), wall("c03a2c", 510, 0.3), door("9aa6a4", 450), door("5b8aa8", 460), S3["roster"](),
        cloth("eabf3a", "b23a28", 470), cloth("3f8a58", "f0e4b8", 480), cloth("eee9da", "2f6ea8", 490),
        seng("8d918d", "874522", 110, 0.46), seng("6f8a94", "8f4a22", 130, 0.36), tegel(),
    ]
    assert len(cells) == 32
    img = np.ones((ATLAS_H, ATLAS_W, 4))
    for i, cell in enumerate(cells):
        r, c = divmod(i, 4)
        img[r * CELL : (r + 1) * CELL, c * CELL : (c + 1) * CELL, :3] = np.clip(cell, 0, 1)
    os.makedirs(TEX, exist_ok=True)
    bim = bpy.data.images.new("pasar_muka_atlas", ATLAS_W, ATLAS_H, alpha=False)
    bim.pixels.foreach_set(img.astype(np.float32).ravel())
    bim.filepath_raw = os.path.join(TEX, "pasar_muka_atlas.png")
    bim.file_format = "PNG"
    bim.save()
    bim.pack()
    mat = bpy.data.materials.new("PasarMuka")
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


# ---------------------------------------------------------------------------------------------
# Mesh builder: every planar face is cut into texture-cell pieces so the atlas tiles cleanly.
# ---------------------------------------------------------------------------------------------


def rect(tile):
    q = None
    if isinstance(tile, tuple):
        tile, q = tile
    r, c = divmod(tile, 4)
    u0, v0, su, sv = c / 4, r / 8, 1 / 4, 1 / 8
    if q is not None:
        su, sv = su / 2, sv / 2
        u0 += (q % 2) * su
        v0 += (q // 2) * sv
    pu, pv = 3 / ATLAS_W, 3 / ATLAS_H
    return u0 + pu, v0 + pv, su - 2 * pu, sv - 2 * pv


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
        self.v, self.f, self.uv = [], [], []

    def raw(self, pts, uvs, tile):
        u0, v0, du, dv = rect(tile)
        n = len(self.v)
        self.v.extend(pts)
        self.f.append(list(range(n, n + len(pts))))
        self.uv.append([(u0 + min(1, max(0, a)) * du, v0 + min(1, max(0, b)) * dv) for a, b in uvs])

    def poly(self, pts, tile, cell=12.0, fit=False):
        """Convex planar polygon (ccw seen from its front). `cell` = studs per atlas cell, a number
        or (su, sv). fit=True stretches the whole cell over the face instead (signs, shutters)."""
        pts = [Vector(p) for p in pts]
        n = Vector((0, 0, 0))
        for i in range(1, len(pts) - 1):
            n += (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
        if n.length < 1e-6:
            return
        n.normalize()
        a = UP.cross(n)
        a = V(1, 0, 0) if a.length < 1e-4 else a.normalized()
        b = n.cross(a)
        flat = [(p.dot(a), p.dot(b)) for p in pts]
        lo_u, lo_v = min(f[0] for f in flat), min(f[1] for f in flat)
        if fit:
            w = max(f[0] for f in flat) - lo_u
            h = max(f[1] for f in flat) - lo_v
            self.raw(pts, [((u - lo_u) / w, (v - lo_v) / h) for u, v in flat], tile)
            return
        su, sv = cell if isinstance(cell, tuple) else (cell, cell)
        local = [(u - lo_u, v - lo_v) for u, v in flat]
        depth = pts[0].dot(n)
        hi_u, hi_v = max(f[0] for f in local), max(f[1] for f in local)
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
                self.raw(
                    [a * (u + lo_u) + b * (v + lo_v) + n * depth for u, v in clean],
                    [((u - i * su) / su, (v - j * sv) / sv) for u, v in clean],
                    tile,
                )

    def hexa(self, c, tile, cell=12.0, skip="", fit=""):
        """8 corners: bottom 0-3 ccw from above starting front-left, top 4-7."""
        c = [Vector(p) for p in c]
        sides = {"d": (0, 3, 2, 1), "u": (4, 5, 6, 7), "f": (0, 1, 5, 4), "r": (1, 2, 6, 5),
                 "b": (2, 3, 7, 6), "l": (3, 0, 4, 7)}
        for k, ids in sides.items():
            if k not in skip:
                self.poly([c[i] for i in ids], tile, cell, fit=k in fit)

    def box(self, x0, x1, y0, y1, z0, z1, tile, cell=12.0, skip="", fit="", top=1.0):
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        pts = []
        for z, k in ((z0, 1.0), (z1, top)):
            for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
                pts.append(V(cx + (x - cx) * k, cy + (y - cy) * k, z))
        self.hexa(pts, tile, cell, skip, fit)

    def beam(self, p0, p1, w, tile, h=None, cell=8.0):
        p0, p1 = Vector(p0), Vector(p1)
        d = (p1 - p0).normalized()
        s = d.cross(UP)
        s = V(1, 0, 0) if s.length < 1e-4 else s.normalized()
        t = s.cross(d)
        s *= w / 2
        t *= (h or w) / 2
        self.hexa([p0 - s - t, p0 + s - t, p1 + s - t, p1 - s - t,
                   p0 - s + t, p0 + s + t, p1 + s + t, p1 - s + t], tile, cell)

    def prism(self, centre, r0, r1, height, tile, sides=8, cap=True):
        c = Vector(centre)
        lo = [c + V(math.cos(math.tau * i / sides) * r0, math.sin(math.tau * i / sides) * r0, 0) for i in range(sides)]
        hi = [c + V(math.cos(math.tau * i / sides) * r1, math.sin(math.tau * i / sides) * r1, height) for i in range(sides)]
        for i in range(sides):
            j = (i + 1) % sides
            self.poly([lo[i], lo[j], hi[j], hi[i]], tile, fit=True)
        if cap:
            self.poly(hi, tile, fit=True)
            self.poly(list(reversed(lo)), tile, fit=True)

    def cloth(self, pts, tile):
        """Two-sided quad that shows the whole cell (awnings, banners)."""
        pts = [Vector(p) for p in pts]
        self.poly(pts, tile, fit=True)
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized() * 0.04
        self.poly([p - n for p in reversed(pts)], tile, fit=True)

    def tris(self):
        return sum(len(f) - 2 for f in self.f)


colliders = []
boards = []  # blank cloth signs besides the main board


def collide(name, x0, x1, y0, y1, z0, z1):
    colliders.append({"name": name, "min": [x0, y0, z0], "max": [x1, y1, z1]})


# ---------------------------------------------------------------------------------------------
# Architecture
# ---------------------------------------------------------------------------------------------
S, R, D, B = Mesh(), Mesh(), Mesh(), Mesh()  # structure, roofs, details, back wall

ROOF_CELL = (7.0, 8.4)


def hip(eave, top, z0, z1, inner=0, fascia=KAYU, ridge=True, soffit=KAYU):
    """Hip roof from eave rectangle (x0,x1,y0,y1) at z0 to a top rectangle at z1.
    inner = -1 / +1 marks the low-x / high-x end as butting into a wall (no end slope trim)."""
    ex0, ex1, ey0, ey1 = eave
    tx0, tx1, ty0, ty1 = top
    e = [V(ex0, ey0, z0), V(ex1, ey0, z0), V(ex1, ey1, z0), V(ex0, ey1, z0)]
    t = [V(tx0, ty0, z1), V(tx1, ty0, z1), V(tx1, ty1, z1), V(tx0, ty1, z1)]
    closed = {3: inner == -1, 1: inner == 1}
    for i in range(4):
        j = (i + 1) % 4
        if closed.get(i):
            continue
        face = [e[i], e[j], t[j], t[i]]
        clean = [p for k, p in enumerate(face) if (p - face[k - 1]).length > 1e-4]
        R.poly(clean, GENTENG, ROOF_CELL)
        down = V(0, 0, -0.5)
        R.poly([p + down for p in reversed(clean)], soffit, 8.0)
        R.poly([e[i] + down, e[j] + down, e[j] + V(0, 0, 0.05), e[i] + V(0, 0, 0.05)], fascia, (8.0, 2.0))
    if ridge:
        lift = V(0, 0, 0.25)
        for i in range(4):
            if (i in (0, 3) and inner == -1 and i == 3) or (inner == -1 and i == 0 and False):
                pass
            end_inner = (inner == -1 and i in (0, 3)) or (inner == 1 and i in (1, 2))
            if not end_inner:
                R.beam(e[i] + lift, t[i] + lift, 0.85, WUWUNG, 0.7)
        if abs(ty1 - ty0) < 0.01:
            R.beam(t[0] + lift, t[1] + lift, 1.3, WUWUNG, 1.0)


def shutters(m, cx, y, z0, z1, w, face=-1):
    """Indonesian jendela on a wall facing -Y (face=-1) or +Y: framed dark opening with a mullion and
    two louvred leaves swung open flat against the plaster. `w` is the overall width."""
    d = face

    def box(x0, x1, dy0, dy1, a, b, tile, **kw):
        ys = sorted((y + d * dy0, y + d * dy1))
        m.box(x0, x1, ys[0], ys[1], a, b, tile, **kw)

    side = "f" if d < 0 else "b"
    back = "b" if d < 0 else "f"
    half = w * 0.23
    box(cx - half - 0.3, cx + half + 0.3, -0.05, 0.3, z0 - 0.3, z1 + 0.3, PAPAN, skip=back)
    box(cx - half, cx + half, 0.3, 0.36, z0, z1, DARK, skip=back)
    box(cx - 0.12, cx + 0.12, 0.36, 0.48, z0, z1, PAPAN, skip=back + "du")
    for s in (-1, 1):
        x0, x1 = sorted((cx + s * (half + 0.3), cx + s * w / 2))
        box(x0, x1, 0.0, 0.35, z0 - 0.1, z1 + 0.1, LOUVRE, skip=back, fit=side)
    box(cx - half - 0.6, cx + half + 0.6, 0.0, 0.75, z0 - 0.65, z0 - 0.3, KAYU, skip=back)
    box(cx - half - 0.5, cx + half + 0.5, 0.0, 0.6, z1 + 0.3, z1 + 0.65, KAYU, skip=back)


YF, YB = -50.5, -40.5  # wing colonnade centre lines (front, back)
CF, CB = -52.6, -40.0  # central block front and back faces
WING_X = [16.0, 24.4, 32.8, 41.2, 49.6]
FY = -51.35  # painted street face of the wings
EX = 50.45  # painted end face of the wings
WALLS = {-1: (P_SKY, P_OCHRE, P_MINT, P_PINK), 1: (P_MINT, P_PINK, P_CREAM, P_SKY)}  # from the gate outwards
CLOTHS = {-1: (SP_GREEN, SP_WHITE), 1: (SP_YELLOW, SP_GREEN)}


def quad(m, pts, tile, normal, cell=10.0, fit=False):
    """Planar quad turned to face `normal`."""
    pts = [Vector(p) for p in pts]
    n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
    m.poly(pts if n.dot(V(*normal)) > 0 else pts[::-1], tile, cell, fit)


def pier(x, half, inner, outer, s, top):
    """Concrete column: the two neighbouring shops' paint, a tiled foot and a white pilaster strip."""
    for tile, side in ((inner, -s), (outer, s)):
        x0, x1 = sorted((x, x + side * half))
        S.box(x0, x1, FY, -49.65, 2.6, 9.6, tile, 10, skip="du")
    f = half + 0.2
    S.box(x - f, x + f, FY - 0.2, -49.45, 0, 2.6, KERAMIK, 2.6, skip="d")
    S.box(x - 0.3, x + 0.3, FY - 0.25, FY, 2.6, top, P_WHITE, 8, skip="bdu")


def post(x, y):
    S.box(x - 0.65, x + 0.65, y - 0.65, y + 0.65, 0, 2.6, KERAMIK, 2.6, skip="d")
    S.box(x - 0.5, x + 0.5, y - 0.5, y + 0.5, 2.6, 14.2, P_WHITE, 8, skip="du")
    collide("post", x - 0.7, x + 0.7, y - 0.7, y + 0.7, 0, 14.2)


def awning(p0, p1, out, zw, ze, reach, tile, open_end=None):
    """Lean-to roof along the wall line p0-p1 (x, y), leaning `out` (unit x, y). `open_end` (0 or 1) gets no gable."""
    o = V(out[0], out[1], 0)
    a, b = V(p0[0], p0[1], 0), V(p1[0], p1[1], 0)
    e0, e1, w0, w1 = a + o * reach + UP * ze, b + o * reach + UP * ze, a + UP * zw, b + UP * zw
    up = o + UP
    quad(R, [e0, e1, w1, w0], tile, up, fit=True)
    low = V(0, 0, -0.2)
    quad(R, [e0 + low, e1 + low, w1 + low, w0 + low], PAPAN, -up, 8)
    quad(R, [e0 - UP * 0.4, e1 - UP * 0.4, e1, e0], KAYU, o, (8, 2))
    quad(R, [e0 - UP * 0.4, e1 - UP * 0.4, e1, e0], KAYU, -o, (8, 2))
    along = (b - a).normalized()
    for end, (c, k) in enumerate(((a, 1), (b, -1))):
        for sgn in (-1, 1) if end != open_end else ():  # closed gable ends
            tri = [c + UP * zw, c + o * reach + UP * ze, c + UP * (ze - 0.2)]
            n = (tri[1] - tri[0]).cross(tri[2] - tri[0])
            R.poly(tri if n.dot(along) * sgn > 0 else tri[::-1], PAPAN, 6)
        q = c + along * 0.4 * k
        R.beam(q + UP * 8.9, q + o * (reach - 0.5) + UP * (ze - 0.2), 0.22, IRON)


def vent(x, y, z, w=3.0, h=2.6):
    S.poly([(x - w / 2, y - 0.06, z), (x + w / 2, y - 0.06, z), (x + w / 2, y - 0.06, z + h), (x - w / 2, y - 0.06, z + h)],
           ROSTER, fit=True)
    S.box(x - w / 2 - 0.25, x + w / 2 + 0.25, y - 0.35, y, z - 0.35, z, P_WHITE, 8, skip="b")
    S.box(x - w / 2 - 0.15, x + w / 2 + 0.15, y - 0.3, y, z + h, z + h + 0.25, P_WHITE, 8, skip="b")


def cloth_sign(name, x, y, z, w, h, tile):
    """Blank spanduk tied to the wall; the game writes on it."""
    D.poly([(x - w / 2, y - 0.2, z), (x + w / 2, y - 0.2, z), (x + w / 2, y - 0.2, z + h), (x - w / 2, y - 0.2, z + h)],
           tile, fit=True)
    for s in (-1, 1):
        D.beam((x + s * w / 2, y - 0.18, z + h - 0.1), (x + s * (w / 2 + 0.5), y - 0.05, z + h + 0.5), 0.09, IRON)
    boards.append({"name": name, "centre": [round(x, 2), round(z + h / 2, 2), round(-(y - 0.25), 2)], "size": [w, h],
                   "facing": "+Z"})


def cable(pts, sag, w=0.13):
    for a, b in zip(pts, pts[1:]):
        a, b = Vector(a), Vector(b)
        prev = a
        for k in range(1, 5):
            t = k / 4
            p = a.lerp(b, t) + V(0, 0, -sag * 4 * t * (1 - t))
            D.beam(prev, p, w, IRON)
            prev = p


def lamp(x, y, z):
    """Bare energy-saving bulb on a cable, as over every market stall."""
    D.box(x - 0.05, x + 0.05, y - 0.05, y + 0.05, z - 1.2, z, IRON, skip="du")
    D.prism((x, y, z - 1.35), 0.55, 0.15, 0.35, P_WHITE, 6)
    D.prism((x, y, z - 1.75), 0.2, 0.26, 0.4, PUTIH, 6)


def meter(x, y, z=6.2):
    D.box(x - 0.45, x + 0.45, y - 0.4, y, z, z + 1.4, P_WHITE, 6, skip="b")
    D.box(x - 0.25, x + 0.25, y - 0.45, y - 0.4, z + 0.75, z + 1.15, IRON, 6, skip="b")
    D.box(x - 0.06, x + 0.06, y - 0.12, y, z + 1.4, 9.5, IRON, 6, skip="bdu")


def bunting(p0, p1, sag, n):
    p0, p1 = Vector(p0), Vector(p1)

    def at(t):
        return p0.lerp(p1, t) + V(0, 0, -sag * 4 * t * (1 - t))

    for i in range(n):
        a, b = at((i + 0.12) / n), at((i + 0.88) / n)
        tip = (a + b) / 2 + V(0, 0, -1.25)
        tile = CHILI if i % 2 == 0 else PUTIH
        D.poly([a, tip, b], tile, fit=True)
        D.poly([b, tip, a], tile, fit=True)
    for i in range(6):
        D.beam(at(i / 6), at((i + 1) / 6), 0.09, IRON)


def wing(s):
    """Two shops of two painted bays each. Every shop is a closed room; the only way into the market is the gate.
    The outer shop has the shutter of its last bay down, the others are half up. The goods are in isi_depan()."""

    def span(a, b):
        return sorted((s * a, s * b))

    walls = WALLS[s]
    # floor apron, one low step, so the hall reads as a building and stays walkable
    x0, x1 = span(16, 51)
    S.box(x0, x1, YF - 1.6, YB + 1.2, -0.2, 0.35, BATU, 6, skip="du")
    S.poly([(x0, YF - 1.6, 0.35), (x1, YF - 1.6, 0.35), (x1, YB + 1.2, 0.35), (x0, YB + 1.2, 0.35)], TEGEL, 6)
    tops = [21.0 + (0.55 if i % 2 else 0.0) for i in range(4)]
    for i, x in enumerate(WING_X[1:]):
        last = i == 3
        pier(s * x, 0.85 if last else 0.95, walls[i], walls[min(3, i + 1)], s, tops[i])
        h = 1.5 if last else 1.2
        collide("pier", s * x - h, s * x + h, YF - h, YF + h, 0, 14.2)
        post(s * x, YB)

    for i in range(4):
        wall, top = walls[i], tops[i]
        x0, x1 = span(WING_X[i], EX if i == 3 else WING_X[i + 1])
        a, b = span(WING_X[i] + (0.95 if i else 0.75), WING_X[i + 1] - (0.85 if i == 3 else 0.95))
        cx = s * (WING_X[i] + WING_X[i + 1]) / 2
        signed = i in (1, 3)
        S.box(x0, x1, FY, FY + 1.0, 9.6, top, wall, 10, skip="u")
        S.box(x0, x1, YB - 0.5, YB + 0.5, 14.2, top, P_WHITE, 10, skip="u")
        S.box(a - 0.1, b + 0.1, FY - 0.35, FY, 9.6, 10.4, IRON, 8, skip="b")  # shutter housing
        for x in (a + 0.12, b - 0.12):
            S.box(x - 0.14, x + 0.14, FY - 0.16, FY + 0.1, 0.35, 9.6, P_WHITE, 8, skip="bdu")
        if signed:  # rolling door: half up over the inner shop, down in the last bay
            zd = 7.7 if i == 1 else 0.6
            if i == 3:
                collide("door", a, b, FY + 0.2, FY + 0.6, 0, 9.6)
            S.box(a, b, FY + 0.3, FY + 0.45, zd, 9.6, DOOR_A if i == 1 else DOOR_B, skip="lrdu", fit="fb")
            S.box(a, b, FY + 0.22, FY + 0.53, zd - 0.25, zd, IRON, 8, skip="lr")
        roof = (SENG, GENTENG, SENG2, GENTENG)[i]
        dz = 0.35 * (i % 2)
        corner = (1 if s > 0 else 0) if i == 3 else None
        ax0, ax1 = x0 + (0 if corner == 0 else 0.05), x1 - (0 if corner == 1 else 0.05)
        awning((ax0, FY), (ax1, FY), (0, -1), 12.9 + dz, 10.7 + dz, 3.2, roof, corner)
        # upper wall: spanduk over every second bay, vent blocks elsewhere
        for dx in (-2.1, 2.1):
            vent(cx + dx, FY, 17.1)
        if signed:
            cloth_sign("spanduk_%s_%d" % ("kiri" if s < 0 else "kanan", i // 2 + 1), cx, FY, 13.75, 6.6, 2.4,
                       CLOTHS[s][i // 2])
        else:
            vent(cx, FY, 13.9, 3.4, 2.2)
        # coping
        S.box(x0, x1, FY - 0.3, FY + 1.1, top, top + 0.45, P_WHITE, 8)
        S.box(x0, x1, FY - 0.4, FY + 1.2, top + 0.45, top + 1.0, WUWUNG, (6, 2), skip="d")
        S.box(x0, x1, YB - 0.55, YB + 0.65, top, top + 0.45, P_WHITE, 8, skip="d")

    # end face towards the shops on the side of the market
    top = tops[3]
    x0, x1 = span(EX - 1.0, EX)
    S.box(x0, x1, FY + 1.0, YB + 0.5, 9.6, top, walls[3], 10, skip="ufb")
    awning((s * EX, FY), (s * EX, YB + 0.4), (s, 0), 13.25, 11.05, 2.4, SENG, 0)
    # the two awnings meet in a hip at the corner
    w, tip = V(s * EX, FY, 13.25), V(s * (EX + 2.4), FY - 3.2, 11.05)
    ef, es = V(s * EX, FY - 3.2, 11.05), V(s * (EX + 2.4), FY, 11.05)
    low = V(0, 0, -0.2)
    for tri, tile, out in (((w, ef, tip), GENTENG, V(0, -1, 1)), ((w, tip, es), SENG, V(s, 0, 1))):
        quad(R, tri, tile, out, (8.4, 4.0))
        quad(R, [q + low for q in tri], PAPAN, -out, 8)
    for p, q, out in ((ef, tip, V(0, -1, 0)), (es, tip, V(s, 0, 0))):
        for n in (out, -out):
            quad(R, [p - UP * 0.4, q - UP * 0.4, q, p], KAYU, n, (8, 2))
    R.beam(w + UP * 0.1, tip + UP * 0.1, 0.45, WUWUNG, 0.35)
    for y in (-48.2, -43.7):
        quad(S, [(s * (EX + 0.06), y - 1.5, 17.1), (s * (EX + 0.06), y + 1.5, 17.1), (s * (EX + 0.06), y + 1.5, 19.7),
                 (s * (EX + 0.06), y - 1.5, 19.7)], ROSTER, (s, 0, 0), fit=True)
        x0, x1 = span(EX, EX + 0.35)
        S.box(x0, x1, y - 1.75, y + 1.75, 16.75, 17.1, P_WHITE, 8)
    x0, x1 = span(EX - 1.1, EX + 0.3)
    S.box(x0, x1, FY + 1.1, YB + 0.65, top, top + 0.45, P_WHITE, 8)
    x0, x1 = span(EX - 1.2, EX + 0.4)
    S.box(x0, x1, FY + 1.2, YB + 0.75, top + 0.45, top + 1.0, WUWUNG, (6, 2), skip="d")

    # concrete ceiling over the walkway, and a low zinc roof hidden behind the parapet
    x0, x1 = span(16, EX - 1.0)
    S.poly([(x0, YB, 14.2), (x1, YB, 14.2), (x1, FY + 1, 14.2), (x0, FY + 1, 14.2)], P_WHITE, 12)
    quad(R, [(x0, FY + 1, 20.7), (x1, FY + 1, 20.7), (x1, YB, 19.6), (x0, YB, 19.6)], SENG2, (0, 0, 1), (9, 11))

    # the rooms: back wall, the wall between the two shops, one towards the gate and one at the corner
    x0, x1 = span(16, EX)
    S.box(x0, x1, YB - 0.35, YB + 0.35, 0, 14.2, P_WHITE, 12, skip="du")
    S.box(x0, x1, YB + 0.35, YB + 0.5, 0, 2.6, KERAMIK, 2.6, skip="df")
    collide("wall", x0, x1, YB - 0.4, YB + 0.5, 0, 14.2)
    for a, b, tile in ((32.5, 33.1, P_WHITE), (15.75, 16.25, P_CREAM), (EX - 0.6, EX, walls[3])):
        x0, x1 = span(a, b)
        S.box(x0, x1, FY + 0.9, YB - 0.35, 0, 14.2 if a < 40 else 9.6, tile, 10, skip="du")
        collide("wall", x0, x1, FY + 0.9, YB, 0, 14.2)
    for a, b in ((15.6, 15.75), (EX, EX + 0.15)):  # tiled foot on the two sides that people pass
        x0, x1 = span(a, b)
        S.box(x0, x1, FY + 0.9, YB + 0.35, 0, 2.6, KERAMIK, 2.6, skip="d")
    # seen from inside the market: shuttered windows and vent blocks, like the backs of the side shops
    for i in range(4):
        cx = s * (WING_X[i] + WING_X[i + 1]) / 2
        if i % 2:
            shutters(S, cx, YB + 0.35, 5.6, 8.8, 5.6, face=1)
        quad(S, [(cx - 1.5, YB + 0.38, 10.8), (cx + 1.5, YB + 0.38, 10.8), (cx + 1.5, YB + 0.38, 13.4), (cx - 1.5, YB + 0.38, 13.4)],
             ROSTER, (0, 1, 0), fit=True)
    for i in range(4):
        lamp(s * (WING_X[i] + WING_X[i + 1]) / 2, -46.5, 14.2)

    meter(s * 24.4 + 0.02, FY - 0.24)
    meter(s * 41.2 + 0.02, FY - 0.24)
    for z in (20.3, 19.9):
        cable([(s * x, FY - 0.45, z) for x in (16.2, 24.4, 32.8, 41.2, 50.2)], 0.55)


def central():
    # concrete gate piers with a tiled foot
    for s in (-1, 1):
        x0, x1 = sorted((s * 11.4, s * 16.4))
        for y0, y1 in ((CF, -48.6), (-43.6, CB)):
            S.box(x0 - 0.3, x1 + 0.3, y0 - 0.3, y1 + 0.3, 0, 3.2, KERAMIK, 3.2, skip="d")
            S.box(x0, x1, y0, y1, 3.2, 17.0, P_CREAM, 10, skip="du")
            collide("gate_pier", x0 - 0.35, x1 + 0.35, y0 - 0.35, y1 + 0.35, 0, 17.0)
        for x in (x0, x1):
            S.box(x - 0.3, x + 0.3, CF - 0.25, CF, 3.2, 15.0, P_WHITE, 8, skip="bdu")
        # square openings from the gate into each wing
        S.box(s * 16.0 - 0.45, s * 16.0 + 0.45, -48.6, -43.6, 13.0, 17.0, P_CREAM, 10, skip="fbu")
    # straight concrete lintels, front and back
    S.box(-11.4, 11.4, CF, CF + 1.2, 15.0, 17.0, P_CREAM, 10, skip="lru")
    S.box(-11.4, 11.4, CB - 1.2, CB, 15.0, 17.0, P_CREAM, 10, skip="lru")
    S.box(-16.7, 16.7, CF - 0.35, CF, 15.0, 17.0, P_RED, 10, skip="b")
    S.box(-16.9, 16.9, CF - 0.6, CB + 0.4, 17.0, 17.6, P_WHITE, 8)
    # gate storey: sign wall under a strip of vent blocks
    S.box(-16.0, 16.0, CF, CB, 17.6, 27.6, P_CREAM, 10, skip="du")
    for s in (-1, 1):
        S.box(s * 15.7 - 0.35, s * 15.7 + 0.35, CF - 0.25, CF, 17.6, 27.6, P_WHITE, 8, skip="bdu")
    S.box(-16.4, 16.4, CF - 0.35, CB + 0.35, 23.5, 23.95, P_WHITE, 8)
    for i in range(7):
        vent(-12.6 + 4.2 * i, CF, 24.5, 3.4, 2.3)
    # the blank sign board over the entrance, in a steel frame
    D.box(-11.9, 11.9, CF - 0.75, CF, 18.1, 22.9, P_WHITE, 8, skip="b")
    D.box(-11.3, 11.3, CF - 1.0, CF - 0.75, 18.55, 22.45, SIGN, skip="b", fit="f")
    for s in (-1, 1):  # shaded lamps over the board
        for x in (s * 3.6, s * 9.4):
            D.beam((x, CF, 23.4), (x, CF - 2.0, 23.7), 0.14, IRON)
            D.prism((x, CF - 2.0, 23.2), 0.55, 0.18, 0.5, IRON, 6)

    # one limasan roof of genteng
    hip((-19.4, 19.4, -54.5, -37.0), (-10.0, 10.0, -45.9, -45.9), 27.6, 36.4, fascia=P_WHITE, soffit=P_WHITE)
    for s in (-1, 1):
        R.box(s * 10.0 - 0.6, s * 10.0 + 0.6, -46.5, -45.3, 36.6, 37.6, WUWUNG, 4, top=0.6)
    # flag
    D.beam((0, -45.9, 36.6), (0, -45.9, 45.0), 0.35, P_WHITE)
    D.cloth([(0.2, -45.9, 43.4), (4.6, -45.9, 43.4), (4.6, -45.9, 44.9), (0.2, -45.9, 44.9)], CHILI)
    D.cloth([(0.2, -45.9, 41.9), (4.6, -45.9, 41.9), (4.6, -45.9, 43.4), (0.2, -45.9, 43.4)], PUTIH)

    # cloth signs on the gate piers, red and white bunting
    cloth_sign("spanduk_gerbang_kiri", -13.9, CF, 8.6, 3.8, 2.6, SP_YELLOW)
    cloth_sign("spanduk_gerbang_kanan", 13.9, CF, 8.6, 3.8, 2.6, SP_WHITE)
    bunting((-11.4, CF - 0.45, 15.0), (11.4, CF - 0.45, 15.0), 0.7, 14)


def back():
    """Dressing for the market's back wall: faces y = +43.5, stands at most 4 proud of it."""
    y = 43.62
    collide("back_wall", -50.2, 50.2, 40.2, 44.3, 0, 22.2)
    # a plaster skin that swallows the diorama's own grey wall (which stands at y = +40.5, up to 21.8 high)
    B.box(-50.2, 50.2, 40.2, y, 0, 22.2, PLASTER, 12, skip="d")
    B.box(-50.4, 50.4, 43.5, 44.3, 0, 2.2, BATU, 6, skip="df")
    for i in range(9):
        x = -50 + i * 12.5
        if abs(x) < 1:
            continue
        B.box(x - 1.1, x + 1.1, y, 44.7, 0, 2.6, BATU, 5, skip="df", top=0.92)
        B.box(x - 0.8, x + 0.8, y, 44.4, 2.6, 21.6, KAYU, (6, 12), skip="dfu")
    B.box(-50.6, 50.6, y, 44.5, 12.6, 13.4, KAYU, 8, skip="f")
    B.box(-50.6, 50.6, y, 44.5, 21.2, 22.2, KAYU, 8, skip="f")
    # genteng cap along the top of the wall
    for x0, x1 in ((-51.0, 51.0),):
        B.poly([(x1, 46.8, 21.4), (x0, 46.8, 21.4), (x0, 42.6, 25.0), (x1, 42.6, 25.0)], GENTENG, ROOF_CELL)
        B.poly([(x0, 46.8, 21.0), (x1, 46.8, 21.0), (x1, 42.6, 24.6), (x0, 42.6, 24.6)], KAYU, 8)
        B.poly([(x1, 46.8, 21.0), (x0, 46.8, 21.0), (x0, 46.8, 21.4), (x1, 46.8, 21.4)], KAYU, (8, 2))
        B.poly([(x0, 42.6, 25.0), (x0, 42.6, 24.6), (x1, 42.6, 24.6), (x1, 42.6, 25.0)], KAYU, (8, 2))
        B.poly([(x0, 42.6, 22.2), (x1, 42.6, 22.2), (x1, 42.6, 24.6), (x0, 42.6, 24.6)], PLASTER, 12)
        B.beam((x0, 42.8, 25.2), (x1, 42.8, 25.2), 0.9, WUWUNG)
    for x in (-37.5, -25.0, 25.0, 37.5):  # upper windows fill the tall wall
        shutters(B, x, y, 15.8, 18.8, 8.0, face=1)
    shutters(B, -50 + 6.25, y, 15.8, 18.8, 8.0, face=1)
    shutters(B, 50 - 6.25, y, 15.8, 18.8, 8.0, face=1)
    # central porch gable over the sign, so arrivals see a front, not a wall
    for s in (-1, 1):
        B.box(s * 18.6 - 0.8, s * 18.6 + 0.8, 45.0, 46.6, 0, 13.6, KAYU, (6, 14), skip="d")
        B.box(s * 18.6 - 1.2, s * 18.6 + 1.2, 44.6, 47.0, 0, 2.2, BATU, 5, skip="d", top=0.9)
        collide("back_post", s * 18.6 - 1.2, s * 18.6 + 1.2, 44.6, 47.0, 0, 13.6)
    B.box(-20.0, 20.0, 43.5, 46.6, 13.4, 14.4, KAYU, 8, skip="f")
    eave = [(-21.4, 47.0, 14.2), (21.4, 47.0, 14.2)]
    top = [(-13.0, 43.5, 20.4), (13.0, 43.5, 20.4)]
    B.poly([eave[1], eave[0], top[0], top[1]], GENTENG, ROOF_CELL)
    B.poly([eave[0], eave[1], (13.0, 43.5, 19.9), (-13.0, 43.5, 19.9)], KAYU, 8)
    for s in (-1, 1):
        tri = [(s * 21.4, 47.0, 14.2), (s * 21.4, 43.5, 14.2), (s * 13.0, 43.5, 20.4)]
        B.poly(tri if s > 0 else list(reversed(tri)), GENTENG, ROOF_CELL)
        B.beam((s * 21.4, 47.0, 14.4), (s * 13.0, 43.6, 20.6), 0.8, WUWUNG)
    B.beam((-13.2, 43.8, 20.6), (13.2, 43.8, 20.6), 0.9, WUWUNG)
    B.poly([(21.4, 47.0, 13.7), (-21.4, 47.0, 13.7), (-21.4, 47.0, 14.25), (21.4, 47.0, 14.25)], KAYU, (8, 2))
    B.box(-10.0, 10.0, 41.0, 44.6, 24.0, 28.6, PLASTER, 12, skip="d")
    for x in (-4.6, 4.6):
        shutters(B, x, 44.6, 25.2, 27.4, 7.4, face=1)
    for x in (-10.0, -0.3, 9.4):
        B.box(x, x + 0.6, 44.6, 44.9, 24.0, 28.6, KAYU, 6, skip="d")
    e = [V(-12.4, 39.0, 28.4), V(12.4, 39.0, 28.4), V(12.4, 47.2, 28.4), V(-12.4, 47.2, 28.4)]
    t = [V(-6.5, 43.1, 32.6), V(6.5, 43.1, 32.6)]
    for face in ([e[2], e[3], t[0], t[1]], [e[0], e[1], t[1], t[0]], [e[1], e[2], t[1]], [e[3], e[0], t[0]]):
        B.poly(face, GENTENG, ROOF_CELL)
    B.poly(list(reversed(e)), KAYU, 8)
    for k, n in ((0, 0), (1, 1), (2, 1), (3, 0)):
        B.beam(e[k] + V(0, 0, 0.2), t[n] + V(0, 0, 0.2), 0.8, WUWUNG)
    B.beam(t[0] + V(0, 0, 0.2), t[1] + V(0, 0, 0.2), 1.1, WUWUNG)
    for x in (-6.5, 6.5):
        B.box(x - 0.5, x + 0.5, 42.6, 43.6, 32.8, 34.6, WUWUNG, 4, top=0.15)
    B.box(-17.6, 17.6, y, 44.1, 6.0, 11.8, KAYU, 8, skip="f")
    B.box(-17.0, 17.0, 44.1, 44.35, 6.4, 11.4, SIGN, skip="f", fit="b")
    for x in (-43.75, -31.25, 31.25, 43.75):
        shutters(B, x, y, 6.2, 9.6, 8.0, face=1)
    for i, x in enumerate((-37.5, -25.0, 25.0, 37.5)):
        t = BANNER_R if i in (1, 2) else BANNER_Y
        B.cloth([(x + 1.2, 44.9, 4.4), (x - 1.2, 44.9, 4.4), (x - 1.2, 44.9, 12.4), (x + 1.2, 44.9, 12.4)], t)
        B.box(x - 1.5, x + 1.5, 44.4, 45.1, 12.3, 12.7, KAYU)
    # goods stacked along the wall
    for x, t in ((-33.5, CHILI), (-30.6, JERUK), (30.8, SAYUR), (45.5, JERUK)):
        B.box(x - 1.3, x + 1.3, 44.3, 46.1, 0, 1.1, PAPAN, 5, skip="d")
        B.box(x - 1.15, x + 1.15, 44.45, 45.95, 0.8, 1.4, t, 3, skip="d", top=0.82)
    for x in (-46.5, -22.0, 22.0, 34.0):
        B.prism((x, 45.3, 0), 0.9, 1.05, 1.4, RATAN, 7, cap=False)
        B.prism((x, 45.3, 1.4), 1.05, 0.35, 0.8, RATAN, 7)


# ---------------------------------------------------------------------------------------------
# Goods of the four front shops: scenery, in the atlas and with the pieces of the other market models.
# Each is drawn in its own frame: x -7.7 .. 7.7, back wall y = 0, door line y = -9.4, floor z = 0.5.
# ---------------------------------------------------------------------------------------------
def glass_case(m, K, x0, x1, y0, y1, base):
    """Counter with a glass top half (only its frame and shelf are drawn)."""
    m.box(x0, x1, y0, y1, 0.5, 2.6, base, skip="d", cell=5)
    m.box(x0, x1, y0, y1, 2.6, 2.7, K["WHITE"], skip="d", cell=5)
    for x in (x0 + 0.08, x1 - 0.08):
        for y in (y0 + 0.08, y1 - 0.08):
            m.box(x - 0.08, x + 0.08, y - 0.08, y + 0.08, 2.7, 4.1, K["STEEL"], skip="du")
    m.box(x0 - 0.1, x1 + 0.1, y0 - 0.1, y1 + 0.1, 4.1, 4.25, K["WHITE"], cell=5)


def jajanan(m, K, rng):
    """Market snacks: round trays of kue on a long table, jars and crackers behind."""
    m.box(-7.2, 5.4, -7.4, -4.8, 2.9, 3.15, K["WOOD"], cell=5)
    m.box(-7.0, 5.2, -7.2, -5.0, 0.5, 2.9, K["BATIK"], skip="du", cell=4)
    kinds = (K["GREEN"], K["TURMERIC"], K["PINK"], K["WHITE"], K["ORANGE"])
    for i in range(5):
        x, tile = -6.0 + i * 2.55, kinds[i]
        m.lathe((x, -6.1, 3.15), [(0, 1.0), (0.22, 1.18)], K["WICKER"], 10, cap=False)
        m.lathe((x, -6.1, 3.25), [(0, 1.05), (0.03, 0.05)], K["GREENS"], 10, cap=False)
        for ring, n in ((0.72, 7), (0.0, 1)):
            for k in range(n):
                a = k * math.tau / n
                at = (x + ring * math.cos(a), -6.1 + ring * math.sin(a), 3.45)
                if i in (0, 1, 4):  # klepon, onde-onde, bakwan
                    m.blob(at, 0.27, tile, (1, 1, 0.85), 0.05, rng, 0)
                else:  # layer cake and rice cake, cut square
                    m.box(at[0] - 0.24, at[0] + 0.24, at[1] - 0.24, at[1] + 0.24, 3.28, 3.5, K["GREEN"], skip="du")
                    m.box(at[0] - 0.24, at[0] + 0.24, at[1] - 0.24, at[1] + 0.24, 3.5, 3.72, tile, skip="d")
        K["price"](m, x + 0.9, -7.2, 3.15)
    K["shelf"](m, -7.3, 7.0, -1.8, -0.7, (3.4, 5.4, 7.4), 1.3)
    for i in range(5):  # tins of crackers on the shop's inner table
        m.lathe((-6.2 + i * 2.4, -3.0, 0.5), [(0, 0.75), (1.7, 0.75), (1.9, 0.5)], (K["BLUE"], K["RED"], K["YELLOW"])[i % 3], 8)
    for i in range(6):  # bags of krupuk on a line
        x = -6.0 + i * 2.2
        m.beam((x, -7.6, 9.3), (x, -7.6, 8.7), 0.05, K["STEEL"], skip="du")
        m.blob((x, -7.6, 8.1), 0.62, K["CREAM"] if i % 2 else K["ORANGE"], (0.85, 0.6, 1.1), 0.08, rng, 1)
    m.beam((-7.4, -7.6, 9.3), (7.2, -7.6, 9.3), 0.08, K["STEEL"])
    return [(-7.2, 5.4, -7.4, -4.8, 3.2), (-7.3, 7.0, -1.8, 0, 8)]


def pulsa(m, K, rng):
    """Phone credit and electricity tokens: a glass case of phones, walls full of cards."""
    glass_case(m, K, -7.2, 3.6, -7.2, -5.2, K["BLUE"])
    for i in range(9):  # phones, face up
        x = -6.6 + i * 1.18
        m.box(x - 0.3, x + 0.3, -6.9, -5.9, 2.7, 2.82, K["BLACK"], skip="d")
        m.box(x - 0.24, x + 0.24, -6.8, -6.0, 2.82, 2.84, (K["TEAL"], K["BLUE"], K["PINK"])[i % 3], skip="d")
    m.box(1.4, 3.0, -6.7, -5.6, 4.25, 4.4, K["GREY"], skip="d")  # laptop, seen from its back
    m.box(1.4, 3.0, -6.75, -6.65, 4.4, 5.5, K["GREY"])
    m.box(-7.4, 7.4, -0.8, -0.65, 2.4, 9.8, K["WHITE"], skip="b", cell=6)
    colours = (K["RED"], K["YELLOW"], K["BLUE"], K["MAGENTA"], K["GREEN"], K["ORANGE"])
    for r in range(4):  # cards on hooks
        for i in range(9):
            x, z = -6.6 + i * 1.65, 3.0 + r * 1.35
            m.box(x - 0.55, x + 0.55, -0.92, -0.8, z, z + 1.0, colours[(i + r * 2) % 6], skip="b")
            m.box(x - 0.36, x + 0.36, -0.95, -0.92, z + 0.3, z + 0.6, K["WHITE"], skip="b")
    for i, t in enumerate((K["RED"], K["YELLOW"], K["BLUE"])):  # blank banners of the networks
        m.box(-6.4 + i * 4.4, -2.6 + i * 4.4, -0.98, -0.85, 8.5, 9.7, t, skip="b")
    for x in (5.0, 6.6):  # electricity meters on a board, waiting for a token
        m.box(x - 0.55, x + 0.55, -1.5, -0.95, 5.2, 6.9, K["CREAM"], skip="b")
        m.box(x - 0.35, x + 0.35, -1.55, -1.5, 6.2, 6.6, K["GREEN"], skip="b")
    K["stool"](m, -3.0, -3.6, K["RED"])
    K["stool"](m, 5.8, -6.4, K["BLUE"])
    return [(-7.2, 3.6, -7.2, -5.2, 4.3)]


def fotokopi(m, K, rng):
    """Copy shop: two big machines, reams of paper, a wall of binders."""
    for x in (1.2, 5.2):
        m.box(x - 1.5, x + 1.5, -5.6, -3.4, 0.5, 3.6, K["CREAM"], skip="d")
        for z in (1.0, 1.75, 2.5):  # paper drawers
            m.box(x - 1.3, x + 1.3, -5.68, -5.6, z, z + 0.6, K["GREY"], skip="b")
        m.box(x - 1.6, x + 1.6, -5.7, -3.3, 3.6, 4.1, K["GREY"])
        m.box(x - 1.3, x + 0.7, -5.4, -3.6, 4.1, 4.4, K["BLACK"], skip="d")
        m.box(x + 0.9, x + 1.5, -5.5, -4.7, 4.1, 4.35, K["TEAL"], skip="d")
        m.box(x + 1.5, x + 2.4, -5.2, -3.9, 2.9, 3.0, K["GREY"])
        m.box(x + 1.55, x + 2.3, -5.1, -4.0, 3.0, 3.25, K["WHITE"], skip="d")
    K["shelf"](m, -7.3, 7.3, -1.6, -0.7, (2.6, 4.4, 6.2, 8.0), 1.25)
    m.box(-7.2, -2.6, -8.4, -6.6, 2.9, 3.15, K["WOOD"], cell=5)
    m.box(-7.0, -2.8, -8.2, -6.8, 0.5, 2.9, K["GDARK"], skip="du", cell=5)
    for i in range(3):  # reams
        for k in range(2 + i % 2 * 2):
            m.rbox((-6.2 + i * 1.4, -7.5, 3.35 + k * 0.4), (1.1, 1.4, 0.36), K["WHITE"] if k % 2 else K["BLUE"], rng.uniform(-0.08, 0.08), skip="d")
    for k in range(5):
        m.rbox((-5.0, -3.6, 0.75 + k * 0.5), (1.7, 2.1, 0.46), K["TAN"] if k % 2 else K["WHITE"], rng.uniform(-0.1, 0.1), skip="d")
    return [(-0.5, 7.6, -5.7, -3.3, 4.3), (-7.2, -2.6, -8.4, -6.6, 3.2)]


def cukur(m, K, rng):
    """Barber: two chairs before mirrors, bottles, a bench to wait on."""
    m.box(-7.0, 7.0, -2.2, -0.7, 2.9, 3.15, K["WOOD"], cell=5)
    m.box(-7.0, 7.0, -1.9, -0.7, 0.5, 2.9, K["GDARK"], skip="du", cell=5)
    for x in (-4.4, 0.0, 4.4):
        m.box(x - 1.65, x + 1.65, -0.85, -0.65, 3.9, 8.6, K["WOOD"], skip="b", cell=5)
        m.box(x - 1.4, x + 1.4, -0.92, -0.85, 4.15, 8.35, K["HEAP"], skip="b", cell=8)
        for k in range(4):
            m.lathe((x - 1.0 + k * 0.65, -1.6, 3.15), [(0, 0.2), (0.7, 0.2), (0.95, 0.08)], (K["GREEN"], K["BLUE"], K["ORANGE"], K["WHITE"])[k], 6)
    for x in (-4.4, 0.0, 4.4):
        m.lathe((x, -5.0, 0.5), [(0, 1.0), (0.2, 0.95), (0.3, 0.3), (1.5, 0.3)], K["STEEL"], 9)
        m.box(x - 1.0, x + 1.0, -6.0, -4.2, 2.0, 2.5, K["RED"])
        m.hexa([(x - 0.95, -6.3, 2.4), (x + 0.95, -6.3, 2.4), (x + 0.95, -5.9, 2.4), (x - 0.95, -5.9, 2.4),
                (x - 0.85, -6.8, 5.0), (x + 0.85, -6.8, 5.0), (x + 0.85, -6.4, 5.0), (x - 0.85, -6.4, 5.0)], K["RED"])
        m.box(x - 0.5, x + 0.5, -6.95, -6.55, 5.0, 5.8, K["BLACK"])
        for d in (-1.15, 1.15):
            m.box(x + d - 0.15, x + d + 0.15, -6.0, -4.4, 3.3, 3.5, K["BLACK"])
            m.box(x + d - 0.1, x + d + 0.1, -5.9, -5.7, 2.2, 3.3, K["STEEL"], skip="du")
        m.box(x - 0.8, x + 0.8, -3.8, -3.3, 0.9, 1.05, K["STEEL"])
        m.beam((x, -4.4, 2.1), (x, -3.6, 1.0), 0.2, K["STEEL"])
    for s in (-1, 1):  # striped poles inside the opening
        for k in range(6):
            m.lathe((s * 7.0, -8.5, 4.2 + k * 0.5), [(0, 0.32), (0.5, 0.32)], (K["RED"], K["WHITE"], K["BLUE"])[k % 3], 8, cap=k == 5)
        m.lathe((s * 7.0, -8.5, 0.5), [(0, 0.55), (0.2, 0.5), (0.3, 0.12), (3.7, 0.12)], K["STEEL"], 8)
    return [(x - 1.2, x + 1.2, -6.9, -3.4, 5) for x in (-4.4, 0.0, 4.4)] + [(-7.0, 7.0, -2.2, 0, 3.2)]


# middle of each shop; left and right as seen from the street
FRONT = {"fotokopi": (fotokopi, -41.3), "jajanan": (jajanan, -24.4), "pulsa": (pulsa, 24.4), "cukur": (cukur, 41.3)}


def isi_depan():
    """All goods of the front as one mesh, in the market's frame."""
    import random

    path = os.path.join(HERE, "..", "ruko_samping", "build_ruko_samping.py")
    code = open(path, encoding="utf-8").read().rstrip()
    K = {"__file__": os.path.abspath(path), "__name__": "ruko_samping"}
    exec(compile(code[: -len("main()")], path, "exec"), K)
    whole = K["I"]["Mesh"]()
    for i, (name, (draw, at)) in enumerate(FRONT.items()):
        m = K["I"]["Mesh"]()
        for x0, x1, y0, y1, h in draw(m, K, random.Random(60 + i)):
            collide("goods", at + x0, at + x1, YB - 0.4 + y0, YB - 0.4 + y1, 0, h)
        print("  %s tris=%d reach=%.2f" % (name, m.tris(), -min(p[1] for p in m.v)))
        whole.append(m, lambda q, at=at: q + V(at, YB - 0.4, -0.15))
    return K, whole


def make_object(name, mesh, mat):
    me = bpy.data.meshes.new(name)
    me.from_pydata(mesh.v, [], mesh.f)
    layer = me.uv_layers.new(name="UVMap")
    layer.data.foreach_set("uv", [c for f in mesh.uv for uv in f for c in uv])
    me.materials.append(mat)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mat = make_atlas()
    for s in (-1, 1):
        wing(s)
    central()
    back()
    K, goods = isi_depan()
    total = goods.tris()
    K["I"]["make_object"]("pasar_isi_depan", goods, [K["atlas"]("pasar_dalam", "pasar_dalam")], bpy.context.scene.collection)
    print(f"ITEM pasar_isi_depan tris={goods.tris()}")
    for name, m in (("pasar_muka_1", S), ("pasar_muka_2", R), ("pasar_muka_3", D), ("pasar_belakang", B)):
        make_object(name, m, mat)
        lo = [min(p[i] for p in m.v) for i in range(3)]
        hi = [max(p[i] for p in m.v) for i in range(3)]
        total += m.tris()
        print(f"ITEM {name} tris={m.tris()} min={[round(a, 2) for a in lo]} max={[round(a, 2) for a in hi]}")
    print("TOTAL_TRIS", total)
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        # Hub-local Roblox frame: x = width, y = up, z = towards the alun-alun (= -Blender y).
        out = []
        for c in colliders:
            lo, hi = c["min"], c["max"]
            out.append({
                "name": c["name"],
                "centre": [round((lo[0] + hi[0]) / 2, 2), round((lo[2] + hi[2]) / 2, 2), round(-(lo[1] + hi[1]) / 2, 2)],
                "size": [round(hi[0] - lo[0], 2), round(hi[2] - lo[2], 2), round(hi[1] - lo[1], 2)],
            })
        signs = [
            {"name": "front", "centre": [0, 20.5, round(-(CF - 1.0), 2)], "size": [22.6, 3.9], "facing": "+Z"},
            {"name": "back", "centre": [0, 8.9, -44.35], "size": [34.0, 5.0], "facing": "-Z"},
        ]
        json.dump({"signs": signs, "boards": boards, "colliders": out}, f, indent=1)
    blend = os.path.join(HERE, "pasar_muka.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "pasar_muka.glb"), export_format="GLB",
                              export_cameras=False, export_lights=False)


main()
