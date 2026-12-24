--!strict
-- Lahan: the two pieces of land behind a player's yard that can be bought (owner, 2026-12-24). BEYOND MVP; switch the
-- selling off with `enabled = false`: land that was already bought stays in the save and stays usable.
--
-- Each piece brings six beds with 72 slots, ready to plant. They are numbered after those of the garden
-- (shared/PetakLayout), so the price ladder of single slots, the Extra Plot pass and what a Juragan needs are untouched.
-- PLACEHOLDER prices: tune them in playtests.

local Lahan = {}

export type Parcel = { price: number, first: number, last: number }

Lahan.enabled = true
Lahan.rank = "petani" -- the first session stays as simple as it was

local parcels: { Parcel } = {
	{ price = 200000, first = 193, last = 264 },
	{ price = 1500000, first = 265, last = 336 },
}
Lahan.parcels = parcels

-- How many pieces a save really has, whatever a damaged save says.
function Lahan.count(landOwned: any): number
	if type(landOwned) ~= "number" or landOwned ~= landOwned then
		return 0
	end
	return math.clamp(math.floor(landOwned), 0, #parcels)
end

-- Does somebody with `landOwned` pieces own slot `index` through them?
function Lahan.owns(landOwned: any, index: number): boolean
	for number = 1, Lahan.count(landOwned) do
		if index >= parcels[number].first and index <= parcels[number].last then
			return true
		end
	end
	return false
end

-- The piece that is for sale next, or nil when all are sold.
function Lahan.nextParcel(landOwned: any): Parcel?
	return parcels[Lahan.count(landOwned) + 1]
end

return Lahan
