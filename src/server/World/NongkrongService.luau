--!strict
-- NongkrongService: builds POJOK SANTAI, the place to hang out behind the market (data in Shared/Nongkrong). It starts
-- before DudukService, which puts the seats on it. Off: Nongkrong.ENABLED.

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Nongkrong = require(Shared.Nongkrong)

local PartKit = require(script.Parent.PartKit)

local NongkrongService = {}

local function flame(parent: Instance, at: CFrame, size: number, heat: number, always: boolean)
	local holder = Instance.new("Part")
	holder.Name = "Api"
	holder.Anchored = true
	holder.CanCollide, holder.CanQuery, holder.CanTouch = false, false, false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.CFrame = at
	if always then
		holder:SetAttribute("Selalu", true) -- client World/Lamps leaves it burning by day
	end
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = size, heat
	fire.Color, fire.SecondaryColor = Color3.fromRGB(255, 170, 60), Color3.fromRGB(230, 80, 30)
	fire.Parent = holder
	holder.Parent = parent
end

-- The wild tufts and the grass blades that would stick out of the paving.
local function clearGround(map: Instance, origin: CFrame)
	local radius = Nongkrong.RADIUS
	for _, item in map:GetDescendants() do
		if item:IsA("Model") and string.match(item.Name, "^rumput_") then
			local away = item:GetPivot().Position - origin.Position
			if Vector2.new(away.X, away.Z).Magnitude < radius then
				item:Destroy()
			end
		end
	end
	for z = -radius + 2, radius - 2, 4 do
		local half = math.sqrt(radius * radius - z * z)
		local middle = origin.Position + Vector3.new(0, 0, z)
		local strip = Region3.new(middle - Vector3.new(half, 6, 2), middle + Vector3.new(half, 6, 2)):ExpandToGrid(4)
		Workspace.Terrain:ReplaceMaterial(strip, 4, Enum.Material.Grass, Enum.Material.LeafyGrass)
	end
end

function NongkrongService.start()
	local map = Workspace:FindFirstChild("JuraganMap") -- the greybox fallback has no room for it
	if not Nongkrong.ENABLED or not map or map:FindFirstChild(Nongkrong.MODEL, true) then
		return
	end
	local spot, across = Nongkrong.SPOT, Nongkrong.RADIUS * 2
	local flat = CFrame.new(spot.x, 0, spot.z)
	local ground, reason = PartKit.groundUnder(flat, across, across, Nongkrong.MAX_SLOPE)
	if not ground then
		warn(`[Nongkrong] not built: {reason}`)
		return
	end
	local origin = flat + Vector3.new(0, ground, 0)
	clearGround(map, origin)
	local model = PartKit.build(Nongkrong.MODEL, Nongkrong.parts(), origin)
	flame(model, origin * CFrame.new(PartKit.vector(Nongkrong.FIRE.at)), Nongkrong.FIRE.size, Nongkrong.FIRE.heat, true)

	local set = ServerStorage:FindFirstChild("VillageSet")
	local missing = {}
	for _, item in Nongkrong.MODELS do
		local template = set and set:FindFirstChild(item.name)
		if template and template:IsA("Model") then
			local copy = template:Clone()
			if item.scale then
				copy:ScaleTo(item.scale)
			end
			copy:PivotTo(origin * CFrame.new(item.x, Nongkrong.FLOOR, item.z) * CFrame.Angles(0, math.rad(item.yaw), 0))
			if item.name == "obor" and not copy:FindFirstChildWhichIsA("Fire", true) then
				flame(copy, origin * CFrame.new(item.x, Nongkrong.FLOOR + Nongkrong.TORCH_FLAME, item.z), 3, 5, false)
			end
			copy.Parent = model
		else
			table.insert(missing, item.name)
		end
	end
	model.Parent = map
	if #missing > 0 then
		warn(`[Nongkrong] not in ServerStorage.VillageSet: {table.concat(missing, ", ")}`)
	end
	print(`[Nongkrong] {Nongkrong.NAME} ready at {spot.x}, {spot.z}`)
end

return NongkrongService
