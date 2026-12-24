--!strict
-- What a slot says above itself. Six labels in full ("Padi 0:13", "Siap panen!") ran into each other on
-- a phone (BUG-052), so only the tile the player stands at speaks in full; the rest stay short.

export type Input = {
	state: string?,
	crop: string?,
	near: boolean,
	mine: boolean,
}
-- `kind` names the text to build; "none" is an empty label.
export type Kind = "none" | "time" | "cropTime" | "ready" | "readyShort" | "price"

local TileLabel = {}

-- How close a tile must be to count as the one the player stands at.
TileLabel.nearDistance = 6

export type Slot = { group: any, state: string?, readyAt: number?, order: number }

-- Twelve plants share a bed, so a bed speaks once: its first ripe plant, or else the one that is ripe soonest.
-- Returns key -> how many are ripe in that bed (0 while all still grow).
function TileLabel.speakers(slots: { [any]: Slot }): { [any]: number }
	local best: { [any]: any } = {}
	local ripe: { [any]: number } = {}
	for key, slot in slots do
		if slot.state == "ready" then
			ripe[slot.group] = (ripe[slot.group] or 0) + 1
		end
		if slot.state == "ready" or slot.state == "growing" then
			local other = best[slot.group] and slots[best[slot.group]]
			local function rank(s: Slot): number
				return if s.state == "ready" then -1 else s.readyAt or math.huge
			end
			if not other or rank(slot) < rank(other) or (rank(slot) == rank(other) and slot.order < other.order) then
				best[slot.group] = key
			end
		end
	end
	local out = {}
	for group, key in best do
		out[key] = ripe[group] or 0
	end
	return out
end

function TileLabel.kind(input: Input): Kind
	if input.state == "growing" and input.crop ~= nil then
		return if input.near then "cropTime" else "time"
	elseif input.state == "ready" then
		return if input.near then "ready" else "readyShort"
	elseif input.state == "buy" and input.mine and input.near then
		return "price"
	end
	return "none"
end

-- Index of the closest distance within reach, or nil. Only one tile ever speaks in full.
function TileLabel.nearest(distances: { [any]: number }): any?
	local best, bestDistance = nil, TileLabel.nearDistance
	for key, distance in distances do
		if distance <= bestDistance then
			best, bestDistance = key, distance
		end
	end
	return best
end

return TileLabel
