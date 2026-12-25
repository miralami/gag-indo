-- PlayerData: the ONLY owner of player profiles (TECH.md §4).
-- Other services read/write `PlayerData.get(player)` but never load or release profiles.
--
-- Schema history:
--   v1  one harvest sack per crop (clean + hot quality folded together)
--   v2  clean and hot (oplosan) quality split apart
--   v3  v2 PLAN §7.1 foundation: produce as stacks keyed by crop + tier + trait,
--       generic items[itemId] = count, plus tools/gudang/debt/quests/almanak/story and
--       reserved housing/prestige fields so v2.1-v2.3 need no migration.
--   v4  the drying floor: jemuran = { stacks, sun }.
--   v5  land bought behind the yard: landOwned = number of pieces (Config/Lahan).
--   v6  a tile became one plant: tilesOwned counts slots (D31).
--   v7  the farm as a tycoon (D33): mesin = machines, pesanan = the order board, a farm hand per job.
--   v8  the stalls of the Pasar and the pond: lapak = what was sold to whom today, mancing = what was ever caught.
--   v9  garasi = own vehicles with their parts and the load; whoever had hired the pickup driver now owns that pickup.
--   v10 kebun = what grows on which bed (the plan) and the goods the player has locked.
--   v11 equipped = one thing worn per slot of the body, was a single `cosmetic`.
--   v12 tenaga = how much strength is left, whether the player is worn out, and when that was (Config/Tenaga).
--   v13 tanah = harvests per ridge since it was hoed (Config/Tanah), and a farm hand who hoes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ProfileStore = require(script.Parent.Parent.Packages.ProfileStore)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Cosmetics = require(Shared.Config.Cosmetics)
local GameConfig = require(Shared.Config.Game)
local Law = require(Shared.Config.Law)
local Produce = require(Shared.Produce)
local Tenaga = require(Shared.Config.Tenaga)
local SaveSanitize = require(script.Parent.SaveSanitize)

local CURRENT_VERSION = 13
local LOAD_TIMEOUT = 30 -- seconds; we supply Cancel, which disables ProfileStore's own timeout

-- Studio writes go to a separate store so tests never touch live data.
-- (If Studio API access is off, ProfileStore falls back to a mock store and prints a notice.)
-- The name deliberately stays PlayerData_v1: saves are migrated in place, never dropped.
-- Studio only: set the string attribute `FreshSaveStore` on ServerStorage before Play to get an empty
-- store (a new player's first ten minutes) without touching the tester's own save.
local function storeName(isStudio: boolean, freshSuffix: any): string
	if not isStudio then
		return "PlayerData_v1"
	end
	if type(freshSuffix) == "string" and freshSuffix ~= "" then
		return "PlayerData_v1_Studio_" .. freshSuffix
	end
	return "PlayerData_v1_Studio"
end

local function startingItems(): { [string]: number }
	local items = { amplopPremium = 0, jaminanKilat = 0 }
	for cropId, count in GameConfig.startSeeds do
		items["seed_" .. cropId] = count
	end
	return items
end

local TEMPLATE = {
	version = CURRENT_VERSION,
	cash = GameConfig.startCash,
	lifetimeEarned = 0,
	tilesOwned = GameConfig.startTiles,
	landOwned = 0,
	-- STRING keys only: ["t1"] = { crop, plantedAt, growSeconds, quality, hot }. Empty tile = key absent.
	tiles = {},
	-- Produce stacks, see shared/Produce.luau: ["padi|biasa|"] = { crop, tier, traits, count, qualitySum }
	produce = {},
	-- Generic bag: consumables (amplopPremium) and seeds (seed_padi).
	items = startingItems(),
	-- Permanent tools bought with cash.
	tools = {},
	-- Toko Bibit shelves (v2 PLAN §3.4): deterministic per restock cycle, per player.
	shop = { cycle = 0, restockAt = 0, musim = "", stock = {} },
	-- Hired buruh tani (v2 PLAN §3.4): unix time the shift ends, one per job (Config/Worker).
	worker = { hiredUntil = 0, tanamUntil = 0, angkutUntil = 0, bajakUntil = 0 },
	gudang = { capacity = GameConfig.gudangBaseCapacity, stacks = {} },
	-- Drying floor (Config/Jemuran): produce stacks and the seconds of sun they have had.
	jemuran = { stacks = {}, sun = 0 },
	-- Machines (Config/Mesin): the tier owned in each line, and the lines switched off.
	mesin = { owned = {}, off = {} },
	-- Order board (Config/Pesanan): open orders and when the next one comes.
	pesanan = { list = {}, nextAt = 0, serial = 0 },
	-- Stalls (Config/Lapak): the market day and how much each stall took or gave on it.
	lapak = { day = 0, sold = {} },
	-- Fishing (Config/Mancing): how often each thing was caught. The fish themselves are items.
	mancing = { caught = {} },
	-- Garage (Config/Garasi): owned vehicles by id, the one in use, and the produce stacks on it.
	garasi = { punya = {}, pakai = "", muatan = {} },
	-- Running the farm (Config/Kebun): crop by bed ("b3" = "cabai"), and produce keys that are never sold by mistake.
	kebun = { rencana = {}, kunci = {} },
	-- Strength (Config/Tenaga): how much is left, worn out or not, and the unix time of that.
	tenaga = { isi = Tenaga.max("gurem"), capek = false, saat = 0 },
	-- Tired ground (Config/Tanah): ["b3"] = { ["2"] = plants harvested on that ridge }. Key absent = freshly hoed.
	tanah = {},
	-- false until FarmService has given a newcomer their one wild bed. Not in `tanah`: Reconcile would fill it in again.
	tanahAwal = false,
	debt = { active = false, principal = 0, owed = 0, takenAt = 0, dueAt = 0 },
	quests = { daily = {}, loginStreak = 0, lastLoginDay = 0 },
	almanak = {},
	story = { chapter = 0, flags = {} },
	-- Guided first session (v2 PLAN §3.1): next step index and the steps already done.
	tutorial = { step = 1, done = {} },
	-- Reserved for later releases (v2.2 housing, v3 prestige): never migrate for these.
	housing = {},
	prestige = { level = 0 },
	sus = 0,
	namaBaik = Law.namaBaikStart,
	rank = "gurem",
	timesElected = 0,
	cooldowns = {},
	cosmetics = {},
	-- What is worn, one thing per slot of the body (Config/Cosmetics).
	equipped = { kepala = "", muka = "", badan = "", pinggang = "" },
	stats = { raids = 0, reportsMade = 0, timesReported = 0, cheats = 0 },
	receipts = {},
}

local freshSuffix = if RunService:IsStudio()
	then game:GetService("ServerStorage"):GetAttribute("FreshSaveStore")
	else nil
local store = ProfileStore.New(storeName(RunService:IsStudio(), freshSuffix), TEMPLATE)

local PlayerData = {}
PlayerData.storeName = storeName

local profiles: { [Player]: any } = {}
local loadedCallbacks: { (Player, any) -> () } = {}
local beforeReleaseCallbacks: { (Player, any) -> () } = {}

local function count(value: any): number
	local n = tonumber(value) or 0
	if n ~= n or n < 0 then
		return 0
	end
	return math.floor(n)
end

-- `migrate` runs before `SaveSanitize`. A partial/interrupted write can leave a legacy sack
-- field as a string, table, NaN or inf; coerce to a finite number (0 fallback) so the v2-split
-- comparisons and arithmetic below never throw before sanitize can repair the save.
local function finiteNumber(value: any): number
	local n = tonumber(value)
	if n == nil or n ~= n or n == math.huge or n == -math.huge then
		return 0
	end
	return n
end

-- v1/v2 harvest sack -> v3 produce stacks.
-- v2 keeps clean and hot quality apart; v1 folded them together, so run the v2 split first.
local function migrateProduce(data): { [string]: any }
	local produce = {}
	local old = if type(data.harvest) == "table" then data.harvest else {}
	for cropId, sack in old do
		if type(cropId) == "string" and type(sack) == "table" then
			local totalCount = count(sack.count)
			local hotCount = math.min(count(sack.hotCount), totalCount)
			local cleanCount = totalCount - hotCount
			local cleanQuality = tonumber(sack.qualitySum) or 0
			local hotQuality = tonumber(sack.hotQualitySum) or 0

			if cleanCount > 0 then
				produce[Produce.key(cropId, "biasa", {})] = {
					crop = cropId,
					tier = "biasa",
					traits = {},
					count = cleanCount,
					qualitySum = cleanQuality,
				}
			end
			if hotCount > 0 then
				produce[Produce.key(cropId, "biasa", { "oplosan" })] = {
					crop = cropId,
					tier = "biasa",
					traits = { "oplosan" },
					count = hotCount,
					qualitySum = hotQuality,
				}
			end
		end
	end
	return produce
end

-- v2 `inventory` + `seeds` -> v3 generic `items`.
-- ProfileStore:Reconcile() adds the v3 TEMPLATE defaults (including `items`) to an old
-- profile before this runs, so the old counts are the only truth here: build the bag from
-- `inventory` + `seeds` and ignore the reconciled defaults, or every veteran would get a
-- free stack of starting seeds.
local function migrateItems(data): { [string]: number }
	local items = { amplopPremium = 0, jaminanKilat = 0 }
	for itemId, amount in (if type(data.inventory) == "table" then data.inventory else {}) do
		if type(itemId) == "string" then
			items[itemId] = (tonumber(items[itemId]) or 0) + count(amount)
		end
	end
	for cropId, amount in (if type(data.seeds) == "table" then data.seeds else {}) do
		if type(cropId) == "string" then
			local itemId = "seed_" .. cropId
			items[itemId] = (tonumber(items[itemId]) or 0) + count(amount)
		end
	end
	return items
end

-- Schema migrations. Add a branch each time CURRENT_VERSION goes up.
local function migrate(data)
	if type(data.version) ~= "number" then
		data.version = 1
	end
	if data.version < 2 then
		-- v2 split the sack into normal and "hot" (oplosan) produce so the market can
		-- refuse the hot stuff while the black market buys it.
		for _, sack in data.harvest or {} do
			if type(sack) == "table" then
				local hot = finiteNumber(sack.hotCount)
				local total = finiteNumber(sack.count)
				local qualitySum = finiteNumber(sack.qualitySum)
				local hotQualitySum = finiteNumber(sack.hotQualitySum)
				sack.hotQualitySum = hotQualitySum
				-- Older saves folded hot quality into qualitySum; move the average over.
				if hot > 0 and hotQualitySum == 0 and total > 0 then
					local moved = (qualitySum / total) * hot
					sack.hotQualitySum = moved
					sack.qualitySum = qualitySum - moved
				end
			end
		end
		data.version = 2
	end
	if data.version < 3 then
		-- v3 foundation (v2 PLAN §7.1).
		data.produce = migrateProduce(data)
		data.harvest = nil
		data.items = migrateItems(data)
		data.inventory = nil
		data.seeds = nil

		if type(data.tools) ~= "table" then
			data.tools = {}
		end
		if type(data.shop) ~= "table" then
			data.shop = { cycle = 0, restockAt = 0, musim = "", stock = {} }
		end
		if type(data.worker) ~= "table" then
			data.worker = { hiredUntil = 0 }
		end
		if type(data.gudang) ~= "table" then
			data.gudang = { capacity = GameConfig.gudangBaseCapacity, stacks = {} }
		end
		data.gudang.capacity = tonumber(data.gudang.capacity) or GameConfig.gudangBaseCapacity
		if type(data.gudang.stacks) ~= "table" then
			data.gudang.stacks = {}
		end
		if type(data.debt) ~= "table" then
			data.debt = { active = false, principal = 0, owed = 0, takenAt = 0, dueAt = 0 }
		end
		if type(data.quests) ~= "table" then
			data.quests = { daily = {}, loginStreak = 0, lastLoginDay = 0 }
		end
		if type(data.almanak) ~= "table" then
			data.almanak = {}
		end
		if type(data.story) ~= "table" then
			data.story = { chapter = 0, flags = {} }
		end
		if type(data.tutorial) ~= "table" then
			data.tutorial = { step = 1, done = {} }
		end
		if type(data.tutorial.done) ~= "table" then
			data.tutorial.done = {}
		end
		if type(data.housing) ~= "table" then
			data.housing = {}
		end
		if type(data.prestige) ~= "table" then
			data.prestige = { level = 0 }
		end

		data.version = 3
	end
	if data.version < 4 then
		-- v4 adds the drying floor; nothing older is changed.
		if type(data.jemuran) ~= "table" then
			data.jemuran = { stacks = {}, sun = 0 }
		end
		data.version = 4
	end
	if data.version < 5 then
		-- v5 adds the land behind the yard; nobody could buy any before.
		if type(data.landOwned) ~= "number" then
			data.landOwned = 0
		end
		data.version = 5
	end
	if data.version < 6 then
		-- v6: one bed of 6 x 6 studs became one plant. Who bought beds keeps their worth: six slots for each, on top of
		-- the new start. Crops keep their number; those on ground that is no longer theirs go.
		local old = finiteNumber(data.tilesOwned)
		data.tilesOwned = 8 + math.clamp(math.floor(old) - 6, 0, 10) * 6
		if type(data.tiles) == "table" then
			for key in data.tiles do
				local index = tonumber(string.match(tostring(key), "^t(%d+)$"))
				if index and index > data.tilesOwned then
					data.tiles[key] = nil
				end
			end
		end
		data.version = 6
	end
	if data.version < 7 then
		-- v7 adds machines and the order board; nothing older is changed.
		if type(data.mesin) ~= "table" then
			data.mesin = { owned = {}, off = {} }
		end
		if type(data.pesanan) ~= "table" then
			data.pesanan = { list = {}, nextAt = 0, serial = 0 }
		end
		if type(data.worker) ~= "table" then
			data.worker = { hiredUntil = 0 }
		end
		data.worker.tanamUntil = finiteNumber(data.worker.tanamUntil)
		data.worker.angkutUntil = finiteNumber(data.worker.angkutUntil)
		data.version = 7
	end
	if data.version < 8 then
		-- v8 adds the stalls and the pond; nothing older is changed.
		if type(data.lapak) ~= "table" then
			data.lapak = { day = 0, sold = {} }
		end
		if type(data.mancing) ~= "table" then
			data.mancing = { caught = {} }
		end
		data.version = 8
	end
	if data.version < 9 then
		if type(data.garasi) ~= "table" then
			data.garasi = { punya = {}, pakai = "", muatan = {} }
		end
		local owned = if type(data.mesin) == "table" then data.mesin.owned else nil
		if type(owned) == "table" and (owned.angkut == "pikap" or owned.angkut == "truk") then
			data.garasi.punya = { pikap = { mesin = 0, ban = 0, bak = 0, knalpot = false, cat = "merah" } }
			data.garasi.pakai = "pikap"
		end
		data.version = 9
	end
	if data.version < 10 then
		-- v10 adds the plan of the beds and the locks; nothing older is changed.
		if type(data.kebun) ~= "table" then
			data.kebun = { rencana = {}, kunci = {} }
		end
		data.version = 10
	end
	if data.version < 11 then
		-- v11: one thing worn became one per slot of the body.
		local old = if type(data.equipped) == "table" then data.equipped.cosmetic else nil
		data.equipped = Cosmetics.worn(nil)
		local item = if type(old) == "string" then Cosmetics.list[old] else nil
		if item then
			data.equipped[item.slot] = old
		end
		data.version = 11
	end
	if data.version < 12 then
		-- v12 adds tenaga. Reconcile has already put a beginner's bar here, so everybody starts with a full one of their rank.
		data.tenaga = { isi = Tenaga.max(data.rank), capek = false, saat = 0 }
		data.version = 12
	end
	if data.version < 13 then
		-- v13 adds the state of the ground. Nothing written is hoed ground, so nobody's farm is tired overnight.
		data.tanah = {}
		data.tanahAwal = true
		-- everybody has at least the whole bed a newcomer gets now
		if type(data.tilesOwned) == "number" and data.tilesOwned < GameConfig.startTiles then
			data.tilesOwned = GameConfig.startTiles
		end
		-- the tutorial got a step in front, which hoed ground has behind it
		if type(data.tutorial) == "table" then
			data.tutorial.step = math.max(1, math.floor(finiteNumber(data.tutorial.step))) + 1
			if type(data.tutorial.done) == "table" then
				data.tutorial.done.hoe = true
			end
		end
		if type(data.worker) ~= "table" then
			data.worker = { hiredUntil = 0 }
		end
		data.worker.bajakUntil = finiteNumber(data.worker.bajakUntil)
		data.version = 13
	end
end

-- Exposed so tests/specs/playerdata_spec.luau can check old saves upgrade correctly.
PlayerData.migrate = migrate
PlayerData.CURRENT_VERSION = CURRENT_VERSION

-- Repairs a damaged save in place against TEMPLATE (or a supplied one); returns repaired paths.
function PlayerData.sanitize(data, template: any?): { string }
	return SaveSanitize.sanitize(data, template or TEMPLATE)
end
PlayerData.TEMPLATE = TEMPLATE

-- Called after a profile is loaded and ready. Must not yield for long.
function PlayerData.onLoaded(callback: (Player, any) -> ())
	table.insert(loadedCallbacks, callback)
end

-- Called right before a profile is released on leave (e.g. RaidService fines a player who
-- leaves mid-raid). Callbacks run in order and MUST NOT yield.
function PlayerData.onBeforeRelease(callback: (Player, any) -> ())
	table.insert(beforeReleaseCallbacks, callback)
end

function PlayerData.get(player: Player): any?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

function PlayerData.getProfile(player: Player): any?
	return profiles[player]
end

-- Save now and wait (bounded) until a save containing `purchaseId` is confirmed.
-- Used by Receipts.luau: never acknowledge a Robux purchase before this returns true.
function PlayerData.saveAndConfirm(profile, purchaseId: string, timeoutSeconds: number): boolean
	if not profile:IsActive() then
		return false
	end
	local confirmed = false
	local connection = profile.OnAfterSave:Connect(function(lastSavedData)
		if confirmed or not profile:IsActive() then
			return
		end
		local receipts = if type(lastSavedData) == "table" then lastSavedData.receipts else nil
		if type(receipts) == "table" and table.find(receipts, purchaseId) then
			confirmed = true
		end
	end)

	local ok = pcall(function()
		profile:Save()
	end)
	if not ok then
		connection:Disconnect()
		return false
	end

	local deadline = os.clock() + timeoutSeconds
	while os.clock() < deadline and not confirmed and profile:IsActive() do
		task.wait(0.1)
	end
	connection:Disconnect()
	return confirmed and profile:IsActive()
end

local function load(player: Player)
	local startedAt = os.clock()
	local profile = store:StartSessionAsync("player_" .. player.UserId, {
		Cancel = function()
			return player.Parent ~= Players or os.clock() - startedAt > LOAD_TIMEOUT
		end,
	})

	if profile == nil then
		if player.Parent == Players then
			player:Kick("Gagal memuat data. Coba masuk lagi. / Couldn't load your data, please rejoin.")
		end
		return
	end

	profile:AddUserId(player.UserId) -- lets Roblox data-deletion requests find this profile
	profile:Reconcile() -- fills fields added to TEMPLATE after this profile was first saved
	migrate(profile.Data)
	-- After migrate so migrated data is never overwritten; repairs wrong types and NaN/inf.
	local repaired = PlayerData.sanitize(profile.Data)
	if #repaired > 0 then
		warn(string.format("[PlayerData] repaired %d damaged save field(s) for UserId %d", #repaired, player.UserId))
	end

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			player:Kick("Sesi data berakhir. Coba masuk lagi. / Data session ended, please rejoin.")
		end
	end)

	if player.Parent ~= Players then
		-- Player left while we were loading.
		profile:EndSession()
		return
	end

	profiles[player] = profile
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile.Data)
	end
end

local function release(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	for _, callback in beforeReleaseCallbacks do
		local ok, err = pcall(callback, player, profile.Data)
		if not ok then
			warn("[PlayerData] beforeRelease callback failed:", err)
		end
	end
	profile:EndSession() -- ProfileStore saves and releases the session lock
end

function PlayerData.start()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	-- ProfileStore registers its own BindToClose and saves active profiles on shutdown.
end

return PlayerData
