--!strict
-- BengkelService: builds the motorbike workshop UBENGKEL (parts in Shared/Bengkel) on the ground the village plan keeps
-- free for it. Scenery only. Off: Bengkel.ENABLED.

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Bengkel = require(Shared.Bengkel)

local PartKit = require(script.Parent.PartKit)

local BengkelService = {}

local function addBike(model: Model, map: Instance, origin: CFrame)
	local bike = Bengkel.BIKE
	local set = ServerStorage:FindFirstChild("VillageSet")
	local template = (set and set:FindFirstChild(bike.template)) or map:FindFirstChild(bike.template, true)
	if not template or not template:IsA("Model") then
		return -- the lift stands empty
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

function BengkelService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has no room for it
	if not Bengkel.ENABLED or not map or map:FindFirstChild(Bengkel.MODEL, true) then
		return
	end
	local spot = Bengkel.SPOT
	local flat = CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, math.rad(spot.yaw), 0)
	local ground, reason = PartKit.groundUnder(flat, Bengkel.WIDTH, Bengkel.DEPTH, Bengkel.MAX_SLOPE)
	if not ground then
		warn(`[Bengkel] not built: {reason}`)
		return
	end
	local origin = flat + Vector3.new(0, ground, 0)
	local model = PartKit.build(Bengkel.MODEL, Bengkel.parts(), origin)
	addBike(model, map, origin)
	model.Parent = map
	print(`[Bengkel] {Bengkel.NAME} ready at {spot.x}, {spot.z}`)
end

return BengkelService
