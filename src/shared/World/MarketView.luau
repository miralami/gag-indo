--!strict
-- MarketView: how much of the market is drawn at a camera's distance (issue #13, PR 4). Pure numbers, runs under Lune.
-- "dekat" is everything, "sedang" leaves out what stands inside under the roof, "jauh" is the one mesh of assets/pasar_jauh.

local MarketView = {}

export type Level = "dekat" | "sedang" | "jauh"

-- Half the size of the market with its shops and yard, and how far the yard moves its middle back, in its own frame.
MarketView.HALF_X, MarketView.HALF_Z, MarketView.MID_Z = 65, 61, -6

-- Studs from its walls where "sedang" and "jauh" begin, for each graphics tier. The far picture is sharp from about 170.
local START: { [string]: { number } } = {
	Rendah = { 90, 130 },
	Sedang = { 120, 170 },
	Tinggi = { 160, 230 },
}
local SLACK = 12 -- to come back a level, so that standing on the line does not flicker

-- Studs from the nearest wall to a point in the market's frame (z towards the gate); 0 inside.
function MarketView.distance(x: number, y: number, z: number): number
	local dx = math.max(math.abs(x) - MarketView.HALF_X, 0)
	local dz = math.max(math.abs(z - MarketView.MID_Z) - MarketView.HALF_Z, 0)
	local dy = math.max(y - 38, 0)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

function MarketView.level(distance: number, now: Level?, tier: any): Level
	local start = START[tier] or START.Sedang
	local mid, far = start[1], start[2]
	if now == "jauh" then
		far -= SLACK
	end
	if now == "jauh" or now == "sedang" then
		mid -= SLACK
	end
	return if distance >= far then "jauh" elseif distance >= mid then "sedang" else "dekat"
end

return MarketView
