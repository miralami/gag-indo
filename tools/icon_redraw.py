"""Cut AI-generated icon sheets into the IconMap slots and clean them up.

Input: docs/v2/visual/art/icons/raw_<batch>/sheet1..n (.png/.jpeg) made from the prompts in
docs/v2/visual/art/ICONS.md: icons on a flat magenta (#FF00FF) background in an even grid.
Output: docs/v2/visual/art/icons/render_<batch>/<slot>.png (512x512, transparent) and a contact sheet.

Steps per cell: key out the magenta background connected to the cell border (so magenta-ish
pixels inside an object survive), remove magenta spill on the edge, crop to the object, pad it to
a square with a fixed margin, resize to 512 and soften the alpha edge by one pixel.
No upload happens here; see tools/icon_upload.py.

    python tools/icon_redraw.py --batch v4
"""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
from scipy.spatial import ConvexHull

ROOT = Path(__file__).resolve().parent.parent
ICONS = ROOT / "docs" / "v2" / "visual" / "art" / "icons"
SIZE = 512
MARGIN = 0.08  # empty border around the object, share of the side
STRONG_KEY = 0.5  # keyness above which an enclosed pixel is background too
# Purple subjects (the Langka gem) share hues with the key: only border-connected magenta is
# background for these, and holes inside the object are filled.
KEEP_INTERIOR = {"tier_langka"}

# Batch -> sheet name -> (columns, rows, slots in reading order; None = empty cell)
BATCHES = {"v1": {
    "sheet1": (4, 3, [
        "crop_padi", "crop_singkong", "crop_jagung", "crop_bawang",
        "crop_cabai", "crop_tembakau", "crop_kopi", "crop_tebu",
        "crop_kakao", "crop_cengkeh", "crop_durian", "crop_sawit",
    ]),
    "sheet2": (4, 2, [
        "cash", "currency_rupiah", "tier_biasa", "tier_bagus",
        "tier_super", "tier_langka", "tier_sultan", "hat",
    ]),
    "sheet3": (4, 2, [
        "phone", "garden", "debt", "quest",
        "cheat", "shop", "trophy", None,
    ]),
}, "v4": {  # the farm page and the bag; replaces the script-drawn drawn_v2 and drawn_v3
    "sheet1": (4, 3, [
        "ikan_mujair", "ikan_nila", "ikan_gurame", "ikan_patin",
        "ikan_koi", "ikan_arwana", "ikan_lele", "ikan_belut",
        "hadiah_panci", "hadiah_ember", "hadiah_kipas", "hadiah_setrika",
    ]),
    "sheet2": (4, 3, [
        "baju_caping", "baju_peci", "baju_blangkon", "baju_proyek",
        "baju_mahkota", "baju_kacamata", "baju_kaos", "baju_batik",
        "baju_jas", "baju_sarung", "hadiah_sepeda", "tangan",
    ]),
    "sheet3": (4, 3, [
        "slot", "tanah", "lumbung", "traktor",
        "sabit", "air", "gerobak", "dapur",
        "semprot", "motor", "pikap", "mandor",
    ]),
}}


def find_sheet(raw: Path, name: str) -> Path | None:
    for ext in (".png", ".jpeg", ".jpg", ".webp"):
        p = raw / f"{name}{ext}"
        if p.exists():
            return p
    return None


def magenta_mask(rgb: np.ndarray, tol: float) -> np.ndarray:
    """True where a pixel is close to the magenta key (works through JPEG noise)."""
    r, g, b = rgb[..., 0].astype(float), rgb[..., 1].astype(float), rgb[..., 2].astype(float)
    # Magenta: red and blue high, green low; distance in a key-friendly space.
    keyness = (np.minimum(r, b) - g) / 255.0
    return keyness > tol


def cut_cell(cell: Image.Image, tol: float, keep_interior: bool = False) -> Image.Image | None:
    rgb = np.asarray(cell.convert("RGB"))
    key = magenta_mask(rgb, tol)
    # Background = key pixels connected to the cell border.
    labels, _ = ndimage.label(key)
    border = set(np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))) - {0}
    background = np.isin(labels, list(border))
    # Magenta enclosed by the object (between coffee cherries, inside a hat brim, under an awning)
    # is still background when it is close to the pure key colour; object colours never are.
    if not keep_interior:
        background |= magenta_mask(rgb, STRONG_KEY)
    obj = ~background
    # Drop specks: keep components bigger than 0.2% of the cell (sparkles are kept).
    lab, n = ndimage.label(obj)
    if n == 0:
        return None
    sizes = ndimage.sum(obj, lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > obj.size * 0.0002])
    if keep_interior:
        # Convex subjects: fill the main object's convex hull (sparkles stay separate pieces).
        lab2, n2 = ndimage.label(keep)
        if n2:
            main = lab2 == (int(np.argmax(ndimage.sum(keep, lab2, range(1, n2 + 1)))) + 1)
            ys, xs = np.nonzero(main)
            hull = ConvexHull(np.column_stack([xs, ys]))
            poly = Image.new("L", (keep.shape[1], keep.shape[0]), 0)
            ImageDraw.Draw(poly).polygon([(float(xs[v]), float(ys[v])) for v in hull.vertices], fill=1)
            keep |= np.asarray(poly).astype(bool)
    if keep.sum() < obj.size * 0.01:
        return None

    alpha = keep.astype(np.uint8) * 255
    # Despill: on pixels near the background, pull red/blue down toward green.
    edge = ndimage.binary_dilation(~keep, iterations=3) & keep
    out = rgb.copy().astype(float)
    spill = np.clip((np.minimum(out[..., 0], out[..., 2]) - out[..., 1]) / 255.0, 0, 1)
    for c in (0, 2):
        out[..., c] = np.where(edge, out[..., c] - spill * 80, out[..., c])
    out = np.clip(out, 0, 255).astype(np.uint8)

    img = Image.fromarray(np.dstack([out, alpha]), "RGBA")
    a = img.getchannel("A").filter(ImageFilter.GaussianBlur(0.8))
    img.putalpha(a)
    box = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    if not box:
        return None
    img = img.crop(box)
    side = int(max(img.size) / (1 - 2 * MARGIN))
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.paste(img, ((side - img.width) // 2, (side - img.height) // 2), img)
    return canvas.resize((SIZE, SIZE), Image.LANCZOS)


def contact_sheet(paths: list[Path], target: Path) -> None:
    cols = 7
    cell = 160
    rows = (len(paths) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * (cell + 22)), (243, 233, 210))
    draw = ImageDraw.Draw(sheet)
    for i, p in enumerate(paths):
        icon = Image.open(p).convert("RGBA").resize((cell - 24, cell - 24), Image.LANCZOS)
        x, y = (i % cols) * cell, (i // cols) * (cell + 22)
        sheet.paste(icon, (x + 12, y + 6), icon)
        small = icon.resize((48, 48), Image.LANCZOS)  # how it reads at HUD size
        sheet.paste(small, (x + cell - 52, y + cell - 52), small)
        draw.text((x + 6, y + cell), p.stem, fill=(43, 33, 24))
    sheet.save(target)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--tol", type=float, default=0.25, help="magenta key tolerance (0-1)")
    parser.add_argument("--batch", default="v1", choices=sorted(BATCHES))
    args = parser.parse_args()
    raw, out = ICONS / f"raw_{args.batch}", ICONS / f"render_{args.batch}"
    out.mkdir(parents=True, exist_ok=True)
    written: list[Path] = []
    for name, (cols, rows, slots) in BATCHES[args.batch].items():
        src = find_sheet(raw, name)
        if not src:
            print(f"{name}: missing in {raw}")
            continue
        sheet = Image.open(src).convert("RGB")
        w, h = sheet.size
        for i, slot in enumerate(slots):
            if slot is None:
                continue
            c, r = i % cols, i // cols
            cell = sheet.crop((c * w // cols, r * h // rows, (c + 1) * w // cols, (r + 1) * h // rows))
            icon = cut_cell(cell, args.tol, slot in KEEP_INTERIOR)
            if icon is None:
                print(f"{slot}: EMPTY cell in {name} ({c},{r})")
                continue
            target = out / f"{slot}.png"
            icon.save(target)
            written.append(target)
            print(f"{slot}: ok")
    if written:
        contact_sheet(written, out / f"contact_{args.batch}.png")
        print(f"{len(written)} icons -> {out.relative_to(ROOT).as_posix()}")


if __name__ == "__main__":
    main()
