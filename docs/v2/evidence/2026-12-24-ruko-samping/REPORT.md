# Shops on the sides of the Pasar, and what every stall is for (issue #13)
Status: models, plan, builder and installer `LUNE-ONLY`; `UNVERIFIED` in Studio. The pictures are Blender renders; nothing is uploaded.

- Six shops replace the flat painted sides: 26.6 wide, 12 deep, with a veranda, three kinds of roof and their own goods.
  Toko Tani & Pakan, Alat Tani and Pakaian are open (their goods exist in the game). Warteg, Buah & Sayur and Telur, Daging & Ikan wait
  for their feature behind a rolling door with the notice "Juragan sedang mudik".
- `atap_los`: a high open roof (49 x 46, 14 to 25 studs up) over the aisle, the stalls and the weighing table, on eight posts that stand clear
  of the old and the new stalls. Clear sheets and an open ridge for light; the price board stays in sight from the gate (`lorong.jpg`).
- The shops are scenery for now: no prompt yet.
- 24,196 triangles for all models together, 2,148 of them the roof (10,754 for the two flat sides), two atlases that the market already uses, no new texture.
- Layout: `assets/pasar_dalam/denah/denah.png`, data in `tata_letak.json`. The order board and the clothes stall are gone, the seed stall is two
  wide, and the produce stalls take turns at the daily order (proposal, no code).
- The market grows from about 100 to 120 studs wide; its middle does not move. Five loose props beside the old walls left the plan.
  `gang_selatan` passes about 3 studs from the left veranda.
- Checked: `ruko_spec` (nothing stands in a shop, no road through one), full Lune run, a simulated import with and without the new file.
  `village_plan_check.py` still uses the old market width (100).
- `village_build.luau` step `pasar` places the shops; without the models the old sides stay.
- Not done: Play in Studio, name boards seen in place, phone fps, the inside stalls through the installer, prompts.
