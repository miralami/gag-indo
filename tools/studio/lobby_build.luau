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

L.ASSET = 122750618930359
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
-- { model, x, z, yaw, y over the ground, scale, who sits on it }
-- Lively on purpose (owner, 2026-12-26, assets/lobby/refs/rame_3.webp): a place to sit wherever one looks, each with a light and a few
-- villagers of its own, joined by lit paths. Still nothing sprinkled: every small thing belongs to one of the places, and the view
-- from the gate to the banyan, the food and the screen stays open. The games (track, pole, fishing) keep their room.
-- Who sits: "seat:rig:pose;..." (seats: assets/lobby/boxes.json, poses: Shared/World/Pose). The other seats are for players.
local PLACES = {
	{ "lapak_rumbia", -62, -142, 58, 0, 1.2 },
	{ "warkop", -78, -108, 78, 0, 1.2 },
	{ "angkringan", -38, -72, 100, nil, nil, "1:R7_petani:duduk+makan;3:R8_bapak_ojek:duduk+ngobrol" },
	{ "tikar_makan", -21, -77, 96, nil, nil, "2:R7_petani_wanita:lesehan+makan;3:R7_petani:lesehan+ngobrol" },
	{ "beringin_lobby", TREE.X, TREE.Z, 28 },
	{
		"dek_beringin",
		TREE.X,
		TREE.Z,
		0,
		nil,
		nil,
		"16:R8_ibu_warung:duduk+ngobrol;15:R7_petani:duduk+diam;13:R7_pedagang:duduk+ngobrol",
	},
	{ "layar_tancap", SCREEN.X, SCREEN.Z, 0, 3 },
	{ "proyektor", 59, -158, 0 },
	{
		"tikar_besar",
		70,
		-188,
		0,
		nil,
		nil,
		"2:R8_anak_anak:lesehan+tepuk;3:R7_petani_wanita:lesehan+makan;4:R8_anak_anak:lesehan+diam",
	},
	{ "gapura_lobby", 0, -40, 0 },
	{ "pos_ojek", 34, -43, 0 },
	{ "panjat_pinang", -74, -78, 15 },
	{ "karung_lomba", -64, -84, 30 },
	{ "gasing", -64, -72, 20 },
	{ "api_unggun", FIRE.X, FIRE.Z, 0 },
	-- satay by the gate: cart, charcoal, two mats, a bench
	{ "gerobak_sate", -35, -35.5, 180 },
	{ "panggangan", -23.6, -40.5, 184 },
	{
		"tikar_makan",
		-40,
		-47.4,
		5,
		nil,
		nil,
		"1:R7_petani:lesehan+makan;2:R7_petani_wanita:lesehan+ngobrol;4:R7_pedagang:lesehan+makan",
	},
	{ "tikar_makan", -27.2, -48.6, -7, nil, nil, "1:R8_bapak_ojek:lesehan+makan;3:R7_petani:lesehan+ngobrol" },
	{ "bangku_bambu", -15.6, -46.5, -90, nil, nil, "1:R7_pedagang:duduk+makan" },
	-- carrom, between the gate and the pond
	{
		"meja_karambol",
		24,
		-61.5,
		16,
		nil,
		nil,
		"1:R7_petani:duduk+sentil;3:R7_pedagang:duduk+diam;5:R8_bapak_ojek:duduk+sentil;8:R7_petani_wanita:duduk+ngobrol",
	},
	-- the band, north of the pond, playing towards the fire and the banyan
	{ "panggung_musik", 104, -141, -56 },
	-- the swings, south of the pond
	{ "ayunan", 112, -43, -90 },
	{ "ayunan_papan", 112, -45.9, -90, 10.6, nil, "1:R8_anak_anak:ayun+pegang" },
	{ "ayunan_papan", 112, -40.1, -90, 10.6 },
	{ "bangku_bambu", 98.5, -51.8, 28, nil, nil, "1:R7_petani_wanita:duduk+tepuk;2:R8_ibu_warung:duduk+ngobrol" },
	{ "bangku_bambu", 98, -34, 152, nil, nil, "2:R7_petani:duduk+diam" },
	-- behind the food stands
	{
		"tikar_makan",
		-90,
		-152,
		40,
		nil,
		nil,
		"1:R7_pedagang:lesehan+ngobrol;2:R8_bapak_ojek:lesehan+makan;3:R7_petani:lesehan+makan",
	},
	{ "bangku_bambu", -80.5, -160.5, -150, nil, nil, "3:R8_ibu_warung:duduk+ngobrol" },
	-- lanterns along the paths, their arm over it
	{ "lampu_taman", -28, -88.5, 0 },
	{ "lampu_taman", 19, -85, 90 },
	{ "lampu_taman", 47.5, -122, 180 },
	{ "lampu_taman", 37, -148, 0 },
	{ "lampu_taman", 74, -119, 90 },
	{ "lampu_taman", 45, -58, 0 },
	{ "lampu_taman", 78, -36.5, 90 },
	{ "lampu_taman", 4, -178, 180 },
	{ "lampu_taman", -16, -206, 0 },
	{ "lampu_taman", -34, -199.5, 90 },
	{ "lampu_taman", -46, -156, 0 },
	{ "lampu_taman", -69, -169, 90 },
	{ "lampu_taman", -62, -70, 90 },
	-- banners: the gate, the kerb, the screen
	{ "umbul_tinggi", -17.5, -30.5, 180 },
	{ "umbul_tinggi", 17.5, -30.5, 0 },
	{ "umbul_tinggi", 47, -31, 0 },
	{ "umbul_tinggi", -49, -31, 180 },
	{ "umbul_tinggi", -101, -78, 90 },
	{ "umbul_tinggi", -108, -108, 90 },
	{ "umbul_tinggi", -121, -144, 90 },
	{ "umbul_tinggi", -121, -166, 90 },
	{ "umbul_tinggi", -109, -192, 60 },
	{ "umbul_tinggi", -52, -224, 0 },
	{ "umbul_tinggi", 17, -214, 0 },
	{ "umbul_tinggi", 47, -205, 0 },
	{ "umbul_tinggi", 93, -205, 0 },
	{ "umbul_tinggi", 116, -172, -90 },
	{ "umbul_tinggi", 121, -118, -90 },
	{ "umbul_tinggi", 126, -62, -90 },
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
	{ "ayam_jago", -90, -181, 200 },
	{ "ayam_betina", -93, -172, 80 },
	{ "anak_ayam", -91.5, -171, 60 },
	{ "anak_ayam", -94, -170, 10 },
	{ "pisang_b", 118, -160, 80 },
	{ "kelapa", 122, -112, 160 },
	{ "kelapa", 28, -212, 30 },
	{ "kelapa", -104, -94, 90 },
	{ "mangga_b", -108, -128, 40 },
	{ "batu_kecil", 60, -56, 130 },
	{ "batu_besar", 113, -112, 60 },
	{ "obor", -14, -34.5, 0 },
	{ "obor", 14, -34.5, 0 },
	{ "obor", -9, -56, 0 },
	{ "obor", 9, -56, 0 },
	{ "obor", -8, -92, 0 },
	{ "obor", 8, -92, 0 },
	{ "obor", -46, -98.5, 0 },
	{ "obor", 40, -72.5, 0 },
	{ "obor", 87, -121, 0 },
	{ "obor", 81, -137, 0 },
	{ "obor", 12, -160, 0 },
}

-- Long tables with stools: x, z, yaw, the stools somebody sits on (three on each side: 1 to 3 in front, 4 to 6 behind) and who
local TABLES = {
	{ -45.9, -131.9, 58, { [2] = "R7_petani_wanita", [3] = "R8_bapak_ojek", [4] = "R7_petani", [5] = "R7_pedagang" } },
	{ -58.4, -103.8, 78, { [1] = "R8_ibu_warung", [2] = "R7_petani", [4] = "R7_petani_wanita", [6] = "R7_pedagang" } },
}

-- Who watches the film, in the benches beside the aisle: by the row's distance, left of the aisle negative
local CINEMA = {
	[36.5] = "2:R7_petani_wanita:duduk+makan;3:R7_pedagang:duduk+diam",
	[-36.5] = "1:R8_anak_anak:duduk+tepuk;2:R8_ibu_warung:duduk+diam",
	[45] = "3:R7_petani:duduk+ngobrol;4:R8_bapak_ojek:duduk+makan",
	[-45] = "3:R7_petani:duduk+diam",
}

-- Poles, and strings of bulbs between them: over each place where people sit, never across the view from the gate
local POLES = {
	{ -45.5, -145.8 }, -- food
	{ -61.2, -121.9 },
	{ -69.9, -93.0 },
	{ -46.8, -38.5 }, -- satay
	{ -46.5, -54.8 },
	{ -18.5, -55 },
	{ -16.5, -37.5 },
	{ 91, -54.5 }, -- swings
	{ 121, -56 },
	{ 122, -31.5 },
	{ 91, -30.5 },
	{ -79, -146 }, -- behind the stands
	{ -101, -147 },
	{ -92, -165 },
	{ 80, -146 }, -- the band
	{ 92, -118 },
}
local function top(i)
	return { POLES[i][1], 16.6, POLES[i][2] }
end
local BULBS = {
	{ top(1), top(2) },
	{ top(2), top(3) },
	{ top(4), top(5) },
	{ top(5), top(6) },
	{ top(6), top(7) },
	{ top(8), top(9) },
	{ top(9), top(10) },
	{ top(10), top(11) },
	{ top(12), top(13) },
	{ top(13), top(14) },
	{ top(14), top(12) },
	{ top(15), top(16) },
}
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

-- Villagers who stand: { rig, model they belong to (nil: the lobby itself), right, forward (studs in its frame), yaw, floor over its
-- base, pose }. Those who sit are written with what they sit on, above.
local PEOPLE = {
	{ "R7_pedagang", "lapak_rumbia", 0, 0.6, 0, 2.4, "berdiri+ngobrol" },
	{ "R8_ibu_warung", "warkop", -2, 0.8, 0, 2.4, "berdiri+ngobrol" },
	{ "R7_pedagang", "angkringan", 0, -2.7, 0, 0, "berdiri+lepas" },
	{ "R7_petani", "proyektor", 0, 3.6, 180, 0, "berdiri+lepas" },
	{ "R8_bapak_ojek", "pos_ojek", -3, -1.5, 0, 2.17, "duduk+diam" },
	{ "R7_pedagang", "gerobak_sate", 0.6, -3.4, 0, 0, "berdiri+ngobrol" },
	{ "R8_bapak_ojek", "panggangan", 0, -2.2, 0, 0, "berdiri+kipas" },
	{ "R7_petani_wanita", nil, 31.5, -56.2, -60, 0, "berdiri+tepuk" },
	{ "R8_anak_anak", nil, 17.2, -55.5, 45, 0, "berdiri+ngobrol" },
	-- the band and those who dance to it
	{ "R8_ibu_warung", "panggung_musik", 0, 3.2, 0, 1.82, "berdiri+nyanyi" },
	{ "R7_petani", "panggung_musik", -5.3, -3.4, 0, 1.85, "lesehan+gendang" },
	{ "R7_pedagang", "panggung_musik", 1.9, -3, 0, 1.85, "lesehan+gendang" },
	{ "R7_petani", "panggung_musik", -3.4, 13.6, 170, 0, "joget+joget" },
	{ "R7_petani_wanita", "panggung_musik", 0.6, 15.4, 185, 0, "joget+joget" },
	{ "R8_bapak_ojek", "panggung_musik", 4.6, 13.2, 200, 0, "joget+joget" },
	{ "R8_anak_anak", "panggung_musik", -7.6, 16.4, 155, 0, "joget+joget" },
	{ "R7_pedagang", "panggung_musik", 7.4, 17.2, 205, 0, "berdiri+tepuk" },
	{ "R8_ibu_warung", "panggung_musik", -3.2, 19.4, 175, 0, "berdiri+tepuk" },
	-- small talk
	{ "R7_petani", nil, 14.5, -101, 65, 0, "berdiri+ngobrol" },
	{ "R7_petani_wanita", nil, 18.6, -99.2, 245, 0, "berdiri+ngobrol" },
	{ "R8_anak_anak", nil, 104.5, -44, 90, 0, "berdiri+tepuk" },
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
		{ { -62, -66 }, { -76, -65 }, { -86, -70 }, { -89, -80 }, { -82, -90 }, { -66, -92 }, { -54, -78 } },
		7.5,
		true,
	},
	{
		"R7_pedagang",
		{
			{ 2, -66 },
			{ 36, -77 },
			{ 43, -80 },
			{ 50, -61 },
			{ 66, -45 },
			{ 88, -43 },
			{ 66, -42 },
			{ 48, -60 },
			{ 40, -82 },
			{ 4, -78 },
		},
		4,
		true,
	},
	{
		"R8_bapak_ojek",
		{
			{ 2, -84 },
			{ -30, -103 },
			{ -44, -118 },
			{ -42, -150 },
			{ -58, -167 },
			{ -43, -152 },
			{ -47, -118 },
			{ -31, -107 },
			{ -1, -90 },
		},
		4.2,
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
	{ -31, -44, 13 }, -- satay
	{ -19, -46, 6 },
	{ -21, -77, 6 },
	{ 24, -61.5, 9.5 }, -- carrom
	{ 91, -131, 12 }, -- in front of the band
	{ 109, -43, 9 }, -- under the swings
	{ 98, -50, 5 },
	{ -88, -154, 11 }, -- behind the food stands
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
	{ 0, -64, -32, -60.5, 4.5 }, -- satay and the games
	{ -32, -60.5, -52, -61, 4 },
	{ -52, -61, -80, -68, 4 },
	{ 42, -80, 50, -60, 3.5 }, -- the swings
	{ 50, -60, 66, -43.5, 3.5 },
	{ 66, -43.5, 102, -43, 3.5 },
	{ 41, -126, 84, -128, 4 }, -- the band
	{ -44, -128, -42, -152, 3.5 }, -- behind the food stands
	{ -42, -152, -58, -167, 3.5 },
	{ -58, -167, -82, -157, 3.5 },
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
				part:SetAttribute("Jenis", q.kind == "sorot" and "sorot" or "stall")
				part.Shape = Enum.PartType.Ball
				part.Size = Vector3.one * (if q.kind == "lentera" then 1.15 elseif q.kind == "sorot" then 1.1 else 0.8)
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

local function put(folder, set, name, x, z, yaw, y, scale, who)
	local template = assert(set:FindFirstChild(name), "no template " .. name)
	local m = template:Clone()
	if scale then
		m:ScaleTo(scale)
	end
	m.Name = name
	m:SetAttribute("Terisi", who)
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
		put(lobby, set, p[1], p[2], p[3], p[4], p[5], p[6], p[7])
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
				local who = CINEMA[row[1] * s]
				put(lobby, set, "bangku_tribun", x, z, row[i] * s, nil, nil, i == 2 and who or nil)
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
			local rig = q[4][i]
			local arms = if i % 2 == 0 then "makan" else "ngobrol"
			put(lobby, set, name, p.X, p.Z, yaw, nil, nil, rig and "1:" .. rig .. ":duduk+" .. arms or nil)
		end
	end
	for _, i in { 0, 1, 4 } do -- logs round the fire, open towards the path
		local a = rad(i * 72 + 20)
		local x, z = FIRE.X + 9.5 * math.sin(a), FIRE.Z + 9.5 * math.cos(a)
		local who = {
			[0] = "2:R8_anak_anak:duduk+tepuk",
			"1:R7_petani:duduk+ngobrol;2:R7_petani_wanita:duduk+diam",
			[4] = "1:R7_pedagang:duduk+makan",
		}
		put(lobby, set, "batang_duduk", x, z, i * 72 + 200, nil, nil, who[i])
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
	-- smoke from the big pot, the coffee stall and the satay
	for _, s in
		{
			{ "lapak_rumbia", -2.2, 6.6, 3.2, 0.08 },
			{ "warkop", 0.2, 6, 2.2, 0.05 },
			{ "panggangan", 0, 3.4, 0, 0.16 },
		}
	do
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
	-- the light of the places that have no big lamp of their own: under the banyan's crown, and in the middle of a string of bulbs
	for _, q in { { 6, 13, -108 }, { -14, 13, -140 }, { -54, 13.5, -123 }, { -90, 12.5, -152 }, { 70, 9, -178 } } do
		local lantern = set.lampion:Clone()
		lantern:ScaleTo(1.5)
		lantern:PivotTo(CFrame.new(q[1], q[2] + 5, q[3]))
		local core = lantern:FindFirstChild("NyalaLampion")
		core.Name = "Bohlam"
		core:SetAttribute("Jenis", "sorot")
		lantern.Parent = lobby
	end
	-- embers, and where the band's own music plays (client/Audio)
	local ember = Instance.new("PointLight")
	ember.Color, ember.Range, ember.Brightness = Color3.fromRGB(255, 110, 40), 9, 1.6
	ember.Parent = lobby.panggangan:FindFirstChildWhichIsA("MeshPart")
	local zone = Instance.new("Part")
	zone.Name = "ZonaMusik"
	zone.Anchored, zone.CanCollide, zone.CanQuery, zone.CanTouch, zone.Transparency = true, false, false, false, 1
	zone.Size = Vector3.new(54, 24, 54)
	zone.CFrame = CFrame.new(94, 12, -134)
	zone:SetAttribute("Music", "music_pasar")
	zone:AddTag("MusicZone")
	zone.Parent = lobby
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
	-- everybody in a pose; the wardrobe goes round so that neighbours differ
	local shirts = { "R7_petani", "R8_bapak_ojek", "R7_petani_wanita", "R7_pedagang", "R8_anak_anak" }
	local function posed(rig, pose, at, swing)
		local _, yaw = at:ToOrientation()
		local k = n + 1
		route({
			Template = rig,
			Kind = "pose",
			Pose = pose,
			Points = { { at.X, at.Z } },
			Yaw = math.deg(yaw),
			Floor = at.Y,
			Swing = swing,
			Shirt = rig ~= "R8_ibu_warung" and shirts[k * 3 % #shirts + 1] or nil,
			Pants = shirts[(k * 2 + 1) % #shirts + 1],
		})
	end
	for _, p in PEOPLE do
		local at = if p[2]
			then map().Lobby[p[2]]:GetPivot() * CFrame.new(p[3], p[6], p[4])
			else CFrame.new(p[3], groundAt(p[3], p[4]), p[4])
		posed(p[1], p[7], at * CFrame.Angles(0, rad(p[5]), 0))
	end
	for _, m in map().Lobby:GetChildren() do
		for index, rig, pose in string.gmatch(m:GetAttribute("Terisi") or "", "(%d+):([%w_]+):([%l%+]+)") do
			local s = assert(Data.seats[m.Name][tonumber(index)], m.Name .. " has no seat " .. index)
			local at = m:GetPivot()
				* CFrame.new(Vector3.new(s.at[1], s.at[2], s.at[3]) * m:GetScale())
				* CFrame.Angles(0, rad(s.yaw), 0)
			posed(rig, pose, at, m.Name == "ayunan_papan" and m:GetPivot().Y or nil)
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
