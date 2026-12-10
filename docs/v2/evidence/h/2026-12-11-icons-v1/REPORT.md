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

## Icon v2 (same day): vector redraw replaces the raw AI cut

The designer asked for a real redraw instead of the pasted AI images. `tools/icon_vectorize.py` traced
the references into SVG on the shared palette, `tools/icon_tweaks.py` applied per-icon edits (tobacco,
Sultan, debt, cash, padi, coin), and `tools/icon_upload.py --dir final_v1 --tag v2 --apply` uploaded them
and rewrote `IconMap.luau`. In Play every IconMap image in the PlayerGui carried a v2 ID (cash and all
12 crop slots present; the visible ones `IsLoaded`), `hud_v2_phone_size.jpg`. The v1 IDs are marked
`unused` in `ASSET_MANIFEST.md`. Moderation of the v2 uploads was `Reviewing` at upload.
