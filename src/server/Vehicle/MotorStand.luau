-- MotorStand: a motorbike's side stand as a part on a hinge. It is built standing; client/Vehicle/MotorEffects folds
-- it away while somebody rides. Only for a motorbike that wears the mesh without a baked stand (MotorMesh).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)

local MotorStand = {}

local STEEL = Color3.fromRGB(52, 52, 58)

function MotorStand.attach(model: Model, root: BasePart, kind: Config.Kind, scale: number)
	local stand = kind.stand
	if not stand then
		return
	end
	local hinge = (stand.hinge - Vector3.new(0, kind.body.centreHeight, 0)) * scale
	local reach = (stand.foot - stand.hinge) * scale
	local function piece(name: string, size: Vector3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = STEEL
		part.Material = Enum.Material.Metal
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Massless = true
		return part
	end
	local width = stand.width * scale
	local leg = piece("Standar", Vector3.new(width, width, reach.Magnitude))
	local weld = Instance.new("Weld")
	weld.Name = "Putar"
	weld.Part0 = root
	weld.Part1 = leg
	weld.C0 = CFrame.lookAlong(hinge, reach) -- the hinge; the leg points along its -Z
	weld.C1 = CFrame.new(0, 0, reach.Magnitude / 2)
	leg.CFrame = root.CFrame * weld.C0 * weld.C1:Inverse()
	weld.Parent = leg
	leg.Parent = model
end

return MotorStand
