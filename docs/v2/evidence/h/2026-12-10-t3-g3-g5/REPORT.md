# T3: G3 beat sheet and G5 timings re-proven on map v1.1, 2026-12-10

The 2026-11-19 G3/G5 proofs ran on the Greybox map and went stale when map layout v1.1 moved the
Pasar, plots and NPCs. This run repeats them on `Workspace.JuraganMap` (place 132087524375529).

## Setup

- Code: repo `main` after `3ee8bae`, plus the fixes below, written into the place scripts with
  `execute_luau` (the Rojo plugin was not connected). Village/NpcDress/FarmService/FirstSession/Hud/
  Phone patches mirror the repo diff.
- Fresh profile: VERIFY-TEMP `ProfileStore.New(...).Mock` in the Studio copy of `PlayerData` only,
  reverted after each run (checked: no `VERIFY-TEMP` left in the place script; never in the repo).
- Driver: Studio harness for plant/harvest/buy (real service paths, no `ready` used for timing),
  **real walking** with `PathfindingService` + `Humanoid:MoveTo` (AgentCanJump false) between the
  plot and the Pasar, and a **real Pasar prompt press** (`ProximityPrompt:InputHoldBegin/End`).
  Timestamps are client `os.clock()` from the first harness call; Notify keys hooked on the client.

## Desktop run (fresh, weather `hujan`)

| t | Beat |
|---|---|
| 0.4 s | plant padi tile 1 |
| 20.6 s | ready; 20.7 s first harvest (`n_almanak_new`) |
| 20.7 → 49.8 s | walk plot 1 → Pasar front (29 s, ~380 studs) |
| 50.9 s | `n_sold`, cash 50 → 77 (real prompt press) |
| 58.1 s | buy padi ×2, `n_tutorial_finished` |
| 62.6 s | `bayarlater_offer` |
| 84.9 s | back on plot, plant tiles 2-4 |
| 133.6 s | `n_rarity_reveal`, second harvest kept (sack 1) **in rain** |
| 323.3 s | `scripted_raid_gossip` (5:23) |
| 413.5 s | `warung_rumour` (6:54) |

Console: only the known external BUG-003 line; no game-code errors or warnings. The run stopped at
440 s, so the 9:00 beat (rank-up ceremony, kebun crop, daily tasks) was not re-run on map v1.1.

## Phone run (iPhone 14, `StudioDeviceSimulatorService:SetDeviceAsync("iphone_14")` in Edit, viewport 749×389)

plant 0.3 s, first harvest 20.7 s, walk to Pasar 25 s, sold 46.9 s (cash 50 → 77), buy 60 s,
`bayarlater_offer` 61.8 s, row planted 87 s, `n_rarity_reveal` 134.1 s with "Rice Super! What a find,
boss!" on screen (`phone_plot_super_reveal.jpg`). The time-only beats (raid gossip 330 s, warung 420 s)
are viewport-independent and were taken from the desktop run.

## G5 against targets

- First harvest 20.7 s (< 45 s).
- First rarity reveal: the first harvest is the guaranteed Bagus at 20.7 s; the Super reveal at
  2:14 (< 5 min).
- Raid witnessed (scripted gossip) 5:23 (< 7 min).
- Walking plot 1 → Pasar: 25-29 s on a clean path (378-383 studs), first sale at 47-52 s, inside the
  1:30 beat.

## Defects found and fixed in this run

- BUG-026 (major): a rain-day banjir roll wiped the **guaranteed Super** second harvest
  (`n_crop_banjir`, sack 0) in the first desktop attempt. `FirstSession.isProtectedHarvest` now
  skips banjir/hama/El Nino on the two guaranteed harvests; the rerun in rain kept the Super.
- BUG-024 (minor): at 749×389 the guide card covered the Nama Baik and language chips
  (`phone_pasar_guide_over_chips.jpg`); the card now drops below the chip row (`phone_guide_fixed.jpg`).
- BUG-025 (minor): the Phone button read "Phon / e"; the label is one line now.

## Found, not fixed (logged)

- BUG-027 (minor): walking past the Pak RT road the character sat on a `seated_r8` bench seat
  (4 enabled Seats in `JuraganMap.Village`); jumping frees it (`walk_sat_on_bench.jpg`).
- Plot sign "MIRALAMI'S PLOT" overlaps the tile "RP 100" / "READY!" labels at phone size
  (`phone_plot_super_reveal.jpg`): G4b, BUG-028.
- `StreamingEnabled` is false with ~37,900 Workspace instances (13,890 parts, 10,072 MeshParts;
  `JuraganMap.Village` alone 32,513). Studio client 60 fps on this PC; phone fps is G6/Q7.

## Side effect to note

Before the Mock profile was switched on, the T3 prompt tests ran on the designer's real Studio
profile in this place: a bribe, Pasar/Gelap sales and forced raids moved it from cash 30,408 / Sus 0
to cash 20,970 / Sus 27. No other save was touched.
