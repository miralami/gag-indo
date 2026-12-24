"""Build village greenery, round two: the frangipani and the roadside shrubs that read as spikes and paper.

    blender --background --factory-startup --python assets/alam_desa/build_alam_desa.py

Writes textures/alam_desa.png, alam_desa.blend, alam_desa.glb and boxes.json.
1 Blender unit = 1 stud, ground z = 0, origin = centre of the base. One 1024 px atlas.
`pohon_kamboja`, `rumpun_semak`, `semak_a` and `semak_b` keep the names and sizes of the meshes they replace.
"""

import json
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "pohon_variasi"))
sys.dont_write_bytecode = True
import daun

_src = os.path.join(HERE, "..", "village_set2", "build_village_set2.py")
_code = open(_src, encoding="utf-8").read().rstrip()
assert _code.endswith("\nmain()")
S2 = {"__file__": os.path.abspath(_src), "__name__": "set2"}
exec(compile(_code[: -len("main()")], _src, "exec"), S2)
globals().update({k: v for k, v in S2.items() if not k.startswith("__") and k not in ("HERE", "TEX", "main")})
S2["TEX"] = os.path.join(HERE, "textures")

(BARK, KAMBOJA, HIBISCUS, LIGHT, PAKIS, TARO, CROTON, CORE, FLOWERS) = range(9)
(F_WHITE, F_YELLOW, F_RED, F_PINK2, F_ORANGE2, F_STEM) = [(FLOWERS, q) for q in range(6)]


def rect(tile):
    q = None
    if isinstance(tile, tuple):
        tile, q = tile
    r, c = divmod(tile, 4)
    u0, v0, s = c * 0.25, r * 0.25, 0.25
    if q is not None:
        s = 0.0625
        u0, v0 = u0 + (q % 4) * s, v0 + (q // 4) * s
    pad = 3 / ATLAS
    return 0, u0 + pad, v0 + pad, s - 2 * pad, s - 2 * pad


S2["rect"] = rect


def grey_bark():
    u, v = grid()
    g = paint("8f8677", 0.82 + 0.3 * fbm(5, 14, 501))
    g = mix(g, paint("b9b2a0"), step(0.55, 0.75, fbm(6, 8, 502)) * 0.6)
    return mix(g, paint("6a6254"), (1 - step(0.03, 0.12, np.abs((v * 5 + fbm(3, 3, 503)) % 1 - 0.5))) * 0.4)


def cells():
    return [grey_bark(), bleaf("3f7d2c", "a3c65a", 511, 15), bleaf("2f6f2a", "7fb046", 512, 8), bleaf("5c9430", "bcd766", 513, 8),
            bleaf("3f8a34", "9ccc5c", 514, 22), bleaf("2e7a3c", "9ccf7c", 515, 7), puring(), hedge_fill(),
            swatches(["fbf7ea", "f7cf3c", "d92f2a", "ea6a9c", "f08a2c", "5a7a2c"] + ["ffffff"] * 10, 520, 0.12)]


def blunt(m, base, direction, normal, length, width, tile, droop=0.2, wide=0.62):
    """Broad round-tipped leaf, both sides: 6 triangles."""
    d = Vector(direction).normalized()
    n = Vector(normal)
    n = n - d * n.dot(d)
    n = d.orthogonal().normalized() if n.length < 1e-4 else n.normalized()
    s = d.cross(n) * width / 2
    base = Vector(base)

    def at(t, k, up=0.0):
        return base + d * length * t + s * k + n * (up * width - droop * length * t * t)

    pts = [at(0, 0), at(wide, 1, 0.12), at(0.93, 0.5), at(1.0, 0), at(0.93, -0.5), at(wide, -1, 0.12)]
    uv = [(0.5, 0), (1, wide), (0.78, 0.94), (0.5, 1), (0.22, 0.94), (0, wide)]
    # two halves folded along the midrib, simplified to one tip point a side
    for ids in ((0, 1, 2, 3), (0, 3, 4, 5)):
        q, w = [pts[i] for i in ids], [uv[i] for i in ids]
        if (q[1] - q[0]).cross(q[2] - q[0]).dot(n) < 0:
            q, w = q[::-1], w[::-1]
        for i in (1, 2):
            m.raw([q[0], q[i], q[i + 1]], [w[0], w[i], w[i + 1]], tile)
            m.raw([p - n * 0.02 for p in (q[0], q[i + 1], q[i])], [w[0], w[i + 1], w[i]], tile)


def bloom(m, rng, c, r, petal, heart, petals=5, face=None):
    """Open flower facing up and out; a yellow heart in the middle."""
    c = Vector(c)
    tilt = (V(*face) if face else V(rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), 1)).normalized()
    a = tilt.orthogonal().normalized()
    b = tilt.cross(a)
    for i in range(petals):
        t = TAU * i / petals
        out = a * math.cos(t) + b * math.sin(t)
        side = tilt.cross(out)
        q = [c, c + out * r * 0.75 - side * r * 0.42 + tilt * r * 0.25, c + out * r * 1.05 + tilt * r * 0.2, c + out * r * 0.75 + side * r * 0.42 + tilt * r * 0.25]
        m.out(q, petal, tilt, uvs=[(0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8)])
    q = [c + (a * math.cos(TAU * i / 4) + b * math.sin(TAU * i / 4)) * r * 0.3 + tilt * r * 0.12 for i in range(4)]
    m.out(q, heart, tilt, uvs=[(0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8)])


def arc(m, base, direction, length, width, tile, bend=0.9, both=True, around=None):
    """Long round-tipped leaf that arches over: up at the stalk, hanging at the tip. 6 triangles a side.
    `around`: middle of the tuft, whose roundness the light follows."""
    d = Vector(direction).normalized()
    side = d.cross(UP)
    side = side.normalized() if side.length > 1e-3 else V(1, 0, 0)
    base, pts, uv = Vector(base), [], []
    for t, w in ((0, 0), (0.3, 0.76), (0.66, 1.0), (0.91, 0.66), (1.0, 0)):
        p = base + d * length * t - UP * bend * length * t * t * 0.62
        if w == 0:
            pts.append((p,))
            uv.append(((0.5, t),))
        else:
            k = side * width * w / 2
            pts.append((p - k, p + k))
            uv.append(((0.5 - w / 2, t), (0.5 + w / 2, t)))
    tris = [((0, 0), (1, 1), (1, 0)), ((1, 0), (1, 1), (2, 1)), ((1, 0), (2, 1), (2, 0)), ((2, 0), (2, 1), (3, 1)), ((2, 0), (3, 1), (3, 0)), ((3, 0), (3, 1), (4, 0))]
    top = side.cross(d)
    for tri in tris:
        if (pts[tri[1][0]][tri[1][1]] - pts[tri[0][0]][tri[0][1]]).cross(pts[tri[2][0]][tri[2][1]] - pts[tri[0][0]][tri[0][1]]).dot(top) < 0:
            tri = tri[::-1]
        q, w = [pts[i][k] for i, k in tri], [uv[i][k] for i, k in tri]
        rim = [side * (0 if len(pts[i]) == 1 else 0.5 if k else -0.5) for i, k in tri]
        lit = [(p - around).normalized() * 0.8 + top * 0.35 for p in q] if around is not None else [top + r + d * 0.3 * i for r, (i, _) in zip(rim, tri)]
        daun._face(m, q, w, tile, lit)
        if both:
            back = lit if around is not None else [r - top + UP * 0.3 for r in rim]
            daun._face(m, [p - top * 0.02 for p in q[::-1]], w[::-1], tile, back[::-1])


def fit(m, sx, sy, sz):
    for axis, size in ((0, sx), (1, sy), (2, sz)):
        lo, hi = min(p[axis] for p in m.v), max(p[axis] for p in m.v)
        for p in m.v:
            p[axis] = p[axis] * size / hi if axis == 2 else (p[axis] - (lo + hi) / 2) * size / (hi - lo)
            if axis == 2:
                p[axis] = max(0.0, p[axis])


def kamboja(seed, height, spread):
    """Forked grey limbs ending in round tufts of blunt leaves, white and yellow flowers on top."""
    m, rng, tips = Mesh(), random.Random(seed), []

    def grow(p, d, ln, r, depth):
        mid = p + d * ln * 0.55 + V(rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), 0)
        end = p + d * ln + V(0, 0, ln * 0.12)
        m.tube([p, mid, end] if depth > 1 else [p, end], [r, r * 0.86, r * 0.72] if depth > 1 else [r, r * 0.72], BARK, 6 if depth > 1 else 4,
               vlen=3, cap=False)
        if depth == 0:
            tips.append(end)
            return
        spin, n = rng.uniform(0, TAU), 3
        for i in range(n):
            a = spin + TAU * i / n
            nd = (d * 0.5 + V(math.cos(a), math.sin(a), 0.3) * 0.8).normalized()
            grow(end - d * 0.1, nd, ln * 0.74, r * 0.64, depth - 1)

    grow(V(0, 0, 0), V(0.08, 0, 1).normalized(), 3.6, 0.8, 2)
    m.lathe((0, 0, 0), [(0, 1.2), (0.6, 0.78)], BARK, 6, cap=False)
    for p in tips:
        spin = rng.uniform(0, TAU)
        m.blob(p + V(0, 0, 0.35), 0.75, KAMBOJA, (1, 1, 0.7), 0.1, rng)  # closes the middle of the tuft
        for i in range(14):  # a full round tuft: hanging skirt, arching ring, young leaves standing up
            a = spin + i * 2.39996
            up, bend, ln = (0.12, 0.95, 2.2) if i < 6 else (0.62, 0.85, 2.0) if i < 11 else (1.7, 0.45, 1.5)
            out = V(math.cos(a), math.sin(a), up + rng.uniform(-0.12, 0.12))
            arc(m, p + V(0, 0, 0.15 + 0.03 * i), out, ln * rng.uniform(0.9, 1.1), rng.uniform(0.72, 0.86), KAMBOJA, bend, around=p - UP * 0.6)
        for i in range(2):  # small flowers sitting in the leaves
            a = math.atan2(p.y, p.x) + (i - 0.5) * 1.3
            out = V(math.cos(a), math.sin(a), 0)
            bloom(m, rng, p + out * 0.7 + V(0, 0, 1.0 + 0.2 * i), 0.42, F_WHITE, F_YELLOW, face=out * 0.8 + UP)
    fit(m, spread, spread, height)
    return m


def pohon_kamboja():
    return kamboja(27, 12.0, 12.0)


def pohon_kamboja_b():
    return kamboja(41, 10.0, 11.0)


def mass(m, rng, c, rx, ry, h, tile, n, length, width, bend=0.25):
    """A full round shrub: leaves lying like roof tiles on a leafy core, so only their outside is needed."""
    m.blob((c[0], c[1], h * 0.46), 1.0, CORE, (rx * 0.74, ry * 0.74, h * 0.46), 0.08, rng)
    for i in range(n):
        nz = 1 - 1.6 * (i + 0.5) / n
        s = math.sqrt(max(0, 1 - nz * nz))
        a = i * 2.39996 + c[0]
        n_ = V(math.cos(a) * s, math.sin(a) * s, nz)
        p = V(c[0] + rx * 0.72 * n_.x, c[1] + ry * 0.72 * n_.y, h * (0.5 + 0.42 * nz) + 0.1)
        d = V(math.cos(a), math.sin(a), -0.85 + 1.25 * max(0, nz) + rng.uniform(-0.15, 0.2))
        arc(m, p, d, length * rng.uniform(0.85, 1.15), width * rng.uniform(0.9, 1.1), tile, bend, both=False, around=V(c[0], c[1], h * 0.2))


def fern(m, rng, x, y, n, ln):
    for i in range(n):
        a = TAU * i / n + x
        out = V(math.cos(a), math.sin(a), 0)
        arc(m, (x, y, 0.1), out * 0.75 + UP, ln * 1.2, ln * 0.34, PAKIS, 0.9)


def taro(m, rng, x, y, n, h):
    """Talas: a few big heart leaves on upright stalks."""
    for i in range(n):
        a = i * 2.39996 + x
        hh = h * rng.uniform(0.7, 1.0)
        top = V(x + math.cos(a) * hh * 0.32, y + math.sin(a) * hh * 0.32, hh)
        m.tube([(x, y, 0), top], [0.1, 0.06], F_STEM, 3, cap=False)
        blunt(m, top - V(math.cos(a), math.sin(a), 0) * 0.35, (math.cos(a), math.sin(a), -0.35), UP, 1.7, 1.35, TARO, droop=0.12, wide=0.35)


def rumpun_semak():
    """Hibiscus, croton and fern, the long roadside clump."""
    m, rng = Mesh(), random.Random(83)
    mass(m, rng, (-1.7, 0.2), 1.6, 1.4, 2.5, HIBISCUS, 56, 1.1, 0.8)
    mass(m, rng, (1.4, 0.3), 1.3, 1.2, 1.8, CROTON, 40, 0.95, 0.62)
    fern(m, rng, 2.7, -0.7, 7, 1.5)
    fern(m, rng, -0.1, -1.1, 6, 1.3)
    for x, y, z in ((-2.6, -0.8, 1.7), (-1.6, -0.9, 2.1), (-0.8, -0.3, 2.3), (-2.3, 0.8, 2.2)):
        bloom(m, rng, (x, y, z), 0.42, F_RED, F_YELLOW)
    fit(m, 7.0, 4.0, 2.6)
    return m


def semak_a():
    """Taro with a skirt of fern."""
    m, rng = Mesh(), random.Random(5)
    taro(m, rng, -0.3, 0.2, 7, 2.6)
    taro(m, rng, 1.0, -0.3, 4, 1.8)
    fern(m, rng, -1.2, -0.6, 7, 1.4)
    fern(m, rng, 0.9, 0.9, 6, 1.3)
    fit(m, 5.0, 4.4, 3.4)
    return m


def semak_b():
    """A round light-green bush with pink flowers."""
    m, rng = Mesh(), random.Random(6)
    mass(m, rng, (0, 0), 1.9, 1.8, 2.5, LIGHT, 80, 1.15, 0.85)
    for i in range(7):
        a = i * 2.4
        bloom(m, rng, (math.cos(a) * 1.25, math.sin(a) * 1.25, 2.15 + 0.2 * (i % 2)), 0.38, F_PINK2, F_YELLOW)
    fit(m, 5.0, 4.0, 3.1)
    return m


ITEMS = [(pohon_kamboja, 2100), (pohon_kamboja_b, 2100), (rumpun_semak, 900), (semak_a, 520), (semak_b, 620)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mats, stats = [make_atlas("alam_desa", cells())], {}
    for fn, limit in ITEMS:
        name, mesh = fn.__name__, fn()
        daun.set_normals(make_object(name, mesh, mats, bpy.context.scene.collection).data, getattr(mesh, "nrm", None))
        size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 2) for i in range(3)]
        stats[name] = {"tris": mesh.tris(), "size_xyz": size}
        print(f"ITEM {name} tris={mesh.tris()} limit={limit} {'OVER' if mesh.tris() > limit else 'ok'} size={size}")
    trunk = {"name": "trunk", "centre": [0, 2.5, 0], "size": [1.8, 5, 1.8]}
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin",
                   "colliders": {"pohon_kamboja": [trunk], "pohon_kamboja_b": [trunk]}, "stats": stats}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "alam_desa.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "alam_desa.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
