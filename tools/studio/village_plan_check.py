"""Check and draw tools/studio/village_plan.luau.

Usage: python tools/studio/village_plan_check.py   (needs lune on PATH and Pillow)
Writes docs/v2/evidence/2026-12-23-village-v2/plan.jpg and exits 1 on any overlap.
"""
import heapq
import json
import math
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PLAN = os.path.join(ROOT, "tools", "studio", "village_plan.luau")
OUT = os.path.join(ROOT, "docs", "v2", "evidence", "2026-12-23-village-v2", "plan.jpg")

GAP_ROAD = 6  # road edge to any building or fence
GAP_BUILD = 8  # building to another's fence
GAP_LOT = 6  # house lot to house lot
SPEED = 16.0


def load():
    with tempfile.TemporaryDirectory(dir=os.path.dirname(PLAN)) as tmp:
        script = os.path.join(tmp, "dump.luau")
        with open(script, "w", encoding="utf-8") as f:
            f.write('local serde = require("@lune/serde")\nlocal stdio = require("@lune/stdio")\n'
                    'local plan = require("../village_plan")\n'
                    # numeric keys would make a mixed table; neighbors is dense 1..10 so it stays an array
                    'stdio.write(serde.encode("json", plan))\n')
        return json.loads(subprocess.check_output(["lune", "run", script], cwd=ROOT))


# ---- geometry ---------------------------------------------------------------------------------
def rect(x, z, w, d, yaw, ahead=0.0):
    """Corners of a w x d footprint; `ahead` extends it that far in front."""
    a = math.radians(yaw)
    c, s = math.cos(a), math.sin(a)
    pts = ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2 + ahead), (-w / 2, d / 2 + ahead))
    return [(x + px * c + pz * s, z - px * s + pz * c) for px, pz in pts]


def segd(p, a, b):
    vx, vz = b[0] - a[0], b[1] - a[1]
    n = vx * vx + vz * vz
    t = max(0, min(1, ((p[0] - a[0]) * vx + (p[1] - a[1]) * vz) / n)) if n else 0
    return math.dist(p, (a[0] + t * vx, a[1] + t * vz))


def crosses(a, b, c, d):
    def side(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])

    return side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0


def inside(p, poly):
    hit = False
    for a, b in zip(poly, poly[1:] + poly[:1]):
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < a[0] + (p[1] - a[1]) / (b[1] - a[1]) * (b[0] - a[0]):
            hit = not hit
    return hit


def seg_poly(a, b, poly):
    if inside(a, poly) or inside(b, poly):
        return 0.0
    best = 1e9
    for c, d in zip(poly, poly[1:] + poly[:1]):
        if crosses(a, b, c, d):
            return 0.0
        best = min(best, segd(a, c, d), segd(b, c, d), segd(c, a, b), segd(d, a, b))
    return best


def poly_poly(p, q):
    if inside(q[0], p):
        return 0.0
    return min(seg_poly(a, b, q) for a, b in zip(p, p[1:] + p[:1]))


def line_of(r):
    pts = [tuple(p) for p in r["points"]]
    return pts + pts[:1] if r.get("closed") else pts


def line_point(pts, p):
    return min(segd(p, a, b) for a, b in zip(pts, pts[1:]))


def line_poly(pts, poly):
    return min(seg_poly(a, b, poly) for a, b in zip(pts, pts[1:]))


# ---- footprints -------------------------------------------------------------------------------
HUB = {  # width, depth, front extra, label
    "pasar": (100, 87, 0, "PASAR"),
    "gelap": (38, 51, 0, "Tengkulak\nGelap"),
    "balai": (47, 47, 0, "Balai\nDesa"),
    "pakrt": (48, 48, 0, "Pak RT"),
    "ronda": (35, 23, 0, "Pos Ronda"),
    "polisi": (36, 37, 10, "Polsek"),
    "warung": (33, 34, 14, "Warung"),
    "musala": (31, 32, 0, "Musala"),
}
PROP_R = {"halte": 9, "angkot": 9, "gerobak_bakso": 4, "meja_warung": 3, "kandang": 3.5, "ayam_betina": 1, "anak_ayam": 1, "ayam_jago": 1, "pot_bunga": 2.5, "pagar_hidup": 2, "sumur": 4, "bale": 5.5, "jemuran": 4, "barrel": 1.5, "motor": 2.5, "menara_air": 5, "gerobak": 3.5,
          "kentongan": 2, "karung": 2, "crate": 1.5, "proyek_rangka": 14, "gawang": 6, "tiang_bendera": 1,
          "becak": 4, "lapak_bunga": 3.5, "rumpun_semak": 2.8, "pagar_bambu": 3, "kamboja": 2.5, "umbul": 0.6, "voli": 11, "bangku": 2.5, "gentong": 1.4}
TREE_R = {"kelapa": 1.5, "beringin": 5, "pisang": 3, "bambu": 4}


def footprints(plan):
    out = []
    for name, h in plan["hubs"].items():
        if name not in HUB or not h:
            continue
        w, d, ahead, _ = HUB[name]
        scale = 1.0
        if name == "pakrt":
            scale = h["scale"] / 0.67
        out.append((name, "hub", rect(h["x"], h["z"], w * scale, d * scale, h["yaw"], ahead)))
    for i, p in enumerate(plan["plots"], 1):
        out.append((f"P{i}", "plot", rect(p["x"], p["z"], 54, 54, p["yaw"])))
    for i, h in enumerate(plan["houses"], 1):
        out.append((f"rumah{i}", "house", rect(h["x"], h["z"], 36, 40, h["yaw"])))
    return out


def check(plan):
    bad = []
    gaps = {"jalan": 1e9, "bangunan": 1e9, "air": 1e9}
    fp = footprints(plan)
    for i, (n, k, p) in enumerate(fp):
        for m, j, q in fp[i + 1:]:
            g = poly_poly(p, q)
            gaps["bangunan"] = min(gaps["bangunan"], g)
            need = GAP_LOT if k == j and k in ("house", "plot") else GAP_BUILD
            if g < need:
                bad.append(f"{n} - {m}: gap {g:.1f} < {need}")
        for r in plan["roads"]:
            g = line_poly(line_of(r), p) - r["width"] / 2
            gaps["jalan"] = min(gaps["jalan"], g)
            if g < GAP_ROAD - 0.05:
                bad.append(f"{n} - jalan {r['name']}: {g:.1f}")
        waters = [(c["name"], line_of(c), c["width"]) for c in plan["water"]["channels"]]
        waters.append(("sungai", line_of(plan["water"]["river"]), plan["water"]["river"]["width"]))
        for wn, pts, w in waters:
            g = line_poly(pts, p) - w / 2
            gaps["air"] = min(gaps["air"], g)
            if g < 4:
                bad.append(f"{n} - {wn}: {g:.1f}")
        pond = plan["water"].get("pond")
        if pond and poly_poly(p, [tuple(v) for v in pond["points"]]) < 4:
            bad.append(f"{n} - empang")
        for s in plan["sawah"]:
            if poly_poly(p, [tuple(v) for v in s["points"]]) < 4:
                bad.append(f"{n} - {s['name']}")
    small = [("pohon " + t["kind"], (t["x"], t["z"]), TREE_R[t["kind"]]) for t in plan["trees"]]
    small += [("prop " + t["kind"], (t["x"], t["z"]), PROP_R[t["kind"]]) for t in plan["props"]]
    small += [("lampu", (t[0], t[1]), 0.5) for t in plan["lamps"]]
    small += [("papan", (t["x"], t["z"]), 1) for t in plan["signs"]]
    for n, p, r in small:
        where = f"{n} ({p[0]:.0f},{p[1]:.0f})"
        for m, _, q in fp:
            if inside(p, q) or min(segd(p, a, b) for a, b in zip(q, q[1:] + q[:1])) < r:
                bad.append(f"{where} - {m}")
        for rd in plan["roads"]:
            if line_point(line_of(rd), p) < rd["width"] / 2 + min(r, 1):
                bad.append(f"{where} - jalan {rd['name']}")
        for c in plan["water"]["channels"]:
            if line_point(line_of(c), p) < c["width"] / 2 + 1:
                bad.append(f"{where} - {c['name']}")
        if line_point(line_of(plan["water"]["river"]), p) < plan["water"]["river"]["width"] / 2 + 1:
            bad.append(f"{where} - sungai")
    for i, (n, p, r) in enumerate(small):
        for m, q, s in small[i + 1:]:
            if n.startswith("prop") and m.startswith(("prop", "pohon")) or n.startswith("pohon") and m.startswith("prop"):
                if math.dist(p, q) < (r + s) * 0.7:
                    bad.append(f"{n} ({p[0]:.0f},{p[1]:.0f}) - {m}")
    for c in plan["water"]["channels"]:
        for r in plan["roads"]:
            for a, b in zip(line_of(r), line_of(r)[1:]):
                for x, y in zip(line_of(c), line_of(c)[1:]):
                    if crosses(a, b, x, y) and not any(
                            segd((s["x"], s["z"]), a, b) < 8 and segd((s["x"], s["z"]), x, y) < 14
                            for s in plan["small_bridges"]):
                        bad.append(f"{r['name']} crosses {c['name']} with no bridge")
    for s in plan["sawah"]:
        poly = [tuple(v) for v in s["points"]]
        for c in plan["water"]["channels"] + plan["roads"]:
            if line_poly(line_of(c), poly) < c["width"] / 2:
                bad.append(f"{c['name']} runs into {s['name']}")
    return bad, gaps, fp


# ---- walking ----------------------------------------------------------------------------------
CELL = 3.0


def grid(plan, fp):
    e = plan["extent"]
    nx, nz = int((e["x1"] - e["x0"]) / CELL) + 1, int((e["z1"] - e["z0"]) / CELL) + 1
    blocked = bytearray(nx * nz)

    def fill(poly):
        xs, zs = [p[0] for p in poly], [p[1] for p in poly]
        for j in range(max(0, int((min(zs) - e["z0"]) / CELL)), min(nz, int((max(zs) - e["z0"]) / CELL) + 2)):
            for i in range(max(0, int((min(xs) - e["x0"]) / CELL)), min(nx, int((max(xs) - e["x0"]) / CELL) + 2)):
                if inside((e["x0"] + i * CELL, e["z0"] + j * CELL), poly):
                    blocked[j * nx + i] = 1

    for _, _, p in fp:
        fill(p)
    waters = [(c["width"], line_of(c)) for c in plan["water"]["channels"]]
    waters.append((plan["water"]["river"]["width"], line_of(plan["water"]["river"])))
    for w, pts in waters:
        for a, b in zip(pts, pts[1:]):
            dx, dz = (b[0] - a[0]), (b[1] - a[1])
            n = math.hypot(dx, dz) or 1
            ox, oz = -dz / n * w / 2, dx / n * w / 2
            fill([(a[0] + ox, a[1] + oz), (b[0] + ox, b[1] + oz), (b[0] - ox, b[1] - oz), (a[0] - ox, a[1] - oz)])
    for s in plan["small_bridges"] + [plan["bridge"]]:
        big = s is plan["bridge"]
        for p in [rect(s["x"], s["z"], 14 if big else 9, 60 if big else 20, s["yaw"])]:
            for j in range(nz):
                z = e["z0"] + j * CELL
                if abs(z - s["z"]) > 40:
                    continue
                for i in range(nx):
                    if inside((e["x0"] + i * CELL, z), p):
                        blocked[j * nx + i] = 0
    return nx, nz, blocked


def dijkstra(plan, g, start):
    nx, nz, blocked = g
    e = plan["extent"]
    s = int(round((start[0] - e["x0"]) / CELL)) + nx * int(round((start[1] - e["z0"]) / CELL))
    dist = {s: 0.0}
    heap = [(0.0, s)]
    # 16 directions keep grid distance within ~3% of straight-line
    steps = [(a, b) for a in (-2, -1, 0, 1, 2) for b in (-2, -1, 0, 1, 2) if math.gcd(a, b) == 1]
    while heap:
        d, c = heapq.heappop(heap)
        if d > dist[c]:
            continue
        i, j = c % nx, c // nx
        for a, b in steps:
            p, q = i + a, j + b
            if not (0 <= p < nx and 0 <= q < nz) or blocked[q * nx + p]:
                continue
            if abs(a) == 2 and blocked[j * nx + i + a // 2] or abs(b) == 2 and blocked[(j + b // 2) * nx + i]:
                continue
            v = d + math.hypot(a, b) * CELL
            k = q * nx + p
            if v < dist.get(k, 1e9):
                dist[k] = v
                heapq.heappush(heap, (v, k))

    def at(pt):
        i, j = round((pt[0] - e["x0"]) / CELL), round((pt[1] - e["z0"]) / CELL)
        near = [dist[(j + b) * nx + i + a] + math.dist(pt, (e["x0"] + (i + a) * CELL, e["z0"] + (j + b) * CELL))
                for a in range(-2, 3) for b in range(-2, 3) if (j + b) * nx + i + a in dist]
        return min(near) if near else float("inf")

    return at


def front(p, d):
    a = math.radians(p["yaw"])
    return (p["x"] + math.sin(a) * d, p["z"] + math.cos(a) * d)


def side_of(p, d, s):
    x, z = front(p, d)
    a = math.radians(p["yaw"])
    return (x + math.cos(a) * s, z - math.sin(a) * s)


def walking(plan, fp):
    h = plan["hubs"]
    g = grid(plan, fp)
    targets = {
        "loket pasar": side_of(h["pasar"], 49, 9),
        "warung": front(h["warung"], 34),
        "pak rt": front(h["pakrt"], 29),
        "polsek": front(h["polisi"], 32),
        "balai": front(h["balai"], 29),
    }
    out = {}
    for name, pt in targets.items():
        at = dijkstra(plan, g, pt)
        out[name] = [at(front(p, 30)) / SPEED for p in plan["plots"]]
    return out


def emptiness(plan, fp):
    """Largest empty circle inside the ring road: the 'big empty lawn' test."""
    ring = line_of(next(r for r in plan["roads"] if r["name"] == "lingkar"))
    things = [(t["x"], t["z"], 9 if t["kind"] == "beringin" else 3) for t in plan["trees"]]
    things += [(t["x"], t["z"], 3) for t in plan["props"]]
    open_kinds = [[tuple(v) for v in a["points"]] for a in plan["areas"] if a["kind"] in ("alun_rumput", "paving")]
    best = (0, 0, 0)
    xs, zs = [p[0] for p in ring], [p[1] for p in ring]
    for x in range(int(min(xs)), int(max(xs)), 6):
        for z in range(int(min(zs)), int(max(zs)), 6):
            if not inside((x, z), ring[:-1]) or any(inside((x, z), a) for a in open_kinds):
                continue
            r = min(line_point(line_of(rd), (x, z)) - rd["width"] / 2 for rd in plan["roads"])
            if r <= best[0]:
                continue
            for _, _, q in fp:
                r = min(r, min(segd((x, z), a, b) for a, b in zip(q, q[1:] + q[:1])))
                if inside((x, z), q):
                    r = 0
                if r <= best[0]:
                    break
            for a, b, s in things:
                r = min(r, math.dist((x, z), (a, b)) - s)
            if r > best[0]:
                best = (r, x, z)
    return best


# ---- drawing ----------------------------------------------------------------------------------
def font(size, bold=True):
    for name in (("segoeuib.ttf" if bold else "segoeui.ttf"), "DejaVuSans-Bold.ttf", "arial.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def draw(plan, fp):
    e = plan["extent"]
    ss = 2
    width = 1500
    k = width * ss / (e["x1"] - e["x0"])
    im = Image.new("RGB", (width * ss, int((e["z1"] - e["z0"]) * k)), "#8fb567")
    d = ImageDraw.Draw(im)

    def P(x, z):
        return ((x - e["x0"]) * k, (z - e["z0"]) * k)

    def poly(pts, fill, outline=None, w=1):
        d.polygon([P(*p) for p in pts], fill=fill, outline=outline, width=w * ss)

    def line(pts, width_studs, fill):
        q = [P(*p) for p in pts]
        d.line(q, fill=fill, width=max(1, int(width_studs * k)), joint="curve")
        r = width_studs * k / 2
        for x, z in (q[0], q[-1]):
            d.ellipse((x - r, z - r, x + r, z + r), fill=fill)

    def dot(x, z, r, fill, outline=None):
        a, b = P(x, z)
        d.ellipse((a - r * k, b - r * k, a + r * k, b + r * k), fill=fill, outline=outline, width=ss)

    def label(x, z, text, size=13, fill="#1f2a14", bg="#fffbeb"):
        f = font(size * ss)
        a, b = P(x, z)
        box = d.multiline_textbbox((a, b), text, font=f, anchor="mm", align="center", spacing=0)
        if bg:
            d.rounded_rectangle((box[0] - 3 * ss, box[1] - 2 * ss, box[2] + 3 * ss, box[3] + 2 * ss), 4 * ss, fill=bg)
        d.multiline_text((a, b), text, font=f, fill=fill, anchor="mm", align="center", spacing=0)

    for s in plan["sawah"]:
        pts = [tuple(v) for v in s["points"]]
        poly(pts, "#8fc7a4", "#4f7d45", 2)
        mask = Image.new("L", im.size, 0)
        ImageDraw.Draw(mask).polygon([P(*p) for p in pts], fill=255)
        layer = im.copy()
        ld = ImageDraw.Draw(layer)
        rx, rz = s["rise"]
        n = math.hypot(rx, rz)
        rx, rz = rx / n, rz / n
        proj = [p[0] * rx + p[1] * rz for p in pts]
        lo, hi = min(proj), max(proj)
        for i in range(1, s["bands"]):
            t = lo + (hi - lo) * i / s["bands"]
            q = [P(rx * (t + 5 * math.sin(v / 40)) - rz * v, rz * (t + 5 * math.sin(v / 40)) + rx * v)
                 for v in range(-700, 701, 20)]
            ld.line(q, fill="#557f3f", width=3 * ss)
        im.paste(layer, (0, 0), mask)

    w = plan["water"]
    line(line_of(w["river"]), w["river"]["width"] + 12, "#d8c48c")
    line(line_of(w["river"]), w["river"]["width"], "#3f95cc")
    for c in w["channels"]:
        line(line_of(c), c["width"], "#4aa3d6")
    if w.get("pond"):
        poly(w["pond"]["points"], "#4aa3d6", "#2c6d93", 2)
    f = w["waterfall"]
    poly(rect(f["x"], f["z"], 16, 20, 0), "#dff3fb", "#2c6d93", 2)

    colors = {"alun_rumput": "#76b04c", "tanah_padat": "#d9bd86", "paving": "#c9c3b4", "halaman": "#a9c673"}
    for a in plan["areas"]:
        poly(a["points"], colors[a["kind"]], "#8a7a50" if a["name"] != "alun_alun" else "#e9dfc0", 2)
    road_fill = {"aspal": "#6d7076", "tanah": "#b08a58", "gang": "#ead7a8"}
    for kind in ("gang", "tanah", "aspal"):
        for r in plan["roads"]:
            if r["kind"] == kind:
                line(line_of(r), r["width"], road_fill[kind])
    for s in plan["small_bridges"]:
        poly(rect(s["x"], s["z"], 10, 18, s["yaw"]), "#9a6b3c", "#4d3419", 1)
    b = plan["bridge"]
    poly(rect(b["x"], b["z"], 16, 60, b["yaw"]), "#b9b6ae", "#8d2f22", 3)

    def marker(pts, color="#ffe14a"):
        # arrowhead on the front edge (corners 2 and 3)
        a, c, back = pts[2], pts[3], pts[0]
        mx, mz = (a[0] + c[0]) / 2, (a[1] + c[1]) / 2
        cx, cz = (pts[0][0] + pts[2][0]) / 2, (pts[0][1] + pts[2][1]) / 2
        n = math.hypot(mx - cx, mz - cz)
        ux, uz = (mx - cx) / n, (mz - cz) / n
        d.polygon([P(mx + ux * 5, mz + uz * 5), P(mx - uz * 6 - ux * 3, mz + ux * 6 - uz * 3),
                   P(mx + uz * 6 - ux * 3, mz - ux * 6 - uz * 3)], fill=color, outline="#3a2b08")

    for i, p in enumerate(plan["plots"], 1):
        pts = rect(p["x"], p["z"], 54, 54, p["yaw"])
        poly(pts, "#c49a68", "#5b3b17", 2)
        poly(rect(p["x"], p["z"], 34, 34, p["yaw"]), "#6f9e3c")
        for a in (-10.5, -3.5, 3.5, 10.5):
            for c in (-10.5, -3.5, 3.5, 10.5):
                q = rect(p["x"], p["z"], 1, 1, p["yaw"])
                t = math.radians(p["yaw"])
                cx = p["x"] + a * math.cos(t) + c * math.sin(t)
                cz = p["z"] - a * math.sin(t) + c * math.cos(t)
                poly(rect(cx, cz, 5, 5, p["yaw"]), "#7c5232")
        g1, g2 = front(p, 27), front(p, 33)
        d.line([P(*g1), P(*g2)], fill="#ead7a8", width=int(8 * k))
        marker(pts)
        label(p["x"], p["z"], f"P{i}", 17)

    wall = {"krem": "#f0e4c8", "putih": "#f4f2ea", "hijau": "#bed6b2", "biru": "#b2cedc", "kuning": "#f0d696", "merah": "#e2b29c"}
    trim = {"hijau": "#4a7c3e", "biru": "#346896", "kuning": "#d6a03a", "merah": "#963a2c", "toska": "#3a8a80"}
    for h in plan["houses"]:
        poly(rect(h["x"], h["z"], 36, 40, h["yaw"]), "#a9c673")
        t = math.radians(h["yaw"])
        for s in (-10.6, 10.6):
            fx = h["x"] + s * math.cos(t) + 19.5 * math.sin(t)
            fz = h["z"] - s * math.sin(t) + 19.5 * math.cos(t)
            poly(rect(fx, fz, 11, 1.4, h["yaw"]), "#8a3b2a")
        body = rect(h["x"], h["z"], 28.4, 29, h["yaw"])
        poly(body, "#c8583c", trim[h["trim"]], 3)
        poly(rect(h["x"], h["z"], 20, 9, h["yaw"]), "#e07a58")
        poly(rect(*front(h, 12), 20, 4, h["yaw"]), wall[h["wall"]])
        marker(body)

    hub_color = {"pasar": "#c0432f", "gelap": "#453a52", "balai": "#b8492f", "pakrt": "#dda12c", "ronda": "#7f9a3b",
                 "polisi": "#3a6ea5", "warung": "#e58a2f", "musala": "#f3efdc"}
    for name, kind, pts in fp:
        if kind != "hub":
            continue
        h = plan["hubs"][name]
        wd, dp, ahead, text = HUB[name]
        if ahead:
            poly(pts, "#d9c9a0", "#8a7a50", 1)
        body = rect(h["x"], h["z"], wd, dp, h["yaw"])
        poly(body, hub_color[name], "#2b1d12", 3)
        marker(body)
        if name == "pasar":
            poly(rect(*front(h, 22), 12, 43, h["yaw"]), "#e8d5ae")  # central aisle
            x, z = side_of(h, 43, 9)
            poly(rect(x, z, 7, 4, h["yaw"]), "#ffe14a", "#3a2b08")
            label(x, z + 10, "loket", 11)
        if name == "warung":
            for s in (-8, 8):
                poly(rect(*side_of(h, 24, s), 7, 8, h["yaw"]), "#f4c04d", "#5b3b17")
        light = name in ("musala",)
        label(h["x"], h["z"] + (8 if name == "pasar" else 0), text, 22 if name == "pasar" else 13,
              "#1f2a14" if light else "#ffffff", None)

    prop_color = {"bale": "#a2713f", "sumur": "#8d8f94", "menara_air": "#d9702c", "kentongan": "#6b4526", "gawang": "#ffffff", "tiang_bendera": "#c22",
                  "proyek_rangka": None, "motor": "#2e3138", "jemuran": "#e86f8d", "gerobak": "#7a5230"}
    for p in plan["props"]:
        if p["kind"] == "proyek_rangka":
            for a in (-14, 0, 14):
                for c in (-10, 10):
                    poly(rect(p["x"] + a, p["z"] + c, 4, 4, p["yaw"]), "#8d8f94", "#4a4c50")
            continue
        if p["kind"] in ("bale", "jemuran", "gerobak", "gawang"):
            size = {"bale": (11, 8), "jemuran": (10, 2), "gerobak": (7, 5), "gawang": (12, 3)}[p["kind"]]
            poly(rect(p["x"], p["z"], *size, p["yaw"]), prop_color[p["kind"]], "#3d2710")
        else:
            dot(p["x"], p["z"], PROP_R[p["kind"]], prop_color.get(p["kind"]) or "#96682f", "#3d2710")

    for t in plan["trees"]:
        x, z = t["x"], t["z"]
        if t["kind"] == "beringin":
            r = t["h"] * 0.45
            layer = Image.new("RGBA", im.size, (0, 0, 0, 0))
            ld = ImageDraw.Draw(layer)
            for a, c, s in ((0, 0, 1), (-0.5, 0.3, 0.7), (0.55, 0.2, 0.65), (0.1, -0.5, 0.7)):
                px, pz = P(x + a * r, z + c * r)
                ld.ellipse((px - r * s * k, pz - r * s * k, px + r * s * k, pz + r * s * k), fill=(46, 104, 44, 225))
            im.paste(layer, (0, 0), layer)
            dot(x, z, 3, "#5a3d22")
        elif t["kind"] in ("kelapa", "pisang"):
            r, color = (7, "#2f7d3a") if t["kind"] == "kelapa" else (5.5, "#63a83a")
            for a in range(0, 360, 60 if t["kind"] == "kelapa" else 72):
                d.line([P(x, z), P(x + r * math.cos(math.radians(a)), z + r * math.sin(math.radians(a)))],
                       fill=color, width=int(2.6 * k))
            dot(x, z, 1.4, "#7a5a2e")
        else:
            for a, c in ((0, 0), (-3, 2), (3, 1), (1, -3), (-2, -2)):
                dot(x + a, z + c, 2.6, "#86a83c", "#4d6a1e")

    for x, z, yaw in plan["lamps"]:
        a = math.radians(yaw)
        d.line([P(x, z), P(x + 3 * math.sin(a), z + 3 * math.cos(a))], fill="#1d2b25", width=2 * ss)
        dot(x, z, 1.8, "#ffe58a", "#1d2b25")
    for s in plan["signs"]:
        poly(rect(s["x"], s["z"], 7, 3, 0), "#2f7a4a", "#ffffff")
    g = plan["gapura"]
    for s in (-10.5, 10.5):
        poly(rect(g["x"] + s, g["z"], 5, 5, 0), "#b03a2a", "#3a1009", 1)
    poly(rect(g["x"], g["z"], 24, 2.5, 0), "#b03a2a")

    for x, z, text in (
            (0, -106, "Alun-alun"), (-42, -46, "Beringin"), (34, 284, "Gapura"), (42, 332, "Jembatan"),
            (-188, 26, "Dusun Sumur"), (190, -62, "Dusun Menara"), (60, 89, "Dusun Kentongan"),
            (108, 62, "Terminal"), (-405, 40, "SAWAH\nBERTINGKAT"), (420, 20, "SAWAH"), (330, -330, "SAWAH UTARA"),
            (44, -340, "Proyek Mangkrak"), (-136, -262, "Kebun Kelapa"), (236, 272, "Kebun Kelapa"),
            (222, -264, "Kebun Pisang"), (226, 132, "Lapangan Bola"), (-216, 204, "Empang"),
            (-246, -366, "Air Terjun"), (230, 350, "Sungai"), (-356, -110, "Saluran\nirigasi"),
            (-270, -318, "")):
        if text:
            label(x, z, text, 14)
    label(-440, -385, "Gunung berapi\n(barat laut)", 15)
    # compass and scale
    label(455, -385, "U\n▲", 20)
    x0, z0 = 330, 405
    d.rectangle((*P(x0 - 10, z0 - 26), *P(x0 + 150, z0 + 14)), fill="#fffbeb")
    d.line([P(x0, z0), P(x0 + 100, z0)], fill="#1f2a14", width=4 * ss)
    label(x0 + 50, z0 - 11, "100 stud (6 dtk jalan)", 13, bg=None)
    d.rectangle((*P(-492, 396), *P(-300, 436)), fill="#fffbeb")
    label(-396, 416, "▲ kuning = muka / gerbang\nGambar skala asli", 13, bg=None)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    im.resize((width, im.height // ss), Image.LANCZOS).save(OUT, optimize=True)


def main():
    plan = load()
    bad, gaps, fp = check(plan)
    draw(plan, fp)
    print(f"houses {len(plan['houses'])}, plots {len(plan['plots'])}, lamps {len(plan['lamps'])}, "
          f"trees {len(plan['trees'])}, props {len(plan['props'])}")
    print("min gap road %.1f, building %.1f, water %.1f" % (gaps["jalan"], gaps["bangunan"], gaps["air"]))
    r, x, z = emptiness(plan, fp)
    print(f"largest empty circle inside ring: radius {r:.0f} at ({x},{z})")
    for name, t in walking(plan, fp).items():
        print(f"{name:12s} {min(t):5.1f}..{max(t):5.1f} s  ratio {max(t) / min(t):.2f}  "
              + " ".join(f"{v:.1f}" for v in t))
    print(f"PROBLEMS {len(bad)}")
    for b in bad:
        print("  ", b)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
