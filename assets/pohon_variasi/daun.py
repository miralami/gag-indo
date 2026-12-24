"""One rounder leaf for every plant (issue #30): soft outlines, a little curl, and shading that follows the whole tuft.

The generators of the village sets draw a leaf as a four-cornered kite. `apply(space)` swaps that function, and the leaf
clump and the banana leaf, in the namespace of a loaded generator. Normals are kept in `mesh.nrm` (face -> one per
corner) and written by `set_normals` after the faces are in Blender.
"""

import math

from mathutils import Vector

UP = Vector((0, 0, 1))


def _face(m, pts, uvs, tile, normals):
    (m.raw if hasattr(m, "raw") else m.face)(pts, uvs, tile)
    m.__dict__.setdefault("nrm", {})[len(m.f) - 1] = [tuple(n.normalized()) for n in normals]


def _frame(direction, normal):
    d = Vector(direction).normalized()
    n = Vector(normal)
    n = n - d * n.dot(d)
    n = d.orthogonal().normalized() if n.length < 1e-4 else n.normalized()
    return d, n, d.cross(n)


def leaf(m, base, direction, normal, length, width, tile, fold=0.18, droop=0.12, around=None, back="full"):
    """Broad leaf: an oval with a round end, 5 triangles in front and 5 (or 3, back="lite") behind. Narrow leaf: a strap that bends
    over, 3 and 3. Hair-thin stalks stay the old 2 and 2. `around`: centre of the tuft whose roundness the light follows."""
    d, n, s = _frame(direction, normal)
    base = Vector(base)
    thin, strap = width < 0.2, width / length < 0.42

    def at(t, k):
        sink = droop * length * t * t + abs(k) * width * fold * 0.8
        return base + d * length * t + s * width * 0.5 * k - n * sink

    def light(p, k, sign):
        if around is not None:
            return (p - around).normalized() * 0.8 + n * 0.35
        return (n + s * k * 0.45) * sign + UP * 0.25

    if thin:
        rows = [(0, 0), (0.45, 1), (1, 0), (0.45, -1)]
        front = back_tris = [(0, 1, 2), (0, 2, 3)]
    elif strap:
        rows = [(0, 0.38), (0.5, 0.95), (1, 0), (0.5, -0.95), (0, -0.38)]
        front = back_tris = [(0, 1, 4), (1, 3, 4), (1, 2, 3)]
    else:
        rows = [(0, 0), (0.24, 0.78), (0.62, 1), (0.93, 0.5), (1, -0.12), (0.82, -0.82), (0.36, -0.94)]
        front = [(0, 1, 2), (0, 2, 6), (2, 5, 6), (2, 3, 5), (3, 4, 5)]
        back_tris = [(0, 2, 6), (2, 5, 6), (2, 3, 5)] if back == "lite" else front
    pts = [at(t, k) for t, k in rows]
    uv = [(0.5 + 0.5 * k, t) for t, k in rows]  # the picture is a whole cell of leaf, so any outline fits
    for tris, sign in ((front, 1), (back_tris, -1)):
        for tri in tris:
            a, b, c = (pts[i] for i in tri)
            if (b - a).cross(c - a).dot(n) * sign < 0:
                tri = tri[::-1]
            _face(m, [pts[i] - n * (0 if sign > 0 else 0.03) for i in tri], [uv[i] for i in tri], tile, [light(pts[i], rows[i][1], sign) for i in tri])


def make_clump(space, share=0.74):
    """Fewer, larger, rounder leaves on the same shell; the light treats the clump as one soft ball."""
    rvec = space["rvec"]

    def clump(m, rng, c, rad, flat_z, leaves, ll, lw, core=True, tiles=None):
        tiles = tiles or (space["LDARK"], space["LMID"], space["LLIGHT"])
        c = Vector(c)
        if core:
            first = len(m.f)
            m.blob(c, rad * 0.5, space["CORE"], (1, 1, flat_z), 0.3, rng)
            for f in range(first, len(m.f)):
                m.__dict__.setdefault("nrm", {})[f] = [tuple((m.v[i] - c).normalized()) for i in m.f[f]]
        count, ga = max(8, round(leaves * share)), math.pi * (3 - 5**0.5)
        middle = c - UP * rad * 0.35
        for i in range(count):
            z = 1 - 2 * (i + 0.5) / count
            r = math.sqrt(1 - z * z)
            d = Vector((math.cos(ga * i) * r, math.sin(ga * i) * r, z))
            d = (d + rvec(rng) * 0.22).normalized()
            k = rng.uniform(0.66, 0.95)
            p = c + Vector((d.x, d.y, d.z * flat_z)) * rad * k
            along = (d.cross(rvec(rng)).normalized() * 0.8 + d * 0.4 - UP * 0.35).normalized()
            h = d.z + rng.uniform(-0.3, 0.3)
            tile = tiles[2] if h > 0.45 else tiles[1] if h > -0.2 else tiles[0]
            q = rng.uniform(0.9, 1.2) * 1.08
            wide = max(lw, ll * 0.6) * q
            leaf(m, p - along * ll * 0.4 * q, along, d + UP * 0.3, ll * q, wide, tile, fold=0.14, droop=0.16, around=middle, back="lite")

    return clump


def make_banana(space):
    """Arching banana leaf with a rounded end and smaller wind tears."""
    stations = ((0, 0.26), (0.16, 0.76), (0.38, 1.0), (0.62, 1.0), (0.82, 0.9), (0.94, 0.66), (1, 0.26))

    def banana_leaf(m, rng, root, az, elev, length, width, tile, droop=1.0, segs=5):
        out = Vector((math.cos(az), math.sin(az), 0))
        s = Vector((-out.y, out.x, 0))
        p, e, rib = Vector(root), elev, []
        rib.append(p.copy())
        for i in range(6):
            p = p + (out * math.cos(e) + UP * math.sin(e)) * length / 6
            rib.append(p.copy())
            e -= droop * (0.22 + 0.09 * i) * 5 / 6
        m.tube([rib[0] - UP * 0.2, rib[1], rib[2]], [0.24, 0.15, 0.1], space["STEM"], 3, cap=False)

        def at(t):
            x = 1 + 5 * t
            i = min(5, int(x))
            return rib[i].lerp(rib[i + 1], x - i)

        mid = [at(t) for t, _ in stations]
        for side in (-1, 1):
            hang = rng.uniform(0.14, 0.28)
            edge = [q + s * side * width / 2 * w - UP * width * hang * w for q, (_, w) in zip(mid, stations)]
            for i in range(len(stations) - 1):
                torn = i in (2, 3) and rng.random() < 0.3
                e1 = edge[i + 1].lerp(edge[i], 0.12) - UP * 0.08 if torn else edge[i + 1]
                along = (mid[i + 1] - mid[i]).normalized()
                n = s.cross(along)
                n = n if n.z > 0 else -n
                rim = n * 0.8 + s * side * 0.6
                a, b, u = stations[i][0], stations[i + 1][0], 0.5 + side * 0.5
                q, uv, nn = [mid[i], edge[i], e1, mid[i + 1]], [(0.5, a), (u, a), (u, b), (0.5, b)], [n, rim, rim, n]
                for tri in ((0, 1, 2), (0, 2, 3)):
                    if (q[tri[1]] - q[tri[0]]).cross(q[tri[2]] - q[tri[0]]).dot(n) < 0:
                        tri = tri[::-1]
                    _face(m, [q[k] for k in tri], [uv[k] for k in tri], tile, [nn[k] for k in tri])
                    _face(m, [q[k] - n * 0.03 for k in tri[::-1]], [uv[k] for k in tri[::-1]], tile, [UP * 0.3 - nn[k] for k in tri[::-1]])

    return banana_leaf


def apply(space):
    space["Mesh"].leaf = leaf
    if "clump" in space:
        space["clump"] = make_clump(space)
    if "STEM" in space and "banana_leaf" in space:
        space["banana_leaf"] = make_banana(space)


def set_normals(me, faces):
    """`faces`: face index -> normals. Corners without one keep the flat normal of their face."""
    if not faces:
        return
    out = []
    for poly in me.polygons:
        given = faces.get(poly.index)
        out += given if given else [tuple(poly.normal)] * poly.loop_total
    me.normals_split_custom_set(out)
