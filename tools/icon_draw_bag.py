"""Icons of what lies in the bag: fish, prizes, clothes. Drawn like tools/icon_draw_farm.py.

    python tools/icon_draw_bag.py       # writes docs/v2/visual/art/icons/drawn_v3/ with a contact sheet
"""

from pathlib import Path

from PIL import Image, ImageDraw

from icon_draw import render
from icon_draw_farm import g

OUT = Path(__file__).resolve().parent.parent / "docs" / "v2" / "visual" / "art" / "icons" / "drawn_v3"


def fish(body, belly, fin, extra="", tall=0):
    return g(f"""
  <path d="M364 256 L470 {170 - tall} C452 226 452 286 470 {342 + tall} Z" fill="{fin}" stroke-width="14"/>
  <path d="M200 {140 - tall} C250 {84 - tall} 326 {86 - tall} 350 {124 - tall // 2} L316 176 Z" fill="{fin}" stroke-width="12"/>
  <path d="M42 262 C92 {150 - tall} 262 {116 - tall} 392 256 C262 {396 + tall} 92 {372 + tall} 42 262 Z" fill="{body}" stroke-width="16"/>
  <path d="M60 282 C130 {376 + tall} 270 {376 + tall} 380 268 C270 330 140 330 60 282 Z" fill="{belly}" stroke="none"/>
  {extra}
  <path d="M176 176 C206 226 206 296 176 344" fill="none" stroke-width="12"/>
  <circle cx="116" cy="238" r="24" fill="#fffaf0" stroke-width="10"/><circle cx="112" cy="240" r="9" fill="#2b2118" stroke="none"/>""")


SPOT = '<g stroke="none">{}</g>'
ICONS = {
    "ikan_mujair": fish("#7d8a86", "#cfd6cf", "#5d6a68"),
    "ikan_nila": fish("#e0655a", "#f7cfc4", "#b8433c"),
    "ikan_gurame": fish("#a8a24a", "#e7e0a6", "#7c7832", tall=26),
    "ikan_patin": fish("#8fa9bf", "#eef3f6", "#5f7f99"),
    "ikan_koi": fish("#f6f1e6", "#ffffff", "#f3e2cc", SPOT.format('<path d="M210 156 C260 150 300 180 290 226 C250 240 214 210 210 156 Z" fill="#e8622a"/><path d="M96 190 C130 160 170 168 166 206 C140 222 110 220 96 190 Z" fill="#e8622a"/><path d="M300 262 C330 244 362 250 368 262 C346 290 316 296 300 262 Z" fill="#2b2118"/>')),
    "ikan_arwana": fish("#e2a92e", "#fbe6a2", "#c4801c", '<path d="M230 170 L250 200 L230 230 M270 168 L290 200 L270 232 M310 190 L326 214 L310 240" fill="none" stroke="#a86a12" stroke-width="10"/>'),
    "ikan_lele": g("""
  <path d="M350 250 C420 210 456 190 470 170 C474 240 474 290 470 330 C450 312 410 290 350 278 Z" fill="#4a4a55" stroke-width="14"/>
  <path d="M40 262 C70 190 170 176 260 200 C330 218 380 244 392 262 C360 300 270 330 170 330 C90 330 52 300 40 262 Z" fill="#62626e" stroke-width="16"/>
  <path d="M60 290 C110 330 240 330 330 292 C240 306 130 306 60 290 Z" fill="#c9c4bc" stroke="none"/>
  <path d="M56 246 C20 210 24 170 44 150 M64 284 C24 306 20 350 40 376 M90 214 C74 170 90 140 112 128" fill="none" stroke-width="12"/>
  <circle cx="112" cy="244" r="18" fill="#fffaf0" stroke-width="9"/><circle cx="110" cy="246" r="7" fill="#2b2118" stroke="none"/>"""),
    "ikan_belut": g("""
  <path d="M70 380 C40 250 150 250 200 320 C250 390 330 390 340 300 C350 210 290 180 330 120 C350 90 400 90 430 120" fill="none" stroke-width="76"/>
  <path d="M70 380 C40 250 150 250 200 320 C250 390 330 390 340 300 C350 210 290 180 330 120 C350 90 400 90 430 120" fill="none" stroke="#7a6a3a" stroke-width="50"/>
  <path d="M82 370 C62 280 146 276 190 336 C250 412 340 404 354 306" fill="none" stroke="#cbb878" stroke-width="12"/>
  <circle cx="416" cy="112" r="12" fill="#fffaf0" stroke-width="7"/>"""),
    "hadiah_panci": g("""
  <path d="M60 214 L22 214 L22 250 L66 250 M452 214 L490 214 L490 250 L446 250" fill="none" stroke-width="22"/>
  <path d="M76 190 L436 190 L420 410 C418 432 402 446 380 446 L132 446 C110 446 94 432 92 410 Z" fill="#b9c2c9" stroke-width="16"/>
  <path d="M116 220 L126 400" stroke="#eef3f6" stroke-width="20"/>
  <path d="M62 190 C70 130 160 104 256 104 C352 104 442 130 450 190 Z" fill="#d6dde2" stroke-width="16"/><circle cx="256" cy="88" r="24" fill="#d9493a" stroke-width="14"/>"""),
    "hadiah_ember": g("""
  <path d="M100 176 C110 40 402 40 412 176" fill="none" stroke-width="22"/><path d="M100 176 C110 40 402 40 412 176" fill="none" stroke="#c9d0d6" stroke-width="8"/>
  <path d="M84 176 L428 176 L388 462 L124 462 Z" fill="#3f8fd0" stroke-width="16"/><path d="M130 210 L156 430" stroke="#a6d3f2" stroke-width="20"/>
  <ellipse cx="256" cy="176" rx="172" ry="36" fill="#2f6f9f" stroke-width="16"/>"""),
    "hadiah_kipas": g("""
  <path d="M236 330 L276 330 L282 430 L230 430 Z" fill="#8b9097" stroke-width="12"/><path d="M150 474 C150 430 362 430 362 474 Z" fill="#f3e9d2" stroke-width="14"/>
  <circle cx="256" cy="196" r="156" fill="#dff0f4" stroke-width="16"/>
  <g fill="#3f8fd0" stroke-width="10"><path d="M256 196 C230 120 262 70 312 76 C326 130 300 176 256 196 Z"/><path d="M256 196 C334 206 368 252 344 296 C288 296 256 254 256 196 Z"/><path d="M256 196 C206 254 146 254 132 210 C168 166 220 164 256 196 Z"/></g>
  <circle cx="256" cy="196" r="24" fill="#e2b43c" stroke-width="12"/>"""),
    "hadiah_setrika": g("""
  <path d="M40 390 C60 270 170 214 330 214 L452 214 L472 390 Z" fill="#d9493a" stroke-width="16"/>
  <path d="M30 390 L482 390 L482 428 L30 428 Z" fill="#c8d0d6" stroke-width="16"/>
  <path d="M190 226 C190 110 250 90 330 90 L420 90 C446 90 452 110 446 130 L420 214" fill="none" stroke-width="54"/><path d="M190 226 C190 110 250 90 330 90 L420 90 C446 90 452 110 446 130 L420 214" fill="none" stroke="#3b3a40" stroke-width="28"/>
  <circle cx="300" cy="306" r="30" fill="#f3e9d2" stroke-width="12"/>"""),
    "hadiah_sepeda": g("""
  <circle cx="120" cy="336" r="94" fill="none" stroke-width="26"/><circle cx="392" cy="336" r="94" fill="none" stroke-width="26"/><circle cx="120" cy="336" r="94" fill="none" stroke="#c8d0d6" stroke-width="6"/><circle cx="392" cy="336" r="94" fill="none" stroke="#c8d0d6" stroke-width="6"/>
  <path d="M120 336 L196 190 L336 190 L248 336 Z M196 190 L248 336 M336 190 L392 336 M336 190 L318 130 L372 116" fill="none" stroke-width="34"/><path d="M120 336 L196 190 L336 190 L248 336 Z M196 190 L248 336 M336 190 L392 336 M336 190 L318 130 L372 116" fill="none" stroke="#2f9a5a" stroke-width="14"/>
  <path d="M150 168 L236 168" stroke-width="34"/><circle cx="248" cy="336" r="20" fill="#e2b43c" stroke-width="10"/>"""),
    "baju_caping": g("""
  <path d="M20 360 C110 250 190 130 256 90 C322 130 402 250 492 360 C400 410 112 410 20 360 Z" fill="#e2c078" stroke-width="16"/>
  <path d="M256 98 L120 382 M256 98 L200 394 M256 98 L312 394 M256 98 L392 382 M96 300 C190 340 322 340 416 300 M160 214 C220 240 292 240 352 214" fill="none" stroke="#b98a4a" stroke-width="10"/>"""),
    "baju_peci": g("""
  <path d="M96 190 C150 120 362 120 416 190 L430 360 C360 400 152 400 82 360 Z" fill="#26262c" stroke-width="16"/>
  <path d="M96 190 C160 236 352 236 416 190" fill="none" stroke="#55555f" stroke-width="12"/><path d="M130 240 L122 340" stroke="#55555f" stroke-width="16"/>"""),
    "baju_blangkon": g("""
  <path d="M70 330 C70 190 170 120 256 120 C342 120 442 190 442 330 C360 370 152 370 70 330 Z" fill="#6b3f22" stroke-width="16"/>
  <path d="M96 250 C180 210 332 210 416 250 M150 170 C210 200 302 200 362 170" fill="none" stroke="#e2b43c" stroke-width="12"/>
  <path d="M70 330 C152 290 360 290 442 330 L436 380 C360 416 152 416 76 380 Z" fill="#4a2a16" stroke-width="16"/><circle cx="256" cy="348" r="18" fill="#e2b43c" stroke-width="8"/>"""),
    "baju_proyek": g("""
  <path d="M84 330 C84 190 160 116 256 116 C352 116 428 190 428 330 Z" fill="#f2c230" stroke-width="16"/>
  <path d="M220 122 L220 320 M292 122 L292 320" stroke="#c9961a" stroke-width="16"/><path d="M40 330 L472 330 C480 380 420 392 256 392 C92 392 32 380 40 330 Z" fill="#f7d768" stroke-width="16"/>
  <path d="M130 260 C140 210 164 180 190 164" fill="none" stroke="#fff2b8" stroke-width="18"/>"""),
    "baju_mahkota": g("""
  <path d="M70 400 L50 160 L160 260 L256 110 L352 260 L462 160 L442 400 Z" fill="#f2c230" stroke-width="18"/>
  <path d="M76 350 L436 350" stroke="#c9961a" stroke-width="16"/><circle cx="256" cy="110" r="24" fill="#d9493a" stroke-width="12"/><circle cx="50" cy="160" r="20" fill="#3f8fd0" stroke-width="12"/><circle cx="462" cy="160" r="20" fill="#3f8fd0" stroke-width="12"/><circle cx="256" cy="304" r="22" fill="#2f9a5a" stroke-width="10"/>"""),
    "baju_kacamata": g("""
  <path d="M30 200 L482 200" stroke-width="30"/>
  <path d="M50 200 L230 200 C236 300 196 340 140 340 C84 340 44 300 50 200 Z M282 200 L462 200 C468 300 428 340 372 340 C316 340 276 300 282 200 Z" fill="#26262c" stroke-width="16"/>
  <path d="M90 230 L130 230 M322 230 L362 230" stroke="#8fa9bf" stroke-width="18"/>"""),
    "baju_batik": g("""
  <path d="M170 70 L342 70 L470 150 L426 250 L380 226 L380 456 L132 456 L132 226 L86 250 L42 150 Z" fill="#6a3f8a" stroke-width="16"/>
  <path d="M200 70 L256 140 L312 70" fill="#f3e9d2" stroke-width="12"/><g fill="none" stroke="#f2c230" stroke-width="10"><circle cx="190" cy="230" r="24"/><circle cx="322" cy="230" r="24"/><circle cx="190" cy="330" r="24"/><circle cx="322" cy="330" r="24"/><circle cx="190" cy="420" r="16"/><circle cx="322" cy="420" r="16"/><path d="M256 150 L256 450"/></g>"""),
    "baju_kaos": g("""
  <path d="M170 70 L342 70 L470 150 L426 250 L380 226 L380 456 L132 456 L132 226 L86 250 L42 150 Z" fill="#f6f1e6" stroke-width="16"/>
  <path d="M190 70 C200 120 312 120 322 70" fill="none" stroke-width="12"/><circle cx="256" cy="250" r="56" fill="#d9493a" stroke-width="12"/><circle cx="256" cy="238" r="20" fill="#f6d6b4" stroke-width="8"/><path d="M220 288 C230 262 282 262 292 288" fill="#2b2118" stroke-width="6"/><path d="M180 360 L332 360 M204 396 L308 396" stroke="#d9493a" stroke-width="18"/>"""),
    "baju_jas": g("""
  <path d="M170 70 L342 70 L470 150 L440 456 L72 456 L42 150 Z" fill="#33384a" stroke-width="16"/>
  <path d="M196 70 L256 210 L316 70 Z" fill="#fffaf0" stroke-width="12"/><path d="M256 96 L236 130 L256 214 L276 130 Z" fill="#d9493a" stroke-width="8"/>
  <path d="M170 70 L140 170 L256 300 L372 170 L342 70" fill="none" stroke="#5a6178" stroke-width="16"/><circle cx="256" cy="340" r="12" fill="#e2b43c" stroke-width="6"/><circle cx="256" cy="396" r="12" fill="#e2b43c" stroke-width="6"/>"""),
    "baju_sarung": g("""
  <path d="M130 90 L382 90 L410 450 L102 450 Z" fill="#2f7a5a" stroke-width="16"/>
  <path d="M170 98 L156 444 M226 98 L220 444 M286 98 L292 444 M342 98 L356 444 M124 170 L388 170 M118 250 L394 250 M112 330 L400 330 M106 400 L406 400" stroke="#f2e6b8" stroke-width="9"/>
  <path d="M130 90 L382 90 L386 140 L126 140 Z" fill="#1f5a40" stroke-width="14"/>"""),
    "tangan": g("""
  <path d="M150 300 L150 150 C150 116 198 116 198 150 L198 90 C198 54 246 54 246 90 L246 80 C246 46 294 46 294 82 L294 104 C294 72 340 72 340 106 L340 250 L372 214 C396 188 432 214 412 246 L340 380 C320 430 290 460 240 460 C180 460 150 420 150 360 Z" fill="#e8b88a" stroke-width="16"/>
  <path d="M198 150 L198 250 M246 90 L246 240 M294 104 L294 250" stroke-width="10"/>"""),
}


def main() -> None:
    (OUT / "svg").mkdir(parents=True, exist_ok=True)
    rows = (len(ICONS) + 7) // 8
    sheet = Image.new("RGBA", (8 * 170, rows * 200), (60, 50, 42, 255))
    draw = ImageDraw.Draw(sheet)
    for i, (slot, code) in enumerate(ICONS.items()):
        (OUT / "svg" / f"{slot}.svg").write_text(code, encoding="utf-8")
        big = render(code, 512)
        big.save(OUT / f"{slot}.png")
        x, y = (i % 8) * 170 + 10, (i // 8) * 200
        sheet.alpha_composite(big.resize((150, 150), Image.LANCZOS), (x, y + 8))
        draw.text((x + 4, y + 176), slot, fill="#f3e9d2")
    sheet.convert("RGB").save(OUT / "contact_bag.jpg", quality=85)
    print(f"{len(ICONS)} icons in {OUT}")


if __name__ == "__main__":
    main()
