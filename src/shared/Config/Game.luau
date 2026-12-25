--!strict
-- Global game tuning (GDD §3, §7). Shared so the client can show prices.

local Game = {}

Game.startCash = 50
Game.startSeeds = { padi = 8 }
-- A "tile" is one slot: one plant (D31, owner 2026-12-24). A bed holds 12 of them (shared/PetakLayout).
Game.startTiles = 12
Game.maxTiles = 144 -- 12 beds, without the Extra Plot pass
Game.maxTilesWithPass = 192 -- all 16 beds of the garden
Game.tilesBuilt = 336 -- the garden plus the land for sale (Config/Lahan); a slot exists in the world once it can be used

Game.plotCount = 10
-- Studs from the village centre (MAP_SPEC §4). Doubled with the world scale: the hubs, roads and
-- playable square all doubled (MapSpec.S = 2), so the plot ring has to stand off them by the same
-- factor. Only the greybox uses this ring; the garden on it is shared/PetakLayout.
Game.plotRadius = 192

-- Plot ring (MAP_SPEC §4): plots sit 36 degrees apart, clockwise from the north, so index +-1 are
-- physical neighbours. P3 is due east (192, 0); P1 is (60, -182). Returns the X and Z of the plot
-- centre.
function Game.plotCenter(index: number): (number, number)
	local angle = (index - 3) / Game.plotCount * math.pi * 2
	return math.cos(angle) * Game.plotRadius, math.sin(angle) * Game.plotRadius
end

-- Plots next to each other on the map with the big plots (tools/studio/village_plan_d.luau, `neighbors`): west P1-P4 and
-- P10, east P5-P9. Used for gotong royong and sabotage; it must stay the same in both directions.
Game.plotNeighbors = {
	{ 2, 3, 4 },
	{ 1, 3, 10 },
	{ 1, 2 },
	{ 1, 10 },
	{ 6, 7 },
	{ 5, 7, 8 },
	{ 5, 6, 8 },
	{ 6, 7, 9 },
	{ 8 },
	{ 2, 4 },
}

Game.interactDistance = 16 -- server-side distance check for tiles/NPCs
Game.npcDistance = 18 -- Pak RT / Pos Polisi
Game.autoQuality = 0.9

-- Minigames (GDD §3.3, TECH.md §5)
Game.minigameMinSeconds = 0.8 -- a Farm_Complete faster than this is ignored (3 quick taps are OK)
Game.minigameMaxSeconds = 30

-- How long the client holds a result so the server does not drop it as too fast (BUG-041).
function Game.minigameSendDelay(elapsed: number): number
	return math.max(0, Game.minigameMinSeconds + 0.1 - elapsed)
end
Game.autoRatePerSecond = 2

-- Price of the NEXT slot when you already own `owned` slots: 6% more each time, so the first cost a few harvests and the
-- last a small fortune. PLACEHOLDER numbers: tune them in playtests.
Game.tilePriceFirst = 60
Game.tilePriceGrowth = 1.06
function Game.tilePrice(owned: number): number
	return math.floor(Game.tilePriceFirst * Game.tilePriceGrowth ^ math.max(0, owned - Game.startTiles) + 0.5)
end

-- Ranks, in order. Requirements are checked by RankService.
-- The last two are for the hours after the first (D33): they open the big machines and the far piece of land.
Game.rankOrder = { "gurem", "petani", "juragan", "tuanTanah", "sultan" }
Game.rankIndex = { gurem = 1, petani = 2, juragan = 3, tuanTanah = 4, sultan = 5 }
Game.rankRequirements = {
	petani = { lifetimeEarned = 750, tilesOwned = 0 },
	juragan = { lifetimeEarned = 10000, tilesOwned = 36 },
	tuanTanah = { lifetimeEarned = 800000, tilesOwned = 72 },
	sultan = { lifetimeEarned = 6000000, tilesOwned = 120 },
}

-- From Juragan on a rank starts with a feast at Pak RT's, paid in cash of the game (Ragun, 2026-12-25): until then the rank and
-- what it opens stay shut. A rank without a price here comes by itself. PLACEHOLDER prices. Off: every rank comes by itself.
Game.syukuran = {
	enabled = true,
	cost = { juragan = 2500, tuanTanah = 100000, sultan = 750000 } :: { [string]: number },
}
function Game.syukuranCost(rank: string): number
	return if Game.syukuran.enabled then Game.syukuran.cost[rank] or 0 else 0
end

Game.maxSeedBuy = 50 -- max seeds per purchase click

-- What the carried sack holds before harvesting stops (v2 tools raise it).
Game.sackBaseCapacity = 40

-- Storage (v2 PLAN §3.4). The sack is carried; the gudang is the big store.
Game.gudangBaseCapacity = 40
Game.gudangPassCapacity = 120

-- Replicated structured state (v2 PLAN §7.1): section patches are coalesced this often.
Game.statePatchInterval = 0.25

-- Rarity (v2 PLAN §3.2): minigame quality nudges the roll. Each point of quality above
-- zero adds this much weight to the rare tiers (super and up); 1.0 roughly doubles them.
Game.rarityQualityBoost = 1
-- The tier is rolled at planting and kept secret until this share of the growing time has passed; from then on a rare
-- plant shows what it is, to its owner and to anybody who walks by.
Game.fateShownAt = 1 / 3
-- A harvest by hand can lift a plant one tier: this chance at a perfect cut, none at the quality of Auto or a machine.
Game.handLift = { biasa = 0.2, bagus = 0.15, super = 0.1, langka = 0.05 }
Game.handLiftFull = 1.3 -- the harvest quality of a perfect minigame

-- Harga Cabai Meroket (GDD §3.2): cabai sells x3 for a few minutes, on a loop.
-- Short values keep it testable in Studio; raise them before publishing.
Game.cabaiEventFirstDelay = 240 -- seconds after the servers starts
Game.cabaiEventInterval = 600 -- between the start of one event and the next
Game.cabaiEventDuration = 300 -- how long the multiplier lasts
Game.cabaiEventMultiplier = 3

return Game
