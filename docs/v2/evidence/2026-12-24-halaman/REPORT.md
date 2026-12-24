# Halaman dan tepi jalan (#30, PR 4): LUNE-ONLY

`denah_paket.jpg`: denah dari data peta, garis merah = tepi jalan utama yang dulu kosong lebih dari 20 stud. `paket.jpg`: render Blender. Bukan foto Studio.

- **Lima paket halaman** (jemuran, pisang dan drum, kandang ayam, pot kaleng cat, kebun kecil) dan rumput liar: 13 di halaman rumah, 96 di tepi jalan utama.
- **Tepi jalan kosong > 20 stud:** 49 ruas (3.072 stud) -> 2 ruas (78 stud), keduanya di samping gapura dan sengaja lega.
- **Yang dihitung kosong:** tidak ada benda dalam 16 stud dari tepi jalan. Alun-alun, paving, dan halaman balai tidak dihitung.
- **Ayam:** hanya model lama, 2 induk dan 2 kelompok anak. PR #32 (ayam jalan) mencari ayam lewat nama model, jadi tidak bentrok.
- Zona lahan pemain tidak diisi (G4). Tes memastikan jalan, gerbang, dan jalur pintu rumah bebas.

| Perkiraan hitungan, bukan ukuran Studio | Segitiga | Instance |
|---|---|---|
| PR 4 | +92.000 | +460 |
| PR 2 dan 3 | -911.000 | sekitar -820 |

`UNVERIFIED`: tampilan di Studio, angka di emulator HP. `BLOCKED`: upload, butuh kunci akun @miralami.
