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


# Alat (tools): a cangkul (hoe) with a wooden handle.
TOOLS = svg(f"""
<g {S}>
  <path d="M96 456 L330 170" stroke="#2b2118" stroke-width="44"/>
  <path d="M96 456 L330 170" stroke="#b98a5a" stroke-width="26"/>
  <path d="M116 426 L306 196" stroke="#d8b77e" stroke-width="8"/>
  <path d="M262 132 L346 82 C360 74 376 80 382 94 L470 300 C476 314 468 330 454 334 L322 372 C306 376 292 366 292 350 L282 196 Z" fill="#8a9aa8" stroke-width="14"/>
  <path d="M300 180 L360 110 L440 300 L330 340 Z" fill="#a9b6c2" stroke="none"/>
  <path d="M322 372 L454 334" stroke="#e3ebf0" stroke-width="10"/>
  <rect x="290" y="140" width="56" height="56" rx="12" fill="#5b4a38" stroke-width="12" transform="rotate(38 318 168)"/>
</g>""")

# Curi air (water theft): a dripping water bucket.
STEAL = svg(f"""
<g {S}>
  <path d="M150 190 C150 90 362 90 362 190" fill="none" stroke="#2b2118" stroke-width="26"/>
  <path d="M150 190 C150 90 362 90 362 190" fill="none" stroke="#8a9aa8" stroke-width="12"/>
  <path d="M120 190 L392 190 L360 440 C356 462 338 474 316 474 L196 474 C174 474 156 462 152 440 Z" fill="#3b4f6b" stroke-width="14"/>
  <path d="M300 196 L384 196 L356 436 C352 456 338 466 320 468 Z" fill="#2c3d55" stroke="none"/>
  <ellipse cx="256" cy="190" rx="136" ry="30" fill="#6fb0d8" stroke-width="14"/>
  <path d="M176 250 L192 420" stroke="#5f7da0" stroke-width="14"/>
  <path d="M410 300 C440 340 450 360 450 380 C450 404 432 420 410 420 C388 420 370 404 370 380 C370 360 380 340 410 300 Z" fill="#6fb0d8" stroke-width="12"/>
</g>""")

# Pupuk oplosan (dodgy fertilizer): a patched bottle with a warning mark.
WARNING = svg(f"""
<g {S}>
  <rect x="214" y="40" width="84" height="56" rx="12" fill="#a83226" stroke-width="14"/>
  <path d="M222 96 L222 150 C160 176 132 226 132 290 L132 420 C132 452 156 474 188 474 L324 474 C356 474 380 452 380 420 L380 290 C380 226 352 176 290 150 L290 96 Z" fill="#9bb25a" stroke-width="14"/>
  <path d="M330 220 C356 250 366 280 366 320 L366 420 C366 444 350 460 330 462 C344 430 344 300 312 214 Z" fill="#6f8a3f" stroke="none"/>
  <path d="M172 260 C164 300 164 360 170 400" fill="none" stroke="#d6e3a6" stroke-width="16"/>
  <path d="M256 250 L340 400 L172 400 Z" fill="#e2b43c" stroke-width="12"/>
  <path d="M256 296 L256 346" stroke="#2b2118" stroke-width="16"/>
  <circle cx="256" cy="374" r="9" fill="#2b2118" stroke="none"/>
</g>""")

# Bukti (evidence): a phone camera recording, red dot.
EVIDENCE = svg(f"""
<g {S}>
  <rect x="60" y="150" width="392" height="270" rx="40" fill="#3b4f6b" stroke-width="14"/>
  <path d="M170 150 L196 100 L316 100 L342 150 Z" fill="#5f7da0" stroke-width="14"/>
  <circle cx="256" cy="285" r="96" fill="#1f4e6b" stroke-width="14"/>
  <circle cx="256" cy="285" r="58" fill="#6fb0d8" stroke-width="10"/>
  <circle cx="232" cy="262" r="18" fill="#ffffff" stroke="none"/>
  <circle cx="400" cy="200" r="22" fill="#d0402a" stroke-width="10"/>
</g>""")

# Login harian: a wall calendar with a ring binding and a ticked day.
CALENDAR = svg(f"""
<g {S}>
  <rect x="70" y="96" width="372" height="370" rx="34" fill="#f3e9d2" stroke-width="14"/>
  <path d="M70 130 C70 112 86 96 104 96 L408 96 C426 96 442 112 442 130 L442 196 L70 196 Z" fill="#a83226" stroke-width="14"/>
  <rect x="140" y="56" width="34" height="84" rx="16" fill="#8a9aa8" stroke-width="12"/>
  <rect x="338" y="56" width="34" height="84" rx="16" fill="#8a9aa8" stroke-width="12"/>
  <g fill="#d8c9a6" stroke="none">
    <rect x="110" y="230" width="70" height="56" rx="10"/><rect x="221" y="230" width="70" height="56" rx="10"/><rect x="332" y="230" width="70" height="56" rx="10"/>
    <rect x="110" y="310" width="70" height="56" rx="10"/><rect x="332" y="310" width="70" height="56" rx="10"/>
    <rect x="110" y="390" width="70" height="46" rx="10"/><rect x="221" y="390" width="70" height="46" rx="10"/>
  </g>
  <rect x="221" y="310" width="70" height="56" rx="10" fill="#9bb25a" stroke-width="8"/>
  <path d="M236 338 L252 354 L278 322" fill="none" stroke="#2b2118" stroke-width="12"/>
</g>""")

# Bibit (seed): a paper seed packet with a sprout printed on it.
SEED = svg(f"""
<g {S}>
  <path d="M110 110 L402 110 L380 470 L132 470 Z" fill="#e8d3a8" stroke-width="14"/>
  <path d="M110 110 L402 110 L396 160 L116 160 Z" fill="#b98a5a" stroke-width="12"/>
  <path d="M136 120 L376 120" stroke="#8a5a32" stroke-width="6" stroke-dasharray="16 12"/>
  <path d="M256 410 L256 290" stroke="#6f8a3f" stroke-width="18"/>
  <path d="M256 320 C210 320 176 290 172 250 C214 248 250 270 256 320 Z" fill="#9bb25a" stroke-width="12"/>
  <path d="M256 300 C304 296 340 262 340 222 C296 222 262 248 256 300 Z" fill="#9bb25a" stroke-width="12"/>
  <ellipse cx="256" cy="420" rx="70" ry="20" fill="#6b4a2f" stroke-width="10"/>
</g>""")

# Terkunci (locked): a padlock.
LOCK = svg(f"""
<g {S}>
  <path d="M160 230 L160 160 C160 104 204 62 256 62 C308 62 352 104 352 160 L352 230" fill="none" stroke="#2b2118" stroke-width="54"/>
  <path d="M160 230 L160 160 C160 104 204 62 256 62 C308 62 352 104 352 160 L352 230" fill="none" stroke="#8a9aa8" stroke-width="30"/>
  <rect x="104" y="220" width="304" height="250" rx="40" fill="#e2b43c" stroke-width="14"/>
  <path d="M330 226 L368 226 C388 226 402 240 402 260 L402 430 C402 450 388 464 368 464 L330 464 Z" fill="#c99a2e" stroke="none"/>
  <circle cx="256" cy="320" r="34" fill="#2b2118" stroke="none"/>
  <path d="M242 330 L232 410 L280 410 L270 330 Z" fill="#2b2118" stroke="none"/>
</g>""")


# Pengaturan (settings): a gear.
SETTINGS = svg(f"""
<g {S}>
  <path d="M445 192 L456 243 L416 267 L408 307 L435 345 L406 388 L361 376 L327 399 L320 445 L269 456 L245 416 L205 408 L167 435 L124 406 L136 361 L113 327 L67 320 L56 269 L96 245 L104 205 L77 167 L106 124 L151 136 L185 113 L192 67 L243 56 L267 96 L307 104 L345 77 L388 106 L376 151 L399 185 Z" fill="#8a9aa8" stroke-width="14"/>
  <circle cx="256" cy="256" r="130" fill="#a9b6c2" stroke="none"/>
  <circle cx="256" cy="256" r="62" fill="#f3e9d2" stroke-width="14"/>
  <path d="M170 200 C186 170 214 150 246 144" fill="none" stroke="#e3ebf0" stroke-width="14"/>
</g>""")

# Waktu panen (grow time): a round clock.
CLOCK = svg(f"""
<g {S}>
  <circle cx="256" cy="268" r="196" fill="#f3e9d2" stroke-width="16"/>
  <circle cx="256" cy="268" r="150" fill="#fffaf0" stroke="none"/>
  <path d="M256 160 L256 268 L330 312" fill="none" stroke="#2b2118" stroke-width="26"/>
  <circle cx="256" cy="268" r="18" fill="#a8452f" stroke-width="8"/>
  <rect x="216" y="44" width="80" height="40" rx="12" fill="#a8452f" stroke-width="12"/>
</g>""")

ICONS = {"clock": CLOCK, "settings": SETTINGS, "sack": SACK, "sus": SUS, "reputation": REPUTATION, "report": REPORT,
         "tools": TOOLS, "steal": STEAL, "warning": WARNING, "evidence": EVIDENCE,
         "calendar": CALENDAR, "seed": SEED, "lock": LOCK}


def render(code: str, size: int) -> Image.Image:
    import io

    data = bytes(resvg_py.svg_to_bytes(svg_string=code, width=size, height=size))
    return Image.open(io.BytesIO(data)).convert("RGBA")


def main() -> None:
    (OUT / "svg").mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (6 * 300, 840), (243, 233, 210, 255))
    draw = ImageDraw.Draw(sheet)
    for i, (slot, code) in enumerate(ICONS.items()):
        (OUT / "svg" / f"{slot}.svg").write_text(code, encoding="utf-8")
        big = render(code, 512)
        big.save(OUT / f"{slot}.png")
        x = (i % 6) * 300 + 22
        y = (i // 6) * 420
        sheet.alpha_composite(big.resize((256, 256), Image.LANCZOS), (x, y + 10))
        sheet.alpha_composite(big.resize((40, 40), Image.LANCZOS), (x + 30, y + 300))
        sheet.alpha_composite(big.resize((22, 22), Image.LANCZOS), (x + 110, y + 310))
        draw.text((x, y + 380), f"{slot}  (40 px, 22 px)", fill=INK)
    sheet.save(OUT / "contact_drawn.png")
    print(f"{len(ICONS)} icons in {OUT}")


if __name__ == "__main__":
    main()
