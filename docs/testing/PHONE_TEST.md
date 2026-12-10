# Tes di HP: cara menyiapkan

Ditulis 2026-12-10. Panduan ini merangkum hal yang perlu dilakukan supaya game bisa dimainkan di HP
sungguhan untuk baris Gate 1 G6, G7, Q6 dan Q7. Langkah rinci tiap baris tetap ada di
`DESIGNER_GATE1.md` (ringkas) dan `Q6_PUBLISHED_PLACE.md` (simpan dan muat ulang).

## Yang sudah dicek agen

Berikut adalah hal yang sudah diperiksa sebelum place boleh di-publish untuk tes HP.

| Cek | Hasil |
|---|---|
| Harness tes mati di luar Studio | `Testing/Gate.luau` mensyaratkan `RunService:IsStudio()`, jadi di server yang di-publish harness tidak bisa jalan. |
| Tidak ada patch sementara | Repo tidak memuat `VERIFY-TEMP` atau `ProfileStore.Mock`; salinan `PlayerData` di place juga sudah dikembalikan (dicek 2026-12-10). |
| Akun desainer admin | `src/server/Live/Admins.luau` memuat UserId akun desainer, yang dibutuhkan perintah `q6Capture` di Q6. |
| Tes dan lint | `lune run tests/run.luau` lolos (3227), `selene src` bersih. |
| Beat sheet di map v1.1 | Lolos di desktop dan viewport iPhone 14 (`docs/v2/evidence/h/2026-12-10-t3-g3-g5/`). |
| Jumlah instance | Sekitar 37.900 instance di Workspace (13.890 part, 10.072 MeshPart), dengan `StreamingEnabled` mati. Angka ini perlu diperhatikan untuk fps di HP (lihat bagian akhir). |

## Langkah yang harus dilakukan desainer

Berikut adalah urutan langkah yang hanya bisa dilakukan oleh pemilik place, karena menyangkut
publish dan akses akun.

1. **Sinkronkan kode.** Jalankan `rojo serve` di root repo, lalu di Studio buka Plugins, pilih Rojo,
   dan klik **Connect**. Agen menulis perubahan 2026-12-10 langsung ke script place karena plugin
   tidak tersambung. Sinkronisasi Rojo memastikan place sama persis dengan repo.
2. **Pilih place tes.** Rekomendasinya adalah experience **baru yang private**, misalnya
   "Juragan Desa Test HP", lewat File lalu **Publish to Roblox As**. Experience baru punya DataStore
   sendiri, sehingga tes Q6 tidak mencampur data dengan place dev `Development-Juragan-Desa`.
   Sebagai contoh, bila place dev yang di-publish, profil dev yang sekarang ikut terpakai saat tes.
3. **Nyalakan akses API.** Di Game Settings, bagian Security, aktifkan
   **Enable Studio Access to API Services**. Tanpa ini, penyimpanan tidak bisa dicek di Q6.
4. **Buka di HP.** Masuk ke aplikasi Roblox di HP dengan akun yang sama, lalu buka experience
   tersebut dari halaman Creations atau dari tautan halaman game. Experience private hanya bisa
   dimainkan oleh pemilik dan akun yang diberi akses.
5. **Beri akses penguji (G7).** Untuk lima penguji, atur akses di Creator Hub pada halaman
   experience (pengaturan Access atau Playability). Pilihan yang tersedia bergantung pada pemilik
   experience (akun pribadi atau grup), jadi cek pilihan yang muncul di sana. Willy dan Ragun bisa
   menjadi dua penguji pertama.

## Urutan tes yang disarankan

Berikut adalah urutan yang paling hemat waktu setelah place tes bisa dibuka di HP.

1. **Q7 dan G6** di HP kamu sendiri: main 10 menit dengan sentuhan saja, catat fps di titik plot dan
   Pasar, lalu ambil screenshot layar utama.
2. **Q6**: ikuti `Q6_PUBLISHED_PLACE.md` (tangkap angka, keluar, masuk lagi, bandingkan).
3. **G7**: lima orang, HP masing-masing, tanpa dibantu. Catat setiap kali mereka bingung.
4. **Q5**: di Studio, tab Test, jalankan Local Server dengan beberapa klien sekaligus seperti di
   `DESIGNER_GATE1.md` bagian 4.

## Catatan performa

Desainer sebelumnya mengukur sekitar 30 fps di grafik maksimum pada Xiaomi 12 Lite, sedangkan
targetnya 60 fps pada kualitas bawaan perangkat. Selama ini dunia dimuat penuh karena
`StreamingEnabled` mati, dan `JuraganMap.Village` saja berisi 32.513 instance. Bila fps di HP jauh di
bawah target, ada dua langkah yang paling mungkin membantu. Langkah pertama adalah menyalakan
`StreamingEnabled` setelah dicek ulang bahwa prompt dan NPC tetap terikat. Langkah kedua adalah
mengurangi folder LookDev yang menumpuk di `JuraganMap.Village`. Kedua langkah ini adalah keputusan
desainer, sehingga agen belum mengubah apa pun.
