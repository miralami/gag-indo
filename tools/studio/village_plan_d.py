"""Turn the drawing with the big plots (denah_lahan_besar.json, from village_lahan.py) into the builder's plan for stage 1.

Usage: python tools/studio/village_plan_d.py   (needs Pillow and lune)
Writes tools/studio/village_plan_d.luau and exits 1 on any overlap.

Stage 1 is channels, rice, roads, the ten 132 x 180 plots and a bus shelter near every gate. The extra houses and the
named places of later stages are only written as `keep`: ground where the builder plants no wild tree.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import village_denah as D  # noqa: E402
import village_halaman as Y  # noqa: E402
import village_lahan as L  # noqa: E402
sys.path.insert(0, os.path.join(D.C.ROOT, "assets", "kebun"))
import layout as K  # noqa: E402

C = D.C
OUT = os.path.join(C.ROOT, "tools", "studio", "village_plan_d.luau")
HOUSES = 17  # the houses that stand today; the rest of the drawing's houses are stage 2
GATE = D.GATE_X
SIZE = (D.PLOT_W, D.PLOT_D)
SHELTER = (17, 9)

def local(p, x, z):
    a = math.radians(p["yaw"])
    return (p["x"] + x * math.cos(a) + z * math.sin(a), p["z"] - x * math.sin(a) + z * math.cos(a))


def gap(point, poly):
    if C.inside(point, poly):
        return 0.0
    return min(C.segd(point, a, b) for a, b in zip(poly, poly[1:] + poly[:1]))


def shelter(plan, stop, solid, drives):
    """The free roadside spot nearest the gates it serves, facing the road and clear of every driveway."""
    gates = [local(plan["plots"][i - 1], GATE, D.PLOT_D / 2) for i in stop["plots"]]
    best = None
    for r in plan["roads"]:
        if r["name"] not in ("jalan_kebun_barat", "jalan_kebun_timur") + D.DRIVE[-3:]:
            continue
        for a, b in zip(C.line_of(r), C.line_of(r)[1:]):
            n = math.dist(a, b)
            if n == 0 or math.dist(a, (stop["x"], stop["z"])) > 70:
                continue
            for side in (-1, 1):
                nx, nz = -(b[1] - a[1]) / n * side, (b[0] - a[0]) / n * side
                off = r["width"] / 2 + SHELTER[1] / 2 + 1.5
                x, z = a[0] + nx * off, a[1] + nz * off
                yaw = math.degrees(math.atan2(-nx, -nz))
                poly = C.rect(x, z, *SHELTER, yaw)
                if any(C.poly_poly(poly, q) < 2 for q in solid):
                    continue
                if any(C.line_poly(C.line_of(o), poly) < o["width"] / 2 + 0.5 for o in plan["roads"]):
                    continue
                if any(C.line_poly(d, poly) < 6 for d in drives):
                    continue
                cost = max(math.dist(g, (x, z)) for g in gates)
                if best is None or cost < best[0]:
                    best = (cost, x, z, yaw, poly)
    return best


def lua(v, depth=0):
    pad = "\t" * (depth + 1)
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return f"{round(v, 2):g}" if abs(v) < 1e5 else str(v)
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, list):
        if all(isinstance(x, (int, float)) for x in v):
            return "{ " + ", ".join(lua(x) for x in v) + " }" if v else "{}"
        return "{\n" + "".join(f"{pad}{lua(x, depth + 1)},\n" for x in v) + "\t" * depth + "}"
    flat = all(not isinstance(x, (list, dict)) for x in v.values())
    items = [f"{k} = {lua(x, depth + 1)}" for k, x in v.items() if x is not None]
    if flat and depth:
        return "{ " + ", ".join(items) + " }"
    return "{\n" + "".join(f"{pad}{i},\n" for i in items) + "\t" * depth + "}"


SHOP_NAMES = {"warteg": "WARTEG MURAH MERIAH", "buah": "BUAH & SAYUR", "daging": "TELUR DAGING IKAN",
              "tani": "TOKO TANI & PAKAN", "alat": "ALAT TANI", "pakaian": "PAKAIAN"}


def shops():
    """The six shops on the sides of the market, in the market's own frame (z towards the gate)."""
    with open(os.path.join(C.ROOT, "assets", "ruko_samping", "boxes.json"), encoding="utf-8") as f:
        b = json.load(f)
    return [{"name": n, "sign": SHOP_NAMES[n], "x": x, "z": -y, "yaw": yaw, "face": -b["faces"][n], "door": b["closed"].get(n, ""),
             "sign_at": next(q["centre"] for q in b["boards"] if q["item"] == "ruko_" + n and q["name"] == "nama")}
            for n, (x, y, yaw) in b["places_blender_xy_yaw"].items()]


def market_roof():
    """The one roof over the whole market (atap_los) and its hanging lamps, in the market's own frame."""
    with open(os.path.join(C.ROOT, "assets", "ruko_samping", "boxes.json"), encoding="utf-8") as f:
        b = json.load(f)
    x, y = b["roof_blender_xy"]
    return {"x": x, "z": -y, "lamps": [[lx, lz, -ly] for lx, ly, lz in b["lamps_blender_xyz"]]}


def water_things(plan):
    """Sluice gates, a second footbridge, and the hut and scarecrows in the rice (issue #30, PR 3)."""
    water = plan["water"]
    water["waterfall"]["height"] = 28  # 22 in the drawing: it has to show over the trees along its footpath
    water["waterfall"]["yaw"] = 50  # and to face the people who walk up that path

    def on(channel, z):
        """The point of a channel nearest to this z, and the way it runs there."""
        pts = next(c for c in water["channels"] if c["name"] == channel)["points"]
        i = min(range(1, len(pts) - 1), key=lambda k: abs(pts[k][1] - z))
        return pts[i][0], pts[i][1], math.degrees(math.atan2(pts[i + 1][0] - pts[i - 1][0], pts[i + 1][1] - pts[i - 1][1]))

    water["gates"] = []
    for channel, z in (("irigasi_barat", -118), ("irigasi_barat", 121), ("irigasi_utara", -232), ("irigasi_timur", 20)):
        x, z, yaw = on(channel, z)
        water["gates"].append({"x": x, "z": z, "yaw": round(yaw, 1)})
    x, z, yaw = on("irigasi_timur", 60)
    bridges = plan["small_bridges"] + [{"x": x, "z": z, "yaw": round(yaw - 90, 1)}]
    # `clear`: studs around it without rice
    props = [{"kind": "saung", "x": -517, "z": 146, "yaw": 90, "clear": 7},
             {"kind": "orang_orangan", "x": -550, "z": 60, "yaw": 90, "clear": 1},
             {"kind": "orang_orangan", "x": -545, "z": -90, "yaw": 70, "clear": 1},
             {"kind": "orang_orangan", "x": 520, "z": 70, "yaw": -90, "clear": 1}]
    for t in props:  # placed on the narrower map of option D
        t["x"] = round(L.warp(t["x"]), 1)
    return water, bridges, props


# the drawing's market, in the market's own frame; what waits for its feature gets a plain name
STALL_NAMES = {"BORONG": "BUAH"}


def market_stalls():
    """Stalls, food carts, tables and small things under the market's roof. The weighing table waits: selling is still in the pendopo."""
    with open(os.path.join(C.ROOT, "assets", "pasar_dalam", "denah", "tata_letak.json"), encoding="utf-8") as f:
        layout = json.load(f)
    out = [{"name": n, "x": x, "z": -y, "yaw": yaw, "sign": STALL_NAMES.get(sign, sign)}
           for n, x, y, yaw, sign in layout["barang"] if n not in ("meja_timbang", "obor")]
    return out + [{"name": "lampu_gantung", "x": x, "y": up, "z": -y, "yaw": 0, "sign": ""} for x, y, up in layout["lampu"]]


YARD_WALL = 43.6  # from the middle of the market to the outside of its back wall
YARD_NAMES = {"bongkar_muat": "BONGKAR MUAT", "truk_sayur": "DOA IBU", "parkir_pasar": "PARKIR MOTOR", "bak_sampah": "DILARANG BUANG SAMPAH"}


def market_yard(plan):
    """The yard behind the market (assets/halaman_pasar), on the map: its models, motorbikes, cement and lamps."""
    with open(os.path.join(C.ROOT, "assets", "halaman_pasar", "boxes.json"), encoding="utf-8") as f:
        b = json.load(f)
    m = plan["hubs"]["pasar"]
    x0, z0 = m["x"], m["z"] + YARD_WALL  # the market looks north, so its back is on the south
    boards = {q["item"]: q for q in b["boards"]}
    return {"models": [{"name": n, "x": x0 + x, "z": z0 - y, "yaw": yaw, "sign": YARD_NAMES.get(n, ""),
                        "sign_at": boards[n]["centre"] + boards[n]["size"] + [boards[n]["tilt"]] if n in boards else []}
                       for n, (x, y, yaw) in b["places"].items()],
            "motors": [{"x": x0 + x, "z": z0 - y, "yaw": yaw} for x, y, yaw in b["motors"]],
            "slabs": [[x0 + a, x0 + c, round(z0 - e, 2), round(z0 - d, 2)] for a, c, d, e in b["slabs"]],
            "lamps": [[x0 + x, h, z0 - y] for x, y, h in b["lamps"]]}


def side_lane(plan):
    """The footpath along the market makes room for the shops' veranda (which ends 65 studs from the middle)."""
    lane = next(r for r in plan["roads"] if r["name"] == "gang_selatan")
    lane["points"] = [[68.5 if -5 < z < 80 else x + (2 if -12 < z < 90 else 0), z] for x, z in lane["points"]]
    lane["width"] = 6  # the warung is on its other side
    for t in plan["props"]:
        if t["kind"] == "becak" and 70 < t["x"] < 78 and 0 < t["z"] < 80:
            t["x"], t["z"] = 79, 64


# The figure eight (owner, 2026-12-26): the lobby fills the upper loop, straight across from the market's front; the village's
# offices stand in the lower one, behind the market. Done on the finished plan, so nothing outside the ring road moves.
UPPER = (-126, 134, -232, -28)  # x0, x1, z0, z1 of the ground inside the upper loop
OFFICES = {"balai": (0, 176, 0), "pakrt": (64, 178, 0), "polisi": (124, 160, 90)}  # Bengkel.SPOT went with them


# from the road to the three doors, along their fronts, and up to the market's yard
OFFICE_PATHS = [[(0, 224), (0, 200)], [(64, 226), (64, 203)], [(162, 160), (144, 160)], [(0, 212), (36, 211), (64, 212)],
                [(34, 211), (32, 180), (33, 150), (22, 116)]]


def swap_lobby(out):
    def upper(x, z):
        return UPPER[0] < x < UPPER[1] and UPPER[2] < z < UPPER[3] and C.inside((x, z), next(r["points"] for r in out["roads"] if r["name"] == "lingkar"))

    for key, (x, z, yaw) in OFFICES.items():
        out["hubs"][key] = dict(out["hubs"][key], x=x, z=z, yaw=yaw)
    walls = [C.rect(x, z, 52, 50, yaw) for x, z, yaw in OFFICES.values()]
    for k in ("props", "trees", "signs", "people", "yards"):
        out[k] = [t for t in out[k] if not upper(t["x"], t["z"]) and all(gap((t["x"], t["z"]), w) > 0 for w in walls)]
    out["lamps"] = [t for t in out["lamps"] if not upper(t[0], t[1])]
    out["signs"] += [{"x": -24, "z": -33}, {"x": -24, "z": -223}]  # by the front gate and by the back door of the lobby
    out["areas"] = [a for a in out["areas"] if a["name"] not in ("alun_alun", "bundaran", "depan_balai")]
    for r in out["roads"]:
        if r["name"] == "gang_balai":  # the back door of the lobby, from the angkot's stop
            r["points"] = [q for q in r["points"] if q[1] < -205]
        elif r["name"] == "gang_musala":
            r["points"] = [q for q in r["points"] if q[0] < -124]
    for i, points in enumerate(OFFICE_PATHS, 1):
        out["roads"].append({"name": f"gang_kantor_{i}", "width": 8, "kind": "gang", "closed": False, "points": [list(q) for q in points]})
    out["walkers"] = [w for w in out["walkers"] if w.get("road") not in ("gang_balai", "gang_musala")]
    out["keep"] = [k for k in out["keep"] if not (-110 < k["x"] < 160 and 104 < k["z"] < 226)]
    out["keep"].append({"x": 4, "z": -128, "w": 224, "d": 190, "yaw": 0})  # tools/studio/lobby_build.luau


def main():
    D.patch_checker()
    with open(os.path.join(D.DIR, "denah_lahan_besar.json"), encoding="utf-8") as f:
        plan = json.load(f)
    side_lane(plan)
    bad, _, fp = C.check(plan)
    solid = [p for _, _, p in fp]

    drives = []
    for i, p in enumerate(plan["plots"], 1):
        inner, gate = local(p, GATE, D.PLOT_D / 2 - 4), local(p, GATE, D.PLOT_D / 2)
        drives.append([inner, D.nearest(plan, gate, D.DRIVE)[1]])
        for n, kind, q in fp:
            if n != f"P{i}" and C.line_poly(drives[-1], q) < 5:
                bad.append(f"driveway {i} - {n}")

    shelters = []
    for stop in plan["stops"]:
        if not stop["plots"]:
            continue
        best = shelter(plan, stop, solid + shelters, drives)
        if not best:
            bad.append(f"no shelter spot for plots {stop['plots']}")
            continue
        shelters.append(best[4])
        plan["props"].append({"kind": "halte", "x": best[1], "z": best[2], "yaw": best[3]})
        print(f"shelter for {stop['plots']}: {best[0]:.0f} studs from the farthest gate ({best[0] / C.SPEED:.1f} s)")

    # small things that would stand in a driveway or a shelter
    def clear(x, z, r):
        return all(C.line_point(d, (x, z)) >= 5 + r for d in drives) and all(gap((x, z), q) >= r for q in shelters)

    before = sum(len(plan[k]) for k in ("trees", "props", "lamps", "signs"))
    plan["trees"] = [t for t in plan["trees"] if clear(t["x"], t["z"], C.TREE_R[t["kind"]])]
    plan["props"] = [t for t in plan["props"]
                     if t["kind"] == "halte" or clear(t["x"], t["z"], C.PROP_R[t["kind"]])]
    # the drawing's loose pieces of bamboo fence stood along the roads and fenced nothing in; house yards have their own
    plan["props"] = [t for t in plan["props"] if t["kind"] != "pagar_bambu"]
    # the shops on the market's sides stand where these leaned against its wall
    m = plan["hubs"]["pasar"]
    market = C.rect(m["x"], m["z"], 132, 81, m["yaw"])
    for k, r in (("props", C.PROP_R), ("trees", C.TREE_R)):
        plan[k] = [t for t in plan[k] if gap((t["x"], t["z"]), market) >= r[t["kind"]]]
    # and nothing grows or lies about in the yard behind it, which is paved
    yard = market_yard(plan)
    for x0, x1, z0, z1 in yard["slabs"]:
        q = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        plan["areas"].append({"kind": "paving", "name": "belakang_pasar", "points": [list(v) for v in q]})
        for k, r in (("props", C.PROP_R), ("trees", C.TREE_R)):
            plan[k] = [t for t in plan[k] if gap((t["x"], t["z"]), q) >= r[t["kind"]]]
        plan["lamps"] = [t for t in plan["lamps"] if gap((t[0], t[1]), q) > 0.8]
    # a water jar belongs to somebody: only within 40 studs of a standing house or a village building
    homes = [(h["x"], h["z"]) for h in plan["houses"][:HOUSES] + list(plan["hubs"].values())]
    plan["props"] = [t for t in plan["props"] if t["kind"] != "gentong" or min(math.dist((t["x"], t["z"]), h) for h in homes) <= 40]
    plan["lamps"] = [t for t in plan["lamps"] if clear(t[0], t[1], 0.5)]
    plan["signs"] = [t for t in plan["signs"] if clear(t["x"], t["z"], 1)]
    print("small things removed", before - sum(len(plan[k]) for k in ("trees", "props", "lamps", "signs")))

    keep = [{"x": h["x"], "z": h["z"], "w": 42, "d": 44, "yaw": h["yaw"]} for h in plan["houses"][HOUSES:]]
    keep += [{"x": q["x"], "z": q["z"], "w": q["w"], "d": q["d"], "yaw": q["yaw"]} for q in plan["places"]]
    keep.append({"x": 28, "z": 168, "w": 250, "d": 112, "yaw": 0})  # the lobby, tools/studio/lobby_build.luau
    plan["houses"] = plan["houses"][:HOUSES]
    for i, d in enumerate(drives, 1):
        plan["roads"].append({"name": f"masuk_lahan_{i}", "width": 10, "kind": "jalur", "closed": False,
                              "points": [list(d[0]), list(d[1])]})
    for w in plan["walkers"]:
        if w.get("road") == "gang_barat":  # that footpath is the market street now
            w["road"] = "jalan_kebun_barat"
            w["lane"] = 5

    # villagers whose rest hut is gone, or who would stand in a plot, a building or a drive
    bales = [(t["x"], t["z"]) for t in plan["props"] if t["kind"] == "bale"]
    benches = [(t["x"], t["z"]) for t in plan["props"] if t["kind"] in ("bangku", "meja_warung")]

    def lives(m):
        at = (m["x"], m["z"])
        if any(C.inside(at, q) for n, kind, q in fp if kind == "plot") or not clear(*at, 1):
            return False
        return not m.get("sit") or any(math.dist(at, b) < 6 for b in bales + benches)

    gone = [m for m in plan["people"] if not lives(m)]
    plan["people"] = [m for m in plan["people"] if lives(m)]
    print("villagers removed", [(m["model"], m["x"], m["z"]) for m in gone])

    names = ("extent", "roads", "water", "areas", "sawah", "hubs", "houses", "lamps", "trees", "props", "signs", "people",
             "walkers", "drivers", "bridge", "small_bridges", "gapura", "spawn")
    out = {k: plan[k] for k in names}
    out["water"], out["small_bridges"], out["field_props"] = water_things(plan)
    out["plots"] = plan["plots"]
    out["plot"] = {"width": SIZE[0], "depth": SIZE[1], "gate": GATE, "zones": {k: list(v) for k, v in L.ZONES.items()}}
    # where a garden is dug out for real water, in the plot's frame: x0, z0, x1, z1, height over the ground
    bed = L.ZONES["kebun"]
    mx, mz = (bed[0] + bed[2]) / 2, (bed[1] + bed[3]) / 2
    out["plot"]["water"] = []
    for name, u0, v0, u1, v1, level in K.water_areas():
        u, v = K.SECTIONS[name]["at"]
        out["plot"]["water"].append([mx + u + u0, mz + v + v0, mx + u + u1, mz + v + v1, level])
    out["neighbors"] = L.NEIGHBOURS
    out["rice"] = plan["sawah_petak"]
    out["stops"] = plan["stops"]
    out["keep"] = keep
    out["shops"] = shops()
    out["market_roof"] = market_roof()
    out["market_stalls"] = market_stalls()
    out["market_yard"] = yard
    out["packs"] = {k: v["items"] for k, v in Y.PACKS.items()}
    # An open lawn is fine (owner, 2026-12-25): small things sprinkled along the roads were only noise. What stays has a reason:
    # a house's own yard, or a shade tree with its bench. Loose tufts are gone; the lawn is Terrain grass.
    out["yards"] = [y for y in Y.place(plan, SIZE) if "house" in y or y["pack"] == "teduh"]
    walls = [q for _, kind, q in C.footprints(plan) if kind in ("hub", "house")]
    benches = [(t["x"], t["z"]) for t in plan["props"] if t["kind"] == "bangku"]
    crowns = [(t["x"], t["z"]) for t in plan["trees"] if t["kind"] != "pisang"]

    def reason(t):
        """Small things stand by a wall, a small tree by a house or a bench, bananas by a house or a bigger tree."""
        at, kind = (t["x"], t["z"]), t["kind"]
        wall = min(gap(at, q) for q in walls)
        if kind in ("rumpun_semak", "lapak_bunga"):
            return False
        if kind == "kamboja":
            return wall <= 10 or any(math.dist(at, b) <= 10 for b in benches)
        if kind == "pisang":
            return wall <= 20 or any(math.dist(at, c) <= 16 for c in crowns)
        if kind in ("gentong", "crate", "peti", "drum", "drum_biru", "karung", "tumpuk_karung", "gerobak"):
            return wall <= 6
        return True

    out["props"] = [t for t in plan["props"] if reason(t)]
    out["trees"] = [t for t in plan["trees"] if reason(t)]
    out["grass"] = []
    swap_lobby(out)
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write("-- Village plan \"option D\", stage 1: generated by tools/studio/village_plan_d.py from the drawing with big plots\n"
                "-- (docs/v2/visual/mockups/denah_lahan_besar.json). Change the drawing or the script, not this file.\n"
                "-- Studs: x east, z south. A yaw is the direction a front (for a plot, its gate) faces: 0 south, 90 east.\n")
        f.write("return " + lua(out) + "\n")

    loket = C.side_of(plan["hubs"]["pasar"], 49, 9)
    at = C.dijkstra(plan, C.grid(plan, [t for t in fp if t[1] in ("hub", "plot", "house")]), loket)
    print("walk gate to counter, s: " + " ".join(f"{at(local(p, GATE, D.PLOT_D / 2 + 6)) / C.SPEED:.0f}" for p in plan["plots"]))
    print(f"PROBLEMS {len(bad)}")
    for b in bad:
        print("  ", b)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
