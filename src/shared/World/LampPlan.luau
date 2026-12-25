--!strict
-- LampPlan: which of the village's lights are on. Pure numbers; client/World/Lamps finds the lamps and switches them.
-- `level` is DayCycle's lampLevel: 0 by day, 0.5 at maghrib, 1 in the evening, 0.6 after midnight.

local LampPlan = {}

export type Kind = "street" | "torch" | "hub" | "window" | "hall" | "campfire" | "stall" | "pasar" | "glow" | "sorot"

-- Lit from this level up: the first number is the earliest lamp of its kind, the second the last one. Windows come on
-- after the street and go dark after midnight, when people sleep.
local RANGE: { [Kind]: { number } } = {
	hub = { 0.05, 0.2 },
	torch = { 0.05, 0.4 },
	street = { 0.1, 0.45 },
	window = { 0.55, 0.95 },
	hall = { 0, 0 }, -- under the market's closed roof: on day and night
	campfire = { 0, 0 }, -- the lobby: never goes out
	stall = { 0.05, 0.3 }, -- its food stalls
	pasar = { 0.05, 0.3 }, -- strings of lamps inside the market, over pale walls
	sorot = { 0.05, 0.15 }, -- the big lamp of a hangout spot
	glow = { 0.05, 0.35 }, -- lanterns and strings of bulbs: they shine but light nothing
}

LampPlan.LIGHT = {
	hub = { range = 22.5, brightness = 0.8 },
	torch = { range = 18, brightness = 1.6 },
	street = { range = 25.5, brightness = 1.7 },
	window = { range = 15, brightness = 1.15 },
	hall = { range = 30, brightness = 0.35 }, -- fourteen of them over pale walls: more bleaches the market
	campfire = { range = 28, brightness = 1 },
	stall = { range = 17, brightness = 1.05 },
	pasar = { range = 16, brightness = 0.3 },
	sorot = { range = 40, brightness = 1.25 },
	glow = { range = 0, brightness = 0 },
} :: { [Kind]: { range: number, brightness: number } }

LampPlan.ACROSS = 240 -- studs

-- 0 to 1, fixed for a spot, so every player sees the same lamp come on first.
local function chance(x: number, z: number): number
	return (math.floor(x) * 73 + math.floor(z) * 151) % 101 / 100
end

function LampPlan.threshold(kind: Kind, x: number, z: number): number
	local range = RANGE[kind]
	return range[1] + (range[2] - range[1]) * chance(x, z)
end

-- How near a lamp counts as being when the few real lights are shared out: a food stall, where people are heading, comes
-- before a street lamp at the same distance; the lamp of a hangout spot shows from
-- right across the lobby; a lamp that only glows never takes the place of one that lights the ground.
function LampPlan.weigh(kind: Kind, distance: number): number
	if kind == "glow" then
		return math.huge
	elseif kind == "stall" then
		return distance * 0.5
	elseif kind == "sorot" and distance < LampPlan.ACROSS then
		return distance * 0.12
	end
	return distance
end

-- The same for a lamp behind the camera: it gives way to one that is in view, unless it stands right there and lights what is.
function LampPlan.behind(weight: number, distance: number, ahead: number): number
	return if ahead < 0 and distance > 30 then weight * 3 + 20 else weight
end

-- Indexes of the `count` nearest lit lamps: only these cast real light, the others just glow.
function LampPlan.nearest(distances: { number }, lit: { boolean }, count: number): { [number]: boolean }
	local order = {}
	for index in distances do
		if lit[index] then
			table.insert(order, index)
		end
	end
	table.sort(order, function(a, b)
		return distances[a] < distances[b]
	end)
	local chosen = {}
	for rank = 1, math.min(count, #order) do
		chosen[order[rank]] = true
	end
	return chosen
end

return LampPlan
