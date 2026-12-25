-- MotorService: makes the parked motorbikes and becak of the village rideable (Config/Motor, off by default).
-- "Bike" below means either; what differs between them is its kind in the config.
--
-- A parked bike is anchored. Its prompt seats the player on the server; the rider's client then drives it
-- (client/Vehicle/MotorController), because the rider owns its physics as they own their character's. Getting off
-- parks it upright on the ground where it is. The village's own bikes are shared and cost nothing. A player's own one
-- (GarasiService, which adds and removes it here) takes only its owner and stays where it was left.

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
local MotorMesh = require(script.Parent.MotorMesh)
local MotorPedals = require(script.Parent.MotorPedals)
local MotorStand = require(script.Parent.MotorStand)
local MotorTub = require(script.Parent.MotorTub)
local MotorWheels = require(script.Parent.MotorWheels)

local MotorService = {}

export type Bike = {
	owner: Player?,
	locked: boolean, -- on the lift, or being moved
	kind: Config.Kind,
	model: Model,
	root: BasePart,
	seat: VehicleSeat,
	tub: MotorTub.Tub?,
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
		local out = side * (bike.kind.body.size.X / 2 * bike.scale + 2.6)
		local step = bike.root.CFrame:VectorToWorldSpace(Vector3.new(out, 0, 0))
		if not workspace:Raycast(bike.root.Position, step * 1.4, params) then
			-- a character looks along -Z, the bike along +Z
			local facing = bike.root.CFrame.Rotation * CFrame.Angles(0, math.pi, 0)
			character:PivotTo(CFrame.new(bike.root.Position + step + Vector3.new(0, 1.5, 0)) * facing)
			return
		end
	end
end

-- Hands on the bars, and feet on the pedals where there are any. Only R15 characters have the joints for it; an
-- R6 rider already sits with both arms ahead.
local function reachFor(humanoid: Humanoid, limb: Instance?, tip: Instance?, target: Instance?)
	if limb and tip and target then
		local reach = Instance.new("IKControl")
		reach.Name = "PegangSetang"
		reach.Type = Enum.IKControlType.Position
		reach.ChainRoot = limb
		reach.EndEffector = tip
		reach.Target = target
		reach.SmoothTime = 0.05
		reach.Parent = humanoid
	end
end

local function hold(bike: Bike, humanoid: Humanoid)
	local character = humanoid.Parent
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 or not character then
		return
	end
	for _, side in { "Left", "Right" } do
		local function limb(name: string): Instance?
			return character:FindFirstChild(side .. name)
		end
		reachFor(humanoid, limb("UpperArm"), limb("Hand"), bike.root:FindFirstChild("Setang" .. side))
		reachFor(humanoid, limb("UpperLeg"), limb("Foot"), bike.root:FindFirstChild("Pedal" .. side))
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
	local height = ground.Position.Y + bike.kind.body.centreHeight * bike.scale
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
	if bike.locked then
		return
	elseif bike.owner and bike.owner ~= player then
		Notify.send(player, "n_garasi_not_yours")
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
	if bike.tub then
		MotorTub.showLoad(bike.tub, player)
	end
	bike.home = if bike.owner then bike.root.CFrame else bike.home -- where it goes if it falls off the map
	Notify.send(player, bike.kind.notice)
end

-- Turn a parked model into a bike: one collider that carries everything else, a seat and a prompt.
local function prepare(model: Model, kind: Config.Kind, template: MeshPart?, owner: Player?): Bike
	local shape = kind.body
	local moving = kind.mesh == nil or (template ~= nil and MotorMesh.swapMesh(model, template))
	local pedals = if moving then kind.pedals else nil
	local scale = model:GetScale()
	local base = model:GetPivot()
	local wheels: { [Instance]: boolean } = {}
	for _, wheel in kind.wheels do
		local own = MotorWheels.find(model, wheel)
		if own then
			wheels[own] = true
		end
	end
	local pieces = {}
	for _, piece in model:GetDescendants() do
		if piece:IsA("BasePart") and not wheels[piece] then
			table.insert(pieces, piece)
		end
	end

	local root = Instance.new("Part")
	root.Name = "Rangka"
	root.Transparency = 1
	root.CastShadow = false
	root.Anchored = true
	root.Size = shape.size * scale
	root.CFrame = base * CFrame.new(0, shape.centreHeight * scale, 0)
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
		* CFrame.new((shape.seatSide or 0) * scale, shape.seatHeight * scale, -shape.seatBack * scale)
		* CFrame.Angles(0, math.pi, 0)
		* CFrame.Angles(-math.rad(shape.seatTilt), 0, 0)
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
	MotorWheels.attach(model, root, kind, scale)
	if moving then
		MotorPedals.attach(model, root, kind, scale)
		MotorStand.attach(model, root, kind, scale)
		model:SetAttribute("Bergerak", true) -- tells the client to wait for the crank or the stand
	end

	-- the rider's right is -X, because the bike looks along +Z
	local grip = shape.grip
	for side, sign in { Left = 1, Right = -1 } do
		local bar = Instance.new("Attachment")
		bar.Name = "Setang" .. side
		bar.Position = Vector3.new(grip.X * sign + (shape.seatSide or 0), grip.Y - shape.centreHeight, grip.Z) * scale
		bar.Parent = root
		if pedals then
			local pedal = Instance.new("Attachment") -- client/Vehicle/MotorEffects moves it round
			pedal.Name = "Pedal" .. side
			pedal.Position = Vector3.new(
				pedals.apart * sign,
				pedals.height + pedals.sole - shape.centreHeight,
				-pedals.back
			) * scale
			pedal.Parent = root
		end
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

	-- a becak has a second prompt in front, so this one goes to the saddle
	local saddle = Instance.new("Attachment")
	saddle.Name = "NaikSadel"
	saddle.Position = if kind.tub or shape.seatSide
		then Vector3.new(
			math.sign(shape.seatSide or 0) * shape.size.X / 2, -- at the driver's door
			shape.seatHeight - shape.centreHeight,
			-shape.seatBack
		) * scale
		else Vector3.zero
	saddle.Parent = root
	local prompt = Props.prompt(saddle, kind.prompt.object, "Naik")
	prompt.MaxActivationDistance = Config.reach
	CollectionService:AddTag(prompt, kind.prompt.tag) -- client/UI/Tiles puts it in the player's language

	local bike: Bike = {
		owner = owner,
		locked = false,
		kind = kind,
		model = model,
		root = root,
		seat = seat,
		tub = nil,
		prompt = prompt,
		scale = scale,
		home = root.CFrame,
		rider = nil,
		leftAt = 0,
	}
	model:SetAttribute("MotorScale", scale) -- what MotorController recognises a bike by
	CollectionService:AddTag(model, "Motor") -- client/Vehicle/MotorEffects turns its wheels and runs its engine
	bike.tub = MotorTub.attach(model, root, kind, scale, function(sat, left)
		if bike.rider and not root.Anchored then
			-- the second character joined or left the assembly: it stays the driver's to move
			pcall(function()
				root:SetNetworkOwner(bike.rider)
			end)
		end
		if left and not sat then
			task.defer(stepAside, bike, left)
		end
	end)
	prompt.Triggered:Connect(function(player)
		mount(bike, player)
	end)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		onOccupant(bike)
	end)
	table.insert(bikes, bike)
	return bike
end

-- A player's own vehicle: a model already standing where it should, base on the ground.
function MotorService.add(model: Model, kindName: string, owner: Player): Bike
	return prepare(model, Config.kinds[kindName], nil, owner)
end

function MotorService.eject(bike: Bike)
	eject(bike)
end

function MotorService.remove(bike: Bike)
	eject(bike)
	letGo(bike.rider)
	bike.rider = nil
	local index = table.find(bikes, bike)
	if index then
		table.remove(bikes, index)
	end
	bike.model:Destroy()
end

-- Stand it somewhere else; `base` is the middle of its base on the ground.
function MotorService.place(bike: Bike, base: CFrame)
	bike.home = base * CFrame.new(0, bike.kind.body.centreHeight * bike.scale, 0)
	settle(bike, bike.home)
end

-- Is this ground taken by another vehicle?
function MotorService.taken(position: Vector3, radius: number, but: Bike?): boolean
	for _, bike in bikes do
		if bike ~= but and (bike.root.Position - position).Magnitude < radius then
			return true
		end
	end
	return false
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
	if bike.tub then
		MotorTub.tend(bike.tub, bike.rider)
	end
	if bike.rider then
		-- the police take you off your bike; a bike that fell out of the world goes home when its rider is off
		if RaidService.isBusy(bike.rider) or position.Y < bike.home.Position.Y - Config.fallLimit then
			eject(bike)
		end
	elseif
		not bike.owner
		and (position - bike.home.Position).Magnitude > 6
		and os.clock() - bike.leftAt > Config.returnAfter
		and not (bike.tub and bike.tub.seat.Occupant)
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
	local templates: { [string]: MeshPart } = {}
	for name, kind in Config.kinds do
		local template = MotorMesh.takeTemplate(kind)
		if template then
			templates[name] = template
		elseif kind.mesh then
			print(`[MotorService] no "{kind.mesh}" in this place: {name} keeps its baked stand or pedals`)
		end
	end
	for _, model in workspace:GetDescendants() do
		local kind = Config.kinds[model.Name]
		if kind and model:IsA("Model") then
			prepare(model, kind, templates[model.Name])
		end
	end
	print(`[MotorService] {#bikes} motorbikes and becak ready`)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, bike in table.clone(bikes) do
				tend(bike)
			end
		end
	end)
end

return MotorService
