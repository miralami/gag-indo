--!strict
-- Genggam: things a player is seen holding for a while (food, a fishing rod), welded to the right hand on the server so that
-- everybody sees them. Looks only: no Tool, no collision, gone with the character.

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local Tiers = require(Shared.Config.Tiers)
local Visuals = require(Shared.Config.Visuals)

local Genggam = {}

local NAME = "Genggam"
local HELD = 2.4 -- studs, the longest side of a plant in the hand
local WHITE = Color3.fromRGB(240, 236, 226)

local tracks: { [Model]: AnimationTrack } = {}

local function part(
	model: Model,
	shape: Enum.PartType?,
	size: Vector3,
	at: CFrame,
	color: Color3,
	material: Enum.Material?
)
	local p = Instance.new("Part")
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CastShadow = false
	p.CFrame = at
	p.Parent = model
	return p
end

local UP = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's length runs along x

local LOOKS: { [string]: (Model, Color3) -> () } = {
	gelas = function(model, color)
		local glass = Color3.fromRGB(214, 232, 236)
		part(model, Enum.PartType.Cylinder, Vector3.new(0.75, 0.5, 0.5), UP, glass, Enum.Material.Glass).Transparency =
			0.6
		part(model, Enum.PartType.Cylinder, Vector3.new(0.58, 0.42, 0.42), UP, color)
	end,
	mangkuk = function(model, color)
		part(model, Enum.PartType.Cylinder, Vector3.new(0.45, 1.15, 1.15), UP, WHITE)
		part(model, Enum.PartType.Cylinder, Vector3.new(0.1, 1, 1), CFrame.new(0, 0.2, 0) * UP, color)
		part(model, Enum.PartType.Ball, Vector3.one * 0.32, CFrame.new(0.2, 0.28, 0.1), color:Lerp(Color3.new(), 0.25))
	end,
	piring = function(model, color)
		part(model, Enum.PartType.Cylinder, Vector3.new(0.12, 1.4, 1.4), UP, WHITE)
		part(model, Enum.PartType.Ball, Vector3.one * 0.7, CFrame.new(-0.12, 0.1, 0), Color3.fromRGB(248, 244, 232))
		part(model, Enum.PartType.Ball, Vector3.one * 0.5, CFrame.new(0.32, 0.12, 0.1), color)
	end,
	tusuk = function(model, color)
		part(
			model,
			nil,
			Vector3.new(0.08, 1.7, 0.08),
			CFrame.new(0, 0.5, 0),
			Color3.fromRGB(206, 172, 110),
			Enum.Material.Wood
		)
		for i = 0, 2 do
			part(model, Enum.PartType.Ball, Vector3.one * 0.36, CFrame.new(0, 0.6 + i * 0.3, 0), color)
		end
	end,
	panen = function(model, _color)
		part(model, nil, Vector3.one * 0.2, CFrame.new(), WHITE).Transparency = 1
	end,
	joran = function(model, _color)
		part(
			model,
			Enum.PartType.Cylinder,
			Vector3.new(7, 0.16, 0.16),
			CFrame.new(0, 3, 0) * UP,
			Color3.fromRGB(196, 158, 84),
			Enum.Material.Wood
		)
	end,
}

function Genggam.drop(character: Model?)
	if not character then
		return
	end
	local held = character:FindFirstChild(NAME)
	if held then
		held:Destroy()
	end
	local track = tracks[character]
	if track then
		tracks[character] = nil
		track:Stop()
	end
end

-- Puts `look` in the hand and returns the model, or nil for a character without a hand. `seconds` nil: until drop().
function Genggam.hold(character: Model?, look: string, color: string, seconds: number?): Model?
	local hand = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	local build = LOOKS[look]
	if not character or not hand or not hand:IsA("BasePart") or not build then
		return nil
	end
	Genggam.drop(character)
	local model = Instance.new("Model")
	model.Name = NAME
	build(model, Color3.fromHex(color))
	-- the raised arm of Roblox's own tool pose points the hand forward: -90 degrees sets the thing upright again
	local at = hand.CFrame
		* CFrame.new(0, -0.25, -0.35)
		* CFrame.Angles(math.rad(if look == "joran" then -35 else -90), 0, 0)
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			p.CFrame = at * p.CFrame
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = hand, p
			weld.Parent = p
		end
	end
	model.Parent = character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local animate = character:FindFirstChild("Animate")
	local pose = animate and animate:FindFirstChild("toolnone")
	local animation = pose and pose:FindFirstChildOfClass("Animation")
	if animator and animation then
		local track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = true
		track:Play(0.2)
		tracks[character] = track
	end
	if seconds then
		task.delay(seconds, function()
			if model.Parent then
				Genggam.drop(character)
			end
		end)
	end
	return model
end

-- A ripe plant held up for everybody, in the colour of what it is: the client hangs its name over it (UI/Tas).
function Genggam.crop(character: Model?, cropId: string, tierId: string): Model?
	local crop = Crops.list[cropId]
	if not crop then
		return nil
	end
	local model = Genggam.hold(character, "panen", "ffffff", nil)
	local grip = model and model:FindFirstChildOfClass("Part")
	local folder = ServerStorage:FindFirstChild("CropModels")
	local template = folder and folder:FindFirstChild(cropId)
	if not model or not grip then
		return nil
	end
	local plant: BasePart
	if template and template:IsA("MeshPart") then
		plant = template:Clone()
		plant.Size *= HELD / math.max(plant.Size.X, plant.Size.Y, plant.Size.Z)
	else
		plant = Instance.new("Part");
		(plant :: Part).Shape = Enum.PartType.Ball
		plant.Size = Vector3.one * 1.1
		plant.Color = crop.color
	end
	plant.Name = "Panen"
	plant.Anchored = false
	plant.CanCollide, plant.CanQuery, plant.CanTouch, plant.Massless = false, false, false, true
	plant.CFrame = grip.CFrame * CFrame.new(0, plant.Size.Y / 2, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = grip, plant
	weld.Parent = plant
	plant.Parent = model
	model:SetAttribute("Crop", cropId)
	model:SetAttribute("Tier", tierId)
	if Tiers.isRare(tierId) then
		local glow = Instance.new("PointLight")
		glow.Color = Color3.fromHex(Visuals.palette[Visuals.rarity[tierId].token])
		glow.Range, glow.Brightness = 10, 1.2
		glow.Parent = plant
		local outline = Instance.new("Highlight")
		outline.Adornee = plant
		outline.FillTransparency = 0.75
		outline.FillColor, outline.OutlineColor = glow.Color, glow.Color
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.Parent = plant
	end
	CollectionService:AddTag(model, "Dipegang")
	return model
end

-- A float on the water with a line to the tip of the rod.
function Genggam.float(rod: Model, at: Vector3): Part
	local float = Instance.new("Part")
	float.Name = "Pelampung"
	float.Shape = Enum.PartType.Ball
	float.Size = Vector3.one * 0.7
	float.Color = Color3.fromRGB(214, 48, 38)
	float.Material = Enum.Material.SmoothPlastic
	float.Anchored = true
	float.CanCollide, float.CanQuery, float.CanTouch = false, false, false
	float.Position = at
	local stick = rod:FindFirstChildOfClass("Part")
	if stick then
		local tip, eye = Instance.new("Attachment"), Instance.new("Attachment")
		tip.Position = Vector3.new(stick.Size.X / 2, 0, 0)
		tip.Parent = stick
		eye.Parent = float
		local line = Instance.new("Beam")
		line.Attachment0, line.Attachment1 = tip, eye
		line.Width0, line.Width1 = 0.05, 0.05
		line.FaceCamera = true
		line.Color = ColorSequence.new(Color3.fromRGB(245, 245, 240))
		line.LightInfluence = 0.6
		line.CurveSize0, line.CurveSize1 = 0, 0
		line.Parent = float
	end
	float.Parent = Workspace
	return float
end

return Genggam
