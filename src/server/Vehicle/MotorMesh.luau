-- MotorMesh: the parked becak is one mesh, pedals included, and Roblox cannot cut those out (the mesh is not a closed
-- solid). A ridden one wears a second mesh without them (assets/becak_kayuh), and MotorPedals adds moving ones. A place
-- without that mesh keeps the parked one. The motorbike needs none of this: its wheels are meshes of their own and its
-- stand is always added (`mesh = nil` in Config/Motor).

local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config.Motor)

local MotorMesh = {}

local function findMesh(model: Instance): MeshPart?
	return if model:IsA("MeshPart") then model else model:FindFirstChildWhichIsA("MeshPart", true)
end

-- Take the imported mesh out of the world, or nil when this place does not have it.
function MotorMesh.takeTemplate(kind: Config.Kind): MeshPart?
	local name = kind.mesh
	if not name then
		return nil
	end
	local found = ServerStorage:FindFirstChild(name, true) or workspace:FindFirstChild(name, true)
	local mesh = found and findMesh(found)
	if found and mesh then
		mesh.Parent = nil
		if found ~= mesh then
			found:Destroy()
		end
	end
	return mesh
end

-- Put the ridden mesh where the parked one was. Both have the same outer size and the same texture layout, so
-- the new one takes its size, place and texture from the old one.
function MotorMesh.swapMesh(model: Model, template: MeshPart): boolean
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

return MotorMesh
