"""VERSION 1, kept for reference (plain colours, fewer shapes). The game uses ../build_kebun.py.

Garden beds, channel and yard buildings for the big plots, after the owner's pictures in refs/ (without solar panels).

blender --background --python assets/kebun/build_kebun.py            builds, writes the data files, exports kebun.glb
blender --background --python assets/kebun/build_kebun.py -- render  also renders preview/*.jpg

One mesh per material, named <model>__<look>; the looks are Roblox materials (LOOKS), so the file carries no pictures.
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

DATA = os.path.join(HERE, "kebun_data.luau")
LOOKS = {  # Roblox material, colour
    "rumput": ("Grass", (112, 150, 76)), "bumi": ("Ground", (134, 96, 62)), "tanah": ("Ground", (104, 70, 46)),
    "liar": ("LeafyGrass", (104, 138, 66)), "air": ("Glass", (92, 156, 178)), "basah": ("Glass", (112, 146, 150)),
    "beton": ("Concrete", (176, 172, 160)), "batu": ("Cobblestone", (150, 148, 138)), "kayu": ("Wood", (134, 92, 56)),
    "papan": ("WoodPlanks", (160, 114, 70)), "genteng": ("ClayRoofTiles", (186, 86, 56)), "bata": ("Brick", (182, 98, 68)),
    "seng": ("CorrodedMetal", (170, 92, 66)), "besi": ("Metal", (120, 124, 126)), "hijau": ("Metal", (62, 112, 76)),
    "karung": ("Fabric", (214, 190, 142)), "kompos": ("Mud", (82, 58, 40)), "arang": ("Slate", (48, 46, 46)),
    "jerami": ("Sand", (214, 178, 98)), "jerigen": ("SmoothPlastic", (222, 206, 164)), "daun": ("LeafyGrass", (86, 134, 58)),
}
MODELS = {}  # model -> look -> (verts, faces)
BOXES = {}


class Model:
    def __init__(self, name):
        self.name, self.parts = name, MODELS.setdefault(name, {})

    def mesh(self, look, verts, faces):
        v, f = self.parts.setdefault(look, ([], []))
        n = len(v)
        v += [tuple(p) for p in verts]
        f += [tuple(i + n for i in face) for face in faces]

    def box(self, look, size, at, yaw=0, tilt=0, roll=0, taper=1.0):
        w, h, d = (s / 2 for s in size)
        m = Matrix.Translation(Vector(at)) @ Matrix.Rotation(math.radians(yaw), 4, "Y") @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Z")
        pts = [m @ Vector((x * w * (taper if y > 0 else 1), y * h, z * d * (taper if y > 0 else 1))) for y in (-1, 1) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self.mesh(look, pts, [(0, 1, 2, 3), (7, 6, 5, 4), (4, 5, 1, 0), (5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)])

    def beam(self, look, a, b, thick):
        """A square bar from a to b."""
        self.tube(look, [a, b], thick * .707, 4)

    def tube(self, look, path, r, n=8):
        path = [Vector(p) for p in path]
        rings = []
        for i, p in enumerate(path):
            t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            side = t.cross(Vector((0, 1, 0)))
            side = side.normalized() if side.length > .01 else Vector((1, 0, 0))
            up = side.cross(t).normalized()
            rings.append([p + side * math.cos((j + .5) * math.tau / n) * r + up * math.sin((j + .5) * math.tau / n) * r for j in range(n)])
        verts = [q for ring in rings for q in ring]
        faces = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(path) - 1) for j in range(n)]
        faces += [tuple(reversed(range(n))), tuple(range((len(path) - 1) * n, len(path) * n))]
        self.mesh(look, verts, faces)

    def lump(self, look, size, at, seed=0, flat=True):
        """A soft heap or sack: a squashed ball."""
        rng, verts, faces, n, m = random.Random(seed), [], [], 9, 5
        for i in range(m + 1):
            a = -math.pi / 2 * (0 if flat else 1) + (math.pi / 2 if flat else math.pi) * i / m
            for j in range(n):
                b = j * math.tau / n
                k = 1 + rng.uniform(-.09, .09)
                verts.append((at[0] + math.cos(a) * math.cos(b) * size[0] / 2 * k, at[1] + math.sin(a) * size[1] / (1 if flat else 2) * k,
                              at[2] + math.cos(a) * math.sin(b) * size[2] / 2 * k))
        for i in range(m):
            for j in range(n):
                faces.append((i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n))
        self.mesh(look, verts, faces)

    def gable(self, look, wide, deep, eave, ridge, at=(0, 0), over=1.2, thick=.45):
        """A roof with its ridge along x."""
        x, z = at
        for s in (-1, 1):
            run, rise = deep / 2 + over, ridge - eave
            slope = math.degrees(math.atan2(rise, deep / 2))
            length = run / math.cos(math.radians(slope))
            mid = (x, ridge - rise * (run / 2) / (deep / 2) + thick / 2, z + s * run / 2)
            self.box(look, (wide + over * 2, thick, length + .1), mid, tilt=s * slope)
        self.box(look, (wide + over * 2 + .2, .5, .9), (x, ridge + thick * .9, z))

    def solid(self, *boxes):
        BOXES.setdefault(self.name, []).extend(boxes)


# ---- the garden -------------------------------------------------------------------------------

def strip(m, look, line, half, y, wall=0.0, drop=1.2):
    """A ribbon along a line of (u, v, y): water, or with `wall` two kerbs with the space between left open."""
    sides = []
    for i, p in enumerate(line):
        a, b = line[max(i - 1, 0)], line[min(i + 1, len(line) - 1)]
        dx, dz = b[0] - a[0], b[1] - a[1]
        n = math.hypot(dx, dz)
        sides.append((-dz / n, dx / n))
    if not wall:
        v = [(p[0] + s[0] * half * k, p[2] + y, p[1] + s[1] * half * k) for p, s in zip(line, sides) for k in (-1, 1)]
        m.mesh(look, v, [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(len(line) - 1)])
        return
    for k in (-1, 1):
        v = []
        for p, s in zip(line, sides):
            for off, h in ((half - wall, -drop), (half - wall, y), (half, y), (half, -drop)):
                v.append((p[0] + s[0] * off * k, (p[2] + h) if h > 0 else -.3, p[1] + s[1] * off * k))
        f = [(i * 4 + j, i * 4 + j + 1, i * 4 + j + 5, i * 4 + j + 4) for i in range(len(line) - 1) for j in range(3)]
        n = len(v) - 4
        f += [(0, 1, 2, 3), (n + 3, n + 2, n + 1, n)]
        m.mesh(look, v, f if k > 0 else [tuple(reversed(q)) for q in f])


def tuft(m, look, rng, x, y, z, blades, high, half):
    for _ in range(blades):
        a, h, lean = rng.uniform(0, math.tau), rng.uniform(*high), rng.uniform(.3, .9)
        dx, dz = math.cos(a), math.sin(a)
        m.mesh(look, [(x - dz * half, y, z + dx * half), (x + dz * half, y, z - dx * half), (x + dx * lean, y + h, z + dz * lean)], [(0, 1, 2), (2, 1, 0)])


def terrace_at(v):
    """Ground level of the channel: it falls a step where each row of beds begins."""
    row = max(0, min(3, int((v - L.TOP) / ((L.D / 2 - L.TOP) / 4))))
    return L.STEP * (3 - row)


def garden():
    beds = L.beds()
    for b in beds:
        m = Model("kebun_" + b["section"])
        p, base = b["p"], b["base"]
        outer, lip, inner = L.outline(p, 0), L.outline(p, L.INSET - .35), L.outline(p, L.INSET + .1)
        n = len(outer)
        ring = lambda pts, y: [(q[0], base + y, q[1]) for q in pts]
        loop = [(n + i, n + (i + 1) % n, (i + 1) % n, i) for i in range(n)]
        m.mesh("rumput", ring(outer, L.GRASS) + ring(lip, L.GRASS + .1) + ring(inner, L.GRASS - .16),
               loop + [tuple(i + n for i in f) for f in loop])
        m.mesh("bumi", ring(inner, L.GRASS - .16) + ring(inner, L.SOIL - .3), loop)
        m.mesh("bumi", [(q[0], -.4, q[1]) for q in outer] + ring(outer, L.GRASS), loop)
        rng = random.Random(b["row"] * 7 + b["col"])
        for _ in range(5):  # tufts on the bunds
            i = rng.randrange(n)
            k = rng.uniform(.3, .7)
            tuft(m, "daun", rng, outer[i][0] * k + lip[i][0] * (1 - k), base + L.GRASS, outer[i][1] * k + lip[i][1] * (1 - k), 5, (.7, 1.5), .22)
    for i, b in enumerate(beds, 1):
        p, base = b["p"], b["base"]
        at = lambda s, t, inset: L.point(p, s, t, inset)
        ridges, segs = 7, 6
        v = []
        for r in range(ridges * 2 + 1):
            t = r / (ridges * 2)
            for q in range(segs + 1):
                s = q / segs
                edge = min(q, segs - q, r, ridges * 2 - r) == 0
                wob = .07 * math.sin(q * 2.3 + r + i)
                x, z = at(s, t, L.INSET - .25)
                v.append((x, base + L.SOIL + (0 if edge else (.3 + wob if r % 2 else -.02)), z))
        row = segs + 1
        faces = [(r * row + q, (r + 1) * row + q, (r + 1) * row + q + 1, r * row + q + 1) for r in range(ridges * 2) for q in range(segs)]
        Model(f"petak_{i:02d}").mesh("tanah", v, faces)
        # flooded: a sheet that covers the furrows but for their backs
        flat = [(x, base + L.SOIL + .2, z) for x, z in L.outline(p, L.INSET)]
        c = (sum(q[0] for q in flat) / len(flat), flat[0][1], sum(q[2] for q in flat) / len(flat))
        Model(f"basah_{i:02d}").mesh("basah", flat + [c], [((k + 1) % len(flat), k, len(flat)) for k in range(len(flat))])
        # wild: a bumpy lawn with tufts
        rng, m = random.Random(i), Model(f"liar_{i:02d}")
        g, v = 5, []
        for r in range(g + 1):
            for q in range(g + 1):
                edge = min(q, r, g - q, g - r) == 0
                x, z = at(q / g, r / g, L.INSET)
                v.append((x, base + L.SOIL + (0 if edge else rng.uniform(.05, .45)), z))
        m.mesh("liar", v, [(r * 6 + q, (r + 1) * 6 + q, (r + 1) * 6 + q + 1, r * 6 + q + 1) for r in range(g) for q in range(g)])
        for _ in range(9):
            x, z = at(rng.uniform(.12, .88), rng.uniform(.12, .88), L.INSET)
            tuft(m, "liar", rng, x, base + L.SOIL + .1, z, 6, (1.0, 2.3), .16)

    m = Model("kebun_utama")
    # the feeder comes in under the fence, along the back, to the sluice gate at the head of the channel
    high = L.STEP * 3
    head = L.channel_u(L.TOP - 2)
    feeder = [(-L.W / 2 + i * (head + 3.2 + L.W / 2) / 10, L.CANAL_V, high) for i in range(11)]
    strip(m, "batu", feeder, L.HALF, L.GRASS + .25, wall=.9)
    strip(m, "air", feeder, L.HALF - .85, L.GRASS - .25)
    m.box("batu", (1, high + L.GRASS + .3, L.HALF * 2), (head + 3.4, (high + L.GRASS + .25) / 2, L.CANAL_V))
    m.box("beton", (1.4, 2.6 + high, 6.4), (-L.W / 2 + .4, high / 2 + 1.1, L.CANAL_V))
    m.box("bumi", (L.W, high + .3, .9), (0, high / 2 - .1, -L.D / 2 + .45))
    line = []
    v = L.CANAL_V + 1.4
    while v < L.D / 2 - .01:
        line.append((L.channel_u(max(v, L.TOP - 2)), v, terrace_at(v)))
        v += 2.0
    line.append((L.channel_u(L.D / 2), L.D / 2, 0))
    for row in range(4):  # one piece per terrace, so each ends in a small fall
        part = [q for q in line if abs(q[2] - L.STEP * (3 - row)) < .01]
        nxt = [q for q in line if q[1] > part[-1][1]]
        if nxt:
            part.append((nxt[0][0], nxt[0][1], part[-1][2]))
        strip(m, "batu", part, L.HALF + .15, L.GRASS + .2, wall=.95)
        strip(m, "air", part, L.HALF - .8, L.SOIL)
        if nxt:
            x, z, y = part[-1]
            m.mesh("air", [(x - 1.6, y + L.SOIL, z), (x + 1.6, y + L.SOIL, z), (x + 1.6, y + L.SOIL - L.STEP, z + .35), (x - 1.6, y + L.SOIL - L.STEP, z + .35)], [(3, 2, 1, 0)])
        # a stone spout into the bed on either side, with its little board
        for side in (-1, 1):
            q = part[len(part) // 2]
            x = q[0] + side * (L.HALF + 1.0)
            m.box("batu", (3.4, .8, .5), (x, q[2] + .75, q[1] - 1.0))
            m.box("batu", (3.4, .8, .5), (x, q[2] + .75, q[1] + 1.0))
            m.box("air", (3.6, .12, 1.5), (x, q[2] + L.GRASS - .02, q[1]))
            for z in (-1.0, 1.0):
                m.box("kayu", (.4, 2.0, .4), (q[0] + side * (L.HALF - .3), q[2] + 1.3, q[1] + z))
            m.box("papan", (.22, 1.0, 1.7), (q[0] + side * (L.HALF - .3), q[2] + 1.75, q[1]))
    # the sluice gate
    gz, gy = L.CANAL_V + 2.5, high
    for s in (-1, 1):
        m.box("beton", (1.6, 2.4 + high, 1.8), (head + s * 2.7, (2.4 + high) / 2 - .2, gz))
        m.box("kayu", (.8, 5.6, .8), (head + s * 1.9, gy + 2.9, gz))
    m.box("kayu", (6.2, .8, 1.1), (head, gy + 5.7, gz))
    m.box("papan", (3.2, 2.4, .35), (head, gy + 2.6, gz))
    m.box("kayu", (.35, 3.4, .35), (head, gy + 5.2, gz))
    m.box("kayu", (2.6, .4, .4), (head, gy + 6.9, gz), roll=12)
    for name in ("perluasan_1", "perluasan_2"):
        m, wide = Model("kebun_" + name), L.SECTIONS[name]["size"][0]
        line = [(-wide / 2 + i * wide / 16, 1.8 * math.sin((-wide / 2 + i * wide / 16) / 11), 0) for i in range(17)]
        strip(m, "batu", line, 1.7, L.GRASS + .15, wall=.6)
        strip(m, "air", line, 1.15, L.SOIL - .1)


# ---- the yard ---------------------------------------------------------------------------------

def posts(m, wide, deep, high, thick=.8, at=(0, 0), foot="beton"):
    for x in (-1, 1):
        for z in (-1, 1):
            p = (at[0] + x * wide / 2, at[1] + z * deep / 2)
            m.box("kayu", (thick, high, thick), (p[0], high / 2, p[1]))
            m.box(foot, (thick * 1.7, .9, thick * 1.7), (p[0], .45, p[1]), taper=.8)
            m.solid((thick, high, thick, p[0], high / 2, p[1]))
            for a, b in (((-x, 0), wide), ((0, -z), deep)):
                m.beam("kayu", (p[0], high - 2.4, p[1]), (p[0] + a[0] * 2, high - .2, p[1] + a[1] * 2), thick * .45)


def frame(m, wide, deep, y, ridge, thick=.6):
    for z in (-1, 1):
        m.box("kayu", (wide + 1.6, thick, thick), (0, y, z * deep / 2))
    for x in (-1, 0, 1):
        m.box("kayu", (thick, thick, deep + 1.6), (x * wide / 2, y, 0))
        m.box("kayu", (thick, ridge - y, thick), (x * wide / 2, (ridge + y) / 2, 0))
    m.box("kayu", (wide + 1.6, thick, thick), (0, ridge - .2, 0))


def dapur():
    m = Model("dapur")
    m.box("beton", (28, .5, 17), (0, .25, 0))
    m.solid((28, .5, 17, 0, .25, 0))
    posts(m, 24, 13, 11, 1.0)
    frame(m, 24, 13, 11, 15.4)
    m.gable("genteng", 24, 13, 11.2, 15.6, over=2)
    # the wood stove along the back wall
    m.box("bata", (22, 4.4, .8), (0, 2.6, -6.4))
    m.solid((22, 4.4, .8, 0, 2.6, -6.4))
    m.box("beton", (13, 3.2, 4.2), (-3.5, 2.1, -3.9))
    m.box("bata", (13.4, .5, 4.6), (-3.5, 3.9, -3.9))
    m.solid((13.4, 3.9, 4.6, -3.5, 2.2, -3.9))
    for x in (-8, -3.5, 1):
        m.box("arang", (2.2, 1.7, .3), (x, 1.7, -1.72))
        for dx in (-.5, 0, .5):
            m.beam("kayu", (x + dx, 1.0, -2.2), (x + dx * 1.7, .8, .4), .4)
    m.lump("arang", (3.6, 2.2, 3.6), (-8, 4.0, -3.9), 1)
    m.lump("besi", (4.2, 1.2, 4.2), (-3.5, 4.1, -3.9), 2)
    m.lump("genteng", (3, 2.6, 3), (1, 4.0, -3.9), 3)
    m.box("papan", (6, .4, 4), (8, 3.5, 2.2))
    for x in (-1, 1):
        for z in (-1, 1):
            m.box("kayu", (.5, 3.3, .5), (8 + x * 2.5, 1.7, 2.2 + z * 1.5))
    m.solid((6, 3.4, 4, 8, 1.9, 2.2))
    m.lump("genteng", (1.8, 1.0, 1.8), (6.8, 3.7, 2.2), 4)
    m.lump("jerami", (2.2, .9, 2.2), (9.3, 3.7, 2.5), 5)
    for i in range(9):  # firewood
        m.tube("kayu", [(7 + (i % 3) * 1.1 + (i // 3) * .5, .9 + (i // 3) * .9, -5.6), (7 + (i % 3) * 1.1 + (i // 3) * .5, .9 + (i // 3) * .9, -2.4)], .5, 6)


def lumbung():
    m = Model("lumbung")
    posts(m, 11, 9, 4, 1.1)
    m.box("kayu", (14, .8, 12), (0, 4.2, 0))
    m.solid((14, 9.6, 12, 0, 8.6, 0))
    w, h = 12, 8.4
    for z, face in ((-5, 1), (5, 1)):
        m.box("papan", (w, h, .5), (0, 4.6 + h / 2, z))
    for x in (-1, 1):
        m.box("papan", (.5, h, 10), (x * w / 2, 4.6 + h / 2, 0))
        m.mesh("papan", [(x * w / 2 + d, 13, z) for d in (-.25, .25) for z in (-5, 5)] + [(x * w / 2 + d, 17.4, 0) for d in (-.25, .25)],
               [(0, 1, 4), (3, 2, 5)])
        for z in (-5, 5):
            m.box("kayu", (.9, h, .9), (x * w / 2, 4.6 + h / 2, z))
    m.box("kayu", (4.6, 6.4, .3), (0, 7.9, 5.35))
    m.box("papan", (3.8, 5.7, .3), (0, 7.8, 5.5))
    m.box("besi", (.5, .5, .4), (1.4, 7.8, 5.75))
    m.gable("genteng", 13, 10, 12.8, 17.8, over=1.8)
    for x in (-1.6, 1.6):
        m.beam("kayu", (x, 4.5, 6), (x, 0, 9.4), .5)
    for i in range(5):
        m.box("papan", (3.6, .25, .9), (0, .6 + i * .85, 9.0 - i * .64))
        m.solid((3.6, .8, .9, 0, .4 + i * .85, 9.0 - i * .64))
    m.lump("karung", (3.4, 2.4, 2.4), (-9, 0, 3), 6)
    m.lump("karung", (3.4, 2.4, 2.4), (-9.2, 0, .4), 7)
    m.lump("karung", (3.2, 2.0, 2.4), (-9.1, 2, 1.7), 8)


def parkir():
    m = Model("atap_parkir")
    posts(m, 15, 9, 8.4, .8)
    for z, y in ((-4.5, 8.6), (4.5, 9.4)):
        m.box("kayu", (16.6, .6, .6), (0, y, z))
    m.box("papan", (18.4, .4, 12.4), (0, 9.5, 0), tilt=-5)
    for x in (-6, 0, 6):
        m.box("kayu", (.5, .3, 12.8), (x, 9.85, 0), tilt=-5)


def meja():
    m = Model("meja_kemas")
    m.box("papan", (11, .5, 5), (0, 3.6, 0))
    for x in (-1, 1):
        for z in (-1, 1):
            m.box("kayu", (.7, 3.4, .7), (x * 4.8, 1.7, z * 1.9))
        m.box("kayu", (.4, .5, 4.4), (x * 4.8, 1.0, 0))
    m.box("kayu", (9.6, .5, .4), (0, 1.0, 0))
    m.solid((11, 3.8, 5, 0, 1.9, 0))
    m.lump("karung", (3.8, 1.8, 2.8), (-3, 3.8, 0), 11)
    m.lump("karung", (3.8, 1.8, 2.8), (-2.7, 5.2, .1), 12)
    m.box("besi", (2.4, .3, 2), (2.6, 5.0, 0))  # the scale
    m.box("hijau", (1.8, 1.2, 1.8), (2.6, 4.4, 0), taper=.6)


def kompos():
    m = Model("kompos")
    for i in (-1, 1):
        x = i * 3.6
        for z in (-3, 3):
            for y in range(3):
                m.box("papan", (6.8, .9, .35), (x, .7 + y * 1.15, z))
        for dx in (-3.3, 3.3):
            for y in range(3):
                m.box("papan", (.35, .9, 6), (x + dx, .7 + y * 1.15, 0))
            for z in (-3, 3):
                m.box("kayu", (.6, 4, .6), (x + dx, 2, z))
        m.lump("kompos", (7.4, 1.8, 6.6), (x, 1.9, 0), 20 + i)
    m.solid((14.4, 3.4, 6.4, 0, 1.7, 0))
    m.lump("kompos", (8, 3.2, 6), (-3, 0, 7.4), 23)
    m.lump("jerami", (4.4, 1.6, 3.4), (4, 0, 7), 24)


def kandang():
    """The pen, 36 x 40, with a shed at the back; the gate stands open towards +x (the yard's path)."""
    m = Model("kandang_besar")

    def rail(a, b):
        n = max(1, round(math.dist(a, b) / 6))
        for i in range(n + 1):
            m.box("kayu", (.8, 4.4, .8), (a[0] + (b[0] - a[0]) * i / n, 2.2, a[1] + (b[1] - a[1]) * i / n))
        for y in (1.2, 2.4, 3.6):
            m.beam("papan", (a[0], y, a[1]), (b[0], y, b[1]), .5)
        m.solid((abs(b[0] - a[0]) + .8, 4.4, abs(b[1] - a[1]) + .8, (a[0] + b[0]) / 2, 2.2, (a[1] + b[1]) / 2))

    x, z = 18, 20
    for a, b in (((-x, -z), (x, -z)), ((-x, -z), (-x, z)), ((-x, z), (x, z)), ((x, -z), (x, 0)), ((x, 7), (x, z))):
        rail(a, b)
    for y in (1.2, 2.4, 3.6):  # the open gate leaf
        m.beam("papan", (x, y, 0), (x + 5.4, y, -3.2), .45)
    m.beam("papan", (x, 1.2, 0), (x + 5.4, 3.6, -3.2), .4)
    m.box("kayu", (.6, 4, .6), (x + 5.4, 2.1, -3.2))
    # shed
    for px in (-15.5, -5, 5.5):
        for pz, h in ((-18, 8), (-8, 10.4)):
            m.box("kayu", (.9, h, .9), (px, h / 2, pz))
            m.solid((.9, h, .9, px, h / 2, pz))
    m.box("papan", (24.5, .45, 13.6), (-5, 9.5, -13), tilt=-13.5)
    m.box("papan", (21, 6, .4), (-5, 3.6, -18.2))
    for sx in (-15.7, 5.7):
        m.box("papan", (.4, 4.6, 9), (sx, 2.8, -13.5))
        m.solid((.4, 4.6, 9, sx, 2.8, -13.5))
    m.lump("jerami", (8, 2.6, 6), (-10, 0, -14), 31)
    m.lump("jerami", (5, 1.6, 4), (-1.5, 0, -14.5), 32)
    # trough
    m.box("papan", (8, .3, 2.4), (8, .9, 15))
    for s in (-1, 1):
        m.box("papan", (8, 1.7, .3), (8, 1.6, 15 + s * 1.2))
        m.box("papan", (.3, 1.7, 2.4), (8 + s * 4, 1.6, 15))
        m.box("kayu", (.6, 1.4, 2.8), (8 + s * 3, .7, 15))
    m.box("air", (7.6, .1, 2.1), (8, 2.1, 15))
    m.solid((8.3, 2.5, 2.7, 8, 1.25, 15))


def pompa():
    """The diesel pump house (refs/pompa_diesel.jpg), kept for an upgrade. Water leaves towards +z."""
    m = Model("rumah_pompa")
    m.box("beton", (17, .7, 14), (0, .35, 0))
    m.solid((17, .7, 14, 0, .35, 0))
    m.box("bata", (16, 9, .8), (0, 5, -6.2))
    m.solid((16, 9, .8, 0, 5, -6.2))
    for x in (-1, 1):
        m.box("bata", (.8, 9, 5), (x * 7.6, 5, -3.8))
        m.solid((.8, 9, 5, x * 7.6, 5, -3.8))
        for z in (-6.2, -1.2):
            m.box("beton", (1.4, 9.4, 1.4), (x * 7.6, 5, z))
        m.box("kayu", (1, 9, 1), (x * 7.6, 5, 5.8))
        m.box("beton", (1.7, 1.2, 1.7), (x * 7.6, .8, 5.8), taper=.8)
        m.solid((1, 9, 1, x * 7.6, 5, 5.8))
        m.beam("kayu", (x * 7.6, 7.2, 5.8), (x * 5.2, 9.4, 5.8), .5)
        m.mesh("bata", [(x * 7.6 + d, 9.4, z) for d in (-.4, .4) for z in (-6.2, 6)] + [(x * 7.6 + d, 13.2, -.1) for d in (-.4, .4)], [(0, 1, 4), (3, 2, 5)])
    m.box("kayu", (17.4, .8, .8), (0, 9.6, 5.8))
    m.gable("seng", 17, 13, 9.7, 13.6, over=1.8)
    for i in range(11):  # corrugation
        for s in (-1, 1):
            m.box("seng", (.45, .3, 9.4), (-9 + i * 1.8, 11.75, s * 4.05), tilt=s * 30.9)
    m.box("kayu", (8, .6, 5), (-.5, 1.0, 0))
    m.tube("hijau", [(-3.6, 3.4, -1.6), (-3.6, 3.4, 1.8)], 2.1, 12)
    m.box("hijau", (5, 3, 3.4), (.4, 2.8, 0))
    m.box("hijau", (4, 1.8, 3), (.4, 5.4, 0), taper=.86)
    m.tube("besi", [(3.4, 3.2, -.5), (3.4, 3.2, .5)], 1.9, 12)
    m.tube("besi", [(-3.6, 3.4, 1.8), (-3.6, 3.4, 5.4), (-3.6, 3.0, 6.6), (-3.6, 1.9, 7.2)], .8, 8)
    m.tube("seng", [(1.6, 5.8, -1), (1.6, 14.6, -1), (1.6, 15.8, -.4), (1.6, 16.2, .8)], .45, 8)
    m.solid((8, 5.6, 4.4, -.5, 3, 0))
    m.box("jerigen", (2.0, 2.6, 1.3), (5.6, 2.0, 3.6), yaw=18)
    m.box("jerigen", (.6, .5, .6), (5.2, 3.5, 3.7), yaw=18)


# ---- output -----------------------------------------------------------------------------------

def make():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    mats = {}
    for look, (_, rgb) in LOOKS.items():
        mat = bpy.data.materials.new(look)
        mat.diffuse_color = (*((c / 255) ** 2.2 for c in rgb), 1)
        mats[look] = mat
    centres, tris = {}, {}
    for name, parts in MODELS.items():
        for look, (verts, faces) in parts.items():
            mesh = bpy.data.meshes.new(f"{name}__{look}")
            lo = [min(v[a] for v in verts) for a in range(3)]
            hi = [max(v[a] for v in verts) for a in range(3)]
            c = [(a + b) / 2 for a, b in zip(lo, hi)]
            mesh.from_pydata([(v[0] - c[0], -(v[2] - c[2]), v[1] - c[1]) for v in verts], [], faces)
            mesh.materials.append(mats[look])
            mesh.validate()
            bm = __import__("bmesh").new()
            bm.from_mesh(mesh)
            if not name.startswith(("petak", "liar", "basah", "kebun")) :
                __import__("bmesh").ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(mesh)
            bm.free()
            o = bpy.data.objects.new(mesh.name, mesh)
            o.location = (c[0], -c[2], c[1])
            bpy.context.scene.collection.objects.link(o)
            centres[mesh.name] = c
            mesh.calc_loop_triangles()
            tris[name] = tris.get(name, 0) + len(mesh.loop_triangles)
    return centres, tris


def write_data(centres):
    out = ["-- Generated by assets/kebun/build_kebun.py. Middles of the meshes in kebun.glb, box colliders { w, h, d, x, y, z } and",
           "-- the Roblox material and colour of each look (the end of a mesh's name after `__`).", "return {", "\tcentres = {"]
    out += ["\t\t%s = { %.3f, %.3f, %.3f }," % (k, *c) for k, c in sorted(centres.items())]
    out += ["\t},", "\tboxes = {"]
    out += ["\t\t%s = {\n%s\t\t}," % (k, "".join("\t\t\t{ %s },\n" % ", ".join("%g" % round(x, 2) for x in b) for b in v)) for k, v in sorted(BOXES.items())]
    out += ["\t},", "\tlooks = {"]
    out += ["\t\t%s = { \"%s\", %d, %d, %d }," % (k, m, *rgb) for k, (m, rgb) in sorted(LOOKS.items())]
    out += ["\t},", "}", ""]
    with open(DATA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out))


def shot(path, eye, at, names, lens=35):
    scene = bpy.context.scene
    for o in scene.objects:
        if o.type == "MESH":
            o.hide_render = o.name.split("__")[0] not in names
    cam = scene.camera or bpy.data.objects.new("kamera", bpy.data.cameras.new("kamera"))
    if not scene.camera:
        scene.collection.objects.link(cam)
        scene.camera = cam
    cam.data.lens, cam.data.clip_end = lens, 2000
    b = lambda p: Vector((p[0], -p[2], p[1]))
    cam.location = b(eye)
    cam.rotation_euler = (b(at) - b(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.render.engine = "BLENDER_WORKBENCH"
    s = scene.display.shading
    s.light, s.color_type, s.show_shadows, s.show_cavity, s.show_object_outline = "STUDIO", "MATERIAL", True, True, False
    s.show_backface_culling = True
    s.studio_light = "studio.sl" if "studio.sl" in [q.name for q in bpy.context.preferences.studio_lights] else s.studio_light
    scene.view_settings.view_transform, scene.view_settings.exposure = "Standard", 1.1
    s.background_type, s.background_color = "VIEWPORT", (.8, .84, .8)
    scene.render.resolution_x, scene.render.resolution_y = 1400, 900
    scene.render.image_settings.file_format = "JPEG"
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    garden()
    for f in (dapur, lumbung, parkir, meja, kompos, kandang, pompa):
        f()
    centres, tris = make()
    write_data(centres)
    L.write({k.split("__")[0]: c for k, c in centres.items() if k.startswith(("petak", "liar", "basah"))})
    print("TRIS", {k: v for k, v in tris.items() if not k.startswith(("petak", "liar", "basah"))},
          "beds", {k: tris[k] for k in ("petak_01", "liar_01", "basah_01")})
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "kebun.glb"), export_format="GLB", export_cameras=False, export_lights=False)
    if "render" in sys.argv:
        P = lambda n: os.path.join(HERE, "preview", n)
        wild, wet = (2, 9, 12, 15), (3, 6, 8, 13)
        names = {"kebun_utama"} | {f"{'liar' if i in wild else 'petak'}_{i:02d}" for i in range(1, 17)} | {f"basah_{i:02d}" for i in wet}
        shot(P("kebun.jpg"), (62, 62, 78), (2, 0, 4), names)
        shot(P("kebun_dekat.jpg"), (24, 11, 46), (2, 1, 8), names)
        for o in bpy.context.scene.objects:  # a row of the yard buildings
            n = o.name.split("__")[0]
            spots = {"dapur": (-34, 0), "lumbung": (0, 0), "atap_parkir": (26, 2), "meja_kemas": (46, 6), "kompos": (-28, 34), "rumah_pompa": (4, 32), "kandang_besar": (45, 40)}
            if n in spots:
                o.location.x += spots[n][0]
                o.location.y -= spots[n][1]
        shot(P("halaman.jpg"), (10, 50, 112), (6, 2, 18), set(BOXES))


main()
