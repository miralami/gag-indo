-- MotorController: drives the motorbike this player sits on. The seat already turns keyboard, thumbstick and
-- gamepad into throttle and steer, and Jump gets off, so there are no buttons of our own. MotorService does the
-- seating and parking; without it (feature off) no seat carries MotorScale and this module stays idle.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)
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
	if not root or not align or type(scale) ~= "number" then
		return
	end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { model, character }
	params.RespectCanCollide = true
	params.IgnoreWater = true

	local ahead = root.CFrame:VectorToWorldSpace(Vector3.zAxis)
	local heading = math.atan2(ahead.X, ahead.Z)
	local speed, steer, pitch = 0, 0, 0
	local wheel = Config.body.wheel * scale

	local function groundAt(offset: Vector3): number?
		local hit = workspace:Raycast(root.Position + offset, Vector3.new(0, -PROBE * scale, 0), params)
		return if hit then hit.Position.Y else nil
	end

	align.CFrame = CFrame.Angles(0, heading, 0)
	align.Enabled = true

	local connection = RunService.PreSimulation:Connect(function(dt)
		if not root.Parent or root.Anchored then
			return -- not handed over yet, or already parked
		end
		local velocity = root.AssemblyLinearVelocity
		local forward = Vector3.new(math.sin(heading), 0, math.cos(heading))
		speed = MotorRide.afterCollision(speed, velocity:Dot(forward))
		speed = MotorRide.speed(speed, seat.ThrottleFloat, dt, Config.drive)
		-- ease the steering, so a key press leans in instead of snapping
		steer += (seat.SteerFloat - steer) * math.min(1, dt * 8)
		heading += MotorRide.turn(speed, steer, dt, Config.drive)
		forward = Vector3.new(math.sin(heading), 0, math.cos(heading))

		local front, back = groundAt(forward * wheel), groundAt(-forward * wheel)
		local rise = velocity.Y -- in the air: just fall
		local wantedPitch = 0
		local ground = if front and back then (front + back) / 2 else front or back
		if ground then
			if front and back then
				wantedPitch = MotorRide.pitch(front, back, wheel * 2)
			end
			local gap = ground + Config.body.centreHeight * scale - root.Position.Y
			if gap > -1.5 then
				rise = math.clamp(gap * HOLD, -MAX_CLIMB, MAX_CLIMB) + workspace.Gravity * dt
			end
		end
		pitch += (wantedPitch - pitch) * math.min(1, dt * 10)

		root.AssemblyLinearVelocity = Vector3.new(forward.X * speed, rise, forward.Z * speed)
		align.CFrame = CFrame.Angles(0, heading, 0)
			* CFrame.Angles(pitch, 0, 0)
			* CFrame.Angles(0, 0, MotorRide.lean(speed, steer, Config.drive))
	end)

	stopRiding = function()
		connection:Disconnect()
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
