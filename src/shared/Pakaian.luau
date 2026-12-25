--!strict
-- Pakaian: puts clothes on a body (Config/Cosmetics). Hats, glasses and the moustache are small parts welded to the head; shirts
-- and trousers are pictures on the body itself, so they move with it. The server dresses players and Hansip Bejo; everybody sees it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cosmetics = require(script.Parent.Config.Cosmetics)

local Pakaian = {}

Pakaian.FOLDER = "Pakaian"
local DRAWER = "LaciPakaian"
local HIDDEN = "SembunyiPakaian" -- on an accessory that waits under what is worn

-- Accessories in the way of a slot, by the name of their AccessoryType.
local COVERS: { [string]: { [string]: boolean } } = {
	kepala = { Hat = true, Hair = true },
	muka = {},
	badan = { Shirt = true, TShirt = true, Jacket = true, Sweater = true, Front = true, Shoulder = true, Neck = true },
	pinggang = { Pants = true, Shorts = true, DressSkirt = true, Waist = true },
}

type Piece = {
	shape: string, -- "block" | "ball" | "disc" (a disc lies flat)
	size: Vector3, -- in heads
	at: CFrame, -- from the middle of the head, in heads; ahead is -z
	color: Color3,
	material: Enum.Material?,
}

local rgb = Color3.fromRGB

local function piece(shape: string, x: number, y: number, z: number, at: CFrame, color: Color3, material: any?): Piece
	return { shape = shape, size = Vector3.new(x, y, z), at = at, color = color, material = material }
end
local function disc(width: number, height: number, y: number, color: Color3, material: any?, z: number?): Piece
	return piece("disc", width, height, width, CFrame.new(0, y, z or 0), color, material)
end

local LOOKS: { [string]: () -> { Piece } } = {
	caping = function()
		local list = {}
		local rings = 9
		for i = 0, rings - 1 do -- woven rings, narrower towards the tip
			local straw = if i % 2 == 0 then rgb(222, 190, 116) else rgb(204, 168, 94)
			table.insert(list, disc(2.3 * (1 - i / rings) + 0.06, 0.1, 0.3 + i * 0.085, straw, Enum.Material.Fabric))
		end
		return list
	end,
	peci = function()
		return {
			disc(1.12, 0.46, 0.47, rgb(24, 24, 30), Enum.Material.Fabric),
			disc(1.02, 0.03, 0.71, rgb(46, 46, 56), Enum.Material.Fabric),
			disc(1.14, 0.05, 0.27, rgb(44, 44, 54), Enum.Material.Fabric),
		}
	end,
	blangkon = function()
		return {
			piece("ball", 1.18, 0.92, 1.24, CFrame.new(0, 0.34, 0.02), rgb(96, 56, 30), Enum.Material.Fabric),
			disc(1.2, 0.2, 0.3, rgb(62, 32, 18), Enum.Material.Fabric, 0.02),
			disc(1.215, 0.035, 0.42, rgb(226, 180, 60), Enum.Material.Fabric, 0.02),
			disc(1.06, 0.035, 0.58, rgb(226, 180, 60), Enum.Material.Fabric, 0.02),
			piece("ball", 0.34, 0.34, 0.3, CFrame.new(0, 0.22, 0.66), rgb(62, 32, 18), Enum.Material.Fabric),
		}
	end,
	proyek = function()
		local yellow, deep = rgb(248, 196, 40), rgb(226, 160, 24)
		return {
			piece("ball", 1.24, 1.08, 1.3, CFrame.new(0, 0.32, 0), yellow, Enum.Material.SmoothPlastic),
			piece("ball", 0.22, 1.16, 1.36, CFrame.new(0, 0.32, 0), deep, Enum.Material.SmoothPlastic),
			disc(1.42, 0.07, 0.27, yellow, Enum.Material.SmoothPlastic),
			piece("block", 0.8, 0.07, 0.3, CFrame.new(0, 0.26, -0.72), yellow, Enum.Material.SmoothPlastic),
		}
	end,
	mahkota = function()
		local gold = rgb(255, 200, 48)
		local list = { disc(1.1, 0.24, 0.5, gold, Enum.Material.Metal), disc(1.16, 0.07, 0.4, rgb(214, 150, 24)) }
		for i = 0, 7 do
			local turn = CFrame.Angles(0, math.rad(i * 45), 0)
			local gem = if i % 2 == 0 then rgb(222, 58, 48) else rgb(62, 134, 214)
			table.insert(
				list,
				piece(
					"block",
					0.27,
					0.27,
					0.06,
					turn * CFrame.new(0, 0.64, -0.5) * CFrame.Angles(0, 0, math.rad(45)),
					gold,
					Enum.Material.Metal
				)
			)
			table.insert(list, piece("ball", 0.13, 0.13, 0.13, turn * CFrame.new(0, 0.86, -0.5), gem))
		end
		return list
	end,
	kacamata = function()
		local black = rgb(22, 22, 28)
		local list = { piece("block", 0.94, 0.07, 0.05, CFrame.new(0, 0.17, -0.55), black) }
		for _, side in { -1, 1 } do
			table.insert(list, piece("block", 0.38, 0.23, 0.05, CFrame.new(side * 0.23, 0.07, -0.55), black))
			table.insert(
				list,
				piece("block", 0.12, 0.03, 0.02, CFrame.new(side * 0.23 - 0.07, 0.12, -0.58), rgb(150, 190, 220))
			)
			table.insert(list, piece("block", 0.05, 0.07, 0.62, CFrame.new(side * 0.52, 0.15, -0.26), black))
		end
		return list
	end,
	-- Hansip Bejo's own
	topi_hansip = function()
		local green, dark = rgb(84, 98, 52), rgb(58, 68, 36)
		local cloth = Enum.Material.SmoothPlastic
		return {
			disc(1.12, 0.22, 0.5, dark, cloth),
			disc(1.34, 0.14, 0.67, green, cloth, -0.03),
			piece("ball", 1.3, 0.22, 1.3, CFrame.new(0, 0.73, -0.03), green, cloth),
			piece(
				"ball",
				0.94,
				0.07,
				0.5,
				CFrame.new(0, 0.42, -0.56) * CFrame.Angles(math.rad(10), 0, 0),
				rgb(26, 24, 22)
			),
			piece("ball", 0.24, 0.24, 0.08, CFrame.new(0, 0.58, -0.58), rgb(240, 190, 50), Enum.Material.Metal),
		}
	end,
	kumis = function()
		local hair = rgb(34, 26, 20)
		local list = {}
		for _, side in { -1, 1 } do
			table.insert(
				list,
				piece(
					"ball",
					0.36,
					0.14,
					0.12,
					CFrame.new(side * 0.15, -0.17, -0.53) * CFrame.Angles(0, 0, math.rad(side * -16)),
					hair,
					Enum.Material.Fabric
				)
			)
		end
		return list
	end,
}

function Pakaian.exists(look: string): boolean
	return LOOKS[look] ~= nil
end

-- The height of a head. The old blocky one is drawn a bit bigger than its part.
local function headSize(head: BasePart): number
	return if head:IsA("MeshPart") then head.Size.Y else head.Size.Y * 1.2
end

-- Builds one look on a head; the parts go into `folder`. Returns how many.
function Pakaian.build(look: string, head: BasePart, folder: Instance): number
	local make = LOOKS[look]
	if not make then
		return 0
	end
	local unit, count = headSize(head), 0
	for _, spec in make() do
		local part = Instance.new("Part")
		part.Name = look
		part.Color = spec.color
		part.Material = spec.material or Enum.Material.SmoothPlastic
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = false, false, false, false
		part.Massless = true
		local at = CFrame.new(spec.at.Position * unit) * spec.at.Rotation
		if spec.shape == "disc" then
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(spec.size.Y, spec.size.X, spec.size.Z) * unit
			at *= CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's length runs along x
		else
			part.Size = spec.size * unit
			if spec.shape == "ball" then
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType = Enum.MeshType.Sphere
				mesh.Parent = part
			end
		end
		part.CFrame = head.CFrame * at
		part.Parent = folder
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = head, part
		weld.Parent = part
		count += 1
	end
	return count
end

-- Shirt or trousers. Only one of a kind shows on a body, so the wearer's own one waits in a drawer until they undress.
local function picture(character: Instance, class: string, property: string, id: number?)
	local name = "Pakai" .. class
	local ours = character:FindFirstChild(name)
	if ours then
		ours:Destroy()
	end
	local drawer = character:FindFirstChild(DRAWER)
	if id then
		if not drawer then
			drawer = Instance.new("Folder")
			drawer.Name = DRAWER
			drawer.Parent = character
		end
		for _, own in character:GetChildren() do
			if own.ClassName == class then
				own.Parent = drawer
			end
		end
		local cloth = Instance.new(class) :: any
		cloth.Name = name
		cloth[property] = "rbxassetid://" .. id
		cloth.Parent = character
	elseif drawer then
		for _, own in drawer:GetChildren() do
			if own.ClassName == class then
				own.Parent = character
			end
		end
	end
end

function Pakaian.picture(character: Instance, shirt: number?, trousers: number?)
	picture(character, "Shirt", "ShirtTemplate", shirt)
	picture(character, "Pants", "PantsTemplate", trousers)
end

-- Some bodies from the Roblox shop have a jacket or shoes painted on, and nothing can be worn over paint. While such a player
-- wears a shirt or trousers they get the plain body of a villager; their own waits here and comes back.
type Own = { parts: { BasePart }, scale: number }
local own: { [Instance]: Own } = setmetatable({}, { __mode = "k" }) :: any

local function painted(character: Instance): boolean
	for _, name in { "UpperTorso", "LeftUpperLeg" } do
		local part = character:FindFirstChild(name)
		if part and part:IsA("MeshPart") and part.TextureID ~= "" then
			return true
		end
	end
	return false
end

local function bare(part: BasePart): BasePart
	local copy = part:Clone()
	for _, item in copy:GetChildren() do
		if item:IsA("Constraint") or item:IsA("JointInstance") or item:IsA("NoCollisionConstraint") then
			item:Destroy()
		end
	end
	copy.Anchored = false
	return copy
end

local function limbs(model: Instance): { BasePart }
	local list = {}
	for _, limb in Enum.BodyPartR15:GetEnumItems() do
		local part = model:FindFirstChild(limb.Name)
		if part and part:IsA("BasePart") and limb ~= Enum.BodyPartR15.Head and limb ~= Enum.BodyPartR15.RootPart then
			table.insert(list, bare(part))
		end
	end
	return list
end

local function put(character: Model, humanoid: Humanoid, parts: { BasePart }, scale: number)
	local rack = Instance.new("Model")
	for _, part in parts do
		part.Parent = rack
	end
	rack:ScaleTo(scale)
	local carried = {} -- the sack on the back hangs on a limb that is about to go
	for _, weld in character:GetDescendants() do
		if weld:IsA("WeldConstraint") and weld.Part0 and weld.Part0.Parent == character then
			table.insert(carried, {
				weld = weld,
				limb = weld.Part0.Name,
				part = weld.Part1,
				at = weld.Part0.CFrame:ToObjectSpace((weld.Part1 :: BasePart).CFrame),
			})
		end
	end
	for _, part in parts do
		part.Parent = nil
		humanoid:ReplaceBodyPartR15((Enum.BodyPartR15 :: any)[part.Name], part)
	end
	for _, load in carried do
		local limb = character:FindFirstChild(load.limb)
		if limb and limb:IsA("BasePart") and load.part then
			load.part.CFrame = limb.CFrame * load.at
			load.weld.Part0 = limb
		end
	end
end

local function body(character: Instance, plain: boolean)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or not character:IsA("Model") then
		return
	end
	if plain and painted(character) then
		local life = ReplicatedStorage:FindFirstChild("VillageLife")
		local rig = life and (life :: any).Templates:FindFirstChild("R7_petani")
		local skin = character:FindFirstChild("Head") :: BasePart?
		if not rig or not skin then
			return
		end
		own[character] = { parts = limbs(character), scale = character:GetScale() }
		local parts = limbs(rig)
		for _, part in parts do
			part.Color = skin.Color
		end
		put(character, humanoid, parts, character:GetScale() / rig:GetScale())
	elseif not plain and own[character] then
		local kept = own[character]
		own[character] = nil
		put(character, humanoid, kept.parts, character:GetScale() / kept.scale)
	end
end

local function cover(character: Instance, worn: { [string]: string })
	for _, accessory in character:GetChildren() do
		if accessory:IsA("Accessory") then
			local kind, hide = accessory.AccessoryType.Name, false
			for slot, kinds in COVERS do
				hide = hide or (worn[slot] ~= "" and kinds[kind] == true)
			end
			local handle = accessory:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") and hide ~= (handle:GetAttribute(HIDDEN) == true) then
				handle:SetAttribute(HIDDEN, if hide then true else nil)
				handle.Transparency = if hide then 1 else 0
			end
		end
	end
end

-- Dresses a character in exactly `equipped` (slot = item id). Calling it again never piles anything up.
function Pakaian.wear(character: Instance, equipped: any)
	local worn = Cosmetics.worn(equipped)
	local old = character:FindFirstChild(Pakaian.FOLDER)
	if old then
		old:Destroy()
	end
	local shirt, trousers = Cosmetics.list[worn.badan], Cosmetics.list[worn.pinggang]
	body(character, worn.badan ~= "" or worn.pinggang ~= "")
	Pakaian.picture(character, if shirt then shirt.template else nil, if trousers then trousers.template else nil)
	cover(character, worn)
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") or (worn.kepala == "" and worn.muka == "") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = Pakaian.FOLDER
	Pakaian.build(worn.kepala, head, folder)
	Pakaian.build(worn.muka, head, folder)
	folder.Parent = character
end

return Pakaian
