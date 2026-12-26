--!nocheck
-- The land around the village (issue #30): volcanoes, two rows of hills in front of them, and the river leaving behind the hills.
-- Pure numbers, no Instances, so tests/specs/horizon_spec.luau can look for the edge of the world without Studio.
-- Loaded next to village_build.luau (as VillageHorizonTool). Studs, +Z = south.

local Horizon = {}

-- Layers from near to far. `at` is the distance from the village edge to the crest, `half` the reach on each side of it.
-- The volcanoes stand behind both. Since 2026-12-26 they are small (they were 440, 270 and 210 high) and near on purpose: the giant one
-- far behind them is painted in the sky (assets/langit), and a small one in front is what makes it a giant.
Horizon.LAYERS = {
	{ at = 190, half = 130, h = 26, vary = 20, seed = 31.7 }, -- low wooded hills
	{ at = 400, half = 215, h = 84, vary = 46, seed = 57.3 }, -- the ridge that closes the view
}
-- Tree tops as bumps in the ground: a wood far away without a single extra part.
Horizon.CANOPY = { from = 130, height = 7 }

Horizon.VOLCANOES = {
	{ x = -300, z = -1080, h = 185, r = 430, crater = 22, seed = 3 },
	{ x = 760, z = -980, h = 150, r = 380, crater = 14, seed = 11 },
	{ x = -1080, z = -260, h = 145, r = 360, crater = 0, seed = 23 },
}

-- The trees. `shapes`: the original first, then its other shapes (assets/pohon_variasi), with their height in studs.
-- `far` is the light version for the hills, past FAR studs from the village edge. The big banyan stays the only one of its kind.
Horizon.FAR = 90
Horizon.WOODS = { trees = 220, spacing = 18, lawns = 42, lawnSpacing = 34 } -- open enough to see between the trunks
Horizon.TREES = {
	kelapa = { shapes = { { "kelapa", 30 }, { "kelapa_b", 27 }, { "kelapa_c", 18 } }, far = "kelapa_jauh" },
	beringin_kecil = { shapes = { { "beringin_kecil", 22 } }, far = "beringin_kecil_jauh" },
	mangga = { shapes = { { "mangga", 18 }, { "mangga_b", 15 } }, far = "mangga_jauh" },
	randu = { shapes = { { "randu", 32 }, { "randu_b", 26 } } },
	pisang2 = { shapes = { { "pisang2", 13 }, { "pisang_b", 12 }, { "pisang_c", 8.5 } } },
	bambu = { shapes = { { "bambu", 20 }, { "bambu_b", 16 } }, far = "bambu_jauh" },
	pohon_kamboja = { shapes = { { "pohon_kamboja", 9 }, { "pohon_kamboja_b", 7.5 } } },
}

-- Which model stands for a `kind` of tree: name and height. `roll` is 0 to 1, `distance` is from the village edge.
function Horizon.tree(kind, roll, distance)
	local tree = Horizon.TREES[kind]
	if not tree then
		return kind, nil
	elseif tree.far and distance > Horizon.FAR then
		return tree.far, tree.shapes[1][2]
	end
	local pick = tree.shapes[math.min(#tree.shapes, 1 + math.floor(roll * #tree.shapes))]
	return pick[1], pick[2]
end

local GROUND, RIVER_BED = 0.5, -12

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function volcanoAt(v, x, z)
	local dx, dz = x - v.x, z - v.z
	local r = math.sqrt(dx * dx + dz * dz)
	local q = r / (v.r * (1 + 0.12 * math.noise(dx / 260, dz / 260, v.seed)))
	if q >= 1 then
		return 0
	end
	local h = v.h * (1 - q) ^ 1.95
	local ang = math.atan2(dz, dx)
	local g = math.noise(math.cos(ang) * 5.5, math.sin(ang) * 5.5, v.seed + r / 900)
	h *= 1 + 0.42 * g * math.min(1, q * 4) * (1 - q)
	if v.crater > 0 and r < v.crater then
		h -= (1 - r / v.crater) * v.crater * 0.7
	end
	return math.max(0, h)
end

local function segmentDistance(x, z, a, b)
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / math.max(1e-6, dx * dx + dz * dz), 0, 1)
	return math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2)
end

-- Outside the village the river swings south behind the hills, so nobody looks along it to the end of the terrain.
-- Steps from the last planned point: { outward, south }.
local BEND = { { 200, 4 }, { 330, 44 }, { 400, 144 }, { 420, 274 }, { 510, 394 }, { 640, 454 }, { 900, 464 } }

local function tail(last)
	local side = math.sign(last[1])
	local line = { last }
	for _, step in BEND do
		table.insert(line, { last[1] + side * step[1], last[2] + step[2] })
	end
	for _ = 1, 2 do -- cut the corners twice
		local round = { line[1] }
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			table.insert(round, { a[1] * 0.75 + b[1] * 0.25, a[2] * 0.75 + b[2] * 0.25 })
			table.insert(round, { a[1] * 0.25 + b[1] * 0.75, a[2] * 0.25 + b[2] * 0.75 })
		end
		table.insert(round, line[#line])
		line = round
	end
	return line
end

-- The hill the irrigation water falls from (plan.water.waterfall): a wooded knoll with a rock face,
-- a stream in a notch on top and a pool at the foot. `pool` is where its water stands.
Horizon.SPRING = { wide = 88, deep = 95, pool = 13, poolLevel = GROUND - 1.6 }

-- Height, material name and water level at a point of the spring hill, or nil away from it.
local function springAt(w, x, z)
	local S = Horizon.SPRING
	-- its own frame: `dx` along the face, `back` into the hill; the yaw is where the water falls towards
	local sin, cos = math.sin(math.rad(w.yaw)), math.cos(math.rad(w.yaw))
	local dx = (x - w.x) * cos - (z - w.z) * sin
	local back = -(x - w.x) * sin - (z - w.z) * cos
	local r = math.sqrt(dx * dx + (back + 9) ^ 2)
	if r < S.pool then
		return GROUND - 5 + math.max(0, r - S.pool * 0.55) * 1.0, "Sand", S.poolLevel
	end
	local out = math.sqrt((dx / S.wide) ^ 2 + ((back - 50) / S.deep) ^ 2)
	if out >= 1 or back <= -4 then
		return nil
	end
	local rough = math.noise(x / 9, z / 9, 2.7) * 3
	local face = smooth((back + rough + math.abs(dx) * 0.35) / (7 + math.abs(dx) * 0.5))
	local crest = w.height + 9 * smooth((math.abs(dx) - 6) / 22) + 8 * smooth((back - 34) / 30)
	local h = GROUND + crest * smooth((1 - out) * 1.9) * face
	local water
	if back > 3 and back < 44 and math.abs(dx) < 14 then
		local bed = GROUND + w.height - 3.5 + math.max(0, math.abs(dx) - 3) * 1.1
		h = math.min(h, bed)
		-- only over the stream's own bed: on the open face it would stand there as a wall of water
		if h > GROUND + w.height - 4.5 then
			water = GROUND + w.height - 0.6
		end
	end
	local rock = back < 13 + math.abs(dx) * 0.25 + rough and h > 2 and math.abs(dx) < 52
	return h, rock and "Rock" or "LeafyGrass", water
end

-- `shelfAt(x, z)` is how high the rice terraces stand at the nearest village edge, so no step shows there.
function Horizon.new(plan, shelfAt)
	local E, river = plan.extent, plan.water.river
	local self = { spring = plan.water.waterfall }

	function self.springAt(x, z)
		if self.spring then
			return springAt(self.spring, x, z)
		end
		return nil
	end

	local west, east = tail(river.points[1]), tail(river.points[#river.points])
	self.riverLine = table.clone(river.points)
	for i = 2, #west do
		table.insert(self.riverLine, 1, west[i])
	end
	for i = 2, #east do
		table.insert(self.riverLine, east[i])
	end

	function self.outsideDistance(x, z)
		local ox = math.max(0, E.x0 - x, x - E.x1)
		local oz = math.max(0, E.z0 - z, z - E.z1)
		return math.sqrt(ox * ox + oz * oz)
	end

	function self.riverDistance(x, z)
		local best = math.huge
		local line = if x < 0 then west else east
		for i = 1, #line - 1 do
			best = math.min(best, segmentDistance(x, z, line[i], line[i + 1]))
		end
		return best
	end

	-- 0 in the open, 1 in the thick of the wood
	function self.wood(x, z)
		local d = self.outsideDistance(x, z)
		return smooth((d - Horizon.CANOPY.from) / 70) * smooth((math.noise(x / 120, z / 120, 5.5) + 0.3) / 0.3)
	end

	-- bare rock: only the rim of a volcano (a grey cap looked pasted on in a blind test), never a hill of the same height
	function self.bare(x, z)
		for _, v in Horizon.VOLCANOES do
			if volcanoAt(v, x, z) > v.h * (0.84 + 0.05 * math.noise(x / 34, z / 34, 9.1)) then
				return true
			end
		end
		return false
	end

	function self.hillAt(x, z)
		local d = self.outsideDistance(x, z)
		local ramp = smooth(d / 330)
		local n = 0.5 + 0.5 * math.noise(x / 210, z / 210, 7.3)
		local n2 = 0.5 + 0.5 * math.noise(x / 85, z / 85, 1.7)
		local ridge = 1 - math.abs(math.noise(x / 330, z / 330, 4.4)) * 2
		local amp = z > 0 and 74 or 96
		local base = ramp * (10 + amp * (0.62 * n * math.max(0, ridge) + 0.3 * n + 0.14 * n2))
		for _, layer in Horizon.LAYERS do
			local wave = math.noise(x / 150, z / 150, layer.seed) + 0.45 * math.noise(x / 60, z / 60, layer.seed)
			local crest = layer.h + layer.vary * wave
			local off = math.abs(d - layer.at - 40 * math.noise(x / 190, z / 190, layer.seed + 9)) / layer.half
			base = math.max(base, crest * smooth(1 - off))
		end
		local h = GROUND + shelfAt(x, z) * smooth(1 - d / 200) + base + math.min(1, d / 60) * 3 * n2
		local wood = self.wood(x, z)
		if wood > 0 then
			h += wood * Horizon.CANOPY.height * math.max(0, math.noise(x / 13, z / 13, 3.9) + 0.25)
		end
		local top = 0
		for _, v in Horizon.VOLCANOES do
			top = math.max(top, volcanoAt(v, x, z) * smooth(d / 90))
		end
		local k = 26
		h = math.max(h, top) + math.max(0, k - math.abs(h - top)) ^ 2 / (4 * k) * math.min(1, top / 20)
		-- the river lies in a valley with sloping sides, not in a slot between cliffs
		if z > 100 then
			local rd = self.riverDistance(x, z)
			h = math.min(h, RIVER_BED + math.max(0, rd - river.width * 0.275) * 0.55)
		end
		if self.spring then
			h = math.max(h, (springAt(self.spring, x, z)) or h)
		end
		local rim = math.max(math.abs(x) - 1180, z - 1010, -1500 - z)
		if rim > 0 then
			h -= rim * 1.1
		end
		return h
	end

	return self
end

return Horizon
