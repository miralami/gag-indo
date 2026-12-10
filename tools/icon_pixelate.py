"""Redraw the icon renders as pixel art on one shared palette.

    python tools/icon_pixelate.py              # 32 px sprites
    python tools/icon_pixelate.py --size 24    # smaller, chunkier

Input:  docs/v2/visual/art/icons/render_v1/<slot>.png (the cleaned AI references)
Output: docs/v2/visual/art/icons/pixel_v1/
          sprites/<slot>.png   the real pixel sprite (edit these in Aseprite, Piskel or Lospec)
          upload/<slot>.png    the sprite scaled up x16 with nearest neighbour, for Roblox
          juragan.gpl          the palette (GIMP format; Aseprite and Lospec import it)
          contact_pixel.png    review sheet

Redraw steps per icon: area-downsample the reference, hard alpha (no half-transparent pixels),
snap every pixel to the shared palette (three tones of each Visuals.palette colour plus a highlight),
clean single orphan pixels, then draw a one-pixel ink outline around the shape. Hand edits made in
sprites/ survive: run with --from-sprites to rebuild only upload/ and the sheet from them.
"""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ICONS = ROOT / "docs" / "v2" / "visual" / "art" / "icons"
SRC = ICONS / "render_v1"
OUT = ICONS / "pixel_v1"
UPLOAD_SIZE = 512

# Visuals.palette (src/shared/Config/Visuals.luau) plus a few colours the subjects need.
BASE = {
    "kertas": "f3e9d2",
    "tinta": "2b2118",
    "tinta_lembut": "5b4a38",
    "senja": "f6c97a",
    "padi": "9bb25a",
    "daun": "6f8a3f",
    "genteng": "a8452f",
    "merah": "a83226",
    "bambu": "b98a5a",
    "kunyit": "c99a2e",
    "indigo": "3b4f6b",
    "malam": "1f4e6b",
    "ungu": "7652a8",
    "tanah": "6b4a2f",
    "emas": "e2b43c",
    "cabai": "d0402a",
    "langit": "7fa7c9",
}
INK = (0x2B, 0x21, 0x18)


def hex_rgb(h: str) -> tuple[int, int, int]:
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def build_palette() -> list[tuple[str, tuple[int, int, int]]]:
    out: list[tuple[str, tuple[int, int, int]]] = []
    for name, h in BASE.items():
        r, g, b = hex_rgb(h)
        if name == "tinta":
            out.append((name, (r, g, b)))
            continue
        for tone, f in (("gelap", 0.68), ("", 1.0), ("terang", 1.28)):
            c = tuple(int(min(255, v * f + (18 if f > 1 else 0))) for v in (r, g, b))
            out.append((f"{name}_{tone}".strip("_"), c))  # type: ignore[arg-type]
    out.append(("putih", (252, 248, 236)))
    return out


def to_lab(rgb: np.ndarray) -> np.ndarray:
    """sRGB (0-255) to CIE Lab, so palette snapping follows perceived colour."""
    c = rgb / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ m.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def redraw(src: Image.Image, size: int, palette: list[tuple[int, int, int]]) -> Image.Image:
    inner = size - 2  # one pixel of room on each side for the outline
    small = src.convert("RGBA").resize((inner, inner), Image.BOX)
    a = np.asarray(small).astype(float)
    alpha = a[..., 3] > 110
    rgb = a[..., :3]
    pal = np.array(palette, dtype=float)
    d = ((to_lab(rgb)[:, :, None, :] - to_lab(pal)[None, None, :, :]) ** 2).sum(-1)
    idx = d.argmin(-1)
    # Orphan clean-up: a pixel unlike all four neighbours takes the most common neighbour colour.
    h, w = idx.shape
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if not alpha[y, x]:
                continue
            n = [idx[y - 1, x], idx[y + 1, x], idx[y, x - 1], idx[y, x + 1]]
            if idx[y, x] not in n:
                vals, counts = np.unique(n, return_counts=True)
                if counts.max() >= 3:
                    idx[y, x] = vals[counts.argmax()]
    out = np.zeros((size, size, 4), dtype=np.uint8)
    out[1:-1, 1:-1, :3] = pal[idx].astype(np.uint8)
    out[1:-1, 1:-1, 3] = np.where(alpha, 255, 0)
    solid = out[..., 3] > 0
    ring = np.zeros_like(solid)
    ring[1:, :] |= solid[:-1, :]
    ring[:-1, :] |= solid[1:, :]
    ring[:, 1:] |= solid[:, :-1]
    ring[:, :-1] |= solid[:, 1:]
    ring &= ~solid
    out[ring] = (*INK, 255)
    return Image.fromarray(out, "RGBA")


def write_gpl(palette: list[tuple[str, tuple[int, int, int]]], path: Path) -> None:
    lines = ["GIMP Palette", "Name: Juragan Desa icons", "Columns: 3", "#"]
    lines += [f"{r:3d} {g:3d} {b:3d}\t{name}" for name, (r, g, b) in [("tinta", INK)] + palette if name]
    path.write_text("\n".join(dict.fromkeys(lines)) + "\n", encoding="utf-8")


def contact(sprites: list[Path], target: Path) -> None:
    cols, cell = 7, 168
    rows = (len(sprites) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * (cell + 20)), (243, 233, 210))
    draw = ImageDraw.Draw(sheet)
    for i, p in enumerate(sprites):
        sp = Image.open(p).convert("RGBA")
        big = sp.resize((128, 128), Image.NEAREST)
        small = sp.resize((40, 40), Image.NEAREST)
        x, y = (i % cols) * cell, (i // cols) * (cell + 20)
        sheet.paste(big, (x + 6, y + 6), big)
        sheet.paste(small, (x + cell - 44, y + cell - 44), small)
        draw.text((x + 6, y + cell), p.stem, fill=INK)
    sheet.save(target)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--size", type=int, default=32)
    parser.add_argument("--from-sprites", action="store_true", help="keep hand-edited sprites, rebuild upload/")
    args = parser.parse_args()
    named = build_palette()
    palette = [c for _, c in named]
    sprites_dir, upload_dir = OUT / "sprites", OUT / "upload"
    sprites_dir.mkdir(parents=True, exist_ok=True)
    upload_dir.mkdir(parents=True, exist_ok=True)
    write_gpl(named, OUT / "juragan.gpl")
    if not args.from_sprites:
        for src in sorted(p for p in SRC.glob("*.png") if not p.name.startswith("contact")):
            redraw(Image.open(src), args.size, palette).save(sprites_dir / src.name)
    sprites = sorted(sprites_dir.glob("*.png"))
    for sp in sprites:
        img = Image.open(sp).convert("RGBA")
        img.resize((UPLOAD_SIZE, UPLOAD_SIZE), Image.NEAREST).save(upload_dir / sp.name)
    contact(sprites, OUT / "contact_pixel.png")
    print(f"{len(sprites)} sprites at {args.size}px -> {OUT.relative_to(ROOT).as_posix()}")


if __name__ == "__main__":
    main()
