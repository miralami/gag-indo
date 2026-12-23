"""Five village filler houses (rumah warga) for Juragan Desa, after the owner's references in refs/.

Run from the repository root:

    blender --background --factory-startup --python assets/rumah_warga/build_rumah_warga.py

Writes next to this script: rumah_warga.glb (all five, the upload), rumah_warga_<a..e>.fbx, rumah_warga.blend (all five in a row) and
textures/*.png (generated here, no third-party source).

1 Blender unit = 1 stud, ground z = 0, footprint centred, front faces +Y (Roblox -Z). One mesh per
material per house. Roof tiles are real geometry. Materials with a texture kind carry a generated,
shared PNG; the rest are flat colours meant for a built-in Roblox material.

Houses are described in "viewer" coordinates (+x is the viewer's right when facing the front) and
mirrored at the end, because Blender's +x is on the viewer's left when the front faces +Y.
"""

import math
import os
import random

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
TEX_DIR = os.path.join(HERE, "textures")

# name: (colour, roughness, texture kind or None)
MATS = {
    "GentengMerah": ("a9533a", 0.75, "genteng"),
    "GentengCoklat": ("684132", 0.8, "genteng"),
    "Bata": ("ad6247", 0.9, "bata"),
    "Batu": ("8b877e", 0.9, "batu"),
    "TembokPutih": ("e6e1d6", 0.9, "tembok"),
    "TembokBiru": ("6f97b4", 0.9, "tembok"),
    "TembokHijau": ("a7c493", 0.9, "tembok"),
    "TembokPink": ("dc859f", 0.9, "tembok"),
    "TembokAbu": ("75736e", 0.9, "tembok"),
    "TegelMerah": ("8c3630", 0.3, "tegel"),
    "TegelKrem": ("d8cbb0", 0.4, "tegel"),
    "TegelMotif": ("cbb598", 0.45, "motif"),
    "Semen": ("a39f95", 0.95, "semen"),
    "SengMerah": ("9d453b", 0.55, "seng"),
    "SengAbu": ("8f9598", 0.45, "seng"),
    "Kayu": ("76502f", 0.7, "kayu"),
    "KayuTua": ("5a3a22", 0.7, "kayu"),
    "Plank": ("8a6841", 0.8, "kayu"),
    "KayuPotong": ("c09362", 0.85, None),
    "Wuwung": ("763c2e", 0.8, None),
    "Putih": ("ece9df", 0.85, None),
    "Biru": ("3f7ba6", 0.65, None),
    "Kuning": ("b99532", 0.6, None),
    "Merah": ("8e3b37", 0.6, None),
    "Hijau": ("3f6e55", 0.7, None),
    "Tangki": ("e0a51e", 0.45, None),
    "Logam": ("6c6f70", 0.4, None),
    "Kaca": ("25343f", 0.12, None),
    "Gelap": ("2a211b", 0.9, None),
    "Daun": ("4f8a30", 0.85, None),
    "DaunMuda": ("7aab3c", 0.85, None),
    "DaunMerah": ("d88a94", 0.85, None),
    "Bunga": ("e86f86", 0.8, None),
    "BungaKuning": ("f0c030", 0.8, None),
    "Pot": ("a5603f", 0.9, None),
    "Sapu": ("b58e4e", 0.95, None),
    "Toples": ("d9c7a0", 0.25, None),
}

TILE = 32.0  # studs covered by one texture repeat
WALL_T = 0.5
ROOF_MATS = ("GentengMerah", "GentengCoklat", "SengMerah", "SengAbu")
BMS = {}
RNG = random.Random(7)


def bm_for(mat):
    if mat not in BMS:
        BMS[mat] = bmesh.new()
    return BMS[mat]


def V(*a):
    return Vector(a[0] if len(a) == 1 else a)


# --- primitives --------------------------------------------------------------------------------
def box(mat, x0, x1, y0, y1, z0, z1):
    c = V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
    m = Matrix.Translation(c) @ Matrix.Diagonal((abs(x1 - x0), abs(y1 - y0), abs(z1 - z0), 1.0))
    bmesh.ops.create_cube(bm_for(mat), size=1.0, matrix=m)


def beam(mat, p0, p1, w, h):
    """Box from p0 to p1; w is the horizontal width, h the thickness."""
    p0, p1 = V(p0), V(p1)
    d = p1 - p0
    x = d.normalized()
    ref = V(0, 0, 1) if abs(x.z) < 0.99 else V(0, 1, 0)
    y = ref.cross(x).normalized()
    z = x.cross(y)
    rot = Matrix((x, y, z)).transposed().to_4x4()
    m = Matrix.Translation((p0 + p1) / 2) @ rot @ Matrix.Diagonal((d.length, w, h, 1.0))
    bmesh.ops.create_cube(bm_for(mat), size=1.0, matrix=m)


def rod(mat, p0, p1, r0, r1=None, seg=8):
    p0, p1 = V(p0), V(p1)
    d = p1 - p0
    m = Matrix.Translation((p0 + p1) / 2) @ V(0, 0, 1).rotation_difference(d.normalized()).to_matrix().to_4x4()
    bmesh.ops.create_cone(
        bm_for(mat), cap_ends=True, cap_tris=False, segments=seg,
        radius1=r0, radius2=r0 if r1 is None else r1, depth=d.length, matrix=m,
    )


def cyl(mat, x, y, z0, z1, r0, r1=None, seg=10):
    rod(mat, (x, y, z0), (x, y, z1), r0, r1, seg)


def blob(mat, x, y, z, r, flat=1.0):
    m = Matrix.Translation((x, y, z)) @ Matrix.Diagonal((1, 1, flat, 1))
    bmesh.ops.create_icosphere(bm_for(mat), subdivisions=1, radius=r, matrix=m)


def face(mat, pts, uvs=None):
    """One face, skipping repeated points (tiles clipped by a sloped roof edge collapse)."""
    keep = []
    for i, p in enumerate(pts):
        if all((V(p) - V(pts[k])).length > 1e-3 for k in keep):
            keep.append(i)
    if len(keep) < 3:
        return
    bm = bm_for(mat)
    f = bm.faces.new([bm.verts.new(pts[i]) for i in keep])
    if uvs:
        layer = bm.loops.layers.uv.verify()
        for loop, i in zip(f.loops, keep):
            loop[layer].uv = uvs[i]


def solid(mat, pts, offset):
    """Closed prism: the polygon pts extruded by the offset vector."""
    bm = bm_for(mat)
    a = [bm.verts.new(p) for p in pts]
    b = [bm.verts.new(V(p) + V(offset)) for p in pts]
    faces = [bm.faces.new(a), bm.faces.new(list(reversed(b)))]
    for i in range(len(a)):
        j = (i + 1) % len(a)
        faces.append(bm.faces.new((a[j], a[i], b[i], b[j])))
    bmesh.ops.recalc_face_normals(bm, faces=faces)


# --- roofs ---------------------------------------------------------------------------------------
def slope_frame(e0, e1, r1, r0):
    """Local frame of a roof plane: origin e0, a along the eave, b up the slope, n out of the roof."""
    e0, e1, r1, r0 = V(e0), V(e1), V(r1), V(r0)
    if (e1 - e0).cross(r0 - e0).z < 0:
        e0, e1, r0, r1 = e1, e0, r1, r0
    a = (e1 - e0).normalized()
    up = r0 - e0
    b = (up - a * up.dot(a)).normalized()
    n = a.cross(b)
    length = (e1 - e0).length
    height = up.dot(b)
    u0, u1 = (r0 - e0).dot(a), (r1 - e0).dot(a)
    return e0, a, b, n, length, height, u0, u1


def tiles(mat, e0, e1, r1, r0, under="KayuTua"):
    """Overlapping rows of arched clay tiles on the plane eave e0-e1, ridge r0-r1 (r0 may equal r1)."""
    o, a, b, n, length, height, u0, u1 = slope_frame(e0, e1, r1, r0)
    tw = TILE / 20
    rows = max(1, round(height / 1.45))
    row = height / rows
    left = lambda s: u0 * s / height
    right = lambda s: length + (u1 - length) * s / height
    umin, umax = min(0.0, u0), max(length, u1)
    first = math.floor(umin / tw)
    profile = ((0.0, 0.02), (0.22, 0.34), (0.68, 0.34), (0.9, 0.02), (1.0, 0.02))
    point = lambda u, s, h: o + a * min(max(u, left(s)), right(s)) + b * s + n * h
    uv = lambda u, v: (min(max((u - umin) / TILE, 0.0), 1.0), min(v / 20, 1.0))
    for k in range(rows):
        s0, s1 = k * row, min(height, (k + 1) * row)
        for c in range(first, math.ceil(umax / tw)):
            for (f0, h0), (f1, h1) in zip(profile, profile[1:]):
                ua, ub = (c + f0) * tw, (c + f1) * tw
                lo0, lo1 = h0 + 0.24, h1 + 0.24  # the lower edge sits on the row below
                top = [point(ua, s0, lo0), point(ub, s0, lo1), point(ub, s1, h1), point(ua, s1, h0)]
                face(mat, top, [uv(ua, k + 0.02), uv(ub, k + 0.02), uv(ub, k + 0.98), uv(ua, k + 0.98)])
                lip = [point(ua, s0, lo0 - 0.3), point(ub, s0, lo1 - 0.3), point(ub, s0, lo1), point(ua, s0, lo0)]
                face(mat, lip, [uv(ua, k), uv(ub, k), uv(ub, k + 0.03), uv(ua, k + 0.03)])
    # boarding under the tiles
    corners = [point(0, 0, -0.08), point(length, 0, -0.08), point(u1, height, -0.08), point(u0, height, -0.08)]
    clean = [corners[i] for i in range(4) if i == 0 or (corners[i] - corners[i - 1]).length > 1e-3]
    solid(under, clean, -n * 0.22)


def sheet(mat, e0, e1, r1, r0):
    """Corrugated iron: a wavy strip, seen from both sides."""
    o, a, b, n, length, height, u0, u1 = slope_frame(e0, e1, r1, r0)
    steps = max(2, int(length / 0.35))
    for i in range(steps):
        ua, ub = length * i / steps, length * (i + 1) / steps
        ha, hb = 0.16 * math.sin(ua * 7.5), 0.16 * math.sin(ub * 7.5)
        ta = u0 + (u1 - u0) * i / steps
        tb = u0 + (u1 - u0) * (i + 1) / steps
        pts = [o + a * ua + n * ha, o + a * ub + n * hb, o + a * tb + b * height + n * hb, o + a * ta + b * height + n * ha]
        uvs = [(ua / TILE, 0), (ub / TILE, 0), (ub / TILE, height / TILE), (ua / TILE, height / TILE)]
        face(mat, pts, uvs)
        face(mat, [p - n * 0.09 for p in reversed(pts)], list(reversed(uvs)))


def caps(p0, p1, r=0.5):
    """Ridge and hip caps: a line of tapered half tiles."""
    p0, p1 = V(p0), V(p1)
    d = p1 - p0
    count = max(1, round(d.length / 1.5))
    for i in range(count):
        q0 = p0 + d * (i / count)
        q1 = p0 + d * ((i + 1.12) / count)
        rod("Wuwung", q0 + V(0, 0, 0.22), q1 + V(0, 0, 0.22), r, r * 0.82, 7)


def gable(mat, x0, x1, y0, y1, eave, ridge, axis="y", over=1.6, rake=1.2, wall=None, trim="Kayu",
          ends=(True, True), purlins=True):
    """Two tiled slopes over x0..x1, y0..y1. axis = ridge direction; rake = overhang past the gable ends."""
    def p(t, c, z):  # t along the ridge, c across it
        return V(c, t, z) if axis == "y" else V(t, c, z)

    t0, t1 = (y0, y1) if axis == "y" else (x0, x1)
    c0, c1 = (x0, x1) if axis == "y" else (y0, y1)
    mid, half = (c0 + c1) / 2, (c1 - c0) / 2
    slope = (ridge - eave) / half
    low = eave - slope * over
    b0, b1 = t0 - rake, t1 + rake
    for s in (-1, 1):
        ce = mid + s * (half + over)
        tiles(mat, p(b0, ce, low), p(b1, ce, low), p(b1, mid, ridge), p(b0, mid, ridge))
        beam(trim, p(b0, ce, low - 0.3), p(b1, ce, low - 0.3), 0.3, 0.6)
        for end, shown in zip((b0, b1), ends):
            if shown:
                beam(trim, p(end, ce, low - 0.2), p(end, mid, ridge - 0.2), 0.4, 0.75)
        t = t0 + 0.6
        while t < t1 - 0.3:  # rafter tails under the eaves
            beam("Kayu", p(t, mid + s * half, eave - 0.55), p(t, ce, low - 0.55), 0.3, 0.35)
            t += 2.2
    caps(p(b0 - 0.2, mid, ridge), p(b1 + 0.2, mid, ridge), 0.58)
    for end, shown, sign, d in ((t0, ends[0], -1, WALL_T), (t1, ends[1], 1, -WALL_T)):
        if not shown:
            continue
        if wall:
            solid(wall, [p(end, c0, eave - 0.45), p(end, c1, eave - 0.45), p(end, mid, ridge - 0.45)], p(d, 0, 0))
        if purlins:
            for c, z in ((c0, eave - 0.5), (mid - half / 2, eave + slope * half / 2 - 0.8), (mid, ridge - 1.0),
                         (mid + half / 2, eave + slope * half / 2 - 0.8), (c1, eave - 0.5)):
                beam("Kayu", p(end - sign * 0.2, c, z), p(end + sign * (rake - 0.1), c, z), 0.5, 0.5)


def hip(mat, x0, x1, y0, y1, eave, ridge, over=2.0, trim="KayuTua"):
    ex0, ex1, ey0, ey1 = x0 - over, x1 + over, y0 - over, y1 + over
    cy, half = (ey0 + ey1) / 2, (ey1 - ey0) / 2
    low = eave - (ridge - eave) * over / max(half - over, 1)
    low = max(low, eave - 1.4)
    r0, r1 = V(ex0 + half, cy, ridge), V(ex1 - half, cy, ridge)
    e = [V(ex0, ey0, low), V(ex1, ey0, low), V(ex1, ey1, low), V(ex0, ey1, low)]
    tiles(mat, e[2], e[3], r0, r1)
    tiles(mat, e[0], e[1], r1, r0)
    tiles(mat, e[1], e[2], r1, r1)
    tiles(mat, e[3], e[0], r0, r0)
    caps(r0, r1, 0.62)
    for r, corners in ((r0, (e[0], e[3])), (r1, (e[1], e[2]))):
        for c in corners:
            caps(c, r, 0.52)
    for i in range(4):
        beam(trim, e[i] + V(0, 0, -0.4), e[(i + 1) % 4] + V(0, 0, -0.4), 0.3, 0.7)
    x = x0 + 0.5
    while x <= x1 - 0.3:
        for y, ye in ((y0, ey0), (y1, ey1)):
            beam("Kayu", (x, y, eave - 0.4), (x, ye, low - 0.55), 0.3, 0.35)
        x += 2.0


# --- walls and openings ------------------------------------------------------------------------
def faces_of(x0, x1, y0, y1):
    return {"f": ("x", y1, 1), "b": ("x", y0, -1), "r": ("y", x1, 1), "l": ("y", x0, -1)}


def on(f, mat, u0, u1, n0, n1, z0, z1):
    """Box on a wall: u runs along it, n is the distance out of the outer face."""
    axis, plane, sign = f
    a, b = plane + sign * n0, plane + sign * n1
    if axis == "x":
        box(mat, u0, u1, min(a, b), max(a, b), z0, z1)
    else:
        box(mat, min(a, b), max(a, b), u0, u1, z0, z1)


def walls(mat, x0, x1, y0, y1, z0, z1, holes=None, low=None):
    holes = holes or {}
    for key, f in faces_of(x0, x1, y0, y1).items():
        u0, u1 = (x0, x1) if f[0] == "x" else (y0 + WALL_T, y1 - WALL_T)
        hs = holes.get(key, [])
        us = sorted({u0, u1, *[h[0] for h in hs], *[h[1] for h in hs]})
        zs = {z0, z1, *[h[2] for h in hs], *[h[3] for h in hs]}
        if low:
            zs.add(z0 + low[1])
        zs = sorted(zs)
        for i in range(len(us) - 1):
            for j in range(len(zs) - 1):
                a, b, c, d = us[i], us[i + 1], zs[j], zs[j + 1]
                mu, mz = (a + b) / 2, (c + d) / 2
                if any(h[0] < mu < h[1] and h[2] < mz < h[3] for h in hs):
                    continue
                on(f, low[0] if low and mz < z0 + low[1] else mat, a, b, -WALL_T, 0.0, c, d)


def hole(u, w, z0, z1):
    return (u - w / 2, u + w / 2, z0, z1)


def window(f, u, w, z0, z1, frame="KayuTua", cols=2, rows=3, sill="Semen"):
    h, t = w / 2, 0.32
    on(f, "Kaca", u - h, u + h, -0.4, -0.3, z0, z1)
    for i in range(1, cols):
        x = u - h + w * i / cols
        on(f, frame, x - 0.14, x + 0.14, -0.3, -0.06, z0, z1)
    for i in range(1, rows):
        z = z0 + (z1 - z0) * i / rows
        on(f, frame, u - h, u + h, -0.3, -0.12, z - 0.08, z + 0.08)
    on(f, frame, u - h - t, u - h + 0.2, -0.34, 0.22, z0 - t, z1 + t)
    on(f, frame, u + h - 0.2, u + h + t, -0.34, 0.22, z0 - t, z1 + t)
    on(f, frame, u - h + 0.2, u + h - 0.2, -0.34, 0.22, z1 - 0.15, z1 + t)
    on(f, frame, u - h + 0.2, u + h - 0.2, -0.34, 0.22, z0 - t, z0 + 0.15)
    if sill:
        on(f, sill, u - h - t - 0.25, u + h + t + 0.25, 0.0, 0.55, z0 - t - 0.3, z0 - t)


def door(f, u, w, z0, z1, leaf="Kayu", frame="KayuTua", double=True):
    h, t = w / 2, 0.38
    on(f, frame, u - h - t, u - h, -WALL_T, 0.22, z0, z1 + t)
    on(f, frame, u + h, u + h + t, -WALL_T, 0.22, z0, z1 + t)
    on(f, frame, u - h, u + h, -WALL_T, 0.22, z1, z1 + t)
    leaves = ((u - h, u - 0.05), (u + 0.05, u + h)) if double else ((u - h, u + h),)
    for a, b in leaves:
        on(f, leaf, a, b, -0.34, -0.14, z0, z1)
        for c, d in ((a + 0.35, b - 0.35),):
            on(f, leaf, c, d, -0.14, -0.02, z0 + 0.7, z0 + (z1 - z0) * 0.42)
            on(f, leaf, c, d, -0.14, -0.02, z0 + (z1 - z0) * 0.52, z1 - 0.6)
    for x in ((u - 0.4, u + 0.4) if double else (u + h - 0.6,)):
        on(f, "Logam", x - 0.11, x + 0.11, -0.14, 0.12, z0 + 3.8, z0 + 4.8)


def vents(f, u0, count, z, step=1.5, frame="KayuTua", w=0.85, h=1.35):
    """The row of small air holes (lubang angin) above windows and doors."""
    for i in range(count):
        a = u0 + i * step
        on(f, frame, a, a + w, -0.02, 0.14, z, z + h)
        on(f, "Gelap", a + 0.18, a + w - 0.18, 0.14, 0.17, z + 0.18, z + h - 0.18)


def louvre(f, u, w, z, h=1.5):
    on(f, "KayuTua", u - w / 2 - 0.32, u + w / 2 + 0.32, -0.3, 0.2, z, z + h)
    for i in range(3):
        on(f, "Gelap", u - w / 2, u + w / 2, 0.2, 0.23, z + 0.22 + i * 0.4, z + 0.42 + i * 0.4)


# --- yard details --------------------------------------------------------------------------------
def leaf(mat, base, yaw, rise, length, width):
    """A pointed leaf with a fold, seen from both sides."""
    base = V(base)
    d = V(math.cos(yaw) * math.cos(rise), math.sin(yaw) * math.cos(rise), math.sin(rise))
    side = V(-math.sin(yaw), math.cos(yaw), 0) * width / 2
    mid = base + d * length * 0.55
    tip = base + d * length - V(0, 0, length * 0.22)
    lift = V(0, 0, width * 0.14)
    for s in (1, -1):
        pts = [base, mid + side * s + lift, tip, mid]
        face(mat, pts)
        face(mat, [p - V(0, 0, 0.03) for p in reversed(pts)])


def pot(x, y, z, s=1.0, kind="leaf"):
    cyl("Pot", x, y, z, z + 1.3 * s, 0.55 * s, 0.82 * s)
    cyl("Pot", x, y, z + 1.3 * s, z + 1.55 * s, 0.95 * s)
    top = z + 1.5 * s
    mat = "DaunMerah" if kind == "keladi" else "Daun"
    big = kind in ("monstera", "keladi", "palm")
    for i in range(9 if big else 7):
        yaw = i * 2.4 + x
        rise = 0.5 + 0.55 * (i % 3) / 2
        if big:
            rod("Daun", (x, y, top), (x + math.cos(yaw) * 0.5 * s, y + math.sin(yaw) * 0.5 * s, top + (1 + i % 3 * 0.6) * s), 0.07)
            start = (x + math.cos(yaw) * 0.5 * s, y + math.sin(yaw) * 0.5 * s, top + (0.8 + i % 3 * 0.6) * s)
            leaf(mat, start, yaw, 0.25, 1.9 * s, 0.5 * s if kind == "palm" else 1.2 * s)
        else:
            leaf("DaunMuda" if i % 2 else "Daun", (x, y, top), yaw, rise, 1.7 * s, 0.6 * s)
    if kind == "flower":
        for i in range(5):
            blob("Bunga" if x % 2 > 1 else "BungaKuning", x + math.cos(i * 1.3) * 0.5 * s,
                 y + math.sin(i * 1.3) * 0.5 * s, top + (1.0 + 0.2 * (i % 2)) * s, 0.28 * s)


def grass(x, y, z=0.0, s=1.0):
    for i in range(7):
        leaf("DaunMuda", (x + RNG.uniform(-0.4, 0.4), y + RNG.uniform(-0.4, 0.4), z), i * 0.9,
             RNG.uniform(0.9, 1.3), RNG.uniform(0.8, 1.6) * s, 0.22 * s)


def banana(x, y, s=1.0):
    cyl("DaunMuda", x, y, 0, 6.2 * s, 0.55 * s, 0.3 * s, 8)
    for i in range(8):
        yaw = i * 2.37
        leaf("Daun" if i % 2 else "DaunMuda", (x, y, (5.0 + 0.3 * i) * s), yaw, 0.55 + 0.1 * (i % 3), 5.6 * s, 3.0 * s)
    leaf("DaunMuda", (x, y, 6.2 * s), 0.6, 1.35, 3.6 * s, 1.2 * s)
    for i in range(5):
        leaf("Daun", (x - 1.2 * s, y + 0.4, 0), i * 1.3, 1.0, 2.2 * s, 0.8 * s)


def bench(x0, x1, y, z, back=True):
    box("Kayu", x0, x1, y - 0.85, y + 0.85, z + 1.55, z + 1.85)
    for x in (x0 + 0.35, x1 - 0.35):
        for dy in (-0.65, 0.65):
            box("KayuTua", x - 0.17, x + 0.17, y + dy - 0.17, y + dy + 0.17, z, z + 1.55)
        if back:
            box("KayuTua", x - 0.17, x + 0.17, y - 0.85, y - 0.55, z + 1.85, z + 3.7)
    if back:
        box("Kayu", x0, x1, y - 0.82, y - 0.62, z + 3.3, z + 3.75)
        x = x0 + 0.8
        while x < x1 - 0.7:
            box("Kayu", x, x + 0.22, y - 0.8, y - 0.64, z + 1.85, z + 3.3)
            x += 0.65
    else:
        box("KayuTua", x0 + 0.3, x1 - 0.3, y - 0.12, y + 0.12, z + 0.7, z + 0.95)


def logs(x0, x1, y0, y1, z=0.0, layers=4):
    """A stack of firewood with the cut ends facing front and back."""
    r = 0.46
    for row in range(layers):
        x = x0 + r + row * r * 0.9
        while x <= x1 - r - row * r * 0.9:
            h = z + r + row * r * 1.7
            dy = RNG.uniform(-0.25, 0.25)
            rod("KayuTua", (x, y0 + dy, h), (x, y1 + dy, h), r, seg=7)
            for y in (y0 + dy - 0.05, y1 + dy + 0.05):
                rod("KayuPotong", (x, y - 0.04, h), (x, y + 0.04, h), r * 0.72, seg=7)
            x += r * 1.95


def stones(x0, x1, y0, y1, count):
    """Flat stepping stones."""
    for _ in range(count):
        x, y = RNG.uniform(x0, x1), RNG.uniform(y0, y1)
        cyl("Semen", x, y, 0, 0.14 + RNG.uniform(0, 0.08), RNG.uniform(0.5, 0.9), seg=6)


def brace(x, y, z, dx):
    beam("Kayu", (x, y, z - 1.8), (x + dx, y, z), 0.35, 0.35)


# --- A: rumah panggung tua, lime-washed walls, blue timber (refs/a.jpg) --------------------------
def house_a():
    fl, top = 3.2, 13.6
    mx0, mx1, my0, my1 = -12, 3, -12, 6  # main block, gable to the front
    wx1, wy0, wy1 = 14, -12, -2  # wing to the right, set back
    for x, y in [(x, y) for x in (-11.4, -6.4, -1.4, 2.4) for y in (5.4, -0.5, -6, -11.4)] + [
        (x, y) for x in (8.4, 13.4) for y in (-2.6, -11.4)]:
        box("Batu", x - 0.75, x + 0.75, y - 0.75, y + 0.75, 0, 1.3)
        box("KayuTua", x - 0.45, x + 0.45, y - 0.45, y + 0.45, 1.3, fl - 0.6)
    box("Biru", mx0 - 0.3, mx1 + 0.3, my0 - 0.3, my1 + 0.3, fl - 0.7, fl)
    box("Biru", mx1 + 0.3, wx1 + 0.3, wy0 - 0.3, wy1 + 0.3, fl - 0.7, fl)
    w = (fl + 3.4, fl + 7.8)
    walls("TembokPutih", mx0, mx1, my0, my1, fl, top, holes={
        "f": [hole(-9.0, 2.6, *w), hole(-4.2, 5.0, fl, fl + 9.0), hole(0.7, 3.2, fl + 3.0, fl + 8.2)],
        "r": [hole(2.4, 4.8, fl + 3.0, fl + 8.2)], "l": [hole(-4, 3.4, *w)], "b": [hole(-4.5, 3.4, *w)],
    })
    walls("TembokPutih", mx1 - WALL_T, wx1, wy0, wy1, fl, top, holes={
        "f": [hole(8.6, 3.4, *w)], "r": [hole(-7, 3.4, *w)], "b": [hole(8.6, 3.4, *w)]})
    m = faces_of(mx0, mx1, my0, my1)
    wing = faces_of(mx1, wx1, wy0, wy1)
    window(m["f"], -9.0, 2.6, *w, frame="Biru", cols=2)
    door(m["f"], -4.2, 5.0, fl, fl + 9.0, leaf="Biru", frame="Biru")
    window(m["f"], 0.7, 3.2, fl + 3.0, fl + 8.2, frame="Biru", cols=3)
    window(m["r"], 2.4, 4.8, fl + 3.0, fl + 8.2, frame="Biru", cols=4)
    for f, u in ((m["l"], -4), (m["b"], -4.5), (wing["f"], 8.6), (wing["r"], -7), (wing["b"], 8.6)):
        window(f, u, 3.4, *w, frame="Biru")
    # blue timber posts and rails on the lime wash
    for u in (mx0 + 0.25, -7.0, -1.4, mx1 - 0.25):
        on(m["f"], "Biru", u - 0.3, u + 0.3, 0.0, 0.14, fl, top)
    for u in (my0 + 0.3, -1.8, my1 - 0.3):
        on(m["r"], "Biru", u - 0.3, u + 0.3, 0.0, 0.14, fl, top)
    on(wing["f"], "Biru", wx1 - 0.55, wx1, 0.0, 0.14, fl, top)
    on(wing["r"], "Biru", wy1 - 0.55, wy1, 0.0, 0.14, fl, top)
    on(m["f"], "Biru", mx0, mx1, 0.0, 0.18, top - 0.6, top)
    on(m["f"], "Biru", mx0, -7.0, 0.0, 0.14, fl + 2.5, fl + 2.9)
    on(m["f"], "Biru", -1.4, mx1, 0.0, 0.14, fl + 2.4, fl + 2.8)
    # main roof: front gable
    gable("GentengCoklat", mx0, mx1, my0, my1, top, top + 7.2, axis="y", over=2.0, rake=2.0, wall="TembokPutih")
    on(m["f"], "Biru", -4.8, -4.2, -0.02, 0.2, top, top + 6.2)
    for u, s in ((-7.2, 1), (-1.8, -1)):  # triangular vents
        solid("Gelap", [(u - s * 0.8, my1 + 0.02, top + 1.9), (u + s * 0.7, my1 + 0.02, top + 1.0),
                        (u + s * 0.7, my1 + 0.02, top + 2.8)], (0, 0.12, 0))
    gable("GentengCoklat", -1, wx1, wy0, wy1, top, top + 5.4, axis="x", over=1.8, rake=1.6,
          wall="TembokPutih", ends=(False, True))
    # tiled awnings over the front and on the wing end
    tiles("GentengCoklat", (mx0 - 0.6, my1 + 3.2, top - 1.9), (mx1 + 0.4, my1 + 3.2, top - 1.9),
          (mx1 + 0.4, my1 + 0.1, top - 0.2), (mx0 - 0.6, my1 + 0.1, top - 0.2))
    beam("Biru", (mx0 - 0.6, my1 + 3.2, top - 2.2), (mx1 + 0.4, my1 + 3.2, top - 2.2), 0.3, 0.6)
    for x in (mx0 + 0.3, -1.4, mx1 - 0.3):
        beam("Kayu", (x, my1, top - 3.9), (x, my1 + 2.6, top - 2.0), 0.4, 0.4)
    tiles("GentengCoklat", (wx1 + 2.4, -10, fl + 8.7), (wx1 + 2.4, -4, fl + 8.7), (wx1, -4, fl + 10.0), (wx1, -10, fl + 10.0))
    for y in (-9.4, -4.6):
        beam("Kayu", (wx1, y, fl + 7.4), (wx1 + 2.0, y, fl + 8.6), 0.35, 0.35)
    # plank deck and step
    for i in range(6):
        box("Plank", -8.4, 2.6, my1 + i * 0.75, my1 + i * 0.75 + 0.68, fl - 0.35, fl)
    for x in (-8.0, -2.8, 2.2):
        box("Batu", x - 0.45, x + 0.45, my1 + 3.6, my1 + 4.5, 0, 0.7)
        box("KayuTua", x - 0.28, x + 0.28, my1 + 3.75, my1 + 4.35, 0.7, fl - 0.35)
    box("Plank", -7.0, -1.0, my1 + 4.7, my1 + 6.2, 1.35, 1.7)
    for x in (-6.6, -1.4):
        box("KayuTua", x - 0.25, x + 0.25, my1 + 4.9, my1 + 6.0, 0, 1.35)
    logs(-13.6, -8.6, my1 + 0.8, my1 + 3.8, layers=4)
    pot(10.5, 4.0, 0, 0.0001)
    for i in range(14):
        leaf("Daun" if i % 2 else "DaunMuda", (9.8, 4.2, 0.6 + 0.1 * (i % 4)), i * 2.4, 0.4 + 0.2 * (i % 4), 2.6, 1.0)
    for x, y in ((-13.8, 6.2), (6.5, 6.0), (13.0, 1.0), (-2.0, 12.6)):
        grass(x, y)


# --- B: green house with a brick gable, round columns and a pink kiosk (refs/b.jpg) --------------
def house_b():
    fl, top = 1.4, 12.8
    x0, x1, y0, y1, front = -13, 5, -10, 2, 8.6
    box("Semen", x0 - 0.3, x1 + 0.3, y0 - 0.3, y1 + 0.3, 0, fl - 0.1)
    box("Semen", x0 + 0.3, x1 - 0.3, y1 + 0.3, 9.8, 0, fl - 0.25)
    box("TegelKrem", x0 + 0.2, x1 - 0.2, y1, 9.9, fl - 0.25, fl)
    box("TegelKrem", -8.0, 0.4, 9.9, 11.0, 0, fl * 0.66)
    box("TegelKrem", -8.0, 0.4, 11.0, 12.0, 0, fl * 0.33)
    w = (fl + 2.8, fl + 8.0)
    walls("TembokHijau", x0, x1, y0, y1, fl, top, holes={
        "f": [hole(-9.6, 3.0, *w), hole(-5.0, 2.0, *w), hole(-1.2, 4.6, fl, fl + 9.0), hole(3.2, 2.0, *w)],
        "l": [hole(-4, 3.4, *w)], "b": [hole(-8, 3.4, *w), hole(0, 3.4, *w)],
    })
    f = faces_of(x0, x1, y0, y1)
    window(f["f"], -9.6, 3.0, *w, frame="Kuning", cols=2, rows=1)
    window(f["f"], -5.0, 2.0, *w, frame="Kuning", cols=1, rows=1)
    door(f["f"], -1.2, 4.6, fl, fl + 9.0, leaf="Kuning", frame="Kuning", double=False)
    window(f["f"], 3.2, 2.0, *w, frame="Kuning", cols=1, rows=1)
    window(f["l"], -4, 3.4, *w, frame="Kuning")
    for u in (-8, 0):
        window(f["b"], u, 3.4, *w, frame="Kuning")
    vents(f["f"], -10.8, 2, fl + 9.5, frame="Kuning", h=1.3, w=0.75, step=1.3)
    vents(f["f"], -5.6, 2, fl + 9.5, frame="Kuning", h=1.3, w=0.75, step=1.3)
    vents(f["f"], -3.2, 3, fl + 9.9, frame="Kuning", h=1.1, w=0.75, step=1.6)
    vents(f["f"], 2.0, 2, fl + 9.5, frame="Kuning", h=1.3, w=0.75, step=1.6)
    cx, half = (x0 + x1) / 2, (x1 - x0) / 2
    gable("GentengMerah", x0, x1, y0, front, top, top + 8.0, axis="y", over=2.4, rake=1.8,
          wall="Bata", ends=(False, True))
    solid("TembokHijau", [(x0, y0, top - 0.45), (x1, y0, top - 0.45), (cx, y0, top + 7.5)], (0, WALL_T, 0))
    # brick band over the porch with a stepped white arch
    spring, arch = top - 2.3, 2.1
    xa, xb = -10.4, 2.4
    z_at = lambda x: spring + (arch * math.sin(math.pi * (x - xa - 2) / (xb - xa - 4)) if xa + 2 < x < xb - 2 else 0)
    n = 40
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        z0, z1 = z_at(a), z_at(b)
        solid("Bata", [(a, front - 0.5, z0), (b, front - 0.5, z1), (b, front - 0.5, top - 0.4), (a, front - 0.5, top - 0.4)], (0, 0.5, 0))
        beam("Putih", (a, front + 0.1, z0), (b, front + 0.1, z1), 0.55, 0.65)
    beam("Putih", (x0 - 0.2, front + 0.1, spring - 0.45), (xa + 2, front + 0.1, spring - 0.45), 0.6, 0.4)
    beam("Putih", (xb - 2, front + 0.1, spring - 0.45), (x1 + 0.2, front + 0.1, spring - 0.45), 0.6, 0.4)
    for x in (-10.8, 2.8):
        box("Merah", x - 1.1, x + 1.1, 6.8, 9.0, fl, fl + 0.45)
        box("Hijau", x - 0.9, x + 0.9, 7.0, 8.8, fl + 0.45, fl + 2.3)
        box("Merah", x - 1.05, x + 1.05, 6.85, 8.95, fl + 2.3, fl + 2.6)
        cyl("Merah", x, 7.9, fl + 2.6, fl + 3.1, 0.85)
        cyl("Putih", x, 7.9, fl + 3.1, spring - 1.7, 0.66, 0.6, 14)
        for z, r in ((spring - 1.7, 0.82), (spring - 1.25, 0.95)):
            cyl("Merah", x, 7.9, z, z + 0.4, r)
        box("Merah", x - 1.0, x + 1.0, 6.9, 8.9, spring - 0.85, spring - 0.35)
    # kiosk (warung kecil) on the right
    kx0, kx1, ky0, ky1, kt = x1, 13.6, -6, 3.4, 10.0
    box("Semen", kx0, kx1 + 0.4, ky0 - 0.4, ky1 + 0.4, 0, 0.7)
    walls("TembokPink", kx0, kx1, ky0, ky1, 0.7, kt, holes={
        "f": [hole(7.0, 2.6, 0.7, 8.6), hole(10.8, 4.4, 3.8, 8.4)], "r": [hole(-1.4, 2.0, 4.0, 7.8)]})
    k = faces_of(kx0, kx1, ky0, ky1)
    window(k["r"], -1.4, 2.0, 4.0, 7.8, cols=1, rows=1, sill=None)
    on(k["f"], "KayuTua", 5.6, 5.95, -0.3, 0.14, 0.7, 8.9)
    on(k["f"], "KayuTua", 8.05, 8.4, -0.3, 0.14, 0.7, 8.9)
    on(k["f"], "Kayu", 6.1, 6.35, -2.2, -0.1, 0.7, 8.5)  # door leaf swung in
    on(k["f"], "Gelap", 5.9, 13.3, -2.6, -2.5, 0.7, 9.4)
    on(k["f"], "Plank", 8.4, 13.2, -0.5, 1.0, 3.4, 3.85)
    for u in (8.8, 12.6):
        beam("KayuTua", (u, ky1, 2.3), (u, ky1 + 0.9, 3.4), 0.3, 0.3)
    on(k["f"], "KayuTua", 8.6, 13.0, -0.05, 0.1, 8.5, 8.75)
    for col, mat in enumerate(("Kuning", "Merah", "DaunMuda", "Tangki", "Biru")):
        for i in range(2 + col % 2):
            u = 9.0 + col * 0.8
            on(k["f"], mat, u, u + 0.62, 0.0, 0.14, 7.5 - i * 0.95, 8.35 - i * 0.95)
    on(k["f"], "Logam", 8.6, 10.6, -0.2, 0.7, 3.85, 5.9)
    on(k["f"], "Toples", 8.8, 10.4, 0.7, 0.74, 4.1, 5.6)
    cyl("Toples", 11.3, ky1 + 0.3, 3.85, 5.2, 0.45)
    cyl("Merah", 11.3, ky1 + 0.3, 5.2, 5.45, 0.4)
    for i, mat in enumerate(("Gelap", "Putih", "Biru")):
        x = 12.05 + i * 0.45
        cyl(mat, x, ky1 + 0.35, 3.85, 5.3, 0.2)
        cyl("Merah", x, ky1 + 0.35, 5.3, 5.75, 0.09)
    mid = (ky0 + ky1) / 2
    sheet("SengAbu", (kx0, ky1 + 1.6, kt - 0.4), (kx1 + 0.9, ky1 + 1.6, kt - 0.4), (kx1 + 0.9, mid, kt + 2.6), (kx0, mid, kt + 2.6))
    sheet("SengAbu", (kx0, ky0 - 1.0, kt - 0.2), (kx1 + 0.9, ky0 - 1.0, kt - 0.2), (kx1 + 0.9, mid, kt + 2.6), (kx0, mid, kt + 2.6))
    solid("TembokPink", [(kx1, ky0, kt), (kx1, ky1, kt), (kx1, mid, kt + 2.4)], (-WALL_T, 0, 0))
    beam("KayuTua", (kx0, ky1 + 1.55, kt - 0.7), (kx1 + 0.9, ky1 + 1.55, kt - 0.7), 0.3, 0.45)
    for x, y, z, s, kind in ((-13.6, 9.6, 0, 1.15, "palm"), (-13.8, 12.0, 0, 1.0, "keladi"), (-11.6, 12.8, 0, 0.8, "flower"),
                             (-9.4, 9.4, fl, 0.7, "leaf"), (-8.2, 3.6, fl, 1.0, "palm"), (-6.4, 3.4, fl, 0.8, "leaf"),
                             (3.8, 9.2, fl, 0.9, "leaf"), (1.2, 12.9, 0, 0.95, "palm"), (3.4, 12.6, 0, 0.8, "flower"),
                             (0.6, 9.3, fl, 0.55, "flower")):
        pot(x, y, z, s, kind)
    for x, y in ((-14.6, 7.0), (-6.0, 13.4), (6.0, 6.0), (14.6, 4.6), (10.0, 5.0), (5.4, 11.0)):
        grass(x, y)


# --- C: white house, two red gables, stone-footed columns, glossy red porch (refs/c.jpg) ---------
def house_c():
    fl, top = 1.8, 13.0
    x0, x1, y0, y1 = -11, 12, -12, 2
    box("Semen", x0 - 0.3, x1 + 0.3, y0 - 0.3, y1 + 0.3, 0, fl - 0.05)
    box("Semen", -12.8, 3.6, y1, 9.8, 0, fl - 0.2)
    box("TegelMerah", -12.9, 3.7, y1, 9.9, fl - 0.2, fl)
    box("TegelMerah", -9.6, 0.2, 9.9, 11.0, 0, fl * 0.66)
    box("TegelMerah", -9.6, 0.2, 11.0, 12.1, 0, fl * 0.33)
    box("Semen", 3.7, 11.5, y1, 4.6, 0, fl - 0.2)
    box("TegelMerah", 3.7, 11.6, y1, 4.7, fl - 0.2, fl)
    box("Semen", 4.0, 7.6, 4.7, 5.9, 0, fl * 0.45)
    w = (fl + 2.6, fl + 8.6)
    walls("TembokPutih", x0, x1, y0, y1, fl, top, low=("TembokAbu", 2.6), holes={
        "f": [hole(-7.6, 2.6, *w), hole(-3.4, 2.6, *w), hole(5.4, 4.6, fl, fl + 9.0), hole(9.4, 2.4, fl + 2.6, fl + 9.0)],
        "r": [hole(-8.6, 2.8, *w), hole(-2.4, 2.8, *w)], "l": [hole(-5, 3.2, *w)], "b": [hole(-5, 3.2, *w), hole(6, 3.2, *w)],
    })
    f = faces_of(x0, x1, y0, y1)
    for u in (-7.6, -3.4):
        window(f["f"], u, 2.6, *w, sill=None)
    door(f["f"], 5.4, 4.6, fl, fl + 9.0, double=False)
    window(f["f"], 9.4, 2.4, fl + 2.6, fl + 9.0, sill=None)
    for u in (-8.6, -2.4):
        window(f["r"], u, 2.8, *w)
        vents(f["r"], u - 1.5, 3, fl + 9.5, step=1.05, w=0.7)
    window(f["l"], -5, 3.2, *w)
    for u in (-5, 6):
        window(f["b"], u, 3.2, *w)
    vents(f["f"], -9.2, 4, fl + 9.5, step=2.0)
    vents(f["f"], 3.3, 4, fl + 9.7, step=2.0, h=1.25)
    gable("GentengMerah", x0, x1, y0, y1, top, top + 8.0, axis="y", over=2.0, rake=1.6, wall="TembokPutih", trim="Merah")
    gable("GentengMerah", -12.0, 3.0, y1, 9.0, top + 0.7, top + 6.6, axis="y", over=2.2, rake=1.8,
          wall="TembokPutih", trim="Merah", ends=(False, True))
    box("Putih", -11.6, 2.6, 8.4, 9.3, top - 0.9, top + 0.3)
    for x in (-10.8, 1.8):
        box("Batu", x - 1.15, x + 1.15, 7.7, 10.0, fl, fl + 3.6)
        box("Putih", x - 1.35, x + 1.35, 7.5, 10.2, fl + 3.6, fl + 4.2)
        box("Putih", x - 0.72, x + 0.72, 8.15, 9.55, fl + 4.2, top - 1.5)
        box("Putih", x - 0.95, x + 0.95, 7.9, 9.8, top - 1.5, top - 0.9)
        beam("Putih", (x, y1, top - 0.3), (x, 8.6, top - 0.3), 0.8, 1.1)
    bench(-8.8, -1.8, 3.6, fl)
    beam("KayuTua", (11.4, 3.9, fl + 2.0), (11.0, 2.4, fl + 7.6), 0.28, 0.28)  # broom
    cyl("Sapu", 11.45, 4.0, fl, fl + 2.1, 0.95, 0.25, 8)
    cyl("Merah", 11.45, 4.0, fl + 1.7, fl + 2.0, 0.42)
    for x, y, z, s, kind in ((-13.8, 9.4, 0, 1.25, "keladi"), (-12.2, 11.4, 0, 0.85, "leaf"), (1.6, 11.8, 0, 0.9, "leaf"),
                             (4.2, 11.0, 0, 1.3, "monstera"), (13.4, 4.4, 0, 1.2, "leaf")):
        pot(x, y, z, s, kind)
    stones(-9.0, -0.5, 12.6, 14.6, 9)
    for x, y in ((-14.6, 6.0), (14.0, -3.0), (-6.0, 14.8), (7.0, 10.0), (12.4, 6.6)):
        grass(x, y)


# --- D: unplastered brick, concrete frame and canopy, lean-to, water tank (refs/d.jpg) -----------
def house_d():
    fl, top = 1.4, 13.6
    x0, x1, y0, y1 = -11, 10, -10, 4
    box("Semen", x0 - 0.4, x1 + 0.4, y0 - 0.4, y1 + 0.4, 0, fl)
    box("Semen", -8.4, 6.6, y1 + 0.4, 11.0, 0, fl - 0.15)
    w = (fl + 2.4, fl + 8.6)
    walls("Bata", x0, x1, y0, y1, fl, top, holes={
        "f": [hole(-8.6, 1.7, *w), hole(-4.4, 1.7, *w), hole(0.6, 5.0, fl, fl + 9.0), hole(6.0, 2.2, *w)],
        "r": [hole(-3.0, 3.4, fl + 3.0, fl + 8.6)], "l": [hole(-3, 3.0, *w)], "b": [hole(-5, 3.0, *w), hole(4, 3.0, *w)],
    })
    f = faces_of(x0, x1, y0, y1)
    for u in (-8.6, -4.4):
        window(f["f"], u, 1.7, *w, cols=1, rows=1)
    door(f["f"], 0.6, 5.0, fl, fl + 9.0)
    window(f["f"], 6.0, 2.2, *w, cols=1, rows=1)
    window(f["r"], -3.0, 3.4, fl + 3.0, fl + 8.6, cols=2, rows=1)
    window(f["l"], -3, 3.0, *w)
    for u in (-5, 4):
        window(f["b"], u, 3.0, *w)
    for u, wide in ((-8.6, 2.2), (-4.4, 2.2), (6.0, 2.6)):
        vents(f["f"], u - wide / 2, 2, fl + 9.2, step=wide / 2 + 0.1, w=wide / 2 - 0.05, h=0.8)
    vents(f["f"], -2.0, 3, fl + 9.8, step=1.75, w=1.6, h=0.8)
    vents(f["r"], -4.4, 2, fl + 9.4, step=1.5, w=1.35, h=0.9)
    # concrete ring beams and columns
    for key in ("f", "r", "l", "b"):
        a, b = (x0, x1) if f[key][0] == "x" else (y0, y1)
        on(f[key], "Semen", a, b, -0.02, 0.22, top - 2.0, top - 1.2)
        for u in (a + 0.45, b - 0.45):
            on(f[key], "Semen", u - 0.45, u + 0.45, -0.02, 0.28, fl, top)
    on(f["r"], "Semen", -7.2, -6.5, -0.02, 0.22, fl, top - 1.2)
    for u in (-6.6, 8.6):
        on(f["f"], "Semen", u - 0.3, u + 0.3, -0.02, 0.22, fl, top - 1.2)
    hip("GentengCoklat", x0, x1, y0, y1, top, top + 7.0, over=2.6)
    box("Semen", -9.0, 7.2, y1, 11.0, fl + 9.9, fl + 10.9)
    for x in (-7.6, 5.8):
        box("Semen", x - 0.6, x + 0.6, 9.2, 10.4, fl - 0.15, fl + 9.9)
    # lean-to on the left with firewood
    sheet("SengAbu", (-18.4, -4.0, 7.2), (-18.4, 8.2, 7.2), (-11.0, 7.4, 11.6), (-11.0, -4.0, 11.6))
    for y in (-3.4, 7.4):
        box("Batu", -18.4, -17.2, y - 0.6, y + 0.6, 0, 0.7)
        box("Kayu", -18.1, -17.5, y - 0.3, y + 0.3, 0.7, 7.2)
        brace(-17.8, y, 7.2, 1.8)
    beam("Kayu", (-17.8, -4.0, 7.0), (-17.8, 8.0, 7.0), 0.5, 0.5)
    logs(-17.0, -11.4, 1.8, 5.4, layers=6)
    for x in (-13.0, -12.0):
        beam("Kayu", (x, 7.0, 0), (x - 0.4, 5.8, 4.8), 0.6, 0.3)
    # water tank on a braced stand, with a small awning behind
    tx0, tx1, ty0, ty1 = 11.6, 16.4, -4.6, 0.2
    for x in (tx0 + 0.3, tx1 - 0.3):
        for y in (ty0 + 0.3, ty1 - 0.3):
            box("KayuTua", x - 0.3, x + 0.3, y - 0.3, y + 0.3, 0, 6.2)
        beam("Kayu", (x, ty0 + 0.3, 1.0), (x, ty1 - 0.3, 5.4), 0.25, 0.3)
        beam("Kayu", (x, ty0 + 0.3, 5.4), (x, ty1 - 0.3, 1.0), 0.25, 0.3)
    for y in (ty0 + 0.3, ty1 - 0.3):
        beam("Kayu", (tx0 + 0.3, y, 1.0), (tx1 - 0.3, y, 5.4), 0.25, 0.3)
        beam("Kayu", (tx0 + 0.3, y, 5.4), (tx1 - 0.3, y, 1.0), 0.25, 0.3)
    box("Plank", tx0 - 0.3, tx1 + 0.3, ty0 - 0.3, ty1 + 0.3, 6.2, 6.7)
    cx, cy = (tx0 + tx1) / 2, (ty0 + ty1) / 2
    cyl("Tangki", cx, cy, 6.7, 12.0, 2.3, seg=14)
    for z in (8.4, 10.2):
        cyl("Tangki", cx, cy, z, z + 0.25, 2.42, seg=14)
    cyl("Tangki", cx, cy, 12.0, 12.7, 2.3, 1.3, 14)
    cyl("Tangki", cx, cy, 12.7, 13.2, 0.95, seg=12)
    rod("Logam", (cx, ty1 - 0.05, 7.2), (cx, ty1 + 0.9, 7.2), 0.22)
    sheet("SengAbu", (14.6, -11.4, 10.0), (14.6, -5.6, 10.0), (10.0, -5.6, 12.0), (10.0, -11.4, 12.0))
    for y in (-10.8, -6.2):
        box("Kayu", 13.7, 14.3, y - 0.3, y + 0.3, 0, 10.0)
    banana(13.4, 6.2, 0.95)
    for x, y in ((-16.6, 9.6), (-11.0, 10.0), (8.0, 12.0), (11.0, 8.6), (15.6, 3.0), (-3.0, 12.4), (16.8, -6.0)):
        grass(x, y)


# --- E: blue warung house with a rusty red awning (refs/e.jpg) -----------------------------------
def house_e():
    fl, top = 1.8, 15.0
    x0, x1, y0, y1 = -13, 11, -9, 2
    box("Semen", x0 - 0.3, x1 + 0.3, y0 - 0.3, y1 + 0.3, 0, fl - 0.05)
    box("Semen", -15.4, 12.6, y1, 9.8, 0, fl - 0.2)
    box("TegelMotif", -15.5, 12.7, y1, 9.9, fl - 0.2, fl)
    walls("TembokBiru", x0, x1, y0, y1, fl, top, holes={
        "f": [hole(-8.4, 4.6, fl + 2.8, fl + 8.4), hole(-1.2, 4.6, fl, fl + 9.0), hole(6.2, 6.2, fl + 2.8, fl + 8.6)],
        "r": [hole(-3.2, 3.2, fl + 2.8, fl + 8.4)], "l": [hole(-3.5, 3.2, fl + 2.8, fl + 8.4)],
        "b": [hole(-6, 3.2, fl + 2.8, fl + 8.4), hole(4, 3.2, fl + 2.8, fl + 8.4)],
    })
    f = faces_of(x0, x1, y0, y1)
    window(f["f"], -8.4, 4.6, fl + 2.8, fl + 8.4, cols=4, sill=None)
    louvre(f["f"], -8.4, 4.6, fl + 8.9)
    door(f["f"], -1.2, 4.6, fl, fl + 9.0, double=False)
    louvre(f["f"], -1.2, 4.6, fl + 9.5, 1.3)
    for key, u in (("r", -3.2), ("l", -3.5), ("b", -6), ("b", 4)):
        window(f[key], u, 3.2, fl + 2.8, fl + 8.4, sill=None)
        louvre(f[key], u, 3.2, fl + 8.9)
    # warung window: shutters open both sides, goods on shelves, a counter
    g = f["f"]
    on(g, "Gelap", 3.1, 9.3, -1.8, -1.7, fl + 2.8, fl + 8.6)
    for u in (3.1, 9.3):
        on(g, "KayuTua", u - 0.2, u + 0.2, -0.3, 0.2, fl + 2.6, fl + 8.8)
    for a, b in ((1.0, 2.9), (9.5, 11.2)):
        on(g, "Kayu", a, b, 0.02, 0.22, fl + 2.6, fl + 8.8)
        on(g, "KayuTua", a + 0.3, b - 0.3, 0.22, 0.3, fl + 3.2, fl + 5.4)
        on(g, "KayuTua", a + 0.3, b - 0.3, 0.22, 0.3, fl + 6.0, fl + 8.2)
    solid("Kayu", [(2.7, y1, fl + 8.9), (9.7, y1, fl + 8.9), (9.7, y1 + 1.8, fl + 8.3), (2.7, y1 + 1.8, fl + 8.3)], (0, 0, 0.22))
    on(g, "Plank", 2.8, 9.8, -0.5, 1.2, fl + 2.4, fl + 2.85)
    for u in (3.4, 9.0):
        beam("KayuTua", (u, y1, fl + 1.2), (u, y1 + 1.1, fl + 2.4), 0.3, 0.3)
    for z in (fl + 4.6, fl + 6.3):
        on(g, "KayuTua", 3.3, 9.1, -1.6, -0.6, z, z + 0.2)
        for i in range(10):
            u = 3.5 + i * 0.56
            cyl(("Merah", "Toples", "Kuning", "DaunMuda", "Biru")[(i + int(z)) % 5], u, y1 - 1.0, z + 0.2, z + 1.1, 0.24, seg=8)
    for u in (4.0, 5.3, 6.6):
        cyl("Toples", u, y1 + 0.4, fl + 2.85, fl + 4.2, 0.5)
        cyl("Merah", u, y1 + 0.4, fl + 4.2, fl + 4.5, 0.42)
    for i, u in enumerate((3.5, 4.3, 5.1, 7.5, 8.3)):
        for k in range(3):
            mat = ("Biru", "Merah", "Kuning", "DaunMuda", "Merah")[(i + k // 2) % 5]
            on(g, mat, u, u + 0.6, 0.25, 0.38, fl + 7.3 - k * 0.85, fl + 8.05 - k * 0.85)
    for i in range(8):
        cyl(("Tangki", "Putih", "Merah", "Biru")[i % 4], 7.4 + (i % 4) * 0.5, y1 + 0.3, fl + 2.85 + (i // 4) * 0.9,
            fl + 3.65 + (i // 4) * 0.9, 0.2, seg=8)
    hip("GentengCoklat", x0, x1, y0, y1, top, top + 7.0, over=2.4)
    # rusty awning on braced posts
    sheet("SengMerah", (-17.0, 11.2, fl + 10.4), (13.6, 11.2, fl + 10.4), (12.8, y1, fl + 12.2), (-15.6, y1, fl + 12.2))
    beam("KayuTua", (-16.6, 9.2, fl + 10.3), (13.2, 9.2, fl + 10.3), 0.5, 0.5)
    for x in (-15.0, -5.2, 2.0, 12.0):
        box("Kayu", x - 0.35, x + 0.35, 8.85, 9.55, fl, fl + 10.1)
        for dx in (-1.8, 1.8):
            brace(x, 9.2, fl + 10.1, dx)
    # annex with a small tiled roof at the back right
    walls("TembokBiru", x1 - WALL_T, 15.0, -9, -3, 0, 10.4, holes={"r": [hole(-6, 1.6, 5.4, 7.4)]})
    window(faces_of(x1, 15.0, -9, -3)["r"], -6, 1.6, 5.4, 7.4, cols=2, rows=1, sill=None)
    tiles("GentengCoklat", (16.6, -10, 10.0), (16.6, -2, 10.0), (x1, -2, 12.4), (x1, -10, 12.4))
    solid("TembokBiru", [(x1, -3, 10.4), (15.0, -3, 10.4), (x1, -3, 11.8)], (0, -WALL_T, 0))
    # front step, benches, pots
    for i in range(3):
        box("Plank", -6.8, -1.0, 9.9 + i * 1.0, 11.1 + i * 1.0, fl - 0.55 - i * 0.55, fl - 0.3 - i * 0.55)
    for x in (-6.9, -0.9):
        beam("KayuTua", (x, 9.9, fl - 0.2), (x, 13.0, 0.2), 0.3, 0.6)
    bench(-13.6, -7.2, 4.2, fl, back=False)
    bench(3.2, 11.6, 12.8, 0, back=False)
    for y in (-4.4,):
        bench(12.2, 16.6, y + 5.4, 0, back=False)
    for x, y, z, s, kind in ((-16.6, 8.4, 0, 1.0, "leaf"), (-13.8, 8.6, fl, 0.75, "flower"), (-12.4, 6.6, fl, 1.0, "palm"),
                             (13.8, 10.0, 0, 0.95, "flower"), (15.0, 8.0, 0, 1.2, "leaf"), (15.4, -1.2, 0, 1.0, "palm"),
                             (17.0, 0.8, 0, 0.6, "flower")):
        pot(x, y, z, s, kind)
    for x, y in ((-16.0, 11.6), (-9.0, 13.8), (1.0, 14.4), (16.0, 12.0), (-17.2, 5.0)):
        grass(x, y)


HOUSES = {"a": house_a, "b": house_b, "c": house_c, "d": house_d, "e": house_e}


# --- UVs for everything but the roofs: box projection, one shared density -------------------------
def compute_uvs(bm):
    bm.normal_update()
    layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        for loop in f.loops:
            co = loop.vert.co
            if abs(n.z) > 0.7:
                u, v = co.x / TILE + 0.5, co.y / TILE + 0.5
            elif abs(n.x) > abs(n.y):
                u, v = co.y / TILE + 0.5, co.z / TILE
            else:
                u, v = co.x / TILE + 0.5, co.z / TILE
            loop[layer].uv = (u, v)


# --- textures: arrays are (row = v from the bottom, column = u), sRGB 0..1 -------------------------
def noise(res, cells_, seed):
    r = np.random.default_rng(seed).random((cells_, cells_))
    t = np.arange(res) * cells_ / res
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    j = (i + 1) % cells_
    a = r[i][:, i] * (1 - f) + r[i][:, j] * f
    b = r[j][:, i] * (1 - f) + r[j][:, j] * f
    return a * (1 - f[:, None]) + b * f[:, None]


def fbm(res, cells_, seed):
    return (noise(res, cells_, seed) + 0.5 * noise(res, cells_ * 2, seed + 1) + 0.25 * noise(res, cells_ * 4, seed + 2)) / 1.75


def cells(res, nx, ny, stagger, seed):
    y, x = np.mgrid[0:res, 0:res] / res
    row = np.floor(y * ny).astype(int)
    xs = x * nx + stagger * (row % 2)
    col = np.floor(xs).astype(int) % nx
    tone = np.random.default_rng(seed).random((ny, nx))[row % ny, col]
    return xs % 1, (y * ny) % 1, tone


def lerp(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]


def clamp01(x):
    return np.clip(x, 0, 1)


def tex_genteng(res, c):
    fu, fv, tone = cells(res, 20, 20, 0.0, 11)
    s = (0.72 + 0.5 * tone) * (0.85 + 0.3 * fbm(res, 16, 21))
    s *= 1 - 0.35 * clamp01((fv - 0.7) / 0.3)  # shadow under the row above
    s *= np.where((fu < 0.06) | (fu > 0.92), 0.7, 1.0)
    out = s[..., None] * c
    soot = clamp01((fbm(res, 9, 22) - 0.55) * 3.5) * 0.55
    out = lerp(out, np.array([0.22, 0.17, 0.13]), soot)
    moss = clamp01((fbm(res, 14, 23) - 0.66) * 5) * 0.6
    return lerp(out, np.array([0.36, 0.38, 0.16]), moss)


def tex_bata(res, c):
    fu, fv, tone = cells(res, 22, 56, 0.5, 31)
    s = (0.72 + 0.55 * tone) * (0.86 + 0.28 * fbm(res, 30, 32))
    out = s[..., None] * c
    mortar = ((fu < 0.055) | (fv < 0.16)).astype(float)
    return lerp(out, np.array([0.66, 0.62, 0.55]), mortar)


def tex_batu(res, c):
    fu, fv, tone = cells(res, 18, 26, 0.5, 41)
    wob = (noise(res, 60, 43) - 0.5) * 0.25
    edge = np.minimum(np.minimum(fu, 1 - fu), np.minimum(fv, 1 - fv)) + wob
    out = ((0.6 + 0.7 * tone) * (0.85 + 0.3 * fbm(res, 40, 42)))[..., None] * c
    return lerp(out, np.array([0.74, 0.71, 0.64]), (edge < 0.09).astype(float))


def tex_tembok(res, c):
    s = 0.93 + 0.14 * fbm(res, 12, 51)
    out = s[..., None] * c
    stain = clamp01((fbm(res, 7, 52) - 0.52) * 3) * 0.3
    out = lerp(out, c * 0.66, stain)
    peel = clamp01((fbm(res, 11, 53) - 0.7) * 14)
    out = lerp(out, np.array([0.68, 0.63, 0.54]), peel * 0.8)
    v = np.mgrid[0:res, 0:res][0] / res * TILE  # height in studs
    damp = clamp01((4.2 - v + 2.5 * (fbm(res, 20, 54) - 0.5)) / 2.2) * 0.45
    return lerp(out, np.array([0.45, 0.37, 0.27]), damp)


def tex_tegel(res, c):
    fu, fv, tone = cells(res, 22, 22, 0.0, 61)
    s = (0.9 + 0.2 * tone) * (0.95 + 0.1 * fbm(res, 10, 62))
    out = s[..., None] * c
    return lerp(out, c * 0.55, ((fu < 0.04) | (fv < 0.04)).astype(float))


def tex_motif(res, c):
    fu, fv, tone = cells(res, 20, 20, 0.0, 65)
    out = (0.92 + 0.14 * tone)[..., None] * c
    d = np.abs(fu - 0.5) + np.abs(fv - 0.5)
    deco = (((d > 0.24) & (d < 0.36)) | (d > 0.8) | (d < 0.08)).astype(float)
    out = lerp(out, np.array([0.58, 0.38, 0.27]), deco)
    return lerp(out, c * 0.6, ((fu < 0.035) | (fv < 0.035)).astype(float))


def tex_semen(res, c):
    s = 0.84 + 0.32 * fbm(res, 14, 71)
    s *= 0.96 + 0.08 * noise(res, 160, 72)
    out = s[..., None] * c
    return lerp(out, c * 0.7, clamp01((fbm(res, 8, 73) - 0.6) * 4) * 0.5)


def tex_seng(res, c):
    s = 0.9 + 0.22 * fbm(res, 20, 81)
    sheet_tone = cells(res, 9, 3, 0.0, 83)
    s *= 0.85 + 0.3 * sheet_tone[2]
    out = s[..., None] * c
    rust = clamp01((fbm(res, 12, 82) - 0.55) * 4)
    return lerp(out, np.array([0.47, 0.28, 0.16]), rust * 0.7)


def tex_kayu(res, c):
    x = np.mgrid[0:res, 0:res][1] / res
    grain = np.sin(x * 2 * np.pi * 130 + 9 * noise(res, 24, 91))
    s = (0.93 + 0.09 * grain) * (0.85 + 0.3 * fbm(res, 18, 92))
    return s[..., None] * c


def rgb(hexv):
    return np.array([int(hexv[i : i + 2], 16) / 255.0 for i in (0, 2, 4)])


def linear(c):
    return [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c]


def texture(name, hexv, kind, res=1024):
    arr = np.ones((res, res, 4), dtype=np.float32)
    arr[..., :3] = clamp01(globals()["tex_" + kind](res, rgb(hexv)))
    img = bpy.data.images.new(f"warga_{name.lower()}", res, res, alpha=False)
    img.pixels.foreach_set(arr.ravel())
    img.filepath_raw = os.path.join(TEX_DIR, f"warga_{name.lower()}.jpg")
    img.file_format = "JPEG"
    img.save()
    return img


def make_material(name):
    hexv, rough, kind = MATS[name]
    mat = bpy.data.materials.new("Warga_" + name)
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*linear(rgb(hexv)), 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    if kind:
        tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = texture(name, hexv, kind)
        mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    os.makedirs(TEX_DIR, exist_ok=True)
    scene = bpy.context.scene
    mats, groups = {}, {}

    for key, build in HOUSES.items():
        BMS.clear()
        RNG.seed(ord(key))
        build()
        allv = [v.co for bm in BMS.values() for v in bm.verts]
        lo = [min(c[i] for c in allv) for i in range(3)]
        hi = [max(c[i] for c in allv) for i in range(3)]
        off = V(-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])
        coll = bpy.data.collections.new("RumahWarga_" + key.upper())
        scene.collection.children.link(coll)
        tris, biggest = 0, 0
        for name, bm in BMS.items():
            bmesh.ops.translate(bm, vec=off, verts=bm.verts)
            for v in bm.verts:
                v.co.x = -v.co.x
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
            if name not in ROOF_MATS:
                compute_uvs(bm)
            mesh = bpy.data.meshes.new(f"RumahWarga{key.upper()}_{name}")
            bm.to_mesh(mesh)
            bm.free()
            tris += len(mesh.polygons)
            biggest = max(biggest, len(mesh.polygons))
            centre = sum((v.co for v in mesh.vertices), Vector()) / len(mesh.vertices)
            mesh.transform(Matrix.Translation(-centre))
            if name not in mats:
                mats[name] = make_material(name)
            mesh.materials.append(mats[name])
            obj = bpy.data.objects.new(mesh.name, mesh)
            obj.location = centre
            coll.objects.link(obj)
        groups[key] = list(coll.objects)
        print(f"WARGA {key.upper()} tris={tris} biggest={biggest} meshes={len(groups[key])} size="
              f"{hi[0] - lo[0]:.1f}x{hi[2] - lo[2]:.1f}x{hi[1] - lo[1]:.1f} (w x h x d) centre={-off.x:.2f},{-off.y:.2f}")

    for key, objs in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in objs:
            obj.select_set(True)
        bpy.ops.export_scene.fbx(
            filepath=os.path.join(HERE, f"rumah_warga_{key}.fbx"), use_selection=True, object_types={"MESH"},
            apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS", axis_forward="-Z", axis_up="Y",
            mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, path_mode="COPY", embed_textures=True,
        )

    for i, objs in enumerate(groups.values()):
        for obj in objs:
            obj.location.x += (2 - i) * 48  # A on the left when seen from the front (+Y)
    bpy.ops.export_scene.gltf(  # all five in one file: the upload (tools/model_upload.py)
        filepath=os.path.join(HERE, "rumah_warga.glb"), export_format="GLB", export_animations=False)
    path = os.path.join(HERE, "rumah_warga.blend")
    bpy.ops.wm.save_as_mainfile(filepath=path)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_as_mainfile(filepath=path)


main()
