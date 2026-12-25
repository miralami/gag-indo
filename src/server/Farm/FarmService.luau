-- FarmService: the ONLY owner of tile data (plant / grow / harvest / buy tile / cheats
-- that touch growth). Growth is timestamp-based, so crops keep growing while offline:
--   ready when os.time() >= plantedAt + growSeconds
--
-- Flow (TECH.md §5): the tile ProximityPrompt starts an attempt on the server, the client
-- plays a minigame and reports a score, the server re-checks everything before mutating.

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CropShapes = require(Shared.CropShapes)
local Crops = require(Shared.Config.Crops)
local Cheats = require(Shared.Config.Cheats)
local GameConfig = require(Shared.Config.Game)
local Makanan = require(Shared.Config.Makanan)
local Kebun = require(Shared.Config.Kebun)
local Lahan = require(Shared.Config.Lahan)
local Tani = require(Shared.Config.Tani)
local Mesin = require(Shared.Config.Mesin)
local PetakLayout = require(Shared.PetakLayout)
local Tiers = require(Shared.Config.Tiers)
local Visuals = require(Shared.Config.Visuals)
local Remotes = require(Shared.Remotes)
local Inventory = require(Shared.Inventory)
local Produce = require(Shared.Produce)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Notify = require(script.Parent.Parent.Net.Notify)
local State = require(script.Parent.Parent.Net.State)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local LiveConfig = require(script.Parent.Parent.Live.LiveConfig)
local ToolService = require(script.Parent.ToolService)
local StorageService = require(script.Parent.StorageService)
local RarityService = require(script.Parent.RarityService)
local TraitService = require(script.Parent.TraitService)
local AlmanakService = require(script.Parent.Parent.Progression.AlmanakService)
local OnboardingService = require(script.Parent.Parent.Progression.OnboardingService)
local QuestService = require(script.Parent.Parent.Progression.QuestService)
local BadgeService = require(script.Parent.Parent.Progression.BadgeService)
local PlotService = require(script.Parent.PlotService)
local LobbyArrival = require(script.Parent.Parent.World.LobbyArrival)
local CropModels = require(script.Parent.CropModels)
local TileSoil = require(script.Parent.TileSoil)
local TenagaService = require(script.Parent.TenagaService)
local SeasonService = require(script.Parent.Parent.Season.SeasonService)
local Tanah = require(Shared.Config.Tanah)
local SeasonsConfig = require(Shared.Config.Seasons)
local Analytics = require(script.Parent.Parent.Analytics.Analytics)
local FirstSession = require(script.Parent.Parent.Progression.FirstSession)

local HOT_COLOR = Color3.fromRGB(120, 200, 80)

-- BUG-004 seed floor (decision D-G3, option A). A player who cannot pay for a padi seed, holds no
-- seed of any kind and has no planted tile is stuck, so they get exactly 1 padi seed, once per session. Never cash.
-- Weak keys: the record goes away with the Player object, so a rejoin is a new session.
local seedFloorGranted: { [Player]: boolean } = setmetatable({}, { __mode = "k" })
local SEED_FLOOR_CROP = "padi"
local SEED_PREFIX = Inventory.seedId("")

local function hasAnySeed(data): boolean
	for itemId, count in Inventory.snapshot(data) do
		if string.sub(itemId, 1, #SEED_PREFIX) == SEED_PREFIX and count > 0 then
			return true
		end
	end
	return false
end

-- Called on join, after a harvest, after a tile purchase and every second (spending, raids and lost
-- crops can also leave a player with nothing: BUG-035). Returns true when the seed was granted.
local function checkSeedFloor(player: Player): boolean
	if seedFloorGranted[player] then
		return false
	end
	local data = PlayerData.get(player)
	if not data then
		return false
	end
	if data.cash >= Crops.list[SEED_FLOOR_CROP].seedCost or hasAnySeed(data) or next(data.tiles or {}) ~= nil then
		return false
	end
	seedFloorGranted[player] = true
	Inventory.addSeed(data, SEED_FLOOR_CROP, 1)
	EconomyService.sync(player)
	State.touch(player, "items")
	Notify.send(player, "n_seed_floor")
	return true
end

local FarmService = {}

type Pending = {
	tile: number,
	action: string,
	cropId: string?,
	startedAt: number,
	row: boolean?, -- the whole ridge, not just this slot
}

local selectedSeed: { [Player]: string } = {}
local pending: { [Player]: Pending } = {}
local plantedLast: { [Player]: number } = {}
-- Tiles still growing, so the ready-check loop doesn't scan everything: [player][tile] = readyAt
local growing: { [Player]: { [number]: number } } = {}
-- What the weather and the water works were when the whole garden was last drawn; a change draws it again.
local waterState: { [Player]: string } = {}
-- Empty slots that were watered and wait for their seed. Not saved: soil dries while its owner is away.
local wetSlots: { [Player]: { [number]: boolean } } = {}

local function tileKey(index: number): string
	return "t" .. index
end

local function roundQuality(q: number): number
	return math.floor(q * 1000 + 0.5) / 1000
end

-- `tiles` has dynamic string keys, so SaveSanitize deliberately leaves it alone (a partially
-- written save can hold a string/table/NaN/inf where a number belongs). Repair the numeric
-- fields IN PLACE at the read site: a damaged tile must never throw during join/refresh/harvest,
-- and a 0 repair timestamp makes the crop immediately harvestable so the tile self-heals.
local function finiteOr(value: any, fallback: number): number
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

-- Returns the (now finite) ready timestamp for a planted tile.
local function tileReadyAt(entry): number
	local planted = finiteOr(entry.plantedAt, 0)
	local grow = finiteOr(entry.growSeconds, 0)
	entry.plantedAt = planted
	entry.growSeconds = grow
	return planted + grow
end

-- When a plant shows its tier. Before that only the server knows it.
local function shownAt(entry): number
	local readyAt = tileReadyAt(entry)
	return readyAt - entry.growSeconds * (1 - GameConfig.fateShownAt)
end

-- The tier of a rare plant that may be seen now, else nil. The first promised harvests keep their own surprise.
local function shownTier(player: Player, data, entry): string?
	if
		Tiers.isRare(entry.fate)
		and os.time() >= shownAt(entry)
		and not FirstSession.isProtectedHarvest(player, data)
	then
		return entry.fate
	end
	return nil
end

local function maxTilesFor(player: Player): number
	if player:GetAttribute("Pass_ExtraPlot") then
		return GameConfig.maxTilesWithPass
	end
	return GameConfig.maxTiles
end

local function setCropVisual(tile: BasePart, cropId: string?, ready: boolean, hot: boolean, tierId: string?)
	local existing = tile:FindFirstChild("Crop") :: BasePart?
	if not cropId then
		if existing then
			existing:Destroy()
		end
		return
	end
	if not Crops.list[cropId] then
		return
	end
	-- refreshTile always writes finite numeric attributes for a planted tile; the assertions
	-- are type-only (GetAttribute is typed `any?`) and do not change runtime behaviour.
	local elapsed = math.max(0, os.time() - (tile:GetAttribute("PlantedAt") :: number))
	local stageName = if ready
		then "siap"
		elseif elapsed < math.max(1, math.floor((tile:GetAttribute("GrowSeconds") :: number) / 3)) then "bibit"
		else "tumbuh"
	local signature = `{cropId}|{stageName}|{hot}`
	local visual = existing
	if visual and visual:GetAttribute("Look") ~= signature then
		visual:Destroy()
		visual = nil
	end
	local template = if visual then nil else CropModels.template(cropId, stageName, hot)
	if template then
		visual = CropModels.plant(tile, template)
		visual:SetAttribute("Look", signature)
	end
	if not visual then
		-- The first piece is the "Crop"; the rest hang under it, so they go when it goes.
		local root: Part? = nil
		for index, piece in CropShapes.parts(cropId, stageName) do
			local part = Instance.new("Part")
			part.Name = if index == 1 then "Crop" else "Piece"
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CastShadow = false
			part.Material = Enum.Material.SmoothPlastic
			part.Shape = Enum.PartType[piece.shape]
			part.Size = Vector3.new(piece.size[1], piece.size[2], piece.size[3])
			part.Color = if hot and piece.leaf
				then HOT_COLOR
				else Color3.fromRGB(piece.color[1], piece.color[2], piece.color[3])
			part.CFrame = tile.CFrame
				* CFrame.new(piece.pos[1], tile.Size.Y / 2 + piece.pos[2], piece.pos[3])
				* CFrame.Angles(math.rad(piece.rot[1]), math.rad(piece.rot[2]), math.rad(piece.rot[3]))
			if root then
				part.Parent = root
			else
				part.Parent = tile
				root = part
			end
		end
		visual = root
		if not visual then
			return
		end
		visual:SetAttribute("Look", signature)
	end
	local tier = Visuals.rarity[tierId or Tiers.default]
	-- One plant in seven is Super: those only glitter. A Highlight each would pass the engine's limit on a full server.
	local twinkle = visual:FindFirstChild("SuperSparkles")
	if tierId == "super" and not twinkle then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "SuperSparkles"
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Rate = 1.5
		emitter.Lifetime = NumberRange.new(0.5, 0.9)
		emitter.Speed = NumberRange.new(0.4, 0.9)
		emitter.Size = NumberSequence.new(0.35)
		emitter.SpreadAngle = Vector2.new(120, 120)
		emitter.Color = ColorSequence.new(Color3.fromHex(Visuals.palette.malam))
		emitter.Parent = visual
	elseif tierId ~= "super" and twinkle then
		twinkle:Destroy()
	end
	if tier and (tierId == "langka" or tierId == "sultan") then
		local outline = visual:FindFirstChild("RarityOutline") :: Highlight?
		if not outline then
			outline = Instance.new("Highlight")
			outline.Name = "RarityOutline"
			outline.Adornee = visual
			outline.DepthMode = Enum.HighlightDepthMode.Occluded
			outline.Parent = visual
		end
		outline.FillTransparency = if tierId == "sultan" then 0.62 else 0.78
		local hex = Visuals.palette[tier.token]
		outline.FillColor = Color3.fromHex(hex)
		outline.OutlineColor = Color3.fromHex(hex)
		outline.OutlineTransparency = if tierId == "sultan" then 0 else 0.18
		do
			local light = visual:FindFirstChild("RarityGlow") :: PointLight?
			if not light then
				light = Instance.new("PointLight")
				light.Name = "RarityGlow"
				light.Parent = visual
			end
			light.Color = Color3.fromHex(hex)
			light.Brightness = if tierId == "sultan" then 1.2 else 0.45
			light.Range = if tierId == "sultan" then 9 else 5
		end
	else
		for _, name in { "RarityOutline", "RarityGlow" } do
			local effect = visual:FindFirstChild(name)
			if effect then
				effect:Destroy()
			end
		end
	end

	local glow = visual:FindFirstChild("HotGlow") :: PointLight?
	if hot and not glow then
		local light = Instance.new("PointLight")
		light.Name = "HotGlow"
		light.Color = Color3.fromHex(Visuals.palette.daun)
		light.Brightness = 1.4
		light.Range = 9
		light.Parent = visual
	elseif not hot and glow then
		glow:Destroy()
	end
	if ready and tierId == "langka" and not visual:FindFirstChild("LangkaSparkles") then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "LangkaSparkles"
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.25, 0.4)
		emitter.Speed = NumberRange.new(0.6, 1.2)
		emitter.SpreadAngle = Vector2.new(120, 120)
		emitter.Color = ColorSequence.new(Color3.fromHex(Visuals.palette.ungu))
		emitter.Parent = visual
		emitter:Emit(Visuals.particles.langka)
	elseif not ready or tierId ~= "langka" then
		local emitter = visual:FindFirstChild("LangkaSparkles")
		if emitter then
			emitter:Destroy()
		end
	end
	if ready and tierId == "sultan" and not visual:FindFirstChild("SultanSparkles") then
		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "SultanSparkles"
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.35, 0.55)
		emitter.Speed = NumberRange.new(1, 2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Color = ColorSequence.new(Color3.fromHex(Visuals.palette.kunyit))
		emitter.Parent = visual
		emitter:Emit(Visuals.particles.sultan)
	elseif not ready or tierId ~= "sultan" then
		local emitter = visual:FindFirstChild("SultanSparkles")
		if emitter then
			emitter:Destroy()
		end
	end
end

-- A slot is yours one by one (tilesOwned) or with the piece of land it lies on (Config/Lahan).
local function ownsTile(data, index: number): boolean
	return index <= data.tilesOwned or Lahan.owns(data.landOwned, index)
end

local function usableSeed(data, cropId: string): boolean
	return Inventory.getSeed(data, cropId) > 0 and EconomyService.hasRank(data, Crops.list[cropId].rank)
end

-- The part of a slot; PlotService makes it the first time.
local function slotPart(plot, index: number): any?
	return plot.tiles[index] or (plot.frame and PlotService.slot(plot, index)) or nil
end

local function tired(data, index: number): boolean
	return Tanah.lelah(data, index)
end

-- Wild ground takes no seed before the hoe; the plough hoes as it plants.
local function needsHoe(data, index: number): boolean
	return Tanah.mentah(data, index) and not Mesin.value(data, "hoe")
end

local function dressBed(data, plot, bed: number, owned: boolean)
	PlotService.dressBed(plot, bed, owned)
	PlotService.sprinkler(plot, bed, owned and ToolService.sprinkler(data), SeasonService.dry())
end

-- What planting on this ground does to the rare tiers.
local function rareChance(data, index: number): number
	return if tired(data, index) then Tanah.cangkul.langka else 1
end

-- What a plant that starts now lacks: how fast it grows without water, as a share of with it. nil: it lacks nothing.
local function thirst(player: Player, data, family: string?): number?
	if not SeasonService.dry() or ToolService.autoWater(data) then
		return nil
	end
	if FirstSession.isNew(player, data) and not SeasonService.trying() then
		return nil
	end
	return SeasonService.growth(family, false) / SeasonService.growth(family, true)
end

local function isWet(player: Player, index: number): boolean
	return wetSlots[player] ~= nil and wetSlots[player][index] == true
end

-- An empty slot of dry soil: by hand it is watered first.
local function needsWater(player: Player, data, index: number): boolean
	return Tanah.siram.dulu and not isWet(player, index) and thirst(player, data, nil) ~= nil
end

-- `entry.haus`: how thirsty it is; `entry.basah`: it has had its water.
local function giveWater(entry)
	local elapsed = os.time() - finiteOr(entry.plantedAt, 0)
	entry.growSeconds = Tanah.disiram(finiteOr(entry.growSeconds, 0), elapsed, entry.haus)
	entry.haus = nil
	entry.basah = true
end

-- The season may have turned, or the player bought a sprinkler, since this plant was last looked at.
local function followSeason(player: Player, data, entry)
	if entry.haus ~= nil then
		if not SeasonService.dry() or ToolService.autoWater(data) then
			giveWater(entry)
		end
	elseif not entry.basah and Crops.list[entry.crop] and os.time() < tileReadyAt(entry) then
		local haus = thirst(player, data, Crops.list[entry.crop].family)
		if haus then
			entry.growSeconds = Tanah.layu(entry.growSeconds, os.time() - entry.plantedAt, haus)
			entry.haus = haus
		end
	end
end

local function waterStateOf(data): string
	return `{SeasonService.dry()} {ToolService.autoWater(data)} {ToolService.sprinkler(data)}`
end

-- Push one slot's save data into the world (attributes, prompt, visuals). A slot nobody can use has no part at all.
local function refreshTile(player: Player, data, plot, index: number)
	local owned = ownsTile(data, index)
	local forSale = not owned and index == data.tilesOwned + 1 and index <= maxTilesFor(player)
	local bed, place = PetakLayout.bedOf(index)
	if place == 1 and plot.frame then
		dressBed(data, plot, bed, owned)
	end
	if plot.frame and owned and (place == 1 or index == data.tilesOwned) then
		PlotService.fallow(plot, bed, data.tilesOwned - (index - place))
	end
	if not owned and not forSale then
		if plot.frame then
			PlotService.dropSlot(plot, index)
		end
		if growing[player] then
			growing[player][index] = nil
		end
		return
	end
	local tile = slotPart(plot, index)
	if not tile then
		return
	end
	local prompt = tile:FindFirstChild("Prompt") :: ProximityPrompt
	local entry = data.tiles[tileKey(index)]
	local dry = SeasonService.dry()
	if entry then
		followSeason(player, data, entry)
	end
	if not dry and wetSlots[player] then
		wetSlots[player] = nil
	end
	local worn = owned and tired(data, index)
	local thirsty = entry ~= nil and entry.haus ~= nil and os.time() < tileReadyAt(entry)
	local hoePrompt = tile:FindFirstChild("Cangkul")
	if hoePrompt then
		hoePrompt.Enabled = worn and not (entry == nil and needsHoe(data, index)) -- there the main button is the hoe
	end
	tile:SetAttribute("Lelah", if worn then true else nil)
	tile:SetAttribute("Mentah", if owned and entry == nil and needsHoe(data, index) then true else nil)
	tile:SetAttribute(
		"Kering",
		if owned and entry == nil and not needsHoe(data, index) and needsWater(player, data, index) then true else nil
	)
	tile:SetAttribute("Haus", if thirsty then true else nil)
	if plot.frame then
		local wet = dry
			and (ToolService.autoWater(data) or (entry ~= nil and entry.basah == true) or isWet(player, index))
		local parched = not wet and thirst(player, data, nil) ~= nil
		TileSoil.look(
			tile,
			if forSale
				then nil
				elseif worn then (if wet then "keras_basah" else "keras")
				elseif parched then "kering"
				else "gembur"
		)
	end
	local visualTier = entry and shownTier(player, data, entry)
	tile:SetAttribute("Tier", visualTier)
	tile:SetAttribute("Price", nil)
	tile:SetAttribute("Rencana", Kebun.plan(data, bed)) -- client UI/Tiles names it on the prompt
	TileSoil.stake(tile, forSale)
	prompt.Enabled = true

	if forSale then
		setCropVisual(tile, nil, false, false, nil)
		tile:SetAttribute("Crop", nil)
		tile:SetAttribute("ReadyAt", nil)
		tile:SetAttribute("Hot", false)
		tile:SetAttribute("State", "buy")
		tile:SetAttribute("Price", GameConfig.tilePrice(data.tilesOwned))
		if growing[player] then
			growing[player][index] = nil
		end
		return
	end

	if entry == nil then
		tile:SetAttribute("PlantedAt", nil)
		tile:SetAttribute("GrowSeconds", nil)
		tile:SetAttribute("State", "empty")
		tile:SetAttribute("Crop", nil)
		tile:SetAttribute("ReadyAt", nil)
		tile:SetAttribute("Hot", false)
		setCropVisual(tile, nil, false, false, nil)
		if growing[player] then
			growing[player][index] = nil
		end
		return
	end

	local readyAt = tileReadyAt(entry)
	tile:SetAttribute("PlantedAt", entry.plantedAt)
	tile:SetAttribute("GrowSeconds", entry.growSeconds)
	local ready = os.time() >= readyAt
	tile:SetAttribute("State", if ready then "ready" else "growing")
	tile:SetAttribute("Crop", entry.crop)
	tile:SetAttribute("ReadyAt", readyAt)
	tile:SetAttribute("Hot", entry.hot == true)
	setCropVisual(tile, entry.crop, ready, entry.hot == true, visualTier)
	if growing[player] then
		-- look again when it changes: first when it has sprouted and shows its tier, then when it is ripe
		local sprouts = shownAt(entry)
		growing[player][index] = if ready then nil elseif os.time() < sprouts then sprouts else readyAt
	end
end

local function refreshAll(player: Player)
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if not data or not plot then
		return
	end
	waterState[player] = waterStateOf(data)
	for index = 1, GameConfig.tilesBuilt do
		refreshTile(player, data, plot, index)
	end
end

local function canPlant(player: Player, data, cropId: string): boolean
	local crop = Crops.list[cropId]
	if not crop then
		return false
	end
	if not EconomyService.hasRank(data, crop.rank) then
		Notify.send(player, "n_rank_locked", "@rank_" .. crop.rank)
		return false
	end
	if Inventory.getSeed(data, cropId) < 1 then
		Notify.send(player, "n_no_seed", "@crop_" .. cropId)
		return false
	end
	return true
end

-- The sack is carried; a full sack must be sold or stored before the next harvest.
local function sackFull(player: Player, data): boolean
	if Produce.count(data.produce or {}) < ToolService.sackCapacity(data) then
		return false
	end
	Notify.send(player, "n_sack_full")
	return true
end

-- Hoes one slot. False when it was not tired.
local function hoeSlot(player: Player, data, plot, index: number): boolean
	if not tired(data, index) then
		return false
	end
	Tanah.gemburkan(data, index)
	OnboardingService.advance(player, "hoe")
	refreshTile(player, data, plot, index)
	return true
end

-- One plant left this slot. Says so the first time some ground gets tired, not for every slot of a big farm.
local function wear(player: Player, data, index: number)
	if FirstSession.isNew(player, data) or tired(data, index) then
		return
	end
	Tanah.catat(data, index)
	if not tired(data, index) then
		return
	end
	for other = 1, GameConfig.tilesBuilt do
		if other ~= index and ownsTile(data, other) and tired(data, other) then
			return
		end
	end
	Notify.send(player, "n_tanah_lelah")
end

local function doPlant(player: Player, data, plot, index: number, cropId: string, quality: number, quiet: boolean?)
	Inventory.takeSeed(data, cropId, 1)
	if Mesin.value(data, "hoe") then
		hoeSlot(player, data, plot, index) -- the plough goes first
	end
	local planted = roundQuality(math.clamp(quality + ToolService.plantBonus(data), 0, 1))
	local wet = isWet(player, index)
	local haus = if wet then nil else thirst(player, data, Crops.list[cropId].family)
	if wet then
		wetSlots[player][index] = nil
	end
	data.tiles[tileKey(index)] = {
		crop = cropId,
		plantedAt = os.time(),
		growSeconds = FirstSession.getGrowSeconds(player, cropId, data, nil, haus == nil),
		haus = haus,
		basah = if wet then true else nil,
		quality = planted,
		fate = RarityService.roll(planted, nil, rareChance(data, index)),
		hot = false,
		harvests = 0,
		fertilised = false,
	}
	EconomyService.sync(player)
	refreshTile(player, data, plot, index)
	if not quiet then
		Notify.send(player, "n_planted", "@crop_" .. cropId)
	end
	OnboardingService.advance(player, "hoe") -- ground that takes a seed is good ground, also with the hoe switched off
	OnboardingService.advance(player, "plant")
	QuestService.progress(player, "plant", 1, cropId)
end

-- A plant the hand lifted one tier (RarityService.lift).
type Lifted = { crop: string, from: string, to: string }

local function sayLifted(player: Player, lifted: Lifted)
	Notify.send(player, "n_tier_up", "@crop_" .. lifted.crop, "@tier_" .. lifted.from, "@tier_" .. lifted.to, lifted.to)
end

-- `quiet`: one of several plants cut in one go; only what is special about it is said.
local function revealHarvest(
	player: Player,
	cropId: string,
	tier: string,
	discovery: any?,
	quiet: boolean?,
	lifted: Lifted?
)
	if lifted and Tiers.isRare(tier) then
		sayLifted(player, lifted)
	elseif Tiers.isRare(tier) then
		-- The "wow" harvest: the client tints this toast with the tier colour.
		Notify.send(player, "n_rarity_reveal", "@crop_" .. cropId, "@tier_" .. tier, tier)
	elseif discovery and (discovery.newTier or #discovery.newTraits > 0) then
		Notify.send(player, "n_almanak_new", "@crop_" .. cropId, "@tier_" .. tier)
	elseif not quiet then
		Notify.send(player, "n_harvested", "@crop_" .. cropId)
	end
	if discovery and discovery.pageCompleted and discovery.reward and discovery.family then
		Notify.send(player, "n_almanak_page", "@almanak_page_" .. discovery.family, "@cosmetic_" .. discovery.reward)
	end
end

-- Answers with the lift when there was one that has not been told yet: a rare one is told here.
local function doHarvest(
	player: Player,
	data,
	plot,
	index: number,
	harvestQuality: number,
	destination: string?,
	quiet: boolean?
): Lifted?
	local entry = data.tiles[tileKey(index)]
	if not entry then
		return
	end
	local crop = Crops.list[entry.crop]
	if not crop then
		data.tiles[tileKey(index)] = nil
		refreshTile(player, data, plot, index)
		return
	end

	-- Planting and harvesting each set a quality; the crop's final quality is their average.
	-- `entry.quality` lives under the unsanitised dynamic `tiles` table; repair it before use.
	local plantedQuality = finiteOr(entry.quality, 0.5)
	entry.quality = plantedQuality
	local quality = (plantedQuality + harvestQuality) / 2
	local runtime = LiveConfig.getRuntime()

	-- Check seasonal risk events (PLAN §3.3)
	local risks = SeasonsConfig.risks
	if risks and not FirstSession.isProtectedHarvest(player, data) then
		-- Banjir in hujan/badai drenching palawija
		if
			(runtime.cuaca == "hujan" or runtime.cuaca == "badai")
			and crop.family == "palawija"
			and not Mesin.value(data, "noFlood") -- the sluice gate lets the water out
			and math.random() < risks.banjirChance
		then
			data.tiles[tileKey(index)] = nil
			refreshTile(player, data, plot, index)
			Notify.send(player, "n_crop_banjir", "@crop_" .. entry.crop)
			Analytics.log(player, "risk_banjir", 1)
			return
		end
		-- Hama in pancaroba
		if runtime.musim == "pancaroba" and math.random() < risks.hamaChance then
			data.tiles[tileKey(index)] = nil
			refreshTile(player, data, plot, index)
			Notify.send(player, "n_crop_hama", "@crop_" .. entry.crop)
			Analytics.log(player, "risk_hama", 1)
			return
		end
		-- Gagal panen in El Nino drought
		if
			runtime.anomali == "elNino"
			and not Mesin.value(data, "noDrought")
			and math.random() < risks.elNinoFailChance
		then
			data.tiles[tileKey(index)] = nil
			refreshTile(player, data, plot, index)
			Notify.send(player, "n_crop_gagal", "@crop_" .. entry.crop)
			Analytics.log(player, "risk_gagal", 1)
			return
		end
	end
	local traits = TraitService.roll({
		hot = entry.hot == true,
		fertilised = entry.fertilised == true,
		certified = entry.certified == true,
		weather = runtime.cuaca,
		anomaly = runtime.anomali,
	})
	-- a plant from a save older than the secret tier is rolled now
	local tier = if Tiers.exists(entry.fate) then entry.fate else RarityService.roll(plantedQuality)
	local before = tier
	local raised = RarityService.lift(tier, harvestQuality, nil, Makanan.of(player, "hoki"))
	tier = FirstSession.getHarvestTier(player, data, raised)
	-- a promised first harvest keeps its own surprise
	local lifted: Lifted? = if raised ~= before and tier == raised
		then { crop = entry.crop, from = before, to = tier }
		else nil
	Analytics.track(player, "harvest", 1, { entry.crop, tier, destination or "sack" })

	if destination == "gudang" then
		data.gudang = data.gudang or { capacity = GameConfig.gudangBaseCapacity, stacks = {} }
		data.gudang.stacks = data.gudang.stacks or {}
		Produce.add(data.gudang.stacks, entry.crop, quality, { tier = tier, traits = traits })
		StorageService.publish(player, data)
		State.touch(player, "gudang")
	else
		EconomyService.addHarvest(player, entry.crop, quality, { tier = tier, traits = traits })
	end
	local discovery = AlmanakService.record(player, entry.crop, tier, traits)

	wear(player, data, index)

	-- Kebun and perkebunan re-harvest from the same plant until it is spent.
	local harvests = finiteOr(entry.harvests, 0) + 1
	if crop.regrowSeconds and harvests < (crop.maxHarvests or 1) then
		local haus = thirst(player, data, crop.family)
		entry.harvests = harvests
		entry.plantedAt = os.time()
		entry.growSeconds = ToolService.growSeconds(crop.regrowSeconds, crop.family, data, haus == nil)
		entry.haus, entry.basah = haus, nil
		entry.quality = roundQuality(math.clamp(harvestQuality, 0, 1))
		entry.fate = RarityService.roll(entry.quality, nil, rareChance(data, index))
		entry.hot = false
		entry.fertilised = false
		entry.certified = nil
	else
		data.tiles[tileKey(index)] = nil
	end

	refreshTile(player, data, plot, index)
	checkSeedFloor(player)
	revealHarvest(player, entry.crop, tier, discovery, quiet, lifted)
	OnboardingService.advance(player, "harvest")
	QuestService.progress(player, "harvest", 1, entry.crop)
	if tier == "sultan" then
		BadgeService.award(player, "first_sultan")
	end
	return if Tiers.isRare(tier) then nil else lifted
end

local function buyTile(player: Player, data, plot, index: number)
	if index ~= data.tilesOwned + 1 or index > maxTilesFor(player) then
		return
	end
	if not EconomyService.trySpend(player, GameConfig.tilePrice(data.tilesOwned), { sku = "petak" }) then
		return
	end
	data.tilesOwned += 1
	local bed, place = PetakLayout.bedOf(index)
	if place == 1 then
		Tanah.buka(data, bed)
	end
	EconomyService.refreshRank(player) -- Juragan needs a number of slots
	refreshTile(player, data, plot, index)
	refreshTile(player, data, plot, index + 1)
	Notify.send(player, "n_tile_bought")
	checkSeedFloor(player)
end

local function isOwnedAndNear(player: Player, _data, plot, index: number): boolean
	local tile = plot.tiles[index] -- only slots that can be used have a part
	if not tile or index < 1 or index > GameConfig.tilesBuilt then
		return false
	end
	if not EconomyService.near(player, tile.Position, GameConfig.interactDistance) then
		Notify.send(player, "n_too_far")
		return false
	end
	return true
end

local finish: (Player, number, number?) -> boolean

-- Everybody else sees the hands move too (client Feel/TaniFeel): the action and a number that changes each time.
local function showWork(player: Player, action: string)
	player:SetAttribute("Tani", `{action} {math.floor(os.clock() * 100)}`)
end

-- One swing of the hoe: this slot, or the whole bed for who has the plough (the same reach as planting).
local function swingHoe(player: Player, data, plot, index: number)
	local reach = if Mesin.value(data, "plantBed") then PetakLayout.slotsOf(index) else { index }
	local done = false
	for _, other in reach do
		if ownsTile(data, other) then
			done = hoeSlot(player, data, plot, other) or done
		end
	end
	if done then
		showWork(player, "hoe")
		TenagaService.swing(player, "hoe")
	end
end

-- One can of water: this slot, planted or not yet, or the whole bed for who has the plough.
local function swingBucket(player: Player, data, plot, index: number)
	local reach = if Mesin.value(data, "plantBed") then PetakLayout.slotsOf(index) else { index }
	local done = false
	for _, other in reach do
		local entry = data.tiles[tileKey(other)]
		if not ownsTile(data, other) then
			continue
		elseif entry and entry.haus ~= nil and os.time() < tileReadyAt(entry) then
			giveWater(entry)
		elseif entry == nil and not needsHoe(data, other) and needsWater(player, data, other) then
			local wet = wetSlots[player] or {}
			wetSlots[player] = wet
			wet[other] = true
		else
			continue
		end
		refreshTile(player, data, plot, other)
		done = true
	end
	if done then
		showWork(player, "water")
		TenagaService.swing(player, "water")
	end
end

-- The hands are busy for a moment after each press (Tani.jedaTanam); worn out they do nothing.
local function mayWork(player: Player): boolean
	if TenagaService.blocked(player) then
		return false
	end
	local now = os.clock()
	if now - (plantedLast[player] or -math.huge) < Tani.jedaTanam then
		return false
	end
	plantedLast[player] = now
	return true
end

local function onTilePrompt(player: Player, plotIndex: number, index: number, action: string?)
	if not RateLimit.allow(player, "tile", 6, 6) then
		return
	end
	local data = PlayerData.get(player)
	local plot = PlotService.getPlot(plotIndex)
	if not data or not plot or plot.owner ~= player then
		return
	end
	if not isOwnedAndNear(player, data, plot, index) then
		return
	end

	local owned = data.tilesOwned
	if type(owned) ~= "number" or owned ~= owned then
		return -- damaged save: never buy or plant against an unknown tile count
	end
	if type(data.tiles) ~= "table" then
		data.tiles = {}
	end

	if not ownsTile(data, index) then
		buyTile(player, data, plot, index)
		return
	end

	if action == "hoe" or (data.tiles[tileKey(index)] == nil and needsHoe(data, index)) then
		if tired(data, index) and mayWork(player) then
			swingHoe(player, data, plot, index)
		end
		return
	end

	local entry = data.tiles[tileKey(index)]
	if entry == nil then
		if needsWater(player, data, index) then
			if mayWork(player) then
				swingBucket(player, data, plot, index)
			end
			return
		end
		local plan = Kebun.plan(data, (PetakLayout.bedOf(index)))
		local cropId = if plan and usableSeed(data, plan) then plan else selectedSeed[player] or "padi"
		if not canPlant(player, data, cropId) then
			return
		end
		if TenagaService.blocked(player) then
			return
		end
		local now = os.clock()
		if not Tani.minigameLama and now - (plantedLast[player] or -math.huge) < Tani.jedaTanam then
			return
		end
		TenagaService.working(player)
		pending[player] = { tile = index, action = "plant", cropId = cropId, startedAt = now, row = true }
		if not Tani.minigameLama then
			plantedLast[player] = now
			showWork(player, "plant")
			finish(player, Tani.mutuTanam)
			return
		end
		Remotes.Minigame_Start:FireClient(player, "plant", index, cropId)
	elseif os.time() >= tileReadyAt(entry) then
		if sackFull(player, data) then
			return
		end
		if TenagaService.blocked(player) then
			return
		end
		TenagaService.working(player)
		pending[player] = { tile = index, action = "harvest", startedAt = os.clock(), row = true }
		if not Tani.minigameLama then
			showWork(player, "harvest")
		end
		Remotes.Minigame_Start:FireClient(player, "harvest", index, entry.crop)
	elseif entry.haus ~= nil then
		if mayWork(player) then
			swingBucket(player, data, plot, index)
		end
	else
		Notify.send(player, "n_still_growing")
	end
end

-- By hand one press works one slot (Tani.satuSatu; else the whole ridge), with the right machine the whole bed (`effect`,
-- Config/Mesin): the other slots beside `index` that are ready for the same job.
local function restOfRow(data, index: number, effect: string, fits: (number) -> boolean): { number }
	local out = {}
	local bed = Mesin.value(data, effect)
	if Tani.satuSatu and not bed then
		return out
	end
	local reach = if bed then PetakLayout.slotsOf(index) else PetakLayout.rowOf(index)
	for _, other in reach do
		if other ~= index and ownsTile(data, other) and fits(other) then
			table.insert(out, other)
		end
	end
	return out
end

-- The next single slot, bought from the farm's own page (Farm/KebunService) without walking to it.
function FarmService.buyNextSlot(player: Player): boolean
	local data, plot = PlayerData.get(player), PlotService.getPlotOf(player)
	if not data or not plot or type(data.tilesOwned) ~= "number" or data.tilesOwned ~= data.tilesOwned then
		return false
	end
	local before = data.tilesOwned
	buyTile(player, data, plot, before + 1)
	return data.tilesOwned > before
end

local function plantRow(player: Player, data, plot, index: number, cropId: string, quality: number)
	local rest = restOfRow(data, index, "plantBed", function(other)
		return data.tiles[tileKey(other)] == nil and not needsHoe(data, other) and not needsWater(player, data, other)
	end)
	for _, other in rest do
		if Inventory.getSeed(data, cropId) < 1 then
			return
		end
		doPlant(player, data, plot, other, cropId, quality, true)
	end
end

local function harvestRow(player: Player, data, plot, index: number, quality: number): Lifted?
	local lifted: Lifted? = nil
	local rest = restOfRow(data, index, "harvestBed", function(other)
		local entry = data.tiles[tileKey(other)]
		return entry ~= nil and os.time() >= tileReadyAt(entry)
	end)
	for _, other in rest do
		-- the promised first harvests come one at a time, each with its own moment
		if
			FirstSession.isProtectedHarvest(player, data)
			or Produce.count(data.produce or {}) >= ToolService.sackCapacity(data)
		then
			break
		end
		lifted = doHarvest(player, data, plot, other, quality, nil, true) or lifted
	end
	return lifted
end

-- Re-validate the pending attempt, then apply it with the minigame's quality. One swing costs tenaga once, whatever it
-- reaches, and only when it worked; `score` is the minigame's, nil for Auto and for planting by one press.
function finish(player: Player, quality: number, score: number?): boolean
	local attempt = pending[player]
	if not attempt then
		return false
	end
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if not data or not plot then
		pending[player] = nil
		return false
	end
	local index = attempt.tile
	if not slotPart(plot, index) then
		pending[player] = nil
		return false
	end
	if attempt.action == "plant" then
		if data.tiles[tileKey(index)] ~= nil or needsHoe(data, index) or needsWater(player, data, index) then
			pending[player] = nil
			return false
		end
		local cropId = attempt.cropId or "padi"
		if not canPlant(player, data, cropId) then
			pending[player] = nil
			return false
		end
		pending[player] = nil
		if TenagaService.blocked(player) then
			return false
		end
		doPlant(player, data, plot, index, cropId, quality)
		if attempt.row then
			plantRow(player, data, plot, index, cropId, quality)
		end
		TenagaService.swing(player, "plant", score)
		return true
	elseif attempt.action == "harvest" then
		local entry = data.tiles[tileKey(index)]
		if not entry or os.time() < tileReadyAt(entry) then
			pending[player] = nil
			return false
		end
		pending[player] = nil
		if sackFull(player, data) or TenagaService.blocked(player) then
			return false
		end
		local lifted = doHarvest(player, data, plot, index, quality)
		if attempt.row then
			lifted = harvestRow(player, data, plot, index, quality) or lifted
		end
		if lifted then
			sayLifted(player, lifted) -- once per swing, however many went up to Bagus
		end
		TenagaService.swing(player, "harvest", score)
		return true
	end
	pending[player] = nil
	return false
end

-- Water on one empty slot without the walk and the tenaga: for the harness.
function FarmService.waterSlot(player: Player, index: number)
	local data = PlayerData.get(player)
	if data and needsWater(player, data, index) then
		local wet = wetSlots[player] or {}
		wetSlots[player] = wet
		wet[index] = true
	end
end

-- Harness/tests only: run the real plant/harvest resolution without a minigame
-- (docs/testing/HARNESS.md). The prompt path checks ownership and distance before it sets
-- `pending`; callers of this seam do the same. Everything after that is unchanged: canPlant,
-- the empty-tile check, doPlant's grow time and quality, doHarvest's sack and hooks.
function FarmService.commitAttempt(player: Player, attempt: any, quality: any): boolean
	if type(attempt) ~= "table" or type(attempt.tile) ~= "number" then
		return false
	end
	if attempt.action ~= "plant" and attempt.action ~= "harvest" then
		return false
	end
	if type(quality) ~= "number" or quality ~= quality then
		return false
	end
	pending[player] = {
		tile = attempt.tile,
		action = attempt.action,
		cropId = attempt.cropId,
		startedAt = os.clock(),
		row = attempt.row == true,
	}
	return finish(player, math.clamp(quality, 0, 1))
end

local function onComplete(player: Player, score: any)
	if not RateLimit.allow(player, "Farm_Complete", 4) then
		return
	end
	if type(score) ~= "number" or score ~= score or score == math.huge or score == -math.huge then
		return
	end
	local attempt = pending[player]
	if not attempt then
		return
	end
	local elapsed = os.clock() - attempt.startedAt
	if not Tani.minigameLama then
		-- never thrown away for its timing: a pull the server does not believe is a miss, and a miss harvests
		if attempt.action == "harvest" and elapsed <= GameConfig.minigameMaxSeconds then
			local believed = Tani.percaya(score, elapsed)
			finish(player, Tani.mutuPanen(believed, GameConfig.autoQuality, GameConfig.handLiftFull), believed)
		end
		return
	end
	if elapsed < GameConfig.minigameMinSeconds or elapsed > GameConfig.minigameMaxSeconds then
		return
	end
	score = math.clamp(score, 0, 1)
	finish(player, 0.8 + 0.5 * score, score)
end

local function onAuto(player: Player, tile: any, action: any, cropId: any)
	if not RateLimit.allow(player, "Farm_Auto", GameConfig.autoRatePerSecond) then
		return
	end
	local attempt = pending[player]
	if not attempt or attempt.tile ~= tile or attempt.action ~= action then
		return
	end
	if action == "plant" and cropId ~= nil and cropId ~= attempt.cropId then
		return
	end
	if type(tile) ~= "number" or (action ~= "plant" and action ~= "harvest") then
		return
	end
	finish(player, GameConfig.autoQuality)
end

local function onSelectSeed(player: Player, cropId: any)
	if not RateLimit.allow(player, "Farm_SelectSeed", 8) then
		return
	end
	if type(cropId) ~= "string" or not Crops.list[cropId] then
		return
	end
	selectedSeed[player] = cropId
	player:SetAttribute("SelectedSeed", cropId)
end

-- Testing (the admin panel's time skip): every growing plant of this player is `seconds` older. Returns how many.
function FarmService.skipTime(player: Player, seconds: number): number
	local data = PlayerData.get(player)
	if not data or type(data.tiles) ~= "table" or seconds ~= seconds then
		return 0
	end
	local now, moved = os.time(), 0
	for _, entry in data.tiles do
		local left = tileReadyAt(entry) - now
		if left > 0 then
			entry.plantedAt -= math.clamp(seconds, 0, left)
			moved += 1
		end
	end
	refreshAll(player)
	return moved
end

-- Cheat support (called by CheatService; FarmService still owns the growth numbers).
function FarmService.applyOplosan(player: Player, index: number): boolean
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if not data or not plot then
		return false
	end
	local entry = data.tiles[tileKey(index)]
	if not entry or entry.hot or not ownsTile(data, index) then
		return false
	end
	local now = os.time()
	local readyAt = tileReadyAt(entry)
	local remaining = readyAt - now
	if remaining <= 0 then
		return false
	end
	local shift = remaining * (Cheats.list.oplosan.growBonus or 0.4)
	entry.plantedAt -= shift
	entry.hot = true
	-- It was force-fed, so it is no longer "organic" (unfertilised).
	entry.fertilised = true
	refreshTile(player, data, plot, index)
	return true
end

-- Attacker crops speed up, victim crops slow down (GDD §4, Curi Air).
function FarmService.stealWater(attacker: Player, victim: Player): boolean
	local attackerData = PlayerData.get(attacker)
	local victimData = PlayerData.get(victim)
	local attackerPlot = PlotService.getPlotOf(attacker)
	local victimPlot = PlotService.getPlotOf(victim)
	if not attackerData or not victimData or not attackerPlot or not victimPlot then
		return false
	end
	local shift = Cheats.list.curi_air.shiftSeconds or 30
	local now = os.time()
	local function growingKeys(data): { string }
		local keys = {}
		for index, entry in data.tiles do
			if now < tileReadyAt(entry) then
				table.insert(keys, index)
			end
		end
		return keys
	end
	local attackerKeys = growingKeys(attackerData)
	local victimKeys = growingKeys(victimData)
	-- BUG-034: check both sides before moving anything; false means nothing happened.
	if #attackerKeys == 0 or #victimKeys == 0 then
		return false
	end

	for _, index in attackerKeys do
		attackerData.tiles[index].plantedAt -= shift
		refreshTile(attacker, attackerData, attackerPlot, tonumber(string.sub(index, 2)) or 0)
	end
	for _, index in victimKeys do
		victimData.tiles[index].plantedAt += shift
		refreshTile(victim, victimData, victimPlot, tonumber(string.sub(index, 2)) or 0)
	end
	return true
end

-- RaidService confiscates hot produce (GDD §4, §5.3).
function FarmService.confiscateHotTiles(player: Player): number
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if not data or not plot then
		return 0
	end
	local count = 0
	for index, entry in data.tiles do
		if entry.hot then
			data.tiles[index] = nil
			count += 1
			refreshTile(player, data, plot, tonumber(string.sub(index, 2)) or 0)
		end
	end
	return count
end

-- LahanService sold a piece of land: its beds are there to plant, and want the hoe first.
function FarmService.refreshBeds(player: Player, first: number, last: number)
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if data and plot then
		for bed = (PetakLayout.bedOf(first)), (PetakLayout.bedOf(last)) do
			Tanah.buka(data, bed)
		end
		for index = first, last do
			refreshTile(player, data, plot, index)
		end
	end
end

function FarmService.getTileEntry(player: Player, index: number): any?
	local data = PlayerData.get(player)
	if not data then
		return nil
	end
	return data.tiles[tileKey(index)]
end

-- Worker support: which tiles are ready, in stable order.
function FarmService.readyTiles(player: Player): { number }
	local data = PlayerData.get(player)
	if not data then
		return {}
	end
	local now = os.time()
	local ready = {}
	for key, entry in data.tiles do
		if Crops.list[entry.crop] and now >= tileReadyAt(entry) then
			table.insert(ready, tonumber(string.sub(key, 2)) or 0)
		end
	end
	table.sort(ready)
	return ready
end

-- What a farm hand or a machine may take: the best plants are left standing for the player's own hand for a while.
function FarmService.readyForHelp(player: Player): { number }
	local data = PlayerData.get(player)
	local out = {}
	for _, index in FarmService.readyTiles(player) do
		local entry = data.tiles[tileKey(index)]
		local left = Mesin.enabled
			and Mesin.leaveTiers[shownTier(player, data, entry) or ""]
			and os.time() < tileReadyAt(entry) + Mesin.leaveSeconds
		if not left then
			table.insert(out, index)
		end
	end
	return out
end

-- Harvest one ready tile straight into the gudang (buruh tani). No minigame, but the same
-- rarity/trait/almanak rules; the caller already checked the gudang has room.
function FarmService.harvestToStorage(player: Player, index: number, quiet: boolean?): boolean
	if type(index) ~= "number" then
		return false
	end
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if not data or not plot or not plot.tiles[index] then
		return false
	end
	local entry = data.tiles[tileKey(index)]
	-- Hot (oplosan) crops stay on the tile: raids do not search the gudang (BUG-040).
	if not entry or not Crops.list[entry.crop] or entry.hot then
		return false
	end
	if os.time() < tileReadyAt(entry) then
		return false
	end
	if StorageService.used(data) >= StorageService.capacity(player, data) then
		return false
	end
	doHarvest(player, data, plot, index, GameConfig.autoQuality, "gudang", quiet)
	return true
end

-- Seeds the empty slots ask for: the plan of their bed, else the selected seed.
function FarmService.wantedSeeds(player: Player, data): { [string]: number }
	local wanted = {}
	for index = 1, GameConfig.tilesBuilt do
		if ownsTile(data, index) and data.tiles[tileKey(index)] == nil then
			local cropId = Kebun.plan(data, (PetakLayout.bedOf(index))) or FarmService.selectedSeed(player)
			wanted[cropId] = (wanted[cropId] or 0) + 1
		end
	end
	return wanted
end

-- The tractor (Config/Mesin): plants up to `limit` empty slots with the selected seed, falling back to whatever the
-- player still has. Returns how many it planted.
function FarmService.plantAuto(player: Player, limit: number): number
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if not data or not plot or type(data.tiles) ~= "table" then
		return 0
	end
	local planted = 0
	for index = 1, GameConfig.tilesBuilt do
		if planted >= limit then
			break
		end
		if ownsTile(data, index) and data.tiles[tileKey(index)] == nil and not needsHoe(data, index) then
			-- a bed with a plan waits for its own seed; the others take what there is
			local plan = Kebun.plan(data, (PetakLayout.bedOf(index)))
			local cropId = if plan
				then (if usableSeed(data, plan) then plan else nil)
				else FarmService.seedToPlant(player, data)
			if cropId then
				doPlant(player, data, plot, index, cropId, GameConfig.autoQuality, true)
				planted += 1
			end
		end
	end
	return planted
end

-- The farm hand with the hoe: up to `limit` wild or tired slots. Returns how many he did.
function FarmService.hoeAuto(player: Player, limit: number): number
	local data = PlayerData.get(player)
	local plot = PlotService.getPlotOf(player)
	if not data or not plot then
		return 0
	end
	local done = 0
	for index = 1, GameConfig.tilesBuilt do
		if done >= limit then
			break
		end
		if ownsTile(data, index) and hoeSlot(player, data, plot, index) then
			done += 1
		end
	end
	return done
end

-- The seed a machine uses next: the selected one, else the dearest one in the bag.
function FarmService.seedToPlant(player: Player, data): string?
	local function usable(cropId: string): boolean
		return usableSeed(data, cropId)
	end
	local selected = selectedSeed[player] or "padi"
	if usable(selected) then
		return selected
	end
	for position = #Crops.order, 1, -1 do
		if usable(Crops.order[position]) then
			return Crops.order[position]
		end
	end
	return nil
end

function FarmService.seedCount(data, cropId: string): number
	return Inventory.getSeed(data, cropId)
end

function FarmService.selectedSeed(player: Player): string
	return selectedSeed[player] or "padi"
end

function FarmService.emptySlots(data): number
	local empty = 0
	for index = 1, GameConfig.tilesBuilt do
		if ownsTile(data, index) and data.tiles[tileKey(index)] == nil then
			empty += 1
		end
	end
	return empty
end

function FarmService.refresh(player: Player)
	refreshAll(player)
end

-- A plant has just shown what it is. The best ones are news for the whole village: something to walk over and look at.
local function announce(player: Player, cropId: string, tier: string?)
	if tier == "sultan" then
		Notify.broadcast("n_fate_sultan", player.DisplayName or player.Name, "@crop_" .. cropId)
	elseif tier == "langka" then
		Notify.send(player, "n_fate_langka", "@crop_" .. cropId)
	end
end

-- One pass of the once-a-second loop: ripen due tiles, and catch a player who has just gone broke.
function FarmService.tick()
	local now = os.time()
	for player, tiles in growing do
		local data = PlayerData.get(player)
		local plot = PlotService.getPlotOf(player)
		if data and plot then
			for index, readyAt in tiles do
				if now >= readyAt then
					refreshTile(player, data, plot, index)
					local entry = data.tiles[tileKey(index)]
					if entry and now < tileReadyAt(entry) then
						announce(player, entry.crop, shownTier(player, data, entry))
					end
				end
			end
			if waterState[player] ~= waterStateOf(data) then
				refreshAll(player)
			end
			checkSeedFloor(player)
		end
	end
end

-- Exposed for tests; the game calls it from join, harvest, tile purchase and tick.
function FarmService.checkSeedFloor(player: Player): boolean
	return checkSeedFloor(player)
end

local function onLoaded(player: Player, data)
	local plot = PlotService.claim(player)
	if not plot then
		player:Kick("Server penuh. / Server is full.")
		return
	end
	if data.tanahAwal ~= true then
		data.tanahAwal = true
		Tanah.buka(data, 1) -- a newcomer starts with one wild bed, and hoes it
	end
	growing[player] = {}
	selectedSeed[player] = "padi"
	player:SetAttribute("SelectedSeed", "padi")
	player:SetAttribute("PlotIndex", plot.index)
	refreshAll(player)
	checkSeedFloor(player)

	local function onCharacter(_character: Model)
		task.wait(0.2) -- let the character finish spawning before moving it
		if LobbyArrival.arrive(player) then
			return -- in the lobby; the ojek there goes to the land
		end
		PlotService.teleportToPlot(player)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
	Notify.send(player, "n_welcome")
end

function FarmService.start()
	Remotes.Farm_SelectSeed.OnServerEvent:Connect(onSelectSeed)
	Remotes.Farm_Complete.OnServerEvent:Connect(onComplete)
	Remotes.Farm_Auto.OnServerEvent:Connect(onAuto)
	PlotService.onTilePrompt(onTilePrompt)
	PlayerData.onLoaded(onLoaded)

	-- Flip "growing" tiles to "ready" when their time comes (once per second, cheap).
	task.spawn(function()
		while true do
			task.wait(1)
			FarmService.tick()
		end
	end)
end

Players.PlayerRemoving:Connect(function(player)
	selectedSeed[player] = nil
	pending[player] = nil
	plantedLast[player] = nil
	growing[player] = nil
	waterState[player] = nil
	wetSlots[player] = nil
end)

return FarmService
