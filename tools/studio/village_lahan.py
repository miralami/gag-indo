"""Draw the plan with the big plots (owner, 2026-12-24: "aku mau GEDE lahan overallnya").

Usage: python tools/studio/village_lahan.py   (needs Pillow and lune)

Starts from option D (denah_opsi_d.json). The hubs, the ring road, the pond and the football field stay. The land outside
the ring is stretched SHIFT studs to the west and to the east, the garden roads become a loop with a straight-ish spine on
each side, and the ten plots stand on both sides of those spines. Every plot is 132 wide and 180 deep: a 136-deep yard and,
behind it, a 44-deep strip of land to buy. Writes denah_lahan_besar.jpg and .json, which village_plan_d.py reads.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import village_denah as D  # noqa: E402

C = D.C
OUT = os.path.join(D.DIR, "denah_lahan_besar")
D.PLOT_W, D.PLOT_D = 132, 180
D.STOP_SHARE = 60
D.GATE_X = 9  # the gate and the path are this far to the right of a plot's middle
# x0, z0, x1, z1 in a plot's own frame, gate at +z (z = 90). A village house is 28 x 29.
ZONES = {"kebun": (-64, 4, 2, 88), "pompa": (-22, -20, 2, 2), "kompos": (-22, -44, 2, -22), "kandang": (-64, -44, -24, 2),
         "rumah": (16, -44, 64, 0), "dapur": (16, 2, 64, 28), "jemuran": (16, 30, 64, 44), "lumbung": (16, 46, 40, 68),
         "meja": (42, 46, 64, 68), "parkir": (16, 70, 64, 88), "jalan": (4, -46, 14, 90),
         "perluasan_1": (-64, -88, 2, -48), "perluasan_2": (4, -88, 64, -48)}
COLOURS = {"kebun": "#86a83c", "pompa": "#4aa3d6", "kompos": "#8a6a45", "kandang": "#d9b383", "rumah": "#b8492f",
           "dapur": "#e07a58", "jemuran": "#ecd9a6", "lumbung": "#c99a5a", "meja": "#b98a5a", "parkir": "#c9c3b4",
           "perluasan_1": "#a9b98a", "perluasan_2": "#b9c69c"}
D.ZONES = [(*ZONES[k], c) for k, c in COLOURS.items()]
SHIFT = 140
MARGIN = 40  # the plan's edge moves out by this much
WEST, EAST = (-145, -462), (176, 450)  # the band that is stretched on each side
# x, z, yaw of the gate. P1 to P4 and P10 west, P5 to P9 east; the order keeps old neighbours close.
PLOTS = [(-252, 6, -91), (-480, -76, 88), (-478, 70, 91), (-250, -226, -88), (262, -226, 91),
         (489, -128, -91), (264, -53, 88), (490, 18, -88), (488, 164, -92), (-481, -222, 92)]
NEIGHBOURS = [[2, 3, 4], [1, 3, 10], [1, 2], [1, 10], [6, 7], [5, 7, 8], [5, 6, 8], [6, 7, 9], [8], [2, 4]]
# houses of option D that stood where a plot or a road is now: index -> x, z, yaw
HOUSES = {6: (-262, 129, 180), 7: (-316, 130, 182), 8: (-212, 129, 178), 9: (-257.5, -96, 182), 10: (-128, -266, 14),
          13: (324, 113, 180), 14: (212, 113, -178), 15: (268, 111, -182), 16: (292, 212, -96)}
BENGKEL = (-300, -105, -70.19)  # the old tin shed, src/shared/BengkelJadul.luau
UBENGKEL = (92, -134, 93)  # where it stood when this was drawn; now src/shared/Bengkel.luau (village_plan_d.py, swap_lobby)


def warp(x, z=0):
    """Outside the ring the land is wider; between the channel and the edge of the plan it is squeezed."""
    for (near, far), edge, way in ((WEST, -690, -1), (EAST, 660, 1)):
        if (x - near) * way <= 0:
            continue
        if (x - far) * way <= 0:
            return x + way * SHIFT * (x - near) / (far - near)
        if (x - edge) * way <= 0:
            return x + way * (SHIFT + (MARGIN - SHIFT) * (x - far) / (edge - far))
        return x + way * MARGIN
    return x


def stretch(plan):
    def move(points):
        return [[round(warp(p[0]), 1), p[1]] + list(p[2:]) for p in points]

    plan["extent"]["x0"] -= MARGIN
    plan["extent"]["x1"] += MARGIN
    water = plan["water"]
    for c in water["channels"] + plan["sawah"]:
        c["points"] = move(c["points"])
    for s in plan["sawah"]:  # the squeezed fields get fewer, not narrower, terraces
        s["bands"] = {"sawah_barat": 4, "sawah_timur": 4}.get(s["name"], s["bands"])
    water["waterfall"]["x"] = warp(water["waterfall"]["x"])
    for s in plan["small_bridges"]:
        s["x"] = warp(s["x"])
    ends = water["river"]["points"]
    water["river"]["points"] = move(ends)


def curve(points, rounds=2):
    """Cut the corners, so a road drawn with a few points bends like the others."""
    for _ in range(rounds):
        out = [points[0]]
        for a, b in zip(points, points[1:]):
            out += [[a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25], [a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75]]
        points = out + [points[-1]]
    return [[round(x, 1), round(z, 1)] for x, z in points]


def roads(plan):
    D.market_street(plan)
    plan["roads"] = [r for r in plan["roads"] if r["name"] not in ("jalan_timur", "gang_timur", "gang_air_terjun")]
    lines = {
        "jalan_kebun_barat": [[-136, -142], [-190, -141], [-270, -143], [-335, -140], [-366, -118], [-363, -60], [-368, 0],
                              [-364, 60], [-352, 88], [-300, 90], [-240, 85], [-180, 89], [-121, 96]],
        "jalan_kebun_timur": [[134, -141], [190, -143], [270, -141], [345, -143], [376, -120], [373, -60], [378, 0],
                              [373, 48], [350, 71], [280, 68], [215, 72], [155, 68]],
        "jalan_ujung_barat": [[-364, -108], [-367, -160], [-364, -200], [-366, -236]],
        "jalan_ujung_utara": [[375, -108], [373, -160], [377, -200], [374, -236]],
        "jalan_ujung_timur": [[374, 40], [377, 90], [373, 130], [376, 176]],
        "gang_air_terjun": [[-86, -232], [-91, -262], [-90, -303], [-130, -306], [-240, -304], [-380, -305], [-500, -306], [-586, -317]],
    }
    for name, points in lines.items():
        foot = name.startswith("gang")
        old = [r for r in plan["roads"] if r["name"] == name]
        plan["roads"] = [r for r in plan["roads"] if r["name"] != name]
        plan["roads"].append({"name": name, "width": 8 if foot else 14, "kind": "gang" if foot else "tanah", "closed": False,
                              "points": curve(points)})
        assert foot or name.startswith("jalan_ujung") or old, name
    for w in plan["walkers"]:
        if w.get("road") == "gang_timur":
            w["road"] = "jalan_kebun_timur"
        elif w.get("road") == "jalan_timur":
            w["road"], w["lane"] = "jalan_kebun_timur", -5


D.DRIVE += ("jalan_ujung_barat", "jalan_ujung_utara", "jalan_ujung_timur")
D.STREETS = tuple(n for n in D.STREETS if n != "jalan_timur") + D.DRIVE[-3:]
D.PLACES = [(n, w, d, c, warp(x), z, r) for n, w, d, c, x, z, r in D.PLACES if n != "Bengkel motor"]
D.MORE_HOUSES = [(warp(x), z, m) for x, z, m in D.MORE_HOUSES]


def main():
    D.patch_checker()
    with open(os.path.join(D.DIR, "denah_opsi_d.json"), encoding="utf-8") as f:
        plan = json.load(f)
    stretch(plan)
    roads(plan)
    plan["plots"] = [{"x": x, "z": z, "yaw": yaw} for x, z, yaw in PLOTS]
    for i, (x, z, yaw) in HOUSES.items():
        plan["houses"][i].update(x=x, z=z, yaw=yaw)
    workshop = {"name": "Bengkel motor", "w": 28, "d": 22, "colour": "#5d6b78", "x": BENGKEL[0], "z": BENGKEL[1], "yaw": BENGKEL[2]}
    ground = D.Ground
    solid = [C.rect(x, z, 28, 22, yaw) for x, z, yaw in (BENGKEL, UBENGKEL)]
    D.Ground = lambda p, fixed, drives: ground(p, fixed + solid, drives)
    stop_list, gate_walk = D.stops(plan)
    taken, places, sawah, houses, missed = D.enrich(plan)
    plan["places"], plan["sawah_petak"], plan["stops"] = [workshop] + places, sawah, stop_list
    D.prune(plan, taken.taken)
    # lamps along the new roads: the arm reaches over the road
    solids = [q for _, _, q in C.footprints(plan)]
    for r in plan["roads"]:
        if not r["name"].startswith(("jalan_kebun", "jalan_ujung")):
            continue
        run, side = 40.0, 1
        for a, b in zip(r["points"], r["points"][1:]):
            n = math.dist(a, b)
            run += n
            if run < 62 or n == 0:
                continue
            nx, nz = -(b[1] - a[1]) / n * side, (b[0] - a[0]) / n * side
            x, z = b[0] + nx * 9.2, b[1] + nz * 9.2
            if (all(not C.inside((x, z), q) for q in solids) and all(C.line_point(d, (x, z)) > 8 for d in taken.drives)
                    and all(C.line_point(C.line_of(o), (x, z)) > o["width"] / 2 + 1.5 for o in plan["roads"])
                    and all(math.dist((x, z), (t["x"], t["z"])) > 5 for t in plan["props"] + plan["trees"])):
                plan["lamps"].append([round(x, 1), round(z, 1), round(math.degrees(math.atan2(-nx, -nz)), 1)])
                run, side = 0.0, -side
    plan["neighbors"] = NEIGHBOURS
    bad, _, fp = C.check(plan)
    loket = C.side_of(plan["hubs"]["pasar"], 49, 9)
    at = C.dijkstra(plan, C.grid(plan, fp), loket)
    walk = [at(C.front(p, D.PLOT_D / 2 + 6)) / C.SPEED for p in plan["plots"]]
    print(f"places {len(places)} missed {missed}; houses later {houses}; rice beds {len(sawah)}; lamps {len(plan['lamps'])}")
    print("walk gate to counter, s: " + " ".join(f"{w:.0f}" for w in walk))
    print(f"PROBLEMS {len(bad)}")
    for b in bad:
        print("  ", b)
    D.draw(plan, OUT + ".jpg")
    with open(OUT + ".json", "w", encoding="utf-8") as f:
        json.dump(plan, f, separators=(",", ":"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
