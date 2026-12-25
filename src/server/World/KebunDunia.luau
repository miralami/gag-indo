--!strict
-- KebunDunia: what a player owns, seen in the world (Config/Kebun): the sack on the back that fills up, the pile of sacks in front of
-- the barn, and the farm's board beside the path with its name and income for whoever walks by. Pressing the board or the barn
-- opens the pages of the phone (client UI/Phone).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Game = require(Shared.Config.Game)
local Kebun = require(Shared.Config.Kebun)
local Strings = require(Shared.Strings)

local PlotService = require(script.Parent.Parent.Farm.PlotService)
local Props = require(script.Parent.Props)

local KebunDunia = {}

local GROUND = 0.5
local BACK = "KarungPunggung"
local STEPS = 4 -- sizes of the sack on the back
-- In the garden's own frame (Farm/PlotService): x towards the yard, z towards the gate.
local BOARD = { x = 38, z = 34 }
local PILE = { x = 62, z = 24 }
local SACKS = {} :: { { number } } -- the pile, first to last: x, layer, z
for layer = 0, 1 do
	for row = 0, 1 do
		for column = 0, 3 - layer do
			table.insert(SACKS, { (column - (3 - layer) / 2) * 1.95, layer * 1.7, (row - 0.5) * 1.9 })
		end
	end
end

type Yard = { board: Model, lines: { TextLabel }, sacks: { BasePart }, shown: number }
local yards: { [number]: Yard } = {}

-- How many of `most` things to show for a share of 0 to 1: one as soon as there is anything.
function KebunDunia.steps(share: number, most: number): number
	if share ~= share or share <= 0 then
		return 0
	end
	return math.clamp(math.ceil(share * most), 1, most)
end

local function share(player: Player, used: string, room: string): number
	local count, most = player:GetAttribute(used), player:GetAttribute(room)
	return if type(count) == "number" and type(most) == "number" and most > 0 then count / most else 0
end

local function sackMesh(): BasePart?
	local set = ServerStorage:FindFirstChild("VillageSet")
	local model = set and set:FindFirstChild("karung_muat")
	return model and model:FindFirstChildWhichIsA("BasePart")
end

local function carry(player: Player)
	local character = player.Character
	local torso = character and (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
	local mesh = sackMesh()
	if not character or not torso or not torso:IsA("BasePart") or not mesh then
		return
	end
	-- in the sack race one sack is enough
	local step = if player:GetAttribute("Lomba")
		then 0
		else KebunDunia.steps(share(player, "HarvestCount", "SackCapacity"), STEPS)
	local old = character:FindFirstChild(BACK)
	if old and old:GetAttribute("Isi") == step then
		return
	elseif old then
		old:Destroy()
	end
	if step == 0 then
		return
	end
	local sack = mesh:Clone()
	sack.Name = BACK
	sack:SetAttribute("Isi", step)
	local size = 0.55 + 0.17 * step
	sack.Size = mesh.Size * size * (torso.Size.Y / 1.6)
	sack.Anchored = false
	sack.CanCollide, sack.CanQuery, sack.CanTouch, sack.Massless = false, false, false, true
	sack.CFrame = torso.CFrame
		* CFrame.new(0, 0.1 - torso.Size.Y * 0.1, torso.Size.Z / 2 + sack.Size.Z * 0.4)
		* CFrame.Angles(math.rad(-10), 0, math.rad(6))
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = torso, sack
	weld.Parent = sack
	sack.Parent = character
end

local function plank(parent: Instance, name: string, size: Vector3, at: CFrame, color: string): Part
	local part = Props.part({
		Name = name,
		Size = size,
		CFrame = at,
		Color = Color3.fromHex(color),
		Material = Enum.Material.WoodPlanks,
	})
	part.Parent = parent
	return part
end

local function prompt(parent: Instance, object: string, action: string, page: string): ProximityPrompt
	local p = Props.prompt(parent, object, action)
	p:SetAttribute("Objek", object)
	p:SetAttribute("Aksi", action)
	p:SetAttribute("Buka", true)
	p:SetAttribute("Halaman", page) -- the client opens this page itself
	CollectionService:AddTag(p, "LapakPrompt")
	return p
end

local function build(index: number)
	local plot = PlotService.getPlot(index)
	if not plot then
		return
	end
	local model = Instance.new("Model")
	model.Name = "PapanKebun"
	-- the face looks at the path of the yard
	local at = plot.frame * CFrame.new(BOARD.x, GROUND, BOARD.z) * CFrame.Angles(0, math.rad(90), 0)
	for _, x in { -2.9, 2.9 } do
		plank(model, "Tiang", Vector3.new(0.45, 6.4, 0.45), at * CFrame.new(x, 3.2, 0), "5c4030")
	end
	plank(model, "Papan", Vector3.new(6.6, 3.7, 0.3), at * CFrame.new(0, 4.4, 0.05), "a87848")
	plank(
		model,
		"Atap",
		Vector3.new(7.4, 0.25, 1.7),
		at * CFrame.new(0, 6.55, 0.35) * CFrame.Angles(math.rad(12), 0, 0),
		"8a3a2a"
	)
	local face = Props.part({
		Name = "Kertas",
		Size = Vector3.new(6, 3.1, 0.08),
		CFrame = at * CFrame.new(0, 4.4, 0.24),
		Color = Color3.fromHex("f3e9d2"),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
	face.Parent = model
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 45
	gui.LightInfluence = 0.8
	gui.MaxDistance = 110
	gui.Parent = face
	local lines = {}
	for i, row in { { 0.05, 0.34, "7a2418" }, { 0.4, 0.32, "2b2118" }, { 0.73, 0.2, "5b4a38" } } do
		local label = Instance.new("TextLabel")
		label.Position, label.Size = UDim2.fromScale(0.05, row[1] :: number), UDim2.fromScale(0.9, row[2] :: number)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromHex(row[3] :: string)
		label.Text = ""
		label.Parent = gui
		lines[i] = label
	end
	local boardPrompt = prompt(face, "prompt_papan_kebun", "prompt_papan_kelola", "kebun")

	local spot = Props.part({
		Name = "GudangPrompt",
		Size = Vector3.one,
		CFrame = plot.frame * CFrame.new(PILE.x, GROUND + 2.5, PILE.z),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	spot.Parent = plot.model
	local barnPrompt = prompt(spot, "prompt_gudang", "prompt_gudang_open", "gudang")
	yards[index] = { board = model, lines = lines, sacks = {}, shown = 0 }
	local function owner()
		local id = plot.model:GetAttribute("OwnerUserId")
		boardPrompt:SetAttribute("Pemilik", id)
		barnPrompt:SetAttribute("Pemilik", id)
	end
	plot.model:GetAttributeChangedSignal("OwnerUserId"):Connect(owner)
	owner()
end

local function paint(index: number, yard: Yard)
	local plot = PlotService.getPlot(index)
	local owner = plot and plot.owner
	yard.board.Parent = if owner and plot then plot.model else nil
	local want = 0
	if owner and plot then
		local rate = owner:GetAttribute("Pendapatan")
		local rank = owner:GetAttribute("Rank")
		yard.lines[1].Text = Strings.get("id", "papan_kebun_name", owner.DisplayName)
		yard.lines[2].Text = if type(rate) == "number" and rate > 0
			then Strings.get("id", "papan_kebun_rate", rate)
			else Strings.get("id", "papan_kebun_idle")
		yard.lines[3].Text = Strings.get(
			"id",
			"papan_kebun_rank",
			"@rank_" .. (if type(rank) == "string" then rank else Game.rankOrder[1])
		)
		want = KebunDunia.steps(share(owner, "GudangUsed", "GudangCapacity"), #SACKS)
	end
	if want == yard.shown or not plot then
		return
	end
	local mesh = sackMesh()
	for i = #yard.sacks, want + 1, -1 do
		yard.sacks[i]:Destroy()
		yard.sacks[i] = nil
	end
	if mesh then
		for i = #yard.sacks + 1, want do
			local place = SACKS[i]
			local sack = mesh:Clone()
			sack.Name = "KarungGudang"
			sack.Anchored = true
			sack.CanCollide, sack.CanQuery, sack.CanTouch = false, false, false
			sack.CFrame = plot.frame
				* CFrame.new(PILE.x + place[1], GROUND + place[2] + sack.Size.Y / 2, PILE.z + place[3])
				* CFrame.Angles(0, i * 1.7, 0)
			sack.Parent = plot.model
			table.insert(yard.sacks, sack)
		end
	end
	yard.shown = want
end

function KebunDunia.start()
	if not Kebun.enabled or not Workspace:FindFirstChild("JuraganMap") then -- the greybox yards have no room for it
		return
	end
	for index = 1, Game.plotCount do
		build(index)
	end
	local function join(player: Player)
		for _, name in { "HarvestCount", "SackCapacity", "Lomba" } do
			player:GetAttributeChangedSignal(name):Connect(function()
				carry(player)
			end)
		end
		player.CharacterAppearanceLoaded:Connect(function()
			carry(player)
		end)
	end
	Players.PlayerAdded:Connect(join)
	for _, player in Players:GetPlayers() do
		join(player)
	end
	task.spawn(function()
		while true do
			for index, yard in yards do
				paint(index, yard)
			end
			task.wait(2)
		end
	end)
end

return KebunDunia
