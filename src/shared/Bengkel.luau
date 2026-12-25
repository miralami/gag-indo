--!strict
-- UBENGKEL, the village workshop, as plain data: where it stands and where things happen in it. The building is a model
-- (assets/bengkel), put into the map by tools/studio/bengkel_build.luau. Studs in its own frame: x to the viewer's right,
-- y up from the ground, front +Z, origin in the middle of the footprint.

local Bengkel = {}

Bengkel.ENABLED = true
Bengkel.NAME = "UBENGKEL"
Bengkel.MODEL = "Ubengkel"

-- "Bengkel motor" in tools/studio/village_denah.py; the plan keeps this ground free. The front faces the west garden road.
Bengkel.SPOT = { x = -300, z = -105, yaw = -70.19 }
Bengkel.WIDTH, Bengkel.DEPTH = 28, 22
Bengkel.FLOOR = 0.6

-- The bike being serviced when nobody else's is: a copy of the map's own model. Another name, so that nobody rides it off.
Bengkel.BIKE = { template = "motor_bebek", name = "MotorServis", scale = 1.1 }
Bengkel.LIFT = { x = -7.6, y = 1.66, z = -2.4 } -- a player's motorbike goes here
Bengkel.BAY = { x = -5, z = 22, yaw = 180 } -- a pickup is too long for the door: nose to the ramp, in front
Bengkel.OUT = { x = -5, z = 23, yaw = 90 } -- where a finished or new vehicle waits, along the front
Bengkel.COUNTER = { x = 8.3, y = 3.6, z = 3 }
Bengkel.PEOPLE = {
	bengkel_montir = { template = "R8_bapak_ojek", x = -3.6, z = -1.6, y = 0.6, turn = -80 },
	bengkel_kasir = { template = "R7_pedagang", x = 8.3, z = -1.6, y = 0.6 },
}

return Bengkel
