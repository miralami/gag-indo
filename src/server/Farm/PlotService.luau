-- PlotService: builds plot models and assigns one plot per player.
-- Owns the plot models and tile parts. Knows nothing about save data.
-- Week 5 art pass: replace these generated parts with real models, keep the attributes/tags.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared.Config.Game)
local Strings = require(Shared.Strings)

local Props = require(script.Parent.Parent.World.Props)
local Map = require(script.Parent.Parent.World.Map)
local StreamingHints = require(script.Parent.Parent.World.StreamingHints)
local TileSoil = require(script.Parent.TileSoil)

local TILE_SIZE = 6
local TILE_GAP = 1.5
local STEP = TILE_SIZE + TILE_GAP

export type Plot = {
	index: number,
	model: Model,
	owner: Player?,
	tiles: { [number]: BasePart },
	spawnCFrame: CFrame,
	sign: TextLabel,
}

local PlotService = {}

-- World labels follow the owner's Roblox locale, matching DebtCollector.language(). An unclaimed
-- sign has no owner, so it uses the game's Indonesian default.
local function language(player: Player): string
	local locale = (player :: any).LocaleId
	if type(locale) == "string" and string.sub(locale, 1, 2) == "en" then
		return "en"
	end
	return "id"
end

local plots: { Plot } = {}
local plotOf: { [Player]: Plot } = {}
local tilePromptHandler: ((Player, number, number) -> ())? = nil

local function buildPlot(world: Instance, index: number, anchorCFrame: CFrame?): Plot
	local cf
	if anchorCFrame then
		cf = anchorCFrame
	else
		local x, z = GameConfig.plotCenter(index)
		local center = Vector3.new(x, 0, z)
		-- -Z of this CFrame faces the village center
		cf = CFrame.lookAt(center, Vector3.new(0, 0, 0))
	end

	local cols = GameConfig.tileColumns
	local rows = math.ceil(GameConfig.tilesBuilt / cols)

	local model = Instance.new("Model")
	model.Name = "Plot_" .. index
	model:SetAttribute("PlotIndex", index)
	model:SetAttribute("OwnerUserId", 0)

	local base = Props.part({
		Name = "Base",
		Size = Vector3.new(cols * STEP + 4, 0.4, rows * STEP + 4),
		CFrame = cf * CFrame.new(0, 0.7, 0),
		Color = Color3.fromRGB(172, 128, 86),
		Material = Enum.Material.Ground,
	})
	base.Parent = model
	model.PrimaryPart = base

	-- A plank kerb round the bed, so it reads as a raised garden bed instead of a slab on the soil.
	local width, depth = cols * STEP + 4, rows * STEP + 4
	for _, side in
		{
			{ x = 0, z = -depth / 2, w = width + 0.8, d = 0.8 },
			{ x = 0, z = depth / 2, w = width + 0.8, d = 0.8 },
			{ x = -width / 2, z = 0, w = 0.8, d = depth - 0.8 },
			{ x = width / 2, z = 0, w = 0.8, d = depth - 0.8 },
		}
	do
		local plank = Props.part({
			Name = "Kerb",
			Size = Vector3.new(side.w, 0.9, side.d),
			CFrame = cf * CFrame.new(side.x, 0.75, side.z),
			Color = Color3.fromRGB(134, 88, 50),
			Material = Enum.Material.WoodPlanks,
		})
		plank.Parent = model
	end

	local tiles = {}
	for i = 1, GameConfig.tilesBuilt do
		local row = math.floor((i - 1) / cols)
		local col = (i - 1) % cols
		local x = (col - (cols - 1) / 2) * STEP
		local z = (row - (rows - 1) / 2) * STEP
		local tile = Props.part({
			Name = "Tile_" .. i,
			Size = Vector3.new(TILE_SIZE, 0.5, TILE_SIZE),
			CFrame = cf * CFrame.new(x, 1.1, z),
			Color = Color3.fromRGB(100, 100, 100),
			Material = Enum.Material.Ground,
			Transparency = 0.6,
		})
		tile:SetAttribute("PlotIndex", index)
		tile:SetAttribute("TileIndex", i)
		tile:SetAttribute("State", "noowner") -- noowner | locked | buy | empty | growing | ready
		tile:SetAttribute("Hot", false)
		local prompt = Props.prompt(tile, "Petak", "Tanam / Panen")
		prompt.Name = "Prompt"
		CollectionService:AddTag(tile, "Tile") -- client finds tiles by tag (works with streaming)
		prompt.Enabled = false
		prompt.Triggered:Connect(function(player)
			if tilePromptHandler then
				tilePromptHandler(player, index, i)
			end
		end)
		Props.billboard(tile, 4, Vector2.new(140, 40), { name = "Status", maxDistance = 70 })
		tile.Parent = model
		if TileSoil.dress(tile, "noowner") then
			tile.Transparency = 1
		end
		tiles[i] = tile
	end

	-- Name over the fence beside the gate (D23): nearer the bed it covered the front tiles' labels.
	local signPost = Props.part({
		Name = "SignPost",
		Size = Vector3.new(6, 3, 0.4),
		CFrame = cf * CFrame.new(-17, 2.5, -(rows * STEP / 2 + 12)),
		Color = Color3.fromRGB(140, 100, 60),
		Material = Enum.Material.Wood,
		-- Only the floating name is shown: it hides close up (Tiles), which left a blank plank.
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	})
	signPost.Parent = model
	local sign = Props.billboard(signPost, 3, Vector2.new(220, 50), { maxDistance = 60 })
	-- an empty plot says nothing: ten floating "Lahan Kosong" labels covered the village
	sign.Text = ""

	model.Parent = world

	return {
		index = index,
		model = model,
		owner = nil,
		tiles = tiles,
		spawnCFrame = cf * CFrame.new(0, 4, -(rows * STEP / 2 + 7)) * CFrame.Angles(0, math.pi, 0),
		sign = sign,
	}
end

function PlotService.build()
	-- Designer map: build the plots inside the tagged world if there is one.
	local tagged = Map.first(Map.TAGS.World)
	local world: Instance
	if tagged then
		world = tagged
	else
		local folder = workspace:FindFirstChild("World")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "World"
			folder.Parent = workspace
		end
		world = folder
	end

	-- Designer map: one PlotAnchor per plot, attribute PlotIndex = 1..plotCount.
	local anchors = Map.all(Map.TAGS.PlotAnchor)
	if #anchors > 0 then
		for _, anchor in anchors do
			if anchor:IsA("BasePart") then
				local index = tonumber(anchor:GetAttribute("PlotIndex"))
					or tonumber(anchor:GetAttribute("Index"))
					or tonumber(string.match(anchor.Name, "%d+"))
				if index and index >= 1 and index <= GameConfig.plotCount and plots[index] == nil then
					-- The anchor's CFrame is the plot origin; -Z faces the entrance.
					plots[index] = buildPlot(world, index, anchor.CFrame)
				end
			end
		end
		return
	end

	-- Greybox / placeholder map: ring of generated plots around the village.
	for i = 1, GameConfig.plotCount do
		plots[i] = buildPlot(world, i)
	end
end

function PlotService.onTilePrompt(handler: (Player, number, number) -> ())
	tilePromptHandler = handler
end

function PlotService.claim(player: Player): Plot?
	if plotOf[player] then
		return plotOf[player]
	end
	for _, plot in plots do
		if plot.owner == nil then
			plot.owner = player
			plotOf[player] = plot
			plot.model:SetAttribute("OwnerUserId", player.UserId)
			StreamingHints.keepForOwner(plot.model, player) -- own tiles stay on this client (Phone cheat tab)
			plot.sign.Text = Strings.get(language(player), "plot_owned", player.DisplayName)
			return plot
		end
	end
	return nil
end

function PlotService.release(player: Player)
	local plot = plotOf[player]
	if not plot then
		return
	end
	plotOf[player] = nil
	StreamingHints.releaseOwner(plot.model, player)
	plot.owner = nil
	plot.model:SetAttribute("OwnerUserId", 0)
	plot.sign.Text = ""
	for _, tile in plot.tiles do
		local crop = tile:FindFirstChild("Crop")
		if crop then
			crop:Destroy()
		end
		tile:SetAttribute("State", "noowner")
		tile:SetAttribute("Crop", nil)
		tile:SetAttribute("ReadyAt", nil)
		tile:SetAttribute("Price", nil)
		tile:SetAttribute("Hot", false)
		tile.Color = Color3.fromRGB(100, 100, 100)
		tile.Transparency = if TileSoil.dress(tile, "noowner") then 1 else 0.6
		local prompt = tile:FindFirstChild("Prompt") :: ProximityPrompt
		if prompt then
			prompt.Enabled = false
		end
	end
end

function PlotService.getPlot(index: number): Plot?
	return plots[index]
end

function PlotService.getPlotOf(player: Player): Plot?
	return plotOf[player]
end

function PlotService.isNeighbor(a: number, b: number): boolean
	return table.find(PlotService.getNeighbors(a), b) ~= nil
end

function PlotService.getPlotPosition(plot: Plot): Vector3
	local base = plot.model.PrimaryPart
	return if base then base.Position else plot.spawnCFrame.Position
end

function PlotService.getNeighbors(plotIndex: number): { number }
	return GameConfig.plotNeighbors[plotIndex] or {}
end

function PlotService.teleportToPlot(player: Player)
	local plot = plotOf[player]
	local character = player.Character
	if plot and character then
		-- Load the area around the plot first (needed when StreamingEnabled is on).
		pcall(function()
			player:RequestStreamAroundAsync(plot.spawnCFrame.Position, 5)
		end)
		if character.Parent then
			character:PivotTo(plot.spawnCFrame)
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	PlotService.release(player)
end)

return PlotService
