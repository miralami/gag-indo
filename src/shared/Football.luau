--!strict
-- The village football: how hard a kick is, how the ball slows down and when it is out. Plain numbers and no Roblox
-- API, so it runs in Lune; server World/FootballService moves the ball. All lengths in studs.

export type Field = { x0: number, x1: number, z0: number, z1: number }
export type Line = { x: number, z: number, sizeX: number, sizeZ: number }

local Football = {}

Football.ENABLED = true

Football.REACH = 2.8 -- from the middle of the player to the middle of the ball, on the ground plane
Football.BELOW = 4.5 -- the ball may be this far below the middle of the player
Football.ABOVE = 1 -- or this far above it
Football.COOLDOWN = 0.35 -- seconds before the ball can be kicked again
Football.OUT_SECONDS = 1.2 -- out this long and it comes back; long enough to see a goal
Football.DROP_HEIGHT = 5 -- it falls in from here, over the centre spot
Football.LOST_BELOW = 10

Football.PHYSICS = { density = 0.3, friction = 0.4, elasticity = 0.78, weight = 100 }

local WALK = 16
local MIN_SPEED = 2 -- a player who stands still does not kick
local AHEAD = 34 -- speed of a kick at walking pace
local UP = 32
local MIN_POWER, MAX_POWER = 0.6, 1.3 -- the top also caps a cheater's running speed
local AIM = 0.6 -- share of the direction that comes from running; the rest from where the ball lies
local ROLL_LOSS = 1 -- share of the speed lost per second on the ground
local REST = 0.4 -- slower than this and it lies still

-- The goal's own mesh may collide as one solid block, so the ball meets these boxes instead. Relative to the goal's
-- pivot (middle of its base, mouth towards +Z); sizes from gawang() in assets/village_set2/build_village_set2.py.
Football.GOAL_MODEL = "gawang_bambu"
Football.GOAL_BOXES = {
	{ size = { 0.6, 7, 0.6 }, at = { -6.2, 3.5, 0 } }, -- posts
	{ size = { 0.6, 7, 0.6 }, at = { 6.2, 3.5, 0 } },
	{ size = { 13.2, 0.55, 0.55 }, at = { 0, 6.7, 0 } }, -- crossbar
	{ size = { 12.4, 4.8, 0.3 }, at = { 0, 2.4, -3.2 } }, -- net: back and sides
	{ size = { 0.3, 4.8, 3 }, at = { -6.2, 2.4, -1.7 } },
	{ size = { 0.3, 4.8, 3 }, at = { 6.2, 2.4, -1.7 } },
}

-- The field inside its chalk lines; nil when there are too few to enclose one.
function Football.field(lines: { Line }): Field?
	if #lines < 4 then
		return nil
	end
	local field = { x0 = math.huge, x1 = -math.huge, z0 = math.huge, z1 = -math.huge }
	for _, line in lines do
		field.x0 = math.min(field.x0, line.x - line.sizeX / 2)
		field.x1 = math.max(field.x1, line.x + line.sizeX / 2)
		field.z0 = math.min(field.z0, line.z - line.sizeZ / 2)
		field.z1 = math.max(field.z1, line.z + line.sizeZ / 2)
	end
	return field
end

-- As in the real game: out only when the whole ball is over the line.
function Football.isOut(field: Field, x: number, z: number, radius: number): boolean
	return x < field.x0 - radius or x > field.x1 + radius or z < field.z0 - radius or z > field.z1 + radius
end

-- `dx, dy, dz` from the player to the ball, `vx, vz` the player's speed. Returns the ball's new velocity, or nil when
-- this player does not kick it.
function Football.kick(dx: number, dy: number, dz: number, vx: number, vz: number): (number?, number?, number?)
	local away = math.sqrt(dx * dx + dz * dz)
	local speed = math.sqrt(vx * vx + vz * vz)
	if away > Football.REACH or dy < -Football.BELOW or dy > Football.ABOVE or speed < MIN_SPEED then
		return nil
	end
	local runX, runZ = vx / speed, vz / speed
	local toX, toZ = runX, runZ
	if away > 0.05 then
		toX, toZ = dx / away, dz / away
	end
	if toX * runX + toZ * runZ <= 0 then -- running away from it
		return nil
	end
	local x, z = runX * AIM + toX * (1 - AIM), runZ * AIM + toZ * (1 - AIM)
	local length = math.sqrt(x * x + z * z)
	local power = math.clamp(speed / WALK, MIN_POWER, MAX_POWER)
	return x / length * AHEAD * power, UP * power, z / length * AHEAD * power
end

-- What is left of the ball's speed after `dt` seconds of rolling, as a factor.
function Football.roll(speed: number, dt: number): number
	return if speed < REST then 0 else math.exp(-ROLL_LOSS * dt)
end

return Football
