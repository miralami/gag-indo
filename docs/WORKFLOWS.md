# Peta workflow

Agen: tiap owner minta sesuatu, **cari barisnya di sini dulu**, baru mulai. Ikuti urutannya; jangan bikin jalan sendiri. Tidak ada
barisnya, atau tandanya `?`: tanya owner satu kalimat, lalu tulis jawabannya di sini. Workflow yang berubah diganti di sini, di commit yang sama.

Tanda: `OK` pernah dipakai dan hasilnya jadi (ada buktinya di git). `?` jejaknya tidak lengkap, owner perlu melengkapi.

## Cari cepat

| Kalau owner bilang | Buka | Yang memutuskan |
|---|---|---|
| "bikin ikon", "gambar kecil", "ikonnya jelek" | [1. Ikon](#1-ikon-ok) | Owner, dari lembar contoh |
| "UI", "halaman", "menu", "tampilannya kayak..." | [2. Layar dan UI](#2-layar-dan-ui-ok) | Owner memilih mockup |
| "bikin model", "bangunan", "kendaraan", "kok aneh modelnya" | [3. Model 3D](#3-model-3d-ok) | Owner memberi gambar acuan |
| "NPC", "bajunya", "orangnya" | [4. NPC dan baju](#4-npc-dan-baju-) | Owner memilih baju |
| "map", "pindahin", "tata", "lahan" | [5. Map](#5-map-ok) | Owner memilih denah |
| "rumput", "tanah", "tekstur" | [6. Tanah dan tekstur](#6-tanah-dan-tekstur-ok) | Owner, dari foto Studio |
| "suara", "musik" | [7. Suara](#7-suara-ok) | Owner, dengan telinga |
| "langit", "malam", "cahaya", "hujan" | [8. Cahaya dan langit](#8-cahaya-dan-langit-ok) | Owner, dari foto Studio |
| "fitur", "mekanik", "mau ada..." | [9. Fitur](#9-fitur-gameplay-ok) | Owner atau Ragun |
| "harga", "kemurahan", "grindy" | [10. Angka ekonomi](#10-angka-ekonomi-ok) | Default aman, owner menyetujui |
| "bug", "error", "kok nggak bisa" | [11. Bug](#11-bug-ok) | Agen |
| "tes buta", "nilai", "bagus nggak" | [12. Tes buta](#12-tes-buta-dan-bukti-ok) | Owner membaca skornya |
| "upload", "aset" | [13. Upload](#13-upload-aset-ok) | Agen; publish hanya owner |
| "thumbnail", "ikon game", "promosi" | [14. Thumbnail](#14-thumbnail-dan-ikon-game-) | Owner |

## Berlaku untuk semuanya

Yang terlihat mata **tidak dikarang di kode**: gambar acuan atau pilihan owner dulu, baru dibuat. Selesai berarti sudah dilihat di Studio, dicatat di
`STATUS.md`, di-commit dan di-push. Belum ada "acc" yang jelas: issue berlabel `belum di-acc`.

**Langkah yang butuh orang** (gambar dari Gemini, memilih mockup, "acc") tidak menghentikan sesi: agen menyiapkan bahannya, menulisnya di tabel di bawah,
memakai pengganti sementara yang ditandai, lalu lanjut ke pekerjaan berikutnya. Semua langkah lain jalan otomatis tanpa bertanya.

## Menunggu owner

| Apa | Yang perlu dilakukan | Sementara ini |
|---|---|---|
| Gambar keranjang panen (`raw_v4/ekstra_keranjang.jpeg`) | Bilang mau dipakai untuk apa | Belum dipakai |
| Baju baru di Tas, seragam Bejo | Pilih: baju katalog Roblox, atau gambar dari Gemini | Gambaran skrip (`tools/clothes_draw.py`) |
| Jendela Tas | Setuju dengan bentuknya, atau minta mockup lain | Sudah dibuat tanpa mockup, dari gambar acuan owner |
| Baju penagih utang | Pilih baju baru: tes buta tidak mengenalinya (2 dari 10) | Baju pilihan November |
| Thumbnail game | Pilih dari enam gambar di `docs/v2/visual/art/thumbnails/` dan urutannya, lalu tulisannya (#31) | `Thumbnail.jpeg` lama |

## 1. Ikon `OK`

Prompt dari agen, lembar gambar dari owner di **Gemini** (latar magenta), lalu `icon_redraw.py`, `icon_vectorize.py`, `icon_tweaks.py`, lihat lembar
contoh, owner setuju, `icon_upload.py`, `IconMap`, `ASSET_MANIFEST`. Prompt dan langkah lengkap: [ICONS.md](v2/visual/art/ICONS.md).

## 2. Layar dan UI `OK`

1. Kumpulkan acuan: gambar dari owner, dan `docs/v2/visual/UI_REDESIGN_PLAN.md`.
2. **Mockup HTML** ukuran HP, dua sampai empat versi, di `docs/v2/visual/mockups/`. Pakai warna `Visuals` dan ikon yang sudah ada.
3. Tes buta antar versi, lalu **owner memilih**. Contoh: `git show 6ef27f5e:docs/v2/visual/mockups/menu_v9_1_toko.html`.
4. Baru kode: bagian dari `UI/Kit`, warna dari `Visuals.kit`, teks di `Strings` (id dan en).
5. Foto di Studio, ukuran HP dulu.

Sebelum HTML, layar pertama (November) berasal dari **Figma dan Stitch** yang digabung (`git show 42679ea:docs/v2/visual/mockups/juragan-ui.tokens.md`).

## 3. Model 3D `OK`

1. Agen menulis prompt; owner membuat gambar acuan di **Gemini** dan menaruhnya di `assets/<nama>/refs/` (tidak masuk git). Contoh prompt: `docs/v2/visual/mockups/PROMPT_LOBBY.md`.
2. **Blender** lewat skrip: `assets/<nama>/build_<nama>.py`, 1 unit = 1 stud. Skala dari `ART.md`, "Scale". Hasil: `.glb`, `boxes.json`, tekstur.
3. Render pratinjau, bandingkan dengan acuan, perbaiki.
4. `python tools/model_upload.py`, catat ID, pasang lewat alat di `tools/studio/` (contoh `bengkel_build.luau`), di mode Edit.
5. Foto di Play, tes buta.

Model Creator Store hanya lewat `LookDevAssetLoader` (AGENTS.md, "Hard limits").

## 4. NPC dan baju `?`

1. Badan: salin rig berpakaian di `ReplicatedStorage.VillageLife.Templates` (`NpcFactory.villager`). Badan kotak hanya cadangan.
2. Baju: yang jadi dipakai adalah **baju katalog Roblox pilihan owner** (2026-11-21, `R7_*`). Percobaan sebelumnya, digambar lewat skrip, diganti.
3. `?` Untuk baju baru yang dijual di game: owner memilih dari katalog, atau gambar dari Gemini? Belum diputuskan. `tools/clothes_draw.py` hanya sementara.

## 5. Map `OK`

1. Denah dulu, sebagai gambar: `tools/studio/village_lahan.py` (denah), dua atau tiga opsi. **Owner memilih**, tes buta kalau ragu.
2. `village_plan_d.py` mengubahnya jadi rencana, `village_build.luau` membangun di Edit. Langkah pasangnya: `STATUS.md`, "Next", nomor 1.
3. `steps.check()`, lalu `grass_paint` (`clear`, `paint`). Yang diganti disimpan di `ServerStorage.Backup_*`.
4. Memindah sebagian saja (contoh: angka delapan, 2026-12-26): `lobby_pindah.luau`, cadangan dulu, lalu geser, lalu `paint`. Alat masuk Studio lewat Rojo dengan `lobby.project.json`.
5. Menambah isi lobby (contoh: 2026-12-26): gambar Gemini yang dipilih owner → model di `assets/lobby/build_lobby.py` → `render_preview.py` → `tools/model_upload.py` → `python tools/studio/lobby_tool.py` → `L.import()` lalu `L.build()`, `B.field()`, `paint`. Siapa duduk di mana ditulis di `PLACES`; pose di `src/shared/World/Pose.luau`.
5. Tidak ada barang kecil yang ditabur (D37). Menyimpan versi place hanya kalau owner minta.

## 6. Tanah dan tekstur `OK`

`assets/terrain/build_terrain.py` membuat warna, relief dan kekasaran sekaligus (tekstur datar ditolak owner), upload, lalu `tools/studio/grass_paint.luau`.
Bahan luar: hanya CC0 (Poly Haven, ambientCG), D18.

## 7. Suara `OK`

Rekaman Wikimedia Commons (sumber di `assets/audio/SOURCES.md`), dirakit di **REAPER** lewat `tools/audio/sound_build.py`, lalu `sound_upload.py --apply`. Tidak pakai musik komersial.

Musik (owner, 2026-12-26): satu lagu untuk seluruh game (`music_desa`) dan satu untuk film opening (`suari_desa`). Owner memberi lagu acuan, skrip `tools/audio/compose_<lagu>.py`
menyusun versi sendiri dengan SoundFont MIT, owner memilih dengan telinga, lalu `sound_upload.py --apply`. Rekaman Suno sendiri hanya boleh di-upload kalau dibuat saat paket berbayar aktif.

## 8. Cahaya dan langit `OK`

Pemandangan jauh (gunung raksasa, kabut): dilukis ke gambar langit, bukan part. `assets/langit/build_langit.py` (Blender, coba `draft` dulu) →
`paint_langit.py` → `tools/langit_upload.py` → ID ke `SkyMapR6.sets`. Sisi: Ft utara, Lf timur, Bk selatan, Rt barat.

Delapan fase hari: `docs/v2/visual/DAY_CYCLE.md`. Coba dulu sebagai override di Play, foto, owner setuju, baru masuk config.

## 9. Fitur gameplay `OK`

1. Cek `DECISIONS.md` dan `CORE_LOOP.md`. Arah gameplay: owner dan Ragun (D34).
2. Angka dan tombol mati di `Config/`, aturan murni di `shared`, keputusan di server. Data simpanan baru: `PlayerData.migrate` dan tes fixture.
3. Spec, `bash tools/test_all.sh`, satu kali Play di akhir (`docs/testing/HARNESS.md`), tes buta, issue.

## 10. Angka ekonomi `OK`

Hitung dengan `lune run tools/economy/sim_tycoon.luau` dan `harga.luau`, pilih default aman, tulis di `STATUS.md`, "Waiting on the designer".

## 11. Bug `OK`

Ulangi bugnya, spec yang gagal, perbaiki, catat di `docs/testing/BUGS.md`.

## 12. Tes buta dan bukti `OK`

Satu agen Sonnet yang tidak ikut membuat, diberi konteks (game, pemain, situasi) tapi bukan jawaban yang diharapkan. Cara menilai: `docs/v2/visual/OBSERVER_BRIEF.md`. Nama file foto netral. Skor ke
`docs/v2/evidence/<tanggal>-<nama>/REPORT.md`.

## 13. Upload aset `OK`

Gambar `icon_upload.py`, model `model_upload.py`, suara `sound_upload.py`. ID hanya dari hasil upload, satu baris di `ASSET_MANIFEST.md`. Status moderasi: `tools/asset_moderation.py`.
**Publish, simpan versi place dan setelan game: hanya kalau owner minta.**

## 14. Thumbnail dan ikon game `?`

Ada `Icon.jpeg`, `Thumbnail.jpeg` dan `assets/blender/icon_juragan_turnaround.py` di komputer owner, belum dicatat bagaimana dibuat. Owner perlu melengkapi: alatnya, promptnya, ukurannya.

Thumbnail baru (2026-12-26): agen melihat foto in-game terbaru, menulis prompt di [THUMBNAILS.md](v2/visual/art/THUMBNAILS.md) dengan gambar acuannya; owner membuat dan memilih; tulisan ditambahkan sesudahnya. Keenam gambar
pertama ada di `docs/v2/visual/art/thumbnails/` (1920 x 1080). Gambar Gemini ukuran asli disimpan di `arsip_generate/`, hanya di komputer owner; asal tiap file ada di `ASAL_FILE.txt` di sana.

## Yang hilang waktu bersih-bersih 22 Desember

Masih ada di git: `git show 42679ea:<path>`. Yang paling berguna: `docs/v2/visual/art/ICONS.md` lama, `icons/raw_v1` (lembar Gemini asli), `icons/vector_v1/svg`, `mockups/` (semua mockup UI),
`refs/REFERENCES.md`, `art/RESEARCH_VISUAL_TIPS.md`. Skill Blender (`.claude/skills`) hanya ada di `..\gamereversetest_backup_2026-12-21`.
