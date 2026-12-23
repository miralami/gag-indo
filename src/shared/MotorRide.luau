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
	lean: number,
}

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

-- Lean in radians, into the corner; positive tips to the rider's right.
function MotorRide.lean(speed: number, steer: number, drive: Drive): number
	return math.rad(drive.lean) * math.clamp(steer, -1, 1) * math.clamp(speed / drive.maxSpeed, 0, 1)
end

-- Nose up or down in radians, from the ground height under each wheel. Rotation about X: negative lifts the front.
function MotorRide.pitch(front: number, back: number, wheelbase: number): number
	return math.clamp(-math.atan2(front - back, wheelbase), -math.rad(35), math.rad(35))
end

return MotorRide
