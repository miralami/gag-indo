--!strict
-- AngkotDalam: the inside of an angkot, for the film only (Config/Pembukaan): the driving one is a shell with painted windows.
-- Plain part definitions in the angkot's own frame (z ahead, x to the left, y from the ground), built by client/World/Bioskop.

export type Def = { size: { number }, at: { number }, turn: { number }?, color: string, material: string, shape: string? }

local AngkotDalam = {}

local BLUE, CREAM, VINYL, DARK, CHROME = "2c6fd1", "ece3cf", "a83226", "2b2b30", "c9ccd0"
local HALF, BACK, FRONT = 3.95, -7.9, 7.5

local function both(list: { Def }, size: { number }, x: number, y: number, z: number, color: string, material: string)
	for _, side in { -1, 1 } do
		table.insert(list, { size = size, at = { side * x, y, z }, color = color, material = material })
	end
end

function AngkotDalam.parts(): { Def }
	local list: { Def } = {}
	local function add(
		size: { number },
		at: { number },
		color: string,
		material: string,
		turn: { number }?,
		shape: string?
	)
		table.insert(list, { size = size, at = at, color = color, material = material, turn = turn, shape = shape })
	end
	local long, middle = FRONT - BACK, (FRONT + BACK) / 2
	add({ HALF * 2, 0.2, long }, { 0, 1.8, middle }, DARK, "DiamondPlate")
	add({ HALF * 2, 0.2, long }, { 0, 7.8, middle }, CREAM, "SmoothPlastic")
	both(list, { 0.25, 2.6, long }, HALF, 3.1, middle, BLUE, "SmoothPlastic")
	both(list, { 0.25, 0.9, long }, HALF, 7.35, middle, BLUE, "SmoothPlastic")
	for _, z in { BACK, -4.7, -1.5, 1.7, 4.4, FRONT } do
		both(list, { 0.3, 2.6, 0.35 }, HALF, 5.65, z, BLUE, "SmoothPlastic")
	end
	-- back wall and windscreen
	add({ HALF * 2, 2.6, 0.25 }, { 0, 3.1, BACK }, BLUE, "SmoothPlastic")
	add({ HALF * 2, 0.9, 0.25 }, { 0, 7.35, BACK }, BLUE, "SmoothPlastic")
	add({ HALF * 2, 0.8, 0.3 }, { 0, 7.4, FRONT }, BLUE, "SmoothPlastic")
	add({ HALF * 2, 2, 1.5 }, { 0, 3, 6.7 }, DARK, "SmoothPlastic")
	-- the two benches, face to face
	both(list, { 1.7, 0.4, 9 }, 3, 2.75, -3.2, VINYL, "Leather")
	both(list, { 0.4, 1.4, 9 }, 3.65, 3.75, -3.2, VINYL, "Leather")
	both(list, { 1.4, 0.8, 8.8 }, 3.1, 2.2, -3.2, DARK, "SmoothPlastic")
	-- the two seats in front
	for _, x in { -1.9, 1.9 } do
		add({ 1.9, 0.4, 1.8 }, { x, 2.75, 4.2 }, VINYL, "Leather")
		add({ 1.9, 2.2, 0.35 }, { x, 3.8, 3.15 }, VINYL, "Leather")
		add({ 1.6, 0.8, 1.5 }, { x, 2.2, 4.2 }, DARK, "SmoothPlastic")
	end
	add({ 0.18, 1.7, 1.7 }, { -1.9, 4.3, 5.7 }, DARK, "SmoothPlastic", { 0, 90, 28 }, "Cylinder")
	add({ 0.2, 0.7, 0.7 }, { -1.9, 4.34, 5.62 }, CHROME, "Metal", { 0, 90, 28 }, "Cylinder")
	-- the bar one holds on to, the mirror and what hangs from it
	add({ 9.5, 0.16, 0.16 }, { 0, 7.35, -3 }, CHROME, "Metal", { 0, 90, 0 }, "Cylinder")
	add({ 1.7, 0.5, 0.12 }, { -0.2, 6.75, 7 }, CHROME, "Metal")
	add({ 0.04, 0.7, 0.04 }, { -0.2, 6.2, 6.95 }, DARK, "SmoothPlastic")
	add({ 0.45, 0.45, 0.45 }, { -0.2, 5.75, 6.95 }, "ffd23f", "SmoothPlastic", nil, "Ball")
	return list
end

return AngkotDalam
