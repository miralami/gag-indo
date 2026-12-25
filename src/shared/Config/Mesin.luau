--!strict
-- Mesin: the machines of the farm (D33, docs/v2/plan/CORE_LOOP.md). BEYOND MVP: switch everything off with
-- `enabled = false`; what a player bought stays in the save and comes back with the feature.
--
-- Every tier takes one job out of the player's hands or opens a new one; none is only "+10%". A machine leaves the best
-- plants to the hand for a while (`leaveTiers`, `leaveSeconds`) and never touches a hot one, so an automated farm still
-- has something to do. Not for ever: rare plants that nobody picks would fill the beds and stop the whole farm.
--
-- `data.mesin = { owned = { [lineId] = tierId }, off = { [lineId] = true } }`. All numbers are placeholders, set against
-- tools/economy/sim_tycoon.luau.
--
--   plantBed / harvestBed  one swing works the whole bed (12 slots) instead of a ridge (3)
--   plantAuto / harvestAuto  slots per pass, done by itself
--   grow, noFlood, noDrought  water: faster growth, and the weather no longer takes plants
--   store                  extra room in the gudang
--   haul                   items per pass from the sack to the gudang
--   sell, sellCut          items per pass from the gudang to the Pasar, and what the driver keeps
--   vehicle                the player must own this one (Config/Garasi): the driver takes the wheel of it
--   cook                   batches per pass: `batch` raw goods become one processed
--   shelf, autoSeed        bigger seed shelves; seeds are bought for the tractor
--   spray                  oplosan for a whole bed at once
--   run                    running cost per item worked (fuel)

local Mesin = {}

Mesin.enabled = true
Mesin.passSeconds = 10 -- one pass of every machine
Mesin.leaveTiers = { langka = true, sultan = true } :: { [string]: boolean }
Mesin.leaveSeconds = 180 -- ripe this long, a machine or a farm hand takes it after all
Mesin.crowded = 0.75 -- a gudang this full sends the best goods off with the pickup too
Mesin.batch = 3 -- raw goods in one processed one (Config/Traits, "olahan", holds the price)

export type Tier = { id: string, cost: number, rank: string, run: number?, vehicle: string?, [string]: any }
export type Line = { label: string, icon: string, tiers: { Tier } }

Mesin.order = { "lumbung", "tanam", "panen", "air", "bibit", "angkut", "dapur", "semprot" }

Mesin.list = {
	lumbung = {
		label = "mesin_lumbung",
		icon = "lumbung",
		tiers = {
			{ id = "lumbung_kayu", cost = 1000, rank = "petani", store = 40 },
			{ id = "lumbung_besar", cost = 15000, rank = "juragan", store = 140 },
			{ id = "gudang_beras", cost = 250000, rank = "tuanTanah", store = 400 },
		},
	},
	tanam = {
		label = "mesin_tanam",
		icon = "traktor",
		tiers = {
			{ id = "bajak", cost = 1500, rank = "petani", plantBed = true, hoe = true },
			{ id = "traktor", cost = 70000, rank = "juragan", plantBed = true, hoe = true, plantAuto = 6, run = 2 },
			{
				id = "traktor_besar",
				cost = 600000,
				rank = "tuanTanah",
				plantBed = true,
				hoe = true,
				plantAuto = 24,
				run = 2,
			},
		},
	},
	panen = {
		label = "mesin_panen",
		icon = "sabit",
		tiers = {
			{ id = "sabit_besar", cost = 2000, rank = "petani", harvestBed = true },
			{ id = "mesin_panen", cost = 90000, rank = "juragan", harvestBed = true, harvestAuto = 6, run = 3 },
			{
				id = "mesin_panen_besar",
				cost = 800000,
				rank = "tuanTanah",
				harvestBed = true,
				harvestAuto = 24,
				run = 3,
			},
		},
	},
	air = {
		label = "mesin_air",
		icon = "air",
		tiers = {
			{ id = "pintu_air", cost = 3000, rank = "petani", grow = 1.1, noFlood = true },
			{
				id = "pompa",
				cost = 150000,
				rank = "juragan",
				grow = 1.3,
				noFlood = true,
				noDrought = true,
				siram = true,
			},
		},
	},
	bibit = {
		label = "mesin_bibit",
		icon = "seed",
		tiers = {
			{ id = "langganan", cost = 6000, rank = "petani", shelf = 3 },
			{ id = "agen_bibit", cost = 90000, rank = "juragan", shelf = 8, autoSeed = true },
		},
	},
	angkut = {
		label = "mesin_angkut",
		icon = "gerobak",
		tiers = {
			{ id = "gerobak_angkut", cost = 4000, rank = "petani", haul = 10 },
			{ id = "pikap", cost = 40000, rank = "juragan", vehicle = "pikap", haul = 40, sell = 15, sellCut = 0.1 },
			{ id = "truk", cost = 1200000, rank = "tuanTanah", haul = 100, sell = 60, sellCut = 0.05 },
		},
	},
	dapur = {
		label = "mesin_dapur",
		icon = "dapur",
		tiers = {
			{ id = "tungku", cost = 12000, rank = "petani", cook = 1 },
			{ id = "penggilingan", cost = 300000, rank = "tuanTanah", cook = 5 },
		},
	},
	semprot = {
		label = "mesin_semprot",
		icon = "semprot",
		tiers = {
			{ id = "drum_oplosan", cost = 5000, rank = "petani", spray = true },
		},
	},
} :: { [string]: Line }

function Mesin.exists(lineId: any): boolean
	return type(lineId) == "string" and Mesin.list[lineId] ~= nil
end

-- Position of a tier in its line; 0 for nothing owned or an id this config no longer knows.
function Mesin.level(lineId: string, tierId: any): number
	local line = Mesin.list[lineId]
	if not line then
		return 0
	end
	for index, tier in line.tiers do
		if tier.id == tierId then
			return index
		end
	end
	return 0
end

function Mesin.next(lineId: string, tierId: any): Tier?
	local line = Mesin.list[lineId]
	return if line then line.tiers[Mesin.level(lineId, tierId) + 1] else nil
end

local function section(data: any, name: string): any
	local mesin = if type(data) == "table" then data.mesin else nil
	local value = if type(mesin) == "table" then mesin[name] else nil
	return if type(value) == "table" then value else {}
end

-- The tier a save owns in one line, or nil.
function Mesin.owned(data: any, lineId: string): Tier?
	if not Mesin.enabled or not Mesin.exists(lineId) then
		return nil
	end
	return Mesin.list[lineId].tiers[Mesin.level(lineId, section(data, "owned")[lineId])]
end

function Mesin.isOff(data: any, lineId: string): boolean
	return section(data, "off")[lineId] == true
end

-- What one effect is worth to this save, nil without a machine that has it. Every effect lives in one line only.
function Mesin.value(data: any, effect: string): any
	for _, lineId in Mesin.order do
		local tier = Mesin.owned(data, lineId)
		if tier and tier[effect] ~= nil then
			return tier[effect]
		end
	end
	return nil
end

-- How many machines stand on the land: the bigger the farm, the more the patrol looks at it (Config/Patroli).
function Mesin.count(data: any): number
	local total = 0
	for _, lineId in Mesin.order do
		local tier = Mesin.owned(data, lineId)
		total += if tier then Mesin.level(lineId, tier.id) else 0
	end
	return total
end

-- True for a machine that works by itself, so it can be switched off.
function Mesin.isAutomatic(tier: Tier?): boolean
	return tier ~= nil
		and (tier.plantAuto or tier.harvestAuto or tier.haul or tier.sell or tier.cook or tier.autoSeed) ~= nil
end

return Mesin
