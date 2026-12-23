-- MotorPedals: a becak crank that turns. The model is one mesh with its pedals baked in, so those are cut out of
-- it once, every becak gets the cut mesh, and a crank made of parts goes in their place. The client turns it
-- (client/Vehicle/MotorEffects). If the cut fails the old pedals simply stay.

local GeometryService = game:GetService("GeometryService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)

local MotorPedals = {}

local CHROME = Color3.fromRGB(176, 188, 202)
local RUBBER = Color3.fromRGB(38, 38, 44)

local function piece(name: string, size: Vector3, colour: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = colour
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	return part
end

local function weldTo(root: BasePart, part: BasePart, offset: CFrame)
	part.CFrame = root.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Name = "Putar"
	weld.Part0 = root
	weld.Part1 = part
	weld.C0 = offset
	weld.Parent = part
end

function MotorPedals.attach(model: Model, root: BasePart, kind: Config.Kind, scale: number)
	local pedals = kind.pedals
	if not pedals then
		return
	end
	local centre = Vector3.new(0, pedals.height - kind.body.centreHeight, -pedals.back) * scale
	local axle = piece("Engkol", Vector3.new(pedals.apart * 1.35, 0.16, 0.16) * scale, CHROME)
	weldTo(root, axle, CFrame.new(centre))
	for name, side in { PijakLeft = 1, PijakRight = -1 } do
		local arm = piece("Lengan", Vector3.new(0.1, pedals.radius, 0.12) * scale, CHROME)
		arm.CFrame = axle.CFrame * CFrame.new(Vector3.new(pedals.apart * 0.63, pedals.radius / 2, 0) * side * scale)
		local hold = Instance.new("WeldConstraint")
		hold.Part0 = axle
		hold.Part1 = arm
		hold.Parent = arm
		arm.Parent = axle
		-- the plate has its own weld, so it stays level while the arm goes round
		local plate = piece(name, Vector3.new(0.6, 0.16, 0.42) * scale, RUBBER)
		weldTo(root, plate, CFrame.new(centre + Vector3.new(pedals.apart, pedals.radius, 0) * side * scale))
		plate.Parent = model
	end
	axle.Parent = model
end

local function findMesh(model: Model): MeshPart?
	for _, child in model:GetChildren() do
		if child:IsA("MeshPart") then
			return child
		end
	end
	return nil
end

-- Cut the baked pedals out of the first mesh and give every model a copy. Yields; call it from its own thread.
function MotorPedals.cutBaked(models: { Model }, kind: Config.Kind)
	local pedals = kind.pedals
	local source = models[1] and findMesh(models[1])
	if not pedals or not source or not source.Parent then
		return
	end
	local scale = models[1]:GetAttribute("MotorScale")
	local root = models[1].PrimaryPart
	if type(scale) ~= "number" or not root then
		return
	end
	local base = root.CFrame * CFrame.new(0, -kind.body.centreHeight * scale, 0)
	local knives = {}
	for _, box in pedals.baked do
		local knife = Instance.new("Part")
		knife.Size = box.size * scale
		knife.CFrame = base * CFrame.new(box.at * scale)
		table.insert(knives, knife)
	end
	local place = base:ToObjectSpace(source.CFrame)
	local ok, result = pcall(function()
		return GeometryService:SubtractAsync(source, knives, {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity.Automatic,
			SplitApart = false,
		})
	end)
	for _, knife in knives do
		knife:Destroy()
	end
	local cut = ok and result[1]
	if not cut then
		warn(`[MotorPedals] kept the baked pedals: {result}`)
		return
	end
	local shift = source.CFrame:ToObjectSpace(cut.CFrame)
	cut.Name = source.Name
	cut.CanCollide, cut.CanTouch, cut.CanQuery, cut.Massless = false, false, false, true
	cut.Anchored = false
	for _, model in models do
		local mesh, body = findMesh(model), model.PrimaryPart
		if mesh and body then
			local copy = cut:Clone()
			copy.CFrame = body.CFrame * CFrame.new(0, -kind.body.centreHeight * scale, 0) * place * shift
			local hold = Instance.new("WeldConstraint")
			hold.Part0 = body
			hold.Part1 = copy
			hold.Parent = copy
			copy.Parent = model
			mesh:Destroy()
		end
	end
	cut:Destroy()
end

return MotorPedals
