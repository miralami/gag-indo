"""Hand-drawn vector icons for slots that have no AI reference: drawn here as SVG on the game palette.

    python tools/icon_draw.py            # writes docs/v2/visual/art/icons/drawn_v1/

Output per slot: svg/<slot>.svg (edit in Inkscape or Figma), <slot>.png at 512 px for Roblox, and a
contact sheet that also shows each icon at the HUD chip size (20 px) and the phone tab size (40 px).
Upload with: python tools/icon_upload.py --dir drawn_v1 --tag v2

Style follows the vector-redrawn set (final_v1): flat fills in two or three tones per colour, a
light highlight, one dark ink outline (#2b2118).
"""

from pathlib import Path

import resvg_py
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs" / "v2" / "visual" / "art" / "icons" / "drawn_v1"
INK = "#2b2118"
S = 'stroke="#2b2118" stroke-linejoin="round" stroke-linecap="round"'


def svg(body: str) -> str:
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">{body}</svg>'


# Karung goni (harvest sack): burlap body tied with rope, padi stalks out of the top.
SACK = svg(f"""
<g {S}>
  <path d="M236 118 C222 80 240 52 250 40 M262 120 C270 84 296 62 318 52 M224 122 C196 96 178 92 160 96" fill="none" stroke="#2b2118" stroke-width="22"/>
  <path d="M236 118 C222 80 240 52 250 40 M262 120 C270 84 296 62 318 52 M224 122 C196 96 178 92 160 96" fill="none" stroke="#9bb25a" stroke-width="10"/>
  <ellipse cx="250" cy="38" rx="16" ry="26" fill="#e2b43c" stroke-width="8" transform="rotate(14 250 38)"/>
  <ellipse cx="322" cy="50" rx="15" ry="25" fill="#e2b43c" stroke-width="8" transform="rotate(52 322 50)"/>
  <ellipse cx="156" cy="96" rx="14" ry="24" fill="#c99a2e" stroke-width="8" transform="rotate(-68 156 96)"/>
  <path d="M176 150 C150 120 186 104 206 124 C220 100 250 100 258 124 C272 98 312 102 316 128 C340 110 366 132 340 156 Z" fill="#d8b77e" stroke-width="12"/>
  <path d="M180 176 C120 224 92 320 110 390 C124 446 182 474 256 474 C332 474 390 446 404 390 C420 320 392 226 334 176 Z" fill="#c9a46a" stroke-width="14"/>
  <path d="M334 176 C392 226 420 320 404 390 C392 440 344 468 280 473 C340 440 366 380 360 320 C356 260 336 214 300 178 Z" fill="#a8834e" stroke="none"/>
  <path d="M170 230 C150 280 148 340 162 380" fill="none" stroke="#e8cf9e" stroke-width="16" opacity="0.9"/>
  <g stroke="#8c6a3c" stroke-width="5" opacity="0.55" fill="none">
    <path d="M140 270 L380 270 M126 320 L396 320 M128 370 L396 370 M150 420 L370 420"/>
    <path d="M200 200 L184 460 M256 196 L256 470 M312 200 L330 460"/>
  </g>
  <path d="M176 160 C220 182 296 182 338 160 L344 190 C296 212 218 212 172 190 Z" fill="#8a5a32" stroke-width="12"/>
  <path d="M250 186 C236 214 226 232 214 246 M262 186 C276 212 290 230 304 240" fill="none" stroke="#2b2118" stroke-width="18"/>
  <path d="M250 186 C236 214 226 232 214 246 M262 186 C276 212 290 230 304 240" fill="none" stroke="#8a5a32" stroke-width="8"/>
  <rect x="206" y="304" width="100" height="62" rx="10" fill="#f3e9d2" stroke-width="10"/>
  <path d="M230 336 L282 336" stroke="#a83226" stroke-width="12"/>
</g>""")

# Sus: a police strobe lamp, the thing that comes when suspicion gets too high.
SUS = svg(f"""
<g {S}>
  <g stroke-width="12">
    <path d="M70 200 L130 222 L76 244 Z" fill="#f6c97a"/>
    <path d="M442 200 L382 222 L436 244 Z" fill="#f6c97a"/>
    <path d="M118 96 L170 150 L120 150 Z" fill="#f6c97a"/>
    <path d="M394 96 L342 150 L392 150 Z" fill="#f6c97a"/>
    <path d="M256 32 L284 100 L228 100 Z" fill="#f6c97a"/>
  </g>
  <path d="M150 360 C150 220 192 140 256 140 C320 140 362 220 362 360 Z" fill="#d0402a" stroke-width="14"/>
  <path d="M300 150 C340 180 356 260 356 356 L310 356 C314 270 306 200 288 156 Z" fill="#a83226" stroke="none"/>
  <path d="M190 330 C188 250 208 196 236 176" fill="none" stroke="#f7a58f" stroke-width="22"/>
  <ellipse cx="250" cy="196" rx="14" ry="22" fill="#ffe7d6" stroke="none"/>
  <path d="M208 360 L208 250 C208 228 230 214 256 214 C282 214 304 228 304 250 L304 360" fill="#f6c97a" stroke-width="10" opacity="0.95"/>
  <path d="M232 360 L232 262 C232 250 244 242 256 242 C268 242 280 250 280 262 L280 360" fill="#fff4d6" stroke="none"/>
  <rect x="112" y="352" width="288" height="56" rx="16" fill="#3b4f6b" stroke-width="14"/>
  <rect x="88" y="400" width="336" height="64" rx="18" fill="#1f4e6b" stroke-width="14"/>
  <path d="M120 420 L392 420" stroke="#5f7da0" stroke-width="10"/>
</g>""")

# Nama Baik: a gold star medal on a red and white ribbon.
REPUTATION = svg(f"""
<g {S}>
  <path d="M150 40 L236 40 L292 236 L214 252 Z" fill="#a83226" stroke-width="14"/>
  <path d="M362 40 L276 40 L220 236 L298 252 Z" fill="#f3e9d2" stroke-width="14"/>
  <path d="M188 40 L210 40 L262 228 L246 232 Z" fill="#d0402a" stroke="none"/>
  <path d="M300 40 L322 40 L272 230 L256 228 Z" fill="#ffffff" stroke="none"/>
  <circle cx="256" cy="330" r="146" fill="#c99a2e" stroke-width="14"/>
  <circle cx="256" cy="330" r="112" fill="#e2b43c" stroke-width="10"/>
  <path d="M256 228 L286 296 L360 302 L304 350 L322 422 L256 384 L190 422 L208 350 L152 302 L226 296 Z" fill="#f6c97a" stroke-width="12"/>
  <path d="M256 384 L322 422 L304 350 L360 302 L286 296 L256 228 L256 330 Z" fill="#e2b43c" stroke="none" opacity="0.8"/>
  <path d="M256 228 L286 296 L360 302 L304 350 L322 422 L256 384 L190 422 L208 350 L152 302 L226 296 Z" fill="none" stroke-width="12"/>
  <path d="M150 268 C164 230 196 204 230 194" fill="none" stroke="#fbe3a0" stroke-width="16"/>
  <path d="M420 150 L430 176 L456 186 L430 196 L420 222 L410 196 L384 186 L410 176 Z" fill="#fff4d6" stroke-width="7"/>
</g>""")

# Lapor: a village toa (megaphone) with sound waves.
REPORT = svg(f"""
<g {S}>
  <path d="M396 150 C436 190 436 290 396 330" fill="none" stroke="#2b2118" stroke-width="28"/>
  <path d="M396 150 C436 190 436 290 396 330" fill="none" stroke="#f6c97a" stroke-width="14"/>
  <path d="M440 110 C500 170 500 310 440 370" fill="none" stroke="#2b2118" stroke-width="28"/>
  <path d="M440 110 C500 170 500 310 440 370" fill="none" stroke="#f6c97a" stroke-width="14"/>
  <path d="M176 312 L162 420 C160 438 174 450 192 448 L214 446 C230 444 238 430 236 414 L236 318 Z" fill="#3b4f6b" stroke-width="14"/>
  <rect x="70" y="196" width="72" height="104" rx="18" fill="#3b4f6b" stroke-width="14"/>
  <path d="M136 188 L340 92 C356 86 370 98 370 114 L370 382 C370 398 356 410 340 402 L136 306 Z" fill="#f3e9d2" stroke-width="14"/>
  <path d="M136 274 L370 330 L370 382 C370 398 356 410 340 402 L136 306 Z" fill="#d8c9a6" stroke="none"/>
  <path d="M226 146 L262 129 L262 368 L226 351 Z" fill="#d0402a" stroke-width="10"/>
  <path d="M136 188 L340 92 C356 86 370 98 370 114 L370 382 C370 398 356 410 340 402 L136 306 Z" fill="none" stroke-width="14"/>
  <ellipse cx="370" cy="248" rx="26" ry="136" fill="#5b4a38" stroke-width="14"/>
  <ellipse cx="374" cy="248" rx="12" ry="96" fill="#2b2118" stroke="none"/>
  <path d="M160 214 L312 140" fill="none" stroke="#ffffff" stroke-width="14" opacity="0.85"/>
</g>""")

ICONS = {"sack": SACK, "sus": SUS, "reputation": REPUTATION, "report": REPORT}


def render(code: str, size: int) -> Image.Image:
    import io

    data = bytes(resvg_py.svg_to_bytes(svg_string=code, width=size, height=size))
    return Image.open(io.BytesIO(data)).convert("RGBA")


def main() -> None:
    (OUT / "svg").mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (len(ICONS) * 300, 420), (243, 233, 210, 255))
    draw = ImageDraw.Draw(sheet)
    for i, (slot, code) in enumerate(ICONS.items()):
        (OUT / "svg" / f"{slot}.svg").write_text(code, encoding="utf-8")
        big = render(code, 512)
        big.save(OUT / f"{slot}.png")
        x = i * 300 + 22
        sheet.alpha_composite(big.resize((256, 256), Image.LANCZOS), (x, 10))
        sheet.alpha_composite(big.resize((40, 40), Image.LANCZOS), (x + 30, 300))
        sheet.alpha_composite(big.resize((20, 20), Image.LANCZOS), (x + 110, 310))
        draw.text((x, 380), f"{slot}  (40 px, 20 px)", fill=INK)
    sheet.save(OUT / "contact_drawn.png")
    print(f"{len(ICONS)} icons in {OUT}")


if __name__ == "__main__":
    main()
