# Streaming fixes checked with StreamingEnabled on, 2026-12-11

Place 132087524375529, Rojo synced. `Workspace.StreamingEnabled` was switched on in Edit only for
this check, with `StreamingTargetRadius` lowered from 1024 to 160 so stream-out really happens,
then restored (`false`, 1024) before anything else. Nothing was saved.

| Check (client) | Result |
|---|---|
| Own plot tiles at the plot | 16 of 16 |
| Own plot tiles after moving to (-150, 200), ~420 studs away | 16 of 16 (`keepForOwner`) |
| Working NPCs (`NpcSpawn` tag) at both spots | pakrt, polisi, tengkulak present (`persistent`) |
| Forced raid from plot 1: BaseParts within 30 studs of the police anchor (255 studs away, outside the 160 radius) | 38 on the client, 38 on the server |
| Same for the Pak RT anchor | 49 / 49 |
| Control point (-300, 0), not requested | 0 on the client, 89 on the server |

Not driven in Studio: the Phone neighbour list now reads the `PlotIndex` player attribute; it needs
two players on adjacent plots (`LUNE-ONLY`, `streaming_readiness_spec` now expects zero workspace
snapshots in shipping client code). The cutscene frames themselves were not screenshotted (the
capture lags the 6 s cutscene); the part counts above are the evidence.
