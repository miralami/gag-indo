--!strict
-- What each machine of Config/Mesin looks like in the yard, as plain part data (the format PartKit builds), and where
-- it stands. First versions out of parts, to be replaced by real models: give the model the tier's id as its name in
-- ServerStorage.MesinModels and it is used instead.
-- Studs; front +Z, origin on the ground in the middle. Spots are in the yard's frame of tools/studio/village_lahan.py:
-- x to the right, z towards the gate; `room` is the free ground they were given, x by z.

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

local MesinModel = {}

MesinModel.FOLDER = "MesinModels"
-- The garden's middle in the yard's frame: a plot's `frame` starts there (server Farm/PlotService).
MesinModel.GARDEN = { x = -31, z = 46 }

export type Spot = { x: number, z: number, yaw: number, room: { number } }

MesinModel.spots = {
	lumbung = { x = 44.5, z = 63, yaw = -90, room = { 8, 8 } },
	tanam = { x = 56, z = 74.5, yaw = -90, room = { 8, 13 } },
	panen = { x = 56, z = 84, yaw = -90, room = { 9, 13 } },
	air = { x = -9, z = -8, yaw = 90, room = { 14, 14 } },
	bibit = { x = 19, z = 70, yaw = -90, room = { 6, 4 } },
	angkut = { x = 25, z = 85.6, yaw = -90, room = { 7, 16 } },
	dapur = { x = 22, z = 25, yaw = -90, room = { 8, 7 } },
	semprot = { x = -1.5, z = -21, yaw = 90, room = { 5, 5 } },
} :: { [string]: Spot }

local WOOD, DARKWOOD, STEEL, RUBBER, RED, BLUE = "8a5a34", "5f3c22", "a9aeae", "26262a", "b23a2e", "2f6f9f"
local GREEN, YELLOW, CREAM, SEED, BRICK, SLIME = "3f7a3f", "e0a92e", "ecdfc0", "7fb04a", "9c5a3c", "8fd14a"

type Add = (string, Shape, { number }, { number }, string, { number }?, string?, boolean?) -> PartDef

local function wheel(add: Add, x: number, z: number, radius: number, wide: number)
	-- a cylinder's axis is X
	add("Roda", "Cylinder", { wide, radius * 2, radius * 2 }, { x, radius, z }, RUBBER)
	add("Velg", "Cylinder", { wide + 0.1, radius, radius }, { x, radius, z }, YELLOW, nil, "Metal")
end

local function truckBody(add: Add, long: number, colour: string, wall: number)
	for _, z in { -long * 0.3, long * 0.3 } do
		for _, x in { -2.5, 2.5 } do
			wheel(add, x, z, 1.25, 0.9)
		end
	end
	add("Sasis", "Block", { 4.6, 0.6, long }, { 0, 1.9, 0 }, RUBBER, nil, "Metal", true)
	add("Kabin", "Block", { 5.6, 2.2, long * 0.3 }, { 0, 3.3, long * 0.33 }, colour, nil, "Metal", true)
	add("Kaca", "Block", { 5.2, 1.7, long * 0.22 }, { 0, 5.2, long * 0.32 }, "9fc3d6", nil, "Glass")
	add("Atap", "Block", { 5.6, 0.3, long * 0.27 }, { 0, 6.2, long * 0.32 }, colour, nil, "Metal")
	add("Bak", "Block", { 5.6, 0.4, long * 0.6 }, { 0, 2.4, -long * 0.18 }, WOOD, nil, "WoodPlanks", true)
	for _, x in { -2.7, 2.7 } do
		add("Dinding", "Block", { 0.3, wall, long * 0.6 }, { x, 2.5 + wall / 2, -long * 0.18 }, colour, nil, "Metal")
		add("Lampu", "Cylinder", { 0.3, 0.8, 0.8 }, { x * 0.7, 3.2, long * 0.485 }, CREAM, { 0, 90, 0 }, "Neon")
	end
	add("Pintu", "Block", { 5.6, wall, 0.3 }, { 0, 2.5 + wall / 2, -long * 0.48 }, colour, nil, "Metal")
end

local function sacks(add: Add, places: { { number } })
	for index, at in places do
		add("Karung", "Block", { 2.6, 1.3, 1.8 }, at, "cdb58a", { 0, index * 23 % 20 - 10, 0 }, "Fabric")
	end
end

local BUILD: { [string]: (Add) -> () } = {
	lumbung_kayu = function(add)
		add("Alas", "Block", { 6, 0.5, 5 }, { 0, 0.4, 0 }, DARKWOOD, nil, "WoodPlanks", true)
		sacks(add, { { -1.4, 1.3, -1 }, { 1.4, 1.3, -1 }, { -1.4, 1.3, 1 }, { 1.4, 1.3, 1 }, { 0, 2.6, 0 } })
	end,
	lumbung_besar = function(add)
		add("Tabung", "Cylinder", { 8, 5.6, 5.6 }, { 0, 5, 0 }, STEEL, { 0, 0, 90 }, "CorrodedMetal", true)
		add("Tutup", "Cylinder", { 0.8, 6.2, 6.2 }, { 0, 9.3, 0 }, RED, { 0, 0, 90 }, "Metal")
		add("Puncak", "Cylinder", { 0.8, 3.4, 3.4 }, { 0, 10, 0 }, RED, { 0, 0, 90 }, "Metal")
		add("Pintu", "Block", { 2, 3, 0.4 }, { 0, 2.6, 2.7 }, DARKWOOD, nil, "WoodPlanks")
		add("Alas", "Block", { 6.4, 1, 6.4 }, { 0, 0.5, 0 }, "8d8a80", nil, "Concrete", true)
	end,
	gudang_beras = function(add)
		for _, x in { -1.95, 1.95 } do
			add("Tabung", "Cylinder", { 13, 3.7, 3.7 }, { x, 7.5, 0 }, STEEL, { 0, 0, 90 }, "DiamondPlate", true)
			add("Tutup", "Cylinder", { 0.9, 4, 4 }, { x, 14.4, 0 }, YELLOW, { 0, 0, 90 }, "Metal")
		end
		add("Pipa", "Block", { 5, 0.6, 0.6 }, { 0, 15.2, 0 }, RED, nil, "Metal")
		add("Alas", "Block", { 7.8, 1, 5 }, { 0, 0.5, 0 }, "8d8a80", nil, "Concrete", true)
		local sign = add("Papan", "Block", { 5, 1.8, 0.3 }, { 0, 5, 2.1 }, CREAM, nil, "WoodPlanks")
		sign.text, sign.textColor = "BERAS JURAGAN", RED
	end,
	bajak = function(add)
		add("Batang", "Block", { 0.5, 0.5, 9 }, { 0, 1.9, 0.5 }, WOOD, { 8, 0, 0 })
		add("Pasangan", "Block", { 5.5, 0.6, 0.6 }, { 0, 1.4, 5 }, DARKWOOD)
		add("Gagang", "Block", { 0.5, 3.6, 0.5 }, { 0, 2.9, -4 }, WOOD, { -18, 0, 0 })
		add("Mata", "Wedge", { 1.3, 1.5, 2 }, { 0, 0.8, -2.8 }, STEEL, { 0, 180, 0 }, "Metal")
	end,
	traktor = function(add)
		wheel(add, -1.8, 1, 1.6, 0.9)
		wheel(add, 1.8, 1, 1.6, 0.9)
		add("Mesin", "Block", { 2.2, 1.8, 3 }, { 0, 2.6, 2.2 }, RED, nil, "Metal", true)
		add("Tangki", "Cylinder", { 1.8, 1.3, 1.3 }, { 0, 4, 2 }, YELLOW, nil, "Metal")
		add("Knalpot", "Block", { 0.4, 1.8, 0.4 }, { 0.8, 4.4, 3.2 }, RUBBER, nil, "Metal")
		for _, x in { -1, 1 } do
			add("Stang", "Block", { 0.3, 0.3, 5.4 }, { x, 3.5, -2 }, STEEL, { 14, 0, 0 }, "Metal")
		end
		add("Garu", "Block", { 4.6, 0.9, 1.2 }, { 0, 0.8, -1.6 }, STEEL, nil, "DiamondPlate")
	end,
	traktor_besar = function(add)
		wheel(add, -2.7, -2, 2.4, 1.3)
		wheel(add, 2.7, -2, 2.4, 1.3)
		wheel(add, -2.2, 3.4, 1.4, 0.9)
		wheel(add, 2.2, 3.4, 1.4, 0.9)
		add("Mesin", "Block", { 2.8, 2.4, 5.4 }, { 0, 3.5, 2.6 }, BLUE, nil, "Metal", true)
		add("Badan", "Block", { 3.6, 1.6, 3.6 }, { 0, 3.2, -2 }, BLUE, nil, "Metal", true)
		add("Kursi", "Block", { 1.8, 1.8, 0.5 }, { 0, 4.9, -3 }, RUBBER)
		add("Setir", "Cylinder", { 0.25, 1.4, 1.4 }, { 0, 5.2, -0.6 }, RUBBER, { 0, 0, 65 })
		add("Knalpot", "Block", { 0.45, 2.6, 0.45 }, { 0.8, 5.8, 3.6 }, RUBBER, nil, "Metal")
		for _, x in { -1.7, 1.7 } do
			add("Tiang", "Block", { 0.3, 4.2, 0.3 }, { x, 6, -3.4 }, STEEL, nil, "Metal")
			add("Tiang", "Block", { 0.3, 4.2, 0.3 }, { x, 6, -0.8 }, STEEL, nil, "Metal")
		end
		add("Atap", "Block", { 4.4, 0.35, 3.8 }, { 0, 8.2, -2.1 }, YELLOW, nil, "Metal")
		add("Garu", "Block", { 7, 1, 1.4 }, { 0, 1, -5.4 }, STEEL, nil, "DiamondPlate")
	end,
	sabit_besar = function(add)
		for _, x in { -2.5, 2.5 } do
			add("Tiang", "Block", { 0.5, 5, 0.5 }, { x, 2.5, 0 }, DARKWOOD)
		end
		add("Palang", "Block", { 5.6, 0.5, 0.5 }, { 0, 4.6, 0 }, WOOD)
		for _, x in { -1.3, 1.3 } do
			add("Gagang", "Block", { 0.35, 5.4, 0.35 }, { x, 2.8, 0.5 }, WOOD, { 8, 0, 6 })
			add("Bilah", "Wedge", { 0.2, 0.9, 3 }, { x, 5.4, 1.5 }, STEEL, nil, "Metal")
		end
	end,
	mesin_panen = function(add)
		wheel(add, -1.9, -1.4, 1.3, 0.9)
		wheel(add, 1.9, -1.4, 1.3, 0.9)
		add("Badan", "Block", { 3.6, 2.6, 4.4 }, { 0, 3, -1 }, GREEN, nil, "Metal", true)
		add("Corong", "Wedge", { 3.4, 1.6, 2.4 }, { 0, 5, -1.8 }, YELLOW, nil, "Metal")
		add("Pisau", "Cylinder", { 6, 1.6, 1.6 }, { 0, 1, 3 }, RED, nil, "Metal")
		add("Lengan", "Block", { 1.4, 0.6, 2.6 }, { 0, 1.9, 1.9 }, STEEL, { 20, 0, 0 }, "Metal")
		add("Knalpot", "Block", { 0.4, 1.8, 0.4 }, { 1.3, 5.2, 0.6 }, RUBBER, nil, "Metal")
	end,
	mesin_panen_besar = function(add)
		wheel(add, -3, 1, 2, 1.3)
		wheel(add, 3, 1, 2, 1.3)
		wheel(add, -2.4, -4, 1.2, 0.9)
		wheel(add, 2.4, -4, 1.2, 0.9)
		add("Badan", "Block", { 5, 4, 8 }, { 0, 4.6, -1.6 }, GREEN, nil, "Metal", true)
		add("Kabin", "Block", { 3.6, 3, 2.6 }, { 0, 7.6, 1.6 }, "9fc3d6", nil, "Glass")
		add("Atap", "Block", { 4.2, 0.4, 3.2 }, { 0, 9.3, 1.6 }, YELLOW, nil, "Metal")
		add("Bak", "Block", { 4.4, 1.6, 3.6 }, { 0, 7.3, -3.2 }, YELLOW, nil, "Metal")
		add("Corong", "Block", { 0.8, 0.8, 5 }, { 1.9, 8.8, -3 }, YELLOW, { 24, 0, 0 }, "Metal")
		add("Pisau", "Cylinder", { 8.6, 2, 2 }, { 0, 1.2, 5 }, RED, nil, "Metal")
		add("Lengan", "Block", { 3, 0.8, 3 }, { 0, 2.4, 3.4 }, STEEL, { 25, 0, 0 }, "Metal")
		add("Knalpot", "Block", { 0.5, 2.2, 0.5 }, { -1.9, 7.6, -0.4 }, RUBBER, nil, "Metal")
	end,
	pintu_air = function(add)
		for _, x in { -2.4, 2.4 } do
			add("Tembok", "Block", { 1.2, 5, 2 }, { x, 2.5, 0 }, "8d8a80", nil, "Concrete", true)
		end
		add("Palang", "Block", { 6, 0.8, 1.6 }, { 0, 5.4, 0 }, "8d8a80", nil, "Concrete")
		add("Pintu", "Block", { 3.6, 3.4, 0.4 }, { 0, 2, 0 }, BLUE, nil, "Metal", true)
		add("Ulir", "Block", { 0.4, 3, 0.4 }, { 0, 6.8, 0 }, STEEL, nil, "Metal")
		add("Roda", "Cylinder", { 0.3, 2.4, 2.4 }, { 0, 7.8, 0 }, RED, { 0, 0, 90 }, "Metal")
	end,
	pompa = function(add)
		add("Alas", "Block", { 8, 0.6, 6 }, { 0, 0.3, 0 }, "8d8a80", nil, "Concrete", true)
		add("Mesin", "Block", { 3, 2.6, 3 }, { -1.6, 1.9, 0 }, BLUE, nil, "Metal", true)
		add("RodaGila", "Cylinder", { 0.6, 2.8, 2.8 }, { 0.3, 2, 0 }, RED, nil, "Metal")
		add("Pipa", "Cylinder", { 6, 1.2, 1.2 }, { 1.4, 1.6, 1.9 }, STEEL, { 0, 90, 0 }, "Metal")
		add("Knalpot", "Block", { 0.4, 2, 0.4 }, { -2.4, 4.2, -0.8 }, RUBBER, nil, "Metal")
		for _, x in { -3.6, 3.6 } do
			for _, z in { -2.6, 2.6 } do
				add("Tiang", "Block", { 0.5, 7, 0.5 }, { x, 4, z }, WOOD)
			end
		end
		add("Atap", "Block", { 9, 0.4, 7.4 }, { 0, 7.8, 0 }, STEEL, { 8, 0, 0 }, "CorrodedMetal")
	end,
	langganan = function(add)
		add("Rak", "Block", { 5, 0.4, 2 }, { 0, 2, 0 }, WOOD, nil, "WoodPlanks", true)
		for _, x in { -2.2, 2.2 } do
			add("Kaki", "Block", { 0.4, 2, 1.6 }, { x, 1, 0 }, DARKWOOD)
		end
		for x = -1, 1 do
			add("Semai", "Block", { 1.4, 0.7, 1.6 }, { x * 1.6, 2.5, 0 }, SEED, nil, "Grass")
		end
	end,
	agen_bibit = function(add)
		for level = 1, 3 do
			add("Rak", "Block", { 5.6, 0.35, 2 }, { 0, level * 2, 0 }, WOOD, nil, "WoodPlanks", level == 1)
			for x = -1, 1 do
				add("Semai", "Block", { 1.6, 0.8, 1.6 }, { x * 1.8, level * 2 + 0.55, 0 }, SEED, nil, "Grass")
			end
		end
		for _, x in { -2.7, 2.7 } do
			add("Tiang", "Block", { 0.4, 8.6, 1.8 }, { x, 4.3, 0 }, DARKWOOD)
		end
		local sign = add("Papan", "Block", { 5.4, 1.4, 0.3 }, { 0, 8.4, 0.8 }, GREEN)
		sign.text, sign.textColor = "AGEN BIBIT", CREAM
	end,
	gerobak_angkut = function(add)
		wheel(add, -2, 0, 1.6, 0.5)
		wheel(add, 2, 0, 1.6, 0.5)
		add("Bak", "Block", { 3.2, 0.4, 5.4 }, { 0, 2.1, 0 }, WOOD, nil, "WoodPlanks", true)
		for _, x in { -1.6, 1.6 } do
			add("Dinding", "Block", { 0.3, 1.3, 5.4 }, { x, 2.9, 0 }, WOOD, nil, "WoodPlanks")
			add("Gagang", "Block", { 0.3, 0.3, 3.6 }, { x * 0.8, 2.2, 4.2 }, DARKWOOD)
		end
		sacks(add, { { 0, 2.9, -1.2 }, { 0, 2.9, 1 } })
	end,
	pikap = function(add)
		truckBody(add, 13, "4f7f7a", 1.3)
		sacks(add, { { -1.3, 3.2, -4 }, { 1.3, 3.2, -3.6 }, { 0, 3.2, -1.4 } })
	end,
	truk = function(add)
		truckBody(add, 15.6, YELLOW, 3.2)
		sacks(add, { { -1.3, 5.2, -5 }, { 1.3, 5.2, -4.6 }, { 0, 5.4, -1.4 }, { 0, 6.3, -3.6 } })
		local sign = add("Papan", "Block", { 5.4, 1.6, 0.2 }, { 0, 4.4, -7.7 }, CREAM, { 0, 180, 0 })
		sign.text, sign.textColor = "DOA IBU", RED
	end,
	tungku = function(add)
		add("Tungku", "Block", { 4.4, 2.4, 3.2 }, { 0, 1.2, 0 }, BRICK, nil, "Brick", true)
		add("Api", "Block", { 1.6, 1, 0.3 }, { 0, 0.9, 1.6 }, "ff9a3c", nil, "Neon")
		add("Wajan", "Cylinder", { 0.7, 3, 3 }, { 0, 2.7, 0 }, RUBBER, { 0, 0, 90 }, "Metal")
		add("Knalpot", "Block", { 0.9, 4, 0.9 }, { 1.6, 4, -1 }, BRICK, nil, "Brick")
	end,
	penggilingan = function(add)
		add("Badan", "Block", { 5.6, 6, 4.6 }, { 0, 3, 0 }, CREAM, nil, "Metal", true)
		add("Corong", "Wedge", { 3.4, 2.2, 3.4 }, { 0, 7.1, -0.4 }, STEEL, nil, "Metal")
		add("Pipa", "Block", { 1, 1, 2.6 }, { 0, 2.2, 2.7 }, STEEL, { 30, 0, 0 }, "Metal")
		add("Knalpot", "Block", { 0.7, 3.4, 0.7 }, { 2.2, 7.6, -1.4 }, RUBBER, nil, "Metal")
		sacks(add, { { 0, 0.65, 2.6 } })
		local sign = add("Papan", "Block", { 4.8, 1.3, 0.2 }, { 0, 5, 2.4 }, RED)
		sign.text, sign.textColor = "GILING HALUS", CREAM
	end,
	drum_oplosan = function(add)
		add("Drum", "Cylinder", { 4, 3, 3 }, { 0, 2, 0 }, BLUE, { 0, 0, 90 }, "Metal", true)
		add("Isi", "Cylinder", { 0.3, 2.6, 2.6 }, { 0, 4.1, 0 }, SLIME, { 0, 0, 90 }, "Neon")
		add("Selang", "Block", { 0.4, 0.4, 3 }, { 1, 1, 1.2 }, RUBBER, { 20, 30, 0 })
		local sign = add("Label", "Block", { 1.9, 1.1, 0.1 }, { 0, 2.3, 1.5 }, CREAM)
		sign.text, sign.textColor = "PUPUK*", RED
	end,
}

function MesinModel.has(tierId: string): boolean
	return BUILD[tierId] ~= nil
end

function MesinModel.parts(tierId: string): { PartDef }
	local parts: { PartDef } = {}
	local build = BUILD[tierId]
	if build then
		build(function(name, shape, size, at, color, rot, material, solid)
			local def: PartDef = {
				name = name,
				shape = shape,
				size = size,
				at = at,
				rot = rot or { 0, 0, 0 },
				color = color,
				material = material or "Wood",
				solid = solid == true,
			}
			table.insert(parts, def)
			return def
		end)
	end
	return parts
end

return MesinModel
