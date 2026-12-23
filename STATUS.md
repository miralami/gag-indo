# Juragan Desa: status

**Updated:** 2026-12-23 · suite 2,158 passing · selene 0/0/0

This is the only tracker. Keep it to the current state: replace lines, do not append history.

## What works

- **Core game (v2 M0 to M2):** 12 crops, rarity tiers, traits, Almanak, seasons, seed shop, Pasar supply and
  demand, tools, gudang, buruh tani, the Sus / raid / bribe / Pos Ronda / Lapor loop, BayarLater, save schema
  v3, F2 admin panel. Covered by specs.
- **Map v1.1:** Play runs on `JuraganMap`; `Greybox` is only the fallback for a place without a tagged map.
  The map exists only in the cloud dev place (132087524375529); the local `.rbxl` is an old one without it.
  Prompts, NPCs, plots and raid cameras `SEEN-IN-STUDIO` 2026-12-10.
- **Village tidy (2026-12-23):** houses, roads, yards, hubs, trees and volcanoes composed by `tools/studio/village_tidy.luau`,
  run after `map_layout_v1`; `SEEN-IN-STUDIO` at phone size (`docs/v2/evidence/2026-12-23-village-tidy/`). It replaces that tool's
  yards, forest, roads and dressing steps, so do not rerun those.
- **Rank-up and crisp text (2026-12-23):** Petani at 8:49 in a full fresh run (Rp 450, D24); no smeared outlines left, one full tile
  label at a time. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-23-crisp-text/`. The dev place is saved as version 669, not published.
- **First session:** the full beat sheet and timings `SEEN-IN-STUDIO` on map v1.1, desktop and phone size.
- **Icons and audio:** 27 icons, the HUD icons and all 24 sounds are uploaded, approved and seen loading.
- **LookDev removed:** the candidate registry, its unused data maps and the old Studio review scripts are
  gone (`LUNE-ONLY`; world, water, sky and sounds not re-checked in Play). `LookDevAssetLoader` and
  `AssetBlocklist` stay. `src/shared/World/DayCycleLive.luau` stays as the unwired plan for D19.
- **UI redesign (D20):** phases 1 to 4 `SEEN-IN-STUDIO` (5-tab phone panel, Toko, HUD).

## Next

1. **UI redesign phases 5 and 6:** inline explanations, then press and open feedback
   (`docs/v2/visual/UI_REDESIGN_PLAN.md`, "Work order").
2. **Gate 1 row G4:** the first ten minutes at phone size with nothing left that reads as a placeholder.
   Fresh runs: string attribute `FreshSaveStore` on `ServerStorage` before Play, cleared after.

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

- **Map drawing (D22):** candidate V, `docs/v2/evidence/2026-12-23-map-ideal-rounds/` (compact core, three hamlets). 54-stud
  garden yards accepted (D23). Open: build slopes or flat first (recommended: flat), and Proyek Mangkrak's function.
- **Padi shelf (BUG-030):** raised to 8 to 14 seeds per restock (was 2 to 10) so a new player is not left waiting. Yes or no.
- `StreamingEnabled` stays off (D16) until fps is measured on a phone; the code is ready for it.
- Volcano horizon, house colours and hub signs: agent's choice, yes or no.
- Own tree, bush and motorbike models: the bought ones were parked as too rough. Making them means uploading to the owner's account.
- Fonts chosen on a phone; pass and product IDs and prices (D9).
- Ten Indonesian copy edits proposed for `Strings.luau`, in `docs/v2/archive/WORK_QUEUE.md`, "Round 3 item 19".

## Left uncommitted on the owner's machine

`assets/blender/pasar_gelap_blockout.blend`, `assets/blender/export/lengkap.fbx` and
`docs/improvements/Tips 3d model.txt`. Leave them alone unless the owner says otherwise.

A full copy of the repo from before the cleanup is in `..\gamereversetest_backup_2026-12-21`. It is the only
copy of `.claude/skills` (Blender skills), `.claude/agents` and `docs/v2/visual/refs/mood`, which git never
tracked, so keep it until those are saved elsewhere.
