"""Per-icon hand tweaks on top of the vector redraw (tools/icon_vectorize.py).

    python tools/icon_tweaks.py            # apply TWEAKS to vector_v1/png -> final_v1/
    python tools/icon_tweaks.py debt cash  # only these slots
    python tools/icon_tweaks.py --batch v4 # another batch

Every edit lives in TWEAKS below so it can be re-run, changed or removed. Operations:
  ("light", factor)                       brightness of the whole icon (1.0 = unchanged)
  ("sat", factor)                         colour saturation (1.0 = unchanged)
  ("hue_sat", (h_from, h_to), factor)     saturation only for hues in a range (degrees, 0-360)
  ("hue_light", (h_from, h_to), factor)   brightness only for hues in a range
  ("shine", (x, y), radius)               soft highlight spot (x, y in 0-1 of the icon)
  ("sparkle", (x, y), size)               four-point sparkle (x, y in 0-1)
  ("outline", px)                         extra ink outline thickness around the silhouette
  ("rim", px)                             light edge outside the ink, for dark things on the dark shelves of the bag
  ("erase", (x0, y0, x1, y1))             clear a box (0-1 coordinates)
Untouched slots are copied as they are. final_v1/ is what tools/icon_upload.py uploads.
"""

import colorsys
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
ICONS = ROOT / "docs" / "v2" / "visual" / "art" / "icons"
INK = (0x2B, 0x21, 0x18)
RIM = (0xE3, 0xD2, 0xAE)

TWEAKS: dict[str, list[tuple]] = {
    # Dried tobacco read as muddy brown: warmer, lighter leaves.
    "crop_tembakau": [("hue_sat", (15, 50), 1.35), ("hue_light", (15, 50), 1.12)],
    # Top tier must feel like gold, not brown cloth.
    "tier_sultan": [("hue_sat", (30, 60), 1.4), ("light", 1.1), ("sparkle", (0.24, 0.22), 0.09)],
    # The red stamp is what tells "bill" (debt) from "task list" (quest) at HUD size.
    "debt": [("hue_sat", (340, 20), 1.8), ("hue_light", (340, 20), 0.85)],
    # Banknotes: clearer red print.
    "cash": [("hue_sat", (340, 25), 1.4), ("light", 1.05)],
    # Padi: brighter ripe gold.
    "crop_padi": [("hue_sat", (35, 60), 1.3), ("light", 1.08)],
    # Coin: a highlight so it reads as metal at 40 px.
    "currency_rupiah": [("shine", (0.36, 0.3), 0.16)],
    # Batch v4: what is left of the magenta between spokes and blades.
    "hadiah_kipas": [("hue_sat", (255, 335), 0.15)],
    "hadiah_sepeda": [("hue_sat", (240, 335), 0.1), ("light", 1.15), ("rim", 5)],
    "baju_kacamata": [("hue_sat", (200, 335), 0.2), ("rim", 7)],
    "dapur": [("hue_sat", (220, 335), 0.1)],
    # The foreman's face: tanned, not sunburnt.
    "mandor": [("hue_sat", (345, 18), 0.75), ("light", 1.05)],
    "baju_peci": [("sat", 0.25), ("light", 1.15), ("rim", 7)],
    "ikan_lele": [("rim", 6)],
}


def hue_mask(img: Image.Image, lo: float, hi: float) -> np.ndarray:
    hsv = np.asarray(img.convert("RGB").convert("HSV")).astype(float)
    h = hsv[..., 0] * 360 / 255
    return (h >= lo) & (h <= hi) if lo <= hi else (h >= lo) | (h <= hi)


def blend_where(img: Image.Image, edited: Image.Image, mask: np.ndarray) -> Image.Image:
    a = np.asarray(img).copy()
    b = np.asarray(edited)
    a[mask, :3] = b[mask, :3]
    return Image.fromarray(a, "RGBA")


def apply(img: Image.Image, ops: list[tuple]) -> Image.Image:
    for op in ops:
        kind = op[0]
        if kind == "light":
            alpha = img.getchannel("A")
            img = ImageEnhance.Brightness(img.convert("RGB")).enhance(op[1]).convert("RGBA")
            img.putalpha(alpha)
        elif kind == "sat":
            alpha = img.getchannel("A")
            img = ImageEnhance.Color(img.convert("RGB")).enhance(op[1]).convert("RGBA")
            img.putalpha(alpha)
        elif kind in ("hue_sat", "hue_light"):
            lo, hi = op[1]
            mask = hue_mask(img, lo, hi) & (np.asarray(img.getchannel("A")) > 0)
            enh = ImageEnhance.Color if kind == "hue_sat" else ImageEnhance.Brightness
            edited = enh(img.convert("RGB")).enhance(op[2]).convert("RGBA")
            img = blend_where(img, edited, mask)
        elif kind == "shine":
            (x, y), r = op[1], op[2]
            w, h = img.size
            glow = Image.new("L", img.size, 0)
            ImageDraw.Draw(glow).ellipse(
                [(x - r) * w, (y - r * 0.7) * h, (x + r) * w, (y + r * 0.7) * h], fill=150
            )
            glow = glow.filter(ImageFilter.GaussianBlur(r * w / 3))
            inside = np.asarray(img.getchannel("A")) > 0
            g = np.asarray(glow) * inside
            arr = np.asarray(img).astype(float)
            arr[..., :3] = arr[..., :3] + (255 - arr[..., :3]) * (g[..., None] / 255.0)
            img = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGBA")
        elif kind == "sparkle":
            (x, y), s = op[1], op[2]
            w, h = img.size
            cx, cy, r = x * w, y * h, s * w
            d = ImageDraw.Draw(img)
            pts = [(cx, cy - r), (cx + r * 0.22, cy - r * 0.22), (cx + r, cy), (cx + r * 0.22, cy + r * 0.22),
                   (cx, cy + r), (cx - r * 0.22, cy + r * 0.22), (cx - r, cy), (cx - r * 0.22, cy - r * 0.22)]
            d.polygon(pts, fill=(255, 236, 170, 255), outline=(*INK, 255))
        elif kind in ("outline", "rim"):
            solid = np.asarray(img.getchannel("A")) > 100
            ring = ndimage.binary_dilation(solid, iterations=op[1]) & ~solid
            arr = np.asarray(img).copy()
            arr[ring] = (*(INK if kind == "outline" else RIM), 255)
            img = Image.fromarray(arr, "RGBA")
        elif kind == "erase":
            x0, y0, x1, y1 = op[1]
            w, h = img.size
            arr = np.asarray(img).copy()
            arr[int(y0 * h):int(y1 * h), int(x0 * w):int(x1 * w), 3] = 0
            img = Image.fromarray(arr, "RGBA")
        else:
            raise ValueError(f"unknown tweak {kind}")
    return img


def main() -> None:
    args = sys.argv[1:]
    batch = "v1"
    if "--batch" in args:
        at = args.index("--batch")
        batch = args[at + 1]
        del args[at : at + 2]
    only = set(args)
    out = ICONS / f"final_{batch}"
    out.mkdir(parents=True, exist_ok=True)
    for src in sorted((ICONS / f"vector_{batch}" / "png").glob("*.png")):
        if only and src.stem not in only:
            continue
        img = Image.open(src).convert("RGBA")
        ops = TWEAKS.get(src.stem, [])
        apply(img, ops).save(out / src.name)
        print(f"{src.stem}: {len(ops)} tweak(s)")


if __name__ == "__main__":
    main()
