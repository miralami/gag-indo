# Fitur ke depan: asumsi, algoritma, urutan

Status: USULAN agen, 2026-12-24, atas permintaan owner. Angka di sini tebakan awal untuk diuji, bukan keputusan.

**LEWAT MVP** menandai semua yang tidak dibutuhkan Gate 1. Boleh dikerjakan (D26, D27), asal punya saklar di config dan sesi pertama
tidak bertambah rumit: terbuka lewat pangkat, bukan di menit pertama.

## Yang sudah jadi dan sudah lewat MVP

| Fitur | Saklar | Catatan |
|---|---|---|
| Motor dan becak | `Config/Motor` | dari Ragun |
| Jemuran di halaman | `Config/Jemuran.enabled` | Petani ke atas; 8 hasil, 60 detik matahari, harga x1,25 |
| Kebun tycoon (D33): mesin, pesanan, hansip | `Config/Mesin`, `Config/Pesanan`, `Config/Patroli` | lihat `CORE_LOOP.md`; belum dilihat di Play |
| Siang dan malam | `DayCycle.ENABLED` | tampilan dan suara saja; yang memakai jam untuk aturan baru jemuran |

## Asumsi

1. Sekali main 10 sampai 20 menit, di HP, sering sambil mengerjakan hal lain. Satu hari di game 24 menit, jadi satu sesi melihat siang
   dan malam. **Belum diuji dengan orang.**
2. Tujuan berikutnya harus terlihat dalam 5 menit. Dari Petani (Rp 750) ke Juragan (Rp 10.000) sekarang jarak yang paling kosong.
3. Alur uang per menit naik karena alat dan pilihan, bukan karena menunggu lebih lama.
4. Orang kembali karena ada yang sedang berjalan (jemuran, ternak, kopi) dan karena ada orang lain, bukan karena hadiah harian saja.
5. Curang harus selalu lebih cepat dan selalu lebih berisiko. Fitur jujur yang mengalahkan oplosan merusak satirenya.

## Aturan hitung untuk semua fitur baru

- **Patokan:** `P` = uang per menit pemain jujur di pangkat itu, diukur dari run bot, bukan dikira-kira.
- **Bonus fitur jujur:** paling banyak +25% per hasil, dan semua bonus jujur digabung tidak lebih dari x1,6. Oplosan dan Tengkulak Gelap
  tetap di atasnya.
- **Harga bangunan:** `P x menit`, dengan 5 menit untuk yang pertama, lalu 15 dan 40. Balik modal paling lama 3 kali menit itu.
- **Waktu tunggu:** ditambah hanya kalau server mengecek syaratnya (matahari, pakan, bahan). Waktu yang lewat saat pemain keluar dihitung
  sekali saat masuk, dibatasi satu putaran, supaya tidak menumpuk.
- **Kejadian acak:** pakai undian yang kekurangannya diingat: `peluang = dasar x (1 + gagal berturut-turut)`, dibatasi 100%. Tidak ada
  pemain yang sial terus.
- **Data save:** satu tabel per fitur, lewat `PlayerData.migrate` dengan tes. Fitur dimatikan berarti datanya diam, tidak hilang.

## Halaman lahan (zona yang sudah ada di peta, semua LEWAT MVP)

| Urutan | Zona | Cara kerja | Algoritma | Leluconnya |
|---|---|---|---|---|
| jadi | Jemuran | jemur, tunggu matahari, angkat | detik cerah dihitung server; hujan dan malam berhenti | "Doakan tidak hujan" |
| 1 | Lumbung | simpan dan ambil di tempatnya, tidak hanya dari HP | memakai gudang yang ada; papan menunjukkan harga naik atau turun | tikusnya minta jatah |
| 2 | Dapur olahan | 3 hasil jadi 1 olahan: keripik singkong, kopi bubuk, sambal | harga = jumlah bahan x 1,25, dibatasi 1 tungku per 90 detik; tier olahan = tier bahan terendah | izin edar diurus "besok" |
| 3 | Kompos | sisa panen jadi pupuk kandang | 5 panen = 1 pupuk; sifat `organik` tetap | baunya sampai ke Pak RT |
| 4 | Kandang | ayam dan pakan, telur dijual | 1 telur per ayam per 4 menit kalau ada pakan; tanpa pakan berhenti, ayam tidak mati | ayam kabur ke tetangga |
| 5 | Rumah | dibangun bertahap, hanya untuk gaya | 4 tahap, harga dari aturan di atas; `housing` sudah ada di save | rumah besar menaikkan kecurigaan |

## Malam yang punya guna (LEWAT MVP, D19 Q4: setelah Gate 1)

- **Ronda:** pemain memukul kentongan di pos ronda. Selama 3 menit laporan palsu dan sabotase di lahan tetangganya gagal. Imbalan: Nama
  Baik +1, paling banyak 3 per malam.
- **Pasar malam:** pukul 19:00 sampai 22:00 satu lapak membeli satu jenis hasil dengan harga x1,4 untuk 20 hasil pertama di server.
  Jenisnya dipilih dari yang paling jarang terjual hari itu, jadi harga pasar ikut seimbang.
- **Curang lebih aman di malam hari:** Sus dari oplosan x0,8 saat gelap, tetapi razia yang kena jadi VIRAL dua kali lebih sering.

## Desa dan kendaraan (LEWAT MVP)

Dari daftar Ragun (`ragun/tempat-desa`), setelah peta tahap 2: bengkel, lalu pedagang buah, lalu toko tani. Naik angkot memakai jalur yang
sama dengan `VillageLife`: naik di halte, tetap bisa membuka HP, turun di halte berikutnya.

## Baju dengan buff (LEWAT MVP, owner 2026-12-26, D43)

Tiap baju memberi bonus kecil. Bonusnya tetap jalan walau pemain memilih tampil dengan karakter aslinya: yang dihitung `equipped`, bukan yang
terlihat (`Cosmetics.shown`). Angkanya belum ada.

## Urutan yang disarankan

1. Gate 1 dulu: HP asli, sepuluh pemain, place yang diterbitkan, lima orang (semuanya butuh owner).
2. Lumbung, lalu dapur olahan. Dua ini mengisi jarak Petani ke Juragan tanpa sistem baru yang besar.
3. Pasar malam, karena suasananya sudah ada.
4. Peta tahap 2 dengan bengkel.
5. Kandang, ronda, rumah.

Berhenti dan nilai lagi setelah nomor 2: kalau pemain tes tidak memakai jemuran dan dapur, masalahnya di tujuan (#25), bukan di jumlah fitur.
