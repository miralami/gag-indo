"""Tulis nomor denah di atas 3d_atas.jpg:  python assets/pasar_dalam/denah/beri_nomor.py   (sesudah render_denah.py -- atas)"""
import json, os
from PIL import Image, ImageDraw, ImageFont
H = os.path.dirname(os.path.abspath(__file__)); L = json.load(open(os.path.join(H, "tata_letak.json"), encoding="utf8"))
T = json.load(open(os.path.join(H, "titik.json"))); im = Image.open(os.path.join(H, "3d_atas.jpg")); d = ImageDraw.Draw(im); F = ImageFont.truetype("arialbd.ttf", 26)
W = {"utama": "#4d7a1f", "buka": "#4d7a1f", "hias": "#a08a62", "nanti": "#a8543a", "malam": "#b9770e", "gelap": "#5b4a86"}
jenis = {str(z[0]): z[-1] for z in L["zona"]} | {r[0]: r[-1] for r in L["ruko"]}
for n, (x, y) in T.items():
    d.ellipse((x-22, y-22, x+22, y+22), fill=W[jenis[n]], outline="white", width=3); d.text((x, y), n, font=F, fill="white", anchor="mm")
im.save(os.path.join(H, "3d_atas_bernomor.jpg"), quality=88)
for f in ("titik.json", "3d_atas.jpg"): os.remove(os.path.join(H, f))
