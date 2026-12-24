"""Gambar denah.png dari tata_letak.json:  python assets/pasar_dalam/denah/gambar_denah.py"""
import json, os
from PIL import Image, ImageDraw, ImageFont
H = os.path.dirname(os.path.abspath(__file__)); L = json.load(open(os.path.join(H, "tata_letak.json"), encoding="utf8"))
S, W, HT, OX = 11, 2210, 1240, 790  # OX: piksel titik 0
im = Image.new("RGB", (W, HT), "#f7f3e8"); d = ImageDraw.Draw(im)
F = lambda s, b=0: ImageFont.truetype("arialbd.ttf" if b else "arial.ttf", s)
P = lambda x, y: (OX+x*S, 610-y*S)
def R(x0, y0, x1, y1, **k):
    a, b = P(x0, y1), P(x1, y0); d.rounded_rectangle((*a, *b), k.pop("r", 6), **k)
def T(x, y, s, size=20, b=0, c="#3a2d1e", a="mm"): d.text(P(x, y), s, font=F(size, b), fill=c, anchor=a)
W_ = {"utama": ("#cfe6b0", "#4d7a1f"), "hias": ("#e9ddc3", "#a08a62"), "nanti": ("#f3d9cf", "#a8543a"), "malam": ("#f8d79a", "#b9770e"), "gelap": ("#d3cbe0", "#5b4a86")}
d.text((40, 28), "Denah isi dalam Pasar Desa", font=F(36, 1), fill="#3a2d1e"); d.text((40, 74), "Dilihat dari atas, 1 kotak lantai = 16 stud. Gerbang di bawah. Ruko samping A-F menghadap ke luar, dalamnya 17 stud: ruang 9, teras 7.", font=F(20), fill="#6d5c45")
R(-48, 37, 48, 41, fill="#c9b08a", outline="#7a6444", width=3); R(-48, -39.3, 48, 37, fill="#e4e0d5", r=0)
for i in range(1, 6): d.line((*P(-48+16*i, 37), *P(-48+16*i, -39.3)), fill="#d3cec0")
for j in range(5): d.line((*P(-48, 30-16*j), *P(48, 30-16*j)), fill="#d3cec0")
R(-53, -52, -8, -39.3, fill="#d9a48c", outline="#7a6444", width=2); R(8, -52, 53, -39.3, fill="#d9a48c", outline="#7a6444", width=2)
T(-30, -45.6, "Toko depan: yang kecil, mis. Servis HP", 18); T(30, -45.6, "Toko depan: yang kecil, mis. jajanan", 18); T(0, -47, "GERBANG", 20, 1)
RK = {"buka": ("#cfe6b0", "#4d7a1f"), "nanti": ("#f3d9cf", "#a8543a")}
for hf, sisi, y0, pj, nama, _, k in L["ruko"]:
    x = -65 if sisi == "kiri" else 48
    R(x, y0, x+17, y0+pj, fill=RK[k][0], outline=RK[k][1], width=3)
    c = P(x+8.5, y0+pj-7); d.ellipse((c[0]-17, c[1]-17, c[0]+17, c[1]+17), fill=RK[k][1]); d.text(c, hf, font=F(20, 1), fill="white", anchor="mm")
    for i, t in enumerate(nama.split("|")): T(x+8.5, y0+pj-11.5-2.2*i, t, 20, 1)
R(-18, 13.3, 22, 35, fill="#b5673f", outline="#6b3518", width=3); T(2, 25, "Pendopo", 24, 1, "#fff5e6"); T(2, 21.5, "tengkulak dan meja jual", 18, 0, "#fff5e6")
for n, _, _, (a, b, c, e), k in L["zona"]: R(a, b, c, e, fill=W_[k][0], outline=W_[k][1], width=3)
SZ = {"gerobak_bakso": (3.5, 2), "meja_warung": (3, 2.2), "tumpuk_karung": (1.5, 1.8), "bangku": (3.5, .9), "drum_biru": (1.2, 1.2), "obor": (.8, .8)}
for n, x, y, yaw, _ in L["barang"]:
    if n in SZ:
        w, h = SZ[n]; w, h = (h, w) if abs(yaw) == 90 else (w, h); R(x-w, y-h, x+w, y+h, fill="#fffaf0", outline="#7a6444", width=2, r=4)
for y, t in ((-28.5, "Sayur"), (-17, "Bumbu"), (-5.5, "Ikan")): T(-11.4, y-2.6, t, 18)
for y, t in ((-28.5, "Kelontong"), (-17, "Bibit"), (-5.5, "Bibit")): T(13.4, y-2.6, t, 18)
# satu atap di atas seluruh pasar: garis putus = tepi atap, kotak = tiang
RB = json.load(open(os.path.join(H, "..", "..", "ruko_samping", "boxes.json"), encoding="utf8")); rx, ry = RB["roof_blender_xy"]
AT = "#2f6ea8"; hx, hy = RB["roof_half"]; x0, x1, y0, y1 = rx-hx, rx+hx, ry-hy, ry+hy
def putus(a, b):
    n = round((abs(b[0]-a[0]) + abs(b[1]-a[1])) / 1.6)
    for i in range(0, n, 2): d.line((*P(a[0]+(b[0]-a[0])*i/n, a[1]+(b[1]-a[1])*i/n), *P(a[0]+(b[0]-a[0])*(i+1)/n, a[1]+(b[1]-a[1])*(i+1)/n)), fill=AT, width=4)
for a, b in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))): putus(a, b)
for q in RB["colliders"]["atap_los"]: cx, cy = rx+q["centre"][0], ry-q["centre"][2]; R(cx-.7, cy-.7, cx+.7, cy+.7, fill=AT, r=1)
# alur jual
g = "#c0392b"; d.line((*P(1, -44), *P(1, 1.5)), fill=g, width=6); q = P(1, 2.6); d.polygon([q, (q[0]-13, q[1]+22), (q[0]+13, q[1]+22)], fill=g)
a, b = P(-6.6, -36), P(8.6, -36); T(1.8, -25, "15 stud", 18, 1, g, "lm")
for n, _, _, (x0, y0, x1, y1), k in L["zona"]:
    c = P((x0+x1)/2, (y0+y1)/2)
    if n in (6, 8): c = P(x0+3, y1-3)
    if n == 9: c = P(-46, 6)
    if n == 8: c = P(-38, -13)
    if n == 3: c = P(-11.4, -11.3)
    if n == 5: c = P(13.4, -26)
    if n == 4: c = P(13.4, -11.3)
    d.ellipse((c[0]-17, c[1]-17, c[0]+17, c[1]+17), fill=W_[k][1]); d.text(c, str(n), font=F(20, 1), fill="white", anchor="mm")
LX, y = 1530, 122
d.text((LX, y), "Ruko samping", font=F(26, 1), fill="#3a2d1e"); y += 40
for hf, sisi, _, _, nama, isi, k in L["ruko"]:
    d.ellipse((LX, y, LX+34, y+34), fill=RK[k][1]); d.text((LX+17, y+17), hf, font=F(18, 1), fill="white", anchor="mm")
    d.text((LX+48, y-4), nama.replace("|", " "), font=F(21, 1), fill="#3a2d1e"); d.text((LX+48, y+20), isi, font=F(17), fill="#6d5c45"); y += 50
y += 12; d.text((LX, y), "Di dalam pasar", font=F(26, 1), fill="#3a2d1e"); y += 38
for n, t, u, _, k in L["zona"]:
    d.ellipse((LX, y, LX+28, y+28), fill=W_[k][1]); d.text((LX+14, y+14), str(n), font=F(16, 1), fill="white", anchor="mm")
    d.text((LX+48, y+2), t, font=F(19, 1), fill="#3a2d1e"); d.text((LX+48+d.textlength(t+"  ", font=F(19, 1)), y+4), u, font=F(17), fill="#6d5c45"); y += 34
y += 12
for (a, b), t in ((W_["utama"], "Berfungsi, dibuat pertama"), (RK["nanti"], "Tutup dulu, menunggu fiturnya"), (W_["malam"], "Pasar malam, menyusul"), (W_["gelap"], "Sisi curang, menyusul"), (W_["hias"], "Hiasan, tanpa tombol")):
    d.rounded_rectangle((LX, y, LX+34, y+22), 5, fill=a, outline=b, width=3); d.text((LX+48, y), t, font=F(18), fill="#3a2d1e"); y += 28
for i in range(3): d.line((LX+i*13, y+11, LX+8+i*13, y+11), fill=AT, width=4)
d.text((LX+48, y), "Tepi atap pasar, kotak = tiang", font=F(18), fill="#3a2d1e")
im.save(os.path.join(H, "denah.png"), optimize=True)
