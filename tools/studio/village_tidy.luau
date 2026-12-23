--!nocheck
-- Village tidy (Edit-time tool, 2026-12-23): turns the pile of LookDev leftovers on map v1.1 into a composed
-- kampung. Load it as a ModuleScript in the Edit DataModel after map_layout_v1; call `steps.<name>()` in the order of `order`.
-- Every step can be rerun: generated content lives in JuraganMap.Kampung / Nature.Trees and is rebuilt,
-- replaced content is parked in ServerStorage.ParkedLayout.VillageLeftovers_2026-12-23, never destroyed.
-- The mountains step rewrites terrain outside the village; the way back is the place version before it (663).
--
-- Studs, X = east, -Z = north, ground Y = 0.5. A house front is local +Z (yaw 0 = door faces south).

local ServerStorage = game:GetService("ServerStorage")
local T = workspace.Terrain
local GROUND = 0.5
local PARK_NAME = "VillageLeftovers_2026-12-23"

local steps = {}
local Tool = { steps = steps }
Tool.order = {
	"cylinders",
	"park",
	"ground",
	"yards",
	"mountains",
	"hubs",
	"houses",
	"street",
	"people",
	"trees",
	"river",
	"crops",
}

-- Helpers ----------------------------------------------------------------------------------------

local map = workspace:FindFirstChild("JuraganMap")

local function child(parent, name, class)
	local f = parent:FindFirstChild(name)
	if not f then
		f = Instance.new(class or "Folder")
		f.Name = name
		f.Parent = parent
	end
	return f
end

local function parkFolder()
	return child(child(ServerStorage, "ParkedLayout"), PARK_NAME)
end

local function fresh(parent, name)
	local f = parent:FindFirstChild(name)
	if f then
		f:Destroy()
	end
	return child(parent, name)
end

-- A template by name, wherever it is now (map first, then the parked leftovers).
local cache = {}
local function tpl(name)
	if not cache[name] or not cache[name].Parent then
		cache[name] = parkFolder():FindFirstChild(name, true)
			or map:FindFirstChild(name, true)
			or ServerStorage.ParkedLayout:FindFirstChild(name, true)
	end
	assert(cache[name], "template missing: " .. name)
	return cache[name]
end

local function boxOf(m)
	local cf, s = m:GetBoundingBox()
	return cf.Position, s
end

-- Clone a model, scale it so its height is `h` (nil keeps the size), stand it at x, z with a yaw in degrees.
local function place(src, parent, x, z, yaw, h, y)
	local m = src:Clone()
	if m:IsA("BasePart") then
		local w = Instance.new("Model")
		w.Name = m.Name
		m.Parent = w
		w.PrimaryPart = m
		m = w
	end
	local _, s = boxOf(m)
	if h then
		m:ScaleTo(m:GetScale() * h / s.Y)
	end
	local p = boxOf(m)
	m.WorldPivot = CFrame.new(p) * m:GetPivot().Rotation
	m:PivotTo(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0) * m:GetPivot().Rotation)
	local p2, s2 = boxOf(m)
	m:PivotTo(m:GetPivot() + Vector3.new(x - p2.X, (y or GROUND) - (p2.Y - s2.Y / 2), z - p2.Z))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	m.Parent = parent
	return m
end

-- The kit fence is a 2-stud rail; a 5-stud player needs it at waist height.
local FENCE_H = 3.1
local function raiseFence(m)
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") then
			d.Size = Vector3.new(d.Size.X, FENCE_H, 0.42)
			d.Position = Vector3.new(d.Position.X, GROUND - 0.1 + FENCE_H / 2, d.Position.Z)
			d.Anchored = true
		end
	end
end

local function part(parent, name, size, cf, material, color, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Material = material
	p.Color = color
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end

-- A round post: cylinders run along X, so the length is Size.X and the part is turned upright.
local function post(parent, name, x, z, y0, height, diameter, material, color)
	return part(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(x, y0 + height / 2, z) * CFrame.Angles(0, 0, math.rad(90)),
		material,
		color,
		{ Shape = Enum.PartType.Cylinder }
	)
end

-- A wooden name board with text on both faces. cf looks along the reading side (-Z of the part).
local function board(parent, text, cf, w, h, wood, ink)
	local frame = part(
		parent,
		"PapanNama",
		Vector3.new(w + 0.6, h + 0.6, 0.35),
		cf,
		Enum.Material.Wood,
		Color3.fromRGB(74, 47, 28)
	)
	local face = part(
		parent,
		"PapanMuka",
		Vector3.new(w, h, 0.5),
		cf,
		Enum.Material.WoodPlanks,
		wood or Color3.fromRGB(196, 146, 86)
	)
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = side
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 50
		g.LightInfluence = 1
		g.Parent = face
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(0.94, 0.8)
		l.Position = UDim2.fromScale(0.03, 0.1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = ink or Color3.fromRGB(255, 244, 214)
		l.Text = text
		l.Parent = g
	end
	return frame
end

-- Terrain paint. FillBlock also changed the height (it lifted roads and yards by two studs and buried the
-- plot fences), so the village slab is written voxel by voxel: material per column, height always GROUND.
local strips = {}
local function addStrip(x0, z0, x1, z1, w)
	table.insert(strips, { x0, z0, x1, z1, w / 2 })
end
local function onStrip(x, z)
	for _, s in strips do
		local dx, dz = s[3] - s[1], s[4] - s[2]
		local len2 = dx * dx + dz * dz
		local t = len2 > 0 and math.clamp(((x - s[1]) * dx + (z - s[2]) * dz) / len2, 0, 1) or 0
		local ex, ez = x - s[1] - dx * t, z - s[2] - dz * t
		-- a little wobble so the verge is not ruler straight
		local r = s[5] + math.noise(x / 17, z / 17, 3.3) * 1.6
		if ex * ex + ez * ez < r * r then
			return true
		end
	end
	return false
end

-- Layout -----------------------------------------------------------------------------------------

local PLOTS = {
	{ 150, -235 },
	{ 300, -130 },
	{ 320, 5 },
	{ 300, 105 },
	{ 160, 228 },
	{ -160, 228 },
	{ -320, 120 },
	{ -325, 0 },
	{ -300, -130 },
	{ -150, -235 },
}

-- Garden yard: 54 x 54 round the 34 x 34 bed (D23), half extent in studs.
local YARD = 27

local function riverZ(x)
	return 304 + 12 * math.sin(2 * math.pi * x / 320)
end

-- Kampung houses: x, z, yaw (door direction: 0 S, 90 E, 180 N, -90 W), trim, wall, yard kit, studs to the road.
local TRIM = {
	hijau = Color3.fromRGB(74, 124, 62),
	biru = Color3.fromRGB(52, 104, 150),
	kuning = Color3.fromRGB(214, 160, 58),
	merah = Color3.fromRGB(150, 58, 44),
	toska = Color3.fromRGB(58, 138, 128),
}
local WALL = {
	krem = Color3.fromRGB(240, 228, 200),
	putih = Color3.fromRGB(244, 242, 234),
	hijau = Color3.fromRGB(190, 214, 178),
	biru = Color3.fromRGB(178, 206, 220),
	kuning = Color3.fromRGB(240, 214, 150),
	merah = Color3.fromRGB(226, 178, 156),
}
local HOUSES = {
	-- along the north spine
	{ -36, -88, 90, "biru", "krem", "jemuran", 26 },
	{ 34, -86, -90, "kuning", "putih", "sumur", 24 },
	{ -38, -140, 90, "merah", "kuning", "kebun", 28 },
	{ 34, -140, -90, "hijau", "biru", "peti", 24 },
	-- inside the ring, north
	{ -132, -142, 180, "toska", "putih", "gerobak", 23 },
	{ 146, -138, 180, "merah", "krem", "jemuran", 27 },
	{ -176, -112, -135, "hijau", "kuning", "kebun", 24 },
	{ 180, -110, 135, "biru", "putih", "sumur", 24 },
	-- along the east-west road and the south ring
	{ -146, 32, 180, "kuning", "hijau", "peti", 23 },
	{ -192, 34, 180, "hijau", "krem", "jemuran", 25 },
	{ -168, 96, -45, "merah", "putih", "kebun", 34 },
	{ 152, 34, 180, "toska", "kuning", "gerobak", 25 },
	{ 198, 36, 180, "merah", "biru", "kebun", 27 },
	{ 166, 104, 45, "hijau", "putih", "peti", 30 },
	{ 36, 92, -90, "biru", "kuning", "jemuran", 26 },
	{ 104, 142, 0, "kuning", "krem", "sumur", 23 },
	-- outside the ring, between the plots
	{ -66, -206, 0, "kuning", "putih", "sumur", 27 },
	{ 66, -206, 0, "hijau", "merah", "gerobak", 27 },
	{ 272, -62, -90, "toska", "krem", "kebun", 37 },
	{ -274, -65, 90, "biru", "hijau", "gerobak", 39 },
	{ -272, 60, 90, "merah", "krem", "jemuran", 37 },
	{ 52, 212, 180, "biru", "putih", "peti", 33 },
	{ -52, 212, 180, "toska", "kuning", "sumur", 33 },
}

-- Steps ------------------------------------------------------------------------------------------

-- 1. Posts were built as Cylinder parts with their length on Y. A Roblox cylinder runs along X, so a
-- 10-stud lamp shaft drew as a 0.6-stud disc and its lamp floated. Swap the axes and turn the part upright.
function steps.cylinders()
	local n = 0
	local roots = { map, ServerStorage:FindFirstChild("ParkedLayout") }
	for _, root in roots do
		for _, p in root:GetDescendants() do
			if
				p:IsA("Part")
				and p.Shape == Enum.PartType.Cylinder
				and not p:GetAttribute("AxisFixed")
				and math.abs(p.Size.X - p.Size.Z) < 0.02 * p.Size.X
				and math.abs(p.Size.Y - p.Size.X) > 0.05 * p.Size.X
			then
				local s, cf = p.Size, p.CFrame
				p.Size = Vector3.new(s.Y, s.X, s.Z)
				p.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
				p:SetAttribute("AxisFixed", true)
				n += 1
			end
		end
	end
	return "cylinders stood up: " .. n
end

-- 2. Park the leftovers. Only what is listed stays in Village.
local KEEP = {
	LookDevSawahR8_sawah_r8 = true,
	LookDevBambooBridgeR10_bamboo_bridge_r10 = true,
	LookDevPlotsR8_plots_r8 = true,
	LookDevSoundsR8_sounds_r8 = true,
	LookDevSignpostsR10_signposts_r10 = true,
	LookDevRiverR8_river_r8 = true,
	LookDevRocksR9_rocks_r9 = true,
	-- the three working NPCs (NpcDress promotes them at play time)
	LookDevModelsNpcsR7_npcs_r7 = true,
	LookDevModelsNpcsR8_npcs_r8 = true,
}
function steps.park()
	local p = parkFolder()
	local n = 0
	for _, f in map.Village:GetChildren() do
		if not KEEP[f.Name] and f.Name ~= "Kampung" then
			f.Parent = p
			n += 1
		end
	end
	for _, name in { "Props", "Roads" } do
		local f = map:FindFirstChild(name)
		if f then
			f.Parent = p
			n += 1
		end
	end
	for _, name in { "ForestBelt", "VillageTrees", "TropicalBelt" } do
		local f = map.Nature:FindFirstChild(name)
		if f then
			f.Parent = p
			n += 1
		end
	end
	for _, h in { "Lahan_v3", "R5_gudang_as_polisi", "R5_warung_as_warung" } do
		local m = map.Hubs:FindFirstChild(h)
		if m then
			m.Parent = p
			n += 1
		end
	end
	local river = map.Village.LookDevRiverR8_river_r8
	for _, name in { "BankPlantModels_river_r8", "BankRocks_river_r8", "BridgeRails_river_r8", "BankVeg_river_r8" } do
		local f = river:FindFirstChild(name)
		if f then
			f.Parent = p
			n += 1
		end
	end
	for _, r in map.Village.LookDevRocksR9_rocks_r9:GetChildren() do
		local _, rs = r:GetBoundingBox()
		if not r.Name:find("river") or rs.Y > math.max(rs.X, rs.Z) * 1.2 then
			r.Parent = p
			n += 1
		end
	end
	-- loose grass blades that read as dark crosses over the terraces
	for _, d in map.Village.LookDevSawahR8_sawah_r8:GetDescendants() do
		if d:IsA("BasePart") and (d.Name:find("^Verge_") or d.Name:find("^SteppingStone")) then
			d.Parent = p
			n += 1
		end
	end
	local peti = workspace:FindFirstChild("peti_lemari")
	if peti then
		peti.Parent = p
	end
	return "parked " .. n
end

-- 3. Ground: lush grass, warm dirt roads painted into the terrain (part strips sank under the grass at
-- distance), dark soil in the plot yards, and the terrain sunk under the plaza and the market slab so
-- their paving never disappears.
function steps.ground()
	T:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(92, 140, 58))
	T:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(64, 112, 48))
	T:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(146, 106, 68))
	T:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(100, 62, 36))
	T:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(112, 116, 118))
	T:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(96, 104, 104))
	table.clear(strips)
	local ring = {
		{ 148, -172 },
		{ 228, -92 },
		{ 228, 92 },
		{ 148, 172 },
		{ -148, 172 },
		{ -228, 92 },
		{ -228, -92 },
		{ -148, -172 },
	}
	for i, a in ring do
		local b = ring[i % #ring + 1]
		addStrip(a[1], a[2], b[1], b[2], 14)
	end
	for _, r in
		{
			{ 0, -56, 0, -226, 16 },
			{ 0, 56, 0, 276, 16 },
			{ 56, 0, 228, 0, 14 },
			{ -56, 0, -228, 0, 14 },
			{ 80, -84, 80, 0, 13 },
			{ -80, -102, -80, 0, 13 },
			{ -82, 72, -82, 0, 14 },
			{ 104, 74, 104, 0, 13 },
			{ -142, -45, -110, -45, 12 },
			{ -110, -45, -110, 0, 12 },
			{ 46, 150, 46, 172, 10 },
		}
	do
		addStrip(r[1], r[2], r[3], r[4], r[5])
	end
	-- spokes: ring to each plot gate (the side facing the village centre)
	for _, p in PLOTS do
		local x, z = p[1], p[2]
		if math.abs(x) > math.abs(z) then
			local sx = math.sign(x)
			addStrip(sx * 228, z, x - sx * 24, z, 12)
			if math.abs(z) > 92 then
				addStrip(sx * 228, z, sx * 228, math.sign(z) * 88, 10)
			end
		else
			local sz = math.sign(z)
			addStrip(x, sz * 172, x, z - sz * 24, 12)
			if math.abs(x) > 148 then
				addStrip(x, sz * 172, math.sign(x) * 146, sz * 172, 10)
			end
		end
	end
	for _, h in HOUSES do
		local cf = CFrame.new(h[1], 0, h[2]) * CFrame.Angles(0, math.rad(h[3]), 0)
		local a, b = cf * Vector3.new(0, 0, 13), cf * Vector3.new(0, 0, h[7] + 2)
		addStrip(a.X, a.Z, b.X, b.Z, 9)
	end
	-- sunk pads: plaza, market slab, black-market slab
	local function sunk(x, z)
		return (math.abs(x) < 57 and math.abs(z) < 57)
			or (math.abs(x + 82) < 30 and math.abs(z - 101) < 26)
			or (math.abs(x + 60) < 12 and math.abs(z - 148) < 17)
	end
	local grass, dirt, soil, air = Enum.Material.Grass, Enum.Material.Ground, Enum.Material.Ground, Enum.Material.Air
	local C = 64
	for cx = -384, 384 - C, C do
		for cz = -296, 268 - 4, C do
			local dz = math.min(C, 268 - cz)
			local nx, nz = C / 4, dz / 4
			local mats, occ = {}, {}
			for i = 1, nx do
				mats[i], occ[i] = { {}, {}, {}, {} }, { {}, {}, {}, {} }
				for k = 1, nz do
					local x, z = cx + i * 4 - 2, cz + k * 4 - 2
					local mat = grass
					if onStrip(x, z) then
						mat = dirt
					end
					for _, p in PLOTS do
						if math.abs(x - p[1]) < YARD and math.abs(z - p[2]) < YARD then
							mat = soil
						end
					end
					local s = sunk(x, z)
					-- layers: -8..-4, -4..0, 0..4, 4..8. The drawn surface sits at cell floor + 2 + 4 * occupancy.
					mats[i][1][k], occ[i][1][k] = mat, 1
					mats[i][2][k], occ[i][2][k] = s and air or mat, s and 0 or (GROUND + 2) / 4
					mats[i][3][k], occ[i][3][k] = air, 0
					mats[i][4][k], occ[i][4][k] = air, 0
				end
			end
			T:WriteVoxels(Region3.new(Vector3.new(cx, -8, cz), Vector3.new(cx + C, 8, cz + dz)), 4, mats, occ)
		end
		task.wait()
	end
	-- the strip between the slab and the river banks: drop anything standing above the ground plane
	for cx = -384, 384 - C, C do
		local region = Region3.new(Vector3.new(cx, -8, 268), Vector3.new(cx + C, 4, 268 + 2 * C))
		local mats, occ = T:ReadVoxels(region, 4)
		for i = 1, C / 4 do
			for k = 1, 2 * C / 4 do
				if occ[i][3][k] > 0 then
					occ[i][3][k], mats[i][3][k] = 0, air
					occ[i][2][k] = (GROUND + 2) / 4
				end
				-- the old slab was half a cell thick here, which drew a trench along the joint
				if occ[i][2][k] > 0.5 and mats[i][2][k] ~= Enum.Material.Water then
					occ[i][1][k], mats[i][1][k] = 1, mats[i][2][k]
				end
			end
		end
		T:WriteVoxels(region, 4, mats, occ)
	end
	return "ground painted"
end

-- 3b. Yard fences: five 10.8-stud panels a side, the middle one left out on the village side as the gate.
function steps.yards()
	local old = map:FindFirstChild("PlotYards")
	if old and not old:GetAttribute("Yard54") then
		old.Parent = parkFolder()
	end
	local yards = fresh(map, "PlotYards")
	yards:SetAttribute("Yard54", true)
	local n = 0
	for i, p in PLOTS do
		local f = child(yards, "Yard_P" .. i)
		local eastWest = math.abs(p[1]) > math.abs(p[2])
		for _, side in { { 0, -1 }, { 0, 1 }, { 1, 0 }, { -1, 0 } } do
			local gate = eastWest and side[1] == -math.sign(p[1]) and side[1] ~= 0
				or not eastWest and side[2] == -math.sign(p[2]) and side[2] ~= 0
			for k = -2, 2 do
				if not (gate and k == 0) then
					local along = k * 10.8
					local x = p[1] + side[1] * YARD + math.abs(side[2]) * along
					local z = p[2] + side[2] * YARD + math.abs(side[1]) * along
					raiseFence(place(tpl("kit_fence_v2"), f, x, z, side[1] ~= 0 and 90 or 0))
					n += 1
				end
			end
		end
	end
	return "yard fence panels " .. n
end

-- 4. Mountains. The old horizon was a heap of rock spheres. This is one height field: rolling foothills,
-- a tall volcano north of the village behind the Balai Desa, a second to the north-east, a small one west.
local VOLCANOES = {
	{ x = -170, z = -1060, h = 430, r = 640, crater = 34, seed = 3 },
	{ x = 700, z = -940, h = 270, r = 520, crater = 24, seed = 11 },
	{ x = -980, z = -260, h = 210, r = 470, crater = 0, seed = 23 },
}
local INNER = { x = 384, z0 = -388, z1 = 392 }

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function volcanoAt(v, x, z)
	local dx, dz = x - v.x, z - v.z
	local r = math.sqrt(dx * dx + dz * dz)
	local wobble = 1 + 0.12 * math.noise(dx / 260, dz / 260, v.seed)
	local q = r / (v.r * wobble)
	if q >= 1 then
		return 0
	end
	local h = v.h * (1 - q) ^ 1.95
	-- gullies running down the cone
	local ang = math.atan2(dz, dx)
	local g = math.noise(math.cos(ang) * 5.5, math.sin(ang) * 5.5, v.seed + r / 900)
	h *= 1 + 0.42 * g * math.min(1, q * 4) * (1 - q)
	if v.crater > 0 and r < v.crater then
		h -= (1 - r / v.crater) * v.crater * 0.7
	end
	return math.max(0, h)
end

local function heightAt(x, z)
	local ox = math.max(0, math.abs(x) - INNER.x)
	local oz = z < 0 and math.max(0, INNER.z0 - z) or math.max(0, z - INNER.z1)
	local d = math.sqrt(ox * ox + oz * oz)
	-- the terraces' top step meets the hills at about y 13
	local shelf = 0
	if z < -340 then
		shelf = 12 * smooth((430 - math.abs(x)) / 90) * smooth(1 - oz / 200)
	end
	local ramp = smooth(d / 330)
	local n = 0.5 + 0.5 * math.noise(x / 210, z / 210, 7.3)
	local n2 = 0.5 + 0.5 * math.noise(x / 85, z / 85, 1.7)
	local ridge = 1 - math.abs(math.noise(x / 330, z / 330, 4.4)) * 2
	local amp = z > 0 and 74 or 96
	local h = GROUND + shelf + ramp * (10 + amp * (0.62 * n * math.max(0, ridge) + 0.3 * n + 0.14 * n2))
	h += math.min(1, d / 60) * 3 * n2
	local top = 0
	for _, v in VOLCANOES do
		top = math.max(top, volcanoAt(v, x, z) * smooth(d / 90))
	end
	-- soft maximum keeps the foot of a cone from creasing into the hills
	local k = 26
	h = math.max(h, top) + math.max(0, k - math.abs(h - top)) ^ 2 / (4 * k) * math.min(1, top / 20)
	-- the river valley runs out between the hills
	local rd = math.abs(z - riverZ(x))
	if math.abs(x) > INNER.x - 40 then
		h = math.min(h, -9 + math.max(0, rd - 12) * 0.62)
	end
	-- the far rim falls away so no wall shows
	local rim = math.max(math.abs(x) - 1180, z - 1010, -1500 - z)
	if rim > 0 then
		h -= rim * 1.1
	end
	return h
end
Tool.heightAt = heightAt

function steps.mountains(x0, x1)
	local C = 64
	x0, x1 = x0 or -1280, x1 or 1280
	local n = 0
	for cx = x0, x1 - C, C do
		for cz = -1600, 1216 - C, C do
			local insideX = cx >= -INNER.x and cx + C <= INNER.x
			local insideZ = cz >= INNER.z0 - 0 and cz + C <= INNER.z1
			if not (insideX and insideZ) then
				T:FillRegion(
					Region3.new(Vector3.new(cx, -40, cz), Vector3.new(cx + C, 472, cz + C)),
					4,
					Enum.Material.Air
				)
			end
		end
		task.wait()
	end
	for cx = x0, x1 - C, C do
		for cz = -1600, 1216 - C, C do
			local insideX = cx >= -INNER.x and cx + C <= INNER.x
			local insideZ = cz >= INNER.z0 and cz + C <= INNER.z1
			if insideX and insideZ then
				continue
			end
			local N = C / 4
			local hs, top = {}, -40
			for i = 1, N do
				hs[i] = {}
				for k = 1, N do
					local h = heightAt(cx + i * 4 - 2, cz + k * 4 - 2)
					hs[i][k] = h
					top = math.max(top, h)
				end
			end
			if top <= -36 then
				continue
			end
			local y0 = -40
			local ny = math.max(12, math.ceil((top - y0) / 4) + 1)
			local mats, occ = {}, {}
			for i = 1, N do
				mats[i], occ[i] = {}, {}
				for j = 1, ny do
					mats[i][j], occ[i][j] = {}, {}
				end
				for k = 1, N do
					local h = hs[i][k]
					local hx = hs[math.min(N, i + 1)][k] - hs[math.max(1, i - 1)][k]
					local hz = hs[i][math.min(N, k + 1)] - hs[i][math.max(1, k - 1)]
					local slope = math.sqrt(hx * hx + hz * hz) / 8
					local wx, wz = cx + i * 4 - 2, cz + k * 4 - 2
					local patch = math.noise(wx / 60, wz / 60, 9.1)
					local mat = Enum.Material.Grass
					if h > 14 and patch > -0.15 then
						mat = Enum.Material.LeafyGrass
					end
					if h > 235 + patch * 60 then
						mat = Enum.Material.Rock
					elseif h > 175 + patch * 60 then
						mat = slope > 0.8 and Enum.Material.Rock or Enum.Material.LeafyGrass
					elseif slope > 1.5 then
						mat = Enum.Material.Rock
					end
					local wet = math.abs(wz - riverZ(wx)) < 34
					if wet and h < -0.5 then
						mat = Enum.Material.Sand
					end
					for j = 1, ny do
						local yb = y0 + (j - 1) * 4
						local o = math.clamp((h - 2 - yb) / 4, 0, 1)
						if o > 0 then
							mats[i][j][k], occ[i][j][k] = mat, math.max(o, 0.02)
						elseif wet and yb < -4 then
							mats[i][j][k], occ[i][j][k] = Enum.Material.Water, yb == -8 and 0.875 or 1
						else
							mats[i][j][k], occ[i][j][k] = Enum.Material.Air, 0
						end
					end
				end
			end
			T:WriteVoxels(Region3.new(Vector3.new(cx, y0, cz), Vector3.new(cx + C, y0 + ny * 4, cz + C)), 4, mats, occ)
			n += 1
			if n % 6 == 0 then
				task.wait()
			end
		end
	end
	return "mountain chunks " .. n
end

-- 5. Hubs without a proper building: the police post and the warung become village houses with their own
-- colours, sign and front; the other hubs get their name boards.
local function house(parent, x, z, yaw, scale, trim, wall, name)
	local m = tpl("rumah_desa_as_balai"):Clone()
	m:ScaleTo(scale)
	m:PivotTo(CFrame.new(x, GROUND - 0.05, z) * CFrame.Angles(0, math.rad(yaw), 0))
	m:SetAttribute("MapHub", nil)
	m:SetAttribute("LayoutScaled", nil)
	m.Name = name
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") then
			d.Anchored = true
			if d.Name == "RumahDesa_Hijau" and trim then
				d.TextureID = ""
				d.Material = Enum.Material.Wood
				d.Color = trim
			elseif d.Name == "RumahDesa_Plester" and wall then
				d.TextureID = ""
				d.Material = Enum.Material.Plaster
				d.Color = wall
			end
		end
	end
	m.Parent = parent
	return m, m:GetPivot()
end

local function stall(parent, id, x, z, yaw)
	local g = Instance.new("Model")
	g.Name = "Lapak_" .. id
	for _, d in map.Hubs.pasar_diorama:GetDescendants() do
		if d:IsA("MeshPart") and d.Name:find("Stall_" .. id .. "_", 1, true) then
			d:Clone().Parent = g
		end
	end
	return place(g, parent, x, z, yaw)
end

local function flagpole(parent, x, z)
	post(parent, "Tiang", x, z, GROUND, 18, 0.35, Enum.Material.Metal, Color3.fromRGB(225, 225, 225))
	part(
		parent,
		"Umpak",
		Vector3.new(2.4, 0.8, 2.4),
		CFrame.new(x, GROUND + 0.4, z),
		Enum.Material.Concrete,
		Color3.fromRGB(200, 196, 186)
	)
	part(
		parent,
		"Merah",
		Vector3.new(4.2, 1.4, 0.12),
		CFrame.new(x + 2.25, GROUND + 17.1, z),
		Enum.Material.SmoothPlastic,
		Color3.fromRGB(206, 32, 38)
	)
	part(
		parent,
		"Putih",
		Vector3.new(4.2, 1.4, 0.12),
		CFrame.new(x + 2.25, GROUND + 15.7, z),
		Enum.Material.SmoothPlastic,
		Color3.fromRGB(245, 245, 245)
	)
end

function steps.hubs()
	local k = fresh(map, "KampungHubs")
	-- Kantor polisi
	local pol = child(k, "Polsek", "Model")
	house(pol, -80, -121, 0, 1.25, Color3.fromRGB(38, 66, 112), Color3.fromRGB(236, 238, 240), "KantorPolisi")
	board(
		pol,
		"POLSEK DESA",
		CFrame.new(-80, 12.4, -103.2) * CFrame.Angles(0, math.rad(180), 0),
		13,
		1.9,
		Color3.fromRGB(38, 66, 112)
	)
	flagpole(pol, -97, -98)
	-- Warung
	local war = child(k, "Warung", "Model")
	house(war, 104, 98, 180, 1.05, TRIM.toska, WALL.kuning, "RumahWarung")
	stall(war, "L1", 99.6, 76.5, -90)
	stall(war, "L2", 108.4, 76.5, -90)
	board(war, "WARUNG BU TINI", CFrame.new(104, 10.6, 71.6), 12, 1.7, Color3.fromRGB(170, 54, 40))
	post(war, "TiangPapan", 97.5, 71.9, GROUND, 10.4, 0.35, Enum.Material.Wood, Color3.fromRGB(92, 60, 36))
	post(war, "TiangPapan", 110.5, 71.9, GROUND, 10.4, 0.35, Enum.Material.Wood, Color3.fromRGB(92, 60, 36))
	place(tpl("prop_barrel_v2"), war, 91.4, 80.5, 0, 3)
	place(tpl("prop_crate_v2"), war, 117, 80, 12, 2.4)
	place(tpl("prop_crate_v2"), war, 117.1, 80, -8, 2.2, GROUND + 2.4)
	place(tpl("prop_karung_v2"), war, 120.5, 80.5, 30, 1.7)
	-- Musala: green and white, a small dome on the ridge and a loudspeaker pole
	local mus = child(k, "Musala", "Model")
	house(mus, 46, 134, 0, 1.0, Color3.fromRGB(40, 122, 82), Color3.fromRGB(246, 246, 240), "RumahMusala")
	part(
		mus,
		"LeherKubah",
		Vector3.new(1.4, 5.2, 5.2),
		CFrame.new(46, 21.4, 130.6) * CFrame.Angles(0, 0, math.rad(90)),
		Enum.Material.Concrete,
		Color3.fromRGB(244, 242, 232),
		{ Shape = Enum.PartType.Cylinder }
	)
	part(
		mus,
		"Kubah",
		Vector3.new(6, 6, 6),
		CFrame.new(46, 23, 130.6),
		Enum.Material.SmoothPlastic,
		Color3.fromRGB(40, 132, 88),
		{ Shape = Enum.PartType.Ball }
	)
	post(mus, "Tiang", 46, 130.6, 25.6, 2.2, 0.25, Enum.Material.Metal, Color3.fromRGB(226, 190, 84))
	board(
		mus,
		"MUSALA AL-IKHLAS",
		CFrame.new(46, 9.8, 148.2) * CFrame.Angles(0, math.rad(180), 0),
		10.5,
		1.4,
		Color3.fromRGB(40, 122, 82)
	)
	post(mus, "TiangToa", 61, 141, GROUND, 17, 0.4, Enum.Material.Metal, Color3.fromRGB(190, 194, 196))
	for _, a in { 35, 145 } do
		part(
			mus,
			"Toa",
			Vector3.new(1.8, 1.5, 1.5),
			CFrame.new(61, 16.6, 141) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(1, 0, 0),
			Enum.Material.SmoothPlastic,
			Color3.fromRGB(232, 232, 228),
			{ Shape = Enum.PartType.Cylinder }
		)
	end
	-- the black market's blind outer wall gets bananas and scrap against it
	for _, q in { { -41.5, 137, 20, 11 }, { -42, 150, 140, 9 }, { -78.5, 141, 70, 10 } } do
		place(tpl("R9_tree_pisang_74"), k, q[1], q[2], q[3], q[4])
	end
	place(tpl("prop_barrel_v2"), k, -43.5, 144, 0, 3)
	place(tpl("prop_crate_v2"), k, -43.6, 158, 10, 2.4)
	place(tpl("prop_crate_v2"), k, -43.6, 161, -6, 2)
	-- Name boards on the hubs that had a blank one or none
	board(
		k,
		"BALAI DESA",
		CFrame.new(0, 17.4, -221.6) * CFrame.Angles(0, math.rad(180), 0),
		16,
		2.4,
		Color3.fromRGB(74, 104, 52)
	)
	board(k, "POS RONDA", CFrame.new(-158.5, 19.9, -45) * CFrame.Angles(0, math.rad(-90), 0), 17.4, 3.1)
	board(k, "PASAR DESA", CFrame.new(-82, 14.2, 71.6), 15, 2.4, Color3.fromRGB(170, 54, 40))
	post(k, "TiangPapan", -90.4, 72, GROUND, 15.4, 0.5, Enum.Material.Wood, Color3.fromRGB(92, 60, 36))
	post(k, "TiangPapan", -73.6, 72, GROUND, 15.4, 0.5, Enum.Material.Wood, Color3.fromRGB(92, 60, 36))
	flagpole(k, 20, -214)
	-- the ALUN-ALUN letters read from the spawn side
	for _, d in map.Hubs.alun_alun_area:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "AA_SignLetters" and not d:GetAttribute("Turned") then
			d.CFrame *= CFrame.Angles(0, math.rad(180), 0)
			d:SetAttribute("Turned", true)
		end
	end
	return "hubs ok"
end

-- 6. Houses with one yard kit each, everything square to the house and close to a wall or the fence.
local KITS = {
	jemuran = function(at, y)
		at(tpl("R5_jemuran"), -20, -3, 90, 6.4)
		at(tpl("R9_tree_pisang_74"), -18, -14, 40, 10)
		at(tpl("prop_barrel_v2"), 16, -6, 0, 2.8)
		at(tpl("prop_crate_v2"), 16.2, -2.6, 8, 2.2)
	end,
	sumur = function(at, y)
		at(tpl("prop_sumur_v2"), 20, -4, 0, 7.4)
		at(tpl("prop_barrel_v2"), 16, 2, 0, 2.6)
		at(tpl("r4_kelapa"), -19, -13, 20, 30)
	end,
	kebun = function(at, y)
		at(tpl("Env_Banyan"), 20, -14, 70, 17)
		at(tpl("R9_tree_pisang_74"), -18, -12, 0, 11)
		at(tpl("R9_tree_pisang_74"), -20, -4, 130, 8.5)
		at(tpl("prop_karung_v2"), 16, -4, 90, 1.7)
	end,
	peti = function(at, y)
		at(tpl("r4_kelapa"), 19, -14, 100, 27)
		at(tpl("prop_crate_v2"), -16, -5, 0, 2.4)
		at(tpl("prop_crate_v2"), -16, -2, 14, 2)
		at(tpl("prop_karung_v2"), 16, -4, 90, 1.7)
	end,
	gerobak = function(at, y)
		at(tpl("prop_gerobak_v2"), -19, 4, 0, 6.6)
		at(tpl("R9_tree_pisang_74"), 19, -13, 60, 11)
		at(tpl("prop_karung_v2"), -16, -5, 90, 1.7)
		at(tpl("prop_barrel_v2"), -16, -9, 0, 2.8)
	end,
}

function steps.houses()
	local k = fresh(map, "Kampung")
	for i, h in HOUSES do
		local g = child(k, "Rumah_" .. i, "Model")
		local _, cf = house(g, h[1], h[2], h[3], 1.1, TRIM[h[4]], WALL[h[5]], "RumahDesa")
		local function at(src, lx, lz, yaw, height)
			local p = cf * Vector3.new(lx, 0, lz)
			return place(src, g, p.X, p.Z, h[3] + yaw, height)
		end
		KITS[h[6]](at)
		-- front fence, one panel each side of the path
		raiseFence(at(tpl("kit_fence_v2"), -10.6, 19.5, 0))
		raiseFence(at(tpl("kit_fence_v2"), 10.6, 19.5, 0))
		if i % 6 == 0 then
			task.wait()
		end
	end
	-- one working corner at the back of every plot yard: barrel, crates and sacks by the fence, a banana opposite
	for i, p in PLOTS do
		local g = child(k, "Kebun_" .. i, "Model")
		local side = math.abs(p[1]) > math.abs(p[2])
		local ox, oz = side and math.sign(p[1]) or 0, side and 0 or math.sign(p[2])
		local function at(src, back, across, yaw, h, y)
			return place(src, g, p[1] + ox * back + oz * across, p[2] + oz * back + ox * across, yaw, h, y)
		end
		at(tpl("prop_barrel_v2"), 24.2, 20, 0, 3)
		at(tpl("prop_crate_v2"), 24.2, 23.8, 6, 2.4)
		at(tpl("prop_crate_v2"), 24.1, 23.8, -10, 2, GROUND + 2.4)
		at(tpl("prop_karung_v2"), 20.4, 24, side and 90 or 0, 1.7)
		at(tpl("R9_tree_pisang_74"), 23.4, -22.6, i * 40, 9)
	end
	return "houses " .. #HOUSES
end

-- 7. Street furniture on a rhythm: lamps on alternating sides of the main roads, torches at plot gates,
-- the gapura at the bridge, two bale to sit in, a proper football field.
local function lampPost(parent, x, z, yaw)
	local m = Instance.new("Model")
	m.Name = "LampuJalan"
	local dark = Color3.fromRGB(46, 62, 56)
	post(m, "Umpak", 0, 0, 0, 0.9, 1.5, Enum.Material.Concrete, Color3.fromRGB(188, 184, 174))
	post(m, "Tiang", 0, 0, 0.9, 10.6, 0.45, Enum.Material.Metal, dark)
	part(m, "Lengan", Vector3.new(2.6, 0.28, 0.28), CFrame.new(1.15, 11.2, 0), Enum.Material.Metal, dark)
	post(m, "Topi", 2.3, 0, 10.7, 0.35, 1.9, Enum.Material.Metal, dark)
	part(
		m,
		"Bohlam",
		Vector3.new(1, 1, 1),
		CFrame.new(2.3, 10.5, 0),
		Enum.Material.Neon,
		Color3.fromRGB(255, 226, 158),
		{ Shape = Enum.PartType.Ball }
	)
	m.WorldPivot = CFrame.new()
	m:PivotTo(CFrame.new(x, GROUND - 0.1, z) * CFrame.Angles(0, math.rad(yaw), 0))
	m.Parent = parent
	return m
end

function steps.street()
	local k = fresh(map, "Jalanan")
	local torch = tpl("StreetFurn_obor_12")
	local n = 0
	for i, z in { -76, -112, -148, 76, 112, 148, 196, 236 } do
		lampPost(k, (i % 2 == 0 and 1 or -1) * 11.5, z, i % 2 == 0 and 180 or 0)
		n += 1
	end
	for i, x in { 76, 126, 174, 214, -96, -128, -176, -214 } do
		lampPost(k, x, (i % 2 == 0 and 1 or -1) * 10.5, i % 2 == 0 and 90 or -90)
		n += 1
	end
	for _, p in
		{
			{ 148, -160 },
			{ 214, -90 },
			{ 214, 90 },
			{ 148, 160 },
			{ -148, 160 },
			{ -214, 90 },
			{ -214, -90 },
			{ -148, -160 },
		}
	do
		lampPost(k, p[1], p[2], math.deg(math.atan2(-p[2], p[1])))
		n += 1
	end
	for _, p in PLOTS do
		local x, z = p[1], p[2]
		for _, s in { -10.8, 10.8 } do
			if math.abs(x) > math.abs(z) then
				place(torch, k, x - math.sign(x) * YARD, z + s, 90, 5.6)
			else
				place(torch, k, x + s, z - math.sign(z) * YARD, 0, 5.6)
			end
		end
	end
	place(tpl("StreetFurn_gapura_01"), k, 0, 262, 0)
	for _, side in { -0.75, 0.75 } do
		board(k, "SELAMAT DATANG", CFrame.new(0, 15.7, 262 + side), 15, 1.5, Color3.fromRGB(170, 54, 40))
	end
	place(tpl("StreetFurn_bale_01"), k, 208, -42, -90)
	place(tpl("StreetFurn_bale_01"), k, -36, 266, 180)
	-- lapangan bola 64 x 40, long side east-west
	local cx, cz, w, d = 158, -46, 64, 40
	local white = Color3.fromRGB(240, 240, 236)
	local field = child(k, "Lapangan", "Model")
	local function line(x, z, sx, sz)
		part(
			field,
			"Garis",
			Vector3.new(sx, 0.12, sz),
			CFrame.new(cx + x, GROUND + 0.05, cz + z),
			Enum.Material.Sand,
			white,
			{ CanCollide = false }
		)
	end
	line(0, -d / 2, w, 0.5)
	line(0, d / 2, w, 0.5)
	line(-w / 2, 0, 0.5, d)
	line(w / 2, 0, 0.5, d)
	line(0, 0, 0.5, d)
	for s = -1, 1, 2 do
		line(s * (w / 2 - 9), 0, 0.5, 18)
		line(s * (w / 2 - 4.5), -9, 9, 0.5)
		line(s * (w / 2 - 4.5), 9, 9, 0.5)
		local gx = cx + s * w / 2
		post(field, "Tiang", gx, cz - 6, GROUND, 6.4, 0.45, Enum.Material.Wood, white)
		post(field, "Tiang", gx, cz + 6, GROUND, 6.4, 0.45, Enum.Material.Wood, white)
		part(
			field,
			"Mistar",
			Vector3.new(12.45, 0.45, 0.45),
			CFrame.new(gx, GROUND + 6.4, cz) * CFrame.Angles(0, math.rad(90), 0),
			Enum.Material.Wood,
			white,
			{ Shape = Enum.PartType.Cylinder }
		)
	end
	part(
		field,
		"Bola",
		Vector3.new(1.4, 1.4, 1.4),
		CFrame.new(cx + 6, GROUND + 0.75, cz - 3),
		Enum.Material.Leather,
		Color3.fromRGB(235, 230, 220),
		{ Shape = Enum.PartType.Ball }
	)
	-- signposts: every plate points at the place it names
	local target = {
		Pasar = { -82, 102 },
		["Balai Desa"] = { 0, -246 },
		Sungai = { 0, 304 },
		Sawah = { 0, -345 },
		Warung = { 104, 84 },
	}
	local posts, plates, tips = {}, {}, {}
	for _, p in map.Village.LookDevSignpostsR10_signposts_r10:GetChildren() do
		if p.Name:find("SteelPole") then
			table.insert(posts, p)
		elseif p.Name:find("_Tip") then
			table.insert(tips, p)
		elseif p.Name:find("SignPlate") then
			table.insert(plates, p)
		end
	end
	for _, pl in plates do
		local pole
		for _, q in posts do
			if not pole or (q.Position - pl.Position).Magnitude < (pole.Position - pl.Position).Magnitude then
				pole = q
			end
		end
		local tip
		for _, q in tips do
			if
				math.abs(q.Position.Y - pl.Position.Y) < 0.3
				and (Vector3.new(q.Position.X, 0, q.Position.Z) - Vector3.new(pole.Position.X, 0, pole.Position.Z)).Magnitude
					< 8
			then
				tip = q
			end
		end
		local text
		for _, l in pl:GetDescendants() do
			if l:IsA("TextLabel") then
				if l.Text == "Kampung" then
					l.Text = "Warung"
				end
				text = l.Text
			end
		end
		local to = target[text]
		if to then
			local base = Vector3.new(pole.Position.X, pl.Position.Y, pole.Position.Z)
			local dir = (Vector3.new(to[1], base.Y, to[2]) - base).Unit
			local side = dir:Cross(Vector3.yAxis)
			pl.CFrame = CFrame.fromMatrix(base + dir * 2.3 + side * 0.45, dir, Vector3.yAxis)
			if tip then
				tip.CFrame = CFrame.fromMatrix(base + dir * 4.8 + side * 0.45, dir, Vector3.yAxis)
					* CFrame.Angles(0, 0, math.rad(45))
			end
		end
	end
	return "lamps " .. n
end

-- Ripe-crop meshes for the server (src/server/Farm/CropModels): the sawah's rice plant.
function steps.crops()
	local folder = fresh(ServerStorage, "CropModels")
	for _, d in map.Village.LookDevSawahR8_sawah_r8:GetDescendants() do
		if d:IsA("MeshPart") and d.Name:find("rice") then
			local c = d:Clone()
			c.Name = "padi"
			c.CFrame = CFrame.new()
			c.Size *= 2.9 / c.Size.Y
			c.Parent = folder
			return "crop models: padi " .. tostring(c.Size)
		end
	end
	return "crop models: rice mesh missing"
end

-- 8. People: the working three stay put; the rest get one spot with a reason to be there.
function steps.people()
	local r7, r8 = map.Village.LookDevModelsNpcsR7_npcs_r7, map.Village.LookDevModelsNpcsR8_npcs_r8
	local function stand(m, x, z, yaw, y)
		if not m then
			return
		end
		m:PivotTo(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0))
		local lo = math.huge
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
				if p.Transparency < 1 and not p:FindFirstAncestorWhichIsA("Accessory") then
					local r = p.CFrame.Rotation
					local e = (
						math.abs(r.UpVector.Y) * p.Size.Y
						+ math.abs(r.RightVector.Y) * p.Size.X
						+ math.abs(r.LookVector.Y) * p.Size.Z
					) / 2
					lo = math.min(lo, p.Position.Y - e)
				end
			end
		end
		m:PivotTo(m:GetPivot() + Vector3.new(0, (y or GROUND) - lo, 0))
	end
	-- yaw 0 looks north (-Z), 180 south
	stand(r8:FindFirstChild("R8_ibu_warung"), 104, 80, 0)
	stand(r7:FindFirstChild("R7_pedagang"), -83, 77, 0, 1.25)
	stand(r8:FindFirstChild("R8_bapak_ojek"), -28, 262, -30)
	stand(r8:FindFirstChild("R8_anak_anak"), 152, -44, -90)
	stand(r7:FindFirstChild("R7_petani"), 128, -192, 0)
	stand(r7:FindFirstChild("R7_petani_wanita"), -24, -96, -60)
	return "people placed"
end

-- 9. Trees: kelapa, beringin and pisang only. A belt of groves at the foot of the hills, the twin
-- beringin of the alun-alun, and clumps on the grass between houses.
local function blockedAt(x, z, r)
	if math.abs(z - riverZ(x)) < 24 + r then
		return true
	end
	if z < -296 and z > -392 and math.abs(x) < 352 then
		return true
	end
	for _, p in PLOTS do
		if math.abs(x - p[1]) < YARD + 5 + r and math.abs(z - p[2]) < YARD + 5 + r then
			return true
		end
	end
	for _, h in HOUSES do
		if (Vector2.new(x, z) - Vector2.new(h[1], h[2])).Magnitude < 27 + r then
			return true
		end
	end
	local rects = {
		{ 0, 0, 66, 66 },
		{ -82, 110, 42, 62 },
		{ 104, 88, 26, 26 },
		{ -80, -114, 28, 26 },
		{ 80, -112, 32, 32 },
		{ -165, -45, 28, 22 },
		{ 0, -246, 30, 32 },
		{ 46, 140, 16, 16 },
		{ 158, -46, 42, 28 },
		{ 0, 0, 14, 300 },
		{ 0, 0, 236, 13 },
		{ 0, 262, 60, 16 },
		{ 208, -42, 10, 10 },
		{ 300, 246, 40, 28 },
		{ 80, -48, 9, 48 },
		{ -80, -48, 9, 48 },
		{ -82, 38, 9, 40 },
		{ 104, 38, 9, 40 },
		{ -116, -26, 30, 24 },
	}
	for _, q in rects do
		if math.abs(x - q[1]) < q[3] + r and math.abs(z - q[2]) < q[4] + r then
			return true
		end
	end
	-- the ring road
	local ax, az = math.abs(x), math.abs(z)
	local ring = math.max(ax - 228, az - 172, (ax + az - 320) / math.sqrt(2))
	if math.abs(ring) < 11 + r then
		return true
	end
	-- plot spokes
	for _, p in PLOTS do
		if math.abs(p[1]) > math.abs(p[2]) then
			if math.abs(z - p[2]) < 8 + r and x * p[1] > 0 and ax > 220 and ax < math.abs(p[1]) then
				return true
			end
		elseif math.abs(x - p[1]) < 8 + r and z * p[2] > 0 and az > 165 and az < math.abs(p[2]) then
			return true
		end
	end
	return false
end

local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { T }

local function surface(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 700, z), Vector3.new(0, -900, 0), terrainOnly)
	if not hit or hit.Material == Enum.Material.Water then
		return nil
	end
	return hit.Position.Y, hit.Normal.Y
end

function steps.trees()
	local k = fresh(map.Nature, "Trees")
	local rng = Random.new(20261223)
	local kelapa, beringin, pisang = tpl("r4_kelapa"), tpl("Env_Banyan"), tpl("R9_tree_pisang_74")
	local cells, count = {}, { 0, 0, 0 }
	local function near(x, z, r)
		for i = math.floor((x - r) / 20), math.floor((x + r) / 20) do
			for j = math.floor((z - r) / 20), math.floor((z + r) / 20) do
				for _, p in cells[i .. "," .. j] or {} do
					if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < r * r then
						return true
					end
				end
			end
		end
		return false
	end
	local function add(kind, x, z)
		local y, ny = surface(x, z)
		if not y or ny < 0.72 then
			return false
		end
		local src = ({ kelapa, beringin, pisang })[kind]
		local h = kind == 1 and rng:NextNumber(26, 38) or kind == 2 and rng:NextNumber(20, 30) or rng:NextNumber(9, 13)
		place(src, k, x, z, rng:NextNumber(0, 360), h, y - 0.5)
		local key = math.floor(x / 20) .. "," .. math.floor(z / 20)
		cells[key] = cells[key] or {}
		table.insert(cells[key], { x, z })
		count[kind] += 1
		if (count[1] + count[2] + count[3]) % 25 == 0 then
			task.wait()
		end
		return true
	end
	-- alun-alun twins
	place(beringin, k, -33, -33, 30, 26, 0.75)
	place(beringin, k, 33, -33, 200, 26, 0.75)
	-- the belt: dense where the noise is high, open in between
	local tries = 0
	while count[1] + count[2] + count[3] < 330 and tries < 9000 do
		tries += 1
		local x, z = rng:NextNumber(-640, 640), rng:NextNumber(-620, 600)
		local out = math.max(math.abs(x) - 372, math.abs(z) - 292)
		if out > 0 and math.noise(x / 90, z / 90, 5.5) > -0.12 and not near(x, z, 15) and not blockedAt(x, z, 5) then
			add(rng:NextNumber() < 0.42 and 1 or 2, x, z)
		end
	end
	-- village clumps: one tall tree with a banana or two at its foot
	tries = 0
	local clumps = 0
	while clumps < 40 and tries < 6000 do
		tries += 1
		local x, z = rng:NextNumber(-366, 366), rng:NextNumber(-288, 276)
		if not near(x, z, 26) and not blockedAt(x, z, 8) then
			if add(rng:NextNumber() < 0.8 and 1 or 2, x, z) then
				clumps += 1
				for _ = 1, rng:NextInteger(0, 2) do
					local a = rng:NextNumber(0, 2 * math.pi)
					local bx, bz = x + math.cos(a) * 9, z + math.sin(a) * 9
					if not blockedAt(bx, bz, 4) and not near(bx, bz, 7) then
						add(3, bx, bz)
					end
				end
			end
		end
	end
	return string.format("trees: kelapa %d beringin %d pisang %d clumps %d", count[1], count[2], count[3], clumps)
end

-- 10. River banks: uneven groups of kelapa and pisang instead of ruler-straight rows.
function steps.river()
	local k = fresh(map.Nature, "RiverBank")
	local rng = Random.new(304)
	local n = 0
	for x = -360, 360, 19 do
		for _, side in { -1, 1 } do
			local px = x + rng:NextNumber(-7, 7)
			local pz = riverZ(px) + side * rng:NextNumber(25, 34)
			if math.abs(px) > 20 and rng:NextNumber() < 0.5 and not (side < 0 and px < -20 and px > -54) then
				local y = surface(px, pz)
				if y and y > -1.5 then
					local tall = rng:NextNumber() < 0.45
					place(
						tall and tpl("r4_kelapa") or tpl("R9_tree_pisang_74"),
						k,
						px,
						pz,
						rng:NextNumber(0, 360),
						tall and rng:NextNumber(24, 34) or rng:NextNumber(8, 12),
						y - 0.5
					)
					n += 1
				end
			end
		end
	end
	return "bank plants " .. n
end

return Tool
