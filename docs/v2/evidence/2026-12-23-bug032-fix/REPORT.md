# BUG-032: crooked plot fences, ditches and crops (2026-12-23)
Status: `SEEN-IN-STUDIO` in Play on the cloud dev place. Saved to the dev place as version 655 (not published).

- Before: decor 18 or 36 degrees off the bed on 8 of 10 plots (`../2026-12-23-yard-mockup/before_top.jpg`).
- After: largest skew over all 10 plots 0.00002 degrees; gates on the front, ditches along the back (`plot1_after.jpg`, `plot2_after.jpg`).
- Backup of the four decor folders: `ServerStorage.Backup_BUG032`. The edit is also one undo step in Studio.
- Code: `tools/studio/map_layout_v1.luau` turns the decor when it moves it (`src/shared/PlotAlign.luau`, `plot_align_spec`). The tool itself was not rerun.
- Seen while checking: a hut covers a planting tile on plots 2, 5 and 8 (BUG-033).
