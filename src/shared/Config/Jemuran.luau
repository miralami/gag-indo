--!strict
-- Jemuran: the drying floor in the yard of an option D plot. BEYOND MVP (docs/v2/plan/FUTURE.md): switch it off with
-- `enabled = false`; saved goods stay in the save and come back with the feature.
--
-- Produce lies in the sun and sells for more. Only daylight without rain counts, so the hour (D19) and the weather
-- finally matter to a farmer. It opens at Petani, to keep the first session as simple as it was.

local Jemuran = {}

Jemuran.enabled = true
Jemuran.rank = "petani"
Jemuran.capacity = 8 -- items on the floor at once
Jemuran.sunSeconds = 60 -- one game hour of sun
Jemuran.trait = "jemuran" -- Config/Traits holds the price

-- What an Indonesian farmer really dries. Sugar cane, durian and palm fruit go to market fresh.
Jemuran.crops = {
	padi = true,
	singkong = true,
	jagung = true,
	bawang = true,
	cabai = true,
	tembakau = true,
	kopi = true,
	kakao = true,
	cengkeh = true,
}

local SUNNY_PHASES = { pagi = true, dhuha = true, siang_bolong = true, sore = true }

function Jemuran.isSunny(phase: string, cuaca: string?): boolean
	return SUNNY_PHASES[phase] == true and cuaca ~= "hujan" and cuaca ~= "badai"
end

return Jemuran
