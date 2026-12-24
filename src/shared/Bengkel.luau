--!strict
-- UBENGKEL, the village motorbike workshop: every part of the model as plain data and no Roblox API, so it runs in Lune
-- and in the Blender preview (assets/bengkel/render_preview.py). server World/BengkelService builds it.
-- Studs; x to the viewer's right, y up from the ground, front +Z, origin in the middle of the footprint.

export type Shape = "Block" | "Cylinder" | "Wedge"
export type PartDef = {
	name: string,
	shape: Shape,
	size: { number },
	at: { number },
	rot: { number }, -- degrees, applied as CFrame.Angles
	color: string,
	material: string,
	solid: boolean,
	text: string?, -- painted on the front (+Z) face
	textColor: string?,
}

local Bengkel = {}

Bengkel.ENABLED = true
Bengkel.NAME = "UBENGKEL"
Bengkel.MODEL = "Ubengkel"

-- "Bengkel motor" in tools/studio/village_denah.py; the plan keeps this ground free. The front faces the west garden road.
Bengkel.SPOT = { x = -300, z = -105, yaw = -70.19 }
Bengkel.WIDTH, Bengkel.DEPTH = 28, 22
Bengkel.MAX_SLOPE = 3 -- ground rising more than this under the floor means the map is not the one planned for

-- The bike being serviced: a copy of the map's own model, on the lift. Another name, so that nobody can ride it off.
Bengkel.BIKE = { template = "motor_bebek", name = "MotorServis", scale = 1.1, at = { -6.5, 1.7, -2 }, yaw = 62 }

local FLOOR = 0.6
local WALL_TOP = 13
local RISE, HALF_SPAN, MIDDLE = 4.2, 7, -4 -- the gable: walls run from z -11 to 3

local RED, CREAM, YELLOW, BLACK = "b23a2e", "ecdfc0", "f2c230", "1d1e22"
local BLUE, STEEL, RUBBER, WOOD = "2f5f8a", "a9aeae", "26262a", "8a5a34"
local WHITE, GREEN, ORANGE, DARK = "f1eee4", "3f8a4a", "d9692b", "4a2f1e"

function Bengkel.parts(): { PartDef }
	local parts: { PartDef } = {}

	local function add(
		name: string,
		shape: Shape,
		size: { number },
		at: { number },
		color: string,
		solid: boolean?,
		rot: { number }?,
		material: string?
	): PartDef
		local def: PartDef = {
			name = name,
			shape = shape,
			size = size,
			at = at,
			rot = rot or { 0, 0, 0 },
			color = color,
			material = material or "SmoothPlastic",
			solid = solid == true,
		}
		table.insert(parts, def)
		return def
	end
	local function block(name, size, at, color, solid: boolean?, material: string?, rot: { number }?)
		return add(name, "Block", size, at, color, solid, rot, material)
	end
	-- a standing cylinder; y is its underside
	local function can(name, x, y, z, radius, height, color, solid: boolean?, material: string?)
		return add(
			name,
			"Cylinder",
			{ height, radius * 2, radius * 2 },
			{ x, y + height / 2, z },
			color,
			solid,
			{ 0, 0, 90 },
			material
		)
	end
	local function sign(def: PartDef, text: string, color: string)
		def.text, def.textColor = text, color
	end

	-- floor, with enough below ground to cover uneven grass
	block("Lantai", { 28, FLOOR + 3, 22 }, { 0, (FLOOR - 3) / 2, 0 }, "a7a297", true, "Concrete")
	block("Tanjakan", { 10, 0.3, 2 }, { -6, 0.15, 11.8 }, "8f8a80", true, "Concrete", { 14, 0, 0 })
	can("NodaOli", -3, FLOOR, 6, 1.5, 0.04, "3a3835")
	can("NodaOli", -8.6, FLOOR, 7.4, 0.9, 0.05, "3a3835")

	-- walls: a red band below, cream above
	local bandTop = 4.2
	local function wall(size: { number }, x: number, z: number)
		local low, high = bandTop - FLOOR, WALL_TOP - bandTop
		block("TembokBawah", { size[1], low, size[2] }, { x, FLOOR + low / 2, z }, RED, true)
		block("Tembok", { size[1], high, size[2] }, { x, bandTop + high / 2, z }, CREAM, true)
	end
	wall({ 28, 0.7 }, 0, -10.65)
	block("ListTembok", { 28, 0.35, 0.2 }, { 0, bandTop, -10.9 }, WHITE)
	for _, x in { -7, 7 } do -- vents at the back
		block("BingkaiAngin", { 5, 2.2, 0.2 }, { x, 9.6, -10.95 }, BLUE)
		for i = 0, 2 do
			block("KisiAngin", { 4.4, 0.35, 0.1 }, { x, 9 + i * 0.6, -11.02 }, BLACK)
		end
	end
	for _, side in { -1, 1 } do
		wall({ 0.7, 13.3 }, side * 13.65, -3.65)
		block("ListTembok", { 0.9, 0.35, 13.4 }, { side * 13.65, bandTop, -3.65 }, WHITE)
		for _, half in { -1, 1 } do
			add(
				"Gunungan",
				"Wedge",
				{ 0.7, RISE, HALF_SPAN },
				{ side * 13.65, WALL_TOP + RISE / 2, MIDDLE + half * HALF_SPAN / 2 },
				CREAM,
				true,
				{ 0, if half < 0 then 0 else 180, 0 }
			)
		end
	end
	for _, x in { -13.3, 3, 13.3 } do
		block("Tiang", { 1.2, WALL_TOP - FLOOR, 1.2 }, { x, (WALL_TOP + FLOOR) / 2, 2.7 }, BLUE, true)
	end
	block("Balok", { 28, 1.2, 1 }, { 0, WALL_TOP - 0.6, 2.7 }, BLUE, true)
	-- the shutter, rolled up over the bay
	add("RollingDoor", "Cylinder", { 15, 1.7, 1.7 }, { -5.2, 11, 1.6 }, STEEL, false, nil, "Metal")
	block("RollingDoorUjung", { 15, 1.1, 0.2 }, { -5.2, 10, 2.4 }, STEEL, false, "Metal")

	-- the waves of a tin sheet: ribs on its upper side, given the sheet's own middle, tilt and thickness
	local function ribs(
		count: number,
		gap: number,
		length: number,
		y: number,
		z: number,
		tilt: number,
		thick: number,
		color
	)
		local lift, lean = thick / 2 + 0.04, math.rad(tilt)
		for i = 0, count - 1 do
			local x = (i - (count - 1) / 2) * gap
			local at = { x, y + lift * math.cos(lean), z + lift * math.sin(lean) }
			block("GelombangSeng", { 0.4, 0.2, length }, at, color, false, "Metal", { tilt, 0, 0 })
		end
	end

	-- tin roof
	local run = 8.7
	local angle = math.deg(math.atan(RISE / HALF_SPAN))
	local along = run / math.cos(math.rad(angle))
	for _, half in { -1, 1 } do
		block(
			"AtapSeng",
			{ 30.4, 0.4, along },
			{ 0, WALL_TOP + RISE - run / 2 * RISE / HALF_SPAN + 0.24, MIDDLE + half * run / 2 },
			if half > 0 then "a5543a" else "96492f",
			true,
			"Metal",
			{ half * angle, 0, 0 }
		)
		local y = WALL_TOP + RISE - run / 2 * RISE / HALF_SPAN + 0.24
		ribs(13, 2.3, along, y, MIDDLE + half * run / 2, half * angle, 0.4, if half > 0 then "8c4530" else "7f3c27")
	end
	block("Nok", { 30.6, 0.5, 1.1 }, { 0, WALL_TOP + RISE + 0.45, MIDDLE }, "7b3b28")

	-- canopy over the apron, its lowest edge above 9 studs
	block("Kanopi", { 29, 0.3, 8.9 }, { 0, 10.75, 7.25 }, STEEL, true, "Metal", { 14.5, 0, 0 })
	ribs(12, 2.4, 8.9, 10.75, 7.25, 14.5, 0.3, "8d9494")
	block("KanopiTambal", { 5, 0.12, 4 }, { 8.4, 10.8, 8 }, "9a5a36", false, "Metal", { 14.5, 0, 0 })
	for _, x in { -13.2, 13.2 } do
		block("TiangKanopi", { 0.6, 9.2, 0.6 }, { x, FLOOR + 4.6, 10.4 }, BLUE, true)
		block("KakiTiang", { 1.2, 1, 1.2 }, { x, FLOOR + 0.5, 10.4 }, YELLOW, true)
	end
	block("BalokKanopi", { 27, 0.5, 0.5 }, { 0, 9.6, 10.4 }, BLUE)

	-- the name, over the canopy
	for _, x in { -8, 8 } do
		block("PenyanggaPapan", { 0.5, 3.4, 0.5 }, { x, 12.4, 6.4 }, DARK)
	end
	block("BingkaiPapan", { 21.4, 5.4, 0.4 }, { 0, 14.6, 6.75 }, YELLOW)
	sign(block("PapanNama", { 20.6, 3.7, 0.4 }, { 0, 15.05, 6.95 }, BLACK), Bengkel.NAME, YELLOW)
	for i = 0, 19 do -- chequered flag along the foot of the board
		local color = if i % 2 == 0 then WHITE else RED
		block("Kotak", { 1.03, 0.9, 0.4 }, { -9.785 + i * 1.03, 12.7, 6.95 }, color)
	end

	-- the service bay: lift, tool board, tool chest
	local bike = Bengkel.BIKE
	block("MejaLift", { 3, 0.35, 8.2 }, { bike.at[1], 1.52, bike.at[3] }, BLUE, true, "Metal", { 0, bike.yaw, 0 })
	block(
		"KakiLift",
		{ 1.8, 0.8, 5 },
		{ bike.at[1], FLOOR + 0.4, bike.at[3] },
		BLACK,
		true,
		"Metal",
		{ 0, bike.yaw, 0 }
	)
	block("PapanAlat", { 11, 4.6, 0.2 }, { -6, 7.4, -10.2 }, WOOD, false, "Wood")
	for i = 0, 6 do
		local length = 1.4 + i * 0.27
		local x = -10.4 + i * 1.1
		block("Kunci", { 0.26, length, 0.14 }, { x, 9.1 - length / 2, -10.03 }, "c9ced2", false, "Metal")
		for _, y in { 9.1, 9.1 - length } do
			add(
				"KepalaKunci",
				"Cylinder",
				{ 0.2, 0.62, 0.62 },
				{ x, y, -10.02 },
				"c9ced2",
				false,
				{ 0, 90, 0 },
				"Metal"
			)
		end
	end
	for i, color in { RED, YELLOW, GREEN } do
		local x = -2.75 + (i - 1) * 0.8
		block("Obeng", { 0.4, 0.9, 0.3 }, { x, 8.8, -10 }, color)
		block("BatangObeng", { 0.14, 1.3, 0.14 }, { x, 7.7, -10 }, "c9ced2", false, "Metal")
	end
	block("LemariAlat", { 4.4, 3, 1.9 }, { -10.6, FLOOR + 1.7, -9.2 }, RED, true)
	for i = 0, 2 do
		block("Laci", { 4, 0.78, 0.1 }, { -10.6, FLOOR + 0.8 + i * 0.92, -8.22 }, "8f2c23")
		block("GaganganLaci", { 1.6, 0.16, 0.16 }, { -10.6, FLOOR + 0.95 + i * 0.92, -8.12 }, STEEL, false, "Metal")
	end

	-- compressor
	add("TabungKompresor", "Cylinder", { 5, 2.2, 2.2 }, { -2, 2.5, -9 }, ORANGE, true)
	for _, x in { -4.55, 0.55 } do
		add("TutupTabung", "Cylinder", { 0.4, 1.7, 1.7 }, { x, 2.5, -9 }, ORANGE)
	end
	for _, x in { -3.6, -0.4 } do
		block("KakiKompresor", { 0.4, 1, 1.8 }, { x, 1.1, -9 }, BLACK)
	end
	block("MesinKompresor", { 1.7, 1.3, 1.4 }, { -2.9, 4.2, -9 }, BLACK, false, "Metal")
	add("RodaMesin", "Cylinder", { 0.35, 1.9, 1.9 }, { -1.2, 4.3, -9 }, STEEL, false, nil, "Metal")

	-- a tyre: rubber, the rim and the hub, standing (its axle along +Z) or lying
	local function tyre(x: number, y: number, z: number, radius: number, lying: boolean, solid: boolean?)
		local rot = if lying then { 0, 0, 90 } else { 0, 90, 0 }
		for _, ring in { { 0.9, radius, RUBBER }, { 0.96, radius * 0.66, "5c5f63" }, { 1.02, radius * 0.56, BLACK } } do
			local width, r = ring[1] :: number, ring[2] :: number
			add(
				"Ban",
				"Cylinder",
				{ width, r * 2, r * 2 },
				{ x, y, z },
				ring[3] :: string,
				solid and ring[3] == RUBBER,
				rot
			)
		end
	end
	for i = 0, 3 do
		tyre(-11.7 + (i % 2) * 0.3, FLOOR + 0.45 + i * 1.02, 8.2 - (i % 2) * 0.2, 1.5, true, true)
	end
	for i = 0, 1 do
		tyre(-11.9 + i * 0.3, FLOOR + 0.45 + i * 1.02, 4.9, 1.4, true, true)
	end
	block("PipaBan", { 9, 0.25, 0.25 }, { 8.2, 11.6, -9.6 }, STEEL, false, "Metal")
	for i = 0, 2 do
		tyre(5.4 + i * 2.9, 10.3, -9.6, 1.3, false)
	end

	-- counter and spare parts
	block("Meja", { 7.6, 3, 1.8 }, { 9.2, FLOOR + 1.5, 0.6 }, WOOD, true, "WoodPlanks")
	block("AtasMeja", { 8.2, 0.35, 2.4 }, { 9.2, FLOOR + 3.17, 0.6 }, DARK, true, "Wood")
	sign(block("TulisanMeja", { 6.4, 1.5, 0.1 }, { 9.2, 2.3, 1.55 }, WHITE), "KASBON? BESOK AJA", RED)
	block("KotakUang", { 1.6, 0.9, 1.2 }, { 11.6, 4.4, 0.5 }, GREEN)
	can("Kopi", 7, 3.95, 0.8, 0.32, 0.65, WHITE)
	local stock = { RED, YELLOW, BLUE, GREEN, WHITE, ORANGE }
	for row = 0, 1 do
		local y = 3 + row * 2.6
		block("Rak", { 9, 0.3, 1.6 }, { 8.2, y, -9.5 }, WOOD, true, "Wood")
		for i = 0, 6 do
			local x = 4.5 + i * 1.23
			local color = stock[(i + row * 2) % #stock + 1]
			if (i + row) % 3 == 2 then
				block("DusOnderdil", { 1, 0.9, 1 }, { x, y + 0.6, -9.5 }, color)
			else
				block("BotolOli", { 0.7, 1.2, 0.5 }, { x, y + 0.75, -9.4 }, color)
				can("TutupOli", x + 0.15, y + 1.35, -9.4, 0.16, 0.25, BLACK)
			end
		end
	end
	for _, x in { 3.8, 12.6 } do
		block("TiangRak", { 0.3, 5.3, 1.6 }, { x, FLOOR + 2.65, -9.5 }, DARK, true, "Wood")
	end

	-- petrol by the bottle
	block("RakBensin", { 4.6, 0.3, 1.5 }, { 10.4, 3, 8.8 }, WOOD, true, "Wood")
	block("RakBensin", { 4.6, 0.3, 1.5 }, { 10.4, 1.3, 8.8 }, WOOD, true, "Wood")
	for _, x in { 8.2, 12.6 } do
		block("TiangBensin", { 0.3, 5.9, 1.5 }, { x, FLOOR + 2.95, 8.8 }, DARK, true, "Wood")
	end
	for i = 0, 3 do
		local x = 8.95 + i * 0.97
		can("Bensin", x, 3.15, 8.8, 0.36, 1.1, "9ccf3f")
		can("LeherBotol", x, 4.25, 8.8, 0.16, 0.5, "9ccf3f")
		can("SumbatBotol", x, 4.75, 8.8, 0.2, 0.18, RED)
	end
	sign(block("PapanBensin", { 4.9, 1.2, 0.25 }, { 10.4, 6.6, 9.3 }, RED), "BENSIN ECERAN", WHITE)

	-- the puncture corner: water tub, stool, bench for those who wait
	can("Baskom", -7.6, FLOOR, 8.4, 1.3, 0.9, BLUE, true)
	can("Air", -7.6, FLOOR + 0.9, 8.4, 1.12, 0.03, "8fc4dc")
	block("Dingklik", { 1.6, 0.3, 1.2 }, { -5.3, 1.7, 7 }, GREEN, true)
	for _, x in { -5.9, -4.7 } do
		block("KakiDingklik", { 0.3, 1, 1 }, { x, 1.1, 7 }, GREEN)
	end
	block("Bangku", { 5.4, 0.35, 1.6 }, { 5, 2.5, 5.6 }, WOOD, true, "Wood")
	for _, x in { 2.8, 7.2 } do
		block("KakiBangku", { 0.4, 1.8, 1.4 }, { x, 1.5, 5.6 }, DARK, false, "Wood")
	end

	-- the roadside board: every workshop fixes flats around the clock, in theory
	block("KakiPapan", { 0.5, 7.6, 0.5 }, { -13, 3.8, 12.4 }, DARK, true, "Wood")
	sign(block("PapanTambal", { 5.4, 2.2, 0.3 }, { -13, 6.6, 12.75 }, YELLOW), "TAMBAL BAN", BLACK)
	sign(block("PapanJam", { 5.4, 1.1, 0.3 }, { -13, 4.9, 12.75 }, WHITE), "24 JAM (KALAU BANGUN)", RED)

	block("LampuNeon", { 5, 0.25, 0.4 }, { -5.5, 12.4, -4 }, "fff6dc", false, "Neon")
	return parts
end

return Bengkel
