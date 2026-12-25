"""Garden beds, channel and yard buildings for the big plots, after the owner's pictures in refs/ (without solar panels).
Beds straight and alike since 2026-12-25 (Ragun).

python assets/kebun/paint.py first, then:
blender --background --python assets/kebun/build_kebun.py            builds, writes the data files, exports kebun.glb
blender --background --python assets/kebun/build_kebun.py -- render  also renders preview/*.jpg

One mesh per picture, named <model>__<look>; a look is a seamless picture in textures/ and SCALE studs of it per repeat.
Coordinates here are studs, x right, y up, z towards the viewer (a model's front).
"""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import layout as L  # noqa: E402

DATA = os.path.join(HERE, "..", "..", "tools", "studio", "kebun_data.luau")
SCALE = {"bata": 6, "genteng": 7, "papan": 8, "kayu": 6, "batu": 6, "beton": 11, "seng": 7, "besi": 6, "hijau": 6, "tanah": 9, "galur": 9, "bumi": 9,
         "rumput": 9, "liar": 9, "daun": 4, "air": 9, "basah": 10, "jerami": 6, "karung": 4, "kompos": 7, "bambu": 5, "arang": 5,
         "tembikar": 5, "jerigen": 4, "bulu": 4, "bara": 4}
SMOOTH = {"tanah", "galur", "liar", "karung", "tembikar", "kompos", "jerami", "bulu", "hijau", "besi", "bambu"}
WOOD = {"kayu", "papan", "bambu"}
MODELS = {}  # model -> look -> (verts, faces, uvs)
BOXES = {}
rnd = random.Random(20261224)



class Model:
    def __init__(self, name):
        self.name, self.parts = name, MODELS.setdefault(name, {})

    def mesh(self, look, verts, faces, uvs=None):
        """`uvs`: per face, one (u, v) in repeats per corner. Without it the picture is laid on from above or the side."""
        v, f, t = self.parts.setdefault(look, ([], [], []))
        n, k = len(v), SCALE[look]
        pts = [Vector(p) for p in verts]
        for i, face in enumerate(faces):
            if uvs:
                t.append(uvs[i])
                continue
            q = [pts[j] for j in face]
            normal = sum(((q[j] - q[0]).cross(q[j + 1] - q[0]) for j in range(1, len(q) - 1)), Vector())
            ax, ay, az = (abs(c) for c in normal)
            if ay >= max(ax, az) * .8:
                t.append([(p.x / k, -p.z / k) for p in q])
            else:
                t.append([((p.z if ax > az else p.x) / k, p.y / k) for p in q])
        v += [tuple(p) for p in pts]
        f += [tuple(j + n for j in face) for face in faces]

    def box(self, look, size, at, yaw=0, tilt=0, roll=0, taper=1.0, rough=0.0, bottom=True):
        """`rough` moves the corners a little, so stones and old boards are not all the same."""
        w, h, d = size
        m = Matrix.Translation(Vector(at)) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Z")
        jog = lambda: rnd.uniform(-rough, rough)
        raw = [((x * w * (taper if y > 0 else 1)) / 2 + jog(), y * h / 2 + jog(), z * d * (taper if y > 0 else 1) / 2 + jog())
               for y in (-1, 1) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        faces = [((7, 6, 5, 4), 0, 2), ((4, 5, 1, 0), 0, 1), ((5, 6, 2, 1), 2, 1), ((6, 7, 3, 2), 0, 1), ((7, 4, 0, 3), 2, 1)]
        if bottom:
            faces.append(((0, 1, 2, 3), 0, 2))
        k, ou, ov = SCALE[look], rnd.random(), rnd.random()
        uvs = []
        for face, a, b in faces:
            if look in WOOD and size[b] > size[a]:  # the grain runs along the board
                a, b = b, a
            uvs.append([(raw[j][a] / k + ou, raw[j][b] / k + ov) for j in face])
        self.mesh(look, [m @ Vector(p) for p in raw], [f for f, _, _ in faces], uvs)

    def beam(self, look, a, b, thick):
        self.tube(look, [a, b], thick * .707, 4)

    def tube(self, look, path, r, n=8, r2=None):
        path = [Vector(p) for p in path]
        rings, run, runs = [], 0.0, []
        for i, p in enumerate(path):
            run += (p - path[i - 1]).length if i else 0
            runs.append(run)
            t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            side = t.cross(Vector((0, 1, 0)))
            side = side.normalized() if side.length > .01 else Vector((1, 0, 0))
            up = side.cross(t).normalized()
            q = r + ((r2 if r2 is not None else r) - r) * i / (len(path) - 1)
            rings.append([p + side * math.cos((j + .5) * math.tau / n) * q + up * math.sin((j + .5) * math.tau / n) * q for j in range(n)])
        verts = [q for ring in rings for q in ring]
        k, o = SCALE[look], rnd.random()
        w = max(.2, math.tau * r / k)
        faces, uvs = [], []
        for i in range(len(path) - 1):
            for j in range(n):
                faces.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
                uvs.append([(runs[i] / k + o, w * j / n + o), (runs[i] / k + o, w * (j + 1) / n + o), (runs[i + 1] / k + o, w * (j + 1) / n + o), (runs[i + 1] / k + o, w * j / n + o)])
        for face in (tuple(reversed(range(n))), tuple(range((len(path) - 1) * n, len(path) * n))):
            faces.append(face)
            uvs.append([(.5 + .1 * math.cos(q * math.tau / n), .5 + .1 * math.sin(q * math.tau / n)) for q in range(n)])
        self.mesh(look, verts, faces, uvs)

    def lathe(self, look, profile, at, n=10):
        """A pot: (radius, height) from the foot up."""
        verts = [(at[0] + math.cos(j * math.tau / n) * r, at[1] + h, at[2] + math.sin(j * math.tau / n) * r) for r, h in profile for j in range(n)]
        self.mesh(look, verts, [(i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n) for i in range(len(profile) - 1) for j in range(n)])

    def heap(self, look, size, at, seed=0, n=11, m=4):
        rng, verts, faces = random.Random(seed), [], []
        for i in range(m + 1):
            a = math.pi / 2 * i / m
            for j in range(n):
                b = j * math.tau / n
                k = 1 + rng.uniform(-.13, .13) * (i < m)
                verts.append((at[0] + math.cos(a) ** .8 * math.cos(b) * size[0] / 2 * k, at[1] + math.sin(a) * size[1] * (1 + (k - 1) * .8), at[2] + math.cos(a) ** .8 * math.sin(b) * size[2] / 2 * k))
        for i in range(m):
            faces += [(i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n) for j in range(n)]
        self.mesh(look, verts, faces)

    def sack(self, size, at, yaw=0, tilt=0):
        """A full sack lying down: a cushion with pinched ends and two ears."""
        m = Matrix.Translation(Vector(at)) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Rotation(math.radians(tilt), 4, "Z")
        w, h, d = size
        n, rings, verts, faces = 8, [(-.5, .62), (-.42, .9), (-.15, 1.0), (.15, 1.0), (.42, .9), (.5, .62)], [], []
        for x, k in rings:
            pinch = .35 if abs(x) == .5 else 1
            for j in range(n):
                a = j * math.tau / n
                verts.append(m @ Vector((x * w, h / 2 + math.sin(a) * h / 2 * k * pinch, math.copysign(abs(math.cos(a)) ** .7, math.cos(a)) * d / 2 * k)))
        for i in range(len(rings) - 1):
            faces += [(i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n) for j in range(n)]
        faces += [tuple(range(n)), tuple(reversed(range((len(rings) - 1) * n, len(rings) * n)))]
        self.mesh("karung", verts, faces)
        for z in (-1, 1):
            self.box("karung", (.45, .2, .45), m @ Vector((w * .5, h * .5, z * d * .27)), yaw=yaw + 45)

    def tiled(self, wide, deep, eave, ridge, over=1.6, rows=5, look="genteng"):
        """A gable roof along x in overlapping courses, so its edge steps like real tiles, with a round ridge."""
        rise, half = ridge - eave, deep / 2
        angle = math.atan2(rise, half)
        length = (half + over) / math.cos(angle)
        x = wide / 2 + over
        for s in (-1, 1):
            for r in range(rows):
                a, b = length * r / rows, length * (r + 1) / rows + .25
                p = lambda q, lift: (ridge - math.sin(angle) * q + math.cos(angle) * lift, s * (math.cos(angle) * q + math.sin(angle) * lift))
                (y0, z0), (y1, z1), (y2, z2), (y3, z3) = p(a, .12), p(b, .5), p(b, .14), p(a, -.12)
                k = SCALE[look]
                v = [(-x, y0, z0), (x, y0, z0), (x, y1, z1), (-x, y1, z1), (x, y2, z2), (-x, y2, z2), (x, y3, z3), (-x, y3, z3)]
                f = [(3, 2, 1, 0), (5, 4, 2, 3), (1, 2, 4, 6), (0, 7, 5, 3), (7, 6, 4, 5)]
                top = [(-x / k, 1), (x / k, 1), (x / k, 1 - (b - a) / (length / rows) * .5), (-x / k, 1 - (b - a) / (length / rows) * .5)]
                o = .5 * (r % 2)
                uv = [[(u, w + o) for u, w in (top[3], top[2], top[1], top[0])]] + [[(c * .1, .5 + c * .02) for c in range(4)]] * 3 + [[(v[j][0] / k, v[j][2] / k) for j in f[4]]]
                if s < 0:
                    f, uv = [tuple(reversed(q)) for q in f], [list(reversed(q)) for q in uv]
                self.mesh(look, v, f, uv)
            for e in (-1, 1):  # barge boards
                self.beam("kayu", (e * (x - .2), ridge - .5, 0), (e * (x - .2), ridge - .5 - math.sin(angle) * length, s * math.cos(angle) * length), .6)
        n = max(3, round(x * 2 / 2.4))
        for i in range(n):
            a = -x + x * 2 * i / n
            self.tube(look, [(a, ridge + .22, 0), (a + x * 2 / n + .25, ridge + .3, 0)], .62, 6)

    def boards(self, a, b, y0, y1, count, thick=.4, look="papan", along="x", at=0.0, slack=.25):
        """A wall of upright boards of uneven length from a to b."""
        w = (b - a) / count
        for i in range(count):
            c, top = a + w * (i + .5), y1 + rnd.uniform(-slack, slack * .3)
            size, spot = (w - .1, top - y0, thick), (c, (top + y0) / 2, at + rnd.uniform(-.06, .06))
            if along == "z":
                size, spot = (thick, top - y0, w - .1), (at + rnd.uniform(-.06, .06), (top + y0) / 2, c)
            self.box("kayu" if look == "papan" else look, size, spot, rough=.04)

    def solid(self, *boxes):
        BOXES.setdefault(self.name, []).extend(boxes)


def tuft(m, look, rng, x, y, z, blades, high, half):
    """Bent blades: a wide foot, a waist and a tip, seen from both sides."""
    for _ in range(blades):
        a, h, lean = rng.uniform(0, math.tau), rng.uniform(*high), rng.uniform(.25, .75)
        dx, dz = math.cos(a), math.sin(a)
        ox, oz = x + dx * .15, z + dz * .15
        w = half * rng.uniform(.8, 1.2)
        v = [(ox - dz * w, y, oz + dx * w), (ox + dz * w, y, oz - dx * w), (ox + dz * w * .7 + dx * lean * h * .35, y + h * .62, oz - dx * w * .7 + dz * lean * h * .35),
             (ox - dz * w * .7 + dx * lean * h * .35, y + h * .62, oz + dx * w * .7 + dz * lean * h * .35), (ox + dx * lean * h, y + h, oz + dz * lean * h)]
        u = rng.random()
        f = [(0, 1, 2, 3), (3, 2, 4)]
        uv = [[(u, .04), (u + .1, .04), (u + .1, .62), (u, .62)], [(u, .62), (u + .1, .62), (u + .05, .96)]]
        m.mesh(look, v, f + [tuple(reversed(q)) for q in f], uv + [list(reversed(q)) for q in uv])


# ---- the garden -------------------------------------------------------------------------------

def sides_of(line):
    out = []
    for i in range(len(line)):
        a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dz)
        out.append((-dz / n, dx / n))
    return out


def water(m, line, half, y):
    """A ribbon along (u, v, y) points; the ripples run with the stream."""
    v, run, us = [], 0.0, []
    for i, (p, s) in enumerate(zip(line, sides_of(line))):
        run += math.dist(p[:2], line[i - 1][:2]) if i else 0
        us.append(run / SCALE["air"])
        v += [(p[0] + s[0] * half * k, p[2] + y, p[1] + s[1] * half * k) for k in (-1, 1)]
    w = half * 2 / SCALE["air"]
    m.mesh("air", v, [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(len(line) - 1)],
           [[(us[i], 0), (us[i], w), (us[i + 1], w), (us[i + 1], 0)] for i in range(len(line) - 1)])


def stones(m, line, half, y, wide=1.05, long=2.3, skip=()):
    """Hewn stones set one after another on both banks, over an earth wall."""
    sides = sides_of(line)
    for k in (-1, 1):
        bank = [(p[0] + s[0] * half * k, p[1] + s[1] * half * k, p[2]) for p, s in zip(line, sides)]
        inner = [(p[0] + s[0] * (half - wide / 2 + .12) * k, p[1] + s[1] * (half - wide / 2 + .12) * k, p[2]) for p, s in zip(line, sides)]
        v = [q for p in inner for q in ((p[0], p[2] - 1.3, p[1]), (p[0], p[2] + y - .2, p[1]))]
        f = [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(len(inner) - 1)]
        m.mesh("bumi", v, f if k < 0 else [tuple(reversed(q)) for q in f])
        walk = [0.0]
        for a, b in zip(bank, bank[1:]):
            walk.append(walk[-1] + math.dist(a[:2], b[:2]))
        n = max(1, round(walk[-1] / long))
        for i in range(n):
            at = walk[-1] * (i + .5) / n
            j = max(q for q in range(len(walk) - 1) if walk[q] <= at)
            t = (at - walk[j]) / max(1e-6, walk[j + 1] - walk[j])
            a, b = bank[j], bank[j + 1]
            x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            if any(math.dist((x, z), q[:2]) < q[2] for q in skip):
                continue
            h = 1.35 + rnd.uniform(-.12, .16)
            m.box("batu", (walk[-1] / n - .12, h, wide + rnd.uniform(-.1, .15)), (x, a[2] + y - h / 2 + .32 + rnd.uniform(-.05, .08), z),
                  yaw=math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0])) + rnd.uniform(-4, 4), taper=.86, rough=.07, bottom=False)


def terrace_at(v):
    row = max(0, min(3, int((v - L.TOP) / ((L.D / 2 - L.TOP) / 4))))
    return L.STEP * (3 - row)


def fringe(m, ring, y, out, drop, rng):
    """Grass hanging over an edge: a ragged row of teeth just in front of the earth wall."""
    n = len(ring)
    for i in range(n):
        a, b = ring[i], ring[(i + 1) % n]
        length = math.dist(a, b)
        if length < .05:
            continue
        nx, nz = -(b[1] - a[1]) / length * out, (b[0] - a[0]) / length * out
        spots = [k / 3 + rng.uniform(-.08, .08) for k in range(3)]
        for t in spots:
            wide, low, sway = rng.uniform(.35, .62), drop * rng.choice((.45, .7, .9, 1.35)), rng.uniform(-.25, .25)
            at = lambda q, off, y1: (a[0] + (b[0] - a[0]) * q + nx * off, y1, a[1] + (b[1] - a[1]) * q + nz * off)
            u = rng.random()
            face = (0, 1, 2) if out > 0 else (2, 1, 0)
            uv = [(u, .8), (u + .12, .8), (u + .06, .3)]
            m.mesh("daun", [at(t, .3, y + .03), at(t + wide, .3, y + .03), at(t + wide / 2 + sway, 1.5, y - low)], [tuple(reversed(face)), face], [list(reversed(uv)), uv])


def garden():
    beds = L.beds()
    for b in beds:
        m = Model("kebun_" + b["section"])
        p, base = b["p"], b["base"]
        rng = random.Random(b["row"] * 7 + b["col"] + len(b["section"]))
        outer, lip, inner = L.outline(p, 0), L.outline(p, L.INSET - .45), L.outline(p, L.INSET + .05)
        n = len(outer)
        ring = lambda pts, y, wob=0: [(q[0], base + y + (rng.uniform(-wob, wob) if wob else 0), q[1]) for q in pts]
        loop = [(n + i, n + (i + 1) % n, (i + 1) % n, i) for i in range(n)]
        crest = ring(lip, L.GRASS + .16, .07)
        m.mesh("rumput", ring(outer, L.GRASS) + crest + ring(inner, L.GRASS - .12), loop + [tuple(i + n for i in f) for f in loop])
        m.mesh("bumi", ring(inner, L.GRASS - .12) + ring(L.outline(p, L.INSET + .3), -1.3), loop)
        m.mesh("bumi", [(q[0], -1.2, q[1]) for q in outer] + ring(outer, L.GRASS), loop)
        fringe(m, inner, base + L.GRASS - .08, .1, .42, rng)
        if b["section"] == "utama":  # over the terrace step in front of this row
            k = L.SIDE * 2
            fringe(m, [outer[k + i] for i in range(L.SIDE)] + [outer[(k + L.SIDE) % n]], base + L.GRASS + .02, -.1, .5, rng)
        for _ in range(6):
            i, k = rng.randrange(n), rng.uniform(.25, .7)
            tuft(m, "daun", rng, outer[i][0] * k + lip[i][0] * (1 - k), base + L.GRASS, outer[i][1] * k + lip[i][1] * (1 - k), 6, (.8, 1.7), .15)
    for i, b in enumerate(beds, 1):
        p, base = b["p"], b["base"]
        rng = random.Random(i)
        at = lambda s, t, inset=L.INSET: L.point(p, s, t, inset)
        # tilled: four crumbling ridges towards the gate, dry earth between them, with a small mound for every plant
        m, segs, v = Model(f"petak_{i:02d}"), 12, []
        shape = (L.FURROW, .64, .82, .64)  # from the terrace; the soil closes over the water of the map
        rows = L.ROWS * 4 + 1
        for r in range(rows):
            for q in range(segs + 1):
                edge = min(q, segs - q, r, rows - 1 - r) == 0
                x, z = at(r / (rows - 1) + (0 if edge else .005 * math.sin(q * 1.3 + (r // 4) * 2)), q / segs, L.INSET - .25)
                high = shape[r % 4]
                if edge:
                    high = L.FURROW - .1
                elif r % 4:
                    ends = min(1, .5 + .5 * min(q, segs - q) / 1.5)
                    mound = max(0, math.cos((q / segs * L.PER_ROW - .5) * math.tau)) ** 2 * (.22 if r % 4 == 2 else .08)
                    high = L.FURROW + (high - L.FURROW) * ends + mound + rng.uniform(-.04, .05)
                v.append((x, base + high, z))
        w = segs + 1
        cells = [(r, q) for r in range(rows - 1) for q in range(segs)]
        long = b["size"][1] / segs / SCALE["galur"]
        m.mesh("galur", v, [(r * w + q, r * w + q + 1, (r + 1) * w + q + 1, (r + 1) * w + q) for r, q in cells],
               [[(q * long + r // 4 * .37, 1 - r % 4 / 4), ((q + 1) * long + r // 4 * .37, 1 - r % 4 / 4), ((q + 1) * long + r // 4 * .37, .75 - r % 4 / 4), (q * long + r // 4 * .37, .75 - r % 4 / 4)] for r, q in cells])
        # wild: a bumpy lawn with weeds
        m, g, v = Model(f"liar_{i:02d}"), 6, []
        for r in range(g + 1):
            for q in range(g + 1):
                x, z = at(q / g, r / g, L.INSET - .25)
                v.append((x, base + (.45 if min(q, r, g - q, g - r) == 0 else rng.uniform(.55, .95)), z))
        m.mesh("liar", v, [(r * (g + 1) + q, (r + 1) * (g + 1) + q, (r + 1) * (g + 1) + q + 1, r * (g + 1) + q + 1) for r in range(g) for q in range(g)])
        for k in range(12):
            x, z = at(rng.uniform(.1, .9), rng.uniform(.1, .9))
            tuft(m, "daun", rng, x, base + .6, z, 7 if k < 5 else 4, (1.4, 2.8) if k < 5 else (.7, 1.4), .2)

    m = Model("kebun_utama")
    high = L.STEP * 3
    head = L.channel_u(L.TOP - 2)
    gate = (head, L.CANAL_V + L.HALF, 2.7)
    feeder = [(-L.W / 2 + 1 + i * (head + 2.6 + L.W / 2) / 10, L.CANAL_V, high) for i in range(11)]
    stones(m, feeder, L.HALF - .35, L.GRASS, skip=[gate])
    for i in range(3):
        m.box("batu", (1.1, 2.0, 1.5), (head + 3.9, high + .4, L.CANAL_V - 1.6 + i * 1.6), taper=.9, rough=.08)
    m.box("bumi", (L.W, high + .5, .8), (0, high / 2 - .1, -L.D / 2 + .4))
    # a grass strip closes the back on the side of the path, where no feeder runs
    side = head + 4.6
    m.box("rumput", (L.W / 2 - side, 2.6, L.TOP + L.D / 2 + .3), ((side + L.W / 2) / 2, high + L.GRASS - 1.3, (L.TOP - L.D / 2) / 2 + .15))
    # where it comes in under the fence
    for z in (-2.7, 2.7):
        m.box("batu", (1.7, 2.6, 1.5), (-L.W / 2 + .8, high + 1.0, L.CANAL_V + z), taper=.92, rough=.08)
    m.box("batu", (1.9, 1.1, 7.0), (-L.W / 2 + .8, high + 2.7, L.CANAL_V), taper=.94, rough=.08)
    m.box("arang", (.3, 2.4, 4.4), (-L.W / 2 + .3, high + 1.1, L.CANAL_V))
    line, v = [], L.CANAL_V + 1.6
    while v < L.D / 2 - .01:
        line.append((L.channel_u(max(v, L.TOP - 2)), v, terrace_at(v)))
        v += 1.7
    line.append((L.channel_u(L.D / 2), L.D / 2, 0))
    for row in range(4):  # one piece per terrace; each ends in a small fall
        part = [q for q in line if abs(q[2] - L.STEP * (3 - row)) < .01]
        nxt = [q for q in line if q[1] > part[-1][1]]
        if nxt:
            part.append((nxt[0][0], nxt[0][1], part[-1][2]))
        mid = part[len(part) // 2]
        stones(m, part, L.HALF - .3, L.GRASS, skip=[(mid[0] + s * (L.HALF - .3), mid[1], 1.5) for s in (-1, 1)])
        if nxt:  # a low weir where the water steps down
            x, z, y = part[-1]
            m.box("kayu", (3.9, .9, .4), (x, y - .1, z), rough=.04)
            for s in (-1, 1):
                m.box("kayu", (.45, 2.0, .5), (x + s * 1.75, y + .5, z), rough=.03)
        for side in (-1, 1):  # the little gate of the bed on either side
            x, y, z = mid[0] + side * (L.HALF - .35), mid[2], mid[1]
            for dz in (-1.05, 1.05):
                m.box("kayu", (.42, 2.6, .42), (x, y + 1.0, z + dz))
            m.box("papan", (.25, 1.3, 1.8), (x, y + 1.25, z))
            m.box("kayu", (.5, .3, 2.7), (x, y + 2.2, z))
    # the end of the channel: a slab with a grating, before the real water stops
    x = L.channel_u(L.D / 2 - 3.2)
    m.box("batu", (4.4, 1.2, 1.0), (x, .55, L.D / 2 - 3.2), rough=.06)
    m.box("batu", (4.6, .8, 2.6), (L.channel_u(L.D / 2 - 1.4), .6, L.D / 2 - 1.4), rough=.06)
    # what a player walks on: both banks in strips along the winding channel, and its floor under water
    n = 20
    for i in range(n):
        v0, v1 = -L.D / 2 + L.D * i / n, -L.D / 2 + L.D * (i + 1) / n
        v, deep = (v0 + v1) / 2, v1 - v0
        u, y = L.channel_u(max(v, L.TOP - 2)), terrace_at(v)
        top = y + L.SOIL
        if v < L.CANAL_V + 2.2:  # the feeder runs across here
            m.solid((L.W, 1, deep, 0, y - 1.4, v))
            continue
        for a, b in ((-L.W / 2, u - L.HALF + .5), (u + L.HALF - .5, L.W / 2)):
            m.solid((b - a, 2.4, deep, (a + b) / 2, top - 1.2, v))
        m.solid((L.HALF * 2, 1, deep, u, y - 1.4, v))
    # the sluice gate
    gz, gy = gate[1], high
    for s in (-1, 1):
        for i in range(2):
            m.box("batu", (1.7 - i * .15, 1.5, 2.0), (head + s * 2.8, gy + .1 + i * 1.35, gz), taper=.94, rough=.08)
        m.box("kayu", (.85, 6, .85), (head + s * 1.75, gy + 3.0, gz))
    m.box("kayu", (6.0, .85, 1.2), (head, gy + 6.0, gz), rough=.05)
    m.box("kayu", (4.2, .5, .5), (head, gy + 4.1, gz + .35))
    for i in range(3):
        m.box("papan", (2.7, .78, .35), (head, gy + 1.55 + i * .82, gz), rough=.03)
    m.box("kayu", (.4, 4.4, .4), (head, gy + 5.2, gz + .2))
    m.tube("kayu", [(head - 1.5, gy + 7.2, gz + .2), (head + 1.5, gy + 7.6, gz + .2)], .24, 6)
    for name in ("perluasan_1", "perluasan_2"):
        m, wide = Model("kebun_" + name), L.SECTIONS[name]["size"][0]
        line = [(-wide / 2 + i * wide / 16, 0, 0) for i in range(17)]
        stones(m, line, 1.45, L.GRASS - .1, wide=.8, long=2.6)
        deep = L.SECTIONS[name]["size"][1]
        m.solid((wide, 2.4, deep, 0, L.SOIL - 1.2, 0))


# ---- the yard ---------------------------------------------------------------------------------

def posts(m, wide, deep, high, thick=.9):
    for x in (-1, 1):
        for z in (-1, 1):
            p = (x * wide / 2, z * deep / 2)
            m.box("kayu", (thick, high, thick), (p[0], high / 2, p[1]), rough=.03)
            m.box("batu", (thick * 2, 1.1, thick * 2), (p[0], .5, p[1]), taper=.78, rough=.05)
            m.solid((thick, high, thick, p[0], high / 2, p[1]))
            for a in ((-x, 0), (0, -z)):
                m.beam("kayu", (p[0], high - 2.7, p[1]), (p[0] + a[0] * 2.5, high - .1, p[1] + a[1] * 2.5), thick * .5)


def frame(m, wide, deep, y, ridge, thick=.65):
    for z in (-1, 1):
        m.box("kayu", (wide + 2.2, thick, thick), (0, y, z * deep / 2))
    for x in (-1, 0, 1):
        m.box("kayu", (thick, thick, deep + .6), (x * wide / 2, y - .1, 0))
        m.box("kayu", (thick, ridge - y, thick), (x * wide / 2, (ridge + y) / 2 - .4, 0))


def pan(m, look, r, at, n=12):
    m.lathe(look, [(r * .35, 0), (r * .8, r * .25), (r, r * .6), (r * 1.06, r * .62), (r * .92, r * .52), (r * .3, r * .2), (0, r * .18)], at, n)


def dapur():
    m = Model("dapur")
    m.box("beton", (28, .6, 17), (0, .3, 0))
    m.box("batu", (28.6, .35, 17.6), (0, .15, 0))
    m.solid((28, .6, 17, 0, .3, 0))
    posts(m, 24, 13, 11, 1.0)
    frame(m, 24, 13, 11, 15.4)
    m.tiled(24, 13, 11.5, 16, over=2, rows=5)
    m.box("bata", (22, 4.6, .9), (0, 2.8, -6.4))
    m.box("beton", (22.5, .35, 1.3), (0, 5.2, -6.4))
    m.solid((22, 5, .9, 0, 2.8, -6.4))
    # the clay stove: three mouths with glowing wood
    m.box("beton", (13.4, 3.1, 4.4), (-3.5, 2.1, -3.9), taper=.96)
    m.box("bata", (13.8, .55, 4.8), (-3.5, 3.85, -3.9))
    m.solid((13.8, 4, 4.8, -3.5, 2.2, -3.9))
    for x in (-8, -3.5, 1):
        m.mesh("arang", [(x + math.cos(a) * 1.25, 1.0 + (math.sin(a) * 1.9 if i not in (0, 6) else 0), -1.62) for i in range(7) for a in [math.pi * i / 6]], [tuple(range(7))])
        for i in range(7):
            a = math.pi * i / 6
            m.box("bata", (.75, .45, .3), (x + math.cos(a) * 1.5, 1.0 + math.sin(a) * 2.15, -1.6), roll=math.degrees(a) + 90)
        m.box("bara", (1.4, .3, .3), (x, 1.1, -1.55))
        for dx in (-.6, 0, .55):
            m.tube("kayu", [(x + dx, 1.05, -1.7), (x + dx * 1.7, .85, .7 + dx * .4)], .24, 6)
    m.lathe("arang", [(1.0, 0), (1.9, .7), (2.0, 1.5), (1.5, 2.2), (1.15, 2.4), (1.4, 2.8), (.2, 3.1), (.2, 3.4), (0, 3.4)], (-8, 4.1, -3.9))
    pan(m, "besi", 2.3, (-3.5, 4.0, -3.9))
    m.heap("jerami", (3.4, .9, 3.4), (-3.5, 4.75, -3.9), 3)
    m.lathe("tembikar", [(.8, 0), (1.7, .9), (1.7, 1.6), (1.0, 2.4), (1.25, 2.8), (.9, 2.6), (0, 2.3)], (1, 4.1, -3.9))
    # table with bowls, stools, shelf, firewood, water jar
    for i in range(4):
        m.box("kayu", (6.4, .4, 1.0), (8, 3.5, .7 + i * 1.05), rough=.04)
    for x in (-1, 1):
        for z in (-1, 1):
            m.box("kayu", (.55, 3.2, .55), (8 + x * 2.6, 1.8, 2.27 + z * 1.4))
        m.box("kayu", (.35, .45, 3), (8 + x * 2.6, 1.5, 2.27))
    m.solid((6.4, 3.4, 4.2, 8, 1.9, 2.27))
    pan(m, "tembikar", 1.0, (6.5, 3.7, 2.2), 10)
    m.heap("jerami", (1.5, .6, 1.5), (6.5, 3.95, 2.2), 5, 8, 3)
    m.lathe("bambu", [(1.2, 0), (1.5, .8), (1.35, .75), (1.0, .2), (0, .2)], (9.3, 3.7, 2.6))
    m.heap("daun", (1.9, .9, 1.9), (9.3, 3.9, 2.6), 6, 8, 3)
    for x in (5.6, 10.4):
        m.lathe("kayu", [(1.0, 0), (.9, 1.7), (1.15, 1.75), (1.15, 2.1), (0, 2.1)], (x, .6, 5.6), 8)
    for i in range(12):
        x, y = 6.4 + (i % 4 if i < 4 else i % 4 + .5) * 1.05 - (8 <= i) * .5 + (8 <= i) * 1.0, 1.05 + (i // 4) * .86
        if not (i // 4 == 1 and i % 4 == 3) and not (i // 4 == 2 and i % 4 > 1):
            m.tube("kayu", [(x, y, -5.7 + rnd.uniform(-.2, .2)), (x, y, -2.6 + rnd.uniform(-.3, .3))], .5, 7)
    m.lathe("tembikar", [(1.1, 0), (1.9, 1.2), (2.0, 2.2), (1.4, 3.2), (1.6, 3.6), (1.3, 3.4), (0, 3.0)], (-12.2, .6, 1.5))
    m.box("kayu", (9, .3, 1.1), (-5, 7.6, -6.1))
    for i, x in enumerate((-8.6, -7, -5.2, -3.4, -1.6)):
        m.lathe(("tembikar", "besi")[i % 2], [(.45, 0), (.6, .6), (.4, 1.0), (0, 1.0)], (x, 7.75, -6.1), 8)


def lumbung():
    m = Model("lumbung")
    posts(m, 11, 9, 4.2, 1.15)
    for z in (-5.4, 0, 5.4):
        m.box("kayu", (14.4, .8, .9), (0, 4.1, z), rough=.03)
    m.box("papan", (14, .5, 12), (0, 4.7, 0))
    m.solid((14, 9.4, 12, 0, 9.2, 0))
    y0, y1 = 4.9, 13.2
    for z in (-5, 5):
        for a, b in ((-6, -2.2), (2.2, 6)) if z > 0 else ((-6, 6),):
            m.boards(a, b, y0, y1, 3 if z > 0 else 9, at=z, slack=0)
    m.boards(-2.2, 2.2, 12, y1, 3, at=5, slack=0)
    for x in (-6, 6):
        m.boards(-5, 5, y0, y1, 8, along="z", at=x, slack=0)
        for i in range(7):  # the gable, in boards under the slope
            z = -4.3 + i * 1.43
            m.box("kayu", (.4, max(.4, 4.4 * (1 - abs(z) / 5.2)), 1.33), (x, y1 + max(.4, 4.4 * (1 - abs(z) / 5.2)) / 2, z), rough=.03)
        for z in (-5, 5):
            m.box("kayu", (.95, y1 - y0 - .7, .95), (x, (y0 + y1) / 2 - .35, z), rough=.03)
        m.box("kayu", (.6, .6, 9.6), (x * 1.03, y1 - .3, 0))
    m.box("arang", (4.4, 7, .2), (0, 8.5, 4.95))
    for i in range(4):
        m.box("kayu", (1.02, 6.7, .3), (-1.6 + i * 1.06, 8.4, 5.2), rough=.03)
    for y in (6.2, 10.6):
        m.box("kayu", (4.2, .7, .25), (0, y, 5.45))
    m.beam("kayu", (-1.8, 6.4, 5.45), (1.8, 10.4, 5.45), .5)
    for x in (-2.4, 2.4):
        m.box("kayu", (.55, 7.4, .6), (x, 8.5, 5.25))
    m.box("kayu", (5.6, .6, .7), (0, 12.2, 5.3))
    m.box("besi", (.35, 1.0, .4), (1.5, 8.4, 5.5))
    m.tiled(13, 10, 13.4, 18.4, over=1.9, rows=5)
    for x in (-1.7, 1.7):
        m.beam("kayu", (x, 5.0, 6.2), (x, .1, 9.8), .6)
    for i in range(6):
        m.box("kayu", (3.7, .3, .95), (0, .65 + i * .78, 9.4 - i * .57), rough=.04)
        m.solid((3.6, .8, .9, 0, .4 + i * .78, 9.4 - i * .57))
    for at, yaw in (((-9.2, 0, 3.4), 8), ((-9.4, 0, .4), -6), ((-9.2, 1.7, 1.9), 12)):
        m.sack((4.2, 1.9, 2.8), at, yaw)
    m.lathe("bambu", [(1.3, 0), (1.8, 2.0), (1.95, 2.1), (1.7, 1.9), (1.4, 1.6), (0, 1.6)], (9.2, 0, 3.4))
    m.heap("jerami", (3.0, 1.0, 3.0), (9.2, 1.6, 3.4), 4)


def parkir():
    m = Model("atap_parkir")
    posts(m, 15, 9, 8.4, .85)
    for z, y in ((-4.5, 8.5), (4.5, 9.5)):
        m.box("kayu", (17.4, .65, .65), (0, y, z))
    for x in (-7.5, 0, 7.5):
        m.box("kayu", (.5, .5, 12.6), (x, 9.35, 0), tilt=-6.3)
    for i in range(13):
        m.box("kayu", (1.42, .32, 12.6 + rnd.uniform(-.5, .5)), (-8.7 + i * 1.45, 9.8 + rnd.uniform(-.05, .07), rnd.uniform(-.2, .2)), tilt=-6.3, rough=.04)
    m.box("kayu", (18.8, .35, .7), (0, 10.0, 1.2), tilt=-6.3)


def meja():
    m = Model("meja_kemas")
    for i in range(5):
        m.box("kayu", (11 + rnd.uniform(-.2, .2), .5, 1.0), (0, 3.6, -2.1 + i * 1.05), rough=.04)
    for x in (-1, 1):
        for z in (-1, 1):
            m.box("kayu", (.8, 3.4, .8), (x * 4.6, 1.7, z * 1.9), rough=.03)
        m.box("kayu", (.45, .6, 4.2), (x * 4.6, 1.2, 0))
        m.beam("kayu", (x * 4.6, 1.4, 0), (x * 2.2, 3.4, 0), .4)
    m.box("kayu", (9.2, .5, .45), (0, 1.2, 0))
    m.solid((11, 3.8, 5.2, 0, 1.9, 0))
    m.sack((4.4, 1.6, 2.9), (-2.7, 3.85, 0), 6)
    m.sack((4.3, 1.5, 2.8), (-2.5, 5.3, .1), -9)
    m.sack((4.2, 1.7, 2.7), (.6, 0, -.2), 4)
    m.box("hijau", (1.9, 1.3, 1.9), (2.9, 4.5, 0), taper=.62)
    m.lathe("besi", [(.25, 0), (.25, .4), (1.5, .55), (1.6, .75), (0, .6)], (2.9, 5.1, 0))
    m.box("bulu", (1.0, .8, .1), (2.9, 4.5, .86), tilt=-16)


def kompos():
    m = Model("kompos")
    for i in (-1, 1):
        x = i * 3.6
        for y in range(3):
            for z in (-3, 3):
                m.box("kayu", (7.0, .95, .35), (x, .7 + y * 1.2, z + rnd.uniform(-.05, .05)), rough=.04)
            for dx in (-3.35, 3.35):
                m.box("kayu", (.35, .95, 6), (x + dx, .7 + y * 1.2, 0), rough=.04)
        for dx in (-3.35, 3.35):
            for z in (-3, 3):
                m.box("kayu", (.75, 4.2, .75), (x + dx, 2.1, z), rough=.03)
        m.box("kompos", (6.6, 1.4, 5.8), (x, 1.6, 0))
        m.heap("kompos", (6.6, 1.7, 5.8), (x, 2.1, 0), 20 + i)
    m.solid((14.4, 3.6, 6.4, 0, 1.8, 0))
    m.heap("kompos", (8.6, 3.4, 6.4), (-3.2, 0, 7.6), 23, 13, 5)
    m.heap("jerami", (4.8, 1.8, 3.8), (4.2, 0, 7), 24)
    rng = random.Random(8)
    for _ in range(9):
        tuft(m, "daun", rng, rng.uniform(-6.5, 6.5), 2.9 if rng.random() < .6 else 0, rng.uniform(-2, 2), 2, (.5, 1.1), .3)
    m.tube("kayu", [(1.6, .3, 9.6), (.4, 5.6, 4.2)], .17, 6)  # the fork stuck beside the heap
    m.box("besi", (1.5, .16, .3), (1.6, .5, 9.6))


def kandang():
    """The pen, 36 x 40, with a shed at the back; the gate stands open towards +x (the yard's path)."""
    m = Model("kandang_besar")

    def rail(a, b):
        n = max(1, round(math.dist(a, b) / 6))
        for i in range(n + 1):
            x, z = a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n
            m.tube("kayu", [(x, 0, z), (x, 4.7 + rnd.uniform(-.2, .2), z)], .48, 7, .42)
        for y in (1.2, 2.5, 3.8):
            for i in range(n):
                p, q = [(a[0] + (b[0] - a[0]) * t / n, a[1] + (b[1] - a[1]) * t / n) for t in (i, i + 1)]
                m.beam("kayu", (p[0], y + rnd.uniform(-.12, .12), p[1]), (q[0], y + rnd.uniform(-.12, .12), q[1]), .52)
        m.solid((abs(b[0] - a[0]) + .8, 4.4, abs(b[1] - a[1]) + .8, (a[0] + b[0]) / 2, 2.2, (a[1] + b[1]) / 2))

    x, z = 18, 20
    for a, b in (((-x, -z), (x, -z)), ((-x, -z), (-x, z)), ((-x, z), (x, z)), ((x, -z), (x, 0)), ((x, 7), (x, z))):
        rail(a, b)
    for y in (1.2, 2.5, 3.8):  # the open gate leaf
        m.beam("kayu", (x, y, 0), (x + 5.4, y, -3.2), .5)
    m.beam("kayu", (x, 1.2, 0), (x + 5.4, 3.8, -3.2), .45)
    m.box("kayu", (.65, 4.2, .65), (x + 5.4, 2.4, -3.2))
    for px in (-15.5, -5, 5.5):  # the shed
        for pz, h in ((-18, 8), (-8, 10.4)):
            m.box("kayu", (1, h, 1), (px, h / 2, pz), rough=.04)
            m.solid((1, h, 1, px, h / 2, pz))
        m.box("kayu", (.6, .6, 14), (px, 9.1, -13), tilt=-13.5)
    for pz, y in ((-18, 8), (-8, 10.4)):
        m.box("kayu", (23.5, .65, .65), (-5, y, pz))
    for i in range(17):
        m.box("kayu", (1.44, .34, 14 + rnd.uniform(-.7, .5)), (-16.7 + i * 1.47, 9.7 + rnd.uniform(-.05, .08), -13 + rnd.uniform(-.2, .2)), tilt=-13.5, rough=.05)
    m.boards(-15.5, 5.5, .3, 7.2, 14, at=-18.2)
    for sx in (-15.7, 5.7):
        for y in range(4):
            m.box("kayu", (.4, 1.05, 9.6), (sx, 1.0 + y * 1.2, -13.2), rough=.05)
        m.solid((.4, 4.8, 9.6, sx, 2.6, -13.2))
    m.heap("jerami", (8.6, 2.8, 6), (-10, 0, -14), 31, 13, 5)
    m.box("jerami", (4.4, 2.2, 2.6), (-1, 1.1, -15.2), yaw=5, rough=.12)
    m.box("jerami", (4.2, 2.1, 2.6), (2.6, 1.05, -14), yaw=-14, rough=.12)
    m.box("jerami", (4.2, 2.1, 2.6), (.5, 3.2, -15), yaw=9, rough=.12)
    m.box("kayu", (8.4, .35, 2.5), (8, 1.0, 15))
    for s in (-1, 1):
        m.box("kayu", (8.6, 1.6, .4), (8, 1.8, 15 + s * 1.25), tilt=s * 8, rough=.04)
        m.box("kayu", (.4, 1.6, 2.5), (8 + s * 4.1, 1.8, 15), rough=.04)
        m.box("kayu", (.7, 1.5, 3.1), (8 + s * 3, .75, 15))
    m.box("air", (7.9, .1, 2.3), (8, 2.25, 15))
    m.solid((8.6, 2.6, 3, 8, 1.3, 15))
    rng = random.Random(4)
    for _ in range(14):
        side = rng.random() < .5
        tuft(m, "daun", rng, rng.uniform(-17, 17) if side else -18.6, 0, 20.6 if side else rng.uniform(-19, 19), 6, (.8, 1.8), .16)


def kambing():
    """A goat, one mesh per picture, facing +z."""
    m = Model("kambing")
    def ball(look, size, at, n=9, k=6):
        v = [(at[0] + math.sin(math.pi * i / k) * math.cos(j * math.tau / n) * size[0] / 2, at[1] - math.cos(math.pi * i / k) * size[1] / 2, at[2] + math.sin(math.pi * i / k) * math.sin(j * math.tau / n) * size[2] / 2) for i in range(k + 1) for j in range(n)]
        m.mesh(look, v, [(i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n) for i in range(k) for j in range(n)])
    ball("bulu", (1.9, 2.0, 3.6), (0, 2.6, 0))
    m.tube("bulu", [(0, 3.0, 1.2), (0, 4.0, 2.0)], .55, 7, .42)
    ball("bulu", (1.05, 1.1, 1.8), (0, 4.3, 2.5))
    ball("jerigen", (.7, .6, .7), (0, 4.1, 3.3), 7, 4)
    for s in (-1, 1):
        m.tube("arang", [(s * .25, 4.7, 2.2), (s * .4, 5.4, 1.9), (s * .5, 5.7, 1.3)], .16, 5, .05)
        m.mesh("bulu", [(s * .4, 4.5, 2.1), (s * 1.3, 4.3, 1.9), (s * .5, 4.2, 2.3)], [(0, 1, 2), (2, 1, 0)])
        m.box("arang", (.12, .2, .2), (s * .47, 4.5, 2.75))
        for z in (-1.1, 1.0):
            m.tube("bulu", [(s * .6, 2.2, z), (s * .6, .4, z)], .28, 6, .2)
            m.box("arang", (.42, .4, .5), (s * .6, .2, z + .03))
    m.tube("jerigen", [(0, 3.8, 3.1), (0, 3.1, 3.2)], .2, 5, .03)
    m.tube("bulu", [(0, 3.2, -1.7), (0, 3.7, -2.1)], .22, 5, .08)


def jemuran():
    """The kerb of the drying floor, 48 x 14, open towards the path (-x) and the front; a rake and a basket."""
    m = Model("lantai_jemur")
    for z, runs in ((-6.7, ((-24, 24),)), (6.7, ((-24, -8), (2, 24)))):
        for a, b in runs:
            m.box("beton", (b - a, 1.1, .8), ((a + b) / 2, .55, z), taper=.98)
            m.solid((b - a, 1.1, .8, (a + b) / 2, .55, z))
    m.box("beton", (.8, 1.1, 14), (23.6, .55, 0))
    m.solid((.8, 1.1, 14, 23.6, .55, 0))
    m.tube("kayu", [(12, .35, 4.6), (20.5, 1.35, 6.6)], .17, 6)
    m.box("kayu", (.4, .3, 3), (12, .4, 4.6), yaw=14)
    for i in range(6):
        m.box("kayu", (.15, .7, .15), (12 + (i - 2.5) * .12, .25, 4.6 + (i - 2.5) * .5))
    m.lathe("bambu", [(1.2, 0), (1.7, 1.8), (1.85, 1.95), (1.6, 1.8), (1.35, 1.4), (0, 1.4)], (-4, 0, 9))
    m.heap("jerami", (2.9, .9, 2.9), (-4, 1.4, 9), 9)


def pagar():
    """Bamboo picket fence, 10.8 wide, the middle on the line."""
    m = Model("pagar_lahan")
    m.tube("kayu", [(-5.4, 0, 0), (-5.4, 5.2, 0)], .52, 7, .46)
    for y in (1.5, 3.5):
        m.tube("bambu", [(-5.4, y + rnd.uniform(-.1, .1), .1), (5.4, y + rnd.uniform(-.1, .1), .1)], .24, 6)
    for i in range(8):
        x, h = -4.2 + i * 1.2, 4.4 + rnd.uniform(-.35, .35)
        m.tube("bambu", [(x, .1, -.22), (x + rnd.uniform(-.12, .12), h, -.22)], .21, 5, .16)
    m.solid((10.8, 5, .8, 0, 2.5, 0))


def gerbang():
    """One leaf of the open gate, hinge at the origin, reaching 6 studs along +x."""
    m = Model("pintu_lahan")
    m.box("kayu", (1.2, 6.4, 1.2), (0, 3.2, 0), rough=.04)
    m.box("kayu", (1.5, .4, 1.5), (0, 6.5, 0), taper=.6)
    for i in range(5):
        m.box("kayu", (.95, 4.3 + i * .22, .35), (1.4 + i * 1.1, 2.7 + i * .11, 0), rough=.04)
    for y in (1.3, 3.8):
        m.box("kayu", (5.8, .55, .3), (3.5, y, .3))
    m.beam("kayu", (.9, 1.4, .32), (6, 3.8, .32), .45)
    m.solid((1.2, 6.4, 1.2, 0, 3.2, 0))


def pompa():
    """The diesel pump house (refs/pompa_diesel.jpg), kept for an upgrade. Water leaves towards +z."""
    m = Model("rumah_pompa")
    m.box("beton", (17, .8, 14), (0, .4, 0), rough=.06)
    m.solid((17, .8, 14, 0, .4, 0))
    m.box("bata", (15, 9, .8), (0, 5.2, -6.2))
    m.box("beton", (15.4, 1.1, 1.1), (0, 1.1, -6.2))
    m.solid((16, 9, .8, 0, 5, -6.2))
    m.box("arang", (4, 2, .2), (0, 6.6, -6.65))
    for i in range(5):
        for s in (-1, 1):
            m.beam("kayu", (-1.8 + i * .9, 5.6, -6.75), (-1.8 + i * .9 + s * .9, 7.6, -6.75), .14)
    for x, y, w, h in ((0, 7.75, 4.8, .45), (0, 5.45, 4.8, .45), (-2.2, 6.6, .45, 2.4), (2.2, 6.6, .45, 2.4)):
        m.box("kayu", (w, h, .5), (x, y, -6.7))
    for x in (-1, 1):
        m.box("bata", (.8, 9, 4.4), (x * 7.6, 5.2, -3.8))
        m.solid((.8, 9, 5, x * 7.6, 5, -3.8))
        for z in (-6.2, -1.2):
            m.box("beton", (1.5, 9.2, 1.5), (x * 7.6, 5.2, z), rough=.06)
            m.box("batu", (2.1, 1.5, 2.1), (x * 7.6, 1.2, z), taper=.85, rough=.06)
        m.box("kayu", (1.05, 9, 1.05), (x * 7.6, 5.2, 5.8), rough=.04)
        m.box("batu", (2.0, 1.6, 2.0), (x * 7.6, 1.1, 5.8), taper=.8, rough=.06)
        m.solid((1.05, 9, 1.05, x * 7.6, 5, 5.8))
        for a in ((-x * 2.6, 0), (0, -2.6)):
            m.beam("kayu", (x * 7.6, 6.9, 5.8), (x * 7.6 + a[0], 9.5, 5.8 + a[1]), .55)
        for i in range(4):
            z = -5.2 + i * 1.05
            h = 3.7 * (1 - abs(z) / 6.6)
            m.box("bata", (.8, h, 1.05), (x * 7.6, 9.6 + h / 2, z))
        m.box("kayu", (.7, .7, 12.2), (x * 7.6, 9.6, 0))
        m.box("kayu", (.7, 3.6, .7), (x * 7.6, 11.6, 0))
    for z in (-6.2, 5.8):
        m.box("kayu", (18.6, .75, .75), (0, 9.9, z))
    # corrugated sheets, laid a little crooked, two rows on each side
    slope = math.atan2(3.7, 6.5)
    for s in (-1, 1):
        for row in range(2):
            for c in range(4):
                w, a, b = 5.0, row * 4.5 - .1, row * 4.5 + 5.0
                x0, lift, n = -9.7 + c * 4.85, .15 + .12 * (c % 2) - row * .12, 16
                v, uv = [], []
                for q in (a, b + rnd.uniform(-.25, .25)):
                    for j in range(n + 1):
                        h = lift + .13 * math.cos(j * math.pi / 1)
                        v.append((x0 + w * j / n, 13.9 - math.sin(slope) * q + math.cos(slope) * h, s * (math.cos(slope) * q + math.sin(slope) * h)))
                f = [(j, n + 1 + j, n + 2 + j, j + 1) for j in range(n)]
                o = rnd.random()
                uv = [[(j / 16 + o, 0 + o), (j / 16 + o, .7 + o), ((j + 1) / 16 + o, .7 + o), ((j + 1) / 16 + o, o)] for j in range(n)]
                if s < 0:
                    f, uv = [tuple(reversed(q)) for q in f], [list(reversed(q)) for q in uv]
                m.mesh("seng", v, f + [tuple(reversed(q)) for q in f], uv + [list(reversed(q)) for q in uv])
    for i in range(3):
        m.box("seng", (6.7, .25, 1.7), (-6.4 + i * 6.4, 14.25 + (i % 2) * .1, 0), roll=rnd.uniform(-1, 1))
    # the engine
    for z in (-1.6, 1.6):
        m.box("kayu", (9, .7, .8), (-.4, 1.15, z), rough=.04)
    m.tube("hijau", [(-3.7, 3.8, -1.7), (-3.7, 3.8, 1.5)], 2.15, 14)
    m.tube("hijau", [(-3.7, 3.8, 1.4), (-3.7, 3.8, 1.75)], 2.4, 14)
    for i in range(8):
        a = i * math.tau / 8
        m.box("besi", (.3, .3, .25), (-3.7 + math.cos(a) * 2.1, 3.8 + math.sin(a) * 2.1, 1.85))
    m.box("hijau", (4.6, 3.0, 3.2), (-.2, 3.0, -.1), taper=.95)
    for i in range(5):
        m.box("hijau", (.22, 2.0, 3.6), (-1.6 + i * .7, 3.4, -.1))
    m.box("hijau", (4.4, 1.7, 3), (-.2, 5.5, -.1), taper=.88)
    m.lathe("besi", [(.5, 0), (.5, .35), (0, .4)], (-.2, 6.3, -.1), 8)
    for x, r in ((3.0, 2.1), (5.4, 1.1)):  # flywheel and pulley with spokes
        m.tube("besi", [(x, 3.4, 1.5), (x, 3.4, 2.1)], r, 16)
        m.tube("arang", [(x, 3.4, 2.05), (x, 3.4, 2.14)], r * .78, 16)
        for i in range(3):
            a = i * math.pi / 3 + .4
            m.beam("hijau", (x - math.cos(a) * r * .8, 3.4 - math.sin(a) * r * .8, 2.18), (x + math.cos(a) * r * .8, 3.4 + math.sin(a) * r * .8, 2.18), .34)
        m.tube("besi", [(x, 3.4, .4), (x, 3.4, 2.5)], .3, 8)
    for s in (-1, 1):
        m.beam("arang", (3.0, 3.4 + s * 2.0, 1.8), (5.4, 3.4 + s * 1.05, 1.8), .22)
    m.box("hijau", (2, 2, 2.2), (5.4, 2.6, .2))
    m.tube("besi", [(-3.7, 3.8, 1.7), (-3.7, 3.8, 5.0), (-3.7, 3.6, 6.0), (-3.7, 3.0, 6.7), (-3.7, 2.0, 7.0)], .85, 10)
    m.tube("besi", [(-3.7, 3.8, 3.2), (-3.7, 3.8, 3.6)], 1.2, 10)
    m.tube("seng", [(1.6, 6.2, -1), (1.6, 15.6, -1), (1.6, 16.6, -.6), (1.6, 17.0, .4)], .5, 9)
    m.tube("besi", [(-5.9, 3.8, -.6), (-6.4, 4.4, -.6), (-6.4, 5.2, -.6)], .25, 7)
    m.tube("besi", [(-6.4, 5.2, -.6), (-6.4, 7.0, -.6)], .75, 9)
    m.tube("besi", [(-6.4, 7.0, -.6), (-6.4, 8.0, -.6), (-6.4, 8.3, 0)], .24, 7)
    m.solid((8, 5.6, 4.4, -.5, 3, 0))
    # jerrycan and toolbox
    m.box("jerigen", (2.3, 2.9, 1.4), (5.8, 2.3, 4.6), yaw=16, taper=.92)
    m.beam("jerigen", (5.2, 4.1, 4.8), (6.5, 4.1, 4.4), .35)
    m.box("tembikar", (.6, .5, .6), (5.0, 4.0, 4.85), yaw=16)
    m.box("kayu", (2.6, 1.2, 1.4), (10.2, .6, 1.6), yaw=-8)
    m.beam("kayu", (9.1, 1.9, 1.5), (11.3, 1.9, 1.75), .28)
    rng = random.Random(3)
    for x, z in ((-9, -5), (-9.2, 2), (9, -4), (9.1, 5.6), (-5, -7.6), (3, -7.5), (6, 7.6)):
        tuft(m, "daun", rng, x, 0, z, 8, (1.2, 2.4), .18)


# ---- output -----------------------------------------------------------------------------------

def material(look):
    mat = bpy.data.materials.new(look)
    mat.use_nodes = True
    mat.use_backface_culling = True
    tree = mat.node_tree
    shader = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    image = tree.nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(os.path.join(HERE, "textures", look + ".png"))
    tree.links.new(image.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = .25 if look in ("air", "basah") else .9
    return mat


def make():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    mats = {look: material(look) for look in SCALE}
    centres, tris = {}, {}
    for name, parts in MODELS.items():
        for look, (verts, faces, uvs) in parts.items():
            mesh = bpy.data.meshes.new(f"{name}__{look}")
            lo = [min(v[a] for v in verts) for a in range(3)]
            hi = [max(v[a] for v in verts) for a in range(3)]
            c = [(a + b) / 2 for a, b in zip(lo, hi)]
            mesh.from_pydata([(v[0] - c[0], -(v[2] - c[2]), v[1] - c[1]) for v in verts], [], faces)
            layer = mesh.uv_layers.new(name="UVMap")
            for poly, uv in zip(mesh.polygons, uvs):
                for loop, t in zip(poly.loop_indices, uv):
                    layer.data[loop].uv = t
                poly.use_smooth = look in SMOOTH
            mesh.materials.append(mats[look])
            if look in SMOOTH:
                mesh.set_sharp_from_angle(angle=math.radians(50))
            o = bpy.data.objects.new(mesh.name, mesh)
            o.location = (c[0], -c[2], c[1])
            bpy.context.scene.collection.objects.link(o)
            centres[mesh.name] = c
            mesh.calc_loop_triangles()
            tris[name] = tris.get(name, 0) + len(mesh.loop_triangles)
    return centres, tris


def write_data(centres):
    out = ["-- Generated by assets/kebun/build_kebun.py. Middles of the meshes in kebun.glb (<model>__<look>) and box colliders",
           "-- { w, h, d, x, y, z } per model.", "return {", "\tcentres = {"]
    out += ["\t\t%s = { %.3f, %.3f, %.3f }," % (k, *c) for k, c in sorted(centres.items())]
    out += ["\t},", "\tboxes = {"]
    out += ["\t\t%s = {\n%s\t\t}," % (k, "".join("\t\t\t{ %s },\n" % ", ".join("%g" % round(x, 2) for x in b) for b in v)) for k, v in sorted(BOXES.items())]
    out += ["\t},", "}", ""]
    with open(DATA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out))


def stage():
    scene = bpy.context.scene
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = engine
            break
        except TypeError:
            continue
    sun = bpy.data.objects.new("matahari", bpy.data.lights.new("matahari", "SUN"))
    sun.data.energy, sun.data.angle, sun.data.color = 2.5, .03, (1, .94, .84)
    sun.rotation_euler = (math.radians(42), math.radians(14), math.radians(38))
    scene.collection.objects.link(sun)
    world = scene.world or bpy.data.worlds.new("langit")
    scene.world = world
    world.use_nodes = True
    back = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    back.inputs[0].default_value, back.inputs[1].default_value = (.72, .82, .95, 1), .55
    scene.view_settings.view_transform = "Standard"
    floor = bpy.data.meshes.new("lantai")
    floor.from_pydata([(-300, -300, 0), (300, -300, 0), (300, 300, 0), (-300, 300, 0)], [], [(0, 1, 2, 3)])
    floor.materials.append(bpy.data.materials.new("lantai"))
    floor.materials[0].use_nodes = True
    next(n for n in floor.materials[0].node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (.36, .27, .17, 1)
    floor = bpy.data.objects.new("lantai", floor)
    floor.location.z = -1.6  # below the water of the lowest terrace
    scene.collection.objects.link(floor)


def shot(path, eye, at, names, lens=35):
    scene = bpy.context.scene
    for o in scene.objects:
        if o.type == "MESH":
            o.hide_render = o.name != "lantai" and o.name.split("__")[0].split(".")[0] not in names
    cam = scene.camera or bpy.data.objects.new("kamera", bpy.data.cameras.new("kamera"))
    if not scene.camera:
        scene.collection.objects.link(cam)
        scene.camera = cam
    cam.data.lens, cam.data.clip_end = lens, 2000
    b = lambda p: Vector((p[0], -p[2], p[1]))
    cam.location = b(eye)
    cam.rotation_euler = (b(at) - b(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.render.resolution_x, scene.render.resolution_y = 1400, 900
    scene.render.image_settings.file_format = "JPEG"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    garden()
    rnd.seed(20261224)  # the yard does not change with the garden
    for f in (dapur, lumbung, parkir, meja, kompos, kandang, kambing, jemuran, pagar, gerbang, pompa):
        f()
    centres, tris = make()
    write_data(centres)
    L.write({k.split("__")[0]: c for k, c in centres.items() if k.startswith("petak") or k.endswith("__liar")})
    print("TRIS", {k: v for k, v in tris.items() if not k.startswith(("petak", "liar", "basah"))},
          "beds", {k: tris[k] for k in ("petak_01", "liar_01")})
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "kebun.glb"), export_format="GLB", export_cameras=False, export_lights=False)
    if "render" in sys.argv:
        stage()
        P = lambda n: os.path.join(HERE, "preview", n)
        wild = tuple(range(3, 17))
        names = {"kebun_utama"} | {f"{'liar' if i in wild else 'petak'}_{i:02d}" for i in range(1, 17)} | {"_air"}
        for a in (q for q in L.water_areas() if q[0] == "utama"):  # stands in for the map's own water
            sheet = bpy.data.meshes.new("_air")
            sheet.from_pydata([(a[1], -a[2], a[5]), (a[3], -a[2], a[5]), (a[3], -a[4], a[5]), (a[1], -a[4], a[5])], [], [(3, 2, 1, 0)])
            sheet.uv_layers.new(name="UVMap")
            sheet.materials.append(bpy.data.materials["air"])
            bpy.context.scene.collection.objects.link(bpy.data.objects.new("_air", sheet))
        shot(P("kebun.jpg"), (56, 58, 74), (1, 0, 3), names)
        shot(P("kebun_dekat.jpg"), (34, 14, 50), (16, 0, 26), names)
        shot(P("kebun_atas.jpg"), (0, 105, 12), (0, 0, 2), names)
        spots = {"dapur": (-36, 0), "lumbung": (-4, 0), "atap_parkir": (24, 0), "meja_kemas": (46, 4), "kompos": (-38, 34), "rumah_pompa": (-10, 32),
                 "kandang_besar": (42, 44), "kambing": (40, 48), "pagar_lahan": (-56, 40), "pintu_lahan": (-58, 20), "lantai_jemur": (-26, 58)}
        for o in bpy.context.scene.objects:
            n = o.name.split("__")[0]
            if n in spots:
                o.location.x += spots[n][0]
                o.location.y -= spots[n][1]
        shot(P("halaman.jpg"), (0, 52, 112), (2, 2, 22), set(spots))
        shot(P("dapur_lumbung.jpg"), (-14, 15, 38), (-20, 7, 0), {"dapur", "lumbung"}, 32)
        shot(P("pompa.jpg"), (4, 14, 60), (-9, 7, 32), {"rumah_pompa"}, 36)


main()
