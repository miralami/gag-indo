# Icon v1 in Studio, 2026-12-11

27 icons from `docs/v2/visual/art/icons/render_v1/` uploaded with `tools/icon_upload.py` (IDs in
`render_v1/upload_manifest.json` and `ASSET_MANIFEST.md`), written into `src/shared/IconMap.luau`,
Rojo synced, Play at iPhone 14 size (749x389).

- HUD: the cash chip shows the banknote icon, the seed bar shows padi and tebu (`hud_phone_size.jpg`).
- Phone: all 8 app tiles load their icon, `IsLoaded = true` for every `Icon_*` (`phone_apps.jpg`).
- Not seen on screen in this run: the 5 tier icons (rarity reveal) and the other 10 crop icons; their
  IDs come from the same upload and pass `iconmap_spec`.
- Moderation was `Reviewing` at upload; the images already render for the owner in Studio. Other
  players see them once Roblox approves them.
- Still letters in the HUD: the sack (K), Sus (?) and Nama Baik (*) chips. They are not IconMap slots.
- Design note: the "Report" app uses the `phone` slot art (an old phone); a report-specific icon would
  read better.
