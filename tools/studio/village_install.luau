--!nocheck
-- Turns the three uploaded model files into the templates that village_build and the game use (Edit-time tool).
-- Insert each asset into ServerStorage under the name in `Install.assets`, then call Install.crops(),
-- Install.roads(centres) and Install.set(centres). The centres are each mesh's middle in the GLB file; an imported
-- mesh arrives turned half a circle, which `HALF` undoes. Only MeshParts are kept.

local ServerStorage = game:GetService("ServerStorage")
local HALF = CFrame.Angles(0, math.pi, 0)

local Install = {}
Install.assets = {
	ImportCrops = 101304437642602,
	ImportRoads = 128106131560197,
	ImportSet = 81554944186485,
	ImportMuka = 117867325759578,
	ImportSet2 = 97824381898284,
	ImportSet3 = 73838422962833,
	ImportHubs = 118416975121155,
	ImportKebun = 84502319447505,
}

local function take(importName, folderName)
	local source = ServerStorage:FindFirstChild(importName)
	assert(source, importName .. " is not in ServerStorage")
	local old = ServerStorage:FindFirstChild(folderName)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = folderName
	folder.Parent = ServerStorage
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			d.Anchored = true
			d.Parent = folder
		end
	end
	source:Destroy()
	return folder
end

function Install.crops()
	local folder = take("ImportCrops", "CropModels")
	for _, p in folder:GetChildren() do
		p.CFrame = CFrame.new()
	end
	return #folder:GetChildren()
end

function Install.roads(centres)
	local folder = take("ImportRoads", "VillageRoads")
	for _, p in folder:GetChildren() do
		local c = centres[p.Name]
		p.CFrame = CFrame.new(c[1], c[2], c[3]) * HALF
	end
	return #folder:GetChildren()
end

-- Simple colliders: { size, centre } boxes, or { diameter, height } trunks. The meshes themselves never collide.
local LEGS = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
local function legs(reach, width, height)
	local out = {}
	for _, l in LEGS do
		table.insert(out, { Vector3.new(width, height, width), Vector3.new(l[1] * reach, height / 2, l[2] * reach) })
	end
	return out
end
local COLLIDERS = {
	beringin = { { 9, 14 } },
	beringin_kecil = { { 4.5, 9 } },
	mangga = { { 2.4, 7 } },
	randu = { { 2.8, 20 } },
	kelapa = { { 1.8, 14 } },
	pisang = { { 1.6, 6 } },
	bambu = { { 4, 10 } },
	lampu_jalan = { { 1, 11 } },
	semak_a = {},
	semak_b = {},
	padi_petak = {},
	-- these two are the old models: run kendaraan_install.luau afterwards to put the 2026-12-24 ones in their place
	motor_bebek = { { Vector3.new(1.8, 3.6, 7), Vector3.new(0, 1.8, 0) } },
	angkot = { { Vector3.new(7.6, 8.4, 16.8), Vector3.new(0, 4.2, 0) } },
	bangku = { { Vector3.new(7, 1.8, 2), Vector3.new(0, 0.9, 0) } },
	menara_air = legs(4.6, 1.2, 20),
	gardu_kentongan = legs(3.6, 0.9, 9),
	halte = legs(3.4, 0.8, 8),
	jembatan = {
		{ Vector3.new(22, 1.6, 64), Vector3.new(0, -0.2, 0) },
		{ Vector3.new(0.8, 4.4, 64), Vector3.new(-10.4, 2.2, 0) },
		{ Vector3.new(0.8, 4.4, 64), Vector3.new(10.4, 2.2, 0) },
	},
}
COLLIDERS.halte = {
	{ Vector3.new(0.8, 8, 0.8), Vector3.new(-7.4, 4, -3.2) },
	{ Vector3.new(0.8, 8, 0.8), Vector3.new(7.4, 4, -3.2) },
	{ Vector3.new(0.8, 8, 0.8), Vector3.new(-7.4, 4, 3.2) },
	{ Vector3.new(0.8, 8, 0.8), Vector3.new(7.4, 4, 3.2) },
}

function Install.set(centres)
	local folder = take("ImportSet", "VillageSet")
	local parts = folder:GetChildren()
	for _, p in parts do
		local base = p.Name:gsub("_%d$", "")
		local m = folder:FindFirstChild(base .. "_model") or Instance.new("Model")
		m.Name = base .. "_model"
		m.Parent = folder
		local c = centres[p.Name]
		p.CFrame = CFrame.new(c[1], c[2], c[3]) * HALF
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CollisionFidelity = Enum.CollisionFidelity.Box
		-- hundreds of copies: let the engine drop to the light version early
		p.RenderFidelity = Enum.RenderFidelity.Performance
		-- leaves cast one soft shadow with their trunk; rice and bushes none
		p.CastShadow = not (base == "padi_petak" or base:find("^semak"))
		p.Parent = m
	end
	for _, m in folder:GetChildren() do
		local base = m.Name:gsub("_model$", "")
		m.Name = base
		for _, q in COLLIDERS[base] or {} do
			local box = Instance.new("Part")
			box.Name = "Tabrak"
			box.Anchored = true
			box.Transparency = 1
			box.CastShadow = false
			if typeof(q[1]) == "Vector3" then
				box.Size = q[1]
				box.CFrame = CFrame.new(q[2])
			else
				box.Shape = Enum.PartType.Cylinder
				box.Size = Vector3.new(q[2], q[1], q[1])
				box.CFrame = CFrame.new(0, q[2] / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
			end
			box.Parent = m
		end
		if base == "lampu_jalan" then
			local bulb = Instance.new("Part")
			bulb.Name = "Bohlam"
			bulb.Shape = Enum.PartType.Ball
			bulb.Anchored, bulb.CanCollide, bulb.CastShadow = true, false, false
			bulb.Size = Vector3.one * 0.9
			bulb.CFrame = CFrame.new(0, 9.9, 3)
			-- not neon: by day it burned a white hole into every close shot
			bulb.Material = Enum.Material.SmoothPlastic
			bulb.Color = Color3.fromRGB(255, 240, 206)
			bulb.Parent = m
		end
		m.PrimaryPart = nil
		m.WorldPivot = CFrame.new()
		m:SetAttribute("SetModel", true)
	end
	return #folder:GetChildren()
end

-- More models for VillageSet: `centres` and `boxes` come from tools/studio/glb_centres.py. A mesh with two materials
-- arrives as <name> and <name>2 and is joined again. What a garden tile is made of goes to CropModels instead, where the game looks for it.
local GARDEN = { petak = true, petak_liar = true, patok = true, singkong = true, singkong_tumbuh = true }
local LIGHTWEIGHT = { rumput_a = true, rumput_b = true, petak = true, petak_liar = true, atap_terang = true }
function Install.more(importName, centres, boxes)
	local set = ServerStorage:FindFirstChild("VillageSet")
	local crops = ServerStorage:FindFirstChild("CropModels")
	local folder = take(importName, importName .. "Parts")
	local models = {}
	for _, p in folder:GetChildren() do
		local base = p.Name:gsub("2$", "")
		if centres[base] == nil then
			base = p.Name
		end
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CollisionFidelity = Enum.CollisionFidelity.Box
		p.RenderFidelity = Enum.RenderFidelity.Performance
		p.CastShadow = not LIGHTWEIGHT[base]
		if GARDEN[base] then
			-- one mesh per tile: of a split one only the 6 x 6 ground is kept
			if p.Size.X < 5.9 and base:find("^petak") then
				p:Destroy()
				continue
			end
			p.Name = base
			local old = crops:FindFirstChild(base)
			if old then
				old:Destroy()
			end
			-- the mesh arrives turned half a circle; TileSoil places it by its own frame
			p.CFrame = CFrame.new()
			p.Parent = crops
			continue
		end
		local m = models[base]
		if not m then
			local old = set:FindFirstChild(base)
			if old then
				old:Destroy()
			end
			m = Instance.new("Model")
			m.Name = base
			models[base] = m
		end
		-- the signpost board is in the file three times
		if m:FindFirstChild(p.Name) then
			p:Destroy()
			continue
		end
		local c = centres[p.Name]
		-- a file imported by hand says itself how its meshes sit (village_alam.luau)
		p.CFrame = CFrame.new(c[1], c[2], c[3]) * (p:GetAttribute("Putar") or HALF)
		p:SetAttribute("Putar", nil)
		p.Parent = m
	end
	folder:Destroy()
	local n = 0
	for base, m in models do
		for _, b in boxes[base] or {} do
			local box = Instance.new("Part")
			box.Name = "Tabrak"
			box.Anchored = true
			box.Transparency = 1
			box.CastShadow = false
			box.Size = Vector3.new(b[1], b[2], b[3])
			box.CFrame = CFrame.new(b[4], b[5], b[6])
			box.Parent = m
		end
		m.WorldPivot = CFrame.new()
		m:SetAttribute("SetModel", true)
		m.Parent = set
		n += 1
	end
	return n
end

-- Paint `to` with the picture of `from`, whichever way that one carries it.
local function copyLook(from, to)
	local look = from:FindFirstChildWhichIsA("SurfaceAppearance")
	if not look and from.TextureID == "" then
		return -- nothing to share: the file's own picture stays
	end
	for _, d in to:GetChildren() do
		if d:IsA("SurfaceAppearance") then
			d:Destroy()
		end
	end
	to.TextureID = from.TextureID
	if look then
		look:Clone().Parent = to
	end
end

-- All trees and garden plants with round leaves (assets/pohon_variasi, as "ImportPohon"): the first trees are replaced,
-- the other shapes and light versions stand next to them. Each wears the picture its predecessor in the village set
-- wore, or that of a relative, so the file's own copy of the same picture is never loaded.
function Install.trees(centres, boxes)
	local set = ServerStorage.VillageSet
	local function picture(name)
		return set[name]:FindFirstChildWhichIsA("MeshPart")
	end
	local plants, bananas = picture("kelapa"):Clone(), picture("pisang2"):Clone()
	local worn = {}
	for name in centres do
		local first = set:FindFirstChild((name:gsub("2$", ""))) or set:FindFirstChild(name)
		local p = first and first:FindFirstChild(name)
		worn[name] = p and p:Clone() -- the first tree itself is gone by the time its picture is needed
	end
	local n = Install.more("ImportPohon", centres, boxes)
	for name in centres do
		local m = set:FindFirstChild(name)
		for _, p in m and m:GetChildren() or {} do
			if p:IsA("MeshPart") then
				copyLook(worn[p.Name] or (if name:find("^pisang") then bananas else plants), p)
			end
		end
	end
	return n
end

-- Rice of other ages, sluice gate, stones, scarecrow and waterfall (assets/sawah, as "ImportSawah"), with the textures
-- of the village set. Young rice casts no shadow, like the ripe one.
function Install.sawah(centres, boxes)
	local set = ServerStorage.VillageSet
	local function picture(name)
		return set[name]:FindFirstChildWhichIsA("MeshPart")
	end
	local plants, built = picture("padi_petak"), picture("bangku")
	local n = Install.more("ImportSawah", centres, boxes)
	for name in centres do
		local rice = name:find("^padi") ~= nil
		for _, p in set[name]:GetChildren() do
			if p:IsA("MeshPart") then
				copyLook(if rice then plants else built, p)
				p.CastShadow = not rice
			end
		end
	end
	return n
end

-- Washing line, paint-tin pots, vegetable bed and weeds (assets/halaman, as "ImportHalaman"), with the textures of the
-- village set. All small and close to the ground: no shadows but the washing's.
function Install.yards(centres, boxes)
	local set = ServerStorage.VillageSet
	local function picture(name)
		return set[name]:FindFirstChildWhichIsA("MeshPart")
	end
	local plants, built = picture("kelapa"), picture("bangku")
	local n = Install.more("ImportHalaman", centres, boxes)
	for _, name in { "jemuran_baju", "pot_kaleng", "kebun_kecil", "rumput_liar" } do
		for _, p in set[name]:GetChildren() do
			if p:IsA("MeshPart") then
				-- the tins are the first half of their file, the plants in them the second ("pot_kaleng2")
				local wood = p.Name == "jemuran_baju" or p.Name == "pot_kaleng"
				copyLook(if wood then built else plants, p)
				p.CastShadow = p.Name == "jemuran_baju"
			end
		end
	end
	return n
end

-- The big plots (assets/kebun, as "ImportKebun"; `data` is tools/studio/kebun_data.luau): the bunds, channels and yard
-- buildings become VillageSet models, the meshes of the single beds go to CropModels, where TileSoil looks for them.
-- Meshes are named <model>__<look>.
local THIN =
	{ air = true, basah = true, daun = true, rumput = true, liar = true, galur = true, tanah = true, bara = true }
function Install.kebun(data)
	local set, crops = ServerStorage:FindFirstChild("VillageSet"), ServerStorage:FindFirstChild("CropModels")
	local folder = take("ImportKebun", "ImportKebunParts")
	local models, beds, unknown = {}, 0, 0
	local bedParts = {}
	for _, p in folder:GetChildren() do
		local base, look = string.match(p.Name, "^(.-)__(%a+)")
		local c = base and data.centres[base .. "__" .. look]
		if not c then
			unknown += 1
			p:Destroy()
			continue
		end
		p.Name = look
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CollisionFidelity = Enum.CollisionFidelity.Box
		p.Material = if look == "bara" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.CastShadow = not THIN[look]
		if look == "air" or look == "basah" then
			p.Transparency, p.Reflectance = 0.15, 0.08
		end
		p.CFrame = CFrame.new(c[1], c[2], c[3]) * (p:GetAttribute("Putar") or HALF)
		p:SetAttribute("Putar", nil)
		if base:find("^petak_") or base:find("^liar_") or base:find("^basah_") then
			bedParts[base] = bedParts[base] or {}
			bedParts[base][look] = p
			continue
		end
		local m = models[base]
		if not m then
			local old = set:FindFirstChild(base)
			if old then
				old:Destroy()
			end
			m = Instance.new("Model")
			m.Name = base
			models[base] = m
		end
		p.Parent = m
	end
	-- a bed is one part; its clods or weeds hang under it
	for base, parts in bedParts do
		local main = parts.galur or parts.liar or parts.basah
		for look, p in parts do
			if p ~= main then
				p.Parent = main
			end
		end
		local old = crops:FindFirstChild(base)
		if old then
			old:Destroy()
		end
		main.Name = base
		main.Parent = crops
		beds += 1
	end
	folder:Destroy()
	local n = 0
	for base, m in models do
		for _, b in data.boxes[base] or {} do
			local box = Instance.new("Part")
			box.Name = "Tabrak"
			box.Anchored = true
			box.Transparency = 1
			box.CastShadow = false
			box.Size = Vector3.new(b[1], b[2], b[3])
			box.CFrame = CFrame.new(b[4], b[5], b[6])
			box.Parent = m
		end
		m.WorldPivot = CFrame.new()
		m:SetAttribute("SetModel", true)
		m.Parent = set
		n += 1
	end
	return string.format("models %d, beds %d, unknown %d", n, beds, unknown)
end

-- Columns, kiosks and the back wall of the market front: size, then centre, in the market's frame.
local MUKA_BOXES = {
	{ 2.4, 14.2, 2.4, -24.4, 7.1, 50.5 },
	{ 1.4, 14.2, 1.4, -24.4, 7.1, 40.5 },
	{ 2.4, 14.2, 2.4, -32.8, 7.1, 50.5 },
	{ 1.4, 14.2, 1.4, -32.8, 7.1, 40.5 },
	{ 2.4, 14.2, 2.4, -41.2, 7.1, 50.5 },
	{ 1.4, 14.2, 1.4, -41.2, 7.1, 40.5 },
	{ 3, 14.2, 3, -49.6, 7.1, 50.5 },
	{ 1.4, 14.2, 1.4, -49.6, 7.1, 40.5 },
	{ 6.5, 3.4, 2.3, -28.6, 1.7, 41.85 },
	{ 6.5, 3.4, 2.3, -45.4, 1.7, 41.85 },
	{ 2.4, 14.2, 2.4, 24.4, 7.1, 50.5 },
	{ 1.4, 14.2, 1.4, 24.4, 7.1, 40.5 },
	{ 2.4, 14.2, 2.4, 32.8, 7.1, 50.5 },
	{ 1.4, 14.2, 1.4, 32.8, 7.1, 40.5 },
	{ 2.4, 14.2, 2.4, 41.2, 7.1, 50.5 },
	{ 1.4, 14.2, 1.4, 41.2, 7.1, 40.5 },
	{ 3, 14.2, 3, 49.6, 7.1, 50.5 },
	{ 1.4, 14.2, 1.4, 49.6, 7.1, 40.5 },
	{ 6.5, 3.4, 2.3, 28.6, 1.7, 41.85 },
	{ 6.5, 3.4, 2.3, 45.4, 1.7, 41.85 },
	{ 5.7, 17, 4.7, -13.9, 8.5, 50.6 },
	{ 5.7, 17, 4.3, -13.9, 8.5, 41.8 },
	{ 5.7, 17, 4.7, 13.9, 8.5, 50.6 },
	{ 5.7, 17, 4.3, 13.9, 8.5, 41.8 },
	{ 100.4, 22.2, 4.1, 0, 11.1, -42.25 },
	{ 2.4, 13.6, 2.4, -18.6, 6.8, -45.8 },
	{ 2.4, 13.6, 2.4, 18.6, 6.8, -45.8 },
}

-- The market front as one model, "PasarMuka" in VillageSet, in the frame of the market hub (front +Z).
function Install.market(centres)
	local set = ServerStorage:FindFirstChild("VillageSet")
	local old = set:FindFirstChild("PasarMuka")
	if old then
		old:Destroy()
	end
	local folder = take("ImportMuka", "PasarMukaParts")
	local m = Instance.new("Model")
	m.Name = "PasarMuka"
	for _, p in folder:GetChildren() do
		local c = centres[p.Name]
		p.CFrame = CFrame.new(c[1], c[2], c[3]) * HALF
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CollisionFidelity = Enum.CollisionFidelity.Box
		p.Parent = m
	end
	folder:Destroy()
	for _, b in MUKA_BOXES do
		local box = Instance.new("Part")
		box.Name = "Tabrak"
		box.Anchored = true
		box.Transparency = 1
		box.CastShadow = false
		box.Size = Vector3.new(b[1], b[2], b[3])
		box.CFrame = CFrame.new(b[4], b[5], b[6])
		box.Parent = m
	end
	m.WorldPivot = CFrame.new()
	m:SetAttribute("SetModel", true)
	m.Parent = set
	return #m:GetChildren()
end

-- The five redesigned hubs (assets/desa_hubs, data in hubs_data.luau) become VillageSet models Hub_<name>: one
-- mesh, box colliders, and attributes for the sign boards and spots. A model's pivot is the centre of its
-- footprint on the ground, front +Z. The data is in Blender axes (z up, front -y).
function Install.hubs(data)
	local source = assert(ServerStorage:FindFirstChild("ImportHubs"), "ImportHubs is not in ServerStorage")
	local set = ServerStorage.VillageSet
	local function at(x, y, z)
		return Vector3.new(x, z, -y)
	end
	local count = 0
	for name, info in data do
		local mesh = source:FindFirstChild("hub_" .. name, true)
		assert(mesh and mesh:IsA("MeshPart"), "no mesh for " .. name)
		local old = set:FindFirstChild("Hub_" .. name)
		if old then
			old:Destroy()
		end
		local model = Instance.new("Model")
		model.Name = "Hub_" .. name
		mesh.Anchored, mesh.CanCollide, mesh.CanQuery, mesh.CanTouch = true, false, false, false
		mesh.CFrame = CFrame.new(at(table.unpack(info.centre))) * HALF
		mesh.Parent = model
		for _, b in info.boxes do
			local box = Instance.new("Part")
			box.Name = "Collider"
			box.Size = Vector3.new(b[1], b[3], b[2])
			box.Position = at(b[4], b[5], b[6])
			box.Anchored, box.Transparency, box.CastShadow, box.CanTouch = true, 1, false, false
			box.Parent = model
		end
		for key, s in info.signs do
			model:SetAttribute("Sign_" .. key, at(s[1], s[2], s[3]))
			model:SetAttribute("Size_" .. key, Vector2.new(s[4], s[5]))
		end
		model.WorldPivot = CFrame.new()
		model.Parent = set
		count += 1
	end
	source:Destroy()
	return count
end

return Install
