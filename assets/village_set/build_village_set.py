"""Build the Juragan Desa village set (18 items, 2 painted atlases).

    blender --background --factory-startup --python assets/village_set/build_village_set.py

Writes textures/plants.png, textures/built.png, village_set.blend and village_set.glb next to
this script. 1 Blender unit = 1 stud, ground z = 0, front faces -Y, every origin at (0, 0, 0).
"""

import math
import os
import random

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(HERE, "textures")
ATLAS = 1024
CELL = 256
TAU = math.tau


def V(*a):
    return Vector(a)


UP = V(0, 0, 1)

# =============================================================================================
# Texture atlases: 4 x 4 cells of 256 px, painted with numpy. Row 0 of each array = v bottom.
# =============================================================================================


def noise(w, h, cx, cy, seed):
    r = np.random.default_rng(seed).random((cy + 1, cx + 1))
    r[-1, :] = r[0, :]
    r[:, -1] = r[:, 0]
    tx = np.arange(w) * cx / w
    ty = np.arange(h) * cy / h
    ix, iy = tx.astype(int), ty.astype(int)
    fx, fy = tx - ix, ty - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = r[iy][:, ix], r[iy][:, ix + 1]
    c, d = r[iy + 1][:, ix], r[iy + 1][:, ix + 1]
    return (a * (1 - fx) + b * fx) * (1 - fy[:, None]) + (c * (1 - fx) + d * fx) * fy[:, None]


def fbm(cx, cy, seed, octaves=4, w=CELL, h=CELL):
    t, a, n = 0.0, 1.0, 0.0
    for o in range(octaves):
        t = t + a * noise(w, h, cx * 2**o, cy * 2**o, seed + o)
        n += a
        a *= 0.55
    return t / n


def rgb(hexv):
    return np.array([int(hexv[i : i + 2], 16) / 255 for i in (0, 2, 4)])


def paint(hexv, shade):
    return np.clip(rgb(hexv)[None, None, :] * np.asarray(shade)[..., None], 0, 1)


def mix(a, b, t):
    t = np.clip(t, 0, 1)[..., None]
    return a * (1 - t) + b * t


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grid(w=CELL, h=CELL):
    v, u = np.mgrid[0:h, 0:w].astype(float)
    return (u + 0.5) / w, (v + 0.5) / h


def flat(hexv, seed, amp=0.18, scale=6):
    u, v = grid()
    return paint(hexv, 1 - amp / 2 + amp * fbm(scale, scale, seed) + 0.10 * (v - 0.5))


def bark(hexv, dark, seed, furrows=9, rough=1.0):
    u, v = grid()
    warp = fbm(5, 3, seed)
    line = np.abs(np.sin((u * furrows + warp * 2.2) * math.pi))
    base = paint(hexv, 0.78 + 0.45 * fbm(16, 4, seed + 7))
    base = mix(base, paint(dark, 1.0), (1 - step(0.0, 0.45, line)) * rough)
    speck = step(0.68, 0.8, fbm(24, 24, seed + 9))
    return mix(base, paint("9aa06a", 1.0), speck * 0.25)


def leaf(hexv, light, seed, veins=7):
    """A leaf: u across (midrib at 0.5), v from stalk to tip."""
    u, v = grid()
    d = np.abs(u - 0.5) * 2
    base = paint(hexv, 0.82 + 0.3 * fbm(6, 6, seed))
    base = mix(base, paint(light, 1.0), step(0.25, 1.0, v) * 0.45)
    side = np.abs(((v - d * 0.28) * veins) % 1 - 0.5)
    base = mix(base, paint(light, 1.1), (1 - step(0.02, 0.09, side)) * 0.25 * (1 - d * 0.6))
    base = mix(base, paint(light, 1.1), (1 - step(0.02, 0.06, d)) * 0.7)
    return base * (1 - 0.12 * step(0.75, 1.0, d))[..., None]


def quadrants(cells):
    half = CELL // 2
    out = np.zeros((CELL, CELL, 3))
    for i, img in enumerate(cells):
        r, c = divmod(i, 2)
        out[r * half : (r + 1) * half, c * half : (c + 1) * half] = img[::2, ::2]
    return out


def plant_cells():
    u, v = grid()
    palm = bark("a58b66", "5e4a33", 30, 5, 0.35)
    ring = (v * 9 + fbm(8, 8, 31) * 0.35) % 1
    palm = mix(palm, paint("594530", 1.0), 1 - step(0.06, 0.2, ring))
    palm = palm * (0.85 + 0.25 * ring)[..., None]
    bstem = paint("8da045", 0.8 + 0.35 * fbm(14, 3, 41))
    bstem = mix(bstem, paint("6b4a2c", 1.0), step(0.55, 0.75, fbm(6, 5, 42)) * 0.8)
    bamboo = paint("b7b23c", 0.82 + 0.3 * fbm(18, 2, 50))
    bamboo = mix(bamboo, paint("6f8a3f", 1.0), step(0.5, 0.75, fbm(3, 3, 51)) * 0.7)
    nd = np.abs((v * 2) % 1 - 0.5)
    bamboo = mix(bamboo, paint("e6dc9a", 1.0), 1 - step(0.04, 0.07, nd))
    bamboo = mix(bamboo, paint("5a5526", 1.0), 1 - step(0.015, 0.035, nd))
    mango = mix(flat("d99a2b", 60, 0.3), paint("7d9a35", 1.0), step(0.35, 0.95, v) * 0.85)
    coco = mix(flat("7f8f2e", 61, 0.45), paint("8a6a35", 1.0), step(0.55, 0.75, fbm(5, 5, 62)))
    banana = mix(flat("cdb436", 63, 0.35), paint("7f9b2f", 1.0), step(0.5, 1.0, v))
    heart = flat("76254a", 64, 0.4)
    heart = mix(heart, paint("a8486a", 1.0), 1 - step(0.05, 0.16, np.abs((u * 6) % 1 - 0.5)))
    cotton = paint("f7f3e8", 0.86 + 0.18 * fbm(9, 9, 65))
    hib = mix(flat("d6252b", 66, 0.25), paint("7c0f18", 1.0), 1 - step(0.0, 0.5, v))
    yellow = flat("f2c230", 67, 0.2)
    pod = flat("8c8a45", 68, 0.4)
    rice = mix(flat("4f8a2a", 80, 0.3), paint("8fae32", 1.0), step(0.12, 0.4, v))
    rice = mix(rice, paint("e8bb35", 1.0), step(0.36, 0.62, v + 0.2 * (fbm(10, 10, 81) - 0.5)))
    grain = step(0.62, 0.72, fbm(22, 30, 82)) * step(0.48, 0.68, v)
    rice = mix(rice, paint("fbe38a", 1.0), grain)
    rice = rice * (0.8 + 0.3 * fbm(24, 3, 83))[..., None]
    core = paint("33521f", 0.55 + 0.9 * step(0.35, 0.75, fbm(12, 12, 70, 3)))
    return [
        bark("7c6449", "3b2c1f", 10),
        bark("b9b3a0", "7d7767", 20, 6, 0.55),
        palm,
        bstem,
        leaf("2f5a20", "5c8a2c", 1),
        leaf("47762a", "86ab38", 2),
        leaf("6f9a2f", "bccd4c", 3),
        leaf("2c6330", "6e9c3a", 4, 9),
        leaf("4f8226", "b9c545", 5, 14),
        leaf("5d9a2c", "b5d457", 6, 13),
        bamboo,
        rice,
        quadrants([mango, coco, banana, heart]),
        quadrants([cotton, hib, yellow, pod]),
        core,
        leaf("80672f", "c2a252", 8),
    ]


def painted(hexv, seed, wear="8a7a66", amount=0.55):
    u, v = grid()
    base = paint(hexv, 0.9 + 0.16 * fbm(5, 5, seed) + 0.12 * (v - 0.5))
    chips = step(0.71, 0.76, fbm(13, 13, seed + 3))
    base = mix(base, paint(wear, 1.0), chips * amount)
    dust = (1 - step(0.0, 0.3, v)) * fbm(8, 8, seed + 5)
    return mix(base, paint("9b8163", 1.0), dust * 0.45)


def planks(hexv, seed, n=6):
    u, v = grid()
    grain = fbm(4, 24, seed)
    p = np.floor(v * n)
    lines = 0.5 + 0.5 * np.sin((v * 90 + grain * 16))
    tone = np.random.default_rng(seed).random(n + 1)[p.astype(int)]
    shade = 0.78 + 0.15 * lines + 0.22 * tone + 0.2 * (fbm(6, 6, seed + 2) - 0.5)
    base = paint(hexv, shade)
    gap = np.abs((v * n) % 1 - 0.5)
    return mix(base, paint("2b2118", 1.0), step(0.43, 0.48, gap) * 0.8)


def river_stone():
    u, v = grid()
    rng = np.random.default_rng(9)
    n = 5
    jit = rng.random((n, n, 2)) * 0.8 + 0.1
    tone = rng.random((n, n))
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
    base = paint("8f8677", 0.65 + 0.6 * t + 0.25 * (fbm(14, 14, 10) - 0.5) - 0.3 * d1 + 0.15)
    base = mix(base, paint("a58a68", 0.9), step(0.6, 0.9, t) * 0.55)
    return mix(base, paint("4a4136", 1.0), 1 - step(0.05, 0.16, d2 - d1))


def built_cells():
    u, v = grid()
    tv = (v * 6) % 1
    row = np.floor(v * 6)
    tu = (u * 5 + 0.5 * (row % 2)) % 1
    crown = 0.55 + 0.55 * np.sin(np.pi * tu) ** 0.6
    var = np.random.default_rng(3).random((8, 8))[row.astype(int), (u * 5).astype(int)]
    gent = paint("b44a30", crown * (0.82 + 0.3 * var) * (1 - 0.5 * step(0.74, 0.98, tv)))
    gent = mix(gent, paint("e07a50", 1.0), (tv < 0.09) * 0.55)
    gent = mix(gent, paint("5b4a38", 1.0), step(0.66, 0.82, fbm(9, 9, 4)) * 0.4)
    rubber = paint("26242a", 0.85 + 0.3 * fbm(20, 20, 8))
    rubber = rubber * (1 - 0.3 * (np.abs((v * 16) % 1 - 0.5) < 0.12))[..., None]
    chrome = paint("b9c0c6", 0.55 + 0.6 * (0.5 + 0.5 * np.sin(v * 9 + fbm(3, 3, 9) * 3)))
    glass = mix(paint("2c4660", 1.0), paint("8fc0d8", 1.0), step(0.35, 1.0, v) * 0.75)
    glint = np.abs(((u + v * 0.6) % 1) - 0.45)
    glass = mix(glass, paint("e8f6ff", 1.0), (1 - step(0.02, 0.12, glint)) * 0.55)
    conc = paint("aaa397", 0.8 + 0.35 * fbm(14, 14, 11))
    conc = mix(conc, paint("6f6a58", 1.0), (1 - step(0.0, 0.5, v)) * fbm(6, 6, 12))
    ratt = paint("b88a4e", 0.65 + 0.3 * np.abs(np.sin(u * 10 * np.pi)) + 0.2 * (np.floor(v * 14) % 2))
    ratt = mix(ratt, paint("4a3420", 1.0), (np.abs((v * 14) % 1 - 0.5) > 0.4) * 0.7)
    lamp = quadrants([
        paint("ffe7a0", 1.0 + 0.0 * u),
        paint("f3e9d2", 0.92 + 0.16 * fbm(6, 6, 14)),
        flat("e8b62c", 15, 0.2),
        paint("2b2118", 0.9 + 0.3 * fbm(8, 8, 16)),
    ])
    vinyl = paint("2f2a2c", 0.85 + 0.25 * fbm(22, 22, 17) + 0.5 * step(0.7, 1.0, v))
    return [
        planks("b98a5a", 100),
        planks("77543a", 101, 5),
        gent,
        river_stone(),
        painted("c4302a", 103),
        painted("2b6cb8", 104),
        painted("e07a24", 105),
        painted("3f6b52", 106, "8a5a38", 0.7),
        rubber,
        chrome,
        glass,
        conc,
        painted("efe8d6", 107, "9a8f7a", 0.4),
        lamp,
        ratt,
        vinyl,
    ]


def save_atlas(name, cells):
    img = np.zeros((ATLAS, ATLAS, 4))
    img[..., 3] = 1
    for i, cell in enumerate(cells):
        r, c = divmod(i, 4)
        img[r * CELL : (r + 1) * CELL, c * CELL : (c + 1) * CELL, :3] = cell
    bim = bpy.data.images.new(name, ATLAS, ATLAS, alpha=True)
    bim.pixels.foreach_set(img.astype(np.float32).ravel())
    bim.filepath_raw = os.path.join(TEX, name + ".png")
    bim.file_format = "PNG"
    bim.save()
    mat = bpy.data.materials.new("VS_" + name)
    mat.use_nodes = True
    mat.use_backface_culling = True  # same as Roblox, so previews show missing faces
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 0.82
    bsdf.inputs["Specular IOR Level"].default_value = 0.2
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bim
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


# atlas cell indices
BARK, PALE, PALM, BSTEM, LDARK, LMID, LLIGHT, LMANGO, FROND, BLEAF, CULM, BBLEAF, FRUIT, MISC, CORE, DEAD = range(16)
RICE = BBLEAF
MANGO, COCO, BANANA, HEART = [(FRUIT, q) for q in range(4)]
COTTON, HIBIS, YELLOW, POD = [(MISC, q) for q in range(4)]
PLANK, DWOOD, GENTENG, STONE, RED, BLUE, ORANGE, GREEN, RUBBER, CHROME, GLASS, CONC, WHITE, LAMP, RATTAN, VINYL = range(16)
BULB, CREAM, KUNYIT, INK = [(LAMP, q) for q in range(4)]


def rect(tile):
    """(u0, v0, du, dv) of a cell or a quadrant of a cell, inset against bleeding."""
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


# =============================================================================================
# Mesh builder. Faces are stored with their own uv (0..1 inside an atlas cell).
# =============================================================================================
class Mesh:
    def __init__(self):
        self.v, self.f, self.uv, self.smooth = [], [], [], []

    def face(self, pts, uvs, tile, smooth=False):
        u0, v0, du, dv = rect(tile)
        n = len(self.v)
        self.v.extend(Vector(p) for p in pts)
        self.f.append(list(range(n, n + len(pts))))
        self.uv.append([(u0 + min(1, max(0, a)) * du, v0 + min(1, max(0, b)) * dv) for a, b in uvs])
        self.smooth.append(smooth)

    def poly(self, pts, tile, density=6.0, both=False):
        """Flat polygon, planar uv at `density` studs per cell (shrunk to fit if larger)."""
        pts = [Vector(p) for p in pts]
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        if len(pts) > 3:
            n += (pts[2] - pts[0]).cross(pts[3] - pts[0])
        n.normalize()
        a = UP.cross(n)
        a = V(1, 0, 0) if a.length < 1e-4 else a.normalized()
        b = n.cross(a)
        us = [p.dot(a) for p in pts]
        vs = [p.dot(b) for p in pts]
        su = max(density, max(us) - min(us))
        sv = max(density, max(vs) - min(vs))
        uvs = [((x - min(us)) / su, (y - min(vs)) / sv) for x, y in zip(us, vs)]
        self.face(pts, uvs, tile)
        if both:
            off = n * -0.03
            self.face([p + off for p in reversed(pts)], list(reversed(uvs)), tile)

    def quad(self, p0, p1, p2, p3, tile, density=6.0, both=False):
        """Quad subdivided so the texture keeps its scale on big surfaces."""
        p0, p1, p2, p3 = map(Vector, (p0, p1, p2, p3))
        nu = max(1, math.ceil(max((p1 - p0).length, (p2 - p3).length) / density - 0.01))
        nv = max(1, math.ceil(max((p3 - p0).length, (p2 - p1).length) / density - 0.01))

        def at(i, j):
            return p0.lerp(p1, i / nu).lerp(p3.lerp(p2, i / nu), j / nv)

        for i in range(nu):
            for j in range(nv):
                self.poly([at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)], tile, density, both)

    def hexa(self, c, tile, density=6.0, skip=()):
        """8 corners: bottom 0-3 (ccw seen from above), top 4-7."""
        c = [Vector(p) for p in c]
        for k, ids in enumerate(((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))):
            if k not in skip:
                self.quad(*[c[i] for i in ids], tile, density)

    def box(self, centre, size, tile, rot=None, density=6.0, taper=1.0, skip=()):
        c = Vector(centre)
        hx, hy, hz = [s / 2 for s in size]
        pts = []
        for z, k in ((-hz, 1.0), (hz, taper)):
            for x, y in ((-hx, -hy), (hx, -hy), (hx, hy), (-hx, hy)):
                p = V(x * k, y * k, z)
                if rot:
                    p = rot @ p
                pts.append(c + p)
        self.hexa(pts, tile, density, skip)

    def tube(self, path, radii, tile, sides=8, vlen=6.0, cap=True, flute=0.0, lobes=6, urep=1, smooth=True, twist=0.0):
        """Tube along a polyline. u around, v along; v restarts every `vlen` studs."""
        path = [Vector(p) for p in path]
        if not isinstance(radii, (list, tuple)):
            radii = [radii] * len(path)
        rings = []
        side = None
        for i, p in enumerate(path):
            d = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            if side is None:
                side = d.orthogonal().normalized()
            side = (side - d * side.dot(d)).normalized()
            other = d.cross(side)
            ring = []
            for s in range(sides):
                a = TAU * s / sides + twist * i
                r = radii[i] * (1 + flute * math.cos(a * lobes))
                ring.append(p + (side * math.cos(a) + other * math.sin(a)) * r)
            rings.append(ring)
        acc = 0.0
        for i in range(len(path) - 1):
            seg = (path[i + 1] - path[i]).length
            frac = min(1.0, seg / vlen)
            if acc + frac > 1.0001:
                acc = 0.0
            a, b = acc, acc + frac
            acc = b
            for s in range(sides):
                t = (s + 1) % sides
                u0 = (s * urep / sides) % 1
                u1 = u0 + urep / sides
                self.face([rings[i][s], rings[i][t], rings[i + 1][t], rings[i + 1][s]], [(u0, a), (u1, a), (u1, b), (u0, b)], tile, smooth)
        if cap:
            for ring, rev in ((rings[0], True), (rings[-1], False)):
                pts = list(reversed(ring)) if rev else ring
                uvs = [(0.5 + 0.4 * math.cos(TAU * k / sides), 0.5 + 0.4 * math.sin(TAU * k / sides)) for k in range(sides)]
                self.face(pts, uvs, tile)

    def blob(self, centre, radius, tile, squash=(1, 1, 1), jitter=0.0, rng=None, sub=0, smooth=False):
        t = (1 + 5**0.5) / 2
        vs = [V(*p).normalized() for p in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
        fs = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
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
            uvs = [(0.5 + 0.48 * vs[i].x * 0.9 + 0.04 * vs[i].y, 0.5 + 0.48 * vs[i].z) for i in f]
            self.face([pts[i] for i in f], uvs, tile, smooth)

    def leaf(self, base, direction, normal, length, width, tile, fold=0.18, droop=0.12):
        """Pointed leaf, 2 triangles per side, visible from both sides."""
        d = Vector(direction).normalized()
        n = Vector(normal)
        n = n - d * n.dot(d)
        n = d.orthogonal().normalized() if n.length < 1e-4 else n.normalized()
        s = d.cross(n)
        base = Vector(base)
        mid = base + d * length * 0.45
        tip = base + d * length - n * length * droop
        left = mid + s * width / 2 - n * width * fold
        right = mid - s * width / 2 - n * width * fold
        for tri, uv in (((base, left, tip), ((0.5, 0), (1, 0.5), (0.5, 1))), ((base, tip, right), ((0.5, 0), (0.5, 1), (0, 0.5)))):
            a, b, c = tri
            if (b - a).cross(c - a).dot(n) < 0:
                tri, uv = (a, c, b), (uv[0], uv[2], uv[1])
            self.face(tri, uv, tile)
            self.face([p - n * 0.03 for p in (tri[0], tri[2], tri[1])], (uv[0], uv[2], uv[1]), tile)

    def tris(self):
        return sum(len(f) - 2 for f in self.f)


def rvec(rng):
    while True:
        p = V(rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))
        if 0.1 < p.length <= 1:
            return p.normalized()


def clump(m, rng, c, rad, flat_z, leaves, ll, lw, core=True, tiles=(LDARK, LMID, LLIGHT)):
    """One leaf clump: a small shaded core plus leaves lying on an uneven shell. Lower leaves
    use the dark tile and upper ones the light tile, which paints the volume into the canopy."""
    c = Vector(c)
    if core:
        m.blob(c, rad * 0.5, CORE, (1, 1, flat_z), 0.3, rng)
    ga = math.pi * (3 - 5**0.5)
    for i in range(leaves):
        z = 1 - 2 * (i + 0.5) / leaves
        r = math.sqrt(1 - z * z)
        d = V(math.cos(ga * i) * r, math.sin(ga * i) * r, z)
        d = (d + rvec(rng) * 0.25).normalized()
        k = rng.uniform(0.62, 0.95)
        p = c + V(d.x * rad * k, d.y * rad * k, d.z * rad * flat_z * k)
        # tangential, hanging slightly: the leaf face looks outward
        tang = d.cross(rvec(rng)).normalized()
        along = (tang * 0.8 + d * 0.45 - UP * 0.35).normalized()
        h = d.z + rng.uniform(-0.3, 0.3)
        tile = tiles[2] if h > 0.45 else tiles[1] if h > -0.2 else tiles[0]
        s = rng.uniform(0.85, 1.2)
        m.leaf(p - along * ll * 0.35 * s, along, d + UP * 0.35, ll * s, lw * s, tile)


def limb(m, p0, p1, r0, r1, tile, rng, segs=4, sides=6, bend=1.0, lift=0.0):
    p0, p1 = Vector(p0), Vector(p1)
    mid = rvec(rng) * bend
    path = [p0.lerp(p1, i / segs) + mid * math.sin(math.pi * i / segs) + UP * lift * math.sin(math.pi * i / segs) for i in range(segs + 1)]
    m.tube(path, [r0 + (r1 - r0) * i / segs for i in range(segs + 1)], tile, sides)
    return path


def fit(meshes, height=None, width=None):
    """Scale parts together so the item is exactly `height` tall and `width` wide."""
    pts = [p for m in meshes for p in m.v]
    top = max(p.z for p in pts)
    w = max(max(p.x for p in pts) - min(p.x for p in pts), max(p.y for p in pts) - min(p.y for p in pts))
    sz = height / top if height else 1
    sxy = width / w if width else 1
    for m in meshes:
        for p in m.v:
            p.x *= sxy
            p.y *= sxy
            p.z *= sz


# =============================================================================================
# Plants
# =============================================================================================
def banyan(big):
    rng = random.Random(3 if big else 8)
    wood, leaves = Mesh(), Mesh()
    k = 1.0 if big else 0.62
    # fused fluted trunk: a lobed core plus strangler stems wrapped around it
    wood.tube([(0, 0, 0), (0, 0, 1.5), (0.2, 0, 5), (-0.1, 0.1, 10), (0, 0, 14.5)], [r * k for r in (4.6, 3.6, 3.0, 2.9, 3.4)], BARK, 16, vlen=7, flute=0.16, lobes=7, urep=3, smooth=False)
    nst = 6 if big else 4
    for i in range(nst):
        a = TAU * i / nst + rng.uniform(-0.3, 0.3)
        d = V(math.cos(a), math.sin(a), 0)
        t = V(-d.y, d.x, 0)
        tw = rng.uniform(-1, 1)
        wood.tube([d * 4.3 * k, d * 3.0 * k + t * tw * 0.4 + V(0, 0, 3.5 * k), d * 2.7 * k + t * tw + V(0, 0, 9 * k), d * 3.6 * k + t * tw * 1.6 + V(0, 0, 16 * k)], [1.25 * k, 0.85 * k, 0.75 * k, 0.7 * k], BARK, 6, vlen=7)
    # buttress roots: tall thin fins running out over the ground
    nb = 8 if big else 6
    for i in range(nb):
        a = TAU * (i + 0.5) / nb + rng.uniform(-0.25, 0.25)
        d = V(math.cos(a), math.sin(a), 0)
        t = V(-d.y, d.x, 0)
        reach = rng.uniform(7.5, 10.5) * k
        hs = [rng.uniform(4.5, 6.5) * k, 2.4 * k, 1.1 * k, 0.15]
        rs = [2.4 * k, 4.4 * k, 6.2 * k, reach]
        bend = rng.uniform(-1.2, 1.2) * k
        prev = None
        for j, (r, h) in enumerate(zip(rs, hs)):
            c = d * r + t * bend * (j / 3) ** 2
            w = (0.75 - 0.15 * j) * k
            cur = (c + t * w, c - t * w, c + V(0, 0, h))
            if prev:
                wood.quad(prev[0], cur[0], cur[2], prev[2], BARK, 8, both=True)
                wood.quad(cur[1], prev[1], prev[2], cur[2], BARK, 8, both=True)
            prev = cur
        wood.poly([prev[0], prev[1], prev[2]], BARK, both=True)
    # canopy clumps in three layers, with sky between them
    spec = []
    for i in range(9 if big else 6):  # outer low ring
        n = 9 if big else 6
        a = TAU * i / n + rng.uniform(-0.18, 0.18)
        r = rng.uniform(15.5, 17.5)
        spec.append((math.cos(a) * r, math.sin(a) * r, rng.uniform(17.5, 20.5), rng.uniform(5.0, 6.2)))
    for i in range(6 if big else 4):  # middle ring
        n = 6 if big else 4
        a = TAU * (i + 0.5) / n + rng.uniform(-0.2, 0.2)
        r = rng.uniform(8.5, 10.5)
        spec.append((math.cos(a) * r, math.sin(a) * r, rng.uniform(23.5, 26), rng.uniform(5.6, 6.8)))
    limbs = []
    spec += [(1.0, -1.0, 29.5, 7.0)] + ([(-5.5, 3.5, 28.0, 5.5), (5.5, 4.0, 27.5, 5.2)] if big else [])
    per = 72 if big else 50
    for x, y, z, r in spec:
        c = V(x, y, z)
        if not big:
            c = V(x * 0.56, y * 0.56, z * 0.64)
            r *= 0.66
        clump(leaves, rng, c, r, 0.6, per, 2.9 if big else 2.0, 2.1 if big else 1.45)
        start = V(c.x * 0.12, c.y * 0.12, (12.5 + max(0, c.z / k - 20) * 0.4) * k)
        limbs.append(limb(wood, start, c - UP * r * 0.2, (1.25 if r > 5.6 * k else 1.0) * k, 0.3 * k, BARK, rng, 4, 5, 0.9 * k, 1.2 * k))
    # aerial roots: braided strands from the limbs straight down into the ground
    nr = 9 if big else 6
    for i in range(nr):
        path_up = limbs[(i * 2 + 1) % len(limbs)] if i < 8 else limbs[(i * 2) % len(limbs)]
        q = rng.uniform(1.6, 3.6)  # somewhere along the limb, clear of the trunk
        j = min(3, int(q))
        top = path_up[j].lerp(path_up[j + 1], q - j)
        foot = V(top.x + rng.uniform(-1.6, 1.6), top.y + rng.uniform(-1.6, 1.6), 0)
        thick = i % 3 == 0
        ph = rng.uniform(0, TAU)
        for st in range(3 if thick else 2):
            a0 = ph + TAU * st / 3
            path, rad = [], []
            for j, q in enumerate((0, 0.1, 0.38, 0.7, 1.0)):
                spread = (1.3, 0.55, 0.3, 0.42, 0.15)[j] * k * (1.2 if thick else 0.9)
                ang = a0 + q * 2.6
                p = foot.lerp(top, q) + V(math.cos(ang), math.sin(ang), 0) * spread
                p.x += rng.uniform(-0.25, 0.25)
                if q == 0:
                    p.z = 0
                path.append(p)
                rad.append((0.62, 0.42, 0.3, 0.28, 0.36)[j] * k * (1.35 if thick and st == 0 else 1.0))
            wood.tube(path, rad, BARK, 4, vlen=7, cap=False)
    fit([wood, leaves], 34 if big else 22, 44 if big else 24)
    return [wood, leaves]


def mango():
    rng = random.Random(12)
    wood, leaves = Mesh(), Mesh()
    wood.tube([(0, 0, 0), (0, 0, 0.8), (0.15, 0, 3.5), (-0.1, 0.1, 7)], [1.7, 1.15, 0.95, 0.8], BARK, 9, flute=0.08, lobes=5)
    spec = [(0, 0, 14.6, 3.9)]
    for i in range(7):
        a = TAU * i / 7 + rng.uniform(-0.2, 0.2)
        spec.append((math.cos(a) * 5.2, math.sin(a) * 5.2, rng.uniform(9.2, 10.6), rng.uniform(2.9, 3.5)))
    for i in range(5):
        a = TAU * (i + 0.5) / 5 + rng.uniform(-0.2, 0.2)
        spec.append((math.cos(a) * 3.5, math.sin(a) * 3.5, rng.uniform(12.6, 13.4), rng.uniform(3.0, 3.6)))
    for x, y, z, r in spec:
        clump(leaves, rng, (x, y, z), r, 0.75, 62, 2.2, 1.0, tiles=(LDARK, LMANGO, LMID))
        limb(wood, (0, 0, 5.5 + (z - 9) * 0.35), (x, y, z - 0.6), 0.5, 0.15, BARK, rng, 3, 5, 0.5)
    for i in range(9):  # mangoes hanging under the outer clumps
        x, y, z, r = spec[1 + i % 7]
        a = math.atan2(y, x) + (i // 7 - 0.5) * 0.5
        p = V(math.cos(a) * 6.8, math.sin(a) * 6.8, z - r * 0.72 - rng.uniform(0.2, 0.9))
        leaves.tube([p + V(0, 0, 0.6), p + V(0, 0, 1.7)], 0.07, POD, 3, cap=False)
        leaves.blob(p, 0.6, MANGO, (0.85, 0.85, 1.25), 0.05, rng, smooth=True)
    fit([wood, leaves], 18, 17)
    return [wood, leaves]


def kapok():
    rng = random.Random(21)
    wood, leaves = Mesh(), Mesh()
    wood.tube([(0, 0, 0), (0, 0, 1), (0, 0, 3), (0.1, 0, 14), (0, 0.1, 23), (0, 0, 30)], [2.3, 1.5, 1.15, 0.95, 0.7, 0.3], PALE, 10, vlen=8, urep=2)
    for i in range(5):
        a = TAU * i / 5
        d = V(math.cos(a), math.sin(a), 0)
        t = V(-d.y, d.x, 0) * 0.28
        p0, p1, top = d * 3.2, d * 1.0, d * 0.9 + V(0, 0, 3.6)
        wood.poly([p0, top, p1 + t * 2], PALE, both=True)
        wood.poly([p0, p1 - t * 2, top], PALE, both=True)
    tiers = [(14.5, 9.0, 4, 0.0), (20.5, 7.4, 4, 0.8), (26, 5.6, 4, 0.2)]
    for z, reach, n, off in tiers:
        for i in range(n):
            a = TAU * i / n + off + rng.uniform(-0.12, 0.12)
            d = V(math.cos(a), math.sin(a), 0)
            end = d * reach + V(0, 0, z + 0.9)
            wood.tube([(0, 0, z), d * reach * 0.5 + V(0, 0, z + 0.15), end], [0.5, 0.32, 0.12], PALE, 5)
            clump(leaves, rng, end + V(0, 0, 0.3), 3.0, 0.42, 32, 2.0, 1.1)
            clump(leaves, rng, d * reach * 0.55 + V(0, 0, z + 1.0), 2.0, 0.45, 12, 1.9, 1.0, core=False)
            for _ in range(3):
                q = rng.uniform(0.35, 1.0)
                p = d * reach * q + V(rng.uniform(-1, 1), rng.uniform(-1, 1), z - rng.uniform(1.0, 1.8))
                leaves.tube([p + UP * 0.9, V(p.x, p.y, z + q * 0.6)], 0.05, POD, 3, cap=False)
                leaves.tube([p + UP * 1.0, p + UP * 0.45, p - UP * 0.1], [0.06, 0.34, 0.2], DEAD, 4, cap=False, smooth=False)
                leaves.blob(p - UP * 0.35, 0.45, COTTON, (1, 1, 1.25), 0.25, rng)
    clump(leaves, rng, (0, 0, 30.3), 2.8, 0.6, 34, 2.0, 1.1)
    fit([wood, leaves], 32, 22)
    return [wood, leaves]


def coconut():
    rng = random.Random(33)
    m = Mesh()
    path, rad = [], []
    n = 22
    for i in range(n + 1):
        q = i / n
        x = 4.2 * q**1.8
        path.append(V(x, 0, 26.5 * q))
        base = 1.25 - 0.62 * min(1, q * 1.3) + 0.55 * max(0, 1 - q * 9)
        rad.append(base * (1.11 if i % 2 else 0.93))  # ringed trunk
    m.tube(path, rad, PALM, 7, vlen=9, smooth=False, cap=False)
    top = path[-1]
    m.blob(top + V(0, 0, 0.4), 1.15, BSTEM, (1, 1, 1.5))
    for i in range(5):
        a = TAU * i / 5 + 0.4
        m.blob(top + V(math.cos(a) * 1.15, math.sin(a) * 1.15, -0.5 - 0.35 * (i % 2)), 0.98, COCO, (1, 1, 1.15), 0.04, rng, smooth=True)
    nf = 11
    for i in range(nf):
        a = TAU * i / nf + rng.uniform(-0.18, 0.18)
        d = V(math.cos(a), math.sin(a), 0)
        s = V(-d.y, d.x, 0)
        high = i % 2 == 0
        reach = rng.uniform(9.5, 11.5) * (0.85 if high else 1.0)
        rise = rng.uniform(6.0, 7.5) if high else rng.uniform(2.6, 3.8)
        sag = rise * 0.75 if high else rise + rng.uniform(3.0, 4.5)

        def at(q):
            return top + V(0, 0, 0.8) + d * reach * q + UP * (rise * 2 * q * (1 - q) * 1.2 + (rise - sag) * q * q)

        pts = [at(q / 4) for q in range(5)]
        for j in range(4):
            w0, w1 = 0.28 * (1 - j / 5), 0.28 * (1 - (j + 1) / 5)
            m.quad(pts[j] + s * w0, pts[j] - s * w0, pts[j + 1] - s * w1, pts[j + 1] + s * w1, BSTEM, 12, both=True)
        tile = FROND if i % 3 else LLIGHT if high else LMID
        nl = 9
        for j in range(nl):
            q = 0.1 + 0.86 * j / nl
            p = at(q)
            fwd = (at(min(1, q + 0.03)) - at(q - 0.03)).normalized()
            ln = 4.1 * math.sin(math.pi * (0.15 + 0.75 * q)) + 0.4
            for side in (-1, 1):
                ld = (s * side * 0.85 + fwd * 0.55 - UP * rng.uniform(0.2, 0.5)).normalized()
                m.leaf(p, ld, UP, ln, 1.45, tile, fold=0.1, droop=0.16)
        m.leaf(at(0.93), (at(1) - at(0.9)).normalized(), UP, 2.0, 0.7, tile)
    fit([m], 32)
    return [m]


def banana_leaf(m, rng, root, az, rise, length, width, tile=BLEAF):
    d = V(math.cos(az), math.sin(az), 0)
    s = V(-d.y, d.x, 0)

    def at(q):
        return root + d * length * 0.8 * q + UP * (length * rise * q * (1.7 - 1.25 * q))

    m.tube([root - UP * 0.3, at(0.14), at(0.28)], [0.22, 0.14, 0.09], BSTEM, 3, cap=False)
    qs = [0.2, 0.4, 0.6, 0.8, 1.0]
    wd = [0.35, 0.98, 1.0, 0.8, 0.08]
    hangs = [rng.uniform(0.15, 0.5) for _ in range(8)]
    for side in (-1, 1):
        for j in range(4):
            a, b = qs[j], qs[j + 1]
            gap = 0.045 if (j in (1, 2) and rng.random() < 0.7) else 0.0  # wind tears
            hang = hangs[j + (4 if side > 0 else 0)]
            p0, p1 = at(a), at(b)
            e0 = at(a + gap) + s * side * width / 2 * wd[j] - UP * width * hang * wd[j]
            e1 = at(b - gap * 0.3) + s * side * width / 2 * wd[j + 1] - UP * width * hang * wd[j + 1] * 0.9
            u = 0.5 + side * 0.5
            pts = [p0, e0, e1, p1]
            uv = [(0.5, a), (u, a), (u, b), (0.5, b)]
            if (pts[1] - pts[0]).cross(pts[2] - pts[0]).z < 0:
                pts, uv = pts[::-1], uv[::-1]
            m.face(pts, uv, tile)
            m.face([p - UP * 0.04 for p in pts[::-1]], uv[::-1], tile)


def banana():
    rng = random.Random(44)
    m = Mesh()
    stems = [(V(0, 0, 0), 6.8, 0.75, 0.0), (V(1.7, 0.9, 0), 5.2, 0.6, 0.5), (V(-1.6, 0.6, 0), 3.6, 0.5, -0.5)]
    for i, (p, h, r, lean) in enumerate(stems):
        top = p + V(lean, lean * 0.4, h)
        m.tube([p, p.lerp(top, 0.5) + V(lean * -0.15, 0, 0), top], [r * 1.15, r * 0.85, r * 0.55], BSTEM, 6, vlen=7, cap=False)
        nl = [6, 5, 4][i]
        for j in range(nl):
            az = TAU * j / nl + i * 1.3 + rng.uniform(-0.25, 0.25)
            young = j % 3 == 0
            banana_leaf(m, rng, top - UP * 0.4, az, 1.0 if young else rng.uniform(0.45, 0.7), rng.uniform(4.8, 6.0) * (1 - 0.12 * i), rng.uniform(2.8, 3.3) * (1 - 0.08 * i), LLIGHT if young else BLEAF)
    banana_leaf(m, rng, V(0, 0, 5.2), 1.9, 0.02, 3.6, 1.5, DEAD)
    # bunch with the purple heart, hanging at the front of the tallest stem
    s = [V(0, -0.2, 6.3), V(0, -1.3, 6.7), V(0, -2.0, 6.0), V(0, -2.1, 3.5)]
    m.tube(s, [0.26, 0.24, 0.2, 0.14], BSTEM, 4, cap=False)
    for tier in range(4):
        z = 5.7 - tier * 0.52
        for j in range(5 if tier < 3 else 4):
            a = TAU * j / 5 + tier * 0.63
            d = V(math.cos(a), math.sin(a), 0)
            base = V(0, -2.1, z) + d * 0.15
            m.tube([base, base + d * 0.5 - UP * 0.15, base + d * 0.68 + UP * 0.38], [0.2, 0.25, 0.08], BANANA, 4, cap=False)
    m.tube([(0, -2.1, 3.7), (0, -2.1, 3.35), (0, -2.1, 2.85), (0, -2.1, 2.2)], [0.15, 0.48, 0.45, 0.02], HEART, 6, cap=False)
    fit([m], 11, None)
    return [m]


def bamboo():
    rng = random.Random(55)
    m = Mesh()
    n = 13
    for i in range(n):
        a = i * 2.39996
        r0 = 0.45 + 2.0 * math.sqrt((i + 0.5) / n)
        base = V(math.cos(a) * r0, math.sin(a) * r0, 0)
        out = V(math.cos(a), math.sin(a), 0)
        h = 19.5 - 6.5 * (i / n) + rng.uniform(-1, 1)
        lean = rng.uniform(1.6, 3.2) + r0 * 0.6
        path = [base + out * lean * (j / 6) ** 1.8 + UP * h * (j / 6 - 0.05 * (j / 6) ** 3) for j in range(7)]
        r = rng.uniform(0.27, 0.4)
        m.tube(path, [r, r, r * 0.95, r * 0.9, r * 0.8, r * 0.62, r * 0.25], CULM, 5, vlen=4.4, cap=False)
        for c in range(9):
            q = 1.0 if c == 0 else rng.uniform(0.45, 1.0)
            j = min(5, int(q * 6))
            p = path[j].lerp(path[j + 1], q * 6 - j)
            az = rng.uniform(0, TAU)
            tip = p + V(math.cos(az), math.sin(az), 0) * rng.uniform(0.4, 1.6) + UP * rng.uniform(-0.2, 0.5)
            for _ in range(7):
                ld = (V(math.cos(az), math.sin(az), 0) * 0.5 + rvec(rng) * 0.9 - UP * 0.45).normalized()
                tile = LDARK if q < 0.6 else LMID if rng.random() < 0.6 else LLIGHT
                m.leaf(tip + rvec(rng) * 0.4, ld, UP + rvec(rng) * 0.6, rng.uniform(1.5, 2.2), 0.55, tile)
    for i in range(6):  # sheaths and shoots at the foot
        a = i * 1.1
        p = V(math.cos(a) * 2.4, math.sin(a) * 2.4, 0)
        m.tube([p, p + UP * rng.uniform(0.9, 2.2)], [0.42, 0.03], DEAD, 5, cap=False)
    fit([m], 20)
    return [m]


def flower(m, rng, p, out):
    out = out.normalized()
    s = out.orthogonal().normalized()
    t = out.cross(s)
    for k in range(5):
        a = TAU * k / 5
        d = (s * math.cos(a) + t * math.sin(a) + out * 0.35).normalized()
        m.leaf(p, d, out, 0.55, 0.54, HIBIS, fold=-0.1, droop=-0.05)
    m.tube([p, p + out * 0.42], [0.06, 0.04], YELLOW, 4)
    m.blob(p + out * 0.45, 0.09, YELLOW)


def bush(flowers):
    rng = random.Random(66 if flowers else 77)
    m = Mesh()
    lobes = [(0, 0, 1.75, 1.35), (-1.25, 0.2, 1.05, 1.1), (1.25, -0.1, 1.15, 1.15), (0.2, -1.0, 0.9, 1.0), (-0.3, 1.0, 1.1, 1.05)]
    if not flowers:
        lobes = [(-0.1, 0, 1.6, 1.3), (-1.4, -0.3, 0.95, 1.05), (1.35, 0.3, 1.2, 1.2), (0.3, -1.05, 0.85, 1.0), (-0.5, 1.0, 1.0, 1.0)]
    for x, y, z, r in lobes:
        limb(m, (x * 0.2, y * 0.2, 0), (x, y, z), 0.16, 0.05, BARK, rng, 2, 4, 0.2)
        tiles = (LDARK, LMANGO, LMID) if flowers else (LDARK, LMID, LLIGHT)
        clump(m, rng, (x, y, z), r, 0.85, 80 if not flowers else 70, 0.9, 0.58, tiles=tiles)
    if flowers:
        for i in range(12):
            x, y, z, r = lobes[i % 5]
            out = V(x * 0.5 + rng.uniform(-1, 1), y * 0.5 - rng.uniform(0.0, 1.2), rng.uniform(0.1, 1.0)).normalized()
            flower(m, rng, V(x, y, z) + out * r * 1.02, out)
    for p in m.v:
        p.z = max(0.0, p.z)
    fit([m], 3.4 if flowers else 3.1, 5.0)
    return [m]


def padi():
    """12 x 12 rice tile: five rows of crossed blade strips; everything repeats across the edges."""
    rng = random.Random(90)
    m = Mesh()
    m.poly([(-6, -6, 0.05), (6, -6, 0.05), (6, 6, 0.05), (-6, 6, 0.05)], LMID, 12)
    for row in range(5):
        y = -4.8 + 2.4 * row
        for side in (-1, 1):
            for k in range(6 * 2):
                cx = -5.5 + k + rng.uniform(-0.25, 0.25) + (0.5 if side > 0 else 0)
                x0, x1 = max(-6.0, cx - 0.75), min(6.0, cx + 0.75)
                if x1 - x0 < 0.3:
                    continue
                h = rng.uniform(1.7, 2.2)
                tip = V(max(-6, min(6, cx + rng.uniform(-0.5, 0.5))), y + side * rng.uniform(0.45, 1.15), h)
                foot = y + side * 0.1
                p0, p1 = V(x0, foot, 0.05), V(x1, foot, 0.05)
                u = rng.uniform(0, 0.6)
                uv = [(u, 0.05), (u + 0.4, 0.05), (u + 0.2, 0.62 + 0.38 * (h - 1.7) / 0.5)]
                m.face([p0, p1, tip], uv, RICE)
                m.face([p1 - V(0, 0.03, 0), p0 - V(0, 0.03, 0), tip - V(0, 0.03, 0)], [uv[1], uv[0], uv[2]], RICE)
    return [m]


# =============================================================================================
# Built things
# =============================================================================================
def rz(a):
    return Matrix.Rotation(a, 3, "Z")


def rx(a):
    return Matrix.Rotation(a, 3, "X")


def beam(m, p0, p1, w, tile, h=None):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    x = d.normalized()
    ref = UP if abs(x.z) < 0.99 else V(0, 1, 0)
    y = ref.cross(x).normalized()
    z = x.cross(y)
    rot = Matrix((x, y, z)).transposed()
    m.box((p0 + p1) / 2, (d.length, w, h or w), tile, rot)


def wheel(m, c, r, width, hub=CHROME, seg=12):
    c = Vector(c)
    prof = [(-width / 2, r * 0.66), (-width * 0.45, r * 0.9), (-width * 0.22, r), (width * 0.22, r), (width * 0.45, r * 0.9), (width / 2, r * 0.66)]
    for i in range(seg):
        a0, a1 = TAU * i / seg, TAU * (i + 1) / seg

        def p(x, rr, a):
            return c + V(x, math.cos(a) * rr, math.sin(a) * rr)

        for (x0, r0), (x1, r1) in zip(prof, prof[1:]):
            m.face([p(x0, r0, a0), p(x0, r0, a1), p(x1, r1, a1), p(x1, r1, a0)], [(0, i / seg), (0, (i + 1) / seg), (1, (i + 1) / seg), (1, i / seg)], RUBBER, True)
        for sx in (-1, 1):
            x = sx * width / 2
            rim = [p(x, r * 0.66, a0), p(x * 0.8, r * 0.46, a0), p(x * 0.8, r * 0.46, a1), p(x, r * 0.66, a1)]
            cap = [p(x * 0.8, r * 0.46, a0), p(x * 1.02, 0, a0), p(x * 0.8, r * 0.46, a1)]
            if sx > 0:
                rim, cap = rim[::-1], cap[::-1]
            m.face(rim, [(0, 0), (0, 1), (1, 1), (1, 0)], hub)
            m.face(cap, [(0, 0), (0.5, 1), (1, 0)], INK if i % 3 == 0 else hub)


def arch(m, c, r0, r1, width, a0, a1, tile, seg=6):
    """Curved strip around the x axis (mudguards)."""
    c = Vector(c)
    for i in range(seg):
        b0 = a0 + (a1 - a0) * i / seg
        b1 = a0 + (a1 - a0) * (i + 1) / seg
        pts = []
        for a in (b0, b1):
            for rr in (r0, r1):
                for sx in (-1, 1):
                    pts.append(c + V(sx * width / 2, math.cos(a) * rr, math.sin(a) * rr))
        i0, i1, o0, o1, j0, j1, p0, p1 = pts
        for q in ((o0, o1, p1, p0), (i1, i0, j0, j1), (i0, o0, p0, j0), (o1, i1, j1, p1)):
            m.quad(*q, tile, 6, both=True)


def loft(m, sections, tile, cap=True):
    """sections: list of (y, [(x, z), ...]) with the ring ccw seen from the front (-y)."""
    rings = [[V(x, y, z) for x, z in ring] for y, ring in sections]
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            m.quad(a[i], a[j], b[j], b[i], tile, 6)
    if cap:
        m.poly(rings[0], tile)
        m.poly(rings[-1][::-1], tile)


def oct_ring(w, z0, z1, ch):
    h = w / 2
    return [(-h + ch, z0), (h - ch, z0), (h, z0 + ch), (h, z1 - ch), (h - ch, z1), (-h + ch, z1), (-h, z1 - ch), (-h, z0 + ch)]


def motorbike():
    m = Mesh()
    R = 1.2
    fy, ry, zw = -2.45, 2.3, 1.2
    for y in (fy, ry):
        wheel(m, (0, y, zw), R, 0.55, seg=14)
    arch(m, (0, fy, zw), R + 0.1, R + 0.28, 0.7, math.radians(35), math.radians(150), RED, 7)
    arch(m, (0, ry, zw), R + 0.12, R + 0.28, 0.7, math.radians(15), math.radians(120), RED, 6)
    # front fork and steering column
    for sx in (-0.4, 0.4):
        beam(m, (sx, fy, zw), (sx * 0.7, fy + 0.55, 3.2), 0.17, CHROME)
    beam(m, (0, fy + 0.5, 3.0), (0, fy + 0.9, 4.1), 0.34, VINYL)
    # head cowl with lamp
    loft(m, [(-2.38, oct_ring(0.75, 3.65, 4.3, 0.22)), (-1.95, oct_ring(1.3, 3.45, 4.55, 0.35)), (-1.35, oct_ring(0.85, 3.7, 4.45, 0.25))], RED)
    m.box((0, -2.41, 3.98), (0.55, 0.1, 0.42), BULB)
    for sx in (-1, 1):
        m.box((sx * 0.62, -2.05, 3.62), (0.28, 0.22, 0.2), KUNYIT)
        beam(m, (sx * 0.4, -1.65, 4.25), (sx * 1.35, -1.45, 4.3), 0.13, CHROME)
        m.tube([(sx * 1.05, -1.5, 4.29), (sx * 1.55, -1.42, 4.3)], 0.14, RUBBER, 6)
        beam(m, (sx * 0.75, -1.55, 4.3), (sx * 1.1, -1.5, 5.15), 0.08, CHROME)
        m.blob((sx * 1.14, -1.5, 5.3), 0.32, CHROME, (1.15, 0.45, 0.85), sub=1, smooth=True)
    # leg shield: wide curved apron, the bebek signature
    def shield(y, z, w):
        return [V(-w / 2, y + 0.38, z), V(-w * 0.22, y, z), V(w * 0.22, y, z), V(w / 2, y + 0.38, z)]

    rows = [shield(-1.75, 3.55, 1.1), shield(-1.45, 2.8, 1.75), shield(-1.15, 1.85, 1.65), shield(-0.9, 1.05, 1.0)]
    for a, b in zip(rows, rows[1:]):
        for k in range(3):
            tile = RED if k != 1 else WHITE
            m.quad(b[k], b[k + 1], a[k + 1], a[k], tile, both=True)
    # low step-through floor and engine
    m.box((0, -0.2, 1.05), (1.0, 1.8, 0.34), VINYL)
    m.box((0, -0.1, 0.75), (0.85, 1.1, 0.55), CHROME, taper=1.1)
    for k in range(3):
        m.box((0, -0.55, 0.62 + 0.17 * k), (1.0, 0.45, 0.08), CHROME)
    # rear body and seat
    loft(m, [(0.25, oct_ring(0.8, 0.95, 2.1, 0.25)), (0.9, oct_ring(1.4, 1.35, 2.75, 0.4)), (2.3, oct_ring(1.25, 2.3, 2.95, 0.3)), (3.45, oct_ring(0.6, 2.55, 2.95, 0.18))], RED)
    for sx in (-1, 1):
        m.quad((sx * 0.72, 0.9, 1.95), (sx * 0.65, 2.6, 2.5), (sx * 0.65, 2.6, 2.7), (sx * 0.72, 0.9, 2.3), WHITE, both=True)
    loft(m, [(0.05, oct_ring(0.6, 2.45, 2.85, 0.15)), (0.55, oct_ring(1.05, 2.65, 3.2, 0.22)), (1.7, oct_ring(0.95, 2.85, 3.22, 0.18)), (2.85, oct_ring(0.75, 2.9, 3.28, 0.15))], VINYL)
    m.box((0, 3.48, 2.8), (0.42, 0.16, 0.34), HIBIS_B)
    for sx in (-1, 1):  # grab rail, shocks
        beam(m, (sx * 0.55, 2.2, 3.05), (sx * 0.42, 3.55, 3.12), 0.1, CHROME)
        beam(m, (sx * 0.5, ry, zw), (sx * 0.55, 1.9, 2.5), 0.18, CHROME)
        beam(m, (sx * 0.42, 0.3, 1.0), (sx * 0.42, ry, zw), 0.2, VINYL)
    beam(m, (0.42, 3.5, 3.12), (-0.42, 3.5, 3.12), 0.1, CHROME)
    m.tube([(-0.45, -0.4, 0.65), (-0.62, 0.9, 0.6), (-0.66, 3.0, 1.1)], [0.1, 0.17, 0.22], CHROME, 7)
    for sx in (-1, 1):
        m.tube([(sx * 0.35, -0.3, 0.75), (sx * 1.0, -0.3, 0.72)], 0.1, RUBBER, 5)
    beam(m, (0.35, 0.5, 0.8), (0.9, 0.9, 0.05), 0.13, VINYL)  # side stand
    # front basket
    b = [V(-0.55, -2.62, 2.75), V(0.55, -2.62, 2.75), V(0.55, -1.85, 2.75), V(-0.55, -1.85, 2.75)]
    t = [V(-0.8, -3.0, 3.55), V(0.8, -3.0, 3.55), V(0.8, -1.8, 3.55), V(-0.8, -1.8, 3.55)]
    for i in range(4):
        j = (i + 1) % 4
        m.quad(b[i], b[j], t[j], t[i], RATTAN, 3, both=True)
        beam(m, t[i], t[j], 0.11, CHROME)
    m.quad(b[0], b[3], b[2], b[1], RATTAN, 3, both=True)
    ys = [p.y for p in m.v]
    s = 7.4 / (max(ys) - min(ys))
    mid = (max(ys) + min(ys)) / 2
    for p in m.v:
        p.y -= mid
        p *= s
    low = min(p.z for p in m.v)
    for p in m.v:
        p.z -= low
    return [m]


def angkot():
    m = Mesh()
    hw = 3.75  # half width of the body
    R, wz = 1.4, 1.4
    fw, rw = -5.4, 5.0
    zf, sill, head, roof = 1.3, 4.6, 7.0, 7.9
    for x in (-3.4, 3.4):
        for y in (fw, rw):
            wheel(m, (x, y, wz), R, 1.0, seg=12)
            arch(m, (x * 1.02, y, wz), R + 0.12, R + 0.5, 1.0, math.radians(8), math.radians(172), INK, 6)
    m.box((0, 0, zf - 0.1), (2 * hw - 0.3, 15.6, 0.4), VINYL)  # floor
    # lower side panels, cut around the wheel arches and the door on the left (+x)
    door = (-2.7, 0.3)

    def lower(x, y0, y1, z0=1.1, z1=sill, tile=BLUE):
        m.box((x, (y0 + y1) / 2, (z0 + z1) / 2), (0.25, y1 - y0, z1 - z0), tile)

    for sx in (-1, 1):
        x = sx * (hw - 0.12)
        spans = [(-8.0, fw - 1.8, 1.1), (fw - 1.8, fw + 1.8, 3.2), (fw + 1.8, rw - 1.8, 1.1), (rw - 1.8, rw + 1.8, 3.2), (rw + 1.8, 8.0, 1.1)]
        for y0, y1, z0 in spans:
            if sx > 0 and y0 < door[1] and y1 > door[0]:
                for a, b in ((y0, min(y1, door[0])), (max(y0, door[1]), y1)):
                    if b - a > 0.05:
                        lower(x, a, b, z0)
            else:
                lower(x, y0, y1, z0)
        for y in (fw, rw):  # close the wheel wells so nothing shows through above the tyres
            m.box((sx * (hw - 0.3), y, (zf + 3.3) / 2), (0.1, 3.7, 3.3 - zf), INK)
        # white waist stripe
        for y0, y1 in ((-7.95, door[0]), (door[1], 7.95)) if sx > 0 else ((-7.95, 7.95),):
            m.box((sx * (hw + 0.02), (y0 + y1) / 2, 3.95), (0.08, y1 - y0, 0.55), WHITE)
        # pillars and glass
        pill = [-5.6, -2.9, 0.5, 3.4, 6.0, 7.75]
        for y in pill:
            m.box((x, y, (sill + head) / 2), (0.28, 0.45, head - sill), BLUE)
        for y0, y1 in zip(pill, pill[1:]):
            if sx > 0 and abs(y0 - door[0] + 0.2) < 0.5:
                continue
            m.box((sx * (hw - 0.22), (y0 + y1) / 2, (sill + head) / 2), (0.1, y1 - y0 - 0.45, head - sill), GLASS)
    # door jambs, step, grab bar
    for y in door:
        m.box((hw - 0.1, y, (zf + head) / 2), (0.35, 0.22, head - zf), CHROME)
    m.box((hw - 0.1, (door[0] + door[1]) / 2, 0.85), (0.9, 3.0, 0.22), CHROME)
    beam(m, (hw + 0.08, door[0] + 0.3, 3.2), (hw + 0.08, door[0] + 0.3, 6.2), 0.13, CHROME)
    # passenger benches along both sides and driver seat
    for sx, y0, y1 in ((-1, -2.6, 7.3), (1, 0.6, 7.3)):
        m.box((sx * 2.75, (y0 + y1) / 2, 2.55), (1.4, y1 - y0, 0.45), RATTAN)
        m.box((sx * 3.3, (y0 + y1) / 2, 3.55), (0.3, y1 - y0, 1.5), RED)
        m.box((sx * 2.75, (y0 + y1) / 2, 1.85), (0.8, y1 - y0, 0.9), VINYL)
    for x in (-1.9, 1.9):
        m.box((x, -4.3, 2.5), (1.8, 1.2, 0.5), VINYL)
        m.box((x, -3.65, 3.6), (1.8, 0.35, 2.2), VINYL)
    # nose: hood rising to a raked windshield
    loft(m, [(-8.5, oct_ring(6.9, 1.2, 3.5, 0.6)), (-8.0, oct_ring(7.5, 1.1, 4.3, 0.5)), (-6.9, oct_ring(7.5, 3.0, sill + 0.05, 0.3))], BLUE)
    m.box((0, -6.3, 3.3), (7.3, 1.4, 1.5), BLUE)
    base_l, base_r = V(-3.6, -6.9, sill), V(3.6, -6.9, sill)
    top_l, top_r = V(-3.45, -5.7, head), V(3.45, -5.7, head)
    m.quad(base_l, base_r, top_r, top_l, GLASS, 8, both=True)
    for a, b in ((base_l, top_l), (base_r, top_r), (base_l, base_r), (V(0, -6.9, sill), V(0, -5.7, head))):
        beam(m, a, b, 0.3, BLUE if a.x != 0 else INK)
    for sx in (-1, 1):  # corner glass back to first pillar
        m.poly([V(sx * 3.55, -6.9, sill), V(sx * 3.55, -5.6, sill), V(sx * 3.45, -5.6, head), V(sx * 3.42, -5.7, head)], GLASS, both=True)
    beam(m, (-1.9, -6.95, sill + 0.15), (-0.5, -6.5, sill + 1.0), 0.09, INK)
    beam(m, (1.3, -6.95, sill + 0.15), (2.7, -6.5, sill + 1.0), 0.09, INK)
    # rear wall with window
    m.box((0, 7.9, (1.2 + sill) / 2), (2 * hw, 0.25, sill - 1.2), BLUE)
    m.box((0, 7.85, (sill + head) / 2), (6.6, 0.1, head - sill), GLASS)
    for x in (-3.5, 3.5):
        m.box((x, 7.9, (sill + head) / 2), (0.5, 0.3, head - sill), BLUE)
    # roof with chamfers, white top
    loft(m, [(-6.0, oct_ring(7.2, head - 0.05, roof - 0.35, 0.3)), (-5.2, oct_ring(7.55, head - 0.05, roof, 0.55)), (7.4, oct_ring(7.55, head - 0.05, roof, 0.55)), (8.05, oct_ring(7.2, head - 0.05, roof - 0.2, 0.4))], BLUE)
    m.box((0, 1.0, roof + 0.06), (6.0, 11.8, 0.12), WHITE)
    # route plate (blank) above the windshield
    m.box((0, -5.98, head + 0.45), (3.4, 0.3, 0.85), WHITE)
    m.box((0, -5.9, head + 0.45), (3.65, 0.2, 1.05), INK)
    # roof rack with a sack and a crate
    for sx in (-3.0, 3.0):
        beam(m, (sx, -3.6, 8.65), (sx, 6.4, 8.65), 0.2, CHROME)
        for y in (-3.6, -0.3, 3.0, 6.4):
            beam(m, (sx, y, roof - 0.1), (sx, y, 8.65), 0.18, CHROME)
    for y in (-3.6, -0.3, 3.0, 6.4):
        beam(m, (-3.0, y, 8.65), (3.0, y, 8.65), 0.18, CHROME)
    m.box((-0.9, 4.4, 8.45), (2.6, 2.4, 0.8), RATTAN, taper=0.85)
    m.box((1.2, 1.4, 8.35), (2.0, 1.8, 0.65), PLANK)
    # bumpers, lamps, grille, mirrors, plates
    m.box((0, -8.55, 1.35), (7.4, 0.45, 0.65), CHROME)
    m.box((0, 8.15, 1.45), (7.6, 0.45, 0.6), CHROME)
    for sx in (-1, 1):
        m.tube([(sx * 2.55, -8.52, 2.55), (sx * 2.55, -8.68, 2.55)], 0.55, CHROME, 10)
        m.tube([(sx * 2.55, -8.62, 2.55), (sx * 2.55, -8.76, 2.55)], 0.38, BULB, 10)
        m.box((sx * 2.55, -8.3, 3.55), (0.8, 0.4, 0.3), KUNYIT)
        m.box((sx * 3.2, 8.08, 3.3), (0.6, 0.12, 1.1), HIBIS_B)
        beam(m, (sx * 3.7, -6.4, 4.5), (sx * 4.55, -6.7, 5.0), 0.14, INK)
        m.box((sx * 4.6, -6.7, 5.45), (0.35, 0.25, 1.1), INK)
    for k in range(4):
        m.box((0, -8.52, 2.1 + 0.3 * k), (3.0, 0.1, 0.14), INK)
    m.box((0, -8.8, 1.35), (2.0, 0.1, 0.55), INK)
    m.box((0, 8.4, 1.45), (2.0, 0.1, 0.55), INK)
    fit([m], 9.0)
    return [m]


def pyramid_roof(m, cx, cy, z, hx, hy, rise, ridge, tile=GENTENG, thick=0.35):
    """Hip roof with ridge along x, underside closed, ridge caps."""
    e = [V(cx - hx, cy - hy, z), V(cx + hx, cy - hy, z), V(cx + hx, cy + hy, z), V(cx - hx, cy + hy, z)]
    r0, r1 = V(cx - ridge, cy, z + rise), V(cx + ridge, cy, z + rise)
    m.quad(e[0], e[1], r1, r0, tile, 5)
    m.quad(e[2], e[3], r0, r1, tile, 5)
    m.poly([e[1], e[2], r1], tile, 5)
    m.poly([e[3], e[0], r0], tile, 5)
    low = [p - UP * thick for p in e]
    m.quad(low[0], low[3], low[2], low[1], DWOOD, 8)
    for i in range(4):
        j = (i + 1) % 4
        m.quad(low[i], low[j], e[j], e[i], DWOOD, 8)
    lift = UP * 0.1
    if ridge > 0:
        beam(m, r0 + lift, r1 + lift, 0.5, RED, 0.4)
    for a, b in ((r0, e[0]), (r1, e[1]), (r1, e[2]), (r0, e[3])):
        beam(m, a + lift, b + lift, 0.36, RED, 0.3)
    for p in (r0, r1):
        m.box(p + UP * 0.5, (0.45, 0.45, 0.7), RED, taper=0.3)


def water_tower():
    m = Mesh()
    top, bot, h = 3.6, 5.6, 19.0
    legs = []
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        a, b = V(sx * bot, sy * bot, 0.5), V(sx * top, sy * top, h)
        legs.append((a, b))
        beam(m, a, b, 0.62, GREEN)
        m.box((sx * bot, sy * bot, 0.35), (1.5, 1.5, 0.7), CONC, taper=0.8)
    levels = [1.6, 7.6, 13.3, 18.6]

    def on(i, z):
        a, b = legs[i]
        return a.lerp(b, (z - a.z) / (b.z - a.z))

    for i in range(4):
        j = (i + 1) % 4
        for z0, z1 in zip(levels, levels[1:]):
            beam(m, on(i, z0), on(j, z1), 0.2, CHROME)
            beam(m, on(j, z0), on(i, z1), 0.2, CHROME)
        for z in levels[1:]:
            beam(m, on(i, z), on(j, z), 0.34, GREEN)
    # deck with rail
    m.box((0, 0, h + 0.25), (9.4, 9.4, 0.5), PLANK, density=5)
    corners = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    for i, (sx, sy) in enumerate(corners):
        tx, ty = corners[(i + 1) % 4]
        p, q = V(sx * 4.5, sy * 4.5, h + 0.5), V(tx * 4.5, ty * 4.5, h + 0.5)
        for k in range(4):
            c = p.lerp(q, k / 4)
            beam(m, c, c + UP * 2.2, 0.22, DWOOD)
        beam(m, p + UP * 2.2, q + UP * 2.2, 0.26, DWOOD)
    # orange tank: ribbed, domed, with lid
    z = h + 0.5
    prof = [(0, 3.3), (0.25, 3.7)]
    for k in range(3):
        b = 1.0 + k * 1.9
        prof += [(b, 3.7), (b + 0.25, 3.95), (b + 0.55, 3.7)]
    prof += [(6.8, 3.7), (7.7, 3.0), (8.3, 1.4), (8.5, 0.9), (9.1, 0.9)]
    m.tube([(0, 0, z + a) for a, _ in prof], [r for _, r in prof], ORANGE, 16, vlen=9, urep=2, smooth=False)
    m.tube([(0, 0, z + 9.1), (0, 0, z + 9.5)], 1.05, VINYL, 10)
    # pipe and ladder
    beam(m, (2.0, 2.0, h), (2.0, 2.0, 0), 0.4, CHROME)
    for sx in (-0.75, 0.75):
        beam(m, (sx, -6.2, 0), (sx, -4.65, h + 2.4), 0.2, CHROME)
    k = 1.0
    while k < h + 1.5:
        y = -6.2 + 1.55 * k / (h + 2.4)
        beam(m, (-0.75, y, k), (0.75, y, k), 0.14, CHROME)
        k += 1.25
    fit([m], 30)
    return [m]


def gardu():
    m = Mesh()
    deck = 8.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            beam(m, (sx * 3.7, sy * 3.7, 0.3), (sx * 3.0, sy * 3.0, deck), 0.55, DWOOD)
            m.box((sx * 3.7, sy * 3.7, 0.25), (1.1, 1.1, 0.5), CONC, taper=0.8)
            beam(m, (sx * 3.0, sy * 3.0, deck), (sx * 3.0, sy * 3.0, 14.2), 0.45, DWOOD)
    for a, b in (((-1, 1), (1, 1)), ((-1, -1), (-1, 1)), ((1, -1), (1, 1))):
        p, q = V(a[0] * 3.55, a[1] * 3.55, 1.6), V(b[0] * 3.1, b[1] * 3.1, deck - 0.8)
        beam(m, p, q, 0.28, PLANK)
        beam(m, (b[0] * 3.55, b[1] * 3.55, 1.6), (a[0] * 3.1, a[1] * 3.1, deck - 0.8), 0.28, PLANK)
    m.box((0, 0, deck), (7.6, 7.6, 0.5), PLANK, density=5)
    # plank skirt and rail on three sides, open front beside the ladder
    sides = [((-3.3, 3.3), (3.3, 3.3)), ((-3.3, -3.3), (-3.3, 3.3)), ((3.3, -3.3), (3.3, 3.3)), ((-3.3, -3.3), (-2.2, -3.3)), ((0.2, -3.3), (3.3, -3.3))]
    for a, b in sides:
        p, q = V(a[0], a[1], deck), V(b[0], b[1], deck)
        beam(m, p + UP * 1.05, q + UP * 1.05, 0.2, PLANK, 1.5)
        beam(m, p + UP * 2.6, q + UP * 2.6, 0.3, DWOOD)
    for x in (-3.1, 3.1):
        beam(m, (x, -3.1, 13.9), (x, 3.1, 13.9), 0.35, DWOOD)
    for y in (-3.1, 3.1):
        beam(m, (-3.1, y, 13.9), (3.1, y, 13.9), 0.35, DWOOD)
    pyramid_roof(m, 0, 0, 14.5, 5.0, 4.8, 4.7, 1.3)
    # kentongan: big hanging slit drum of carved wood under the front eave
    c = V(2.3, -4.7, 11.2)
    prof = [(-2.5, 0.3), (-2.2, 0.8), (-1.5, 0.95), (1.1, 0.85), (1.6, 0.6), (1.85, 0.35), (2.25, 0.65), (2.6, 0.25)]
    m.tube([c + UP * a for a, _ in prof], [r for _, r in prof], DWOOD, 10, vlen=5, smooth=False)
    m.box(c + V(0, -0.92, -0.2), (0.42, 0.16, 2.5), INK)
    for dx in (-0.34, 0.34):
        m.box(c + V(dx, -0.93, -0.2), (0.22, 0.2, 2.8), PLANK)
    for z in (-1.6, 1.2):
        m.box(c + V(0, -0.93, z), (0.9, 0.2, 0.22), PLANK)
    for z in (-1.85, 1.35):
        m.tube([c + UP * z, c + UP * (z + 0.3)], 0.99 if z < 0 else 0.89, INK, 12, cap=False)
    beam(m, c + UP * 2.4, c + V(0, 0, 3.2), 0.16, INK)
    beam(m, (2.3, -3.0, 14.2), (2.3, -5.0, 14.4), 0.35, DWOOD)
    beam(m, (3.6, -3.6, 8.6), (3.4, -4.6, 10.4), 0.24, PLANK)  # beater
    # ladder
    for x in (-2.0, 0.0):
        beam(m, (x, -6.4, 0), (x, -3.7, deck + 1.0), 0.3, PLANK)
    for k in range(1, 8):
        z = k * 1.05
        y = -6.4 + 2.7 * z / (deck + 1.0)
        beam(m, (-2.0, y, z), (0.0, y, z), 0.24, DWOOD)
    fit([m], 20)
    return [m]


def halte():
    m = Mesh()
    m.box((0, 0, 0.25), (15.4, 7.4, 0.5), CONC, density=5)
    for x in (-7.0, 0, 7.0):
        for y, h in ((-3.0, 8.0), (3.0, 7.3)):
            m.box((x, y, 0.8), (0.9, 0.9, 0.7), CONC, taper=0.8)
            beam(m, (x, y, 0.5), (x, y, h), 0.45, GREEN)
        beam(m, (x, -3.6, 8.05), (x, 3.6, 7.2), 0.35, DWOOD)
    for y, h in ((-3.0, 7.75), (3.0, 7.1)):
        beam(m, (-7.6, y, h), (7.6, y, h), 0.4, DWOOD)
    pyramid_roof(m, 0, 0, 8.05, 8.0, 4.0, 1.95, 5.6)
    # back wall boards
    for x0, x1 in ((-6.9, -0.2), (0.2, 6.9)):
        for z in (2.9, 3.9, 4.9):
            m.box(((x0 + x1) / 2, 3.05, z), (x1 - x0, 0.2, 0.75), PLANK)
    # two benches
    for cx in (-3.6, 3.6):
        for k in range(3):
            m.box((cx, 1.35 + 0.55 * k, 2.3), (5.6, 0.48, 0.25), PLANK)
        for dx in (-2.4, 2.4):
            m.box((cx + dx, 1.9, 1.35), (0.3, 1.5, 1.7), GREEN)
    # blank route signboard
    m.box((0, -3.3, 7.25), (5.0, 0.2, 1.0), WHITE)
    m.box((0, -3.24, 7.25), (5.3, 0.14, 1.25), BLUE)
    fit([m], 10)
    return [m]


def lamp_post():
    m = Mesh()
    m.tube([(0, 0, 0), (0, 0, 0.25), (0, 0, 1.0), (0, 0, 1.2)], [0.95, 0.9, 0.55, 0.4], CONC, 8, smooth=False)
    m.tube([(0, 0, 1.0), (0, 0, 6), (0, 0, 10.4)], [0.36, 0.3, 0.24], GREEN, 8, vlen=6)
    for z, r in ((1.4, 0.42), (6.0, 0.34), (10.3, 0.3)):
        m.tube([(0, 0, z), (0, 0, z + 0.35)], r, GREEN, 8)
    arc = [(0, 0, 10.4), (0, -0.15, 11.2), (0, -0.7, 11.75), (0, -1.5, 11.85), (0, -2.2, 11.55), (0, -2.5, 11.0)]
    m.tube(arc, 0.15, GREEN, 6)
    m.tube([(0, 0, 9.2), (0, -0.6, 10.3), (0, -1.0, 11.6)], 0.08, GREEN, 4)
    m.blob((0, 0, 11.0), 0.26, KUNYIT, sub=1)
    y = -2.5
    prof = [(11.1, 0.2), (10.8, 0.35), (10.55, 0.75), (10.2, 1.25)]
    m.tube([(0, y, z) for z, _ in prof], [r for _, r in prof], GREEN, 12, cap=False)
    m.tube([(0, y, z - 0.04) for z, _ in reversed(prof)], [r - 0.05 for _, r in reversed(prof)], CREAM, 12, cap=False)
    m.tube([(0, y, 10.16), (0, y, 10.24)], 1.29, CREAM, 12, cap=False)
    m.blob((0, y, 10.0), 0.52, BULB, (1, 1, 1.15), sub=1, smooth=True)
    fit([m], 12)
    return [m]


def bench():
    m = Mesh()
    for k in range(3):
        m.box((0, -0.55 + 0.56 * k, 1.66), (7.0, 0.5, 0.28), PLANK)
    for x in (-2.95, 2.95):
        for y in (-0.6, 0.6):
            m.box((x, y, 0.76), (0.36, 0.36, 1.52), DWOOD)
        m.box((x, 0, 1.38), (0.3, 1.55, 0.26), DWOOD)
        beam(m, (x, 0.6, 1.5), (x, 1.02, 3.7), 0.3, DWOOD)
    for z, y in ((2.7, 0.8), (3.45, 0.94)):
        m.box((0, y, z), (7.0, 0.18, 0.55), PLANK, rx(-0.18))
    beam(m, (-2.95, 0, 0.55), (2.95, 0, 0.55), 0.22, DWOOD)
    return [m]


def bridge():
    """22 wide (x) x 64 long (y). Origin at the deck centre at ground level, deck top at z 0.6."""
    m = Mesh()
    m.box((0, 0, 0.1), (21.6, 64, 1.0), CONC, density=8)
    for x in (-7.0, 0.0, 7.0):  # girders
        m.box((x, 0, -1.0), (1.4, 63, 1.2), CONC, density=16, skip=(1,))
    # abutments with battered face, and a middle pier
    for sy in (-1, 1):
        m.box((0, sy * 28.0, -5.0), (21.6, 8.0, 8.0), STONE, density=4.5, taper=0.93, skip=(0,))
    m.box((0, 0, -5.3), (17.0, 3.6, 7.4), STONE, density=4.5, taper=0.86, skip=(0,))
    for sx in (-1, 1):
        x = sx * 10.3
        # black and white striped kerb
        for k in range(28):
            y = -28 + 2.0 * k + 1.0
            m.box((x - sx * 0.35, y, 0.95), (0.9, 2.0, 0.7), WHITE if k % 2 else INK, skip=(0,))
        # yellow square posts and two dark pipe rails
        for k in range(1, 8):
            y = -28 + 8.0 * k - 4.0
            m.box((x + sx * 0.25, y, 2.35), (0.8, 0.8, 3.5), KUNYIT, skip=(0,))
            m.box((x + sx * 0.25, y, 4.25), (1.05, 1.05, 0.3), KUNYIT)
        for z in (2.45, 3.75):
            m.tube([(x + sx * 0.25, y, z) for y in (-30, -20, -10, 0, 10, 20, 30)], 0.22, VINYL, 6, vlen=10, cap=False)
        # stone end pillars with concrete caps
        for sy in (-1, 1):
            m.box((sx * 9.85, sy * 30.7, -3.0), (2.3, 2.6, 12.0), STONE, density=4.5, skip=(0, 1))
            m.box((sx * 9.85, sy * 30.7, 3.3), (2.3, 2.6, 0.6), CONC)
            m.box((sx * 9.85, sy * 30.7, 4.1), (1.6, 1.8, 1.0), KUNYIT, taper=0.35)
    return [m]


HIBIS_B = RED  # tail lamps use the red paint of the built atlas

# =============================================================================================
ITEMS = [
    ("beringin", lambda: banyan(True), "plants", 9000),
    ("beringin_kecil", lambda: banyan(False), "plants", 4500),
    ("mangga", mango, "plants", 4500),
    ("randu", kapok, "plants", 4500),
    ("kelapa", coconut, "plants", 1600),
    ("pisang", banana, "plants", 1200),
    ("bambu", bamboo, "plants", 4500),
    ("semak_a", lambda: bush(True), "plants", 3500),
    ("semak_b", lambda: bush(False), "plants", 3500),
    ("motor_bebek", motorbike, "built", 6000),
    ("angkot", angkot, "built", 6000),
    ("menara_air", water_tower, "built", 3500),
    ("gardu_kentongan", gardu, "built", 3500),
    ("halte", halte, "built", 3500),
    ("lampu_jalan", lamp_post, "built", 3500),
    ("bangku", bench, "built", 3500),
    ("jembatan", bridge, "built", 3000),
    ("padi_petak", padi, "plants", 260),
]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    os.makedirs(TEX, exist_ok=True)
    mats = {"plants": save_atlas("plants", plant_cells()), "built": save_atlas("built", built_cells())}
    for name, fn, atlas, limit in ITEMS:
        parts = fn()
        coll = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(coll)
        total = 0
        allp = []
        for i, part in enumerate(parts):
            oname = name if i == 0 else f"{name}_{i + 1}"
            me = bpy.data.meshes.new(oname)
            me.from_pydata(part.v, [], part.f)
            layer = me.uv_layers.new(name="UVMap")
            layer.data.foreach_set("uv", [c for f in part.uv for uv in f for c in uv])
            me.polygons.foreach_set("use_smooth", part.smooth)
            me.materials.append(mats[atlas])
            me.update()
            coll.objects.link(bpy.data.objects.new(oname, me))
            total += part.tris()
            allp += part.v
        size = [round(max(p[a] for p in allp) - min(p[a] for p in allp), 1) for a in range(3)]
        flag = "OVER" if total > limit else "ok"
        print(f"ITEM {name}: tris={total} {flag} size_xyz={size} z=({min(p.z for p in allp):.2f},{max(p.z for p in allp):.2f}) parts={[p.tris() for p in parts]}")
    blend = os.path.join(HERE, "village_set.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "village_set.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
