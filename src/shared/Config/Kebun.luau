--!strict
-- Kebun: running the farm (client UI/Kelola and UI/Tas, server Farm/KebunService). What grows on which bed, which goods are never
-- sold by mistake, and what holds the farm back right now: a tycoon is a string of jams, and the player should see the next one.
--
-- `data.kebun = { rencana = { ["b3"] = "cabai" }, kunci = { [produce key] = true } }`.

local Crops = require(script.Parent.Crops)

export type Farm = {
	owned: number, -- slots
	empty: number,
	ready: number,
	seeds: number, -- that the player may plant
	sack: number,
	sackMax: number,
	store: number,
	storeMax: number,
}
export type Jam = "jual" | "karung" | "panen" | "bibit" | "tanam" | "lahan"

local Kebun = {}

Kebun.enabled = true
Kebun.earnWindow = 300 -- seconds over which the income per minute is measured
Kebun.maxLocks = 60
Kebun.jamShare = 0.35 -- this share of the slots ripe or empty is a jam

function Kebun.bedKey(bed: number): string
	return "b" .. bed
end

local function section(data: any, name: string): any
	local kebun = if type(data) == "table" then data.kebun else nil
	local value = if type(kebun) == "table" then kebun[name] else nil
	return if type(value) == "table" then value else {}
end

-- The crop planned for a bed, or nil: whatever seed is chosen.
function Kebun.plan(data: any, bed: number): string?
	local cropId = section(data, "rencana")[Kebun.bedKey(bed)]
	return if Kebun.enabled and type(cropId) == "string" and Crops.list[cropId] then cropId else nil
end

function Kebun.locked(data: any, key: any): boolean
	return Kebun.enabled and type(key) == "string" and section(data, "kunci")[key] == true
end

-- What holds the farm back now. In the order the goods travel backwards: a full barn stops the harvest, a ripe field stops
-- the planting.
function Kebun.jam(farm: Farm): Jam
	local slots = math.max(1, farm.owned)
	if farm.sack >= farm.sackMax and farm.store >= farm.storeMax * 0.9 then
		return "jual"
	elseif farm.sack >= farm.sackMax then
		return "karung"
	elseif farm.ready >= slots * Kebun.jamShare then
		return "panen"
	elseif farm.empty >= slots * Kebun.jamShare then
		return if farm.seeds < math.max(1, farm.empty * 0.3) then "bibit" else "tanam"
	end
	return "lahan"
end

-- Upgrades that open each jam, the plainest first: { kind, line }. The page marks the first one that can still be bought.
Kebun.cures = {
	jual = { { "mesin", "angkut" }, { "mesin", "lumbung" }, { "alat", "karung" } },
	karung = { { "mesin", "angkut" }, { "alat", "karung" }, { "mesin", "lumbung" } },
	panen = { { "mesin", "panen" }, { "alat", "karung" } },
	bibit = { { "mesin", "bibit" } },
	tanam = { { "mesin", "tanam" } },
	lahan = { { "lahan", "slot" }, { "lahan", "tanah" }, { "alat", "gembor" }, { "mesin", "air" } },
} :: { [Jam]: { { string } } }

return Kebun
