--!strict
-- Rideable village vehicles: the motorbike and the becak. OFF until the owner decides (no new gameplay before
-- Gate 1, MASTER_PLAN §4). To try them in Studio without touching this file: set the boolean attribute
-- `NaikMotor` on ServerStorage before Play. The attribute is ignored in a published server.
--
-- `kinds` is keyed by the name of the model in the map. Lengths in studs, angles in degrees, for a model at
-- scale 1; MotorService multiplies them by the model's own scale. A model's pivot is the middle of its base and
-- its front is +Z (tools/studio/village_install.luau).

local MotorRide = require(script.Parent.Parent.MotorRide)

export type Wheel = { x: number, z: number, radius: number, width: number }
export type Kind = {
	prompt: { tag: string, object: string },
	notice: string,
	drive: MotorRide.Drive,
	balance: MotorRide.Balance,
	body: {
		size: Vector3,
		centreHeight: number,
		seatHeight: number,
		seatBack: number,
		seatTilt: number,
		grip: Vector3,
		wheel: number,
	},
	wheels: { Wheel },
	look: { rim: number, spokes: number, spoke: number, hub: Color3 },
	sound: { id: number, volume: number, bell: number? },
	engine: MotorRide.Engine?,
	pedals: {
		height: number,
		back: number,
		radius: number,
		apart: number,
		ratio: number,
		sole: number,
		baked: { { at: Vector3, size: Vector3 } },
	}?,
	tub: { seatHeight: number, seatAhead: number, baskets: { Vector3 } }?,
}

local Motor = {}

Motor.enabled = false
Motor.previewAttribute = "NaikMotor"

local kinds: { [string]: Kind } = {}
Motor.kinds = kinds

kinds.motor_bebek = {
	prompt = { tag = "MotorPrompt", object = "Motor" },
	notice = "n_motor_ride",
	drive = {
		maxSpeed = 42, -- walking is 16
		reverseSpeed = 9,
		acceleration = 24,
		braking = 60,
		coasting = 14, -- slowing down with no key held
		turnRate = 115, -- degrees per second at a comfortable speed
		turnFullAt = 12, -- below this speed the bike turns less, and not at all when it stands still
		turnAtMax = 0.55, -- share of turnRate left at top speed
	},
	-- How the body moves on its tyres. Each spring pulls with `stiffness` and settles by `damping`; damping below
	-- 2 * sqrt(stiffness) lets it swing past a little before it settles.
	balance = {
		leanGravity = 58, -- lower leans further for the same corner; negative leans out of it
		maxLean = 36, -- more than this and the collider scrapes the road
		leanStiffness = 95,
		leanDamping = 12,
		dive = 0.11, -- degrees of nose per stud/s² of braking (down) or acceleration (up)
		maxDive = 7,
		diveStiffness = 120,
		diveDamping = 13,
	},
	body = {
		size = Vector3.new(1.6, 2.6, 6.8), -- the collider; it floats above the ground so kerbs do not stop it
		centreHeight = 2.3,
		seatHeight = 3,
		seatBack = 0.55, -- behind the middle
		seatTilt = 12, -- degrees the rider bends forward to the bars
		grip = Vector3.new(1.3, 4.35, 1.4), -- where a hand holds the bar, from the middle of the base
		wheel = 2.35, -- how far ahead and behind the ground is felt
	},
	-- Turning wheels, drawn over the ones baked into the mesh: just larger than those (1.19 by 0.55), and narrow
	-- enough to stay inside the fork.
	wheels = {
		{ x = 0, z = 2.43, radius = 1.21, width = 0.57 },
		{ x = 0, z = -2.28, radius = 1.21, width = 0.57 },
	},
	look = { rim = 0.66, spokes = 3, spoke = 0.075, hub = Color3.fromRGB(176, 188, 202) },
	sound = {
		id = 9112787430, -- Go Kart Engine Constant 1, ProSoundEffects (ASSET_MANIFEST.md)
		volume = 0.5,
	},
	engine = {
		idle = 0.6, -- playback speed standing still
		low = 0.8, -- just after a gear change
		high = 1.35, -- just before the next one
		gears = { 13, 27, 42 }, -- top speed of each gear
	},
}

-- Pedalled, so slow to start and quick to tire of corners. Three wheels cannot lean in: the tub rolls a little
-- to the outside instead.
kinds.becak = {
	prompt = { tag = "BecakPrompt", object = "Becak" },
	notice = "n_becak_ride",
	drive = {
		maxSpeed = 25,
		reverseSpeed = 5,
		acceleration = 9,
		braking = 30,
		coasting = 6,
		turnRate = 85,
		turnFullAt = 8,
		turnAtMax = 0.6,
	},
	balance = {
		leanGravity = -210,
		maxLean = 5,
		leanStiffness = 70,
		leanDamping = 8,
		dive = 0.1,
		maxDive = 3,
		diveStiffness = 110,
		diveDamping = 11,
	},
	body = {
		size = Vector3.new(3.5, 3, 7.4),
		centreHeight = 2.7,
		seatHeight = 3.6,
		seatBack = 1.75,
		seatTilt = 8,
		grip = Vector3.new(1, 4.25, -0.45),
		wheel = 2.4,
	},
	wheels = {
		{ x = 1.62, z = 2.05, radius = 1.36, width = 0.43 },
		{ x = -1.62, z = 2.05, radius = 1.36, width = 0.43 },
		{ x = 0, z = -2.85, radius = 1.21, width = 0.43 },
	},
	look = { rim = 0.8, spokes = 6, spoke = 0.035, hub = Color3.fromRGB(196, 58, 52) },
	sound = {
		id = 9120264350, -- Tricycle Constant Various Speeds Big 2, ProSoundEffects (ASSET_MANIFEST.md)
		volume = 0.45,
		bell = 9125390321, -- Bicycle Bell Ringing, ProSoundEffects: rung on getting on
	},
	pedals = {
		height = 1.3, -- the middle of the crank
		back = 1.05,
		radius = 0.5,
		apart = 0.75, -- each foot's distance from the middle
		ratio = 0.55, -- turns for one turn of a wheel
		sole = 0.15, -- the ankle rides this far above the pedal
		-- the pedals and arms baked into the mesh, to be cut away
		baked = {
			{ at = Vector3.new(0.78, 1.86, -1.05), size = Vector3.new(0.7, 0.3, 0.52) },
			{ at = Vector3.new(0.45, 1.7, -1.05), size = Vector3.new(0.13, 0.36, 0.16) },
			{ at = Vector3.new(-0.78, 0.76, -1.05), size = Vector3.new(0.7, 0.3, 0.52) },
			{ at = Vector3.new(-0.45, 1.05, -1.05), size = Vector3.new(0.13, 0.7, 0.16) },
		},
	},
	-- the front: a bench for a passenger, or baskets with what the driver carries (front floor, bench, on top)
	tub = {
		seatHeight = 2.4,
		seatAhead = 1.95,
		baskets = {
			Vector3.new(0.58, 1.6, 2.86),
			Vector3.new(-0.58, 1.6, 2.86),
			Vector3.new(0.58, 2.45, 2),
			Vector3.new(-0.58, 2.45, 2),
			Vector3.new(0.58, 3.12, 1.95),
			Vector3.new(-0.58, 3.12, 1.95),
		},
	},
}

Motor.itemsPerBasket = 10 -- a full first sack (Game.sackBaseCapacity) fills four of the six
Motor.reach = 10 -- prompt distance
Motor.returnAfter = 120 -- seconds an abandoned bike waits before it goes back to where it was parked
Motor.returnClearance = 40 -- but never while a player is this close
Motor.fallLimit = 60 -- this far below its parking spot it counts as lost

return Motor
