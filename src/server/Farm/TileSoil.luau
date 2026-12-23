--!strict
-- What a garden tile is made of: tilled furrows once it is yours, weeds while it is not, and a price stake on the
-- one you can buy next. The meshes come from ServerStorage.CropModels (assets/village_set2); without them the
-- tile keeps its plain coloured slab, so a fresh place still plays.

local TileSoil = {}

TileSoil.FOLDER = "CropModels"
TileSoil.NAME = "Soil"
TileSoil.STAKE = "Patok"

-- Mesh for a tile state: "noowner" and "locked" and "buy" are wild ground, everything else is tilled.
function TileSoil.meshFor(state: any): string
	if state == "noowner" or state == "locked" or state == "buy" then
		return "petak_liar"
	end
	return "petak"
end

local function template(name: string): any?
	local ok, found = pcall(function(): any
		local folder = game:GetService("ServerStorage"):FindFirstChild(TileSoil.FOLDER)
		return folder and folder:FindFirstChild(name)
	end)
	return if ok and found then found else nil
end

local function put(tile: any, mesh: any, name: string, offset: CFrame)
	local part = mesh:Clone()
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = tile.CFrame * offset
	part.Parent = tile
	return part
end

-- Dress the tile for its state. Returns true when a mesh covers the slab, so the caller can hide the slab.
function TileSoil.dress(tile: any, state: any): boolean
	local wanted = TileSoil.meshFor(state)
	local mesh = template(wanted)
	if not mesh then
		return false
	end
	local top = tile.Size.Y / 2
	local current = tile:FindFirstChild(TileSoil.NAME)
	if not current or current:GetAttribute("Mesh") ~= wanted then
		if current then
			current:Destroy()
		end
		local turn = ((tile:GetAttribute("TileIndex") or 0) % 2) * math.pi
		-- the mesh sits a little into the slab, so no gap shows at its edge
		local soil =
			put(tile, mesh, TileSoil.NAME, CFrame.new(0, top + mesh.Size.Y / 2 - 0.12, 0) * CFrame.Angles(0, turn, 0))
		soil:SetAttribute("Mesh", wanted)
	end
	local stake = tile:FindFirstChild(TileSoil.STAKE)
	if state == "buy" and not stake then
		local stakeMesh = template("patok")
		if stakeMesh then
			put(
				tile,
				stakeMesh,
				TileSoil.STAKE,
				CFrame.new(0, top + stakeMesh.Size.Y / 2 - 0.1, -1.6) * CFrame.Angles(0, math.pi, 0)
			)
		end
	elseif state ~= "buy" and stake then
		stake:Destroy()
	end
	return true
end

return TileSoil
