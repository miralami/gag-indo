"""Two ways to swap the lobby with the houses across the ring road from the Pasar (owner, 2026-12-26). To scale, from the real plan.

    python docs/v2/visual/mockups/denah_tukar_lobby.py      writes denah_tukar_lobby.jpg next to this file and prints what collides
"""

import json
import math
import subprocess
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
LUA = """
local fs, luau, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/serde")
local plan = luau.load(luau.compile(fs.readFile("tools/studio/village_plan_d.luau")))()
fs.writeFile("%s", serde.encode("json", { roads = plan.roads, houses = plan.houses, plots = plan.plots, water = plan.water, hubs = plan.hubs, fields = plan.fields or {} }))
"""
X0, X1, Z0, Z1, S = -400, 420, -150, 320, 2.0
PANEL = (int((X1 - X0) * S), int((Z1 - Z0) * S))
HOUSE = {"A": "#3f7ba6", "B": "#a8452f", "C": "#e9dcbd", "D": "#8e5a37", "E": "#3b4f6b"}
# What the lobby is made of: name, middle, size (tools/studio/lobby_build.luau)
LOBBY = [
    ("Beringin", -6, 151, 44, 44, "#3f7a35", "o"),
    ("Soto", 29, 143, 18, 14, "#d9a25a", "r"),
    ("Warkop", 52, 147, 22, 14, "#d9a25a", "r"),
    ("Meja", 40, 164, 46, 10, "#8e5a37", "r"),
    ("Layar tancap", 106, 121, 40, 6, "#ffffff", "r"),
    ("Penonton", 106, 142, 60, 30, "#c9523a", "r"),
    ("Kolam", 112, 190, 62, 42, "#4aa3d8", "o"),
    ("Api unggun", 67, 192, 20, 20, "#f0862e", "o"),
    ("Panjat pinang", -46, 203, 22, 22, "#c98a00", "o"),
    ("Kerbau", -5, 210, 24, 16, "#7a6a4a", "r"),
    ("Gapura", 24, 214, 22, 4, "#7a2f1f", "r"),
    ("Ojek", 70, 213, 18, 12, "#2f7a4a", "r"),
]
FIELD = (235, 157, 62, 40)  # the football field
# Where each part goes, further apart than now; the gate faces the garden lane, where the angkot passes.
OPTIONS = {
    "A": {
        "title": "A. Timur, seberang terminal: lapangan bola jadi bagian lobby",
        "out": [14, 15, 16, 17],
        "spots": {
            "Gapura": (262, 84), "Ojek": (298, 90), "Beringin": (213, 111), "Soto": (300, 122), "Warkop": (326, 122), "Meja": (312, 143),
            "Penonton": (322, 206), "Layar tancap": (322, 232), "Kolam": (226, 212), "Api unggun": (272, 197), "Panjat pinang": (340, 170), "Kerbau": (292, 170),
        },
    },
    "B": {
        "title": "B. Barat, kampung empang: empang jadi kolam lobby",
        "out": [3, 7, 8, 9],
        "spots": {
            "Gapura": (-236, 104), "Ojek": (-268, 110), "Beringin": (-180, 138), "Soto": (-300, 124), "Warkop": (-326, 124), "Meja": (-312, 145),
            "Penonton": (-312, 192), "Layar tancap": (-312, 218), "Kolam": None, "Api unggun": (-266, 172), "Panjat pinang": (-158, 184), "Kerbau": (-226, 150),
        },
    },
}
SPOTS = [(-20, 190), (40, 200), (20, 140), (95, 140), (130, 180)]  # where houses go on the old lobby ground


def font(size, bold=True):
    return ImageFont.truetype("C:/Windows/Fonts/segoeui%s.ttf" % ("b" if bold else ""), size)


def plan():
    out = Path(tempfile.mkdtemp()) / "plan.json"
    script = out.with_suffix(".luau")
    script.write_text(LUA % out.as_posix(), encoding="utf-8")
    subprocess.run(["lune", "run", str(script)], cwd=ROOT, check=True)
    return json.loads(out.read_text(encoding="utf-8"))


def at(x, z):
    return (x - X0) * S, (z - Z0) * S


def box(d, x, z, w, h, fill, label=None, shape="r", size=17, line="#2b2118"):
    a, b = at(x - w / 2, z - h / 2), at(x + w / 2, z + h / 2)
    (d.ellipse if shape == "o" else d.rectangle)((*a, *b), fill=fill, outline=line, width=2)
    if label:
        d.text(at(x, z), label, font=font(size), fill="#fff", anchor="mm", stroke_width=3, stroke_fill="#2b2118")


def road_gap(roads, x, z):
    best = 1e9
    for road in roads:
        pts = road["points"] + ([road["points"][0]] if road.get("closed") else [])
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            dx, dz = bx - ax, bz - az
            t = max(0, min(1, ((x - ax) * dx + (z - az) * dz) / max(1e-6, dx * dx + dz * dz)))
            best = min(best, math.hypot(x - ax - dx * t, z - az - dz * t))
    return best


def panel(p, key):
    img = Image.new("RGB", PANEL, "#8fb567")
    d = ImageDraw.Draw(img)
    option = OPTIONS.get(key)
    for plot in p["plots"]:
        yaw = math.radians(plot.get("yaw", 0))
        c, s = math.cos(yaw), math.sin(yaw)
        # the yard: 132 wide, 180 deep, its gate towards yaw
        corners = [(-66, -90), (66, -90), (66, 90), (-66, 90)]
        d.polygon([at(plot["x"] + a * c + b * s, plot["z"] - a * s + b * c) for a, b in corners], fill="#b9c98f", outline="#5b4a38")
        d.text(at(plot["x"], plot["z"]), "Lahan", font=font(20), fill="#5b4a38", anchor="mm")
    for road in p["roads"]:
        pts = [at(*q) for q in road["points"]] + ([at(*road["points"][0])] if road.get("closed") else [])
        asphalt = road["kind"] == "aspal"
        d.line(pts, fill="#6d6d74" if asphalt else "#c69a66", width=int((20 if asphalt else 14) * S), joint="curve")
    d.polygon([at(*q) for q in p["water"]["pond"]["points"]], fill="#4aa3d8", outline="#2b2118")
    d.text(at(-221, 203), "Kolam" if key == "B" else "Empang", font=font(17), fill="#fff", anchor="mm", stroke_width=3, stroke_fill="#2b2118")
    box(d, 0, 40, 110, 84, "#b8452f", "PASAR", size=30)
    box(d, 108, 14, 34, 30, "#e2862e", "Warung")
    box(d, 102, -60, 34, 30, "#3b6fa8", "Polsek")
    box(d, -63, 128, 48, 36, "#4a3a55", "Tengkulak")
    out = option["out"] if option else []
    for i, h in enumerate(p["houses"], 1):
        if i not in out:
            box(d, h["x"], h["z"], 30, 26, HOUSE[h["model"]], "Rumah", size=13)
    box(d, *FIELD, "#a9cf5a", "Lapangan bola", size=15)
    if option:
        for n, i in enumerate(out):
            x, z = SPOTS[n]
            box(d, x, z, 30, 26, HOUSE[p["houses"][i - 1]["model"]], "Rumah", size=13, line="#ffd23f")
    clash, taken = [], [("Lapangan bola", *FIELD)]
    for name, x, z, w, h, fill, shape in LOBBY:
        if option:
            if not option["spots"][name]:
                continue
            x, z = option["spots"][name]
            taken.append((name, x, z, w, h))
        gap = road_gap(p["roads"], x, z) - max(w, h) / 2
        if option and gap < 8 and name != "Gapura":
            clash.append(f"{name}: {gap:.0f} studs from the middle of a road")
        for plot in p["plots"]:
            yaw = math.radians(plot.get("yaw", 0))
            dx, dz = x - plot["x"], z - plot["z"]
            u, v = dx * math.cos(yaw) - dz * math.sin(yaw), dx * math.sin(yaw) + dz * math.cos(yaw)
            if option and abs(u) < 66 + w / 2 and abs(v) < 90 + h / 2:
                clash.append(f"{name}: inside a plot")
        box(d, x, z, w, h, fill, name, shape, size=15)
    for i, a in enumerate(taken):
        for b in taken[i + 1 :]:
            if abs(a[1] - b[1]) < (a[3] + b[3]) / 2 and abs(a[2] - b[2]) < (a[4] + b[4]) / 2:
                clash.append(f"{a[0]} on {b[0]}")
    title = option["title"] if option else "SEKARANG: lobby di belakang pasar"
    d.rectangle((0, 0, PANEL[0], 46), fill="#fffaf0")
    d.text((16, 23), title, font=font(26), fill="#2b2118", anchor="lm")
    a = at(-385, 300)
    d.line((*a, a[0] + 100 * S, a[1]), fill="#2b2118", width=5)
    d.text((a[0], a[1] - 8), "100 stud", font=font(18), fill="#2b2118", anchor="lb")
    return img, clash


def main():
    p = plan()
    sheet = Image.new("RGB", (PANEL[0], PANEL[1] * 3 + 20), "#2b2118")
    for n, key in enumerate(("", "A", "B")):
        img, clash = panel(p, key)
        sheet.paste(img, (0, n * (PANEL[1] + 10)))
        print(key or "now", clash or "clear")
    sheet.thumbnail((1500, 3000))
    sheet.save(HERE / "denah_tukar_lobby.jpg", quality=80, optimize=True)


if __name__ == "__main__":
    main()
