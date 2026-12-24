# Juragan Desa: status

**Updated:** 2026-12-24 · suite 2,306 passing · selene 0/0/0

This is the only record of project state: replace lines, do not append history. Tasks per person are on the
[GitHub board](https://github.com/miralami/gag-indo/projects).

## What works

- **Core game (v2 M0 to M2):** 12 crops, rarity tiers, traits, Almanak, seasons, seed shop, Pasar supply and
  demand, tools, gudang, buruh tani, the Sus / raid / bribe / Pos Ronda / Lapor loop, BayarLater, save schema
  v4, F2 admin panel. Covered by specs.
- **Designer map:** Play runs on `JuraganMap`; `Greybox` is only the fallback for a place without a tagged map.
  The map exists only in the cloud dev place (132087524375529); the local `.rbxl` is an old one without it.
  Prompts, NPCs, plots and raid cameras `SEEN-IN-STUDIO` 2026-12-10.
- **Map "option D", stage 1 (2026-12-24):** channels, rice, roads, ten 76 x 76 plots and a shelter by every gate, `SEEN-IN-STUDIO`
  (`docs/v2/evidence/2026-12-24-denah-d-tahap1/`). The plan is `tools/studio/village_plan_d.luau`, generated from the approved drawing by
  `python tools/studio/village_plan_d.py`; the builder is `village_build.luau`. The hubs and the 17 houses did not move. To go back to
  map v2, build `village_plan.luau` with road model 120685212822413. Do not rerun `map_layout_v1` or `village_tidy`.
  The map is in the Team Create place; the last saved version, 669, is still the old map.
- **Rank-up and crisp text (2026-12-23):** first sale at 0:46 on foot; Petani needs Rp 750 (D24), reached at 5:02 by a fast bot; no smeared outlines left, one full tile
  label at a time. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-23-crisp-text/`. The dev place is saved as version 669, not published.
- **First session:** the full beat sheet and timings `SEEN-IN-STUDIO` on map v1.1, desktop and phone size.
- **Icons and audio:** 27 icons, the HUD icons and all 24 sounds are uploaded, approved and seen loading.
- **New light look (D29, 2026-12-24):** warmer day, slightly darker maghrib, darker night, tighter lamp pools. `LUNE-ONLY`: the look was approved from
  override previews in Play at one spot; the synced scripts, rain, dawn and phone size are not yet seen.
- **Cloud colour by hour and rain (2026-12-24):** clouds were left white and glowed as pale sheets on a rainy night. `LUNE-ONLY`: the night-rain
  colour was previewed in Play by override; other hours are not seen.
- **Day and night (D19, 2026-12-24):** 24-minute day from 16:00, lamps, torches and windows at dusk, crickets at night, visible rain, weather in six-minute
  spells. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-siang-malam/`. Off switch: `DayCycle.ENABLED`. The adzan is not wired: it needs its on/off setting.
- **Raid choice opens when the police are near the plot** (owner, 2026-12-24); until then a strip says they are coming. `SEEN-IN-STUDIO`.
- **Village football (2026-12-24):** run into the ball on the field to kick it; it bounces, the goals have posts and a net, and 1.2 s after leaving the
  chalk lines it drops back over the centre spot. `LUNE-ONLY`; the physics and the feel are not yet seen in Play. Numbers and off switch: `src/shared/Football.luau`.
- **UBENGKEL, the motorbike workshop (2026-12-24, beyond MVP):** scenery on the ground the option D plan keeps for "Bengkel motor" (-300, -105), built from parts when
  Play starts, with a copy of the map's motor bebek on the lift. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-ubengkel/`. `UNVERIFIED`: walking in, phone size, night.
  Parts, place and off switch: `src/shared/Bengkel.luau`. No function yet.
- **Kentongan and seats (2026-12-24, beyond MVP):** hit the pos ronda's kentongan (E) and everybody nearby hears it; sit (F, jump to get up) on 126 places:
  benches, stools, bus shelters, porches, and cross-legged on lesehan. A raid makes you stand up. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-kentongan-duduk/`.
  `UNVERIFIED`: the knock by ear, a real phone, two players. Places and off switches: `src/shared/Kentongan.luau`, `src/shared/Duduk.luau`.
- **Drying floor (BEYOND MVP):** from Petani on, harvest dries in the yard in daylight without rain and sells for x1.25. `SEEN-IN-STUDIO`. Off switch:
  `Config/Jemuran`. Save schema v4.
- **Walking chickens (2026-12-24):** the chickens placed in the map walk near their spot and peck, chicks follow the hen, on the client only.
  `LUNE-ONLY`, not yet seen in Play. Off switch: `ChickenWalk.ENABLED`. Swinging legs need `assets/ayam_jalan/ayam_jalan.glb` imported into
  `ReplicatedStorage` once (`UNVERIFIED`); until then the chickens only hop and waddle.
  A rooster within 40 studs of the player crows (`UNVERIFIED`; `Config/Audio`, `rooster`).
- **LookDev removed:** the candidate registry, its unused data maps and the old Studio review scripts are
  gone (`LUNE-ONLY`; world, water, sky and sounds not re-checked in Play). `LookDevAssetLoader` and
  `AssetBlocklist` stay.
- **UI redesign (D20):** phases 1 to 4 `SEEN-IN-STUDIO` (5-tab phone panel, Toko, HUD).

## In progress: big plots (owner, 2026-12-24)

Code and models are done (`LUNE-ONLY`); **the dev place still has the old map**, so until the install below a Play shows the new garden on the old
76 x 76 yards. Do not play-test or publish before that.

- **Plan:** plots 132 x 180 (yard 132 x 136, was 76 x 76, and 44 studs of land for sale behind it), drawn by `tools/studio/village_lahan.py`, built from
  `village_plan_d.luau`. Channels, outer rice fields, garden roads and some houses moved; hubs, ring road, pond and football field did not.
- **Garden:** 16 curved beds in terraces beside a channel with a sluice gate, up to 9 plants per bed, water under growing rice (`assets/kebun/`,
  `src/shared/PetakLayout.luau`). House, kitchen, barn, pen, compost and parking fill the yard. Version 1 of the models: `assets/kebun/versi_1/`.
- **Land for sale (BEYOND MVP):** two pieces with 6 beds each, `Config/Lahan` (placeholder prices Rp 5,000 and 15,000, from Petani). Save schema v5.
- **Installed in the place:** the templates in `VillageSet` and `CropModels` (asset 96391161881430), looked at in Edit.
- **To install the map:** `BLOCKED` on the owner's word, a teammate was in the place. Copy the tools as in "Next" 1, plus `village_alam` and
  `kebun_data` (as `KebunData`) and `alam_desa_tool.data_module()` (as `AlamData`); `rapikan()` for the four #30 imports in Workspace; then the steps
  `terrain plots houses roads sawah air street halaman trees people`, `check()`, and one Play.
- The diesel pump house (`rumah_pompa`) is a template only: an idea for an upgrade, its place in the yard is kept free.
- `UNVERIFIED`: everything in Play, phone fps, first-session timing with the longer walks.

## Next

Ideas, assumptions and order for later features, with everything beyond the MVP marked: `docs/v2/plan/FUTURE.md`.

1. **Map "option D", next stages (wait for the owner's go):** more houses, the named places per corner, riding the angkot. Their ground is
   kept free (`keep` in the plan). To rebuild: copy `tools/studio/village_{plan_d,build,horizon,sawah,install}.luau` to
   `src/server/World/Village{Plan,Build,Horizon,Sawah,Install}Tool.luau`, run the steps in Edit (all but `park`), read `steps.check()`, remove the copies.
   `UNVERIFIED`: phone fps, phone size, a motorbike ride from plot 7 (its gate faces away from the market), a raid at a far plot.
   Weakest look: crops and trees, which are Ragun's issues on the board.
   **New horizon (#30, Ragun), `LUNE-ONLY`:** `village_horizon.luau` adds two rows of wooded hills in front of the untouched volcanoes and
   bends the river behind them, so no player spot looks out over the end of the terrain. The dev place still has the old land: rerun the steps
   `terrain`, `sawah` and `trees`. `UNVERIFIED`: looks in Studio, triangles and fps on a phone.
   **Trees (#30, PR 2), `LUNE-ONLY`:** new shapes, light far versions and new shrubs in `assets/pohon_variasi/` and `assets/alam_desa/`; fewer trees,
   further apart. `BLOCKED` on the upload (key and account of @miralami). Then `Install.more("ImportAlam", ...)`, `Install.trees(...)` with the
   tables of `glb_centres.py`, and the steps `street` and `trees`. Until then the builder uses the old shapes.
   **Rice and water (#30, PR 3), `LUNE-ONLY`:** rice of three ages in beds, a waterfall on a new knoll at the head of the channels (end of
   `gang_air_terjun`), four sluice gates, river stones, a rest hut and scarecrows, a second footbridge. Same upload block (`assets/sawah/`,
   `Install.sawah`). Steps to rerun: `terrain`, `sawah`, `air`, `street`, `trees`. Before the upload `air` skips the missing models.
   **Yards and roadsides (#30, PR 4), `LUNE-ONLY`:** 123 packs from `tools/studio/village_halaman.py`, vegetables and pots only in house yards, the loose roadside fences and water jars removed, wild grass in groups at walls, trunks and verges instead of all over the lawns; no main roadside is empty for more than 20 studs
   but beside the gapura. Same upload block (`assets/halaman/`, `Install.yards`). New step `halaman`, before `trees`; rerun `houses` too.
   **Round leaves (#30), `LUNE-ONLY`:** `assets/pohon_variasi/daun.py` gives every tree, shrub and yard plant broad round leaves with soft shading;
   `pohon_variasi` now also replaces the first trees of the village set. Crops on the plots are unchanged. `tanaman()` swaps the plants in place.
   **Installing #30 by hand, without a Rojo sync:** `python tools/studio/alam_desa_tool.py` packs one `.rbxm`; its `cek()`, `rapikan()` and `bangun()`
   (`tools/studio/village_alam.luau`) turn the four piled imports into templates and rebuild. Finding the piles is `LUNE-ONLY`, the rest `UNVERIFIED` in Studio.
   **Shops on the sides of the Pasar (#13, Ragun), `LUNE-ONLY`:** six shops 17 studs deep (`assets/ruko_samping/`) replace the flat painted sides, three open and
   three behind a rolling door, and one tiled roof with 13 lamps, on day and night, covers the whole market; under it a cement floor and tarp stalls (`assets/pasar_dalam/`). The front is four closed shops now, the gate the only way in (`assets/pasar_muka/`). Scenery, no prompts yet. Behind it a cement yard (`assets/halaman_pasar/`): loading dock with a vegetable truck, motorbike parking, rubbish bin. From 170 studs one light mesh stands in for it all (`assets/pasar_jauh/`, `client/World/MarketLod`). Import `ruko_samping.glb`, `pasar_dalam.glb`, `pasar_muka.glb`, `halaman_pasar.glb` and `pasar_jauh.glb`, then `rapikan()` and `pasar()`; without it the old sides stay. Same upload block.
   Next: prompts for the three open shops, the daily order at the produce stalls. `docs/v2/evidence/2026-12-24-ruko-samping/`.
2. **Rank-up:** on the option D map a bot at human pace reached Petani at 9:33 with Rp 750 (target 9:00), losing about 20 s per market trip to a path
   fault of its own. The curve is Willy's progression issue. Fresh runs: string attribute `FreshSaveStore` on `ServerStorage` before Play, cleared after.
3. **Extra (D27): rideable motorbike and becak**, from Ragun, **on** (`Config/Motor`). `SEEN-IN-STUDIO` 2026-12-24: getting on, driving both,
   a raid taking the rider off; the owner got off without trouble in Studio. The motorbike has new meshes since; getting on and a short
   drive re-checked. `UNVERIFIED`: a longer drive on the new one, a real phone, and two players on one becak.
4. **Gate 1 row G4:** the ten minutes were run at phone size 2026-12-24. Left: the yard zones KANDANG, RUMAH and DAPUR OLAHAN are bare ground with signs
   and read as a building site. The owner decides: hide them until they work, or fill them (`FUTURE.md`).
5. **UI redesign phases 5 and 6:** inline explanations, then press and open feedback (`docs/v2/visual/UI_REDESIGN_PLAN.md`, "Work order").

## Gate 1 (detail: `docs/testing/GATE1.md`)

| Row | State |
|---|---|
| G3 beat sheet, G5 timings, Q2 clean Output, Q3 no dead ends, Q4 broke player | done, `SEEN-IN-STUDIO` |
| G2 / Q1 no blocker or major bug | none open; BUG-031, 036, 043, 044, 047, 048 `SEEN-IN-STUDIO`, the rest of 034 to 046 `LUNE-ONLY` |
| Q8 regression tests | `LUNE-ONLY` |
| G4 no placeholders | pasar, warung, Pak RT, police and tengkulak checked at phone size 2026-12-23; the full ten minutes not yet |
| G4b text readable on a phone | same phone pass read clean at those places; BUG-008 and BUG-009 re-checked |
| G6 fps, Q7 touch | needs a real mid-range phone |
| Q5 ten players | needs a person at Studio's Test tab |
| Q6 persistence | needs a published test place |
| G7 five real players | needs the designer |

## Waiting on the designer

- **New angkot and motor bebek (2026-12-24):** in the map (`SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-kendaraan/`), place not saved as a
  version. Say what to change, including the joke lettering ("ANGKOT DESA GRATIS*", "SUPRI-X"). The motorbike's base file has no known
  licence: say where it came from before release. After a rerun of `village_install`, run `tools/studio/kendaraan_install.luau`.
- **Night in the first session:** night falls at minute 3 and lasts until about minute 14, so a new player sees mostly night. That follows D19; D21 asks for
  bright days. If you want more day, the start hour is one number (`DayCycle.START_CLOCK`).
- **Weather now changes every six minutes** instead of once per real day (`Seasons.weatherSeconds`), with the same odds. Yes or no.
- **Drying floor numbers:** 8 items, 60 s of sun, +25%. Guesses, to tune in playtests.
- **Option D:** by road the motorbike takes about as long as walking straight across the grass.
- **Kampung and the five filler houses:** walk through them and say what to move or change.
- **Map v2:** look at it and say what to move. Open: Proyek Mangkrak's function, and its board text "PROYEK DESA: SELESAI 2019".
- **Redesigned hubs (2026-12-24):** balai desa, Pak RT, warung, musala and polsek from your references are in the map (`SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-hub-redesign/`); say what to change. Prompts and the ranking board `SEEN-IN-STUDIO` in Play (no ranking rows yet). `UNVERIFIED`: phone size. The camera passes through their walls. The police poster is plain stripes (no face), and Pak RT's house has no name sign.
- **Padi shelf (BUG-030):** raised to 8 to 14 seeds per restock (was 2 to 10) so a new player is not left waiting. Yes or no.
- `StreamingEnabled` stays off (D16) until fps is measured on a phone; the code is ready for it.
- House colours, hub signs and the market front: agent's choice, yes or no.
- **Pasar layout (#13, Ragun):** the whole market is roofed, it gets about 130 studs wide instead of 100 (`gang_selatan` moves up to 4 studs for it), and selling would move from the pendopo to the weighing table in front
  of it (not built). Plan with numbers: `assets/pasar_dalam/denah/denah.png`. Yes or no.
- Fonts chosen on a phone; pass and product IDs and prices (D9).
- Ten Indonesian copy edits proposed for `Strings.luau`, in `docs/v2/archive/WORK_QUEUE.md`, "Round 3 item 19".

## Left uncommitted on the owner's machine

`assets/blender/pasar_gelap_blockout.blend`, `assets/blender/export/lengkap.fbx` and
`docs/improvements/Tips 3d model.txt`. Also not in git, because this repo is public: `assets/kendaraan/refs/` (the owner's photos and
the motorbike's base file, which the build script needs) and `assets/kendaraan/motor.glb`. Leave them alone unless the owner says otherwise.

A full copy of the repo from before the cleanup is in `..\gamereversetest_backup_2026-12-21`. It is the only
copy of `.claude/skills` (Blender skills), `.claude/agents` and `docs/v2/visual/refs/mood`, which git never
tracked, so keep it until those are saved elsewhere.
