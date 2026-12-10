# Sound sources (Wikimedia Commons)

The seven sound beds that were still empty on 2026-12-11 are built from the recordings below.
`tools/audio/sound_build.py` cuts, levels and loops them in REAPER: one project per slot in
`assets/audio/reaper/*.rpp`, encoded OGG in `assets/audio/out/`. Open an `.rpp` in REAPER to tweak
it, render to `assets/audio/render/<slot>.wav`, then run `python tools/audio/sound_build.py --encode`
and upload again with `tools/audio/sound_upload.py` (delete the slot from
`assets/audio/out/upload_manifest.json` first).

CC BY and CC BY-SA need credit wherever the game lists credits. The edited beds built from CC BY-SA
recordings (kentongan, jangkrik, music_hutan) are themselves CC BY-SA 4.0.

| Slot | Source file | Author | Licence | What was done |
|---|---|---|---|---|
| `ayam` | [Medium rooster crowing.ogg](https://commons.wikimedia.org/wiki/File:Medium_rooster_crowing.ogg), [Small rooster crowing.ogg](https://commons.wikimedia.org/wiki/File:Small_rooster_crowing.ogg) | alys | Public domain | two crows 15 s apart in a 30 s mono bed |
| `bedug` | [02 Taiko2 (short).oga](https://commons.wikimedia.org/wiki/File:02_Taiko2_(short).oga) | Scott Harding's Taiko, performed live | CC0 | slowed to 0.84x (about three semitones lower) so it reads as a big bedug, 30 s mono |
| `kentongan` | [Satch Hoyt, Slit Drum, Brücke-Museum Berlin, 65053.mp3](https://commons.wikimedia.org/wiki/File:Satch_Hoyt,_Slit_Drum,_Br%C3%BCcke-Museum_Berlin,_65053.mp3) | Satch Hoyt (composed and played), uploaded by BrückeMuseumBerlin | CC BY-SA 4.0 | 24 s from 0:20, crossfade loop |
| `jangkrik` | [Grillo (Cricket).ogg](https://commons.wikimedia.org/wiki/File:Grillo_(Cricket).ogg) + [Frogs croak calling chorus at night.ogg](https://commons.wikimedia.org/wiki/File:Frogs_croak_calling_chorus_at_night.ogg) | Luisalvaz; JogiAsad | CC BY-SA 4.0 | crickets on top of a quieter frog chorus, 27 s crossfade loop |
| `adzan` | [The Adhan - Muslim Call to Prayer - Aaqib Azeez.mp3](https://commons.wikimedia.org/wiki/File:The_Adhan_-_Muslim_Call_to_Prayer_-_Aaqib_Azeez.mp3) | Aaqib Azeez, uploaded by Atcovi | CC0 | full call, fades, -16 LUFS; the game plays it low and the player can turn it off |
| `music_sawah` | [Gamelan angka 1 Kraton Ngayogyakarta.ogg](https://commons.wikimedia.org/wiki/File:Gamelan_angka_1_Kraton_Ngayogyakarta.ogg) | RTB45 | CC BY 4.0 | full piece, fades |
| `music_hutan` | [Ketawang Suka Sukur Pelog Nem.oga](https://commons.wikimedia.org/wiki/File:Ketawang_Suka_Sukur_Pelog_Nem.oga) | Dandung Adityo Argo Prasetyo, Karawitan Marta Yogiswara | CC BY-SA 4.0 | full piece, fades |

Original downloads are in `assets/audio/src/` (`_sources.json` keeps the Commons metadata).
Loudness after encoding is in `assets/audio/out/_report.json`.
