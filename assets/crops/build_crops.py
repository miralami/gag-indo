"""Builds the Juragan Desa crop models, their shared atlas, crops.blend and crops.glb.

Run from the repository root:
    blender --background --factory-startup --python assets/crops/build_crops.py
1 Blender unit = 1 stud. Each object is the full content of one 6 x 6 tile, origin at the base centre.
"""

import math
import os
import random

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ATLAS_PATH = os.path.join(HERE, "textures", "crops_atlas.png")
SIZE, GRID = 1024, 6
CELL = SIZE // GRID
UP = Vector((0, 0, 1))

# ---------------------------------------------------------------------------- atlas

CELLS = {}  # name -> (column, row from the bottom)
ATLAS = np.zeros((SIZE, SIZE, 4), np.float32)
ATLAS[..., 3] = 1
NOISE = np.random.default_rng(7)


def rgb(value):
    return np.array([int(value[i : i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def smooth_noise(res):
    grid = NOISE.random((res + 1, res + 1)).astype(np.float32)
    t = np.linspace(0, res, CELL, endpoint=False)
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    a = grid[i][:, i] * (1 - f) + grid[i][:, i + 1] * f
    b = grid[i + 1][:, i] * (1 - f) + grid[i + 1][:, i + 1] * f
    return a * (1 - f[:, None]) + b * f[:, None]


def mix(img, colour, mask):
    m = np.clip(mask, 0, 1)[..., None]
    return img * (1 - m) + rgb(colour) * m


def paint(name, stops, kind, accent=None, accent2=None):
    """stops: colours from v = 0 (base) to v = 1 (tip). u = across."""
    index = len(CELLS)
    col, row = index % GRID, index // GRID
    CELLS[name] = (col, row)
    u, v = np.meshgrid(np.linspace(0, 1, CELL), np.linspace(0, 1, CELL))
    xs = np.linspace(0, 1, len(stops))
    img = np.stack([np.interp(v, xs, [rgb(s)[c] for s in stops]) for c in range(3)], axis=-1).astype(np.float32)
    n1, n2 = smooth_noise(6), smooth_noise(24)
    img = img * (0.9 + 0.2 * n1[..., None]) * (0.95 + 0.1 * n2[..., None])
    side = np.abs(u - 0.5) * 2

    if kind == "leaf":  # midrib, slanted side veins, darker rim
        img = img * (1.08 - 0.22 * side[..., None] ** 2)
        veins = np.abs(((v * 7 - side * 1.6) % 1) - 0.5) < 0.07
        img = mix(img, accent, veins * (1 - side) * 0.55)
        img = mix(img, accent, np.clip(1 - side / 0.11, 0, 1) * (1 - 0.6 * v))
        if accent2:  # ragged dry edge / spots
            img = mix(img, accent2, ((side + n2 * 0.7) > 1.32) * 0.85)
    elif kind == "blade":  # parallel veins
        lines = 0.5 + 0.5 * np.cos(u * math.pi * 14)
        img = img * (0.9 + 0.14 * lines[..., None])
        img = mix(img, accent, np.clip(1 - side / 0.14, 0, 1) * 0.8)
    elif kind == "bark":
        streak = smooth_noise(20)
        img = img * (0.8 + 0.35 * streak[:, (np.arange(CELL) * 3) % CELL][..., None])
        bands = np.abs(((v * 9 + n1 * 1.5) % 1) - 0.5) < 0.09
        img = mix(img, accent, bands * 0.55)
    elif kind == "cane":  # pale internodes with dark joint rings
        t = (v * 6) % 1
        img = img * (0.86 + 0.28 * t[..., None])
        img = mix(img, accent, (t < 0.09) * 0.95)
        img = mix(img, accent2, ((t >= 0.09) & (t < 0.19)) * 0.8)
        img = mix(img, accent2, np.exp(-(((u - 0.3) / 0.09) ** 2)) * 0.45)
    elif kind == "fruit":  # soft highlight top-left, darker underside
        light = np.exp(-(((u - 0.32) / 0.2) ** 2 + ((v - 0.68) / 0.2) ** 2))
        img = img * (0.78 + 0.34 * v[..., None])
        img = mix(img, accent, light * 0.75)
    elif kind == "pod":  # long ribs
        rib = np.abs(((u * 8) % 1) - 0.5) * 2
        img = img * (0.72 + 0.4 * rib[..., None])
        img = mix(img, accent, np.clip(rib - 0.6, 0, 1) * np.clip(n1 * 1.6 - 0.2, 0, 1) * 2)
        img = mix(img, accent2, ((n2 > 0.66) & (rib < 0.5)) * 0.5)
    elif kind == "cob":  # rows of kernels
        ku = (u * 9) % 1 - 0.5
        kv = (v * 11 + np.floor(u * 9) * 0.5) % 1 - 0.5
        d = np.sqrt(ku**2 + kv**2) * 2
        img = img * (1.12 - 0.3 * np.clip(d, 0, 1.3)[..., None])
        img = mix(img, accent, np.clip(0.55 - d, 0, 1) * 1.2)
    elif kind == "grain":
        k = np.abs((((u * 4 + v * 7) % 1) - 0.5)) + np.abs((((v * 7 - u * 4) % 1) - 0.5))
        img = img * (1.15 - 0.35 * k[..., None])
        img = mix(img, accent, (k < 0.22) * 0.8)

    y0, x0 = row * CELL, col * CELL
    ATLAS[y0 : y0 + CELL, x0 : x0 + CELL, :3] = np.clip(img, 0, 1)


def paint_atlas():
    # foliage
    paint("rice_leaf", ["4f7a22", "86a82c", "d2bc3c"], "blade", "e8dc78")
    paint("blade", ["2f6b22", "4f9a2c", "86bd3a"], "blade", "bcd86a")
    paint("fresh", ["3f8a24", "6cbb30", "b4e04a"], "blade", "dcf088")
    paint("cassava", ["2c6a28", "43902f", "6fb43a"], "leaf", "c4d878")
    paint("corn_leaf", ["356f22", "579c2a", "93bd38"], "blade", "d8e488")
    paint("chili_leaf", ["1d5524", "2f7a2c", "58a432"], "leaf", "8fc456")
    paint("coffee_leaf", ["0f3a20", "1c5a2a", "35803a"], "leaf", "79ae58")
    paint("tobacco", ["3c7a26", "62a12e", "9cc444"], "leaf", "d2de8c")
    paint("tobacco_old", ["8c8a28", "d0b034", "e8cc4c"], "leaf", "f4e29a", "8c5a22")
    paint("cane_leaf", ["3d7a24", "69a82e", "bccb48"], "blade", "e4e890")
    paint("kakao_leaf", ["245a22", "3c8028", "74a834"], "leaf", "b0c866")
    paint("kakao_new", ["8a3a22", "b85a2a", "d28a3a"], "leaf", "e8b470")
    paint("clove_leaf", ["143f26", "26652c", "549238"], "leaf", "8cb85c")
    paint("durian_leaf", ["1f4c1e", "356c22", "789a30"], "leaf", "b4c060")
    paint("palm", ["1f5a20", "3d8226", "8ab434"], "blade", "d4d86a")
    paint("onion_leaf", ["9cc47a", "3f8c48", "2c6e3a"], "blade", "a8d088")
    paint("core", ["2a5a26", "376c2c", "4a8034"], "leaf", "5a9040")
    # stems and wood
    paint("bark", ["4e3420", "6e4c2e", "8a6840"], "bark", "3a2616")
    paint("cassava_stem", ["7a6248", "a08a66", "8a9a54"], "bark", "4c3826")
    paint("green_stem", ["3c6a22", "5a9030", "88b440"], "bark", "3a5c20")
    paint("red_stem", ["7a1c28", "c03440", "d85a48"], "blade", "ec8070")
    paint("cane", ["8c3c50", "cc9c30", "b4bc3c"], "cane", "4a2c18", "f0e090")
    paint("palm_trunk", ["4a3018", "6c4a26", "8a6432"], "bark", "2e1e10")
    paint("tuber", ["543018", "6e4222", "8a5c38", "d8c096"], "bark", "3c2010")
    # fruit
    paint("rice", ["c8921c", "eeb92c", "ffd94a"], "grain", "fff0a0")
    paint("chili", ["8c0c10", "d8181a", "f03a1c"], "fruit", "ffb090")
    paint("cherry", ["7c0a1c", "cc1428", "ee3a28"], "fruit", "ffc0b0")
    paint("cherry_young", ["c85a14", "ea8c1c", "f4b030"], "fruit", "ffe0a0")
    paint("cob", ["ffc81e", "ffdc3c", "fff070"], "cob", "fffac8")
    paint("husk", ["7aa436", "b4cc5c", "e4e49c"], "blade", "f4f0c0")
    paint("onion", ["8a1450", "c42a74", "e0609c"], "fruit", "ffd0e8")
    paint("pod", ["b4240e", "e2581a", "f4a01c"], "pod", "ffd060", "7a1808")
    paint("clove", ["b83458", "e44c60", "f88a6a"], "fruit", "ffc8b0")
    paint("durian", ["5c6c16", "8a9420", "b8b02c", "ecd448", "8a5a18"], "blade", "bcb834")
    paint("palm_fruit", ["501008", "c43810", "f8981c"], "fruit", "ffd860")
    paint("tassel", ["b89a3c", "e4c45c", "f8e49c"], "grain", "fff4c0")

    img = bpy.data.images.new("crops_atlas", SIZE, SIZE, alpha=True)
    img.pixels.foreach_set(ATLAS.ravel())
    img.filepath_raw = ATLAS_PATH
    img.file_format = "PNG"
    os.makedirs(os.path.dirname(ATLAS_PATH), exist_ok=True)
    img.save()
    img.source = "FILE"
    img.reload()
    img.pack()
    return img


# ---------------------------------------------------------------------------- mesh builder


def V(x, y, z):
    return Vector((x, y, z))


def ortho(direction):
    d = direction.normalized()
    side = d.cross(UP)
    if side.length < 1e-4:
        side = d.cross(V(1, 0, 0))
    side.normalize()
    return side, side.cross(d).normalized()


class Mesh:
    def __init__(self, seed):
        self.verts, self.faces, self.uvs, self.smooth = [], [], [], []
        self.rng = random.Random(seed)

    def r(self, a, b):
        return self.rng.uniform(a, b)

    def face(self, points, uvs, cell, smooth):
        col, row = CELLS[cell]
        start = len(self.verts)
        self.verts.extend(points)
        self.faces.append(list(range(start, start + len(points))))
        pad = 6
        self.uvs.append(
            [
                ((col * CELL + pad + u * (CELL - 2 * pad)) / SIZE, (row * CELL + pad + v * (CELL - 2 * pad)) / SIZE)
                for u, v in uvs
            ]
        )
        self.smooth.append(smooth)

    def grid(self, rows, uvrows, cell, smooth, closed_top=False):
        """rows: list of equally long point lists; shared vertices so smooth shading works."""
        col, row = CELLS[cell]
        pad = 6
        start = len(self.verts)
        width = len(rows[0])
        for line in rows:
            self.verts.extend(line)
        for j in range(len(rows) - 1):
            for i in range(width - 1):
                ids, uvs = [], []
                for dj, di in ((0, 0), (0, 1), (1, 1), (1, 0)):
                    ids.append(start + (j + dj) * width + i + di)
                    u, v = uvrows[j + dj][i + di]
                    uvs.append(
                        (
                            (col * CELL + pad + u * (CELL - 2 * pad)) / SIZE,
                            (row * CELL + pad + v * (CELL - 2 * pad)) / SIZE,
                        )
                    )
                keep = []
                for n, index in enumerate(ids):
                    if all((self.verts[index] - self.verts[ids[k]]).length > 1e-5 for k in keep):
                        keep.append(n)
                ids, uvs = [ids[n] for n in keep], [uvs[n] for n in keep]
                if len(ids) < 3:
                    continue
                self.faces.append(ids)
                self.uvs.append(uvs)
                self.smooth.append(smooth)

    def tube(self, path, radii, sides, cell, smooth=True, v0=0.0, v1=1.0, cap=True):
        rows, uvrows = [], []
        n = len(path)
        side = None
        for k, p in enumerate(path):
            d = (path[min(k + 1, n - 1)] - path[max(k - 1, 0)]).normalized()
            if side is None:
                side = ortho(d)[0]
            side = (side - d * side.dot(d)).normalized()
            up = d.cross(side)
            v = v0 + (v1 - v0) * k / (n - 1)
            line, uvline = [], []
            for i in range(sides + 1):
                a = math.tau * i / sides
                line.append(p + (side * math.cos(a) + up * math.sin(a)) * radii[k])
                uvline.append((1 - abs(2 * i / sides - 1), v))
            rows.append(line)
            uvrows.append(uvline)
        self.grid(rows, uvrows, cell, smooth)
        if cap and radii[-1] > 0.02:
            tip = path[-1] + (path[-1] - path[-2]).normalized() * radii[-1] * 0.5
            for i in range(sides):
                self.face([rows[-1][i], rows[-1][i + 1], tip], [(0.3, v1), (0.7, v1), (0.5, v1)], cell, smooth)

    def leaf(self, base, direction, length, width, cell, droop=0.3, fold=0.18, segs=4, shape="broad", wave=0.0):
        """A two-sided folded ribbon from `base`, bending down by `droop` (fraction of length) at the tip."""
        d = direction.normalized()
        side = d.cross(UP)
        if side.length < 1e-4:
            side = V(1, 0, 0)
        side.normalize()
        normal = side.cross(d).normalized()
        if normal.z < 0:
            normal = -normal
        centre, halves = [], []
        for k in range(segs + 1):
            t = k / segs
            p = base + d * length * t - UP * droop * length * t * t
            if shape == "blade":
                w = width * (0.55 + 0.9 * t - 1.45 * t**3)
            elif shape == "finger":
                w = width * max(0.0, math.sin(math.pi * (0.08 + 0.92 * t))) ** 0.8
            else:  # broad
                w = width * max(0.0, math.sin(math.pi * (0.06 + 0.94 * t**0.8))) ** 0.7
            if k == segs:
                w = 0.0
            centre.append(p)
            halves.append(w / 2)
        for back in (False, True):
            off = -normal * 0.012 if back else V(0, 0, 0)
            for sgn, edge_u in ((-1, 0.0), (1, 1.0)):
                rows, uvrows = [], []
                for k in range(segs + 1):
                    t = k / segs
                    h = halves[k]
                    ripple = wave * math.sin(t * 13 + sgn) * h
                    edge = centre[k] + side * sgn * h + normal * (fold * h * 2 + ripple) + off
                    pair = [(edge, (edge_u, t)), (centre[k] + off, (0.5, t))]
                    if (sgn > 0) != back:
                        pair.reverse()
                    rows.append([pair[0][0], pair[1][0]])
                    uvrows.append([pair[0][1], pair[1][1]])
                self.grid(rows, uvrows, cell, False)

    def quad(self, base, direction, length, width, cell, fold=0.22, droop=0.2):
        """Cheap folded leaf: 2 triangles a side."""
        d = direction.normalized()
        side, normal = ortho(d)
        if normal.z < 0:
            side, normal = -side, -normal
        mid = base + d * length * 0.45 - UP * droop * length * 0.3 + normal * fold * width
        tip = base + d * length - UP * droop * length
        a, b = mid + side * width / 2, mid - side * width / 2
        for back in (False, True):
            off = -normal * 0.012 if back else V(0, 0, 0)
            for tri in (((base, (0.5, 0)), (a, (1, 0.45)), (tip, (0.5, 1))), ((base, (0.5, 0)), (tip, (0.5, 1)), (b, (0, 0.45)))):
                line = tri[::-1] if back else tri
                self.face([q + off for q, _ in line], [uv for _, uv in line], cell, False)

    def strap(self, base, direction, length, width, cell, droop=0.3, segs=2):
        """Flat two-sided blade that narrows to a point: 2 * segs - 1 triangles a side."""
        d = direction.normalized()
        side, normal = ortho(d)
        marks = []
        for k in range(segs):
            t = k / segs
            q = base + d * length * t - UP * droop * length * t * t
            w = width * (0.6 + 1.1 * t * (1 - t) * 2) / 2
            marks.append((q + side * w, q - side * w, t))
        tip = base + d * length - UP * droop * length
        for back in (False, True):
            off = -normal * 0.012 if back else V(0, 0, 0)
            shapes = []
            for (a0, b0, t0), (a1, b1, t1) in zip(marks, marks[1:]):
                shapes.append(((a0, (1, t0)), (a1, (1, t1)), (b1, (0, t1)), (b0, (0, t0))))
            a0, b0, t0 = marks[-1]
            shapes.append(((a0, (1, t0)), (tip, (0.5, 1)), (b0, (0, t0))))
            for shape in shapes:
                line = shape[::-1] if back else shape
                self.face([q + off for q, _ in line], [uv for _, uv in line], cell, False)

    def blob(self, centre, rx, rz, cell, sides=8, rings=5, axis=UP, rib=0.0, point=0.0, smooth=True):
        """Ellipsoid along `axis`; `rib` adds long ribs, `point` sharpens the far end."""
        axis = axis.normalized()
        side, other = ortho(axis)
        rows, uvrows = [], []
        for j in range(rings + 1):
            t = j / rings
            a = math.pi * t
            h = -math.cos(a) * rz
            radius = math.sin(a) * rx
            if point and t > 0.6:
                radius *= 1 - point * ((t - 0.6) / 0.4)
                h += rz * point * 0.5 * ((t - 0.6) / 0.4) ** 2
            line, uvline = [], []
            for i in range(sides + 1):
                b = math.tau * i / sides
                k = radius * (1 + rib * (1 if i % 2 else -1))
                line.append(centre + axis * h + (side * math.cos(b) + other * math.sin(b)) * k)
                uvline.append((i / sides, t))
            rows.append(line)
            uvrows.append(uvline)
        self.grid(rows, uvrows, cell, smooth)

    def gem(self, centre, radius, cell, stretch=1.0):
        """8-triangle berry."""
        ring = [centre + V(math.cos(i * math.pi / 2), math.sin(i * math.pi / 2), 0) * radius for i in range(4)]
        top, bottom = centre + UP * radius * stretch, centre - UP * radius * stretch
        for i in range(4):
            a, b = ring[i], ring[(i + 1) % 4]
            u0, u1 = i / 4, (i + 1) / 4
            self.face([a, b, top], [(u0, 0.5), (u1, 0.5), ((u0 + u1) / 2, 1)], cell, True)
            self.face([b, a, bottom], [(u1, 0.5), (u0, 0.5), ((u0 + u1) / 2, 0)], cell, True)

    def spiky(self, centre, rx, rz, spike, cell, count=46):
        """Smooth round body studded with separate thorns (durian, oil palm bunch)."""
        self.blob(centre, rx, rz, cell, sides=8, rings=5)
        golden = math.pi * (3 - 5**0.5)
        for i in range(count):
            z = 1 - 2 * (i + 0.5) / count
            s = math.sqrt(1 - z * z)
            n = V(math.cos(i * golden) * s, math.sin(i * golden) * s, z)
            point = centre + V(n.x * rx, n.y * rx, n.z * rz) * 0.94
            normal = V(n.x / rx, n.y / rx, n.z / rz).normalized()
            side, other = ortho(normal)
            foot = [point + (side * math.cos(k * math.tau / 3) + other * math.sin(k * math.tau / 3)) * rx * 0.32 for k in range(3)]
            apex = point + normal * (spike + rx * 0.06)
            for k in range(3):
                self.face([foot[k], foot[(k + 1) % 3], apex], [(0.2, 0.45), (0.8, 0.45), (0.5, 0.98)], cell, False)


def polar(angle, out=1.0, up=0.0):
    return V(math.cos(angle) * out, math.sin(angle) * out, up)


def bent(a, b, c, n):
    """Quadratic bezier path."""
    return [a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t * t for t in (i / n for i in range(n + 1))]


def taper(r0, r1, n):
    return [r0 + (r1 - r0) * i / n for i in range(n + 1)]


def spots(m, layout, jitter=0.2):
    return [V(x + m.r(-jitter, jitter), y + m.r(-jitter, jitter), 0) for x, y in layout]


# ---------------------------------------------------------------------------- crops
# Each builder takes (mesh, ripe). Unripe = lower, leafier and without fruit, on a lighter budget.
# Budget per tile: ripe 1500 triangles, growing 700, seedling 300 (checked in main).


def rows_of(n, reach):
    """n x n plants, every other row shifted so no row hides behind the one in front."""
    step = 2 * reach / (n - 1)
    return [(-reach + i * step + step * (0.25 if j % 2 else -0.25), -reach + j * step) for j in range(n) for i in range(n)]


FIVE = [(-1.55, -1.4), (1.5, -1.5), (0.0, 0.1), (-1.5, 1.55), (1.55, 1.45)]
NINE = rows_of(3, 1.85)


def padi(m, ripe):
    """Sixteen tight upright clumps in rows, like transplanted rice; gold and bowed when ripe."""
    for p in spots(m, rows_of(4, 1.95), 0.12):
        turn = m.r(0, 6)
        blades = 4 if ripe else 6
        for i in range(blades):
            a = turn + i * math.tau / blades
            m.strap(p + polar(a, 0.08), polar(a, m.r(0.12, 0.42), 1), m.r(2.2, 2.9), 0.27,
                    "rice_leaf" if ripe else ("fresh" if i % 3 else "blade"), droop=m.r(0.1, 0.3))
        for i in range(3 if ripe else 0):
            a = turn + 0.7 + i * math.tau / 3 + m.r(-0.3, 0.3)
            top = p + polar(a, 0.3, m.r(2.7, 3.3))
            m.strap(p, top - p, (top - p).length, 0.12, "rice_leaf", droop=0, segs=1)
            path = [top, top + polar(a, 0.32, 0.12), top + polar(a, 0.62, -0.42), top + polar(a, 0.66, -1.15)]
            m.tube(path, [0.06, 0.17, 0.2, 0.0], 3, "rice", smooth=False, cap=False)


def cassava_leaf(m, p, a, size, cell, up):
    """Palmate leaf: a red petiole and six broad fingers in a plane tilted outward."""
    hub = p + polar(a, size * 0.8, size * up)
    m.strap(p, hub - p, (hub - p).length, 0.13, "red_stem", droop=0, segs=1)
    out = polar(a, 1.0, -0.45).normalized()
    side = out.cross(UP).normalized()
    for i in range(6):
        f = (i - 2.5) * 0.92
        d = out * math.cos(f) + side * math.sin(f) + UP * 0.1
        m.quad(hub, d, size * (1.15 - 0.1 * abs(f)), size * 0.42, cell, fold=0.1, droop=0.22)


def singkong(m, ripe):
    for n, p in enumerate(spots(m, FIVE, 0.12)):
        h = m.r(3.4, 4.2)
        top = p + V(m.r(-0.25, 0.25), m.r(-0.25, 0.25), h)
        m.tube([p, p.lerp(top, 0.5) + V(m.r(-0.15, 0.15), 0, 0), top], [0.2, 0.16, 0.08], 4, "cassava_stem", cap=False)
        count = 7 if ripe else 4
        turn = m.r(0, 6)
        for i in range(count):
            t = i / (count - 1)
            cell = "fresh" if t > 0.75 or (not ripe and i % 2) else "cassava"
            cassava_leaf(m, p.lerp(top, 0.52 + 0.46 * t), turn + i * 2.39996, 1.25 - 0.4 * t, cell, 0.1 + 0.55 * t)
        if ripe:
            # Tubers heaved out of the soil, thick and blunt, no two alike.
            for i in range(2 + n % 2):
                a = -math.pi / 2 + (i - 0.8) * 1.5 + m.r(-0.35, 0.35)
                ln, fat = m.r(0.95, 1.45), m.r(0.2, 0.3)
                bend = m.r(-0.18, 0.18)
                m.tube(
                    [p + V(0, 0, 0.42), p + polar(a, ln * 0.35, 0.34), p + polar(a + bend, ln * 0.8, 0.2), p + polar(a + bend * 1.6, ln, 0.1)],
                    [fat * 0.55, fat * 1.1, fat, fat * 0.45], 5, "tuber",
                )


def jagung(m, ripe):
    for n, p in enumerate(spots(m, FIVE + [(0.1, -1.95)] if ripe else FIVE, 0.12)):
        h = m.r(4.0, 4.5)
        top = p + V(m.r(-0.15, 0.15), m.r(-0.15, 0.15), h)
        m.tube([p, p.lerp(top, 0.5), top], [0.2, 0.15, 0.08], 4, "green_stem", cap=False)
        turn = m.r(0, 6)
        for i in range(6):
            t = 0.1 + i * 0.15
            m.leaf(p.lerp(top, t), polar(turn + i * 2.7, 0.8, 0.95), m.r(2.0, 2.5) * (1 - 0.3 * t), 0.6,
                   "corn_leaf" if ripe or i < 3 else "fresh", droop=0.6, fold=0.3, segs=2, shape="blade")
        if not ripe:
            continue
        for i in range(1 + n % 2):
            a = -math.pi / 2 + (0.7 if i else -0.4) + m.r(-0.5, 0.5)
            root = p.lerp(top, 0.38 + 0.2 * i)
            axis = polar(a, 0.5, 1).normalized()
            m.blob(root + axis * 0.78 + polar(a, 0.18), 0.3, 0.72, "cob", sides=7, rings=4, axis=axis, point=0.35)
            for spread in (-1.9, 0.0, 1.9):  # peeled husk hugging the lower half
                off = polar(a + spread, 0.24)
                m.quad(root + off * 0.4, axis + off * 1.5, 1.0, 0.62, "husk", fold=-0.2, droop=0.0)
        for i in range(5):
            m.strap(top, polar(i * math.tau / 5, 0.55, 1), 0.95, 0.13, "tassel", droop=0.35)


def bawang(m, ripe):
    for p in spots(m, NINE, 0.12):
        turn = m.r(0, 6)
        if ripe:
            for i in range(3):
                a = turn + i * math.tau / 3
                m.blob(p + polar(a, 0.33, 0.32), 0.37, 0.4, "onion", sides=6, rings=3, axis=polar(a, 0.3, 1), point=0.5)
        leaves = 5 if ripe else 6
        for i in range(leaves):
            a = turn + i * math.tau / leaves + m.r(-0.2, 0.2)
            root = p + polar(a, 0.14, 0.45 if ripe else 0.0)
            tip = root + polar(a, m.r(0.4, 0.95), m.r(1.5, 2.2))
            m.tube([root, root + polar(a, 0.12, 1.1), tip], [0.09, 0.11, 0.0], 3, "onion_leaf" if ripe or i % 2 else "fresh", cap=False)


def cabai(m, ripe):
    for p in spots(m, FIVE, 0.12):
        m.tube([p, p + V(0, 0, 1.7)], [0.14, 0.08], 4, "green_stem", cap=False)
        for i in range(3):
            a = i * math.tau / 3 + m.r(-0.3, 0.3)
            m.strap(p + V(0, 0, 0.8), polar(a, 0.6, 1.3), 1.5, 0.12, "green_stem", droop=0, segs=1)
        leaves = 24 if ripe else 26
        for i in range(leaves):
            a = i * 2.39996
            t = (i + 0.5) / leaves
            reach = 0.95 * math.sin(math.pi * (0.25 + 0.65 * t))
            m.quad(p + polar(a, reach * 0.3, 1.0 + 2.1 * t), polar(a, 1, m.r(-0.1, 0.55)), m.r(0.85, 1.1), 0.62,
                   "chili_leaf" if ripe or i % 3 else "fresh")
        for i in range(8 if ripe else 0):
            a = i * math.tau / 8 + m.r(-0.3, 0.3)
            c = p + polar(a, m.r(0.85, 1.05), m.r(1.35, 2.75))
            m.tube([c + V(0, 0, 0.12), c, c + polar(a, 0.16, -1.05)], [0.05, 0.17, 0.0], 4, "chili", cap=False)


def tembakau(m, ripe):
    """Big paddle leaves stacked up a stalk; the lowest turn yellow when it is time to pick."""
    for p in spots(m, FIVE if ripe else FIVE[:2] + [(0.0, 1.3)], 0.1):
        m.tube([p, p + V(0, 0, 3.0)], [0.17, 0.08], 4, "green_stem", cap=False)
        count = 9 if ripe else 8
        turn = m.r(0, 6)
        for i in range(count):
            t = i / (count - 1)
            cell = "tobacco_old" if ripe and i < 4 else ("tobacco" if ripe or i < 5 else "fresh")
            m.leaf(p + V(0, 0, 0.35 + 2.4 * t), polar(turn + i * 2.39996, 1.0, 0.35 + 1.3 * t * t),
                   2.0 - 0.8 * t, 1.5 - 0.55 * t, cell, droop=0.45 - 0.32 * t, fold=0.16, segs=3)
        for i in range(6 if ripe else 0):
            m.quad(p + V(0, 0, 2.95), polar(i * 1.05, 0.55, 0.8), 0.5, 0.3, "clove", fold=0.3, droop=0)


def canopy(m, centre, rx, rz, count, length, width, cells, droop=0.3):
    """Dark inner mass with leaves standing on it, so few leaves make a full crown."""
    m.blob(centre, rx * 0.72, rz * 0.72, "core", sides=6, rings=4)
    for i in range(count):
        t = (i + 0.5) / count
        nz = 1 - 1.8 * t
        a = i * 2.39996
        s = math.sqrt(max(0.0, 1 - nz * nz))
        base = centre + V(math.cos(a) * s * rx * 0.62, math.sin(a) * s * rx * 0.62, nz * rz * 0.72)
        out = V(math.cos(a) * s, math.sin(a) * s, nz * 0.55 + m.r(-0.15, 0.3))
        if out.xy.length < 0.3:
            out.x += 0.5
        out = out.normalized() + polar(a + 1.6, m.r(-0.4, 0.4))
        m.quad(base, out, length * m.r(0.85, 1.15), width, cells[i % len(cells)], droop=droop)


def kopi(m, ripe):
    """A round shrub with arching branches; red cherries sit in rings along them."""
    m.tube([V(0, 0, 0), V(0.05, 0, 1.8), V(0, 0, 4.0)], [0.3, 0.2, 0.06], 5, "bark", cap=False)
    cells = ["coffee_leaf"] if ripe else ["coffee_leaf", "fresh"]
    m.blob(V(0, 0, 2.3), 1.15, 1.6, "core", sides=7, rings=4)
    count = 12 if ripe else 7
    for i in range(count):
        t = i / (count - 1)
        a = i * 2.39996
        root = V(0, 0, 0.7 + 3.0 * t)
        reach = 2.45 - 1.2 * t
        path = bent(root, root + polar(a, reach * 0.55, 0.9), root + polar(a, reach, 0.1 + 0.5 * t), 4)
        m.tube([path[0], path[2], path[4]], [0.1, 0.07, 0.0], 3, "bark", cap=False)
        for k in range(1, 5):
            for s in (-1, 1):
                m.quad(path[k], polar(a + s * 1.05, 1, 0.2), 1.0, 0.72, cells[(i + k) % len(cells)], droop=0.3)
        for k in (1, 2, 3) if ripe else ():
            for j in range(2):
                q = path[k] + polar(a + math.pi * j + 1.57, 0.2, 0.06)
                m.gem(q, 0.2, "cherry" if (i + j + k) % 5 else "cherry_young", 1.1)
    for i in range(9):
        m.quad(V(0, 0, 3.7), polar(i * 2.39996, 1, 0.3 + 0.12 * i), 0.95, 0.55, cells[i % len(cells)])


def tebu(m, ripe):
    for p in spots(m, rows_of(4, 1.95)[1::2] + FIVE if ripe else FIVE + [(0.1, -1.9)], 0.2):
        h = m.r(4.2, 5.0)
        top = p + V(m.r(-0.35, 0.35), m.r(-0.35, 0.35), h)
        if ripe:
            m.tube([p, p.lerp(top, 0.5), top], [0.27, 0.27, 0.17], 5, "cane", smooth=False, cap=False)
        else:
            m.tube([p, top], [0.2, 0.12], 4, "green_stem", cap=False)
        turn = m.r(0, 6)
        for i in range(6 if ripe else 7):
            root = p.lerp(top, 1 - 0.05 * i if ripe else 0.95 - 0.1 * i)
            m.strap(root, polar(turn + i * 2.4, 0.5, 1.0), m.r(2.4, 3.1), 0.42,
                    "cane_leaf" if ripe or i % 2 else "fresh", droop=m.r(0.5, 0.75), segs=3)


def kakao(m, ripe):
    """Short dark trunk hung with big orange pods under a low umbrella of drooping leaves."""
    fork = V(0, 0, 3.5)
    m.tube([V(0, 0, 0), V(0.06, 0.02, 1.7), fork], [0.48, 0.34, 0.27], 6, "bark", cap=False)
    cells = ["kakao_leaf"] * 5 + ["kakao_new"] if ripe else ["kakao_leaf", "fresh"]
    for i in range(4):
        a = i * math.tau / 4 + 0.6
        end = fork + polar(a, 1.45, 1.3 + 0.25 * (i % 2))
        m.tube([fork - V(0, 0, 0.2), end], [0.18, 0.08], 3, "bark", cap=False)
        canopy(m, end, 1.35, 0.9, 20 if ripe else 11, 1.4, 0.72, cells, droop=0.5)
    canopy(m, V(0, 0, 5.6), 1.4, 0.8, 16 if ripe else 9, 1.35, 0.72, cells, droop=0.45)
    if ripe:
        for a, z in ((-2.3, 1.1), (-0.8, 1.75), (-2.0, 2.65), (0.6, 0.95), (0.5, 2.6), (2.1, 1.9), (3.5, 1.2)):
            m.blob(V(0, 0, z) + polar(a, 0.72), 0.36, 0.64, "pod", sides=8, rings=4, axis=polar(a, 0.25, 1), rib=0.08, point=0.45)


def cengkeh(m, ripe):
    """A narrow cone, dense to the ground, dotted with pink bud clusters."""
    m.tube([V(0, 0, 0), V(0, 0, 1.4)], [0.32, 0.26], 5, "bark", cap=False)
    m.tube([V(0, 0, 0.9), V(0, 0, 1.5), V(0, 0, 4.0), V(0, 0, 6.3)], [0.3, 1.35, 0.8, 0.0], 7, "core", cap=False)
    cells = ["clove_leaf"] if ripe else ["clove_leaf", "fresh"]
    count = 112 if ripe else 72
    for i in range(count):
        t = i / (count - 1)
        z = 1.2 + 4.9 * (1 - math.sqrt(1 - t))
        radius = 1.75 * (1 - (z - 1.2) / 5.2) + 0.1
        a = i * 2.39996
        m.quad(polar(a, radius * 0.7, z), polar(a, 1, m.r(0.05, 0.6)), 0.5 + radius * 0.5, 0.72, cells[i % len(cells)], droop=0.25)
    for i in range(30 if ripe else 0):
        t = (i + 0.5) / 30
        z = 1.5 + 4.3 * (1 - math.sqrt(1 - t))
        radius = 2.35 * (1 - (z - 1.2) / 5.2) + 0.22
        c = polar(i * 2.39996 + 1.2, radius, z + 0.25)
        for k in range(3):
            q = c + polar(k * 2.1, 0.13)
            m.tube([q - V(0, 0, 0.12), q + V(0, 0, 0.18), q + V(0, 0, 0.36)], [0.03, 0.13, 0.0], 3, "clove" if i % 4 else "husk", cap=False)
    for i in range(6):
        m.quad(V(0, 0, 6.0), polar(i * 1.05, 0.45, 1), 0.8, 0.45, cells[i % len(cells)], droop=0.05)


def durian(m, ripe):
    """Tall and open: a high crown with three or four huge spiky fruit hanging clear below it."""
    m.tube([V(0, 0, 0), V(0, 0, 0.6), V(0.1, 0.05, 3.2), V(0, 0, 6.2)], [0.66, 0.42, 0.32, 0.12], 6, "bark", cap=False)
    cells = ["durian_leaf"] if ripe else ["durian_leaf", "fresh"]
    for i in range(4):
        a = -math.pi / 2 + (-1.15, 0.45, 2.3, -2.6)[i]
        z = 4.5 + 0.25 * (i % 2)
        end = V(0, 0, z) + polar(a, 1.75, 1.0)
        m.tube([V(0, 0, z - 0.2), end], [0.2, 0.08], 3, "bark", cap=False)
        canopy(m, end + V(0, 0, 0.35), 1.35, 0.8, 18 if ripe else 11, 1.15, 0.7, cells)
    canopy(m, V(0, 0, 6.9), 1.6, 1.0, 26 if ripe else 13, 1.2, 0.72, cells)
    if ripe:
        for a, out, z, size in ((-2.5, 1.4, 3.35, 1.0), (-1.1, 1.45, 2.6, 1.1), (0.15, 1.5, 3.6, 0.95), (1.9, 1.4, 3.0, 1.0)):
            c = V(0, 0, z) + polar(a, out)
            m.tube([c + V(0, 0, 1.75), c + V(0, 0, 0.6 * size)], [0.07, 0.07], 3, "green_stem", cap=False)
            m.spiky(c, 0.62 * size, 0.76 * size, 0.27, "durian", 30)


def sawit(m, ripe):
    h = 3.6
    m.tube([V(0, 0, 0), V(0, 0, 0.45), V(0, 0, 2.0), V(0, 0, h)], [0.86, 0.64, 0.57, 0.64], 7, "palm_trunk", smooth=False)
    stubs = 18 if ripe else 9
    for i in range(stubs):  # stubs of cut fronds give the rough trunk
        a = i * 2.39996
        base = polar(a, 0.5, 0.35 + i / stubs * (h - 0.7))
        side, tip = polar(a + math.pi / 2, 0.3), base + polar(a, 0.42, 0.5)
        for tri in ((base - side, base + side, tip), (base + side, base + UP * 0.45, tip), (base + UP * 0.45, base - side, tip)):
            m.face(list(tri), [(0.1, 0.1), (0.9, 0.1), (0.5, 0.9)], "palm_trunk", False)
    root = V(0, 0, h)
    count = 11 if ripe else 7
    cells = ["palm"] if ripe else ["palm", "fresh"]
    for i in range(count):
        a = i * math.tau / count - math.pi / 2 + math.tau / count / 2
        high = i % 2
        path = bent(root, root + polar(a, 1.2, 3.2 if high else 2.0), root + polar(a, 3.1, 1.7 if high else 0.2), 6)
        m.tube([path[0], path[2], path[4], path[6]], [0.14, 0.1, 0.06, 0.0], 3, "green_stem", cap=False)
        side = polar(a + math.pi / 2)
        for k in range(1, 7):
            forward = (path[k] - path[k - 1]).normalized()
            length = 1.35 * math.sin(math.pi * (0.2 + 0.68 * k / 6))
            for s in (-1, 1):
                m.quad(path[k], side * s + forward * 0.75 - UP * 0.3, length, 0.5, cells[(i + k) % len(cells)], droop=0.25)
        m.quad(path[6], path[6] - path[5], 0.8, 0.35, cells[0])
    for i, a in enumerate((-2.35, -0.75, 1.55) if ripe else ()):
        m.spiky(V(0, 0, h - 0.4 - 0.2 * (i % 2)) + polar(a, 0.98), 0.6, 0.7, 0.27, "palm_fruit", 24)


# Seedlings, one per crop family. "bibit" stays the plain one the game falls back to.
def mound(m, p, size=0.5):
    m.blob(p + V(0, 0, 0.02), size, 0.2, "tuber", sides=6, rings=3, smooth=False)


def bibit(m, ripe):
    """Broad seed leaves: singkong, cabai, tembakau."""
    for p in spots(m, FIVE, 0.1):
        mound(m, p, 0.42)
        m.tube([p, p + V(0, 0, 0.75)], [0.08, 0.05], 3, "green_stem", cap=False)
        a = m.r(0, 6)
        for i in range(4):
            m.quad(p + V(0, 0, 0.5 + 0.2 * (i % 2)), polar(a + i * math.pi / 2, 1, 0.7), 0.85, 0.55, "fresh", fold=0.25)


def bibit_rumput(m, ripe):
    """Straight young blades in rows: padi, jagung, tebu, bawang."""
    for p in spots(m, rows_of(4, 1.9), 0.1):
        a = m.r(0, 6)
        for i in range(3):
            m.strap(p, polar(a + i * 2.1, 0.32, 1), m.r(1.1, 1.5), 0.24, "fresh", droop=0.2, segs=2)


def bibit_pohon(m, ripe):
    """One sapling tied to a stake: kopi, kakao, cengkeh, durian."""
    mound(m, V(0, 0, 0), 1.0)
    m.tube([V(0.35, 0.1, 0), V(0.3, 0.1, 2.0)], [0.09, 0.08], 4, "palm_trunk")
    m.tube([V(0, 0, 0), V(0.05, 0, 1.0), V(0, 0, 1.8)], [0.1, 0.08, 0.04], 4, "bark", cap=False)
    m.tube([V(0.17, 0.05, 1.1), V(0.17, 0.05, 1.22)], [0.24, 0.24], 5, "husk", cap=False)
    for i in range(16):
        t = i / 15
        m.quad(V(0, 0, 0.75 + 1.05 * t), polar(i * 2.39996, 1, 0.25 + 0.9 * t), 1.5 - 0.4 * t, 0.8, "fresh" if i % 3 else "clove_leaf")


def bibit_sawit(m, ripe):
    """A low rosette of narrow fronds."""
    mound(m, V(0, 0, 0), 1.0)
    for i in range(9):
        m.leaf(V(0, 0, 0.1), polar(i * math.tau / 9, 0.75, 1), 2.1 + 0.3 * (i % 2), 0.5, "palm" if i % 2 else "fresh",
               droop=0.4, fold=0.3, segs=2, shape="blade")


# name: (builder, ripe height, growing height, max footprint width)
CROPS = {
    "padi": (padi, 3.8, 2.7, 5.6),
    "singkong": (singkong, 5.0, 2.9, 5.7),
    "jagung": (jagung, 5.8, 3.4, 5.6),
    "bawang": (bawang, 3.0, 2.2, 5.5),
    "cabai": (cabai, 3.8, 2.5, 5.5),
    "tembakau": (tembakau, 4.4, 2.5, 5.7),
    "kopi": (kopi, 5.0, 3.0, 6.0),
    "tebu": (tebu, 6.6, 4.0, 5.7),
    "kakao": (kakao, 7.0, 4.2, 6.4),
    "cengkeh": (cengkeh, 7.4, 4.4, 5.4),
    "durian": (durian, 8.4, 5.0, 6.4),
    "sawit": (sawit, 7.4, 4.4, 6.6),
}
SEEDLINGS = {"bibit": (bibit, 1.5), "bibit_rumput": (bibit_rumput, 1.5), "bibit_pohon": (bibit_pohon, 2.5), "bibit_sawit": (bibit_sawit, 1.7)}


def make_object(name, builder, ripe, height, width, material):
    m = Mesh(sum(map(ord, name.split("_")[0])))
    builder(m, ripe)
    lo = min(v.z for v in m.verts)
    hi = max(v.z for v in m.verts)
    # Cut anything below the soil, then fit to the target height and footprint.
    lo = max(lo, -0.02)
    sz = height / (hi - lo)
    span = 2 * max(max(abs(v.x), abs(v.y)) for v in m.verts)
    sxy = min(width / span, max(1.0, sz) if ripe else sz * 1.15)
    verts = [(v.x * sxy, v.y * sxy, (max(v.z, lo) - lo) * sz) for v in m.verts]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], m.faces)
    layer = mesh.uv_layers.new(name="UVMap")
    flat = [c for face in m.uvs for uv in face for c in uv]
    layer.data.foreach_set("uv", flat)
    mesh.polygons.foreach_set("use_smooth", m.smooth)
    mesh.materials.append(material)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    image = paint_atlas()
    material = bpy.data.materials.new("crops")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = image
    material.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.8
    material.use_backface_culling = True  # Roblox culls back faces; show the same thing here

    objects = []
    for name, (builder, height, young, width) in CROPS.items():
        objects.append(make_object(name, builder, True, height, width, material))
        objects.append(make_object(name + "_tumbuh", builder, False, young, width * 0.88, material))
    for name, (builder, height) in SEEDLINGS.items():
        objects.append(make_object(name, builder, False, height, 5.2, material))

    for obj in objects:
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        d = obj.dimensions
        limit = 300 if obj.name.startswith("bibit") else 700 if obj.name.endswith("_tumbuh") else 1500
        print(f"STAT {obj.name:16s} tris={tris:5d} size={d.x:.2f} x {d.y:.2f} x {d.z:.2f} {'OVER' if tris > limit else 'ok'}")

    bpy.ops.export_scene.gltf(
        filepath=os.path.join(HERE, "crops.glb"), export_format="GLB", export_yup=True,
        export_cameras=False, export_lights=False, export_animations=False,
    )
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "crops.blend"), compress=True)


main()
