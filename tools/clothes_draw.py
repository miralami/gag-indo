"""Classic clothing templates (585 x 559) for what players can wear and for Hansip Bejo's uniform. Original drawings.

    python tools/clothes_draw.py       # writes docs/v2/visual/art/clothes/*.png and a contact sheet
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parent.parent / "docs" / "v2" / "visual" / "art" / "clothes"
W, H = 585, 559
# Where the template puts each face: x, y, width, height.
TORSO = {"front": (231, 74, 128, 128), "back": (427, 74, 128, 128), "right": (165, 74, 64, 128),
         "left": (361, 74, 64, 128), "top": (231, 8, 128, 64), "bottom": (231, 204, 128, 64)}
# Sleeves on a shirt, legs on trousers. The four sides stand next to each other.
LIMBS = ({"sides": (19, 355), "front": 217, "top": (217, 289), "bottom": (217, 485)},
         {"sides": (308, 355), "front": 308, "top": (308, 289), "bottom": (308, 485)})


def font(size):
    for name in ("arialbd.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def new():
    image = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return image, ImageDraw.Draw(image)


def rect(d, box, color, dx=0, dy=0, w=None, h=None):
    x, y, bw, bh = box
    x, y, bw, bh = x + dx, y + dy, bw - dx if w is None else w, bh - dy if h is None else h
    d.rectangle((x, y, x + bw - 1, y + bh - 1), fill=color)


def body(d, color, faces=("front", "back", "right", "left", "top", "bottom")):
    for face in faces:
        rect(d, TORSO[face], color)


def limbs(d, color, start=0, end=128, cap=True, foot=False):
    for limb in LIMBS:
        x, y = limb["sides"]
        d.rectangle((x, y + start, x + 263, y + end - 1), fill=color)
        for key, wanted in (("top", cap), ("bottom", foot)):
            if wanted:
                tx, ty = limb[key]
                d.rectangle((tx, ty, tx + 63, ty + 63), fill=color)


def shade(image, amount=26):
    """Soft folds: darker towards the edges of every torso face and down the limbs."""
    px = image.load()
    boxes = [TORSO[f] for f in ("front", "back", "right", "left")]
    for limb in LIMBS:
        x, y = limb["sides"]
        boxes += [(x + 66 * i, y, 64, 128) for i in range(4)]
    for x0, y0, w, h in boxes:
        for x in range(x0, min(W, x0 + w)):
            edge = abs((x - x0) / w - 0.5) * 2
            for y in range(y0, y0 + h):
                r, g, b, a = px[x, y]
                if a:
                    k = 1 - amount / 255 * (edge ** 2 + 0.5 * (y - y0) / h)
                    px[x, y] = (int(r * k), int(g * k), int(b * k), a)
    return image


def text(d, x, y, words, size, color):
    f = font(size)
    box = d.textbbox((0, 0), words, font=f)
    d.text((x - (box[2] - box[0]) / 2, y), words, font=f, fill=color)


def kaos():
    image, d = new()
    cream, red = "#f5f0e2", "#c9382c"
    body(d, cream)
    limbs(d, cream, 0, 58)
    for limb in LIMBS:
        x, y = limb["sides"]
        d.rectangle((x, y + 50, x + 263, y + 57), fill=red)
    d.pieslice((267, 52, 323, 96), 0, 180, fill=red)
    d.pieslice((273, 54, 317, 90), 0, 180, fill=(0, 0, 0, 0))
    d.ellipse((263, 98, 327, 162), fill=red)
    d.ellipse((283, 106, 307, 130), fill="#e9b98d")
    d.pieslice((273, 130, 317, 176), 180, 360, fill="#2b2118")
    d.polygon(((279, 112), (295, 98), (311, 112)), fill="#2b2118")
    text(d, 295, 166, "PILIH SAYA", 17, red)
    text(d, 491, 104, "JANJI", 26, red)
    text(d, 491, 132, "DULU", 26, red)
    return shade(image)


def batik():
    image, d = new()
    base, gold, dark = "#5b3480", "#e2b43c", "#3a1f56"
    body(d, base)
    limbs(d, base, 0, 74)

    def kawung(x0, y0, w, h):
        tile = Image.new("RGBA", (w, h), base)
        t = ImageDraw.Draw(tile)
        for i in range(-1, w // 32 + 2):
            for j in range(-1, h // 32 + 2):
                cx, cy = i * 32 + (w % 32) / 2, j * 32 + 16
                for a in range(4):
                    ang = math.pi / 4 + a * math.pi / 2
                    ox, oy = cx + math.cos(ang) * 9, cy + math.sin(ang) * 9
                    t.ellipse((ox - 7, oy - 7, ox + 7, oy + 7), fill=gold)
                    t.ellipse((ox - 4, oy - 4, ox + 4, oy + 4), fill=dark)
                t.ellipse((cx - 2, cy - 2, cx + 2, cy + 2), fill=gold)
        image.paste(tile, (x0, y0))

    for face in ("front", "back", "right", "left", "top"):
        kawung(*TORSO[face])
    for limb in LIMBS:
        x, y = limb["sides"]
        kawung(x, y, 264, 74)
        d.rectangle((x, y + 68, x + 263, y + 73), fill=dark)
        kawung(*limb["top"], 64, 64)
    d.rectangle((290, 74, 300, 201), fill=dark)
    for y in range(92, 200, 24):
        d.ellipse((292, y, 298, y + 6), fill=gold)
    d.polygon(((267, 74), (295, 74), (295, 100)), fill=dark)
    d.polygon(((323, 74), (295, 74), (295, 100)), fill=dark)
    d.polygon(((279, 74), (311, 74), (295, 92)), fill=(0, 0, 0, 0))
    return shade(image)


def jas():
    image, d = new()
    navy, lapel, white, red = "#27304a", "#3a4666", "#f4f1ea", "#b9322a"
    body(d, navy)
    limbs(d, navy, 0, 116)
    for limb in LIMBS:
        x, y = limb["sides"]
        d.rectangle((x, y + 110, x + 263, y + 116), fill=white)
    d.polygon(((267, 74), (323, 74), (295, 150)), fill=white)
    d.polygon(((290, 78), (300, 78), (303, 128), (295, 142), (287, 128)), fill=red)
    d.polygon(((288, 74), (302, 74), (299, 84), (291, 84)), fill="#8f221c")
    d.polygon(((255, 74), (269, 74), (295, 152), (285, 152), (249, 104), (261, 100)), fill=lapel)
    d.polygon(((335, 74), (321, 74), (295, 152), (305, 152), (341, 104), (329, 100)), fill=lapel)
    d.line((295, 152, 295, 201), fill="#161c2e", width=2)
    for y in (160, 180):
        d.ellipse((299, y, 306, y + 7), fill="#e2b43c")
    d.rectangle((322, 116, 344, 120), fill=lapel)
    d.polygon(((326, 116), (331, 106), (335, 116)), fill=red)
    d.line((491, 140, 491, 201), fill="#161c2e", width=2)
    return shade(image)


def plaid(image, x0, y0, w, h):
    tile = Image.new("RGB", (w, h), "#1f6b4a")
    t = ImageDraw.Draw(tile, "RGBA")
    for x in range(0, w, 32):
        t.rectangle((x, 0, x + 11, h), fill=(12, 58, 42, 150))
        t.line((x + 21, 0, x + 21, h), fill="#efe3b8", width=2)
    for y in range(0, h, 32):
        t.rectangle((0, y, w, y + 11), fill=(12, 58, 42, 150))
        t.line((0, y + 21, w, y + 21), fill="#efe3b8", width=2)
    image.paste(tile, (x0, y0))


def sarung():
    image, d = new()
    for face in TORSO:
        plaid(image, *TORSO[face])
    for limb in LIMBS:
        x, y = limb["sides"]
        plaid(image, x, y, 264, 104)
        plaid(image, *limb["top"], 64, 64)
    return shade(image, 34)


def hansip_baju():
    image, d = new()
    green, dark, gold = "#5d6b3a", "#47532b", "#e2b43c"
    body(d, green)
    limbs(d, green, 0, 112)
    for limb, outside in zip(LIMBS, (132, 66)):
        x, y = limb["sides"]
        d.rectangle((x, y + 104, x + 263, y + 111), fill=dark)
        d.rectangle((x + outside, y + 16, x + outside + 62, y + 28), fill="#c9382c")  # the armband
        d.rectangle((x + outside, y + 28, x + outside + 62, y + 40), fill="#f4f1ea")
    d.polygon(((267, 74), (295, 74), (289, 98)), fill=dark)
    d.polygon(((323, 74), (295, 74), (301, 98)), fill=dark)
    d.polygon(((285, 74), (305, 74), (295, 90)), fill="#f4f1ea")
    d.line((295, 92, 295, 190), fill=dark, width=3)
    for y in (106, 128, 150, 172):
        d.ellipse((292, y, 298, y + 6), fill=gold)
    for x in (243, 311):
        d.rectangle((x, 118, x + 36, 150), fill=dark)
        d.rectangle((x + 2, 126, x + 34, 148), fill=green)
        d.ellipse((x + 15, 121, x + 21, 127), fill=gold)
    d.rectangle((241, 104, 281, 115), fill="#2b2118")
    text(d, 261, 104, "BEJO", 10, "#fff6dc")
    d.rectangle((309, 104, 349, 115), fill="#2b2118")
    text(d, 329, 104, "HANSIP", 9, "#ffd23f")
    text(d, 491, 108, "HANSIP", 26, "#ffd23f")
    for face in ("front", "back", "right", "left"):
        x, y, w, h = TORSO[face]
        d.rectangle((x, y + 114, x + w - 1, y + h - 1), fill="#2b2118")
    d.rectangle((283, 188, 307, 201), fill=gold)
    d.rectangle((288, 191, 302, 198), fill="#8a5a10")
    return shade(image)


def hansip_celana():
    image, d = new()
    dark, boot = "#434d2b", "#241c16"
    body(d, dark)
    limbs(d, dark, 0, 92, foot=False)
    for limb in LIMBS:
        x, y = limb["sides"]
        d.rectangle((x, y + 88, x + 263, y + 127), fill=boot)
        d.rectangle((x, y + 122, x + 263, y + 127), fill="#0f0b08")
        tx, ty = limb["bottom"]
        d.rectangle((tx, ty, tx + 63, ty + 63), fill="#0f0b08")
        fx = limb["front"]
        for i in range(4):
            d.line((fx + 24, y + 92 + i * 7, fx + 40, y + 95 + i * 7), fill="#d9cfae", width=2)
    return shade(image)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    made = {f.__name__: f() for f in (kaos, batik, jas, sarung, hansip_baju, hansip_celana)}
    sheet = Image.new("RGB", (3 * 400, 2 * 390), "#6f7f8f")
    for index, (name, image) in enumerate(made.items()):
        image.save(OUT / f"{name}.png", optimize=True)
        small = image.resize((390, 373))
        sheet.paste(small, (index % 3 * 400 + 5, index // 3 * 390 + 8), small)
    sheet.save(OUT / "contact_clothes.jpg", quality=80)


if __name__ == "__main__":
    main()
