# Rencana kerja panjang tanpa ditunggu

Status: USULAN, 2026-12-24. Belum ada yang dikerjakan. Mulai setelah owner bilang "jalan".

Tujuan: sepuluh menit pertama di peta opsi D enak dilihat dan waktunya pas (issue #20). Hanya kerjaan milik owner.
UI fase 5 dan 6 (#5), progresi (#25) dan QA penuh (#8) milik Willy; tanaman dan pohon milik Ragun. Semua itu tidak disentuh.

## Urutan

### 1. Siang dan malam (D19, #20 "Cahaya")

Desainnya sudah diputuskan di `docs/v2/visual/DAY_CYCLE.md`, datanya ada di `src/shared/World/DayCycle.luau`, tetapi belum dipasang.

- Server menyimpan jam mulai sebagai satu atribut, jadi semua pemain melihat jam yang sama. Mulai 16:00, satu hari 24 menit.
- `src/client/World/Sky.luau` memakai fase hari di atas musim dan cuaca. Jam di HP pemain ikut benar karena membaca `ClockTime`.
- Warna siang dan sore mengikuti cahaya 2026-12-23 yang sudah diturunkan; tabel fase yang sekarang lebih terang dari itu.
- Modul baru untuk lampu: 28 lampu jalan, 20 obor dan 17 kaca rumah yang sudah ada di peta menyala satu per satu saat maghrib.
  Paling banyak 6, 12 atau 24 cahaya asli sekaligus menurut tier grafis. Peta tidak diubah.
- Suara jangkrik, kentongan dan ayam sudah punya ID. Adzan baru dipasang setelah sumber dan lisensinya dicek di `ASSET_MANIFEST.md`, dan
  tidak pernah berbunyi saat razia, curang atau penagih utang.
- Ada saklar di config untuk kembali ke sore terus.
- Selesai kalau: spec lulus; foto sore, maghrib, malam dan pagi sudah dilihat; tanah dan papan tetap terbaca di malam hari.

### 2. Aturan game mengikuti peta opsi D

- `Game.plotNeighbors` diganti dengan `neighbors` dari `village_plan_d.luau`, dan `map_v2_spec` ikut diperbarui.
- Paksa razia di lahan terjauh. Polisi butuh sampai 22 detik, pilihan razia hanya 20 detik: kalau pilihan habis sebelum polisi tiba,
  perbaiki dengan perubahan terkecil.
- Selesai kalau: razia di lahan terjauh terlihat benar di Play.

### 3. Run penuh sepuluh menit (#20 "Run penuh" dan "Sapu placeholder")

- Save kosong, ukuran HP 749x389, tanpa jalan pintas `ready`. Catat waktu tiap momen di beat sheet.
- Sekalian periksa: benda balok, ikon kosong, aksi tanpa suara, teks buram atau tertutup, error di Output.
- Perbaiki temuan, ulangi hanya bagian yang gagal. Angka pangkat (Rp 750) tidak diubah: hasilnya dicatat untuk Willy (#25).
- Selesai kalau: tabel waktu lengkap dan tidak ada placeholder tersisa, atau sisanya tercatat dengan pemiliknya.

### 4. Satu penilaian buta, lalu tutup

- Satu agen Sonnet menilai foto per menit, memakai `docs/v2/visual/OBSERVER_BRIEF.md`. Perbaiki satu atau dua masalah terbesar.
- Bukti, `STATUS.md`, commit dan push.

### 5. Hanya kalau owner setuju: peta opsi D tahap 2

Tambah rumah dan tempat bernama di tiap sudut, di tanah yang sudah dikosongkan (`keep` di rencana). Daftar tempat dari Ragun ada di
branch `ragun/tempat-desa`. Naik angkot dikerjakan terpisah karena transportasi (#24) milik Ragun. Sebaiknya sesi baru.

## Aturan selama ditinggal

- Tiap bagian: tes penuh dan selene hijau, commit, push ke `main`.
- Gagal dua kali: tandai `BLOCKED` dengan alasannya, lanjut ke bagian berikut.
- Pilihan selera: ambil yang paling aman dan mudah dibalik, catat di "Waiting on the designer".
- Tidak menyimpan atau menerbitkan place, tidak mengubah setelan experience.
- Yang tetap `UNVERIFIED` sesudahnya: fps dan sentuhan di HP asli, sepuluh pemain, persistensi di place yang diterbitkan.

## Pertanyaan untuk owner

1. Dengan mulai 16:00, malam datang di menit ke-3 dan pagi baru sekitar menit ke-14. Sesi pertama jadi kebanyakan malam. Itu sesuai D19, tetapi
   D21 meminta siang yang terang. Usulan: tetap D19, malamnya dibuat terang dan hangat, lalu dinilai dari foto.
2. Bagian 5 boleh jalan atau tidak?
