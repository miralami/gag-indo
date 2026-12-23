# Tempat di desa yang punya tujuan

Status: DAFTAR IDE dari Ragun, 2026-12-24. Belum ada kode atau model. Harga dan angka sengaja belum ditulis: ditentukan lewat tes main.

## Aturan: kapan sebuah tempat layak dibuat

1. **Pulang membawa hasil.** Ada yang berubah di kebun, kendaraan, uang, atau nama baik pemain.
2. **Ada alasan datang ke sana,** bukan sekadar menu yang bisa dibuka dari HP.
3. **Ada pilihan atau risiko.** Murah tapi mencurigakan, atau mahal tapi aman.
4. **Lucu dan khas desa.** Kalau cocok di game tani mana pun, belum selesai.

## Enam tempat yang diminta

| # | Tempat | Yang dilakukan pemain | Hasil yang dibawa pulang | Pilihan atau leluconnya | Tersambung ke |
|---|---|---|---|---|---|
| 1 | **Bengkel** | Parkir motor atau becak di dongkrak, pilih bagian, lihat montir memasangnya | Mesin (lebih cepat), ban (lebih lengket), keranjang (muat lebih banyak), cat dan klakson | Knalpot brong: kencang, tapi berisik dan menarik perhatian polisi. "Sebentar lagi, Bos" selalu lama | `Config/Motor`, Sus |
| 2 | **Toko alat tani** | Coba cangkul di petak contoh sebelum membeli | Cangkul, gembor, karung, sabit, nanti traktor tangan | Barang "asli tapi KW": murah, bisa patah di tengah panen | `Config/Tools` (alatnya sudah ada) |
| 3 | **Toko bahan tani** | Pilih pupuk, angkut karungnya, tabur sendiri di petak | Tumbuh lebih cepat atau peluang mutu lebih baik; obat hama | Kandang: lambat, sifat `organik` tetap. Kimia: cepat, `organik` hilang. Oplosan: paling cepat, barang jadi panas | `fertilised`, `TraitService`, `CheatService` |
| 4 | **Pakan dan ternak** | Beli ayam dan pakan, beri makan, ambil hasilnya | Telur untuk dijual, kotoran jadi pupuk kandang untuk nomor 3 | Lupa diberi makan: ayam kabur ke kebun tetangga dan mematuk tanamannya | Sistem baru, butuh data save |
| 5 | **Pedagang buah** | Lihat papan "Dicari hari ini", antar buah yang diminta | Harga lebih tinggi dari pasar, jumlahnya terbatas | Menawar lewat obrolan. Kelamaan menawar, dia pura-pura pergi | `MarketService`, `QuestService` |
| 6 | **Dealer motor, mobil, traktor** | Naik di showroom, test drive satu putaran, lalu beli atau kredit | Kendaraan milik sendiri; pikap untuk angkut banyak; traktor mengerjakan satu baris | "DP murah": nunggak, penagih utang mengambil motormu di depan warga | `DebtService`, `MotorService`, butuh data save |

Traktor baru dijual setelah game bisa menanam satu baris sekaligus (BUG-039).

## Usulan tambahan supaya desa hidup

| Tempat | Tujuannya | Leluconnya |
|---|---|---|
| **Pom mini / bensin eceran** | Kendaraan butuh bensin; tangki kosong tetap bisa jalan, hanya pelan | Botol bensin campur, motor batuk-batuk |
| **Tukang tambal ban** | Ban bisa bocor di jalan rusak; tambal lewat minigame pendek | Paku di jalan itu mencurigakan, dekat sekali dengan bengkelnya |
| **Gudang koperasi** | Simpan panen, jual saat harga naik | Pengurusnya "sedang rapat" kalau ditagih |
| **Penggilingan padi** | Padi jadi beras yang lebih mahal, tapi harus diantar dan ditunggu | Antreannya bisa dilewati dengan rokok titipan |
| **Pangkalan ojek dan kurir** | Kerja sampingan pakai motor: antar orang atau paket dalam batas waktu; penolong pemain yang bangkrut | Penumpang yang salah alamat terus |
| **Kolam pemancingan** | Kegiatan santai sambil menunggu panen, ikannya dijual ke lapak ikan | Dapat sandal, lalu ada yang mengaku itu sandalnya |
| **Pos ronda malam** | Pemain bergiliran jaga; memukul kentongan mempersempit gerak maling | Yang ronda malah main gaple |
| **Panggung hajatan** | Acara seluruh server: warga menyumbang hasil panen, semua dapat bonus sementara | Amplop kosong ketahuan dan diumumkan lewat pengeras suara |

## Kenapa ini jadi hidup: satu lingkaran

> Bahan tani → kebun → panen → angkut dengan kendaraan → jual ke pedagang buah atau pasar → uang ke bengkel atau dealer → sekali angkut lebih banyak

Ternak memberi pupuk ke kebun, dan sisa panen jadi pakan ternak. Pemain bertemu di jalan karena tempatnya berjauhan, dan di
situlah nyolong, razia, dan gosip terjadi.

## Urutan yang disarankan

1. **Bengkel.** Motor dan becak sudah bisa dinaiki, jadi hasilnya langsung terasa. Versi pertama: mesin, ban, keranjang, dan cat.
2. **Pedagang buah.** Kecil, memakai sistem jual yang sudah ada, dan memberi alasan menanam jenis lain.
3. **Toko alat dan bahan tani,** satu bangunan dua sisi. Mulai dari alat yang sudah ada, lalu tiga pupuk.
4. **Tanam per baris, lalu dealer** dengan traktor dan motor milik sendiri.
5. **Ternak dan pakan,** paling akhir karena sistemnya baru semua.

Satu tempat dibuat sampai enak dulu sebelum tempat berikutnya. Tiap tempat punya saklar di config.

## Yang dijaga

- Kendaraan, peningkatan, dan ternak disimpan lewat `PlayerData.migrate` dengan tes, supaya progres pemain tidak hilang.
- Tidak pay-to-win: semua ini dibeli dengan uang di dalam game.
- Merek, logo, dan nama toko selalu karangan.
- Sesi pertama pemain baru tidak bertambah rumit: tempat-tempat ini terbuka bertahap lewat pangkat.
- Letak di peta dibicarakan dengan @miralami, karena petanya masih dirombak.
