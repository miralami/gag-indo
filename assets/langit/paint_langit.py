"""Hangs the air, the mist and the sky over the land of build_langit.py and cuts the six faces of a Roblox sky.

    python assets/langit/paint_langit.py <folder with warna.npy and tempat.npy> [face size, 1024]

Writes lingkaran.jpg (the whole circle, to judge), and SkyboxFt/Bk/Lf/Rt/Up/Dn.png in the same folder.
"""

import sys

import cv2
import numpy as np

OUT = sys.argv[1]
FACE = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
LOW, HIGH = -4.0, 26.0
rng = np.random.default_rng(21)


def rgb(h):
    return (np.array([int(h[i : i + 2], 16) for i in (0, 2, 4)], np.float32) / 255) ** 2.2


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cloud(h, w, cells, octaves, seed, stretch=1.0, gain=0.55):
    """Soft noise from 0 to 1 that closes around the circle. `cells` across the full width, `stretch` wider than high."""
    out, amp, total = np.zeros((h, w), np.float32), 1.0, 0.0
    r = np.random.default_rng(seed)
    for o in range(octaves):
        cx = int(cells * 2**o)
        cy = max(2, int(round(cx * h / w * stretch)))
        g = r.random((cy + 5, cx), np.float32)
        g = np.concatenate([g[:, -4:], g, g[:, :4]], 1)
        xs = (np.arange(w, dtype=np.float32) + 0.5) / w * cx + 3.5
        ys = (np.arange(h, dtype=np.float32) + 0.5) / h * cy + 2
        mx, my = np.meshgrid(xs, ys)
        out += amp * cv2.remap(g, mx, my, cv2.INTER_CUBIC)
        total += amp
        amp *= gain
    out = (out / total - 0.5) / (0.16 + 0.05 * (1 - gain)) * 0.25 + 0.5
    return np.clip(out, 0, 1)


def over(img, colour, alpha):
    return img * (1 - alpha[..., None]) + colour * alpha[..., None]


land, spot = np.load(OUT + "/warna.npy"), np.load(OUT + "/tempat.npy")
H, W = land.shape[:2]
az = (np.arange(W) + 0.5) / W * 360 - 180
el = HIGH - (np.arange(H) + 0.5) / H * (HIGH - LOW)
A, E = np.meshgrid(az.astype(np.float32), el.astype(np.float32))
solid = np.clip(land[..., 3], 0, 1)
colour = land[..., :3] / np.maximum(solid, 1e-3)[..., None]
km = np.hypot(spot[..., 0], spot[..., 1])
km = np.where(spot[..., 3] > 0.5, km, 200)


def sky(a, e):
    """The bare sky: deep above, pale and a little warm where the air is thick."""
    up = np.clip(e, 0, 90)
    c = rgb("dcebf3") + 0 * a[..., None]
    c = over(c, rgb("a9d2ee"), smooth(1, 13, up))
    c = over(c, rgb("5fa8e2"), smooth(9, 34, up))
    c = over(c, rgb("2f7dcb"), smooth(28, 72, up))
    glow = np.exp(-(((a - 108 + 180) % 360 - 180) / 55) ** 2) * np.exp(-up / 16)
    return over(c, rgb("fff0d2"), 0.45 * glow)


def heaps(img, e):
    """Fair-weather heaps low over the far ranges: flat below, billowing and lit from the right above."""
    h, w = e.shape
    big = cloud(h, w, 9, 3, 5, 1.6)
    puff = cloud(h, w, 34, 6, 6, 1.2, 0.58)
    base = 9.0 + 1.6 * (cloud(h, w, 5, 2, 7) - 0.5) * 2
    tall = 1.0 + 9.0 * smooth(0.45, 0.85, big)
    q = (e - base) / tall
    body = 1.15 * (puff - 0.5) + 0.62 - q
    a = smooth(0.02, 0.22, body) * smooth(-0.10, 0.06, q) * smooth(0.42, 0.60, big)
    step = max(2, w // 700)
    round_ = cv2.GaussianBlur(puff, (0, 0), w / 2200) * 0.75 + puff * 0.25
    lit = np.clip((round_ - np.roll(round_, -step * 2, 1)) * 3.0 + (round_ - np.roll(round_, step, 0)) * -2.2 + 0.66 + 0.35 * q, 0, 1)
    c = over(rgb("a9bed3") + 0 * e[..., None], rgb("fffaf0"), smooth(0.25, 0.9, lit))
    return over(img, c, 0.88 * a)


def veil(e, seed, cells, low, high):
    return smooth(low, high, cloud(*e.shape, cells, 6, seed, 4.0, 0.6))


back = heaps(sky(A, E), E)

# the air: everything loses itself in blue with the distance, red first
air = over(rgb("9dbfe6") + 0 * A[..., None], rgb("d6e4ea"), smooth(7, 0, E))
thick = np.stack([np.exp(-km * b) for b in (0.0290, 0.0245, 0.0175)], -1)
thick = thick * (1 - 0.30 * smooth(9, 3, E) * smooth(14, 34, km))[..., None]
ground = colour * 1.55 * thick + air * (1 - thick)

img = back * (1 - solid[..., None]) + ground * solid[..., None]

# the mist, from the back to the front: every bank lies on what is further away than itself and hides behind what is nearer
WHITE, SHADE = rgb("f7f3ea"), rgb("c3d3e0")
for r, top, soft, strength, seed, cells in (
    (52, 8.0, 2.4, 0.55, 41, 7),
    (27, 7.7, 2.1, 0.86, 42, 9),
    (16, 6.7, 1.6, 0.84, 43, 12),
    (9.0, 5.5, 1.3, 0.78, 44, 16),
):
    wave = cloud(H, W, cells, 5, seed, 1.0)
    tuft = cloud(H, W, cells * 5, 6, seed + 10, 2.6, 0.6)
    edge = top + 2.6 * (wave - 0.5) * 2 + 1.5 * (tuft - 0.5) * 2
    a = smooth(edge + soft * 0.35, edge - soft, E) * strength * smooth(r - 0.5, r + 3, km)
    a = a * (0.72 + 0.28 * tuft)
    lit = np.clip(0.55 + 1.6 * (tuft - 0.5) + 0.22 * (E - edge), 0, 1)
    img = over(img, over(SHADE + 0 * A[..., None], WHITE, lit), a)
# and the lowest degrees lie under a sea of it. Roblox covers everything below about 2 degrees with its own haze; from high up one
# looks over the hills of the game at that edge, so the land has to be gone before it gets there
sea = 5.5 + 1.5 * (cloud(H, W, 11, 5, 81, 1.4) - 0.5) * 2 + 1.1 * (cloud(H, W, 60, 5, 82, 3.0, 0.6) - 0.5) * 2
img = over(img, over(rgb("cfdadd") + 0 * A[..., None], rgb("b4c4c8"), smooth(3.6, 1.6, E)), 0.96 * smooth(sea, sea - 2.0, E))
# thin streaks across the giants, and one that hangs from the top like a flag
streak = veil(E, 61, 10, 0.60, 0.86) * np.exp(-(((E - 10.2) / 1.2) ** 2)) + 0.8 * veil(E, 62, 13, 0.62, 0.86) * np.exp(-(((E - 12.8) / 0.6) ** 2))
img = over(img, WHITE, np.clip(0.75 * streak, 0, 1) * smooth(22, 30, km))

ring = np.clip(img, 0, 1)


def finish(x):
    x = np.clip(x, 0, 1)
    lum = x.mean(-1, keepdims=True)
    x = np.clip(lum + (x - lum) * 1.12, 0, 1)
    return x ** (1 / 2.2)


half = W // 2
sheet = (finish(ring)[..., ::-1] * 255).astype(np.uint8)
turned = np.roll(sheet, W // 4, 1)  # north in the first row, south in the second
cv2.imwrite(OUT + "/lingkaran.jpg", np.vstack([turned[:, :half], turned[:, half:]]), [cv2.IMWRITE_JPEG_QUALITY, 88])


# the whole ball, by direction (north -Z, east +X in Studio)
def ball(d):
    d = d / np.linalg.norm(d, axis=-1, keepdims=True)
    e = np.degrees(np.arcsin(np.clip(d[..., 1], -1, 1))).astype(np.float32)
    a = np.degrees(np.arctan2(d[..., 0], -d[..., 2])).astype(np.float32)
    c = sky(a, e)
    # high ice clouds on a flat layer overhead, combed by the wind
    t = np.clip(1 / np.tan(np.radians(np.clip(e, 6, 90))), 0, 9)
    px, py = np.sin(np.radians(a)) * t, np.cos(np.radians(a)) * t
    u, v = (0.86 * px + 0.5 * py) * 0.055 + 0.5, (-0.5 * px + 0.86 * py) * 0.055 + 0.5
    n = CIRRUS.shape[0]
    thin = cv2.remap(CIRRUS, (u * n % n).astype(np.float32), (v * n % n).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
    c = over(c, rgb("ffffff"), 0.62 * thin * smooth(9, 24, e))
    mx, my = ((a + 180) / 360 * W - 0.5) % W, (HIGH - e) / (HIGH - LOW) * H - 0.5
    pad = np.concatenate([ring[:, -4:], ring, ring[:, :4]], 1)
    r = cv2.remap(pad, (mx + 4).astype(np.float32), np.clip(my, 0, H - 1).astype(np.float32), cv2.INTER_LINEAR)
    c = over(c, 0, smooth(HIGH - 1, HIGH - 9, e)) + r * smooth(HIGH - 1, HIGH - 9, e)[..., None]
    return c


def comb(n=2048):
    """Cirrus: long threads bent by a slow swirl."""
    warp = [cv2.GaussianBlur(cloud(n, n, 5, 4, 70 + i, 1.0), (0, 0), 6) - 0.5 for i in (0, 1)]
    thread = cloud(n, n, 6, 7, 75, 5.0, 0.62)
    patch = cloud(n, n, 5, 4, 76, 1.0)
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    thread = cv2.remap(thread, (x + warp[0] * 420) % n, (y + warp[1] * 420) % n, cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
    return (smooth(0.50, 0.95, thread) * smooth(0.45, 0.75, patch)).astype(np.float32)


CIRRUS = comb()

if __name__ == "__main__":
    n = FACE
    s = (np.arange(n * 2) + 0.5) / n - 1
    u, v = np.meshgrid(s, -s)
    o = np.ones_like(u)
    # as seen from inside, seen in Studio on 2026-12-26: Ft is north (-Z), Lf east, Bk south, Rt west, the top of Up is east
    look = {
        "Ft": (u, v, -o), "Bk": (-u, v, o), "Lf": (o, v, u), "Rt": (-o, v, -u), "Up": (v, o, -u), "Dn": (v, -o, u),
    }
    for name, d in look.items():
        c = finish(ball(np.stack(d, -1).astype(np.float32)))
        c = cv2.resize(c[..., ::-1], (n, n), interpolation=cv2.INTER_AREA)
        c = c + (rng.random(c.shape) - 0.5) / 255 * 1.6  # no bands in the gradient
        cv2.imwrite(f"{OUT}/Skybox{name}.png", np.clip(c * 255 + 0.5, 0, 255).astype(np.uint8))
