# Crisp text, short tile labels and the nine-minute rank-up (2026-12-23)
Status: `SEEN-IN-STUDIO`, cloud dev place v669, iPhone 14 emulation (749x389), fresh saves.

- BUG-051, blurry text: `TextStroke` redraws glyphs one pixel off. `outline_test.jpg` row C (TextStroke) smears, row J (UIStroke) is
  sharp, same size. It was on the seed bar and every world label. All now use `UIStroke`; 0 left in the HUD and world, checked in Play.
  Body text went from Nunito Regular to SemiBold. No blur effect, CanvasGroup or stray UIScale was on screen.
- BUG-052, tile labels ran into each other (`before_plot.jpg`): only the nearest tile names its crop or price (`after_plot.jpg`).
- Rank-up: Petani at 8:49 with Rp 450 needed, one full run, no `ready` shortcut. Scripted driver at human pace: 3 s per tile, 12 s per
  walk, 6 s in the shop. Earned 126 at 1:03, 248 at 2:57, 372 at 4:51, 510 at 8:56.
- BUG-030, same run: no seeds for sale at 4:51 with Rp 276 in hand, about two minutes lost. The padi shelf now holds 8 to 14 (was 2 to
  10); 13 on the shelf in the next fresh save. The full run was not repeated with the new shelf, so rank-up may now come earlier.
- Output: only the known BUG-003 lines.
- Not checked: sharpness and fps on a real phone.
