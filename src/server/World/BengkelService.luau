--!strict
-- BengkelService: the building UBENGKEL in the map (assets/bengkel, placed by tools/studio/bengkel_build.luau): the bike that
-- stands on the lift, the two people who work there, and what one sees while something is fitted. What is for sale there is
-- Vehicle/GarasiService. Also builds the old tin shed (Shared/BengkelJadul), scenery only, once its ground is free.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Bengkel = require(Shared.Bengkel)
local BengkelJadul = require(Shared.BengkelJadul)

local LapakService = require(script.Parent.Parent.Economy.LapakService)
local PartKit = require(script.Parent.PartKit)
local Props = require(script.Parent.Props)

local BengkelService = {}

local origin: CFrame? = nil
local shown: Model? = nil -- the bike on the lift
local home: Instance? = nil
local sparks: { ParticleEmitter } = {}

-- A place in the workshop's own frame: x right, y up from its floor's ground, z to the front.
function BengkelService.at(place: { x: number, y: number?, z: number, yaw: number? }): CFrame?
	local frame = origin
	return if frame
		then frame * CFrame.new(place.x, place.y or 0, place.z) * CFrame.Angles(0, math.rad(place.yaw or 0), 0)
		else nil
end

local function bikeAt(bike: { template: string, name: string, scale: number }, frame: CFrame, parent: Instance): Model?
	local set = ServerStorage:FindFirstChild("VillageSet")
	local template = set and set:FindFirstChild(bike.template)
	if not template or not template:IsA("Model") then
		return nil -- the workshop stands without a customer
	end
	local copy = template:Clone()
	copy.Name = bike.name
	for _, piece in copy:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.Anchored = true
		elseif piece:IsA("ProximityPrompt") or piece:IsA("Seat") then
			piece:Destroy()
		end
	end
	copy:ScaleTo(bike.scale)
	copy:PivotTo(frame)
	copy.Parent = parent
	return copy
end

local function buildShed(map: Instance)
	local shed = BengkelJadul
	local shop = map:FindFirstChild(Bengkel.MODEL, true)
	local at = if shop and shop:IsA("Model") then shop:GetPivot().Position else nil
	if not shed.ENABLED or map:FindFirstChild(shed.MODEL, true) or (at and not shed.free(at.X, at.Z)) then
		return
	end
	local spot = shed.SPOT
	local flat = CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, math.rad(spot.yaw), 0)
	local ground, reason = PartKit.groundUnder(flat, shed.WIDTH, shed.DEPTH, shed.MAX_SLOPE)
	if not ground then
		warn(`[Bengkel] {shed.NAME} not built: {reason}`)
		return
	end
	local frame = flat + Vector3.new(0, ground, 0)
	local model = PartKit.build(shed.MODEL, shed.parts(), frame)
	local bike = shed.BIKE
	bikeAt(bike, frame * CFrame.new(PartKit.vector(bike.at)) * CFrame.Angles(0, math.rad(bike.yaw), 0), model)
	model.Parent = map
end

local function sparkler(parent: Instance, position: Vector3)
	local spot = Props.part({
		Name = "Percikan",
		Size = Vector3.one,
		CFrame = CFrame.new(position),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	local spark = Instance.new("ParticleEmitter")
	spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	spark.Color = ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 140, 40))
	spark.LightEmission = 1
	spark.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	spark.Lifetime = NumberRange.new(0.25, 0.6)
	spark.Speed = NumberRange.new(8, 16)
	spark.SpreadAngle = Vector2.new(70, 70)
	spark.Acceleration = Vector3.new(0, -40, 0)
	spark.Rate = 60
	spark.Enabled = false
	spark.Parent = spot
	spot.Parent = parent
	table.insert(sparks, spark)
end

-- While work goes on the shown bike makes room (only for a motorbike) and sparks fly on the lift (1) or outside (2).
function BengkelService.work(place: number?)
	for index, spark in sparks do
		spark.Enabled = index == place
	end
	if shown then
		shown.Parent = if place == 1 then nil else home
	end
end

function BengkelService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has no room for it
	if map then
		buildShed(map)
	end
	local model = map and map:FindFirstChild(Bengkel.MODEL, true)
	if not Bengkel.ENABLED or not model or not model:IsA("Model") then
		return
	end
	local frame = model:GetPivot()
	origin = frame
	shown = bikeAt(Bengkel.BIKE, frame * CFrame.new(Bengkel.LIFT.x, Bengkel.LIFT.y, Bengkel.LIFT.z), model)
	home = model
	sparkler(model, (frame * CFrame.new(Bengkel.LIFT.x + 1.1, Bengkel.LIFT.y + 1.2, Bengkel.LIFT.z + 0.8)).Position)
	sparkler(model, (frame * CFrame.new(Bengkel.BAY.x, 2.5, Bengkel.BAY.z - 7)).Position)
	local life = ReplicatedStorage:FindFirstChild("VillageLife")
	local routes = life and life:FindFirstChild("Routes")
	for name, person in Bengkel.PEOPLE do
		LapakService.seller(routes, name, { at = { 0, frame.Position.Y + person.y, 0 }, seller = person }, frame)
	end
	print(`[Bengkel] {Bengkel.NAME} ready`)
end

return BengkelService
