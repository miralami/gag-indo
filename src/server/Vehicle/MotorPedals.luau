-- MotorPedals: a becak crank that turns, made of parts; client/Vehicle/MotorEffects turns it. Only for a becak that
-- wears the mesh without baked pedals (MotorMesh).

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
	local ring = piece("Gir", Vector3.new(0.08, pedals.ring * 2, pedals.ring * 2) * scale, RUBBER)
	ring.Shape = Enum.PartType.Cylinder -- lies along X, which is the axle
	ring.CFrame = axle.CFrame * CFrame.new(0.3 * scale, 0, 0)
	local fix = Instance.new("WeldConstraint")
	fix.Part0 = axle
	fix.Part1 = ring
	fix.Parent = ring
	ring.Parent = axle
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

return MotorPedals
