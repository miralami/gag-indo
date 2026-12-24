--!nocheck
-- Puts the four model files of issue #30 on the map from Studio (Edit only). Packed with everything it needs into one
-- .rbxm by tools/studio/alam_desa_tool.py. In the Command Bar, one at a time:
--   require(game.ServerStorage.AlamDesaTool.VillageAlamTool).cek()      looks and reports, changes nothing
--   require(game.ServerStorage.AlamDesaTool.VillageAlamTool).rapikan()  piled imports -> templates in ServerStorage.VillageSet
--   require(game.ServerStorage.AlamDesaTool.VillageAlamTool).bangun()   rebuilds land, rice, water, yards and trees
--   require(game.ServerStorage.AlamDesaTool.VillageAlamTool).halaman()  the yard packs alone
--   require(game.ServerStorage.AlamDesaTool.VillageAlamTool).jalan()    roadsides, yards and wild trees after a new plan
--   require(game.ServerStorage.AlamDesaTool.VillageAlamTool).pasar()    the six shops on the sides of the market
--   require(game.ServerStorage.AlamDesaTool.VillageAlamTool).tanaman()  swaps every plant for its new model in place
-- One file changed: import that one again, then rapikan() and the step it belongs to; the others stay as installed.

local ServerStorage = game:GetService("ServerStorage")

local Alam = {}
Alam.STEPS = { "terrain", "houses", "sawah", "air", "street", "halaman", "trees" }
-- files the map can do without: the old look stays until they are imported
Alam.EXTRA = { ruko_samping = true, pasar_dalam = true, pasar_muka = true, halaman_pasar = true, pasar_jauh = true }
-- Studio sets an import down turned half a circle, so 180 comes first: it wins when the middles of a pile cannot tell
-- (one mesh alone, or all of them on one spot) and no other pile shows the way.
local QUARTERS = { 180, 0, 90, 270 }

-- Which mesh of the file a part is: by name, and between the halves of a two-material mesh by size. nil: not ours.
function Alam.keyOf(part, file)
	local best, off = nil, math.huge
	for key, size in file.sizes do
		local base = key:gsub("2$", "")
		local parent = part.Parent and part.Parent.Name
		if part.Name == key or part.Name:match("^" .. base .. "[_%.]?%d*$") or parent == base then
			-- proportions, so a file read in another unit is still recognised
			local want = Vector3.new(size[1], size[2], size[3])
			local d = (part.Size / part.Size.Magnitude - want / want.Magnitude).Magnitude
			if d < off then
				best, off = key, d
			end
		end
	end
	return off < 0.08 and best or nil
end

-- { file name -> { root, parts = { key -> part }, scale, turn, off } } of the piles found under `where`.
function Alam.find(where, data)
	local out, twice, near = {}, {}, {}
	for _, root in where:GetChildren() do
		if root.Name ~= "JuraganMap" and (root:IsA("Model") or root:IsA("Folder")) then
			for name, file in data do
				local parts, n, total = {}, 0, 0
				for _ in file.sizes do
					total += 1
				end
				for _, p in root:GetDescendants() do
					local key = p:IsA("MeshPart") and Alam.keyOf(p, file)
					if key and not parts[key] then
						parts[key] = p
						n += 1
					end
				end
				if n > 0 and n < total and n > (near[name] and near[name].n or 0) then
					local gone = {}
					for key in file.sizes do
						if not parts[key] then
							table.insert(gone, key)
						end
					end
					near[name] = { n = n, total = total, root = root, gone = gone }
				end
				if n == total then
					if out[name] then
						table.insert(twice, name)
					else
						out[name] = { root = root, parts = parts }
					end
				end
			end
		end
	end
	local shown -- the turn of a pile that does tell
	for name, pile in out do
		local file, scale, count = data[name], 0, 0
		for key, p in pile.parts do
			local s = file.sizes[key]
			scale += Vector3.new(s[1], s[2], s[3]).Magnitude / p.Size.Magnitude
			count += 1
		end
		pile.scale = scale / count
		-- the pile as a whole may stand turned: the way the middles lie from each other shows how far
		local first = next(pile.parts)
		local best, worst = math.huge, 0
		for _, deg in QUARTERS do
			local r, off = CFrame.Angles(0, math.rad(deg), 0), 0
			for key, p in pile.parts do
				local a, b = file.centres[key], file.centres[first]
				local want = r * Vector3.new(a[1] - b[1], a[2] - b[2], a[3] - b[3])
				off = math.max(
					off,
					((p.CFrame.Position - pile.parts[first].CFrame.Position) * pile.scale - want).Magnitude
				)
			end
			worst = math.max(worst, off)
			if off < best - 0.05 then
				best, pile.turn = off, deg
			end
		end
		pile.off, pile.unsure = best, worst - best < 0.5
		shown = not pile.unsure and pile.turn or shown
	end
	for _, pile in out do
		if pile.unsure and shown then
			pile.turn = shown
		end
	end
	return out, twice, near
end

local function others()
	local names = {}
	local me = game:GetService("StudioService"):GetUserId()
	for _, p in game:GetService("Players"):GetPlayers() do
		if p.UserId ~= me then
			table.insert(names, p.Name)
		end
	end
	return names
end

-- Are the templates of this file in VillageSet already, from an earlier rapikan()?
local function installed(file)
	local set = ServerStorage:FindFirstChild("VillageSet")
	for key in file.centres do
		local m = set and (set:FindFirstChild(key) or set:FindFirstChild((key:gsub("2$", ""))))
		if not (m and m:FindFirstChild(key)) then
			return false
		end
	end
	return true
end

local function report(piles, twice, data, near)
	local ok = true
	for name in data do
		local pile = piles[name]
		if pile then
			print(
				string.format(
					"  %s: ketemu, skala x%.3f, putaran %d, selisih %.2f",
					name,
					pile.scale,
					pile.turn,
					pile.off
				)
			)
			if pile.off > 0.5 then
				ok = false
				warn("  " .. name .. ": letak modelnya sudah bergeser. Hapus, lalu impor ulang tanpa memindahkannya.")
			end
		elseif installed(data[name]) and not near[name] then
			print(
				"  "
					.. name
					.. ": memakai cetakan yang sudah ada; file "
					.. name
					.. ".glb yang baru tidak ditemukan di Workspace"
			)
		elseif Alam.EXTRA[name] and not near[name] then
			print("  " .. name .. ": belum pernah diimpor; bagian ini dilewati, yang lain tetap jalan")
		else
			ok = false
			warn("  " .. name .. ": belum ketemu di Workspace")
			local close = near[name]
			if close then
				warn(
					string.format(
						"    paling mirip %s: %d dari %d, kurang %s",
						close.root:GetFullName(),
						close.n,
						close.total,
						table.concat(close.gone, ", ")
					)
				)
				local seen = {}
				for _, d in close.root:GetDescendants() do
					if d:IsA("MeshPart") and #seen < 40 then
						table.insert(seen, d.Name)
					end
				end
				warn("    isinya: " .. table.concat(seen, ", "))
			end
		end
	end
	for _, name in twice do
		warn("  " .. name .. ": terimpor dua kali, yang kedua dibiarkan")
	end
	return ok
end

local function tools()
	local home = script.Parent
	return require(home.VillageInstallTool),
		require(home.VillageBuildTool),
		require(home.VillagePlanTool),
		require(home.AlamData)
end

local function stopped()
	assert(not game:GetService("RunService"):IsRunning(), "Hentikan Play dulu")
end

function Alam.cek()
	local data = require(script.Parent.AlamData)
	print("[alam desa] place " .. game.PlaceId .. ": " .. game.Name)
	local piles, twice, near = Alam.find(workspace, data)
	local ok = report(piles, twice, data, near)
	for _, name in { "VillageSet", "WargaModels", "VillageRoads" } do
		if not ServerStorage:FindFirstChild(name) then
			ok = false
			warn("  ServerStorage." .. name .. " tidak ada: ini bukan place yang memuat peta desa")
		end
	end
	local map = workspace:FindFirstChild("JuraganMap")
	if not (map and map:FindFirstChild("Desa")) then
		ok = false
		warn("  Workspace.JuraganMap.Desa tidak ada")
	end
	local parts, instances = 0, 0
	for _, d in map and map:GetDescendants() or {} do
		instances += 1
		parts += d:IsA("BasePart") and 1 or 0
	end
	print("  peta sekarang: " .. instances .. " instance, " .. parts .. " part")
	local people = others()
	if #people > 0 then
		warn("  sedang ada orang lain di place ini: " .. table.concat(people, ", "))
	end
	if ok and not next(piles) then
		print("  tidak ada file .glb baru untuk dirapikan: impor dulu lewat File > Import 3D")
	else
		print(ok and "  siap: lanjut rapikan()" or "  belum siap, lihat peringatan di atas")
	end
	return ok
end

function Alam.rapikan()
	stopped()
	local Install, _, _, data = tools()
	local piles, twice, near = Alam.find(workspace, data)
	assert(report(piles, twice, data, near), "belum siap: tidak ada yang diubah")
	assert(
		next(piles),
		"tidak ada file .glb baru di Workspace: impor dulu lewat File > Import 3D. Tidak ada yang diubah."
	)
	local set = ServerStorage.VillageSet
	local spare = Instance.new("Folder")
	spare.Name = "CadanganAlam_" .. os.time()
	for name in piles do
		for key in data[name].centres do
			local old = set:FindFirstChild(key)
			if old then
				old:Clone().Parent = spare
			end
		end
	end
	spare.Parent = ServerStorage
	for name, pile in piles do
		local folder = Instance.new("Folder")
		folder.Name = data[name].import
		for key, p in pile.parts do
			-- how the mesh itself sits once the pile's own turn is taken off
			p:SetAttribute("Putar", CFrame.Angles(0, math.rad(-pile.turn), 0) * p.CFrame.Rotation)
			local s = data[name].sizes[key]
			p.Size = Vector3.new(s[1], s[2], s[3])
			p.Name = key
			p.Parent = folder
		end
		folder.Parent = ServerStorage
		if not pile.root:FindFirstChildWhichIsA("BasePart", true) then
			pile.root:Destroy()
		end
	end
	local how = {
		alam_desa = function(...)
			return Install.more("ImportAlam", ...)
		end,
		pohon_variasi = Install.trees,
		sawah = Install.sawah,
		halaman = Install.yards,
		ruko_samping = function(...)
			return Install.more("ImportRuko", ...)
		end,
		pasar_dalam = function(...)
			return Install.more("ImportPasarDalam", ...)
		end,
		pasar_muka = function(...)
			return Install.more("ImportPasarMuka", ...)
		end,
		halaman_pasar = function(...)
			return Install.more("ImportHalamanPasar", ...)
		end,
		pasar_jauh = function(...)
			return Install.more("ImportPasarJauh", ...)
		end,
	}
	local n = 0
	for name in piles do
		n += how[name](data[name].centres, data[name].boxes)
	end
	print("[alam desa] " .. n .. " cetakan siap di ServerStorage.VillageSet. Yang lama ada di " .. spare.Name)
end

-- `sure` = true builds although somebody else is in the place too. `only`: these steps instead of all.
function Alam.bangun(sure, only)
	stopped()
	local people = others()
	assert(
		#people == 0 or sure == true,
		"ada orang lain di place ini: " .. table.concat(people, ", ") .. ". Tidak ada yang diubah."
	)
	local _, Builder, plan, data = tools()
	for name, file in data do
		for key in Alam.EXTRA[name] and {} or file.centres do
			assert(
				ServerStorage.VillageSet:FindFirstChild(key)
					or ServerStorage.VillageSet:FindFirstChild((key:gsub("2$", ""))),
				"jalankan rapikan() dulu: " .. key .. " belum ada"
			)
		end
	end
	local steps = Builder.new(plan)
	for _, name in only or Alam.STEPS do
		local start = os.clock()
		print(string.format("[alam desa] %s: %s (%.0f detik)", name, tostring(steps[name]()), os.clock() - start))
		task.wait()
	end
	print("[alam desa] pemeriksaan:", steps.check())
end

-- After a new halaman.glb: only the yard packs are set down again.
function Alam.halaman(sure)
	Alam.bangun(sure, { "halaman" })
end

-- After a change of what stands along the roads and in the yards: roadside things, packs and wild trees anew.
function Alam.jalan(sure)
	Alam.bangun(sure, { "houses", "street", "halaman", "trees" })
end

-- The six shops on the sides of the market and one roof with lamps, a cement floor and the stalls under it.
function Alam.pasar(sure)
	stopped()
	for _, name in { "ruko_samping", "pasar_dalam", "pasar_muka" } do
		assert(
			installed(require(script.Parent.AlamData)[name]),
			"impor dulu assets/" .. name .. "/" .. name .. ".glb lewat File > Import 3D, lalu jalankan rapikan()"
		)
	end
	-- the footpath beside the market moved over for the verandas, and the yard behind it is paved: only that ground is
	-- drawn again
	local _, Builder, plan = tools()
	assert(#others() == 0 or sure == true, "ada orang lain di place ini: " .. table.concat(others(), ", "))
	print("[alam desa] tanah di samping pasar: " .. Builder.new(plan).terrain(-64, 128))
	Alam.bangun(sure, { "pasar", "street" })
end

-- After new trees or shrubs: every plant on the map is swapped for its new template where it stands, same turn and
-- same scale. Nothing else is touched.
function Alam.tanaman(sure)
	stopped()
	local people = others()
	assert(
		#people == 0 or sure == true,
		"ada orang lain di place ini: " .. table.concat(people, ", ") .. ". Tidak ada yang diubah."
	)
	local data, set, new = require(script.Parent.AlamData), ServerStorage.VillageSet, {}
	for _, name in { "pohon_variasi", "alam_desa", "halaman" } do
		assert(installed(data[name]), "jalankan rapikan() dulu: " .. name .. " belum terpasang")
		for key in data[name].centres do
			new[key] = set:FindFirstChild(key)
		end
	end
	local count, total = {}, 0
	for _, old in workspace.JuraganMap:GetDescendants() do
		local template = old:IsA("Model") and old:GetAttribute("SetModel") and new[old.Name]
		if template then
			local m = template:Clone()
			m:ScaleTo(old:GetScale())
			m:PivotTo(old:GetPivot())
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.Anchored = true
				end
			end
			for key, value in old:GetAttributes() do
				m:SetAttribute(key, value)
			end
			m.Parent = old.Parent
			old:Destroy()
			count[m.Name] = (count[m.Name] or 0) + 1
			total += 1
			if total % 50 == 0 then
				task.wait()
			end
		end
	end
	local out = {}
	for name, n in count do
		table.insert(out, name .. " " .. n)
	end
	table.sort(out)
	print("[alam desa] " .. total .. " tanaman ditukar di tempatnya: " .. table.concat(out, ", "))
end

return Alam
