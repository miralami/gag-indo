--!strict
-- POJOK SANTAI, the village's place to do nothing: a campfire on a round paved ground behind the market, with seats all
-- round. Plain data and no Roblox API, so it runs in Lune. Server World/NongkrongService builds it: `models` are copies
-- of the map's own models, `parts` are built. Studs; origin in the middle, +x east, +z south (the village gate), angles
-- of a ring run from +x towards +z.

local Bengkel = require(script.Parent.Bengkel)

export type Placed = { name: string, x: number, z: number, yaw: number, scale: number? }
type V3 = { number }

local Nongkrong = {}

Nongkrong.ENABLED = true
Nongkrong.NAME = "POJOK SANTAI"
Nongkrong.MODEL = "PojokSantai"

-- Open grass between the market's back yard and the ring road; tools/studio/village_plan_d.py keeps it free.
Nongkrong.SPOT = { x = -6, z = 146 }
Nongkrong.RADIUS = 28
Nongkrong.MAX_SLOPE = 2
Nongkrong.FLOOR = 0.3 -- top of the paving above the ground

-- The campfire burns day and night; client World/Lamps gives it its light.
Nongkrong.FIRE = { at = { 0, 1.1, 0 }, size = 12, heat = 14 }
Nongkrong.TORCH_FLAME = 6.3 -- height of the flame on the model `obor`

Nongkrong.MODELS = {
	{ name = "saung", x = -20.2, z = 0, yaw = 90 },
	{ name = "beringin_kecil", x = 14, z = -13, yaw = 0, scale = 0.75 },
	{ name = "gerobak_bakso", x = 21, z = -2, yaw = 270 },
	{ name = "meja_warung", x = 18, z = 7, yaw = 0 },
	{ name = "meja_warung", x = 11, z = 15.5, yaw = 0 },
	{ name = "bangku", x = -13, z = -18, yaw = 0 },
	{ name = "bangku", x = -19, z = -12.5, yaw = 90 },
	{ name = "gentong", x = -18.5, z = -17.7, yaw = 0 },
	{ name = "pohon_kamboja", x = 18.5, z = 13, yaw = 0 },
	{ name = "obor", x = -7.5, z = 25, yaw = 0 },
	{ name = "obor", x = 7.5, z = 25, yaw = 0 },
	{ name = "obor", x = -5.5, z = -25, yaw = 0 },
	{ name = "obor", x = 5.5, z = -25, yaw = 0 },
	{ name = "lampu_jalan", x = 24, z = -11.5, yaw = 270 },
	{ name = "pot_bunga", x = -13, z = 23, yaw = 180 },
	{ name = "pot_kaleng", x = 16.5, z = 18.5, yaw = 225 },
	{ name = "semak_a", x = -23.5, z = -10, yaw = 0 },
	{ name = "semak_b", x = 11, z = -23, yaw = 0 },
	{ name = "pagar_bambu", x = -20, z = 18.5, yaw = 135 },
	{ name = "drum_biru", x = 21.5, z = 3, yaw = 0 },
	{ name = "ayam_jago", x = 16, z = -5, yaw = 270 },
} :: { Placed }

-- Where the logs lie round the fire, and the cushions round the tikar's table.
local LOGS, LOG_RADIUS = { 45, 135, 225, 315 }, 8
local MAT = { x = -12, z = 16.5, top = 1.05 } -- top of the mat
local CUSHIONS, CUSHION_RADIUS = 6, 3.1

local WOOD, DARK, BAMBOO, CREAM = "7a5230", "4e321d", "b9a255", "fff1c9"

-- The yaw (0 to +z, 90 to +x) of somebody at this ring angle who looks at the middle.
local function inward(angle: number): number
	local a = math.rad(angle)
	return math.deg(math.atan2(-math.cos(a), -math.sin(a)))
end

-- Seats on the parts built here, in the form of Shared/Duduk; the copied models bring their own.
function Nongkrong.seats(): { { at: V3, yaw: number, floor: boolean? } }
	local seats = {}
	for _, angle in LOGS do
		local a = math.rad(angle)
		for _, side in { -1.4, 1.4 } do
			table.insert(seats, {
				at = {
					LOG_RADIUS * math.cos(a) - side * math.sin(a),
					2.2,
					LOG_RADIUS * math.sin(a) + side * math.cos(a),
				},
				yaw = inward(angle),
			})
		end
	end
	for i = 0, CUSHIONS - 1 do
		local angle = i * 360 / CUSHIONS
		local a = math.rad(angle)
		table.insert(
			seats,
			{
				at = { MAT.x + CUSHION_RADIUS * math.cos(a), MAT.top + 0.45, MAT.z + CUSHION_RADIUS * math.sin(a) },
				yaw = inward(angle),
				floor = true,
			} :: any
		)
	end
	return seats
end

function Nongkrong.parts(): { Bengkel.PartDef }
	local parts: { Bengkel.PartDef } = {}

	local function add(
		name: string,
		shape: Bengkel.Shape,
		size: V3,
		at: V3,
		color: string,
		material: string,
		solid: boolean?,
		rot: V3?
	)
		local def: Bengkel.PartDef = {
			name = name,
			shape = shape,
			size = size,
			at = at,
			rot = rot or { 0, 0, 0 },
			color = color,
			material = material,
			solid = solid == true,
		}
		table.insert(parts, def)
		return def
	end
	local function block(name: string, size: V3, at: V3, color: string, material: string, solid: boolean?, rot: V3?)
		return add(name, "Block", size, at, color, material, solid, rot)
	end
	-- a standing cylinder; y is its middle
	local function can(
		name: string,
		height: number,
		wide: number,
		at: V3,
		color: string,
		material: string,
		solid: boolean?
	)
		return add(name, "Cylinder", { height, wide, wide }, at, color, material, solid, { 0, 0, 90 })
	end
	-- a pole from a to b
	local function pole(name: string, a: V3, b: V3, wide: number, color: string, material: string)
		local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
		local length = math.sqrt(dx * dx + dy * dy + dz * dz)
		local rot = { 0, math.deg(math.atan2(-dz, dx)), math.deg(math.asin(dy / length)) }
		local middle = { (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, (a[3] + b[3]) / 2 }
		return add(name, "Cylinder", { length, wide, wide }, middle, color, material, false, rot)
	end

	-- the ground: cobbles, a sandy ring for the fire, a broken edge of stones, open to the south and the north
	can("Paving", 3.3, 56, { 0, Nongkrong.FLOOR - 1.65, 0 }, "9a8570", "Cobblestone", true)
	can("Pasir", 0.3, 20, { 0, 0.25, 0 }, "b59a72", "Sand", true)
	for angle = 0, 350, 10 do
		if not (angle >= 70 and angle <= 110) and not (angle >= 250 and angle <= 290) then
			local a = math.rad(angle)
			local color = if angle % 20 == 0 then "7d776e" else "938b7e"
			local size = { 3.6 + angle % 3 * 0.4, 0.9 + angle % 4 * 0.1, 1.3 }
			block(
				"BatuTepi",
				size,
				{ 27.2 * math.cos(a), 0.45, 27.2 * math.sin(a) },
				color,
				"Slate",
				true,
				{ 0, -(angle + 90), 0 }
			)
		end
	end
	-- stepping stones: from the ring road to the fire, and to the market's back yard
	for i, at in
		{
			{ 0, 25 },
			{ -0.8, 20.5 },
			{ 0.6, 16 },
			{ -0.4, 12 },
			{ 0.5, 30 },
			{ -0.4, 34.6 },
			{ 0.8, 39.2 },
			{ 1.6, 43.8 },
			{ 0.8, 48.4 },
			{ -0.2, 53 },
			{ 0.6, 57.6 },
			{ 0, 62.2 },
			{ 1, 66.8 },
			{ 0.4, 71.4 },
			{ 0, -25 },
			{ 0.8, -30 },
			{ -0.4, -34.6 },
			{ 0.3, -39.2 },
		}
	do
		local top = if math.abs(at[2]) < Nongkrong.RADIUS then Nongkrong.FLOOR + 0.12 else 0.2
		can(
			"BatuPijak",
			1,
			3.2 + i % 3 * 0.4,
			{ at[1], top - 0.5, at[2] },
			if i % 2 == 0 then "8c857a" else "9c9488",
			"Slate",
			true
		)
	end

	-- the campfire
	can("Abu", 0.3, 4.8, { 0, 0.4, 0 }, "3a322d", "Slate")
	for i = 0, 9 do
		local a = math.rad(i * 36)
		local rot = { 0, -(i * 36 + 90), if i % 2 == 0 then 8 else -8 }
		block(
			"BatuApi",
			{ 1.8, 1.2, 1.3 },
			{ 2.8 * math.cos(a), 0.8, 2.8 * math.sin(a) },
			if i % 2 == 0 then "6f6a64" else "857f76",
			"Slate",
			true,
			rot
		)
	end
	for _, angle in LOGS do
		local c, s = math.cos(math.rad(angle)), math.sin(math.rad(angle))
		pole("KayuBakar", { 1.9 * c, 0.6, 1.9 * s }, { -0.3 * c, 2.9, -0.3 * s }, 0.8, "5a3a22", "Wood")
	end
	for _, bara in { { 0.7, 0.4 }, { -0.6, 0.7 }, { 0.1, -0.8 } } do
		can("Bara", 0.4, 1, { bara[1], 0.6, bara[2] }, "ff6a1f", "Neon")
	end

	-- logs to sit on
	for _, angle in LOGS do
		local a = math.rad(angle)
		local x, z = LOG_RADIUS * math.cos(a), LOG_RADIUS * math.sin(a)
		local turn = -(angle + 90)
		local function along(offset: number, y: number): V3
			return { x - offset * math.sin(a), y, z + offset * math.cos(a) }
		end
		add("BatangDuduk", "Cylinder", { 5.8, 1.7, 1.7 }, along(0, 1.35), WOOD, "Wood", true, { 0, turn, 0 })
		for _, side in { -1, 1 } do
			add(
				"PotonganKayu",
				"Cylinder",
				{ 0.15, 1.45, 1.45 },
				along(side * 2.92, 1.35),
				"d2a86a",
				"WoodPlanks",
				false,
				{ 0, turn, 0 }
			)
			block("GanjalKayu", { 0.9, 0.7, 2.1 }, along(side * 1.8, 0.6), "5a3a22", "Wood", false, { 0, turn, 0 })
		end
	end

	-- lesehan: a mat on a low bamboo floor, coffee and fried snacks on the table
	local mx, mz, top = MAT.x, MAT.z, MAT.top
	block("Balai", { 9, top - 0.1, 9 }, { mx, (top - 0.1) / 2, mz }, BAMBOO, "WoodPlanks", true)
	block("Tikar", { 8.2, 0.14, 8.2 }, { mx, top - 0.07, mz }, "b8452f", "Fabric")
	for _, side in { -3.4, 3.4 } do
		block("GarisTikar", { 8.2, 0.06, 0.7 }, { mx, top + 0.02, mz + side }, "e3b04b", "Fabric")
	end
	block("MejaPendek", { 3.4, 0.4, 3.4 }, { mx, top + 1.15, mz }, "a9713f", "WoodPlanks", true)
	for _, sx in { -1.3, 1.3 } do
		for _, sz in { -1.3, 1.3 } do
			block("KakiMeja", { 0.5, 0.95, 0.5 }, { mx + sx, top + 0.48, mz + sz }, "5a3a22", "Wood")
			can("Kopi", 0.6, 0.55, { mx + sx * 0.85, top + 1.65, mz + sz * 0.85 }, "6b2f1e", "Concrete")
		end
	end
	can("Teko", 1, 1.1, { mx, top + 1.85, mz }, "2e8c93", "Metal")
	can("TutupTeko", 0.3, 0.6, { mx, top + 2.45, mz }, "e3b04b", "Metal")
	can("Piring", 0.12, 1.3, { mx - 1, top + 1.41, mz }, "ede6d6", "Concrete")
	for i, at in { { -1.2, -0.2 }, { -0.8, -0.2 }, { -1, 0.25 } } do
		block(
			"Gorengan",
			{ 0.45, 0.35, 0.45 },
			{ mx + at[1], top + 1.62, mz + at[2] },
			"d99a32",
			"Sand",
			false,
			{ 0, i * 30, 0 }
		)
	end
	for i = 0, CUSHIONS - 1 do
		local a = math.rad(i * 360 / CUSHIONS)
		local color = ({ "3f7f5f", "d9a441", "4a6fa5" })[i % 3 + 1]
		local at = { mx + CUSHION_RADIUS * math.cos(a), top + 0.22, mz + CUSHION_RADIUS * math.sin(a) }
		block("Bantal", { 1.8, 0.45, 1.8 }, at, color, "Fabric", false, { 0, -i * 360 / CUSHIONS, 0 })
	end

	-- the gateway with the name, readable from both sides
	for _, side in { -9, 9 } do
		can("TiangGapura", 12.6, 1, { side, 6.1, 22 }, BAMBOO, "Wood", true)
		for _, y in { 3.5, 7 } do
			can("RuasBambu", 0.3, 1.25, { side, y, 22 }, "6e5e2c", "Wood")
		end
		can("Lampion", 1.4, 1.2, { side * 0.86, 7.4, 22 }, "ffb347", "Neon")
	end
	for _, turn in { 0, 180 } do
		local board = block(
			"PapanNama",
			{ 17, 3.2, 0.3 },
			{ 0, 10, if turn == 0 then 22.15 else 21.85 },
			"8a5a33",
			"WoodPlanks",
			false,
			{ 0, turn, 0 }
		)
		board.text, board.textColor = Nongkrong.NAME, CREAM
	end
	for _, y in { 8.25, 11.75 } do
		block("BingkaiNama", { 17.6, 0.4, 0.9 }, { 0, y, 22 }, DARK, "Wood")
	end
	for _, side in { -1, 1 } do
		block(
			"AtapGapura",
			{ 20, 0.45, 2.1 },
			{ 0, 12.6, 22 + side * 0.8 },
			"c9a24b",
			"Fabric",
			false,
			{ side * 28, 0, 0 }
		)
	end
	add("NokGapura", "Cylinder", { 20.4, 0.8, 0.8 }, { 0, 13.1, 22 }, BAMBOO, "Wood")

	-- strings of coloured bulbs over the fire. They only glow: with a light in each, the night here was as bright as day
	local poles = { { 9, 11.5 }, { -6.6, 11.2 }, { -10, -11 }, { 8, -10 }, { 13.4, 1.5 } }
	for i, p in poles do
		can("TiangLampu", 12.4, 0.7, { p[1], 6.1, p[2] }, BAMBOO, "Wood", true)
		can("KakiLampu", 0.9, 1.8, { p[1], 0.6, p[2] }, "7d776e", "Slate", true)
		local q = poles[i % #poles + 1]
		local function hang(t: number): V3
			return { p[1] + (q[1] - p[1]) * t, 12 - 4.8 * t * (1 - t), p[2] + (q[2] - p[2]) * t }
		end
		for step = 0, 3 do
			pole("Kabel", hang(step / 4), hang((step + 1) / 4), 0.2, "3b2f24", "Fabric")
		end
		for n = 1, 7 do
			local at = hang(n / 8)
			local color = ({ "ffd36b", "ff7a59", "7fd4c1" })[(n + i) % 3 + 1]
			at[2] -= 0.55
			can("BohlamHias", 0.95, 0.85, at, color, "Neon")
		end
	end

	-- advice for visitors
	local function advice(text: string, x: number, z: number, yaw: number)
		local a = math.rad(yaw)
		local function put(
			name: string,
			size: V3,
			lx: number,
			y: number,
			color: string,
			material: string,
			solid: boolean?
		)
			return block(
				name,
				size,
				{ x + lx * math.cos(a), y, z - lx * math.sin(a) },
				color,
				material,
				solid,
				{ 0, yaw, 0 }
			)
		end
		for _, side in { -2.2, 2.2 } do
			put("TiangPapan", { 0.5, 5, 0.4 }, side, 2.5, "5a3a22", "Wood", true)
		end
		local board = put("PapanNasihat", { 6, 2.8, 0.5 }, 0, 3.9, "d8b47a", "WoodPlanks", true)
		board.text, board.textColor = text, "2b1b10"
		put("TopiPapan", { 6.5, 0.4, 0.9 }, 0, 5.45, DARK, "Wood")
	end
	advice("DILARANG\nMIKIRIN CICILAN", 6.6, 20.3, 0)
	advice("NGOPI DULU\nKERJA NANTI", 20.3, -8.6, 270)
	advice("MANTAN DILARANG\nDIBAHAS", -18.5, 9, 0)
	advice("SANDAL HILANG\nTANGGUNG SENDIRI", -9.8, -23, 0)

	return parts
end

return Nongkrong
