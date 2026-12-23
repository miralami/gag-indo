# Bug list

Open defects only. When a bug is fixed, move its row to
[BUGS_CLOSED.md](../v2/archive/BUGS_CLOSED.md) in the same commit, naming the regression spec. Closed so
far: BUG-001 to BUG-029, BUG-031 to BUG-050. Next free ID: **BUG-051**.

**Severity:** blocker = crash, soft lock, lost or duplicated progress, money or items, a core action that
fails. major = anything a player notices and is annoyed by in a normal session. minor = the rest.

| ID | Severity | Area | Steps / evidence | Status |
|---|---|---|---|---|
| BUG-030 | minor | B | Found 2026-12-11 in the 9-minute fresh-profile run: the padi seed stock (`ShopStock_padi`) was empty at 2:28 and restocks only every 180 s, so a quick first-session player finds padi sold out and has to switch to singkong. Balance call for the designer: a bigger shelf, a faster restock, or keep it as pressure. No code change. | open — designer call (`docs/v2/evidence/h/2026-12-11-g4b-9min/REPORT.md`) |

## Known external noise

BUG-003: Output prints `rbxassetid://203785492 failed due to: Asset type does not match requested type`
three times per Play. A blank place reproduces it, so it does not come from this repo. The zero-warnings
bar excludes this line (D-G4).
