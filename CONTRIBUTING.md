# Cara kerja bareng di Juragan Desa

Tim: **@miralami** (pemilik, designer, satu-satunya yang menyetujui merge ke `main`), **Willy** (@willsyh, kode
dan umum), **Ragun** (@lyciaryn, desain, 3D, map). Masing-masing bekerja dengan agen AI. Aturan umum untuk
agen ada di `AGENTS.md` (Claude Code membacanya otomatis lewat `CLAUDE.md`). Agen Willy dan Ragun juga
wajib mengikuti file ini. Kondisi proyek dan pekerjaan berikutnya ada di `STATUS.md`.

## Aturan merge

- `main` adalah branch kerja utama sejak 22 Nov 2026. Hanya @miralami (dan agen AI miliknya)
  yang push langsung ke `main`. Willy dan Ragun selalu lewat Pull Request.
- `CODEOWNERS` menunjuk @miralami untuk semua file, dan `main` mewajibkan review dari code owner.
  Artinya PR hanya bisa di-merge setelah @miralami menyetujuinya.
- CI (workflow **Tests**, job `unit`) harus hijau: `lune run tests/run.luau` dan `selene src`.
- Branch `track/*` adalah branch lama agen dan tidak dipakai lagi. Jangan push ke sana.

## Ambil tugas

Semua tugas ada di board [Juragan Desa](https://github.com/miralami/gag-indo/projects). Willy dan Ragun punya tab sendiri di sana.

1. Ambil kartu **Siap dikerjakan** milikmu dengan prioritas tertinggi. Tugas tanpa nama boleh diambil siapa saja:
   assign ke diri sendiri dulu.
2. Geser ke **Dikerjakan**. Satu tugas aktif per orang.
3. Buka PR dengan `Closes #nomor`, lalu geser kartunya ke **Review**. Kartu pindah ke **Selesai** saat issue tertutup.
4. Kalau tertahan, tulis alasannya di issue dan tambah label `butuh owner`.
5. Menemukan bug? Buat issue dengan template **Bug**. Repo ini publik: jangan menulis key, token, atau data pribadi.

## Branch

- Willy: `willy/<topik>`, contoh `willy/fix-bribe-cooldown`.
- Ragun: `ragun/<topik>`, contoh `ragun/pasar-stall-model`.
- Satu topik per branch, PR kecil lebih cepat direview.
- `main` bergerak cepat. `git pull origin main` sebelum mulai, dan
  rebase ke `main` terbaru sebelum buka PR.

## Pembagian area

| Area | Pemilik utama | Folder |
|---|---|---|
| Gameplay, server, client, data, remotes | Willy | `src/server`, `src/client`, `src/shared` (selain visual) |
| Tes, tooling, CI | Willy | `tests/`, `tools/`, `.github/workflows/` |
| Model 3D, Blender, aset, map, terrain | Ragun | `assets/`, `docs/v2/visual/art/` |
| Teks pemain | Willy (Ragun cek bahasa) | `src/shared/Strings.luau` |
| World dressing dan dokumen visual | @miralami | `src/server/World/`, `docs/v2/visual/` |
| Keputusan desain, verdict visual | @miralami | `docs/v2/plan/DECISIONS.md` |

Dua orang jangan mengubah file yang sama di waktu yang sama. Kalau harus, bilang dulu di chat.
Fitur tambahan boleh dibuat di samping MVP, asal MVP tetap sampai (D26). Syaratnya: tugas P0 milikmu tidak tertunda,
fitur punya saklar hidup/mati di config, punya tes, dan tidak mengganggu sesi pertama. Buat issue dulu dengan label
`fitur tambahan`, lalu ambil tugas dari board (lihat "Ambil tugas").

## Setup

1. Pasang [Rokit](https://github.com/rojo-rbx/rokit), lalu jalankan `rokit install` di root repo.
   Ini memasang rojo, lune, selene, stylua dan luau-lsp dengan versi yang dikunci di `rokit.toml`.
2. Kalau butuh paket Wally di `Packages/`, jalankan `wally install` (tes dan CI tidak memerlukannya).
3. Jalankan `lune run tests/run.luau` sekali untuk memastikan semua lolos.
4. Pasang plugin Rojo di Studio, lalu `rojo serve` dan connect.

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

## Review visual

Perubahan yang mengubah tampilan dilampiri screenshot Studio di PR. Keputusan apakah tampilan
dipakai tetap di @miralami.

## Arah proyek

Arah dan keputusan desain dipegang @miralami. File arah (`docs/v2/plan/MASTER_PLAN.md`,
`docs/v2/plan/DECISIONS.md`, `STATUS.md`, `AGENTS.md`) hanya diubah oleh @miralami, jadi agen Willy dan Ragun
menulis perubahan status di deskripsi PR, bukan di `STATUS.md`. Kalau menurutmu arahnya perlu diubah, tulis usulannya di deskripsi PR atau di chat.
Agen AI kalian sudah diberi aturan yang sama, jadi cukup minta tugas ke agen seperti biasa.
