--!strict
-- What each crop looks like on its tile, as plain part data (no assets): every crop used to be the same
-- pole with a ball on top. Studs, relative to the centre of the tile's top face. The first part is the
-- one the server names "Crop"; the rest are its children.

export type Part = {
	size: { number },
	pos: { number },
	rot: { number }, -- degrees
	color: { number },
	shape: "Block" | "Ball" | "Cylinder",
	leaf: boolean, -- turns sickly green when the crop is hot (oplosan)
}

local CropShapes = {}

local LEAF = { 74, 150, 58 }
local LEAF_LIGHT = { 128, 184, 70 }
local LEAF_DARK = { 46, 112, 52 }
local GOLD = { 228, 190, 72 }
local YELLOW = { 248, 206, 56 }
local RED = { 206, 44, 36 }
local ONION = { 158, 44, 92 }
local BROWN = { 122, 82, 46 }
local BARK = { 104, 74, 48 }
local CANE = { 190, 168, 82 }
local POD = { 196, 96, 40 }
local CLOVE = { 164, 58, 52 }
local DURIAN = { 164, 170, 58 }
local PALM_FRUIT = { 214, 92, 28 }

local function add(
	out: { Part },
	shape: string,
	size: { number },
	pos: { number },
	color: { number },
	rot: { number }?,
	leaf: boolean?
)
	table.insert(out, {
		shape = shape :: any,
		size = size,
		pos = pos,
		rot = rot or { 0, 0, 0 },
		color = color,
		leaf = leaf == true,
	})
end

-- A thin blade or stalk leaning `lean` degrees away from the middle towards `yaw`.
local function blade(
	out: { Part },
	x: number,
	z: number,
	height: number,
	lean: number,
	yaw: number,
	width: number,
	color: { number },
	leaf: boolean
)
	add(out, "Block", { width, height, width * 0.6 }, { x, height / 2, z }, color, { lean, yaw, 0 }, leaf)
end

-- A vertical round trunk; Roblox cylinders lie along X, so it is turned upright.
local function trunk(out: { Part }, height: number, width: number, color: { number })
	add(out, "Cylinder", { height, width, width }, { 0, height / 2, 0 }, color, { 0, 0, 90 })
end

local SPOTS = { { -1.4, -1.2 }, { 1.3, -1.3 }, { 0, 0.1 }, { -1.3, 1.3 }, { 1.4, 1.2 } }

local function sprout(out: { Part })
	for _, spot in { SPOTS[1], SPOTS[3], SPOTS[5] } do
		blade(out, spot[1], spot[2], 0.7, 22, 45, 0.28, LEAF_LIGHT, true)
		blade(out, spot[1] + 0.25, spot[2], 0.55, -26, 45, 0.24, LEAF_LIGHT, true)
	end
end

local builders: { [string]: ({ Part }, boolean, number) -> () } = {
	padi = function(out, ripe, k)
		for _, spot in SPOTS do
			blade(out, spot[1], spot[2], 2.2 * k, 8, spot[1] * 40, 0.35, if ripe then CANE else LEAF, true)
			if ripe then
				add(out, "Block", { 0.4, 1, 0.4 }, { spot[1] + 0.3, 2.3, spot[2] }, GOLD, { 0, 0, -38 })
			end
		end
	end,
	singkong = function(out, ripe, k)
		for _, spot in { SPOTS[1], SPOTS[2], SPOTS[4] } do
			blade(out, spot[1], spot[2], 3 * k, 6, spot[2] * 50, 0.26, BROWN, false)
			add(out, "Block", { 1.9 * k, 0.15, 0.5 * k }, { spot[1], 3 * k, spot[2] }, LEAF, { 0, 30, 8 }, true)
			add(
				out,
				"Block",
				{ 1.9 * k, 0.15, 0.5 * k },
				{ spot[1], 3 * k - 0.1, spot[2] },
				LEAF_DARK,
				{ 0, -60, -8 },
				true
			)
		end
		if ripe then
			add(out, "Ball", { 1.1, 1.1, 1.1 }, { 0, 0.2, 0.3 }, BROWN)
		end
	end,
	jagung = function(out, ripe, k)
		for _, spot in { SPOTS[1], SPOTS[3], SPOTS[5] } do
			blade(out, spot[1], spot[2], 3.6 * k, 0, 0, 0.32, LEAF_LIGHT, true)
			add(
				out,
				"Block",
				{ 1.8 * k, 0.12, 0.45 },
				{ spot[1], 1.6 * k, spot[2] },
				LEAF,
				{ 0, spot[1] * 30, 24 },
				true
			)
			if ripe then
				add(out, "Ball", { 0.6, 0.6, 0.6 }, { spot[1] + 0.35, 2.2, spot[2] }, YELLOW)
				add(out, "Ball", { 0.55, 0.55, 0.55 }, { spot[1] + 0.45, 2.65, spot[2] }, YELLOW)
			end
		end
	end,
	bawang = function(out, ripe, k)
		for _, spot in SPOTS do
			blade(out, spot[1], spot[2], 1.5 * k, 14, spot[2] * 60, 0.22, LEAF, true)
			if ripe then
				add(out, "Ball", { 0.8, 0.8, 0.8 }, { spot[1], 0.25, spot[2] }, ONION)
			end
		end
	end,
	cabai = function(out, ripe, k)
		trunk(out, 1.4 * k, 0.3, BARK)
		add(out, "Ball", { 2.6 * k, 2.6 * k, 2.6 * k }, { 0, 1.9 * k, 0 }, LEAF_DARK, nil, true)
		if ripe then
			for _, spot in SPOTS do
				add(out, "Block", { 0.28, 0.9, 0.28 }, { spot[1] * 0.85, 1.6, spot[2] * 0.85 }, RED, { 20, 0, 20 })
			end
		end
	end,
	tembakau = function(out, ripe, k)
		trunk(out, 2.4 * k, 0.3, LEAF_DARK)
		for index = 0, 5 do
			local yaw = index * 60
			add(
				out,
				"Block",
				{ 2.2 * k, 0.15, 1 * k },
				{ 0, (0.5 + index * 0.35) * k, 0 },
				if ripe and index < 3 then GOLD else LEAF_LIGHT,
				{ 0, yaw, 16 },
				true
			)
		end
	end,
	kopi = function(out, ripe, k)
		trunk(out, 2 * k, 0.45, BARK)
		add(out, "Ball", { 3.2 * k, 3.2 * k, 3.2 * k }, { 0, 2.8 * k, 0 }, LEAF_DARK, nil, true)
		if ripe then
			for _, spot in SPOTS do
				add(out, "Ball", { 0.55, 0.55, 0.55 }, { spot[1], 2.6, spot[2] }, RED)
			end
		end
	end,
	tebu = function(out, ripe, k)
		for _, spot in SPOTS do
			blade(out, spot[1], spot[2], 4.6 * k, 4, spot[1] * 30, 0.45, if ripe then CANE else LEAF_LIGHT, false)
			add(
				out,
				"Block",
				{ 1.5 * k, 0.12, 0.3 },
				{ spot[1], 4.6 * k, spot[2] },
				LEAF,
				{ 0, spot[2] * 40, -20 },
				true
			)
		end
	end,
	kakao = function(out, ripe, k)
		trunk(out, 3 * k, 0.5, BARK)
		add(out, "Ball", { 3.4 * k, 2.4 * k, 3.4 * k }, { 0, 3.6 * k, 0 }, LEAF, nil, true)
		if ripe then
			for _, side in { { 0.55, 1.4, 0 }, { -0.5, 2.1, 0.2 }, { 0, 1, -0.55 } } do
				add(out, "Ball", { 0.8, 0.8, 0.8 }, side, POD)
			end
		end
	end,
	cengkeh = function(out, ripe, k)
		trunk(out, 2.2 * k, 0.45, BARK)
		add(out, "Ball", { 2.8 * k, 2.8 * k, 2.8 * k }, { 0, 3 * k, 0 }, LEAF_DARK, nil, true)
		add(out, "Ball", { 1.9 * k, 1.9 * k, 1.9 * k }, { 0, 4.4 * k, 0 }, LEAF, nil, true)
		if ripe then
			for _, spot in SPOTS do
				add(out, "Block", { 0.3, 0.6, 0.3 }, { spot[1] * 0.8, 3.9, spot[2] * 0.8 }, CLOVE)
			end
		end
	end,
	durian = function(out, ripe, k)
		trunk(out, 4 * k, 0.8, BARK)
		add(out, "Ball", { 4.4 * k, 3.4 * k, 4.4 * k }, { 0, 5 * k, 0 }, LEAF_DARK, nil, true)
		if ripe then
			for _, side in { { 1.3, 3.4, 0 }, { -1.1, 3.6, 0.8 }, { -0.2, 3.3, -1.3 } } do
				add(out, "Ball", { 1.2, 1.3, 1.2 }, side, DURIAN)
			end
		end
	end,
	sawit = function(out, ripe, k)
		trunk(out, 3.6 * k, 1.1, BROWN)
		for index = 0, 5 do
			local yaw = index * 60
			local turn = math.rad(yaw)
			add(
				out,
				"Block",
				{ 3 * k, 0.16, 0.8 * k },
				{ math.cos(turn) * 1.2 * k, 3.7 * k, -math.sin(turn) * 1.2 * k },
				LEAF,
				{ 0, yaw, -20 },
				true
			)
		end
		if ripe then
			add(out, "Ball", { 1.3, 1.3, 1.3 }, { 0.6, 3, 0.3 }, PALM_FRUIT)
			add(out, "Ball", { 1.1, 1.1, 1.1 }, { -0.5, 3, -0.5 }, PALM_FRUIT)
		end
	end,
}

-- `stage` is "bibit" (seedling), "tumbuh" (growing) or "siap" (ripe).
function CropShapes.parts(cropId: string, stage: string): { Part }
	local out: { Part } = {}
	local build = builders[cropId]
	if stage == "bibit" or not build then
		sprout(out)
	else
		local ripe = stage == "siap"
		build(out, ripe, if ripe then 1 else 0.65)
	end
	return out
end

return CropShapes
