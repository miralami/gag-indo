# StreamingEnabled audit (2026-12-11)

Status: `UNVERIFIED` (code reading only, streaming was not switched on). Turning streaming on is a
designer decision (place setting, phone fps); this file lists what would need checking or changing
first.

## Why it matters

The place runs with `Workspace.StreamingEnabled = false`. In Play on 2026-12-10 the Workspace held
about 37,900 instances (13,890 BaseParts, 10,072 MeshParts); `JuraganMap.Village` alone held 32,513.
Every phone loads all of it. The designer measured about 30 fps at maximum graphics on a Xiaomi 12 Lite
(target 60 at the device default). Streaming is the main engine-side lever for that.

## Server code

Unaffected. The server always has the whole DataModel: prompts (`Village.bindPrompts`), NPC binding
(`Village.bindNpcs`, `NpcDress`), plots (`PlotService`), raids and the harness read instances on the
server only.

## Client code, by risk

| Risk | Where | What breaks when the instance is streamed out | Suggested fix |
|---|---|---|---|
| High | `RaidOverlay.placeCamera` with `RaidCutscene.cameraFor` | The raid cutscene frames the Pak RT and Polisi spots (about 300 studs from plot 1). On a client standing at its plot, those hubs and NPC rigs may not be streamed in, so the shots show bare ground. | Before the first shot, call `Player:RequestStreamAroundAsync` for each anchor (or the client asks the server to), or make the two hub models and the dressed NPC rigs `ModelStreamingMode.Persistent`. |
| Medium | `Phone.luau` `neighborPlayers` (line ~556) | Reads `PlotIndex`/`OwnerUserId` from every plot model under the world; plots far away are missing, so the cheat tab lists fewer neighbours. | Mark plot models `Persistent` (they are small), or send the neighbour list from the server. |
| Medium | `Phone.luau` `growingTiles` (line ~539) | Lists the player's own growing tiles by the `Tile` tag; if the player is far from the plot, tiles are gone. | Make each owner's plot `PersistentPerPlayer` for its owner (`Model:AddPersistentPlayer`), or read the tile state from `State.luau` data. |
| Medium | Client LookDev appliers in `src/client/World/` (27 modules, e.g. `LookDevHubProps` finds hubs by name) | They scan the Workspace once at start; hubs outside the streaming radius are skipped. Most are default-off review candidates. | For any that ships, listen to `DescendantAdded` / tag added signals instead of a one-time scan. |
| Low | `Audio.luau` `musicAt` (`MusicZone` tag) | A zone part bigger than the streaming radius could be missing while the player stands inside it. | Mark `MusicZone` parts `Persistent` or keep them inside one model that is. |
| Low | `ActionFeel.getTilePart` | Used right after acting on a tile the player stands next to, so it is streamed in. | None. |
| None | `Tiles.luau` (tag added/removed), `Leaderboard.luau` (tag added/removed), ProximityPrompts | Already follow instances in and out. | None. |

## Suggested order if the designer says yes

1. Fix the High row (raid cutscene) and the two Phone rows.
2. Turn on streaming in a copy of the place with `StreamingTargetRadius` near the village size, then
   rerun the G3 beat sheet and a forced raid at phone size.
3. Measure fps on the designer's phone before and after (G6).
