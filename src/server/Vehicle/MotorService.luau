-- MotorService: makes the parked motorbikes of the village rideable (Config/Motor, off by default).
--
-- A parked bike is anchored. Its prompt seats the player on the server; the rider's client then drives it
-- (client/Vehicle/MotorController), because the rider owns its physics as they own their character's. Getting off
-- parks it upright on the ground where it is. Bikes are shared, cost nothing and are not saved.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)
local MotorRide = require(Shared.MotorRide)

local RaidService = require(script.Parent.Parent.Law.RaidService)
local Notify = require(script.Parent.Parent.Net.Notify)
local Props = require(script.Parent.Parent.World.Props)
local MotorWheels = require(script.Parent.MotorWheels)

local MotorService = {}

type Bike = {
	model: Model,
	root: BasePart,
	seat: VehicleSeat,
	prompt: ProximityPrompt,
	scale: number,
	home: CFrame,
	rider: Player?,
	leftAt: number,
}

local bikes: { Bike } = {}

local function groundBelow(bike: Bike, from: Vector3): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { bike.model }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	params.IgnoreWater = false
	return workspace:Raycast(from, Vector3.new(0, -Config.fallLimit, 0), params)
end

-- Stand the bike still at a CFrame, ready for the next rider.
local function settle(bike: Bike, cframe: CFrame)
	local root = bike.root
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.Anchored = true
	root.CFrame = cframe
	bike.prompt.Enabled = true
end

-- Put a rider who got off beside the bike instead of on top of it, on whichever side is free.
local function stepAside(bike: Bike, player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local body = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not humanoid or not body or humanoid.Health <= 0 or RaidService.isBusy(player) then
		return
	end
	-- somewhere else already (a respawn or a teleport): leave them there
	if (body.Position - bike.root.Position).Magnitude > 12 then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { bike.model, character }
	params.RespectCanCollide = true
	for _, side in { 1, -1 } do
		local step = bike.root.CFrame:VectorToWorldSpace(Vector3.new(side * 3.4, 0, 0))
		if not workspace:Raycast(bike.root.Position, step * 1.4, params) then
			-- a character looks along -Z, the bike along +Z
			local facing = bike.root.CFrame.Rotation * CFrame.Angles(0, math.pi, 0)
			character:PivotTo(CFrame.new(bike.root.Position + step + Vector3.new(0, 1.5, 0)) * facing)
			return
		end
	end
end

-- Hands on the bars. Only R15 characters have the joints for it; an R6 rider already sits with both arms ahead.
local function hold(bike: Bike, humanoid: Humanoid)
	local character = humanoid.Parent
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 or not character then
		return
	end
	for _, side in { "Left", "Right" } do
		local arm, hand = character:FindFirstChild(side .. "UpperArm"), character:FindFirstChild(side .. "Hand")
		if arm and hand then
			local reach = Instance.new("IKControl")
			reach.Name = "PegangSetang"
			reach.Type = Enum.IKControlType.Position
			reach.ChainRoot = arm
			reach.EndEffector = hand
			reach.Target = bike.root:FindFirstChild("Setang" .. side)
			reach.SmoothTime = 0.1
			reach.Parent = humanoid
		end
	end
end

local function letGo(player: Player?)
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	for _, child in if humanoid then humanoid:GetChildren() else {} do
		if child.Name == "PegangSetang" then
			child:Destroy()
		end
	end
end

local function park(bike: Bike)
	local player = bike.rider
	letGo(player)
	bike.rider = nil
	bike.leftAt = os.clock()
	local root = bike.root
	if not root.Anchored then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	local ground = groundBelow(bike, root.Position + Vector3.new(0, 1, 0))
	if not ground or ground.Material == Enum.Material.Water then
		settle(bike, bike.home)
		return
	end
	local ahead = root.CFrame:VectorToWorldSpace(Vector3.zAxis)
	local height = ground.Position.Y + Config.body.centreHeight * bike.scale
	settle(
		bike,
		CFrame.new(root.Position.X, height, root.Position.Z) * CFrame.Angles(0, math.atan2(ahead.X, ahead.Z), 0)
	)
	if player then
		task.defer(stepAside, bike, player)
	end
end

local function eject(bike: Bike)
	local weld = bike.seat:FindFirstChild("SeatWeld")
	if weld then
		weld:Destroy()
	end
	local character = bike.rider and bike.rider.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Sit = false
	end
end

local function mount(bike: Bike, player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local body = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if bike.rider or not humanoid or not body or humanoid.Health <= 0 or humanoid.SeatPart then
		return
	end
	if RaidService.isBusy(player) or (body.Position - bike.root.Position).Magnitude > Config.reach + 6 then
		return
	end
	bike.rider = player
	bike.prompt.Enabled = false
	bike.root.Anchored = false
	bike.seat:Sit(humanoid)
	-- the seat can refuse (the player died or left in the same frame): never leave a loose, taken bike behind
	task.delay(1, function()
		if bike.rider == player and bike.seat.Occupant == nil then
			park(bike)
		end
	end)
end

local function onOccupant(bike: Bike)
	local humanoid = bike.seat.Occupant
	if not humanoid then
		if bike.rider then
			park(bike)
		end
		return
	end
	local player = Players:GetPlayerFromCharacter(humanoid.Parent)
	if not player or player ~= bike.rider then
		eject(bike)
		return
	end
	pcall(function()
		bike.root:SetNetworkOwner(player)
	end)
	hold(bike, humanoid)
	Notify.send(player, "n_motor_ride")
end

-- Turn a parked model into a bike: one collider that carries everything else, a seat and a prompt.
local function prepare(model: Model)
	local scale = model:GetScale()
	local base = model:GetPivot()
	local pieces = {}
	for _, piece in model:GetDescendants() do
		if piece:IsA("BasePart") then
			table.insert(pieces, piece)
		end
	end

	local root = Instance.new("Part")
	root.Name = "Rangka"
	root.Transparency = 1
	root.CastShadow = false
	root.Anchored = true
	root.Size = Config.body.size * scale
	root.CFrame = base * CFrame.new(0, Config.body.centreHeight * scale, 0)
	root.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 1) -- slides along walls, does not bounce
	root.Parent = model

	local seat = Instance.new("VehicleSeat")
	seat.Name = "Jok"
	seat.Transparency = 1
	seat.CastShadow = false
	seat.HeadsUpDisplay = false
	seat.CanCollide = false
	seat.CanTouch = false -- only the prompt seats a player, never walking into the bike
	seat.CanQuery = false
	seat.Size = Vector3.new(1.1, 0.4, 1.4) * scale
	-- a seat looks along -Z, the bike along +Z
	seat.CFrame = base
		* CFrame.new(0, Config.body.seatHeight * scale, -Config.body.seatBack * scale)
		* CFrame.Angles(0, math.pi, 0)
		* CFrame.Angles(-math.rad(Config.body.seatTilt), 0, 0)
	seat.Parent = model
	table.insert(pieces, seat)

	for _, piece in pieces do
		piece.CanCollide = false
		piece.CanTouch = false
		piece.CanQuery = false
		piece.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = piece
		weld.Parent = piece
		piece.Anchored = false
	end
	model.PrimaryPart = root
	MotorWheels.attach(model, root, scale)

	-- the rider's right is -X, because the bike looks along +Z
	local grip = Config.body.grip
	for side, x in { Left = grip.X, Right = -grip.X } do
		local bar = Instance.new("Attachment")
		bar.Name = "Setang" .. side
		bar.Position = Vector3.new(x, grip.Y - Config.body.centreHeight, grip.Z) * scale
		bar.Parent = root
	end

	-- the rider's client switches this on and turns it; it keeps the bike upright
	local pivot = Instance.new("Attachment")
	pivot.Name = "Poros"
	pivot.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Name = "Tegak"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = pivot
	align.MaxTorque = math.huge
	align.Responsiveness = 90 -- the springs in MotorController do the softening
	align.Enabled = false
	align.Parent = root

	local prompt = Props.prompt(root, "Motor", "Naik")
	prompt.MaxActivationDistance = Config.reach
	CollectionService:AddTag(prompt, "MotorPrompt") -- client/UI/Tiles puts it in the player's language

	local bike: Bike = {
		model = model,
		root = root,
		seat = seat,
		prompt = prompt,
		scale = scale,
		home = root.CFrame,
		rider = nil,
		leftAt = 0,
	}
	model:SetAttribute("MotorScale", scale) -- what MotorController recognises a bike by
	CollectionService:AddTag(model, "Motor") -- client/Vehicle/MotorEffects turns its wheels and runs its engine
	prompt.Triggered:Connect(function(player)
		mount(bike, player)
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		onOccupant(bike)
	end)
	table.insert(bikes, bike)
end

local function someoneNear(position: Vector3): boolean
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local body = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if body and (body.Position - position).Magnitude < Config.returnClearance then
			return true
		end
	end
	return false
end

local function tend(bike: Bike)
	local position = bike.root.Position
	if bike.rider then
		-- the police take you off your bike; a bike that fell out of the world goes home when its rider is off
		if RaidService.isBusy(bike.rider) or position.Y < bike.home.Position.Y - Config.fallLimit then
			eject(bike)
		end
	elseif
		(position - bike.home.Position).Magnitude > 6
		and os.clock() - bike.leftAt > Config.returnAfter
		and not someoneNear(position)
	then
		settle(bike, bike.home)
	end
end

function MotorService.start()
	local preview = ServerStorage:GetAttribute(Config.previewAttribute)
	if not MotorRide.allowed(Config.enabled, RunService:IsStudio(), preview) then
		return
	end
	for _, model in workspace:GetDescendants() do
		if model:IsA("Model") and model.Name == Config.modelName then
			prepare(model)
		end
	end
	print(`[MotorService] {#bikes} motorbikes ready`)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, bike in bikes do
				tend(bike)
			end
		end
	end)
end

return MotorService
