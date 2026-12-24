# Cakrawala (#30, PR 1): LUNE-ONLY

- Gambar ini **hitungan dari rumus terrain**, bukan foto Studio. Kiri peta sekarang, kanan rumus baru. Magenta = ujung terrain terlihat.
- 187 titik di desa x 360 arah: arah yang memperlihatkan ujung terrain 425 -> 0 (tanpa pohon, rumah, dan terasering).
- Bentuk ketiga gunung tidak diubah (penilaian @miralami, 23 Des). Cahaya dan Atmosphere tidak disentuh (#20).
- Pohon di sekeliling desa berkelompok jadi hutan; jumlahnya diturunkan di PR 2 (lihat `2026-12-24-alam-desa`).
- Tes: `tests/specs/horizon_spec.luau`.

`UNVERIFIED`: tampilan di Studio, segitiga dan fps di emulator HP, foto thumbnail dari spawn dan jembatan.
Lereng rata-rata naik (1,91 -> 2,47 stud per 8 stud), jadi segitiga terrain bisa sedikit naik. Itu perlu diukur.
