# Sawah dan air (#30, PR 3): LUNE-ONLY

`lembar.jpg` render Blender di atas bentuk tanah dari rumus peta, bukan foto Studio. Di render ini saluran tampak bergerigi karena titiknya kasar.

- **Padi tiga umur** (muda, hijau, kuning) per petak 8 x 12 stud, dengan jalur pematang di antaranya.
- **Air terjun** 28 stud di hulu saluran, ujung `gang_air_terjun`. Tempatnya sudah ada di denah, belum pernah dibangun.
- **Lainnya:** 4 pintu air, 19 kelompok batu sungai, 1 gubuk (`saung` lama), 3 orang-orangan berkaleng, 1 titian baru ke sawah timur.
- **Jalur:** tes memastikan tidak ada jalan terpotong saluran dan kedua titian sampai ke dua tepi.

| Hitungan | Sebelum | Sesudah |
|---|---|---|
| Petak padi (satu model dan satu mesh per petak) | 912 | 808 |
| Segitiga padi | 221.000 | 169.000 |
| Segitiga benda baru, tanpa gubuk | 0 | 5.000 |

`UNVERIFIED`: tampilan di Studio, bentuk terrain tebing, angka di emulator HP. `BLOCKED`: upload, butuh kunci akun @miralami.
