# Pedoman suara: cara bicara Juragan Desa

Untuk semua teks di `src/shared/Strings.luau`. Bahasa Indonesia ditulis dulu, Inggris menyusul. Usulan Ragun (#17); keputusan akhir di @miralami.

## Aturan umum

1. **Baca keras-keras.** Kalau tidak ada orang desa yang bicara begitu, tulis ulang.
2. Pemain dipanggil **kamu** atau **Juragan**. Tidak pernah "Anda", "Pak", atau "Bu", karena pemain bisa siapa saja.
3. Notifikasi boleh santai (`nggak`, `banget`, `kok`). Tombol, judul, dan label memakai bentuk biasa (`tidak`, `belum`).
4. Tombol paling banyak **tiga kata**, dimulai kata kerja: `Beli`, `Simpan semua`, `Kasih uang rokok`.
5. Satu notifikasi, satu kabar. Angka penting di akhir, tanda seru paling banyak satu per kalimat.
6. Yang disindir adalah **kebiasaan dan sistem**: amplop, proyek, pinjol, rapat. Bukan suku, agama, logat, atau tokoh nyata.

## Siapa bicara bagaimana

| Suara | Nada | Contoh |
|---|---|---|
| Narator | Teman yang ikut nonton, singkat | `Belum siap, sabar ya.` |
| Pak RT | Ramah, tidak pernah menuduh langsung | `“Saya cuma lewat. Lihat-lihat saja, kok.”` |
| Warga, Bu Tini | Gosip, menyindir di akhir kalimat | `Dari dulu juga tahun depan.` |
| Polisi, berita | Resmi berlebihan, HURUF BESAR untuk judul | `OPERASI SAPU BERSIH!` |
| Penagih, BayarLater | Iklan manis, lalu mengancam sopan | `Butuh modal kilat tanpa jaminan?` |
| Aplikasi HP | Netral dan jelas, tanpa lelucon di tombol | `Tidak dijual hari ini` |

## Istilah tetap (dijaga `tests/specs/strings_voice_spec.luau`)

| Hal | Indonesia | Inggris | Jangan |
|---|---|---|---|
| Kebun milik pemain | kebun | farm | ladang, lahan |
| Satu kotak tanam | petak | tile | plot |
| Pangkat | Petani Gurem, Petani, Juragan | Smallholder, Farmer, Juragan | |
| Uang pinjaman | utang | debt, loan | hutang |
| Orang yang menagih | penagih utang | debt collector | kolektor, debt collector (di teks Indonesia) |
| Isi ulang toko | restok | restock | restock (di teks Indonesia) |
| Pembeli gelap | Tengkulak Gelap | Black Market | |
| Kantor polisi | Polsek | Police Post | Pos Polisi |
| Penjara kecil | Pos Ronda | Guard Post | |
| Pemilik warung | Bu Tini | Bu Tini | Bu Siti |
| Penjual bibit | Bu Warung | Bu Warung | |
| Reputasi | Nama Baik | Nama Baik | Reputation |
| Kecurigaan | Sus | Sus | |

## Bahasa Inggris

- Terjemahkan **leluconnya**, bukan katanya. Kalimat boleh berubah asal kabar dan angkanya sama.
- Nama lokal tetap: Pak RT, warung, Juragan, Nama Baik. Beri konteks lewat kalimatnya, bukan dalam kurung.
- Ejaan Amerika (`neighbor`).

## Sebelum mengubah teks

Nama key dan urutan `%s` tetap. `BREAKING NEWS` sengaja dibiarkan Inggris: itu gaya berita TV.
