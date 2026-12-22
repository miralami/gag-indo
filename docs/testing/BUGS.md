# Bug list

Open defects only. When a bug is fixed, move its row to
[BUGS_CLOSED.md](../v2/archive/BUGS_CLOSED.md) in the same commit, naming the regression spec. Closed so
far: BUG-001 to BUG-026, BUG-028, BUG-029. Next free ID: **BUG-034**.

**Severity:** blocker = crash, soft lock, lost or duplicated progress, money or items, a core action that
fails. major = anything a player notices and is annoyed by in a normal session. minor = the rest.

| ID | Severity | Area | Steps / evidence | Status |
|---|---|---|---|---|
| BUG-027 | minor | C | Found 2026-12-10 walking plot 1 -> Pasar: the character sat on a `seated_r8` bench seat by the Pak RT road (4 enabled `Seat`s in `JuraganMap.Village`), mid-walk. Jump frees it. Options for the designer: disable those Seats, or keep sitting as a feature. | open — `SEEN-IN-STUDIO` (`docs/v2/evidence/h/2026-12-10-t3-g3-g5/walk_sat_on_bench.jpg`) |
| BUG-030 | minor | B | Found 2026-12-11 in the 9-minute fresh-profile run: the padi seed stock (`ShopStock_padi`) was empty at 2:28 and restocks only every 180 s, so a quick first-session player finds padi sold out and has to switch to singkong. Balance call for the designer: a bigger shelf, a faster restock, or keep it as pressure. No code change. | open — designer call (`docs/v2/evidence/h/2026-12-11-g4b-9min/REPORT.md`) |
| BUG-031 | major | C | Found 2026-12-22 in Play on the cloud dev place: the 8 `AmbientWalkerR8_*` rigs in `JuraganMap.Village` walk the roads as bare, undressed default bodies. A placeholder in plain view (Gate 1 row G4). Rojo was off, so re-check on synced scripts. | open — `SEEN-IN-STUDIO` (`docs/v2/evidence/2026-12-22-daylight-trial/bare-walkers.jpg`) |
| BUG-032 | major | C | Found 2026-12-23 in Play on the cloud dev place: the `plots_r8` fence, gate and ditch are turned 18 or 36 degrees off the planting bed on 8 of 10 plots (all but P3 and P8), so every player's garden looks crooked. Cause: `steps.plots` in `map_layout_v1.luau` moved the decor off the old ring slots without turning it (`PlotAlign`, `plot_align_spec`). | fixed 2026-12-23 — `SEEN-IN-STUDIO` (`docs/v2/evidence/2026-12-23-bug032-fix/`); lasts once the dev place is saved |
| BUG-033 | major | C | Found 2026-12-23 in Play: the `plots_r8` corner hut on plots 2, 5 and 8 stands on a planting tile inside the bed. | open — `SEEN-IN-STUDIO` (`docs/v2/evidence/2026-12-23-bug032-fix/plot2_after.jpg`) |

## Known external noise

BUG-003: Output prints `rbxassetid://203785492 failed due to: Asset type does not match requested type`
three times per Play. A blank place reproduces it, so it does not come from this repo. The zero-warnings
bar excludes this line (D-G4).
