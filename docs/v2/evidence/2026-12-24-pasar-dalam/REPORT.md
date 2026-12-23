# Inside the Pasar (issue #13, PR 2)
Status: `UNVERIFIED` in Studio. The pictures are Blender renders with the real pendopo and walls; nothing is uploaded.

- Seven trades, told apart by goods and shape: sayur, bumbu, ikan, daging, kelontong, baju, bibit. Counters 3.6 high, roof edge 9.7.
- `meja_timbang`: a red table with a big dial scale and a blank board, seen straight ahead from the door (`lorong.jpg`).
- Wet cement floor tile, hanging lamps and a patched tarp for the aisle, which stays about 15 studs wide.
- Eleven stalls: 147,272 triangles in the old `Stall_*` models, 12,951 now. One 1024 px atlas.
- `boxes.json` has colliders, the blank boards, and where each stall goes (the spots of the old ones). The sell prompt is not moved.
- **To install (@miralami):** upload `pasar_dalam.glb`, hide `Stall_*` in the market hub, place by `places_blender_xy_yaw`.
  `village_build.luau` also clones `Stall_L1` and `Stall_L2` for the warung and the alleys: point `stall()` at `lapak_sayur` and
  `lapak_bumbu`. Put `meja_timbang` in front of the pendopo counter, next to `Prompt_pasar`.
- Not done: the look of the pendopo itself, walking to the sell point in Play, the back yard (PR 3), a far version (PR 4).
