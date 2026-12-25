--!strict
-- BengkelService: builds the two motorbike workshops, UBENGKEL by the ring road (Shared/Bengkel) and the old tin shed in the
-- kampung (Shared/BengkelJadul). Scenery only. Off: ENABLED in either module.

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Bengkel = require(Shared.Bengkel)
local BengkelJadul = require(Shared.BengkelJadul)

local PartKit = require(script.Parent.PartKit)

local BengkelService = {}

local function addBike(bike: typeof(Bengkel.BIKE), model: Model, map: Instance, origin: CFrame)
	local set = ServerStorage:FindFirstChild("VillageSet")
	local template = (set and set:FindFirstChild(bike.template)) or map:FindFirstChild(bike.template, true)
	if not template or not template:IsA("Model") then
		return -- the workshop stands without a customer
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
	copy:PivotTo(origin * CFrame.new(PartKit.vector(bike.at)) * CFrame.Angles(0, math.rad(bike.yaw), 0))
	copy.Parent = model
end

local function place(shop: typeof(Bengkel) | typeof(BengkelJadul), map: Instance)
	if not shop.ENABLED or map:FindFirstChild(shop.MODEL, true) then
		return
	end
	local spot = shop.SPOT
	local flat = CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, math.rad(spot.yaw), 0)
	local ground, reason = PartKit.groundUnder(flat, shop.WIDTH, shop.DEPTH, shop.MAX_SLOPE)
	if not ground then
		warn(`[Bengkel] {shop.NAME} not built: {reason}`)
		return
	end
	local origin = flat + Vector3.new(0, ground, 0)
	local model = PartKit.build(shop.MODEL, shop.parts(), origin)
	addBike(shop.BIKE, model, map, origin)
	model.Parent = map
	print(`[Bengkel] {shop.NAME} ready at {spot.x}, {spot.z}`)
end

function BengkelService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has no room for them
	if not map then
		return
	end
	place(Bengkel, map)
	place(BengkelJadul, map)
end

return BengkelService
