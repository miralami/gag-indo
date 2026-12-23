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
	seatBack = 1.1, -- behind the middle
	wheel = 2.35, -- each wheel's distance from the middle
}

Motor.reach = 10 -- prompt distance
Motor.returnAfter = 120 -- seconds an abandoned bike waits before it goes back to where it was parked
Motor.returnClearance = 40 -- but never while a player is this close
Motor.fallLimit = 60 -- this far below its parking spot it counts as lost

return Motor
