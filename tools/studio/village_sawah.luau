--!nocheck
-- The rice fields of the village (issue #30, PR 3): the shape of the terraces, where each 12 x 12 patch of rice lies, how
-- ripe it is, and where stones lie in the river. Pure numbers, so tests/specs/sawah_spec.luau can check them without Studio.
-- Loaded next to village_build.luau as VillageSawahTool. Studs, +Z = south. A yaw turns +Z to where the front faces.

local Sawah = {}

local GROUND = 0.5
local STEP = 12
-- A bed is this many patches wide; the next strip stays empty as a grass bund you can walk up.
Sawah.BED = 8
-- Three ages of rice. `padi_petak` is the ripe model that was there already.
Sawah.MODELS = { muda = "padi_muda", hijau = "padi_hijau", kuning = "padi_petak" }
-- Beds beside and above each other take different places in this row, so the colours read as fields from afar.
local AGES = { "kuning", "hijau", "kuning", "muda", "hijau", "kuning", "hijau", "muda" }
local FLAT_AGES = { "hijau", "kuning", "muda", "kuning" }

local function inside(points, x, z)
	local hit = false
	local j = #points
	for i = 1, #points do
		local a, b = points[i], points[j]
		if (a[2] > z) ~= (b[2] > z) and x < (b[1] - a[1]) * (z - a[2]) / (b[2] - a[2]) + a[1] then
			hit = not hit
		end
		j = i
	end
	return hit
end

local function lineDistance(x, z, points)
	local best = math.huge
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / math.max(1e-6, dx * dx + dz * dz), 0, 1)
		best = math.min(best, (x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2)
	end
	return math.sqrt(best)
end

function Sawah.new(plan, riverLine)
	local self = {}
	local river = plan.water.river

	-- How far up a field a point is, 0 at its foot and 1 at its top. A slow bend keeps the bunds from being ruler straight.
	local function climb(f, index, x, z)
		local len = math.sqrt(f.rise[1] ^ 2 + f.rise[2] ^ 2)
		local rx, rz = f.rise[1] / len, f.rise[2] / len
		if not f._lo then
			local lo, hi = math.huge, -math.huge
			for _, p in f.points do
				local d = p[1] * rx + p[2] * rz
				lo, hi = math.min(lo, d), math.max(hi, d)
			end
			f._lo, f._hi = lo, hi
		end
		local bend = math.noise(x / 95, z / 95, 6.1 + index) * 16
		return (x * rx + z * rz + bend - f._lo) / (f._hi - f._lo)
	end
	self.climb = climb

	-- Height, field, band number and studs from the band's lip at a point, or nil outside every field.
	local function terraceAt(x, z)
		for index, f in plan.sawah do
			if inside(f.points, x, z) then
				local t = climb(f, index, x, z)
				local band = math.clamp(math.floor(t * f.bands), 0, f.bands - 1)
				return GROUND + band * f.step, index, band, (t * f.bands - band) * (f._hi - f._lo) / f.bands
			end
		end
		return nil
	end
	self.terraceAt = terraceAt

	-- the hut and the scarecrows stand in the fields: no rice under them
	local function taken(x, z)
		for _, p in plan.field_props or {} do
			if (x - p.x) ^ 2 + (z - p.z) ^ 2 < (p.clear + 6) ^ 2 then
				return true
			end
		end
		return false
	end

	-- Every patch: { field, age, x, z, y, yaw, sx, sz }. `sx`, `sz` stretch the 12 x 12 model.
	function self.patches()
		local out = {}
		for index, f in plan.sawah do
			local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
			for _, p in f.points do
				x0, x1 = math.min(x0, p[1]), math.max(x1, p[1])
				z0, z1 = math.min(z0, p[2]), math.max(z1, p[2])
			end
			local a = math.atan2(f.rise[1], f.rise[2])
			local sin, cos = math.sin(a), math.cos(a)
			local reach = math.ceil(math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) / 2)
			-- +Z of this frame climbs the field
			local function at(lx, lz)
				return (x0 + x1) / 2 + lx * cos + lz * sin, (z0 + z1) / 2 - lx * sin + lz * cos
			end
			local function fits(lx, lz, depth)
				for _, o in { { 5.8, 0.48 }, { -5.8, 0.48 }, { 5.8, -0.48 }, { -5.8, -0.48 } } do
					local x, z = at(lx + o[1], lz + o[2] * depth)
					-- the river cuts its bank into a field that reaches it
					if not inside(f.points, x, z) or lineDistance(x, z, riverLine) < river.width / 2 + 34 then
						return false
					end
				end
				return true
			end
			local columns = math.ceil(reach / STEP)
			for i = -columns, columns do
				local lx = i * STEP
				-- walk uphill through this strip and fill every band from its lip to the next step
				local band, start = nil, 0
				for lz = -reach, reach + 1 do
					local x, z = at(lx, lz)
					local _, field, b = terraceAt(x, z)
					local now = field == index and b or nil
					if now ~= band then
						local place = band and (i + columns + band * 4) or 0
						if band and place % (Sawah.BED + 1) ~= 0 then
							local bed = place // (Sawah.BED + 1)
							local age = AGES[1 + (bed * 7 + band * 5 + index * 3) % #AGES]
							local room = lz - start - 5
							local rows = math.floor(room / STEP + 0.45)
							local depth = rows > 0 and room / rows or 0
							for row = 1, rows do
								local cz = start + 4.6 + (row - 0.5) * depth
								local cx, cw = at(lx, cz)
								if fits(lx, cz, depth) and not taken(cx, cw) then
									table.insert(out, {
										field = f.name or ("Sawah_" .. index),
										age = age,
										band = band,
										x = cx,
										z = cw,
										y = GROUND + band * f.step - 0.1,
										yaw = math.deg(a) + 180 * ((i + row) % 2),
										sx = 1,
										sz = depth / STEP,
									})
								end
							end
						end
						band, start = now, lz
					end
				end
			end
		end
		-- small level fields between the houses: one age each
		for index, q in plan.rice or {} do
			local nx, nz = math.floor((q.w - 3) / STEP + 0.5), math.floor((q.d - 3) / STEP + 0.3)
			local sx, sz = (q.w - 3) / nx, (q.d - 3) / nz
			local sin, cos = math.sin(math.rad(q.yaw)), math.cos(math.rad(q.yaw))
			for ix = 1, nx do
				for iz = 1, nz do
					local lx, lz = (ix - 0.5 - nx / 2) * sx, (iz - 0.5 - nz / 2) * sz
					table.insert(out, {
						field = "Petak_" .. index,
						age = FLAT_AGES[1 + (index - 1) % #FLAT_AGES],
						band = 0,
						x = q.x + lx * cos + lz * sin,
						z = q.z - lx * sin + lz * cos,
						y = GROUND - 0.1,
						yaw = q.yaw + 180 * ((ix + iz) % 2),
						sx = sx / STEP,
						sz = sz / STEP,
					})
				end
			end
		end
		return out
	end

	-- Stones along the water's edge, now one bank, now the other, clear of every road and bridge: { x, z, yaw, big }.
	function self.stones()
		local out = {}
		local walked, nextAt, side = 0, 20, 1
		for i = 1, #river.points - 1 do
			local a, b = river.points[i], river.points[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local len = math.sqrt(dx * dx + dz * dz)
			walked += len
			if walked >= nextAt then
				local wave = math.noise(i * 0.73, 4.2, 1.9)
				local off = side * (river.width / 2 - 1.5 + wave * 3)
				local x, z = b[1] - dz / len * off, b[2] + dx / len * off
				local clear = math.abs(x - plan.bridge.x) > 26
				for _, r in plan.roads do
					clear = clear and lineDistance(x, z, r.points) > r.width / 2 + 8
				end
				if clear then
					table.insert(out, { x = x, z = z, yaw = i * 137 % 360, big = #out % 3 == 0 })
				end
				side = -side
				nextAt = walked + 34 + 24 * (0.5 + wave)
			end
		end
		return out
	end

	return self
end

return Sawah
