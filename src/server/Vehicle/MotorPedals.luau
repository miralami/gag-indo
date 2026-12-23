-- MotorPedals: a becak crank that turns. The parked model is one mesh with its pedals baked in, and Roblox cannot cut
-- them out (the mesh is not a closed solid), so a ridden becak wears a second mesh without them
-- (assets/becak_kayuh) and a crank made of parts, which client/Vehicle/MotorEffects turns. A place without that mesh
-- keeps the parked becak and its still pedals.

local ServerStorage = game:GetService("ServerStorage")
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

local function findMesh(model: Instance): MeshPart?
	return if model:IsA("MeshPart") then model else model:FindFirstChildWhichIsA("MeshPart", true)
end

-- Take the imported pedal-free model out of the world, or nil when this place does not have it.
function MotorPedals.takeTemplate(kind: Config.Kind): MeshPart?
	local name = kind.pedals and kind.pedals.model
	local found = name and (ServerStorage:FindFirstChild(name, true) or workspace:FindFirstChild(name, true))
	local mesh = found and findMesh(found)
	if found and mesh then
		mesh.Parent = nil
		if found ~= mesh then
			found:Destroy()
		end
	end
	return mesh
end

-- Put the pedal-free mesh where the parked one was. Both have the same outer size and the same texture layout, so
-- the new one takes its size, place and texture from the old one.
function MotorPedals.swapMesh(model: Model, template: MeshPart): boolean
	local old = findMesh(model)
	if not old then
		return false
	end
	local new = template:Clone()
	new:ClearAllChildren()
	new.Name = old.Name
	new.Size = old.Size
	new.CFrame = old.CFrame
	new.Anchored = old.Anchored
	new.Color = old.Color
	new.Material = old.Material
	new.TextureID = old.TextureID
	new.CastShadow = old.CastShadow
	for _, child in old:GetChildren() do
		if child:IsA("SurfaceAppearance") then
			child:Clone().Parent = new
		end
	end
	new.PivotOffset = old.PivotOffset
	new.Parent = old.Parent
	if model.PrimaryPart == old then
		model.PrimaryPart = new -- the model's pivot follows its primary part
	end
	old:Destroy()
	return true
end

return MotorPedals
