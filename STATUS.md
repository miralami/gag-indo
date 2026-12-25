# Juragan Desa: status

**Updated:** 2026-12-25 · suite 3,100 passing (`bash tools/test_all.sh`, 8 s) · selene 0/0/0

This is the only record of project state: replace lines, do not append history. Tasks per person are on the
[GitHub board](https://github.com/miralami/gag-indo/projects).

## What works

- **Core game (v2 M0 to M2):** 12 crops, rarity tiers, traits, Almanak, seasons, seed shop, Pasar supply and
  demand, tools, gudang, buruh tani, the Sus / raid / bribe / Pos Ronda / Lapor loop, BayarLater, save schema
  v7, F2 admin panel (with a time skip for your own plants). Covered by specs.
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
  `village_build.luau`. Hubs, ring road, pond and football field did not move. The old map: `ServerStorage.Backup_PetaLama_2026-12-24`.
  The map is in the Team Create place; the last saved version, 669, is still older. The old map tools `map_layout_v1` and `village_tidy` were removed 2026-12-25 (`git show 979b7085:tools/studio/<name>.luau`).
- **One plant, one slot (D31, 2026-12-24):** a bed is four ridges with three slots each, in real Terrain water. A player starts with 12 slots, one bed, and buys
  them one by one (6% dearer each time, `Config/Game`), up to 144, or 192 with the pass; one press plants or harvests one slot (Ragun, 2026-12-25, `Tani.satuSatu`), machines do a whole bed. `SEEN-IN-STUDIO`,
  `docs/v2/evidence/2026-12-24-slot-sawah/`. A slot has a part in the world only once it can be used. Save schema v6 turns old beds into slots.
- **Land for sale (BEYOND MVP):** two pieces behind the yard with 72 slots each, from Petani, `SEEN-IN-STUDIO`. Prices and off switch: `Config/Lahan`.
- **Pasar (#13, Ragun):** the new market stands in the dev place (step `pasar`, by Ragun); not checked in Play.
- **Nature of #30 installed (2026-12-24):** new horizon, trees, rice of three ages, waterfall, yard packs, uploaded and built into the dev place.
- **Rank-up and crisp text (2026-12-23):** first sale at 0:46 on foot; Petani needs Rp 750 (D24), reached at 5:02 by a fast bot; no smeared outlines left, one full tile
  label at a time. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-23-crisp-text/`. The dev place is saved as version 669, not published.
- **First session:** the full beat sheet and timings `SEEN-IN-STUDIO` on map v1.1, desktop and phone size.
- **Icons and audio:** 27 icons, the HUD icons and all 24 sounds are uploaded, approved and seen loading.
- **New light look (D29, 2026-12-24):** warmer day, slightly darker maghrib, darker night, tighter lamp pools. `LUNE-ONLY`: the look was approved from
  override previews in Play at one spot; the synced scripts, rain, dawn and phone size are not yet seen.
- **Cloud colour by hour and rain (2026-12-24):** clouds were left white and glowed as pale sheets on a rainy night. `LUNE-ONLY`: the night-rain
  colour was previewed in Play by override; other hours are not seen.
- **Day and night (D19, 2026-12-24):** 24-minute day from 16:00, lamps, torches and windows at dusk, crickets at night, visible rain, weather in six-minute
  spells. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-24-siang-malam/`. Off switch: `DayCycle.ENABLED`. The adzan is not wired: it needs its on/off setting.
- **Raid choice opens when the police are near the plot** (owner, 2026-12-24); until then a strip says they are coming. `SEEN-IN-STUDIO`.
- **Village football (2026-12-24):** run into the ball on the field to kick it; it bounces, the goals have posts and a net, and 1.2 s after leaving the
  chalk lines it drops back over the centre spot. `LUNE-ONLY`; the physics and the feel are not yet seen in Play. Numbers and off switch: `src/shared/Football.luau`.
- **UBENGKEL and own vehicles (2026-12-25, beyond MVP, #24):** a new textured workshop on the west garden road (`assets/bengkel`, `tools/studio/bengkel_build.luau`). A
  player buys a motorbike (petani) or a pickup (juragan) there, and engine, tyres, baskets or stake bed, paint and a loud exhaust that raises Sus; the vehicle goes on the
  lift for 5 seconds. It waits outside the gate of the farm (prompt "Garasi"), is loaded from the gudang or the sack, driven to the bay behind the Pasar and sold there by the load:
  market price plus 3 to 15%. The machine tier "pikap" is now a hired driver (Rp 40,000) and needs the player's own pickup; save v9 gives one to whoever had him. `SEEN-IN-STUDIO`,
  `docs/v2/evidence/2026-12-25-bengkel-garasi/`. `Config/Garasi` (off switch, prices), `Vehicle/GarasiService`, `GarasiVisual`, `World/BengkelService`. `UNVERIFIED`: a full
  drive by hand from farm to dock, two players in the workshop, a real phone. The village's own bikes stay free and carry nothing.
- **The inventory (2026-12-25, core):** a window of its own (bag button, key B, the barn door): shelves on the left, the player's own living character with six slots
  round it (head, face, body, waist, hand, sack), dark slots with the empty ones, and what can be done with the chosen thing. Store, take, hold up, lock as before. `UI/Tas`,
  `Farm/KebunService`, `World/KebunDunia`. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-25-tas-bejo-halte/` (also for the four points below). Built without a mockup, from the owner's references; icons are placeholders until batch v4 (`docs/WORKFLOWS.md`, "Menunggu owner").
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
  **not visible yet**: UBENGKEL stands on that ground, and the shed waits until it is 40 studs away. `LUNE-ONLY`, pictures in `assets/bengkel/preview/jadul_*.jpg`. `src/shared/BengkelJadul.luau`.
- **Nothing sprinkled (D37, 2026-12-25):** about 780 loose tufts, bushes, flower beds, jars and fence pieces left the village; nothing stands on a road.
  The ground is painted cell by cell (`tools/studio/grass_paint.luau`): Roblox grass where nobody walks, brown earth round houses and stalls, pale earth on paths.
  After moving anything in the map run `paint(plan)` again; run `clear()` before a tool that reads voxels by material. `SEEN-IN-STUDIO`, `docs/v2/evidence/2026-12-25-rapikan/`. What was taken away waits in
  `ServerStorage.Backup_Taburan_2026-12-25` and `Backup_Lobby_2026-12-25`; delete both once the owner is happy.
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
- **Hoe and water (2026-12-25, Ragun, beyond MVP):** a player starts with one whole bed of 12 slots of hard, flat, cracked ground (so are the slots of an opened bed that are not bought yet) (was 8 ready slots) and hoes it first, a new
  tutorial step; no seed goes into wild ground, also in a bed bought later. Everything goes slot by slot, like planting (a bed at once with the plough). After five harvests a slot is tired and looks hard again. That can be planted, with half the chance of Super and up; the
  hoe is F there, a second button on the phone. In kemarau or an El Nino a plant grows slowly on flat, pale, cracked soil until its bucket brings the dark ridges back, also a plant that was already growing when the dry began; that is the season's own penalty, not a second one. Farm hand
  "Buruh Bajak", plough and tractors hoe; sprinkler (a model on every bed) and diesel pump water. The first session has no dry season (except when F2 sets the season by hand in Studio) and no tiring. Old saves start hoed, save v13.
  `Config/Tanah` (off switches), `Farm/FarmService`, `Farm/TileSoil`, `Feel/AlatTangan`. `LUNE-ONLY`: nothing of it seen in Studio, so looks, particles and the two buttons at phone size are open.
- **Square beds (2026-12-25, Ragun):** all 28 beds are one box of 13 x 15.5 studs, ridges run towards the gate, the channel is straight and the only place with
  water. Slot numbers and saves unchanged. `assets/kebun`, `LUNE-ONLY`: the map needs `tools/studio/village_petak.luau` (import `kebun.glb`, `cek()`, `pasang()`) in the same
  step as this code, because `PetakLayout` and the meshes belong together. The uploaded `ImportKebun` file still holds the curved beds.
- **Food (D38):** ten dishes at the warkop, soto stall, angkringan, Bu Tini, warteg and carts; held in the hand for everybody to see. `SEEN-IN-STUDIO`. `Config/Makanan`.
- **Fishing in the lobby's pond:** cast, wait, press when it bites; eight fish, two of them rare, and three jokes. Pays less than the smallest farm. `SEEN-IN-STUDIO`.
  `Config/Mancing`.
- **Players and villagers are 0.85 of their size (D36):** `Config/Ukuran`, 1 turns it off. `SEEN-IN-STUDIO`: walking, sitting, getting on a motorbike; `UNVERIFIED`: tools in the hand.
- **The lobby (D32, tidied 2026-12-25 for #39, beyond MVP):** POJOK SANTAI fills the ground behind the market: two food stalls, a banyan with a deck, an open-air
  cinema with village news, a koi pond with huts, an ojek that takes you to your land, 117 things (was 226), 17 villagers. Who has done the tutorial appears there on joining. In the map as
  `JuraganMap.Lobby`. `SEEN-IN-STUDIO`, a real phone and several players `UNVERIFIED`.
  `docs/v2/evidence/2026-12-25-lobby/`. Switches and words: `src/shared/Nongkrong.luau`. Models: `assets/lobby`. To change the layout: `tools/studio/lobby_build.luau`,
  loaded as `tools/studio/lobby_tool.py` says; `undo()` puts the old ground back.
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

- **Envelope against fine:** the fine stops at Rp 5,000 but the envelope is always 10% of the cash, so for a rich player it costs 40 times as much. Cap it too?
- **Where does UBENGKEL go (Willy's PR 41)?** Willy wants it on the ring road at (109.8, -112) and the tin shed in its old place. Left where Studio has it: at the new spot the bay and the
  waiting place for vehicles are 3 to 4 studs from the middle of that road, where the angkot drives. Set it further back, turn it, or give the shed another place?
- **Player size (D36):** 0.85 is in now, for villagers too. Keep, or another number (`Config/Ukuran`)?
- **Chicken legs in the published game:** turn on "Allow Mesh / Image APIs" in the experience settings, or import and upload `ayam_jalan.glb`?
- **Pasar and food defaults:** +40% for the daily order (up to +80% for a sultan), bonuses of 2 to 40%, fish from Rp 8 to 650 times the rank (1 to 30), food times 0.4 to 18, night market
  from 18:00. All in config.
- **Tenaga (Ragun, 2026-12-25), each a switch in `Config/Tenaga`:** saved with time away as standing still; a perfect swing costs half; a reset does not fill it; 5 s between meals; sitting
  on a vehicle counts as standing. By the model a day of farming takes 72% of the bar for Gurem but 27% for Sultan (target 80%): raise the cost with the rank? It also changes D38.
- **Hoe and water (Ragun, 2026-12-25), all in `Config/Tanah`:** tired ground halves Super and up; an unwatered plant grows at 0.75 at most in the dry, so kebun (was 0.95) and perkebunan (was 1.0) now feel the
  dry season too until watered; a hoe swing and a bucket cost 2 tenaga each, per slot, so a whole bed by hand is 24. Twelve slots at the start make the way to Petani about a third shorter on paper (Rp 750, D24): raise it? The shelf holds 14+ padi seeds now. The El Nino crop failure on harvest (8%, `Config/Seasons`) is unchanged and still hits watered plants.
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
- **Night in the first session:** night falls at minute 3 and lasts until about minute 14, so a new player sees mostly night. That follows D19; D21 asks for
  bright days. If you want more day, the start hour is one number (`DayCycle.START_CLOCK`).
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
