# Juragan Desa: status

**Updated:** 2026-12-23 · suite 2,167 passing · selene 0/0/0

This is the only record of project state: replace lines, do not append history. Tasks per person are on the
[GitHub board](https://github.com/miralami/gag-indo/projects).

## What works

- **Core game (v2 M0 to M2):** 12 crops, rarity tiers, traits, Almanak, seasons, seed shop, Pasar supply and
  demand, tools, gudang, buruh tani, the Sus / raid / bribe / Pos Ronda / Lapor loop, BayarLater, save schema
  v3, F2 admin panel. Covered by specs.
- **Designer map:** Play runs on `JuraganMap`; `Greybox` is only the fallback for a place without a tagged map.
  The map exists only in the cloud dev place (132087524375529); the local `.rbxl` is an old one without it.
  Prompts, NPCs, plots and raid cameras `SEEN-IN-STUDIO` 2026-12-10.
- **Map v2 (2026-12-23):** candidate V at the right scale, built from data by `tools/studio/village_plan.luau` + `village_build.luau`;
  `SEEN-IN-STUDIO` at phone size (`docs/v2/evidence/2026-12-23-village-v2/`). It replaces `map_layout_v1` and `village_tidy`: do not
  rerun those. To move something, edit the plan, run `python tools/studio/village_plan_check.py`, then rerun the builder.
  The map is in the Team Create place; the last saved version, 669, is still the old map.
- **Rank-up and crisp text (2026-12-23):** first sale at 0:46 on foot; Petani needs Rp 750 (D24), up from 450 which came at 5:11, full run still to redo; no smeared outlines left, one full tile
  label at a time. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-23-crisp-text/`. The dev place is saved as version 669, not published.
- **First session:** the full beat sheet and timings `SEEN-IN-STUDIO` on map v1.1, desktop and phone size.
- **Icons and audio:** 27 icons, the HUD icons and all 24 sounds are uploaded, approved and seen loading.
- **LookDev removed:** the candidate registry, its unused data maps and the old Studio review scripts are
  gone (`LUNE-ONLY`; world, water, sky and sounds not re-checked in Play). `LookDevAssetLoader` and
  `AssetBlocklist` stay. `src/shared/World/DayCycleLive.luau` stays as the unwired plan for D19.
- **UI redesign (D20):** phases 1 to 4 `SEEN-IN-STUDIO` (5-tab phone panel, Toko, HUD).

## Next

1. **Map v2, round 3 (in progress):** blind visual test scored 3.0, then 3.1 of 5; target about 4. The code for this round is committed
   but **not yet built in the place** (`UNVERIFIED`): the builder needs the models from `assets/village_set3/`, which are finished.
   The new `pos_ronda` faces +Z, the old one faced -Z. The market front (`pasar_muka`) and crop polish are with Ragun on the board. Steps:
   1. Upload the GLB (Open Cloud, as the other sets), insert as `ServerStorage.ImportSet3`, add its ID to `village_install.luau` and `ASSET_MANIFEST.md`.
   2. `python tools/studio/glb_centres.py <glb> <boxes.json>` gives the data for `Install.more("ImportSet3", centres, boxes)`. `petak`,
      `singkong` and `singkong_tumbuh` belong in `CropModels`: add the two singkong names to `GARDEN` in the installer first.
   3. In `village_build.luau` set `RONDA_SIGN`, `RONDA_CELL`, `GAPURA_Y`, `GAPURA_D` from `boxes.json`; drop the `DindingDalam` parts if the new
      `pasar_samping` has its own inside face; put the ronda size in `MapSpec.V1_HUBS`; ronda `scale = 1` in the plan.
   4. Place becak, lapak_bunga, rumpun_semak, pagar_bambu and pohon_kamboja in `village_plan.luau` along the main paths; run the plan checker.
   5. Copy the three `village_*.luau` tools into `src/server/World/` as ModuleScripts for Rojo, run all steps but `park`, read `steps.check()`,
      then remove the copies (the string spec fails while they are there).
   6. One Play at phone size, about six shots, one judging agent. Batch the fixes; no capture after every change.
2. **Rank-up:** redo one full fresh run with Rp 750 (D24); Rp 450 came at 5:11 with the bigger padi shelf. Fresh runs: string attribute
   `FreshSaveStore` on `ServerStorage` before Play, cleared after.
3. **Gate 1 row G4:** the first ten minutes at phone size with nothing left that reads as a placeholder. All five phone tabs looked finished 2026-12-23.
4. **UI redesign phases 5 and 6:** inline explanations, then press and open feedback (`docs/v2/visual/UI_REDESIGN_PLAN.md`, "Work order").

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

- **Map v2:** look at it and say what to move. Open: Proyek Mangkrak's function, and its board text "PROYEK DESA: SELESAI 2019".
- **Padi shelf (BUG-030):** raised to 8 to 14 seeds per restock (was 2 to 10) so a new player is not left waiting. Yes or no.
- `StreamingEnabled` stays off (D16) until fps is measured on a phone; the code is ready for it.
- House colours, hub signs and the market front: agent's choice, yes or no.
- Fonts chosen on a phone; pass and product IDs and prices (D9).
- Ten Indonesian copy edits proposed for `Strings.luau`, in `docs/v2/archive/WORK_QUEUE.md`, "Round 3 item 19".

## Left uncommitted on the owner's machine

`assets/blender/pasar_gelap_blockout.blend`, `assets/blender/export/lengkap.fbx` and
`docs/improvements/Tips 3d model.txt`. Leave them alone unless the owner says otherwise.

A full copy of the repo from before the cleanup is in `..\gamereversetest_backup_2026-12-21`. It is the only
copy of `.claude/skills` (Blender skills), `.claude/agents` and `docs/v2/visual/refs/mood`, which git never
tracked, so keep it until those are saved elsewhere.
