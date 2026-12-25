--!strict
-- Tanah: the ground wants work too (Ragun, 2026-12-25, D34). BEYOND MVP: `enabled = false` switches both halves off, and
-- each has its own switch; what is in the save stays there.
--   CANGKUL  a newly opened bed is wild: nothing grows there before the hoe, also in the first minute (Ragun). After five harvests
--            a slot is tired: planting still works, the rare tiers are rarer.
--   SIRAM    in the dry season or an El Nino a plant grows slowly until it is watered. Nothing ever dies of either.
--
-- The dry season already slows plants down (Config/Seasons). That is the same penalty, not a second one: an unwatered plant
-- gets it, a watered one does not.
--
-- One swing works one slot, like planting (Ragun); the plough does the bed. Counted per slot, kept per bed:
--   data.tanah = { ["b3"] = { ["2"] = 4 } }   four harvests on slot 2 of bed 3 since it was hoed
-- Nothing written means freshly hoed, so an old save starts with good ground. BARU: never hoed yet.
--
-- All numbers are guesses to be played. Everything here is pure. Server: Farm/FarmService.

local Seasons = require(script.Parent.Seasons)
local PetakLayout = require(script.Parent.Parent.PetakLayout)

local Tanah = {}

Tanah.enabled = true

Tanah.cangkul = {
	enabled = true,
	tiapPanen = 5, -- harvests of a slot before it is tired
	langka = 0.5, -- the chance of Super and up on tired ground, times this
}

Tanah.siram = {
	enabled = true,
	dulu = true, -- by hand, dry soil takes no seed before the water; helpers and machines plant it dry
	kering = 0.75, -- an unwatered plant grows at most this fast in the dry, whatever its family; Seasons may be slower still
}

Tanah.sesiPertama = 20 -- harvests; until then a player who is still in the tutorial has no dry season and no ground that gets tired

Tanah.BARU = -1

local function bedOf(data: any, bed: number, make: boolean): any
	if type(data) ~= "table" then
		return nil
	end
	if type(data.tanah) ~= "table" then
		if not make then
			return nil
		end
		data.tanah = {}
	end
	local key = "b" .. bed
	if type(data.tanah[key]) ~= "table" then
		if not make then
			return nil
		end
		data.tanah[key] = {}
	end
	return data.tanah[key]
end

-- Harvests on `slot` since it was hoed; 0 for whatever a damaged save says.
function Tanah.panen(data: any, slot: number): number
	local bed, place = PetakLayout.bedOf(slot)
	local slots = bedOf(data, bed, false)
	local count = slots and slots[tostring(place)]
	return if type(count) == "number" and count == count then count else 0
end

function Tanah.lelah(data: any, slot: number): boolean
	local count = Tanah.panen(data, slot)
	return Tanah.enabled and Tanah.cangkul.enabled and (count < 0 or count >= Tanah.cangkul.tiapPanen)
end

-- Never hoed: nothing can be planted here yet.
function Tanah.mentah(data: any, slot: number): boolean
	return Tanah.enabled and Tanah.cangkul.enabled and Tanah.panen(data, slot) < 0
end

-- One harvest here. A slot that was never hoed stays that way.
function Tanah.catat(data: any, slot: number)
	local count = Tanah.panen(data, slot)
	if Tanah.enabled and Tanah.cangkul.enabled and count >= 0 then
		local bed, place = PetakLayout.bedOf(slot)
		bedOf(data, bed, true)[tostring(place)] = math.min(Tanah.cangkul.tiapPanen, count + 1)
	end
end

function Tanah.gemburkan(data: any, slot: number)
	local bed, place = PetakLayout.bedOf(slot)
	local slots = bedOf(data, bed, false)
	if slots then
		slots[tostring(place)] = nil
		if next(slots) == nil then
			data.tanah["b" .. bed] = nil
		end
	end
end

-- A bed the player just opened wants the hoe first.
function Tanah.buka(data: any, bed: number)
	if Tanah.enabled and Tanah.cangkul.enabled then
		local slots = bedOf(data, bed, true)
		for place = 1, PetakLayout.PER_BED do
			slots[tostring(place)] = Tanah.BARU
		end
	end
end

function Tanah.kering(musim: any, anomali: any): boolean
	if not Tanah.enabled or not Tanah.siram.enabled then
		return false
	end
	local season = Seasons.list[musim]
	return anomali == "elNino" or (season ~= nil and season.dry == true)
end

-- What the dry makes of a season's growth multiplier.
function Tanah.tumbuh(season: number, watered: boolean): number
	return if watered then math.max(1, season) else math.min(Tanah.siram.kering, season)
end

-- Growing seconds of a plant that gets its water after `elapsed` of `total`: only what is left goes faster.
-- `haus` is how fast it grew without water, as a share of how fast it grows with it.
function Tanah.disiram(total: number, elapsed: number, haus: any): number
	local share = if type(haus) == "number" and haus == haus then math.clamp(haus, 0.1, 1) else 1
	local gone = math.clamp(elapsed, 0, total)
	return math.floor(gone + (total - gone) * share + 0.5)
end

-- The other way round: the dry begins while a plant is growing, and what is left goes slower.
function Tanah.layu(total: number, elapsed: number, haus: number): number
	local gone = math.clamp(elapsed, 0, total)
	return math.floor(gone + (total - gone) / math.clamp(haus, 0.1, 1) + 0.5)
end

return Tanah
