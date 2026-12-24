-- MesinVisual: puts the machines a player owns in the yard (Shared/MesinModel) and lets the running ones smoke.
-- Only on the designer's map: the greybox has no yards.

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Mesin = require(Shared.Config.Mesin)
local MesinModel = require(Shared.MesinModel)

local PlotService = require(script.Parent.Parent.Farm.PlotService)
local MesinService = require(script.Parent.Parent.Farm.MesinService)
local Map = require(script.Parent.Map)
local PartKit = require(script.Parent.PartKit)

local MesinVisual = {}

local GROUND = 0.5 -- the top of the village's ground (PlotService)

type Standing = { tier: string, model: Model, smoke: ParticleEmitter? }
local standing: { [Player]: { [string]: Standing } } = {}

local function smokeOf(model: Model): ParticleEmitter?
	local pipe = model:FindFirstChild("Knalpot", true)
	if not pipe or not pipe:IsA("BasePart") then
		return nil
	end
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, pipe.Size.Y / 2, 0)
	top.Parent = pipe
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Rate = 3
	smoke.Lifetime = NumberRange.new(1.2, 2)
	smoke.Speed = NumberRange.new(1.5, 2.5)
	smoke.Size = NumberSequence.new(0.5, 1.8)
	smoke.Transparency = NumberSequence.new(0.55, 1)
	smoke.Color = ColorSequence.new(Color3.fromRGB(120, 116, 110))
	smoke.Parent = top
	return smoke
end

local function build(plot, lineId: string, tierId: string): Standing
	local spot, garden = MesinModel.spots[lineId], MesinModel.GARDEN
	local origin = plot.frame
		* CFrame.new(spot.x - garden.x, GROUND, spot.z - garden.z)
		* CFrame.Angles(0, math.rad(spot.yaw), 0)
	local folder = ServerStorage:FindFirstChild(MesinModel.FOLDER)
	local template = folder and folder:FindFirstChild(tierId)
	local model: Model
	if template and template:IsA("Model") then
		model = template:Clone()
		model:PivotTo(origin)
	else
		model = PartKit.build(tierId, MesinModel.parts(tierId), origin)
	end
	model.Name = "Mesin_" .. lineId
	model.Parent = plot.model
	return { tier = tierId, model = model, smoke = smokeOf(model) }
end

function MesinVisual.show(player: Player, data)
	local plot = PlotService.getPlotOf(player)
	if not plot then
		return
	end
	local mine = standing[player] or {}
	standing[player] = mine
	for _, lineId in Mesin.order do
		local tier = Mesin.owned(data, lineId)
		local there = mine[lineId]
		if there and (not tier or there.tier ~= tier.id) then
			there.model:Destroy()
			mine[lineId] = nil
		end
		if tier then
			local now = mine[lineId] or build(plot, lineId, tier.id)
			mine[lineId] = now
			if now.smoke then
				now.smoke.Enabled = not Mesin.isOff(data, lineId)
			end
		end
	end
end

function MesinVisual.clear(player: Player)
	for _, there in standing[player] or {} do
		there.model:Destroy()
	end
	standing[player] = nil
end

function MesinVisual.start()
	if not Mesin.enabled or not Map.isDesignerWorld() then
		return
	end
	MesinService.onChanged(MesinVisual.show)
	Players.PlayerRemoving:Connect(MesinVisual.clear)
end

return MesinVisual
