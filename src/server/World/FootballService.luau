--!strict
-- FootballService: the ball on the village field can be kicked by running into it, bounces, and comes back to the centre
-- spot once it has left the field. The ball, chalk lines and goals are placed by tools/studio/village_build.luau; this
-- finds them by name, so the map needs no rebuild. Off: Football.ENABLED.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Football = require(Shared.Football)

local FootballService = {}

local function fieldAround(ball: BasePart): Football.Field?
	local lines = {}
	for _, part in (ball.Parent :: Instance):GetChildren() do
		if part.Name == "Garis" and part:IsA("BasePart") then
			local at, size = part.Position, part.Size
			table.insert(lines, { x = at.X, z = at.Z, sizeX = size.X, sizeZ = size.Z })
		end
	end
	return Football.field(lines)
end

local function openGoal(goal: Model)
	for _, part in goal:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
		end
	end
	local pivot = goal:GetPivot()
	for _, box in Football.GOAL_BOXES do
		local part = Instance.new("Part")
		part.Name = "Tabrakan"
		part.Anchored = true
		part.Transparency = 1
		part.CanQuery, part.CanTouch, part.CastShadow = false, false, false
		part.Size = Vector3.new(box.size[1], box.size[2], box.size[3])
		part.CFrame = pivot * CFrame.new(box.at[1], box.at[2], box.at[3])
		part.Parent = goal
	end
end

local function tryKick(ball: BasePart): boolean
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 and not humanoid.Sit then
			local away = ball.Position - root.Position
			local run = root.AssemblyLinearVelocity
			local x, y, z = Football.kick(away.X, away.Y, away.Z, run.X, run.Z)
			if x and y and z then
				ball.AssemblyLinearVelocity = Vector3.new(x, y, z)
				-- rolling the way it flies
				ball.AssemblyAngularVelocity = Vector3.new(z, 0, -x) / (ball.Size.Y / 2)
				return true
			end
		end
	end
	return false
end

local function run(ball: BasePart, field: Football.Field)
	local radius = ball.Size.Y / 2
	local floor = ball.Position.Y - radius
	local centre = CFrame.new((field.x0 + field.x1) / 2, floor + Football.DROP_HEIGHT, (field.z0 + field.z1) / 2)
	local physics = Football.PHYSICS
	ball.CustomPhysicalProperties = PhysicalProperties.new(
		physics.density,
		physics.friction,
		physics.elasticity,
		physics.weight, -- of the friction
		physics.weight -- of the elasticity: the ball decides the bounce, not the grass
	)
	ball.CanCollide = true
	ball.Anchored = false
	ball:SetNetworkOwner(nil) -- the server owns it, so every player sees the same ball and none can fling it

	local sinceKick, outFor = math.huge, 0
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		if not ball.Parent then -- fell out of the world
			connection:Disconnect()
			return
		end
		local at = ball.Position
		outFor = if Football.isOut(field, at.X, at.Z, radius) then outFor + dt else 0
		if outFor >= Football.OUT_SECONDS or at.Y < floor - Football.LOST_BELOW then
			outFor, sinceKick = 0, 0
			ball.CFrame = centre
			ball.AssemblyLinearVelocity = Vector3.zero
			ball.AssemblyAngularVelocity = Vector3.zero
			return
		end
		sinceKick += dt
		if sinceKick >= Football.COOLDOWN and tryKick(ball) then
			sinceKick = 0
			return
		end
		local velocity = ball.AssemblyLinearVelocity
		local along = Vector3.new(velocity.X, 0, velocity.Z)
		if along.Magnitude > 0 and at.Y - radius - floor < 0.3 then
			local kept = Football.roll(along.Magnitude, dt)
			ball.AssemblyLinearVelocity = along * kept + Vector3.new(0, velocity.Y, 0)
			ball.AssemblyAngularVelocity *= kept
		end
	end)
end

function FootballService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has no ball
	local ball = map and map:FindFirstChild("Bola", true)
	if not Football.ENABLED or not ball or not ball:IsA("BasePart") then
		return
	end
	local field = fieldAround(ball)
	if not field then
		warn("[Football] no chalk lines (Garis) next to " .. ball:GetFullName() .. ", so the ball stays put")
		return
	end
	for _, goal in (ball.Parent :: Instance):GetChildren() do
		if goal:IsA("Model") and goal.Name == Football.GOAL_MODEL then
			openGoal(goal)
		end
	end
	run(ball, field)
	print("[Football] ball ready")
end

return FootballService
