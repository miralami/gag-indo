--!strict
-- MotorRide: the arithmetic of riding a motorbike. No instances, so Lune can test it; MotorController feeds it
-- the seat's throttle and steer every physics step.

local MotorRide = {}

export type Drive = {
	maxSpeed: number,
	reverseSpeed: number,
	acceleration: number,
	braking: number,
	coasting: number,
	turnRate: number,
	turnFullAt: number,
	turnAtMax: number,
}

export type Balance = {
	leanGravity: number,
	maxLean: number,
	leanStiffness: number,
	leanDamping: number,
	dive: number,
	maxDive: number,
	diveStiffness: number,
	diveDamping: number,
}

export type Engine = { idle: number, low: number, high: number, gears: { number } }

local SPRING_STEP = 1 / 60 -- a slow frame is cut into steps this long, so the springs never blow up

-- May bikes be ridden here? The preview attribute only counts inside Studio.
function MotorRide.allowed(enabled: any, isStudio: any, preview: any): boolean
	return enabled == true or (isStudio == true and preview == true)
end

local function approach(value: number, goal: number, amount: number): number
	if value < goal then
		return math.min(goal, value + amount)
	end
	return math.max(goal, value - amount)
end

-- The next speed. Throttle is -1 to 1; pushing against the direction of travel brakes to a stop first.
function MotorRide.speed(speed: number, throttle: number, dt: number, drive: Drive): number
	throttle = math.clamp(throttle, -1, 1)
	if math.abs(throttle) < 0.05 then
		return approach(speed, 0, drive.coasting * dt)
	elseif speed * throttle < 0 then
		return approach(speed, 0, drive.braking * dt)
	end
	local goal = throttle * (if throttle > 0 then drive.maxSpeed else drive.reverseSpeed)
	return approach(speed, goal, drive.acceleration * dt)
end

-- A wall or a tree stops the bike: when it really moved much slower than asked, carry on from the real speed.
function MotorRide.afterCollision(asked: number, real: number): number
	if math.abs(asked) - math.abs(real) > 8 or (asked * real < 0 and math.abs(asked) > 8) then
		return if asked * real > 0 then real else 0
	end
	return asked
end

-- Change of heading in radians. Heading 0 looks along +Z and grows to the left, so steering right (+1) lowers it.
function MotorRide.turn(speed: number, steer: number, dt: number, drive: Drive): number
	local pace = math.abs(speed)
	local grip = math.min(1, pace / drive.turnFullAt)
	local fast = math.clamp((pace - drive.turnFullAt) / math.max(1, drive.maxSpeed - drive.turnFullAt), 0, 1)
	local rate = math.rad(drive.turnRate) * grip * (1 + (drive.turnAtMax - 1) * fast)
	local direction = if speed < 0 then -1 else 1
	return -math.clamp(steer, -1, 1) * rate * direction * dt
end

-- The lean in radians that balances a corner: sideways acceleration (speed times radians turned per second)
-- against gravity. Positive tips to the rider's right, always into the corner.
function MotorRide.lean(speed: number, headingRate: number, balance: Balance): number
	local limit = math.rad(balance.maxLean)
	return math.clamp(-math.atan(speed * headingRate / balance.leanGravity), -limit, limit)
end

-- Nose down (positive) under braking and up under acceleration, in radians.
function MotorRide.dive(acceleration: number, balance: Balance): number
	return math.rad(math.clamp(-acceleration * balance.dive, -balance.maxDive, balance.maxDive))
end

-- One frame of a damped spring towards a goal. Returns the new value and its new velocity.
function MotorRide.spring(
	value: number,
	velocity: number,
	goal: number,
	stiffness: number,
	damping: number,
	dt: number
): (number, number)
	local steps = math.clamp(math.ceil(dt / SPRING_STEP), 1, 30)
	local step = math.min(dt / steps, SPRING_STEP)
	for _ = 1, steps do
		velocity += ((goal - value) * stiffness - velocity * damping) * step
		value += velocity * step
	end
	return value, velocity
end

-- Nose up or down in radians, from the ground height under each wheel. Rotation about X: negative lifts the front.
function MotorRide.pitch(front: number, back: number, wheelbase: number): number
	return math.clamp(-math.atan2(front - back, wheelbase), -math.rad(35), math.rad(35))
end

-- The same gears for a tuned engine: each one reaches `faster` times as far.
function MotorRide.gearing(engine: Engine, faster: number): Engine
	local gears = {}
	for index, top in engine.gears do
		gears[index] = top * faster
	end
	return { idle = engine.idle, low = engine.low, high = engine.high, gears = gears }
end

-- Playback speed of the engine sound: it climbs through each gear and drops back at the change.
function MotorRide.enginePitch(speed: number, engine: Engine): number
	local pace = math.abs(speed)
	local from = 0
	for gear, top in engine.gears do
		if pace < top or gear == #engine.gears then
			local bottom = if gear == 1 then engine.idle else engine.low
			return bottom + (engine.high - bottom) * math.clamp((pace - from) / (top - from), 0, 1)
		end
		from = top
	end
	return engine.idle
end

-- Where a foot is on its pedal's circle, as height and distance ahead of the crank. Side is 1 or -1: the feet are
-- always opposite each other. A growing angle rolls the bike forward.
function MotorRide.pedal(angle: number, side: number, radius: number): (number, number)
	return math.cos(angle) * radius * side, math.sin(angle) * radius * side
end

-- How far the side stand is folded, 0 (standing) to 1 (away), a moment later.
function MotorRide.fold(folded: number, ridden: boolean, dt: number, seconds: number): number
	local step = dt / math.max(seconds, 0.01)
	return math.clamp(folded + (if ridden then step else -step), 0, 1)
end

-- Which crop each basket of the becak shows: one per `perBasket` items, biggest crop first, at least one basket
-- for anything carried, never more than `most`.
function MotorRide.baskets(produce: any, perBasket: number, most: number): { string }
	local counts: { [string]: number } = {}
	for _, stack in if type(produce) == "table" then produce else {} do
		local count = if type(stack) == "table" then stack.count else nil
		if type(count) == "number" and count > 0 and count < math.huge and type(stack.crop) == "string" then
			counts[stack.crop] = (counts[stack.crop] or 0) + count
		end
	end
	local crops = {}
	for crop in counts do
		table.insert(crops, crop)
	end
	table.sort(crops, function(a, b)
		return if counts[a] == counts[b] then a < b else counts[a] > counts[b]
	end)
	local out = {}
	for _, crop in crops do
		for _ = 1, math.min(most, math.ceil(counts[crop] / perBasket)) do
			if #out < most then
				table.insert(out, crop)
			end
		end
	end
	return out
end

return MotorRide
