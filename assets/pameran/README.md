# Pameran: test every new model at once

Branch `ragun/tes-semua` only. Do not merge it: each part has its own branch and PR.
Status: `UNVERIFIED` in Studio; the script was checked by reading and by formatting only.

1. In your own copy of the place, Edit mode, Rojo connected: import `pameran.glb` with the Studio importer.
2. Command bar: `require(game.ServerStorage.PameranPasang:Clone())`. It builds a platform 600 studs up, gives the game the new
   crops, and puts the two hoes, the sickle and the watering can in the backpack.
3. Press Play. To visit the platform, in the client command bar:
   `game.Players.LocalPlayer.Character:PivotTo(CFrame.new(20, 606, 34))`

The crops then grow in the garden as in the game. The market, warung and plants of the village itself stay the old ones.
