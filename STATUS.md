# Juragan Desa: status

**Updated:** 2026-12-26 · suite 3,139 passing (`bash tools/test_all.sh`, 10 s) · selene 0/0/0

This is the only record of project state: replace lines, do not append history. Tasks per person are on the
[GitHub board](https://github.com/miralami/gag-indo/projects).

## What works

- **HUD, loading screen, opening film (2026-12-26, D44, D45):** the HUD stands beside Roblox's own buttons, seeds are a hotbar, every window has one look and one
  X (`docs/v2/visual/DESIGN_SYSTEM.md`). A loading screen (`src/first`) with the owner's logo and photographs of the game. A new player sees a film once, 17 scenes, about 2:45
  untouched (`Config/Pembukaan`, `World/Bioskop`, `RelKamera`; off switch `enabled`), in the angkot one can ride: clear glass, an inside, Bang Udin at the wheel.
  `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-26-film-panjang/`. `UNVERIFIED`: a real phone, the title's own
  music (`Pembukaan.music.title`, the owner makes it; the film's is in). The radio in the angkot waits.
- **A far world (2026-12-26):** a giant volcano, ranges and mist painted into the sky (`assets/langit`), the near volcanoes made small. `SEEN-IN-STUDIO`,
  `docs/v2/evidence/2026-12-26-dunia-luas/`. Place version 850. The camera zooms out 45 studs at most
  (`CameraFeel.MAX_ZOOM`), and mist hides where the painted land ends (`SEEN-IN-STUDIO` 2026-12-27, `zoom.jpg` there). `UNVERIFIED`: a real phone, rain, the dry season.
- **Ready for a private test place (2026-12-26):** first session, tycoon, raid, jail, loan and all stalls played by script in Play at phone size, faults fixed
  (BUG-054 to 059). Dev place saved as version 833; the old map backups are deleted (last in version 826). `docs/v2/evidence/2026-12-26-siap-place-tes/`.
- **A player keeps their own Roblox character (D43):** clothes are worn and counted, and drawn only for who picks "Tampilkan baju" in the bag. Save v13. `SEEN-IN-STUDIO`.

- **Core game (v2 M0 to M2):** 12 crops, rarity tiers, traits, Almanak, seasons, seed shop, Pasar supply and
  demand, tools, gudang, buruh tani, the Sus / raid / bribe / Pos Ronda / Lapor loop, BayarLater, save schema
  v7, admin panel (P or F2, with a time skip for your own plants). Covered by specs.
- **The farm as a tycoon (D33, 2026-12-25, beyond MVP), all `LUNE-ONLY`, nothing of it seen in Play yet.** Each part has its own switch:
  - Machines (`Config/Mesin`, `Farm/MesinService`): eight lines, 19 tiers, bought in HP > Toko > Mesin from Petani on. Bed-wide swings, a tractor and a harvester that work by
    themselves for fuel, water works against flood and drought, seed supply, cart to truck, kitchen (3 goods become 1), barn, and a drum that doses a whole bed with oplosan.
    They stand in the yard as part models (`shared/MesinModel`; a model named after the tier in `ServerStorage.MesinModels` replaces one).
  - Farm hands per job: harvest, plant, carry (`Config/Worker`). Order board in HP > Tugas (`Config/Pesanan`).
  - Rarity is rolled at planting and shows from a third of the growing time; a good cut by hand can lift it one tier. Helpers leave Langka and Sultan
    to the player for three minutes.
  - The guard on his round (`Config/Patroli`, `Law/PatroliService`): line of sight instead of dice, a suspicion sign, coffee sends him off.
  - Ranks Tuan Tanah and Sultan Desa; the HUD goal names the next machine. Prices come from `lune run tools/economy/sim_tycoon.luau` (a flow model, not a playtest):
    Juragan at minute 19, Tuan Tanah at 83, Sultan at 245, the last purchase near minute 296.
- **Designer map:** Play runs on `JuraganMap`; `Greybox` is only the fallback for a place without a tagged map.
  The map exists only in the cloud dev place (132087524375529); the local `.rbxl` is an old one without it.
  Prompts, NPCs, plots and raid cameras `SEEN-IN-STUDIO` 2026-12-10.
- **Big plots (D30, 2026-12-24):** ten plots of 132 x 180 studs (a yard of 132 x 136, was 76 x 76, and land for sale behind it), `SEEN-IN-STUDIO`
  (`docs/v2/evidence/2026-12-24-lahan-besar/`). 16 curved beds in terraces beside a channel with a sluice gate (`src/shared/PetakLayout.luau`,
  `assets/kebun/`; version 1 of the models in `assets/kebun/versi_1/`), and a house, kitchen, barn, pen, compost and parking in every yard.
  The drawing is `tools/studio/village_lahan.py`, the plan `village_plan_d.luau` from `python tools/studio/village_plan_d.py`, the builder
  `village_build.luau`. Hubs, ring road, pond and football field did not move.
  The map is in the Team Create place; saved as version 850. The old map tools `map_layout_v1` and `village_tidy` were removed 2026-12-25 (`git show 979b7085:tools/studio/<name>.luau`).
- **One plant, one slot (D31, 2026-12-24):** a bed is four ridges with three slots each, in real Terrain water. A player starts with 8 slots and buys
  them one by one (6% dearer each time, `Config/Game`), up to 144, or 192 with the pass; one press plants or harvests one slot (Ragun, 2026-12-25, `Tani.satuSatu`), machines do a whole bed. `SEEN-IN-STUDIO`,
  `docs/v2/evidence/2026-12-24-slot-sawah/`. A slot has a part in the world only once it can be used. Save schema v6 turns old beds into slots.
- **Land for sale (BEYOND MVP):** two pieces behind the yard with 72 slots each, from Petani, `SEEN-IN-STUDIO`. Prices and off switch: `Config/Lahan`.
- **Pasar (#13, Ragun):** the new market stands in the dev place (step `pasar`, by Ragun); not checked in Play.
- **Nature of #30 installed (2026-12-24):** new horizon, trees, rice of three ages, waterfall, yard packs, uploaded and built into the dev place.
- **Rank-up and crisp text (2026-12-23):** first sale at 0:46 on foot; Petani needs Rp 750 (D24), reached at 5:02 by a fast bot; no smeared outlines left, one full tile
  label at a time. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-23-crisp-text/`.
- **First session:** the full beat sheet and timings `SEEN-IN-STUDIO` on map v1.1, desktop and phone size.
- **Icons and audio:** 27 icons, the HUD icons and the sounds are uploaded, approved and seen loading.
- **Own music (2026-12-26):** `music_desa` is the one song of the game (`Config/Audio`), silent while the opening film plays `suari_desa`. `SEEN-IN-STUDIO` (place version 849, read from the sounds in Play; film ended with Lewati). `UNVERIFIED`: a film that runs out by itself, volume by ear.
- **New light look (D29, 2026-12-24):** warmer day, slightly darker maghrib, darker night, tighter lamp pools. `LUNE-ONLY`: the look was approved from
  override previews in Play at one spot; the synced scripts, rain, dawn and phone size are not yet seen.
- **Cloud colour by hour and rain (2026-12-24):** clouds were left white and glowed as pale sheets on a rainy night. `LUNE-ONLY`: the night-rain
  colour was previewed in Play by override; other hours are not seen.
- **Day and night (D19, 2026-12-24):** 24-minute day from 16:00, lamps, torches and windows at dusk, crickets at night, visible rain, weather in six-minute
  spells. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-siang-malam/`. Off switch: `DayCycle.ENABLED`. The adzan is not wired: it needs its on/off setting.
- **Raid choice opens when the police are near the plot** (owner, 2026-12-24); until then a strip says they are coming. `SEEN-IN-STUDIO`.
- **Village football (2026-12-24):** run into the ball on the field to kick it; it bounces, the goals have posts and a net, and 1.2 s after leaving the
  chalk lines it drops back over the centre spot. `LUNE-ONLY`; the physics and the feel are not yet seen in Play. Numbers and off switch: `src/shared/Football.luau`.
- **UBENGKEL and own vehicles (2026-12-25, beyond MVP, #24):** a new textured workshop on the eastern garden lane beside the terminal, at (205, 27) since 2026-12-26, set back so that waiting vehicles stand off the road (moved 2026-12-25; the move seen in Edit only, `docs/v2/evidence/2026-12-25-ubengkel-pindah/`) (`assets/bengkel`, `tools/studio/bengkel_build.luau`). A
  player buys a motorbike (petani) or a pickup (juragan) there, and engine, tyres, baskets or stake bed, paint and a loud exhaust that raises Sus; the vehicle goes on the
  lift for 5 seconds. It waits outside the gate of the farm (prompt "Garasi"), is loaded from the gudang or the sack, driven to the bay behind the Pasar and sold there by the load:
  market price plus 3 to 15%. The machine tier "pikap" is now a hired driver (Rp 40,000) and needs the player's own pickup; save v9 gives one to whoever had him. `SEEN-IN-STUDIO`,
  `docs/v2/evidence/2026-12-25-bengkel-garasi/`. `Config/Garasi` (off switch, prices), `Vehicle/GarasiService`, `GarasiVisual`, `World/BengkelService`. `UNVERIFIED`: a full
  drive by hand from farm to dock, two players in the workshop, a real phone. The village's own bikes stay free and carry nothing.
- **The inventory (2026-12-25, core):** a window of its own (bag button, key B, the barn door): shelves on the left, the player's own living character with six slots
  round it (head, face, body, waist, hand, sack), dark slots with the empty ones, and what can be done with the chosen thing. Store, take, hold up, lock as before. `UI/Tas`,
  `Farm/KebunService`, `World/KebunDunia`. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-25-tas-bejo-halte/` (also for the four points below). Built without a mockup, from the owner's references; icons are the owner's Gemini sheets (batch v4, 2026-12-26).
- **Clothes (2026-12-25):** ten things for four slots of the body, all worn together, seen by everybody (`Config/Cosmetics`, `shared/Pakaian`). Shirts and trousers are pictures
  on the body; a player whose own body has clothes painted on gets the plain villager's body while wearing them. Save v11. The pictures are placeholders.
- **Hansip Bejo and the debt collector are dressed villagers (2026-12-25)** with a walk (`NpcFactory.villager`); the box figures are only the fallback. In Edit the three hub NPCs
  still show a box standing inside the dressed one: that is the marker, Play puts it away (`NpcDress`).
- **Running the farm (2026-12-25, core):** the Kebun tab has a map of the 28 beds, a crop plan per bed (hand, farm hand, tractor and seed agent follow it), all upgrades of land,
  tools, machines and vehicles on one page, income per minute, and a foreman who names today's jam and marks the upgrade that opens it (`Config/Kebun`). A board beside the path
  shows name and income and opens it. Save v10. Buying a slot from the page `SEEN-IN-STUDIO`.
  Rebuilt after the blind test, `LUNE-ONLY`: big numbered bed tiles, one button that does what the foreman says, his upgrade on top.
- **The angkot takes passengers (2026-12-25, beyond MVP, #24, #48):** three cars, five stops at least 250 studs apart, 40 studs a second, a round of 100 s, so one every 33 s. A screen at
  each stop shows the cars, where they go next, the seconds and a line of running text (`World/LayarHalte`). Getting on is free, getting off is not. Driven by the server's clock
  alone. `Config/Angkot`, route from `tools/studio/angkot_route.luau`. Two riders `UNVERIFIED`.
- **Greased pole and sack race in the lobby (2026-12-25, beyond MVP, #39):** press while the marker is on the green; company on the pole widens it, up to four race. `Config/Lomba`.
  `SEEN-IN-STUDIO` alone; several players `UNVERIFIED`. Track in the map: `bengkel_build.luau`, `field()`.
- **One place for every notice (2026-12-25, #50):** `UI/Kabar`, a column under the bag and the phone, urgent first, never cut off; what is dangerous now beats and colours the
  edge of the screen red. `Config/Kabar` gives each notice a level. The guard in the yard (`PatroliMeter`) and a neighbour's raid (a news card) go there too.
- **Prices weighed against the farm (2026-12-25):** `lune run tools/economy/harga.luau` (stalls, fish, food per rank) and `sim_tycoon.luau`, which now counts the trips to the
  market. Fish and food prices, and what daily buyers take and pay, follow the rank (`Lapak.rank`, `Makanan.rank`). Sultan comes at about minute 221 (was 245).
- **Old tin workshop (Willy, 2026-12-25, beyond MVP):** a shed of second-hand tin under a blue tarpaulin for the kampung (-300, -105), built from parts when Play starts, but
  not yet seen in Play. `LUNE-ONLY`, pictures in `assets/bengkel/preview/jadul_*.jpg`. `src/shared/BengkelJadul.luau`.
- **Nothing sprinkled (D37, 2026-12-25):** about 780 loose tufts, bushes, flower beds, jars and fence pieces left the village; nothing stands on a road.
  The ground is painted cell by cell (`tools/studio/grass_paint.luau`): Roblox grass where nobody walks, brown earth round houses and stalls, pale earth on paths.
  After moving anything in the map run `paint(plan)` again; run `clear()` before a tool that reads voxels by material. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-25-rapikan/`.
- **The Pasar works (2026-12-25, beyond MVP), after Ragun's plan (#13):** 24 stalls with a seller, a prompt and one panel (`Config/Lapak`, `Economy/LapakService`, client
  `UI/Lapak`). Two of three daily buyers want one crop a day at +40%; a fruit shop takes only Bagus and up; seeds the Toko has not got; fish; farm, tool and clothes
  shops open the phone's Toko; four food carts and a bulk buyer from 18:00 to 24:00; "security money" and a man who whispers. Hidden until the tutorial is done.
  `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-25-pasar-hidup/`. Save schema v8 (what was sold to whom today).
- **Tenaga (2026-12-25, Ragun, beyond MVP, merged):** a day's strength. A swing costs 2, running 1 a second; at 0 no farming or running until
  50 again. Rest (standing, a bench in every yard, warung, angkringan, pos ronda) and food fill it. Run with Shift or a button. Walking is 13 for everybody (was 16), running 20. Save v12. From Juragan on a rank is paid for at
  Pak RT's (`Config/Game`, `syukuran`): **this changes the core progression**. `LUNE-ONLY`: bar, button, bench place and prompts not yet seen in Studio. `Config/Tenaga`,
  `Farm/TenagaService`, `Progression/SyukuranService`; `lune run tools/economy/sim_tenaga.luau`. `sim_tycoon` does not count tenaga or the feasts.
- **Planting and harvesting by hand (2026-12-25, Ragun):** planting is one press with an animation, no game. Harvesting is "Cabut!": hold the ripe
  plant, it shakes, stands still for 0.4 s under the word "CABUT!!!", let go then. A hit gives the full chance of one tier up (`handLift`), with a notice ("Langka jadi Sultan!"); a miss harvests like Auto.
  `Config/Tani`, `Minigames/Cabut`, `Feel/TaniFeel`. `Tani.minigameLama = true` brings Mencangkul and Babat back. `LUNE-ONLY`.
- **Square beds (2026-12-25, Ragun):** all 28 beds are one box of 13 x 15.5 studs, ridges run towards the gate, the channel is straight and the only place with
  water. Slot numbers and saves unchanged. `assets/kebun`, `LUNE-ONLY`: the map needs `tools/studio/village_petak.luau` (import `kebun.glb`, `cek()`, `pasang()`) in the same
  step as this code, because `PetakLayout` and the meshes belong together. The uploaded `ImportKebun` file still holds the curved beds.
- **Food (D38):** ten dishes at the warkop, soto stall, angkringan, Bu Tini, warteg and carts; held in the hand for everybody to see. `SEEN-IN-STUDIO`. `Config/Makanan`.
- **Fishing in the lobby's pond:** cast, wait, press when it bites; eight fish, two of them rare, and three jokes. Pays less than the smallest farm. `SEEN-IN-STUDIO`.
  `Config/Mancing`.
- **Players and villagers are 0.85 of their size (D36):** `Config/Ukuran`, 1 turns it off. `SEEN-IN-STUDIO`: walking, sitting, getting on a motorbike; `UNVERIFIED`: tools in the hand.
- **The figure eight (owner, D40, 2026-12-26):** the lobby, POJOK SANTAI, fills the whole upper loop of the ring road, its gate straight across from the market's front: the
  banyan in the middle, food in the west, the race track and greased pole by the street, the pond in the east, the cinema and the buffaloes in the north, a back door at the angkot's stop.
  Balai desa, Pak RT and the polsek stand behind the market now, UBENGKEL on the eastern garden lane beside the terminal (205, 27). `SEEN-IN-STUDIO`: food, fishing, both games
  and the ojek work at the new places, `docs/v2/evidence/2026-12-26-lobby-angka-delapan/`. `UNVERIFIED`: a raid from the new polsek, buying at UBENGKEL, a real phone, several players.
  In the map as `JuraganMap.Lobby`; layout `tools/studio/lobby_build.luau`, the move `lobby_pindah.luau` (both through `lobby.project.json`), the plan `swap_lobby` in
  `village_plan_d.py`. Everything as it was waits in `ServerStorage.Backup_Tukar_2026-12-26`; delete it once the owner approves the lobby.
  Switches and words: `src/shared/Nongkrong.luau`. Models: `assets/lobby`.
- **The lobby comes alive (owner, D41, 2026-12-26):** after the owner's picture 3: satay with mats by the gate, carrom, a band in a pavilion with its own music zone,
  swings one can sit in, mats behind the food stands, 72 villagers who eat, drum, dance and swing, lit paths, banners. Every spot keeps free seats for players. The race
  track moved 16 studs west; pole, race and fishing are kept. Villagers in poses are `Shared/World/Pose` + client `PoseBody` (no Animator, hold still when far, gone when
  further); the big lamp of a spot (`sorot` in `LampPlan`) gets real light first, so six lights on a weak phone still show the lobby. `SEEN-IN-STUDIO`,
  `docs/v2/evidence/2026-12-26-lobby-rame/`. `UNVERIFIED`: a real phone, several players on the swings.
- **Kentongan and seats (2026-12-24, beyond MVP):** hit the pos ronda's kentongan (E) and everybody nearby hears it; sit (F, jump to get up) on 126 places:
  benches, stools, bus shelters, porches, and cross-legged on lesehan. A raid makes you stand up. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-kentongan-duduk/`.
  `UNVERIFIED`: the knock by ear, a real phone, two players. Places and off switches: `src/shared/Kentongan.luau`, `src/shared/Duduk.luau`.
- **Drying floor (BEYOND MVP):** from Petani on, harvest dries in the yard in daylight without rain and sells for x1.25. `SEEN-IN-STUDIO`. Off switch:
  `Config/Jemuran`. Save schema v4.
- **Walking chickens (2026-12-24):** the chickens placed in the map walk near their spot and peck, chicks follow the hen, on the client only.
  Off switch: `ChickenWalk.ENABLED`. The legs step and bend at the joint; their meshes are drawn by the client from `Shared.ChickenMesh`, so nothing is
  imported (`UNVERIFIED` in Play). A published game needs "Allow Mesh / Image APIs" on, or `assets/ayam_jalan/ayam_jalan.glb` imported into
  `ReplicatedStorage`; without either the chickens only hop and waddle.
  A rooster within 40 studs of the player crows (`UNVERIFIED`; `Config/Audio`, `rooster`).
- **LookDev removed:** the candidate registry, its unused data maps and the old Studio review scripts are
  gone (`LUNE-ONLY`; world, water, sky and sounds not re-checked in Play). `LookDevAssetLoader` and
  `AssetBlocklist` stay.
- **UI redesign (D20):** phases 1 to 4 `SEEN-IN-STUDIO` (5-tab phone panel, Toko, HUD).

## Next

**First: the test place.** The owner publishes it as a new private experience (`docs/testing/PHONE_TEST.md`), then: ten minutes on a phone (fps first at the lobby, 1.27 M
triangles), save and rejoin (`Q6_PUBLISHED_PLACE.md`), ten players, five people. No new features before that.

Ideas, assumptions and order for later features, with everything beyond the MVP marked: `docs/v2/plan/FUTURE.md`.

**For Ragun and their agent: the owner wants your take on the core loop (D33, 2026-12-25).** Decided: the core is a real tycoon,
with upgrading and managing the land, automation, and tech that opens new mechanics. Open, and yours to interpret: which mechanic is layered on top, and the
details. Read `docs/v2/plan/CORE_LOOP.md`; it has four questions for you. A first version is built so there is something to judge; change any of it. It touches Willy's progression issue (#25).

0. **Playtest the tycoon (D33): issue #38, Ragun.** The whole checklist is there: does it work, and is it fun. Bugs found go there or straight into a PR.
0. **The lobby (#39):** tidying, food, fishing, the greased pole and the sack race are built. Next: the owner plays it and judges the size 0.85.
0. **The Pasar (#13), next:** its prices are computed, not played: a playtest is next (Ragun). Ragun's Warung Bu Tini (`ragun/warung-bu-tini`) is not merged: the map has another one.
1. **Map, next stages:** the named places per corner, riding the angkot. Their ground is kept free (`keep` in the plan); four of them found no room
   beside the big plots (rice mill, shared drying floor, shared cow pen, volleyball field). To rebuild: copy
   `tools/studio/village_{plan_d,build,horizon,sawah,install}.luau` to `src/server/World/Village{Plan,Build,Horizon,Sawah,Install}Tool.luau`, run the
   steps in Edit (all but `park` and `hubs`), read `steps.check()`, remove the copies.
   **An `AlamDesaTool` from before 2026-12-24 evening holds the old plan:** its `bangun()` and `jalan()` put trees and shelters inside the big plots.
   Pack a new one from `main` first (`python tools/studio/alam_desa_tool.py`).
   The diesel pump house (`rumah_pompa` in `VillageSet`) is a template only: an idea for an upgrade, its place in the yard is kept free.
   **Shops on the sides of the Pasar (#13, Ragun), `LUNE-ONLY`:** six shops 17 studs deep (`assets/ruko_samping/`) replace the flat painted sides, three open and
   three behind a rolling door, and one tiled roof with 13 lamps, on day and night, covers the whole market; under it a cement floor and tarp stalls (`assets/pasar_dalam/`). The front is four closed shops now, the gate the only way in (`assets/pasar_muka/`). Scenery, no prompts yet. Behind it a cement yard (`assets/halaman_pasar/`): loading dock with a vegetable truck, motorbike parking, rubbish bin. From 170 studs one light mesh stands in for it all (`assets/pasar_jauh/`, `client/World/MarketLod`). Import `ruko_samping.glb`, `pasar_dalam.glb`, `pasar_muka.glb`, `halaman_pasar.glb` and `pasar_jauh.glb`, then `rapikan()` and `pasar()`; without it the old sides stay.
  `docs/v2/evidence/2026-12-24-ruko-samping/`.
2. **Rank-up:** on the option D map a bot at human pace reached Petani at 9:33 with Rp 750 (target 9:00), losing about 20 s per market trip to a path
   fault of its own. The curve is Willy's progression issue. Fresh runs: string attribute `FreshSaveStore` on `ServerStorage` before Play, cleared after.
3. **Extra (D27): rideable motorbike and becak**, from Ragun, **on** (`Config/Motor`). `SEEN-IN-STUDIO` 2026-12-24: getting on, driving both,
   a raid taking the rider off; the owner got off without trouble in Studio. The motorbike has new meshes since; getting on and a short
   drive re-checked. `UNVERIFIED`: a longer drive on the new one, a real phone, and two players on one becak.
4. **Gate 1 row G4:** the ten minutes were run at phone size on the old map. The empty yard zones are filled now; run it again on the big plots.
5. **UI redesign phases 5 and 6:** inline explanations, then press and open feedback (`docs/v2/visual/UI_REDESIGN_PLAN.md`, "Work order").

## Gate 1 (detail: `docs/testing/GATE1.md`)

| Row | State |
|---|---|
| G3 beat sheet, G5 timings, Q2 clean Output, Q3 no dead ends, Q4 broke player | done, `SEEN-IN-STUDIO` |
| G2 / Q1 no blocker or major bug | none open; BUG-031, 036, 043, 044, 047, 048 `SEEN-IN-STUDIO`, the rest of 034 to 046 `LUNE-ONLY` |
| Q8 regression tests | `LUNE-ONLY` |
| G4 no placeholders | pasar, warung, Pak RT, police and tengkulak checked at phone size 2026-12-23; the full ten minutes not yet |
| G4b text readable on a phone | same phone pass read clean at those places; BUG-008 and BUG-009 re-checked |
| G6 fps, Q7 touch | needs a real mid-range phone |
| Q5 ten players | needs a person at Studio's Test tab |
| Q6 persistence | needs a published test place |
| G7 five real players | needs the designer |

## Waiting on the designer

Pictures and picks that wait for the owner (icons, clothes, the bag's look) are in `docs/WORKFLOWS.md`, "Menunggu owner".

- **Envelope (2026-12-26):** capped at Rp 2,500, half the highest fine (`Law.amplopMax`), so it stays tempting for the rich. The guard now rests three minutes
  between visits to one yard (`Patroli.againSeconds`). Yes or no.
- **Player size (D36):** 0.85 is in now, for villagers too. Keep, or another number (`Config/Ukuran`)?
- **Chicken legs in the published game:** turn on "Allow Mesh / Image APIs" in the experience settings, or import and upload `ayam_jalan.glb`?
- **Pasar and food defaults:** +40% for the daily order (up to +80% for a sultan), bonuses of 2 to 40%, fish from Rp 8 to 650 times the rank (1 to 30), food times 0.4 to 18, night market
  from 18:00. All in config.
- **Tenaga (Ragun, 2026-12-25), each a switch in `Config/Tenaga`:** saved with time away as standing still; a perfect swing costs half; a reset does not fill it; 5 s between meals; sitting
  on a vehicle counts as standing. By the model a day of farming takes 72% of the bar for Gurem but 27% for Sultan (target 80%): raise the cost with the rank? It also changes D38.
- **Planting by hand (Ragun, 2026-12-25):** every plant now has the fixed quality 1.15, but `FarmService.doPlant` caps a plant at 1. So the hoes' quality bonus does nothing for
  hands any more, only for machines at 0.9. Lower the fixed number (0.9 like Auto) so a better hoe counts again, or give the hoe another use?
- **Clothes (2026-12-25), prices:** Rp 250 (caping) to 500,000 (crown); suit 75,000. Remarks per thing in `Strings`, `cosmetic_note_*`.
- **Vehicles (2026-12-25):** motorbike Rp 5,000 for 60 goods, pickup Rp 75,000 for 250; parts Rp 2,500 to 300,000; the dock pays +3 to +15%. Say so if a price or a joke on the pickup
  ("RESTU IBU", "JANGAN DIKLAKSON, LAGI MIKIR CICILAN") should change.
- **Tycoon defaults (D33), all easy to turn round:** the layers on top are the guard and visible rarity (the agent's pick; Ragun may choose others). Machines have fixed
  places. The land behind the yard costs Rp 200,000 and 1,500,000 now (was 40,000 and 150,000). The guard is called Hansip Bejo; the truck says "DOA IBU".
- **New angkot and motor bebek (2026-12-24):** in the map (`SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-kendaraan/`), place not saved as a
  version. Say what to change, including the joke lettering ("ANGKOT DESA GRATIS*", "SUPRI-X"). The motorbike's base file has no known
  licence: say where it came from before release. After a rerun of `village_install`, run `tools/studio/kendaraan_install.luau`.
- **Lobby (D32):** does a new player start there too, or on their own land until the tutorial is done (now)? One word: `Nongkrong.ARRIVE`. Also say what to change
  about the names on the stalls and the cinema's jokes.
- **Weather now changes every six minutes** instead of once per real day (`Seasons.weatherSeconds`), with the same odds. Yes or no.
- **Drying floor numbers:** 8 items, 60 s of sun, +25%. Guesses, to tune in playtests.
- **Slots:** the price of a slot (from Rp 60, +6% each), 36 slots for Juragan and the land prices (Rp 40,000 and 150,000) are placeholders; they need a
  playtest (Willy's progression issue). What should the pump house upgrade do?
- **Option D:** by road the motorbike takes about as long as walking straight across the grass.
- **Kampung and the five filler houses:** walk through them and say what to move or change.
- **Map v2:** look at it and say what to move. Open: Proyek Mangkrak's function, and its board text "PROYEK DESA: SELESAI 2019".
- **Redesigned hubs (2026-12-24):** balai desa, Pak RT, warung, musala and polsek from your references are in the map (`SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-hub-redesign/`); say what to change. Prompts and the ranking board `SEEN-IN-STUDIO` in Play (no ranking rows yet). `UNVERIFIED`: phone size. The camera passes through their walls. The police poster is plain stripes (no face), and Pak RT's house has no name sign.
- **Padi shelf (BUG-030):** raised to 8 to 14 seeds per restock (was 2 to 10) so a new player is not left waiting. Yes or no.
- `StreamingEnabled` stays off (D16) until fps is measured on a phone; the code is ready for it.
- House colours, hub signs and the market front: agent's choice, yes or no.
- **Pasar layout (#13, Ragun):** the whole market is roofed, it gets about 130 studs wide instead of 100 (`gang_selatan` moves up to 4 studs for it), and selling would move from the pendopo to the weighing table in front
  of it (not built). Plan with numbers: `assets/pasar_dalam/denah/denah.png`. Yes or no.
- Fonts chosen on a phone; pass and product IDs and prices (D9).
- Ten Indonesian copy edits proposed for `Strings.luau`, in `docs/v2/archive/WORK_QUEUE.md`, "Round 3 item 19".

## Left uncommitted on the owner's machine

`assets/blender/pasar_gelap_blockout.blend`, `assets/blender/export/lengkap.fbx` and
`docs/improvements/Tips 3d model.txt`. Also not in git, because this repo is public: `assets/kendaraan/refs/` (the owner's photos and
the motorbike's base file, which the build script needs) and `assets/kendaraan/motor.glb`. Leave them alone unless the owner says otherwise.

A full copy of the repo from before the cleanup is in `..\gamereversetest_backup_2026-12-21`. It is the only
copy of `.claude/skills` (Blender skills), `.claude/agents` and `docs/v2/visual/refs/mood`, which git never
tracked, so keep it until those are saved elsewhere.
