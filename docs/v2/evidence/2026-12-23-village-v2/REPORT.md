# Map v2: candidate V built at the right scale (2026-12-23)
Status: `SEEN-IN-STUDIO`, cloud dev place, Play at iPhone 14 size. Design: `plan.jpg`, `plan_notes.md`.

- Built from data: `tools/studio/village_plan.luau` (plan), `village_build.luau` (builder), `village_install.luau` (models). Rerunnable.
- Scale (D25): the house stays 28 x 29. Market 100 x 87 (was 68 x 59) with a front hall 38 high and dressed sides. `market.jpg`, `street.jpg`.
- One asphalt loop with an angkot driving it, terminal, three hamlets, terraces, irrigation, river bridge. `overview.jpg`, `bridge.jpg`.
- Villagers walk the footpaths and stand at the stalls: scenery on the client (`VillageLife`), 60 fps with memory flat over 108 s.
- Walked by the character: plot to market 15.6 s, then warung, police, Pak RT and Bang Jago; every prompt showed at 11 to 12 studs.
- Garden: tilled soil, weeds on unopened tiles, 12 crop meshes. Bang Jago's den is no longer a black box: `den.jpg`.
- Rank-up: a bot on a fresh save with real grow times and walking pauses sold first at 1:03 and reached Petani (Rp 750, D24) at 5:02. It plays faster than a person.
- Blind visual test, one Sonnet judge per round: 3.0, 3.1, then 3.4 of 5 with village set 3 (gate 4.3, market 4.1, empty square 2.5, crops 3.0).
- A second judge after those changes: 3.3 (gate 3.9, pos ronda 3.7, square 3.2; crops 2.4, vegetation 2.6). Then fewer, slimmer banners and a readable BALAI DESA board.
- Added after 3.4: the square got a paved round, benches, banners, volleyball and a snack corner; lit torches, bigger seedlings, lighter grass. `alun.jpg`, `crops.jpg`.
- The lock-up holds a jailed player and lets them out; its countdown no longer covers the HUD. `cell.jpg`, `gate.jpg`.
- 60 fps on this PC at phone size, 492,000 triangles and 387 draw calls from the garden. Not measured on a real phone.
- 2026-12-24: Ragun's market front built in, 60 fps. Motorbike top speed 42, lean 33 degrees; becak 40 studs in 3 s; a raid takes the rider off.
