"""Build the village's own ground as full PBR textures for custom terrain slots (tools/studio/grass_paint.luau).

    python assets/terrain/build_terrain.py [name ...]     writes <name>.png, <name>_normal.png, <name>_rough.png and preview.jpg

Every texture starts as a heap of real shapes: crumbs, clods, pebbles, straw or blades, each with its own height and colour, laid
on a tile that wraps round. Relief (normal map, OpenGL), shade in the hollows and roughness all come from that one height.
halaman_rapi: a mown lawn. tanah_halaman: brown yard earth. tanah_jalan: the pale, packed earth of a path.
"""
import os
import sys

import numpy as np
from PIL import Image

N = 1024
HERE = os.path.dirname(os.path.abspath(__file__))


def cloud(rng, scale):
    """Tileable noise from 0 to 1; `scale` is the size of a blotch in pixels."""
    f = np.fft.fft2(rng.normal(size=(N, N)))
    k = np.hypot(*np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N)))
    out = np.real(np.fft.ifft2(f * np.exp(-((k * scale) ** 2) * 3)))
    lo, hi = np.percentile(out, [1, 99])
    return np.clip((out - lo) / (hi - lo), 0, 1)


def blur(a, r):
    k = np.hypot(*np.meshgrid(np.fft.fftfreq(N), np.fft.fftfreq(N)))
    return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (np.pi * k * r) ** 2)))


class Heap:
    def __init__(self, seed, height, colour):
        self.rng = np.random.default_rng(seed)
        self.h, self.c, self.r = height(self.rng), colour(self.rng), np.full((N, N), 0.92)

    def grains(self, count, size, tall, colours, vary, sink=0.35, flat=0.75, rough=0.95):
        """Rounded lumps with an uneven outline, half sunk into what is there already."""
        rng, colours = self.rng, np.array(colours, float)
        for _ in range(count):
            r = rng.uniform(*size) if rng.random() < 0.5 else size[0] + (size[1] - size[0]) * rng.random() ** 3
            m = int(r * 1.5) + 2
            x, y, a = rng.integers(N), rng.integers(N), rng.uniform(0, np.pi)
            gy, gx = np.mgrid[-m : m + 1, -m : m + 1]
            u, v = gx * np.cos(a) + gy * np.sin(a), (gy * np.cos(a) - gx * np.sin(a)) / rng.uniform(flat, 1)
            t = np.arctan2(v, u)
            edge = r * (1 + 0.13 * np.sin(3 * t + rng.uniform(0, 6)) + 0.08 * np.sin(5 * t + rng.uniform(0, 6)))
            d = np.hypot(u, v) / edge
            iy, ix = np.ix_((y + np.arange(-m, m + 1)) % N, (x + np.arange(-m, m + 1)) % N)
            ground = self.h[y, x]
            top = ground + tall * r * (np.sqrt(np.clip(1 - d**2, 0, 1)) - sink)
            on = (d < 1) & (top > self.h[iy, ix])
            tone = colours[rng.integers(len(colours))] * (1 + rng.normal(0, vary))
            self.h[iy, ix] = np.where(on, top, self.h[iy, ix])
            self.c[iy, ix] = np.where(on[..., None], tone, self.c[iy, ix])
            self.r[iy, ix] = np.where(on, rough, self.r[iy, ix])

    def blades(self, count, length, width, tall, colours, vary, bend=0.5, lean=0.0, spread=np.pi):
        """Thin curved strips, narrowing to the tip and rising along their length."""
        rng, colours = self.rng, np.array(colours, float)
        for i in range(count):
            n, w = rng.uniform(*length), rng.uniform(*width)
            x, y, a, b = rng.uniform(0, N), rng.uniform(0, N), lean + rng.uniform(-spread, spread), rng.normal(0, bend)
            s = np.linspace(0, 1, int(n * 1.5))
            ang = a + b * s
            px, py = x + np.cumsum(np.cos(ang)) * n / len(s), y + np.cumsum(np.sin(ang)) * n / len(s)
            tone = colours[rng.integers(len(colours))] * (1 + rng.normal(0, vary))
            rise = self.h[int(y) % N, int(x) % N] * 0.25 + tall * (0.35 + 0.65 * i / count)
            for o in np.arange(-w, w + 0.5, 0.7):
                k = np.abs(o) <= w * (1 - s**2) + 0.2
                qx = np.round(px - np.sin(ang) * o).astype(int)[k] % N
                qy = np.round(py + np.cos(ang) * o).astype(int)[k] % N
                z = (rise * (0.4 + 0.6 * s) - abs(o) * 0.35)[k]
                on = z > self.h[qy, qx]
                qx, qy, z, t = qx[on], qy[on], z[on], s[k][on]
                self.h[qy, qx] = z
                self.c[qy, qx] = tone * (0.72 + 0.42 * t)[:, None]

    def save(self, name, relief, hollow, tint=0.0):
        h = blur(self.h, 0.8)
        deep = np.clip((blur(h, 9) - h) / (np.std(h) * 2 + 1e-6), -0.6, 1) + 0.6 * np.clip((blur(h, 3) - h) / (np.std(h) + 1e-6), -0.4, 1)
        c = self.c * (1 - hollow * deep)[..., None]
        c *= (1 + tint * (cloud(self.rng, 260) - 0.5))[..., None]
        c = np.stack([blur(c[..., i], 0.45) for i in range(3)], -1)
        gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2 * relief, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2 * relief
        n = np.stack([-gx, gy, np.ones_like(h)], -1)
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        rough = np.clip(self.r + 0.05 * deep, 0, 1)
        put = lambda a, end: Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(HERE, name + end + ".png"), optimize=True)
        put(c, "")
        put((n * 0.5 + 0.5) * 255, "_normal")
        put(rough * 255, "_rough")
        sun = np.array([-0.5, 0.45, 0.74])
        return np.clip(c * (0.35 + 0.9 * np.clip(n @ sun, 0, 1))[..., None], 0, 255).astype(np.uint8)


def flat(colour, spread):
    return lambda rng: np.array(colour, float) * (1 + spread * (cloud(rng, 40) - 0.5))[..., None] * (1 + rng.normal(0, 0.035, (N, N)))[..., None]


def tanah_halaman():
    p = Heap(38, lambda r: 9 * cloud(r, 150) + 3 * cloud(r, 24) + 0.7 * r.random((N, N)), flat((139, 101, 67), 0.22))
    brown = [(146, 106, 70), (128, 91, 60), (160, 119, 80), (112, 79, 53)]
    p.grains(26000, (1.6, 4.5), 0.8, brown, 0.08)
    p.grains(1700, (5, 13), 0.55, brown, 0.07, sink=0.45)
    p.grains(150, (4, 9), 0.5, [(158, 138, 114), (140, 120, 98), (168, 146, 118)], 0.06, sink=0.4, rough=0.75)
    p.blades(330, (14, 38), (0.7, 1.3), 15, [(196, 168, 104), (176, 146, 88)], 0.08, bend=0.7)
    return p.save("tanah_halaman", 0.75, 0.3, 0.12)


def tanah_jalan():
    p = Heap(39, lambda r: 7 * cloud(r, 210) + 1.2 * cloud(r, 18) + 0.8 * r.random((N, N)), flat((201, 173, 130), 0.13))
    pale = [(208, 181, 138), (192, 163, 120), (218, 193, 151), (180, 150, 109)]
    p.grains(15000, (1.3, 3.2), 0.5, pale, 0.05, sink=0.5)
    p.grains(420, (5, 12), 0.3, pale, 0.05, sink=0.6)
    p.grains(620, (3, 8), 0.5, [(190, 172, 142), (170, 150, 122), (208, 188, 154), (160, 136, 104)], 0.05, sink=0.5, rough=0.72)
    return p.save("tanah_jalan", 0.7, 0.2, 0.1)


def halaman_rapi():
    p = Heap(37, lambda r: 2 * cloud(r, 60), flat((62, 84, 34), 0.2))
    green = [(108, 146, 60), (92, 130, 50), (126, 162, 70), (80, 116, 46), (140, 168, 78)]
    p.blades(30000, (12, 30), (1.0, 1.9), 16, green, 0.07, bend=0.5)
    return p.save("halaman_rapi", 0.35, 0.28, 0.14)


if __name__ == "__main__":
    want = sys.argv[1:] or ["tanah_halaman", "tanah_jalan", "halaman_rapi"]
    shots = [globals()[name]() for name in want]
    Image.fromarray(np.concatenate(shots, 1)).resize((600 * len(shots), 600), Image.LANCZOS).save(os.path.join(HERE, "preview.jpg"), quality=88)
