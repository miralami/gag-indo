--!strict
-- What a garden bed is made of. Not opened: the mesh "liar_01" to 28, a lawn with weeds. Opened (Ragun, 2026-12-25): a
-- dark floor with twelve patches of soil on it, one per slot, each with a look of its own (`TileSoil.look`), and a price
-- stake on the slot you can buy next. A patch is the bed's own mesh made small (ServerStorage.CropModels, assets/kebun).
-- Water stands only in the stone channel, as Terrain of the map. Without the meshes everything is plain blocks.

local PetakLayout = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").PetakLayout)

local TileSoil = {}

TileSoil.FOLDER = "CropModels"
TileSoil.NAME = "Soil"
TileSoil.STAKE = "Patok"

local function template(name: string): any?
	local ok, found = pcall(function(): any
		local folder = game:GetService("ServerStorage"):FindFirstChild(TileSoil.FOLDER)
		return folder and folder:FindFirstChild(name)
	end)
	return if ok and found then found else nil
end

TileSoil.LOOK = "Tanah"
TileSoil.colors = {
	lantai = Color3.fromRGB(74, 52, 38),
	keras = Color3.fromRGB(150, 126, 98),
	keras_basah = Color3.fromRGB(104, 82, 62),
	kering = Color3.fromRGB(198, 164, 118),
	gembur = Color3.fromRGB(84, 58, 44), -- only without the mesh and its picture
}
-- Slots are 3.25 and 5.17 studs apart. The meshes slope down at their rims, so patches reach over their neighbours until
-- the slopes meet: furrows run on from slot to slot without a gap.
local FURROWS = Vector3.new(3.3, 0.62, 6.2)
local FLAT = Vector3.new(3.9, 0.5, 6.2)
local FLOOR = -0.32 -- of a bed, from the top of a tile
local SKIRT = 1 -- the floor goes on under the grass around the bed

local function still(part: any)
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
end

local function piece(name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	still(part)
	part.Size, part.CFrame, part.Color, part.Material = size, at, color, material
	return part
end

-- How far a box of `size` reaches along each axis after a (square) turn: an imported mesh may lie on its side.
local function extent(turn: CFrame, size: Vector3): Vector3
	local x, y, z = turn.XVector * size.X, turn.YVector * size.Y, turn.ZVector * size.Z
	return Vector3.new(
		math.abs(x.X) + math.abs(y.X) + math.abs(z.X),
		math.abs(x.Y) + math.abs(y.Y) + math.abs(z.Y),
		math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z)
	)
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

-- Dress the slab of bed `index`. Returns true when something covers the slab, so the caller can hide it.
function TileSoil.dress(slab: any, index: number, opened: boolean): boolean
	local bed: any = PetakLayout.beds[index]
	local wanted = if opened then "lantai" else "liar"
	local mesh = if bed and not opened then template(string.format("liar_%02d", index)) else nil
	local current = slab:FindFirstChild(TileSoil.NAME)
	if current and current:GetAttribute("Mesh") == wanted then
		return true
	end
	if current then
		current:Destroy()
	end
	if opened and bed then
		local size = Vector3.new(bed.w + SKIRT, 0.4, bed.d + SKIRT)
		local at = slab.CFrame * CFrame.new(0, slab.Size.Y / 2 + 0.05 + FLOOR - size.Y / 2, 0)
		local floor = piece(TileSoil.NAME, size, at, TileSoil.colors.lantai, Enum.Material.SmoothPlastic)
		floor:SetAttribute("Mesh", wanted)
		floor.Parent = slab
		return true
	elseif mesh then
		local at = bed.liar
		local offset = CFrame.new(at[1], at[2] - bed.top + slab.Size.Y / 2, at[3]) * mesh.CFrame.Rotation
		put(slab, mesh, TileSoil.NAME, offset):SetAttribute("Mesh", wanted)
		return true
	end
	return false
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

-- A slot's patch: "keras" wild or tired, hard and flat with weeds ("keras_basah" watered); "kering" furrows, but pale:
-- hoed and thirsty; "gembur" dark furrows, ready for a seed.
local function patch(top: CFrame, index: number, look: string): any
	local hard = look == "keras" or look == "keras_basah"
	local bed = PetakLayout.bedOf(index)
	local size = if hard then FLAT else FURROWS
	-- every other one turned round, so they are not all the same
	local at = top
		* CFrame.new(0, FLOOR + size.Y / 2 - 0.02, 0)
		* CFrame.Angles(0, if index % 2 == 0 then math.pi else 0, 0)
	local mesh = template(string.format("%s_%02d", if hard then "liar" else "petak", bed))
	local out: any
	if mesh then
		local world = extent(mesh.CFrame.Rotation, mesh.Size)
		local scale = Vector3.new(size.X / world.X, size.Y / world.Y, size.Z / world.Z)
		out = mesh:Clone()
		out:ClearAllChildren()
		out.Size = extent(mesh.CFrame.Rotation:Inverse(), size)
		out.CFrame = at * mesh.CFrame.Rotation
		if look ~= "gembur" then
			out.TextureID = ""
			out.Color, out.Material = TileSoil.colors[look], Enum.Material.SmoothPlastic
		else
			for _, child in mesh:GetChildren() do
				if child:IsA("SurfaceAppearance") then
					child:Clone().Parent = out
				end
			end
		end
		for _, child in mesh:GetChildren() do
			if hard and child:IsA("BasePart") then -- the weeds
				local weeds = child:Clone()
				local from = child.Position - mesh.Position
				weeds.Size = extent(child.CFrame.Rotation:Inverse(), extent(child.CFrame.Rotation, child.Size) * scale)
				weeds.CFrame = at * CFrame.new(from * scale) * child.CFrame.Rotation
				still(weeds)
				weeds.Parent = out
			end
		end
		still(out)
	else
		out = piece(TileSoil.LOOK, size, at, TileSoil.colors[look], Enum.Material.SmoothPlastic)
	end
	out.Name = TileSoil.LOOK
	out:SetAttribute("Look", look)
	return out
end

function TileSoil.look(tile: any, look: string?)
	local current = tile:FindFirstChild(TileSoil.LOOK)
	if current and current:GetAttribute("Look") == look then
		return
	end
	if current then
		current:Destroy()
	end
	if look then
		local top = tile.CFrame * CFrame.new(0, tile.Size.Y / 2, 0)
		patch(top, tile:GetAttribute("TileIndex") or 1, look).Parent = tile
	end
end

-- The slots of an opened bed that are not bought yet have no tile of their own: the slab wears their hard ground.
-- `bought`: how many slots of this bed are the player's; the others are after them. nil: the bed is not open.
function TileSoil.fallow(slab: any, bed: number, bought: number?)
	local box: any = PetakLayout.beds[bed]
	for place, at in box.slots do
		local name = "Keras_" .. place
		local current = slab:FindFirstChild(name)
		local shown = bought ~= nil and place > bought
		if current and not shown then
			current:Destroy()
		elseif shown and not current then
			local top = slab.CFrame * CFrame.new(at[1] - box.x, slab.Size.Y / 2 + 0.05, at[2] - box.z)
			local cover = patch(top, (bed - 1) * PetakLayout.PER_BED + place, "keras")
			cover.Name = name
			cover.Parent = slab
		end
	end
end

-- A sprinkler on a pole between the two middle ridges: a few drops the whole year, a real spray in the dry (`busy`).
TileSoil.SPRINKLER = "Sprinkler"
TileSoil.spray = { calm = 4, busy = 22 } -- drops per second

function TileSoil.sprinkler(slab: any, shown: boolean, busy: boolean)
	local pole = slab:FindFirstChild(TileSoil.SPRINKLER)
	if not shown then
		if pole then
			pole:Destroy()
		end
		return
	end
	if not pole then
		local top = slab.CFrame * CFrame.new(0, slab.Size.Y / 2, 0)
		local blue, steel = Color3.fromRGB(47, 111, 159), Color3.fromRGB(169, 174, 174)
		pole = piece(
			TileSoil.SPRINKLER,
			Vector3.new(0.22, 2.6, 0.22),
			top * CFrame.new(0, 1.3, 0),
			steel,
			Enum.Material.Metal
		)
		piece("Kepala", Vector3.new(0.5, 0.35, 0.5), top * CFrame.new(0, 2.7, 0), blue, Enum.Material.SmoothPlastic).Parent =
			pole
		piece("Lengan", Vector3.new(1.5, 0.14, 0.14), top * CFrame.new(0, 2.85, 0), steel, Enum.Material.Metal).Parent =
			pole
		local mouth = Instance.new("Attachment")
		mouth.Position = Vector3.new(0, 1.6, 0)
		mouth.Parent = pole
		local drops = Instance.new("ParticleEmitter")
		drops.Name = "Air"
		drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		drops.Color = ColorSequence.new(Color3.fromRGB(190, 226, 246))
		drops.Size = NumberSequence.new(0.28, 0.12)
		drops.Transparency = NumberSequence.new(0.15, 0.7)
		drops.Lifetime = NumberRange.new(0.8, 1.1)
		drops.Speed = NumberRange.new(7, 10)
		drops.SpreadAngle = Vector2.new(62, 62)
		drops.Acceleration = Vector3.new(0, -22, 0)
		drops.Parent = mouth
		pole.Parent = slab
	end
	local drops = pole:FindFirstChild("Air", true)
	if drops then
		drops.Rate = if busy then TileSoil.spray.busy else TileSoil.spray.calm
	end
end

return TileSoil
