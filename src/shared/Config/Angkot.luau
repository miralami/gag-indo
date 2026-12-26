--!strict
-- Angkot: the village minibus one can ride (D26, issue #24). BEYOND MVP; `enabled = false` turns it back into scenery on the ring.
--
-- Where each angkot is follows from the server's clock alone, so every client draws the same ones in the same place and nothing
-- has to be sent. It drives AngkotRoute, slows for its stops and waits there. Getting on is free, as the paint on the
-- windscreen says; the conditions apply when getting off.

local AngkotRoute = require(script.Parent.Parent.AngkotRoute)
local PathLine = require(script.Parent.Parent.PathLine)

export type Stop = { id: string, x: number, z: number, screen: number? }
export type Leg = { from: number, length: number, begins: number, drive: number, stop: string }
export type Timeline = { line: PathLine.Line, legs: { Leg }, period: number }

local Angkot = {}

Angkot.enabled = true
Angkot.cars = 3
Angkot.speed = 40 -- studs a second; walking is 16
Angkot.pull = 13 -- getting up to speed and down again, studs/s²
Angkot.wait = 6 -- seconds at a stop
Angkot.floor = 0.65
Angkot.reach = 16 -- from the middle of the angkot, to get on
Angkot.driver = "R8_bapak_ojek" -- Bang Udin drives all of them; nil: they drive themselves
Angkot.driverSeat = { x = -1.85, y = 3.2, z = 3.9 } -- on the seat, in front on the right
Angkot.fare = 10 -- times what the player's rank pays for food (Config/Makanan)

-- Few and far apart (owner, 2026-12-25): at least a quarter of a kilostud between two, the rest is walked. In any order; they are
-- sorted along the route. `screen` is where the timetable stands, in studs past the door: clear of the shelter, gate and signposts.
Angkot.stops = {
	{ id = "balai", x = 24, z = 236, screen = -12 },
	{ id = "kebun_barat", x = -375, z = 23, screen = 18 },
	{ id = "lobby", x = -11, z = -238, screen = -14 },
	{ id = "kebun_timur", x = 374, z = 46, screen = -18 },
	{ id = "pasar", x = 155, z = 76 },
} :: { Stop }

-- Where they sit: right of the middle is negative, z ahead; `turn` looks across the aisle.
Angkot.seats = {
	{ x = 2.35, y = 4.4, z = -3.4, turn = 90 },
	{ x = -2.35, y = 4.4, z = -2.4, turn = -90 },
	{ x = -2.35, y = 4.4, z = 0.2, turn = -90 },
	{ x = 2.35, y = 4.4, z = -5.8, turn = 90 },
	{ x = -2.35, y = 4.4, z = -5, turn = -90 },
	{ x = -2.35, y = 4.4, z = 1.9, turn = -90 },
}

-- Studs along the line nearest to a point.
local function along(line: PathLine.Line, x: number, z: number): number
	local best, distance = 0, math.huge
	for s = 0, line.length, 2 do
		local px, pz = PathLine.at(line, s)
		local d = (px - x) ^ 2 + (pz - z) ^ 2
		if d < distance then
			best, distance = s, d
		end
	end
	return best
end

-- Seconds for `length` studs from standstill to standstill.
local function driveTime(length: number): number
	local v, a = Angkot.speed, Angkot.pull
	if length <= v * v / a then
		return 2 * math.sqrt(length / a)
	end
	return length / v + v / a
end

function Angkot.timeline(): Timeline
	local line = PathLine.new(AngkotRoute, true)
	local places = {}
	for _, stop in Angkot.stops do
		table.insert(places, { id = stop.id, s = along(line, stop.x, stop.z) })
	end
	table.sort(places, function(a, b)
		return a.s < b.s
	end)
	local legs, clock = {}, 0
	for index, place in places do
		local next = places[index % #places + 1]
		local length = (next.s - place.s) % line.length
		local drive = driveTime(length)
		-- a leg: wait at its first stop, then drive to the next
		table.insert(legs, { from = place.s, length = length, begins = clock, drive = drive, stop = place.id })
		clock += Angkot.wait + drive
	end
	return { line = line, legs = legs, period = clock }
end

-- Studs driven and speed, `t` seconds after leaving a stop on the way to one `length` studs on.
function Angkot.driven(length: number, t: number): (number, number)
	local v, a = Angkot.speed, Angkot.pull
	local whole = driveTime(length)
	t = math.clamp(t, 0, whole)
	local top = math.min(v, math.sqrt(length * a))
	local rise = top / a
	if t < rise then
		return a * t * t / 2, a * t
	elseif t > whole - rise then
		local left = whole - t
		return length - a * left * left / 2, a * left
	end
	return top * rise / 2 + top * (t - rise), top
end

-- Car `index` at a moment of the server's clock: studs along the line, speed, the stop it stands at (nil on the road), the next
-- stop and the seconds until it is there.
function Angkot.where(timeline: Timeline, index: number, now: number): (number, number, string?, string, number)
	local t = (now + (index - 1) * timeline.period / Angkot.cars) % timeline.period
	local legs = timeline.legs
	for i = #legs, 1, -1 do
		local leg = legs[i]
		if t >= leg.begins then
			local after = legs[i % #legs + 1].stop
			local into = t - leg.begins
			if into < Angkot.wait then
				return leg.from, 0, leg.stop, after, Angkot.wait - into + leg.drive
			end
			local studs, speed = Angkot.driven(leg.length, into - Angkot.wait)
			return leg.from + studs, speed, nil, after, Angkot.wait + leg.drive - into
		end
	end
	return legs[1].from, 0, legs[1].stop, legs[2].stop, 0
end

export type Arrival = { car: number, seconds: number, to: string }

-- Every car on its way to a stop, the soonest first: seconds until it stands there (0 while it does) and where it goes next.
function Angkot.arrivals(timeline: Timeline, stop: string, now: number): { Arrival }
	local list: { Arrival } = {}
	for i, leg in timeline.legs do
		if leg.stop == stop then
			for car = 1, Angkot.cars do
				local t = (now + (car - 1) * timeline.period / Angkot.cars) % timeline.period
				local wait = (leg.begins - t) % timeline.period
				if t >= leg.begins and t < leg.begins + Angkot.wait then
					wait = 0
				end
				table.insert(list, { car = car, seconds = wait, to = timeline.legs[i % #timeline.legs + 1].stop })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.seconds < b.seconds
	end)
	return list
end

-- Seconds until the next car stands at a stop; 0 while one does.
function Angkot.eta(timeline: Timeline, stop: string, now: number): number
	return Angkot.arrivals(timeline, stop, now)[1].seconds
end

return Angkot
