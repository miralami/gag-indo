# The market from afar: light version and what it weighs (issue #13, PR 4)
Status: `LUNE-ONLY`. Left the real market, right the light one, Blender renders in the same light. Not seen in Studio, no fps measured.

| Part (the old pendopo in the middle not counted) | Triangles | Meshes |
|---|---|---|
| Front and back walls | 7,968 | 4 |
| Goods of the four front shops | 5,109 | 1 |
| Six side shops, three doors, goods | 22,328 | 15 |
| Roof | 5,136 | 2 |
| Yard, with four motorbikes | 12,091 | 9 |
| Stalls, carts, tables, lamps inside | 29,943 | 30 |
| **Close by: everything** | **82,575** | **61** |
| **Middle: without the inside** (from 90 / 120 / 160 studs on Rendah / Sedang / Tinggi) | **52,632** | **31** |
| **Far: `pasar_jauh`** (from 130 / 170 / 230 studs) | **392** | **1** |

- Textures: `pasar_muka_atlas` 1024 x 2048, `pasar_dalam` 1024 x 1024, `pasar_jauh` 1024 x 1024. The first two came in two and four identical
  copies, one per .glb; step `pasar` now makes all meshes use one copy.
- `pasar_jauh` wears photographs of the real models taken by its own script: run it again after a change of the front, the shops or the yard.
- `client/World/MarketLod` swaps on each player's own screen; `MarketView` holds the distances. Collisions, selling and the map stay as they are.
- Checked: `market_view_spec`; the builder's step on a mock market, then the client under a camera that goes away and comes back.
- Seen from afar at night the shops' lamps do not glow. The words on the boards are only shown up to the far distance.
