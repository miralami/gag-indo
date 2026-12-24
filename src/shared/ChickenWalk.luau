--!strict
-- How a yard chicken spends its time: stand, peck, turn, walk a few steps near its home. Plain numbers and no Roblox
-- API, so it runs in Lune; World/Chickens (client) draws it. Yaw 0 looks along +Z, like the village-set models.

export type Mode = "stand" | "peck" | "walk"
export type Kind = { radius: number, speed: number, waddle: number }
export type Bird = {
	kind: Kind,
	homeX: number,
	homeZ: number,
	x: number,
	z: number,
	yaw: number,
	mode: Mode,
	left: number, -- seconds left of standing or pecking
	targetX: number,
	targetZ: number,
	stride: number, -- studs walked, drives the waddle
	pecked: number, -- seconds into this peck
}
export type Pose = { lift: number, pitch: number, roll: number }

local ChickenWalk = {}

ChickenWalk.ENABLED = true

-- by model name; radius is how far from home it goes, in studs
ChickenWalk.KINDS = {
	ayam_jago = { radius = 8, speed = 2.6, waddle = 0.07 },
	ayam_betina = { radius = 6, speed = 2.2, waddle = 0.08 },
	-- one mesh with two chicks side by side: rolling it would lift one of them, so it only hops
	anak_ayam = { radius = 2.5, speed = 3, waddle = 0 },
} :: { [string]: Kind }

local TURN = 5 -- radians per second
local FACING = 0.08 -- close enough to the heading to start walking
local MIN_WALK = 1 -- a shorter walk looks like a twitch
local TRIES = 6
local STEP_LENGTH = 0.7
local PECK_TIME = 0.55 -- one dip of the head
local PECK_PITCH = 0.6

local function between(random: () -> number, low: number, high: number): number
	return low + (high - low) * random()
end

local function turnBetween(from: number, to: number): number
	return (to - from + math.pi) % (2 * math.pi) - math.pi
end

function ChickenWalk.new(kind: Kind, x: number, z: number, yaw: number, random: () -> number): Bird
	return {
		kind = kind,
		homeX = x,
		homeZ = z,
		x = x,
		z = z,
		yaw = yaw,
		mode = "stand",
		left = between(random, 0, 3), -- so a yard does not set off all at once
		targetX = x,
		targetZ = z,
		stride = 0,
		pecked = 0,
	}
end

local function rest(bird: Bird, random: () -> number)
	if random() < 0.6 then
		bird.mode = "peck"
		bird.left = PECK_TIME * math.floor(between(random, 2, 6))
		bird.pecked = 0
	else
		bird.mode = "stand"
		bird.left = between(random, 0.8, 3)
	end
end

-- `clear(x, z)` says whether the bird can walk straight from where it is to that spot.
local function chooseTarget(bird: Bird, random: () -> number, clear: (number, number) -> boolean): boolean
	for _ = 1, TRIES do
		local angle = between(random, 0, 2 * math.pi)
		local away = bird.kind.radius * math.sqrt(random())
		local x, z = bird.homeX + math.sin(angle) * away, bird.homeZ + math.cos(angle) * away
		if math.sqrt((x - bird.x) ^ 2 + (z - bird.z) ^ 2) >= MIN_WALK and clear(x, z) then
			bird.targetX, bird.targetZ = x, z
			return true
		end
	end
	return false
end

function ChickenWalk.step(bird: Bird, dt: number, random: () -> number, clear: (number, number) -> boolean)
	if bird.mode ~= "walk" then
		-- chicks follow their hen: once she has moved off they do not finish their rest
		local strayed = math.sqrt((bird.x - bird.homeX) ^ 2 + (bird.z - bird.homeZ) ^ 2)
		if strayed > bird.kind.radius * 1.5 then
			bird.left = math.min(bird.left, 0.4)
		end
		bird.left -= dt
		bird.pecked += dt
		if bird.left <= 0 then
			if chooseTarget(bird, random, clear) then
				bird.mode = "walk"
			else
				rest(bird, random)
			end
		end
		return
	end
	local dx, dz = bird.targetX - bird.x, bird.targetZ - bird.z
	local away = math.sqrt(dx * dx + dz * dz)
	local move = bird.kind.speed * dt
	if away <= move then
		bird.x, bird.z = bird.targetX, bird.targetZ
		rest(bird, random)
		return
	end
	-- turn on the spot first, so it never leaves the straight line that was checked
	local turn = turnBetween(bird.yaw, math.atan2(dx, dz))
	bird.yaw += math.clamp(turn, -TURN * dt, TURN * dt)
	bird.stride += move
	if math.abs(turn) <= math.max(FACING, TURN * dt) then
		bird.x += dx / away * move
		bird.z += dz / away * move
	end
end

-- The body on top of the position: a hop and a waddle for walking, a dip for pecking. The mesh is one piece, so the
-- legs do not move on their own. Positive pitch puts the beak down.
function ChickenWalk.pose(bird: Bird): Pose
	if bird.mode == "walk" then
		local swing = math.sin(bird.stride / STEP_LENGTH * math.pi)
		return { lift = math.abs(swing) * 0.08, pitch = 0, roll = swing * bird.kind.waddle }
	elseif bird.mode == "peck" then
		local dip = math.sin(bird.pecked % PECK_TIME / PECK_TIME * math.pi)
		-- the pair of chicks is pitched less, for the same reason it does not roll
		return { lift = 0, pitch = dip * (if bird.kind.waddle > 0 then PECK_PITCH else 0.2), roll = 0 }
	end
	return { lift = 0, pitch = 0, roll = 0 }
end

return ChickenWalk
