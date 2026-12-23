--!strict
-- Rideable motorbikes. OFF until the owner decides (no new gameplay before Gate 1, MASTER_PLAN §4).
-- To try it in Studio without touching this file: set the boolean attribute `NaikMotor` on ServerStorage
-- before Play. The attribute is ignored in a published server.
--
-- Lengths in studs, angles in degrees, for a model at scale 1; MotorService multiplies them by the model's own
-- scale. The model's pivot is the middle of its base and its front is +Z (tools/studio/village_install.luau).

local Motor = {}

Motor.enabled = false
Motor.previewAttribute = "NaikMotor"
Motor.modelName = "motor_bebek"

Motor.drive = {
	maxSpeed = 42, -- walking is 16
	reverseSpeed = 9,
	acceleration = 24,
	braking = 60,
	coasting = 14, -- slowing down with no key held
	turnRate = 115, -- degrees per second at a comfortable speed
	turnFullAt = 12, -- below this speed the bike turns less, and not at all when it stands still
	turnAtMax = 0.55, -- share of turnRate left at top speed
}

-- How the body moves on its tyres. Each spring pulls with `stiffness` and settles by `damping`; damping below
-- 2 * sqrt(stiffness) lets it swing past a little before it settles.
Motor.balance = {
	leanGravity = 58, -- lower leans further for the same corner
	maxLean = 36, -- more than this and the collider scrapes the road
	leanStiffness = 95,
	leanDamping = 12,
	dive = 0.11, -- degrees of nose per stud/s² of braking (down) or acceleration (up)
	maxDive = 7,
	diveStiffness = 120,
	diveDamping = 13,
}

Motor.body = {
	size = Vector3.new(1.6, 2.6, 6.8), -- the collider; it floats above the ground so kerbs do not stop it
	centreHeight = 2.3,
	seatHeight = 3,
	seatBack = 0.55, -- behind the middle
	seatTilt = 12, -- degrees the rider bends forward to the bars
	grip = Vector3.new(1.3, 4.35, 1.4), -- where a hand holds the bar, from the middle of the base
	wheel = 2.35, -- each wheel's distance from the middle
}

-- Turning wheels, drawn over the ones baked into the mesh: just larger than those (1.19 by 0.55), and narrow
-- enough to stay inside the fork.
Motor.wheels = {
	radius = 1.21,
	width = 0.57,
	front = 2.43,
	back = -2.28,
}

Motor.engine = {
	soundId = 9112787430, -- Go Kart Engine Constant 1, ProSoundEffects (ASSET_MANIFEST.md)
	volume = 0.5,
	idle = 0.6, -- playback speed standing still
	low = 0.8, -- just after a gear change
	high = 1.35, -- just before the next one
	gears = { 13, 27, 42 }, -- top speed of each gear
}

Motor.reach = 10 -- prompt distance
Motor.returnAfter = 120 -- seconds an abandoned bike waits before it goes back to where it was parked
Motor.returnClearance = 40 -- but never while a player is this close
Motor.fallLimit = 60 -- this far below its parking spot it counts as lost

return Motor
