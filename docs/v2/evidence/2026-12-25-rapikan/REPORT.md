# Tidying the lobby (#39) and the whole village (D37), 2026-12-25

`SEEN-IN-STUDIO` in Play on the dev place, no script errors, 60 fps on the owner's PC. `cat_tanah.jpg` and `tekstur_tanah.jpg` are from Edit.

- **Lobby:** 117 things (was 226), 17 villagers (was 35). The player arrives nearer; banyan, food and the whole screen are in the first view.
  Stalls 1.2 times their size and lit first at night (`LampPlan.weigh`). The camera now always looks at the lobby (client `World/Arrival`).
  A walking route exists from the arrival to food, market, screen, pier, fire, games, ojek and tengkulak.
- **Road:** palms, a stall and a jar stood on the ring road; `check()` in `lobby_build.luau` finds such things and none are left.
- **Village:** 460 tufts, 228 bushes, weeds and flower beds, 35 loose trees and props, 34 short fences went away (`desa_dari_atas.jpg`).
- **Ground:** Roblox grass only where nobody walks. Earth follows the footprint of what stands there; yard and path earth differ.
  The first textures were flat paint; the ones in use have relief and roughness (`tekstur_tanah.jpg`).
- **Blind judges** (fresh Sonnet agents, photos only). First view, calm / appeal: the start 3 / 7, after the first tidying 7 / 6, now 7 / 8 (focus 8). After that
  test the yard earth was made less red and the camera turned a little, as the judge asked.
- `skala.jpg`: the player at 1.0, 0.85 and 0.78. Not decided; nothing of it is in the game.

`UNVERIFIED`: a real phone and its fps with grass on, several players, the ojek ride and the seats after the move, rebuilding the whole map.
