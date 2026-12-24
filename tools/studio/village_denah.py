"""Draw the enriched plan "option D" (proposal only; nothing here is built in Studio).

Usage: python tools/studio/village_denah.py   (needs Pillow and lune)

Reads docs/v2/visual/mockups/denah_opsi_d.json (option D frozen: plots along winding vehicle roads), adds
angkot stops at every plot, the market street, named places, more houses and landscape, checks that nothing
overlaps, and writes denah_final.jpg and denah_final.json beside it.
"""
import inspect
import json
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import village_plan_check as C  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

DIR = os.path.join(C.ROOT, "docs", "v2", "visual", "mockups")
PLOT_W, PLOT_D = 76, 76  # the bigger plots of village_lahan.py set their own
WIDTH = 2400
rng = random.Random(11)

GATE_X = 3
STOP_SHARE = 75  # gates closer than this along the road share a stop
ZONES = [(-36, -36, -2, -10, "#d9b383"), (-36, -8, -20, 0, "#8a6a45"), (-18, -8, -2, 0, "#9fc4d6"), (-36, 2, -2, 36, "#86a83c"),
         (8, -36, 36, -14, "#b8492f"), (8, -12, 36, 0, "#e07a58"), (8, 2, 36, 11, "#ecd9a6"), (8, 13, 24, 26, "#c99a5a"),
         (26, 13, 36, 36, "#c9c3b4"), (8, 28, 24, 36, "#b98a5a")]

# (name, width, depth, colour, anchor x, anchor z, roadside). Grouped by the story of each corner.
PLACES = [
    # north-west: the motor corner
    ("Bengkel motor", 28, 22, "#5d6b78", -300, -105, True),
    ("Pertamini", 12, 10, "#d83a2e", -285, -50, True),
    ("Tambal ban", 12, 10, "#444444", -345, -170, True),
    # west: the harvest corner
    ("Penggilingan padi", 34, 26, "#a8774a", -435, -75, True),
    ("Lantai jemur gabah", 30, 22, "#e8cf7a", -438, -15, True),
    ("Kandang sapi bersama", 34, 24, "#8a5a32", -440, 118, True),
    ("Kolam pemancingan", 48, 34, "#4aa3d6", -440, 235, False),
    # near the market: waiting and gossip
    ("Pangkalan ojek", 18, 12, "#2f7a4a", -150, -55, True),
    ("Warung kopi", 20, 16, "#7a4a2a", -150, 85, True),
    ("Tukang cukur", 10, 10, "#3f8fa8", 185, 110, True),
    ("Counter pulsa", 14, 10, "#c23b8a", 170, -58, True),
    ("Koperasi simpan pinjam", 24, 20, "#6b3a6b", 195, 20, True),
    # north-east: school and family
    ("SD Inpres", 52, 28, "#c8473a", 305, -235, True),
    ("Lapangan upacara", 34, 26, "#c9a06a", 370, -235, False),
    ("Posyandu", 24, 18, "#e58fb0", 225, -105, True),
    ("Gerobak jajanan", 24, 10, "#f0a830", 185, -185, True),
    # far corners: things with a story, worth a detour
    ("Makam keramat", 36, 28, "#6f7f6a", 415, -285, False),
    ("Menara sinyal", 14, 14, "#b8bcc0", -250, -285, False),
    ("Lapangan voli", 32, 22, "#d9b27a", 425, -35, True),
    ("TPS sampah", 16, 12, "#7d7a55", 420, 255, False),
    # satire by the road
    ("Baliho kampanye", 20, 5, "#f4d03f", -150, 120, True),
    ("Baliho kampanye", 20, 5, "#f4d03f", 190, -135, True),
    ("Saung sawah", 14, 12, "#a9824f", -250, 62, False),
    ("Saung sawah", 14, 12, "#a9824f", -445, -180, False),
    ("Saung sawah", 14, 12, "#a9824f", 395, 185, False),
]
# inside the ring road, behind the market: the village's night out
CORE = [
    ("Pasar malam & bianglala", 62, 48, "#e0567a", 70, 160),
    ("Panggung dangdut", 36, 24, "#8e44ad", -10, 185),
    ("Parkir motor pasar", 44, 18, "#8c8c86", 25, 112),
    ("Gerobak jajanan", 24, 10, "#f0a830", 90, 108),
]
MORE_HOUSES = [(-262, 100, "A"), (-222, 92, "D"), (-440, -125, "E"), (-445, 50, "C"), (-240, -245, "B"), (-188, -262, "A"),
               (-330, -268, "C"), (385, -75, "B"), (425, -105, "E"), (330, 175, "D"), (270, 190, "A"), (418, 150, "B"),
               (215, 12, "C"), (-160, 150, "E")]


def road(plan, name):
    return next(r for r in plan["roads"] if r["name"] == name)


def plot_poly(p):
    return C.rect(p["x"], p["z"], PLOT_W, PLOT_D, p["yaw"])


def house_poly(h):
    return C.rect(h["x"], h["z"], 38, 28, h["yaw"], 10)


DRIVE = ("lingkar", "jalan_kebun_barat", "jalan_kebun_timur", "jalan_depan_pasar")
STREETS = DRIVE + ("gang_empang", "gang_air_terjun", "jalan_timur")


def nearest(plan, p, names):
    best = None
    for r in plan["roads"]:
        if r["name"] not in names:
            continue
        pts = C.line_of(r)
        for a, b in zip(pts, pts[1:]):
            vx, vz = b[0] - a[0], b[1] - a[1]
            k = max(0, min(1, ((p[0] - a[0]) * vx + (p[1] - a[1]) * vz) / ((vx * vx + vz * vz) or 1)))
            q = (a[0] + k * vx, a[1] + k * vz)
            d = math.dist(p, q)
            if best is None or d < best[0]:
                best = (d, q, r["width"])
    return best


def market_street(plan):
    """The angkot drives past the market counter instead of only circling it."""
    plan["roads"] = [r for r in plan["roads"] if r["name"] != "gang_barat"]
    g = road(plan, "gang_timur")
    g["points"] = [p for p in g["points"] if p[0] >= 143]
    plan["roads"].append({"name": "jalan_depan_pasar", "width": 12, "kind": "aspal", "closed": False,
                          "points": [[-119, -17], [-60, -17], [0, -17], [72, -17], [143, -17]]})


def stops(plan):
    """One stop in front of every plot; neighbours whose gates are close share the one between them."""
    gates = [C.front(p, PLOT_D / 2) for p in plan["plots"]]
    groups = []
    for i, g in enumerate(gates):
        q = nearest(plan, g, DRIVE)[1]
        for group in groups:
            if all(math.dist(q, o) < STOP_SHARE for _, o in group):
                group.append((i, q))
                break
        else:
            groups.append([(i, q)])
    out, walk = [], [0.0] * len(gates)
    for group in groups:
        mean = (sum(q[0] for _, q in group) / len(group), sum(q[1] for _, q in group) / len(group))
        at = nearest(plan, mean, DRIVE)[1]
        out.append({"x": at[0], "z": at[1], "plots": [i + 1 for i, _ in group]})
        for i, _ in group:
            walk[i] = math.dist(gates[i], at)
    for x, z, name in ((-9, -17, "Pasar"), (102, -17, "Polsek & warung"), (146, 60, "Terminal"), (0, 232, "Gapura"),
                       (20, -236, "Balai desa"), (-118, -110, "Musala")):
        at = nearest(plan, (x, z), DRIVE)[1]
        out.append({"x": at[0], "z": at[1], "name": name, "plots": []})
    return out, walk


class Ground:
    """What is already taken, and whether a new footprint fits."""

    def __init__(self, plan, fixed, drives):
        self.plan = plan
        self.taken = fixed
        self.drives = drives
        self.ring = C.line_of(road(plan, "lingkar"))[:-1]
        self.areas = [[tuple(v) for v in a["points"]] for a in plan["areas"]]
        self.sawah = [[tuple(v) for v in s["points"]] for s in plan["sawah"]]
        self.pond = [tuple(v) for v in plan["water"]["pond"]["points"]]
        self.water = [(C.line_of(c), c["width"]) for c in plan["water"]["channels"] + [plan["water"]["river"]]]
        self.lines = [(C.line_of(r), r["width"]) for r in plan["roads"]]

    def fits(self, poly, core=False):
        e = self.plan["extent"]
        if any(not (e["x0"] + 8 < x < e["x1"] - 8 and e["z0"] + 8 < z < e["z1"] - 8) for x, z in poly):
            return False
        if any(C.inside(p, self.ring) for p in poly) != core:
            return False
        if any(C.poly_poly(poly, q) < 8.3 for q in self.taken):
            return False
        if any(C.line_poly(pts, poly) - w / 2 < 6.3 for pts, w in self.lines):
            return False
        if any(C.line_poly(pts, poly) - w / 2 < 4.5 for pts, w in self.water):
            return False
        if any(C.line_poly(d, poly) < 8 for d in self.drives):
            return False
        return all(C.poly_poly(poly, q) >= 4.5 for q in self.areas + self.sawah + [self.pond])

    def place(self, x, z, make, roadside=False, reach=95, core=False):
        """The free spot nearest the anchor; `make(x, z, yaw)` returns the footprint, front towards the road."""
        offs = sorted(((dx, dz) for dx in range(-reach, reach + 1, 5) for dz in range(-reach, reach + 1, 5)),
                      key=lambda o: math.hypot(*o))
        twist = rng.uniform(-9, 9)
        for dx, dz in offs:
            px, pz = x + dx, z + dz
            d, q, _ = nearest(self.plan, (px, pz), STREETS)
            yaw = math.degrees(math.atan2(q[0] - px, q[1] - pz)) + twist
            poly = make(px, pz, yaw)
            if roadside and d - math.dist((px, pz), poly[0]) * 0.7 > 34:
                continue
            if self.fits(poly, core):
                self.taken.append(poly)
                return px, pz, yaw, poly
        return None


def enrich(plan):
    fixed = [p for _, kind, p in C.hub_footprints(plan)]
    fixed += [plot_poly(p) for p in plan["plots"]] + [house_poly(h) for h in plan["houses"]]
    drives = []
    for p in plan["plots"]:
        gate = C.front(p, PLOT_D / 2)
        drives.append([gate, nearest(plan, gate, DRIVE)[1]])
    ground = Ground(plan, fixed, drives)
    places, sawah, missed = [], [], []

    def add_place(name, w, d, colour, x, z, roadside, core=False, reach=150):
        got = ground.place(x, z, lambda a, b, yaw: C.rect(a, b, w, d, yaw), roadside, reach, core)
        if got:
            places.append({"name": name, "w": w, "d": d, "colour": colour, "x": got[0], "z": got[1], "yaw": got[2]})
        else:
            missed.append(name)

    for name, w, d, colour, x, z, roadside in PLACES:
        add_place(name, w, d, colour, x, z, roadside)
    for name, w, d, colour, x, z in CORE:
        add_place(name, w, d, colour, x, z, False, True, 70)
    houses = 0
    for x, z, model in MORE_HOUSES:
        got = ground.place(x, z, lambda a, b, yaw: C.rect(a, b, 38, 28, yaw, 10), True, 130)
        if got:
            plan["houses"].append({"x": got[0], "z": got[1], "yaw": got[2], "model": model, "kit": "kebun"})
            houses += 1

    def scatter(count, spacing, w, d, core=False):
        """Random free spots, kept apart so the land between them stays open."""
        e, done = plan["extent"], []
        for _ in range(4000):
            if len(done) == count:
                break
            x, z = rng.uniform(e["x0"] + 190, e["x1"] - 180), rng.uniform(-320, 300)
            if any(math.dist((x, z), o[:2]) < spacing for o in done):
                continue
            yaw = rng.uniform(-35, 35)
            poly = C.rect(x, z, w, d, yaw)
            if ground.fits(poly, core):
                ground.taken.append(poly)
                done.append((x, z, yaw))
        return done

    for w, d, count in ((64, 46, 5), (46, 36, 8)):
        sawah += [{"x": x, "z": z, "w": w, "d": d, "yaw": yaw} for x, z, yaw in scatter(count, 100, w, d)]
    for kind, core, count in (("pisang", False, 9), ("bambu", False, 6), ("kelapa", False, 7), ("pisang", True, 3), ("kelapa", True, 3)):
        for x, z, _ in scatter(count, 66, 28, 24, core):
            for dx, dz in ((-9, -7), (8, -6), (-2, 5), (10, 8), (-11, 7)):
                plan["trees"].append({"kind": kind, "x": x + dx, "z": z + dz, "h": 12})
    return ground, places, sawah, houses, missed


def prune(plan, solid):
    """Drop the old trees, props and lamps that now stand on something."""
    lines = [(C.line_of(r), r["width"]) for r in plan["roads"]]

    def clear(x, z, r):
        if any(C.inside((x, z), q) or min(C.segd((x, z), a, b) for a, b in zip(q, q[1:] + q[:1])) < r for q in solid):
            return False
        return all(C.line_point(pts, (x, z)) >= w / 2 + 1 for pts, w in lines)

    plan["trees"] = [t for t in plan["trees"] if clear(t["x"], t["z"], C.TREE_R[t["kind"]])]
    plan["props"] = [t for t in plan["props"] if clear(t["x"], t["z"], C.PROP_R[t["kind"]])]
    plan["lamps"] = [t for t in plan["lamps"] if clear(t[0], t[1], 0.5)]
    plan["signs"] = [t for t in plan["signs"] if clear(t["x"], t["z"], 1)]


def patch_checker():
    """Make the shared checker know about the bigger plots, the extra places and the wider drawing."""
    src = inspect.getsource(C.draw)
    for old, new in [
        ('(-405, 40, "SAWAH\\nBERTINGKAT"), (420, 20, "SAWAH"), (330, -330, "SAWAH UTARA")', '(505, -345, "SAWAH UTARA")'),
        ('(-356, -110, "Saluran\\nirigasi"),', ""),
        ('(-188, 26, "Dusun Sumur"), (190, -62, "Dusun Menara"), (60, 89, "Dusun Kentongan"),', ""),
        ('(-136, -262, "Kebun Kelapa"), (236, 272, "Kebun Kelapa"),', ""),
        ('(222, -264, "Kebun Pisang"),', ""),
        ("width = 1500", f"width = {WIDTH}"),
    ]:
        assert old in src, old
        src = src.replace(old, new)
    exec(src, C.__dict__)
    original = C.footprints
    C.hub_footprints = lambda plan: [t for t in original(plan) if t[1] == "hub"]

    def footprints(plan):
        out = C.hub_footprints(plan)
        out += [(f"P{i}", "plot", plot_poly(p)) for i, p in enumerate(plan["plots"], 1)]
        out += [(f"rumah{i}", "house", house_poly(h)) for i, h in enumerate(plan["houses"], 1)]
        out += [(p["name"], "place", C.rect(p["x"], p["z"], p["w"], p["d"], p["yaw"])) for p in plan.get("places", [])]
        return out

    C.footprints = footprints


def font(size):
    return ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", size)


def draw(plan, path):
    plots, lots = plan["plots"], C.footprints(plan)
    shown = [t for t in lots if t[1] == "hub"]
    plan["plots"] = []
    C.OUT = path + ".tmp.png"
    C.draw(plan, shown)
    plan["plots"] = plots
    im = Image.open(C.OUT).convert("RGB")
    os.remove(C.OUT)
    e = plan["extent"]
    k = im.width / (e["x1"] - e["x0"])

    def P(x, z):
        return ((x - e["x0"]) * k, (z - e["z0"]) * k)

    d = ImageDraw.Draw(im)
    for s in plan["sawah_petak"]:
        poly = C.rect(s["x"], s["z"], s["w"], s["d"], s["yaw"])
        d.polygon([P(*p) for p in poly], fill="#a9c65a", outline="#5d7a2c", width=3)
        a = math.radians(s["yaw"])
        for i in range(1, 7):
            z = -s["d"] / 2 + s["d"] * i / 7
            ends = [(s["x"] + x * math.cos(a) + z * math.sin(a), s["z"] - x * math.sin(a) + z * math.cos(a))
                    for x in (-s["w"] / 2 + 3, s["w"] / 2 - 3)]
            d.line([P(*ends[0]), P(*ends[1])], fill="#6f8f34", width=3)
    for p in plots:  # driveways under the plots
        gate = C.front(p, PLOT_D / 2)
        d.line([P(*gate), P(*nearest(plan, gate, DRIVE)[1])], fill="#b08a58", width=int(8 * k))
    for n, p in enumerate(plots, 1):
        a = math.radians(p["yaw"])

        def world(x, z):
            return (p["x"] + x * math.cos(a) + z * math.sin(a), p["z"] - x * math.sin(a) + z * math.cos(a))

        def quad(x0, z0, x1, z1, fill, w=1):
            d.polygon([P(*world(x, z)) for x, z in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))], fill=fill, outline="#4d3419", width=w)

        w, h = PLOT_W / 2, PLOT_D / 2
        quad(-w, -h, w, h, "#d9bd86", 4)
        for zone in ZONES:
            quad(*zone)
        quad(GATE_X - 4, -h, GATE_X + 4, h, "#ead7a8")
        quad(GATE_X - 7, h - 2, GATE_X + 7, h + 2, "#a8452f")
        d.text(P(*world(3, 0)), str(n), font=font(34), fill="#1f2a14", anchor="mm", stroke_width=5, stroke_fill="#fffbeb")
    names = []
    for place in plan["places"]:
        if place["name"] not in names:
            names.append(place["name"])
        poly = C.rect(place["x"], place["z"], place["w"], place["d"], place["yaw"])
        d.polygon([P(*p) for p in poly], fill=place["colour"], outline="#1f1a10", width=3)
    for name in ("jalan_depan_pasar", "lingkar", "jalan_kebun_barat", "jalan_kebun_timur"):
        pts, run = C.line_of(road(plan, name)), 0.0
        for a, b in zip(pts, pts[1:]):
            n = max(1, int(math.dist(a, b) // 4))
            for s in range(n):
                if int(run // 12) % 2 == 0:
                    d.line([P(a[0] + (b[0] - a[0]) * s / n, a[1] + (b[1] - a[1]) * s / n),
                            P(a[0] + (b[0] - a[0]) * (s + 1) / n, a[1] + (b[1] - a[1]) * (s + 1) / n)], fill="#1f62d6", width=6)
                run += math.dist(a, b) / n
    for stop in plan["stops"]:
        x, z = P(stop["x"], stop["z"])
        d.ellipse((x - 20, z - 20, x + 20, z + 20), fill="#1f62d6", outline="#ffffff", width=4)
        d.text((x, z), "H", font=font(27), fill="#ffffff", anchor="mm")
    for place in plan["places"]:
        d.text(P(place["x"], place["z"]), str(names.index(place["name"]) + 1), font=font(23), fill="#ffffff", anchor="mm",
               stroke_width=4, stroke_fill="#1f1a10")

    panel = 470
    out = Image.new("RGB", (im.width + panel, im.height), "#fffbeb")
    out.paste(im, (0, 0))
    d = ImageDraw.Draw(out)
    x, y = im.width + 26, 30
    d.text((x, y), "Tempat di peta", font=font(40), fill="#1f1a10")
    y += 70
    for i, name in enumerate(names, 1):
        colour = next(p["colour"] for p in plan["places"] if p["name"] == name)
        d.rectangle((x, y + 4, x + 40, y + 36), fill=colour, outline="#1f1a10", width=2)
        d.text((x + 20, y + 20), str(i), font=font(21), fill="#ffffff", anchor="mm", stroke_width=3, stroke_fill="#1f1a10")
        d.text((x + 56, y + 2), name, font=font(27), fill="#1f1a10")
        y += 44
    y += 20
    for text in ("1 sampai 10 di kotak besar = lahan", "H = halte angkot", "Biru putus-putus = rute angkot",
                 "Kotak hijau bergaris = petak sawah", "A sampai E = model rumah warga"):
        d.text((x, y), text, font=font(24), fill="#1f1a10")
        y += 36
    d.text((im.width / 2, 36), "Juragan Desa: denah opsi D, diperkaya (usulan)", font=font(44), fill="#1f1a10", anchor="mm",
           stroke_width=8, stroke_fill="#fffbeb")
    out.save(path, quality=86)


def main():
    patch_checker()
    with open(os.path.join(DIR, "denah_opsi_d.json"), encoding="utf-8") as f:
        plan = json.load(f)
    market_street(plan)
    stop_list, gate_walk = stops(plan)
    ground, places, sawah, houses, missed = enrich(plan)
    plan["places"], plan["sawah_petak"], plan["stops"] = places, sawah, stop_list
    prune(plan, ground.taken)
    bad, _, fp = C.check(plan)
    pasar = plan["hubs"]["pasar"]
    loket = C.side_of(pasar, 49, 9)
    at = C.dijkstra(plan, C.grid(plan, fp), loket)
    walk = [at(C.front(p, PLOT_D / 2 + 6)) / C.SPEED for p in plan["plots"]]
    market = min(math.dist((s["x"], s["z"]), loket) for s in stop_list)
    print(f"places {len(places)} missed {missed}; new houses {houses} (total {len(plan['houses'])}); sawah patches {len(sawah)}")
    print(f"stops {len(stop_list)}; gate to stop max {max(gate_walk) / C.SPEED:.1f} s; market stop to counter {market / C.SPEED:.1f} s")
    print("walk to counter %.0f..%.0f s" % (min(walk), max(walk)))
    print(f"PROBLEMS {len(bad)}")
    for b in bad[:12]:
        print("  ", b)
    draw(plan, os.path.join(DIR, "denah_final.jpg"))
    with open(os.path.join(DIR, "denah_final.json"), "w", encoding="utf-8") as f:
        json.dump(plan, f, separators=(",", ":"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
