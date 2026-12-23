-- MotorWheels: the turning wheels of a motorbike or becak. The village model is one mesh with its wheels baked in, so
-- each baked wheel gets a slightly larger one made of parts around it. The axle's weld "Putar" is what
-- client/Vehicle/MotorEffects turns; everything else hangs on the axle.

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)

local MotorWheels = {}

local TYRE = Color3.fromRGB(38, 38, 44)
local CHROME = Color3.fromRGB(176, 188, 202)
local GAP = Color3.fromRGB(24, 24, 30)

local function piece(name: string, size: Vector3, colour: Color3, material: Enum.Material, round: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = colour
	part.Material = material
	if round then
		part.Shape = Enum.PartType.Cylinder -- lies along X, which is the axle
	end
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	return part
end

local function build(model: Model, root: BasePart, kind: Config.Kind, wheel: Config.Wheel, scale: number)
	local radius, width = wheel.radius * scale, wheel.width * scale
	local look = kind.look
	local offset = CFrame.new(Vector3.new(wheel.x, wheel.radius - kind.body.centreHeight, wheel.z) * scale)
	local axle = piece("Roda", Vector3.new(width, radius * 2, radius * 2), TYRE, Enum.Material.Plastic, true)
	axle.CFrame = root.CFrame * offset
	local weld = Instance.new("Weld")
	weld.Name = "Putar"
	weld.Part0 = root
	weld.Part1 = axle
	weld.C0 = offset
	weld.Parent = axle

	-- each layer is a little wider than the one below, so no two faces share a plane
	local function layer(name: string, wider: number, across: number, thick: number?, turn: number?, colour: Color3)
		local x, y = width * (1 + wider), radius * 2 * across
		local z = if thick then radius * 2 * thick else y
		local part = piece(name, Vector3.new(x, y, z), colour, Enum.Material.SmoothPlastic, thick == nil)
		part.CastShadow = false
		part.CFrame = axle.CFrame * CFrame.Angles(turn or 0, 0, 0)
		local hold = Instance.new("WeldConstraint")
		hold.Part0 = axle
		hold.Part1 = part
		hold.Parent = part
		part.Parent = axle
	end
	layer("Velg", 0.03, look.rim, nil, nil, CHROME)
	layer("Celah", 0.06, look.rim - 0.1, nil, nil, GAP)
	for spoke = 0, look.spokes - 1 do
		layer("Jari", 0.09 + spoke * 0.004, look.rim - 0.08, look.spoke, spoke * math.pi / look.spokes, CHROME)
	end
	layer("As", 0.13, 0.17, nil, nil, look.hub)
	axle.Parent = model
end

function MotorWheels.attach(model: Model, root: BasePart, kind: Config.Kind, scale: number)
	for _, wheel in kind.wheels do
		build(model, root, kind, wheel, scale)
	end
end

return MotorWheels
