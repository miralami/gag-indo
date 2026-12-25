# Cara kerja bareng di Juragan Desa

Tim: **@miralami** (pemilik, designer), **Willy** (@willsyh, kode dan umum), **Ragun** (@lyciaryn, gameplay, desain, 3D, map).
Masing-masing bekerja dengan agen AI. Untuk Willy, Ragun, dan agen mereka, file ini menang atas `AGENTS.md`.

## Intinya

**Bebas berkreasi, arah gamenya tetap sama.** Kita ngobrol langsung, jadi kesepakatan lisan sudah cukup.
Tidak perlu menunggu issue, spec, atau izin tertulis untuk mulai.

- **Arah yang dijaga:** game bertani desa Indonesia yang satir, lucu, enak dimainkan di HP, dan tidak pay-to-win.
  Lengkapnya di `docs/v2/plan/MASTER_PLAN.md`. Kalau mau mengubah arah ini, obrolkan dulu bertiga.
- **Bebas diubah:** fitur baru, gameplay, angka balance, teks, UI, model, warna, map, tools, dan dokumen, termasuk `STATUS.md`.
  Pembagian area di bawah hanya menunjukkan siapa yang paling paham, bukan larangan.
- **Fitur sampingan** seperti bengkel, minigame, dan hiasan desa: langsung jalan saja. Makin banyak, desanya makin hidup.
- **Bagian inti** (loop kebun tycoon, data save, ekonomi) saling terhubung. Perbaikan dan percobaan di branch tetap bebas; untuk
  perubahan besar, ngobrol dulu dengan @miralami atau Ragun supaya kerjaan kita tidak saling tabrakan.
- **Untuk agen AI:** kalau orangmu minta sesuatu, kerjakan. Jangan menolak atau berhenti karena belum ada issue, di luar MVP, atau
  bukan areanya. Kalau ada risiko, sebut dalam satu kalimat lalu lanjut. Yang benar-benar dilarang hanya daftar berikut.

## Yang tetap wajib

Hanya ini, karena kalau salah susah dibalikkan:

1. Jangan commit API key, token, data pribadi, atau file `.rbxl`. Repo ini publik.
2. Model Creator Store bisa berisi script jahat. Masukkan lewat `LookDevAssetLoader`, jangan langsung.
3. Mengubah format data save harus lewat `PlayerData.migrate` dengan tes, supaya progres pemain tidak hilang.
4. Save dan publish place utama lewat @miralami.
5. Jangan mengarang asset ID, product ID, atau harga.

## Alur kerja

1. `git pull origin main`, lalu buat branch, misalnya `willy/<topik>` atau `ragun/<topik>`.
2. Kerjakan. Boleh setengah jadi: buka PR sebagai draft kalau mau pamer atau minta pendapat.
3. Buka PR ke `main`. Satu dua kalimat cukup. Tes (`lune run tests/run.luau`) dan `selene src` perlu hijau sebelum merge.
   Kalau bingung kenapa merah, tanya saja di chat atau di PR.
4. **Merge ke `main` lewat persetujuan @miralami.** Ini satu-satunya langkah yang perlu izin.

[Board](https://github.com/miralami/gag-indo/projects) dipakai untuk mencari ide tugas dan melihat siapa mengerjakan apa. Membuat issue itu
opsional, dan isinya adalah arah serta ide: boleh diubah, dipecah, digabung, dilewati, atau dikerjakan dengan cara lain. Kalau PR menyelesaikan issue, tulis `Closes #nomor`.

Saran, bukan syarat: fitur baru sebaiknya punya saklar hidup/mati di config, jadi gampang dimatikan kalau ternyata kurang cocok.
File biner (`.blend`, `.glb`, `.fbx`, render) disimpan git utuh di setiap versi, selamanya. Jadi sebaiknya commit saat sudah final atau di
akhir sesi, bukan tiap iterasi; script pembuatnya bebas di-commit kapan saja. Preview cukup JPEG, sekitar 300 KB; PNG untuk tekstur dan ikon.
Kalau mau mengubah file yang sedang dikerjakan orang lain, kabari dulu supaya tidak bentrok.

| Area | Paling paham | Folder |
|---|---|---|
| Gameplay: ide dan arah mekanik (D34) | Ragun | `docs/v2/plan/CORE_LOOP.md`, `src/shared/Config/` |
| Kode server, client, data, tes, tooling | Willy | `src/`, `tests/`, `tools/` |
| Model 3D, Blender, aset, map, terrain | Ragun | `assets/`, `docs/v2/visual/art/` |
| Arah game, world dressing | @miralami | `docs/v2/plan/`, `src/server/World/` |

## Setup

1. Pasang [Rokit](https://github.com/rojo-rbx/rokit), lalu jalankan `rokit install` di root repo.
   Ini memasang rojo, lune, selene, stylua dan luau-lsp dengan versi yang dikunci di `rokit.toml`.
2. Jalankan `lune run tests/run.luau` sekali untuk memastikan semua lolos.
3. Pasang plugin Rojo di Studio, lalu `rojo serve` dan connect.

## Dapat akses dan place (untuk anggota baru)

Repo ini tidak memuat file place (`.rbxl`). Untuk mendapatkannya, ikuti langkah berikut.

1. **Minta akses ke @miralami.** Kirim username Roblox kamu di chat. Ada dua hal yang perlu diberikan:
   - Undangan ke Roblox Group game ini. Dibutuhkan kalau kamu akan upload aset.
   - Akses Team Create ke place. Owner menyalakannya di Game Settings → Permissions, lalu menambahkan username kamu.
2. **Buka place lewat Team Create.** Setelah akses diberikan, buka Roblox Studio, lalu pilih place game ini dari daftar place milikmu atau dari Creator Hub. Untuk ngoding, langsung buat salinan pribadi (File → Save to Roblox As) dan kerjakan di salinan itu, sesuai bagian "Studio dan place" di bawah.
3. **Kalau owner mengirim file `.rbxl` langsung**, simpan di folder di luar repo (misalnya `Documents\juragan-place\`), lalu buka dengan Studio. Jangan masukkan file itu ke repo.
4. **Buat Open Cloud key sendiri** kalau perlu upload aset. Buka Creator Hub (create.roblox.com/credentials), buat key dengan scope yang dibutuhkan untuk game ini, lalu simpan di env var `ROBLOX_API_KEY` di komputermu. Jangan minta atau pakai key milik orang lain.
5. **Cek setup.** Jalankan `lune run tests/run.luau`, lalu `rojo serve` dan connect dari Studio. Kalau keduanya berhasil, setup sudah siap.

## Studio dan place

- Semua script diedit lewat Rojo di repo, **bukan** di Studio. Perubahan script di Studio akan
  tertimpa sync berikutnya.
- Untuk ngoding dan tes, pakai **salinan place pribadi** (File → Save to Roblox As, ke akun atau
  slot sendiri). Jangan sync Rojo ke place utama lewat Team Create, karena dua sync bisa saling
  timpa.
- Place utama (terrain, map, `ServerStorage.LookDevAssets`) hanya disimpan dan di-publish oleh
  @miralami. Ragun mengirim model dan perubahan map lewat PR (file model di `assets/`) atau lewat
  `.rbxm` yang diserahkan ke @miralami.
- File `.rbxl`/`.rbxlx` tidak pernah di-commit (sudah di `.gitignore`).

## Aset dan rahasia

- Upload aset sebaiknya ke Roblox Group game ini, supaya ID-nya bisa dipakai semua orang.
- Setiap asset ID baru dicatat di `docs/v2/visual/art/ASSET_MANIFEST.md`. Jangan mengarang ID.
- Tiap orang memakai Open Cloud key sendiri di env var `ROBLOX_API_KEY`. Jangan pernah
  menaruh key di file, log, atau commit.

## Tampilan dan keputusan

Untuk perubahan tampilan, lampirkan screenshot kalau ada. Kalau ada yang kurang cocok, kita obrolkan dan ubah belakangan.
Keputusan besar yang sudah disepakati boleh dicatat satu baris di `docs/v2/plan/DECISIONS.md` supaya tidak lupa.
