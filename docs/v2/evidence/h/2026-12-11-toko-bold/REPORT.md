# Toko "Pasar Pagi + bold", 2026-12-11

Status: `SEEN-IN-STUDIO` (Play, desktop 1365x768 and iPhone 14 landscape 749x389; place 132087524375529,
Rojo synced). Mockup: `docs/v2/visual/mockups/toko_bold_v4.html` (rendered: `mockup_toko_bold_v4.png`).

## Shots

| File | What |
|---|---|
| `desktop_toko_bibit.jpg` | Toko, Bibit sub-tab: dark top strip, rail, wood sign, sticker cards |
| `desktop_toko_bibit_bottom.jpg` | locked cards (rank Juragan) and the Bu Warung bubble |
| `desktop_toko_alat.jpg` | Alat sub-tab: Kit rows on a paper sheet over the green field |
| `phone_kebun.jpg` | landscape phone, Kebun tab with the bold chrome |
| `phone_toko_bibit.jpg` | landscape phone, Toko Bibit cards |

## Built

- **Tokens:** `Visuals.kit.bold`. The palette is untouched.
- **Components:** `UI/Kit.luau` gained `boldButton`, `stickerCard`, `pricePill`, `coin`, `woodSign`,
  `capsules`, `speech` and `outlined`.
- **Chrome** (all five tabs): a dark strip with the money pill (gold ring), clock, Sus meter with the
  raid mark at 80, and the settings gear. Below it, a green field.
- **Rail:** cream tiles, 60 px (54 on phone). The active tile is yellow, scaled 1.1 and haloed. Tugas
  has a red count badge and Curang is genteng.
- **Header row:** a tilted wood sign with outlined text and a red X.
- **Toko content:** Bibit / Alat / Dekor capsules.
- **Bibit cards:** tilt -2..+2°, a white ring with a 7 px hard shadow, a tinted icon circle, the name in
  the display font, a status line, a dark price pill with a coin, and a 3D button (3 px border, 5 px
  shadow).
- **Bu Warung:** a bubble whose line comes from `Strings` (`id` + `en`).
- **Other tabs:** their content sits on a paper sheet; only the colours of the chrome changed.

## Deviations from the mockup (designer to confirm)

- **No "Bibit gelap" card (Sus +12).** The game has no illegal seed, and MASTER_PLAN §4 forbids new
  gameplay before Gate 1. The red risky button style exists (`Kit.boldButton("risky")`) for when it does.
- **Cabai "AMBIL" in yellow is not used.** Buying seeds is money out, and the mockup's own rule says
  yellow means money or reward in, so every buyable seed is green BELI. A rising price shows as a warm
  card with a red "+N%" badge and "harga naik!" (the mockup's "x2").
- **"Hari 12" is not shown.** No day counter exists, so the strip shows the clock from
  `Lighting.ClockTime` ("Pukul 16.12").
- **Locked cards use a solid grey outline.** UIStroke cannot draw dashes.
- **The green dot pattern is not drawn.** The field is plain `#7a9a45`.
- **Fonts:** Bowlby One is not a Roblox font, so display text uses LuckiestGuy (the game's display face).
  Baloo 2 maps to Nunito ExtraBold.
- **The per-card "All N" bulk buy is gone.** BELI buys one seed.
- **Contrast:** captions are `#5b4a38` and alerts `#b3341a` on white/cream (both above 4.5:1). Risky
  button text is ink, not white, because white on `#ff4b3a` is about 3.3:1.

Tests: `lune run tests/run.luau` 3321 passed; stylua on `Kit.luau`, `Phone.luau` and the two touched
specs. **Correction:** at 122ab20 and f10f20a `selene src` was not clean. It gave 1 warning (`pad`
shadowed at `Phone.luau:1304`). This was fixed in the follow-up commit, and `selene src` now gives 0 errors and 0 warnings.

## Button colours unified (designer decision A, 2026-12-11)

`Visuals.kit.buttons` now holds the bold values for every tab, with the D-UI3 meanings unchanged:

- primary (buy) `#8fd13a`
- reward (money in) `#ffd23f`
- risky `#ff4b3a`
- secondary cream
- disabled and locked grey

`Kit.boldButton` reads the same table, so no meaning has a second colour. Other values that follow:

- Row stripes and the Kebun price-trend chips use the same colours.
- The "need more cash" lines use the alert ink `#b3341a`.

`SEEN-IN-STUDIO`: `desktop_tugas_unified.jpg` (yellow Claim, grey unready Claim) and
`desktop_uang_unified.jpg` (red Borrow).

## Audit fixes (design session, 2026-12-11)

- **Selene warning:** `Phone.luau` had a `pad` shadowing warning. The variable is renamed to
  `sheetPadding`, and `selene src` now reports 0 errors and 0 warnings.
- **Cyan selection box:** Roblox drew its default cyan box on the selected button (the X, which
  NavBridge selects when the panel opens). Every Kit button, the capsules, the rail tiles and the
  settings gear now use one shared invisible `SelectionImageObject` (`Kit.plainSelection`).
  `desktop_toko_bibit_noselection.jpg` shows the X without the box, and in Play the X is still the
  selected object.
- **Noted for phase 4 (HUD), not fixed here:**
  - "Time 16.12" floats small in the middle of the top strip.
  - On landscape phones the old HUD chips peek out left and right of the panel.
