"""Redraw the icon references as flat vector illustrations (SVG), on the shared game palette.

    python tools/icon_vectorize.py                     # all slots
    python tools/icon_vectorize.py --detail 40 crop_padi debt

Input:  docs/v2/visual/art/icons/render_v1/<slot>.png (cleaned AI references)
Output: docs/v2/visual/art/icons/vector_v1/
          svg/<slot>.svg     the redrawn vector icon (edit in Inkscape, Figma or Illustrator)
          png/<slot>.png     512 px render with an ink outline, for Roblox
          contact_vector.png review sheet

Steps: smooth the reference so texture noise goes away, snap every pixel to the shared palette
(tools/icon_pixelate.py: game colours in three tones), trace the flat colour areas into vector
shapes with vtracer (spline curves, small specks dropped), render the SVG with resvg and draw one
uniform ink outline around the silhouette. A hand-edited SVG is kept with --from-svg.
"""

import argparse
import io
import sys
from pathlib import Path

import numpy as np
import resvg_py
import vtracer
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
from icon_pixelate import BASE, INK, hex_rgb, to_lab  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
ICONS = ROOT / "docs" / "v2" / "visual" / "art" / "icons"
WORK = 512  # trace size
SIZE = 512
OUTLINE = 9  # px at 512


def build_palette(tones: int) -> np.ndarray:
    """Every game colour in `tones` steps from shadow to highlight, plus ink and a near-white."""
    factors = np.linspace(0.6, 1.3, tones)
    out = [INK, (252, 248, 236)]
    for name, h in BASE.items():
        if name == "tinta":
            continue
        rgb = np.array(hex_rgb(h), dtype=float)
        for f in factors:
            out.append(tuple(np.clip(rgb * f + (14 if f > 1 else 0), 0, 255).astype(int)))
    return np.array(out, dtype=float)


def flatten(src: Image.Image, palette: np.ndarray, smooth: int) -> Image.Image:
    img = src.convert("RGBA").resize((WORK, WORK), Image.LANCZOS)
    alpha = np.asarray(img.getchannel("A")) > 120
    rgb = img.convert("RGB")
    if smooth > 1:
        rgb = rgb.filter(ImageFilter.MedianFilter(smooth))
    arr = np.asarray(rgb).astype(float)
    d = ((to_lab(arr)[:, :, None, :] - to_lab(palette)[None, None, :, :]) ** 2).sum(-1)
    snapped = palette[d.argmin(-1)].astype(np.uint8)
    # Majority filter on the palette image merges thin slivers into their neighbours.
    flat = Image.fromarray(snapped, "RGB")
    if smooth > 1:
        flat = flat.filter(ImageFilter.ModeFilter(smooth))
    out = np.dstack([np.asarray(flat), np.where(alpha, 255, 0).astype(np.uint8)])
    return Image.fromarray(out, "RGBA")


def trace(flat: Image.Image, detail: int) -> str:
    cfg = vtracer.Config.poster()
    cfg.filter_speckle = detail
    cfg.color_precision = 8
    cfg.layer_difference = 8
    cfg.corner_threshold = 70
    cfg.length_threshold = 5.0
    cfg.splice_threshold = 45
    return cfg.convert_pixels(flat.tobytes(), flat.width, flat.height)


def render(svg: str) -> Image.Image:
    png = bytes(resvg_py.svg_to_bytes(svg_string=svg, width=SIZE, height=SIZE))
    img = Image.open(io.BytesIO(png)).convert("RGBA")
    solid = np.asarray(img.getchannel("A")) > 100
    ring = ndimage.binary_dilation(solid, iterations=OUTLINE) & ~solid
    ink = Image.new("RGBA", img.size, (*INK, 0))
    ink.putalpha(Image.fromarray((ring * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)))
    base = Image.new("RGBA", img.size, (0, 0, 0, 0))
    base.alpha_composite(ink)
    base.alpha_composite(img)
    return base


def contact(pngs: list[Path], target: Path) -> None:
    cols, cell = 7, 168
    rows = (len(pngs) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * (cell + 20)), (243, 233, 210))
    draw = ImageDraw.Draw(sheet)
    for i, p in enumerate(pngs):
        icon = Image.open(p).convert("RGBA")
        big = icon.resize((128, 128), Image.LANCZOS)
        small = icon.resize((40, 40), Image.LANCZOS)
        x, y = (i % cols) * cell, (i // cols) * (cell + 20)
        sheet.paste(big, (x + 6, y + 6), big)
        sheet.paste(small, (x + cell - 44, y + cell - 44), small)
        draw.text((x + 6, y + cell), p.stem, fill=INK)
    sheet.save(target)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("slots", nargs="*", help="only these slots (default: all)")
    parser.add_argument("--detail", type=int, default=6, help="speck filter in px; higher = simpler shapes")
    parser.add_argument("--tones", type=int, default=5, help="shades per palette colour")
    parser.add_argument("--smooth", type=int, default=3, help="median/majority filter size; 1 = off")
    parser.add_argument("--from-svg", action="store_true", help="keep hand-edited SVGs, re-render only")
    parser.add_argument("--batch", default="v1", help="render_<batch> in, vector_<batch> out")
    args = parser.parse_args()
    src_dir, out_dir = ICONS / f"render_{args.batch}", ICONS / f"vector_{args.batch}"
    palette = build_palette(args.tones)
    (out_dir / "svg").mkdir(parents=True, exist_ok=True)
    (out_dir / "png").mkdir(parents=True, exist_ok=True)
    sources = sorted(p for p in src_dir.glob("*.png") if not p.name.startswith("contact"))
    if args.slots:
        sources = [p for p in sources if p.stem in args.slots]
    for src in sources:
        svg_path = out_dir / "svg" / f"{src.stem}.svg"
        if not (args.from_svg and svg_path.exists()):
            svg_path.write_text(trace(flatten(Image.open(src), palette, args.smooth), args.detail), encoding="utf-8")
        render(svg_path.read_text(encoding="utf-8")).save(out_dir / "png" / f"{src.stem}.png")
        print(f"{src.stem}: ok")
    pngs = sorted((out_dir / "png").glob("*.png"))
    contact(pngs, out_dir / "contact_vector.png")
    print(f"{len(pngs)} icons -> {out_dir.relative_to(ROOT).as_posix()}")


if __name__ == "__main__":
    main()
