--!nocheck
-- Village builder (Edit-time tool): builds map v2 from the plan in tools/studio/village_plan.luau (data only,
-- designed by Sonnet, D25) or village_plan_d.luau (option D, 2026-12-24), with the land around it from
-- village_horizon.luau (as VillageHorizonTool) and the rice from village_sawah.luau (as VillageSawahTool). Load them as ModuleScripts in the Edit DataModel: `Builder.new(plan)` returns
-- `steps`; run them in the order of `Builder.order`. Every step can be rerun: generated content lives in
-- JuraganMap.Desa and is rebuilt. The map before it is place version 669.
--
-- Studs. X = east, +Z = south, ground Y = 0.5. A plan yaw is the direction a FRONT faces: 0 south, 90 east.

local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local T = workspace.Terrain
local M = Enum.Material
local GROUND = 0.5
local Horizon = require(script.Parent:FindFirstChild("VillageHorizonTool"))
local Sawah = require(script.Parent:FindFirstChild("VillageSawahTool"))

local Builder = {}
Builder.order = {
	"park",
	"untag",
	"terrain",
	"hubs",
	"plots",
	"houses",
	"roads",
	"sawah",
	"air",
	"street",
	"halaman",
	"trees",
	"people",
}

local TRIM = {
	hijau = Color3.fromRGB(74, 124, 62),
	biru = Color3.fromRGB(52, 104, 150),
	kuning = Color3.fromRGB(214, 160, 58),
	merah = Color3.fromRGB(150, 58, 44),
	toska = Color3.fromRGB(58, 138, 128),
}
local WALL = {
	krem = Color3.fromRGB(240, 228, 200),
	putih = Color3.fromRGB(244, 242, 234),
	hijau = Color3.fromRGB(190, 214, 178),
	biru = Color3.fromRGB(178, 206, 220),
	kuning = Color3.fromRGB(240, 214, 150),
	merah = Color3.fromRGB(226, 178, 156),
}
local WOOD_DARK = Color3.fromRGB(92, 60, 36)
local SIGN_RED = Color3.fromRGB(170, 54, 40)

function Builder.new(plan)
	local steps = {}
	-- half of a plot: 54 x 54 studs on map v2 (D23), 132 x 180 with zones since the big plots (village_lahan.py)
	local YARD = (plan.plot and plan.plot.width or 54) / 2
	local DEEP = (plan.plot and plan.plot.depth or 54) / 2
	-- where a big plot is trodden earth; the rest of the yard is grass and the garden brings its own ground
	local BARE = { "jalan", "kandang", "kompos", "dapur", "jemuran", "lumbung", "meja", "parkir" }
	local map = workspace:FindFirstChild("JuraganMap")

	-- Helpers --------------------------------------------------------------------------------------

	local function child(parent, name, class)
		local f = parent:FindFirstChild(name)
		if not f then
			f = Instance.new(class or "Folder")
			f.Name = name
			f.Parent = parent
		end
		return f
	end

	local function desa(name)
		local root = child(map, "Desa")
		local f = root:FindFirstChild(name)
		if f then
			f:Destroy()
		end
		return child(root, name)
	end

	local function parkFolder()
		return child(child(ServerStorage, "ParkedLayout"), "MapV1_2026-12-23")
	end

	-- A template by name: the new village set first, then the map, then what was parked.
	local cache = {}
	local function tpl(name)
		if not cache[name] or not cache[name].Parent then
			local set = ServerStorage:FindFirstChild("VillageSet")
			cache[name] = (set and set:FindFirstChild(name))
				or map:FindFirstChild(name, true)
				or ServerStorage.ParkedLayout:FindFirstChild(name, true)
		end
		assert(cache[name], "template missing: " .. name)
		return cache[name]
	end

	local function yawFrame(x, z, yaw, y)
		return CFrame.new(x, y or GROUND, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	end

	-- World bounds of a model from its visible parts: lowest y, and the centre and size.
	local function bounds(m)
		local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				local r, s = p.CFrame.Rotation, p.Size / 2
				local e = Vector3.new(
					math.abs(r.RightVector.X) * s.X + math.abs(r.UpVector.X) * s.Y + math.abs(r.LookVector.X) * s.Z,
					math.abs(r.RightVector.Y) * s.X + math.abs(r.UpVector.Y) * s.Y + math.abs(r.LookVector.Y) * s.Z,
					math.abs(r.RightVector.Z) * s.X + math.abs(r.UpVector.Z) * s.Y + math.abs(r.LookVector.Z) * s.Z
				)
				lo, hi = lo:Min(p.Position - e), hi:Max(p.Position + e)
			end
		end
		return lo, hi
	end

	local function anchorAll(m)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
	end

	-- Clone a template, scale it to height `h` (nil keeps it), stand it at x, z. Village-set models carry the
	-- attribute SetModel: their pivot is the centre of the base, front +Z, so only the pivot is used.
	local function place(src, parent, x, z, yaw, h, y)
		local m = src:Clone()
		if m:IsA("BasePart") then
			local w = Instance.new("Model")
			w.Name = m.Name
			m.Parent = w
			w.PrimaryPart = m
			m = w
		end
		if h then
			local lo, hi = bounds(m)
			m:ScaleTo(m:GetScale() * h / (hi.Y - lo.Y))
		end
		anchorAll(m)
		if src:GetAttribute("SetModel") then
			m:PivotTo(yawFrame(x, z, yaw, y))
		else
			local cf = m:GetBoundingBox()
			m.WorldPivot = CFrame.new(cf.Position) * m:GetPivot().Rotation
			m:PivotTo(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0) * m:GetPivot().Rotation)
			local lo, hi = bounds(m)
			m:PivotTo(m:GetPivot() + Vector3.new(x - (lo.X + hi.X) / 2, (y or GROUND) - lo.Y, z - (lo.Z + hi.Z) / 2))
		end
		m.Parent = parent
		return m
	end

	local function part(parent, name, size, cf, material, color, props)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = size
		p.CFrame = cf
		p.Material = material
		p.Color = color
		for k, v in props or {} do
			p[k] = v
		end
		p.Parent = parent
		return p
	end

	-- A round post standing at `cf` (its base): cylinders run along X, so it is turned upright.
	local function post(parent, name, cf, height, diameter, material, color)
		return part(
			parent,
			name,
			Vector3.new(height, diameter, diameter),
			cf * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
			material,
			color,
			{ Shape = Enum.PartType.Cylinder }
		)
	end

	-- A wooden name board, readable from both sides, centred on `cf`.
	local function board(parent, text, cf, w, h, wood, ink)
		local edge = Vector3.new(w + 0.8, h + 0.8, 0.4)
		part(parent, "PapanNama", edge, cf, M.Wood, Color3.fromRGB(74, 47, 28))
		local face =
			part(parent, "PapanMuka", Vector3.new(w, h, 0.6), cf, M.WoodPlanks, wood or Color3.fromRGB(196, 146, 86))
		for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui")
			g.Face = side
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 50
			g.LightInfluence = 1
			g.Parent = face
			local l = Instance.new("TextLabel")
			l.Size = UDim2.fromScale(0.94, 0.8)
			l.Position = UDim2.fromScale(0.03, 0.1)
			l.BackgroundTransparency = 1
			l.Font = Enum.Font.FredokaOne
			l.TextScaled = true
			l.TextColor3 = ink or Color3.fromRGB(255, 244, 214)
			l.Text = text
			l.Parent = g
		end
		return face
	end

	-- Words on a board that a model already has: an invisible sheet with the text on both sides.
	local function signText(parent, text, cf, w, h, thick, ink)
		local face = board(parent, text, cf, w, h, nil, ink)
		face.Transparency = 1
		face.CanCollide, face.CastShadow = false, false
		face.Size = Vector3.new(w, h, thick or 0.1)
		for _, d in parent:GetChildren() do
			if d.Name == "PapanNama" and (d.Position - cf.Position).Magnitude < 0.1 then
				d:Destroy()
			end
		end
	end

	-- Plane geometry -------------------------------------------------------------------------------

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

	local function segmentDistance(x, z, a, b)
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local len2 = dx * dx + dz * dz
		local t = len2 > 0 and math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / len2, 0, 1) or 0
		local ex, ez = x - a[1] - dx * t, z - a[2] - dz * t
		return math.sqrt(ex * ex + ez * ez)
	end

	local function lineDistance(x, z, points, closed)
		local best = math.huge
		for i = 1, #points - 1 do
			best = math.min(best, segmentDistance(x, z, points[i], points[i + 1]))
		end
		if closed then
			best = math.min(best, segmentDistance(x, z, points[#points], points[1]))
		end
		return best
	end

	local function edgeDistance(points, x, z)
		return lineDistance(x, z, points, true)
	end

	-- Rotated rectangle: is (x, z) within `grow` of a w by d box standing at cx, cz with this yaw?
	local function inBox(x, z, cx, cz, yaw, w, d, grow)
		local p = CFrame.Angles(0, math.rad(-(yaw or 0)), 0) * Vector3.new(x - cx, 0, z - cz)
		return math.abs(p.X) < w / 2 + (grow or 0) and math.abs(p.Z) < d / 2 + (grow or 0)
	end

	-- Bounding rectangles let a terrain chunk skip everything that cannot touch it.
	local function rectOf(points, grow)
		local r = { math.huge, -math.huge, math.huge, -math.huge }
		for _, p in points do
			r[1], r[2] = math.min(r[1], p[1] - grow), math.max(r[2], p[1] + grow)
			r[3], r[4] = math.min(r[3], p[2] - grow), math.max(r[4], p[2] + grow)
		end
		return r
	end
	local function touches(r, x0, x1, z0, z1)
		return r[1] < x1 and r[2] > x0 and r[3] < z1 and r[4] > z0
	end

	-- 1. Park the old map --------------------------------------------------------------------------

	function steps.park()
		local p = parkFolder()
		local n = 0
		-- Generated by the retired village_tidy tool, or thousands of single rice plants: version 669 has them.
		for _, name in { "Kampung", "KampungHubs", "Jalanan", "PlotYards" } do
			local f = map:FindFirstChild(name)
			if f then
				f.Parent = p
				n += 1
			end
		end
		for _, name in { "Trees", "RiverBank" } do
			local f = map.Nature:FindFirstChild(name)
			if f then
				-- keep one of each kind as a template, drop the hundreds of copies
				local kept = {}
				for _, m in f:GetChildren() do
					if kept[m.Name] then
						m:Destroy()
					else
						kept[m.Name] = true
						m.Parent = p
					end
				end
				f:Destroy()
				n += 1
			end
		end
		local village = map.Village
		local sawah = village:FindFirstChild("LookDevSawahR8_sawah_r8")
		if sawah then
			for _, d in sawah:GetChildren() do
				if not d.Name:find("^Gubuk") then
					d:Destroy()
				end
			end
			sawah.Parent = p
			n += 1
		end
		for _, name in
			{
				"LookDevBambooBridgeR10_bamboo_bridge_r10",
				"LookDevRiverR8_river_r8",
				"LookDevRocksR9_rocks_r9",
				"LookDevPlotsR8_plots_r8",
				"LookDevSignpostsR10_signposts_r10",
			}
		do
			local f = village:FindFirstChild(name)
			if f then
				f.Parent = p
				n += 1
			end
		end
		local plaza = map.Hubs:FindFirstChild("alun_alun_area")
		if plaza and not plan.hubs.alun then
			plaza.Parent = p
			n += 1
		end
		return "parked " .. n
	end

	-- 2. Terrain: one height and one material per column, village and hills together -----------------

	local E = plan.extent
	local river = plan.water.river
	local RIVER_BED, RIVER_LEVEL = -12, -4.5

	local function smooth(t)
		t = math.clamp(t, 0, 1)
		return t * t * (3 - 2 * t)
	end

	local outsideDistance, hillAt, riverLine, fields -- set below, once the land is known

	local function terraceAt(x, z)
		return fields.terraceAt(x, z)
	end

	-- The ends of a terraced field lean down to the lawn as a grassy slope instead of a cliff.
	local function flankAt(x, z)
		local best = 0
		for index, f in plan.sawah do
			local d = edgeDistance(f.points, x, z)
			if d < 55 then
				local t = math.clamp(fields.climb(f, index, x, z), 0, 1)
				best = math.max(best, math.max(0, t * f.bands - 0.7) * f.step * smooth(1 - d / 55))
			end
		end
		return best
	end

	-- The highest terrace near the village edge sets how high the hills start there, so no step shows.
	local function shelfAt(x, z)
		local cx, cz = math.clamp(x, E.x0 + 3, E.x1 - 3), math.clamp(z, E.z0 + 3, E.z1 - 3)
		local best = 0
		for _, o in { { 0, 0 }, { 14, 0 }, { -14, 0 }, { 0, 14 }, { 0, -14 } } do
			local h = terraceAt(cx + o[1], cz + o[2])
			best = math.max(best, h and h - GROUND or flankAt(cx + o[1], cz + o[2]))
		end
		return best
	end

	-- the hills, the volcanoes and the river outside the village
	local land = Horizon.new(plan, shelfAt)
	outsideDistance, hillAt, riverLine = land.outsideDistance, land.hillAt, land.riverLine
	fields = Sawah.new(plan, riverLine)

	local channels = plan.water.channels or {}
	local pond = plan.water.pond

	-- Height, material and water level (nil = dry) of one column. `near` lists what can touch the chunk.
	local function column(x, z, near)
		local d = outsideDistance(x, z)
		local h, mat, water = GROUND, M.Grass, nil
		if d > 0 then
			h = hillAt(x, z)
			local patch = math.noise(x / 60, z / 60, 9.1)
			if (h > 14 and patch > -0.15) or land.wood(x, z) > 0.4 then
				mat = M.LeafyGrass
			end
			if h > 235 + patch * 60 then
				mat = M.Rock
			elseif h > 175 + patch * 60 then
				mat = M.LeafyGrass
			end
		else
			local terrace, _, _, along = terraceAt(x, z)
			if terrace then
				h = terrace
				-- the outer lip of each step is a grassy bund, the rest is wet mud under the rice
				mat = (along and along < 4.5) and M.Grass or M.LeafyGrass
			else
				h += flankAt(x, z)
				-- longer, darker grass in patches, so a lawn is not one flat colour
				if math.noise(x / 34, z / 34, 12.6) > 0.16 then
					mat = M.LeafyGrass
				end
				for _, a in near.areas do
					if inside(a.points, x, z) then
						if a.kind == "alun_rumput" then
							mat = M.Grass
						elseif a.kind == "paving" then
							mat = M.Pavement
						else
							mat = M.Ground
						end
					end
				end
				local wobble = math.noise(x / 17, z / 17, 3.3) * 1.5
				for _, r in near.roads do
					local reach = r.width / 2 + (r.kind == "aspal" and 2.5 or wobble)
					-- a footpath that crosses paving stays paved
					local paved = mat == M.Pavement and r.kind ~= "aspal"
					if not paved and lineDistance(x, z, r.points, r.closed) < reach then
						mat = M.Ground
					end
				end
				for _, home in near.houses do
					local dx, dz = math.sin(math.rad(home.yaw)), math.cos(math.rad(home.yaw))
					-- the trodden front yard, and a footpath from it towards the road
					if
						inBox(x, z, home.x + dx * 18, home.z + dz * 18, home.yaw, 30 + wobble * 2, 9 + wobble)
						or inBox(x, z, home.x + dx * 27, home.z + dz * 27, home.yaw, 6 + wobble, 14)
					then
						mat = M.Ground
					end
				end
				for _, p in near.plots do
					if inBox(x, z, p.x, p.z, p.yaw, YARD * 2, DEEP * 2) then
						mat = plan.plot and M.Grass or M.Ground
						local zones = plan.plot and plan.plot.zones or {}
						local q = CFrame.Angles(0, math.rad(-p.yaw), 0) * Vector3.new(x - p.x, 0, z - p.z)
						for _, name in BARE do
							local b = zones[name]
							local grow = wobble - 0.5
							if
								b
								and q.X > b[1] - grow
								and q.X < b[3] + grow
								and q.Z > b[2] - grow
								and q.Z < b[4] + grow
							then
								mat = M.Ground
							end
						end
						-- the channel and the ditches between the ridges: real water, under the bunds of assets/kebun
						for _, b in plan.plot and plan.plot.water or {} do
							if q.X > b[1] and q.X < b[3] and q.Z > b[2] and q.Z < b[4] then
								h, mat, water = GROUND + b[5] - 1.7, M.Mud, GROUND + b[5]
							end
						end
					end
				end
				for _, q in near.rice do
					if inBox(x, z, q.x, q.z, q.yaw, q.w - 3, q.d - 3) then
						mat = M.Mud
					end
				end
			end
		end
		if near.river then
			local rd = lineDistance(x, z, riverLine) + math.noise(x / 40, z / 40, 2.2) * 3
			local half = river.width / 2
			if rd < half + 30 then
				local bank = RIVER_BED + math.max(0, rd - half * 0.55) * 0.72
				if d > 0 then
					bank = RIVER_BED + math.max(0, rd - half * 0.55) * 0.55
				end
				-- outside the village the hills already slope down to the bed, so the water does not wait for a cut
				h = math.min(h, bank)
				if h < -0.5 then
					mat = M.Sand
				end
				water = RIVER_LEVEL
			end
		end
		for _, c in near.channels do
			local cd = lineDistance(x, z, c.points)
			if cd < c.width / 2 + 3 then
				local level = h
				h = math.min(h, cd < c.width / 2 and level - 5.5 or level - 0.6)
				mat = cd < c.width / 2 and M.Mud or M.Grass
				if cd < c.width / 2 then
					water = level - 1.6
				end
			end
		end
		if near.pond and inside(pond.points, x, z) then
			local e = edgeDistance(pond.points, x, z)
			h = math.min(h, GROUND - math.min(7, 1 + e * 1.1))
			mat = M.Mud
			water = GROUND - 1.6
		end
		-- the spring last: its pool is the head of the channels
		if d < 60 then
			local sh, material, level = land.springAt(x, z)
			if sh and material == "Sand" then
				h, mat, water = math.min(h, sh), M.Sand, level
			elseif sh and sh > h then
				h, mat, water = sh, M[material], level
			end
		end
		return h, mat, water
	end

	-- Drawn surface = cell floor + 2 + 4 * occupancy (measured 2026-12-23), so occupancy = (h - 2 - floor) / 4.
	function steps.terrain(from, to)
		T:SetMaterialColor(M.Grass, Color3.fromRGB(112, 150, 76))
		T:SetMaterialColor(M.LeafyGrass, Color3.fromRGB(90, 132, 62))
		T:SetMaterialColor(M.Ground, Color3.fromRGB(150, 110, 72))
		T:SetMaterialColor(M.Mud, Color3.fromRGB(98, 76, 48))
		T:SetMaterialColor(M.Rock, Color3.fromRGB(112, 116, 118))
		T:SetMaterialColor(M.Pavement, Color3.fromRGB(176, 166, 150))
		local C, N = 64, 16
		local X0, X1, Z0, Z1, Y0 = -1280, 1280, -1600, 1216, -40
		local chunks = 0
		for cx = from or X0, (to or X1) - C, C do
			for cz = Z0, Z1 - C, C do
				local x1, z1 = cx + C, cz + C
				local near = { areas = {}, roads = {}, plots = {}, channels = {}, houses = {}, rice = {} }
				for _, a in plan.areas do
					if touches(rectOf(a.points, 2), cx, x1, cz, z1) then
						table.insert(near.areas, a)
					end
				end
				for _, r in plan.roads do
					if touches(rectOf(r.points, r.width / 2 + 5), cx, x1, cz, z1) then
						table.insert(near.roads, r)
					end
				end
				for _, q in plan.rice or {} do
					if touches(rectOf({ { q.x, q.z } }, 44), cx, x1, cz, z1) then
						table.insert(near.rice, q)
					end
				end
				for _, p in plan.plots do
					if touches(rectOf({ { p.x, p.z } }, math.sqrt(YARD ^ 2 + DEEP ^ 2)), cx, x1, cz, z1) then
						table.insert(near.plots, p)
					end
				end
				for _, h in plan.houses do
					if touches(rectOf({ { h.x, h.z } }, 40), cx, x1, cz, z1) then
						table.insert(near.houses, h)
					end
				end
				for _, c in channels do
					if touches(rectOf(c.points, c.width / 2 + 5), cx, x1, cz, z1) then
						table.insert(near.channels, c)
					end
				end
				near.river = touches(rectOf(riverLine, river.width / 2 + 40), cx, x1, cz, z1)
				near.pond = pond and touches(rectOf(pond.points, 4), cx, x1, cz, z1)
				local cols, top = {}, -40
				for i = 1, N do
					cols[i] = {}
					for k = 1, N do
						local h, mat, water = column(cx + i * 4 - 2, cz + k * 4 - 2, near)
						cols[i][k] = { h, mat, water }
						top = math.max(top, h, water or -40)
					end
				end
				-- everything above is cleared too, so a rerun never leaves old ground in the air
				local ny = math.max(14, math.ceil((top - Y0) / 4) + 2)
				-- and the column itself first: a cell written as water keeps whatever solid it held before
				T:FillRegion(Region3.new(Vector3.new(cx, Y0, cz), Vector3.new(x1, 476, z1)), 4, M.Air)
				local mats, occ = table.create(N), table.create(N)
				for i = 1, N do
					mats[i], occ[i] = table.create(ny), table.create(ny)
					for j = 1, ny do
						local mj, oj = table.create(N), table.create(N)
						local floor = Y0 + (j - 1) * 4
						for k = 1, N do
							local col = cols[i][k]
							local o = math.clamp((col[1] - 2 - floor) / 4, 0, 1)
							if o > 0 then
								mj[k], oj[k] = col[2], math.max(o, 0.02)
							elseif col[3] and col[3] > floor then
								-- water is drawn at floor + 4 * occupancy, without the two studs the ground gets
								mj[k], oj[k] = M.Water, math.clamp((col[3] - floor) / 4, 0.05, 1)
							else
								mj[k], oj[k] = M.Air, 0
							end
						end
						mats[i][j], occ[i][j] = mj, oj
					end
				end
				T:WriteVoxels(Region3.new(Vector3.new(cx, Y0, cz), Vector3.new(x1, Y0 + ny * 4, z1)), 4, mats, occ)
				chunks += 1
				if chunks % 8 == 0 then
					task.wait()
				end
			end
		end
		return "terrain chunks " .. chunks
	end

	local terrainOnly = RaycastParams.new()
	terrainOnly.FilterType = Enum.RaycastFilterType.Include
	terrainOnly.FilterDescendantsInstances = { T }
	local function surface(x, z)
		local hit = workspace:Raycast(Vector3.new(x, 700, z), Vector3.new(0, -900, 0), terrainOnly)
		if not hit or hit.Material == M.Water then
			return nil
		end
		return hit.Position.Y, hit.Normal.Y, hit.Material
	end

	-- 3. Hubs --------------------------------------------------------------------------------------

	-- Degrees from a model's own pivot to its front: the market and the black market were built facing -Z.
	local FRONT = { pasar = 180 }
	-- Where the watch post's blank board and its cell are, from boxes.json of village_set3.
	local RONDA_SIGN, RONDA_CELL = Vector3.new(0, 12.7, 11.4), Vector3.new(10.45, 2.4, -4.9)
	local KIOSKS = {
		"SAYUR SEGAR",
		"TOKO KELONTONG",
		"BUMBU DAPUR",
		"SEWA KIOS",
		"SEMBAKO",
		"AYAM POTONG",
		"PULSA & TOKEN",
		"IKAN ASIN",
		"KREDIT PANCI",
		"JUAL KARUNG",
	}
	-- Studs of foundation below the floor, at scale 1: these two models stand on a slab that belongs in the ground.
	local SINK = { pasar = 4.93 }

	-- What belongs to a hub and moves (and spreads) with it: { path under JuraganMap, hub, keep feet on the ground }.
	local CARRIED = {
		{ "LogicAnchors.Prompt_pasar", "pasar" },
	}

	local function at(path)
		local i = map
		for name in path:gmatch("[^%.]+") do
			i = i and i:FindFirstChild(name)
		end
		return i
	end

	local function hubModel(key)
		for _, m in map.Hubs:GetChildren() do
			if m:GetAttribute("MapHub") == key then
				return m
			end
		end
		return nil
	end

	-- The hub's frame: centre of its footprint on the ground, front along +Z.
	local function hubFrame(key)
		local h = plan.hubs[key]
		return yawFrame(h.x, h.z, h.yaw)
	end
	Builder.hubFrame = hubFrame

	local function pivotOf(inst)
		return inst:IsA("Model") and inst:GetPivot() or inst.CFrame
	end

	-- Before the first move: remember where each carried thing stood in its hub, at the hub's scale 1.
	local function remember()
		for _, c in CARRIED do
			local inst, hub = at(c[1]), hubModel(c[2])
			if inst and hub and not inst:GetAttribute("HubRel") then
				local cf = hub:GetBoundingBox()
				local lo = bounds(hub)
				local yaw = select(2, hub:GetPivot():ToOrientation())
				local frame = CFrame.new(cf.X, lo.Y, cf.Z) * CFrame.Angles(0, yaw + math.rad(FRONT[c[2]] or 0), 0)
				local rel = frame:Inverse() * pivotOf(inst)
				inst:SetAttribute("HubRel", rel.Rotation + rel.Position / hub:GetScale())
			end
		end
	end

	local function house(parent, x, z, yaw, scale, trim, wall, name)
		local m = tpl("rumah_desa_as_balai"):Clone()
		m:ScaleTo(scale)
		m:SetAttribute("MapHub", nil)
		m:SetAttribute("LayoutScaled", nil)
		m.Name = name
		for _, d in m:GetDescendants() do
			if d:IsA("MeshPart") then
				d.Anchored = true
				if d.Name == "RumahDesa_Hijau" and trim then
					d.TextureID = ""
					d.Material = M.Wood
					d.Color = trim
				elseif d.Name == "RumahDesa_Plester" and wall then
					d.TextureID = ""
					d.Material = M.Plaster
					d.Color = wall
				end
			end
		end
		m:PivotTo(yawFrame(x, z, yaw, GROUND - 0.05))
		m.Parent = parent
		return m
	end

	local function stall(parent, id, cf, scale)
		local g = Instance.new("Model")
		g.Name = "Lapak_" .. id
		for _, d in hubModel("pasar"):GetDescendants() do
			if d:IsA("MeshPart") and d.Name:find("Stall_" .. id .. "_", 1, true) then
				local c = d:Clone()
				if c:GetAttribute("Tersimpan") then -- put away in the market itself, see marketInside
					c.Transparency, c.CanCollide = 0, true
				end
				c.Parent = g
			end
		end
		local lo, hi = bounds(g)
		-- the stalls face +X in the market; turn them to the frame's +Z
		g.WorldPivot = CFrame.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2)
			* CFrame.Angles(0, select(2, hubModel("pasar"):GetPivot():ToOrientation()) + math.rad(90), 0)
		g:ScaleTo(scale)
		g:PivotTo(cf)
		g.Parent = parent
		return g
	end

	local function flagpole(parent, cf)
		post(parent, "Tiang", cf, 20, 0.4, M.Metal, Color3.fromRGB(225, 225, 225))
		part(
			parent,
			"Umpak",
			Vector3.new(2.8, 0.9, 2.8),
			cf * CFrame.new(0, 0.45, 0),
			M.Concrete,
			Color3.fromRGB(200, 196, 186)
		)
		for i, c in { Color3.fromRGB(245, 245, 245), Color3.fromRGB(206, 32, 38) } do
			part(
				parent,
				i == 1 and "Putih" or "Merah",
				Vector3.new(5, 1.7, 0.14),
				cf * CFrame.new(2.7, 16.6 + i * 1.7 - 0.85, 0),
				M.SmoothPlastic,
				c
			)
		end
	end

	local function moveTo(inst, cf)
		if inst:IsA("Model") then
			inst:PivotTo(cf)
		else
			inst.CFrame = cf
		end
	end

	-- Feet on the ground at a point, looking along the frame's +Z.
	local function stand(m, cf, y)
		if not m then
			return
		end
		m:PivotTo(cf * CFrame.Angles(0, math.rad(180), 0))
		anchorAll(m)
		local lo = math.huge
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 and not p:FindFirstAncestorWhichIsA("Accessory") then
				local r = p.CFrame.Rotation
				local e = (
					math.abs(r.UpVector.Y) * p.Size.Y
					+ math.abs(r.RightVector.Y) * p.Size.X
					+ math.abs(r.LookVector.Y) * p.Size.Z
				) / 2
				lo = math.min(lo, p.Position.Y - e)
			end
		end
		m:PivotTo(m:GetPivot() + Vector3.new(0, (y or cf.Y) - lo, 0))
	end

	-- The redesigned hubs are whole models made by script (assets/desa_hubs), already at their final size.
	local function dressed(name, parent, key)
		local m = tpl("Hub_" .. name):Clone()
		m:PivotTo(hubFrame(key))
		m.Parent = parent
		return m
	end

	-- Words on the blank board called `name` of such a model.
	local function words(m, parent, text, key, name, ink)
		local size = m:GetAttribute("Size_" .. name)
		signText(parent, text, hubFrame(key) * CFrame.new(m:GetAttribute("Sign_" .. name)), size.X, size.Y, nil, ink)
	end

	local function shopsReady()
		local set = ServerStorage:FindFirstChild("VillageSet")
		for _, s in plan.shops or {} do
			for _, name in { "ruko_" .. s.name, "isi_" .. s.name, s.door ~= "" and s.door or nil } do
				if not (set and set:FindFirstChild(name)) then
					return false
				end
			end
		end
		return plan.shops ~= nil and set:FindFirstChild("atap_los") ~= nil and set:FindFirstChild("atap_terang") ~= nil
	end

	-- Under the roof: one slab of smooth cement, the tarp stalls, food carts and tables. The first stalls and loose things of the
	-- market only turn invisible, because stall() still copies them for the warung and the alleys.
	-- Its loose baskets, jars and crates and its own grey back wall go too: assets/pasar_muka has a plastered wall behind it.
	local PUT_AWAY = { "^Stall_", "^Env_", "^Ground_Path", "^Props_", "^Wall_" }

	local function putAway(name)
		for _, start in PUT_AWAY do
			if name:find(start) then
				return true
			end
		end
		return false
	end

	local function marketInside(k, pf)
		for _, s in plan.market_stalls or {} do
			if not ServerStorage.VillageSet:FindFirstChild(s.name) then
				return "stalls not installed: " .. s.name
			end
		end
		local ground
		for _, d in hubModel("pasar"):GetDescendants() do
			if d:IsA("BasePart") then
				if d.Name:find("^Ground_Dirt") then
					ground = d
				elseif putAway(d.Name) then
					d.Transparency, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = 1, false, false, false, false
					d:SetAttribute("Tersimpan", true)
				end
			end
		end
		-- the market stands on a slab of its own, about a stud over the village's ground
		local top = 1.07
		if ground then
			local cf, half = ground.CFrame, ground.Size / 2
			top = cf.Y
				+ math.abs(cf.RightVector.Y) * half.X
				+ math.abs(cf.UpVector.Y) * half.Y
				+ math.abs(cf.LookVector.Y) * half.Z
				- pf.Y
		end
		top += 0.08
		part(
			k,
			"LantaiSemen",
			Vector3.new(95.6, 1, 80),
			pf * CFrame.new(0, top - 0.5, -0.4),
			M.Concrete,
			Color3.fromRGB(186, 184, 176)
		)
		for _, s in plan.market_stalls do
			local cf = pf * CFrame.new(s.x, top + (s.y or 0), s.z) * CFrame.Angles(0, math.rad(s.yaw), 0)
			local m = tpl(s.name):Clone()
			anchorAll(m)
			m:PivotTo(cf)
			m:SetAttribute("Lapis", "dalam") -- client/World/MarketLod leaves it out from afar
			m.Parent = k
			if s.sign ~= "" then -- the blank board of assets/pasar_dalam
				signText(k, s.sign, cf * CFrame.new(0, 8.95, 5.9), 4.9, 1, nil, Color3.fromRGB(45, 35, 28))
			end
		end
		return "cement floor, stalls " .. #plan.market_stalls
	end

	-- The six shops on the two sides of the market, in place of its flat painted walls. Three have goods the game sells
	-- already; the other three wait behind a rolling door for their feature.
	-- The front of the market: four closed shops of assets/pasar_muka, in place of the open passages of the first model.
	-- Text, then x, y, z of its cloth in the market's frame, w, h; true: a light cloth, so dark letters.
	local FRONT_MODELS = { "pasar_muka_1", "pasar_muka_2", "pasar_muka_3", "pasar_belakang", "pasar_isi_depan" }
	local FRONT_SIGNS = {
		{ "FOTOKOPI", -45.4, 14.95, 51.7, 6, 1.7, true },
		{ "JAJANAN PASAR", -28.6, 14.95, 51.7, 6, 1.7 },
		{ "PULSA & TOKEN", 28.6, 14.95, 51.7, 6, 1.7, true },
		{ "TUKANG CUKUR", 45.4, 14.95, 51.7, 6, 1.7 },
	}

	local function frontReady()
		local set = ServerStorage:FindFirstChild("VillageSet")
		return set ~= nil and set:FindFirstChild("pasar_isi_depan") ~= nil
	end

	local function marketFront(k, pf)
		for _, name in FRONT_MODELS do
			local m = tpl(name):Clone()
			anchorAll(m)
			m:PivotTo(pf)
			m.Parent = k
		end
		for _, b in FRONT_SIGNS do
			local ink = b[7] and Color3.fromRGB(58, 34, 24) or nil
			signText(k, b[1], pf * CFrame.new(b[2], b[3], b[4]), b[5], b[6], nil, ink)
		end
		for _, x in { -41.3, -24.4, 24.4, 41.3 } do -- one lamp in each shop, for the evening
			local bulb = part(
				k,
				"Bohlam",
				Vector3.new(0.7, 0.7, 0.7),
				pf * CFrame.new(x, 12.3, 46.5),
				M.SmoothPlastic,
				Color3.fromRGB(255, 240, 205)
			)
			bulb.CanCollide, bulb.CastShadow = false, false
		end
	end

	-- The yard behind the market (assets/halaman_pasar): loading dock with its truck, motorbike parking, rubbish bin.
	local function marketYard(k)
		local yard, set = plan.market_yard, ServerStorage.VillageSet
		for _, m in yard and yard.models or {} do
			if not set:FindFirstChild(m.name) then
				return "yard not installed: " .. m.name
			end
		end
		if not yard then
			return "no yard in this plan"
		end
		local top = GROUND + 0.4 -- the paving stones of the terrain come up through a lower slab
		-- plants of an earlier plan that would stand on the cement or lean over it (a bamboo clump is 4 wide); the step "trees" follows the new plan by itself
		local plants = map.Desa:FindFirstChild("Pohon")
		for _, d in plants and plants:GetChildren() or {} do
			local at3 = d:IsA("PVInstance") and d:GetPivot().Position
			for _, s in yard.slabs do
				if at3 and at3.X > s[1] - 4 and at3.X < s[2] + 4 and at3.Z > s[3] and at3.Z < s[4] + 4 then
					d:Destroy()
					break
				end
			end
		end
		for _, s in yard.slabs do
			part(
				k,
				"SemenHalaman",
				Vector3.new(s[2] - s[1], 1, s[4] - s[3]),
				CFrame.new((s[1] + s[2]) / 2, top - 0.5, (s[3] + s[4]) / 2),
				M.Concrete,
				Color3.fromRGB(176, 174, 166)
			)
		end
		for _, m in yard.models do
			place(tpl(m.name), k, m.x, m.z, m.yaw, nil, top)
			if m.sign ~= "" then
				local c = m.sign_at
				local cf = yawFrame(m.x, m.z, m.yaw, top) * CFrame.new(c[1], c[2], c[3])
				-- one that leans is the sticker on the truck's dark windshield: white letters
				local ink = c[6] ~= 0 and Color3.new(1, 1, 1) or Color3.fromRGB(45, 35, 28)
				signText(k, m.sign, cf * CFrame.Angles(-math.rad(c[6]), 0, 0), c[4], c[5], 0.05, ink)
			end
		end
		for _, q in yard.motors do
			place(tpl("motor_bebek"), k, q.x, q.z, q.yaw, 5.7, top)
		end
		for _, l in yard.lamps do
			local bulb = part(
				k,
				"Bohlam",
				Vector3.new(0.7, 0.7, 0.7),
				CFrame.new(l[1], top + l[2] - 0.2, l[3]),
				M.SmoothPlastic,
				Color3.fromRGB(255, 240, 205)
			)
			bulb.CanCollide, bulb.CastShadow = false, false
		end
		return "yard " .. #yard.models .. ", motorbikes " .. #yard.motors
	end

	-- Every .glb brings its own copy of the two atlases of the market (the same picture, byte for byte). All meshes wear the
	-- first copy, so a phone holds each picture once.
	local ATLASES = {
		{ "^pasar_muka_", "^pasar_belakang", "^ruko_", "^atap_", "^pintu_" },
		{
			"^isi_",
			"^pasar_isi_depan",
			"^lapak_",
			"^lampu_gantung",
			"^bongkar_muat",
			"^truk_sayur",
			"^parkir_pasar",
			"^bak_sampah",
			"^gerobak_dorong",
		},
	}

	local function shareAtlases(k)
		local changed = 0
		for _, names in ATLASES do
			local first, look
			for _, m in k:GetChildren() do
				local ours = false
				for _, start in names do
					ours = ours or m.Name:find(start) ~= nil
				end
				for _, d in ours and m:GetDescendants() or {} do
					local own = d:IsA("MeshPart") and d:FindFirstChildWhichIsA("SurfaceAppearance")
					if d:IsA("MeshPart") and not first then
						if own or d.TextureID ~= "" then
							first, look = d, own
						end
					elseif d:IsA("MeshPart") then
						if own then
							own:Destroy()
						end
						d.TextureID = first.TextureID
						if look then
							look:Clone().Parent = d
						end
						changed += 1
					end
				end
			end
		end
		return changed
	end

	-- The whole market as one light mesh (assets/pasar_jauh), unseen until client/World/MarketLod shows it from afar.
	local function marketFar(k, pf)
		local set = ServerStorage.VillageSet
		if not (frontReady() and set:FindFirstChild("truk_sayur") and set:FindFirstChild("pasar_jauh")) then
			return "far version not installed"
		end
		local m = tpl("pasar_jauh"):Clone()
		anchorAll(m)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = 1, false, false, false, false
			end
		end
		m:PivotTo(pf)
		m:SetAttribute("Lapis", "jauh")
		m.Parent = k
		return "far version ready"
	end

	function steps.pasar()
		if not shopsReady() then
			return "ruko_samping not installed, the old sides stay"
		end
		local k = desa("RukoPasar")
		local pf = hubFrame("pasar")
		k:SetAttribute("Bingkai", pf) -- the market's frame, for client/World/MarketLod
		local old = map.Desa:FindFirstChild("Hub")
		for _, d in old and old:GetChildren() or {} do
			local at3 = d:IsA("BasePart") and pf:PointToObjectSpace(d.Position)
			-- the plaster, the wooden rail and the name boards that belonged to the flat sides
			if d.Name == "pasar_samping" or at3 and math.abs(math.abs(at3.X) - 49) < 3 and math.abs(at3.Z) < 41 then
				d:Destroy()
			end
		end
		if frontReady() then
			for _, d in old and old:GetChildren() or {} do -- the first front, and the four names over its shops
				local at3 = d:IsA("BasePart") and pf:PointToObjectSpace(d.Position)
				local sign = at3 and math.abs(at3.X) > 22 and math.abs(at3.Z - 51.7) < 1 and math.abs(at3.Y - 14.95) < 2
				if d.Name == "PasarMuka" or sign then
					d:Destroy()
				end
			end
			marketFront(k, pf)
		end
		for _, s in plan.shops do
			local cf = pf * CFrame.new(s.x, 0, s.z) * CFrame.Angles(0, math.rad(s.yaw), 0)
			local function set(name, at2)
				local m = tpl(name):Clone()
				anchorAll(m)
				m:PivotTo(at2)
				m.Parent = k
			end
			set("ruko_" .. s.name, cf)
			set("isi_" .. s.name, cf)
			local dark = Color3.fromRGB(58, 34, 24)
			local c = s.sign_at
			-- white letters on the green cloth, dark ones on yellow and white
			local ink = (s.name ~= "warteg" and s.name ~= "pakaian") and dark or nil
			signText(k, s.sign, cf * CFrame.new(c[1], c[2], c[3]), 11, 1.7, nil, ink)
			if s.door ~= "" then
				local door = cf * CFrame.new(0, 0.5, s.face - 0.05)
				set(s.door, door)
				local side = s.door == "pintu_kanan" and -6.2 or 6.2
				signText(k, "JURAGAN SEDANG MUDIK", door * CFrame.new(side, 5.3, 0.2), 4.8, 1.9, nil, dark)
			end
		end
		-- one roof over the whole market; its clear sheets let the sun through
		local over = plan.market_roof
		for _, name in { "atap_los", "atap_terang" } do
			local roof = tpl(name):Clone()
			anchorAll(roof)
			roof:PivotTo(pf * CFrame.new(over.x, 0, over.z))
			for _, d in name == "atap_terang" and roof:GetDescendants() or {} do
				if d:IsA("MeshPart") then
					d.Transparency, d.CastShadow = 0.5, false
				end
			end
			roof.Parent = k
		end
		-- client/World/Lamps lights every part of this name when it gets dark, and with "Selalu" by day too
		for _, l in over.lamps do
			local bulb = part(
				k,
				"Bohlam",
				Vector3.new(0.9, 0.9, 0.9),
				pf * CFrame.new(l[1], l[2] - 0.2, l[3]),
				M.SmoothPlastic,
				Color3.fromRGB(255, 240, 205)
			)
			bulb.CanCollide, bulb.CastShadow = false, false
			bulb:SetAttribute("Selalu", true)
		end
		return "shops "
			.. #plan.shops
			.. ", one roof, lamps "
			.. #over.lamps
			.. ", "
			.. marketInside(k, pf)
			.. ", "
			.. marketYard(k)
			.. ", "
			.. marketFar(k, pf)
			.. ", shared pictures "
			.. shareAtlases(k)
	end

	function steps.hubs()
		remember()
		local k = desa("Hub")
		-- Bang Jago's old den was a black box; the new one is a model of its own
		for _, key in { "gelap", "ronda" } do
			local old = hubModel(key)
			if old then
				old.Parent = parkFolder()
			end
		end
		for _, key in { "pasar", "alun" } do
			local h, m = plan.hubs[key], hubModel(key == "alun" and "plaza" or key)
			if h and m then
				m:ScaleTo(h.scale or m:GetScale())
				m:PivotTo(yawFrame(h.x, h.z, h.yaw + (FRONT[key] or 0)))
				local cf = m:GetBoundingBox()
				local lo = bounds(m)
				local base = GROUND - (SINK[key] or 0) * m:GetScale()
				m:PivotTo(m:GetPivot() + Vector3.new(h.x - cf.X, base - lo.Y, h.z - cf.Z))
			end
		end
		for _, c in CARRIED do
			local inst, h = at(c[1]), plan.hubs[c[2]]
			local rel = inst and inst:GetAttribute("HubRel")
			if rel then
				local s = h.scale or 1
				local cf = hubFrame(c[2]) * CFrame.new(0, -(SINK[c[2]] or 0) * s, 0) * (rel.Rotation + rel.Position * s)
				-- a prompt is found by distance to the player, so it stays at chest height whatever the hub's scale
				if c[1]:find("Prompt_") then
					cf += Vector3.new(0, GROUND + 3.5 - cf.Y, 0)
				end
				moveTo(inst, cf)
			end
		end

		-- Pasar: the front hall and the dressed back wall, both made for the market at scale 1. Their sign
		-- boards are blank; the back one is the first thing you read from the bridge.
		local pf = hubFrame("pasar")
		local front = frontReady() -- then step `pasar` stands it, with its own four names
		if not front then
			local muka = tpl("PasarMuka"):Clone()
			muka:PivotTo(pf)
			muka.Parent = k
		end
		signText(k, "PASAR DESA", pf * CFrame.new(0, 20.5, 53.75), 22, 3.7)
		signText(k, "PASAR DESA", pf * CFrame.new(0, 8.9, -44.5), 33, 4.8)
		-- the cloth banners of the gate, and of the first front, at the places in assets/pasar_muka/boxes.json
		for _, b in
			{
				{ "BUKA", -13.9, 9.9, 52.95, 3.2, 1.6, true },
				{ "TIDAK TERIMA UTANG", 13.9, 9.9, 52.95, 3.4, 1.8, true },
				{ "BERAS & TELUR", -28.6, 14.95, 51.7, 6, 1.7 },
				{ "PAKAIAN MURAH", -45.4, 14.95, 51.7, 6, 1.7, true },
				{ "BUAH LOKAL", 28.6, 14.95, 51.7, 6, 1.7, true },
				{ "SERVIS HP", 45.4, 14.95, 51.7, 6, 1.7 },
			}
		do
			if front and math.abs(b[2]) > 20 then
				continue
			end
			-- true: a light cloth, so dark letters
			local ink = b[7] and Color3.fromRGB(58, 34, 24) or nil
			signText(k, b[1], pf * CFrame.new(b[2], b[3], b[4]), b[5], b[6], nil, ink)
		end

		-- the flat painted sides, only until the six shops of assets/ruko_samping are installed
		for _, side in shopsReady() and {} or { 1, -1 } do
			local wall = tpl("pasar_samping"):Clone()
			anchorAll(wall)
			wall:PivotTo(pf * CFrame.new(side * 50.4, 0, -0.5) * CFrame.Angles(0, side == 1 and 0 or math.pi, 0))
			wall.Parent = k
			-- five cloth banners over the kiosks, at the heights in boxes.json
			for i, z in { 35, 15, -5, -15, -35 } do
				local words = KIOSKS[side == 1 and i or i + 5]
				local face = wall:GetPivot() * CFrame.new(-0.98, 14.85, z) * CFrame.Angles(0, math.rad(90), 0)
				signText(k, words, face, 7.2, 1.9)
			end
			-- a plain plaster wall for the people inside the market
			part(
				k,
				"DindingDalam",
				Vector3.new(0.6, 21.4, 79.6),
				pf * CFrame.new(side * 47.6, 10.7, -0.5),
				M.Plaster,
				Color3.fromRGB(232, 222, 200)
			)
			part(k, "LisKayu", Vector3.new(0.9, 0.9, 79.6), pf * CFrame.new(side * 47.3, 11, -0.5), M.Wood, WOOD_DARK)
		end

		for _, d in hubModel("pasar"):GetDescendants() do
			if d.Name == "Env_Banyan" then
				d.Transparency, d.CanCollide, d.CanQuery, d.CastShadow = 1, false, false, false
			end
		end

		-- Bang Jago's den: he stands behind his counter, the deal is made in front of it
		local gf = hubFrame("gelap")
		local den = tpl("markas_jago"):Clone()
		anchorAll(den)
		den:PivotTo(gf)
		den.Parent = k
		signText(k, "BANG JAGO - TANPA NOTA", gf * CFrame.new(0, 12.45, 10.95), 13.2, 1.9)
		local L = map.LogicAnchors
		L.Prompt_gelap.CFrame = gf * CFrame.new(2, 3.5, 11)
		stand(L.NpcSpawn_tengkulak, gf * CFrame.new(6.5, 0.45, 4.6))
		stand(at("Village.LookDevModelsNpcsR8_npcs_r8.R8_tengkulak"), gf * CFrame.new(6.5, 0.45, 4.6))

		-- Balai desa and Pak RT stay in Hubs: the game hides its greybox hub for each MapHub model there
		local built = {}
		for _, key in { "balai", "pakrt" } do
			local old = hubModel(key)
			if old then
				if old.Name == "Hub_" .. key then
					old:Destroy()
				else
					old.Parent = parkFolder()
				end
			end
			built[key] = dressed(key, map.Hubs, key)
			built[key]:SetAttribute("MapHub", key)
		end
		local bal = built.balai
		words(bal, k, "BALAI DESA", "balai", "name")
		-- the ranking board: the client draws the leaderboard on the tagged part (8 x 5 fits its title)
		local ranking = part(
			k,
			"PapanPeringkat",
			Vector3.new(8, 5, 0.2),
			hubFrame("balai") * CFrame.new(bal:GetAttribute("Sign_ranking")) * CFrame.Angles(0, math.pi, 0),
			M.WoodPlanks,
			Color3.fromRGB(122, 79, 46)
		)
		CollectionService:AddTag(ranking, "LeaderboardBoard")

		-- Pos ronda: the watch post with the lock-up in it; a caught player lands inside the cell
		local ron, rf = plan.hubs.ronda, hubFrame("ronda")
		local watch = tpl("pos_ronda"):Clone()
		anchorAll(watch)
		watch:PivotTo(rf)
		watch.Parent = k
		signText(k, "POS RONDA", rf * CFrame.new(RONDA_SIGN), 14, 2.4)
		map.LogicAnchors.RondaAnchor.CFrame = rf * CFrame.new(RONDA_CELL)
		local cards = rf * Vector3.new(-13, 0, 17)
		place(tpl("meja_warung"), k, cards.X, cards.Z, ron.yaw + 25)

		local lf, wf, mf, pf2 = hubFrame("polisi"), hubFrame("warung"), hubFrame("musala"), hubFrame("pakrt")

		local pm = child(k, "Polsek", "Model")
		words(dressed("polsek", pm, "polisi"), pm, "POLSEK DESA", "polisi", "name")

		local wm = child(k, "Warung", "Model")
		words(dressed("warung", wm, "warung"), wm, "WARUNG BU TINI", "warung", "name")

		local mm = child(k, "Musala", "Model")
		words(dressed("musala", mm, "musala"), mm, "MUSALA AL-IKHLAS", "musala", "name")

		-- Prompts and NPCs, at the spots the models were made for: the desk, the warung table, the money table
		local L2 = map.LogicAnchors
		L2.Prompt_polisi.CFrame = lf * CFrame.new(-3, 4.5, 8)
		stand(L2.NpcSpawn_polisi, lf * CFrame.new(3, 1.2, 5.5))
		stand(at("Village.LookDevModelsNpcsR7_npcs_r7.R7_polisi"), lf * CFrame.new(3, 1.2, 5.5))
		L2.Prompt_warung.CFrame = wf * CFrame.new(8.4, 4.5, 7.2)
		stand(L2.NpcSpawn_pakrt, pf2 * CFrame.new(7, 1.2, 6))
		stand(at("Village.LookDevModelsNpcsR7_npcs_r7.R7_pak_rt"), pf2 * CFrame.new(7, 1.2, 6))
		L2.Prompt_pakrt.CFrame = pf2 * CFrame.new(11.8, 4.5, 8)
		return "hubs placed"
	end

	-- 4. Plots: anchors for the game, fence, gate torches, one working corner -------------------------

	local function fencePanel(parent, cf)
		local m = tpl("kit_fence_v2"):Clone()
		for _, d in m:GetDescendants() do
			if d:IsA("MeshPart") then
				d.Anchored = true
				d.Size = Vector3.new(d.Size.X, 3.1, 0.42)
				d.CFrame = cf * CFrame.new(0, 1.45, 0)
			end
		end
		m.Parent = parent
		return m
	end

	local function gateTorch(parent, q, yaw)
		local torch = place(tpl("obor"), parent, q.X, q.Z, yaw)
		local flame = part(
			torch,
			"Api",
			Vector3.one,
			CFrame.new(q.X, GROUND + 6.3, q.Z),
			M.SmoothPlastic,
			WOOD_DARK,
			{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
		)
		local fire = Instance.new("Fire")
		fire.Size, fire.Heat = 3, 5
		fire.Color, fire.SecondaryColor = Color3.fromRGB(255, 170, 60), Color3.fromRGB(230, 80, 30)
		fire.Parent = flame
	end

	-- A big plot: fence and gate, the garden with its channel (assets/kebun), a house, the kitchen, the barn, the pen, and
	-- two strips of land for sale behind the yard. Coordinates are in the plot's frame, gate at +Z.
	local function bigPlot(k, i, p)
		local gate, half = plan.plot.gate, 7
		local cf = yawFrame(p.x, p.z, p.yaw)
		local zones = plan.plot.zones
		local bed, sale = zones.kebun, zones.perluasan_1[4] + 2
		local mx, mz = (bed[1] + bed[3]) / 2, (bed[2] + bed[4]) / 2
		-- the game builds the beds round this anchor; it looks out to the path along -Z (PlotService)
		map.LogicAnchors["PlotAnchor_" .. i].CFrame = yawFrame(p.x, p.z, p.yaw, 0)
			* CFrame.new(mx, 0, mz)
			* CFrame.Angles(0, math.rad(-90), 0)
		local f = child(k, "Kebun_" .. i)
		local function put(name, lx, lz, yaw, h, y)
			local q = cf * Vector3.new(lx, 0, lz)
			return place(tpl(name), f, q.X, q.Z, p.yaw + (yaw or 0), h, y)
		end
		-- a run of fence from a to b; the panels stretch a little to end on the corner
		local function run(ax, az, bx, bz)
			local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
			local n = math.max(1, math.floor(len / 10.8 + 0.5))
			for q = 1, n do
				local t = (q - 0.5) / n
				local m = put(
					"pagar_lahan",
					ax + (bx - ax) * t,
					az + (bz - az) * t,
					math.deg(math.atan2(-(bz - az), bx - ax))
				)
				for _, d in m:GetChildren() do
					local off = (m:GetPivot():ToObjectSpace(d.CFrame)).X
					d.Size *= Vector3.new(len / n / 10.8, 1, 1)
					d.CFrame += m:GetPivot():VectorToWorldSpace(Vector3.new(off * (len / n / 10.8 - 1), 0, 0))
				end
			end
		end
		local W, D = YARD - 0.6, DEEP - 0.6
		run(-W, -D, W, -D)
		run(-W, -D, -W, D)
		run(W, D, W, -D)
		run(-W, D, gate - half, D)
		run(gate + half, D, W, D)
		-- the yard's back fence, open where the path ends
		run(-W, sale, gate - half, sale)
		run(gate + half, sale, W, sale)
		for side = -1, 1, 2 do
			put("pintu_lahan", gate + side * half, D, side < 0 and 75 or 105)
			gateTorch(f, cf * Vector3.new(gate + side * (half + 1.8), 0, D + 1.4), p.yaw)
		end
		for name, at in { utama = { mx, mz }, perluasan_1 = { mx, mz - 114 }, perluasan_2 = { mx + 65, mz - 114 } } do
			put("kebun_" .. name, at[1], at[2])
		end
		-- the drying floor; the game finds it by this name (JemuranService)
		local z = zones.jemuran
		part(
			f,
			"Zona_jemuran",
			Vector3.new(z[3] - z[1] - 1, 0.3, z[4] - z[2]),
			cf * CFrame.new((z[1] + z[3]) / 2, 0.02, (z[2] + z[4]) / 2),
			M.Concrete,
			Color3.fromRGB(196, 190, 172),
			{ CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
		)
		put("lantai_jemur", 40, 37)
		-- everything on the right looks to the path
		local home = ServerStorage:FindFirstChild("WargaModels")
		local look = home
			and home:FindFirstChild("RumahWarga_" .. string.sub("ABCDE", (i - 1) % 5 + 1, (i - 1) % 5 + 1))
		if look then
			local m = look:Clone()
			m:PivotTo(cf * CFrame.new(43, -0.05, -22) * CFrame.Angles(0, math.rad(90), 0))
			m.Name = "RumahPemain"
			m.Parent = f
		end
		put("dapur", 41, 15, -90)
		put("lumbung", 31, 57, -90)
		put("meja_kemas", 55, 57, -90)
		put("atap_parkir", 40, 79, -90)
		-- its nose to the path, with nothing between them: facing the fence it could not get out
		put("motor_bebek", 40, 79, -90, 5.7)
		put("prop_sumur_v2", 57, 38 - 11, 0, 7)
		put("kandang_besar", -44, -21)
		put("kambing", -38, -14, 60)
		put("kambing", -49, -9, -130)
		put("ayam_betina", -34, -6, 40)
		put("ayam_jago", -42, -4, -70)
		put("kompos", -10, -34)
		put("pisang2", 60, -40, i * 40, 11)
		put("pisang2", 20, -40, i * 70, 9)
		put("pisang2", -18, -14, i * 55, 10)
		put("semak_a", 60, -3, i * 30)
		put("semak_b", 18, -4, i * 90)
	end

	-- A backup of LogicAnchors in ServerStorage keeps its tags, and the game then builds plots and finds prompts at the
	-- old places. The tags move to the attribute `ParkedTags`; put them back when a backup is restored.
	local GAME_TAGS = {
		"VillageWorld",
		"PlayerSpawn",
		"PasarPrompt",
		"GelapPrompt",
		"PakRTPrompt",
		"PolisiPrompt",
		"WarungPrompt",
		"RondaAnchor",
		"PlotAnchor",
		"NpcSpawn",
		"LeaderboardBoard",
	}
	function steps.untag()
		local n = 0
		for _, tag in GAME_TAGS do
			for _, inst in CollectionService:GetTagged(tag) do
				if inst:IsDescendantOf(ServerStorage) then
					local old = inst:GetAttribute("ParkedTags")
					inst:SetAttribute("ParkedTags", old and old .. "," .. tag or tag)
					CollectionService:RemoveTag(inst, tag)
					n += 1
				end
			end
		end
		return "tags parked " .. n
	end

	function steps.plots()
		local k = desa("Kebun")
		if plan.plot then
			for i, p in plan.plots do
				bigPlot(k, i, p)
				task.wait()
			end
			return "plots with zones " .. #plan.plots
		end
		for i, p in plan.plots do
			local anchor = map.LogicAnchors["PlotAnchor_" .. i]
			-- the game's plot looks out along -Z
			anchor.CFrame = yawFrame(p.x, p.z, p.yaw + 180, 0)
			local f = child(k, "Kebun_" .. i)
			local cf = yawFrame(p.x, p.z, p.yaw)
			for side = 0, 3 do
				local edge = cf * CFrame.Angles(0, math.rad(90 * side), 0)
				for n = -2, 2 do
					if not (side == 0 and n == 0) then
						fencePanel(f, edge * CFrame.new(n * 10.8, 0, YARD))
					end
				end
			end
			for _, s in { -10.8 / 2 - 0.4, 10.8 / 2 + 0.4 } do
				local q = cf * Vector3.new(s, 0, YARD)
				gateTorch(f, q, p.yaw)
			end
			local function put(name, lx, lz, yaw, h, y)
				local q = cf * Vector3.new(lx, 0, lz)
				place(tpl(name), f, q.X, q.Z, p.yaw + yaw, h, y)
			end
			-- everything behind the bed, in the outer five studs, low at the front (D23)
			put("drum_biru", 19.5, -23.6, 0)
			put("prop_crate_v2", 23.6, -23.6, 6, 2.8)
			put("prop_crate_v2", 23.5, -23.6, -10, 2.3, GROUND + 2.8)
			put("tumpuk_karung", 23.4, -19, 90)
			put("pisang2", -22.8, -22.8, i * 40, 10)
		end
		return "plots " .. #plan.plots
	end

	-- 5. Houses with one yard kit each -----------------------------------------------------------------

	-- one thing per front yard, beside the path (the house models carry their own pots and benches)
	local KITS = {
		jemuran = { { "R5_jemuran", -13, 19, 0, 6.8 } },
		sumur = { { "prop_sumur_v2", 14, 19, 0, 8 } },
		kebun = { { "pisang2", -17.5, 19, 0, 11 }, { "pisang2", 17.5, 18, 130, 9 } },
		peti = { { "prop_crate_v2", -12, 19, 0, 2.8 }, { "tumpuk_karung", -15.5, 19.5, 90 } },
		gerobak = { { "prop_gerobak_v2", 13, 19.5, 90, 7 } },
	}

	function steps.houses()
		local k = desa("Rumah")
		-- the five warga templates, made by tools/studio/warga_install.luau; their front is -Z
		local warga = assert(ServerStorage:FindFirstChild("WargaModels"), "run warga_install first")
		for i, h in plan.houses do
			local g = child(k, "Rumah_" .. i, "Model")
			local m = warga["RumahWarga_" .. h.model]:Clone()
			m:PivotTo(yawFrame(h.x, h.z, h.yaw + 180, GROUND - 0.05))
			m.Parent = g
			local cf = yawFrame(h.x, h.z, h.yaw)
			for _, q in KITS[h.kit] or {} do
				local p = cf * Vector3.new(q[2], 0, q[3])
				place(tpl(q[1]), g, p.X, p.Z, h.yaw + q[4], q[5])
			end
			for _, s in { -13, 13 } do
				fencePanel(g, cf * CFrame.new(s, 0, 23.5))
			end
			local function put(name, x, z, yaw)
				local p = cf * Vector3.new(x, 0, z)
				return place(tpl(name), g, p.X, p.Z, h.yaw + (yaw or 0))
			end
			-- a pack of steps.halaman may take the shrub's corner
			local corner, taken = cf * Vector3.new(-18, 0, 22.5), false
			for _, y in plan.yards or {} do
				taken = taken or (y.x - corner.X) ^ 2 + (y.z - corner.Z) ^ 2 < 9 ^ 2
			end
			if i % 2 == 0 and not taken then
				put(i % 4 == 0 and "semak_a" or "semak_b", -18, 22.5, i * 70)
			end
			if i % 3 == 0 then
				put("ayam_betina", -6, 21, 60)
				put("anak_ayam", -8, 22, 30)
			elseif i % 3 == 1 then
				put("ayam_jago", 6, 21, -50)
			end
			if i % 5 == 0 then
				task.wait()
			end
		end
		return "houses " .. #plan.houses
	end

	-- 6. Asphalt: ribbon meshes made from the same plan (assets/village_roads), already in world studs -----

	function steps.roads()
		local k = desa("Aspal")
		local set = ServerStorage:FindFirstChild("VillageRoads")
		local n = 0
		for _, m in set and set:GetChildren() or {} do
			local c = m:Clone()
			c.Anchored = true
			c.CanCollide = false
			c.CastShadow = false
			c.Parent = k
			n += 1
		end
		return "road meshes " .. n
	end

	-- 7. Rice: 12 x 12 patches along each terrace ----------------------------------------------------------

	-- A model of assets/sawah, or `other` (which may be nil) while those are not installed yet.
	local function fieldModel(name, other)
		return ServerStorage.VillageSet:FindFirstChild(name) or (other and tpl(other))
	end

	function steps.sawah()
		local k = desa("Sawah")
		local count = {}
		for n, q in fields.patches() do
			local folder = child(k, q.field)
			local m = place(fieldModel(Sawah.MODELS[q.age], "padi_petak"), folder, q.x, q.z, q.yaw, nil, q.y)
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Size *= Vector3.new(q.sx, 1, q.sz)
				end
			end
			count[q.age] = (count[q.age] or 0) + 1
			if n % 60 == 0 then
				task.wait()
			end
		end
		return `rice patches: muda {count.muda}, hijau {count.hijau}, kuning {count.kuning}`
	end

	-- Water things: the waterfall at the head of the channels, sluice gates, river stones, and what stands in the rice.
	function steps.air()
		local k = desa("Air")
		local missing, n = {}, 0
		local function put(name, x, z, yaw, y)
			local src = fieldModel(name)
			if src then
				n += 1
				return place(src, k, x, z, yaw, nil, y)
			end
			missing[name] = true
			return nil
		end
		local w = plan.water.waterfall
		local fall = w and put("air_terjun", w.x, w.z, w.yaw, GROUND)
		if fall then
			local spray = part(
				k,
				"Percik",
				Vector3.new(8, 1, 3),
				yawFrame(w.x, w.z, w.yaw, GROUND - 1) * CFrame.new(0, 0, 3),
				M.SmoothPlastic,
				Color3.new(1, 1, 1),
				{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
			)
			local mist = Instance.new("ParticleEmitter")
			mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
			mist.Rate, mist.Lifetime = 4, NumberRange.new(1.5, 2.2)
			mist.Speed, mist.SpreadAngle = NumberRange.new(1.5, 2.5), Vector2.new(35, 35)
			mist.Size = NumberSequence.new(2, 5)
			mist.Transparency = NumberSequence.new(0.8, 1)
			mist.Parent = spray
		end
		for _, g in plan.water.gates or {} do
			put("pintu_air", g.x, g.z, g.yaw, GROUND)
		end
		for _, s in fields.stones() do
			put(s.big and "batu_besar" or "batu_kecil", s.x, s.z, s.yaw, RIVER_LEVEL - 0.6)
		end
		for _, p in plan.field_props or {} do
			local y = terraceAt(p.x, p.z) or GROUND
			if p.kind == "saung" then
				place(tpl("saung"), k, p.x, p.z, p.yaw, nil, y)
			else
				put(p.kind, p.x, p.z, p.yaw, y)
			end
		end
		local list = {}
		for name in missing do
			table.insert(list, name)
		end
		return "water things " .. n .. (#list > 0 and ", not installed: " .. table.concat(list, ", ") or "")
	end

	-- 8. Street furniture, water crossings and everything the plan lists by name ---------------------------

	-- plan prop kind -> template, height (nil = own size)
	-- Name and height of the model for a tree; the original while the other shapes are not installed yet.
	local function treeShape(kind, roll, distance)
		local name, h = Horizon.tree(kind, roll, distance)
		if name ~= kind and not ServerStorage.VillageSet:FindFirstChild(name) then
			return kind, Horizon.TREES[kind].shapes[1][2]
		end
		return name, h or 34
	end

	local PROPS = {
		barrel = { "drum_biru" },
		drum = { "drum_biru" },
		crate = { "prop_crate_v2", 2.8 },
		peti = { "prop_crate_v2", 2.8 },
		karung = { "tumpuk_karung" },
		gerobak = { "prop_gerobak_v2", 7 },
		sumur = { "prop_sumur_v2", 8 },
		jemuran = { "R5_jemuran", 6.8 },
		motor = { "motor_bebek", 5.7 },
		angkot = { "angkot", 9.2 },
		becak = { "becak" },
		drum_biru = { "drum_biru" },
		gentong = { "gentong" },
		tumpuk_karung = { "tumpuk_karung" },
		lapak_bunga = { "lapak_bunga" },
		rumpun_semak = { "rumpun_semak" },
		pagar_bambu = { "pagar_bambu" },
		kamboja = { "pohon_kamboja", 9 },
		bale = { "saung" },
		saung = { "saung" },
		ayam_jago = { "ayam_jago", 2.8 },
		ayam_betina = { "ayam_betina", 2.2 },
		anak_ayam = { "anak_ayam" },
		pot_bunga = { "pot_bunga" },
		pagar_hidup = { "pagar_hidup" },
		meja_warung = { "meja_warung" },
		kandang = { "kandang" },
		gerobak_bakso = { "gerobak_bakso" },
		bangku = { "bangku" },
		menara_air = { "menara_air" },
		kentongan = { "gardu_kentongan" },
		gardu_kentongan = { "gardu_kentongan" },
		halte = { "halte" },
		terminal = { "halte" },
		semak = { "semak_a" },
		semak_a = { "semak_a" },
		semak_b = { "semak_b" },
	}

	local function smallBridge(parent, b)
		local g = child(parent, "Titian", "Model")
		g.Name = "Titian_" .. math.floor(b.x) .. "_" .. math.floor(b.z)
		local cf = yawFrame(b.x, b.z, b.yaw)
		local len, w = b.length or 20, b.width or 9
		for i = 0, math.floor(len / 1.6) do
			part(
				g,
				"Papan",
				Vector3.new(w, 0.35, 1.45),
				cf * CFrame.new(0, 0.35, -len / 2 + 0.8 + i * 1.6),
				M.WoodPlanks,
				Color3.fromRGB(150, 108, 66)
			)
		end
		for _, side in { -1, 1 } do
			for _, e in { -len / 2 + 0.6, 0, len / 2 - 0.6 } do
				post(g, "Tiang", cf * CFrame.new(side * w / 2, -3, e), 6.6, 0.5, M.Wood, WOOD_DARK)
			end
			part(
				g,
				"Pegangan",
				Vector3.new(0.35, 0.35, len),
				cf * CFrame.new(side * w / 2, 3.4, 0),
				M.Wood,
				Color3.fromRGB(122, 84, 50)
			)
		end
	end

	-- A signpost with three big arrow boards: always the market, then the two nearest places you are not already at.
	local PLACES = {
		{ "PASAR", "pasar" },
		{ "BALAI DESA", "balai" },
		{ "WARUNG", "warung" },
		{ "POLSEK", "polisi" },
		{ "MUSALA", "musala" },
		{ "POS RONDA", "ronda" },
	}
	-- Where the blank face of a signpost board is: middle along the board, height; its width, height, thickness.
	local PAPAN = { X = 3.35, Y = 0, W = 6.2, H = 1.45, D = 1.5 }
	local function signpost(parent, x, z)
		local g = place(tpl("penunjuk"), parent, x, z, 0)
		g.Name = "Penunjuk"
		local targets = {}
		for i, t in PLACES do
			local h = plan.hubs[t[2]]
			local d = math.sqrt((h.x - x) ^ 2 + (h.z - z) ^ 2)
			if i == 1 or d > 60 then
				table.insert(targets, { t[1], h.x - x, h.z - z, i == 1 and 0 or d })
			end
		end
		table.sort(targets, function(a, b)
			return a[4] < b[4]
		end)
		for i, y in { 8.6, 6.2, 3.9 } do
			local t = targets[i]
			-- the board's own +X points at the place
			local cf = CFrame.new(x, GROUND + y, z) * CFrame.Angles(0, math.atan2(-t[3], t[2]), 0)
			local b = tpl("penunjuk_papan"):Clone()
			anchorAll(b)
			b:PivotTo(cf)
			b.Parent = g
			signText(g, t[1], cf * CFrame.new(PAPAN.X, PAPAN.Y, 0), PAPAN.W, PAPAN.H, PAPAN.D)
		end
	end

	-- Middle height and full thickness of the gate's big board, from boxes.json of village_set3.
	local GAPURA_Y, GAPURA_D = 17.65, 5.44
	local CHALK = Color3.fromRGB(206, 190, 158)
	local WHITE = Color3.fromRGB(240, 240, 236)

	-- Proyek mangkrak: a frame somebody stopped paying for. Columns with bare rebar, half a slab, a board.
	local function abandonedFrame(parent, cf)
		local g = child(parent, "ProyekMangkrak", "Model")
		local concrete, rust = Color3.fromRGB(168, 164, 154), Color3.fromRGB(128, 70, 44)
		for ix = -1, 1 do
			for iz = -1, 1, 2 do
				local h = (ix == 1 and iz == 1) and 7 or 13
				local c = cf * CFrame.new(ix * 14, 0, iz * 9)
				part(g, "Kolom", Vector3.new(2, h, 2), c * CFrame.new(0, h / 2, 0), M.Concrete, concrete)
				part(g, "Pondasi", Vector3.new(3.6, 0.8, 3.6), c * CFrame.new(0, 0.4, 0), M.Concrete, concrete)
				for _, q in { { -0.6, -0.6 }, { 0.6, -0.6 }, { -0.6, 0.6 }, { 0.6, 0.6 } } do
					post(g, "Besi", c * CFrame.new(q[1], h, q[2]), 2.6, 0.18, M.CorrodedMetal, rust)
				end
			end
		end
		for iz = -1, 1, 2 do
			part(g, "Balok", Vector3.new(16, 1.4, 1.6), cf * CFrame.new(-7, 12.3, iz * 9), M.Concrete, concrete)
		end
		part(g, "Plat", Vector3.new(16, 0.8, 20), cf * CFrame.new(-7, 13.4, 0), M.Concrete, concrete)
		for i = 0, 4 do
			part(
				g,
				"Bata",
				Vector3.new(11.6 - i * 1.6, 1.1, 1),
				cf * CFrame.new(-7 - i * 0.8, 0.55 + i * 1.1, -9),
				M.Brick,
				Color3.fromRGB(170, 84, 58)
			)
		end
		local b = cf * CFrame.new(0, 0, 19)
		board(
			g,
			"PROYEK DESA: SELESAI 2019",
			b * CFrame.new(0, 6.6, 0),
			17,
			3,
			Color3.fromRGB(226, 190, 84),
			Color3.fromRGB(52, 36, 24)
		)
		for _, x in { -6.4, 6.4 } do
			post(g, "Tiang", b * CFrame.new(x, 0, -0.5), 7.6, 0.5, M.Wood, WOOD_DARK)
		end
	end

	local function goal(parent, p)
		place(tpl("gawang_bambu"), parent, p.x, p.z, p.yaw)
	end

	-- Chalk lines just inside the football field's own area.
	local function fieldLines(parent, points)
		local r = rectOf(points, -2)
		local cx, cz, w, d = (r[1] + r[2]) / 2, (r[3] + r[4]) / 2, r[2] - r[1], r[4] - r[3]
		local function line(x, z, sx, sz)
			part(
				parent,
				"Garis",
				Vector3.new(sx, 0.12, sz),
				CFrame.new(cx + x, GROUND + 0.05, cz + z),
				M.Sand,
				CHALK,
				{ CanCollide = false }
			)
		end
		for _, q in { -d / 2, d / 2 } do
			line(0, q, w, 0.5)
		end
		for _, q in { -w / 2, 0, w / 2 } do
			line(q, 0, 0.5, d)
		end
		part(
			parent,
			"Bola",
			Vector3.one * 1.5,
			CFrame.new(cx + 6, GROUND + 0.8, cz - 3),
			M.Leather,
			Color3.fromRGB(235, 230, 220),
			{ Shape = Enum.PartType.Ball }
		)
	end

	-- Zebra crossings where a footpath crosses the asphalt.
	local function crossings(parent)
		local n = 0
		local made = {}
		for _, road in plan.roads do
			if road.kind ~= "aspal" then
				continue
			end
			for _, gang in plan.roads do
				if gang.kind ~= "gang" then
					continue
				end
				local a = gang.points
				for i = 1, #a - 1 do
					for j = 1, #road.points do
						local p, q = road.points[j], road.points[j + 1] or (road.closed and road.points[1])
						if q then
							local rx, rz = a[i + 1][1] - a[i][1], a[i + 1][2] - a[i][2]
							local sx, sz = q[1] - p[1], q[2] - p[2]
							local den = rx * sz - rz * sx
							local t = den ~= 0 and ((p[1] - a[i][1]) * sz - (p[2] - a[i][2]) * sx) / den or -1
							local u = den ~= 0 and ((p[1] - a[i][1]) * rz - (p[2] - a[i][2]) * rx) / den or -1
							local len = math.sqrt(sx * sx + sz * sz)
							if t >= 0 and t < 1 and u >= 0 and u < 1 and len > 0.1 then
								local x, z = a[i][1] + rx * t, a[i][2] + rz * t
								local along = math.deg(math.atan2(sx, sz))
								local taken = false
								for _, c in made do
									taken = taken or (c[1] - x) ^ 2 + (c[2] - z) ^ 2 < 34 ^ 2
								end
								if taken then
									continue
								end
								table.insert(made, { x, z })
								-- bars run along the road, side by side across it
								for b = -3, 3 do
									part(
										parent,
										"Zebra",
										Vector3.new(1.5, 0.1, 8),
										yawFrame(x, z, along, GROUND + 0.21) * CFrame.new(b * 2.5, 0, 0),
										M.Concrete,
										WHITE,
										{ CanCollide = false, CastShadow = false }
									)
								end
								n += 1
							end
						end
					end
				end
			end
		end
		return n
	end

	-- Umbul-umbul: a leaning bamboo pole with a long cloth in the colours of a village fair.
	local CLOTH = {
		{ Color3.fromRGB(232, 62, 52), Color3.fromRGB(255, 250, 238) },
		{ Color3.fromRGB(255, 200, 60), Color3.fromRGB(232, 62, 52) },
		{ Color3.fromRGB(70, 176, 104), Color3.fromRGB(255, 220, 100) },
		{ Color3.fromRGB(64, 140, 220), Color3.fromRGB(255, 250, 238) },
	}
	local function banner(parent, p, n)
		local g = child(parent, "Umbul", "Model")
		g.Name = "Umbul_" .. n
		local cf = yawFrame(p.x, p.z, p.yaw) * CFrame.Angles(math.rad(3), 0, 0)
		post(g, "Bambu", cf, 13, 0.32, M.Wood, Color3.fromRGB(176, 158, 84))
		local pair = CLOTH[(n - 1) % #CLOTH + 1]
		-- one narrow cloth down the pole, in seven short lengths that taper and drift outwards
		for i = 1, 7 do
			local w = 1.5 - i * 0.14
			local colour = pair[i <= 3 and 1 or i <= 6 and 2 or 1]
			local drift = CFrame.Angles(0, 0, math.rad(i * 1.6)) + Vector3.new(i * i * 0.022, 0, 0)
			local look = { CanCollide = false, CastShadow = false }
			local face = cf * CFrame.new(w / 2 + 0.16, 13.2 - i * 1.32, 0) * drift
			part(g, "Kain", Vector3.new(w, 1.36, 0.06), face, M.SmoothPlastic, colour, look)
		end
	end

	-- A volleyball net and its chalk court: what an alun-alun is for in the afternoon.
	local function volleyball(parent, p)
		local g = child(parent, "Voli", "Model")
		local cf = yawFrame(p.x, p.z, p.yaw)
		local W, D = 18, 32
		for _, side in { -1, 1 } do
			post(
				g,
				"TiangNet",
				cf * CFrame.new(side * (W / 2 + 0.8), 0, 0),
				8.4,
				0.45,
				M.Metal,
				Color3.fromRGB(196, 52, 44)
			)
			part(
				g,
				"Garis",
				Vector3.new(0.4, 0.12, D),
				cf * CFrame.new(side * W / 2, 0.05, 0),
				M.Sand,
				CHALK,
				{ CanCollide = false }
			)
			part(
				g,
				"Garis",
				Vector3.new(W, 0.12, 0.4),
				cf * CFrame.new(0, 0.05, side * D / 2),
				M.Sand,
				CHALK,
				{ CanCollide = false }
			)
		end
		local look = { CanCollide = false, CastShadow = false }
		for i, y in { 8, 7.2, 6.4, 5.6, 4.8 } do
			local thick = i == 1 and 0.45 or 0.14
			part(g, "Net", Vector3.new(W + 1.6, thick, thick), cf * CFrame.new(0, y, 0), M.Fabric, WHITE, look)
		end
		for i = 0, 18 do
			part(g, "Net", Vector3.new(0.14, 3.2, 0.14), cf * CFrame.new(-W / 2 + i, 6.4, 0), M.Fabric, WHITE, look)
		end
	end

	function steps.street()
		local k = desa("Jalan")
		local zebra = crossings(k)
		for _, a in plan.areas do
			if a.name == "lapangan_bola" then
				fieldLines(k, a.points)
			end
		end
		local unknown, umbul = {}, 0
		for _, l in plan.lamps do
			-- the lamp's arm reaches along its front
			place(tpl("lampu_jalan"), k, l[1], l[2], l[3])
		end
		for _, p in plan.props do
			local def = PROPS[p.kind]
			if p.kind == "tiang_bendera" then
				flagpole(k, yawFrame(p.x, p.z, p.yaw))
			elseif p.kind == "umbul" then
				umbul += 1
				banner(k, p, umbul)
			elseif p.kind == "voli" then
				volleyball(k, p)
			elseif p.kind == "gawang" then
				goal(k, p)
			elseif p.kind == "proyek_rangka" then
				abandonedFrame(k, yawFrame(p.x, p.z, p.yaw))
			elseif p.kind == "kamboja" and not p.h then
				local name, h = treeShape("pohon_kamboja", (p.x * 0.618) % 1, 0)
				place(tpl(name), k, p.x, p.z, p.yaw or 0, h)
			elseif def then
				place(tpl(def[1]), k, p.x, p.z, p.yaw or 0, p.h or def[2])
				if p.kind == "gerobak_bakso" then
					signText(k, "BAKSO", yawFrame(p.x, p.z, p.yaw) * CFrame.new(0, 2.55, 1.5), 3.4, 0.8)
				end
			else
				unknown[p.kind] = (unknown[p.kind] or 0) + 1
			end
		end
		for _, s in plan.signs do
			signpost(k, s.x, s.z)
		end
		local b = plan.bridge
		if b then
			place(tpl("jembatan"), k, b.x, b.z, b.yaw)
		end
		for _, s in plan.small_bridges or {} do
			smallBridge(k, s)
		end
		local g = plan.gapura
		if g then
			place(tpl("gapura"), k, g.x, g.z, g.yaw)
			signText(k, "SELAMAT DATANG", yawFrame(g.x, g.z, g.yaw) * CFrame.new(0, GAPURA_Y, 0), 19, 3.8, GAPURA_D)
		end
		local out = {}
		for kind, count in unknown do
			table.insert(out, kind .. " x" .. count)
		end
		return "zebra "
			.. zebra
			.. ", lamps "
			.. #plan.lamps
			.. ", props "
			.. #plan.props
			.. ", unknown: "
			.. table.concat(out, ", ")
	end

	-- 9. Trees: the composed ones, then groves outside the village ----------------------------------------

	-- Is there anything at this spot a wild tree must not stand on?
	local function blocked(x, z, r)
		if outsideDistance(x, z) == 0 then
			for _, f in plan.sawah do
				if inside(f.points, x, z) or edgeDistance(f.points, x, z) < r + 4 then
					return true
				end
			end
			for _, a in plan.areas do
				if inside(a.points, x, z) or edgeDistance(a.points, x, z) < r then
					return true
				end
			end
			for _, road in plan.roads do
				if lineDistance(x, z, road.points, road.closed) < road.width / 2 + 5 + r then
					return true
				end
			end
			for _, p in plan.plots do
				if inBox(x, z, p.x, p.z, p.yaw, YARD * 2, DEEP * 2, 4 + r) then
					return true
				end
			end
			for _, h in plan.houses do
				local ax, az = math.sin(math.rad(h.yaw)) * 5, math.cos(math.rad(h.yaw)) * 5
				if inBox(x, z, h.x + ax, h.z + az, h.yaw, 42, 40, r) then
					return true
				end
			end
			for _, list in { plan.rice or {}, plan.keep or {} } do
				for _, q in list do
					if inBox(x, z, q.x, q.z, q.yaw, q.w, q.d, 3 + r) then
						return true
					end
				end
			end
			for _, h in plan.hubs do
				if (x - h.x) ^ 2 + (z - h.z) ^ 2 < (62 * math.max(0.6, h.scale or 1) + r) ^ 2 then
					return true
				end
			end
			for _, p in plan.props do
				if (x - p.x) ^ 2 + (z - p.z) ^ 2 < (9 + r) ^ 2 then
					return true
				end
			end
			for _, t in plan.trees do
				if (x - t.x) ^ 2 + (z - t.z) ^ 2 < (12 + r) ^ 2 then
					return true
				end
			end
			if pond and (inside(pond.points, x, z) or edgeDistance(pond.points, x, z) < r + 3) then
				return true
			end
			for _, c in channels do
				if lineDistance(x, z, c.points) < c.width / 2 + 5 + r then
					return true
				end
			end
			for _, y in plan.yards or {} do
				if (x - y.x) ^ 2 + (z - y.z) ^ 2 < (6 + r) ^ 2 then
					return true
				end
			end
			-- the view of the waterfall from its footpath stays open
			local fall = plan.water.waterfall
			if fall and (x - fall.x) ^ 2 + (z - fall.z) ^ 2 < (36 + r) ^ 2 then
				return true
			end
		end
		for _, road in plan.roads do
			if lineDistance(x, z, road.points, road.closed) < road.width / 2 + 6 + r then
				return true
			end
		end
		return lineDistance(x, z, riverLine) < river.width / 2 + 10 + r
	end

	-- 8b. Yards and roadsides: the packs of the plan (tools/studio/village_halaman.py says what goes where and why).
	function steps.halaman()
		local k = desa("Halaman")
		local set, count, left = ServerStorage.VillageSet, {}, {}
		for i, y in plan.yards or {} do
			local cf = yawFrame(y.x, y.z, y.yaw)
			for _, q in plan.packs[y.pack] do
				local name, h = q.model, nil
				if not set:FindFirstChild(name) then
					name, h = q.fallback, q.h or (PROPS.jemuran[1] == q.fallback and PROPS.jemuran[2] or nil)
				end
				if name then
					local p = cf * Vector3.new(q.x, 0, q.z)
					place(tpl(name), k, p.X, p.Z, y.yaw + q.yaw, h)
				else
					left[q.model] = true
				end
			end
			count[y.pack] = (count[y.pack] or 0) + 1
			if i % 20 == 0 then
				task.wait()
			end
		end
		local out = {}
		for name, n in count do
			table.insert(out, name .. " " .. n)
		end
		for name in left do
			table.insert(out, "not installed: " .. name)
		end
		return "yard packs: " .. table.concat(out, ", ")
	end

	function steps.trees()
		local k = desa("Pohon")
		local rng = Random.new(20261224)
		for i, t in plan.trees do
			local y = surface(t.x, t.z) or GROUND
			local kind = t.kind == "pisang" and "pisang2" or t.kind
			if kind == "beringin" and (t.h or 34) < 26 then
				kind = "beringin_kecil"
			end
			-- a height in the plan is for the first shape; the others keep their own proportion to it
			local name, h = treeShape(kind, (i * 0.618) % 1, 0)
			local first = Horizon.TREES[kind]
			local grow = t.h and t.h * (kind == "pisang2" and 1.2 or 1) / (first and first.shapes[1][2] or h) or 1
			place(tpl(name), k, t.x, t.z, i * 47, h * grow, y - 0.25)
		end
		local cells, count = {}, {}
		local function near(x, z, r)
			for i = math.floor((x - r) / 20), math.floor((x + r) / 20) do
				for j = math.floor((z - r) / 20), math.floor((z + r) / 20) do
					for _, p in cells[i .. "," .. j] or {} do
						if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < r * r then
							return true
						end
					end
				end
			end
			return false
		end
		local total = 0
		local function add(kind, x, z)
			local y, ny = surface(x, z)
			if not y or ny < 0.72 or y < -1 then
				return false
			end
			local name, h = treeShape(kind, rng:NextNumber(), outsideDistance(x, z))
			place(tpl(name), k, x, z, rng:NextNumber(0, 360), h * rng:NextNumber(0.85, 1.2), y - 0.5)
			local key = math.floor(x / 20) .. "," .. math.floor(z / 20)
			cells[key] = cells[key] or {}
			table.insert(cells[key], { x, z })
			count[name] = (count[name] or 0) + 1
			total += 1
			if total % 25 == 0 then
				task.wait()
			end
			return true
		end
		-- the woods round the village: standing together on the near hills, with open grass between
		local tries = 0
		while total < Horizon.WOODS.trees and tries < 20000 do
			tries += 1
			local x, z = rng:NextNumber(E.x0 - 260, E.x1 + 260), rng:NextNumber(E.z0 - 300, E.z1 + 240)
			if
				outsideDistance(x, z) > 4
				and math.noise(x / 90, z / 90, 5.5) > 0.1
				and not near(x, z, Horizon.WOODS.spacing)
				and not blocked(x, z, 4)
			then
				local roll = rng:NextNumber()
				add(
					roll < 0.58 and "kelapa" or roll < 0.8 and "beringin_kecil" or roll < 0.93 and "mangga" or "bambu",
					x,
					z
				)
			end
		end
		-- leftover lawns inside: a coconut or mango with a banana or a bush at its foot
		tries = 0
		local clumps = 0
		while clumps < Horizon.WOODS.lawns and tries < 9000 do
			tries += 1
			local x, z = rng:NextNumber(E.x0, E.x1), rng:NextNumber(E.z0, E.z1)
			if not near(x, z, Horizon.WOODS.lawnSpacing) and not blocked(x, z, 6) then
				if add(rng:NextNumber() < 0.6 and "kelapa" or "mangga", x, z) then
					clumps += 1
					for _ = 1, rng:NextInteger(0, 2) do
						local a = rng:NextNumber(0, 2 * math.pi)
						local bx, bz = x + math.cos(a) * 10, z + math.sin(a) * 10
						if not blocked(bx, bz, 3) and not near(bx, bz, 7) then
							add("pisang2", bx, bz)
						end
					end
				end
			end
		end
		-- grass and wildflowers: in groups where the plan puts them, at walls, trunks and verges, the open lawn bare
		tries = 0
		local tufts = 0
		for _, q in plan.grass or {} do
			local y = surface(q.x, q.z)
			if y and y > 0 then
				place(tpl(q.model), k, q.x, q.z, q.yaw, nil, y - 0.1):ScaleTo(q.scale)
				tufts += 1
				if tufts % 40 == 0 then
					task.wait()
				end
			end
		end
		-- an older plan has none: loose patches all over
		local lawn = plan.plot and 600 or 310
		while not plan.grass and tufts < 640 * lawn / 310 and tries < 14000 do
			tries += 1
			local x, z = rng:NextNumber(-lawn, lawn), rng:NextNumber(-300, 310)
			if math.noise(x / 26, z / 26, 8.8) > 0.02 and not blocked(x, z, -2) then
				local y = surface(x, z)
				if y and y > 0 then
					local turn, name = rng:NextNumber(0, 360), rng:NextNumber() < 0.6 and "rumput_a" or "rumput_b"
					place(tpl(name), k, x, z, turn, nil, y - 0.1):ScaleTo(rng:NextNumber(0.8, 1.35))
					tufts += 1
					if tufts % 40 == 0 then
						task.wait()
					end
				end
			end
		end
		count.rumput = tufts
		local out = {}
		for kind, n in count do
			table.insert(out, kind .. " " .. n)
		end
		return "trees: planned " .. #plan.trees .. ", " .. table.concat(out, ", ")
	end

	-- 10. Life: the people who are not tied to a hub become templates for the client's VillageLife, which stands them
	-- at their spot or walks them along a footpath; an angkot drives the loop. Also sounds and the spawn.

	-- Height of whatever a person would stand on here (the market has a raised floor).
	local solid = RaycastParams.new()
	solid.FilterType = Enum.RaycastFilterType.Exclude
	local function floorAt(x, z)
		solid.FilterDescendantsInstances = { map.LogicAnchors, map.Village }
		local hit = workspace:Raycast(Vector3.new(x, 9, z), Vector3.new(0, -12, 0), solid)
		return hit and hit.Position.Y or GROUND
	end

	local function roadLine(name)
		for _, r in plan.roads do
			if r.name == name then
				return r
			end
		end
		error("no road called " .. name)
	end

	function steps.people()
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local HttpService = game:GetService("HttpService")
		local r7, r8 = map.Village.LookDevModelsNpcsR7_npcs_r7, map.Village.LookDevModelsNpcsR8_npcs_r8
		-- the rigs carry raw model names; only the working NPCs show one, on their own billboard
		for _, folder in { r7, r8 } do
			for _, h in folder:GetDescendants() do
				if h:IsA("Humanoid") then
					h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
					h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
				end
			end
		end
		local life = child(ReplicatedStorage, "VillageLife")
		local templates = child(life, "Templates")
		local old = life:FindFirstChild("Routes")
		if old then
			old:Destroy()
		end
		local routes = child(life, "Routes")
		local function template(name)
			local m = templates:FindFirstChild(name)
			if not m then
				m = r7:FindFirstChild(name) or r8:FindFirstChild(name) or tpl(name):Clone()
				m.Parent = templates
				for _, d in m:GetDescendants() do
					if d:IsA("LuaSourceContainer") then
						d:Destroy()
					elseif d:IsA("BasePart") then
						d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
					end
				end
			end
			return m
		end
		local n = 0
		local function route(props)
			n += 1
			template(props.Template)
			local c = Instance.new("Configuration")
			c.Name = props.Kind .. "_" .. n
			for k, v in props do
				c:SetAttribute(k, k == "Points" and HttpService:JSONEncode(v) or v)
			end
			c.Parent = routes
		end
		for _, p in plan.people or {} do
			route({
				Template = p.model,
				Kind = p.sit and "sit" or "idle",
				Points = { { p.x, p.z } },
				Yaw = p.yaw,
				Floor = p.floor or floorAt(p.x, p.z),
			})
		end
		for _, w in plan.walkers or {} do
			local points = w.points or roadLine(w.road).points
			route({
				Template = w.model,
				Kind = "walk",
				Points = points,
				Closed = w.closed == true,
				Speed = w.speed or 5,
				Lane = w.lane or 0,
				Start = w.start or 0,
				Floor = floorAt(points[1][1], points[1][2]),
			})
		end
		for _, d in plan.drivers or {} do
			local r = roadLine(d.road)
			-- the stop is the point of the line nearest to the place it serves
			local best, along, sum = math.huge, 0, 0
			for i, q in r.points do
				local prev = r.points[i - 1]
				if prev then
					sum += math.sqrt((q[1] - prev[1]) ^ 2 + (q[2] - prev[2]) ^ 2)
				end
				local away = (q[1] - d.stop[1]) ^ 2 + (q[2] - d.stop[2]) ^ 2
				if away < best then
					best, along = away, sum
				end
			end
			route({
				Template = d.model,
				Kind = "drive",
				Points = r.points,
				Closed = r.closed == true,
				Speed = d.speed,
				Lane = d.lane,
				StopAt = along,
				StopFor = d.wait,
				Floor = GROUND + 0.15,
			})
		end
		local spawn = map.LogicAnchors.Spawn
		local s = plan.spawn
		if s then
			spawn.CFrame = yawFrame(s.x, s.z, s.yaw + 180, GROUND)
		end
		local sounds = map.Village:FindFirstChild("LookDevSoundsR8_sounds_r8")
		local spot = {
			river = plan.bridge,
			kentongan = plan.hubs.ronda,
			ayam = plan.houses[1],
			birds = plan.hubs.musala,
			wind = plan.hubs.balai,
			jangkrik = plan.hubs.gelap,
		}
		for name, q in spot do
			local p = sounds and sounds:FindFirstChild("LookDevSoundsR8_" .. name)
			if p and q then
				p.Position = Vector3.new(q.x, 2, q.z)
			end
		end
		return "travellers " .. n
	end

	-- Checks ------------------------------------------------------------------------------------------------

	-- Models whose base hangs in the air or is buried, compared with the ground under their middle.
	function steps.check()
		local out = {}
		for _, folder in map.Desa:GetChildren() do
			for _, m in folder:GetDescendants() do
				if m:IsA("Model") and not m:FindFirstAncestorWhichIsA("Model") then
					local lo, hi = bounds(m)
					local y = surface((lo.X + hi.X) / 2, (lo.Z + hi.Z) / 2)
					if y and math.abs(lo.Y - y) > 1.6 and folder.Name ~= "Hub" then
						table.insert(out, string.format("%s %.0f,%.0f gap %.1f", m.Name, lo.X, lo.Z, lo.Y - y))
					end
				end
			end
		end
		local parts, loose = 0, 0
		for _, d in map:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				if not d.Anchored then
					loose += 1
				end
			end
		end
		for _, tag in { "PasarPrompt", "GelapPrompt", "PakRTPrompt", "PolisiPrompt", "WarungPrompt", "RondaAnchor" } do
			local i = CollectionService:GetTagged(tag)[1]
			local p = i and (i:IsA("BasePart") and i or i.Parent)
			table.insert(out, tag .. " " .. (p and tostring(p.Position) or "MISSING"))
		end
		local PathfindingService = game:GetService("PathfindingService")
		for _, tag in { "PasarPrompt", "WarungPrompt", "PolisiPrompt", "PakRTPrompt", "GelapPrompt" } do
			local i = CollectionService:GetTagged(tag)[1]
			local target = i and i.Parent.Position
			local low, high, failed = math.huge, 0, 0
			for _, p in plan.plots do
				local from = (yawFrame(p.x, p.z, p.yaw) * CFrame.new(plan.plot and plan.plot.gate or 0, 3, DEEP - 3)).Position
				local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
				-- a prompt sits on a counter: aim a little in front of it, towards the plot side
				local away = (Vector3.new(from.X, 0, from.Z) - Vector3.new(target.X, 0, target.Z)).Unit
				local spot = target + away * 5
				if tag == "PasarPrompt" then
					spot = Vector3.new(-3, 3, 6)
				elseif tag == "PolisiPrompt" or tag == "PakRTPrompt" then
					-- a desk on a porch: players arrive from the hub's front, whichever side their plot is on
					local hub = plan.hubs[tag == "PolisiPrompt" and "polisi" or "pakrt"]
					spot = target + yawFrame(hub.x, hub.z, hub.yaw).Rotation * Vector3.new(0, 0, 5)
				end
				path:ComputeAsync(from, spot)
				if path.Status == Enum.PathStatus.Success then
					local length, w = 0, path:GetWaypoints()
					for n = 2, #w do
						length += (w[n].Position - w[n - 1].Position).Magnitude
					end
					low, high = math.min(low, length / 16), math.max(high, length / 16)
				else
					failed += 1
				end
			end
			table.insert(out, string.format("walk to %s %.0f to %.0f s, no path %d", tag, low, high, failed))
		end
		return string.format("parts %d loose %d\n%s", parts, loose, table.concat(out, "\n"))
	end

	return steps
end

return Builder
