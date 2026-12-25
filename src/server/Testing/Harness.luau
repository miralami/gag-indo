-- Harness: test-only server hooks for the Studio playtest driver (MASTER_PLAN §3, task 0.3).
--
-- Why this exists: the 2026-11-13 Studio run could not trigger ProximityPrompts through the
-- bridge, so plant/harvest/sell/buy could not be driven at all. Every loop action is a server
-- call here instead, so the driver needs no key input. See docs/testing/HARNESS.md.
--
-- Gate: every hook needs RunService:IsStudio() AND the in-memory flag (only a Studio admin can
-- open it, same allowlist as AdminService) AND Admins.isAdmin. A published server fails the
-- Studio test, so the harness can never run there. Rate limited like every other remote.
--
-- It mints nothing: plant and harvest run FarmService.commitAttempt (the real resolver), sell
-- and buy are the real service calls, and saves still go through PlayerData.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Crops = require(Shared.Config.Crops)
local GameConfig = require(Shared.Config.Game)
local Lahan = require(Shared.Config.Lahan)
local Remotes = require(Shared.Remotes)
local Inventory = require(Shared.Inventory)
local Produce = require(Shared.Produce)
local Tiers = require(Shared.Config.Tiers)

local PlayerData = require(script.Parent.Parent.Data.PlayerData)
local RateLimit = require(script.Parent.Parent.Net.RateLimit)
local Admins = require(script.Parent.Parent.Live.Admins)
local EconomyService = require(script.Parent.Parent.Economy.EconomyService)
local ShopService = require(script.Parent.Parent.Economy.ShopService)
local FarmService = require(script.Parent.Parent.Farm.FarmService)
local StorageService = require(script.Parent.Parent.Farm.StorageService)
local PlotService = require(script.Parent.Parent.Farm.PlotService)
local QuestService = require(script.Parent.Parent.Progression.QuestService)
local OnboardingService = require(script.Parent.Parent.Progression.OnboardingService)
local Village = require(script.Parent.Parent.World.Village)
local RaidService = require(script.Parent.Parent.Law.RaidService)
local Gate = require(script.Parent.Gate)
local DebtCollector = require(script.Parent.Parent.Economy.DebtCollector)
local RaidTrigger = require(script.Parent.RaidTrigger)

local Harness = {}

local RATE = 4 -- hooks per second per player, same shape as AdminService

local function reply(player: Player, payload: any)
	Remotes.Harness_Result:FireClient(player, payload)
end

local function fail(player: Player, message: string)
	reply(player, { ok = false, message = message })
end

-- Everything the driver may read back, in one table.
local function snapshot(player: Player): any?
	local data = PlayerData.get(player)
	if not data then
		return nil
	end
	local seeds = {}
	for _, cropId in Crops.order do
		seeds[cropId] = Inventory.getSeed(data, cropId)
	end
	local tiles = {}
	for index = 1, GameConfig.tilesBuilt do
		local entry = data.tiles["t" .. index]
		if entry then
			tiles[index] = {
				crop = entry.crop,
				ready = os.time() >= entry.plantedAt + entry.growSeconds,
				hot = entry.hot == true,
			}
		end
	end
	local tasks = {}
	for taskId, task in (data.quests and data.quests.tasks) or {} do
		tasks[taskId] = { progress = task.progress or 0, target = task.target or 1, done = task.done == true }
	end
	local plot = PlotService.getPlotOf(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local step = OnboardingService.current(data)

	return {
		name = player.Name,
		userId = player.UserId,
		cash = data.cash,
		lifetimeEarned = data.lifetimeEarned,
		rank = data.rank,
		seeds = seeds,
		tilesOwned = data.tilesOwned,
		tiles = tiles,
		sack = Produce.count(data.produce or {}),
		gudang = StorageService.used(data),
		plotIndex = plot and plot.index,
		tutorialStep = data.tutorial and data.tutorial.step,
		tutorialId = step and step.id,
		quests = tasks,
		shop = ShopService.stock(player),
		position = root and root.Position,
	}
end

-- Move the character so the real distance checks pass (Pasar, gudang, plot).
local function moveTo(player: Player, position: Vector3): boolean
	local character = player.Character
	if not character then
		return false
	end
	character:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0)))
	return true
end

-- One by one, or with bought land (Config/Lahan), like FarmService.
local function owns(data, index: number): boolean
	return index <= data.tilesOwned or Lahan.owns(data.landOwned, index)
end

local function firstEmptyTile(data): number?
	for index = 1, data.tilesOwned do
		if data.tiles["t" .. index] == nil then
			return index
		end
	end
	return nil
end

-- The decision is FarmService's (commitAttempt -> finish -> canPlant/doPlant). These two
-- helpers only explain a refusal after the fact; they never change state.
local function plantRefusal(data, index: number, cropId: string): string
	local crop = Crops.list[cropId]
	if not crop then
		return "unknown crop"
	end
	if not owns(data, index) then
		return `tile {index} is not owned`
	end
	if data.tiles["t" .. index] ~= nil then
		return `tile {index} is not empty`
	end
	if not EconomyService.hasRank(data, crop.rank) then
		return `rank locked: needs {crop.rank}`
	end
	if Inventory.getSeed(data, cropId) < 1 then
		return `no {cropId} seed`
	end
	return "plant refused"
end

local function plant(player: Player, value: any): (any?, string?)
	local data = PlayerData.get(player)
	if not data then
		return nil, "no save data yet"
	end
	local cropId = if type(value) == "table" and type(value.cropId) == "string" then value.cropId else "padi"
	if not Crops.list[cropId] then
		return nil, "unknown crop"
	end
	local index = if type(value) == "table" then tonumber(value.tile) else nil
	index = index or firstEmptyTile(data)
	if not index then
		return nil, "no empty owned tile"
	end
	-- The prompt path checks ownership before it opens an attempt; do the same.
	if index < 1 or not owns(data, index) then
		return nil, `tile {index} is not owned`
	end

	FarmService.hoeAuto(player, GameConfig.startTiles) -- wild ground takes no seed
	FarmService.waterSlot(player, index) -- nor does dry soil
	local planted = FarmService.commitAttempt(
		player,
		{ tile = index, action = "plant", cropId = cropId },
		GameConfig.autoQuality
	)
	if not planted then
		return nil, plantRefusal(data, index, cropId)
	end
	return snapshot(player)
end

-- The same seam covers harvest: finish re-checks the tile and runs the real doHarvest into
-- the sack, with the same rarity, traits, almanak, onboarding and quest hooks.
local function harvest(player: Player, value: any): (any?, string?)
	local data = PlayerData.get(player)
	if not data then
		return nil, "no save data yet"
	end
	local index = if type(value) == "table" then tonumber(value.tile) else nil
	index = index or FarmService.readyTiles(player)[1]
	if not index then
		return nil, "no ready tile"
	end
	if not owns(data, index) then
		return nil, `tile {index} is not owned`
	end

	local harvested = FarmService.commitAttempt(player, { tile = index, action = "harvest" }, GameConfig.autoQuality)
	if not harvested then
		return nil, `harvest refused on tile {index} (empty, still growing, or the sack is full)`
	end
	return snapshot(player)
end

local function sell(player: Player, value: any): (any?, string?)
	local channel = if type(value) == "table" and value.channel == "gelap" then "gelap" else "pasar"
	local data = PlayerData.get(player)
	if not data then
		return nil, "no save data yet"
	end
	if Produce.count(data.produce or {}) <= 0 then
		return nil, "sack is empty"
	end
	if not moveTo(player, Village.getPosition(channel)) then
		return nil, "no character to move"
	end
	EconomyService.sellAll(player, channel)
	return snapshot(player)
end

local function buy(player: Player, value: any): (any?, string?)
	if type(value) ~= "table" or type(value.cropId) ~= "string" then
		return nil, "need { cropId, amount }"
	end
	local amount = tonumber(value.amount) or 1
	if not ShopService.buy(player, value.cropId, amount) then
		return nil, `shop refused {value.cropId} x{amount} (stock, rank or cash)`
	end
	return snapshot(player)
end

local function quest(player: Player, value: any): (any?, string?)
	local taskId = if type(value) == "table" then value.taskId else nil
	if type(taskId) == "string" then
		if not QuestService.claimTask(player, taskId) then
			return nil, `task {taskId} is not claimable`
		end
	elseif not QuestService.claimDaily(player) then
		return nil, "daily reward already claimed"
	end
	return snapshot(player)
end

-- Screenshot staging: stand somewhere worth looking at.
local function goto(player: Player, value: any): (any?, string?)
	local name = if type(value) == "table" then value.name else nil
	local position: Vector3?
	if name == "plot" or name == "tile" then
		local plot = PlotService.getPlotOf(player)
		if not plot then
			return nil, "no plot yet"
		end
		if name == "plot" then
			position = plot.spawnCFrame.Position
		else
			local index = if type(value) == "table" then tonumber(value.tile) else nil
			local tile = plot.tiles[index or 1]
			position = tile and (tile.Position + Vector3.new(0, 3, 8))
		end
	elseif type(name) == "string" and Village.positions[name] then
		position = Village.getPosition(name)
	end
	if not position then
		return nil, "unknown place (plot, tile, pasar, gelap, pakrt, polisi, ronda, warung)"
	end
	if not moveTo(player, position) then
		return nil, "no character to move"
	end
	return snapshot(player)
end

-- Make every growing crop ready now, so the driver never waits out a grow timer.
local function ready(player: Player): (any?, string?)
	local data = PlayerData.get(player)
	if not data then
		return nil, "no save data yet"
	end
	local now = os.time()
	local shifted = 0
	for _, entry in data.tiles do
		if now < entry.plantedAt + entry.growSeconds then
			entry.plantedAt = now - entry.growSeconds
			shifted += 1
		end
	end
	FarmService.refresh(player)
	local state = snapshot(player)
	if state then
		state.shifted = shifted
	end
	return state
end

-- Save now and report, so persistence evidence does not depend on the driver leaving cleanly.
local function save(player: Player): (any?, string?)
	local profile = PlayerData.getProfile(player)
	if not profile then
		return nil, "no profile"
	end
	local ok = pcall(function()
		profile:Save()
	end)
	if not ok then
		return nil, "save failed (API services off?)"
	end
	return snapshot(player)
end

-- Jump to a later hour of the tycoon (D33): { rank, slots, cash, mesin = { line = tierId } }, everything optional. It
-- writes the save, so use it on a fresh store (`FreshSaveStore`, STATUS.md).
local function farm(player: Player, value: any): (any?, string?)
	local data = PlayerData.get(player)
	if not data or type(value) ~= "table" then
		return nil, "farm needs a table and a loaded save"
	end
	local Mesin = require(Shared.Config.Mesin)
	if GameConfig.rankIndex[value.rank] then
		data.rank = value.rank
		data.lifetimeEarned = math.max(data.lifetimeEarned, (GameConfig.rankRequirements[value.rank] or data).lifetimeEarned)
		data.tutorial.step = 99 -- the guided first minutes are over
		data.stats.harvests = math.max(tonumber(data.stats.harvests) or 0, 9)
	end
	if type(value.slots) == "number" then
		data.tilesOwned = math.clamp(math.floor(value.slots), GameConfig.startTiles, GameConfig.maxTiles)
	end
	if type(value.cash) == "number" then
		data.cash = math.clamp(math.floor(value.cash), 0, EconomyService.MAX_CASH)
	end
	for lineId, tierId in if type(value.mesin) == "table" then value.mesin else {} do
		if Mesin.level(lineId, tierId) > 0 then
			data.mesin.owned[lineId] = tierId
		end
	end
	EconomyService.refreshRank(player)
	FarmService.refresh(player)
	require(script.Parent.Parent.Farm.MesinService).publish(player, data)
	return snapshot(player)
end

-- What a growing plant will turn out to be: { tile, tier }.
local function fate(player: Player, value: any): (any?, string?)
	local entry = type(value) == "table" and type(value.tile) == "number" and FarmService.getTileEntry(player, value.tile)
	if not entry or not Tiers.exists(value.tier) then
		return nil, "fate needs { tile, tier } of a planted tile"
	end
	entry.fate = value.tier
	FarmService.refresh(player)
	return { tile = value.tile, tier = value.tier }
end

local handlers = {
	farm = farm,
	fate = fate,
	-- One pass of the machines now; answers what each did.
	mesin = function(player)
		return require(script.Parent.Parent.Farm.MesinService).step(player)
	end,
	-- The guard comes to this player's yard next, without his rest.
	-- the debt collector comes, or goes when he is there
	penagih = function(player)
		if DebtCollector.isWaiting(player) then
			DebtCollector.dismiss(player)
		else
			DebtCollector.summon(player)
		end
		return { action = "penagih", waiting = DebtCollector.isWaiting(player) }
	end,
	hansip = function(player)
		require(script.Parent.Parent.Law.PatroliService).call(player)
		return { called = true }
	end,
	status = function(player)
		return snapshot(player)
	end,
	-- Studio-only force-raid hook: starts a raid immediately so the cutscene/camera/choice
	-- window can be observed in a playtest without waiting ~5:30. Already behind enabled()
	-- (Studio + in-memory flag + admin); the explicit RaidTrigger gate is defense in depth.
	raid = function(player, value)
		if not RaidTrigger.allowed({
			studio = RunService:IsStudio(),
			flag = Gate.isOpen(),
			admin = Admins.isAdmin(player.UserId),
		}) then
			return nil, "raid trigger refused: a Studio admin must enable the harness"
		end
		-- `force` clears the cooldown only for the duration of RaidService.start and restores the
		-- saved value afterwards, so repeated test triggers never write `raidSafeUntil = 0` into real
		-- save data. `viral` bypasses the cooldown inside RaidService.start anyway. Both are test-only.
		local isViral = RaidTrigger.viral(value)
		if RaidTrigger.force(value) then
			RaidTrigger.withTemporaryCooldown(PlayerData.get(player), function()
				RaidService.start(player, isViral)
			end)
		else
			RaidService.start(player, isViral)
		end
		return {
			action = "raid",
			state = RaidService.getState(player),
			inRaid = player:GetAttribute("InRaid") == true,
		}
	end,
	raidState = function(player)
		return {
			action = "raidState",
			state = RaidService.getState(player),
			inRaid = player:GetAttribute("InRaid") == true,
			busy = RaidService.isBusy(player),
		}
	end,
	plant = plant,
	harvest = harvest,
	sell = sell,
	buy = buy,
	quest = quest,
	goto = goto,
	ready = ready,
	save = save,
}

local function enabled(player: Player): boolean
	return Gate.canCall({ studio = RunService:IsStudio(), admin = Admins.isAdmin(player.UserId) })
end

local function onCommand(player: Player, payload: any)
	if type(payload) ~= "table" or type(payload.action) ~= "string" then
		return
	end
	if not RateLimit.allow(player, "Harness_Command", RATE) then
		return
	end

	-- Opening the gate is its own guard: Studio + admin, no flag needed yet.
	if payload.action == "enable" then
		local ok = Gate.enable({ studio = RunService:IsStudio(), admin = Admins.isAdmin(player.UserId) })
		reply(player, {
			ok = ok,
			message = if ok then "Harness on." else "Refused: a Studio admin must enable it.",
		})
		return
	end
	if payload.action == "disable" then
		Gate.close()
		reply(player, { ok = true, message = "Harness off." })
		return
	end

	if not enabled(player) then
		fail(player, "Harness is off. Enable it from a Studio admin first.")
		return
	end
	local handler = handlers[payload.action]
	if not handler then
		fail(player, `Unknown action "{payload.action}".`)
		return
	end
	local result, err = handler(player, payload.value)
	if result then
		reply(player, { ok = true, data = result })
	else
		fail(player, err or "refused")
	end
end

-- Server-side driver seam for the Q5 multi-client run (WORK_QUEUE item 22). The Studio driver
-- calls this instead of firing the client RemoteEvent: the same gated handlers and the same real
-- services run, with no client key input. It is still gated (Studio + flag + admin), so a
-- published server cannot use it. This is the only new surface; `snapshot` and `handlers` stay
-- private.
function Harness.dispatch(player: Player, action: string, value: any): (any?, string?)
	if not enabled(player) then
		return nil, "harness driver refused: a Studio admin must enable it first"
	end
	local handler = handlers[action]
	if not handler then
		return nil, `Unknown action "{action}".`
	end
	return handler(player, value)
end

function Harness.start()
	Remotes.Harness_Command.OnServerEvent:Connect(onCommand)
	Players.PlayerRemoving:Connect(function(_player)
		-- one player's flag never leaks to the next session
		Gate.close()
	end)
end

return Harness
