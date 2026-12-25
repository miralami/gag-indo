--!strict
-- Rideable village vehicles: the motorbike and the becak, an extra next to the MVP (D26). On since the owner tried them
-- 2026-12-24; `enabled = false` turns them back into scenery. While it is off, the boolean attribute `NaikMotor` on
-- ServerStorage still switches them on for a Studio Play.
--
-- `kinds` is keyed by the name of the model in the map. Lengths in studs, angles in degrees, for a model at
-- scale 1; MotorService multiplies them by the model's own scale. A model's pivot is the middle of its base and
-- its front is +Z (tools/studio/village_install.luau).

local MotorRide = require(script.Parent.Parent.MotorRide)

-- `part` names a mesh in the model that turns as this wheel; without it (or in an older map) one is made of parts.
export type Wheel = { x: number, z: number, radius: number, width: number, part: string? }
export type Kind = {
	prompt: { tag: string, object: string },
	notice: string,
	mesh: string?, -- the imported mesh a ridden one wears, anywhere in ServerStorage or Workspace; nil: its own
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
		seatSide: number?, -- to the left of the middle; a driver on the right sits at a negative one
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
		ring: number,
	}?,
	stand: { hinge: Vector3, foot: Vector3, folded: Vector3, width: number, seconds: number }?,
	tub: { seatHeight: number, seatAhead: number, baskets: { Vector3 } }?,
}

local Motor = {}

Motor.enabled = true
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
		seatHeight = 3.05,
		seatBack = 0.85, -- behind the middle
		seatTilt = 12, -- degrees the rider bends forward to the bars
		grip = Vector3.new(1.1, 4.02, 1.1), -- where a hand holds the bar, from the middle of the base
		wheel = 2.5, -- how far ahead and behind the ground is felt
	},
	-- the wheel meshes and their places come from assets/kendaraan/parts.json
	wheels = {
		{ x = 0, z = 2.69, radius = 1.11, width = 0.5, part = "RodaDepan" },
		{ x = 0, z = -2.33, radius = 1.15, width = 0.5, part = "RodaBelakang" },
	},
	-- the side stand, on the rider's left
	stand = {
		hinge = Vector3.new(0.36, 0.86, -0.2),
		foot = Vector3.new(0.95, 0.05, -0.6),
		folded = Vector3.new(0.17, -0.02, -1), -- which way it points while riding: back, under the swing arm
		width = 0.13,
		seconds = 0.35,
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
	mesh = "becak_kayuh",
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
		seatHeight = 3.3,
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
	-- keep these and seatHeight equal to assets/becak_kayuh/build_becak_kayuh.py
	pedals = {
		height = 2.2, -- the middle of the crank, high enough for a short R15 leg to reach
		back = 1.2,
		radius = 0.35,
		ring = 0.38,
		apart = 0.75, -- each foot's distance from the middle
		ratio = 0.55, -- turns for one turn of a wheel
		sole = 0.15, -- the ankle rides this far above the pedal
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

-- The pickup (assets/kendaraan): only a player's own (Config/Garasi), never parked in the village by itself.
kinds.pikap = {
	prompt = { tag = "PikapPrompt", object = "Pikap" },
	notice = "n_pikap_ride",
	drive = {
		maxSpeed = 38,
		reverseSpeed = 12,
		acceleration = 15,
		braking = 42,
		coasting = 9,
		turnRate = 78,
		turnFullAt = 14,
		turnAtMax = 0.6,
	},
	balance = {
		leanGravity = -420, -- the body rolls out of a corner
		maxLean = 4,
		leanStiffness = 80,
		leanDamping = 10,
		dive = 0.09,
		maxDive = 3,
		diveStiffness = 100,
		diveDamping = 11,
	},
	body = {
		size = Vector3.new(7, 5.6, 16.6),
		centreHeight = 4,
		seatHeight = 3.75,
		seatBack = -3.5, -- in the cab, ahead of the middle
		seatTilt = 0,
		seatSide = -1.55,
		grip = Vector3.new(0.6, 5.1, 5.9),
		wheel = 5,
	},
	wheels = {
		{ x = 3.05, z = 5.2, radius = 1.42, width = 0.9, part = "RodaDepanKiri" },
		{ x = -3.05, z = 5.2, radius = 1.42, width = 0.9, part = "RodaDepanKanan" },
		{ x = 3.05, z = -4.75, radius = 1.42, width = 0.9, part = "RodaBelakangKiri" },
		{ x = -3.05, z = -4.75, radius = 1.42, width = 0.9, part = "RodaBelakangKanan" },
	},
	look = { rim = 0.66, spokes = 5, spoke = 0.06, hub = Color3.fromRGB(176, 188, 202) },
	sound = {
		id = 9112787430, -- the motorbike's engine, turned lower
		volume = 0.55,
	},
	engine = { idle = 0.4, low = 0.52, high = 0.9, gears = { 9, 20, 38 } },
}

Motor.itemsPerBasket = 10 -- a full first sack (Game.sackBaseCapacity) fills four of the six
Motor.reach = 10 -- prompt distance
Motor.returnAfter = 120 -- seconds an abandoned bike waits before it goes back to where it was parked
Motor.returnClearance = 40 -- but never while a player is this close
Motor.fallLimit = 60 -- this far below its parking spot it counts as lost

return Motor
