# Shops on the sides of the Pasar, and what every stall is for (issue #13)
Status: models, plan, builder and installer `LUNE-ONLY`; `UNVERIFIED` in Studio. The pictures are Blender renders; nothing is uploaded.

- Six shops replace the flat painted sides: 26.6 wide, 12 deep, with a veranda, three kinds of roof and their own goods.
  Toko Tani & Pakan, Alat Tani and Pakaian are open (their goods exist in the game). Warteg, Buah & Sayur and Telur, Daging & Ikan wait
  for their feature behind a rolling door with the notice "Juragan sedang mudik".
- One roof over the whole market (Ragun, after a photo of a covered pasar): `atap_los` + `atap_terang`, 96 x 75, 16 high at the shops and
  37 at the ridge, on twelve posts. The clear sheets cast no shadow, so the sun falls in. The pendopo and the price board stay in sight.
- Thirteen hanging lamps: their bulbs are named `Bohlam`, so `client/World/Lamps` lights them when it gets dark. No game script changed.
- The shops are scenery for now: no prompt yet.
- 26,648 triangles for all models together, 4,600 of them the roof (10,754 for the two flat sides), two atlases that the market already uses, no new texture.
- Layout: `assets/pasar_dalam/denah/denah.png`, data in `tata_letak.json`. The order board and the clothes stall are gone, the seed stall is two
  wide, and the produce stalls take turns at the daily order (proposal, no code).
- The market grows from about 100 to 120 studs wide; its middle does not move. Five loose props beside the old walls left the plan.
  `gang_selatan` passes about 3 studs from the left veranda.
- Checked: `ruko_spec` (nothing stands in a shop, no road through one), full Lune run, a simulated import with and without the new file.
  `village_plan_check.py` still uses the old market width (100).
- `village_build.luau` step `pasar` places the shops; without the models the old sides stay.
- Not done: Play in Studio, name boards seen in place, phone fps, the inside stalls through the installer, prompts.
