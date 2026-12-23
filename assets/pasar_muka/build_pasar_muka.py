"""Build the Pasar Desa front hall (pasar_muka) and back-wall dressing (pasar_belakang).

    blender --background --factory-startup --python assets/pasar_muka/build_pasar_muka.py

Writes textures/pasar_muka_atlas.png, pasar_muka.blend, pasar_muka.glb and boxes.json.
1 Blender unit = 1 stud, ground z = 0, front (alun-alun side) faces -Y. The origin is the market's own
origin (centre of its 100 x 87 footprint), so the pieces drop onto the existing diorama as they are.
"""

import json
import math
import os

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "textures")
ATLAS, CELL = 1024, 256


def V(*a):
    return Vector(a)


UP = V(0, 0, 1)

# ---------------------------------------------------------------------------------------------
# Atlas: 4 x 4 cells of 256 px, same painting style as rumah_desa / village_set. Row 0 = v bottom.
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


def terpal(a, b, seed):
    u, v = grid()
    g = mix(paint(a), paint(b), (np.floor(u * 8) % 2))
    g = g * (0.88 + 0.2 * fbm(7, 7, seed))[..., None]
    return mix(g, paint("b9a98a"), step(0.6, 0.85, fbm(5, 5, seed + 4)) * 0.3)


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


def tegel():
    u, v = grid()
    check = (np.floor(u * 4) + np.floor(v * 4)) % 2
    g = mix(paint("a83226"), paint("93402d"), check) * (0.88 + 0.2 * fbm(12, 12, 102))[..., None]
    fu, fv = (u * 4) % 1, (v * 4) % 1
    return mix(g, paint("5b4a38"), ((fu < 0.03) | (fv < 0.03)) * 1.0)


(GENTENG, WUWUNG, PLASTER, PLASTERB, KAYU, PAPAN, LOUVRE, BATU, SIGN, TERPAL_R, TERPAL_G, BANNER_R,
 BANNER_Y, RATAN, SWATCH, DARK) = range(16)
CHILI, JERUK, SAYUR, PUTIH = [(SWATCH, q) for q in range(4)]


def make_atlas():
    cells = [
        genteng(), wuwung(), plaster(51, False), plaster(61, True), timber("7a5236", 101, 4),
        timber("b98a5a", 100, 6), louvre(), stones(), signboard(), terpal("b53a2c", "ece0c2", 7),
        terpal("4c7a4a", "e8dcb4", 8), banner("b23a2c", 21), banner("cf9a2e", 31), rattan(),
        swatches(["c8301f", "e88a1e", "5f9a33", "f2ecd8"]), dark(),
    ]
    assert len(cells) == 16
    img = np.ones((ATLAS, ATLAS, 4))
    for i, cell in enumerate(cells):
        r, c = divmod(i, 4)
        img[r * CELL : (r + 1) * CELL, c * CELL : (c + 1) * CELL, :3] = np.clip(cell, 0, 1)
    os.makedirs(TEX, exist_ok=True)
    bim = bpy.data.images.new("pasar_muka_atlas", ATLAS, ATLAS, alpha=False)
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
    u0, v0, s = c * 0.25, r * 0.25, 0.25
    if q is not None:
        s = 0.125
        u0 += (q % 2) * s
        v0 += (q // 2) * s
    pad = 3 / ATLAS
    return u0 + pad, v0 + pad, s - 2 * pad, s - 2 * pad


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


def collide(name, x0, x1, y0, y1, z0, z1):
    colliders.append({"name": name, "min": [x0, y0, z0], "max": [x1, y1, z1]})


# ---------------------------------------------------------------------------------------------
# Architecture
# ---------------------------------------------------------------------------------------------
S, R, D, B = Mesh(), Mesh(), Mesh(), Mesh()  # structure, roofs, details, back wall

ROOF_CELL = (7.0, 8.4)


def hip(eave, top, z0, z1, inner=0, fascia=KAYU, ridge=True):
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
        R.poly([p + down for p in reversed(clean)], KAYU, 8.0)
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


def finial(x, y, z, s=1.0):
    R.box(x - 0.55 * s, x + 0.55 * s, y - 0.55 * s, y + 0.55 * s, z, z + 0.9 * s, WUWUNG, 4, top=0.8)
    R.box(x - 0.4 * s, x + 0.4 * s, y - 0.4 * s, y + 0.4 * s, z + 0.9 * s, z + 2.6 * s, WUWUNG, 4, top=0.1, skip="d")


def arch_wall(m, x0, x1, y0, y1, spring, crown, top, tile, seg=8, axis="x", trim=True, at=0.0):
    """Wall strip from a segmental arch up to `top`, spanning x0..x1, between depths y0 < y1.
    axis="y" builds it along Y instead, with y0..y1 being the thickness in X."""

    def p(a, d, z):
        return V(a, d, z) if axis == "x" else V(d, -a, z)

    mid, half = (x0 + x1) / 2, (x1 - x0) / 2
    rise = crown - spring

    def curve(k):
        a = math.pi * (1 - k / seg)
        return mid + half * math.cos(a), spring + rise * math.sin(a) ** 0.75 if 0 < k < seg else spring

    for k in range(seg):
        (a, za), (b, zb) = curve(k), curve(k + 1)
        m.poly([p(a, y0, za), p(b, y0, zb), p(b, y0, top), p(a, y0, top)], tile)
        m.poly([p(b, y1, zb), p(a, y1, za), p(a, y1, top), p(b, y1, top)], tile)
        m.poly([p(b, y0, zb), p(a, y0, za), p(a, y1, za), p(b, y1, zb)], KAYU, 6)
        if trim:  # timber archivolt standing proud of the plaster
            off = y0 - 0.18
            m.poly([p(a, off, za - 0.05), p(b, off, zb - 0.05), p(b, off, zb + 0.75), p(a, off, za + 0.75)], KAYU, 6)
            m.poly([p(a, off, za + 0.75), p(b, off, zb + 0.75), p(b, y0, zb + 0.75), p(a, y0, za + 0.75)], KAYU, 6)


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


def pier(x, y, half):
    S.box(x - half - 0.35, x + half + 0.35, y - half - 0.35, y + half + 0.35, 0, 2.6, BATU, 5, skip="d", top=0.92)
    S.box(x - half, x + half, y - half, y + half, 2.6, 10.0, PLASTERB, (6, 7.4), skip="du")
    S.box(x - half - 0.35, x + half + 0.35, y - half - 0.35, y + half + 0.35, 10.0, 10.9, KAYU, 6)
    S.box(x - half, x + half, y - half, y + half, 10.9, 14.2, PLASTER, 8, skip="du")
    collide("pier", x - half - 0.35, x + half + 0.35, y - half - 0.35, y + half + 0.35, 0, 14.2)


def post(x, y):
    S.box(x - 0.8, x + 0.8, y - 0.8, y + 0.8, 0, 1.4, BATU, 5, skip="d", top=0.85)
    S.box(x - 0.5, x + 0.5, y - 0.5, y + 0.5, 1.4, 14.2, KAYU, (4, 14), skip="du")
    collide("post", x - 0.7, x + 0.7, y - 0.7, y + 0.7, 0, 14.2)


def lantern(x, y, z, drop=1.2):
    D.box(x - 0.07, x + 0.07, y - 0.07, y + 0.07, z - drop, z, DARK)
    D.prism((x, y, z - drop - 1.3), 0.45, 0.65, 1.1, CHILI, 6)
    D.prism((x, y, z - drop - 0.25), 0.75, 0.2, 0.45, DARK, 6)


def basket(x, y, r, tile, z=0.0):
    D.prism((x, y, z), r * 0.75, r, r * 1.1, RATAN, 8, cap=False)
    D.prism((x, y, z + r * 0.95), r * 0.95, r * 0.35, r * 0.55, tile, 8)


def sack(x, y):
    D.prism((x, y, 0), 0.9, 1.05, 1.4, RATAN, 7, cap=False)
    D.prism((x, y, 1.4), 1.05, 0.35, 0.8, RATAN, 7)


def crate(x, y, tile, z=0.0, w=2.6, d=1.8):
    D.box(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z, z + 1.1, PAPAN, 5, skip="du" if z else "d")
    D.box(x - w / 2 + 0.15, x + w / 2 - 0.15, y - d / 2 + 0.15, y + d / 2 - 0.15, z + 0.7, z + 1.35, tile, 3,
          skip="d", top=0.82)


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
        D.beam(at(i / 6), at((i + 1) / 6), 0.09, DARK)


YF, YB = -50.5, -40.5  # wing colonnade centre lines (front, back)
CF, CB = -52.6, -40.0  # central block front and back faces
WING_X = [16.0, 24.4, 32.8, 41.2, 49.6]


def wing(s):
    def span(a, b):
        return sorted((s * a, s * b))

    # floor apron, one low step, so the hall reads as a building and stays walkable
    x0, x1 = span(16, 51)
    S.box(x0, x1, YF - 1.6, YB + 1.2, -0.2, 0.35, BATU, 6, skip="du")
    S.poly([(x0, YF - 1.6, 0.35), (x1, YF - 1.6, 0.35), (x1, YB + 1.2, 0.35), (x0, YB + 1.2, 0.35)], WUWUNG, 30)
    for i, x in enumerate(WING_X[1:]):
        pier(s * x, YF, 1.15 if i == 3 else 0.85)
        post(s * x, YB)
    for i in range(4):
        a, b = span(WING_X[i] + (0.75 if i else 0), WING_X[i + 1] - 0.75)
        arch_wall(S, a, b, YF - 0.5, YF + 0.5, 10.4, 13.4, 14.2, PLASTER)
        for x, k in ((a, 1), (b, -1)):  # braces instead of arches at the back: the stalls stay visible
            S.beam((x - 0.2 * k, YB, 10.8), (x + 2.2 * k, YB, 14.1), 0.45, KAYU, 0.6)
    # end wall arch (the hall is open at both ends too)
    ex = s * WING_X[4]
    arch_wall(S, -YB + 0.8, -YF - 0.8, ex - 0.5, ex + 0.5, 10.4, 13.2, 14.2, PLASTER, seg=6, axis="y", trim=False)

    # storey above the arches
    x0, x1 = span(16, 50.4)
    S.box(x0, x1, YF - 0.95, YF + 0.6, 14.2, 15.0, KAYU, 8, skip="lr" if False else "")
    S.box(x0, x1, YB - 0.6, YB + 0.95, 14.2, 15.0, KAYU, 8)
    S.poly([(x0, YB, 14.2), (x1, YB, 14.2), (x1, YF, 14.2), (x0, YF, 14.2)], PAPAN, 8)
    x0, x1 = span(16, 50.1)
    S.box(x0, x1, YF - 0.5, YB + 0.5, 15.0, 19.2, PLASTER, 12, skip="du" + ("l" if s > 0 else "r"))
    for i in range(4):
        cx = s * (WING_X[i] + WING_X[i + 1]) / 2
        shutters(S, cx, YF - 0.5, 16.0, 17.9, 6.0)
        shutters(S, cx, YB + 0.5, 16.0, 17.9, 6.0, face=1)
    for x in WING_X[1:]:
        S.box(s * x - 0.35, s * x + 0.35, YF - 0.75, YF - 0.5, 15.0, 19.0, KAYU, 8, skip="bdu")

    # two-tier genteng roof with a louvred clerestory between
    inner = -1 if s > 0 else 1
    x0, x1 = span(16, 52.0)
    t0, t1 = span(16, 47.6)
    hip((x0, x1, -53.6, -37.4), (t0, t1, -48.4, -42.6), 18.4, 22.0, inner)
    c0, c1 = span(16, 47.2)
    R.box(c0, c1, -48.0, -43.0, 21.7, 23.6, DARK, (4, 2.4), skip="du" + ("l" if s > 0 else "r"))
    for k in range(5):
        x = s * (16.6 + k * 7.5)
        R.box(x - 0.35, x + 0.35, -48.25, -48.0, 21.8, 23.4, PLASTER, 6, skip="b")
    x0, x1 = span(16, 49.4)
    t0, t1 = span(16, 44.6)
    hip((x0, x1, -50.6, -40.4), (t0, t1, -45.5, -45.5), 23.3, 27.0, inner)
    finial(s * 44.6, -45.5, 27.4, 0.85)

    # awnings, kiosks and goods in bays 2 and 4 (bays 1 and 3 stay clear to walk through)
    for i in (1, 3):
        a, b = WING_X[i] + 1.0, WING_X[i + 1] - 1.0
        x0, x1 = span(a, b)
        tile = TERPAL_R if i == 1 else TERPAL_G
        D.cloth([(x0, -54.2, 9.0), (x1, -54.2, 9.0), (x1, YF - 0.6, 11.0), (x0, YF - 0.6, 11.0)], tile)
        for k in range(5):  # scalloped valance
            u, v = x0 + (x1 - x0) * k / 5, x0 + (x1 - x0) * (k + 1) / 5
            D.poly([(u, -54.2, 9.0), ((u + v) / 2, -54.2, 8.2), (v, -54.2, 9.0)], tile, fit=True)
            D.poly([(v, -54.2, 9.0), ((u + v) / 2, -54.2, 8.2), (u, -54.2, 9.0)], tile, fit=True)
        for x in (x0 + 0.1, x1 - 0.1):
            D.beam((x, YF - 0.6, 9.6), (x, -54.0, 9.0), 0.2, KAYU)
        # kiosk counter at the back row
        k0, k1 = x0 + 0.1, x1 - 0.1
        D.box(k0, k1, -42.6, -40.9, 0.35, 3.0, PAPAN, 5, skip="d")
        D.box(k0 - 0.15, k1 + 0.15, -43.0, -40.7, 3.0, 3.4, KAYU, 6)
        collide("kiosk", k0 - 0.15, k1 + 0.15, -43.0, -40.7, 0, 3.4)
        for k, t in enumerate((CHILI, JERUK, SAYUR)):
            crate(k0 + 1.1 + k * (k1 - k0 - 2.2) / 2, -42.0, t if i == 1 else (SAYUR, CHILI, JERUK)[k], 3.4,
                  2.0, 1.4)
        for k, t in ((0, JERUK), (1, SAYUR)):  # bunches of produce hung behind the awning
            x = x0 + 1.2 + k * (x1 - x0 - 2.4)
            D.box(x - 0.06, x + 0.06, -44.06, -43.94, 11.2, 13.6, DARK)
            for n, (dx, dz) in enumerate(((0, 0), (-0.45, -0.55), (0.45, -0.55), (-0.2, -1.15), (0.3, -1.2))):
                D.prism((x + dx, -44 + 0.2 * (n % 2), 10.6 + dz), 0.3, 0.36, 0.65, t, 5)

    # goods at the column feet, lanterns in the open bays
    lantern(s * (WING_X[0] + WING_X[1]) / 2, YF, 13.2, 0.6)
    lantern(s * (WING_X[2] + WING_X[3]) / 2, YF, 13.2, 0.6)
    basket(s * 26.4, -52.6, 1.1, CHILI)
    basket(s * 31.0, -52.3, 0.9, SAYUR)
    crate(s * 43.6, -52.6, JERUK)
    sack(s * 39.0, -52.3)
    sack(s * 47.6, -52.8)
    for x, t in ((32.8, BANNER_Y), (49.6, BANNER_R)):
        xx = s * x
        D.cloth([(xx - 0.9, YF - 1.6, 6.0), (xx + 0.9, YF - 1.6, 6.0), (xx + 0.9, YF - 1.6, 13.4),
                 (xx - 0.9, YF - 1.6, 13.4)], t)
        D.box(xx - 1.1, xx + 1.1, YF - 1.75, YF - 1.45, 13.35, 13.65, KAYU)
        D.box(xx - 0.12, xx + 0.12, YF - 1.55, YF - 0.7, 13.4, 13.6, KAYU)


def central():
    # masonry gate piers with stone footing and capital
    for s in (-1, 1):
        x0, x1 = sorted((s * 11.4, s * 16.4))
        for y0, y1 in ((CF, -48.6), (-43.6, CB)):
            S.box(x0 - 0.35, x1 + 0.35, y0 - 0.35, y1 + 0.35, 0, 3.2, BATU, 6, skip="d", top=0.95)
            S.box(x0, x1, y0, y1, 3.2, 13.0, PLASTERB, (10, 9.8), skip="du")
            S.box(x0 - 0.35, x1 + 0.35, y0 - 0.35, y1 + 0.35, 13.0, 14.0, KAYU, 6)
            S.box(x0, x1, y0, y1, 14.0, 17.0, PLASTER, 12, skip="du")
            collide("gate_pier", x0 - 0.35, x1 + 0.35, y0 - 0.35, y1 + 0.35, 0, 17.0)
        # side arches under the storey (walk from the gate into each wing)
        arch_wall(S, 43.6, 48.6, s * 16.0 - 0.45, s * 16.0 + 0.45, 13.0, 15.4, 17.0, PLASTER, seg=5, axis="y",
                  trim=False)
    # front and back gate arches
    arch_wall(S, -11.4, 11.4, CF, CF + 1.2, 13.4, 16.2, 17.0, PLASTER, seg=12)
    arch_wall(S, -11.4, 11.4, CB - 1.2, CB, 13.4, 16.2, 17.0, PLASTER, seg=8, trim=False)
    for s in (-1, 1):  # timber knee braces in the gate corners
        S.beam((s * 11.4, CF + 0.3, 10.6), (s * 8.2, CF + 0.3, 15.5), 0.55, KAYU, 0.7)
    S.box(-16.8, 16.8, CF - 0.5, CB + 0.4, 17.0, 18.0, KAYU, 8)
    # gate storey: sign wall, then the shuttered loft
    S.box(-16.0, 16.0, CF, CB, 18.0, 23.0, PLASTER, 12, skip="du")
    S.box(-16.8, 16.8, CF - 0.7, CB + 0.4, 23.0, 23.8, KAYU, 8)
    S.box(-15.2, 15.2, CF + 0.6, CB - 0.4, 23.8, 28.2, PLASTER, 12, skip="du")
    for x in (-10.0, 0.0, 10.0):
        shutters(S, x, CF + 0.6, 24.6, 26.6, 7.6)
        shutters(S, x, CB - 0.4, 24.6, 26.6, 7.6, face=1)
    for x in (-15.0, -5.0, 5.0, 15.0):
        S.box(x - 0.4, x + 0.4, CF + 0.3, CF + 0.6, 23.8, 28.0, KAYU, 8, skip="bdu")
    # the blank sign board over the entrance
    D.box(-12.0, 12.0, CF - 0.75, CF, 18.1, 22.9, KAYU, 8, skip="b")
    D.box(-11.3, 11.3, CF - 1.0, CF - 0.75, 18.55, 22.45, SIGN, skip="b", fit="f")
    for z in (18.95, 21.85):  # painted inner frame
        D.box(-10.9, 10.9, CF - 1.08, CF - 1.0, z, z + 0.2, BANNER_Y, skip="b")
    for x in (-10.9, 10.7):
        D.box(x, x + 0.2, CF - 1.08, CF - 1.0, 19.15, 21.85, BANNER_Y, skip="bdu")
    for s in (-1, 1):
        lantern(s * 9.0, CF + 0.5, 15.0, 0.5)

    # stepped roof: wide tier, clerestory, crowning tier
    hip((-19.4, 19.4, -54.5, -37.0), (-12.4, 12.4, -50.0, -42.4), 27.4, 31.2)
    R.box(-11.8, 11.8, -49.5, -42.9, 30.9, 33.2, DARK, (4, 2.6), skip="du")
    for x in (-11.6, -5.8, 0.0, 5.8, 11.6):
        R.box(x - 0.4, x + 0.4, -49.8, -49.5, 31.0, 33.0, PLASTER, 6, skip="b")
    hip((-14.4, 14.4, -52.2, -40.2), (-7.2, 7.2, -46.2, -46.2), 32.8, 38.2)
    for s in (-1, 1):
        finial(s * 7.2, -46.2, 38.6, 1.1)
    # flag
    D.beam((0, -46.2, 38.4), (0, -46.2, 45.0), 0.35, PAPAN)
    D.cloth([(0.2, -46.2, 43.4), (4.6, -46.2, 43.4), (4.6, -46.2, 44.9), (0.2, -46.2, 44.9)], CHILI)
    D.cloth([(0.2, -46.2, 41.9), (4.6, -46.2, 41.9), (4.6, -46.2, 43.4), (0.2, -46.2, 43.4)], PUTIH)

    # banners on the gate piers, bunting across the opening, goods at the feet
    for s in (-1, 1):
        x = s * 13.9
        D.cloth([(x - 1.3, CF - 0.6, 4.6), (x + 1.3, CF - 0.6, 4.6), (x + 1.3, CF - 0.6, 12.6),
                 (x - 1.3, CF - 0.6, 12.6)], BANNER_R)
        D.box(x - 1.6, x + 1.6, CF - 0.8, CF - 0.4, 12.55, 12.95, KAYU)
        basket(s * 18.4, -52.5, 1.25, JERUK if s > 0 else SAYUR)
        sack(s * 20.8, -52.0)
    bunting((-11.4, CF - 0.3, 15.4), (11.4, CF - 0.3, 15.4), 0.7, 14)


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
    total = 0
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
        json.dump({"signs": signs, "colliders": out}, f, indent=1)
    blend = os.path.join(HERE, "pasar_muka.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "pasar_muka.glb"), export_format="GLB",
                              export_cameras=False, export_lights=False)


main()
