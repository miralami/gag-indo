--!strict
-- Patroli: the village guard on his round (D33, layer A). BEYOND MVP: switch him off with `enabled = false`.
--
-- Cheating becomes a matter of timing instead of dice: he walks from yard to yard, the bigger farms and the ones with
-- oplosan more often, and he only knows what he can see. A cheat in front of his eyes is a raid at once; standing next
-- to oplosan crops he gets suspicious bit by bit. Coffee sends him away. At night he sees less far.
-- Everything here is pure, so the rules can be tested without the engine.

local Patroli = {}

Patroli.enabled = true
Patroli.rank = "petani" -- only yards of this rank are on the round, so a newcomer learns to farm in peace
Patroli.speed = 11
Patroli.staySeconds = 20 -- in one yard
Patroli.turnSeconds = 3.5 -- between two looks around
Patroli.restSeconds = 20 -- between two yards
Patroli.againSeconds = 180 -- before he comes back to the same yard: a lonely farmer had him there every 49 seconds
Patroli.range = 46
Patroli.nightRange = 24
Patroli.halfAngle = 60 -- degrees to each side of where he faces
Patroli.spotSeconds = 12 -- looking at one oplosan plant until he is sure
Patroli.spotPerExtra = 0.05 -- every further plant in view makes that this much faster
Patroli.forgetSeconds = 25 -- from sure to nothing, once he sees nothing any more
Patroli.coffeeSeconds = 75
Patroli.coffeeMin = 60
Patroli.coffeeShare = 0.03 -- of the cash in the pocket
Patroli.coffeeMax = 5000

export type Point = { X: number, Z: number }

-- Can he, standing at `eye` and facing `look`, see `target`? Height does not matter in a yard.
function Patroli.sees(eye: Point, look: Point, target: Point, range: number): boolean
	local dx, dz = target.X - eye.X, target.Z - eye.Z
	local distance = math.sqrt(dx * dx + dz * dz)
	if distance > range then
		return false
	end
	local facing = math.sqrt(look.X * look.X + look.Z * look.Z)
	if distance < 3 or facing < 1e-6 then
		return distance < 3 -- right beside him he hears it
	end
	return (dx * look.X + dz * look.Z) / (distance * facing) >= math.cos(math.rad(Patroli.halfAngle))
end

-- The suspicion after `dt` seconds with `seen` oplosan plants in view; 100 is certainty.
function Patroli.suspicion(value: number, seen: number, dt: number): number
	if seen > 0 then
		value += 100 / Patroli.spotSeconds * (1 + Patroli.spotPerExtra * (seen - 1)) * dt
	else
		value -= 100 / Patroli.forgetSeconds * dt
	end
	return math.clamp(value, 0, 100)
end

-- How interesting a yard is: everybody a little, machines and slots more, oplosan most.
function Patroli.weight(machines: number, slots: number, hot: number): number
	return 1 + machines * 0.25 + slots / 48 + math.min(hot, 12) * 0.25
end

-- Picks an index from a list of weights; 0 for an empty list. `roll` is in [0, 1).
function Patroli.pick(weights: { number }, roll: number): number
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local point = roll * total
	for index, weight in weights do
		point -= weight
		if point < 0 then
			return index
		end
	end
	return #weights
end

function Patroli.coffee(cash: any): number
	local money = if type(cash) == "number" and cash == cash then cash else 0
	return math.floor(math.clamp(money * Patroli.coffeeShare, Patroli.coffeeMin, Patroli.coffeeMax))
end

return Patroli
