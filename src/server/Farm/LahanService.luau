-- LahanService: sells the two pieces of land behind a player's yard (Config/Lahan). Owns `data.landOwned`.
--
-- A board stands where the yard's path ends. Its prompt shows the price of the next piece, only to a player of the right
-- rank on their own plot; when everything is sold the board is gone. FarmService decides which beds that opens.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared.Config.Game)
local Lahan = require(Shared.Config.Lahan)
local Strings = require(Shared.Strings)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local Props = require(script.Parent.Parent.World.Props)
local FarmService = require(script.Parent.FarmService)
local PlotService = require(script.Parent.PlotService)

local LahanService = {}

local BOARD = CFrame.new(40, 0.5, -90) -- in the garden's frame: the end of the yard's path

type Board = { model: Model, prompt: ProximityPrompt }
local boards: { [number]: Board } = {}

-- Buys the next piece. Returns the piece, or nil when nothing was sold.
function LahanService.buy(player: Player, data): Lahan.Parcel?
	if not Lahan.enabled or not EconomyService.hasRank(data, Lahan.rank) then
		return nil
	end
	local parcel = Lahan.nextParcel(data.landOwned)
	if not parcel then
		return nil
	end
	local owned = Lahan.count(data.landOwned)
	if not EconomyService.trySpend(player, parcel.price, { sku = "lahan" }) then
		return nil
	end
	data.landOwned = owned + 1
	EconomyService.sync(player)
	FarmService.refreshBeds(player, parcel.first, parcel.last)
	Notify.send(player, "n_lahan_bought", parcel.last - parcel.first + 1)
	return parcel
end

local function show(index: number)
	local board = boards[index]
	local plot = PlotService.getPlot(index)
	if not board or not plot then
		return
	end
	local data = plot.owner and PlayerData.get(plot.owner)
	local parcel = Lahan.nextParcel(data and data.landOwned)
	board.model.Parent = if parcel then plot.model else nil
	board.prompt.Enabled = data ~= nil and parcel ~= nil and EconomyService.hasRank(data, Lahan.rank)
	board.prompt:SetAttribute("Price", parcel and parcel.price)
end

local function onPrompt(player: Player, index: number)
	if not RateLimit.allow(player, "Lahan", 2) then
		return
	end
	local plot = PlotService.getPlot(index)
	if not plot or plot.owner ~= player then
		Notify.send(player, "n_lahan_other")
		return
	end
	local data = PlayerData.get(player)
	local board = boards[index]
	if
		not data
		or not board
		or not EconomyService.near(player, board.model:GetPivot().Position, GameConfig.npcDistance)
	then
		return
	end
	LahanService.buy(player, data)
	show(index)
end

local function buildBoard(index: number, frame: CFrame)
	local model = Instance.new("Model")
	model.Name = "TanahDijual"
	local at = frame * BOARD
	local function add(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material): Part
		local part = Props.part({
			Name = name,
			Size = size,
			CFrame = at * offset,
			Color = color,
			Material = material,
		})
		part.Parent = model
		return part
	end
	local wood = Color3.fromRGB(110, 74, 44)
	for _, x in { -2.8, 2.8 } do
		add("Tiang", Vector3.new(0.5, 6, 0.5), CFrame.new(x, 3, 0), wood, Enum.Material.Wood)
	end
	local face = add(
		"Papan",
		Vector3.new(7, 2.8, 0.35),
		CFrame.new(0, 4.4, 0.4),
		Color3.fromRGB(196, 146, 86),
		Enum.Material.WoodPlanks
	)
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = side
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 50
		gui.LightInfluence = 1
		gui.Parent = face
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(0.9, 0.8)
		label.Position = UDim2.fromScale(0.05, 0.1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(92, 34, 22)
		label.Text = Strings.get("id", "sign_lahan") -- a board in the world is Indonesian, like all the others
		label.Parent = gui
	end
	model.PrimaryPart = face
	local prompt = Props.prompt(face, "Tanah dijual", "Beli tanah")
	prompt.MaxActivationDistance = 12
	prompt.Enabled = false
	CollectionService:AddTag(prompt, "LahanPrompt")
	prompt.Triggered:Connect(function(player)
		onPrompt(player, index)
	end)
	boards[index] = { model = model, prompt = prompt }
	show(index)
end

function LahanService.start()
	if not Lahan.enabled then
		return
	end
	for index = 1, GameConfig.plotCount do
		local plot = PlotService.getPlot(index)
		if plot and plot.tiles[Lahan.parcels[1].first] then -- the greybox keeps no land for sale
			buildBoard(index, plot.frame)
		end
	end
	Players.PlayerRemoving:Connect(function()
		task.defer(function()
			for index in boards do
				show(index)
			end
		end)
	end)
	task.spawn(function()
		while true do -- a new owner, a new rank
			task.wait(2)
			for index in boards do
				show(index)
			end
		end
	end)
end

return LahanService
