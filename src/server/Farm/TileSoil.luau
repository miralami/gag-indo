--!strict
-- What a garden bed is made of: tilled furrows once it is yours, weeds while it is not, a sheet of water while rice
-- grows in it, and a price stake on the one you can buy next. Every bed has its own shape: ServerStorage.CropModels
-- holds "petak_01", "liar_01" and "basah_01" up to 28 (assets/kebun, tools/studio/village_install.luau). Without them
-- the bed keeps its plain coloured slab, so a fresh place still plays.

local PetakLayout = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").PetakLayout)

local TileSoil = {}

TileSoil.FOLDER = "CropModels"
TileSoil.NAME = "Soil"
TileSoil.WATER = "Basah"
TileSoil.STAKE = "Patok"

-- Mesh for a tile state: "noowner" and "locked" and "buy" are wild ground, everything else is tilled.
function TileSoil.meshFor(state: any): string
	if state == "noowner" or state == "locked" or state == "buy" then
		return "liar"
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

-- The mesh of this very bed, and where its middle lies from the slab's middle.
local function bedMesh(tile: any, kind: string): (any?, CFrame?)
	local index = tile:GetAttribute("TileIndex")
	local bed: any = if type(index) == "number" then PetakLayout.beds[index] else nil
	local mesh = if bed then template(string.format("%s_%02d", kind, index)) else nil
	if not mesh then
		return nil, nil
	end
	local at = bed[kind]
	return mesh, CFrame.new(at[1], at[2] - bed.top + tile.Size.Y / 2, at[3]) * mesh.CFrame.Rotation
end

-- Dress the tile for its state. Returns true when a mesh covers the slab, so the caller can hide the slab.
function TileSoil.dress(tile: any, state: any): boolean
	local wanted = TileSoil.meshFor(state)
	local mesh, offset = bedMesh(tile, wanted)
	if not mesh or not offset then
		return false
	end
	local current = tile:FindFirstChild(TileSoil.NAME)
	if not current or current:GetAttribute("Mesh") ~= wanted then
		if current then
			current:Destroy()
		end
		put(tile, mesh, TileSoil.NAME, offset):SetAttribute("Mesh", wanted)
	end
	local stake = tile:FindFirstChild(TileSoil.STAKE)
	if state == "buy" and not stake then
		local stakeMesh = template("patok")
		if stakeMesh then
			local up = tile.Size.Y / 2 + stakeMesh.Size.Y / 2
			put(tile, stakeMesh, TileSoil.STAKE, CFrame.new(0, up, tile.Size.Z / 4))
		end
	elseif state ~= "buy" and stake then
		stake:Destroy()
	end
	return true
end

-- Water between the furrows, for growing rice.
function TileSoil.flood(tile: any, wet: boolean)
	local water = tile:FindFirstChild(TileSoil.WATER)
	if water and not wet then
		water:Destroy()
	elseif wet and not water then
		local mesh, offset = bedMesh(tile, "basah")
		if mesh and offset then
			put(tile, mesh, TileSoil.WATER, offset)
		end
	end
end

return TileSoil
