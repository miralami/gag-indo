--!nocheck
-- Edit-time tool: turns the uploaded `rumah_warga.glb` (asset 76238953970050) into five templates in
-- ServerStorage.WargaModels. Insert the asset into ServerStorage as `ImportWarga`, then run this whole file.
-- Each template's pivot is the centre of its footprint on the ground and its front faces -Z.
-- The meshes never collide; the invisible boxes in COLLIDERS do. Numbers are from build_rumah_warga.py.

local ServerStorage = game:GetService("ServerStorage")
local M = Enum.Material

-- flat (untextured) meshes: colour and material. Textured meshes keep their TextureID and turn white.
local LOOK = {
	Putih = { "ece9df", M.Plaster },
	Biru = { "3f7ba6", M.Wood },
	Kuning = { "b99532", M.Wood },
	Merah = { "8e3b37", M.Wood },
	Hijau = { "3f6e55", M.Concrete },
	KayuPotong = { "c09362", M.Wood },
	Wuwung = { "763c2e", M.Slate },
	Tangki = { "e0a51e", M.SmoothPlastic },
	Logam = { "6c6f70", M.Metal },
	Kaca = { "25343f", M.Glass },
	Gelap = { "2a211b", M.SmoothPlastic },
	Daun = { "4f8a30", M.SmoothPlastic },
	DaunMuda = { "7aab3c", M.SmoothPlastic },
	DaunMerah = { "d88a94", M.SmoothPlastic },
	Bunga = { "e86f86", M.SmoothPlastic },
	BungaKuning = { "f0c030", M.SmoothPlastic },
	Pot = { "a5603f", M.Plaster },
	Sapu = { "b58e4e", M.Fabric },
	Toples = { "d9c7a0", M.Glass },
}

-- footprint centre of each house in the build script's coordinates (its printed `centre=`)
local CENTRE = {
	A = { 1.09, -0.52 },
	B = { -0.59, 1.56 },
	C = { -0.84, 0.83 },
	D = { -0.27, -0.01 },
	E = { -0.10, 1.52 },
}

-- { x0, x1, y0, y1, z0, z1 } in the build script's coordinates: +x the viewer's right, +y the front, +z up
local COLLIDERS = {
	A = {
		{ -12, 3, -12, 6, 2.5, 13.6 },
		{ 3, 14, -12, -2, 2.5, 13.6 },
		{ -8.4, 2.6, 6, 10.5, 2.5, 3.2 },
		{ -7, -1, 10.7, 12.2, 0, 1.7 },
		{ -13.6, -8.6, 6.8, 9.8, 0, 3 },
	},
	B = {
		{ -13, 5, -10, 2, 0, 12.8 },
		{ 5, 13.6, -6, 3.4, 0, 10 },
		{ -12.8, 4.8, 2, 9.9, 0, 1.4 },
		{ -8, 0.4, 9.9, 11, 0, 0.93 },
		{ -8, 0.4, 11, 12, 0, 0.46 },
		{ -11.6, -10, 7.1, 8.7, 1.4, 11 },
		{ 2, 3.6, 7.1, 8.7, 1.4, 11 },
	},
	C = {
		{ -11, 12, -12, 2, 0, 13 },
		{ -12.9, 3.7, 2, 9.9, 0, 1.8 },
		{ 3.7, 11.6, 2, 4.7, 0, 1.8 },
		{ -9.6, 0.2, 9.9, 11, 0, 1.2 },
		{ -9.6, 0.2, 11, 12.1, 0, 0.6 },
		{ -11.8, -9.8, 8, 9.8, 1.8, 12 },
		{ 0.8, 2.8, 8, 9.8, 1.8, 12 },
	},
	D = {
		{ -11, 10, -10, 4, 0, 13.6 },
		{ -8.4, 6.6, 4, 11, 0, 1.4 },
		{ -8.2, -7, 9.2, 10.4, 1.4, 11.3 },
		{ 5.2, 6.4, 9.2, 10.4, 1.4, 11.3 },
		{ -17, -11.4, 1.8, 5.4, 0, 5 },
		{ -18.1, -17.5, -3.7, -3.1, 0, 7.2 },
		{ -18.1, -17.5, 7.1, 7.7, 0, 7.2 },
		{ 11.6, 16.4, -4.6, 0.2, 0, 13 },
	},
	E = {
		{ -13, 11, -9, 2, 0, 15 },
		{ 11, 15, -9, -3, 0, 10.4 },
		{ -15.5, 12.7, 2, 9.9, 0, 1.8 },
		{ -6.8, -1, 9.9, 10.9, 0, 1.25 },
		{ -6.8, -1, 10.9, 11.9, 0, 0.7 },
		{ -15.4, -14.6, 8.8, 9.6, 1.8, 12 },
		{ -5.6, -4.8, 8.8, 9.6, 1.8, 12 },
		{ 1.6, 2.4, 8.8, 9.6, 1.8, 12 },
		{ 11.6, 12.4, 8.8, 9.6, 1.8, 12 },
	},
}

local source = assert(ServerStorage:FindFirstChild("ImportWarga"), "insert the asset as ServerStorage.ImportWarga")
local meshes = {}
for _, d in source:GetDescendants() do
	if d:IsA("MeshPart") then
		table.insert(meshes, d)
	end
end

-- the import is turned by the insert's yaw, and each mesh half a circle against its data: undo the first
local turn = (meshes[1].CFrame.Rotation * CFrame.Angles(0, -math.pi, 0)):Inverse()
for _, p in meshes do
	p.CFrame = turn * p.CFrame
end

local function extent(p)
	local r, s = p.CFrame.Rotation, p.Size / 2
	local e = Vector3.new(
		math.abs(r.XVector.X) * s.X + math.abs(r.YVector.X) * s.Y + math.abs(r.ZVector.X) * s.Z,
		math.abs(r.XVector.Y) * s.X + math.abs(r.YVector.Y) * s.Y + math.abs(r.ZVector.Y) * s.Z,
		math.abs(r.XVector.Z) * s.X + math.abs(r.YVector.Z) * s.Y + math.abs(r.ZVector.Z) * s.Z
	)
	return p.Position - e, p.Position + e
end

local old = ServerStorage:FindFirstChild("WargaModels")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "WargaModels"
folder.Parent = ServerStorage

local report = {}
for key, centre in CENTRE do
	local mine, lo, hi = {}, Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in meshes do
		if p.Name:match("^RumahWarga" .. key .. "_") then
			table.insert(mine, p)
			local a, b = extent(p)
			lo, hi = lo:Min(a), hi:Max(b)
		end
	end
	local shift = Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2)
	local model = Instance.new("Model")
	model.Name = "RumahWarga_" .. key
	for _, p in mine do
		local material = p.Name:match("_(.+)$")
		local look = LOOK[material]
		p.CFrame = p.CFrame - shift
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		if look then
			p.TextureID = ""
			p.Color = Color3.fromHex(look[1])
			p.Material = look[2]
		else
			p.Color = Color3.new(1, 1, 1)
			-- roofs are matte: SmoothPlastic put white glints on the dark tiles
			p.Material = material:find("^Genteng") and M.Plastic or M.SmoothPlastic
		end
		p.Parent = model
	end
	for i, c in COLLIDERS[key] do
		local part = Instance.new("Part")
		part.Name = "Collider_" .. i
		part.Size = Vector3.new(c[2] - c[1], c[6] - c[5], c[4] - c[3])
		part.CFrame = CFrame.new(-((c[1] + c[2]) / 2 - centre[1]), (c[5] + c[6]) / 2, -((c[3] + c[4]) / 2 - centre[2]))
		part.Transparency = 1
		part.Anchored = true
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = model
	end
	model.WorldPivot = CFrame.new()
	model.Parent = folder
	report[key] = `parts={#mine} size={hi - lo}`
end
source:Destroy()
return report
