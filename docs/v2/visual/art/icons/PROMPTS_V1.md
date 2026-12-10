# Icon prompts v1 (AI generate, then `tools/icon_redraw.py`)

Written 2026-12-11 for the 27 `IconMap.luau` slots. Generate one image per slot, save it as
`docs/v2/visual/art/icons/raw_v1/<slot>.png` (for example `crop_padi.png`), then run the redraw
script. Whether an icon ships is the designer's call.

## How to use

1. Paste the **style block** first, then one **subject line** from the table.
2. Ask for one image at a time, square. If the tool lets you, use a 1:1 ratio.
3. Keep the magenta background exactly: the redraw script keys it out. Do not ask for transparency.
4. Reject an image that has text, letters, numbers, a frame, a shadow on the ground or more than
   one object.

## Style block (same for every icon)

```text
Game icon for a cozy Indonesian village farming game. Cartoonish realism: chunky, rounded,
slightly exaggerated shapes with real material texture (woven bamboo, matte leaves, glossy
fruit skin), soft warm golden-hour light from the upper left, gentle cel-style shading with
2-3 tones per colour, thick dark brown outline around the whole object (#2b2118). Warm earthy
palette: cream #f3e9d2, leaf green #6f8a3f, rice green #9bb25a, turmeric gold #c99a2e, roof red
#a8452f, deep red #a83226, bamboo tan #b98a5a, indigo #3b4f6b, purple #7652a8. One single object,
centred, filling about 75% of the frame, three-quarter view, readable at 48 pixels. Flat solid
magenta background #FF00FF, no gradient, no floor, no cast shadow. No text, no letters, no
numbers, no logo, no border, no frame, no watermark.
```

## Subject lines

| Slot | Subject line |
|---|---|
| `crop_padi` | A bundled sheaf of ripe golden rice stalks tied with a bamboo strip, drooping grain heads. |
| `crop_singkong` | Two fresh cassava roots with brown bark-like skin, one cut open showing white flesh, a few green leaves at the top. |
| `crop_jagung` | One ear of corn with the green husk peeled back, bright yellow kernels. |
| `crop_bawang` | A small cluster of three red shallots (bawang merah) with papery purple-red skin and dry tops. |
| `crop_cabai` | Three glossy red bird's eye chillies with green stems, crossed. |
| `crop_tembakau` | A bundle of large dried golden-brown tobacco leaves tied at the stem. |
| `crop_kopi` | A small branch with ripe red coffee cherries and two glossy dark green leaves. |
| `crop_tebu` | Three short sugarcane stalks with visible joints, green-purple, leaves at the top. |
| `crop_kakao` | One ripe yellow-orange cacao pod, one half cut open showing white beans. |
| `crop_cengkeh` | A sprig of clove buds, red-pink fresh buds and a few dried brown cloves. |
| `crop_durian` | One spiky green-brown durian, a slice opened showing creamy yellow flesh. |
| `crop_sawit` | A bunch of oil palm fruit, dark red-orange fruits packed in a spiky bunch. |
| `cash` | A small stack of folded Indonesian-style paper banknotes in cream and red, tied with a rubber band, no readable text. |
| `currency_rupiah` | A single round gold coin with a simple rice-stalk emblem embossed, no letters. |
| `tier_biasa` | A plain woven bamboo basket (bakul), empty, simple. |
| `tier_bagus` | A woven bamboo basket with a fresh green leaf tucked in front and a soft shine. |
| `tier_super` | A deep indigo-blue ribbon rosette with a double ring, a small star in the centre. |
| `tier_langka` | A purple gemstone, cut, with small sparkles around it. |
| `tier_sultan` | A golden crown-like batik-patterned headpiece (blangkon style) with a gold shine and sparkles. |
| `phone` | A chunky old candybar mobile phone with a dark blue screen glowing, cream body. |
| `garden` | A small green seedling sprouting from a mound of brown soil, with a tiny wooden stake. |
| `debt` | A cream paper bill with a red stamp mark and a small clock, curled at the corner, no readable text. |
| `quest` | A rolled paper task list with a bamboo pin and a green tick mark, no readable text. |
| `cheat` | A small brown paper envelope (amplop) with a red seal, slightly open, sneaky look. |
| `hat` | A woven conical rice farmer's hat (caping) in bamboo tan. |
| `shop` | A small wooden market stall (lapak) with a red-and-cream striped awning and seed sacks. |
| `trophy` | A golden trophy cup with a rice-stalk wreath around the base. |

## After generating

```powershell
python tools/icon_redraw.py
```

```powershell
python tools/icon_audit.py --root docs/v2/visual/art/icons/render_v1
```

Look at `render_v1/contact_v1.png`. Redo any slot that fails the audit or does not read at 48 px.
Upload only after the designer says yes (`tools/icon_upload.py`, see its header).
