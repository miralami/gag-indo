--!strict
-- Tanah: the ground wants work too (Ragun, 2026-12-25, D34). BEYOND MVP: `enabled = false` switches both halves off, and
-- each has its own switch; what is in the save stays there.
--   CANGKUL  a newly opened bed is wild: nothing grows there before the hoe, also in the first minute (Ragun). After five harvests
--            a ridge is tired: planting still works, the rare tiers are rarer.
--   SIRAM    in the dry season or an El Nino a plant grows slowly until it is watered. Nothing ever dies of either.
--
-- The dry season already slows plants down (Config/Seasons). That is the same penalty, not a second one: an unwatered plant
-- gets it, a watered one does not.
--
-- One swing reaches one ridge (three slots), so the ground is counted per ridge, kept per bed:
--   data.tanah = { ["b3"] = { ["2"] = 7 } }   seven plants harvested on ridge 2 of bed 3 since it was hoed
-- Nothing written means freshly hoed, so an old save starts with good ground. BARU: never hoed yet.
--
-- All numbers are guesses to be played. Everything here is pure. Server: Farm/FarmService.

local Seasons = require(script.Parent.Seasons)
local PetakLayout = require(script.Parent.Parent.PetakLayout)

local Tanah = {}

Tanah.enabled = true

Tanah.cangkul = {
	enabled = true,
	tiapPanen = 5, -- harvests of every slot of a ridge before it is tired
	langka = 0.5, -- the chance of Super and up on tired ground, times this
}

Tanah.siram = {
	enabled = true,
	kering = 0.75, -- an unwatered plant grows at most this fast in the dry, whatever its family; Seasons may be slower still
}

Tanah.sesiPertama = 20 -- harvests; until then a player who is still in the tutorial has no dry season and no ground that gets tired

Tanah.BARU = -1

function Tanah.ridgeOf(slot: number): (number, number)
	local bed, place = PetakLayout.bedOf(slot)
	return bed, (place - 1) // PetakLayout.PER_ROW + 1
end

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

-- Plants harvested on the ridge of `slot` since it was hoed; 0 for whatever a damaged save says.
function Tanah.panen(data: any, slot: number): number
	local bed, ridge = Tanah.ridgeOf(slot)
	local ridges = bedOf(data, bed, false)
	local count = ridges and ridges[tostring(ridge)]
	return if type(count) == "number" and count == count then count else 0
end

-- `slots`: how many slots of this ridge the player has.
function Tanah.lelah(data: any, slot: number, slots: number): boolean
	if not Tanah.enabled or not Tanah.cangkul.enabled then
		return false
	end
	local count = Tanah.panen(data, slot)
	return count < 0 or count >= Tanah.cangkul.tiapPanen * math.max(1, slots)
end

-- Never hoed: nothing can be planted here yet.
function Tanah.mentah(data: any, slot: number): boolean
	return Tanah.enabled and Tanah.cangkul.enabled and Tanah.panen(data, slot) < 0
end

-- Not one ridge of this bed was ever hoed: it still lies under weeds.
function Tanah.liar(data: any, bed: number): boolean
	local first = (bed - 1) * PetakLayout.PER_BED
	for place = 1, PetakLayout.PER_BED, PetakLayout.PER_ROW do
		if not Tanah.mentah(data, first + place) then
			return false
		end
	end
	return true
end

-- One plant was harvested here. A ridge that was never hoed stays that way.
function Tanah.catat(data: any, slot: number)
	local count = Tanah.panen(data, slot)
	if Tanah.enabled and Tanah.cangkul.enabled and count >= 0 then
		local bed, ridge = Tanah.ridgeOf(slot)
		local most = Tanah.cangkul.tiapPanen * PetakLayout.PER_ROW
		bedOf(data, bed, true)[tostring(ridge)] = math.min(most, count + 1)
	end
end

function Tanah.gemburkan(data: any, slot: number)
	local bed, ridge = Tanah.ridgeOf(slot)
	local ridges = bedOf(data, bed, false)
	if ridges then
		ridges[tostring(ridge)] = nil
		if next(ridges) == nil then
			data.tanah["b" .. bed] = nil
		end
	end
end

-- A bed the player just opened wants the hoe first.
function Tanah.buka(data: any, bed: number)
	if Tanah.enabled and Tanah.cangkul.enabled then
		local ridges = bedOf(data, bed, true)
		for ridge = 1, PetakLayout.PER_BED // PetakLayout.PER_ROW do
			ridges[tostring(ridge)] = Tanah.BARU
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

return Tanah
