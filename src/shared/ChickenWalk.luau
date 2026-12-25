--!strict
-- How a yard chicken spends its time: stand, peck, turn, walk a few steps near its home. Plain numbers and no Roblox
-- API, so it runs in Lune; World/Chickens (client) draws it. Yaw 0 looks along +Z, like the village-set models.

export type Mode = "stand" | "peck" | "walk" | "crow"
export type Kind = { radius: number, speed: number, waddle: number, stride: number }
export type Bird = {
	kind: Kind,
	homeX: number,
	homeZ: number,
	x: number,
	z: number,
	yaw: number,
	mode: Mode,
	left: number, -- seconds left of standing, pecking or crowing
	targetX: number,
	targetZ: number,
	stride: number, -- studs walked, drives the waddle
	pecked: number, -- seconds into this peck or crow
	gait: number, -- 0 standing to 1 walking, so the legs come to rest instead of snapping
}
-- phase: where in its stride the chicken is, two steps to a turn; gait: 0 standing to 1 walking. Both are for ChickenWalk.leg.
export type Pose = { lift: number, pitch: number, roll: number, phase: number, gait: number, bob: number }
-- One leg, seen from the side: the foot ahead of the hip and above the ground, the droop of its toes, and how far forward
-- the upper and lower bone point from straight down, in radians. The joint bends backwards, as a bird's does.
export type Leg = { ahead: number, up: number, droop: number, upper: number, lower: number, bone: number }

local ChickenWalk = {}

ChickenWalk.ENABLED = true

-- by model name; radius is how far from home it goes and stride the length of one step, in studs
ChickenWalk.KINDS = {
	ayam_jago = { radius = 8, speed = 2.6, waddle = 0.07, stride = 0.8 },
	ayam_betina = { radius = 6, speed = 2.2, waddle = 0.08, stride = 0.55 },
	-- one mesh with two chicks side by side: rolling it would lift one of them, so it only hops
	anak_ayam = { radius = 2.5, speed = 3, waddle = 0, stride = 0.16 },
} :: { [string]: Kind }

local TURN = 5 -- radians per second
local FACING = 0.08 -- close enough to the heading to start walking
local MIN_WALK = 1 -- a shorter walk looks like a twitch
local TRIES = 6
local LONGER = 1.18 -- the two bones together, against the height of the hip: more is a deeper crouch
local RAISE = 0.45 -- how high a foot is lifted, against the height of the hip
local DROOP = 1.4
local SETTLE = 6 -- share of the gait gained or lost per second
local PECK_TIME = 0.55 -- one dip of the head
local PECK_PITCH = 0.6
local CROW_PITCH = -0.35
local CROW_EASE = 0.3 -- seconds to throw the head back, and to lower it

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
		gait = 0,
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
	local walking = bird.mode == "walk"
	bird.gait = math.clamp(bird.gait + (if walking then dt else -dt) * SETTLE, 0, 1)
	if not walking then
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

-- Stop and crow. Not in the middle of a walk: false means ask again later.
function ChickenWalk.crow(bird: Bird, seconds: number): boolean
	if bird.mode == "walk" then
		return false
	end
	bird.mode, bird.left, bird.pecked = "crow", seconds, 0
	return true
end

-- When the rooster nearest to the player crows. There is one voice for them all, so two never crow over each other.
export type Voice = { left: number, near: boolean }
type Waits = { firstWait: { number }, wait: { number } }

-- True when a crow is due; it stays due until ChickenWalk.crowed.
function ChickenWalk.crowDue(voice: Voice, dt: number, near: boolean, waits: Waits, random: () -> number): boolean
	if near and not voice.near then
		voice.left = math.max(voice.left, between(random, waits.firstWait[1], waits.firstWait[2]))
	end
	voice.near = near
	voice.left = math.max(0, voice.left - dt)
	return near and voice.left == 0
end

function ChickenWalk.crowed(voice: Voice, waits: Waits, random: () -> number)
	voice.left = between(random, waits.wait[1], waits.wait[2])
end

-- The body on top of the position. Positive pitch puts the beak down. `lift` is for a chicken in one piece, which can only
-- hop; one with legs of its own (client World/ChickenBody) uses bob, phase and gait.
function ChickenWalk.pose(bird: Bird): Pose
	local phase = bird.stride / bird.kind.stride * math.pi
	local swing = math.sin(phase) * bird.gait
	local pitch = 0
	if bird.mode == "peck" then
		local dip = math.sin(bird.pecked % PECK_TIME / PECK_TIME * math.pi)
		-- the pair of chicks is pitched less, for the same reason it does not roll
		pitch = dip * (if bird.kind.waddle > 0 then PECK_PITCH else 0.2)
	elseif bird.mode == "crow" then
		pitch = CROW_PITCH * math.clamp(math.min(bird.pecked, bird.left) / CROW_EASE, 0, 1)
	end
	-- highest over the standing leg, nodding forward into each step
	local beat = 2 * phase
	pitch += 0.05 * math.sin(beat) * bird.gait
	return {
		lift = math.abs(swing) * 0.08,
		pitch = pitch,
		roll = swing * bird.kind.waddle,
		phase = phase,
		gait = bird.gait,
		bob = -math.cos(beat) * bird.gait,
	}
end

-- `side` is 1 or -1, `hip` and `ankle` their heights and `stride` one step, all in studs. A foot on the ground moves back
-- exactly as fast as the chicken moves forward, so it does not slide.
function ChickenWalk.leg(phase: number, gait: number, side: number, hip: number, ankle: number, stride: number): Leg
	local turn = (phase / (2 * math.pi) + (if side > 0 then 0.5 else 0)) % 1
	local ahead, up, droop = 0, 0, 0
	if turn < 0.5 then
		ahead = stride * (0.5 - 2 * turn)
	else
		local through = 2 * turn - 1
		local arc = math.sin(math.pi * through)
		ahead = -stride * 0.5 * math.cos(math.pi * through)
		up = arc * RAISE * hip * gait
		droop = arc * (1 - through) * DROOP * gait
	end
	ahead *= gait
	local tall = hip - ankle
	local bone = tall * LONGER / 2
	local down = tall - up
	local aim = math.atan2(ahead, down)
	local bend = math.acos(math.min(1, math.sqrt(ahead * ahead + down * down) / (2 * bone)))
	return { ahead = ahead, up = up, droop = droop, upper = aim - bend, lower = aim + bend, bone = bone }
end

return ChickenWalk
