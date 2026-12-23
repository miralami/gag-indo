"""Joins the single preview renders into labelled contact sheets (needs Pillow): python assets/crops/contact_sheet.py"""

import os

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "preview")
IDS = "padi singkong jagung bawang cabai tembakau kopi tebu kakao cengkeh durian sawit".split()


def sheet(names, path, columns):
    shots = [n for n in names if os.path.exists(os.path.join(OUT, f"_{n}.jpg"))]
    if not shots:
        return
    w, h = Image.open(os.path.join(OUT, f"_{shots[0]}.jpg")).size
    rows = (len(shots) + columns - 1) // columns
    canvas = Image.new("RGB", (w * columns, h * rows), "white")
    draw = ImageDraw.Draw(canvas)
    for i, name in enumerate(shots):
        x, y = i % columns * w, i // columns * h
        canvas.paste(Image.open(os.path.join(OUT, f"_{name}.jpg")), (x, y))
        draw.text((x + 8, y + 6), name, fill="black", font_size=22)
        os.remove(os.path.join(OUT, f"_{name}.jpg"))
    canvas.save(os.path.join(OUT, path), quality=88)


sheet(IDS[:6], "ripe_1.jpg", 3)
sheet(IDS[6:], "ripe_2.jpg", 3)
sheet([i + "_tumbuh" for i in IDS] + ["bibit", "bibit_rumput", "bibit_pohon", "bibit_sawit"], "growing.jpg", 5)
