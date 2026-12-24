"""The shape of a player's garden: curved beds in terraces beside a winding channel (refs/petak_melengkung.jpg).

Pure numbers, shared by build_kebun.py (the meshes) and the game: running this file writes src/shared/PetakLayout.luau.
Studs in the garden's own frame: u to the right (towards the yard's path), v towards the gate, y up from the ground.
"""
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "src", "shared", "PetakLayout.luau")
W, D = 66, 84  # the zone "kebun" in tools/studio/village_lahan.py
SIDE = 8  # points per side of a bed
STEP = 0.35  # studs between two terraces: small, because real water slopes a little where its level changes
WATER, SOIL, GRASS = -0.1, 0.75, 1.0  # of a terrace: still water between the ridges (its waves add 0.4), the ridges, the bunds
ROWS, PER_ROW = 4, 3  # a bed has four ridges with three plants on each: one plant is one slot of the game
CANAL_V = -39.4  # the feeder along the back
TOP = -36.2  # where the beds begin
HALF = 2.5  # half the channel with its walls


def channel_u(v):
    """The winding channel's middle."""
    return -0.5 + 4.6 * math.sin((v + 30) / 13.5)


def bend(u, v, k):
    """The rows sag and swell, so no bund is ruler straight; the outer edge stays straight along the fence."""
    return v + (1.7 * math.sin(u / 10.5 + k * 1.9) if 0 < k < 4 else 0)


def cell(section, row, col):
    """The four corners' functions of a bed with its bund: left(t), right(t), top(s), bottom(s) as a point p(s, t)."""
    if section == "utama":
        rows = [TOP + (D / 2 - TOP) * k / 4 for k in range(5)]

        def p(s, t):
            v = rows[row] + (rows[row + 1] - rows[row]) * t
            mid = channel_u(v)
            wave = 1.0 * math.sin(v / 8 + row * 2.1)
            edges = ([-W / 2, (-W / 2 + mid - HALF) / 2 + wave, mid - HALF] if col < 2
                     else [mid + HALF, (W / 2 + mid + HALF) / 2 + wave, W / 2])
            c = col % 2
            u = edges[c] + (edges[c + 1] - edges[c]) * s
            a, b = bend(u, rows[row], row), bend(u, rows[row + 1], row + 1)
            return u, a + (b - a) * t
        return p
    wide, deep = SECTIONS[section]["size"]
    mid_v = lambda u: 1.8 * math.sin(u / 11)

    def p(s, t):
        u0 = -wide / 2 + wide * col / 3
        lean = 1.6 * math.sin(row * 2 + col) if 0 < col else 0
        lean2 = 1.6 * math.sin(row * 2 + col + 1) if col < 2 else 0
        u = u0 + lean * (t - .5) * 2 + (wide / 3 + (lean2 - lean) * (t - .5) * 2) * s
        a, b = (-deep / 2, mid_v(u) - 1.6) if row == 0 else (mid_v(u) + 1.6, deep / 2)
        return u, a + (b - a) * t
    return p


# `at`: the middle of the section in the frame of the main garden
SECTIONS = {
    "utama": {"size": (W, D), "at": (0, 0)},
    "perluasan_1": {"size": (66, 40), "at": (0, -114)},
    "perluasan_2": {"size": (60, 40), "at": (65, -114)},
}


def outline(p, inset):
    """Points round a bed. `inset` studs in from the bund's outer edge, with soft corners."""
    params = ([(i / SIDE, 0) for i in range(SIDE)] + [(1, i / SIDE) for i in range(SIDE)]
              + [(1 - i / SIDE, 1) for i in range(SIDE)] + [(0, 1 - i / SIDE) for i in range(SIDE)])
    return [point(p, s, t, inset) for s, t in params]


def point(p, s, t, inset):
    """A point of the bed, 0 to 1 both ways, `inset` studs in from the bund's outer edge."""
    if not inset:
        return p(s, t)
    return p(*soft(s, t, inset / math.dist(p(0, .5), p(1, .5)), inset / math.dist(p(.5, 0), p(.5, 1))))


def soft(s, t, ins, int_):
    a, b = s * 2 - 1, t * 2 - 1
    k = 0.3
    a, b = a * math.sqrt(1 - b ** 4 * k), b * math.sqrt(1 - a ** 4 * k)
    return .5 + a * (.5 - ins), .5 + b * (.5 - int_)


INSET = 1.5


def beds():
    """Every bed in the order the player gets them: nearest the gate and the path first, then the bought land."""
    out = []
    for row in (3, 2, 1, 0):
        for col in (3, 2, 1, 0):
            out.append(("utama", row, col))
    for name in ("perluasan_1", "perluasan_2"):
        for row in (1, 0):
            for col in (2, 1, 0):
                out.append((name, row, col))
    result = []
    for name, row, col in out:
        p = cell(name, row, col)
        ring = outline(p, INSET)
        u0, u1 = min(q[0] for q in ring), max(q[0] for q in ring)
        v0, v1 = min(q[1] for q in ring), max(q[1] for q in ring)
        base = STEP * (3 - row) if name == "utama" else 0
        at = SECTIONS[name]["at"]
        result.append({"section": name, "row": row, "col": col, "p": p, "base": base, "at": at,
                       "mid": ((u0 + u1) / 2, (v0 + v1) / 2), "size": (u1 - u0, v1 - v0)})
    return result


def slots(b):
    """The planting spots of a bed, ridge by ridge from the gate side, on each ridge from the path."""
    return [point(b["p"], (c + .5) / PER_ROW, (r + .5) / ROWS, INSET) for r in reversed(range(ROWS)) for c in reversed(range(PER_ROW))]


def water_areas():
    """Where the ground is dug out and filled with real water: (section, u0, v0, u1, v1, level). The meshes cover the edges."""
    edge, out = 3.2, []
    lines = [-D / 2 + edge] + [TOP + (D / 2 - TOP) * k / 4 for k in (1, 2, 3)] + [D / 2 - 4]
    for k in range(4):
        out.append(("utama", -W / 2 + edge, lines[k], W / 2 - edge, lines[k + 1], STEP * (3 - k) + WATER))
    for name in ("perluasan_1", "perluasan_2"):
        w, d = SECTIONS[name]["size"]
        out.append((name, -w / 2 + edge, -d / 2 + edge, w / 2 - edge, d / 2 - edge, WATER))
    return out


def write(meshes):
    """`meshes`: name -> (centre x, y, z) in the section's frame, measured by build_kebun.py."""
    rows = []
    for i, b in enumerate(beds(), 1):
        u, v = b["mid"][0] + b["at"][0], b["mid"][1] + b["at"][1]
        parts = []
        for kind in ("petak", "liar"):
            c = meshes[f"{kind}_{i:02d}"]
            parts.append("%s = { %.2f, %.2f, %.2f }" % (kind, c[0] + b["at"][0] - u, c[1], c[2] + b["at"][1] - v))
        spots = ", ".join("{ %.2f, %.2f }" % (x + b["at"][0], z + b["at"][1]) for x, z in slots(b))
        rows.append("\t{ x = %.2f, z = %.2f, top = %.2f, w = %.1f, d = %.1f, %s, slots = { %s } }," % (
            u, v, b["base"] + SOIL, b["size"][0] * .94, b["size"][1] * .94, ", ".join(parts), spots))
    text = f"""--!strict
-- Where the beds of a garden lie and where a plant stands in them. Generated by assets/kebun/layout.py through
-- build_kebun.py; change that, not this file.
-- Studs in the garden's frame: x towards the yard's path, z towards the gate, `top` is the soil above the ground.
-- `w` and `d` are the slab a player stands on; `petak` and `liar` are the middles of the bed's two meshes (tilled and
-- wild), x and z from the bed's middle and y from the ground.
-- One plant is one slot. Slots are numbered bed by bed; beds 1 to 16 are the garden, 17 to 28 the land for sale (Config/Lahan).

export type Bed = {{
	x: number,
	z: number,
	top: number,
	w: number,
	d: number,
	petak: {{ number }},
	liar: {{ number }},
	slots: {{ {{ number }} }},
}}

local PetakLayout = {{}}

PetakLayout.WIDTH = {W} -- x
PetakLayout.DEPTH = {D} -- z
PetakLayout.PER_ROW = {PER_ROW} -- slots on one ridge
PetakLayout.PER_BED = {ROWS * PER_ROW}

local beds: {{ Bed }} = {{
{chr(10).join(rows)}
}}
PetakLayout.beds = beds

-- The bed a slot lies in, and its place there (1 to PER_BED).
function PetakLayout.bedOf(slot: number): (number, number)
	return (slot - 1) // PetakLayout.PER_BED + 1, (slot - 1) % PetakLayout.PER_BED + 1
end

-- The slots on the same ridge as this one, from the path inwards.
function PetakLayout.rowOf(slot: number): {{ number }}
	local first = (slot - 1) // PetakLayout.PER_ROW * PetakLayout.PER_ROW
	local out = {{}}
	for k = 1, PetakLayout.PER_ROW do
		table.insert(out, first + k)
	end
	return out
end

-- Every slot of the bed this one lies in.
function PetakLayout.slotsOf(slot: number): {{ number }}
	local first = (slot - 1) // PetakLayout.PER_BED * PetakLayout.PER_BED
	local out = {{}}
	for k = 1, PetakLayout.PER_BED do
		table.insert(out, first + k)
	end
	return out
end

return PetakLayout
"""
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
