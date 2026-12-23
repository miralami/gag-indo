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

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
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
        for i in range(13):  # a dome: drooping skirt, a level ring, then leaves standing up
            a = spin + i * 2.39996
            up = -0.55 if i < 5 else 0.2 if i < 9 else 1.1
            out = V(math.cos(a), math.sin(a), up + rng.uniform(-0.1, 0.1))
            blunt(m, p + V(0, 0, 0.1), out, UP, rng.uniform(1.6, 1.95), rng.uniform(1.0, 1.2), KAMBOJA, droop=0.18)
        for i in range(3):  # a posy tucked into the leaves, looking outward
            a = math.atan2(p.y, p.x) + (i - 1) * 0.9
            out = V(math.cos(a), math.sin(a), 0)
            bloom(m, rng, p + out * 0.75 + V(0, 0, 0.75 + 0.3 * (i % 2)), 0.6, F_WHITE, F_YELLOW, face=out + UP * 0.6)
    fit(m, spread, spread, height)
    return m


def pohon_kamboja():
    return kamboja(27, 12.0, 12.0)


def pohon_kamboja_2():
    return kamboja(41, 10.0, 11.0)


def mass(m, rng, c, rx, ry, h, tile, n, length, width, droop=0.25):
    """A full round shrub: leafy core inside, broad leaves over all of it."""
    m.blob((c[0], c[1], h * 0.42), 1.0, CORE, (rx * 0.7, ry * 0.7, h * 0.48), 0.08, rng)
    for i in range(n):
        t = (i + 0.5) / n
        a = i * 2.39996 + c[0]
        nz = 1 - 1.05 * t
        s = math.sqrt(max(0, 1 - nz * nz))
        p = V(c[0] + rx * 0.62 * s * math.cos(a), c[1] + ry * 0.62 * s * math.sin(a), h * (0.2 + 0.62 * max(0, nz)))
        d = V(math.cos(a) * (0.25 + s), math.sin(a) * (0.25 + s), 0.25 + 0.8 * max(0, nz))
        blunt(m, p, d, UP, length * rng.uniform(0.85, 1.15), width * rng.uniform(0.9, 1.1), tile, droop)


def fern(m, rng, x, y, n, ln):
    for i in range(n):
        a = TAU * i / n + x
        out = V(math.cos(a), math.sin(a), 0)
        blunt(m, (x, y, 0.1), out * 0.75 + UP, UP, ln, ln * 0.36, PAKIS, droop=0.55, wide=0.5)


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
    mass(m, rng, (-1.7, 0.2), 1.6, 1.4, 2.5, HIBISCUS, 34, 1.05, 0.85)
    mass(m, rng, (1.4, 0.3), 1.3, 1.2, 1.8, CROTON, 22, 1.0, 0.62)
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
    mass(m, rng, (0, 0), 1.9, 1.8, 2.5, LIGHT, 44, 1.05, 0.85)
    for i in range(7):
        a = i * 2.4
        bloom(m, rng, (math.cos(a) * 1.25, math.sin(a) * 1.25, 2.15 + 0.2 * (i % 2)), 0.38, F_PINK2, F_YELLOW)
    fit(m, 5.0, 4.0, 3.1)
    return m


ITEMS = [(pohon_kamboja, 1600), (pohon_kamboja_2, 1600), (rumpun_semak, 700), (semak_a, 400), (semak_b, 500)]


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    mats, stats = [make_atlas("alam_desa", cells())], {}
    for fn, limit in ITEMS:
        name, mesh = fn.__name__, fn()
        make_object(name, mesh, mats, bpy.context.scene.collection)
        size = [round(max(p[i] for p in mesh.v) - min(p[i] for p in mesh.v), 2) for i in range(3)]
        stats[name] = {"tris": mesh.tris(), "size_xyz": size}
        print(f"ITEM {name} tris={mesh.tris()} limit={limit} {'OVER' if mesh.tris() > limit else 'ok'} size={size}")
    trunk = {"diameter": 2, "height": 5}
    with open(os.path.join(HERE, "boxes.json"), "w") as f:
        json.dump({"frame": "x right, y up, z toward the front; studs from each model origin",
                   "colliders": {"pohon_kamboja": [trunk], "pohon_kamboja_2": [trunk]}, "stats": stats}, f, indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "alam_desa.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "alam_desa.glb"), export_format="GLB", export_cameras=False, export_lights=False)


main()
