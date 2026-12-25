# Map review: our village against the reference
Written 2026-12-22 for D21, revised after the owner's answers (D22), their wish for asymmetry, and "do what's best" on real-place references. Nothing
here is built. **Verdict: one re-layout after Gate 1.** Keep the 800 x 800 square and plot code. The village sits on a low ridge with an alun-alun
halfway, rice falling away on both sides, a ravine to the east and a river bend below.

**Sources.** Reference: 5-second frames, cited as m:ss, and its map screen (4:20). Ours: `MapSpec.luau`, `map_layout_v1.luau`, `MAP_LAYOUT_V1.md` (git
42679ea), shots from 2026-11-25 to 12-11. Studio was not opened, so later edits to the place are not covered. **(inferred)** = not checked.
**Which map:** Play uses `Workspace.JuraganMap` (layout v1.1, `V1_HUBS`), not the older `HUBS` table. It has **10 plots** (`Game.plotCount`), not 12;
12 is the number of tiles one player can own.
**Walk times:** 16 studs/s, along road centrelines. Real players cut corners: plot 1 to Pasar computes to 31 s and was measured at 25 to 29 s (378 to
383 studs, 2026-12-10). Compare old and new, not absolutes.

**2026-12-23: the proposed drawing is now candidate V, not the ridge village.** A compact core, the alun-alun joined to the Pasar, three hamlets of
4, 3 and 3 gardens, and one angkot loop. Section 3 below describes the earlier ridge layout and is kept for its research and risks.
Scores, the yard-size cost and open fixes: [report](../evidence/2026-12-23-map-ideal-rounds/REPORT.md).

![Candidate V](../evidence/2026-12-23-map-ideal-rounds/peta_V.jpg)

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

## 3. Proposed layout: a village on a ridge
![Peta sekarang dan usulan](map_jalan_desa.png)

**Where the ideas come from.** The mix is the team's choice; buildings stay Javanese and Sundanese. Map details come from the
coordinator's satellite and wiki views; I only checked the linked facts.

| Place | What we take | Source |
|---|---|---|
| Nagari Pariangan, West Sumatra | One road along a ridge, homes tight beside it, terraces down both sides, a wooded ravine | [Pariangan](https://wikiwand.com/en/Pariangan) (on Mount Marapi's slope; the view may be a nearby hamlet) |
| Kampung Naga, Tasikmalaya | A hamlet in a river bend, forest hill as the horizon | [Kampung Naga](https://en.wikipedia.org/wiki/Kampung_Naga) (Ciwulan river, forest confirmed) |
| Kotagede, Yogyakarta | Mosque west, square, market, palace; narrow gang | [Kotagede](https://en.wikipedia.org/wiki/Kotagede). There the market is north; we put the Balai north, uphill, and the Pasar south |
| Pelican Town, Stardew Valley | Off-centre square, short walks | [Wiki](https://stardewvalleywiki.com/Pelican_Town) |

| Item | Now (x, z) | Proposed (x, z), yaw (0 = door south, 90 = east) | Change |
|---|---|---|---|
| Alun-alun | plaza, fountain | about (18, 5), 125 x 90, crooked | Open grass, banyan off-centre. Replaces the football field |
| Balai; Pak RT | (0, -246); (80, -112) | (4, -95), 353; (58, -89), 353 | North side, uphill, volcano behind to the left |
| Pos Polisi | (-80, -112) | (124, -62), about 280 | North-east corner, with space for the `kantor_polisi` compound |
| Musala | (46, 140) | (-94, -14), about 65 | West side, turned toward the qibla |
| Pasar + Gelap | (-82, 102); (-61, 148) | (2, 109), 178; (22, 155), 178 | South side; terminal yard beside it at (64, 112) |
| Warung; Ronda + jail | (104, 84); (-165, -45) | (123, 8), 274; (136, 48), 274 | East side. Warung needs a real model |
| Proyek site | empty (312, 186) | (168, 134), 68 x 60 | **Reserved, empty**, see below |
| Sawah | straight terraces far north | contour terraces on both flanks | **Replaces** the old terraces |
| Horizon and river | rock wall; gentle river | ravine and waterfall east, forest hills south and north-west; river bends round the west hamlet | **New**. River recut, water about 8 lower, bridge stays at x 0 |
| Kebun, Empang | north-east, south-east | unchanged | Now across the ravine, by suspension footbridge |

- **Height, in flat 4-stud steps:** top hamlet +8, P5 and P6 +4, **alun-alun, all hubs and P1 stay at today's ground (0)**, riverside -4, river and
  ravine floor about -8. Every plot and building stands on a flat pad. Roads climb 4 studs over 50 or more (8% at most).
- **Roads:** 20 studs wide, two lanes, sized for an angkot of about 8 x 16 (assumed). Inner kerb radius at least 20, 6-stud verge with ditch.
- **Angkot:** a there-and-back line, about 1,060 studs each way, turning circle at both ends, one-way clockwise round the square, 9 stops. Every plot
  gate is within 75 studs (5 s) of a stop. Ojek bases at the Ronda and gapura. The line avoids the bridge (deck 10 wide in `MapSpec`, 20 needed).
- **Plots:** P1 (-103, 104) by the Pasar, its camera facing the falling rice and the volcano; riverside P2 (-80, 247), P3 (-168, 243), P4 (-200, 124);
  mid-slope P5 (-158, -119), P6 (-28, -174); top P7 (-165, -242), P8 (-254, -146), P9 (-292, -240); P10 (128, 222) on the lower road. Two spares
  across the ravine need a road bridge first.
- **Neighbours:** code treats plot number +/-1 as neighbours. P4-P5, P9-P10 and P10-P1 are 250 to 620 studs apart (today two pairs are about 300). A
  neighbour list per plot fixes it; small gameplay change, after Gate 1.

**Walk times, now to new.** Plot to Pasar: P1 31 to **9 s**, average 27 to **22 s**, slowest 32 to 32 s (P9). P1 to Warung 27 to 18 s, P1 to Balai 15 to
15 s. Pasar to Ronda 9 s, musala 10, Warung 11, Balai 15, Polisi 16, Pak RT 16. The Empang is 38 s from the Pasar.
**Beat sheet:** players start on their plot, so 0:00 to 0:45 do not change. First sale was measured at 47 to 52 s and should land near 0:30 to 0:35
(target 1:30). The raid gossip (5:23) and warung rumour (6:54) run on timers, not on position.

**Proyek Mangkrak: what the plan already says** (`PLAN.md` §2 and §4.2, v2.1, Master Plan Phase 3). Sales tax fills a village fund, the *Dana Desa*. The
elected Kades picks a project: irrigation, paved road, pasar roof or pos kamling. Players give crops and labour; a finished project buffs the whole
server. If the Kades diverts the money, it stalls as a *proyek mangkrak*. Others can spot the gap on the Balai notice board and report it, and a raided
Kades is impeached. So its function would be **a shared goal that someone can steal from**. The site is on the main road so everyone sees its state. Until the
owner decides, it is a fenced empty lot: no crane, no joke sign.

## 4. "Unmistakably Indonesian" kit, best value first
Effort: S = texture or simple mesh, M = one model or more. All are my estimates. Fictional names only (D7).

| # | Item | Where | Effort |
|---|---|---|---|
| 1 | **Painted cloth banners:** pecel lele, soto, pulsa, "Terima Gabah" | Warung, Pasar, konter | S |
| 2 | **Red and white:** flags on bamboo poles, bunting, painted kerbs | Jalan Desa, alun-alun | S |
| 3 | **Street set:** power poles with sagging cables, patched concrete, a ditch with a small slab to each door | Whole main road | S |
| 4 | **Gapura** with RT/RW lettering | Street entrance | M |
| 5 | **Satirical public signs:** smiling candidate posters, "Ngebut Benjol", odd RT notices | Balai, roads | S |
| 6 | **Warung front:** hanging sachets, glass snack case, gas and water jugs, plastic stools, bottled petrol; food cart and motorbikes outside | Warung, Pasar | M |
| 7 | **Kampung houses:** clay-tile roof, tiled porch, low painted wall, laundry, chickens, potted plants. `rumah_desa` exists: reuse, vary paint | Along the road | S to M |
| 8 | **Flooded rice fields** with bunds, a hut, scarecrow strings | Both flanks | M |
| 9 | **Right trees, in groups:** coconut rows, banana clumps, leafy bamboo, mango; one banyan | Fields, yards, alun-alun | M |
| 10 | **Musala** with tiered roof, loudspeaker and bedug (respectful, never a joke) | West of the alun-alun | M |

**Phone rules:** share meshes and texture sheets; signs are textures, not text GUIs; cables and small props have no shadow or collision. Budget about
2,000 triangles per piece, 8,000 per landmark (Visual Master Plan L3.5). `proyek_mangkrak` is 10,856, over budget if it is ever used.

## 5. Plan and risk
| Phase | Work | Cost and risk |
|---|---|---|
| **A. Before Gate 1: dressing** | Remove conifers and boulders, add backdrop; banners, flags, poles; real Warung and Polisi; park the showcase | Low. No gameplay position changes. Helps Gate 1 row G4 |
| **B. Before Gate 1: test** | In a copy of the place, build only the alun-alun, its four roads and the hubs around it; owner compares at phone size | Medium. Easy to throw away; tests the main idea first |
| **C. After Gate 1: re-layout** | Terrain, road, stops, plots, terraces, reserved sites | High. Re-prove rows G3 and G5, prompts, raid and jail. Angkot, motorcycles and the Proyek function are later, separate decisions |

**Moves by itself** (found by tag in `Map.luau`): prompts `PasarPrompt`, `GelapPrompt`, `PakRTPrompt`, `PolisiPrompt`, `WarungPrompt`; `RondaAnchor`
(jail), `PlotAnchor`, `NpcSpawn`, `PlayerSpawn`. Distance checks use these real positions.
**Must be edited by hand:**
- `src/server/World/MapSpec.luau`: `V1_HUBS`, `V1_NPC_SPOTS`, read by the layout script and as `Village.luau` fallbacks.
- `src/shared/Config/RaidCutscene.luau`: `focusAnchors` has typed-in coordinates. Forget it and the raid films grass.
- `tools/studio/map_layout_v1.luau` (removed 2026-12-25, read it with `git show 979b7085:<path>`): knows one ground height and four yard directions, so phase C needs its own script; reuse `steps.anchors`.
- `tests/specs/map_v1_spec.luau` and `cutscene_sequencer_spec.luau`: assert today's positions and south doors; Polisi will face west.
- `LookDevSpawnGroundR6.luau` (run in Play) still reads the **old** `MapSpec` roads, so its patches may already miss the v1.1 roads (inferred).
- `MusicZone` and `LeaderboardBoard` parts: no repo script creates them; look in the place. Leave `Game.plotCenter` and `Greybox.luau` (fallback world).

**What the slope, curves and angles cost:**
- **Terrain is the biggest new job:** steps, ravine, river recut and terraces are a full resculpt. Test one flank and one road climb in phase B.
- **NPCs walk flat:** `NpcWalk.walkTo` keeps the starting height, so police would sink into P5 to P9 and float at the riverside. **Fix this first.**
- `ShippingLookR7` paints soil only between Y -4 and 8, unrotated: it misses the +8 pads and shows square corners on tilted plots.
- Already fine: `PlotService` follows the anchor's height and rotation, `RaidCutscene.cameraFor` accepts any facing, hubs keep today's height.
- **Phones:** one mesh per terrace step and curved road, not many Parts. Slopes hide the far side, but the top hamlet sees everything: measure there.

**Biggest risk:** `JuraganMap` lives in the place file, not in git, and its script has never been replayed on a fresh place. Work in a copy and
save a version first.
**Phone budget:** Play held about 37,900 instances on 2026-12-10, 32,513 of them in `JuraganMap.Village`. Streaming is off (D16), so every phone loads
all of it. The owner's phone gave about 30 fps at maximum graphics (2026-11-14). So
phase A must **remove more than it adds**. Clear leftover LookDev folders first, but keep the NPC rigs `NpcDress` uses.
Stay under about 500 draw calls and 500k triangles in the square (project targets); measure on the phone after A and B.

**For the designer:** (1) Does this feel like a real place? (2) Is the slope worth the terrain work, or keep the same plan flat? (3) What should Proyek
Mangkrak do? (4) Should angkot one day cross the bridge?
