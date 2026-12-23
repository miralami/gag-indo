--!strict
-- A walk or drive along a line of ground points, as plain numbers: no Roblox API, so it runs in Lune. Points are
-- { x, z }. A closed line joins its end to its start; an open one is walked there and back.

export type Point = { number }
export type Line = { points: { Point }, closed: boolean, reach: { number }, length: number }

local PathLine = {}

local function distance(a: Point, b: Point): number
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
end

function PathLine.new(points: { Point }, closed: boolean?): Line
	local list = table.clone(points)
	if closed and #list > 1 and distance(list[1], list[#list]) > 0.01 then
		table.insert(list, list[1])
	end
	local reach = { 0 }
	for i = 2, #list do
		reach[i] = reach[i - 1] + distance(list[i - 1], list[i])
	end
	return { points = list, closed = closed == true, reach = reach, length = reach[#list] or 0 }
end

-- Shift the whole line sideways: positive is to the left of travel, the side Indonesia drives on.
function PathLine.offset(line: Line, by: number): Line
	local out: { Point } = {}
	local points = line.points
	local last = #points
	for i, p in points do
		local before = if i > 1 then points[i - 1] elseif line.closed then points[last - 1] else p
		local after = if i < last then points[i + 1] elseif line.closed then points[2] else p
		local dx, dz = after[1] - before[1], after[2] - before[2]
		local len = math.max(1e-6, math.sqrt(dx * dx + dz * dz))
		-- heading (dx, dz) on a map with +Z towards you: left of it is (dz, -dx)
		out[i] = { p[1] + dz / len * by, p[2] - dx / len * by }
	end
	return PathLine.new(out, line.closed)
end

-- Where a traveller is after `travelled` studs, and the unit direction they face: x, z, dx, dz.
function PathLine.at(line: Line, travelled: number): (number, number, number, number)
	local points, length = line.points, line.length
	if #points < 2 or length <= 0 then
		local p = points[1] or { 0, 0 }
		return p[1], p[2], 0, 1
	end
	local s, back = travelled % length, false
	if not line.closed then
		s = travelled % (2 * length)
		if s > length then
			s, back = 2 * length - s, true
		end
	end
	local low, high = 1, #points - 1
	while low < high do
		local mid = (low + high + 1) // 2
		if line.reach[mid] <= s then
			low = mid
		else
			high = mid - 1
		end
	end
	local a, b = points[low], points[low + 1]
	local span = math.max(1e-6, line.reach[low + 1] - line.reach[low])
	local t = math.clamp((s - line.reach[low]) / span, 0, 1)
	local dx, dz = (b[1] - a[1]) / span, (b[2] - a[2]) / span
	if back then
		dx, dz = -dx, -dz
	end
	return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, dx, dz
end

return PathLine
