--!strict
-- PartKit: turns a model kept as plain part data (Shared/MesinModel, Shared/Nongkrong) into anchored Parts, and finds the
-- ground it stands on.

local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local MesinModel = require(Shared.MesinModel)

local PartKit = {}

function PartKit.vector(v: { number }): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

-- The highest ground under a floor of this size, or nil and the reason why nothing can stand there.
function PartKit.groundUnder(frame: CFrame, width: number, depth: number, maxSlope: number): (number?, string?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local low, high = math.huge, -math.huge
	for _, x in { -0.5, 0, 0.5 } do
		for _, z in { -0.5, 0, 0.5 } do
			local at = frame * Vector3.new(x * width, 200, z * depth)
			local hit = Workspace:Raycast(at, Vector3.new(0, -400, 0), params)
			if not hit then
				return nil, "there is no ground at its spot"
			elseif hit.Material == Enum.Material.Water then
				return nil, "its spot is under water"
			end
			low, high = math.min(low, hit.Position.Y), math.max(high, hit.Position.Y)
		end
	end
	if high - low > maxSlope then
		return nil, `the ground at its spot rises {math.round(high - low)} studs`
	end
	return high, nil
end

local function paint(part: BasePart, text: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- +Z, the front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	-- scaled text stops at 100 pixels, so a tall board gets fewer pixels per stud and its words still fill it
	gui.PixelsPerStud = math.min(50, 100 / (part.Size.Y * 0.86))
	gui.LightInfluence = 0.7
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.86)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.Parent = gui
end

function PartKit.build(name: string, defs: { MesinModel.PartDef }, origin: CFrame): Model
	local model = Instance.new("Model")
	model.Name = name
	for _, def in defs do
		local part: BasePart
		if def.shape == "Wedge" then
			part = Instance.new("WedgePart")
		else
			local plain = Instance.new("Part")
			plain.Shape = if def.shape == "Cylinder" then Enum.PartType.Cylinder else Enum.PartType.Block
			part = plain
		end
		part.Name = def.name
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = def.solid, def.solid, false
		part.Size = PartKit.vector(def.size)
		part.CFrame = origin
			* CFrame.new(PartKit.vector(def.at))
			* CFrame.Angles(math.rad(def.rot[1]), math.rad(def.rot[2]), math.rad(def.rot[3]))
		part.Color = Color3.fromHex(def.color);
		(part :: any).Material = (Enum.Material :: any)[def.material]
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if def.text and def.textColor then
			paint(part, def.text, Color3.fromHex(def.textColor))
		end
		if def.name == "LampuNeon" then
			local light = Instance.new("PointLight")
			light.Color = part.Color
			light.Range, light.Brightness = 22, 0.8
			light.Parent = part
		end
		part.Parent = model
	end
	model.WorldPivot = origin
	return model
end

return PartKit
