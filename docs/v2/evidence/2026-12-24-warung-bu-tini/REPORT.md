# Warung Bu Tini (issue #16, PR 1)
Status: `UNVERIFIED` in Studio. The pictures are Blender renders beside the reference house; nothing is uploaded.

- A shophouse of its own instead of a recoloured house with two market stalls: long counter, glass case of gorengan, sachet strips,
  kerupuk tin, drinks fridge, tarp, stools, and a table with two benches for the gossip. No real brands.
- 3,403 triangles, one mesh, one 1024 px atlas. 26.6 x 25.6 x 19 studs, inside the 32 x 32 spot. Door 9.5, counter 4, canopy edge 9.6.
- `boxes.json`: colliders, the blank name board, and suggested spots for the seller, the prompt and the gossip bench.
- **To install (@miralami):** upload `warung_tini.glb`. In `village_build.luau`, replace the house, the two stalls, the board posts
  and the two `meja_warung` of the Warung block; the sign text goes on the board in `boxes.json`. Keep the model name `RumahWarung`,
  which `MapSpec.V1_HUBS` looks for.
- The branch starts from `ragun/pasar-dalam`, because the build script reuses its stall helpers: merge that one first.
- Checks: Lune 2192 passed, selene 0/0/0. Not done: PR 2 to 5 of the issue, a walk through the door and to the prompt in Play.
