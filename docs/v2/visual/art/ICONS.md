# Icons: how they are made

**Rule (owner, 2026-12-25): an icon is never invented in code.** No hand-written SVG, no PIL shapes, no letters in a chip as a final
look. The 27 icons the owner calls perfect (crops, money, tiers, phone tabs) all went this way, and every new one does too:

1. **Prompt.** The agent writes the prompt: the style block below, word for word, plus one line per icon. Up to 12 icons on one sheet, 4 across and
   3 down.
2. **Gemini.** The owner generates the sheet and saves it as `docs/v2/visual/art/icons/raw_<batch>/sheet1.png`. The agent lists it
   under "Menunggu owner" in `docs/WORKFLOWS.md` and goes on with other work; it does not draw its own. Until then the slot shows an existing
   icon that comes near.
3. **Cut:** list the slots in `BATCHES` of `tools/icon_redraw.py`, then `python tools/icon_redraw.py --batch <batch>`.
4. **Redraw** on the game palette with one ink outline: `python tools/icon_vectorize.py --batch <batch>`. The SVGs can be edited by hand in
   Inkscape or Figma; `--from-svg` keeps those edits.
5. **Small corrections** per icon as a recipe: `python tools/icon_tweaks.py --batch <batch>`.
6. **Look** at the contact sheet, beside the old icons and at 48 px. The owner says yes.
7. **Upload:** `python tools/icon_upload.py --dir final_<batch> --tag <batch>`, IDs into `src/shared/IconMap.luau`, one row each in
   `ASSET_MANIFEST.md`.

Exceptions that already ship and may stay: eleven small signs of 2026-12-11 (`tools/icon_draw.py`: sack, siren, camera and so on).
**Placeholders, to be replaced by batch v4:** everything from `tools/icon_draw_farm.py` and `tools/icon_draw_bag.py` (2026-12-25). An agent drew
those in code without asking.

## The same goes for a new screen

The Toko was not coded from the head either (2026-12-11 and 12): several HTML mockups at phone size, a blind test between them, the owner's
pick (`git show 6ef27f5e:docs/v2/visual/mockups/menu_v9_1_toko.html`), and only then `UI/Kit` parts with the colours of `Visuals.kit`. A
new window or a new look for one: mockups first, the owner picks, then the code.

## Style block (the same for every icon)

For a sheet, put this line in front: *"One image with a grid of 12 separate icons, 4 columns and 3 rows, evenly spaced, none touching, on one
flat magenta background."*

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

Reject a sheet with text, letters, frames, ground shadows or objects that touch.

## Batch v4: waiting for the owner

**sheet1.png**

```text
Row 1, left to right: a grey-green tilapia fish; a red tilapia fish; a tall olive-yellow gourami fish; a sleek blue-grey pangasius catfish.
Row 2, left to right: a white koi with orange and black patches; a golden arowana with big shiny scales; a dark catfish with long whiskers; a brown-yellow rice-field eel, curled in an S.
Row 3, left to right: an aluminium cooking pot with lid and red knob; a blue plastic bucket with a wire handle; a small table fan with blue blades; an old red electric flat iron.
```

**sheet2.png**

```text
Row 1, left to right: a wide woven conical farmer's hat (caping), seen from the front; a black velvet Indonesian peci cap; a Javanese blangkon in brown batik cloth; a scuffed yellow hard hat.
Row 2, left to right: a gold crown with red and blue stones; a pair of black sunglasses; a cheap cream campaign T-shirt with a red portrait circle, no letters; a purple batik shirt with gold kawung pattern.
Row 3, left to right: a navy official's suit jacket with white shirt and red tie; a folded green plaid sarong; a green old-style bicycle, side view; an open human hand, palm forward.
```

**sheet3.png**

```text
Row 1, left to right: one young rice plant in a square of wet soil; a block of land with grass on top and a small wooden sign without text; a small wooden rice barn on stilts with a red tiled roof; a small red hand tractor.
Row 2, left to right: a sickle with a wooden handle; a blue water drop above a small bamboo pipe; a wooden hand cart with two wheels; a clay stove with a steaming pot.
Row 3, left to right: a green knapsack sprayer; a red Indonesian underbone motorbike, side view; a small red pickup truck with an empty bed, three-quarter view; the head and shoulders of a smiling moustached foreman in a caping.
```

## Batch v1 (2026-12-11, shipped): the subject lines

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
