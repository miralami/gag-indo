# Core loop: kebun sebagai game tycoon

**Untuk Ragun, Willy, dan agen mereka.** Arah dari owner, 2026-12-25 (D33). **Tycoon adalah intinya dan sudah diputuskan.** Yang terbuka: mau
digabung dengan apa, dan detail mekaniknya. Untuk itu owner terutama ingin tafsiran Ragun, karena Ragun paham gameplay. Semua di luar "Yang
pasti" adalah usulan agen: boleh diubah, dibuang, atau diganti ide lain.

**Versi pertama sudah jalan di kode (2026-12-25, `LUNE-ONLY`, belum dilihat di Play).** Isinya di bawah, "Yang sudah dibangun". Itu bahan untuk
dinilai, bukan keputusan: tiap bagian punya saklar `enabled` sendiri dan boleh dirombak.

## Yang pasti (dari owner)

1. **Intinya tycoon.** Kebun harus terasa seperti game tycoon sungguhan: upgrade dan mengelola lahan adalah permainan utamanya.
2. Ada automasi, dan ada teknologi yang membuka mekanik baru.
3. Tycoon ini digabung dengan mekanik lain sebagai lapisan di atasnya, bukan pengganti intinya. Pasangannya **belum diputuskan**.
4. Ambil contoh dari game yang sudah terbukti, di dalam atau di luar Roblox. Jangan mengarang mekanik inti dari nol.

## Kenapa sebelumnya belum terasa tycoon

Dibaca dari kode `main` (`35955c0`), tidak dites di Studio.

| Sekarang | Sumber |
|---|---|
| Alat hanya mengubah angka: tiga jalur, dua tingkat, habis dibeli dengan Rp 2.160 | `Config/Tools` |
| Traktor belum dijual karena belum punya fungsi | `Config/Tools` (BUG-039) |
| Automasi cuma satu: buruh yang memanen 5 hasil per 20 detik. Tidak menanam, mengangkut, atau menjual | `Config/Worker`, `WorkerService` |
| Panen sempurna pakai tangan hampir sama dengan buruh: peluang Super ke atas sekitar 19% lawan 17% | `RarityService`, `Game.autoQuality` |
| Dapur, kandang, dan kompos di halaman masih pajangan. Baru jemuran yang berfungsi | `FUTURE.md` |
| Kelangkaan baru diundi saat panen, jadi menunggu terasa kosong | `FarmService.doHarvest` |

## Usulan inti: kerja tangan, macet, beli mesin

Pemain mengerjakan sesuatu dengan tangan sampai kewalahan, lalu membeli mesin untuk itu. Kemacetannya pindah ke langkah berikutnya, dan itu
jadi tujuan baru.

| Langkah | Tangan | Alat | Mesin atau orang |
|---|---|---|---|
| Tanam | satu guludan per ayunan (sudah ada) | bajak: satu petak | traktor: beberapa petak |
| Air | belum ada | buka pintu air | pompa (model `rumah_pompa` sudah ada) |
| Panen | satu guludan per ayunan (sudah ada) | sabit besar: satu petak | buruh (sudah ada), lalu mesin panen |
| Angkut | karung (sudah ada) | gerobak, motor (motor sudah ada) | buruh angkut, pikap |
| Olah | jemuran (sudah ada) | dapur | penggilingan |
| Jual | jalan ke Pasar (sudah ada) | papan pesanan | truk langganan |

Tiga patokan:

- Tiap upgrade menghapus satu kerjaan tangan atau membuka satu kerjaan baru, bukan sekadar +10%.
- Tiap upgrade kelihatan di lahan, jadi orang lewat tahu siapa yang sudah juragan.
- Mesin tidak boleh membuat pemain cuma menonton. Ini risiko umum game automasi, dan alasan perlunya pasangan di bawah.

## Digabung dengan apa?

| | Pasangan | Contoh yang sudah ada | Jadinya di kita | Risiko |
|---|---|---|---|---|
| A | **Diincar polisi** | Schedule I: tanam, rekrut pekerja, automasi, dan polisi yang melihatmu | Makin besar kebun, makin diincar. Oplosan mempercepat produksi, tapi harus disembunyikan | NPC harus terasa adil di layar HP |
| B | **Tanaman langka** | Grow a Garden | Mesin mengurus yang biasa. Yang langka sudah kelihatan saat tumbuh dan lebih bagus dipanen tangan | Sendirian, mirip game kebun lain |
| C | **Maling malam** | Grow a Garden 2, Steal an Egg | Kebun besar perlu pagar, anjing, dan satpam | Pemain baru bisa kesal, jadi perlu aturan aman |
| D | **Pesanan** | Hay Day | Pesanan menentukan apa yang ditanam dan diolah | Kurang tegang kalau sendirian |

**Saran agen: lapisan A dulu, B sebagai bumbu.** Schedule I sudah menggabungkan automasi dengan polisi, dan bahan kita sudah ada:
oplosan, Sus, razia, Tengkulak Gelap, buruh. B sejalan dengan usulan Ragun di `docs/improvements/KEBUN_PROPOSAL.md`, Tahap 2. C dan D bisa
menyusul. Kebun plus automasi saja sudah ada di Roblox (Build A Farm Factory), jadi pasangannya yang membuat game kita beda.

## Yang sudah dibangun

| Bagian | Isi | Atur di |
|---|---|---|
| Mesin | delapan jalur, 19 tingkat, dari Bajak Kerbau sampai Truk Sayur | `Config/Mesin` |
| Buruh | panen, tanam, angkut; disewa per 5 menit | `Config/Worker` |
| Dapur | 3 hasil jadi 1 olahan, harganya naik seperempat | `Config/Mesin`, `Config/Traits` |
| Pesanan (D) | tiga pesanan di HP > Tugas, dibayar 1,6 kali harga dasar | `Config/Pesanan` |
| Langka terlihat (B) | diundi saat tanam, terlihat sejak sepertiga tumbuh; babat yang bagus bisa menaikkannya | `Config/Game` |
| Hansip (A) | keliling dari lahan ke lahan, hanya tahu yang ia lihat, bisa diajak ngopi | `Config/Patroli` |
| Pangkat | Tuan Tanah dan Sultan Desa | `Config/Game` |

Harga diatur dengan `lune run tools/economy/sim_tycoon.luau`. Mesin menunggu tiga menit sebelum memanen yang Langka atau Sultan: kalau
disisakan selamanya, tanaman langka memenuhi lahan dan kebun berhenti. Bentuk mesin masih dari part (`shared/MesinModel`); model Ragun
tinggal ditaruh di `ServerStorage.MesinModels` dengan nama tingkatnya, misalnya `traktor`.

**Ditambah 2026-12-25 (atas permintaan owner):** inventory yang kelihatan (Tas), peta petak dengan rencana tanam per petak, semua upgrade di satu
halaman, dan Mandor yang bilang apa yang sedang macet lalu menandai upgrade yang membukanya (`Config/Kebun`, `jam` dan `cures`). Inilah bentuk
"kerja tangan, macet, beli mesin" yang bisa dibaca pemain.

**Belum ada:** maling malam (C), pagar dan anjing, mesin yang bergerak di lahan, menaruh mesin sendiri, tujuan setelah sekitar lima jam.

## Pertanyaan untuk Ragun

1. Pasangannya A, B, C, D, campuran, atau yang lain sama sekali?
2. Mesin dan bangunan ditaruh bebas oleh pemain, atau di tempat yang sudah ditentukan? Ini yang paling mengubah peta dan kode.
3. Mesin pertama apa yang bikin orang bilang "wah", dan di menit ke berapa?
4. Upgrade mana yang paling enak dilihat berubah di lahan?

Jawab di mana saja: edit file ini, buka PR, atau obrolkan langsung. Prototipe kecil juga jawaban.

## Yang perlu diingat

- D30: tidak ada panel surya, dan pompa hanya sebagai upgrade belakangan.
- Issue #25 (progresi) dipegang Willy dan membahas kurva harga yang sama. Kabari Willy sebelum mengubah angka.
- Sesi pertama tetap sederhana: mesin terbuka lewat pangkat. Data save baru lewat `PlayerData.migrate`.
- Pass Auto-Panen sudah memberi buruh gratis. Automasi baru jangan sampai jadi pay-to-win.

## Sumber

Info game lain berasal dari ringkasan pencarian web, 2026-12-25. Gamenya belum dicoba, dan sebagian sumbernya panduan buatan fans.

- Schedule I: [Steam](https://store.steampowered.com/app/3164500/Schedule_I), [pekerja](https://www.pcgamer.com/games/sim/schedule-1-employees-workers), [polisi](https://www.destructoid.com/?p=1040560)
- [Grow a Garden](https://www.pcgamer.com/games/survival-crafting/i-played-the-roblox-hit-thats-pulled-in-10-billion-visits-and-while-im-not-sold-on-it-i-can-see-how-its-cultivated-a-mass-following), [Grow a Garden 2, maling malam](https://gag2tools.com/night-stealing/), [Steal an Egg](https://games.gg/roblox/guides/steal-an-egg-beginner-guide/)
- [Hay Day](https://www.gamezebo.com/walkthroughs/hay-day-walkthrough/), [Build A Farm Factory](https://build-a-farm-factory-wiki.pages.dev/)
- Risiko automasi: [analisis genre factory builder](https://leafwing-studios.github.io/Emergence/high-level/genre-analysis.html)
