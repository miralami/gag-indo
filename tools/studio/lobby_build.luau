-- The lobby behind the market (D32), built in Edit from the models of assets/lobby. See lobby_tool.py for how to load it.
--   import()   the uploaded file -> templates in ServerStorage.LobbySet
--   build()    ground, pond, stands, models, lamps, villagers -> Workspace.JuraganMap.Lobby (safe to run again)
--   undo()     puts back the terrain and the things build() took away
-- Studs; x east, z south. A yaw is the direction a front faces: 0 south, 90 east.

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Data = require(script.Parent and script.Parent:FindFirstChild("LobbyData") or ServerStorage.LobbyTool.LobbyData)

local L = {}

L.ASSET = 120158310437019
local GROUND = 0.5
local M = Enum.Material
local EARTH = M.Sandstone -- used nowhere else on the map, so its colour is free
local EARTH_COLOR = Color3.fromRGB(146, 108, 74)
local HALF = CFrame.Angles(0, math.pi, 0)

local SCREEN = Vector3.new(84, 0, 121)
local HUB = Vector3.new(84, 0, 111) -- middle of the curved rows
local POND = { x = 112, z = 190, rx = 31, rz = 21 }
local TREE = Vector3.new(-6, 0, 151)
local PEN = { x0 = -17, x1 = 7, z0 = 202, z1 = 218 }

local function rad(d)
	return math.rad(d)
end

-- Models ------------------------------------------------------------------------------------------------------------
-- { model, x, z, yaw, y over the ground, scale }
local PLACES = {
	{ "warkop", -56, 203, 58 },
	{ "lapak_rumbia", -76, 184, 74 },
	{ "lapak_seng", -83, 161, 92 },
	{ "lapak_terpal", -40, 133, 36 },
	{ "lapak_kelapa", 34, 131, 0 },
	{ "angkringan", -46, 162, 80 },
	{ "angkringan", 45, 203, 200 },
	{ "panggangan", -71, 149, 60 },
	{ "beringin_lobby", TREE.X, TREE.Z, 28 },
	{ "dek_beringin", TREE.X, TREE.Z, 0 },
	{ "layar_tancap", SCREEN.X, SCREEN.Z, 0, 3 },
	{ "proyektor", 76, 172, 0 },
	{ "tikar_besar", 58, 171, -8 },
	{ "peti_duduk", 47.5, 168, 12 },
	{ "peti_duduk", 47, 172, -8 },
	{ "peti_duduk", 69, 173, 5 },
	{ "gapura_lobby", 24, 214, 0 },
	{ "pos_ojek", 62, 214, 0 },
	{ "panjat_pinang", 2, 184, 15 },
	{ "karung_lomba", 13, 178, 30 },
	{ "karung_lomba", 17, 183, -50 },
	{ "karung_lomba", -9, 190, 100 },
	{ "gasing", 41, 184, 20 },
	{ "api_unggun", 62, 191, 0 },
	{ "kerbau", -1, 208, 118 },
	{ "kerbau", -9, 213, -70 },
	{ "kerbau_rebah", -11, 206, 35 },
	{ "palung", 1, 215, 5 },
	{ "dermaga", 86, 191, 0, -0.7 },
	{ "dermaga", 98, 191, 0, -0.7 },
	{ "dermaga", 110, 191, 0, -0.7 },
	{ "pagar_dermaga", 86, 188.7, 0, 1.1 },
	{ "pagar_dermaga", 86, 193.3, 0, 1.1 },
	{ "pagar_dermaga", 110, 188.7, 0, 1.1 },
	{ "pagar_dermaga", 98, 193.3, 0, 1.1 },
	{ "rakit", 95, 203, 20, -0.65 },
	{ "rakit", 123, 178, -35, -0.65 },
	{ "teratai", 89, 181, 0, -0.62 },
	{ "teratai", 133, 197, 70, -0.62 },
	{ "teratai", 112, 208, 150, -0.62 },
	{ "koi", 104, 198, 30, -0.85 },
	{ "koi", 88, 197, 140, -0.85 },
	{ "koi", 114, 181, 250, -0.85 },
	{ "koi", 128, 188, 80, -0.85 },
}

-- Models the village has already (ServerStorage.VillageSet)
local BORROWED = {
	{ "saung", 98, 181.6, 0, -0.7 },
	{ "saung", 121.4, 191, -90, -0.7 },
	{ "saung", 110, 200.4, 180, -0.7 },
	{ "motor_bebek", 51, 222, 4 },
	{ "motor_bebek", 55.5, 222.4, -3 },
	{ "motor_bebek", 60, 222, 2 },
	{ "becak", 69, 222, 95 },
	{ "gentong", -66, 193, 0 },
	{ "drum_biru", -88, 171, 0 },
	{ "tumpuk_karung", -88, 174, 40 },
	{ "gentong", -47, 126, 0 },
	{ "pot_kaleng", -48, 192.5, 58 },
	{ "pot_kaleng", 38, 216, 180 },
	{ "pagar_bambu", 42, 215, 3 },
	{ "pagar_bambu", 80, 214, -2 },
	{ "pagar_bambu", 88, 214.6, -5 },
	{ "pagar_bambu", 96, 215.4, -5 },
	{ "pagar_bambu", 104, 216, -3 },
	{ "pagar_bambu", 112, 216, 3 },
	{ "pagar_bambu", 120, 215, 10 },
	{ "pagar_bambu", -26, 218, 6 },
	{ "jemuran_baju", -93, 184, 90 },
	{ "ayam_jago", -22, 195, 200 },
	{ "ayam_betina", -40, 213, 80 },
	{ "ayam_betina", 72, 200, 300 },
	{ "ayam_betina", 12, 200, 30 },
	{ "anak_ayam", 13.6, 201, 60 },
	{ "anak_ayam", 11, 202, 10 },
	{ "kambing", 124, 143, 200 },
	{ "kambing", 131, 150, 60 },
	{ "kambing", 119, 152, 320 },
	{ "pisang_b", -92, 193, 30 },
	{ "pisang_c", -90, 150, 100 },
	{ "pisang_b", -28, 121, 200 },
	{ "pisang_c", 118, 122, 40 },
	{ "pisang_b", 137, 174, 80 },
	{ "pisang_c", 147, 182, 0 },
	{ "pisang_c", 48, 122, 150 },
	{ "bambu_b", -86, 140, 60 },
	{ "kelapa", -78, 206, 200 },
	{ "kelapa_b", 128, 128, 100 },
	{ "kelapa_c", 148, 194, 20 },
	{ "kelapa", 141, 160, 160 },
	{ "kelapa", 142, 136, 30 },
	{ "kelapa_b", -44, 117, 300 },
	{ "mangga_b", 137, 146, 40 },
	{ "semak_a", -8, 221.5, 0 },
	{ "semak_b", -20, 222, 90 },
	{ "semak_a", 80, 177, 40 },
	{ "semak_b", 77, 210, 0 },
	{ "semak_a", 147, 201, 0 },
	{ "semak_a", 85, 211, 90 },
	{ "semak_b", 22, 122, 0 },
	{ "semak_a", 112, 126, 0 },
	{ "semak_b", 54, 128, 70 },
	{ "batu_kecil", 82, 184, 20 },
	{ "batu_kecil", 92, 210, 130 },
	{ "batu_besar", 140, 178, 60 },
	{ "batu_kecil", 120, 211.6, 200 },
	{ "rumput_liar", -28, 214, 0 },
	{ "rumput_liar", 107, 212, 0 },
	{ "rumput_liar", 130, 208, 60 },
	{ "rumput_liar", 86, 174, 20 },
	{ "rumput_liar", 126, 160, 200 },
	{ "rumput_liar", 112, 146, 80 },
	{ "obor", 10, 220, 0 },
	{ "obor", 38, 219.5, 0 },
}

-- Long tables with stools: x, z, yaw, stools
local TABLES =
	{ { -37, 211, 58, 6 }, { -56, 187, 74, 6 }, { -32, 190, 60, 6 }, { -66, 163, 92, 4 }, { -48, 174, 84, 4 } }

-- Poles, and strings between points: { x, height, z }
local POLES = { { -19, 197 }, { -32, 176 }, { 42, 193 }, { 15, 169 }, { 76, 183 }, { 76, 204 }, { 52, 178 } }
local function top(i)
	return { POLES[i][1], 16.6, POLES[i][2] }
end
local BULBS = {
	{ top(1), top(2) },
	{ top(1), { 15, 17.2, 212 } },
	{ top(3), { 33, 17.2, 212 } },
	{ top(3), top(4) },
	{ top(4), { 8, 19, 157 } },
	{ top(4), top(7) },
	{ top(7), top(5) },
	{ top(5), top(6) },
	{ top(6), { 62, 13, 212 } },
	{ top(2), { -20, 19, 158 } },
	{ top(2), { -68, 12.5, 183 } },
	{ top(1), { -49, 12.5, 199 } },
	{ top(6), top(3) },
}
local PENNANTS = {
	{ { 2, 25.5, 184 }, top(1) },
	{ { 2, 25.5, 184 }, top(3) },
	{ { 2, 25.5, 184 }, { 24, 17.6, 214 } },
	{ { 62, 26, 121 }, { 38, 12, 131 } },
	{ { 30, 12, 131 }, { 8, 22, 143 } },
	{ top(5), { 98, 11.5, 181.6 } },
	{ { 98, 11.5, 181.6 }, { 121, 11.5, 191 } },
	{ { 121, 11.5, 191 }, { 110, 11.5, 200.4 } },
}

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

-- Villagers: rig, x, z, yaw, height of what they sit on (nil: they stand on the ground)
local PEOPLE = {
	{ "R8_ibu_warung", -57.2, 202.3, 58, nil, 0.45 },
	{ "R7_pedagang", -77, 183.7, 74, nil, 0.4 },
	{ "R7_petani_wanita", -83.5, 161, 92, nil, 0.4 },
	{ "R7_pedagang", -40.6, 132.3, 36 },
	{ "R8_ibu_warung", 34, 130.4, 0 },
	{ "R7_pedagang", 45.9, 205.5, 200 },
	{ "R8_bapak_ojek", 59.3, 215.6, 0, 2.17 },
	{ "R8_bapak_ojek", 64.7, 215.6, 0, 2.17 },
	{ "R7_petani", 76, 175.6, 180 },
	{ "R8_anak_anak", -2.6, 180.4, 40 },
	{ "R7_petani", 7, 180, 310 },
	{ "R7_pedagang", 38.6, 181.4, 60 },
	{ "R8_bapak_ojek", 43.6, 187, 240 },
	{ "R7_petani_wanita", 57, 203, 330 },
	{ "R8_ibu_warung", 3.5, 165.2, 10, 1.55 },
	{ "R7_petani", -13, 165.8, 340, 1.55 },
	{ "R7_petani", 77, 162.5, 171, 1.9 },
	{ "R8_ibu_warung", 65, 159.4, 159, 1.9 },
	{ "R7_pedagang", 91, 145.4, 192, 4.25 },
	{ "R7_petani_wanita", 101, 163, 201, 1.9 },
}
local WALKERS = {
	{
		"R7_petani_wanita",
		{ { 24, 224 }, { 24, 206 }, { 34, 180 }, { 12, 172 }, { -22, 182 }, { -28, 198 }, { 10, 196 } },
		4.4,
		true,
	},
	{ "R7_petani", { { 74, 198 }, { 68, 180 }, { 44, 162 }, { 24, 142 }, { 12, 122 }, { 8, 105 } }, 4, false },
	{ "R8_anak_anak", { { 10, 192 }, { 24, 176 }, { 46, 190 }, { 28, 202 } }, 7.5, true },
	{ "R7_pedagang", { { -30, 202 }, { -48, 180 }, { -58, 156 }, { -36, 148 }, { -30, 172 } }, 3.8, true },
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
	local back = math.clamp((z - 108.5) / 5, 0, 1)
	return 3.6 * math.clamp((54 - r) / 25, 0, 1) * side * back
end
L.rise = rise

local function groundAt(x, z)
	return GROUND + rise(x, z)
end

-- Middle of the ring road round the lobby (tools/studio/village_plan_d.luau); its kerb is about 9 studs out.
local ROAD = {
	{ -123.1, 83.2 },
	{ -122.2, 94.1 },
	{ -121, 105.1 },
	{ -119.4, 115.9 },
	{ -117.5, 126.8 },
	{ -115.2, 137.5 },
	{ -112.5, 148.2 },
	{ -109.4, 158.7 },
	{ -105.5, 169 },
	{ -100.9, 178.9 },
	{ -95.2, 188.4 },
	{ -88.6, 197.2 },
	{ -81.2, 205.3 },
	{ -73, 212.5 },
	{ -64, 218.8 },
	{ -54.1, 223.7 },
	{ -43.6, 226.9 },
	{ -32.8, 228.8 },
	{ -21.9, 230 },
	{ -10.9, 230.9 },
	{ 0, 232 },
	{ 10.9, 233.3 },
	{ 21.8, 234.5 },
	{ 32.8, 235.4 },
	{ 43.8, 235.9 },
	{ 54.8, 236 },
	{ 65.7, 235.9 },
	{ 76.7, 235.8 },
	{ 87.7, 235.3 },
	{ 98.6, 234.2 },
	{ 109.4, 232.1 },
	{ 119.8, 228.5 },
	{ 129.6, 223.6 },
	{ 138.9, 217.7 },
	{ 147.4, 210.8 },
	{ 155, 202.9 },
	{ 161.3, 193.8 },
	{ 165.7, 183.8 },
	{ 168.6, 173.2 },
	{ 170.4, 162.3 },
	{ 171.5, 151.4 },
	{ 172, 140.4 },
	{ 171.5, 129.5 },
	{ 169.9, 118.6 },
	{ 167.4, 107.9 },
	{ 164.5, 97.3 },
	{ 161.6, 86.7 },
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

-- Packed earth: rounds and strips, joined with a ragged edge. { x, z, radius } or { x0, z0, x1, z1, half width }
local ROUNDS = {
	{ 18, 186, 34 },
	{ -34, 196, 25 },
	{ -60, 184, 22 },
	{ -68, 162, 18 },
	{ -46, 160, 18 },
	{ -36, 142, 15 },
	{ TREE.X, TREE.Z, 23 },
	{ 56, 188, 25 },
	{ 24, 206, 14 },
	{ 62, 213, 14 },
	{ 34, 140, 13 },
	{ 60, 171, 17 },
	{ -5, 210, 15 },
	{ 26, 160, 18 },
}
local STRIPS = {
	{ 24, 205, 24, 228, 7.5 },
	{ 22, 142, 8, 100, 5.5 },
	{ 62, 214, 62, 228, 13 },
	{ 62, 191, 84, 191, 5 },
	{ 36, 136, 59, 117, 3.5 },
	{ 84, 168, 84, 130, 4 },
	{ 62, 172, 84, 169, 5 },
}

local function reach(x, z) -- how far inside the trodden ground, in studs
	local best = -math.huge
	for _, r in ROUNDS do
		best = math.max(best, r[3] - math.sqrt((x - r[1]) ^ 2 + (z - r[2]) ^ 2))
	end
	for _, s in STRIPS do
		local dx, dz = s[3] - s[1], s[4] - s[2]
		local t = math.clamp(((x - s[1]) * dx + (z - s[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.max(best, s[5] - math.sqrt((x - s[1] - dx * t) ^ 2 + (z - s[2] - dz * t) ^ 2))
	end
	return best
end

local function earth(x, z)
	local best = reach(x, z)
	if best < 3.2 * edge(x, z) + 0.5 then
		return false
	end
	-- islands of grass where nobody walks
	return not (math.noise(x / 9.3, z / 9.3, 21.7) > 0.36 and best > 4)
end

local function inLobby(x, z)
	return z > 104
		and roadGap(x, z) > 9.5
		and (reach(x, z) > -5 or pondShare(x, z) < 1.55 or (x > 44 and x < 124 and z > 113 and z < 168))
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
	local low, high = Vector3int16.new(-26, -6, 25), Vector3int16.new(39, 4, 58)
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
			local small = size.X < 26 and size.Z < 26 and not m.Name:find("^aspal") and m.Name ~= "lampu_jalan"
			if small and inLobby(at.X, at.Z) and at.Z > 113 and not m:FindFirstChildWhichIsA("Humanoid", true) then
				take(m)
			end
		elseif m:IsA("BasePart") and m.Parent.Name == "Pohon" and inLobby(m.Position.X, m.Position.Z) then
			take(m) -- a tree filed as a bare mesh, or its trunk's collider
		end
	end
	return taken
end

-- Terrain cells are 4 high. Ground is drawn at the cell's floor + 2 + 4 * occupancy, water at its floor + 4 * occupancy.
function L.ground()
	local T = workspace.Terrain
	T:SetMaterialColor(EARTH, EARTH_COLOR)
	local X0, X1, Z0, Z1, Y0, ROWS = -100, 156, 104, 232, -12, 6
	local region = Region3.new(Vector3.new(X0, Y0, Z0), Vector3.new(X1, Y0 + ROWS * 4, Z1))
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
					mats[i][j][k] = mat or M.LeafyGrass
				end
			end
		end
		n += 1
	end
	for i = 1, #mats do
		local x = X0 + i * 4 - 2
		for k = 1, #mats[1][1] do
			local z = Z0 + k * 4 - 2
			if roadGap(x, z) < 12 then
				continue
			end
			local share, up = pondShare(x, z), rise(x, z)
			local wallow = (x + 10) ^ 2 / 40 + (z - 207) ^ 2 / 16 < 1
			if share < 1 then
				column(i, k, math.clamp(-2 - (1 - share) * 6, -5.4, -2.2), M.Mud)
				mats[i][3][k], occ[i][3][k] = M.Water, 0.975
			elseif share < 1.1 or wallow then
				column(i, k, wallow and 0.35 or GROUND, M.Mud)
			elseif earth(x, z) then
				column(i, k, GROUND + up, EARTH)
			elseif up > 0.03 then
				column(i, k, GROUND + up, M.LeafyGrass)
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
	for _, row in { { 28, 14.5 }, { 36.5, 11.8, 31 }, { 45, 9.9, 25.5 }, { 53.5, 8.8, 21.8 } } do
		for i = 2, #row do
			for _, s in { -1, 1 } do
				local a = rad(row[i] * s)
				local x, z = HUB.X + row[1] * math.sin(a), HUB.Z + row[1] * math.cos(a)
				put(lobby, set, "bangku_tribun", x, z, row[i] * s)
			end
		end
	end
	for t, q in TABLES do
		local at = CFrame.new(q[1], GROUND, q[2]) * CFrame.Angles(0, rad(q[3]), 0)
		put(lobby, set, "meja_panjang", q[1], q[2], q[3])
		local spots = q[4] == 6
				and { { -3.6, 3.5 }, { 0, 3.7 }, { 3.6, 3.4 }, { -3.4, -3.5 }, { 0.3, -3.6 }, { 3.7, -3.5 } }
			or { { -2.6, 3.5 }, { 2.4, 3.6 }, { -2.2, -3.5 }, { 2.8, -3.6 } }
		for i, s in spots do
			local p = (at * CFrame.new(s[1], 0, s[2])).Position
			-- a villager already sits on some of them
			local busy = (i * 7 + t * 3) % 5 < 2
			put(
				lobby,
				set,
				(i + t) % 2 == 0 and "bangku_merah" or "bangku_biru",
				p.X,
				p.Z,
				q[3] + (s[2] > 0 and 180 or 0) + rng:NextInteger(-14, 14),
				nil,
				nil,
				busy and "BangkuTerisi" or nil
			)
		end
	end
	for i, p in { { -47, 197 }, { -67, 188 }, { -72, 171 }, { -73, 155 }, { 28, 137 }, { 39, 198.5 }, { -34, 141 } } do
		put(lobby, set, i % 2 == 0 and "bangku_merah" or "bangku_biru", p[1], p[2], i * 50)
	end
	for i = 0, 4 do -- logs round the fire
		local a = rad(i * 72 + 20)
		put(lobby, set, "batang_duduk", 62 + 9.5 * math.sin(a), 191 + 9.5 * math.cos(a), i * 72 + 200)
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
	fire.CFrame = CFrame.new(62, GROUND + 1.3, 191)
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
	-- smoke from the grill and the big pot
	for _, s in { { -71, 4.2, 149, 0.12 }, { -73.5, 6.6, 187, 0.08 }, { -54, 6, 204, 0.05 } } do
		local puff = fire:Clone()
		puff:ClearAllChildren()
		puff:SetAttribute("Selalu", nil)
		puff.Name = "Asap"
		puff.CFrame = CFrame.new(s[1], GROUND + s[2], s[3])
		local smoke = Instance.new("Smoke")
		smoke.Size, smoke.RiseVelocity, smoke.Opacity, smoke.Color = 1.2, 3, s[4], Color3.fromRGB(225, 222, 214)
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
	for _, s in PENNANTS do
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
		local floor = p[5] and GROUND + p[5] or groundAt(p[2], p[3]) + (p[6] or 0)
		route({
			Template = p[1],
			Kind = p[5] and "sit" or "idle",
			Points = { { p[2], p[3] } },
			Yaw = p[4],
			Floor = floor,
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

function L.build()
	assert(not game:GetService("RunService"):IsRunning(), "stop Play first")
	local out = { taken = L.clear(), ground = L.ground(), models = L.models(), people = L.people() }
	return HttpService:JSONEncode(out)
end

return L
