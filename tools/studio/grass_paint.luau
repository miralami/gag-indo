-- The village's ground, painted cell by cell (owner, 2026-12-25: "like weight paint"). Roblox grass grows only on Terrain Grass, so
-- it is left where nobody walks. Everything lived in gets earth, two kinds that never look alike: brown in a yard, pale on a path.
-- The edges come from the things that really stand in the map, so an area is no bigger than what is on it.
--   paint(plan)   plan = village_plan_d; safe to run again after moving things
--   clear()       back to the plain materials; do this before a tool that reads voxels by Enum.Material
-- Textures: assets/terrain. Run in Edit, after village_build and lobby_build.

local MaterialService = game:GetService("MaterialService")
local T = workspace.Terrain

local P = {}
P.LENGTH = 0.1 -- of a blade: the shortest there is
P.REACH = { building = 3.5, shop = 9, thing = 2 } -- studs of earth round what stands there
P.SMALL = 5 -- cells: a patch of grass below this looks like a mistake and becomes what is round it

-- name, base, colour, relief, roughness, studs per tile, tint (163, 162, 165 leaves the texture as it is). The colour of the two
-- soils is in the tint and their pictures are pale (assets/terrain/*_dasar.png): until a phone has the picture it draws the tint
-- alone, and that was a flat pink (BUG-061).
local LOOKS = {
	mown = {
		"HalamanRapi",
		Enum.Material.LeafyGrass,
		118480236204685,
		105611683345737,
		107022542664955,
		15,
		Color3.fromRGB(190, 176, 190),
	},
	yard = {
		"TanahHalaman",
		Enum.Material.Ground,
		136068980858969,
		126565505299605,
		81643897578900,
		17,
		Color3.fromRGB(112, 89, 60),
	},
	path = {
		"TanahJalan",
		Enum.Material.Ground, -- a phone that has not got the variant draws this: Sandstone came out pink (BUG-061)
		109765601160827,
		71429359759172,
		76835413273623,
		17,
		Color3.fromRGB(150, 126, 94),
	},
}
-- Terrain's own slots, and ours. A slot knows what it was painted over, so that clear() can put it back.
local GRASS, SAND, MUD, GROUND, PAVEMENT = 2, 6, 12, 14, 22
local SLOTS = {
	[23] = { "mown", GRASS },
	[24] = { "yard", GRASS },
	[25] = { "yard", GROUND },
	[26] = { "path", GROUND },
	[27] = { "mown", GROUND },
	[28] = { "path", SAND },
	[29] = { "yard", MUD },
	[30] = { "path", GRASS },
}
local LOBBY = { -112, 132, -222, -28 } -- x and z of the ground inside the north of the ring road
local STEP, CHUNK, LOW, HIGH = 4, 64, -16, 64

local function origin(index)
	return if SLOTS[index] then SLOTS[index][2] else index
end

local function slotFor(look, over)
	for index, s in SLOTS do
		if s[1] == look and s[2] == over then
			return index
		end
	end
	return over
end

function P.materials()
	for _, l in LOOKS do
		local v = MaterialService:FindFirstChild(l[1]) or Instance.new("MaterialVariant")
		v.Name, v.BaseMaterial, v.StudsPerTile = l[1], l[2], l[6]
		v.ColorMap, v.NormalMap, v.RoughnessMap =
			"rbxassetid://" .. l[3], "rbxassetid://" .. l[4], "rbxassetid://" .. l[5]
		v.MaterialPattern = Enum.MaterialPattern.Organic
		v.Parent = MaterialService
	end
	for index, s in SLOTS do
		local l = LOOKS[s[1]]
		T:SetMaterialSlot(index, l[2], l[1], l[7])
	end
end

local function chunks(e, visit)
	for x0 = math.floor(e.x0 / CHUNK) * CHUNK, e.x1, CHUNK do
		for z0 = math.floor(e.z0 / CHUNK) * CHUNK, e.z1, CHUNK do
			local region = Region3.new(Vector3.new(x0, LOW, z0), Vector3.new(x0 + CHUNK, HIGH, z0 + CHUNK))
			local v = T:ReadVoxelChannels(region, STEP, { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" })
			if visit(v, x0, z0) then
				T:WriteVoxelChannels(region, STEP, {
					SolidMaterialIndex = v.SolidMaterialIndex,
					SolidOccupancy = v.SolidOccupancy,
					LiquidOccupancy = v.LiquidOccupancy,
				})
			end
			task.wait()
		end
	end
end

local function segments(plan)
	local out = {}
	for _, r in plan.roads do
		for i = 1, #r.points - (r.closed and 0 or 1) do
			local a, b = r.points[i], r.points[i % #r.points + 1]
			table.insert(out, { a[1], a[2], b[1] - a[1], b[2] - a[2], r.width / 2, r.kind == "aspal" })
		end
	end
	return out
end

-- Studs from the edge of the nearest asphalt, and of the nearest path
local function gaps(lines, x, z)
	local asphalt, path = math.huge, math.huge
	for _, l in lines do
		local t = math.clamp(((x - l[1]) * l[3] + (z - l[2]) * l[4]) / math.max(1e-6, l[3] ^ 2 + l[4] ^ 2), 0, 1)
		local d = math.sqrt((x - l[1] - l[3] * t) ^ 2 + (z - l[2] - l[4] * t) ^ 2) - l[5]
		if l[6] then
			asphalt = math.min(asphalt, d)
		else
			path = math.min(path, d)
		end
	end
	return asphalt, path
end

-- Middle of the look at a cell, 3.6 high. The market's cement floor lies low and counts too, or grass comes through it.
local FROM = { building = 2.7, shop = 2.2, thing = 2.7 }

-- What people use. Plants, animals, fences, lamps and what hangs in the air may stand in the grass.
local WILD = {
	"beringin",
	"kelapa",
	"pisang",
	"mangga",
	"bambu",
	"semak",
	"kamboja",
	"rumpun",
	"kabel",
	"umbul",
	"lampion",
	"koi",
	"teratai",
	"pagar",
	"lampu",
	"obor",
	"kerbau",
	"ayam",
	"kambing",
	"Zebra",
	"Papan",
	"Penunjuk",
	"Garis",
	"Umbul",
	"Tiang",
	"batu",
	"jembatan",
	"Titian",
	"gapura",
	"Asap",
	"Api",
	"Layar",
	"Putih",
	"Merah",
	"gawang",
	"Bola",
	"saung",
	"dermaga",
	"rakit",
	"palung",
}
local function standing()
	local map = workspace.JuraganMap
	local sets = { building = {}, shop = {}, thing = {} }
	for _, f in { map.Desa.Rumah, map.Desa.Hub, map.Desa.RukoPasar, map.Desa.Jalan, map.Desa.Halaman, map.Lobby } do
		local kind = if f.Name == "Rumah" or f.Name == "Hub"
			then "building"
			elseif f.Name == "RukoPasar" then "shop"
			else "thing"
		for _, m in f:GetChildren() do
			local wild = false
			for _, w in WILD do
				wild = wild or string.find(m.Name, w, 1, true) ~= nil
			end
			if not wild then
				table.insert(sets[kind], m)
			end
		end
	end
	for _, m in map.Hubs:GetChildren() do -- balai desa and Pak RT; the market has a floor of its own
		if string.find(m.Name, "Hub_", 1, true) then
			table.insert(sets.building, m)
		end
	end
	local out = {}
	for kind, list in sets do
		local q = OverlapParams.new()
		q.FilterType, q.FilterDescendantsInstances = Enum.RaycastFilterType.Include, list
		q.MaxParts = 1
		out[kind] = q
	end
	return out
end

function P.clear()
	chunks({ x0 = -768, x1 = 767, z0 = -512, z1 = 511 }, function(v)
		local changed = false
		for _, plane in v.SolidMaterialIndex do
			for _, row in plane do
				for k, index in row do
					if SLOTS[index] then
						row[k], changed = SLOTS[index][2], true
					end
				end
			end
		end
		return changed
	end)
end

function P.paint(plan)
	P.materials()
	local lines, used, slabs = segments(plan), standing(), {}
	for _, item in workspace.JuraganMap.Desa.RukoPasar:GetChildren() do
		if item:IsA("BasePart") and string.find(item.Name, "Semen", 1, true) then
			table.insert(slabs, item)
		end
	end
	local was, want = {}, {} -- by column "i, k": the material on top, and the look it gets (nil: as it is)
	local function key(i, k)
		return i * 4096 + k
	end
	chunks(plan.extent, function(v, x0, z0)
		local cx, cz, near = x0 + CHUNK / 2, z0 + CHUNK / 2, {}
		for _, l in lines do
			local a, p = gaps({ l }, cx, cz)
			if math.min(a, p) < CHUNK * 0.71 + 8 then
				table.insert(near, l)
			end
		end
		local busy = {}
		for kind, q in used do
			busy[kind] = #workspace:GetPartBoundsInBox(
					CFrame.new(cx, 3, cz),
					Vector3.new(CHUNK + 16, 6, CHUNK + 16),
					q
				) > 0
		end
		for i = 1, v.Size.X do
			for k = 1, v.Size.Z do
				local top
				for j = v.Size.Y, 1, -1 do
					if v.SolidOccupancy[i][j][k] > 0 then
						top = origin(v.SolidMaterialIndex[i][j][k])
						break
					end
				end
				if top ~= GRASS and top ~= GROUND and top ~= SAND and top ~= MUD then
					continue
				end
				local x, z = x0 + i * STEP - 2, z0 + k * STEP - 2
				local id = key((x + 2048) // STEP, (z + 2048) // STEP)
				was[id] = top
				local inLobby = x > LOBBY[1] and x < LOBBY[2] and z > LOBBY[3] and z < LOBBY[4]
				local asphalt, path = gaps(near, x, z)
				if top == SAND then
					want[id] = if inLobby then "path" else nil -- the river's banks stay sand
				elseif top == MUD then
					want[id] = if inLobby and x > 60 then "yard" else nil -- the bank of the pond
				elseif top == GROUND then
					want[id] = if path < 1.5 then "path" elseif asphalt < 2 then "mown" else "yard"
				else
					for _, p in plan.plots do
						local a = math.rad(p.yaw)
						local dx, dz = x - p.x, z - p.z
						local lx, lz = dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a)
						if math.abs(lx) < plan.plot.width / 2 + 1 and math.abs(lz) < plan.plot.depth / 2 + 1 then
							want[id] = "mown"
							for _, b in plan.plot.water do -- a bed's bottom beside its water is earth
								if lx > b[1] - 4.5 and lx < b[3] + 4.5 and lz > b[2] - 4.5 and lz < b[4] + 4.5 then
									want[id] = "yard"
								end
							end
						end
					end
					if want[id] then
						continue
					end
					for _, slab in slabs do
						if
							math.abs(x - slab.Position.X) < slab.Size.X / 2 + 2
							and math.abs(z - slab.Position.Z) < slab.Size.Z / 2 + 2
						then
							want[id] = "floor" -- under cement: a few blades still come up from a painted slot, none from pavement
						end
					end
					if want[id] then
						continue
					end
					for kind, q in used do
						local r = STEP + P.REACH[kind] * 2
						if
							busy[kind]
							and #workspace:GetPartBoundsInBox(
									CFrame.new(x, FROM[kind], z),
									Vector3.new(r, 3.6, r),
									q
								)
								> 0
						then
							want[id] = "yard"
						end
					end
					if not want[id] and asphalt < 5 then
						want[id] = "mown" -- a trim along the kerb, a cell or two wide, so that no blade leans over the road
					end
				end
			end
		end
		return false
	end)

	-- Specks: blades left in a small patch become what is round them.
	local seen, specks = {}, 0
	for id, top in was do
		if top == GRASS and not want[id] and not seen[id] then
			local patch, h, round = { id }, 1, { yard = 0, mown = 0, path = 0, floor = 0 }
			seen[id] = true
			while h <= #patch do
				for _, d in { 4096, -4096, 1, -1 } do
					local n = patch[h] + d
					if want[n] then
						round[want[n]] += 1
					elseif was[n] == GRASS and not seen[n] then
						seen[n] = true
						table.insert(patch, n)
					end
				end
				h += 1
			end
			if #patch < P.SMALL then
				specks += 1
				for _, n in patch do
					want[n] = if round.mown > round.yard + round.path
						then "mown"
						elseif round.path > round.yard then "path"
						else "yard"
				end
			end
		end
	end

	-- Short grass between the blades and whatever is walked on, one cell wide: nothing tall leans over a path or a table.
	local fringe = {}
	for id, top in was do
		if top == GRASS and not want[id] then
			for _, d in { 4096, -4096, 1, -1 } do
				if want[id + d] == "yard" or want[id + d] == "path" then
					fringe[id] = true
				end
			end
		end
	end
	for id in fringe do
		want[id] = "mown"
	end

	local count = { yard = 0, path = 0, mown = 0, floor = 0 }
	for _, look in want do
		count[look] += 1
	end
	chunks(plan.extent, function(v, x0, z0)
		local changed = false
		for i = 1, v.Size.X do
			for k = 1, v.Size.Z do
				local id = key((x0 + i * STEP - 2 + 2048) // STEP, (z0 + k * STEP - 2 + 2048) // STEP)
				for j = 1, v.Size.Y do
					local now = v.SolidMaterialIndex[i][j][k]
					local base = origin(now)
					if base == was[id] then
						local new = if want[id] == "floor"
							then PAVEMENT
							elseif want[id] then slotFor(want[id], base)
							else base
						if new ~= now then
							v.SolidMaterialIndex[i][j][k], changed = new, true
						end
					end
				end
			end
		end
		return changed
	end)
	T.GrassLength = P.LENGTH
	T.Decoration = true
	return `yard {count.yard} path {count.path} mown {count.mown} cells, specks {specks}`
end

return P
