--!strict
-- The old workshop in the kampung: a shed of second-hand tin sheets, a tarpaulin and an earth floor. Plain part data like
-- Shared/MesinModel (axes: x to the viewer's right, front +Z), built by server World/BengkelService.

local MesinModel = require(script.Parent.MesinModel)

type PartDef = MesinModel.PartDef

local BengkelJadul = {}

BengkelJadul.ENABLED = true
BengkelJadul.NAME = "bengkel jadul"
BengkelJadul.MODEL = "BengkelJadul"

-- "Bengkel motor" in tools/studio/village_lahan.py; the plan keeps 28 x 22 free here. The front faces the west garden road.
BengkelJadul.SPOT = { x = -300, z = -105, yaw = -70.19 }
BengkelJadul.WIDTH, BengkelJadul.DEPTH = 18, 18
BengkelJadul.MAX_SLOPE = 3
BengkelJadul.BIKE = { template = "motor_bebek", name = "MotorServis", scale = 1.1, at = { -3.4, 0.2, -1.6 }, yaw = 38 }

-- UBENGKEL used to stand on this ground. In a map where it still does the shed waits: it is built once UBENGKEL is this far away.
BengkelJadul.APART = 40

function BengkelJadul.free(x: number, z: number): boolean
	local spot = BengkelJadul.SPOT
	return math.sqrt((x - spot.x) ^ 2 + (z - spot.z) ^ 2) >= BengkelJadul.APART
end

local FLOOR = 0.2
local BACK, FRONT = -8, 2.5 -- the shed; the tarpaulin reaches on to z 8.4
local SLOPE = 0.2 -- the roof rises to the front

local WOOD, DARK, BAMBOO = "7d5a3a", "4a3222", "b59a5b"
local RUBBER, BLACK, STEEL, BLUE = "26262a", "1d1e22", "8e9494", "2c62a0"
-- sheets from five different roofs: { colour, material }
local TIN = {
	{ "9aa09f", "Metal" },
	{ "8a5638", "CorrodedMetal" },
	{ "a3a69f", "Metal" },
	{ "6f8f86", "Metal" }, -- once painted green
	{ "7a4a30", "CorrodedMetal" },
}

local function roofAt(z: number): number
	return 10.8 + SLOPE * z
end

function BengkelJadul.parts(): { PartDef }
	local parts: { PartDef } = {}

	local function add(
		name: string,
		shape: MesinModel.Shape,
		size: { number },
		at: { number },
		color: string,
		material: string?,
		solid: boolean?,
		rot: { number }?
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
	local function block(name, size, at, color, material: string?, solid: boolean?, rot: { number }?)
		return add(name, "Block", size, at, color, material, solid, rot)
	end
	-- a standing cylinder; y is its underside
	local function can(name, x, y, z, radius, height, color, material: string?, solid: boolean?)
		local size, at = { height, radius * 2, radius * 2 }, { x, y + height / 2, z }
		return add(name, "Cylinder", size, at, color, material, solid, { 0, 0, 90 })
	end

	-- trodden, oily earth
	block("LantaiTanah", { 18, FLOOR + 1.5, 17.4 }, { 0, (FLOOR - 1.5) / 2, -0.1 }, "7b6248", "Ground", true)
	can("NodaOli", -1.2, FLOOR, 1.4, 1.7, 0.03, "3b322a")
	can("NodaOli", 3.4, FLOOR, 4.6, 0.9, 0.04, "3b322a")

	-- frame
	for _, x in { -8.4, 0, 8.4 } do
		for _, z in { BACK + 0.5, FRONT } do
			if x ~= 0 or z < 0 then
				local top = roofAt(z) - 0.1
				block("Tiang", { 0.55, top, 0.55 }, { x, top / 2, z }, WOOD, "Wood", true)
			end
		end
	end
	for _, z in { BACK + 0.5, FRONT } do
		block("Balok", { 17.6, 0.45, 0.45 }, { 0, roofAt(z) - 0.25, z }, DARK, "Wood")
	end

	-- a sheet standing against the frame, never quite straight; along is "x" (back wall) or "z" (side walls)
	local function sheet(index: number, along: string, x: number, z: number, width: number, top: number)
		local tin = TIN[index % #TIN + 1]
		local lean = ({ 1.2, -0.8, 0.4, -1.5 })[index % 4 + 1]
		local bottom = 0.1 + (index * 7 % 3) * 0.12
		local height = top - bottom
		local y = bottom + height / 2
		if along == "x" then
			block("Seng", { width, height, 0.12 }, { x, y, z }, tin[1], tin[2], true, { 0, 0, lean })
		else
			block("Seng", { 0.12, height, width }, { x, y, z }, tin[1], tin[2], true, { lean, 0, 0 })
		end
		for _, offset in { -0.7, 0, 0.7 } do
			if along == "x" then
				local at = { x + offset, y, z }
				block("GelombangSeng", { 0.22, height, 0.28 }, at, tin[1], tin[2], false, { 0, 0, lean })
			else
				local at = { x, y, z + offset }
				block("GelombangSeng", { 0.28, height, 0.22 }, at, tin[1], tin[2], false, { lean, 0, 0 })
			end
		end
	end
	for i = 0, 6 do
		sheet(i, "x", -7.5 + i * 2.5, BACK + (i % 2) * 0.12, 2.65, roofAt(BACK) - 0.05 - (i * 5 % 3) * 0.12)
	end
	for i = 0, 3 do
		local z = BACK + 1.4 + i * 2.45
		sheet(i + 2, "z", -8.75 + (i % 2) * 0.12, z, 2.6, roofAt(z - 1.2) - 0.05)
		if i ~= 2 then -- one sheet has gone from the right side: light, and a way out
			sheet(i + 4, "z", 8.75 - (i % 2) * 0.12, z, 2.6, roofAt(z - 1.2) - 0.05)
		end
	end

	-- roof: loose sheets, held down by old tyres and a stone
	local tilt = -math.deg(math.atan(SLOPE))
	local middle = (BACK + FRONT) / 2
	for i = 0, 6 do
		local tin = TIN[(i * 2 + 1) % #TIN + 1]
		local length = 12.6 + (i * 3 % 4) * 0.25
		local x, y = -7.95 + i * 2.65, roofAt(middle) + 0.12 + (i % 2) * 0.1
		block("AtapSeng", { 2.85, 0.12, length }, { x, y, middle }, tin[1], tin[2], true, { tilt, 0, 0 })
		for _, offset in { -0.8, 0, 0.8 } do
			local at = { x + offset, y + 0.08, middle }
			block("GelombangSeng", { 0.26, 0.2, length }, at, tin[1], tin[2], false, { tilt, 0, 0 })
		end
	end
	block("Batu", { 1.3, 0.8, 1 }, { 6.6, roofAt(-6) + 0.6, -6 }, "77736b", "Slate", false, { 8, 30, 4 })

	-- tarpaulin on two bamboo poles
	block("Terpal", { 17, 0.1, 6 }, { 0, 10.15, 5.5 }, BLUE, "Fabric", true, { 11.7, 0, 0 })
	block("TerpalTambal", { 2.4, 0.06, 1.8 }, { 4.6, 10.05, 6.4 }, "d98a2b", "Fabric", false, { 11.7, 12, 0 })
	for _, x in { -8, 8 } do
		can("TiangBambu", x, 0, 8, 0.24, 9.5, BAMBOO, "Wood", true)
	end
	block("BambuTerpal", { 17, 0.3, 0.3 }, { 0, 9.5, 8 }, BAMBOO, "Wood")

	-- the name, by hand on two planks and not level
	for _, x in { -3.4, 3.2 } do
		block("PenyanggaPapan", { 0.35, 2.8, 0.35 }, { x, 12.4, 3 }, DARK, "Wood")
	end
	block("PapanBelakang", { 10.4, 2.5, 0.25 }, { -0.1, 12.95, 3.2 }, WOOD, "WoodPlanks", false, { 0, 0, 2.5 })
	local name = block("PapanNama", { 9.8, 2.1, 0.2 }, { -0.1, 12.95, 3.35 }, "e4d9bd", "Wood", false, { 0, 0, 2.5 })
	name.text, name.textColor = "BENGKEL", "a3271d"
	block("KakiPapan", { 0.35, 4.2, 0.35 }, { 6.3, 2.1, 8.2 }, DARK, "Wood", true)
	local note = block("PapanCatatan", { 4.6, 1.8, 0.2 }, { 6.3, 3.9, 8.45 }, "e4d9bd", "Wood", false, { 0, 0, -3 })
	note.text, note.textColor = "SISA BAUT = BONUS", BLACK

	-- a tyre: rubber, the rim and the hub, standing (its axle along +Z) or lying
	local function tyre(x: number, y: number, z: number, radius: number, rot: { number }, solid: boolean?)
		for _, ring in { { 0.8, radius, RUBBER }, { 0.86, radius * 0.66, "5c5f63" }, { 0.92, radius * 0.56, BLACK } } do
			local r = ring[2] :: number
			local rubber = ring[3] == RUBBER
			local size = { ring[1] :: number, r * 2, r * 2 }
			add("Ban", "Cylinder", size, { x, y, z }, ring[3] :: string, nil, solid and rubber, rot)
		end
	end
	local lying, standing = { 0, 0, 90 }, { 0, 90, 0 }
	for i = 0, 2 do
		tyre(-6.9 + (i % 2) * 0.3, FLOOR + 0.4 + i * 0.86, 4.4, 1.35, lying, true)
	end
	tyre(-5.2, roofAt(-4.5) + 0.74, -4.5, 1.3, { tilt, 0, 90 }, false)
	tyre(3.2, roofAt(-1) + 0.74, -1, 1.3, { tilt, 0, 90 }, false)
	tyre(-6.3, 6.6, BACK + 0.65, 1.2, standing, false)
	tyre(-3.4, 6.9, BACK + 0.65, 1.1, standing, false)

	-- workbench: planks on two drums, with a vice and tins of bolts
	for _, x in { 2.6, 6.8 } do
		can("DrumMeja", x, FLOOR, -6.3, 0.95, 2.9, "7a4a30", "CorrodedMetal", true)
	end
	block("PapanMeja", { 7, 0.3, 2.2 }, { 4.7, 3.25, -6.3 }, WOOD, "WoodPlanks", true)
	block("Ragum", { 0.9, 0.6, 0.7 }, { 2.4, 3.7, -5.8 }, STEEL, "Metal")
	block("RagumRahang", { 0.3, 0.5, 0.9 }, { 2.15, 4.2, -5.8 }, STEEL, "Metal")
	block("RagumRahang", { 0.3, 0.5, 0.9 }, { 2.75, 4.2, -5.8 }, STEEL, "Metal")
	for i, color in { "a3271d", "c9a227", "8e9494" } do
		can("KalengBaut", 3.9 + i * 0.85, 3.4, -6.5 + (i % 2) * 0.5, 0.32, 0.75, color, "Metal")
	end
	-- spanners on nails in the back wall
	for i = 0, 4 do
		local length = 1 + i * 0.22
		local x = 3 + i * 0.8
		block("Kunci", { 0.24, length, 0.12 }, { x, 7.6 - length / 2, BACK + 0.35 }, "b9bec0", "Metal")
		block("KepalaKunci", { 0.46, 0.4, 0.14 }, { x, 7.6, BACK + 0.35 }, "b9bec0", "Metal")
	end
	-- exhaust pipes leaning in the corner
	for i = 0, 2 do
		local at = { 8 - i * 0.45, 3.1, -4.2 + i * 0.3 }
		add("Knalpot", "Cylinder", { 5.8, 0.36, 0.36 }, at, STEEL, "CorrodedMetal", false, { 0, 0, 84 })
	end

	-- drum of used oil, an engine on a crate, the puncture tub and a stool
	can("DrumOli", 7.2, FLOOR, 1.2, 1.1, 3.3, "2d4f73", "CorrodedMetal", true)
	can("OliBekas", 7.2, FLOOR + 3.3, 1.2, 0.95, 0.03, BLACK)
	block("PetiMesin", { 2, 1.2, 1.6 }, { 6.6, FLOOR + 0.6, 4.6 }, BAMBOO, "WoodPlanks", true)
	block("Mesin", { 1.3, 0.8, 0.9 }, { 6.5, FLOOR + 1.6, 4.6 }, STEEL, "Metal")
	can("SilinderMesin", 6.9, FLOOR + 1.9, 4.6, 0.34, 0.8, "6c7172", "Metal")
	can("Baskom", -3.9, FLOOR, 6, 1.15, 0.75, "a3271d", nil, true)
	can("Air", -3.9, FLOOR + 0.75, 6, 0.98, 0.03, "7fa9b8")
	block("Dingklik", { 1.5, 0.25, 1 }, { -1.6, 1.25, 6.2 }, WOOD, "Wood", true)
	for _, x in { -2.1, -1.1 } do
		block("KakiDingklik", { 0.2, 0.95, 0.85 }, { x, 0.67, 6.2 }, DARK, "Wood")
	end
	block("KotakAlat", { 2, 0.7, 1 }, { 0.4, FLOOR + 0.35, -4.4 }, WOOD, "Wood", false, { 0, 20, 0 })

	-- one bulb on its wire (World/PartKit lights parts of this name)
	block("Kabel", { 0.07, 1.6, 0.07 }, { 0.6, 9.5, -2 }, BLACK)
	can("LampuNeon", 0.6, 8.35, -2, 0.22, 0.4, "ffe2a0", "Neon")
	return parts
end

return BengkelJadul
