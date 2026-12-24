--!strict
-- BengkelService: builds the motorbike workshop UBENGKEL (parts in Shared/Bengkel) on the ground the village plan keeps
-- free for it. Scenery only. Off: Bengkel.ENABLED.

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Bengkel = require(Shared.Bengkel)

local BengkelService = {}

local function vector(v: { number }): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

-- The highest ground under the floor, or nil and the reason why nothing can stand there.
local function groundUnder(frame: CFrame): (number?, string?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local low, high = math.huge, -math.huge
	for _, x in { -0.5, 0, 0.5 } do
		for _, z in { -0.5, 0, 0.5 } do
			local at = frame * Vector3.new(x * Bengkel.WIDTH, 200, z * Bengkel.DEPTH)
			local hit = Workspace:Raycast(at, Vector3.new(0, -400, 0), params)
			if not hit then
				return nil, "there is no ground at its spot"
			elseif hit.Material == Enum.Material.Water then
				return nil, "its spot is under water"
			end
			low, high = math.min(low, hit.Position.Y), math.max(high, hit.Position.Y)
		end
	end
	if high - low > Bengkel.MAX_SLOPE then
		return nil, `the ground at its spot rises {math.round(high - low)} studs`
	end
	return high, nil
end

local function paint(part: BasePart, text: string, color: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- +Z, the front of the building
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

local function build(origin: CFrame): Model
	local model = Instance.new("Model")
	model.Name = Bengkel.MODEL
	for _, def in Bengkel.parts() do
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
		part.Size = vector(def.size)
		part.CFrame = origin
			* CFrame.new(vector(def.at))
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
	copy:PivotTo(origin * CFrame.new(vector(bike.at)) * CFrame.Angles(0, math.rad(bike.yaw), 0))
	copy.Parent = model
end

function BengkelService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has no room for it
	if not Bengkel.ENABLED or not map or map:FindFirstChild(Bengkel.MODEL, true) then
		return
	end
	local spot = Bengkel.SPOT
	local flat = CFrame.new(spot.x, 0, spot.z) * CFrame.Angles(0, math.rad(spot.yaw), 0)
	local ground, reason = groundUnder(flat)
	if not ground then
		warn(`[Bengkel] not built: {reason}`)
		return
	end
	local origin = flat + Vector3.new(0, ground, 0)
	local model = build(origin)
	addBike(model, map, origin)
	model.Parent = map
	print(`[Bengkel] {Bengkel.NAME} ready at {spot.x}, {spot.z}`)
end

return BengkelService
