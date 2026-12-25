-- The lobby in the upper loop of the ring road, across the street from the market's front (D32, D40), built in Edit from the
-- models of assets/lobby. See lobby_tool.py for how to load it.
--   import()   the uploaded file -> templates in ServerStorage.LobbySet
--   build()    ground, pond, stands, models, lamps, villagers -> Workspace.JuraganMap.Lobby (safe to run again)
--   undo()     puts back the terrain and the things build() took away
-- Studs; x east, z south. A yaw is the direction a front faces: 0 south, 90 east.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Data = require(script.Parent and script.Parent:FindFirstChild("LobbyData") or ServerStorage.LobbyTool.LobbyData)

local L = {}

L.ASSET = 82553059142820
local GROUND = 0.5
local M = Enum.Material
local EARTH = M.Ground -- the village's own bare earth, where people stand about
local PATH = M.Sand
local HALF = CFrame.Angles(0, math.pi, 0)

local SCREEN = Vector3.new(70, 0, -203)
local HUB = Vector3.new(70, 0, -213) -- middle of the curved rows
local POND = { x = 88, z = -84, rx = 36, rz = 26 }
local TREE = Vector3.new(0, 0, -128)
local PEN = { x0 = -84, x1 = -60, z0 = -202, z1 = -186 }
local FIRE = Vector3.new(40, 0, -104)
local BOUNDS = { -124, 136, -228, -28 } -- x and z of everything inside the loop

local function rad(d)
	return math.rad(d)
end

-- Models ------------------------------------------------------------------------------------------------------------
-- { model, x, z, yaw, y over the ground, scale }
-- Kept calm on purpose (#39): from the gate the banyan, the food and the screen are in view with nothing in between, and small
-- things stand together in four places: food, fire, games, ojek. Before adding something here, take something away.
local PLACES = {
	{ "lapak_rumbia", -62, -142, 58, 0, 1.2 },
	{ "warkop", -78, -108, 78, 0, 1.2 },
	{ "angkringan", -38, -72, 100 },
	{ "beringin_lobby", TREE.X, TREE.Z, 28 },
	{ "dek_beringin", TREE.X, TREE.Z, 0 },
	{ "layar_tancap", SCREEN.X, SCREEN.Z, 0, 3 },
	{ "proyektor", 59, -158, 0 },
	{ "tikar_besar", 70, -188, 0 },
	{ "gapura_lobby", 0, -40, 0 },
	{ "pos_ojek", 34, -43, 0 },
	{ "panjat_pinang", -74, -78, 15 },
	{ "karung_lomba", -64, -84, 30 },
	{ "gasing", -64, -72, 20 },
	{ "api_unggun", FIRE.X, FIRE.Z, 0 },
	{ "kerbau", -68, -196, 118 },
	{ "kerbau", -76, -191, -70 },
	{ "palung", -66, -189, 5 },
	{ "dermaga", 62, -83, 0, -0.7 },
	{ "dermaga", 74, -83, 0, -0.7 },
	{ "dermaga", 86, -83, 0, -0.7 },
	{ "pagar_dermaga", 62, -85.3, 0, 1.1 },
	{ "pagar_dermaga", 62, -80.7, 0, 1.1 },
	{ "pagar_dermaga", 86, -85.3, 0, 1.1 },
	{ "pagar_dermaga", 74, -80.7, 0, 1.1 },
	{ "rakit", 71, -71, 20, -0.65 },
	{ "rakit", 99, -96, -35, -0.65 },
	{ "teratai", 65, -93, 0, -0.62 },
	{ "teratai", 109, -77, 70, -0.62 },
	{ "koi", 80, -76, 30, -0.85 },
	{ "koi", 64, -77, 140, -0.85 },
	{ "koi", 90, -93, 250, -0.85 },
	{ "koi", 104, -86, 80, -0.85 },
}

-- Models the village has already (ServerStorage.VillageSet)
local BORROWED = {
	{ "saung", 74, -92.4, 0, -0.7 },
	{ "saung", 97.4, -83, -90, -0.7 },
	{ "saung", 86, -73.6, 180, -0.7 },
	{ "motor_bebek", 28, -35.5, 4 },
	{ "motor_bebek", 32.5, -35.2, -3 },
	{ "becak", 41, -35.2, 95 },
	{ "pagar_bambu", 68, -52, -5 },
	{ "pagar_bambu", 76, -51.4, -5 },
	{ "pagar_bambu", 84, -51, -3 },
	{ "pagar_bambu", 92, -51, 3 },
	{ "pagar_bambu", 100, -51.8, 10 },
	{ "ayam_jago", -90, -181, 200 },
	{ "ayam_betina", -93, -172, 80 },
	{ "anak_ayam", -91.5, -171, 60 },
	{ "anak_ayam", -94, -170, 10 },
	{ "pisang_b", 113, -122, 80 },
	{ "pisang_c", 119, -130, 0 },
	{ "kelapa", 122, -112, 160 },
	{ "kelapa", 20, -214, 30 },
	{ "kelapa", -104, -56, 90 },
	{ "mangga_b", -108, -128, 40 },
	{ "batu_kecil", 60, -56, 130 },
	{ "batu_besar", 113, -112, 60 },
	{ "obor", -14, -34.5, 0 },
	{ "obor", 14, -34.5, 0 },
}

-- Long tables with stools: x, z, yaw, the stools somebody sits on (three on each side: 1 to 3 in front, 4 to 6 behind)
local TABLES = { { -45.9, -131.9, 58, { 4, 5 } }, { -58.4, -103.8, 78, { 4, 5 } } }

-- Poles, and strings of bulbs between points { x, height, z }: over the front of the food stands and nowhere else
local POLES = { { -45.5, -145.8 }, { -61.2, -121.9 }, { -69.9, -93.0 } }
local function top(i)
	return { POLES[i][1], 16.6, POLES[i][2] }
end
local BULBS = { { top(1), top(2) }, { top(2), top(3) } }
local FLAGS = { { { -45.5, 18, -145.8 }, { -61.2, 18, -121.9 } }, { { -61.2, 18, -121.9 }, { -69.9, 18, -93.0 } } } -- pennants, above the signs

-- Lanterns in the banyan: angle, distance from the trunk, height of the rope's top
local LANTERNS = {
	{ 20, 17, 21 },
	{ 48, 21, 20.5 },
	{ 72, 15, 21.5 },
	{ 92, 22, 20 },
	{ 112, 16, 21 },
	{ 138, 21, 20.5 },
	{ 160, 16, 21.5 },
	{ 195, 20, 20.5 },
	{ 235, 17, 21 },
	{ 275, 20, 20.5 },
	{ 318, 18, 21 },
	{ 345, 22, 20.5 },
}

local TEXTS = {
	warkop = { "WARKOP PAKDE BEJO" },
	lapak_rumbia = { "SOTO & NASI PECEL" },
	lapak_seng = { "GORENGAN ANGET" },
	lapak_kelapa = { "ES DEGAN" },
	gapura_lobby = { "POJOK SANTAI", "HATI-HATI DI JALAN" },
	pos_ojek = { "SAWAH: DEKAT\nPASAR: DEKAT\nMANTAN: JAUH", "OJEK DESA" },
}

-- Villagers, in groups; only sellers stand alone.
-- { rig, model they belong to, right, forward (studs in that model's frame), yaw, floor over its base, sits }
local PEOPLE = {
	{ "R7_pedagang", "lapak_rumbia", 0, 0.6, 0, 2.4 },
	{ "R8_ibu_warung", "warkop", -2, 0.8, 0, 2.4 },
	{ "R7_pedagang", "angkringan", 0, -2.7, 0, 0 },
	{ "R7_petani", "proyektor", 0, 3.6, 180, 0 },
	{ "R8_bapak_ojek", "pos_ojek", -3, -1.5, 0, 2.17, true },
	{ "R8_ibu_warung", "dek_beringin", 9.5, 14.2, 10, 1.55, true },
	{ "R7_petani", "dek_beringin", 6.4, 15.6, 40, 1.55, true },
	{ "R7_petani_wanita", "TribunTerisi", -1.2, -1.35, 180, 1.75, true },
	{ "R7_pedagang", "TribunTerisi", 1.2, -1.35, 180, 1.75, true },
	{ "R7_petani", "BatangTerisi", -1.7, 0, 0, 2.12, true },
	{ "R7_petani_wanita", "BatangTerisi", 1.2, 0, 0, 2.12, true },
}
local WALKERS = {
	{
		"R7_petani_wanita",
		{
			{ 0, -62 },
			{ 16, -88 },
			{ 27, -116 },
			{ 28, -142 },
			{ 8, -156 },
			{ -20, -150 },
			{ -31, -126 },
			{ -20, -96 },
		},
		4.4,
		true,
	},
	{
		"R8_anak_anak",
		{ { -62, -62 }, { -76, -60 }, { -86, -66 }, { -89, -80 }, { -82, -90 }, { -66, -92 }, { -54, -78 } },
		7.5,
		true,
	},
}

-- Helpers -----------------------------------------------------------------------------------------------------------
local function map()
	return assert(workspace:FindFirstChild("JuraganMap"), "no JuraganMap in this place")
end

local function fresh(parent, name)
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function edge(x, z) -- -1 to 1, the same for the same place
	return math.noise(x / 13.7, z / 13.7, 4.2) + 0.5 * math.noise(x / 5.1, z / 5.1, 9.1)
end

local function pondShare(x, z) -- 1 at the bank, 0 in the middle
	return math.sqrt(((x - POND.x) / POND.rx) ^ 2 + ((z - POND.z) / POND.rz) ^ 2) + 0.12 * edge(x, z)
end

-- Height of the stands' slope over the ground: up towards the screen
local function rise(x, z)
	local dx, dz = x - HUB.X, z - HUB.Z
	local r = math.sqrt(dx * dx + dz * dz)
	local side = math.clamp((39 - math.abs(dx)) / 10, 0, 1)
	local back = math.clamp((z - HUB.Z + 2.5) / 5, 0, 1)
	return 3.6 * math.clamp((54 - r) / 25, 0, 1) * side * back
end
L.rise = rise

local function groundAt(x, z)
	return GROUND + rise(x, z)
end

-- Middle of the ring road round the lobby, closed by the street before the market (tools/studio/village_plan_d.luau); the kerb is
-- about 9 studs out.
local ROAD = {
	{ -115.7, -4 },
	{ -114.4, -14.9 },
	{ -114, -25.9 },
	{ -114.3, -36.8 },
	{ -115.1, -47.8 },
	{ -116.3, -58.7 },
	{ -117.8, -69.6 },
	{ -119.4, -80.5 },
	{ -121.2, -91.3 },
	{ -123.3, -102.1 },
	{ -126.3, -112.7 },
	{ -129.9, -123.1 },
	{ -133.5, -133.4 },
	{ -136.6, -144 },
	{ -138.2, -154.9 },
	{ -137.5, -165.8 },
	{ -135, -176.5 },
	{ -131.4, -186.9 },
	{ -126.6, -196.8 },
	{ -120.8, -206.1 },
	{ -113.8, -214.6 },
	{ -105.6, -221.8 },
	{ -96.3, -227.6 },
	{ -86.3, -232.1 },
	{ -75.9, -235.7 },
	{ -65.2, -238.4 },
	{ -54.4, -240.5 },
	{ -43.5, -241.7 },
	{ -32.5, -241.9 },
	{ -21.7, -240.5 },
	{ -11, -238 },
	{ -0.4, -235 },
	{ 10.2, -232 },
	{ 20.9, -229.4 },
	{ 31.7, -227.9 },
	{ 42.7, -228.1 },
	{ 53.6, -229.5 },
	{ 64.5, -231.2 },
	{ 75.4, -232.4 },
	{ 86.3, -231.8 },
	{ 96.5, -227.7 },
	{ 105.3, -221.1 },
	{ 112.7, -213 },
	{ 118.9, -204 },
	{ 123.9, -194.2 },
	{ 128, -184 },
	{ 130.8, -173.4 },
	{ 132.6, -162.6 },
	{ 133.8, -151.6 },
	{ 134.6, -140.7 },
	{ 135.2, -129.7 },
	{ 135.8, -118.7 },
	{ 136.5, -107.8 },
	{ 137.5, -96.8 },
	{ 138.7, -85.9 },
	{ 139.9, -75 },
	{ 141, -64 },
	{ 142, -53.1 },
	{ 142.8, -42.1 },
	{ 143.2, -31.1 },
	{ 143.2, -20.2 },
	{ 143, -9.2 },
	{ 143.2, -17 },
	{ -117.6, -17 },
	{ -115.7, -4 },
}
local function roadGap(x, z)
	local best = math.huge
	for i = 1, #ROAD - 1 do
		local a, b = ROAD[i], ROAD[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2))
	end
	return best
end

-- Trodden earth: rounds { x, z, radius }. Paths across it: { x0, z0, x1, z1, half width }; both have a ragged edge.
local ROUNDS = {
	{ TREE.X, TREE.Z, 22 },
	{ -46, -118, 14 },
	{ -46, -132, 9 },
	{ -58, -104, 10 },
	{ FIRE.X, FIRE.Z, 13 },
	{ -72, -78, 10 },
	{ -72, -194, 9 },
}
local PATHS = {
	{ 0, -22, 0, -72, 7 }, -- in from the market's street
	{ 0, -72, 0, -106, 5 }, -- the banyan's steps
	{ 0, -80, -34, -106, 5 }, -- food
	{ -34, -106, -56, -106, 4.5 },
	{ 0, -74, 36, -80, 4.5 }, -- the pond
	{ 36, -80, 58, -83, 4 },
	{ 38, -92, 44, -150, 4.5 }, -- the cinema, up its aisle
	{ 44, -150, 62, -163, 4 },
	{ 62, -163, 70, -164, 4 },
	{ 70, -164, 70, -180, 3 },
	{ 0, -64, -34, -58, 4.5 }, -- games
	{ -34, -58, -80, -66, 4 },
	{ -11, -230, -6, -196, 4.5 }, -- the back door, from the angkot
	{ -6, -196, 12, -172, 4.5 },
	{ 12, -172, 24, -148, 4.5 },
	{ 24, -148, 40, -140, 4 },
	{ -6, -196, -56, -192, 3.5 }, -- the buffaloes
	{ 34, -38, 34, -24, 6 }, -- ojek
}

local function onStrips(strips, x, z) -- how far inside the strips, in studs
	local best = -math.huge
	for _, s in strips do
		local dx, dz = s[3] - s[1], s[4] - s[2]
		local t = math.clamp(((x - s[1]) * dx + (z - s[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.max(best, s[5] - math.sqrt((x - s[1] - dx * t) ^ 2 + (z - s[2] - dz * t) ^ 2))
	end
	return best
end

local function reach(x, z) -- how far inside the trodden ground, in studs
	local best = onStrips(PATHS, x, z)
	for _, r in ROUNDS do
		best = math.max(best, r[3] - math.sqrt((x - r[1]) ^ 2 + (z - r[2]) ^ 2))
	end
	return best
end

local function groundKind(x, z) -- nil: grass
	if onStrips(PATHS, x, z) > 0.6 * edge(x, z) then
		return PATH
	end
	return if reach(x, z) >= 3.2 * edge(x, z) + 0.5 then EARTH else nil
end

local function inside(x, z) -- the loop's own ground, up to the kerb
	return x > BOUNDS[1] and x < BOUNDS[2] and z > BOUNDS[3] and z < BOUNDS[4] and roadGap(x, z) > 9.5
end

-- Steps -------------------------------------------------------------------------------------------------------------
function L.import(id)
	local set = fresh(ServerStorage, "LobbySet")
	local file = game:GetService("InsertService"):LoadAsset(id or L.ASSET)
	local seen = {}
	for _, p in file:GetDescendants() do
		local d = p:IsA("MeshPart") and Data.meshes[p.Name]
		if d and not seen[p.Name] then
			seen[p.Name] = true
			local want = Vector3.new(d.size[1], d.size[2], d.size[3])
			if (p.Size / want - Vector3.one).Magnitude > 0.05 then
				warn("[lobby] size of " .. p.Name, p.Size, want)
			end
			local base = p.Name:gsub("_daun$", "")
			local m = set:FindFirstChild(base)
			if not m then
				m = Instance.new("Model")
				m.Name = base
				m.Parent = set
			end
			local copy = p:Clone()
			copy.Anchored = true
			copy.CanCollide, copy.CanQuery, copy.CanTouch = false, false, false
			copy.CollisionFidelity = Enum.CollisionFidelity.Box
			copy.Size = want
			copy.CFrame = CFrame.new(d.centre[1], d.centre[2], d.centre[3]) * HALF
			copy.CastShadow = not (base == "koi" or base == "teratai" or base == "umbul" or base == "kabel_lampu")
			copy.Parent = m
		end
	end
	file:Destroy()
	for name in Data.meshes do
		assert(seen[name], "missing in the file: " .. name)
	end
	for _, m in set:GetChildren() do
		for _, b in Data.boxes[m.Name] or {} do
			local box = Instance.new("Part")
			box.Name = "Tabrak"
			box.Anchored, box.Transparency, box.CastShadow = true, 1, false
			box.Size = Vector3.new(b[1], b[2], b[3])
			box.CFrame = CFrame.new(b[4], b[5], b[6]) * CFrame.Angles(0, rad(b[7]), 0)
			box.Parent = m
		end
		for _, q in Data.lamps[m.Name] or {} do
			if q.kind == "unggun" then
				continue
			end
			local part = Instance.new("Part")
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
				true, false, false, false, false
			part.CFrame = CFrame.new(q.at[1], q.at[2], q.at[3])
			if q.kind == "lampion" then
				part.Name = "NyalaLampion"
				part.Shape = Enum.PartType.Cylinder
				part.Size = Vector3.new(1.35, 1.1, 1.1)
				part.CFrame *= CFrame.Angles(0, 0, rad(90))
				part.Color, part.Material = Color3.fromRGB(255, 214, 140), M.SmoothPlastic
			elseif q.kind == "hias" then
				part.Name = "NyalaKabel"
				part.Shape = Enum.PartType.Ball
				part.Size = Vector3.one * 0.62
				part.Color, part.Material = Color3.fromRGB(255, 226, 160), M.SmoothPlastic
			else
				part.Name = "Bohlam"
				part:SetAttribute("Jenis", "stall")
				part.Shape = Enum.PartType.Ball
				part.Size = Vector3.one * 0.8
				part.Color, part.Material = Color3.fromRGB(255, 236, 190), M.SmoothPlastic
			end
			part.Parent = m
		end
		for i, s in Data.signs[m.Name] or {} do
			local words = TEXTS[m.Name] and TEXTS[m.Name][i]
			if words then
				local face = Instance.new("Part")
				face.Name = "PapanTulisan"
				face.Anchored, face.CanCollide, face.CanQuery, face.CanTouch, face.CastShadow =
					true, false, false, false, false
				face.Transparency = 1
				face.Size = Vector3.new(s[4], s[5], 0.05)
				face.CFrame = CFrame.new(s[1], s[2], s[3]) * CFrame.Angles(0, s[6] > 0 and 0 or math.pi, 0)
				local gui = Instance.new("SurfaceGui")
				gui.Face = Enum.NormalId.Back
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 45
				gui.LightInfluence = 0.75
				gui.MaxDistance = 260
				local label = Instance.new("TextLabel")
				label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
				label.Font = Enum.Font.FredokaOne
				label.Text, label.TextScaled = words, true
				label.TextColor3 = m.Name == "pos_ojek" and i == 1 and Color3.fromRGB(240, 240, 232)
					or Color3.fromRGB(255, 238, 196)
				label.Parent = gui
				gui.Parent = face
				face.Parent = m
			end
		end
		m.WorldPivot = CFrame.new()
	end
	return #set:GetChildren()
end

function L.undo()
	local spare = ServerStorage:FindFirstChild("Cadangan_Lobby")
	if not spare then
		return "nothing to undo"
	end
	local region = spare:FindFirstChildWhichIsA("TerrainRegion")
	local corner = spare:GetAttribute("Corner")
	workspace.Terrain:PasteRegion(region, Vector3int16.new(corner.X, corner.Y, corner.Z), true)
	for _, item in spare:GetChildren() do
		local path = item:GetAttribute("Home")
		if path then
			local home = map()
			for name in string.gmatch(path, "[^/]+") do
				home = home and home:FindFirstChild(name)
			end
			for _, m in item:IsA("Folder") and item:GetChildren() or { item } do
				m:SetAttribute("Home", nil)
				m.Parent = home or map()
			end
		end
	end
	spare:Destroy()
	local old = map():FindFirstChild("Lobby")
	if old then
		old:Destroy()
	end
	return "undone"
end

-- What stood here goes to ServerStorage.Cadangan_Lobby, with the terrain.
function L.clear()
	L.undo()
	local spare = Instance.new("Folder")
	spare.Name = "Cadangan_Lobby"
	local low, high = Vector3int16.new(-36, -6, -62), Vector3int16.new(38, 6, -3)
	local region = workspace.Terrain:CopyRegion(Region3int16.new(low, high))
	region.Parent = spare
	spare:SetAttribute("Corner", Vector3.new(low.X, low.Y, low.Z))
	spare.Parent = ServerStorage
	local root, taken = map(), 0
	local function take(item)
		local home, up = {}, item.Parent
		while up ~= root do
			table.insert(home, 1, up.Name)
			up = up.Parent
		end
		item:SetAttribute("Home", table.concat(home, "/"))
		item.Parent = spare
		taken += 1
	end
	for _, m in root:GetDescendants() do
		if not m.Parent or m:IsDescendantOf(root.LogicAnchors) or not m:IsDescendantOf(root) then
			continue
		end
		if m:IsA("Model") then
			local at, size = m:GetPivot().Position, m:GetExtentsSize()
			local small = size.X < 45 and size.Z < 45 and not m.Name:find("^aspal") and m.Name ~= "Zebra"
			small = small and (m.Name ~= "lampu_jalan" or roadGap(at.X, at.Z) > 16) -- the street lamps along the kerb stay
			if small and inside(at.X, at.Z) and not m:FindFirstChildWhichIsA("Humanoid", true) then
				take(m)
			end
		elseif m:IsA("BasePart") and m.Name == "PapanMuka" and inside(m.Position.X, m.Position.Z) then
			take(m) -- the words of a cart that is gone
		elseif m:IsA("BasePart") and m.Parent.Name == "Pohon" and inside(m.Position.X, m.Position.Z) then
			take(m) -- a tree filed as a bare mesh, or its trunk's collider
		end
	end
	return taken
end

-- Terrain cells are 4 high. Ground is drawn at the cell's floor + 2 + 4 * occupancy, water at its floor + 4 * occupancy.
function L.ground()
	local T = workspace.Terrain
	local X0, X1, Z0, Z1, Y0, ROWS = -128, 140, -232, -24, -12, 6
	local region = Region3.new(Vector3.new(X0, Y0, Z0), Vector3.new(X1, Y0 + ROWS * 4, Z1))
	T:ReplaceMaterial(region, 4, M.LeafyGrass, M.Grass) -- the ground that undo() put back
	local mats, occ = T:ReadVoxels(region, 4)
	local n = 0
	local function column(i, k, height, mat)
		for j = 1, ROWS do
			local full = math.clamp((height - 2 - (Y0 + (j - 1) * 4)) / 4, 0, 1)
			if full <= 0 then
				mats[i][j][k], occ[i][j][k] = M.Air, 0
			else
				occ[i][j][k] = full
				if mat and Y0 + j * 4 >= -4 then
					mats[i][j][k] = mat
				elseif mats[i][j][k] == M.Air or mats[i][j][k] == M.Water then
					mats[i][j][k] = mat or M.Grass
				end
			end
		end
		n += 1
	end
	for i = 1, #mats do
		local x = X0 + i * 4 - 2
		for k = 1, #mats[1][1] do
			local z = Z0 + k * 4 - 2
			if not inside(x, z) or roadGap(x, z) < 12 then
				continue
			end
			local share, up = pondShare(x, z), rise(x, z)
			local kind = groundKind(x, z)
			local wallow = (x + 77) ^ 2 / 40 + (z + 197) ^ 2 / 16 < 1
			if share < 1 then
				column(i, k, math.clamp(-2 - (1 - share) * 6, -5.4, -2.2), M.Mud)
				mats[i][3][k], occ[i][3][k] = M.Water, 0.975
			elseif share < 1.1 or wallow then
				column(i, k, wallow and 0.35 or GROUND, M.Mud)
			elseif kind then
				column(i, k, GROUND + up, kind)
			else
				column(i, k, GROUND + up, M.Grass) -- also over the paving and the paths of the old alun-alun
			end
		end
	end
	T:FillRegion(region, 4, M.Air) -- a cell written as water keeps whatever solid it held before
	T:WriteVoxels(region, 4, mats, occ)
	return n
end

local function put(folder, set, name, x, z, yaw, y, scale, alias)
	local template = assert(set:FindFirstChild(name), "no template " .. name)
	local m = template:Clone()
	if scale then
		m:ScaleTo(scale)
	end
	m.Name = alias or name
	m:PivotTo(CFrame.new(x, (y and y ~= 0 and GROUND + y) or groundAt(x, z), z) * CFrame.Angles(0, rad(yaw or 0), 0))
	m.Parent = folder
	return m
end

local function span(folder, set, name, a, b)
	local from, to = Vector3.new(a[1], a[2], a[3]), Vector3.new(b[1], b[2], b[3])
	local d = to - from
	local m = set[name]:Clone()
	m:ScaleTo(d.Magnitude / 30)
	local right = d.Unit
	local back = right:Cross(Vector3.yAxis).Unit
	m:PivotTo(CFrame.fromMatrix((from + to) / 2, right, back:Cross(right), back))
	m.Parent = folder
end

function L.models()
	local lobby = fresh(map(), "Lobby")
	local set, village =
		assert(ServerStorage:FindFirstChild("LobbySet"), "run import() first"), ServerStorage.VillageSet
	local rng = Random.new(5)
	for _, p in PLACES do
		put(lobby, set, p[1], p[2], p[3], p[4], p[5], p[6])
	end
	for _, p in BORROWED do
		put(lobby, village, p[1], p[2], p[3], p[4], p[5], p[6])
	end
	-- the screen's picture; server World/NongkrongService shows the slides on it
	local frame = lobby.layar_tancap:GetPivot()
	local picture = Instance.new("Part")
	picture.Name = "LayarGambar"
	picture.Anchored, picture.CanCollide, picture.CanQuery, picture.CanTouch, picture.CastShadow =
		true, false, false, false, false
	picture.Size = Vector3.new(29, 15.6, 0.1)
	picture.CFrame = frame * CFrame.new(0, 15.55, 0.62)
	picture.Color, picture.Material = Color3.fromRGB(236, 230, 212), M.SmoothPlastic
	picture.Parent = lobby
	-- rows: angle is seen from the middle behind the screen
	for _, row in { { 36.5, 12.5, 31.5 }, { 45, 10.4, 26 } } do
		for i = 2, #row do
			for _, s in { -1, 1 } do
				local a = rad(row[i] * s)
				local x, z = HUB.X + row[1] * math.sin(a), HUB.Z + row[1] * math.cos(a)
				local taken = row[1] == 36.5 and i == 2 and s == 1
				put(lobby, set, "bangku_tribun", x, z, row[i] * s, nil, nil, taken and "TribunTerisi" or nil)
			end
		end
	end
	for t, q in TABLES do
		local at = CFrame.new(q[1], GROUND, q[2]) * CFrame.Angles(0, rad(q[3]), 0)
		put(lobby, set, "meja_panjang", q[1], q[2], q[3])
		for i, s in { { -3.6, 3.5 }, { 0, 3.7 }, { 3.6, 3.4 }, { -3.4, -3.5 }, { 0.3, -3.6 }, { 3.7, -3.5 } } do
			local p = (at * CFrame.new(s[1], 0, s[2])).Position
			local name = t % 2 == 0 and "bangku_merah" or "bangku_biru"
			local yaw = q[3] + (s[2] > 0 and 180 or 0) + rng:NextInteger(-14, 14)
			put(lobby, set, name, p.X, p.Z, yaw, nil, nil, table.find(q[4], i) and "BangkuTerisi" or nil)
		end
	end
	for _, i in { 0, 1, 4 } do -- logs round the fire, open towards the path
		local a = rad(i * 72 + 20)
		local x, z = FIRE.X + 9.5 * math.sin(a), FIRE.Z + 9.5 * math.cos(a)
		put(lobby, set, "batang_duduk", x, z, i * 72 + 200, nil, nil, i == 1 and "BatangTerisi" or nil)
	end
	-- a lantern in every hut over the water; unlike those in the banyan it lights the floor and the pond round it
	for _, m in lobby:GetChildren() do
		if m.Name == "saung" then
			local at = m:GetPivot() * CFrame.new(0, 11.2, 0)
			local lantern = set.lampion:Clone()
			lantern:PivotTo(at)
			local core = lantern:FindFirstChild("NyalaLampion")
			core.Name = "Bohlam"
			core:SetAttribute("Jenis", "stall")
			lantern.Parent = lobby
		end
	end
	local fire = Instance.new("Part")
	fire.Name = "Api"
	fire.Anchored, fire.CanCollide, fire.CanQuery, fire.CanTouch, fire.CastShadow = true, false, false, false, false
	fire.Transparency, fire.Size = 1, Vector3.one
	fire.CFrame = CFrame.new(FIRE.X, GROUND + 1.3, FIRE.Z)
	fire:SetAttribute("Selalu", true) -- client World/Lamps leaves it burning by day
	local flame = Instance.new("Fire")
	flame.Size, flame.Heat = 12, 14
	flame.Color, flame.SecondaryColor = Color3.fromRGB(255, 170, 60), Color3.fromRGB(230, 80, 30)
	flame.Parent = fire
	fire.Parent = lobby
	for _, m in lobby:GetChildren() do
		if m.Name == "obor" then
			local torch = fire:Clone()
			torch:SetAttribute("Selalu", nil)
			torch.CFrame = m:GetPivot() * CFrame.new(0, 6.3, 0)
			local small = torch:FindFirstChildOfClass("Fire")
			small.Size, small.Heat = 3, 5
			torch.Parent = m
		end
	end
	-- smoke from the big pot and the coffee stall
	for _, s in { { "lapak_rumbia", -2.2, 6.6, 3.2, 0.08 }, { "warkop", 0.2, 6, 2.2, 0.05 } } do
		local stand = lobby[s[1]]
		local puff = fire:Clone()
		puff:ClearAllChildren()
		puff:SetAttribute("Selalu", nil)
		puff.Name = "Asap"
		puff.CFrame =
			CFrame.new((stand:GetPivot() * CFrame.new(Vector3.new(s[2], s[3], s[4]) * stand:GetScale())).Position)
		local smoke = Instance.new("Smoke")
		smoke.Size, smoke.RiseVelocity, smoke.Opacity, smoke.Color = 1.2, 3, s[5], Color3.fromRGB(225, 222, 214)
		smoke.Parent = puff
		puff.Parent = lobby
	end
	-- the pen
	for i = 0, 2 do
		put(lobby, set, "pagar_kerbau", PEN.x0 + 4 + i * 8, PEN.z1, 0)
		put(lobby, set, "pagar_kerbau", PEN.x0 + 4 + i * 8, PEN.z0, 180)
	end
	for i = 0, 1 do
		put(lobby, set, "pagar_kerbau", PEN.x0, PEN.z0 + 4 + i * 8, -90)
		put(lobby, set, "pagar_kerbau", PEN.x1, PEN.z0 + 4 + i * 8, 90)
	end
	for _, q in LANTERNS do
		local a = rad(q[1])
		put(lobby, set, "lampion", TREE.X + q[2] * math.cos(a), TREE.Z + q[2] * math.sin(a), q[1], q[3])
	end
	for _, p in POLES do
		put(lobby, set, "tiang_bambu", p[1], p[2], 0)
	end
	for _, s in BULBS do
		span(lobby, set, "kabel_lampu", s[1], s[2])
	end
	for _, s in FLAGS do
		span(lobby, set, "umbul", s[1], s[2])
	end
	return #lobby:GetChildren()
end

function L.people()
	local routes = ReplicatedStorage.VillageLife.Routes
	for _, c in routes:GetChildren() do
		if c:GetAttribute("Lobby") then
			c:Destroy()
		end
	end
	local n = 0
	local function route(props)
		n += 1
		assert(ReplicatedStorage.VillageLife.Templates:FindFirstChild(props.Template), props.Template)
		local c = Instance.new("Configuration")
		c.Name = "lobby_" .. props.Kind .. "_" .. n
		for k, v in props do
			c:SetAttribute(k, k == "Points" and HttpService:JSONEncode(v) or v)
		end
		c:SetAttribute("Lobby", true)
		c.Parent = routes
	end
	for _, p in PEOPLE do
		local home = map().Lobby[p[2]]
		local at = home:GetPivot()
		local spot = (at * CFrame.new(p[3], 0, p[4])).Position
		local _, yaw = at:ToOrientation()
		route({
			Template = p[1],
			Kind = p[7] and "sit" or "idle",
			Points = { { spot.X, spot.Z } },
			Yaw = math.deg(yaw) + p[5],
			Floor = at.Y + p[6],
		})
	end
	local cast = { "R7_petani", "R8_bapak_ojek", "R7_petani_wanita", "R7_pedagang", "R8_ibu_warung" }
	local i = 0
	for _, m in map().Lobby:GetChildren() do
		if m.Name == "BangkuTerisi" then
			i += 1
			local p = m:GetPivot()
			local _, yaw = p:ToOrientation()
			route({
				Template = cast[i % #cast + 1],
				Kind = "sit",
				Points = { { p.X, p.Z } },
				Yaw = math.deg(yaw),
				Floor = p.Y + 2.23,
			})
		end
	end
	for _, w in WALKERS do
		route({
			Template = w[1],
			Kind = "walk",
			Points = w[2],
			Closed = w[4],
			Speed = w[3],
			Lane = 0,
			Start = 0.2,
			Floor = GROUND,
		})
	end
	return n
end

-- What stands on the ring road or its kerb: its colliders' corners, or for a plant or a small prop its foot
function L.check()
	local bad = {}
	for _, m in map().Lobby:GetChildren() do
		if not m:IsA("Model") then
			continue
		end
		local gap = roadGap(m:GetPivot().X, m:GetPivot().Z)
		for _, box in m:GetChildren() do
			if box.Name == "Tabrak" then
				for _, c in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
					local at = box.CFrame * Vector3.new(c[1] * box.Size.X / 2, 0, c[2] * box.Size.Z / 2)
					gap = math.min(gap, roadGap(at.X, at.Z))
				end
			end
		end
		if gap < 10.5 then
			table.insert(bad, string.format("%s %.0f,%.0f gap %.1f", m.Name, m:GetPivot().X, m:GetPivot().Z, gap))
		end
	end
	return bad
end

function L.build()
	assert(not game:GetService("RunService"):IsRunning(), "stop Play first")
	local out = { taken = L.clear(), ground = L.ground(), models = L.models(), people = L.people(), road = L.check() }
	return HttpService:JSONEncode(out)
end

return L
