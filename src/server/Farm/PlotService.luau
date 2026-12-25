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
local PetakLayout = require(Shared.PetakLayout)

local GROUND = 0.5 -- the top of the village's ground
local SLAB = 0.5 -- thickness of what a player stands on in a bed
local SLOT = Vector3.new(3.4, 0.4, 3.4) -- one plant
local PROMPT_DISTANCE = 8 -- slots are four studs apart; client/UI/Tiles uses the same
local GARDEN_BEDS = 16 -- without the land for sale
local WILD_COLOR = Color3.fromRGB(120, 140, 84)
local TILLED_COLOR = Color3.fromRGB(116, 78, 52)

export type Plot = {
	index: number,
	model: Model,
	owner: Player?,
	tiles: { [number]: BasePart }, -- slots, made when they can be used
	beds: { [number]: BasePart },
	frame: CFrame, -- the garden's own frame: x towards the yard's path, z towards the gate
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
local tilePromptHandler: ((Player, number, number, string?) -> ())? = nil

-- Tilled ridges or weeds on one bed.
function PlotService.dressBed(plot: Plot, index: number, tilled: boolean)
	local slab = plot.beds[index]
	if slab then
		slab.Color = if tilled then TILLED_COLOR else WILD_COLOR
		slab.Transparency = if TileSoil.dress(slab, index, tilled) then 1 else 0
		if not tilled then
			TileSoil.sprinkler(slab, false, false)
			TileSoil.fallow(slab, index, nil)
		end
	end
end

-- Hard ground on the slots of an opened bed that are still to be bought.
function PlotService.fallow(plot: Plot, index: number, bought: number)
	local slab = plot.beds[index]
	if slab then
		TileSoil.fallow(slab, index, bought)
	end
end

-- The sprinkler in the middle of a bed; `busy` in the dry season, when it waters.
function PlotService.sprinkler(plot: Plot, index: number, shown: boolean, busy: boolean)
	local slab = plot.beds[index]
	if slab then
		TileSoil.sprinkler(slab, shown, busy)
	end
end

-- The part of one slot, made the first time it is asked for. nil: this plot has no ground for it.
function PlotService.slot(plot: Plot, index: number): BasePart?
	if plot.tiles[index] then
		return plot.tiles[index]
	end
	local bedIndex, place = PetakLayout.bedOf(index)
	if index < 1 or index > GameConfig.tilesBuilt or not plot.beds[bedIndex] then
		return nil
	end
	local bed = PetakLayout.beds[bedIndex]
	local at = bed.slots[place]
	local tile = Props.part({
		Name = "Tile_" .. index,
		Size = SLOT,
		CFrame = plot.frame * CFrame.new(at[1], GROUND + bed.top - SLOT.Y / 2 + 0.05, at[2]),
		Color = TILLED_COLOR,
		Material = Enum.Material.Ground,
		Transparency = 1,
		CanCollide = false,
	})
	tile:SetAttribute("PlotIndex", plot.index)
	tile:SetAttribute("TileIndex", index)
	tile:SetAttribute("BedIndex", bedIndex)
	tile:SetAttribute("State", "noowner") -- noowner | buy | empty | growing | ready
	tile:SetAttribute("Hot", false)
	local prompt = Props.prompt(tile, "Slot tanam", "Tanam / Panen")
	prompt.Name = "Prompt"
	prompt.MaxActivationDistance = PROMPT_DISTANCE
	CollectionService:AddTag(tile, "Tile") -- client finds tiles by tag (works with streaming)
	prompt.Enabled = false
	prompt.Triggered:Connect(function(player)
		if tilePromptHandler then
			tilePromptHandler(player, plot.index, index)
		end
	end)
	-- The hoe has a button of its own: tired ground can be planted as it is
	local hoe = Props.prompt(tile, "Slot tanam", "Cangkul")
	hoe.Name = "Cangkul"
	hoe.KeyboardKeyCode, hoe.GamepadKeyCode = Enum.KeyCode.F, Enum.KeyCode.ButtonY
	hoe.UIOffset = Vector2.new(0, -84)
	hoe.MaxActivationDistance = PROMPT_DISTANCE
	hoe.Enabled = false
	hoe.Triggered:Connect(function(player)
		if tilePromptHandler then
			tilePromptHandler(player, plot.index, index, "hoe")
		end
	end)
	Props.billboard(tile, 4, Vector2.new(140, 40), { name = "Status", maxDistance = 70 })
	tile.Parent = plot.model
	plot.tiles[index] = tile
	return tile
end

function PlotService.dropSlot(plot: Plot, index: number)
	local tile = plot.tiles[index]
	if tile then
		plot.tiles[index] = nil
		tile:Destroy()
	end
end

-- An empty plot: weeds everywhere, and only the slots a newcomer starts with (and the one they can buy).
local function resetSlots(plot: Plot)
	for index in table.clone(plot.tiles) do
		PlotService.dropSlot(plot, index)
	end
	for index = 1, GameConfig.startTiles + 1 do
		PlotService.slot(plot, index)
	end
	for index in plot.beds do
		PlotService.dressBed(plot, index, false)
	end
end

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

	-- PetakLayout is drawn in the garden's own frame; the anchor looks out to the path along -Z.
	local frame = cf * CFrame.Angles(0, math.rad(90), 0)

	local model = Instance.new("Model")
	model.Name = "Plot_" .. index
	model:SetAttribute("PlotIndex", index)
	model:SetAttribute("OwnerUserId", 0)

	local base = Props.part({
		Name = "Base",
		Size = Vector3.new(PetakLayout.WIDTH, 0.2, PetakLayout.DEPTH),
		CFrame = frame * CFrame.new(0, GROUND + 0.05, 0),
		Color = Color3.fromRGB(172, 128, 86),
		Material = Enum.Material.Ground,
		-- the designer's map has its own ground here, with water in it
		Transparency = if anchorCFrame then 1 else 0,
		CanCollide = anchorCFrame == nil,
	})
	base.Parent = model
	model.PrimaryPart = base

	-- The land for sale lies behind the yard: only the designer's map keeps ground for it.
	local beds = {}
	for i = 1, if anchorCFrame then #PetakLayout.beds else GARDEN_BEDS do
		local bed = PetakLayout.beds[i]
		local slab = Props.part({
			Name = "Bed_" .. i,
			Size = Vector3.new(bed.w, SLAB, bed.d),
			CFrame = frame * CFrame.new(bed.x, GROUND + bed.top - SLAB / 2, bed.z),
			Color = WILD_COLOR,
			Material = Enum.Material.Ground,
		})
		slab.Parent = model
		beds[i] = slab
	end

	-- Name over the fence beside the gate (D23): nearer the bed it covered the front tiles' labels.
	local signPost = Props.part({
		Name = "SignPost",
		Size = Vector3.new(6, 3, 0.4),
		CFrame = frame * CFrame.new(28, 3.5, 43),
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

	local plot = {
		index = index,
		model = model,
		owner = nil,
		tiles = {},
		beds = beds,
		frame = frame,
		-- on the yard's path, looking at the garden
		spawnCFrame = frame * CFrame.new(40, 4, 24) * CFrame.Angles(0, math.rad(90), 0),
		sign = sign,
	}
	resetSlots(plot)
	return plot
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

function PlotService.onTilePrompt(handler: (Player, number, number, string?) -> ())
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
	resetSlots(plot)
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
