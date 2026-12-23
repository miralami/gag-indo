# Map v2: candidate V built at the right scale (2026-12-23)
Status: `SEEN-IN-STUDIO`, cloud dev place, Edit and Play at iPhone 14 size. Design: `plan.jpg`, `plan_notes.md`.

- Built from data: `tools/studio/village_plan.luau` (plan), `village_build.luau` (builder), `village_install.luau` (models). Rerunnable.
- Scale (D25): the house stays 28 x 29. Market 100 x 87 (was 68 x 59) with a new front hall 38 high; warung, police, musala and black market
  grew with it. `market.jpg`, `street.jpg`.
- One asphalt loop with kerbs and crossings, angkot terminal, three hamlets, terraces, irrigation, pond, river bridge. `overview.jpg`, `bridge.jpg`.
- Plot gate to market aisle: paths compute `Success` for all ten plots, 10 to 17 s (was 17 to 32 s).
- Crops: 12 Blender meshes, ripe and growing. `crops.jpg`.
- Neighbours follow the hamlets (`Game.plotNeighbors`); raid cameras and NPC spots moved with their hubs.
- Parts in the map 9,530 to about 4,200. 43 fps on this PC at phone size before far trees were lightened; not measured on a phone.
- New textures failed to load for the first seconds after upload ("No asset content representation"); they load since.
