# Bug list

Open defects only. When a bug is fixed, move its row to
[BUGS_CLOSED.md](../v2/archive/BUGS_CLOSED.md) in the same commit, naming the regression spec. Closed so
far: BUG-001 to BUG-062. Next free ID: **BUG-063**.

**Severity:** blocker = crash, soft lock, lost or duplicated progress, money or items, a core action that
fails. major = anything a player notices and is annoyed by in a normal session. minor = the rest.

| ID | Severity | Area | Steps / evidence | Status |
|---|---|---|---|---|
| none | | | | |

## Known external noise

BUG-003: Output prints `rbxassetid://203785492 failed due to: Asset type does not match requested type`
three times per Play. A blank place reproduces it, so it does not come from this repo. The zero-warnings
bar excludes this line (D-G4).
