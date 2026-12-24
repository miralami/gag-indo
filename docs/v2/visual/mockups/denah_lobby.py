"""Draws the lobby behind the market to scale: python docs/v2/visual/mockups/denah_lobby.py. Studs, x east, z south."""
import math
import os
import re

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PLAN = open(os.path.join(HERE, "..", "..", "..", "..", "tools", "studio", "village_plan_d.luau"), encoding="utf-8").read()
ring = PLAN[PLAN.index('name = "lingkar"'):PLAN.index('name = "masuk"')]
RING = [(float(a), float(b)) for a, b in re.findall(r"\{ (-?[\d.]+), (-?[\d.]+) \}", ring)]
X0, X1, Z0, Z1, K = -135, 135, 62, 262, 6
img = Image.new("RGB", ((X1 - X0) * K, (Z1 - Z0) * K), "#8fb05a")
d = ImageDraw.Draw(img)


def P(x, z):
    return (x - X0) * K, (z - Z0) * K


def font(s):
    return ImageFont.truetype("arialbd.ttf", s)


def rect(x, z, w, h, color, yaw=0, line="#3a2d20"):
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    pts = [P(x + a * w / 2 * c + b * h / 2 * s, z - a * w / 2 * s + b * h / 2 * c) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    d.polygon(pts, fill=color, outline=line, width=3)


def disc(x, z, rx, rz, color, line=None):
    (a, b), (c, e) = P(x - rx, z - rz), P(x + rx, z + rz)
    d.ellipse((a, b, c, e), fill=color, outline=line, width=3)


def text(x, z, words, size=22, color="#1d1712"):
    d.multiline_text(P(x, z), words, font=font(size), fill=color, anchor="mm", align="center", spacing=2)


def tree(x, z, r):
    disc(x, z, r, r, "#4f8136", "#2f5522")


d.line([P(*p) for p in RING + RING[:2]], fill="#5a5c62", width=17 * K, joint="curve")
d.line([P(0, 232), P(0, 262)], fill="#5a5c62", width=16 * K)
rect(0, 72, 102, 20, "#b8492f")
text(0, 70, "PASAR", 34, "white")
rect(9, 92, 99, 19, "#b9b6ac")
text(0, 92, "halaman belakang pasar", 20)
rect(-63, 128, 24, 29, "#7d6a55")
text(-63, 128, "Tengkulak\nGelap\n(tetap)", 18, "white")

# paved ground: wide in the middle, a broad way to the gate
disc(0, 170, 41, 33, "#cbb48c", "#8d7a58")
d.polygon([P(-13, 195), P(13, 195), P(11, 223), P(-11, 223)], fill="#cbb48c")
d.polygon([P(-9, 100), P(9, 100), P(9, 142), P(-9, 142)], fill="#cbb48c")
disc(-24, 180, 7, 7, "#d9c48f", "#8d7a58")
disc(-24, 180, 2.6, 2.6, "#ff8a2b", "#5a2d12")
text(-24, 189.5, "Api unggun", 17)

rect(0, 126, 54, 26, "#c98f4e")
rect(0, 126, 54, 1, "#7a4a22")
text(0, 121, "WARKOP & ANGKRINGAN", 28)
text(0, 131, "aula terbuka 54 x 26, bisa beli", 20)
for x in (-20, -8, 8, 20):
    rect(x, 145, 8, 3.4, "#8a5a34")
rect(-35, 140, 8, 5, "#3f8a4a", 30)
rect(35, 140, 8, 5, "#d9692b", -30)
text(0, 151, "meja panjang + gerobak", 17)

rect(92, 158, 3, 30, "#f4f4ef")
for x in (54, 62, 70):
    rect(x, 158, 3, 24, "#8a5a34")
rect(80, 158, 11, 24, "#b8452f")
text(80, 158, "tikar", 16, "white")
text(76, 137, "LAYAR TANCAP 30 x 16\nkabar desa: siapa kena razia", 20)

disc(-62, 176, 21, 17, "#4aa3d6", "#6d675c")
for x, z in ((-73, 169), (-62, 186), (-50, 170)):
    rect(x, z, 13, 12, "#d6b25a")
text(-62, 177, "KOLAM\nmancing", 21, "white")
rect(-40, 172, 9, 4, "#b9a255")
text(-66, 154, "saung di atas air", 18)

for i, (x, z, yaw, name) in enumerate(((52, 184, -60, "1"), (47, 196, -48, "2"), (36, 206, -35, "3"))):
    rect(x, z, 11, 8, ("#e0567a", "#f0a830", "#6f5bb5")[i], yaw)
    text(x, z, name, 24, "white")
rect(72, 191, 34, 12, "#c9a06a", 38)
text(72, 191, "4", 26)
text(80, 209, "MINIGAME", 26)

rect(-27, 213, 17, 10, "#2f7a4a", -6)
text(-27, 213, "OJEK\nke lahan", 19, "white")
disc(0, 208, 4, 4, "#ffffff", "#1d1712")
text(0, 199, "MUNCUL DI SINI", 18)
d.polygon([P(0, 201.5), P(-2.2, 204), P(2.2, 204)], fill="#1d1712")
rect(0, 221, 26, 2.5, "#8a5a33")
text(0, 217, "gapura lobby", 16)
for t in ((-38, 160, 8), (38, 168, 8), (-90, 152, 5), (-47, 203, 5), (92, 184, 5), (56, 213, 4), (-86, 138, 6), (45, 121, 5)):
    tree(*t)
text(0, 250, "gerbang desa", 20, "white")
rect(-119, 254, 20, 1, "#1d1712")
text(-119, 250, "20 stud", 17)
for k, words in enumerate(("1  Lempar gelang", "2  Tebak harga cabai", "3  Panco", "4  Balap karung")):
    d.text(P(97, 66 + k * 7), words, font=font(19), fill="#1d1712")
img.save(os.path.join(HERE, "denah_lobby.png"), optimize=True)
