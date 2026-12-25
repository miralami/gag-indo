--!strict
-- What a garden bed is made of: four tilled ridges once a slot in it is yours, weeds before that; and a price stake on
-- the slot you can buy next. All beds are the same box (Ragun, 2026-12-25), each with its own clods: ServerStorage.CropModels holds "petak_01" and "liar_01" up to 28
-- (assets/kebun, tools/studio/village_install.luau). Water stands only in the stone channel, as Terrain of the map.
-- Without the meshes a bed keeps its plain coloured slab, so a fresh place still plays.

local PetakLayout = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").PetakLayout)

local TileSoil = {}

TileSoil.FOLDER = "CropModels"
TileSoil.NAME = "Soil"
TileSoil.STAKE = "Patok"

function TileSoil.meshFor(tilled: boolean): string
	return if tilled then "petak" else "liar"
end

local function template(name: string): any?
	local ok, found = pcall(function(): any
		local folder = game:GetService("ServerStorage"):FindFirstChild(TileSoil.FOLDER)
		return folder and folder:FindFirstChild(name)
	end)
	return if ok and found then found else nil
end

local function put(parent: any, mesh: any, name: string, offset: CFrame)
	local part = mesh:Clone()
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = parent.CFrame * offset
	-- the weeds are parts of their own under the mesh, and anchored: they do not follow it by themselves
	for _, child in part:GetChildren() do
		if child:IsA("BasePart") then
			child.CFrame = part.CFrame * mesh.CFrame:ToObjectSpace(child.CFrame)
			child.Anchored = true
			child.CanCollide, child.CanQuery, child.CanTouch = false, false, false
		end
	end
	part.Parent = parent
	return part
end

-- Dress the slab of bed `index`. Returns true when a mesh covers the slab, so the caller can hide it.
function TileSoil.dress(slab: any, index: number, tilled: boolean): boolean
	local wanted = TileSoil.meshFor(tilled)
	local bed: any = PetakLayout.beds[index]
	local mesh = if bed then template(string.format("%s_%02d", wanted, index)) else nil
	if not mesh then
		return false
	end
	local current = slab:FindFirstChild(TileSoil.NAME)
	if not current or current:GetAttribute("Mesh") ~= wanted then
		if current then
			current:Destroy()
		end
		local at = bed[wanted]
		local offset = CFrame.new(at[1], at[2] - bed.top + slab.Size.Y / 2, at[3]) * mesh.CFrame.Rotation
		put(slab, mesh, TileSoil.NAME, offset):SetAttribute("Mesh", wanted)
	end
	return true
end

-- The price stake on the slot that is for sale.
function TileSoil.stake(tile: any, shown: boolean)
	local stake = tile:FindFirstChild(TileSoil.STAKE)
	if stake and not shown then
		stake:Destroy()
	elseif shown and not stake then
		local mesh = template("patok")
		if mesh then
			put(tile, mesh, TileSoil.STAKE, CFrame.new(0, (tile.Size.Y + mesh.Size.Y) / 2 - 0.1, 0))
		end
	end
end

return TileSoil
