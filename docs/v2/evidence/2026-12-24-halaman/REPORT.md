# Halaman dan tepi jalan (#30, PR 4): LUNE-ONLY

`denah_paket.jpg`: denah dari data peta, garis merah = tepi jalan utama yang dulu kosong lebih dari 20 stud. `paket.jpg`: render Blender. Bukan foto Studio.

- **Lima paket halaman** (jemuran, pisang dan drum, kandang ayam, pot kaleng cat, kebun kecil) hanya di 13 halaman rumah. Tepi jalan utama: 110 titik rumput, semak, bunga, pisang, dan 11 bangku teduh; tanpa kebun, pot, atau pagar.
- **Pagar bambu lepas dibuang:** 66 potong dari denah lama yang tidak memagari apa pun, dan 24 dari paket pot.
- **Tepi jalan kosong > 20 stud:** 53 ruas (3.382 stud, setelah pagar dibuang) -> 2 ruas (68 stud), keduanya di samping gapura dan sengaja lega.
- **Yang dihitung kosong:** tidak ada benda dalam 16 stud dari tepi jalan. Alun-alun, paving, dan halaman balai tidak dihitung.
- **Ayam:** hanya model lama, 2 induk dan 2 kelompok anak. PR #32 (ayam jalan) mencari ayam lewat nama model, jadi tidak bentrok.
- Zona lahan pemain tidak diisi (G4). Tes memastikan jalan, gerbang, dan jalur pintu rumah bebas.

| Perkiraan hitungan, bukan ukuran Studio | Segitiga | Instance |
|---|---|---|
| PR 4, sudah dikurangi 66 pagar; tanpa bangku, kandang, ayam | +96.000 | sekitar +260 |
| PR 2 dan 3 | -911.000 | sekitar -820 |

`UNVERIFIED`: tampilan di Studio, angka di emulator HP. `BLOCKED`: upload, butuh kunci akun @miralami.
