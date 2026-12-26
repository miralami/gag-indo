--!nocheck
-- Edit-time tool: puts the angkot and the motor bebek of assets/kendaraan in place of the old ones. Insert both uploaded
-- models anywhere in ServerStorage.ImportKendaraan (a Folder), then run this whole file. It rebuilds the templates in
-- ServerStorage.VillageSet and swaps every copy in the map and in ReplicatedStorage.VillageLife where it stands.
-- A model's pivot is the middle of its base and its front is +Z. Numbers are from assets/kendaraan/parts.json.

local ServerStorage = game:GetService("ServerStorage")
local HALF = CFrame.Angles(0, math.pi, 0) -- an imported mesh lies half a circle against its data

local WHEEL = 1.42
local MODELS = {
	motor_bebek = {
		scale = 1.1, -- in the map
		parts = {
			{ "motor_badan", "motor_bebek", CFrame.new(0, 2.8927, -0.1123) },
			{ "motor_roda_depan", "RodaDepan", CFrame.new(0, 1.0938, 2.6897) },
			{ "motor_roda_belakang", "RodaBelakang", CFrame.new(0, 1.1406, -2.3281) },
		},
		collider = { Vector3.new(1.6, 3.4, 7), Vector3.new(0, 1.7, 0) },
	},
	angkot = {
		scale = 1,
		parts = {
			{ "angkot_badan", "angkot", CFrame.new(0, 4.8325, 0.0226) },
			{ "angkot_kaca", "Kaca", CFrame.new(0, 6.6, -0.0999) },
			-- one wheel mesh, its outside to the left; turned round for the right
			{ "angkot_roda", "Roda", CFrame.new(3.085, WHEEL, 5.2) },
			{ "angkot_roda", "Roda", CFrame.new(3.085, WHEEL, -4.75) },
			{ "angkot_roda", "Roda", CFrame.new(-3.085, WHEEL, 5.2) * HALF },
			{ "angkot_roda", "Roda", CFrame.new(-3.085, WHEEL, -4.75) * HALF },
		},
		collider = { Vector3.new(7.6, 8.6, 17), Vector3.new(0, 4.5, 0) },
	},
}

local source =
	assert(ServerStorage:FindFirstChild("ImportKendaraan"), "insert the assets in ServerStorage.ImportKendaraan")
local set = assert(ServerStorage:FindFirstChild("VillageSet"), "no VillageSet: run village_install first")
local report = {}

for name, spec in MODELS do
	if not source:FindFirstChild(spec.parts[1][1], true) then
		continue -- only what was inserted
	end
	local model = Instance.new("Model")
	model.Name = name
	for _, p in spec.parts do
		local mesh = assert(source:FindFirstChild(p[1], true), p[1])
		if not mesh:IsA("MeshPart") then
			mesh = assert(mesh:FindFirstChildWhichIsA("MeshPart", true), p[1])
		end
		local part = mesh:Clone()
		part.Name = p[2]
		part.CFrame = p[3] * HALF
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CollisionFidelity = Enum.CollisionFidelity.Box
		part.Color = Color3.new(1, 1, 1)
		part.Material = Enum.Material.SmoothPlastic
		if p[2] == "Kaca" then -- clear, with a little of the sky in it
			part.Color = Color3.fromHex("bfe3ee")
			part.Transparency, part.Reflectance = 0.86, 0.04
			part.CastShadow = false
		end
		part.Parent = model
	end
	local box = Instance.new("Part")
	box.Name = "Tabrak"
	box.Size = spec.collider[1]
	box.CFrame = CFrame.new(spec.collider[2])
	box.Transparency = 1
	box.Anchored = true
	box.CastShadow = false
	box.Parent = model
	model.WorldPivot = CFrame.new()
	model:SetAttribute("SetModel", true)

	-- swap the old ones: first the copies, then the template
	local copies = {}
	for _, root in { workspace, game:GetService("ReplicatedStorage") } do
		for _, d in root:GetDescendants() do
			if d.Name == name and d:IsA("Model") then
				table.insert(copies, d)
			end
		end
	end
	for _, old in copies do
		local new = model:Clone()
		new:ScaleTo(if old:IsDescendantOf(workspace) then spec.scale else 1)
		new:PivotTo(old:GetPivot())
		for key, value in old:GetAttributes() do
			new:SetAttribute(key, value)
		end
		new.Parent = old.Parent
		old:Destroy()
	end
	local old = set:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	model.Parent = set
	report[name] = `{#copies} copies replaced, size {model:GetExtentsSize()}`
end
source:Destroy()
return report
