--!nocheck
-- Test tool for your own copy of the place. After importing pameran.glb, with Rojo connected, in Edit mode, command bar:
--   require(game.ServerStorage.PameranPasang:Clone())
-- It puts the exhibition on a platform in the sky, hands the new crops to the game, and puts four tools in the backpack.
-- CENTRES and GRIPS are filled by build_pameran.py.

local ServerStorage = game:GetService("ServerStorage")
local StarterPack = game:GetService("StarterPack")
local BASE = CFrame.new(0, 600, 0)

local CENTRES = {
	bawang = Vector3.new(72.078, 1.500, -23.982),
	bawang_tumbuh = Vector3.new(80.955, 1.100, -23.972),
	bibit = Vector3.new(90.076, 0.750, -24.047),
	bibit_pohon = Vector3.new(99.131, 1.250, -23.855),
	bibit_rumput = Vector3.new(72.013, 0.750, -15.034),
	bibit_sawit = Vector3.new(80.916, 0.850, -14.844),
	cabai = Vector3.new(90.087, 1.900, -14.976),
	cabai_tumbuh = Vector3.new(99.072, 1.250, -15.038),
	cangkul_baja = Vector3.new(-3.656, 2.425, 24.000),
	cangkul_bambu = Vector3.new(-8.656, 2.425, 24.000),
	cengkeh = Vector3.new(72.073, 3.700, -5.972),
	cengkeh_tumbuh = Vector3.new(81.063, 2.200, -5.971),
	durian = Vector3.new(89.808, 4.200, -6.039),
	durian_tumbuh = Vector3.new(98.815, 2.500, -6.092),
	gembor = Vector3.new(4.286, 1.909, 24.000),
	jagung = Vector3.new(71.897, 2.900, 3.045),
	jagung_tumbuh = Vector3.new(80.946, 1.700, 2.761),
	kakao = Vector3.new(90.052, 3.500, 3.043),
	kakao_tumbuh = Vector3.new(98.917, 2.100, 2.845),
	karung_pikul = Vector3.new(12.936, 1.030, 23.995),
	kopi = Vector3.new(72.154, 2.500, 12.098),
	kopi_tumbuh = Vector3.new(81.141, 1.500, 12.048),
	lampu_gantung = Vector3.new(-40.000, 11.217, 3.000),
	lantai_semen = Vector3.new(-40.000, 0.145, 14.000),
	lapak_baju = Vector3.new(-27.030, 5.860, 14.000),
	lapak_bibit = Vector3.new(-27.030, 5.858, 3.000),
	lapak_bumbu = Vector3.new(-52.970, 5.860, 14.000),
	lapak_daging = Vector3.new(-52.970, 5.860, -8.000),
	lapak_ikan = Vector3.new(-52.970, 5.860, 3.000),
	lapak_kelontong = Vector3.new(-27.030, 5.860, 25.000),
	lapak_sayur = Vector3.new(-52.970, 5.860, 25.000),
	meja_timbang = Vector3.new(-39.940, 5.700, -17.182),
	padi = Vector3.new(89.981, 1.900, 12.060),
	padi_tumbuh = Vector3.new(99.053, 1.350, 11.946),
	pohon_kamboja = Vector3.new(39.000, 6.000, -18.000),
	pohon_kamboja_2 = Vector3.new(55.000, 5.000, -18.000),
	rumpun_semak = Vector3.new(37.000, 1.319, -2.000),
	sabit = Vector3.new(1.124, 2.587, 24.000),
	sawit = Vector3.new(72.000, 3.700, 20.907),
	sawit_tumbuh = Vector3.new(81.000, 2.200, 20.835),
	semak_a = Vector3.new(47.000, 1.700, -2.000),
	semak_b = Vector3.new(56.000, 1.550, -2.000),
	singkong = Vector3.new(90.001, 2.500, 20.998),
	singkong_tumbuh = Vector3.new(98.987, 1.450, 21.082),
	tebu = Vector3.new(72.311, 3.300, 30.114),
	tebu_tumbuh = Vector3.new(81.048, 2.000, 29.858),
	tembakau = Vector3.new(90.059, 2.200, 29.893),
	tembakau_tumbuh = Vector3.new(98.955, 1.250, 30.210),
	terpal_lorong = Vector3.new(-40.000, 13.094, 14.000),
	traktor_roda = Vector3.new(26.400, 1.250, 24.000),
	traktor_tangan = Vector3.new(26.989, 2.018, 24.000),
	warung_tini = Vector3.new(12.000, 9.488, -14.203),
}

local GRIPS = {
	cangkul_bambu = Vector3.new(-8, 1.7, 24),
	cangkul_baja = Vector3.new(-3, 1.7, 24),
	sabit = Vector3.new(2, 1.7, 24),
	gembor = Vector3.new(6, 1.7, 24),
}

-- the importer names the model after the glTF scene, so look for what is in it
local source
for _, m in workspace:GetChildren() do
	if
		m:IsA("Model")
		and m.Name ~= "Pameran"
		and m:FindFirstChild("lapak_sayur", true)
		and m:FindFirstChild("warung_tini", true)
	then
		source = m
	end
end
assert(source, "Import assets/pameran/pameran.glb first: no model in Workspace holds lapak_sayur and warung_tini")
source.Name = "PameranImpor"
local old = workspace:FindFirstChild("Pameran")
if old then
	old:Destroy()
end

local parts, missing = {}, {}
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") and CENTRES[d.Name] then
		d.Anchored = true
		parts[d.Name] = d
	end
end
for name in CENTRES do
	if not parts[name] then
		table.insert(missing, name)
	end
end
assert(#missing == 0, "Not in the import: " .. table.concat(missing, ", "))

-- The importer may turn or scale the file. Two far-apart meshes show by how much.
local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
local want = flat(CENTRES.lapak_sayur - CENTRES.warung_tini)
local got = flat(parts.lapak_sayur.Position - parts.warung_tini.Position)
local scale = got.Magnitude / want.Magnitude
local turn = math.atan2(-got.Z, got.X) - math.atan2(-want.Z, want.X)
local spin = CFrame.Angles(0, turn, 0)

local stage = Instance.new("Model")
stage.Name = "Pameran"
stage.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

local crops = ServerStorage:FindFirstChild("CropModels")
if not crops then
	crops = Instance.new("Folder")
	crops.Name = "CropModels"
	crops.Parent = ServerStorage
end
for _, tool in StarterPack:GetChildren() do
	if tool:GetAttribute("Pameran") then
		tool:Destroy()
	end
end

local SMALL = { bibit = true, bibit_rumput = true, bibit_pohon = true, bibit_sawit = true }
local cropCount, total = 0, 0
for name, part in parts do
	total += 1
	part.Size /= scale
	-- what the mesh's own frame still has to turn to face as it does in the file
	local facing = spin:Inverse() * part.CFrame.Rotation
	part.CFrame = BASE * CFrame.new(CENTRES[name]) * facing
	part.CanCollide = false
	pcall(function()
		part.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
	end)
	part.Parent = stage
	if name:find("^lapak") or name == "warung_tini" or name == "meja_timbang" then
		part.CanCollide = true
	end
	if SMALL[name] or parts[name .. "_tumbuh"] or name:find("_tumbuh$") then
		local before = crops:FindFirstChild(name)
		if before then
			before:Destroy()
		end
		local copy = part:Clone()
		copy.CFrame = CFrame.new()
		copy.CanCollide = false
		copy.Parent = crops
		cropCount += 1
	end
	if GRIPS[name] then
		local tool = Instance.new("Tool")
		tool.Name = name
		tool.CanBeDropped = false
		tool:SetAttribute("Pameran", true)
		local handle = part:Clone()
		handle.Name = "Handle"
		handle.Anchored, handle.CanCollide, handle.Massless = false, false, true
		handle.Parent = tool
		-- the tools lie turned a quarter in the file: +Y of the model is -X there
		local hand = BASE * CFrame.new(GRIPS[name]) * CFrame.Angles(0, math.rad(90), 0)
		tool.Grip = part.CFrame:ToObjectSpace(hand)
		tool.Parent = StarterPack
	end
end

local floor = Instance.new("Part")
floor.Name = "Lantai"
floor.Anchored = true
floor.Size = Vector3.new(176, 1, 96)
floor.CFrame = BASE * CFrame.new(25, -0.55, 0)
floor.Material = Enum.Material.Grass
floor.Color = Color3.fromRGB(110, 140, 76)
floor.Parent = stage
stage.Parent = workspace
source:Destroy()

local camera = workspace.CurrentCamera
camera.CFrame = CFrame.lookAt(BASE * Vector3.new(22, 45, 92), BASE * Vector3.new(22, 0, 4))
print(
	string.format("Pameran siap: %d model, %d bentuk tanaman masuk ke game, skala impor %.3f", total, cropCount, scale)
)

return true
