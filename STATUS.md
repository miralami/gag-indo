# Juragan Desa: status

**Updated:** 2026-12-24 · suite 2,195 passing · selene 0/0/0

This is the only record of project state: replace lines, do not append history. Tasks per person are on the
[GitHub board](https://github.com/miralami/gag-indo/projects).

## What works

- **Core game (v2 M0 to M2):** 12 crops, rarity tiers, traits, Almanak, seasons, seed shop, Pasar supply and
  demand, tools, gudang, buruh tani, the Sus / raid / bribe / Pos Ronda / Lapor loop, BayarLater, save schema
  v3, F2 admin panel. Covered by specs.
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
- **LookDev removed:** the candidate registry, its unused data maps and the old Studio review scripts are
  gone (`LUNE-ONLY`; world, water, sky and sounds not re-checked in Play). `LookDevAssetLoader` and
  `AssetBlocklist` stay. `src/shared/World/DayCycleLive.luau` stays as the unwired plan for D19.
- **UI redesign (D20):** phases 1 to 4 `SEEN-IN-STUDIO` (5-tab phone panel, Toko, HUD).

## Next

A plan for one long unattended run (day and night, option D rules, the full ten minutes) waits for the owner's go: `docs/v2/plan/LONG_WORK.md`.

1. **Map "option D", next stages (wait for the owner's go):** more houses, the named places per corner, riding the angkot. Their ground is
   kept free (`keep` in the plan). To rebuild: copy `tools/studio/village_{plan_d,build,install}.luau` to
   `src/server/World/Village{Plan,Build,Install}Tool.luau`, run the steps in Edit (all but `park`), read `steps.check()`, remove the copies.
   `UNVERIFIED`: phone fps, phone size, a motorbike ride from plot 7 (its gate faces away from the market), a raid at a far plot.
   Weakest look: crops and trees, which are Ragun's issues on the board.
2. **Rank-up:** a bot reached Petani at 5:02 with Rp 750 (target 9:00, for a new player). The curve is Willy's progression issue. Fresh runs: string
   attribute `FreshSaveStore` on `ServerStorage` before Play, cleared after.
3. **Extra (D27): rideable motorbike and becak**, from Ragun, **on** (`Config/Motor`). `SEEN-IN-STUDIO` 2026-12-24: getting on, driving both,
   a raid taking the rider off; the owner got off without trouble in Studio. The motorbike has new meshes since; getting on and a short
   drive re-checked. `UNVERIFIED`: a longer drive on the new one, a real phone, and two players on one becak.
4. **Gate 1 row G4:** the first ten minutes at phone size with nothing left that reads as a placeholder. All five phone tabs looked finished 2026-12-23.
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
- **Option D and the rules of the game:** (1) `Game.plotNeighbors` still describes map v2: plots 9 and 10 count as neighbours at 694 studs,
  3 and 4 at 382, while 3 and 10 lie side by side. The proposal is `neighbors` in `village_plan_d.luau`. (2) The walk to the market is
  now 15 to 29 s (was 11 to 15), so first-session timings and the Rp 750 rank-up need a new measurement. (3) By road the motorbike takes about as
  long as walking straight across the grass. (4) Police walk up to about 22 s to the farthest plot, and a raid choice lasts 20 s.
- **Kampung and the five filler houses:** walk through them and say what to move or change.
- **Map v2:** look at it and say what to move. Open: Proyek Mangkrak's function, and its board text "PROYEK DESA: SELESAI 2019".
- **Redesigned hubs (2026-12-24):** balai desa, Pak RT, warung, musala and polsek from your references are in the map (`SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-hub-redesign/`); say what to change. Prompts and the ranking board `SEEN-IN-STUDIO` in Play (no ranking rows yet). `UNVERIFIED`: phone size. The camera passes through their walls. The police poster is plain stripes (no face), and Pak RT's house has no name sign.
- **Padi shelf (BUG-030):** raised to 8 to 14 seeds per restock (was 2 to 10) so a new player is not left waiting. Yes or no.
- `StreamingEnabled` stays off (D16) until fps is measured on a phone; the code is ready for it.
- House colours, hub signs and the market front: agent's choice, yes or no.
- Fonts chosen on a phone; pass and product IDs and prices (D9).
- Ten Indonesian copy edits proposed for `Strings.luau`, in `docs/v2/archive/WORK_QUEUE.md`, "Round 3 item 19".

## Left uncommitted on the owner's machine

`assets/blender/pasar_gelap_blockout.blend`, `assets/blender/export/lengkap.fbx` and
`docs/improvements/Tips 3d model.txt`. Also not in git, because this repo is public: `assets/kendaraan/refs/` (the owner's photos and
the motorbike's base file, which the build script needs) and `assets/kendaraan/motor.glb`. Leave them alone unless the owner says otherwise.

A full copy of the repo from before the cleanup is in `..\gamereversetest_backup_2026-12-21`. It is the only
copy of `.claude/skills` (Blender skills), `.claude/agents` and `docs/v2/visual/refs/mood`, which git never
tracked, so keep it until those are saved elsewhere.
