"""Icons of the farm page and the bag, drawn like tools/icon_draw.py (same palette, one ink outline).

    python tools/icon_draw_farm.py          # writes docs/v2/visual/art/icons/drawn_v2/ with a contact sheet
    python tools/icon_upload.py --dir drawn_v2 --tag v3
"""

from pathlib import Path

from PIL import Image, ImageDraw

from icon_draw import INK, S, render, svg

OUT = Path(__file__).resolve().parent.parent / "docs" / "v2" / "visual" / "art" / "icons" / "drawn_v2"


def g(body: str) -> str:
    return svg(f"<g {S}>{body}</g>")


def wheel(x, y, r, hub="#e2b43c"):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="#3b3a40" stroke-width="12"/><circle cx="{x}" cy="{y}" r="{r * 0.45}" fill="{hub}" stroke-width="8"/>'


ICONS = {
    "ikan": g("""
  <path d="M364 256 L470 170 C452 226 452 286 470 342 Z" fill="#d9692b" stroke-width="14"/>
  <path d="M236 134 C270 84 326 86 346 118 L316 170 Z" fill="#d9692b" stroke-width="12"/>
  <path d="M42 262 C92 150 262 116 392 256 C262 396 92 372 42 262 Z" fill="#f0913e" stroke-width="16"/>
  <path d="M60 280 C130 380 270 380 380 268 C270 330 140 330 60 280 Z" fill="#fbe3b8" stroke="none"/>
  <path d="M176 176 C206 226 206 296 176 344" fill="none" stroke-width="12"/>
  <path d="M236 200 C256 226 256 250 240 270 M286 206 C306 230 306 256 290 276" fill="none" stroke="#b9531f" stroke-width="12"/>
  <circle cx="116" cy="238" r="24" fill="#fffaf0" stroke-width="10"/><circle cx="112" cy="240" r="9" fill="#2b2118" stroke="none"/>"""),
    "slot": g("""
  <path d="M40 372 L256 270 L472 372 L256 474 Z" fill="#7a5234" stroke-width="16"/>
  <path d="M96 374 L256 298 L416 374 L256 450 Z" fill="#9a6b43" stroke="none"/>
  <path d="M136 376 L276 442 M196 346 L336 414 M256 318 L396 384" stroke="#5c3d28" stroke-width="14" fill="none"/>
  <path d="M256 366 C252 300 254 250 256 190" fill="none" stroke-width="30"/><path d="M256 366 C252 300 254 250 256 190" fill="none" stroke="#6f8a3f" stroke-width="14"/>
  <path d="M256 236 C170 236 116 190 112 116 C196 112 250 152 256 236 Z" fill="#8fc14a" stroke-width="14"/>
  <path d="M256 204 C262 118 318 66 404 62 C404 148 346 204 256 204 Z" fill="#a9d65c" stroke-width="14"/>"""),
    "tanah": g("""
  <path d="M60 330 L256 236 L452 330 L256 426 Z" fill="#8fae52" stroke-width="16"/>
  <path d="M60 330 L256 426 L256 474 L60 378 Z" fill="#7a5234" stroke-width="14"/><path d="M452 330 L256 426 L256 474 L452 378 Z" fill="#5c3d28" stroke-width="14"/>
  <rect x="244" y="92" width="24" height="236" fill="#b98a5a" stroke-width="12"/>
  <path d="M136 70 L376 70 L376 190 L136 190 Z" fill="#f3e9d2" stroke-width="16"/>
  <path d="M176 112 L336 112 M176 150 L292 150" stroke="#a83226" stroke-width="18"/>"""),
    "lumbung": g("""
  <path d="M120 214 L392 214 L372 402 L140 402 Z" fill="#b98a5a" stroke-width="16"/>
  <path d="M176 214 L186 402 M256 214 L256 402 M336 214 L326 402" stroke="#8a5a32" stroke-width="10"/>
  <path d="M256 44 L462 226 L50 226 Z" fill="#c4553a" stroke-width="16"/><path d="M256 44 L462 226 L330 226 Z" fill="#9c3d28" stroke="none"/><path d="M256 44 L462 226 L50 226 Z" fill="none" stroke-width="16"/>
  <rect x="212" y="276" width="88" height="126" fill="#5c3d28" stroke-width="12"/>
  <path d="M150 402 L150 462 M362 402 L362 462" stroke-width="34"/><path d="M150 402 L150 460 M362 402 L362 460" stroke="#8a5a32" stroke-width="16"/>"""),
    "traktor": g("""
  <path d="M286 92 L432 92 L432 118 L416 118 L416 260 L300 260 L300 118 L286 118 Z" fill="#d9493a" stroke-width="14"/>
  <rect x="318" y="128" width="80" height="78" fill="#bfe0ea" stroke-width="10"/>
  <path d="M90 224 L306 208 L430 256 L430 340 L90 340 Z" fill="#e8584a" stroke-width="16"/>
  <path d="M112 262 L236 256" stroke="#f3b0a4" stroke-width="14"/>
  <rect x="140" y="118" width="26" height="110" fill="#6b6f76" stroke-width="12"/>""" + wheel(352, 366, 96) + wheel(128, 396, 62)),
    "sabit": g("""
  <path d="M300 456 L196 300" stroke-width="58"/><path d="M300 456 L196 300" stroke="#b98a5a" stroke-width="34"/>
  <path d="M196 300 C70 210 130 50 300 46 C400 46 458 104 462 172 C404 112 330 104 270 142 C206 182 206 246 236 278 Z" fill="#c8d0d6" stroke-width="16"/>
  <path d="M300 62 C390 62 440 110 454 156 C400 104 330 94 268 130 C226 156 206 190 206 224 C180 140 224 74 300 62 Z" fill="#eef3f6" stroke="none"/>"""),
    "air": g("""
  <path d="M256 40 C330 150 400 224 400 316 C400 402 336 468 256 468 C176 468 112 402 112 316 C112 224 182 150 256 40 Z" fill="#4aa3d6" stroke-width="16"/>
  <path d="M168 316 C168 368 204 412 252 416" fill="none" stroke="#c6e9f7" stroke-width="22"/>
  <path d="M256 70 C300 134 340 184 362 232" fill="none" stroke="#83c8ea" stroke-width="14"/>"""),
    "gerobak": g("""
  <path d="M60 190 L388 190 L352 338 L110 338 Z" fill="#b98a5a" stroke-width="16"/>
  <path d="M82 240 L376 240 M96 290 L364 290" stroke="#8a5a32" stroke-width="10"/>
  <path d="M380 212 L476 168" stroke-width="44"/><path d="M380 212 L474 169" stroke="#8a5a32" stroke-width="22"/>
  <circle cx="150" cy="162" r="44" fill="#e2b43c" stroke-width="12"/><circle cx="232" cy="146" r="50" fill="#d9493a" stroke-width="12"/><circle cx="314" cy="164" r="42" fill="#8fc14a" stroke-width="12"/>
  <path d="M74 190 L374 190" stroke-width="18"/>""" + wheel(226, 372, 82)),
    "dapur": g("""
  <path d="M170 116 C150 84 190 70 172 36 M250 116 C230 84 270 70 252 36 M330 116 C310 84 350 70 332 36" fill="none" stroke="#c9bfae" stroke-width="20"/>
  <path d="M52 194 L460 194 C452 304 372 356 256 356 C140 356 60 304 52 194 Z" fill="#5a5f68" stroke-width="16"/>
  <ellipse cx="256" cy="194" rx="204" ry="46" fill="#e0913a" stroke-width="16"/>
  <ellipse cx="190" cy="190" rx="34" ry="14" fill="#f6d27a" stroke="none"/><ellipse cx="306" cy="200" rx="40" ry="14" fill="#a83226" stroke="none"/>
  <path d="M150 440 C130 400 176 396 170 360 C214 384 212 420 200 446 Z M256 456 C228 408 280 400 268 360 C326 392 324 430 306 460 Z M362 440 C342 402 378 398 372 366 C410 388 410 420 400 444 Z" fill="#f08a2c" stroke-width="12"/>"""),
    "semprot": g("""
  <rect x="96" y="170" width="190" height="280" rx="40" fill="#8fc14a" stroke-width="16"/>
  <rect x="150" y="116" width="82" height="58" rx="12" fill="#5a5f68" stroke-width="14"/>
  <path d="M282 390 C380 390 330 220 376 170" fill="none" stroke-width="36"/><path d="M282 390 C380 390 330 220 376 170" fill="none" stroke="#5a5f68" stroke-width="16"/>
  <path d="M352 176 L400 142 L420 172 L372 204 Z" fill="#e2b43c" stroke-width="12"/>
  <g fill="#8fd14a" stroke-width="8"><circle cx="452" cy="110" r="16"/><circle cx="470" cy="164" r="13"/><circle cx="414" cy="84" r="13"/></g>
  <circle cx="190" cy="300" r="54" fill="#f3e9d2" stroke-width="10"/><path d="M168 284 L178 298 M214 284 L204 298 M166 326 C180 312 200 312 216 326" stroke-width="12" fill="none"/>"""),
    "motor": g("""
  <path d="M140 268 L232 190 L330 190 L372 268 L300 330 L200 330 Z" fill="#d9493a" stroke-width="16"/>
  <path d="M112 208 C160 176 220 186 246 212 L230 240 L128 240 Z" fill="#3b3a40" stroke-width="14"/>
  <path d="M330 190 L300 110 L352 92" fill="none" stroke-width="34"/><path d="M330 190 L300 110 L350 93" fill="none" stroke="#8b9097" stroke-width="14"/>
  <path d="M330 190 L398 340" stroke-width="34"/><path d="M330 190 L398 340" stroke="#8b9097" stroke-width="14"/>
  <circle cx="352" cy="172" r="24" fill="#f6e6a8" stroke-width="12"/>""" + wheel(118, 360, 78, "#c3cad0") + wheel(398, 360, 78, "#c3cad0")),
    "pikap": g("""
  <path d="M40 228 L262 228 L262 344 L40 344 Z" fill="#b98a5a" stroke-width="16"/><path d="M50 268 L252 268 M50 306 L252 306" stroke="#8a5a32" stroke-width="10"/>
  <path d="M262 150 L384 150 L452 250 L474 262 L474 354 L262 354 Z" fill="#d9493a" stroke-width="16"/>
  <path d="M296 178 L370 178 L416 250 L296 250 Z" fill="#bfe0ea" stroke-width="12"/>
  <circle cx="96" cy="200" r="38" fill="#8fc14a" stroke-width="12"/><circle cx="162" cy="188" r="44" fill="#e2b43c" stroke-width="12"/><circle cx="222" cy="204" r="34" fill="#8fc14a" stroke-width="12"/>
  <path d="M46 228 L258 228" stroke-width="18"/>""" + wheel(136, 372, 56, "#c3cad0") + wheel(380, 372, 56, "#c3cad0")),
    "mandor": g("""
  <path d="M96 470 C100 380 170 344 256 344 C342 344 412 380 416 470 Z" fill="#3f6f9a" stroke-width="16"/>
  <circle cx="256" cy="246" r="112" fill="#d99a68" stroke-width="16"/>
  <path d="M36 204 C100 90 180 50 256 44 C332 50 412 90 476 204 C400 232 112 232 36 204 Z" fill="#e2c078" stroke-width="16"/>
  <path d="M256 56 L150 212 M256 56 L362 212 M256 56 L256 220" stroke="#b98a4a" stroke-width="10"/>
  <circle cx="214" cy="256" r="12" fill="#2b2118" stroke="none"/><circle cx="298" cy="256" r="12" fill="#2b2118" stroke="none"/>
  <path d="M196 300 C226 282 244 296 256 296 C268 296 286 282 316 300" stroke-width="20" fill="none"/>"""),
}


def main() -> None:
    (OUT / "svg").mkdir(parents=True, exist_ok=True)
    rows = (len(ICONS) + 6) // 7
    sheet = Image.new("RGBA", (7 * 220, rows * 290), (243, 233, 210, 255))
    draw = ImageDraw.Draw(sheet)
    for i, (slot, code) in enumerate(ICONS.items()):
        (OUT / "svg" / f"{slot}.svg").write_text(code, encoding="utf-8")
        big = render(code, 512)
        big.save(OUT / f"{slot}.png")
        x, y = (i % 7) * 220 + 10, (i // 7) * 290
        sheet.alpha_composite(big.resize((200, 200), Image.LANCZOS), (x, y + 8))
        sheet.alpha_composite(big.resize((40, 40), Image.LANCZOS), (x + 20, y + 216))
        sheet.alpha_composite(big.resize((24, 24), Image.LANCZOS), (x + 90, y + 224))
        draw.text((x + 4, y + 268), slot, fill=INK)
    sheet.convert("RGB").save(OUT / "contact_farm.jpg", quality=85)
    print(f"{len(ICONS)} icons in {OUT}")


if __name__ == "__main__":
    main()
