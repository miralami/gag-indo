# Map review: our village against the reference
Written 2026-12-22 for D21. A proposal: nothing here is approved or built. **Verdict: adjust, with one targeted re-layout.** Keep the 800 x 800
square, river, terraces, Balai axis and plot code. Move the hubs onto one main street, bring the plots closer, replace the horizon.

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

## 3. Proposed layout: "Jalan Desa"
One main street runs from the bridge, through a gapura, past the shops and the banyan square, to the Balai, the sawah and the volcano. North is up;
roughly to scale, 1 column = 10 studs.

```text
                   ^ gunung (backdrop mesh, outside the map) ^
      ======= sawah bertingkat ======       ======= sawah bertingkat ======
        ~~~~ sawah petak (new) ~~~~ [ BALAI ] [PROYEK] ~ sawah petak  [ KEBUN  ]
        ~~~~~~~~~~~~~~~~~~~~~~~~~~~    ###    [MANGKR] ~~~~~~~~~~~~~~ [        ]
                        #################################
               [  P5   ]#        [rumah]###[rumah]      #[  P4   ]
               [       ]#       [POLISI]###[PAK RT]     #[       ]
               [  P6   ]#  [RONDA]     ###     [LAPANG] #[  P3   ]
               [       ]#  [     ] ooooooooooo [      ] #[       ]
                        ###########o BERINGIN o##########
               [  P7   ]#          ooooooooooo          #[  P2   ]
               [       ]...gang........###[WARUNG]      #[       ]
               [  P8   ]#  [GELAP][PASAR]##.....gang.....[  P1   ]
               [       ]#  [     ][     ]##[konter]     #[       ]
                        #         [bibit]##[musala]     #
                        #############GAPURA##############
               [  P9   ]#              ###              #[  P10  ]
               [       ]#   kebun      ###   kebun      #[       ] [EMPANG]
wwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwJEMBATANwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwwww
```

| Item | Now | Proposed centre (x, z) | Change |
|---|---|---|---|
| Pasar + Gelap | (-82, 102), (-61, 148) | (-47, 106), door east; Gelap (-93, 127), behind it | Turn as one piece; alley now opens on the west gang |
| Warung | (104, 84) | (31, 84), door west | Move; needs a real model |
| Pos Polisi | (-80, -112) | (-31, -91), door east | Move; leave room west and north for the `kantor_polisi` compound (its planting alone spans about 61 x 46) |
| Pak RT | (80, -112) | (41, -94), door west | Move; his terrace watches the street |
| Pos Ronda + jail | (-165, -45) | (-90, -34), door south | Move to the west road junction, where a ronda post belongs |
| Plaza | 120 x 120, fountain | (0, 0), same size | Banyan with a bench ring replaces the fountain; grass, less paving |
| Lapangan; Musala | (160, -48); (46, 140) | (110, -44); (31, 152) | Small moves; the musala roof and loudspeaker mark the south end |
| Konter HP (BayarLater ad), toko bibit, 2 to 4 houses | none | along the street | **New, facades only.** No new shop system before Gate 1 |
| Proyek Mangkrak | reserved, empty (312, 186) | (96, -226), beside the Balai | **New scenery.** The unfinished project next to the village office is the best joke on the map |
| Sawah petak | none | x -320..-60 and 150..290, z -295..-195 | **New:** flat flooded fields, so rice is visible from the street |
| Balai, terraces, Kebun, Empang, bridge, river | | unchanged | Keep. Park the crop showcase at (62, 232); it is a test display |

- **Roads:** street 20 wide, concrete, a 7-stud verge with a ditch each side, building fronts at x = +/-17. Loop road at x = +/-160 and z = +/-172,
  side legs on to z 248. Two 8-stud alleys (*gang*): east z 110, west z 66.
- **Water:** terraces, sawah petak, roadside ditch, river. One readable system, mostly thin water planes.
- **Plots:** x = +/-208 at z -132, -54, 54, 132 and 210, gates on the loop road. P1 must stay the closest to the Pasar because `PlotService.claim`
  gives out the first free plot. Neighbours are 78 to 108 studs apart (now 102 to 193), so you can watch each other cheat. P4-P5 and P9-P10 are
  a map-width apart, as two pairs are today. Two spare slots at z -210 would allow 12 plots.
- **Horizon:** remove the boulders and conifers. Use two or three pale ridge layers and one volcano north, a second peak east. Gaps in the tree belt.
- **First frame:** today P1 looks north over the terraces on spawn. In the new plan it looks east, so the second peak and a strip of sawah behind P1
  and P2 (x 255 to 390) are required, not optional. **Raid cameras:** Pak RT and Polisi now face the street, so the camera gets open road (inferred).

**Walk times, now to new, same method.** Plot to Pasar: P1 31 to **14 s**, average 27 to **20 s**, slowest 32 to 27 s. P1 to Warung 27 to 15 s. From the
plaza: Pasar 9 to 8 s, Warung 11 to 6, Pak RT 10 to 7, Polisi 11 to 7, Ronda 12 to 6; Balai (14) and bridge (17) unchanged.
**Beat sheet:** players start on their plot, so 0:00 to 0:45 do not change. First sale was measured at 47 to 52 s; about 12 s less walking puts it
near 0:35 to 0:40 (target 1:30). The raid gossip (5:23) and warung rumour (6:54) run on timers and do not depend on position. Rank-up at 9:00 gets
easier. The slowest plots, P4 and P5, take 27 s, today's average.

## 4. "Unmistakably Indonesian" kit, best value first
Effort: S = texture or simple mesh, M = one model or more. All are my estimates. Fictional names only (D7).

| # | Item | Where | Effort |
|---|---|---|---|
| 1 | **Painted cloth banners:** pecel lele, soto, pulsa, "Terima Gabah" | Warung, Pasar, konter | S |
| 2 | **Red and white:** flags on bamboo poles, bunting, painted kerbs | Whole street | S |
| 3 | **Street set:** power poles with sagging cables, patched concrete, a ditch with a small slab to each door | Street, loop | S |
| 4 | **Gapura** with RT/RW lettering | Street entrance | M |
| 5 | **Satirical public signs:** Dana Desa cost board, smiling candidate posters, "Ngebut Benjol" | Proyek, Balai, gang | S |
| 6 | **Warung front:** hanging sachets, glass snack case, gas and water jugs, plastic stools, bottled petrol; food cart and motorbikes outside | Warung, Pasar | M |
| 7 | **Kampung houses:** clay-tile roof, tiled porch, low painted wall, laundry, chickens, potted plants. `rumah_desa` exists: reuse, vary paint | Street, loop | S to M |
| 8 | **Flooded rice fields** with bunds, a hut, scarecrow strings | Sawah petak | M |
| 9 | **Right trees, in groups:** coconut rows, banana clumps, leafy bamboo, mango; one banyan | Fields, yards, plaza | M |
| 10 | **Musala** with tiered roof, loudspeaker and bedug (respectful, never a joke) | Street south end | M |

**Phone rules:** share meshes and texture sheets; signs are textures, not text GUIs; cables and small props have no shadow or collision. Budget about
2,000 triangles per piece, 8,000 per landmark (Visual Master Plan L3.5). `proyek_mangkrak` is 10,856: trim it or accept an exception.

## 5. Plan and risk
| Phase | Work | Cost and risk |
|---|---|---|
| **A. Now, same layout** | Remove conifers and boulders, add backdrop; banners, flags, poles, ditch; real Warung and Polisi; park the showcase | Low. No gameplay position changes. Helps Gate 1 row G4 |
| **B. Street test** | In a copy of the place, move only the six hubs; owner compares at phone size | Medium. Cheap to throw away, and it tests the main idea first |
| **C. Re-layout** | Loop road, gang, plots, lapangan, sawah petak, Proyek | High. Re-prove Gate 1 rows G3 and G5, prompts, raid and jail |

**Moves by itself** (found by tag in `Map.luau`): prompts `PasarPrompt`, `GelapPrompt`, `PakRTPrompt`, `PolisiPrompt`, `WarungPrompt`; `RondaAnchor`
(jail), `PlotAnchor`, `NpcSpawn`, `PlayerSpawn`. Distance checks use these real positions.
**Must be edited by hand:**
- `src/server/World/MapSpec.luau`: `V1_HUBS`, `V1_NPC_SPOTS`, read by the layout script and as `Village.luau` fallbacks.
- `src/shared/Config/RaidCutscene.luau`: `focusAnchors` has typed-in coordinates. Forget it and the raid films grass.
- `tools/studio/map_layout_v1.luau`: `L.HUBS`, `L.RING`, `L.PLOTS`, `L.STRAIGHTS`, then rerun `steps.anchors`.
- `tests/specs/map_v1_spec.luau` and `cutscene_sequencer_spec.luau`: assert today's positions and south-facing doors.
- `LookDevSpawnGroundR6.luau` (run in Play) still reads the **old** `MapSpec` roads, so its patches may already miss the v1.1 roads (inferred).
- `MusicZone` and `LeaderboardBoard` parts: no repo script creates them; look in the place. Leave `Game.plotCenter` and `Greybox.luau` (fallback world).

**Biggest risk:** `JuraganMap` lives in the place file, not in git, and its script has never been replayed on a fresh place. Work in a copy, save a
version first, and make phase C a new script with its own undo.
**Phone budget:** Play held about 37,900 instances on 2026-12-10, 32,513 of them in `JuraganMap.Village`. Streaming is off (D16), so every phone loads
all of it. The owner's phone gave about 30 fps at maximum graphics (2026-11-14). So:
1. Phase A must **remove more than it adds**. Clear leftover LookDev folders first, but keep the NPC rigs `NpcDress` uses.
2. A dense street puts more in one view. Stay under about 500 draw calls and 500k triangles (project targets); measure on the phone after A and B.

**For the designer:** (1) street instead of ring of hubs? (2) banyan instead of fountain? (3) Proyek beside the Balai? (4) A and B now, C after Gate 1?
I recommend yes to all.
