--!strict
-- Pose: how a villager of the lobby sits, eats, drums or dances, worked out here instead of by an animation. Pure numbers: a pose
-- is "legs+arms", for example "lesehan+makan", and every joint gets an angle for a moment in time. client/World/VillageLife puts
-- the figure's parts there. Cheaper than an Animator, and a figure far away simply holds still.

local Pose = {}

export type Turns = { [string]: CFrame } -- by joint, as the rig names them
type Maker = (time: number) -> Turns

local rad, sin = math.rad, math.sin

-- x: forward and up, y: twist, z: out to the figure's right
local function turn(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(0, rad(y or 0), 0) * CFrame.Angles(0, 0, rad(z or 0)) * CFrame.Angles(rad(x), 0, 0)
end

-- 0 most of the time, a soft bump to 1 for `share` of every `period` seconds
local function pulse(time: number, period: number, share: number): number
	local at = (time / period) % 1 / share
	return if at < 1 then sin(at * math.pi) ^ 2 else 0
end

local LEGS: { [string]: Maker } = {
	lesehan = function() -- cross-legged on a mat, as client/World/Lesehan does it for players
		return {
			LeftHip = CFrame.Angles(0, rad(52), 0) * CFrame.Angles(rad(86), 0, 0),
			RightHip = CFrame.Angles(0, rad(-52), 0) * CFrame.Angles(rad(94), 0, 0),
			LeftKnee = CFrame.Angles(0, 0, rad(125)),
			RightKnee = CFrame.Angles(0, 0, rad(-125)),
		}
	end,
	duduk = function()
		return { LeftHip = turn(86, 6), RightHip = turn(86, -6), LeftKnee = turn(-84), RightKnee = turn(-80) }
	end,
	ayun = function(time) -- on a swing: the shins go with it
		local kick = 28 * sin(time * 2.05 + 0.6)
		return { LeftHip = turn(88), RightHip = turn(88), LeftKnee = turn(-58 + kick), RightKnee = turn(-58 + kick) }
	end,
	berdiri = function()
		return { LeftHip = turn(0, 0, -4), RightHip = turn(0, 0, 4) }
	end,
	kangkang = function() -- somebody who is not going to move aside
		return { LeftHip = turn(0, 0, -17), RightHip = turn(0, 0, 17) }
	end,
	joget = function(time)
		local s = sin(time * 5.2)
		return {
			LeftHip = turn(10 + 14 * s, 0, -8),
			RightHip = turn(10 - 14 * s, 0, 8),
			LeftKnee = turn(-14 - 14 * s),
			RightKnee = turn(-14 + 14 * s),
			Waist = turn(0, 10 * s, 7 * s),
		}
	end,
}

local ARMS: { [string]: Maker } = {
	diam = function(time)
		local s = sin(time * 1.3)
		return {
			LeftShoulder = turn(30 + s, 0, -5),
			RightShoulder = turn(28 + s, 0, 5),
			LeftElbow = turn(42),
			RightElbow = turn(46),
			Neck = turn(-4, 14 * sin(time * 0.37)),
		}
	end,
	lepas = function(time)
		local s = sin(time * 1.4)
		return {
			LeftShoulder = turn(3 * s, 0, -6),
			RightShoulder = turn(-3 * s, 0, 6),
			LeftElbow = turn(12),
			RightElbow = turn(14),
			Neck = turn(0, 16 * sin(time * 0.41)),
		}
	end,
	setir = function(time) -- both hands on a big flat wheel, always correcting a little
		local s = sin(time * 1.9) + 0.5 * sin(time * 4.3)
		return {
			LeftShoulder = turn(58 + 4 * s, 0, 4),
			RightShoulder = turn(58 - 4 * s, 0, -4),
			LeftElbow = turn(24 - 3 * s),
			RightElbow = turn(24 + 3 * s),
			Neck = turn(-2, 10 * sin(time * 0.5)),
		}
	end,
	setop = function(time) -- a policeman's flat hand
		local s = sin(time * 1.1)
		return {
			RightShoulder = turn(92 + s, 0, 4),
			RightElbow = turn(4),
			LeftShoulder = turn(8, 0, -18),
			LeftElbow = turn(58),
			Neck = turn(2),
		}
	end,
	makan = function(time) -- from the plate to the mouth
		local up = pulse(time, 4.2, 0.45)
		return {
			LeftShoulder = turn(34, 0, -6),
			LeftElbow = turn(50),
			RightShoulder = turn(38 + 22 * up, -14 * up, 4),
			RightElbow = turn(40 + 72 * up),
			Neck = turn(-14 + 8 * up),
			Waist = turn(-6),
		}
	end,
	ngobrol = function(time)
		local a, b = pulse(time, 3.4, 0.6), pulse(time + 1.9, 5.1, 0.4)
		return {
			LeftShoulder = turn(24 + 30 * b, 0, -8 - 10 * b),
			LeftElbow = turn(48 + 26 * b),
			RightShoulder = turn(28 + 38 * a, 0, 8 + 14 * a),
			RightElbow = turn(50 + 30 * a),
			Neck = turn(3 * sin(time * 2.3), 20 * sin(time * 0.6)),
		}
	end,
	gendang = function(time)
		local s = sin(time * 9)
		return {
			LeftShoulder = turn(44 + 13 * s, 0, -16),
			RightShoulder = turn(44 - 13 * s, 0, 16),
			LeftElbow = turn(48 + 12 * s),
			RightElbow = turn(48 - 12 * s),
			Neck = turn(-8 + 5 * sin(time * 4.5)),
			Waist = turn(-5),
		}
	end,
	nyanyi = function(time) -- one hand holds the microphone, the other one tells the story
		local s = sin(time * 1.7)
		return {
			RightShoulder = turn(52, -18, 8),
			RightElbow = turn(112),
			LeftShoulder = turn(48 + 26 * s, 0, -34 - 12 * s),
			LeftElbow = turn(24),
			Neck = turn(8, 8 * s),
			Waist = turn(0, 9 * s, 3 * s),
		}
	end,
	tepuk = function(time)
		local s = math.abs(sin(time * 4.6))
		return {
			LeftShoulder = turn(62, -20 + 22 * s),
			RightShoulder = turn(62, 20 - 22 * s),
			LeftElbow = turn(46),
			RightElbow = turn(46),
			Neck = turn(4),
		}
	end,
	joget = function(time) -- thumbs up, as at every wedding
		local s = sin(time * 5.2)
		return {
			LeftShoulder = turn(66 + 24 * s, 0, -16),
			RightShoulder = turn(66 - 24 * s, 0, 16),
			LeftElbow = turn(68),
			RightElbow = turn(68),
			Neck = turn(3, 10 * s),
		}
	end,
	sentil = function(time) -- flicks a carrom piece
		local flick = pulse(time, 5.6, 0.16)
		return {
			LeftShoulder = turn(36, 0, -8),
			LeftElbow = turn(44),
			RightShoulder = turn(56 + 16 * flick, 0, 4),
			RightElbow = turn(34 - 22 * flick),
			Neck = turn(-20, 5 * sin(time * 0.8)),
			Waist = turn(-12),
		}
	end,
	kipas = function(time) -- fans the charcoal
		local s = sin(time * 11)
		return {
			LeftShoulder = turn(40, 0, -6),
			LeftElbow = turn(40),
			RightShoulder = turn(46 + 10 * s, 0, 14),
			RightElbow = turn(50 + 20 * s),
			Neck = turn(-16),
			Waist = turn(-6),
		}
	end,
	pegang = function() -- both ropes of a swing
		return {
			LeftShoulder = turn(78, 0, -22),
			RightShoulder = turn(78, 0, 22),
			LeftElbow = turn(62),
			RightElbow = turn(62),
			Neck = turn(6),
		}
	end,
}

-- The two halves of "legs+arms", or nil when there is no such pose.
function Pose.parse(name: string): (string?, string?)
	local legs, arms = string.match(name, "^(%l+)%+(%l+)$")
	if not legs or not arms or not LEGS[legs] or not ARMS[arms] then
		return nil, nil
	end
	return legs, arms
end

function Pose.sits(name: string): boolean
	local legs = Pose.parse(name)
	return legs == "lesehan" or legs == "duduk" or legs == "ayun"
end

function Pose.turns(name: string, time: number): Turns
	local legs, arms = Pose.parse(name)
	assert(legs and arms, "no pose " .. name)
	local all = LEGS[legs](time)
	for joint, angle in ARMS[arms](time) do
		all[joint] = if all[joint] then all[joint] * angle else angle
	end
	return all
end

-- The village's swings: radians from hanging straight, the same for everybody at the same server time.
Pose.SWING = { full = rad(23), breeze = rad(3), speed = 2.05 }
function Pose.swing(x: number, z: number, time: number, taken: number): number
	local size = Pose.SWING.breeze + (Pose.SWING.full - Pose.SWING.breeze) * taken
	return size * sin(time * Pose.SWING.speed + (x * 0.7 + z * 1.3) % (2 * math.pi))
end

return Pose
