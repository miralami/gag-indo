--!nocheck
-- The swap of 2026-12-26 (D40): the lobby fills the upper loop of the ring road, the village's offices stand in the lower one and
-- UBENGKEL on the eastern garden lane. Run once in Edit, in this order; every step may be run again.
--   backup()    copies of all that moves, and the ground of both loops -> ServerStorage.Backup_Tukar_2026-12-26
--   offices()   balai desa, Pak RT and the polsek, with their signs, people and prompts, to where the plan has them
--   lobby()     the lobby's own tool (lobby_build): the old ground back, the new lobby built; then the race track and UBENGKEL
--   paths()     footpaths to the offices' doors
--   signs()     the five signposts, pointing at the new places
--   check()     what stands in something else
-- Then grass_paint: clear() before lobby(), paint(plan) at the end.
-- Loaded as ServerStorage.LobbyTool by tools/studio/lobby.project.json.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local S = {}

local NAME = "Backup_Tukar_2026-12-26"
local GROUND = 0.5
-- where each office stood: x, z, yaw (its front)
local OLD = { balai = { -48, -174, 6 }, pakrt = { 44, -176, -6 }, polisi = { 102, -60, -90 } }
-- the two loops, as voxel corners (4 studs)
local LOOPS = { Atas = { -36, -62, 38, -3 }, Bawah = { -32, 24, 45, 60 } }

local function map()
	return assert(workspace:FindFirstChild("JuraganMap"), "no JuraganMap in this place")
end

local function spare()
	local f = ServerStorage:FindFirstChild(NAME)
	if not f then
		f = Instance.new("Folder")
		f.Name = NAME
		f.Parent = ServerStorage
	end
	return f
end

local function frame(q)
	return CFrame.new(q[1], 0, q[2]) * CFrame.Angles(0, math.rad(q[3]), 0)
end

local function posOf(item)
	return if item:IsA("Model") then item:GetBoundingBox().Position else item.Position
end

function S.backup()
	assert(not ServerStorage:FindFirstChild(NAME), "there is a backup already")
	local home, root = spare(), map()
	for name, q in LOOPS do
		local region = workspace.Terrain:CopyRegion(
			Region3int16.new(Vector3int16.new(q[1], -6, q[2]), Vector3int16.new(q[3], 6, q[4]))
		)
		region.Name = "Tanah" .. name
		region:SetAttribute("Corner", Vector3.new(q[1], -6, q[2]))
		region.Parent = home
	end
	local n = 0
	for _, path in { "Lobby", "Hubs", "LogicAnchors", "Desa/Hub", "Desa/Jalan", "Desa/Halaman", "Desa/Pohon" } do
		local from = root
		for part in string.gmatch(path, "[^/]+") do
			from = from[part]
		end
		local copy = from:Clone()
		copy.Name = string.gsub(path, "/", "_")
		for _, d in copy:GetDescendants() do -- a copy must not answer for the original
			for _, tag in CollectionService:GetTags(d) do
				CollectionService:RemoveTag(d, tag)
				d:SetAttribute("Tag_" .. string.gsub(tag, "[^%w_]", "_"), true)
			end
		end
		copy.Parent = home
		n += #copy:GetChildren()
	end
	ReplicatedStorage.VillageLife.Routes:Clone().Parent = home
	return n
end

function S.offices(plan)
	local root, out = map(), {}
	for key, old in OLD do
		local new = plan.hubs[key]
		local from, to = frame(old), frame({ new.x, new.z, new.yaw })
		local list = {}
		local function add(item)
			if item then
				table.insert(list, item)
			end
		end
		if key ~= "polisi" then
			add(root.Hubs:FindFirstChild("Hub_" .. key))
		else
			add(root.Desa.Hub:FindFirstChild("Polsek"))
		end
		add(root.LogicAnchors:FindFirstChild("NpcSpawn_" .. key))
		add(root.LogicAnchors:FindFirstChild("Prompt_" .. key))
		if key == "balai" then
			add(root:FindFirstChild("LookDevSoundsR8_wind", true))
			for _, b in root.Desa.Hub:GetChildren() do
				if b:IsA("BasePart") and (b.Position - from.Position).Magnitude < 45 then
					add(b)
				end
			end
		else
			add(root.Village:FindFirstChild(key == "pakrt" and "R7_pak_rt" or "R7_polisi", true))
		end
		local first = list[1]
		assert(first, "nothing of " .. key)
		if (posOf(first) * Vector3.new(1, 0, 1) - from.Position).Magnitude > 25 then
			table.insert(out, key .. " has moved already")
			continue
		end
		for _, item in list do
			if item:IsA("Model") then
				item:PivotTo(to * from:ToObjectSpace(item:GetPivot()))
			else
				item.CFrame = to * from:ToObjectSpace(item.CFrame)
			end
		end
		table.insert(out, key .. " " .. #list)
	end
	-- villagers of the old square go home; the lobby brings its own
	local gone = 0
	for _, r in ReplicatedStorage.VillageLife.Routes:GetChildren() do
		if r:GetAttribute("Lobby") or r:GetAttribute("Kind") == "drive" then
			continue
		end
		for _, q in HttpService:JSONDecode(r:GetAttribute("Points") or "[]") do
			if q[1] > -108 and q[1] < 132 and q[2] > -215 and q[2] < -30 then
				r:Destroy()
				gone += 1
				break
			end
		end
	end
	table.insert(out, "villagers gone " .. gone)
	return table.concat(out, ", ")
end

function S.lobby(L, B)
	-- The palms that stood behind the market before the first lobby stay away: the offices are there now.
	local old = ServerStorage:FindFirstChild("Cadangan_Lobby")
	if old and not old:GetAttribute("Baru") then
		local away = Instance.new("Folder")
		away.Name = "PohonLama"
		away.Parent = spare()
		for _, item in old:GetChildren() do
			if not item:IsA("TerrainRegion") then
				item.Parent = away
			end
		end
	end
	local built = L.build()
	ServerStorage.Cadangan_Lobby:SetAttribute("Baru", true)
	return built .. " " .. B.field() .. " " .. B.build()
end

-- Footpaths of the plan that are not in the ground yet (roads named gang_kantor): earth, which grass_paint makes a path.
function S.paths(plan)
	local T, n = workspace.Terrain, 0
	for _, r in plan.roads do
		if string.find(r.name, "gang_kantor", 1, true) then
			for i = 1, #r.points - 1 do
				local a, b = r.points[i], r.points[i + 1]
				local dx, dz = b[1] - a[1], b[2] - a[2]
				local long = math.sqrt(dx * dx + dz * dz)
				local middle =
					CFrame.lookAt(Vector3.new((a[1] + b[1]) / 2, 0, (a[2] + b[2]) / 2), Vector3.new(b[1], 0, b[2]))
				local size = Vector3.new(r.width, 8, long + 2)
				local region = Region3.new(
					Vector3.new(math.min(a[1], b[1]) - 8, -4, math.min(a[2], b[2]) - 8),
					Vector3.new(math.max(a[1], b[1]) + 8, 8, math.max(a[2], b[2]) + 8)
				):ExpandToGrid(4)
				local mats, occ = T:ReadVoxels(region, 4)
				local corner = region.CFrame.Position - region.Size / 2
				for ix = 1, #mats do
					for iy = 1, #mats[1] do
						for iz = 1, #mats[1][1] do
							local at = middle:PointToObjectSpace(
								corner + Vector3.new(ix * 4 - 2, 0, iz * 4 - 2) * Vector3.new(1, 0, 1)
							)
							local m = mats[ix][iy][iz]
							if
								math.abs(at.X) < size.X / 2
								and math.abs(at.Z) < size.Z / 2
								and (m == Enum.Material.Grass or m == Enum.Material.LeafyGrass)
							then
								mats[ix][iy][iz] = Enum.Material.Ground
								n += 1
							end
						end
					end
				end
				T:WriteVoxels(region, 4, mats, occ)
			end
		end
	end
	return n
end

-- As in village_build (`signpost`): the market first, then the two nearest places one is not already at.
local PLACES = {
	{ "PASAR", "pasar" },
	{ "POJOK SANTAI" },
	{ "BALAI DESA", "balai" },
	{ "WARUNG", "warung" },
	{ "POLSEK", "polisi" },
	{ "MUSALA", "musala" },
	{ "POS RONDA", "ronda" },
}
function S.signs(plan)
	local home = map().Desa.Jalan
	local sample
	for _, m in home:GetChildren() do
		if m.Name == "Penunjuk" then
			sample = sample or m:Clone()
			m:Destroy()
		end
	end
	sample = sample or spare().Desa_Jalan.Penunjuk:Clone()
	local set = ServerStorage.VillageSet
	local face = sample:FindFirstChildWhichIsA("SurfaceGui", true).Parent
	for _, s in plan.signs do
		local g = set.penunjuk:Clone()
		g.Name = "Penunjuk"
		g:PivotTo(CFrame.new(s.x, GROUND, s.z))
		local targets = {}
		for i, t in PLACES do
			local h = if t[2] then plan.hubs[t[2]] else { x = 0, z = -60 }
			local d = math.sqrt((h.x - s.x) ^ 2 + (h.z - s.z) ^ 2)
			if i == 1 or d > 60 then
				table.insert(targets, { t[1], h.x - s.x, h.z - s.z, i == 1 and 0 or d })
			end
		end
		table.sort(targets, function(a, b)
			return a[4] < b[4]
		end)
		for i, y in { 8.6, 6.2, 3.9 } do
			local t = targets[i]
			local cf = CFrame.new(s.x, GROUND + y, s.z) * CFrame.Angles(0, math.atan2(-t[3], t[2]), 0)
			local arm = set.penunjuk_papan:Clone()
			arm:PivotTo(cf)
			arm.Parent = g
			local words = face:Clone()
			words.CFrame = cf * CFrame.new(3.35, 0, 0)
			for _, d in words:GetDescendants() do
				if d:IsA("TextLabel") then
					d.Text = t[1]
				end
			end
			words.Parent = g
		end
		for _, d in g:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		g.Parent = home
	end
	return #plan.signs
end

-- Buildings against everything else that is solid and near them.
function S.check(plan)
	local root, bad = map(), {}
	local names = {
		{ root.Hubs.Hub_balai, "balai" },
		{ root.Hubs.Hub_pakrt, "pakrt" },
		{ root.Desa.Hub.Polsek, "polsek" },
		{ root.Desa.Hub.Ubengkel, "ubengkel" },
	}
	for _, q in names do
		local cf, size = q[1]:GetBoundingBox()
		local p = OverlapParams.new()
		p.FilterType, p.FilterDescendantsInstances =
			Enum.RaycastFilterType.Exclude, { q[1], workspace.Terrain, root.LogicAnchors, root.Village }
		local seen = {}
		for _, hit in workspace:GetPartBoundsInBox(cf, size - Vector3.new(2, 0, 2), p) do
			local top = hit
			while top.Parent and top.Parent ~= root and not top.Parent:IsA("Folder") do
				top = top.Parent
			end
			seen[top.Name] = (seen[top.Name] or 0) + 1
		end
		local list = {}
		for name, n in seen do
			table.insert(list, name .. "x" .. n)
		end
		table.insert(bad, q[2] .. ": " .. (if #list == 0 then "clear" else table.concat(list, " ")))
	end
	return table.concat(bad, "\n")
end

return S
