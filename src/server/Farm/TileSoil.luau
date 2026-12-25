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

-- How a slot's ground looks, in plain parts over the ridges of the mesh, so nothing has to be uploaded for it:
--   "keras"        wild or tired: a hard flat plate, cracked, with weeds, that hides the ridge until the hoe breaks it
--   "keras_basah"  the same after watering
--   "kering"       hoed, but thirsty: the mound itself, pale, with cracks
--   "basah"        the mound dark with water
TileSoil.LOOK = "Tanah"
TileSoil.colors = {
	keras = Color3.fromRGB(171, 146, 112),
	keras_basah = Color3.fromRGB(112, 86, 62),
	kering = Color3.fromRGB(201, 174, 132),
	basah = Color3.fromRGB(58, 37, 25),
	retak = Color3.fromRGB(88, 66, 48),
	gulma = Color3.fromRGB(124, 146, 62),
}
-- Studs above the top of a tile: the crest of a ridge is at 0.29 there (assets/kebun/build_kebun.py), its foot at -0.38.
local PLATE, FOOT = 0.38, -0.45

local function piece(name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Size, part.CFrame, part.Color, part.Material = size, at, color, material
	return part
end

-- `top`: the middle of the slot, on the top of its tile.
local function ground(top: CFrame, index: number, look: string): Part
	local turn = index * 37 % 17 - 8 -- every slot a little different, always the same
	local hard = look == "keras" or look == "keras_basah"
	local cover: Part
	if hard then
		-- the slot's whole share of the bed, up to the grass: neighbours close to one flat floor
		local bed, place = PetakLayout.bedOf(index)
		local box: any = PetakLayout.beds[bed]
		local at = box.slots[place]
		local x, z = at[1] - box.x, at[2] - box.z
		local left, right = math.max(-box.w / 2, x - 1.625), math.min(box.w / 2, x + 1.625)
		local back, front = math.max(-box.d / 2, z - 2.585), math.min(box.d / 2, z + 2.585)
		cover = piece(
			TileSoil.LOOK,
			Vector3.new(right - left, PLATE - FOOT, front - back),
			top * CFrame.new((left + right) / 2 - x, (PLATE + FOOT) / 2, (back + front) / 2 - z),
			TileSoil.colors[look],
			Enum.Material.Ground
		)
	else
		cover = piece(
			TileSoil.LOOK,
			Vector3.new(2.7, 1.4, 5.2),
			top * CFrame.new(0, -0.31, 0),
			TileSoil.colors[look],
			Enum.Material.Ground
		)
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = cover
	end
	cover:SetAttribute("Look", look)
	if look ~= "basah" then
		local spread = if hard then 1 else 0.5 -- on the round mound they stay near its top
		for number, crack in { { 0.3, 0.85, 38 }, { -0.3, -0.75, -31 }, { 0.1, 0, 80 } } do
			piece(
				"Retak",
				Vector3.new(0.09, 0.06, if hard then 1.6 else 0.9),
				top
					* CFrame.new(
						crack[1] * spread,
						PLATE - (if hard then 0.01 else 0.02) + 0.004 * number,
						crack[2] * spread
					)
					* CFrame.Angles(0, math.rad(crack[3] + turn), 0),
				TileSoil.colors.retak,
				Enum.Material.Ground
			).Parent =
				cover
		end
	end
	if hard then
		for number, blade in { { 0.9, -1.5, 14 }, { 1.05, -1.65, -16 }, { -0.9, 1.6, 10 } } do
			piece(
				"Gulma",
				Vector3.new(0.12, 0.8, 0.3),
				top * CFrame.new(blade[1], PLATE + 0.35, blade[2]) * CFrame.Angles(0, number * 1.1, math.rad(blade[3])),
				TileSoil.colors.gulma,
				Enum.Material.Grass
			).Parent =
				cover
		end
	end
	return cover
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
		ground(top, tile:GetAttribute("TileIndex") or 1, look).Parent = tile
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
			local cover = ground(top, (bed - 1) * PetakLayout.PER_BED + place, "keras")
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
