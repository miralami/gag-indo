# Bug list

Open defects only. When a bug is fixed, move its row to
[BUGS_CLOSED.md](../v2/archive/BUGS_CLOSED.md) in the same commit, naming the regression spec. Closed so
far: BUG-001 to BUG-026, BUG-028, BUG-029. Next free ID: **BUG-047**.

**Severity:** blocker = crash, soft lock, lost or duplicated progress, money or items, a core action that
fails. major = anything a player notices and is annoyed by in a normal session. minor = the rest.

| ID | Severity | Area | Steps / evidence | Status |
|---|---|---|---|---|
| BUG-027 | minor | C | Found 2026-12-10 walking plot 1 -> Pasar: the character sat on a `seated_r8` bench seat by the Pak RT road (4 enabled `Seat`s in `JuraganMap.Village`), mid-walk. Jump frees it. Options for the designer: disable those Seats, or keep sitting as a feature. | open — `SEEN-IN-STUDIO` (`docs/v2/evidence/h/2026-12-10-t3-g3-g5/walk_sat_on_bench.jpg`) |
| BUG-030 | minor | B | Found 2026-12-11 in the 9-minute fresh-profile run: the padi seed stock (`ShopStock_padi`) was empty at 2:28 and restocks only every 180 s, so a quick first-session player finds padi sold out and has to switch to singkong. Balance call for the designer: a bigger shelf, a faster restock, or keep it as pressure. No code change. | open — designer call (`docs/v2/evidence/h/2026-12-11-g4b-9min/REPORT.md`) |
| BUG-031 | major | C | Found 2026-12-22 in Play on the cloud dev place: the 8 `AmbientWalkerR8_*` rigs in `JuraganMap.Village` walk the roads as bare, undressed default bodies. A placeholder in plain view (Gate 1 row G4). Rojo was off, so re-check on synced scripts. | open — `SEEN-IN-STUDIO` (`docs/v2/evidence/2026-12-22-daylight-trial/bare-walkers.jpg`) |
| BUG-032 | major | C | Found 2026-12-23 in Play on the cloud dev place: the `plots_r8` fence, gate and ditch are turned 18 or 36 degrees off the planting bed on 8 of 10 plots (all but P3 and P8), so every player's garden looks crooked. Cause: `steps.plots` in `map_layout_v1.luau` moved the decor off the old ring slots without turning it (`PlotAlign`, `plot_align_spec`). | fixed 2026-12-23 — `SEEN-IN-STUDIO` (`docs/v2/evidence/2026-12-23-bug032-fix/`); dev place saved as version 655 |
| BUG-033 | major | C | Found 2026-12-23 in Play: the `plots_r8` corner hut on plots 2, 5 and 8 stands on a planting tile inside the bed. | fixed 2026-12-23 — inner fence, ditch and hut parked in `ServerStorage.ParkedLayout`; lasts once the dev place is saved |
| BUG-034 | blocker | A2 | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): Curi Air changes both farms before checking that both have growing crops (`FarmService.stealWater`), then returns false: no cooldown, Sus or evidence. Free instant growth, and unlimited griefing of a neighbour. | fixed 2026-12-23 — `LUNE-ONLY` (`farm_failure_spec`) |
| BUG-035 | blocker | A2 | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): Broke-player seed floor needs cash of exactly 0 although the cheapest seed costs 10, and crop loss or raids never call it: with Rp 1-9, or during an active loan, a player can be left with nothing to plant. | fixed 2026-12-23 — `LUNE-ONLY` (`seedfloor_spec`, `farm_failure_spec`). The one free seed per session (D-G3) stands, so losing that seed to a flood or pests still needs a rejoin |
| BUG-036 | major | C | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): Crop crown parts are never removed (`setCropVisual` looks for `Stem` under the crop but parents it to the tile): balls pile up over tiles and pass to the next owner. | open — code read and reproduced in Lune, not seen in Play |
| BUG-037 | major | A2 | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): Login streak stays at 1 for a player who returns within 24 h, because every join resets the clock (`QuestService`). | open — code read and reproduced in Lune, not seen in Play |
| BUG-038 | major | A2 | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): Seed and item login rewards are not synced to the HUD, so they look lost. | open — code read, not run |
| BUG-039 | major | A2 | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): Traktor promises a whole row but no code reads it; Cangkul says faster planting but changes rarity only. | open — code read and reproduced in Lune, not seen in Play |
| BUG-040 | major | A2 | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): The farm hand stores hot (oplosan) crops in the gudang, where raids do not look. | open — code read and reproduced in Lune, not seen in Play |
| BUG-041 | major | A2 | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): A harvest result under 0.8 s is dropped with no message while the client shows success. | open — code read, not run |
| BUG-042 | major | A2 | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): A viral case keeps its reporter list, so each new report can start another raid (20% cash, 20 Nama Baik). | open — code read, not run |
| BUG-043 | major | C | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): The ID/EN switch changes only HUD and phone, not prompts, minigame or raid text, and is not saved. | open — code read, not run |
| BUG-044 | major | C | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): Phone menu at phone size: the tab column covers the cash balance on every page but Farm. | open — `SEEN-IN-STUDIO` (`docs/v2/evidence/2026-12-23-audit/`) |
| BUG-045 | minor | C | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): Harvest minigame shows the same instruction twice. | open — `SEEN-IN-STUDIO` (`docs/v2/evidence/2026-12-23-audit/`) |
| BUG-046 | minor | A2 | Found 2026-12-23 in the audit (`docs/testing/AUDIT_2026-12-23.md`): Resetting the character in jail returns the player to their plot. | open — code read, not run |

## Known external noise

BUG-003: Output prints `rbxassetid://203785492 failed due to: Asset type does not match requested type`
three times per Play. A blank place reproduces it, so it does not come from this repo. The zero-warnings
bar excludes this line (D-G4).
