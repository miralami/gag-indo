"""Paint the vehicle atlases from the baked passes (position, normal, paint number, occlusion).

    python assets/kendaraan/paint.py angkot passes.npz out.png [colour]

build_kendaraan.py runs this with the system Python, which has Pillow. All places below are in studs:
x = the vehicle's left, y = back, z = up.
"""

import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONTS = "C:/Windows/Fonts/"
PPS = 90  # sticker sheet pixels per stud


def rgb(h):
    return np.array([int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    t = np.asarray(t)[..., None]
    return a * (1 - t) + b * t


def noise(q, scale, seed):
    """Smooth value noise at 3D positions, 0 to 1."""
    r = np.random.default_rng(seed).random((32, 32, 32), np.float32)
    q = q * scale + 100
    f = np.floor(q)
    t = q - f
    t = t * t * (3 - 2 * t)
    a = f.astype(int) % 32
    b = (a + 1) % 32
    out = 0
    for cx, wx in ((a, 1 - t), (b, t)):
        for cy, wy in ((a, 1 - t), (b, t)):
            for cz, wz in ((a, 1 - t), (b, t)):
                out = out + r[cx[..., 0], cy[..., 1], cz[..., 2]] * wx[..., 0] * wy[..., 1] * wz[..., 2]
    return out


class Sheet:
    """A transparent drawing in studs, projected straight on to the model."""

    def __init__(self, u0, u1, v0, v1):
        self.u0, self.v1 = u0, v1
        self.im = Image.new("RGBA", (int((u1 - u0) * PPS), int((v1 - v0) * PPS)))
        self.d = ImageDraw.Draw(self.im)

    def at(self, u, v):
        return ((u - self.u0) * PPS, (self.v1 - v) * PPS)

    def poly(self, pts, colour):
        self.d.polygon([self.at(*p) for p in pts], fill="#" + colour)

    def line(self, pts, w, colour, closed=False):
        pts = [self.at(*p) for p in (list(pts) + [pts[0]] if closed else pts)]
        self.d.line(pts, fill=colour if isinstance(colour, tuple) else "#" + colour, width=max(1, int(w * PPS)), joint="curve")

    def text(self, u, v, s, height, colour, font="ariblk.ttf", angle=0, edge=None, slant=0.0, width=None):
        f = ImageFont.truetype(FONTS + font, int(height * PPS * 1.35))
        box = f.getbbox(s, stroke_width=6 if edge else 0)
        t = Image.new("RGBA", (box[2] - box[0] + 60, box[3] - box[1] + 20))
        ImageDraw.Draw(t).text((30 - box[0], 10 - box[1]), s, font=f, fill="#" + colour, stroke_width=6 if edge else 0, stroke_fill="#" + edge if edge else None)
        if slant:
            t = t.transform(t.size, Image.AFFINE, (1, slant, -slant * t.size[1] / 2, 0, 1, 0), Image.BICUBIC)
        if width:
            t = t.resize((int(width * PPS), t.size[1]), Image.LANCZOS)
        t = t.rotate(angle, expand=True, resample=Image.BICUBIC)
        x, y = self.at(u, v)
        self.im.alpha_composite(t, (max(0, int(x - t.size[0] / 2)), max(0, int(y - t.size[1] / 2))))

    def over(self, img, u, v, mask):
        a = np.asarray(self.im, np.float32) / 255
        x = np.rint((u - self.u0) * PPS).astype(int)
        y = np.rint((self.v1 - v) * PPS).astype(int)
        ok = mask & (x >= 0) & (y >= 0) & (x < a.shape[1]) & (y < a.shape[0])
        s = a[y[ok], x[ok]]
        img[ok] = img[ok] * (1 - s[:, 3:]) + s[:, :3] * s[:, 3:]


def base(i, names, table):
    img = np.zeros(i.shape + (3,), np.float32)
    for k, name in enumerate(names):
        img[i == k] = rgb(table[name])
    return img


def light(img, p, ao, strength):
    """Soft painted light: occlusion with a warm-dark tint, and a little cloudiness."""
    cloud = 0.94 + 0.12 * noise(p, 0.9, 5)
    a = np.clip(ao, 0, 1) ** 1.1
    a = 1 - strength * (1 - a)
    tint = np.stack([a, a**0.96, a**0.88], -1)
    return img * tint * cloud[..., None]


def glass(img, m, v, across, lo, hi):
    g = mix(rgb("16242f") + 0 * img, rgb("7fa9c0"), smooth(lo, hi, v) * 0.75)
    streak = np.abs((across * 0.32 + v * 0.2) % 1 - 0.5)
    g = mix(g, rgb("d9ecf5"), (streak < 0.09) * 0.3 + (np.abs(streak - 0.16) < 0.018) * 0.25)
    img[m] = g[m]


def angkot(p, n, i, ao, names):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    nx, ny = n[..., 0], n[..., 1]
    has = {name: i == k for k, name in enumerate(names)}
    img = base(i, names, {
        "cat": "1b7ad6", "karet": "1a1b1f", "kaca": "24343f", "kaca_depan": "24343f", "gelap": "24252a", "krom": "c3cad0",
        "gril": "1d1e22", "lampu": "f4efda", "sein": "f39a1c", "lampu_rem": "c3231f", "dalam": "8b8d86", "jok": "a83a2a",
        "ban": "232327", "velg": "d6dade", "pelat": "f2c21a", "bumper": "1967b8",
    })
    # inside: a cream lining over the window sills, body blue under them, a dark rubber floor
    inside = has["dalam"]
    img[inside] = rgb("ddd3bd")
    img[inside & (z < 4.95)] = rgb("4d86bd")
    img[inside & (z < 1.95)] = rgb("37383d") * (0.85 + 0.3 * (np.abs((x * 2.4) % 1 - 0.5) < 0.3))[inside & (z < 1.95)][:, None]
    # paint: a paler shoulder that catches the sky, darker sills
    cat = has["cat"]
    img = np.where(cat[..., None], img * (0.9 + 0.2 * smooth(1.2, 8.5, z))[..., None], img)

    seam, shine = "0d3f78", (150, 205, 250, 255)
    for sgn in (1, -1):  # left (+x) reads y to the right, right side the other way round
        s = Sheet(-9, 9, 0, 10)

        def q(*pts):
            return [(a * sgn, b) for a, b in pts]

        s.line(q((-8.4, 4.62), (8.4, 4.62)), 0.05, seam)  # waist crease
        s.line(q((-8.4, 4.55), (8.4, 4.55)), 0.04, shine)
        s.line(q((-8.4, 2.3), (8.4, 2.3)), 0.045, seam)
        s.line(q((-3.05, 1.5), (-3.05, 8.12), (-6.05, 8.05), (-7.1, 5.6), (-7.1, 3.6), (-6.9, 2.9)), 0.055, seam)  # front door
        if sgn < 0:
            s.line(q((-2.9, 1.5), (-2.9, 8.15), (1.1, 8.15), (1.1, 1.5)), 0.055, seam, True)
        s.line(q((7.95, 1.5), (7.95, 8.0)), 0.045, seam)
        s.line(q((6.75, 3.3), (7.5, 3.3), (7.5, 4.0), (6.75, 4.0)), 0.04, seam, True)  # fuel lid
        # lettering low on the side, as on the real ones
        s.text(1.98 if sgn > 0 else 0.95, 3.74, "ANGKOT", 0.36, "ffffff", "impact.ttf")
        s.text(1.98 if sgn > 0 else 0.95, 3.22, "DESA", 0.36, "ffd23a", "impact.ttf")
        s.text(-4.95 * sgn, 3.98, "JD-01", 0.36, "ffffff", "impact.ttf")
        s.over(img, y * sgn, z, cat & (nx * sgn > 0.6))

    front = Sheet(-4.2, 4.2, 0, 10)
    front.line([(-3.4, 4.62), (3.4, 4.62)], 0.05, seam)
    front.line([(-3.4, 3.8), (3.4, 3.8)], 0.045, seam)
    front.line([(-3.4, 2.3), (3.4, 2.3)], 0.045, seam)
    front.text(0, 4.21, "DOA IBU", 0.46, "ffffff", "BRUSHSCI.TTF")
    for u, c in ((-2.75, "f2c21a"), (2.75, "ffffff")):  # round badges
        a, b = front.at(u - 0.3, 4.51), front.at(u + 0.3, 3.91)
        front.d.ellipse([a, b], fill="#" + c, outline="#0d3f78", width=5)
        a, b = front.at(u - 0.16, 4.37), front.at(u + 0.16, 4.05)
        front.d.ellipse([a, b], fill="#2e7d46" if u < 0 else "#c3231f")
    front.over(img, x, z, cat & (ny < -0.6))
    band = Sheet(-4.2, 4.2, 0, 10)
    band.poly([(-3.4, 7.32), (3.4, 7.32), (3.4, 8.4), (-3.4, 8.4)], "1560b0")
    band.poly([(-3.4, 7.24), (3.4, 7.24), (3.4, 7.32), (-3.4, 7.32)], "f2c21a")
    band.text(0, 7.86, "ANGKOT DESA GRATIS*", 0.4, "ffffff", "impact.ttf", width=5.0)
    band.text(0, 7.45, "*syarat dan ketentuan berlaku", 0.13, "ffe27a", "ariblk.ttf")
    band.over(img, x, z, has["kaca_depan"])
    plate = Sheet(-1.2, 1.2, 0, 4)
    for v in (1.7, 2.75):
        plate.line([(-0.88, v - 0.25), (0.88, v - 0.25), (0.88, v + 0.25), (-0.88, v + 0.25)], 0.035, "1a1a1a", True)
        plate.text(0, v + 0.05, "N 1945 JD", 0.27, "161616", "impact.ttf", width=1.7)
        plate.text(0, v - 0.17, "08.27", 0.08, "161616", "ariblk.ttf")
    plate.over(img, x, z, has["pelat"] & (ny < -0.6) & (z < 2.2))
    plate.over(img, -x, z, has["pelat"] & (ny > 0.6))
    back = Sheet(-4.2, 4.2, 0, 10)
    back.line([(-2.85, 2.3), (-2.85, 8.2), (2.85, 8.2), (2.85, 2.3)], 0.055, seam, True)
    back.text(0, 3.75, "UTAMAKAN SELAMAT", 0.3, "ffffff", "impact.ttf")
    back.text(0, 3.33, "UTANG BELUM LUNAS", 0.24, "ffd23a", "impact.ttf")
    back.over(img, -x, z, cat & (ny > 0.6))

    # lamps: ribbed glass; a red, amber and white tail lamp
    m = has["lampu"]
    img[m] *= (0.88 + 0.16 * (np.abs((x * 6) % 1 - 0.5) * 2))[m][:, None]
    m = has["lampu_rem"]
    img[m & (z > 3.75)] = rgb("f39a1c")
    img[m & (z < 2.95)] = rgb("efe9dc")
    # wheel: the mesh is centred on its axle
    r = np.hypot(y, z)
    m = has["velg"]
    holes = (np.abs(r - 0.72) < 0.09) & (np.abs((np.arctan2(z, y) / np.pi * 4) % 1 - 0.5) < 0.27)
    img[m & holes] = rgb("2a2b30")
    m = has["ban"] & (np.abs(r - 1.13) < 0.035)
    img[m] = rgb("4a4a50")
    m = has["jok"]
    img[m] *= (0.82 + 0.25 * (np.abs((y * 1.6) % 1 - 0.5) < 0.43))[m][:, None]

    img = light(img, p, ao, 0.62)
    # road dust along the sills, and rust freckles near the arches: used, not wrecked
    body = has["cat"] | has["bumper"] | has["gelap"]
    dust = (1 - smooth(1.1, 2.6, z)) * (0.35 + 0.65 * noise(p, 1.3, 2)) * 0.42
    img = np.where((body & (z > 0.8))[..., None], mix(img, rgb("8f7758"), dust), img)
    rust = smooth(0.7, 0.76, noise(p, 3.2, 8)) * (1 - smooth(1.6, 3.0, z)) * 0.7
    img = np.where(cat[..., None], mix(img, rgb("7a4326"), rust), img)
    return img


# body colour: paint, seam, shine. The first one is what each vehicle is delivered in
PAINTS = {
    "biru": ("1b7ad6", "0d3f78", "96cdfa"), "hijau": ("2f8f4a", "14512a", "a5e3b0"), "kuning": ("f0b21e", "8f6208", "ffe9a0"),
    "putih": ("ece9df", "8f8d86", "ffffff"), "ungu": ("8a45b8", "4a1f68", "d9b0f2"), "merah": ("d3141c", "7d0a10", "ff9a90"),
}
COLOUR = "merah"


def pikap(p, n, i, ao, names):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    nx, ny, nz = n[..., 0], n[..., 1], n[..., 2]
    has = {name: i == k for k, name in enumerate(names)}
    paint, seam, shine = PAINTS[COLOUR]
    ink, gold = ("26262c", "c3231f") if COLOUR in ("putih", "kuning") else ("ffffff", "ffd23a")
    img = base(i, names, {
        "cat": paint, "karet": "1a1b1f", "gelap": "24252a", "krom": "c3cad0", "gril": "1d1e22", "lampu": "f4efda", "sein": "f39a1c",
        "lampu_rem": "c3231f", "dalam": "6f716c", "jok": "3a3b42", "ban": "232327", "velg": "d6dade", "pelat": "1c1d21", "bumper": "2b2c31", "bak": "5d6166",
    })
    cat = has["cat"]
    img = np.where(cat[..., None], img * (0.9 + 0.2 * smooth(1.2, 8.5, z))[..., None], img)
    for sgn in (1, -1):
        s = Sheet(-9, 9, 0, 10)

        def q(*pts):
            return [(a * sgn, b) for a, b in pts]

        s.line(q((-8.4, 4.62), (-1.95, 4.62)), 0.05, seam)
        s.line(q((-8.4, 4.55), (-1.95, 4.55)), 0.04, shine)
        s.line(q((-8.4, 2.3), (-1.95, 2.3)), 0.045, seam)
        s.line(q((-2.65, 1.5), (-2.65, 8.15), (-6.05, 8.15), (-7.35, 5.0), (-7.35, 3.6), (-7.0, 2.9)), 0.055, seam)
        s.poly(q((-1.55, 3.45), (8.3, 3.45), (8.3, 3.62), (-1.55, 3.62)), gold)  # a line along the bed
        s.text(3.4 * sgn, 4.22, "HASIL KEBUN SENDIRI", 0.5, ink, "impact.ttf")
        s.over(img, y * sgn, z, cat & (nx * sgn > 0.6))
    front = Sheet(-4.2, 4.2, 0, 10)
    for v in (4.62, 3.8, 2.3):
        front.line([(-3.4, v), (3.4, v)], 0.05, seam)
    front.text(0, 4.2, "RESTU IBU", 0.46, ink, "BRUSHSCI.TTF")
    front.over(img, x, z, cat & (ny < -0.6) & (y < -7))
    back = Sheet(-4.2, 4.2, 0, 10)
    back.text(0, 4.36, "JANGAN DIKLAKSON", 0.5, ink, "impact.ttf", width=5.4)
    back.text(0, 3.68, "LAGI MIKIR CICILAN", 0.42, gold, "impact.ttf", width=4.7)
    back.over(img, -x, z, cat & (ny > 0.6) & (y > 8))
    for v in (1.7, 2.25):
        im = Sheet(-1.2, 1.2, 0, 4)
        im.line([(-0.88, v - 0.25), (0.88, v - 0.25), (0.88, v + 0.25), (-0.88, v + 0.25)], 0.035, "f1efe8", True)
        im.text(0, v + 0.05, "N 1 JD", 0.27, "f1efe8", "impact.ttf", width=1.3)
        im.text(0, v - 0.17, "CICILAN 3/48", 0.08, "f1efe8", "ariblk.ttf")
        im.over(img, x if v < 2 else -x, z, has["pelat"] & ((ny < -0.6) if v < 2 else (ny > 0.6)))
    m = has["lampu"]
    img[m] *= (0.88 + 0.16 * (np.abs((x * 6) % 1 - 0.5) * 2))[m][:, None]
    m = has["lampu_rem"]
    img[m & (np.abs(x) > 3.25)] = rgb("f39a1c")
    m = has["bak"] & (nz > 0.6)  # a ribbed, scratched floor
    img[m] *= (0.82 + 0.3 * (np.abs((x * 1.2) % 1 - 0.5) < 0.32) + 0.25 * (noise(p, 2.4, 4) - 0.5))[m][:, None]
    r = np.hypot(y, z)
    m = has["velg"]
    holes = (np.abs(r - 0.72) < 0.09) & (np.abs((np.arctan2(z, y) / np.pi * 4) % 1 - 0.5) < 0.27)
    img[m & holes] = rgb("2a2b30")
    img[has["ban"] & (np.abs(r - 1.13) < 0.035)] = rgb("4a4a50")
    img = light(img, p, ao, 0.6)
    body = cat | has["bumper"] | has["gelap"]
    dust = (1 - smooth(1.1, 3.2, z)) * (0.35 + 0.65 * noise(p, 1.3, 2)) * 0.45
    img = np.where((body & (z > 0.8))[..., None], mix(img, rgb("8f7758"), dust), img)
    rust = smooth(0.7, 0.76, noise(p, 3.2, 8)) * (1 - smooth(1.6, 3.3, z)) * 0.6
    return np.where(cat[..., None], mix(img, rgb("7a4326"), rust), img)


def motor(p, n, i, ao, names):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    nx, ny = n[..., 0], n[..., 1]
    has = {name: i == k for k, name in enumerate(names)}
    img = base(i, names, {
        "hitam": "26262c", "merah": PAINTS[COLOUR][0], "panel": "26262c", "plastik": "303036", "abu": "2b2b30", "jok": "232226",
        "mesin": "6d7076", "besi": "8b9097", "krom": "c6ccd2", "knalpot": "3a3b40", "peredam": "b9bec4", "lampu": "eef3f2",
        "lampu_rem": "c9201d", "sein": "f39a1c", "karet": "1d1d20", "ban": "232327", "velg": "36373d", "cakram": "b4bac0",
        "kaca": "a9c8d8", "pelat": "f1efe8",
    })
    MOTOR_STICKERS(img, x, y, z, nx, ny, has)
    m = has["knalpot"] & (y > 1.75) & (z > 0.95)  # heat shield on the silencer
    img[m & (x < -0.4)] = rgb("a9aeb4")
    m = has["peredam"]
    img[m & (np.abs((z * 5) % 1 - 0.5) < 0.2)] = rgb("c3231f")
    m = has["jok"]
    img[m & (np.abs(y - 1.05) < 0.03)] *= 1.9
    m = has["mesin"]
    img[m] *= (0.85 + 0.25 * (np.abs((z * 7) % 1 - 0.5) < 0.3))[m][:, None]
    img = light(img, p, ao, 0.55)
    low = has["hitam"] | has["plastik"] | has["abu"] | has["mesin"] | has["knalpot"] | has["merah"]
    dust = (1 - smooth(0.5, 1.7, z)) * (0.3 + 0.7 * noise(p, 2.0, 2)) * 0.3
    return np.where(low[..., None], mix(img, rgb("8f7758"), dust), img)


def MOTOR_STICKERS(img, x, y, z, nx, ny, has):
    for sgn in (1, -1):
        s = Sheet(-4, 4, 0, 5)

        def q(*pts):
            return [(a * sgn, b) for a, b in pts]

        # the side panel climbs from (-0.95, 1.55) to (3.4, 3.25): red along the bottom, white flash above it
        s.poly(q((-1.1, 1.3), (-1.1, 1.78), (0.2, 2.2), (1.5, 2.62), (2.55, 2.98), (1.7, 2.45), (0.9, 1.95), (0.2, 1.3)), PAINTS[COLOUR][0])
        s.poly(q((-1.1, 1.8), (0.2, 2.24), (1.5, 2.68), (2.75, 3.08), (3.3, 3.3), (1.4, 2.82), (0.1, 2.38), (-1.1, 1.94)), "f2f2ef")
        s.text(0.75 * sgn, 2.13, "SUPRI-X", 0.21, "26262c" if COLOUR in ("putih", "kuning") else "f2f2ef", "impact.ttf", angle=20 * sgn, slant=0.2)
        s.over(img, y * sgn, z, has["panel"] & (nx * sgn > 0.05))
        t = Sheet(-4, 4, 0, 5)
        ink = "26262c" if COLOUR in ("putih", "kuning") else "f2f2ef"
        t.poly(q((-1.75, 2.62), (-1.62, 2.62), (-1.02, 1.62), (-1.12, 1.45)), ink)
        t.text(-1.32 * sgn, 1.5, "125", 0.2, ink, "impact.ttf", slant=0.2)
        t.over(img, y * sgn, z, has["merah"] & (nx * sgn > 0.3))
    plate = Sheet(-1.2, 1.2, 0, 5)
    for v, h in ((3.5, 0.15), (2.2, 0.22)):
        plate.text(0, v, "N 2045 JD", h, "161616", "impact.ttf", width=0.78)
    plate.over(img, x, z, has["pelat"] & (ny < -0.4))
    plate.over(img, -x, z, has["pelat"] & (ny > 0.4))


def main():
    global COLOUR
    name, source, target = sys.argv[1:4]
    COLOUR = sys.argv[4] if len(sys.argv) > 4 else COLOUR
    d = np.load(source)
    img = {"angkot": angkot, "motor": motor, "pikap": pikap}[name](d["p"], d["n"], d["i"], d["ao"], [str(s) for s in d["names"]])
    img = np.clip(img[::-1], 0, 1)
    Image.fromarray((img * 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save(target)


if __name__ == "__main__":
    main()
