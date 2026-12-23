# Usulan: kebun yang lebih menarik

Status: DRAFT dari Ragun untuk @miralami, 2026-12-23. Belum ada kode yang diubah. Fakta di bawah dibaca dari
kode `main` (`e44adb3`), belum diuji di Studio (`UNVERIFIED`).

## Yang diminta

1. **Setuju Tahap 1** (poles tampilan dan rasa panen) dikerjakan sekarang, sebagai bagian Gate 1.
2. **Setuju arah Tahap 2** (kelangkaan terlihat sejak tanaman tumbuh) sebagai fitur pertama setelah Gate 1.

## Masalahnya

Dilihat dari kamera main, kebun terbaca sebagai 12 kotak rata dengan label, bukan kebun. Selama menunggu
panen juga tidak ada yang membuat penasaran.

| Yang terjadi sekarang | Sumber |
|---|---|
| Label petak siap panen selalu tampil di semua petak. Dua petak bersebelahan bisa bertabrakan, dan versi Inggris panjang dan pendeknya sama-sama "Ready!" | `TileLabel.luau`, `Strings.luau` |
| Panen `biasa` dan `bagus` (90% peluang dasar) memakai bunyi `ui_click`, sama seperti menekan tombol | `ActionFeel.onHarvest` |
| Saat panen hanya ada semburan partikel; hasilnya tidak terlihat masuk ke karung | `ActionFeel.onHarvest` |
| Tanaman hanya punya tiga tampilan (bibit, tumbuh, siap) dan tidak bergerak di antaranya | `FarmService.setCropVisual` |
| Kelangkaan baru diundi saat panen. Efek kilau Langka dan Sultan di tanaman sudah ada, tetapi tanaman sekali panen langsung hilang sebelum sempat menampilkannya | `FarmService.doHarvest` |

Yang sudah ada dan tetap dipakai: minigame Mencangkul dan Babat, model 12 tanaman di `assets/crops`, lima
tingkat kelangkaan, dan risiko cuaca serta hama.

## Tahap 1: poles, sebelum Gate 1

Tidak mengubah harga, waktu tumbuh, peluang, atau data save.

| # | Perubahan | Siapa |
|---|---|---|
| 1 | **Satu label saja.** Hanya petak terdekat yang bertulisan. Petak lain memberi tanda lewat tanamannya | Willy |
| 2 | **Tanaman siap panen terlihat siap.** Bergoyang pelan dan sesekali berkilau, dengan versi ringan untuk HP lemah | Willy |
| 3 | **Panen terasa mantap.** Tanaman tercabut, tanah muncrat, hasil melompat ke pemain, dan ada bunyi cabut sendiri. Nadanya naik kalau panen beruntun | Willy, bunyi dari @miralami |
| 4 | **Siluet lebih kuat.** Cek ukuran di kamera main. Padi (3,2 stud) ada di batas bawah aturan 3 sampai 6 stud, dan bawang (2,4) di bawahnya | Ragun |
| 5 | **Pinggir kebun hidup.** Orang-orangan sawah, parit kecil, ember, dan ayam. Hanya di 5 stud terluar, sesuai D23 | Ragun |

**Selesai kalau:** di ukuran HP, dari gerbang kebun, orang yang belum pernah main bisa menunjuk petak yang siap
panen tanpa membaca tulisan, dan tidak ada label yang bertabrakan.

## Tahap 2: kelangkaan terlihat sejak tumbuh, setelah Gate 1

**Idenya:** kelangkaan diundi saat menanam, disembunyikan, lalu mulai terlihat saat tanaman masuk tahap
"tumbuh" (sepertiga waktu). Padi Sultan mulai berpendar emas, jadi pemiliknya deg-degan menunggu dan pemain lain
melihatnya dari jalan.

**Kenapa ini dulu:** efek kilaunya sebagian besar sudah ada, dan ini memberi alasan untuk berkunjung ke kebun
orang. Kalau Maling (`PLAN.md` §5) dibuat nanti, targetnya sudah tersedia.

Yang harus dijaga:

- **Minigame panen tetap berguna.** Sekarang peluang memakai rata-rata nilai tanam dan panen. Usulan: nilai tanam
  menentukan undian awal, lalu panen yang bagus memberi peluang naik satu tingkat.
- **Ekonomi tidak berubah diam-diam.** Peluang akhir dibandingkan dengan yang sekarang lewat simulasi.
- **Tidak bisa diintip.** Hasil undian tetap di server sampai waktunya terlihat, karena atribut petak terbaca oleh klien.
- **Sesi pertama tetap sama.** `FirstSession.getHarvestTier` mengatur hasil panen awal dan harus ikut dipindah.
- **Tanaman panen berulang** (kopi, tembakau, dan lainnya) diundi ulang setiap kali mulai tumbuh lagi.

**Selesai kalau:** saat dites 3 sampai 4 orang, ada yang memanggil temannya untuk melihat tanamannya tanpa disuruh.

## Ide yang disimpan dulu

Tidak diminta sekarang. Dinilai lagi setelah Tahap 2 terbukti seru.

- **Gangguan kecil:** ayam tetangga mematuk atau tanaman kehausan. Diurus dapat bonus, dibiarkan tidak rugi besar.
- **Panen raksasa:** empat petak bersebelahan menyatu jadi satu tanaman yang harus dipanggul ke pasar.
- **Cara panen berbeda:** singkong ditarik, padi disabit, durian ditangkap saat jatuh.

## Pertanyaan untuk @miralami

1. Tahap 1 boleh masuk daftar **Next** di `STATUS.md`? Saran: ya, digabung ke baris G4.
2. Apakah semua pemain boleh melihat tanaman langka milik orang lain? Saran: ya, itu inti idenya.
3. Seberapa ramai pinggir kebun boleh diisi? Saran: tiga sampai empat properti per kebun, supaya tetap rapi (D23).
