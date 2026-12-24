# Shops on the sides of the Pasar, and what every stall is for (issue #13)
Status: `LUNE-ONLY`. Ragun saw the first shops in Studio; this wider version, the floor and the stalls are `UNVERIFIED` there. The pictures are Blender renders; nothing is uploaded.

- Six shops replace the flat painted sides: 26.6 wide, 17 deep: a room of 9 and an empty veranda of 7 (`teras.jpg`), all goods behind the door line, three kinds of roof and their own goods.
  Toko Tani & Pakan, Alat Tani and Pakaian are open (their goods exist in the game). Warteg, Buah & Sayur and Telur, Daging & Ikan wait
  for their feature behind a rolling door with the notice "Juragan sedang mudik".
- The front (`assets/pasar_muka`) is closed too: Fotokopi, Jajanan Pasar, Pulsa & Token, Tukang Cukur, all scenery (`muka_kiri.jpg`, `muka_kanan.jpg`).
  It had two open passages and two counters per side; now the gate is the only way in. 13,421 triangles, `pasar_belakang` is unchanged.
- One tiled roof over the whole market (`atap_los`, glass tiles `atap_terang`), in the shops' own tiles: straight eaves at 24 studs, above
  every shop, ridge at 37, twelve posts. Plastered walls with vents close the gaps to the shops, the front and the back (`atap_depan.jpg`).
- Thirteen hanging lamps (`Bohlam` with the attribute `Selalu`): `client/World/Lamps` keeps them on by day too. Scenery for now: no prompt yet.
- 27,406 triangles for all models together, 5,056 of them the roof (10,754 for the two flat sides), two atlases that the market already uses, no new texture.
- Layout: `assets/pasar_dalam/denah/denah.png`, data in `tata_letak.json`.
- The market grows from about 100 to 130 studs wide; its middle does not move. Five loose props beside the old walls left the plan.
  `gang_selatan` moves up to 4 studs outward and is 6 wide instead of 8, so it runs along the left veranda and stays 6 from the warung.
- Under the roof: one slab of smooth cement, seven stalls with sagging tarps (`lorong.jpg`), six carts, six tables. The old stalls, loose
  baskets, jars and the grey back wall only turn invisible, because the warung and the alleys copy them. The weighing table is not placed: selling stays in the pendopo.
- Checked: `ruko_spec` (also: no goods on a veranda), full Lune run, a simulated import, the step `pasar` run on a mock market.
  `village_plan_check.py` still uses the old market width (100).
- Step `pasar` places it all; without the models the old look stays. The uploaded front (117867325759578) is still the open one. Not done: Play in Studio, name boards seen in place, phone fps, prompts.
