# 9:00 beat and G4b phone sweep on map v1.1, 2026-12-11

Place 132087524375529, Rojo connected (repo `main` synced), iPhone 14 viewport 749x389 via
`StudioDeviceSimulatorService:SetDeviceAsync("iphone_14")` in Edit before Play.

## 9:00 beat (fresh profile, VERIFY-TEMP Mock in the Studio PlayerData copy, reverted)

Driver: harness cycle every ~10 s (harvest ready tiles, sell at the Pasar, buy padi then singkong for
empty tiles, plant), real grow timers, login reward claimed at the start.

| t (harness) | Event |
|---|---|
| 0.9 s | login reward (cash 50 -> 140) |
| 36.9 s | first 6 harvests sold, lifetime 594 |
| 2:28 | padi shelf stock empty (`ShopStock_padi` 0, restock every 180 s); singkong used after |
| 5:21 | `scripted_raid_gossip` |
| **6:22** | `n_rank_up`, `ceremony_petani`, Rank -> petani (lifetime 1,004) |
| 6:52 | `warung_rumour` |
| 7:36 | kopi (kebun, `growSeconds` 600) planted on a freed tile |
| all run | daily tasks `water_crops`, `plant_padi`, `sell_pasar` listed |

The harness sells by teleport. Six Pasar round trips at the measured 25-29 s each way would add up to
about 4.5 min if walked, but most walking overlaps the 60 s padi grow time, so a walking player
reaches Petani around 6:30-9:00. Console: only BUG-003 and Studio Assistant plugin notices.

## G4b sweep at phone size

| Place | Result |
|---|---|
| Plot 1 | BUG-028 fixed: the plot's own name sign hides within 36 studs on the client (`plot_sign_over_tiles_before.jpg` -> `plot_sign_hidden_near.jpg`, `plot_phone_after.jpg`). |
| Pak RT | BUG-029 found and fixed: the guide card (moved down by the BUG-024 fix) covered the `PAK RT · KETUA RT 01` tag. On narrow screens the card now sits at the right edge under the chip row (`pakrt_tag_under_guide_before.jpg` -> `pakrt_tag_clear_after.jpg`). |
| Pasar, Gelap, Polisi, Warung | No overlapping, clipped or hidden labels (`pasar_phone.jpg`, `gelap_phone.jpg`, `polisi_phone.jpg`, `warung_phone.jpg`). |

Not checked here: the phone app pages and portrait rotation (earlier items), and a real device (Q7).
