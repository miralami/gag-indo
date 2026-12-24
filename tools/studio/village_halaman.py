"""Yards and roadsides (issue #30, PR 4): what stands in an empty yard, and where along the main roads something is missing.

Used by village_plan_d.py, which writes the result into village_plan_d.luau as `packs` and `yards`.
    python tools/studio/village_halaman.py [out.jpg]   draws the map of packs from that file (needs lune and Pillow)
"""
import json
import math
import os
import random
import subprocess
import sys
import tempfile

import village_plan_check as C

MAIN = ("lingkar", "jalan_depan_pasar", "jalan_kebun_barat", "jalan_kebun_timur", "jalan_ujung_barat",
        "jalan_ujung_utara", "jalan_ujung_timur", "masuk")  # spawn to market to every plot
EMPTY = 20  # studs of roadside with nothing on it: the most the issue allows
SEEN = 16  # how far from the road's edge a thing still counts as standing beside it

# A pack is about 12 wide and 7 deep, origin in the middle, front (towards the road) +z: { model, x, z, yaw, height? }.
# `fallback` is an older model used until the new one is uploaded; without one the item is left out.
PACKS = {
    "jemuran": {"size": (12, 7), "items": [
        {"model": "jemuran_baju", "x": 0, "z": -1.4, "yaw": 0, "fallback": "R5_jemuran"}, {"model": "bangku", "x": 1.5, "z": 2.3, "yaw": 0}]},
    "pisang": {"size": (12, 7), "items": [
        {"model": "pisang_c", "x": -2.8, "z": -0.6, "yaw": 40, "fallback": "pisang2", "h": 8.5}, {"model": "drum_biru", "x": 3, "z": 0.4, "yaw": 0},
        {"model": "rumput_liar", "x": 4.6, "z": -2, "yaw": 0}]},
    "ayam": {"size": (12, 7), "items": [
        {"model": "kandang", "x": -2.4, "z": -0.8, "yaw": 0}, {"model": "ayam_betina", "x": 3.2, "z": 0.6, "yaw": 60},
        {"model": "anak_ayam", "x": 4.6, "z": 2, "yaw": 30}]},
    "pot": {"size": (9, 5), "items": [
        {"model": "pot_kaleng", "x": 0, "z": 0.8, "yaw": 0, "fallback": "pot_bunga"}, {"model": "semak_b", "x": 0.4, "z": -1.6, "yaw": 30}]},
    "kebun": {"size": (12, 7), "items": [{"model": "kebun_kecil", "x": 0, "z": 0, "yaw": 0, "fallback": "pagar_hidup"}]},
    "liar": {"size": (6, 3), "items": [{"model": "rumput_liar", "x": 0, "z": 0, "yaw": 0, "fallback": "rumpun_semak"}]},
    # by the road: only what would grow there by itself, and now and then a bench in the shade
    "semak": {"size": (10, 5), "items": [
        {"model": "rumpun_semak", "x": -1.2, "z": 0, "yaw": 8}, {"model": "rumput_liar", "x": 4, "z": 0.6, "yaw": 50}]},
    "bunga": {"size": (10, 5), "items": [
        {"model": "semak_b", "x": -2.2, "z": -0.2, "yaw": 20}, {"model": "semak_a", "x": 2.4, "z": -0.6, "yaw": 140},
        {"model": "rumput_liar", "x": 0.6, "z": 1.7, "yaw": 0}]},
    "rumpun": {"size": (12, 7), "items": [
        {"model": "pisang_c", "x": -1.6, "z": -0.6, "yaw": 40, "fallback": "pisang2", "h": 8.5}, {"model": "semak_a", "x": 3.6, "z": 0.6, "yaw": 70}]},
    "teduh": {"size": (12, 7), "items": [
        {"model": "pohon_kamboja_b", "x": -2.6, "z": -1, "yaw": 25, "fallback": "pohon_kamboja", "h": 8}, {"model": "bangku", "x": 2.6, "z": 1.4, "yaw": 0},
        {"model": "rumput_liar", "x": 4.4, "z": -1.6, "yaw": 90}]},
}
YARD_TURN = ("jemuran", "pot", "kebun", "ayam", "pisang")  # yards, one after another
ROAD_TURN = ("liar", "semak", "liar", "rumpun", "bunga", "liar", "semak", "teduh")  # nothing planted or owned away from a house (2026-12-24)
# where the yard kit of the drawing stands: -1 left, 1 right of the path, 0 both sides
KIT_SIDE = {"jemuran": -1, "sumur": 1, "kebun": 0, "peti": -1, "gerobak": 1}


def turned(p, x, z):
    a = math.radians(p["yaw"])
    return p["x"] + x * math.cos(a) + z * math.sin(a), p["z"] - x * math.sin(a) + z * math.cos(a)


def outline(y, grow=0.0):
    w, d = PACKS[y["pack"]]["size"]
    return C.rect(y["x"], y["z"], w + grow, d + grow, y["yaw"])


def gap(p, poly):
    return 0.0 if C.inside(p, poly) else min(C.segd(p, a, b) for a, b in zip(poly, poly[1:] + poly[:1]))


def solids(plan, plot_size):
    """Polygons of everything big, and circles { x, z, r } of everything small."""
    big = [q for _, kind, q in C.footprints(plan) if kind in ("hub", "house")]
    m = plan["hubs"]["pasar"]
    big.append(C.rect(m["x"], m["z"], 132, 81, m["yaw"]))  # the market with the shops on its sides (assets/ruko_samping)
    big += [C.rect(p["x"], p["z"], *plot_size, p["yaw"]) for p in plan["plots"]]
    big += [C.rect(q["x"], q["z"], q["w"], q["d"], q["yaw"]) for q in plan["sawah_petak"]]
    dots = [(t["x"], t["z"], C.TREE_R[t["kind"]]) for t in plan["trees"]]
    dots += [(t["x"], t["z"], C.PROP_R[t["kind"]]) for t in plan["props"]]
    dots += [(t[0], t[1], 0.8) for t in plan["lamps"]] + [(t["x"], t["z"], 1.5) for t in plan["signs"]]
    return big, dots


def road_gaps(plan, plot_size, yards):
    """Stretches of a main road, one side at a time, with nothing within SEEN studs: { road, side, length, points }."""
    big, dots = solids(plan, plot_size)
    boxed = [((min(x for x, _ in q), max(x for x, _ in q), min(z for _, z in q), max(z for _, z in q)), q)
             for q in big + [outline(y) for y in yards]]

    def near(a, b, box):  # their boxes overlap: the exact and slow test is needed
        return (min(a[0], b[0]) <= box[1] and max(a[0], b[0]) >= box[0] and min(a[1], b[1]) <= box[3] and max(a[1], b[1]) >= box[2])

    # a green, a square or a forecourt is meant to be open
    open_ground = [a["points"] for a in plan["areas"] if a["kind"] in ("alun_rumput", "paving", "halaman")]
    out = []
    for r in plan["roads"]:
        if r["name"] not in MAIN:
            continue
        pts, step = C.line_of(r), 2.0
        line = []
        for a, b in zip(pts, pts[1:]):
            n = max(1, round(math.dist(a, b) / step))
            line += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, (b[0] - a[0]) / math.dist(a, b), (b[1] - a[1]) / math.dist(a, b))
                     for i in range(n) if a != b]
        for side in (-1, 1):
            run = []
            for x, z, tx, tz in line:
                nx, nz = -tz * side, tx * side
                e, f = r["width"] / 2 + 1, r["width"] / 2 + SEEN
                a, b = (x + nx * e, z + nz * e), (x + nx * f, z + nz * f)
                mid = (x + nx * (e + 4), z + nz * (e + 4))
                full = z > 300 or any(C.inside(mid, q) for q in open_ground)  # past the gate, or open on purpose
                full = full or any(near(a, b, box) and C.seg_poly(a, b, q) == 0 for box, q in boxed) or any(C.segd((dx, dz), a, b) < dr for dx, dz, dr in dots)
                # another road or a drive joins here
                full = full or any(o["name"] != r["name"] and C.line_point(C.line_of(o), mid) < o["width"] / 2 + 1 for o in plan["roads"])
                if full:
                    if len(run) * step > EMPTY:
                        out.append({"road": r["name"], "side": side, "length": len(run) * step, "points": run, "width": r["width"]})
                    run = []
                else:
                    run.append((x, z, nx, nz))
            if len(run) * step > EMPTY:
                out.append({"road": r["name"], "side": side, "length": len(run) * step, "points": run, "width": r["width"]})
    return out


def place(plan, plot_size):
    """The packs: one more for each house yard, then the least that closes the gaps along the main roads."""
    big, dots = solids(plan, plot_size)
    channels = [c for c in plan["water"]["channels"]]
    people = [(m["x"], m["z"], 3.0) for m in plan["people"]] + [(plan["spawn"]["x"], plan["spawn"]["z"], 14.0), (plan["gapura"]["x"], plan["gapura"]["z"], 16.0)]
    yards = []

    def free(y, own=None, margin=1.0):
        q = outline(y, margin)
        return (not any(C.poly_poly(q, b) < 1 for b in big if b is not own)
                and not any(gap((x, z), q) < r for x, z, r in dots + people)
                and not any(C.poly_poly(q, outline(o)) < 2 for o in yards)
                and not any(C.line_poly(C.line_of(r), q) < r["width"] / 2 + 1 for r in plan["roads"])
                and not any(C.line_poly([tuple(p) for p in c["points"]], q) < c["width"] / 2 + 2 for c in channels)
                and (not plan["water"].get("pond") or C.poly_poly(q, [tuple(p) for p in plan["water"]["pond"]["points"]]) > 2))

    houses = [C.rect(h["x"], h["z"], 38, 28, h["yaw"], 10) for h in plan["houses"]]
    turn = 0
    for i, h in enumerate(plan["houses"]):
        side = -KIT_SIDE[h["kit"]]
        if side == 0:
            continue  # bananas on both sides already
        names = [n for n in YARD_TURN[turn % 5:] + YARD_TURN[:turn % 5] if n != h["kit"]]
        x, z = turned(h, side * 13.2, 19)
        y = {"pack": names[0], "x": round(x, 1), "z": round(z, 1), "yaw": h["yaw"], "house": i + 1}
        others = [b for b in big if b != houses[i]]
        if any(C.poly_poly(outline(y), b) < 0.5 for b in others) or any(gap((dx, dz), outline(y)) < r for dx, dz, r in dots):
            continue
        yards.append(y)
        turn += 1

    # Walk each long gap from its start and set a pack down only when almost EMPTY studs have gone by.
    turn, stuck = 0, set()
    for _ in range(12):
        added = False
        for g in road_gaps(plan, plot_size, yards):
            key = (g["road"], g["side"], g["points"][0][:2])
            if key in stuck:
                continue
            best = None
            for name in dict.fromkeys((ROAD_TURN[turn % len(ROAD_TURN)], "semak", "liar")):
                w, d = PACKS[name]["size"]
                far = min(int((EMPTY - 1 + w / 2) / 2), len(g["points"]) - 1)
                if len(g["points"]) * 2 < EMPTY * 2:
                    far = len(g["points"]) // 2  # a short gap: in its middle
                for k in range(far, max(0, far - 7), -1):
                    x, z, nx, nz = g["points"][k]
                    off = g["width"] / 2 + 2.5 + d / 2
                    y = {"pack": name, "x": round(x + nx * off, 1), "z": round(z + nz * off, 1), "yaw": round(math.degrees(math.atan2(-nx, -nz)), 1)}
                    lonely = name != "teduh" or all(o["pack"] != "teduh" or math.dist((o["x"], o["z"]), (y["x"], y["z"])) > 70 for o in yards)
                    if lonely and free(y):
                        best = y
                        break
                if best:
                    break
            if best:
                yards.append(best)
                turn += 1
                added = True
            else:
                stuck.add(key)
        if not added:
            break
    return yards


def grass(plan, plot_size, yards, count=125, apart=17):
    """Wild tufts { x, z, model, yaw, scale }: groups of three to five where nobody mows, the open lawn left bare.

    A group stands at the foot of a wall (never the front), round a trunk or along a road; one kind of flower to a group.
    """
    rng = random.Random(20261224)
    big, dots = solids(plan, plot_size)
    big = big + [outline(y, 1) for y in yards]
    big += [a["points"] for a in plan["areas"] if a["kind"] in ("paving", "halaman")]
    if plan["water"].get("pond"):
        big.append([tuple(p) for p in plan["water"]["pond"]["points"]])
    dots = dots + [(m["x"], m["z"], 2.0) for m in plan["people"]] + [(plan["spawn"]["x"], plan["spawn"]["z"], 12.0)]
    roads = [(C.line_of(r), r["width"] / 2 + 1.6) for r in plan["roads"]]
    roads += [([tuple(p) for p in c["points"]], c["width"] / 2 + 2) for c in plan["water"]["channels"]]
    boxes = [(min(x for x, _ in q) - 1, max(x for x, _ in q) + 1, min(z for _, z in q) - 1, max(z for _, z in q) + 1, q) for q in big]

    def free(x, z):
        return (not any(a < x < b and c < z < d and gap((x, z), q) < 0.9 for a, b, c, d, q in boxes)
                and not any((x - dx) ** 2 + (z - dz) ** 2 < (dr + 0.5) ** 2 for dx, dz, dr in dots)
                and not any(C.line_point(line, (x, z)) < r for line, r in roads))

    walls, trunks, verges = [], [], []  # { x, z, way the edge runs }
    for _, kind, q in C.footprints(plan):
        if kind == "plot":
            continue
        mid = (sum(p[0] for p in q) / 4, sum(p[1] for p in q) / 4)
        yaw = min(list(plan["hubs"].values()) + plan["houses"], key=lambda h: math.dist((h["x"], h["z"]), mid))["yaw"]
        front = (math.sin(math.radians(yaw)), math.cos(math.radians(yaw)))
        for a, b in zip(q, q[1:] + q[:1]):
            n = math.dist(a, b)
            tx, tz = (b[0] - a[0]) / n, (b[1] - a[1]) / n
            nx, nz = -tz, tx
            if (a[0] - mid[0]) * nx + (a[1] - mid[1]) * nz < 0:
                nx, nz = -nx, -nz
            if nx * front[0] + nz * front[1] > 0.7:
                continue
            for s in (0.04, rng.uniform(0.3, 0.7), 0.96):
                walls.append((a[0] + tx * n * s + nx * 1.9, a[1] + tz * n * s + nz * 1.9, tx, tz))
    for t in plan["trees"]:
        a = rng.uniform(0, math.tau)
        r = C.TREE_R[t["kind"]] + 1.6
        trunks.append((t["x"] + math.cos(a) * r, t["z"] + math.sin(a) * r, -math.sin(a), math.cos(a)))
    for r in plan["roads"]:
        if r["name"].startswith("masuk_lahan"):
            continue
        for a, b in zip(C.line_of(r), C.line_of(r)[1:]):
            n = math.dist(a, b)
            if n and rng.random() < n / 24:
                side, s = rng.choice((-1, 1)), rng.random()
                tx, tz = (b[0] - a[0]) / n, (b[1] - a[1]) / n
                off = r["width"] / 2 + rng.uniform(2.6, 4.2)
                verges.append((a[0] + tx * n * s - tz * side * off, a[1] + tz * n * s + tx * side * off, tx, tz))
    out, middles = [], []
    for spots, most in ((walls, 0.45), (trunks, 0.8), (verges, 1)):
        rng.shuffle(spots)
        for x, z, tx, tz in spots:
            if len(middles) >= count * most:
                break
            if not free(x, z) or any(math.dist((x, z), m) < apart for m in middles):
                continue
            model, group = rng.choice(("rumput_a", "rumput_b")), [(x, z, rng.uniform(1.2, 1.45))]
            want, tries = rng.randint(3, 5), 0
            while len(group) < want and tries < 40:
                tries += 1
                along, across = rng.uniform(1.3, 4.2) * rng.choice((-1, 1)), rng.uniform(-0.9, 0.9)
                gx, gz = x + tx * along - tz * across, z + tz * along + tx * across
                if free(gx, gz) and all(math.dist((gx, gz), g[:2]) > 1.2 for g in group):
                    group.append((gx, gz, rng.uniform(0.65, 1.05)))
            if len(group) < 3:
                continue
            middles.append((x, z))
            out += [{"model": model, "x": round(gx, 1), "z": round(gz, 1), "yaw": rng.randrange(360), "scale": round(s, 2)} for gx, gz, s in group]
    return out


def draw(plan, path):
    from PIL import Image, ImageDraw, ImageFont
    X0, X1, Z0, Z1, K = -620, 610, -345, 345, 2
    im = Image.new("RGB", ((X1 - X0) * K, (Z1 - Z0) * K), "#dfe8c8")
    d = ImageDraw.Draw(im)
    at = lambda p: ((p[0] - X0) * K, (p[1] - Z0) * K)
    poly = lambda q, c, o=None: d.polygon([at(p) for p in q], fill=c, outline=o)
    for a in plan["areas"]:
        poly(a["points"], "#cfe0a0" if a["kind"] == "alun_rumput" else "#e6dcc6")
    for r in plan["roads"]:
        d.line([at(p) for p in C.line_of(r)], fill="#8c8c8c" if r["kind"] == "aspal" else "#d2b48c", width=int(r["width"] * K), joint="curve")
    big, dots = solids(plan, (plan["plot"]["width"], plan["plot"]["depth"]))
    for q in big:
        poly(q, "#f7f1e2", "#7a6a50")
    for x, z, r in dots:
        d.ellipse([*at((x - r, z - r)), *at((x + r, z + r))], fill="#8fb070")
    for g in road_gaps(plan, (plan["plot"]["width"], plan["plot"]["depth"]), []):
        d.line([at((x + nx * (g["width"] / 2 + 2), z + nz * (g["width"] / 2 + 2))) for x, z, nx, nz in g["points"]], fill="#e04030", width=3)
    color = {"jemuran": "#3a78c8", "pisang": "#2f8a3a", "ayam": "#d08a20", "pot": "#b04a9a", "kebun": "#7a4a20", "liar": "#6aa030",
             "semak": "#1f6b4a", "bunga": "#d06090", "rumpun": "#2fa08a", "teduh": "#5a5ad0"}
    for t in plan["grass"]:
        d.ellipse([*at((t["x"] - 1.1, t["z"] - 1.1)), *at((t["x"] + 1.1, t["z"] + 1.1))], fill="#d010a0")
    font = ImageFont.truetype("arialbd.ttf", 18)
    for i, y in enumerate(plan["yards"], 1):
        poly(outline(y, 3), color[y["pack"]], "black")
        px, pz = at((y["x"], y["z"]))
        d.text((px, pz), str(i), font=font, fill="white", anchor="mm", stroke_width=2, stroke_fill="black")
    d.rectangle([10, 10, 330, 360], fill="white", outline="black")
    for i, (k, c) in enumerate(color.items()):
        n = sum(y["pack"] == k for y in plan["yards"])
        d.rectangle([22, 22 + i * 30, 44, 42 + i * 30], fill=c)
        d.text((54, 32 + i * 30), f"{k}: {n}", font=font, fill="black", anchor="lm")
    d.line([22, 338, 44, 338], fill="#e04030", width=4)
    d.text((54, 338), "tepi jalan kosong > 20 stud", font=font, fill="black", anchor="lm")
    im.save(path, quality=85)


def main():
    with tempfile.TemporaryDirectory(dir=os.path.dirname(os.path.abspath(__file__))) as tmp:
        script = os.path.join(tmp, "dump.luau")
        with open(script, "w", encoding="utf-8") as f:
            f.write('require("@lune/stdio").write(require("@lune/serde").encode("json", require("../village_plan_d")))\n')
        plan = json.loads(subprocess.check_output(["lune", "run", script], cwd=C.ROOT))
    plan["sawah_petak"] = plan["rice"]
    size = (plan["plot"]["width"], plan["plot"]["depth"])
    before, after = road_gaps(plan, size, []), road_gaps(plan, size, plan["yards"])
    print(f"empty roadside over {EMPTY} studs: {len(before)} stretches, {sum(g['length'] for g in before):.0f} studs -> "
          f"{len(after)} stretches, {sum(g['length'] for g in after):.0f} studs; packs {len(plan['yards'])}")
    for g in after:
        print("  left:", g["road"], g["side"], g["length"], [round(v) for v in g["points"][len(g["points"]) // 2][:2]])
    if len(sys.argv) > 1:
        draw(plan, sys.argv[1])


if __name__ == "__main__":
    main()
