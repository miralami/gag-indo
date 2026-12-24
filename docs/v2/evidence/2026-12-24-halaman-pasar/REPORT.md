# The yard behind the Pasar (issue #13, PR 3)
Status: `LUNE-ONLY`. The pictures are Blender renders with the real market models; nothing is uploaded. Ragun saw the first version in Studio (Edit);
the windshield sticker and the higher cement are not seen there yet.

- `assets/halaman_pasar`, five models, 6,131 triangles, the atlas of `assets/pasar_dalam`, no new texture:
  loading dock with steps, scale and sacks 1,372; painted vegetable truck 2,796; roof for five motorbikes with the attendant's table 535;
  brick rubbish bin with two drums 1,036; porter's handcart 392. Four `motor_bebek` of the village set stand in the bays, one bay is free.
- `pasar_belakang` got a rolling door above the dock and lost its banners and the goods along its wall: 1,910 triangles.
- The dock faces the footpath `gang_selatan`, the bin is at the far corner. The middle of the wall stays empty on purpose.
- Boards are blank in the models; the builder writes Bongkar Muat, Parkir Motor, Doa Ibu (white sticker on the windshield, leaning with it) and Dilarang Buang Sampah (over the full bin).
- Plan: the ground is paved (area `belakang_pasar`), one bamboo clump left. The wild grass tufts of the whole plan are drawn anew by this.
- Step `pasar` places the yard and removes old plants from the cement; without the models it says so and leaves the yard out.
- Checked: `ruko_spec` walks from the footpath to the dock's steps, the parking and the bin; the full Lune run; the step run on a mock market.
- Not done: Play in Studio, how it looks with the terrain's grass and the real bridge, phone fps. Scenery only, no prompts.
