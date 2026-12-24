"""Paints the seamless pictures of the garden and yard models: flat warm tones, dark joints, light top edges.

python assets/kebun/paint.py   (needs Pillow and numpy) -> textures/<look>.png and textures/_sheet.jpg
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "textures")
N = 512


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def noise(seed, cells, octaves=3, stretch=(1, 1)):
    """Seamless value noise, 0 to 1."""
    r, out, amp, total = np.random.default_rng(seed), np.zeros((N, N)), 1.0, 0.0
    for o in range(octaves):
        nx, ny = max(1, int(cells * stretch[0] * 2 ** o)), max(1, int(cells * stretch[1] * 2 ** o))
        g = r.random((ny, nx))
        x, y = np.arange(N) * nx / N, np.arange(N) * ny / N
        i, j = x.astype(int), y.astype(int)
        fx, fy = x - i, y - j
        fx, fy = (fx * fx * (3 - 2 * fx))[None, :], (fy * fy * (3 - 2 * fy))[:, None]
        a, b = g[j % ny][:, i % nx], g[j % ny][:, (i + 1) % nx]
        c, d = g[(j + 1) % ny][:, i % nx], g[(j + 1) % ny][:, (i + 1) % nx]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        total += amp
        amp *= .5
    out /= total
    return (out - out.min()) / (out.max() - out.min())


def steps(t, colours, soft=.03):
    """Painted tones: noise cut into flat patches with a narrow blend."""
    img = np.tile(rgb(colours[0]), (N, N, 1))
    for i, c in enumerate(colours[1:], 1):
        k = np.clip((t - i / len(colours)) / soft, 0, 1)[..., None]
        img = img * (1 - k) + rgb(c) * k
    return img


def strokes(img, seed, count, colours, length, width, angle, spread, curve=0):
    """Brush strokes that wrap round the edges."""
    im, r = Image.fromarray(np.uint8(np.clip(img, 0, 255))), random.Random(seed)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        x, y, a = r.uniform(0, N), r.uniform(0, N), math.radians(angle + r.uniform(-spread, spread))
        n, w = r.uniform(*length), r.uniform(*width)
        c = tuple(int(v) for v in rgb(r.choice(colours)))
        b = a + r.uniform(-curve, curve)
        p = [(0, 0), (math.cos(a) * n / 2, math.sin(a) * n / 2), (math.cos(a) * n / 2 + math.cos(b) * n / 2, math.sin(a) * n / 2 + math.sin(b) * n / 2)]
        side = (-math.sin(a) * w / 2, math.cos(a) * w / 2)
        poly = [(p[0][0] + side[0], p[0][1] + side[1]), (p[1][0] + side[0], p[1][1] + side[1]), p[2], (p[1][0] - side[0], p[1][1] - side[1]), (p[0][0] - side[0], p[0][1] - side[1])]
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -60 - n < x + ox < N + 60 + n and -60 - n < y + oy < N + 60 + n:
                    d.polygon([(q[0] + x + ox, q[1] + y + oy) for q in poly], fill=c)
    return np.asarray(im, float)


def courses(rows, cols, stagger, gap, seed, wobble=2.0):
    """A wall of blocks: id of the block, distance to its edge in pixels, and place in it (0 to 1)."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    x = x + (noise(seed + 50, 6) - .5) * wobble * 2
    y = y + (noise(seed + 51, 6) - .5) * wobble * 2
    h, w = N / rows, N / cols
    j = np.floor(y / h)
    xs = x + (j % 2) * stagger * w
    i = np.floor(xs / w)
    u, v = xs / w - i, y / h - j
    edge = np.minimum(np.minimum(u, 1 - u) * w, np.minimum(v, 1 - v) * h) - gap
    return ((j % rows) * cols + i % cols).astype(int), edge, u, v


def pick(ids, seed, colours):
    r = random.Random(seed)
    table = np.array([rgb(r.choice(colours)) * r.uniform(.93, 1.06) for _ in range(ids.max() + 1)])
    return table[ids]


def shade(img, amount):
    return img * amount[..., None]


def grain(img, seed, strength=.16, across=26):
    g = noise(seed, 3, 3, (1, across))
    line = np.clip((noise(seed + 1, 2, 2, (1, 22)) - .60) * 14, 0, 1) * np.clip((noise(seed + 2, 5) - .35) * 5, 0, 1)
    return shade(img, 1 - strength / 2 + g * strength) * (1 - .26 * line[..., None])


def bata():
    ids, edge, u, v = courses(6, 3, .5, 4.5, 1)
    img = pick(ids, 1, ["c4694a", "b85c40", "cf7a56", "ac5239", "c06a50"])
    img = shade(img, .93 + noise(3, 14) * .16)
    img = np.where(((edge < 5) & (v < .5))[..., None], img * 1.13, img)
    img = np.where(((edge < 5) & (v > .5))[..., None], img * .8, img)
    return np.where((edge < 0)[..., None], shade(np.tile(rgb("a99a86"), (N, N, 1)), .86 + noise(4, 20) * .2), img)


def genteng():
    """Four tiles across, four rows; each tile bulges and drops a dark lip on the row below."""
    ids, _, u, v = courses(4, 4, 0, 0, 7, .8)
    img = pick(ids, 9, ["c4573a", "b54c33", "d06a47", "a9452f", "c86044"])
    bulge = np.where(u < .68, .86 + .30 * np.sin(np.clip(u / .68, 0, 1) * math.pi), .62 + .22 * np.abs(u - .84) / .16)
    img = shade(img, bulge * (.95 + noise(8, 16) * .12))
    curve = v + .07 * np.sin(np.clip(u / .68, 0, 1) * math.pi) * (u < .68)
    img = np.where((curve > .93)[..., None], img * .48, img)
    img = np.where(((curve > .84) & (curve <= .93))[..., None], img * 1.17, img)
    return shade(img, .78 + .22 * np.clip(v * 4, 0, 1))


def papan():
    y = np.mgrid[0:N, 0:N][0]
    ids = np.repeat((np.arange(N) * 5 // N)[:, None], N, 1)
    img = grain(pick(ids, 3, ["a8794c", "9a6b41", "b58657", "8f6440", "a4744a"]), 12)
    v = (y * 5 / N) % 1
    img = np.where((v < .09)[..., None], img * 1.16, img)
    img = np.where((v > .93)[..., None], rgb("3f2817"), img)
    x = np.mgrid[0:N, 0:N][1]
    for k in range(5):  # butt joints and nails
        at = (97 * k + 60) % N
        img = np.where((((x - at) % N < 4) & (ids == k))[..., None], rgb("4a301c"), img)
        for off in (-14, 18):
            cx, cy = (at + off) % N, (k + .5) * N / 5
            img = np.where(((x - cx) ** 2 + (y - cy) ** 2 < 14)[..., None], rgb("3a2a20"), img)
    return img


def kayu():
    img = grain(np.tile(rgb("8d6240"), (N, N, 1)), 21, .3, 16)
    y, x = np.mgrid[0:N, 0:N]
    for cx, cy in ((120, 150), (370, 380)):  # knots
        r = np.hypot((x - cx) / 1.9, y - cy)
        img = np.where((r < 20)[..., None], img * (.72 + .16 * np.sin(r * 1.1))[..., None], img)
    return img


def batu():
    img = steps(noise(31, 5), ["8f8d84", "9d9b90", "aaa89c", "b5b3a6"], .06)
    img = shade(img, .94 + noise(32, 30) * .1)
    moss = np.clip((noise(33, 4) - .66) * 9, 0, .75)[..., None]
    crack = np.abs(noise(34, 5, 2) - .5) < .006
    return np.where(crack[..., None], img * .66, img) * (1 - moss) + rgb("77864f") * moss


def beton():
    img = steps(noise(41, 3), ["aaa698", "b3afa1", "bcb8aa"], .12)
    stain = np.clip((noise(42, 3, 3, (2, .6)) - .62) * 4, 0, .5)[..., None]
    crack = (np.abs(noise(43, 3, 3) - .5) < .004) & (noise(44, 3) > .5)
    return np.where(crack[..., None], img * .66, img * (1 - stain) + rgb("8a8064") * stain)


def seng():
    x = np.mgrid[0:N, 0:N][1]
    base = steps(noise(51, 3, 3), ["9fa3a0", "a9aba6", "b4694a", "a65439", "bd7450"], .05)
    wave = np.sin(x * math.tau * 8 / N)
    img = shade(base, .86 + wave * .19)
    return shade(img, .93 + noise(52, 22, 2, (.3, 1.5)) * .13)


def besi():
    img = steps(noise(61, 3), ["6f7375", "7a7e80", "868a8c"], .15)
    rust = np.clip((noise(62, 6) - .70) * 10, 0, .85)[..., None]
    return img * (1 - rust) + rgb("8a5238") * rust


def hijau():
    img = steps(noise(63, 3), ["3f7a52", "46855a", "4e9064"], .15)
    chip = np.clip((noise(64, 7) - .74) * 14, 0, .9)[..., None]
    return img * (1 - chip) + rgb("8a5a3c") * chip


def tanah():
    img = steps(noise(71, 7), ["5a3a25", "684530", "754f37"], .08)
    img = strokes(img, 72, 260, ["4e311f", "7f583d", "61402b", "8a6245"], (14, 34), (9, 20), 0, 40, .8)
    return img


def galur():
    """One ridge from valley to valley, top to bottom of the picture."""
    v = np.mgrid[0:N, 0:N][0] / N + (noise(78, 6) - .5) * .14
    back = np.clip(np.sin(np.clip(v, 0, 1) * math.pi), 0, 1)
    img = strokes(shade(tanah(), .52 + .62 * back ** .8), 79, 70, ["946b4b", "8a6245"], (12, 30), (7, 13), 0, 25, .7)
    return shade(img, .62 + .42 * np.clip(back * 1.6, 0, 1))


def bumi():
    y = np.mgrid[0:N, 0:N][0]
    img = steps(noise(75, 4, 3, (1, 3)), ["865c3b", "926644", "9f724d", "ab7d56"], .05)
    img = strokes(img, 76, 70, ["765033", "b88c64", "7d5638"], (16, 46), (10, 24), 0, 25, .9)
    return shade(img, .97 + .03 * np.sin(y * math.tau * 3 / N))


def rumput():
    img = steps(noise(81, 4), ["668f35", "719b3b", "7ca642"], .08)
    return strokes(img, 82, 900, ["5c8530", "84af49", "93bb55", "6a9436", "a0c55f"], (12, 30), (4, 8), -90, 32, .7)


def liar():
    img = steps(noise(85, 4), ["5b7a34", "6b8a3b", "7d8c48", "8d8652"], .08)
    return strokes(img, 86, 800, ["4f7030", "7a9a44", "9aa758", "5f8236", "a5955c"], (14, 38), (4, 9), -90, 55, .9)


def daun():
    """Blades: dark at the root (bottom), light at the tip."""
    t = 1 - np.mgrid[0:N, 0:N][0] / N
    img = rgb("416b26") * (1 - t[..., None]) + rgb("a3c95c") * t[..., None]
    return shade(img, .94 + noise(88, 3, 2, (9, 1)) * .12)


def air():
    img = steps(noise(91, 3, 3, (1, 2)), ["4d8fa6", "589bb1", "66a8bc"], .1)
    return strokes(img, 92, 46, ["8cc4d2", "a9d8e0", "d9f0f2"], (40, 130), (3, 7), 0, 9, .35)


def basah():
    img = steps(noise(95, 3), ["6d8a8a", "789696", "84a2a1"], .12)
    return strokes(img, 96, 26, ["9fbab8", "bcd2cf"], (30, 90), (3, 6), 0, 8, .3)


def jerami():
    img = steps(noise(101, 5), ["c79a45", "d4a950"], .1)
    return strokes(img, 102, 800, ["b58838", "e6c26c", "f0d384", "c99c46", "a87a30"], (30, 80), (3, 6), 20, 90, .4)


def karung():
    y, x = np.mgrid[0:N, 0:N]
    img = steps(noise(105, 3), ["cdb384", "d6bd8f", "dfc89b"], .15)
    weave = np.sin(x * math.tau * 32 / N) * np.sin(y * math.tau * 32 / N)
    return shade(img, .97 + weave * .06)


def kompos():
    img = steps(noise(111, 8), ["3d2a1c", "4b3423", "593f2b"], .08)
    return strokes(img, 112, 170, ["2f2015", "6b4c33", "7d8a3c", "b97a34", "8a6a48"], (10, 26), (6, 13), 0, 90, 1)


def bambu():
    x = np.mgrid[0:N, 0:N][1]
    img = grain(np.tile(rgb("b08a52"), (N, N, 1)), 121, .2, 10)
    node = (x * 3 / N) % 1
    img = np.where((node < .035)[..., None], rgb("6b4a28"), img)
    return np.where(((node > .035) & (node < .08))[..., None], img * 1.15, img)


def polos(h, seed):
    return lambda: steps(noise(seed, 4), [h, "".join("%02x" % min(255, int(v * 1.06)) for v in rgb(h)), "".join("%02x" % min(255, int(v * 1.12)) for v in rgb(h))], .15)


PAINT = {"bata": bata, "genteng": genteng, "papan": papan, "kayu": kayu, "batu": batu, "beton": beton, "seng": seng, "besi": besi,
         "hijau": hijau, "tanah": tanah, "galur": galur, "bumi": bumi, "rumput": rumput, "liar": liar, "daun": daun, "air": air, "basah": basah,
         "jerami": jerami, "karung": karung, "kompos": kompos, "bambu": bambu, "arang": polos("2c2a29", 131),
         "tembikar": polos("a9583a", 132), "jerigen": polos("d6c69c", 133), "bulu": polos("e2dccf", 134), "bara": polos("ff8a2a", 135)}

# The game's light makes every colour stronger (seen in Studio): { saturation, brightness } to end up at the tones above.
CALM = {"rumput": (.62, .80), "liar": (.66, .84), "daun": (.68, .84), "genteng": (.72, .88), "jerami": (.72, .88), "kayu": (.70, .90),
        "papan": (.70, .90), "bambu": (.72, .90), "bata": (.76, .90), "tanah": (.72, .86), "galur": (.72, .86), "bumi": (.68, .86), "seng": (.76, .92)}


def calm(img, name):
    s, b = CALM.get(name, (.85, .94))
    grey = (img * [.3, .59, .11]).sum(2, keepdims=True)
    return (grey + (img - grey) * s) * b


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sheet = Image.new("RGB", (7 * 200, 4 * 200))
    for i, (name, f) in enumerate(PAINT.items()):
        im = Image.fromarray(np.uint8(np.clip(calm(f(), name), 0, 255))).filter(ImageFilter.SMOOTH)
        im = im.resize((256, 256), Image.LANCZOS)
        im.save(os.path.join(OUT, name + ".png"), optimize=True)
        sheet.paste(im.resize((196, 196)), (i % 7 * 200, i // 7 * 200))
    sheet.save(os.path.join(OUT, "_sheet.jpg"), quality=88)
