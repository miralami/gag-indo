--!nocheck
-- Swaps the beds and channels of every garden on the map for the ones in assets/kebun/kebun.glb and dries the ground
-- outside the channels (Edit only). Nothing else on the map is touched. Packed by tools/studio/petak_tool.py.
-- Import kebun.glb with File > Import 3D and leave it where it lands, then in the Command Bar, one at a time:
--   require(game.ServerStorage.PetakTool.VillagePetakTool).cek()      looks and reports, changes nothing
--   require(game.ServerStorage.PetakTool.VillagePetakTool).pasang()   swaps; one Ctrl+Z takes it all back

local ServerStorage = game:GetService("ServerStorage")

local Petak = {}
local SOAK = 3.2 -- as in village_build: a cell is 4 studs, so the water reaches this far under the walls

local function placed()
	local out = {}
	local map = workspace:FindFirstChild("JuraganMap")
	for _, m in map and map:GetDescendants() or {} do
		if m:IsA("Model") and string.find(m.Name, "^kebun_") and require(script.Parent.PetakData).water[m.Name] then
			table.insert(out, m)
		end
	end
	return out
end

local function look()
	local data = require(script.Parent.PetakData)
	local piles, _, near = require(script.Parent.VillageAlamTool).find(workspace, { kebun = data })
	local pile, gardens, ok = piles.kebun, placed(), true
	print("[petak] place " .. game.PlaceId .. ": " .. game.Name)
	if not pile then
		ok = false
		local close = near.kebun
		warn("  kebun.glb belum ketemu di Workspace" .. (close and `: baru {close.n} dari {close.total}` or ""))
	elseif pile.off > 0.5 then
		ok = false
		warn("  model impornya sudah bergeser. Hapus, lalu impor ulang tanpa memindahkannya.")
	else
		print(string.format("  kebun.glb ketemu, skala x%.3f, putaran %d", pile.scale, pile.turn))
	end
	for _, name in { "VillageSet", "CropModels" } do
		if not ServerStorage:FindFirstChild(name) then
			ok = false
			warn("  ServerStorage." .. name .. " tidak ada: ini bukan place yang memuat peta desa")
		end
	end
	if #gardens == 0 then
		ok = false
		warn("  tidak ada kebun di Workspace.JuraganMap")
	else
		print("  bagian kebun di peta: " .. #gardens)
	end
	return ok, pile, gardens, data
end

function Petak.cek()
	local ok = look()
	print(ok and "  siap: lanjut pasang()" or "  belum siap, lihat peringatan di atas")
	return ok
end

-- Is this point of a garden (its own frame) in the channel, where water may stand?
function Petak.wet(areas, x, z)
	for _, b in areas do
		if x > b[1] - SOAK and x < b[3] + SOAK and z > b[2] - SOAK and z < b[4] + SOAK then
			return true
		end
	end
	return false
end

-- Takes the water out of the ground under one garden, all but the channel. The mud below it stays.
local function dry(frame, size, areas)
	local T = workspace.Terrain
	local reach = Vector3.new(
		math.abs(frame.RightVector.X) * size[1] + math.abs(frame.LookVector.X) * size[2],
		0,
		math.abs(frame.RightVector.Z) * size[1] + math.abs(frame.LookVector.Z) * size[2]
	) / 2
	local lo, hi = frame.Position - reach - Vector3.yAxis * 6, frame.Position + reach + Vector3.yAxis * 6
	local region = Region3.new(lo, hi):ExpandToGrid(4)
	local corner = region.CFrame.Position - region.Size / 2
	local voxels = T:ReadVoxelChannels(region, 4, { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" })
	local liquid, n = voxels.LiquidOccupancy, 0
	for i, plane in liquid do
		for j, line in plane do
			for k, amount in line do
				local q = frame:PointToObjectSpace(corner + Vector3.new(i * 4 - 2, j * 4 - 2, k * 4 - 2))
				local inside = math.abs(q.X) < size[1] / 2 and math.abs(q.Z) < size[2] / 2
				if amount > 0 and inside and not Petak.wet(areas, q.X, q.Z) then
					line[k] = 0
					n += 1
				end
			end
		end
	end
	if n > 0 then
		T:WriteVoxelChannels(region, 4, {
			SolidMaterialIndex = voxels.SolidMaterialIndex,
			SolidOccupancy = voxels.SolidOccupancy,
			LiquidOccupancy = liquid,
		})
	end
	return n
end

local function swap(pile, gardens, data)
	local set, crops = ServerStorage.VillageSet, ServerStorage.CropModels
	local spare = Instance.new("Folder")
	spare.Name = "CadanganPetak_" .. os.time()
	for _, home in { set, crops } do
		for _, old in home:GetChildren() do
			if data.water[old.Name] or string.find(old.Name, "^petak_%d") or string.find(old.Name, "^liar_%d") then
				old:Clone().Parent = spare
			end
		end
	end
	spare.Parent = ServerStorage

	local folder = Instance.new("Folder")
	folder.Name = "ImportKebun"
	for key, p in pile.parts do
		-- how the mesh itself sits once the pile's own turn is taken off
		p:SetAttribute("Putar", CFrame.Angles(0, math.rad(-pile.turn), 0) * p.CFrame.Rotation)
		local s = data.sizes[key]
		p.Size = Vector3.new(s[1], s[2], s[3])
		p.Name = key
		p.Parent = folder
	end
	folder.Parent = ServerStorage
	pile.root:Destroy() -- the yard buildings of the same file: the map has them already
	print("[petak] cetakan:", require(script.Parent.VillageInstallTool).kebun(data))

	local cells = 0
	for _, old in gardens do
		local m = set:FindFirstChild(old.Name):Clone()
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
			end
		end
		m:PivotTo(old:GetPivot())
		m.Parent = old.Parent
		cells += dry(old:GetPivot(), data.areas[old.Name], data.water[old.Name])
		old:Destroy()
		task.wait()
	end
	print(string.format("[petak] %d bagian kebun ditukar, %d sel air di petak dikeringkan", #gardens, cells))
	print("[petak] yang lama disimpan di ServerStorage." .. spare.Name)
end

function Petak.pasang()
	assert(not game:GetService("RunService"):IsRunning(), "Hentikan Play dulu")
	local ok, pile, gardens, data = look()
	assert(ok, "belum siap: tidak ada yang diubah")
	local History = game:GetService("ChangeHistoryService")
	local record = History:TryBeginRecording("Petak kotak")
	local fine, message = pcall(swap, pile, gardens, data)
	if record then
		History:FinishRecording(record, Enum.FinishRecordingOperation.Commit)
	end
	if not fine then
		error("[petak] berhenti di tengah jalan, tekan Ctrl+Z sekali: " .. tostring(message), 0)
	end
end

return Petak
