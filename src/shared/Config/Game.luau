--!strict
-- Global game tuning (GDD §3, §7). Shared so the client can show prices.

local Game = {}

Game.startCash = 50
Game.startSeeds = { padi = 5 }
Game.startTiles = 6
Game.maxTiles = 12 -- without the Extra Plot pass
Game.maxTilesWithPass = 16 -- Extra Plot pass (4 more)
Game.tileColumns = 4
Game.tilesBuilt = 16 -- every plot model is built for the max, pass or not

Game.plotCount = 10
-- Studs from the village centre (MAP_SPEC §4). Doubled with the world scale: the hubs, roads and
-- playable square all doubled (MapSpec.S = 2), so the plot ring has to stand off them by the same
-- factor, and the plot footprint itself (4 x 4 tiles of 6 + 1.5 gap) stays as PlotService builds it.
Game.plotRadius = 192

-- Plot ring (MAP_SPEC §4): plots sit 36 degrees apart, clockwise from the north, so index +-1 are
-- physical neighbours. P3 is due east (192, 0); P1 is (60, -182). Returns the X and Z of the plot
-- centre.
function Game.plotCenter(index: number): (number, number)
	local angle = (index - 3) / Game.plotCount * math.pi * 2
	return math.cos(angle) * Game.plotRadius, math.sin(angle) * Game.plotRadius
end

-- Plots next to each other on the option D map (tools/studio/village_plan_d.luau, `neighbors`): west P1-P4 and P10,
-- east P5-P9. Used for gotong royong and sabotage; it must stay the same in both directions.
Game.plotNeighbors = {
	{ 2 },
	{ 1, 3, 4 },
	{ 2, 10 },
	{ 2 },
	{ 6, 7 },
	{ 5, 7, 8 },
	{ 5, 6 },
	{ 6, 9 },
	{ 8 },
	{ 3 },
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

-- Price of the NEXT tile when you already own `owned` tiles.
function Game.tilePrice(owned: number): number
	return 100 * 2 ^ math.max(0, owned - Game.startTiles)
end

-- Ranks, in order. Requirements are checked by RankService.
Game.rankOrder = { "gurem", "petani", "juragan" }
Game.rankIndex = { gurem = 1, petani = 2, juragan = 3 }
Game.rankRequirements = {
	petani = { lifetimeEarned = 750, tilesOwned = 0 },
	juragan = { lifetimeEarned = 10000, tilesOwned = 12 },
}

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

-- Harga Cabai Meroket (GDD §3.2): cabai sells x3 for a few minutes, on a loop.
-- Short values keep it testable in Studio; raise them before publishing.
Game.cabaiEventFirstDelay = 240 -- seconds after the servers starts
Game.cabaiEventInterval = 600 -- between the start of one event and the next
Game.cabaiEventDuration = 300 -- how long the multiplier lasts
Game.cabaiEventMultiplier = 3

return Game
