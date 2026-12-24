--!strict
-- What a tile says above itself. Six labels in full ("Padi 0:13", "Siap panen!") ran into each other on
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
TileLabel.nearDistance = 11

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
