# Map review: our village against the reference
Written 2026-12-22 for D21, revised the same day after the owner's answers (D22). Nothing here is built. **Verdict: adjust, with one re-layout after
Gate 1.** Keep the 800 x 800 square, river, terraces and plot code. Gather the village around an alun-alun on drivable roads, bring plots closer,
replace the horizon.

**Sources.** Reference: 5-second frames, cited as m:ss, and its map screen (4:20). Ours: `MapSpec.luau`, `map_layout_v1.luau`, `MAP_LAYOUT_V1.md` (git
42679ea), shots from 2026-11-25 to 12-11. Studio was not opened, so later edits to the place are not covered. **(inferred)** = not checked.
**Which map:** Play uses `Workspace.JuraganMap` (layout v1.1, `V1_HUBS`), not the older `HUBS` table. It has **10 plots** (`Game.plotCount`), not 12;
12 is the number of tiles one player can own.
**Walk times:** 16 studs/s, along road centrelines. Real players cut corners: plot 1 to Pasar computes to 31 s and was measured at 25 to 29 s (378 to
383 studs, 2026-12-10). Compare old and new, not absolutes.

## 1 and 2. What makes their map work, and how ours compares
| # | Principle in the reference | Frames | Ours today |
|---|---|---|---|
| 1 | **One street holds the village.** Shops stand side by side, close to a concrete road | 1:20, 1:45, 1:50 | **Weak**. Six hubs stand alone on lawns. Pasar (-82, 102), Warung (104, 84), Polisi (-80, -112) and Pak RT (80, -112) have centres 80 to 104 studs off the main street line, each on its own lane. A 120 x 120 plaza fills the middle |
| 2 | **Shops on one side, open field on the other.** You always see both work and home | 1:20, 1:45 | **Weak**. Hubs face lanes, plots sit outside the ring. From the road you see grass and trees, not shops or fields |
| 3 | **A plain road grid.** A loop road and a few straight cross roads; getting lost is hard | 4:20, 8:15 | **Good**. Cross roads plus an octagon ring (half-size 228 x 172). Clear, but its symmetry looks planned, not grown |
| 4 | **Every road ends in something:** a pier, a bridge, a building | 2:40, 4:35, 5:45 | **Mixed**. North ends at the Balai (0, -246) and south at the bridge: keep both. East and west end at plot fences |
| 5 | **A district reads by its repeated shape.** Trees in rows are an orchard; coloured umbrellas are the market | 1:15, 2:25, 6:15, 8:35 | **Weak**. Trees are scattered at random (170 inside, 360 at the edge). The terraces are only 16 deep each and 312+ studs away, so they read as thin yellow lines |
| 6 | **Dense inside, empty outside.** Full shelves and tables, then plain grass and road | 1:40, 2:15 against 2:55, 3:45 | **Mixed**. The Pasar interior is dense and good. The Warung is a bare stall. Props lie loose on grass between hubs |
| 7 | **Soft, far edges.** Water and pale haze; no wall close to the player | 0:20, 5:30, 6:00 | **Weak**. Boulder hills start near 400 studs and read as a grey wall. Tall conifers in front look European, and V-D4 already ruled pines out |
| 8 | **Human-scale buildings, tall thin markers.** Low roofs, with palms and power poles above them | 1:05, 1:45, 3:05 | **Good**. Pak RT is 48 x 48 x 27, Pasar 26 high, counters at 3.6. The Ronda tower and Pasar roof are the only tall markers |
| 9 | **The place is written on it.** Painted local-language banners; signposts with distances (25 to 110 m) | 1:25, 2:35, 3:40 | **Weak**. Few signs, and some are unreadable. Polisi and Warung are stand-in models (`R5_gudang`, `R5_warung`) |
| 10 | **Wires, bins, drums and kerbs join the gaps,** so no stretch of road is bare | 0:25, 1:05, 4:15 | **Weak**. Bare dirt strips; I saw no power lines, ditches or house fences along them in our shots |

**Walks today:** plot to Pasar 17 to 32 s (average 27); plaza to Pasar 9 s, Warung 11, Pak RT 10, Polisi 11, Ronda 12, Balai 14, bridge 17. The
reference also has long walks, but it fills them and sells vehicles. Ours are long and empty. **Better than theirs already:** the Balai axis, the
hidden Gelap alley, the river bridge, the market roof.

## 3. Proposed layout: alun-alun and roads
![Peta sekarang dan usulan](map_jalan_desa.png)

A grass town square sits in the middle with a road on all four sides. Village office north, musala west, market south, food and guard post east: the
usual Javanese order. **Jalan Desa** is the street from the bridge and gapura up to the square. Plots line the outer loop road; rice starts behind them.

| Item | Now (x, z) | Proposed centre (x, z) | Change |
|---|---|---|---|
| Alun-alun | plaza 120 x 120, fountain | (0, 0), grass 128 x 112 | Open grass, one banyan with a bench ring, a flagpole. Takes over the football field |
| Balai Desa | (0, -246) | (0, -109), door south | Moves to the square, with volcano and rice behind it |
| Pak RT; Pos Polisi | (80, -112); (-80, -112) | (58, -110); (-58, -99), doors south | Small moves, same facing. Keep about 74 x 78 free for the `kantor_polisi` compound |
| Musala | (46, 140) | (-106, 0), door east | West side of the square |
| Pasar + Gelap | (-82, 102); (-61, 148) | (-51, 112); (-30, 158) | Slide as one piece, same facing. The Pasar opens onto the square; the back alley stays |
| Warung; Pos Ronda + jail | (104, 84); (-165, -45) | (103, 36); (111, -36), doors west | East side of the square. Warung needs a real model |
| Shops and houses | none | along Jalan Desa and beside the musala | **New, facades only.** No new shop system before Gate 1 |
| Terminal and motorbike parking | none | (-124, 136), beside the Pasar | **Reserved** paved yard, used by food carts until vehicles exist |
| Proyek site | reserved, empty (312, 186) | (110, 131), 68 x 60 | **Reserved, empty**, see below |
| Sawah petak | none | north z -296..-196; west and east x 272..420 | **New** flat flooded fields |
| Terraces, Kebun, Empang, river | | unchanged | Keep. Park the crop showcase at (62, 232) |

- **Roads, sized for vehicles:** 20 studs wide, two 10-stud lanes, for an angkot of about 8 x 16 (assumed). Inner kerb radius 20 at corners, 6-stud
  verge with ditch, no poles or props on the asphalt. Loop at x = +/-170, z -172 to 194; cross roads at z = +/-66; square sides at x = +/-74.
- **Angkot loop:** one-way clockwise, about 1,410 studs, 7 stops. Traffic keeps left, so on the outer loop the door side faces the plots. Stops are
  10 x 24 lay-bys. It avoids the bridge, whose deck is 10 wide in `MapSpec` and would need 20 before an angkot could leave the village.
- **Ojek and parking:** ojek base beside the Pos Ronda, a second at the gapura, a motorbike pad at each plot gate. All are only paving for now.
- **Plots:** x = +/-222 at z -140, -62, 16, 94 and 172, gates on the loop. P1 moves to the west, nearest the Pasar, because `PlotService.claim` gives
  out the first free plot. Most neighbours are 78 studs apart (now 102 to 193). P4-P5 and P9-P10 are a map-width apart, as two pairs are today.
- **First frame:** today P1 looks north over the terraces; here it looks west, over the new sawah and into the 16:00 sun. That sawah is required.
- **Horizon:** no boulders or conifers. Pale ridge layers all round, one volcano north behind the Balai.

**Walk times, now to new.** Plot to Pasar: P1 31 to **11 s**, average 27 to **19 s**, slowest 32 to 28 s. P1 to Warung 27 to 21 s. One gets worse: P1 to
Balai, 15 to 23 s. Pasar to the rest of the square: musala 7 s, Warung 12, Polisi 13, Balai 16, Ronda 16, Pak RT 19.
**Beat sheet:** players start on their plot, so 0:00 to 0:45 do not change. First sale was measured at 47 to 52 s and should land near 0:35 (target
1:30). The raid gossip (5:23) and warung rumour (6:54) run on timers, not on position.

**Proyek Mangkrak: what the plan already says** (`PLAN.md` §2 and §4.2, v2.1, Master Plan Phase 3). Sales tax fills a village fund, the *Dana Desa*. The
elected Kades picks a project: irrigation, paved road, pasar roof or pos kamling. Players give crops and labour; a finished project buffs the whole
server. If the Kades diverts the money, it stalls as a *proyek mangkrak*. Others can spot the gap on the Balai notice board and report it, and a raided
Kades is impeached. So its function would be **a shared goal that someone can steal from**. The site is central so everyone sees its state. Until the
owner decides, it is a fenced empty lot: no crane, no joke sign.

## 4. "Unmistakably Indonesian" kit, best value first
Effort: S = texture or simple mesh, M = one model or more. All are my estimates. Fictional names only (D7).

| # | Item | Where | Effort |
|---|---|---|---|
| 1 | **Painted cloth banners:** pecel lele, soto, pulsa, "Terima Gabah" | Warung, Pasar, konter | S |
| 2 | **Red and white:** flags on bamboo poles, bunting, painted kerbs | Jalan Desa, alun-alun | S |
| 3 | **Street set:** power poles with sagging cables, patched concrete, a ditch with a small slab to each door | Street, loop | S |
| 4 | **Gapura** with RT/RW lettering | Street entrance | M |
| 5 | **Satirical public signs:** smiling candidate posters, "Ngebut Benjol", odd RT notices | Balai, roads | S |
| 6 | **Warung front:** hanging sachets, glass snack case, gas and water jugs, plastic stools, bottled petrol; food cart and motorbikes outside | Warung, Pasar | M |
| 7 | **Kampung houses:** clay-tile roof, tiled porch, low painted wall, laundry, chickens, potted plants. `rumah_desa` exists: reuse, vary paint | Street, loop | S to M |
| 8 | **Flooded rice fields** with bunds, a hut, scarecrow strings | Sawah petak | M |
| 9 | **Right trees, in groups:** coconut rows, banana clumps, leafy bamboo, mango; one banyan | Fields, yards, alun-alun | M |
| 10 | **Musala** with tiered roof, loudspeaker and bedug (respectful, never a joke) | West of the alun-alun | M |

**Phone rules:** share meshes and texture sheets; signs are textures, not text GUIs; cables and small props have no shadow or collision. Budget about
2,000 triangles per piece, 8,000 per landmark (Visual Master Plan L3.5). `proyek_mangkrak` is 10,856, over budget if it is ever used.

## 5. Plan and risk
| Phase | Work | Cost and risk |
|---|---|---|
| **A. Before Gate 1: dressing** | Remove conifers and boulders, add backdrop; banners, flags, poles; real Warung and Polisi; park the showcase | Low. No gameplay position changes. Helps Gate 1 row G4 |
| **B. Before Gate 1: test** | In a copy of the place, build only the alun-alun, its four roads and the hubs around it; owner compares at phone size | Medium. Easy to throw away; tests the main idea first |
| **C. After Gate 1: re-layout** | Loop road, stops, plots, sawah petak, reserved sites | High. Re-prove rows G3 and G5, prompts, raid and jail |
| **D. Later, not approved** | Angkot, motorcycles, Proyek function | Separate decisions. The roads and sites are ready for them |

**Moves by itself** (found by tag in `Map.luau`): prompts `PasarPrompt`, `GelapPrompt`, `PakRTPrompt`, `PolisiPrompt`, `WarungPrompt`; `RondaAnchor`
(jail), `PlotAnchor`, `NpcSpawn`, `PlayerSpawn`. Distance checks use these real positions.
**Must be edited by hand:**
- `src/server/World/MapSpec.luau`: `V1_HUBS`, `V1_NPC_SPOTS`, read by the layout script and as `Village.luau` fallbacks.
- `src/shared/Config/RaidCutscene.luau`: `focusAnchors` has typed-in coordinates. Forget it and the raid films grass.
- `tools/studio/map_layout_v1.luau`: `L.HUBS`, `L.RING`, `L.PLOTS`, `L.STRAIGHTS`, then rerun `steps.anchors`.
- `tests/specs/map_v1_spec.luau` and `cutscene_sequencer_spec.luau`: assert today's positions. Pak RT and Polisi keep south doors, so the camera rules stay.
- `LookDevSpawnGroundR6.luau` (run in Play) still reads the **old** `MapSpec` roads, so its patches may already miss the v1.1 roads (inferred).
- `MusicZone` and `LeaderboardBoard` parts: no repo script creates them; look in the place. Leave `Game.plotCenter` and `Greybox.luau` (fallback world).

**Biggest risk:** `JuraganMap` lives in the place file, not in git, and its script has never been replayed on a fresh place. Work in a copy, save a
version first, and make phase C a new script with its own undo.
**Phone budget:** Play held about 37,900 instances on 2026-12-10, 32,513 of them in `JuraganMap.Village`. Streaming is off (D16), so every phone loads
all of it. The owner's phone gave about 30 fps at maximum graphics (2026-11-14). So:
1. Phase A must **remove more than it adds**. Clear leftover LookDev folders first, but keep the NPC rigs `NpcDress` uses.
2. A dense street puts more in one view. Stay under about 500 draw calls and 500k triangles (project targets); measure on the phone after A and B.

**For the designer:** (1) Does the picture match your alun-alun? (2) What should Proyek Mangkrak do: the Dana Desa idea above, or something else?
(3) Should angkot one day leave over the bridge? If yes, the bridge must be twice as wide.
