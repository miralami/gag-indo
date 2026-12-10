# Sounds and HUD icons, 2026-12-11

Status: `SEEN-IN-STUDIO` (Play, desktop viewport 1365x768, place 132087524375529, Rojo synced).

- Sounds: the 7 slots that were `id = 0` (music_sawah, music_hutan, ayam, bedug, kentongan, jangkrik,
  adzan) were built in REAPER 7.86 by `tools/audio/sound_build.py` from Wikimedia Commons recordings
  (`assets/audio/SOURCES.md`) and uploaded by `tools/audio/sound_upload.py`. In the Client VM each was
  preloaded: all `IsLoaded = true`, lengths 133.5 / 183.0 / 30.0 / 30.0 / 24.0 / 27.0 / 85.0 s.
  Loudness after encoding: about -16 LUFS (ayam -13.4, jangkrik -21.0), `assets/audio/out/_report.json`.
- Icons: sack, sus, reputation (HUD chips) and report (phone Lapor tab) drawn as SVG by
  `tools/icon_draw.py` (`contact_drawn.png`). In Play: `Icon_sack`, `Icon_sus`, `Icon_reputation`,
  `Icon_report` are ImageLabels with the new IDs, `IsLoaded = true` (`hud_chips.jpg`, `phone_tabs.jpg`).
- Moderation: `tools/asset_moderation.py` read all 38 uploads of the day (27 icon v2, 4 drawn icons,
  7 sounds): every one `Approved`.
- Not checked: how the beds sound in the mix (levels are rough by request; tweak the `.rpp` files in
  `assets/audio/reaper/`), and the first-ten-minutes phone-size placeholder sweep for G4.
