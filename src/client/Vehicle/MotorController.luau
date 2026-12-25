-- MotorController: drives the motorbike or becak this player sits on. The seat already turns keyboard, thumbstick and
-- gamepad into throttle and steer, and Jump gets off, so there are no buttons of our own. MotorService does the
-- seating and parking; without it (feature off) no seat carries MotorScale and this module stays idle.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)
local Garasi = require(Shared.Config.Garasi)
local MotorRide = require(Shared.MotorRide)

local MotorController = {}

local PROBE = 8 -- how far below the collider's middle the ground still counts as ground
local HOLD = 12 -- how firmly the bike follows the height of the road
local MAX_CLIMB = 40

local stopRiding: (() -> ())? = nil

local function ride(seat: VehicleSeat, model: Model, character: Model)
	local root = model.PrimaryPart
	local align = root and root:FindFirstChild("Tegak") :: AlignOrientation?
	local scale = model:GetAttribute("MotorScale")
	local kind = Config.kinds[model.Name]
	if not root or not align or not kind or type(scale) ~= "number" then
		return
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model, character }
	params.RespectCanCollide = true
	params.IgnoreWater = true

	-- a becak's passenger sits where the ground is felt for, and the driver has no use for the passenger's prompt
	local bench = model:FindFirstChild("Penumpang") :: Seat?
	local step = root:FindFirstChild("NaikDepan")
	local sitPrompt = step and step:FindFirstChildOfClass("ProximityPrompt")
	local function lookPast()
		local passenger = bench and bench.Occupant
		if passenger and passenger.Parent then
			params:AddToFilter(passenger.Parent)
		end
	end
	local watchBench = bench and bench:GetPropertyChangedSignal("Occupant"):Connect(lookPast)
	lookPast()

	local ahead = root.CFrame:VectorToWorldSpace(Vector3.zAxis)
	local heading = math.atan2(ahead.X, ahead.Z)
	local speed, steer, pitch = 0, 0, 0
	local lean, leanRate, dive, diveRate = 0, 0, 0, 0
	-- a player's own vehicle carries its engine and tyres as attributes; new parts are only fitted while nobody drives
	local faster, grip = model:GetAttribute("Laju"), model:GetAttribute("Cengkeram")
	local drive = if type(faster) == "number" and type(grip) == "number"
		then Garasi.tune(kind.drive, faster, grip)
		else kind.drive
	local balance = kind.balance
	local height = kind.body.centreHeight * scale
	local wheel = kind.body.wheel * scale

	local function groundAt(offset: Vector3): number?
		local hit = workspace:Raycast(root.Position + offset, Vector3.new(0, -PROBE * scale, 0), params)
		return if hit then hit.Position.Y else nil
	end

	align.CFrame = CFrame.Angles(0, heading, 0)
	align.Enabled = true

	local connection = RunService.PreSimulation:Connect(function(dt)
		if dt <= 0 or not root.Parent or root.Anchored then
			return -- not handed over yet, or already parked
		end
		if sitPrompt and sitPrompt.Enabled then
			sitPrompt.Enabled = false
		end
		local velocity = root.AssemblyLinearVelocity
		local forward = Vector3.new(math.sin(heading), 0, math.cos(heading))
		speed = MotorRide.afterCollision(speed, velocity:Dot(forward))
		local before = speed -- after any crash, so hitting a wall does not count as braking
		speed = MotorRide.speed(speed, seat.ThrottleFloat, dt, drive)
		local acceleration = (speed - before) / dt
		-- ease the steering, so a key press leans in instead of snapping
		steer += (seat.SteerFloat - steer) * math.min(1, dt * 8)
		local turned = MotorRide.turn(speed, steer, dt, drive)
		heading += turned
		forward = Vector3.new(math.sin(heading), 0, math.cos(heading))
		local right = Vector3.new(-forward.Z, 0, forward.X)

		local leanGoal = MotorRide.lean(speed, turned / dt, balance)
		lean, leanRate = MotorRide.spring(lean, leanRate, leanGoal, balance.leanStiffness, balance.leanDamping, dt)
		local diveGoal = MotorRide.dive(acceleration, balance)
		dive, diveRate = MotorRide.spring(dive, diveRate, diveGoal, balance.diveStiffness, balance.diveDamping, dt)

		-- the bike tips over its tyres, not its middle: the middle swings out sideways and comes down
		local tyres = -right * height * math.sin(lean)
		local sway = right * height * math.cos(lean) * leanRate
		local front, back = groundAt(tyres + forward * wheel), groundAt(tyres - forward * wheel)
		local rise = velocity.Y -- in the air: just fall
		local wantedPitch = 0
		local ground = if front and back then (front + back) / 2 else front or back
		if ground then
			if front and back then
				wantedPitch = MotorRide.pitch(front, back, wheel * 2)
			end
			local gap = ground + height * math.cos(lean) - root.Position.Y
			if gap > -1.5 then
				rise = math.clamp(gap * HOLD, -MAX_CLIMB, MAX_CLIMB) + workspace.Gravity * dt
			end
		end
		pitch += (wantedPitch - pitch) * math.min(1, dt * 10)

		root.AssemblyLinearVelocity = forward * speed + sway + Vector3.new(0, rise, 0)
		align.CFrame = CFrame.Angles(0, heading, 0) * CFrame.Angles(pitch + dive, 0, 0) * CFrame.Angles(0, 0, lean)
	end)

	stopRiding = function()
		connection:Disconnect()
		if watchBench then
			watchBench:Disconnect()
		end
		if sitPrompt then
			sitPrompt.Enabled = bench ~= nil and bench.Occupant == nil
		end
		align.Enabled = false
	end
end

local function stop()
	local finish = stopRiding
	stopRiding = nil
	if finish then
		finish()
	end
end

local function watch(character: Model)
	stop()
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.Seated:Connect(function(active, seat)
		stop()
		local model = seat and seat.Parent
		if active and seat and seat:IsA("VehicleSeat") and model and model:IsA("Model") then
			ride(seat, model, character)
		end
	end)
	humanoid.Died:Connect(stop)
end

function MotorController.start()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

return MotorController
