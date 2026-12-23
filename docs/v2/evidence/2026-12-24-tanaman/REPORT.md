# Twelve crops rebuilt (issue #14, PR 1 to 3 and the seedlings of PR 4)
Status: `LUNE-ONLY` for the code, `UNVERIFIED` in Studio: the pictures are Blender renders, nothing is uploaded yet.

Triangles per 6 x 6 tile. Budget: ripe 1,500, growing 700, seedling 300. One 1024 px atlas for all.

| Crop | Ripe old > new | Growing old > new | | Crop | Ripe old > new | Growing old > new |
|---|---|---|---|---|---|---|
| padi | 2,324 > 1,200 | 840 > 576 | | kopi | 2,924 > 1,166 | 1,194 > 385 |
| singkong (set 3) | 2,982 > 1,410 | 1,050 > 600 | | tebu | 2,310 > 1,040 | 790 > 468 |
| jagung | 2,320 > 1,194 | 952 > 440 | | kakao | 2,156 > 948 | 1,064 > 440 |
| bawang | 2,352 > 1,053 | 960 > 486 | | cengkeh | 2,917 > 1,327 | 853 > 357 |
| cabai | 2,788 > 1,030 | 1,083 > 590 | | durian | 2,114 > 1,272 | 1,044 > 468 |
| tembakau | 1,840 > 1,060 | 954 > 504 | | sawit | 2,969 > 1,248 | 1,175 > 545 |

- Ripe average 2,500 > 1,162 (-54%), growing 997 > 488 (-51%). `garden_1.jpg`, `garden_2.jpg`: all three stages at phone size.
- Seedlings per family (`bibit_rumput`, `bibit_pohon`, `bibit_sawit`); a place without them still shows `bibit`.
- **To install:** upload `crops.glb`, set `ImportCrops`, run `Install.crops()`, then `Install.set`. Take `singkong` and `singkong_tumbuh`
  out of `GARDEN` in `village_install.luau` first, or set 3 puts the old cassava back. `BIGGER` skips the new meshes by itself.
- Open: guess test by people, triangles counted in the game, wilted / pest / wet looks, produce models, soil variations.
